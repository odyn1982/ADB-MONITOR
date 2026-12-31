# --- Self-update integrity: SHA-256 from GitHub (asset digest or checksum file) ---
function Get-Sha256FromChecksumText([string]$text, [string]$fileName, [bool]$allowBareHash = $true) {
    $lines = @(([string]$text -split "`r?`n") | Where-Object { $_.Trim() })
    foreach ($ln in $lines) {
        if ($ln -match '^\s*([0-9a-fA-F]{64})\s+\*?(.+?)\s*$') {
            if ($matches[2] -ieq $fileName) { return $matches[1].ToLowerInvariant() }
        }
    }
    if ($allowBareHash -and $lines.Count -eq 1 -and $lines[0].Trim() -match '^[a-fA-F0-9]{64}$') { return $lines[0].Trim().ToLowerInvariant() }
    return $null
}

function Get-ReleaseAssetSha256($rel, $asset) {
    if ($asset.digest -and ([string]$asset.digest) -match '^sha256:([0-9a-fA-F]{64})$') { return $matches[1].ToLowerInvariant() }
    $assets = @($rel.assets)
    $side = $assets | Where-Object { $_.name -ieq ([string]$asset.name + ".sha256") } | Select-Object -First 1
    if (-not $side) { $side = $assets | Where-Object { $_.name -match '(?i)^(SHA256SUMS|checksums)(\.txt)?$' } | Select-Object -First 1 }
    if (-not $side -or -not $side.browser_download_url) { return $null }
    $reply = Invoke-HttpAndWait @{ Uri = [string]$side.browser_download_url } 15000 (T 'WaitDownload' @([string]$side.name))
    if (-not $reply.Success) { Write-AppLog "Checksum download: $($reply.Error)"; return $null }
    return (Get-Sha256FromChecksumText $reply.Text ([string]$asset.name) ($side.name -ieq ($asset.name + ".sha256")))
}

# Disconnect host sessions and request USB mode for classic tcpip connections.
function Disconnect-AdbWifiSecure {
    # Never switch another phone to USB merely because it also uses 5555.
    $endpoint = $script:TcpEndpoint
    $ok = $true
    if ($endpoint) {
        $found = @($script:ConnectedDevices | Where-Object { $_.Type -eq 'Wi-Fi' -and $_.Serial -ceq $endpoint })
        $ok = $false
        if ($found.Count -eq 1) {
            $identity = Invoke-AdbUtf8 "-s `"$endpoint`" shell getprop ro.serialno" 4000
            if ($identity.Cancelled) { return $false }
            if ($identity.Success -and $script:TcpOwner -and $identity.Output.Trim() -ceq $script:TcpOwner) {
                $reply = Invoke-AdbUtf8 "-s `"$endpoint`" usb" 5000
                if ($reply.Cancelled) { return $false }
                $ok = (Test-AdbSuccess $reply) -and $reply.Output -match 'restarting in USB mode'
                if ($ok) { $script:TcpEndpoint = ''; $script:TcpOwner = ''; Save-MonitorConfig }
            }
        }
    }
    $disconnect = Invoke-AdbUtf8 'disconnect' 4000
    if ($disconnect.Cancelled) { return $false }
    $check = Invoke-AdbUtf8 'devices' 4000
    $left = @($check.Output -split "`r?`n" | ForEach-Object { ConvertFrom-AdbDeviceLine $_.Trim() } | Where-Object { $_ -and $_.Type -eq 'Wi-Fi' })
    return ($ok -and (Test-AdbSuccess $disconnect) -and $check.Success -and $left.Count -eq 0)
}

# --- mDNS discovery of phones with Wireless debugging (Android 11+) ---
function ConvertFrom-MdnsServices([string]$text) {
    $list = @()
    foreach ($raw in ([string]$text -split "`r?`n")) {
        if ($raw -match '^\s*(.+?)\s+(_adb-tls-connect|_adb-tls-pairing|_adb)\._tcp\.?\s+(\d{1,3}(?:\.\d{1,3}){3}):(\d{1,5})\s*$') {
            $kind = switch ($matches[2]) { "_adb-tls-pairing" { "pair" } default { "connect" } }
            $address = "$($matches[3]):$($matches[4])"
            if (Test-PairAddress $address) { $list += @{ Name = $matches[1]; Kind = $kind; Address = $address } }
        }
    }
    return $list
}

function Request-MdnsList($ui) {
    # The search takes a few seconds, so the list fills in while the window stays usable.
    $ui.Status.Text = T 'MdnsSearching'
    $ui.Refresh.Enabled = $false
    $started = Start-AdbAsync 'mdns' 'mdns services' 8000 { param($reply, $ctx) Complete-MdnsList $reply $ctx.Ui } @{ Ui = $ui }
    if (-not $started) { $ui.Refresh.Enabled = $true }
}

function Complete-MdnsList($reply, $ui) {
    if ($ui.Form.IsDisposed) { return }
    $ui.Found = @(if ($reply.Success) { ConvertFrom-MdnsServices $reply.Output })
    $ui.List.Items.Clear()
    foreach ($svc in $ui.Found) {
        $row = $ui.List.Items.Add($svc.Address)
        [void]$row.SubItems.Add($(if ($svc.Kind -eq 'pair') { T 'MdnsTagPair' } else { T 'MdnsTagConnect' }))
        [void]$row.SubItems.Add($svc.Name)
    }
    $ui.Refresh.Enabled = $true
    $ui.Go.Enabled = $false
    $ui.Status.Text = if (-not $reply.Success) { T 'MdnsFail' @((Format-ShortText $reply.Error 100)) } elseif ($ui.Found.Count) { T 'MdnsCount' @($ui.Found.Count) } else { T 'MdnsNone' }
}

function Connect-MdnsSelection($ui) {
    if ($ui.List.SelectedIndices.Count -eq 0 -or (Test-AsyncPending 'mdns-connect')) { return }
    $svc = $ui.Found[$ui.List.SelectedIndices[0]]
    if (-not (Test-PairAddress $svc.Address)) { return }
    if ($svc.Kind -eq 'pair') { $ui.Next = 'pair'; $ui.PairAddress = $svc.Address; $ui.Form.DialogResult = 'OK'; return }
    $ui.Status.Text = T 'PairConnecting' @($svc.Address)
    $ui.Go.Enabled = $false
    [void](Start-AdbAsync 'mdns-connect' "connect $($svc.Address)" 8000 {
        param($reply, $ctx)
        if ($ctx.Ui.Form.IsDisposed) { return }
        if ($reply.Output -match '^(already )?connected to') {
            Show-Balloon "ADB Wi-Fi" (T "MdnsConnected" @($ctx.Address)) ([System.Windows.Forms.ToolTipIcon]::Info)
            Request-StatusRefresh $false
            $ctx.Ui.Form.DialogResult = 'OK'
            return
        }
        $ctx.Ui.Go.Enabled = $true
        $ctx.Ui.Status.Text = T "MdnsConnectFail" @($ctx.Address, (Format-ShortText ($reply.Output + ' ' + $reply.Error) 120))
    } @{ Ui = $ui; Address = $svc.Address })
}

function New-WifiForm {
    $form = New-AppForm (T "MdnsTitle") 560 400 -Resizable
    $form.MinimumSize = New-Object System.Drawing.Size(480, 340)
    $list = New-Object System.Windows.Forms.ListView
    $list.Dock = 'Fill'
    $list.View = 'Details'
    $list.FullRowSelect = $true
    $list.MultiSelect = $false
    $list.HideSelection = $false
    $list.AccessibleName = T "MdnsTitle"
    [void]$list.Columns.Add((T 'MdnsColAddress'), 150)
    [void]$list.Columns.Add((T 'MdnsColState'), 130)
    [void]$list.Columns.Add((T 'MdnsColName'), 220)
    $ui = @{
        Form = $form; List = $list; Found = @(); Next = ''; PairAddress = ''
        Status  = New-AppLabel (T 'MdnsSearching') 'Muted'
        Refresh = New-AppButton (T "BtnRefresh")
        Go      = New-AppButton (T "MdnsConnect") 'Primary'
        Usb     = New-AppButton (T "WifiBtnFromUsb")
        Code    = New-AppButton (T "WifiBtnCode")
    }
    $hint = New-AppLabel (T "MdnsHint") 'Muted'
    $hint.MaximumSize = New-Object System.Drawing.Size(528, 0)
    $ui.Status.MaximumSize = $hint.MaximumSize
    $grid = New-AppGrid @('100%')
    Add-GridRow $grid @($hint)
    Add-GridRow $grid @((New-ButtonRow @($ui.Usb, $ui.Code) -Left))
    Add-GridRow $grid @($list) '100%'
    Add-GridRow $grid @($ui.Status)
    $close = New-AppButton (T "BtnClose")
    $close.DialogResult = 'Cancel'
    $ui.Go.Enabled = $false
    $form.Controls.Add($grid)
    $form.Controls.Add((New-ButtonRow @($ui.Go, $ui.Refresh, $close)))
    $form.CancelButton = $close
    $form.Tag = $ui
    return $form
}

function Show-WifiDialog {
    # One place for every way to connect without a cable: from USB, from the list, with a pairing code.
    $form = New-WifiForm
    $ui = $form.Tag
    $ui.Refresh.Add_Click({ Request-MdnsList $ui })
    $ui.Go.Add_Click({ Connect-MdnsSelection $ui })
    $ui.List.Add_DoubleClick({ Connect-MdnsSelection $ui })
    $ui.List.Add_SelectedIndexChanged({ $ui.Go.Enabled = ($ui.List.SelectedIndices.Count -gt 0) })
    $ui.Usb.Add_Click({ $ui.Next = 'usb'; $form.DialogResult = 'OK' })
    $ui.Code.Add_Click({ $ui.Next = 'pair'; $form.DialogResult = 'OK' })
    $form.Add_Shown({ Request-MdnsList $ui })
    try { [void](Show-AppDialog $form) }
    finally { Stop-AsyncCalls 'mdns*'; $form.Dispose() }
    if ($ui.Next -eq 'usb') { Connect-AdbWifi }
    if ($ui.Next -eq 'pair') { Pair-AdbWifi11 $ui.PairAddress }
}

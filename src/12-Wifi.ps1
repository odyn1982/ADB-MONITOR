# --- ADB over Wi-Fi: from a cable, and wireless pairing (Android 11+) ---
function Get-PhoneWifiAddress([string]$serial) {
    # The Wi-Fi interface first: with mobile data or a VPN on, the first address of "ip route" is often another one.
    $addr = Invoke-Adb "-s `"$serial`" shell ip -f inet addr show wlan0" 4000
    if ($addr -match 'inet\s+(\d+\.\d+\.\d+\.\d+)/') { return $matches[1] }
    if ($script:UiCancelled) { return $null }
    $route = Invoke-Adb "-s `"$serial`" shell ip route" 4000
    if ($route -match '(?m)dev\s+(wlan|swlan|wifi)\S*.*?src\s+(\d+\.\d+\.\d+\.\d+)') { return $matches[2] }
    return $null
}

function Connect-AdbWifi {
    $target = $script:UsbSerial
    if (-not $target -or $target -cne $script:ActiveSerial) {
        Show-Balloon "ADB Wi-Fi" (T "WifiNeedUsb") ([System.Windows.Forms.ToolTipIcon]::Warning)
        return
    }
    if ($script:TcpOwner -and $script:TcpOwner -cne $target) {
        if (-not (Confirm-SafeAction (T 'WifiRecovered' @($script:TcpOwner)) 'ADB Wi-Fi')) { return }
        $script:TcpOwner = ''
        $script:TcpEndpoint = ''
        Save-MonitorConfig
    }
    if (-not (Confirm-SafeAction (T 'WifiRisk' @($target)) 'ADB Wi-Fi') -or $target -cne $script:ActiveSerial) { return }
    Invoke-NamedOperation (T 'WaitWifi') {
        $ip = Get-PhoneWifiAddress $target
        if (-not $ip) { Show-Balloon "ADB Wi-Fi" (T "WifiNoIp") ([System.Windows.Forms.ToolTipIcon]::Warning); return }
        if (-not (Test-AdbSuccess (Invoke-AdbUtf8 "-s `"$target`" tcpip 5555" 4000))) {
            Show-Balloon 'ADB Wi-Fi' (T 'NotVerified') ([Windows.Forms.ToolTipIcon]::Warning)
            return
        }
        $script:TcpEndpoint = "$ip" + ':5555'
        $script:TcpOwner = $target
        Save-MonitorConfig
        if (-not (Wait-UiDelay 1500)) { Show-Balloon 'ADB Wi-Fi' (T 'WifiUnconfirmed') 'Warning'; return }
        $res = Invoke-Adb "connect $ip`:5555" 6000 $true
        if ($res -match '^(already )?connected to') {
            Show-Balloon (T "WifiConnTitle") (T "WifiConnBody" @($ip)) ([System.Windows.Forms.ToolTipIcon]::Info)
            Request-StatusRefresh $false
        } else {
            Show-Balloon (T "WifiErrTitle") ((T "WifiErrBody" @($ip, (Format-ShortText $res 120))) + " " + (T "WifiUnconfirmed")) ([System.Windows.Forms.ToolTipIcon]::Error)
        }
    }
}

function Disconnect-WifiCommand {
    # Also switches adbd back to USB mode, so port 5555 does not stay open on the phone's network
    $ok = Invoke-NamedOperation (T 'WaitWifi') { Disconnect-AdbWifiSecure }
    if ($ok) { Show-CommandResult $true 'ADB Wi-Fi' (T 'WifiDisconnBody') }
    else { Show-Balloon 'ADB Wi-Fi' (T 'WifiUnconfirmed') 'Warning' }
    Request-StatusRefresh $false
}

# --- Pairing window: problems and progress are shown inside it, the typed values stay ---
function New-PairForm([string]$prefillAddress) {
    $form = New-AppForm (T "PairDialogTitle") 520 330
    $caps = $script:DeviceCaps
    $intro = if ($caps -and $caps.Sdk -gt 0 -and -not $caps.CanPairWifi11) { T "PairWarnOldAndroid" @($caps.Release, $caps.Sdk) } else { T "PairDialogInfo" }
    $ui = @{
        Form   = $form
        Intro  = New-AppLabel $intro 'Muted'
        Addr   = New-AppTextBox (T "PairLblAddr") $prefillAddress
        Code   = New-AppTextBox (T "PairLblCode")
        Conn   = New-AppTextBox (T "PairLblConn")
        Status = New-AppLabel '' 'Danger'
        Pair   = New-AppButton (T "PairBtnPair") 'Primary'
        Paired = $false
    }
    $ui.Code.MaxLength = 6
    $ui.Intro.MaximumSize = New-Object System.Drawing.Size(488, 0)
    $ui.Status.MaximumSize = $ui.Intro.MaximumSize
    $grid = New-AppGrid @('100%')
    Add-GridRow $grid @($ui.Intro)
    Add-GridRow $grid @((New-AppLabel (T "PairLblAddr")))
    Add-GridRow $grid @($ui.Addr)
    Add-GridRow $grid @((New-AppLabel (T "PairLblCode")))
    Add-GridRow $grid @($ui.Code)
    Add-GridRow $grid @((New-AppLabel (T "PairLblConn")))
    Add-GridRow $grid @($ui.Conn)
    Add-GridRow $grid @($ui.Status)
    Add-GridRow $grid @($null) '100%'
    $cancel = New-AppButton (T "BtnCancel")
    $cancel.DialogResult = 'Cancel'
    $form.Controls.Add($grid)
    $form.Controls.Add((New-ButtonRow @($ui.Pair, $cancel)))
    $form.AcceptButton = $ui.Pair
    $form.CancelButton = $cancel
    $form.Tag = $ui
    return $form
}

function Set-PairStatus($ui, [string]$text, [string]$kind, [bool]$busy) {
    if ($ui.Form.IsDisposed) { return }
    $ui.Status.ForeColor = (Get-AppTheme).Color[$kind]
    $ui.Status.Text = $text
    $ui.Pair.Enabled = -not $busy
}

function Start-PairAttempt($ui) {
    $addr = $ui.Addr.Text.Trim(); $code = $ui.Code.Text.Trim(); $conn = $ui.Conn.Text.Trim()
    if ($ui.Paired) {
        # Pairing worked before, only the second address was wrong.
        if (-not (Test-PairAddress $conn)) { Set-PairStatus $ui (T 'PairErrConn') 'Danger' $false; [void]$ui.Conn.Focus(); return }
        Start-PairConnect $ui $conn
        return
    }
    if (-not (Test-PairAddress $addr)) { Set-PairStatus $ui (T 'PairErrAddr') 'Danger' $false; [void]$ui.Addr.Focus(); return }
    if ($code -notmatch '^[0-9]{6}$') { Set-PairStatus $ui (T 'PairErrCode') 'Danger' $false; [void]$ui.Code.Focus(); return }
    if ($conn -and -not (Test-PairAddress $conn)) { Set-PairStatus $ui (T 'PairErrConn') 'Danger' $false; [void]$ui.Conn.Focus(); return }
    Set-PairStatus $ui (T 'PairWorking') 'Muted' $true
    [void](Start-AdbAsync 'pair' "pair $addr $code" 15000 { param($reply, $ctx) Complete-PairAttempt $reply $ctx } @{ Ui = $ui; Addr = $addr; Conn = $conn })
}

function Complete-PairAttempt($reply, $ctx) {
    $text = ($reply.Output + "`n" + $reply.Error).Trim()
    if ($text -notmatch '(?m)^Successfully paired') {
        Set-PairStatus $ctx.Ui (T 'PairFailBody' @($ctx.Addr, (Format-ShortText $text 120))) 'Danger' $false
        return
    }
    $ctx.Ui.Paired = $true
    if ($ctx.Conn) { Start-PairConnect $ctx.Ui $ctx.Conn; return }
    Show-Balloon (T "PairOkOnlyTitle") (T "PairOkOnlyBody" @($ctx.Addr)) ([System.Windows.Forms.ToolTipIcon]::Info)
    if (-not $ctx.Ui.Form.IsDisposed) { $ctx.Ui.Form.DialogResult = 'OK' }
}

function Start-PairConnect($ui, [string]$conn) {
    Set-PairStatus $ui (T 'PairConnecting' @($conn)) 'Muted' $true
    [void](Start-AdbAsync 'pair-connect' "connect $conn" 8000 {
        param($reply, $ctx)
        if ($reply.Output -match '^(already )?connected to') {
            Show-Balloon (T "PairOkConnTitle") (T "PairOkConnBody" @($ctx.Conn)) ([System.Windows.Forms.ToolTipIcon]::Info)
            Request-StatusRefresh $false
            if (-not $ctx.Ui.Form.IsDisposed) { $ctx.Ui.Form.DialogResult = 'OK' }
            return
        }
        Set-PairStatus $ctx.Ui (T 'ConnectRetry' @($ctx.Conn)) 'Warning' $false
        if (-not $ctx.Ui.Form.IsDisposed) { [void]$ctx.Ui.Conn.Focus() }
    } @{ Ui = $ui; Conn = $conn })
}

function Pair-AdbWifi11([string]$prefillAddress = "") {
    $form = New-PairForm $prefillAddress
    $ui = $form.Tag
    $ui.Pair.Add_Click({ Start-PairAttempt $ui })
    if ($prefillAddress) { $form.ActiveControl = $ui.Code }
    try { [void](Show-AppDialog $form) }
    finally { Stop-AsyncCalls 'pair*'; $form.Dispose() }
}

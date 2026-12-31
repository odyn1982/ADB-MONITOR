# --- Battery health (cycles, design vs. current capacity) ---
function ConvertFrom-BatteryHealth([string]$text) {
    $r = @{ Level = ""; Status = ""; Health = ""; TempC = ""; VoltageMv = ""; Technology = ""; ChargeCounterMah = ""; Cycles = ""; FullMah = ""; DesignMah = ""; HealthPct = "" }
    $healthMap = @{ "1" = "Unknown"; "2" = "Good"; "3" = "Overheat"; "4" = "Dead"; "5" = "Over voltage"; "6" = "Failure"; "7" = "Cold" }
    $statusMap = @{ "1" = "Unknown"; "2" = "Charging"; "3" = "Discharging"; "4" = "Not charging"; "5" = "Full" }
    $sysfs = @{}
    foreach ($raw in ([string]$text -split "`r?`n")) {
        $ln = $raw.Trim()
        if ($ln -match '^SYSFS_(\w+?)_(\w+)=(.*)$') { $sysfs["$($matches[1])/$($matches[2])"] = $matches[3].Trim(); continue }
        if ($ln -match '^level:\s*(\d+)') { $r.Level = $matches[1] } elseif ($ln -match '^status:\s*(\d+)') { $r.Status = if ($statusMap.ContainsKey($matches[1])) { $statusMap[$matches[1]] } else { $matches[1] } } elseif ($ln -match '^health:\s*(\d+)') { $r.Health = if ($healthMap.ContainsKey($matches[1])) { $healthMap[$matches[1]] } else { $matches[1] } } elseif ($ln -match '^temperature:\s*(-?\d+)') { $r.TempC = ("{0:N1}" -f ([double]$matches[1] / 10)) } elseif ($ln -match '^voltage:\s*(\d+)') { $r.VoltageMv = $matches[1] } elseif ($ln -match '^technology:\s*(.+)$') { $r.Technology = $matches[1] } elseif ($ln -match '^Charge counter:\s*(\d+)') { $r.ChargeCounterMah = [string][Math]::Round([double]$matches[1] / 1000) } elseif ($ln -match '(?i)^cycle[ _]?count:\s*(\d+)') { $r.Cycles = $matches[1] }
    }
    foreach ($d in @("battery", "bms")) {
        if (-not $r.Cycles) {
            foreach ($n in @("cycle_count", "battery_cycle")) {
                $v = $sysfs["$d/$n"]
                if ($v -match '^\d+$') { $r.Cycles = $v; break }
            }
        }
        $full = $sysfs["$d/charge_full"]
        $design = $sysfs["$d/charge_full_design"]
        if (-not $r.FullMah -and $full -match '^\d+$' -and [double]$full -gt 0) { $r.FullMah = $full }
        if (-not $r.DesignMah -and $design -match '^\d+$' -and [double]$design -gt 0) { $r.DesignMah = $design }
    }
    # sysfs reports uAh (values > 100000) or mAh
    foreach ($k in @("FullMah", "DesignMah")) {
        if ($r[$k] -and [double]$r[$k] -gt 100000) { $r[$k] = [string][Math]::Round([double]$r[$k] / 1000) }
    }
    if ($r.FullMah -and $r.DesignMah) {
        $ratio = [double]$r.FullMah / [double]$r.DesignMah
        if ($ratio -gt 0.3 -and $ratio -lt 1.3) { $r.HealthPct = [string][Math]::Round($ratio * 100) }
    }
    return $r
}

$script:BatteryHealthCmd = 'dumpsys battery; for d in battery bms; do for f in cycle_count battery_cycle charge_full charge_full_design; do v=$(cat /sys/class/power_supply/$d/$f 2>/dev/null) && echo SYSFS_${d}_$f=$v; done; done'

function Get-HealthReport($h) {
    $row = {
        param([string]$key, [string]$value, [string]$unit = '')
        $shown = if ($value) { $value + $unit } else { T "BatHealthNA" }
        return ("{0,-28}: {1}" -f (T $key), $shown)
    }
    $word = { param([string]$value) if ($value -match '^[A-Za-z ]+$') { T ('Bat' + ($value -replace ' ', '')) } else { $value } }
    return (@(
        (& $row 'BatHealthModel' $script:ActiveModel),
        (& $row 'BatHealthLevel' $h.Level ' %'),
        (& $row 'BatHealthStatus' (& $word $h.Status)),
        (& $row 'BatHealthState' (& $word $h.Health)),
        (& $row 'BatHealthTemp' $h.TempC " $([char]0x00B0)C"),
        (& $row 'BatHealthVolt' $h.VoltageMv ' mV'),
        (& $row 'BatHealthTech' $h.Technology),
        (& $row 'BatHealthCharge' $h.ChargeCounterMah ' mAh'),
        "",
        (& $row 'BatHealthCycles' $h.Cycles),
        (& $row 'BatHealthFull' $h.FullMah ' mAh'),
        (& $row 'BatHealthDesign' $h.DesignMah ' mAh'),
        (& $row 'BatHealthPct' $h.HealthPct ' %'),
        "",
        (T "BatHealthNote")
    ) -join "`r`n")
}

function Show-BatteryHealthDialog {
    $serial = Get-RequiredSerial (T "BatHealthTitle")
    if (-not $serial) { return }
    $reply = Invoke-AdbUtf8 "-s `"$serial`" shell `"$($script:BatteryHealthCmd)`"" 8000
    if ($reply.Output -notmatch '(?m)^\s*level:') { Show-CommandResult $false (T "BatHealthTitle") ''; return }
    Show-ReportDialog (T "BatHealthTitle") (Get-HealthReport (ConvertFrom-BatteryHealth $reply.Output)) 600 420
}

# --- Phone settings shortcuts (animations, dark mode, stay awake, DPI, resolution) ---
function Get-PhoneSettingCommands([string]$action) {
    $anim = { param($v) @('window_animation_scale', 'transition_animation_scale', 'animator_duration_scale' | ForEach-Object { "settings put global $_ $v" }) }
    switch ($action) {
        'anim05'  { return (& $anim '0.5') }
        'anim1'   { return (& $anim '1') }
        'anim0'   { return (& $anim '0') }
        'darkon'  { return @('cmd uimode night yes') }
        'darkoff' { return @('cmd uimode night no') }
        'stayon'  { return @('settings put global stay_on_while_plugged_in 7') }
        'stayoff' { return @('settings put global stay_on_while_plugged_in 0') }
        'reset'   { return @('wm size reset', 'wm density reset') }
    }
    return @()
}

function Invoke-PhoneSettingAction([string]$action) {
    $serial = Get-RequiredSerial (T "PhoneSetTitle")
    if (-not $serial) { return }
    if ($action -eq 'density') { Set-PhoneDisplayValue $serial 'density'; return }
    if ($action -eq 'resolution') { Set-PhoneDisplayValue $serial 'size'; return }
    $ok = Invoke-NamedOperation (T "PhoneSetTitle") {
        $allOk = $true
        foreach ($command in @(Get-PhoneSettingCommands $action)) {
            $reply = Invoke-AdbUtf8 "-s `"$serial`" shell $command" 4000
            if ($reply.Cancelled -or $reply.TimedOut -or $serial -cne $script:ActiveSerial) { return $false }
            if (-not (Test-AdbSuccess $reply)) { $allOk = $false }
        }
        return $allOk
    }
    if ($ok) { Show-Balloon (T "PhoneSetTitle") (T "PhoneSetDone") ([System.Windows.Forms.ToolTipIcon]::Info) }
    else { Show-Balloon (T "PhoneSetTitle") (T "PhoneSetFail") ([System.Windows.Forms.ToolTipIcon]::Warning) }
}

function Read-DisplayState([string]$text, [string]$what) {
    # Physical = built-in value, Now = value in use, Previous = argument that restores the current state
    if ($text -notmatch 'Physical (?:size|density):\s*(\d+(?:x\d+)?)') { return $null }
    $physical = $matches[1]
    $override = if ($text -match 'Override (?:size|density):\s*(\d+(?:x\d+)?)') { $matches[1] } else { '' }
    return @{ What = $what; Physical = $physical; Now = $(if ($override) { $override } else { $physical }); Previous = $(if ($override) { $override } else { 'reset' }) }
}

function Test-DisplayValue([string]$value, $state) {
    # Values outside these limits can make the phone unusable, so they are not sent at all.
    if ($state.What -eq 'density') {
        $phys = [int]$state.Physical
        $n = 0
        if (-not [int]::TryParse($value, [ref]$n)) { return $false }
        return ($n -ge 120 -and $n -le 800 -and $n -ge [int]($phys * 0.5) -and $n -le [int]($phys * 1.6))
    }
    if ($value -notmatch '^(\d{3,4})x(\d{3,4})$') { return $false }
    $w = [int]$matches[1]; $h = [int]$matches[2]
    $pw, $ph = $state.Physical -split 'x' | ForEach-Object { [int]$_ }
    return ($w -le $pw -and $h -le $ph -and $w -ge [int]($pw / 2) -and $h -ge [int]($ph / 2))
}

function Set-PhoneDisplayValue([string]$serial, [string]$what) {
    $command = "-s `"$serial`" shell wm $what"
    $state = Read-DisplayState (Invoke-Adb $command 4000) $what
    if (-not $state) { Show-CommandResult $false (T 'PhoneSetTitle') ''; return }
    $title = if ($what -eq 'density') { T "PhoneDpiTitle" } else { T "PhoneResTitle" }
    $prompt = if ($what -eq 'density') { T "PhoneDpiPrompt" @($state.Physical, $state.Now) } else { T "PhoneResPrompt" @($state.Physical, $state.Now) }
    $requested = Show-CommandInputDialog $title $prompt $state.Now { param($value) if (-not (Test-DisplayValue $value $state)) { T "PhoneValueInvalid" } }
    if (-not $requested -or $script:ActiveSerial -cne $serial) { return }
    $sent = Invoke-AdbUtf8 "$command $requested" 5000
    $readback = Invoke-AdbUtf8 $command 5000
    if (-not (Test-AdbSuccess $sent) -or -not $readback.Success -or $readback.Output -notmatch "(?m):\s*$requested\s*$") {
        if ($sent.Success -and $script:ActiveSerial -ceq $serial) { [void](Invoke-AdbUtf8 "$command $($state.Previous)" 5000) }
        Show-CommandResult $false (T 'PhoneSetTitle') ''
        return
    }
    # No answer, Esc or Enter puts the previous value back.
    if (-not (Confirm-SafeAction (T "PhoneKeepPrompt") (T "PhoneSetTitle"))) {
        $revert = Invoke-AdbUtf8 "$command $($state.Previous)" 5000
        Show-CommandResult (Test-AdbSuccess $revert) (T 'PhoneSetTitle') (T 'PhoneReverted')
    }
}

# --- Runtime permissions of an app ---
function ConvertFrom-RuntimePermissions([string]$text) {
    $list = New-Object System.Collections.Generic.List[object]
    $seen = @{}
    $inSection = $false
    $sectionIndent = 0
    $userId = 0
    foreach ($raw in ([string]$text -split "`r?`n")) {
        $indent = $raw.Length - $raw.TrimStart().Length
        $t = $raw.Trim()
        if ($t -match '^User\s+(\d+):') { $userId = [int]$matches[1]; $inSection = $false; continue }
        if ($t -eq 'runtime permissions:' -and $userId -eq 0) { $inSection = $true; $sectionIndent = $indent; continue }
        if (-not $inSection) { continue }
        if ($indent -gt $sectionIndent -and $t -match '^([A-Za-z0-9_.]+): granted=(true|false)') {
            if (-not $seen.ContainsKey($matches[1])) {
                $seen[$matches[1]] = $true
                $list.Add(@{ Name = $matches[1]; Granted = ($matches[2] -eq "true") })
            }
        } else {
            $inSection = $false
        }
    }
    # Not @($list): PowerShell 5.1 throws "Argument types do not match" for a List[object] of hashtables
    return $list.ToArray()
}

function Show-AppPermissionsDialog([string]$serial, [string]$pkg) {
    if ($pkg -notmatch '^[A-Za-z0-9_.]+$') { return }
    $res = Invoke-AdbUtf8 "-s `"$serial`" shell dumpsys package $pkg" 20000
    if (-not $res.Success) { Show-CommandResult $false (T 'PermTitle') ''; return }
    $perms = @(ConvertFrom-RuntimePermissions $res.Output)
    if ($perms.Count -eq 0) {
        Show-AppMessage (T "PermNone" @($pkg)) (T "PermTitle")
        return
    }
    $wanted = Select-AppPermissions $pkg $perms
    if ($null -eq $wanted) { return }
    Set-AppPermissions $serial $pkg $perms $wanted
}

function Select-AppPermissions([string]$pkg, [object[]]$perms) {
    $form = New-AppForm (T "PermDialogTitle" @($pkg)) 560 440 -Resizable
    $form.MinimumSize = New-Object System.Drawing.Size(420, 300)
    $list = New-Object System.Windows.Forms.CheckedListBox
    $list.Dock = 'Fill'
    $list.CheckOnClick = $true
    $list.IntegralHeight = $false
    $list.AccessibleName = T "PermTitle"
    foreach ($p in $perms) { [void]$list.Items.Add($p.Name, [bool]$p.Granted) }
    $hint = New-AppLabel (T "PermHint") 'Muted'
    $hint.MaximumSize = New-Object System.Drawing.Size(528, 0)
    $grid = New-AppGrid @('100%')
    Add-GridRow $grid @($hint)
    Add-GridRow $grid @($list) '100%'
    $apply = New-AppButton (T "PermApply") 'Primary'
    $apply.DialogResult = 'OK'
    $cancel = New-AppButton (T "BtnCancel")
    $cancel.DialogResult = 'Cancel'
    $form.Controls.Add($grid)
    $form.Controls.Add((New-ButtonRow @($apply, $cancel)))
    $form.CancelButton = $cancel
    try {
        if ((Show-AppDialog $form) -ne 'OK') { return $null }
        $wanted = @{}
        for ($i = 0; $i -lt $list.Items.Count; $i++) { $wanted[[string]$list.Items[$i]] = $list.GetItemChecked($i) }
        return $wanted
    } finally { $form.Dispose() }
}

function Set-AppPermissions([string]$serial, [string]$pkg, [object[]]$perms, [hashtable]$wanted) {
    $changes = @($perms | Where-Object { [bool]$wanted[$_.Name] -ne [bool]$_.Granted })
    if ($changes.Count -eq 0) { return }
    if (-not (Test-ProfileTarget $serial)) { return }
    $changed = 0
    $failed = @()
    foreach ($p in $changes) {
        if ($script:ActiveSerial -cne $serial) { $failed += $p.Name; continue }
        $verb = if ($wanted[$p.Name]) { "grant" } else { "revoke" }
        $reply = Invoke-AdbUtf8 "-s `"$serial`" shell pm $verb --user 0 $pkg $($p.Name)" 6000
        if ($reply.Cancelled -or $reply.TimedOut) {
            Show-Balloon (T 'PermTitle') (T 'ChangesInterrupted' @($changed, $changes.Count)) ([Windows.Forms.ToolTipIcon]::Warning)
            return
        }
        if (Test-AdbSuccess $reply) { $changed++ } else { $failed += $p.Name }
    }
    if ($failed.Count) { Show-Balloon (T "PermTitle") (T "PermPartial" @($changed, ($failed -join "; "))) ([System.Windows.Forms.ToolTipIcon]::Warning) }
    else { Show-Balloon (T "PermTitle") (T "PermDone" @($changed, $pkg)) ([System.Windows.Forms.ToolTipIcon]::Info) }
}

# --- Battery optimization (Doze) exemption ---
function Switch-DozeWhitelist([string]$serial, [string]$pkg) {
    if ($pkg -notmatch '^[A-Za-z0-9_.]+$') { return }
    $read = Invoke-AdbUtf8 "-s `"$serial`" shell dumpsys deviceidle whitelist" 6000
    if (-not $read.Success) { Show-CommandResult $false (T "DozeTitle") ''; return }
    $kinds = @($read.Output -split "`r?`n" | ForEach-Object { , ($_.Trim().Split(',')) } | Where-Object { $_.Count -ge 2 -and $_[1] -eq $pkg } | ForEach-Object { $_[0] })
    $isUser = ($kinds -contains 'user')
    if ($kinds.Count -and -not $isUser) { Show-AppMessage (T "DozeSystem" @($pkg)) (T "DozeTitle"); return }
    $question = if ($isUser) { T "DozeAskRemove" @($pkg) } else { T "DozeAskAdd" @($pkg) }
    if (-not (Confirm-SafeAction $question (T "DozeTitle"))) { return }
    $sign = if ($isUser) { "-" } else { "+" }
    $r = Invoke-Adb "-s `"$serial`" shell dumpsys deviceidle whitelist $sign$pkg" 6000 $true
    if ($r -match '(?i)^(Added|Removed)') { Show-Balloon (T "DozeTitle") $(if ($isUser) { T "DozeRemoved" @($pkg) } else { T "DozeAdded" @($pkg) }) ([System.Windows.Forms.ToolTipIcon]::Info) }
    else { Show-Balloon (T "DozeTitle") (T "DozeFail" @((Format-ShortText $r))) ([System.Windows.Forms.ToolTipIcon]::Warning) }
}

# --- Port forwarding (adb reverse / forward) ---
function Get-PortForwards([string]$serial) {
    $rows = @()
    $reverse = Invoke-AdbUtf8 "-s `"$serial`" reverse --list" 4000
    if (-not (Test-AdbSuccess $reverse)) { throw (T 'NotVerified') }
    $forward = Invoke-AdbUtf8 "forward --list" 4000
    if (-not (Test-AdbSuccess $forward)) { throw (T 'NotVerified') }
    foreach ($ln in ($reverse.Output -split "`r?`n")) {
        if ($ln.Trim() -match '\s(tcp:\d+)\s+(tcp:\d+)$') {
            $rows += @{ Type = "reverse"; Remote = $matches[1]; Local = $matches[2]; Text = (T "PortRowReverse" @($matches[1], $matches[2])) }
        }
    }
    foreach ($ln in ($forward.Output -split "`r?`n")) {
        if ($ln.Trim() -match '^(\S.*?)\s+(tcp:\d+)\s+(\S+)$' -and $matches[1] -ceq $serial) {
            $rows += @{ Type = "forward"; Local = $matches[2]; Remote = $matches[3]; Text = (T "PortRowForward" @($matches[2], $matches[3])) }
        }
    }
    return $rows
}

function Update-PortList($ui) {
    $ui.Verified = $false
    try { $entries = @(Get-PortForwards $ui.Serial) }
    catch {
        $ui.Error.Text = T 'NotVerified'
        $ui.Remove.Enabled = $false
        return
    }
    $ui.Verified = $true
    $ui.Entries = $entries
    $ui.List.Items.Clear()
    foreach ($e in $ui.Entries) { [void]$ui.List.Items.Add($e.Text) }
    if (-not $ui.Entries.Count) { [void]$ui.List.Items.Add((T "PortNone")) }
    $ui.Remove.Enabled = $false
}

function Add-PortForward($ui) {
    $phone = 0; $pc = 0
    $ui.Error.Text = ''
    if (-not [int]::TryParse($ui.Phone.Text.Trim(), [ref]$phone) -or $phone -lt 1 -or $phone -gt 65535) { $ui.Error.Text = T "PortInvalid"; [void]$ui.Phone.Focus(); return }
    if (-not [int]::TryParse($ui.Pc.Text.Trim(), [ref]$pc) -or $pc -lt 1 -or $pc -gt 65535) { $ui.Error.Text = T "PortInvalid"; [void]$ui.Pc.Focus(); return }
    $what = if ($ui.Type.SelectedIndex -eq 0) { "reverse tcp:$phone tcp:$pc" } else { "forward tcp:$pc tcp:$phone" }
    $reply = Invoke-AdbUtf8 "-s `"$($ui.Serial)`" $what" 5000
    if (-not (Test-AdbSuccess $reply)) { $ui.Error.Text = T 'NotVerified'; return }
    Update-PortList $ui
}

function Remove-PortForward($ui) {
    $i = $ui.List.SelectedIndex
    if ($i -lt 0 -or $i -ge $ui.Entries.Count) { return }
    $e = $ui.Entries[$i]
    $what = if ($e.Type -eq "reverse") { "reverse --remove $($e.Remote)" } else { "forward --remove $($e.Local)" }
    $reply = Invoke-AdbUtf8 "-s `"$($ui.Serial)`" $what" 4000
    if (-not (Test-AdbSuccess $reply)) { $ui.Error.Text = T 'NotVerified'; return }
    Update-PortList $ui
    if (-not $ui.Verified) { return }
    $remaining = @($ui.Entries | Where-Object { $_.Type -eq $e.Type -and $_.Local -eq $e.Local -and $_.Remote -eq $e.Remote })
    $ui.Error.Text = if ($remaining.Count) { T 'NotVerified' } else { '' }
}

function Show-PortForwardDialog {
    $serial = Get-RequiredSerial (T "PortTitle")
    if (-not $serial) { return }
    $form = New-AppForm (T "PortTitle") 560 400 -Resizable
    $form.MinimumSize = New-Object System.Drawing.Size(480, 360)
    $list = New-Object System.Windows.Forms.ListBox
    $list.Dock = 'Fill'
    $list.IntegralHeight = $false
    $list.AccessibleName = T "PortTitle"
    $ui = @{
        Serial = $serial; Entries = @(); List = $list
        Type   = New-AppComboBox (T "PortTitle") @((T "PortTypeReverse"), (T "PortTypeForward"))
        Phone  = New-AppTextBox (T "PortLblPhone") '8080'
        Pc     = New-AppTextBox (T "PortLblPc") '8080'
        Error  = New-AppLabel '' 'Danger'
        Remove = New-AppButton (T "PortBtnRemove")
    }
    $hint = New-AppLabel (T "PortHint") 'Muted'
    $hint.MaximumSize = New-Object System.Drawing.Size(528, 0)
    $grid = New-AppGrid @('100%', 'auto', '70', 'auto', '70')
    Add-GridRow $grid @($list) '100%' -Span 5
    Add-GridRow $grid @($ui.Type, (New-AppLabel (T "PortLblPhone")), $ui.Phone, (New-AppLabel (T "PortLblPc")), $ui.Pc)
    Add-GridRow $grid @($hint) -Span 5
    Add-GridRow $grid @($ui.Error) -Span 5
    $add = New-AppButton (T "PortBtnAdd") 'Primary' { Add-PortForward $ui }
    $ui.Remove.Add_Click({ Remove-PortForward $ui })
    $close = New-AppButton (T "BtnClose")
    $close.DialogResult = 'Cancel'
    $list.Add_SelectedIndexChanged({ $ui.Remove.Enabled = ($ui.Verified -and $ui.List.SelectedIndex -ge 0 -and $ui.List.SelectedIndex -lt $ui.Entries.Count) })
    $form.Controls.Add($grid)
    $form.Controls.Add((New-ButtonRow @($add, $ui.Remove, $close)))
    $form.CancelButton = $close
    $form.Add_Shown({ Update-PortList $ui })
    try { [void](Show-AppDialog $form) } finally { $form.Dispose() }
}

# --- OTA sideload (phone in Recovery -> "Apply update from ADB") ---
function Get-SideloadSerial([string]$devicesText) {
    # Exactly one phone may wait in sideload mode: with two the update could go to the wrong one.
    $found = @($devicesText -split "`r?`n" | ForEach-Object { ConvertFrom-AdbDeviceLine $_.Trim() } | Where-Object { $_ -and $_.State -eq 'sideload' })
    if ($found.Count -ne 1) { return $null }
    return $found[0].Serial
}

function Start-OtaSideload {
    $go = Show-ChoiceDialog (T "SideloadTitle") (T "SideloadIntro") @(@{ Id = 'next'; Text = (T 'BtnNext'); Kind = 'Primary' }, @{ Id = ''; Text = (T 'BtnCancel') }) ''
    if ($go -ne 'next') { return }
    $ser = Get-SideloadSerial (Invoke-Adb "devices" 4000)
    if (-not $ser) { Show-AppMessage (T "SideloadNoDevice") (T "SideloadTitle") 'Warning'; return }
    $zip = Select-OpenFiles (T "SideloadPick") "OTA (*.zip)|*.zip" | Select-Object -First 1
    if (-not $zip) { return }
    $name = Split-Path $zip -Leaf
    $size = Format-FileSize ((Get-Item -LiteralPath $zip).Length)
    if (-not (Confirm-SafeAction (T "SideloadConfirm" @($name, $size, $ser)) (T "SideloadTitle"))) { return }
    Start-AdbChain "sideload" @("-s `"$ser`" sideload `"$zip`"") @{ Serial = $ser; Name = $name } | Out-Null
    Show-Balloon (T "SideloadTitle") (T "SideloadStarted" @($name)) ([System.Windows.Forms.ToolTipIcon]::Info)
}

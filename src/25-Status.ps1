# --- Device monitoring: a background "adb devices -l" every few seconds ---
function Request-StatusRefresh([bool]$force = $false) {
    # Reads the device list now instead of at the next tick. force = the user asked and expects an answer.
    if ($force) {
        $script:StatusForce = $true
        if ($script:AdbProblem -eq 'gave_up') { $script:AdbProblem = 'hung'; Set-TrayState 'problem' (T 'AdbHungTray') }
        $script:AdbRestarts = 0
        $script:AdbNextRestart = [DateTime]::MinValue
        $script:LastBatteryCheck = [DateTime]::MinValue
    }
    Stop-AsyncCalls 'devices'
    Invoke-DeviceProbe
}

function Test-MonitorPaused {
    # scrcpy OTG owns the USB port exclusively, so nothing may talk to adb until it ends.
    return ($script:ExitRequested -or $script:SessionEnding -or $script:SelfUpdateRunning -or ($script:OtgProcess -and -not $script:OtgProcess.HasExited))
}

function Invoke-DeviceProbe {
    if (Test-MonitorPaused) { return }
    Check-BackgroundLogs
    if (-not (Test-AdbPresent)) { Show-AdbMissing; return }
    [void](Start-AdbAsync 'devices' 'devices -l' 4000 { param($reply, $ctx) Complete-DeviceProbe $reply })
}

function Complete-DeviceProbe($reply) {
    $force = $script:StatusForce
    $script:StatusForce = $false
    if (-not $reply.Success) {
        $script:LastProbeResult = if ($reply.TimedOut) { 'timeout' } else { 'error' }
        Register-ProbeFailure $force
        return
    }
    $script:LastProbeResult = 'ok'
    $script:ProbeFailures = 0
    $script:AdbProblem = ''
    if ($script:AdbRestarts -and ((Get-Date) - $script:AdbNextRestart).TotalMinutes -gt 10) { $script:AdbRestarts = 0 }
    Update-AdbStatus $force $reply.Output
}

# --- ADB problems: a missing file, a single error and a hung server are three different things ---
function Test-AdbPresent {
    if ($script:AdbPath -and [IO.File]::Exists($script:AdbPath)) { return $true }
    $found = Find-AdbPath
    if (-not $found) { return $false }
    Set-AdbPath $found
    return $true
}

function Show-AdbMissing {
    $force = $script:StatusForce
    $script:StatusForce = $false
    $script:LastProbeResult = 'missing'
    $where = if ($script:AdbPath) { Split-Path $script:AdbPath -Parent } else { Join-Path $PSScriptRoot 'tools\adb' }
    $isNew = ($script:LastState -ne 'no_adb')
    if ($isNew) {
        Clear-ActiveDevice
        $script:LastState = 'no_adb'
        $script:AdbProblem = 'missing'
        Set-TrayState 'problem' (T 'AdbMissingShort')
        Write-AppLog 'adb.exe is missing'
    }
    if ($isNew -or $force) { Show-Balloon (T 'AdbMissingShort') (T 'AdbMissingBody' @($where)) ([System.Windows.Forms.ToolTipIcon]::Warning) }
}

function Select-AdbExecutable {
    $p = Select-ExeManual (T "SelectAdbTitle") (T "SelectAdbFilter") $script:AdbConfigFile
    if (-not $p) { return $false }
    Set-AdbPath $p
    Stop-DeviceTracker
    Stop-CrashWatcher
    $script:LastState = "retry"
    Request-StatusRefresh $true
    return $true
}

function Register-ProbeFailure([bool]$force) {
    # One failed read changes nothing on screen: the next one follows in 3 seconds.
    $script:ProbeFailures++
    Write-AppLog "Device list: $($script:LastProbeResult) ($($script:ProbeFailures))"
    $timer.Interval = 3000
    if ($script:ProbeFailures -lt 3) {
        if ($force) { Show-Balloon 'ADB Monitor' (T 'AdbRetryBody') ([System.Windows.Forms.ToolTipIcon]::Warning) }
        return
    }
    if ($script:LastState -ne 'adb_hung') {
        Clear-ActiveDevice
        $script:LastState = 'adb_hung'
        $script:AdbProblem = 'hung'
        Set-TrayState 'problem' (T 'AdbHungTray')
    }
    Request-AdbRestart (T 'AdbHungBody')
}

function Request-AdbRestart([string]$reason) {
    # At most three automatic restarts, further and further apart; after that only the user can ask again.
    if ((Get-Date) -lt $script:AdbNextRestart -or $script:AdbProblem -eq 'gave_up') { return }
    if ($script:UiBusy -or $script:DialogDepth -gt 0 -or (Test-JobsRunning) -or (Test-AsyncPending 'charge')) { return }
    if ($script:AdbRestarts -ge 3) {
        $script:AdbProblem = 'gave_up'
        Set-TrayState 'problem' (T 'AdbGaveUpShort')
        Show-Balloon (T 'AdbGaveUpShort') (T 'AdbGaveUpBody') ([System.Windows.Forms.ToolTipIcon]::Error)
        return
    }
    $wait = @(30, 120, 600)[$script:AdbRestarts]
    $script:AdbRestarts++
    $script:AdbNextRestart = (Get-Date).AddSeconds($wait)
    Show-Balloon "ADB Monitor" $reason ([System.Windows.Forms.ToolTipIcon]::Warning)
    Start-AdbRestartAsync
}

function Start-AdbRestartAsync {
    Stop-AdbReads
    Stop-DeviceTracker
    Stop-CrashWatcher
    $script:TrackerLastStart = [DateTime]::MinValue
    [void](Start-AdbAsync 'restart' 'kill-server' 4000 {
        [void](Start-AdbAsync 'restart2' 'start-server' 8000 { $script:ProbeFailures = 0; Request-StatusRefresh $false })
    })
}

function Restart-AdbServer {
    # The user's own command: refuses while a transfer, recording or report is running.
    if (Test-JobsRunning) { Show-BusyMessage; return }
    Set-TrayState 'waiting' (T "AdbRestartTray")
    Stop-AdbReads
    Stop-DeviceTracker
    Stop-CrashWatcher
    $script:TrackerLastStart = [DateTime]::MinValue
    $script:AdbProblem = ''
    $script:CapsSerial = ''
    $ok = Invoke-NamedOperation (T 'AdbRestartStatus') {
        $stop = Invoke-AdbUtf8 'kill-server' 4000
        $start = Invoke-AdbUtf8 'start-server' 8000
        return ($start.Success -and -not $stop.TimedOut)
    }
    Show-CommandResult $ok 'ADB Monitor' (T 'AdbRestartDone')
    $script:LastState = "retry"
    Request-StatusRefresh $true
}

# --- Active phone ---
function Select-MonitorDevice([object[]]$devices) {
    # While a window is open the phone it was opened for stays active; another phone is never picked under it.
    if ($script:DialogDepth -gt 0 -and $script:DialogSerial) {
        return ($devices | Where-Object { $_.Serial -ceq $script:DialogSerial } | Select-Object -First 1)
    }
    if ($script:PreferredSerial) {
        $choices = @($devices | Where-Object { $_.Serial -ceq $script:PreferredSerial })
        if ($choices.Count -eq 1) { $script:ReselectPhone = $false; return $choices[0] }
        return $null
    }
    $current = $devices | Where-Object { $_.Serial -ceq $script:ActiveSerial } | Select-Object -First 1
    if ($current -and -not $script:ReselectPhone) {
        # A phone plugged in later never takes over by itself: work on the first one would stop.
        # Only the same phone on a cable replaces its own Wi-Fi entry, and not during a job.
        if ($current.Type -eq 'USB') { return $current }
        $cable = $devices | Where-Object { $_.Type -eq 'USB' -and (Test-SamePhone $_ $current) } | Select-Object -First 1
        if ($cable -and -not (Test-JobsRunning)) { return $cable }
        return $current
    }
    $script:ReselectPhone = $false
    $usb = $devices | Where-Object { $_.Type -eq "USB" } | Select-Object -First 1
    if ($usb) { return $usb }
    return ($devices | Select-Object -First 1)
}

function Test-SamePhone($cable, $wifi) {
    # A model or IP address is not proof of identity.
    return ($wifi.Serial -match '^adb-.+\._adb-tls-connect\._tcp\.?$' -and (Get-PhoneKey $wifi.Serial) -ceq $cable.Serial)
}

function Clear-ActiveDevice {
    if ($script:ActiveSerial) { $script:Generation++; Request-RecoveryNotice }
    $script:ActiveSerial = $null
    $script:ActiveModel = T "DefaultPhone"
    $script:UsbSerial = $null
    $script:ConnectedDevices = @()
    $script:CapsSerial = ''
    $script:DeviceCaps = $null
    $script:ConnectNotice = $false
    Reset-BatteryState
    Update-BridgeStatusText $null
}

function Reset-BatteryState {
    $script:LastBatInfo = $null
    $script:BatteryText = ''
    $script:BatteryDetailText = T 'BatNoData'
    $script:BatteryIsCharging = $false
    $script:LastBatteryCheck = [DateTime]::MinValue
    $script:ChargeLimitNotified = $false
    $script:ChargeCutTime = $null
}

function Set-ActiveDevice($device) {
    $newSerial = if ($device) { $device.Serial } else { $null }
    $script:UsbSerial = if ($device -and $device.Type -eq 'USB') { $device.Serial } else { $null }
    $script:ActiveModel = if ($device) { $device.Model } else { T "DefaultPhone" }
    if ($newSerial -ceq $script:ActiveSerial) { return }
    $script:ActiveSerial = $newSerial
    $script:BridgeRetry = $null
    $script:Generation++
    # A cut-off phone keeps its hardware setting until it is reset, so reconnecting it must resume sooner.
    $script:ChargeCutoffReconnect = $true
    $script:ResumeNextTry = [DateTime]::MinValue
    Reset-BatteryState
    $script:DeviceCaps = $null
    $script:CapsSerial = ''
    $script:CapsAttempts = 0
    $script:LastState = if ($newSerial) { 'retry' } else { 'lost' }
    Update-BridgeStatusText $null
    Update-RecoverySerial $newSerial $script:ActiveModel
    Request-RecoveryNotice
    if ($newSerial -and $script:Recovery[$newSerial]) {
        Show-Balloon 'ADB Monitor' (T 'RestorePending') ([Windows.Forms.ToolTipIcon]::Warning)
    }
}

function Update-DeviceReads([bool]$force) {
    # Background reads of the active phone; each result is dropped if the phone changed meanwhile.
    if ($script:CapsSerial -cne $script:ActiveSerial) {
        $script:CapsSerial = $script:ActiveSerial
        Request-DeviceCapabilities
    }
    if ($script:BridgeRetry -and -not (Test-AsyncPending 'bridge')) {
        $retry = $script:BridgeRetry
        $script:BridgeRetry = $null
        if (Test-CallTarget $retry) { Request-BridgeStatus $retry.AutoStart $retry.StartedKind }
    }
    $interval = if ($script:BatteryIsCharging) { 15 } else { 30 }
    if ($force -or ((Get-Date) - $script:LastBatteryCheck).TotalSeconds -ge $interval) { Request-BatteryRead }
}

function Update-AdbStatus([bool]$forceBalloon, [string]$snapshot) {
    # Input: the text of "adb devices -l". Never waits for the phone.
    if ($script:IsUpdating) { return }
    $script:IsUpdating = $true
    try {
        $list = Read-DeviceSnapshot $snapshot
        $state = $list.State
        $script:ConnectedDevices = $list.Devices
        $selected = Select-MonitorDevice $list.Devices
        Set-ActiveDevice $selected
        if ($state -eq 'device' -and -not $selected) { $state = if ($script:PreferredSerial) { 'missing' } else { 'none' } }
        if ($state -eq 'none' -and $script:PreferredSerial -and $list.Others.Count -eq 0) { $state = 'missing' }
        if ($state -in 'none', 'missing') {
            $script:UsbCheckCounter++
            if ($forceBalloon -or $script:UsbCheckCounter % 5 -eq 1) { Request-UsbPhoneCheck }
            if ($script:UsbPhoneName) { $state = 'usb_no_adb' }
        } else {
            $script:UsbCheckCounter = 0
            $script:UsbPhoneName = $null
        }
        if ($state -eq 'device') { Update-DeviceReads $forceBalloon }
        Show-StateChange $state $list $forceBalloon
    } finally { $script:IsUpdating = $false }
}

function Get-StateView([string]$state, $list) {
    # What each connection state looks like: icon shape, short text, notification.
    $phone = if ($script:UsbPhoneName) { $script:UsbPhoneName } else { T "DefaultPhone" }
    switch ($state) {
        'missing'       { return @{ Icon = 'none'; Text = (T 'PinnedMissing' @($script:PreferredSerial)); Title = 'ADB Monitor'; Body = (T 'PinnedMissing' @($script:PreferredSerial)) } }
        'unauthorized'  { return @{ Icon = 'waiting'; Text = (T 'UnauthStatus'); Title = (T 'UnauthTitle'); Body = (T 'UnauthBody') } }
        'authorizing'   { return @{ Icon = 'waiting'; Text = (T 'AuthorizingStatus'); Title = ''; Body = '' } }
        'no_permission' { return @{ Icon = 'problem'; Text = (T 'NoPermStatus'); Title = (T 'NoPermStatus'); Body = (T 'NoPermBody') } }
        'recovery'      { return @{ Icon = 'waiting'; Text = (T 'RecoveryStatus'); Title = (T 'RecoveryStatus'); Body = (T 'RecoveryBody') } }
        'sideload'      { return @{ Icon = 'waiting'; Text = (T 'SideloadStatus'); Title = (T 'SideloadStatus'); Body = (T 'SideloadStateBody') } }
        'usb_no_adb'    { return @{ Icon = 'problem'; Text = (T 'UsbNoAdbStatus' @($phone)); Title = (T 'UsbNoAdbTitle' @($phone)); Body = (T 'UsbNoAdbBody') } }
        'offline'       {
            if ($list -and $list.OfflineWifi.Count) {
                return @{ Icon = 'problem'; Text = (T 'OfflineStatus'); Title = (T 'OfflineTitle'); Body = (T 'OfflineBody' @(($list.OfflineWifi[0] -replace ':\d+$', ''))) }
            }
            return @{ Icon = 'problem'; Text = (T 'OfflineStatus'); Title = (T 'OfflineTitle'); Body = (T 'OfflineUsbBody') }
        }
        default         { return @{ Icon = 'none'; Text = (T 'NoPhoneStatus'); Title = (T 'DisconnTitle'); Body = (T 'DisconnBody') } }
    }
}

function Show-StateChange([string]$state, $list, [bool]$force) {
    $previous = $script:LastState
    $changed = ($state -ne $previous)
    $script:LastState = $state
    if ($state -eq 'device') {
        $script:OfflineReads = 0
        Show-DeviceStatusText
        if ($changed -or $force) {
            $script:ConnectNotice = $true
            if ($changed) { Request-BridgeStatus $script:AutoReconnectBridge }
        }
        return
    }
    # A phone that is only changing its connection is "offline" for a moment: act at the second reading.
    $script:OfflineReads = if ($state -eq 'offline') { $script:OfflineReads + 1 } else { 0 }
    if ($script:OfflineReads -ge 2) { Repair-OfflineDevice $list }
    if (-not $changed -and -not $force) { return }
    $view = Get-StateView $state $list
    Set-TrayState $view.Icon $view.Text
    if (-not $view.Body) { return }
    if ($state -eq 'none' -and -not $force -and $previous -ne 'lost') { return }
    $icon = if ($state -eq 'none') { [System.Windows.Forms.ToolTipIcon]::None } else { [System.Windows.Forms.ToolTipIcon]::Warning }
    Show-Balloon $view.Title $view.Body $icon
}

function Repair-OfflineDevice($list) {
    # A Wi-Fi phone that left the network: only its old entry is removed, the shared adb server keeps running.
    if ($list.OfflineWifi.Count) {
        foreach ($serial in $list.OfflineWifi) {
            [void](Start-AdbAsync "disconnect:$serial" "disconnect `"$serial`"" 4000 { param($reply, $ctx) })
        }
        return
    }
    Request-AdbRestart (T 'OfflineUsbBody')
}

function Show-ConnectedNotice {
    # Shown once per connection, when the first battery reading is in (or could not be read).
    if (-not $script:ConnectNotice -or -not $script:ActiveSerial) { return }
    $script:ConnectNotice = $false
    $type = Get-AdbTransport $script:ActiveSerial
    $bat = if ($script:LastBatInfo) { " ($($script:BatteryDetailText))" } else { "" }
    Show-Balloon (T "ConnTitle" @($type)) (T "ConnBody" @($script:ActiveModel, $bat)) ([System.Windows.Forms.ToolTipIcon]::Info)
}

# --- Texts of the active phone: tooltip, menu row and panel use the same words ---
function Get-ConnectionLabel {
    if (-not $script:ActiveSerial) { return '' }
    $type = Get-AdbTransport $script:ActiveSerial
    $n = @($script:ConnectedDevices).Count
    if ($n -le 1) { return $type }
    $i = 1
    foreach ($d in $script:ConnectedDevices) { if ($d.Serial -ceq $script:ActiveSerial) { break }; $i++ }
    return "$type $i/$n"
}

function Get-PowerLabel {
    if (-not $script:LastBatInfo -or -not $script:LastBatInfo.IsCharging) { return '' }
    if ($null -eq $script:LastBatInfo.Watts) { return (T 'BatCharging') }
    return ("{0:N1} W" -f $script:LastBatInfo.Watts)
}

function Get-TrayTooltip {
    # Windows shows at most 63 characters: the model is shortened first, never the battery or the connection.
    $tail = @()
    if ($script:LastBatInfo) { $tail += "$($script:LastBatInfo.Level)%" }
    $power = Get-PowerLabel
    if ($power) { $tail += $power }
    $tail += (Get-ConnectionLabel)
    $rest = " | " + ($tail -join " | ")
    $model = $script:ActiveModel
    $room = 63 - $rest.Length
    if ($model.Length -gt $room) { $model = $model.Substring(0, [Math]::Max(1, $room - 1)) + [char]0x2026 }
    return $model + $rest
}

function Show-DeviceStatusText {
    if (-not $script:ActiveSerial) { return }
    $parts = @($script:ActiveModel)
    if ($script:LastBatInfo) {
        $parts += "$($script:LastBatInfo.Level)%"
        $power = Get-PowerLabel
        if ($power) { $parts += $(if ($null -ne $script:LastBatInfo.Watts) { T 'ChargingAt' @($power) } else { $power }) }
    }
    $parts += (Get-ConnectionLabel)
    $script:StatusText = $parts -join " $([char]0x00B7) "
    $notify.Icon = $script:TrayIcons['connected']
    Set-TrayText (Get-TrayTooltip)
}

function Set-TrayState([string]$icon, [string]$text) {
    $script:StatusText = $text
    $notify.Icon = $script:TrayIcons[$icon]
    Set-TrayText $text
}

function Set-TrayText([string]$text) {
    if ($text.Length -gt 63) { $text = $text.Substring(0, 62) + [char]0x2026 }
    $notify.Text = $text
}

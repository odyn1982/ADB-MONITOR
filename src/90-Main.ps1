# --- Start: the only part of src\ that runs something instead of defining it ---
Initialize-DataDir $PSScriptRoot $script:IsPortable
Load-MonitorConfig
if ($Language -match '^(?i)(PL|EN)$') { $script:Lang = $Language.ToUpper() }
$script:ActiveModel = T "DefaultPhone"
$script:BatteryDetailText = T 'BatNoData'
Update-BridgeStatusText $null

Initialize-TrayIcons
$notify = New-Object System.Windows.Forms.NotifyIcon
$notify.Icon = $script:TrayIcons['none']
$notify.ContextMenuStrip = New-TrayMenu
$notify.Visible = $true
Set-TrayState 'none' (T "TrayStarting")
$notify.Add_MouseClick({ param($s, $e) if ($e.Button -eq 'Left') { Show-Panel } })

# Device list every 3 s (every 10 s while "adb track-devices" reports changes by itself)
$timer = New-Object System.Windows.Forms.Timer
$timer.Interval = 3000
$timer.Add_Tick({ Invoke-DeviceProbe })
# Background jobs, external programs, crash watcher
$script:BgTimer = New-Object System.Windows.Forms.Timer
$script:BgTimer.Interval = 1500
$script:BgTimer.Add_Tick({ Invoke-BackgroundPoll })
# Results of questions sent to the phone and to the network
$script:AsyncTimer = New-Object System.Windows.Forms.Timer
$script:AsyncTimer.Interval = 100
$script:AsyncTimer.Add_Tick({ Invoke-AsyncPump })

$onError = [Threading.ThreadExceptionEventHandler] { param($s, $e) Write-UnexpectedError $e.Exception }
$onSessionEnd = [Microsoft.Win32.SessionEndingEventHandler] { param($s, $e) Close-ForSessionEnd }
$onPower = [Microsoft.Win32.PowerModeChangedEventHandler] { param($s, $e) if ($e.Mode -eq 'Resume') { Resume-AfterSleep } }

try {
    [System.Windows.Forms.Application]::add_ThreadException($onError)
    [Microsoft.Win32.SystemEvents]::add_SessionEnding($onSessionEnd)
    [Microsoft.Win32.SystemEvents]::add_PowerModeChanged($onPower)
    Read-ChargeRecovery
    if (-not (Find-Adb)) { Write-AppLog 'adb.exe not found at start' }
    foreach ($t in $timer, $script:BgTimer, $script:AsyncTimer) { $t.Start() }
    Invoke-DeviceProbe
    if ($UpdateReady -match '^Local\\ADBMonitorReady_[a-f0-9]{32}$') {
        # Only a dispatched callback can confirm that Windows is processing events.
        Start-DelayedCall 'update-ready' 100 {
            try {
                Initialize-Panel
                Update-MenuItems $notify.ContextMenuStrip $script:TrayLayout $false
                if ($script:PanelForm.IsDisposed -or -not $notify.ContextMenuStrip.Items.Count) { throw 'Startup check failed' }
                $signal = [Threading.EventWaitHandle]::OpenExisting($UpdateReady)
                try { [void]$signal.Set() } finally { $signal.Dispose() }
            } catch { Write-AppLog 'Update startup' $_; [Windows.Forms.Application]::Exit() }
        }
    } elseif (Test-Path -LiteralPath (Join-Path $PSScriptRoot '.adb-monitor-update')) {
        Show-Balloon 'ADB Monitor' (T 'UpdateInterrupted') ([Windows.Forms.ToolTipIcon]::Warning)
    }
    [void](Start-DelayedCall 'start-notices' 1500 { Initialize-Panel; Show-StartNotices })
    [System.Windows.Forms.Application]::Run()
} catch {
    Write-AppLog 'Main loop' $_
    throw
} finally {
    # SystemEvents is static: without this the process could stay alive after "Exit".
    [System.Windows.Forms.Application]::remove_ThreadException($onError)
    [Microsoft.Win32.SystemEvents]::remove_SessionEnding($onSessionEnd)
    [Microsoft.Win32.SystemEvents]::remove_PowerModeChanged($onPower)
    $notify.Visible = $false
    foreach ($item in $timer, $script:BgTimer, $script:AsyncTimer, $notify.ContextMenuStrip, $notify) { if ($item) { try { $item.Dispose() } catch { Write-AppLog 'Cleanup' $_ } } }
    foreach ($icon in $script:TrayIcons.Values) { $icon.Dispose() }
    if ($script:AppWindowIcon) { $script:AppWindowIcon.Dispose() }
    Remove-AppTheme
    try { $mutex.ReleaseMutex() } catch { Write-AppLog 'Mutex' $_ }
    $mutex.Dispose()
}

# --- Start, sleep and end of the Windows session ---
function Show-StartNotices {
    # At most one window: first what went wrong with the settings, then one question about updates.
    if ($script:MigrationFailed) { Show-Balloon 'ADB Monitor' (T 'RecoveryDamaged') ([Windows.Forms.ToolTipIcon]::Warning) }
    if ($script:ConfigDamaged) { Show-Balloon 'ADB Monitor' (T 'ConfigDamagedBody' @("$($script:MonitorConfigFile).damaged")) ([System.Windows.Forms.ToolTipIcon]::Warning) }
    if ($script:FirstRun) { Save-MonitorConfig; Show-Panel }
    Request-RecoveryNotice
    if ($script:UpdateCheckMode -ne 'ask' -or $script:DialogDepth -gt 0) { return }
    $choice = Show-ChoiceDialog (T 'ConsentTitle') (T 'ConsentBody') @(@{ Id = 'weekly'; Text = (T 'ConsentYes'); Kind = 'Primary' }, @{ Id = 'off'; Text = (T 'ConsentNo') }) ''
    # Closed with the X: no answer, so it is asked again at the next start.
    if ($choice) { Set-UpdateConsent ($choice -eq 'weekly') }
}

function Suspend-DeviceReads {
    $script:Generation++
    $script:LastState = 'retry'
    Set-BatteryDisplay $null
    Stop-AdbReads
    Stop-AsyncCalls 'plug'
    Stop-AsyncCalls 'plugtest'
    $script:ChargeLimitNotified = $false
    $script:LastBatteryCheck = [DateTime]::MinValue
}

function Resume-AfterSleep {
    # Everything measured before the sleep is old: read it again, without counting old failures.
    $script:ProbeFailures = 0
    Suspend-DeviceReads
    Stop-DeviceTracker
    $script:TrackerLastStart = [DateTime]::MinValue
    [void](Start-DelayedCall 'resume' 2000 { Request-StatusRefresh $false })
}

function Close-ForSessionEnd {
    # Windows gives a program about 5 seconds: give charging back first (3 s at most), without any window.
    if ($script:ExitRequested -or $script:SessionEnding) { return }
    # Another program may still stop the shutdown and Windows does not tell. If this program is alive a minute later, it goes on.
    $script:SessionEnding = $true
    Suspend-DeviceReads
    [void](Start-DelayedCall 'session-end' 60000 {
        $script:SessionEnding = $false
        Write-AppLog 'Windows did not close the program: monitoring goes on'
        $script:TrackerLastStart = [DateTime]::MinValue
        Request-StatusRefresh $false
    })
    $watch = [Diagnostics.Stopwatch]::StartNew()
    foreach ($serial in @($script:Recovery.Keys)) {
        $left = 3000 - $watch.ElapsedMilliseconds
        if ($left -lt 300) { Write-AppLog 'Session end: charging recovery stays for the next start'; break }
        try { if (Resume-ChargingQuietly $serial ([int]$left)) { Complete-ResumeCharging $serial } } catch { Write-AppLog 'Session end' $_ }
    }
    foreach ($step in { Stop-DeviceTracker }, { Stop-CrashWatcher }, { if ($script:LogcatProcess) { Stop-LiveLogcat $true } }) { try { & $step } catch { Write-AppLog 'Session end' $_ } }
}

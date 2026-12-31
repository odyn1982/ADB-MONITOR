# --- scrcpy: version check, recording with audio, camera, separate app window, OTG ---
function Get-ScrcpyVersion {
    if (-not $script:ScrcpyPath) { return $null }
    if ($script:ScrcpyVersionFor -eq $script:ScrcpyPath -and $script:ScrcpyVersion) { return $script:ScrcpyVersion }
    $r = Invoke-ToolCapture $script:ScrcpyPath "--version" 8000
    $v = $null
    if ($r.Text -match 'scrcpy\s+v?(\d+\.\d+(?:\.\d+)?)') {
        try { $v = ConvertTo-Version4 $matches[1] } catch { $v = $null }
    }
    $script:ScrcpyVersion = $v
    $script:ScrcpyVersionFor = $script:ScrcpyPath
    return $v
}

function Test-ScrcpyAtLeast([string]$minVersion) {
    $v = Get-ScrcpyVersion
    if (-not $v) { return $true }   # unknown version: let scrcpy itself report problems
    if ($v -ge (ConvertTo-Version4 $minVersion)) { return $true }
    Show-Balloon (T "ScrcpyErrTitle") (T "ScrcpyTooOld" @($minVersion, ($v.ToString()))) ([System.Windows.Forms.ToolTipIcon]::Warning)
    return $false
}

function Test-AndroidAtLeast([int]$sdk, [string]$label) {
    if ($script:DeviceCaps -and $script:DeviceCaps.Sdk -gt 0 -and $script:DeviceCaps.Sdk -lt $sdk) {
        Show-Balloon "scrcpy" (T "NeedAndroid" @($label)) ([System.Windows.Forms.ToolTipIcon]::Warning)
        return $false
    }
    return $true
}

# --- Starting scrcpy. Every start is watched: a failure is shown with its reason. ---
function Get-ScrcpyRecordPath([string]$extension) {
    return (Join-Path (Get-ResultsDirectory) ("ScrcpyRec_$(Get-SafeFileName $script:ActiveModel)_" + (Get-Date).ToString("yyyy-MM-dd_HH-mm-ss") + $extension))
}

function Start-ScrcpyRun([string]$kind, [string]$arguments, [hashtable]$info) {
    try {
        $info.Serial = $script:ActiveSerial
        [void](Start-ToolRun $kind $script:ScrcpyPath "-s `"$($script:ActiveSerial)`" $arguments".Trim() $info)
        return $true
    } catch {
        Write-AppLog "scrcpy $kind" $_
        Show-Balloon (T "ScrcpyErrTitle") $_.Exception.Message ([System.Windows.Forms.ToolTipIcon]::Error)
        return $false
    }
}

function Start-ScrcpyProfile([string]$mode) {
    if (-not (Get-RequiredSerial 'scrcpy') -or -not (Find-Scrcpy)) { return }
    switch ($mode) {
        "screenoff" { [void](Start-ScrcpyRun 'mirror' '--turn-screen-off --stay-awake' @{ HasWindow = $true }) }
        "wifi"      { [void](Start-ScrcpyRun 'mirror' '-m 1024 -b 2M --max-fps=30' @{ HasWindow = $true }) }
        "record"    {
            $file = Get-ScrcpyRecordPath '.mp4'
            if (Start-ScrcpyRun 'scrcpyrec' "--record=`"$file`"" @{ HasWindow = $true; File = $file; Name = (Split-Path $file -Leaf) }) {
                Show-Balloon (T "ScrcpyRecStartTitle") (T "ScrcpyRecStartBody" @((Split-Path $file -Leaf))) ([System.Windows.Forms.ToolTipIcon]::Info)
            }
        }
        default     { [void](Start-ScrcpyRun 'mirror' '' @{ HasWindow = $true }) }
    }
}

function Get-AudioRecording { return ($script:ToolRuns | Where-Object { $_.Kind -eq 'scrcpyrec' -and -not $_.HasWindow } | Select-Object -First 1) }

function Start-ScrcpyExtra([string]$mode) {
    if ($mode -eq "audiorec" -and (Get-AudioRecording)) { Stop-ToolRun (Get-AudioRecording); return }
    if (-not (Get-RequiredSerial 'scrcpy') -or -not (Find-Scrcpy)) { return }
    switch ($mode) {
        "audiorec"   { Start-AudioRecording }
        "camera"     {
            if ((Test-ScrcpyAtLeast "2.2") -and (Test-AndroidAtLeast 31 "Android 12")) { [void](Start-ScrcpyRun 'mirror' '--video-source=camera --no-audio' @{ HasWindow = $true }) }
        }
        "newdisplay" { Start-VirtualDisplay }
        "otg"        { Start-ScrcpyOtg }
    }
}

function Start-AudioRecording {
    if (-not (Test-ScrcpyAtLeast "2.0")) { return }
    $v = Get-ScrcpyVersion
    $noWindow = if ($v -and $v -lt (ConvertTo-Version4 "2.5")) { "--no-display" } else { "--no-playback" }
    $audio = if ($script:DeviceCaps -and $script:DeviceCaps.Sdk -gt 0 -and $script:DeviceCaps.Sdk -lt 30) { " --no-audio" } else { "" }
    # MKV stays playable even when the recording is stopped abruptly
    $file = Get-ScrcpyRecordPath '.mkv'
    if (Start-ScrcpyRun 'scrcpyrec' "$noWindow --record=`"$file`" --record-format=mkv$audio" @{ File = $file; Name = (Split-Path $file -Leaf) }) {
        Show-Balloon (T "ScrcpyRecStartTitle") (T "ScrcpyAudioRecStarted" @((Split-Path $file -Leaf))) ([System.Windows.Forms.ToolTipIcon]::Info)
    }
}

function Start-VirtualDisplay {
    if (-not (Test-ScrcpyAtLeast "3.0") -or -not (Test-AndroidAtLeast 29 "Android 10")) { return }
    $pkg = Show-CommandInputDialog (T "ScrcpyNewDispTitle") (T "ScrcpyNewDispPrompt") "" { param($text) if ($text -and $text -notmatch '^[A-Za-z0-9_.]+$') { T "PhoneValueInvalid" } }
    if ($null -eq $pkg) { return }
    $extra = if ($pkg) { " --start-app=$pkg" } else { "" }
    [void](Start-ScrcpyRun 'mirror' "--new-display$extra" @{ HasWindow = $true })
}

function Start-ScrcpyOtg {
    $serial = $script:ActiveSerial
    if (-not (Test-ScrcpyAtLeast "1.24")) { return }
    if ((Get-AdbTransport $serial) -ne 'USB') { Show-Balloon "scrcpy OTG" (T "OtgUsbOnly") ([System.Windows.Forms.ToolTipIcon]::Warning); return }
    if (Test-JobsRunning) { Show-BusyMessage; return }
    if (-not (Confirm-SafeAction (T "OtgConfirm") "scrcpy OTG")) { return }
    # OTG needs exclusive USB access: everything that talks to adb pauses until scrcpy closes
    Stop-AdbReads
    Stop-DeviceTracker
    Stop-CrashWatcher
    [void](Invoke-AdbUtf8 "kill-server" 4000)
    try { $script:OtgProcess = Start-HiddenTool $script:ScrcpyPath "--otg -s `"$serial`"" }
    catch {
        Write-AppLog 'scrcpy OTG' $_
        Show-Balloon (T "ScrcpyErrTitle") $_.Exception.Message ([System.Windows.Forms.ToolTipIcon]::Error)
        Request-StatusRefresh $false
        return
    }
    Set-TrayState 'waiting' (T "OtgTray")
    Show-Balloon "scrcpy OTG" (T "OtgStarted") ([System.Windows.Forms.ToolTipIcon]::Info)
}

function Complete-OtgSession {
    $p = $script:OtgProcess
    $script:OtgProcess = $null
    $p.Dispose()
    $script:TrackerLastStart = [DateTime]::MinValue
    $script:LastState = "retry"
    Show-Balloon "scrcpy OTG" (T "OtgEnded") ([System.Windows.Forms.ToolTipIcon]::Info)
    [void](Start-AdbAsync 'restart2' 'start-server' 8000 { param($reply, $ctx) Request-StatusRefresh $false })
}

# --- What happened when scrcpy ended ---
function Get-ScrcpyFailure($run) {
    # Empty when scrcpy ended normally or the user stopped it. Exit code 2: the phone was disconnected.
    if ($run.Cancelled -or $run.ExitCode -eq 0) { return '' }
    if ($run.ExitCode -eq 2 -and ((Get-Date) - $run.Started).TotalSeconds -gt 5) { return (T 'ScrcpyLost') }
    $all = "$($run.ErrText)`n$($run.OutText)"
    $errors = @(($all -split "`r?`n") | Where-Object { $_ -match 'ERROR' })
    $reason = if ($errors.Count) { Get-LastLine $errors[-1] } else { Get-LastLine $all }
    if (-not $reason) { $reason = "code $($run.ExitCode)" }
    $hint = if ($all -match '(?i)could not find any adb device|device .* not found|unauthorized|disconnected') { T 'ScrcpyHintPhone' }
        elseif ($all -match '(?i)encoder|MediaCodec') { T 'ScrcpyHintEncoder' } else { T 'ScrcpyHintOther' }
    return "$reason $hint"
}

function Complete-MirrorRun($run) {
    $problem = Get-ScrcpyFailure $run
    if ($problem) { Write-AppLog "scrcpy ended with code $($run.ExitCode)"; Complete-Job (T 'ScrcpyErrTitle') (T 'ScrcpyMirrorFail' @($problem)) 'error' }
}

function Complete-ScrcpyRecording($run) {
    $problem = Get-ScrcpyFailure $run
    $size = if ([IO.File]::Exists($run.File)) { [IO.FileInfo]::new($run.File).Length } else { 0 }
    if ($size -gt 1024) {
        # Ended by force: an MP4 file may miss its end and not play.
        if ($run.Killed -and $run.File -like '*.mp4') { $problem = T 'RecCutShort' }
        $body = T "RecSavedBody" @((Split-Path $run.File -Leaf), (Format-FileSize $size))
        if ($problem) { Complete-Job (T "RecSavedTitle") "$body $problem" 'warn' $run.File } else { Complete-Job (T "RecSavedTitle") $body 'ok' $run.File }
        return
    }
    Remove-FileQuiet @($run.File)
    Complete-Job (T "ScrcpyErrTitle") $(if ($problem) { T 'ScrcpyRecFail' @($problem) } else { T "ScrcpyRecEmpty" }) 'error'
}

# --- gnirehtet: the phone uses the computer's internet over USB (reverse tethering) ---
function Switch-Gnirehtet {
    if ($script:GnirehtetProcess) { Stop-Gnirehtet $true; return }
    $serial = Get-RequiredSerial 'gnirehtet'
    if (-not $serial) { return }
    if (-not (Find-Gnirehtet)) {
        $script:GnirehtetPath = Select-ExeManual (T "SelectGnirTitle") "gnirehtet.exe|gnirehtet.exe" $script:GnirehtetConfigFile
        if (-not $script:GnirehtetPath) { return }
    }
    $dir = Split-Path -Parent $script:GnirehtetPath
    if (-not (Test-Path -LiteralPath (Join-Path $dir "gnirehtet.apk"))) { Show-Balloon "gnirehtet" (T "GnirNoApk") ([System.Windows.Forms.ToolTipIcon]::Warning); return }
    try {
        $script:GnirehtetSerial = $serial
        $script:GnirehtetStarted = Get-Date
        $script:GnirehtetProcess = Start-HiddenTool $script:GnirehtetPath "run `"$serial`"" $dir
        Show-Balloon "gnirehtet" (T "GnirStarted") ([System.Windows.Forms.ToolTipIcon]::Info)
    } catch {
        Write-AppLog "gnirehtet start" $_
        Show-Balloon "gnirehtet" $_.Exception.Message ([System.Windows.Forms.ToolTipIcon]::Error)
        $script:GnirehtetProcess = $null
    }
}

function Stop-Gnirehtet([bool]$notifyUser = $false) {
    if (-not $script:GnirehtetProcess) { return }
    $p = $script:GnirehtetProcess
    $script:GnirehtetProcess = $null
    $ok = $false
    try {
        if (-not $p.HasExited) { $p.Kill() }
        $ok = $p.WaitForExit(1500)
    } catch { Write-AppLog 'Stop gnirehtet' $_ }
    if ($ok) { $p.Dispose() } else { $script:GnirehtetProcess = $p }
    if ($ok -and $script:GnirehtetSerial -and $script:GnirehtetPath) {
        $reply = Invoke-ToolCapture $script:GnirehtetPath "stop `"$($script:GnirehtetSerial)`"" 8000 (Split-Path -Parent $script:GnirehtetPath)
        $ok = ($null -ne $reply.ExitCode -and $reply.ExitCode -eq 0 -and $reply.Text -notmatch 'ERROR|failed|denied|offline')
    } else { $ok = $false }
    if ($notifyUser) {
        if ($ok) { Complete-Job 'gnirehtet' (T 'GnirStopped') 'ok' '' $script:GnirehtetSerial }
        else { Complete-Job 'gnirehtet' (T 'LinkStopUnknown') 'warn' '' $script:GnirehtetSerial }
    }
}

# --- Watching external programs that may end by themselves ---
function Update-ExternalTools {
    Update-ToolRuns
    if ($script:GnirehtetProcess -and $script:GnirehtetProcess.HasExited) {
        $script:GnirehtetProcess.Dispose()
        $script:GnirehtetProcess = $null
        Complete-Job 'gnirehtet' (T 'LinkStopUnknown') 'warn' '' $script:GnirehtetSerial
    }
    if ($script:OtgProcess -and $script:OtgProcess.HasExited) { Complete-OtgSession }
}

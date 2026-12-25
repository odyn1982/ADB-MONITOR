# --- Event logs & bug reports (logcat / dmesg / bugreport) ---
function Get-LogDirectory {
    # Keep using a log folder that already exists (ADB_Logi / ADB_Logs) so switching language does not split logs
    $root = Get-ResultsDirectory
    $dir = Join-Path $root (T "LogFolderName")
    if (Test-Path -LiteralPath $dir) { return $dir }
    foreach ($lang in 'PL', 'EN') {
        $other = Join-Path $root $script:Strings[$lang]["LogFolderName"]
        if (Test-Path -LiteralPath $other) { return $other }
    }
    New-Item -ItemType Directory -Path $dir -Force | Out-Null
    return $dir
}

function Get-SafeFileName([string]$name) {
    $clean = ($name -replace '[^a-zA-Z0-9._-]', '_').Trim('_')
    if (-not $clean) { return "Android" }
    return $clean
}

function Get-LogFilePath([string]$prefix, [string]$extension = '.txt') {
    return (Join-Path (Get-LogDirectory) ("${prefix}_$(Get-SafeFileName $script:ActiveModel)_" + (Get-Date).ToString("yyyy-MM-dd_HH-mm-ss") + $extension))
}

function Format-FileSize([long]$bytes) {
    if ($bytes -ge 1MB) { return ("{0:N2} MB" -f ($bytes / 1MB)) }
    if ($bytes -ge 1KB) { return ("{0:N1} KB" -f ($bytes / 1KB)) }
    return "$bytes B"
}

function Get-DeviceLogHeader([string]$serial, [string]$logTitle) {
    $propCmd = 'echo MFR=$(getprop ro.product.manufacturer); echo MOD=$(getprop ro.product.model); echo DEV=$(getprop ro.product.device); echo REL=$(getprop ro.build.version.release); echo SDK=$(getprop ro.build.version.sdk); echo SEC=$(getprop ro.build.version.security_patch); echo BLD=$(getprop ro.build.display.id); echo FPR=$(getprop ro.build.fingerprint); echo KRN=$(uname -a)'
    $res = Invoke-AdbUtf8 "-s `"$serial`" shell `"$propCmd`"" 5000
    $raw = if ($res.Output) { $res.Output } else { "" }

    $getVal = {
        param([string]$key)
        if ($raw -match "(?m)^$key=(.*)$") { return $matches[1].Trim() }
        return "-"
    }

    $mfr = & $getVal "MFR"
    $mod = & $getVal "MOD"
    $dev = & $getVal "DEV"
    $rel = & $getVal "REL"
    $sdk = & $getVal "SDK"
    $sec = & $getVal "SEC"
    $bld = & $getVal "BLD"
    $fpr = & $getVal "FPR"
    $krn = & $getVal "KRN"
    $now = (Get-Date).ToString("yyyy-MM-dd HH:mm:ss")

    $lines = @(
        "================================================================",
        "  ADB Monitor v$($script:AppVersion) - $logTitle",
        "================================================================",
        "$(T 'HdrDate'): $now",
        "$(T 'HdrDevice'): $mfr $mod ($dev)",
        "$(T 'HdrSerial'): $serial",
        "$(T 'HdrAndroid'): $rel (API $sdk)",
        "$(T 'HdrSecPatch'): $sec",
        "$(T 'HdrBuild'): $bld",
        "$(T 'HdrFingerprint'): $fpr",
        "$(T 'HdrKernel'): $krn",
        "================================================================",
        ""
    )
    return ($lines -join "`r`n")
}

function Show-SavedLogInExplorer([string]$filePath) {
    try { Start-Process "explorer.exe" -ArgumentList "/select,`"$filePath`"" } catch { Write-AppLog 'Open folder' $_ }
}

function Complete-LogSave([string]$title, [string]$file, [string]$text) {
    # Writes the log, puts it in the job history and shows it in its folder.
    [System.IO.File]::WriteAllText($file, $text, (New-Object System.Text.UTF8Encoding($false)))
    $size = Format-FileSize ([IO.FileInfo]::new($file).Length)
    Complete-Job $title (T "LogcatSavedBody" @((Split-Path $file -Leaf), $size, (Split-Path (Split-Path $file -Parent) -Leaf))) 'ok' $file
    Show-SavedLogInExplorer $file
}

function Read-LogcatText([string]$serial, [bool]$errorsOnly) {
    # The second command is for older phones that do not know all the buffers.
    $commands = if ($errorsOnly) { @('logcat -b main -b system -b crash -d -v threadtime *:E', 'logcat -d -v threadtime *:E') }
        else { @('logcat -b all -d -v threadtime', 'logcat -d -v threadtime') }
    foreach ($c in $commands) {
        $res = Invoke-AdbUtf8 "-s `"$serial`" $c" 25000
        if ($res.TimedOut) { throw (T "LogcatTimeout") }
        if ($res.Cancelled) { throw (T 'OperationStopped') }
        if ($res.Success -or $res.Output) { return $res.Output }
    }
    throw (Format-ShortText $res.Error)
}

function Save-LogcatSnapshot([bool]$errorsOnly = $false) {
    $serial = Get-RequiredSerial (T "LogcatTitle")
    if (-not $serial) { return }
    try {
        $file = Get-LogFilePath $(if ($errorsOnly) { T "LogcatPrefixErr" } else { "Logcat" })
        $text = Invoke-NamedOperation (T "LogcatFetching") {
            $header = Get-DeviceLogHeader $serial $(if ($errorsOnly) { T "LogcatLblErr" } else { T "LogcatLblAll" })
            $body = Read-LogcatText $serial $errorsOnly
            $header + $(if ($body) { $body } else { T "LogcatEmpty" })
        }
        Complete-LogSave (T "LogcatSavedTitle") $file $text
    } catch {
        Write-AppLog 'Save logcat' $_
        Complete-Job (T "LogcatErrTitle") $_.Exception.Message 'error'
    }
}

# --- Live log written to a file until the user stops it ---
function Toggle-LiveLogcat {
    if ($script:LogcatProcess) { Stop-LiveLogcat $false; return }
    $serial = Get-RequiredSerial (T "LiveLogTitle")
    if (-not $serial) { return }
    try {
        $id = [guid]::NewGuid().ToString('N')
        $raw = Join-Path $env:TEMP "adb_monitor_logcat_$id.raw"
        $err = Join-Path $env:TEMP "adb_monitor_logcat_$id.err"
        $final = Get-LogFilePath 'Logcat_Live'
        $header = Get-DeviceLogHeader $serial (T "LiveLogHdr")
        # The log buffer on the phone is not cleared: other tools may still need it.
        $script:LogcatProcess    = Start-Process -FilePath $script:AdbPath -ArgumentList "-s `"$serial`" logcat -T 1 -v threadtime" -RedirectStandardOutput $raw -RedirectStandardError $err -WindowStyle Hidden -PassThru
        $script:LogcatRawFile    = $raw
        $script:LogcatErrFile    = $err
        $script:LogcatFinalFile  = $final
        $script:LogcatHeaderText = $header
        $script:LogcatStarted    = Get-Date
        Show-Balloon (T "LiveLogStartedTitle") (T "LiveLogStartedBody") ([System.Windows.Forms.ToolTipIcon]::Info)
    } catch {
        Write-AppLog 'Live log' $_
        Show-Balloon (T "LiveLogErrTitle") $_.Exception.Message ([System.Windows.Forms.ToolTipIcon]::Error)
    }
}

function Join-LogFile([string]$rawFile, [string]$headerText, [string]$finalFile) {
    # Header + raw data into a .part file; the final name appears only when the size is right.
    if (-not $rawFile -or -not [IO.File]::Exists($rawFile) -or [IO.FileInfo]::new($rawFile).Length -eq 0) { throw (T 'NotVerified') }
    $part = "$finalFile.$([guid]::NewGuid().ToString('N')).part"
    $header = (New-Object System.Text.UTF8Encoding($false)).GetBytes([string]$headerText)
    try {
        $out = [IO.File]::Open($part, [IO.FileMode]::CreateNew)
        try {
            $out.Write($header, 0, $header.Length)
            $in = [IO.File]::OpenRead($rawFile)
            try { $in.CopyTo($out) } finally { $in.Dispose() }
        } finally { $out.Dispose() }
        if ([IO.FileInfo]::new($part).Length -ne [IO.FileInfo]::new($rawFile).Length + $header.Length) { throw (T 'NotVerified') }
        [IO.File]::Move($part, $finalFile)
    } finally { Remove-FileQuiet @($part) }
}

function Stop-LiveLogcat([bool]$autoStopped = $false) {
    $raw = $script:LogcatRawFile
    $final = $script:LogcatFinalFile
    $errFile = $script:LogcatErrFile
    $header = $script:LogcatHeaderText
    Stop-ToolProcess $script:LogcatProcess
    foreach ($name in 'Process', 'RawFile', 'ErrFile', 'FinalFile', 'HeaderText', 'Started') { Set-Variable -Name "Logcat$name" -Value $null -Scope Script }
    try {
        Join-LogFile $raw $header $final
        Remove-FileQuiet @($raw)
        $body = @((Split-Path $final -Leaf), (Format-FileSize ([IO.FileInfo]::new($final).Length)), (Split-Path (Split-Path $final -Parent) -Leaf))
        if ($autoStopped) { Complete-Job (T "LiveLogStoppedTitle") (T "LiveLogStoppedBody" $body) 'warn' $final; return }
        Complete-Job (T "LiveLogSavedTitle") (T "LogcatSavedBody" $body) 'ok' $final
        Show-SavedLogInExplorer $final
    } catch {
        # The only copy of the data stays in the temporary folder.
        Write-AppLog "Live log retained: $raw" $_
        Complete-Job (T "LiveLogSaveErrTitle") (T "RecoveryLog" @($raw)) 'error' $raw
    } finally { Remove-FileQuiet @($errFile) }
}

# --- Kernel log and the full bug report ---
function Read-DmesgText([string]$serial) {
    # Empty when Android refuses: usually only a rooted phone gives this log.
    # A real log is long and may contain the same words, so only errors and very short answers are searched.
    $refused = 'Operation not permitted|Permission denied|klogctl|not found|inaccessible'
    foreach ($c in 'shell dmesg', 'shell "su -c dmesg"') {
        $res = Invoke-AdbUtf8 "-s `"$serial`" $c" 15000
        $out = [string]$res.Output
        $answer = [string]$res.Error + $(if ($out.Length -lt 400) { " $out" })
        if ($out.Trim() -and $answer -notmatch $refused) { return $out }
    }
    return ''
}

function Save-DmesgLog {
    $serial = Get-RequiredSerial (T "DmesgTitle")
    if (-not $serial) { return }
    try {
        $text = Invoke-NamedOperation (T "DmesgFetching") { Read-DmesgText $serial }
        if (-not $text) { Complete-Job (T "DmesgDeniedTitle") (T "DmesgDeniedBody") 'warn'; return }
        Complete-LogSave (T "DmesgSavedTitle") (Get-LogFilePath 'Dmesg') ((Get-DeviceLogHeader $serial (T "DmesgHdr")) + $text)
    } catch {
        Write-AppLog 'Save dmesg' $_
        Complete-Job (T "DmesgErrTitle") $_.Exception.Message 'error'
    }
}

function Start-Bugreport {
    if (@($script:ToolRuns | Where-Object { $_.Kind -eq 'bugreport' }).Count) { Show-Balloon (T "BugTitle") (T "BugBusyBody") ([System.Windows.Forms.ToolTipIcon]::Info); return }
    $serial = Get-RequiredSerial (T "BugTitle")
    if (-not $serial) { return }
    try {
        $zip = Get-LogFilePath 'Bugreport' '.zip'
        [void](Start-ToolRun 'bugreport' $script:AdbPath "-s `"$serial`" bugreport `"$zip`"" @{ Serial = $serial; File = $zip; Name = $script:ActiveModel })
        Show-Balloon (T "BugStartTitle") (T "BugStartBody") ([System.Windows.Forms.ToolTipIcon]::Info)
    } catch {
        Write-AppLog 'Bug report' $_
        Show-Balloon (T "BugErrTitle") $_.Exception.Message ([System.Windows.Forms.ToolTipIcon]::Error)
    }
}

function Complete-Bugreport($run) {
    $size = if ([IO.File]::Exists($run.File)) { [IO.FileInfo]::new($run.File).Length } else { 0 }
    if (-not $run.Cancelled -and $run.ExitCode -eq 0 -and $size -gt 1024) {
        Complete-Job (T "BugReadyTitle") (T "BugReadyBody" @((Split-Path $run.File -Leaf), (Format-FileSize $size), (Split-Path (Split-Path $run.File -Parent) -Leaf))) 'ok' $run.File
        Show-SavedLogInExplorer $run.File
        return
    }
    Remove-FileQuiet @($run.File)
    if ($run.Cancelled) { Complete-Job (T 'JobStopped' @((Get-JobName 'bugreport'))) $run.Name 'stopped'; return }
    $why = Get-LastLine $run.ErrText
    Complete-Job (T "BugFailTitle") $(if ($why) { $why } else { T "BugFailDefault" }) 'error'
}

function Check-BackgroundLogs {
    # Live log and phone recording may end by themselves (phone unplugged, time limit).
    if ($script:LogcatProcess -and $script:LogcatProcess.HasExited) { Stop-LiveLogcat $true }
    if ($script:ScreenRecProcess -and $script:ScreenRecProcess.HasExited) { Stop-ScreenRecord $true }
}

function Open-LogsFolder {
    try { Start-Process "explorer.exe" -ArgumentList "`"$(Get-LogDirectory)`"" }
    catch {
        Write-AppLog 'Open log folder' $_
        Show-Balloon (T "LogDirErrTitle") $_.Exception.Message ([System.Windows.Forms.ToolTipIcon]::Error)
    }
}

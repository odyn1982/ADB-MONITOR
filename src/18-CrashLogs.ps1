# --- Live crash notifications (logcat -b crash, no root needed) ---
function Get-CrashEventsFromText([string]$text) {
    $events = New-Object System.Collections.Generic.List[object]
    $cur = $null
    foreach ($raw in ([string]$text -split "`r?`n")) {
        $msg = $raw
        # threadtime: "12-06 20:00:00.000  1234  1234 E AndroidRuntime: FATAL EXCEPTION: main"
        if ($raw -match '^\d\d-\d\d\s+\S+\s+\d+\s+\d+\s+[VDIWEFA]\s+[^:]*?\s*:\s?(.*)$') { $msg = $matches[1] }
        $msg = $msg.TrimEnd()
        if ($msg -match '^FATAL EXCEPTION:') {
            $cur = @{ Kind = "Java"; Package = ""; Summary = "" }
            $events.Add($cur)
            continue
        }
        if ($msg -match '^Fatal signal \d+ \((\w+)\).*?pid \d+ \(([^)]+)\)') {
            $cur = @{ Kind = "Native"; Package = $matches[2]; Summary = $matches[1] }
            $events.Add($cur)
            continue
        }
        if ($msg -match '>>> (\S+) <<<') {
            if (-not $cur -or $cur.Kind -ne "Native" -or ($cur.Package -and $cur.Package -ne $matches[1])) {
                $cur = @{ Kind = "Native"; Package = $matches[1]; Summary = "" }
                $events.Add($cur)
            } elseif (-not $cur.Package) {
                $cur.Package = $matches[1]
            }
            continue
        }
        if (-not $cur) { continue }
        if ($cur.Kind -eq "Java") {
            if (-not $cur.Package -and $msg -match '^Process: ([^,\s]+), PID') { $cur.Package = $matches[1]; continue }
            if (-not $cur.Summary -and $msg -match '^([A-Za-z_][\w.$]*(?:Exception|Error)\b.*)$') {
                $s = $matches[1]
                if ($s.Length -gt 160) { $s = $s.Substring(0, 160) + "..." }
                $cur.Summary = $s
            }
        } elseif ($cur.Kind -eq "Native" -and -not $cur.Summary -and $msg -match '^signal \d+ \((\w+)\)') {
            $cur.Summary = $matches[1]
        }
    }
    # One notification per app and kind
    $seen = @{}
    $out = @()
    foreach ($ev in $events) {
        if (-not $ev.Package) { continue }
        $k = $ev.Kind + "|" + $ev.Package
        if ($seen.ContainsKey($k)) { continue }
        $seen[$k] = $true
        $out += $ev
    }
    return $out
}

function Stop-CrashWatcher {
    $p = $script:CrashProc
    $script:CrashProc = $null
    Stop-ToolProcess $p
    Remove-FileQuiet @($script:CrashOut, $script:CrashErr)
    $script:CrashOut = $null
    $script:CrashErr = $null
    $script:CrashBuffer = ""
    $script:CrashSerial = $null
}

function Start-CrashWatcher([string]$serial) {
    Stop-CrashWatcher
    try {
        $id = [guid]::NewGuid().ToString("N")
        $script:CrashOut = Join-Path $env:TEMP "adb_monitor_crash_$id.out"
        $script:CrashErr = Join-Path $env:TEMP "adb_monitor_crash_$id.err"
        $script:CrashOffset = 0
        $script:CrashSerial = $serial
        $script:CrashDecoder = [Text.Encoding]::UTF8.GetDecoder()
        $script:CrashStart = Get-Date
        $script:CrashProc = Start-Process -FilePath $script:AdbPath -ArgumentList "-s `"$serial`" logcat -b crash -v threadtime -T 1" -RedirectStandardOutput $script:CrashOut -RedirectStandardError $script:CrashErr -WindowStyle Hidden -PassThru
        if ($script:CrashProc) { $null = $script:CrashProc.Handle }
    } catch {
        Write-AppLog "Start-CrashWatcher" $_
        $script:CrashProc = $null
    }
}

function Update-CrashWatcher {
    $serial = $script:ActiveSerial
    if (-not $script:CrashWatchEnabled -or -not $serial -or (Test-MonitorPaused) -or $script:ProbeFailures) {
        if ($script:CrashProc) { Stop-CrashWatcher }
        return
    }
    if (-not $script:CrashProc -or $script:CrashProc.HasExited -or $script:CrashSerial -cne $serial) {
        if (((Get-Date) - $script:CrashLastStart).TotalSeconds -lt 10) { return }
        $script:CrashLastStart = Get-Date
        Start-CrashWatcher $serial
        return
    }
    $size = if ([IO.File]::Exists($script:CrashOut)) { [IO.FileInfo]::new($script:CrashOut).Length } else { return }
    # Skip what "-T 1" prints from the past during the first seconds
    if (((Get-Date) - $script:CrashStart).TotalSeconds -lt 3) { $script:CrashOffset = $size; return }
    if (Test-CrashFileFull $size) { Start-CrashWatcher $serial; return }
    if ($size -gt $script:CrashOffset -and $script:CrashBuffer.Length -lt 1MB) { Read-CrashOutput $size; return }
    # A crash block is complete once nothing new arrived for ~1.5 s
    if (-not $script:CrashBuffer -or ((Get-Date) - $script:CrashLastData).TotalSeconds -lt 1.4) { return }
    $block = $script:CrashBuffer
    $script:CrashBuffer = ""
    $events = @(Get-CrashEventsFromText $block)
    if ($events.Count) { Save-CrashBlock $block; Show-CrashEvents $events }
}

function Test-CrashFileFull([long]$size) {
    # The temporary file is started anew: at 32 MB when everything was read, at 64 MB in any case.
    $errSize = if ($script:CrashErr -and [IO.File]::Exists($script:CrashErr)) { [IO.FileInfo]::new($script:CrashErr).Length } else { 0 }
    if ($size -gt 64MB -or $errSize -gt 4MB) { Write-AppLog 'Crash watcher limit reached. Rotating input.'; return $true }
    return ($size -gt 32MB -and $script:CrashOffset -ge $size -and -not $script:CrashBuffer)
}

function Read-CrashOutput([long]$size) {
    $fs = [System.IO.File]::Open($script:CrashOut, 'Open', 'Read', 'ReadWrite')
    try {
        [void]$fs.Seek($script:CrashOffset, [System.IO.SeekOrigin]::Begin)
        $len = [int][Math]::Min($size - $script:CrashOffset, 1MB)
        $buf = New-Object byte[] $len
        $read = $fs.Read($buf, 0, $len)
        $script:CrashOffset += $read
        # One decoder for the whole stream: a character cut between two reads is not damaged.
        $chars = New-Object char[] ($read + 2)
        $count = $script:CrashDecoder.GetChars($buf, 0, $read, $chars, 0, $false)
        $script:CrashBuffer += [string]::new($chars, 0, $count)
    } finally { $fs.Dispose() }
    $script:CrashLastData = Get-Date
}

function Save-CrashBlock([string]$block) {
    try {
        $file = Join-Path (Get-LogDirectory) ("Crashes_$(Get-SafeFileName $script:ActiveModel)_" + (Get-Date).ToString("yyyy-MM-dd") + ".txt")
        $text = "`r`n===== " + (Get-Date).ToString("yyyy-MM-dd HH:mm:ss") + " =====`r`n" + $block.TrimEnd() + "`r`n"
        [System.IO.File]::AppendAllText($file, $text, (New-Object System.Text.UTF8Encoding($false)))
        $script:CrashWriteWarning = $false
    } catch {
        Write-AppLog 'Crash log write' $_
        if (-not $script:CrashWriteWarning) {
            $script:CrashWriteWarning = $true
            Complete-Job (T 'LogcatErrTitle') $_.Exception.Message 'warn' '' $script:CrashSerial
        }
    }
}

function Show-CrashEvents([object[]]$events) {
    foreach ($ev in $events) {
        # An app that crashes in a loop is reported at most every 15 seconds.
        $last = $script:CrashLastByPkg[$ev.Package]
        if ($last -and ((Get-Date) - $last).TotalSeconds -lt 15) { continue }
        $script:CrashLastByPkg[$ev.Package] = Get-Date
        Show-Balloon (T "CrashTitle" @($ev.Package)) (T "CrashBody" @($ev.Kind, $(if ($ev.Summary) { $ev.Summary } else { "-" }))) ([System.Windows.Forms.ToolTipIcon]::Warning)
    }
}

# --- Logcat of one app (--pid, Android 7+) ---
function Save-AppLogcat([string]$serial, [string]$pkg, [bool]$errorsOnly = $false) {
    if (-not $serial -or $pkg -notmatch '^[A-Za-z0-9_.]+$') { return }
    if ($script:DeviceCaps -and $script:DeviceCaps.Sdk -gt 0 -and $script:DeviceCaps.Sdk -lt 24) {
        Show-Balloon (T "AppLogTitle") (T "AppLogOldAndroid") ([System.Windows.Forms.ToolTipIcon]::Warning)
        return
    }
    $pids = @([string](Invoke-Adb "-s `"$serial`" shell pidof $pkg" 5000) -split '\s+' | Where-Object { $_ -match '^\d+$' })
    if ($pids.Count -eq 0) { Show-Balloon (T "AppLogTitle") (T "AppLogNotRunning" @($pkg)) ([System.Windows.Forms.ToolTipIcon]::Warning); return }
    try {
        $filter = if ($errorsOnly) { ' *:E' } else { '' }
        $parts = foreach ($processId in $pids) {
            $res = Invoke-AdbUtf8 "-s `"$serial`" logcat -d -v threadtime --pid=$processId$filter" 30000
            if (-not $res.Success) { throw $res.Error }
            if ($res.Output) { "PID $processId`r`n$($res.Output)" }
        }
        $header = Get-DeviceLogHeader $serial "Logcat: $pkg (PID $($pids -join ', '))$filter"
        $file = Join-Path (Get-LogDirectory) ("Logcat_App_$(Get-SafeFileName $pkg)_" + (Get-Date).ToString("yyyy-MM-dd_HH-mm-ss-fff") + ".txt")
        Complete-LogSave (T "AppLogTitle") $file ($header + $(if ($parts) { $parts -join "`r`n" } else { T 'LogcatEmpty' }))
    } catch {
        Write-AppLog "Save-AppLogcat" $_
        Complete-Job (T "AppLogTitle") $_.Exception.Message 'error'
    }
}

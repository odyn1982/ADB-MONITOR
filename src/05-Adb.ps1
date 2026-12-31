# --- Finding adb.exe, scrcpy.exe and ffmpeg.exe ---
function Select-ExeManual([string]$title, [string]$filter, [string]$configFile) {
    $dlg = New-Object System.Windows.Forms.OpenFileDialog
    $dlg.Title = $title
    $dlg.Filter = $filter
    try {
        if ((Invoke-InDialog { $dlg.ShowDialog() }) -ne [System.Windows.Forms.DialogResult]::OK) { return $null }
        if ($configFile) { Save-ToolPath $dlg.FileName $configFile }
        return $dlg.FileName
    } finally { $dlg.Dispose() }
}

function Save-ToolPath([string]$chosen, [string]$configFile) {
    # Tools kept next to the program are stored with a relative path, so a portable copy can be moved.
    $toSave = $chosen
    try {
        $rootFull = [System.IO.Path]::GetFullPath($PSScriptRoot).TrimEnd('\') + '\'
        $fileFull = [System.IO.Path]::GetFullPath($chosen)
        if ($fileFull.StartsWith($rootFull, [System.StringComparison]::OrdinalIgnoreCase)) { $toSave = $fileFull.Substring($rootFull.Length) }
        Write-AtomicText $configFile ($toSave + "`r`n")
        $script:PathSaved = $true
    } catch {
        $script:PathSaved = $false
        Write-AppLog 'Save tool path' $_
        Show-SaveWarning
    }
}

function Read-ToolPath([string]$configFile) {
    if (-not (Test-Path -LiteralPath $configFile)) { return $null }
    $saved = ([string](Get-Content -LiteralPath $configFile -First 1 -Encoding UTF8)).Trim()
    if (-not $saved) { return $null }
    if (-not [System.IO.Path]::IsPathRooted($saved)) { $saved = Join-Path $PSScriptRoot $saved }
    return $saved
}

function Find-ToolPath([string]$configFile, [string[]]$local, [string]$command, [string[]]$system) {
    # Order: path chosen by the user, tools\ and the program folder, PATH, usual places.
    $saved = Read-ToolPath $configFile
    if ($saved -and (Test-Path -LiteralPath $saved)) { return $saved }
    foreach ($path in $local) { if ($path -and (Test-Path -LiteralPath $path)) { return $path } }
    $cmd = Get-Command $command -CommandType Application -ErrorAction SilentlyContinue | Select-Object -First 1
    if ($cmd) { return $cmd.Source }
    foreach ($path in $system) { if ($path -and (Test-Path -LiteralPath $path)) { return $path } }
    return $null
}

function Find-AdbPath {
    $local = @("tools\adb\adb.exe", "tools\adb.exe", "platform-tools\adb.exe", "adb.exe") | ForEach-Object { Join-Path $PSScriptRoot $_ }
    $system = @(
        "$env:LOCALAPPDATA\Android\Sdk\platform-tools\adb.exe",
        "C:\platform-tools\adb.exe",
        "C:\adb\adb.exe",
        "${env:ProgramFiles(x86)}\Minimal ADB and Fastboot\adb.exe",
        "$env:ProgramFiles\Minimal ADB and Fastboot\adb.exe",
        "$env:USERPROFILE\Downloads\platform-tools\adb.exe",
        "$env:USERPROFILE\Desktop\platform-tools\adb.exe"
    )
    return (Find-ToolPath $script:AdbConfigFile $local 'adb' $system)
}

function Find-Adb {
    $path = Find-AdbPath
    if (-not $path) { return $false }
    Set-AdbPath $path
    return $true
}

function Set-AdbPath([string]$path) {
    $script:AdbPath = $path
    # scrcpy / gnirehtet started from here use the same adb (avoids two adb servers fighting over the port)
    $env:ADB = $path
}

function Find-Scrcpy([bool]$allowPrompt = $true) {
    $local = @("tools\scrcpy\scrcpy.exe", "tools\scrcpy.exe", "scrcpy.exe") | ForEach-Object { Join-Path $PSScriptRoot $_ }
    if ($script:AdbPath) { $local += (Join-Path (Split-Path $script:AdbPath -Parent) "scrcpy.exe") }
    $path = Find-ToolPath $script:ScrcpyConfigFile $local 'scrcpy' @("C:\scrcpy\scrcpy.exe", "$env:USERPROFILE\Downloads\scrcpy\scrcpy.exe")
    if (-not $path -and $allowPrompt) { $path = Select-ExeManual (T "SelectScrcpyTitle") (T "SelectScrcpyFilter") $script:ScrcpyConfigFile }
    if ($path) { $script:ScrcpyPath = $path }
    return [bool]$path
}

function Find-Ffmpeg([bool]$allowPrompt = $true) {
    $local = @("tools\ffmpeg\ffmpeg.exe", "tools\ffmpeg.exe", "ffmpeg.exe") | ForEach-Object { Join-Path $PSScriptRoot $_ }
    $system = @("C:\ffmpeg\bin\ffmpeg.exe", "C:\ffmpeg\ffmpeg.exe", "$env:USERPROFILE\Downloads\ffmpeg\bin\ffmpeg.exe")
    $path = Find-ToolPath $script:FfmpegConfigFile $local 'ffmpeg' $system
    if (-not $path -and $allowPrompt) { $path = Select-ExeManual (T "SelectFfmpegTitle") (T "SelectFfmpegFilter") $script:FfmpegConfigFile }
    if ($path) { $script:FfmpegPath = $path }
    return [bool]$path
}

# --- Waiting for an operation the user started ---
# Nothing is shown for the first 0.7 s, then a small window with the operation's name; "Stop" appears after 3 s.
# The monitor's own background reads never come here (see 05-Async).
function Test-OperationDone($operation, [bool]$isProcess) {
    if ($isProcess) { return $operation.HasExited }
    return $operation.IsCompleted
}

function New-WaitForm([string]$name) {
    $form = New-AppForm (T 'Waiting') 360 96
    $form.Opacity = 0
    $form.ShowInTaskbar = $false
    $grid = New-AppGrid @('100%')
    $bar = New-Object System.Windows.Forms.ProgressBar
    $bar.Dock = 'Fill'
    $bar.Style = 'Marquee'
    $bar.AccessibleName = T 'Waiting'
    $stop = New-AppButton (T 'BtnStop')
    $stop.Name = 'Stop'
    $stop.Anchor = 'Right'
    $stop.Visible = $false
    $stop.Add_Click({ param($s, $e) $s.FindForm().DialogResult = 'Abort' })
    Add-GridRow $grid @((New-AppLabel $name))
    Add-GridRow $grid @($bar) '18'
    Add-GridRow $grid @($stop)
    $form.Controls.Add($grid)
    $form.Tag = $stop
    $form.CancelButton = $stop
    return $form
}

function Update-WaitForm($w) {
    $ms = $w.Clock.ElapsedMilliseconds
    if (Test-OperationDone $w.Op $w.IsProcess) { $w.Form.DialogResult = 'OK' }
    elseif ($ms -ge $w.Limit) { $w.Form.DialogResult = 'Retry' }
    elseif ($ms -ge 3000) { $w.Form.Tag.Visible = $true }
    if ($ms -ge 700 -and $w.Form.Opacity -lt 1) { $w.Form.Opacity = 1 }
}

function Wait-UiOperation($operation, [int]$timeoutMs, [string]$name = '', [switch]$Process) {
    $script:UiCancelled = $false
    $clock = [Diagnostics.Stopwatch]::StartNew()
    $brief = [Math]::Min(150, $timeoutMs)
    if ($Process) { if ($operation.WaitForExit($brief)) { return $true } }
    else { try { if ($operation.Wait($brief)) { return $true } } catch { return $true } }   # a faulted task is finished too
    if ($clock.ElapsedMilliseconds -ge $timeoutMs) { return $false }
    if (-not $name) { $name = if ($script:UiOperation) { $script:UiOperation } else { T 'WaitPhone' } }
    $form = New-WaitForm $name
    $tick = New-Object System.Windows.Forms.Timer
    $previousMenu = $notify.ContextMenuStrip
    $wasBusy = $script:UiBusy
    $script:UiBusy = $true
    try {
        $notify.ContextMenuStrip = $null
        $tick.Interval = 40
        # State travels in Tag: a nested window opened meanwhile must not change what this timer looks at.
        $tick.Tag = @{ Form = $form; Op = $operation; IsProcess = [bool]$Process; Clock = $clock; Limit = $timeoutMs }
        $tick.Add_Tick({ param($s, $e) Update-WaitForm $s.Tag })
        $tick.Start()
        $result = Show-AppDialog $form
        # Abort: the button; Cancel: the X of the window; Retry: the time is over.
        if ($result -in 'Abort', 'Cancel') { $script:UiCancelled = $true }
        return ($result -eq 'OK')
    } finally {
        $tick.Dispose()
        $form.Dispose()
        $notify.ContextMenuStrip = $previousMenu
        $script:UiBusy = $wasBusy
    }
}

function Wait-UiDelay([int]$ms, [string]$name = '') {
    return (Wait-UiOperation ([Threading.Tasks.Task]::Delay($ms)) ($ms + 2000) $name)
}

function Invoke-NamedOperation([string]$name, [scriptblock]$action) {
    # Several adb calls that belong to one command share one name in the waiting window.
    $previous = $script:UiOperation
    $script:UiOperation = $name
    try { return (& $action) } finally { $script:UiOperation = $previous }
}

function New-AdbStartInfo([string]$arguments) {
    $psi = New-Object System.Diagnostics.ProcessStartInfo
    $psi.FileName = $script:AdbPath
    $psi.Arguments = $arguments
    $psi.RedirectStandardOutput = $true
    $psi.RedirectStandardError = $true
    $psi.StandardOutputEncoding = [System.Text.Encoding]::UTF8
    $psi.StandardErrorEncoding = [System.Text.Encoding]::UTF8
    $psi.UseShellExecute = $false
    $psi.CreateNoWindow = $true
    return $psi
}

function Get-TaskText($task, [int]$waitMs = 2000) {
    if ($null -eq $task) { return "" }
    try { if (Wait-UiOperation $task $waitMs) { return [string]$task.Result } } catch { Write-AppLog 'Read output' $_ }
    return ""
}

function Invoke-AdbUtf8([string]$arguments, [int]$timeoutMs = 15000) {
    $p = $null
    try {
        $p = [System.Diagnostics.Process]::Start((New-AdbStartInfo $arguments))
        $outTask = $p.StandardOutput.ReadToEndAsync()
        $errTask = $p.StandardError.ReadToEndAsync()
        if (Wait-UiOperation $p $timeoutMs -Process) {
            $stdout = Get-TaskText $outTask
            if ($script:UiCancelled) { return (New-AdbReply $false '' (T 'OperationStopped') $false $true) }
            $stderr = Get-TaskText $errTask
            if ($script:UiCancelled) { return (New-AdbReply $false '' (T 'OperationStopped') $false $true) }
            return (New-AdbReply ($p.ExitCode -eq 0) $stdout $stderr)
        }
        $cancelled = $script:UiCancelled
        try { $p.Kill() } catch { Write-AppLog 'Stop adb' $_ }
        if ($cancelled) { return (New-AdbReply $false '' (T 'OperationStopped') $false $true) }
        $script:LastAdbTimeout = Get-Date
        return (New-AdbReply $false '' (T 'AdbTimeout') $true)
    } catch {
        Write-AppLog 'Run adb' $_
        return (New-AdbReply $false '' $_.Exception.Message)
    } finally {
        if ($p) { $p.Dispose() }
    }
}

function Invoke-Adb([string]$arguments, [int]$timeoutMs = 4000, [bool]$includeError = $false) {
    $reply = Invoke-AdbUtf8 $arguments $timeoutMs
    if ($reply.TimedOut) { return 'TIMEOUT' }
    if (-not $reply.Success -and -not $reply.Output -and -not $includeError) { return 'ERROR' }
    if ($includeError) {
        $text = ($reply.Output + "`n" + $reply.Error).Trim()
        if (-not $reply.Success) { return "ERROR $text" }
        return $text
    }
    return $reply.Output
}

# --- Background adb jobs (long push / pull / install never block the tray UI thread) ---
# A "chain" runs adb commands one after another as hidden processes (output redirected to files)
# and is polled by the separate 1.5-second $script:BgTimer through Update-BackgroundAdbTasks.
function Start-AdbChainStep($task) {
    $argStr = $task.ArgList[$task.Index]
    $id = [guid]::NewGuid().ToString("N")
    $task.OutFile = Join-Path $env:TEMP "adb_monitor_bg_$id.out"
    $task.ErrFile = Join-Path $env:TEMP "adb_monitor_bg_$id.err"
    $exe = if ($task.Exe) { $task.Exe } else { $script:AdbPath }
    $task.Started = Get-Date
    $task.LastActivity = $task.Started
    $task.Bytes = 0
    $task.Proc = Start-Process -FilePath $exe -ArgumentList $argStr -RedirectStandardOutput $task.OutFile -RedirectStandardError $task.ErrFile -WindowStyle Hidden -PassThru -ErrorAction Stop
    if ($task.Proc) { try { $null = $task.Proc.Handle } catch { Write-AppLog 'Start adb' $_ } }
}

function Start-AdbChain([string]$kind, [string[]]$argList, [hashtable]$ctx, [string]$exe = "", [bool]$stopOnError = $false) {
    if (-not $argList -or $argList.Count -eq 0) { return $null }
    if ($script:ExitRequested -or $script:SelfUpdateRunning) { throw (T 'OperationStopped') }
    if (-not $ctx.Serial) { $ctx.Serial = $script:ActiveSerial }
    $ctx.Generation = $script:Generation
    $task = @{
        Id          = [guid]::NewGuid().ToString('N')
        Created     = Get-Date
        Cancelled   = $false
        Exe         = $exe
        StopOnError = $stopOnError
        Kind    = $kind
        ArgList = @($argList)
        Index   = 0
        Results = New-Object System.Collections.Generic.List[object]
        Ctx     = $ctx
        Proc    = $null
        OutFile = $null
        ErrFile = $null
    }
    try { Start-AdbChainStep $task } catch {
        foreach ($file in $task.OutFile,$task.ErrFile) {
            if ($file -and [IO.File]::Exists($file)) { [IO.File]::Delete($file) }
        }
        throw
    }
    $script:BgTasks.Add($task)
    return $task
}

function Read-BgFileText([string]$path) {
    if (-not $path -or -not (Test-Path -LiteralPath $path)) { return "" }
    try { return [System.IO.File]::ReadAllText($path, [System.Text.Encoding]::UTF8) } catch { return "" }
}

function Test-AdbTransferOk($result) {
    if ($null -eq $result) { return $false }
    $txt = [string]$result.Text
    # The line with the result starts with the name of the file, which may contain any words.
    $rest = @($txt -split "`n" | Where-Object { $_ -notmatch '(?i)\d+ files? (pushed|pulled)\b' }) -join "`n"
    return (($null -ne $result.ExitCode -and $result.ExitCode -eq 0) -and $txt -match '(?i)\b(pushed|pulled)\b' -and $rest -notmatch '(?i)\berror:|failed to|no devices|device offline|not found')
}

function Stop-AllBackgroundAdbTasks {
    foreach ($task in $script:BgTasks.ToArray()) {
        try { if ($task.Proc -and -not $task.Proc.HasExited) { $task.Proc.Kill() } } catch { Write-AppLog 'Stop adb' $_ }
        try { if ($task.Proc) { $task.Proc.Dispose() } } catch { Write-AppLog 'Stop adb' $_ }
        foreach ($f in @($task.OutFile, $task.ErrFile)) {
            if ($f -and (Test-Path -LiteralPath $f)) { Remove-Item -LiteralPath $f -Force -ErrorAction SilentlyContinue }
        }
        if ($task.Kind -eq 'push' -and $task.Ctx.Parts) { Write-AppLog "Stopped during temporary upload to $($task.Ctx.Serial)" }
        # Interrupted pulls: drop partial local files (the phone copy of a recording is kept)
        $partials = @()
        if ($task.Kind -eq "recpull") { $partials = @($task.Ctx.Local) }
        elseif ($task.Kind -eq "apkpull") { $partials = @($task.Ctx.Targets) }
        foreach ($pf in $partials) {
            if ($pf -and (Test-Path -LiteralPath $pf)) { Remove-Item -LiteralPath $pf -Force -ErrorAction SilentlyContinue }
        }
        if ($task.Ctx -and $task.Ctx.TempDir) { Remove-TempDirSafe $task.Ctx.TempDir }
    }
    $script:BgTasks.Clear()
}

function Update-BackgroundAdbTasks {
    foreach ($task in $script:BgTasks.ToArray()) {
        $p = $task.Proc
        if ($p -and -not $p.HasExited) {
            $bytes = 0L
            foreach ($path in @($task.OutFile,$task.ErrFile,$task.Ctx.Local) + @($task.Ctx.Targets)) {
                if ($path -and [IO.File]::Exists($path)) { $bytes += [IO.FileInfo]::new($path).Length }
            }
            # A copy to the phone prints nothing until its end; its processor time shows that it works.
            if ($task.Kind -in 'push', 'apk', 'bundle') { try { $bytes += [long]$p.TotalProcessorTime.TotalMilliseconds } catch { Write-AppLog 'Job activity' $_ } }
            if ($bytes -ne $task.Bytes) { $task.Bytes = $bytes; $task.LastActivity = Get-Date }
            if ($task.Kind -ne 'sideload' -and ((Get-Date) - $task.LastActivity).TotalMinutes -gt 30) {
                try { $p.Kill(); $task.Cancelled = $true } catch { Write-AppLog 'Job timeout' $_ }
            }
            continue
        }
        $exitCode = $null
        if ($p) { try { $exitCode = $p.ExitCode } catch { $exitCode = $null }; $p.Dispose() }
        $txt = ((Read-BgFileText $task.OutFile) + "`n" + (Read-BgFileText $task.ErrFile)).Trim()
        foreach ($f in @($task.OutFile, $task.ErrFile)) {
            if ($f -and (Test-Path -LiteralPath $f)) { Remove-Item -LiteralPath $f -Force -ErrorAction SilentlyContinue }
        }
        if (-not $p) { $txt = "ERROR" }
        $task.Results.Add(@{ Args = $task.ArgList[$task.Index]; Text = $txt; ExitCode = $exitCode })
        $task.Proc = $null
        $task.Index++
        $stepFailed = $task.Cancelled -or -not $p -or ($task.StopOnError -and ($null -eq $exitCode -or $exitCode -ne 0))
        if ($task.Kind -eq 'push' -and $task.Ctx.Parts) {
            $last = $task.Results[$task.Results.Count - 1]
            if ($task.Index % 2 -eq 1) { $stepFailed = $stepFailed -or -not (Test-AdbTransferOk $last) }
            else { $stepFailed = $stepFailed -or $last.Text -notmatch '(?m)^ADB_MONITOR_PUBLISHED\s*$' }
        }
        # Every step names its phone, so the work goes on while that phone is connected, active or not.
        if ($task.Index -lt $task.ArgList.Count -and $task.Ctx.Serial -and @($script:ConnectedDevices | ForEach-Object { $_.Serial }) -cnotcontains $task.Ctx.Serial) {
            $stepFailed = $true
            $task.Cancelled = $true
        }
        if ($task.Index -lt $task.ArgList.Count -and -not $stepFailed) {
            try { Start-AdbChainStep $task; continue } catch {
                Write-AppLog "Background step start ($($task.Kind))" $_
                $task.Results.Add(@{ Args = ""; Text = $_.Exception.Message; ExitCode = -1 })
            }
        }
        [void]$script:BgTasks.Remove($task)
        try { Complete-AdbChain $task } catch { Write-AppLog "Complete-AdbChain $($task.Kind)" $_ }
    }
}

function Test-BackgroundAdbBusy([string]$kind) {
    foreach ($task in $script:BgTasks) { if ($task.Kind -eq $kind) { return $true } }
    return $false
}

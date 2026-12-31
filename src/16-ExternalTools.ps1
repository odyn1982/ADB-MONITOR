# --- External programs: short questions (version, APK data) and long runs (scrcpy, ffmpeg, bug report) ---
function New-ToolStartInfo([string]$exe, [string]$arguments, [string]$workDir = "", [bool]$capture = $true) {
    $psi = New-Object System.Diagnostics.ProcessStartInfo
    $psi.FileName = $exe
    $psi.Arguments = $arguments
    $psi.UseShellExecute = $false
    $psi.CreateNoWindow = $true
    $psi.WorkingDirectory = if ($workDir) { $workDir } else { Split-Path -Parent $exe }
    if ($capture) {
        $psi.RedirectStandardOutput = $true
        $psi.RedirectStandardError = $true
        $psi.StandardOutputEncoding = [System.Text.Encoding]::UTF8
        $psi.StandardErrorEncoding = [System.Text.Encoding]::UTF8
    }
    # scrcpy and gnirehtet must use the same adb server as this program.
    if ($script:AdbPath) { $psi.EnvironmentVariables["ADB"] = $script:AdbPath }
    return $psi
}

function Invoke-ToolCapture([string]$exe, [string]$arguments, [int]$timeoutMs = 15000, [string]$workDir = "") {
    $res = @{ ExitCode = $null; Text = ""; TimedOut = $false; Cancelled = $false }
    $p = $null
    try {
        $p = [System.Diagnostics.Process]::Start((New-ToolStartInfo $exe $arguments $workDir))
        $outTask = $p.StandardOutput.ReadToEndAsync()
        $errTask = $p.StandardError.ReadToEndAsync()
        if (Wait-UiOperation $p $timeoutMs -Process) { $res.ExitCode = $p.ExitCode }
        else {
            $res.Cancelled = $script:UiCancelled
            $res.TimedOut = -not $res.Cancelled
            try { $p.Kill() } catch { Write-AppLog "Stop $exe" $_ }
        }
        $res.Text = ((Get-TaskText $outTask 2000) + "`n" + (Get-TaskText $errTask 1000)).Trim()
    } catch {
        $res.Text = $_.Exception.Message
        Write-AppLog "Invoke-ToolCapture $exe" $_
    } finally { if ($p) { $p.Dispose() } }
    return $res
}

function Start-HiddenTool([string]$exe, [string]$arguments, [string]$workDir = "") {
    return [System.Diagnostics.Process]::Start((New-ToolStartInfo $exe $arguments $workDir $false))
}

function Stop-ToolProcess($p) {
    if (-not $p) { return }
    try { if (-not $p.HasExited) { $p.Kill(); if (-not $script:SessionEnding) { [void]$p.WaitForExit(3000) } } } catch { Write-AppLog 'Stop program' $_ }
    $p.Dispose()
}

# Drain both streams continuously without keeping hours of diagnostic output in memory.
# A job object is used only for converters. Never attach a shared adb server to this job.
function Initialize-ToolRuntime {
    if ('AdbMonitor.ToolRuntime' -as [type]) { return }
    Add-Type -TypeDefinition @'
using System;
using System.IO;
using System.Text;
using System.Threading.Tasks;
using System.Runtime.InteropServices;
using Microsoft.Win32.SafeHandles;
namespace AdbMonitor {
    public static class ToolRuntime {
        public static async Task<string> Drain(StreamReader reader) {
            var tail = new StringBuilder(32768);
            var buffer = new char[4096];
            try {
                int n;
                while ((n = await reader.ReadAsync(buffer,0,buffer.Length).ConfigureAwait(false)) > 0) {
                    tail.Append(buffer,0,n);
                    if (tail.Length > 32768) tail.Remove(0,tail.Length - 32768);
                }
            } catch (IOException) {} catch (ObjectDisposedException) {}
            return tail.ToString();
        }
        [DllImport("kernel32.dll", CharSet=CharSet.Unicode)]
        static extern SafeFileHandle CreateJobObject(IntPtr attributes, string name);
        [DllImport("kernel32.dll")]
        static extern bool AssignProcessToJobObject(SafeFileHandle job, IntPtr process);
        [DllImport("kernel32.dll")]
        static extern bool TerminateJobObject(SafeFileHandle job, uint exitCode);
        public static SafeFileHandle Own(IntPtr process) {
            var job = CreateJobObject(IntPtr.Zero, null);
            if (!job.IsInvalid && AssignProcessToJobObject(job, process)) return job;
            job.Dispose();
            return null;
        }
        public static void Finish(SafeFileHandle job) {
            if (job != null && !job.IsClosed) { TerminateJobObject(job,1); job.Dispose(); }
        }
    }
}
'@
}

function Stop-OwnedChildren($run) {
    if ($run.Job) { [AdbMonitor.ToolRuntime]::Finish($run.Job); $run.Job = $null }
}

# A run is watched until it ends, so the user always learns the result or the reason of a failure.
# Kinds: mirror (scrcpy window), scrcpyrec (recording), convert (ffmpeg), bugreport.
function Start-ToolRun([string]$kind, [string]$exe, [string]$arguments, [hashtable]$info) {
    $run = @{
        Id = [guid]::NewGuid().ToString('N'); Kind = $kind; Name = ''; File = ''; Source = ''; Serial = ''
        HasWindow = $false; Started = Get-Date; Cancelled = $false; Killed = $false; KillAt = $null; ExitCode = $null; ErrText = ''
    }
    foreach ($k in $info.Keys) { $run[$k] = $info[$k] }
    Initialize-ToolRuntime
    $run.Proc = [System.Diagnostics.Process]::Start((New-ToolStartInfo $exe $arguments))
    try {
        if ($kind -eq 'convert' -and -not $run.Proc.HasExited) { $run.Job = [AdbMonitor.ToolRuntime]::Own($run.Proc.Handle) }
        $run.Out = [AdbMonitor.ToolRuntime]::Drain($run.Proc.StandardOutput)
        $run.Err = [AdbMonitor.ToolRuntime]::Drain($run.Proc.StandardError)
    } catch { Stop-OwnedChildren $run; Stop-ToolProcess $run.Proc; throw }
    $script:ToolRuns.Add($run)
    return $run
}

function Get-FinishedText($task) {
    try { if ($task.IsCompleted) { return [string]$task.Result } } catch { Write-AppLog 'Read program output' $_ }
    return ''
}

function Get-LastLine([string]$text) {
    $line = @(($text -split "`r?`n") | Where-Object { $_.Trim() }) | Select-Object -Last 1
    return (Format-ShortText ([string]$line))
}

function Stop-ToolRun($run) {
    # A window is asked to close first, so an MP4 file gets its ending; after a few seconds the program is ended.
    $run.Cancelled = $true
    try {
        if ($run.HasWindow -and $run.Proc.CloseMainWindow()) { $run.KillAt = (Get-Date).AddSeconds($(if ($run.Kind -eq 'scrcpyrec') { 10 } else { 3 })) }
        elseif ($run.Job) { Stop-OwnedChildren $run }
        else { $run.Proc.Kill() }
    } catch { Write-AppLog 'Stop program' $_ }
}

function Update-ToolRuns {
    foreach ($run in $script:ToolRuns.ToArray()) {
        if (-not $run.Proc.HasExited) {
            if ($run.KillAt -and (Get-Date) -ge $run.KillAt) { $run.KillAt = $null; $run.Killed = $true; try { $run.Proc.Kill() } catch { Write-AppLog 'Stop program' $_ } }
            continue
        }
        Stop-OwnedChildren $run
        if (-not $run.Err.IsCompleted -or -not $run.Out.IsCompleted) {
            if (-not $run.DrainUntil) { $run.DrainUntil = (Get-Date).AddSeconds(2) }
            if ((Get-Date) -lt $run.DrainUntil) { continue }
        }
        [void]$script:ToolRuns.Remove($run)
        $run.ExitCode = $run.Proc.ExitCode
        $run.ErrText = Get-FinishedText $run.Err
        $run.OutText = Get-FinishedText $run.Out
        $run.Proc.Dispose()
        $previous = $script:JobSerial
        $script:JobSerial = $run.Serial
        try {
            switch ($run.Kind) {
            'mirror'    { Complete-MirrorRun $run }
            'scrcpyrec' { Complete-ScrcpyRecording $run }
            'convert'   { Complete-Conversion $run }
            'bugreport' { Complete-Bugreport $run }
            }
        } finally { $script:JobSerial = $previous }
    }
}

function Stop-AllToolRuns {
    # On exit. Recordings are kept; unfinished conversions and reports are deleted.
    foreach ($run in $script:ToolRuns.ToArray()) {
        # A plain mirror was launched for independent interactive use. Leave its window open.
        if ($run.Kind -eq 'mirror') { $run.Proc.Dispose(); continue }
        Stop-ToolRun $run
        if ($run.KillAt) { [void]$run.Proc.WaitForExit([Math]::Max(0, [int]($run.KillAt - (Get-Date)).TotalMilliseconds)) }
        Stop-OwnedChildren $run
        Stop-ToolProcess $run.Proc
        if ($run.Kind -in 'convert', 'bugreport') { Remove-FileQuiet @($run.File) }
    }
    $script:ToolRuns.Clear()
}

# --- Optional tools: aapt2, bundletool (+ Java), gnirehtet ---
function Find-OptionalTool([string]$configFile, [string[]]$candidates, [string]$cmdName) {
    if ($configFile -and (Test-Path -LiteralPath $configFile)) {
        $saved = ([string](Get-Content -LiteralPath $configFile -First 1 -Encoding UTF8)).Trim()
        if ($saved) {
            if (-not [System.IO.Path]::IsPathRooted($saved)) { $saved = Join-Path $PSScriptRoot $saved }
            if (Test-Path -LiteralPath $saved) { return $saved }
        }
    }
    foreach ($c in $candidates) {
        if ($c -and (Test-Path -LiteralPath $c)) { return $c }
    }
    if ($cmdName) {
        $cmd = Get-Command $cmdName -CommandType Application -ErrorAction SilentlyContinue | Select-Object -First 1
        if ($cmd) { return $cmd.Source }
    }
    return $null
}

function Get-SdkBuildToolsDirs {
    $dirs = @()
    foreach ($sr in @($env:ANDROID_HOME, $env:ANDROID_SDK_ROOT, (Join-Path $env:LOCALAPPDATA "Android\Sdk"))) {
        if (-not $sr) { continue }
        $bt = Join-Path $sr "build-tools"
        if (Test-Path -LiteralPath $bt) {
            $dirs += @(Get-ChildItem -LiteralPath $bt -Directory -ErrorAction SilentlyContinue | Sort-Object {
                try { ConvertTo-Version4 ($_.Name -replace '[^0-9.].*$', '') } catch { [version]"0.0.0.0" }
            } -Descending | ForEach-Object { $_.FullName })
        }
    }
    return $dirs
}

function Find-Aapt2 {
    if ($script:Aapt2Path -and (Test-Path -LiteralPath $script:Aapt2Path)) { return $true }
    $cands = @((Join-Path $PSScriptRoot "tools\aapt2\aapt2.exe"), (Join-Path $PSScriptRoot "tools\aapt2.exe"))
    foreach ($d in (Get-SdkBuildToolsDirs)) { $cands += (Join-Path $d "aapt2.exe") }
    $script:Aapt2Path = Find-OptionalTool $script:Aapt2ConfigFile $cands "aapt2"
    return [bool]$script:Aapt2Path
}

function Find-Bundletool {
    if ($script:BundletoolPath -and (Test-Path -LiteralPath $script:BundletoolPath)) { return $true }
    $cands = @()
    foreach ($dir in @((Join-Path $PSScriptRoot "tools\bundletool"), (Join-Path $PSScriptRoot "tools"))) {
        if (Test-Path -LiteralPath $dir) {
            $cands += @(Get-ChildItem -LiteralPath $dir -Filter "bundletool*.jar" -File -ErrorAction SilentlyContinue | Sort-Object LastWriteTime -Descending | ForEach-Object { $_.FullName })
        }
    }
    $script:BundletoolPath = Find-OptionalTool $script:BundletoolConfigFile $cands ""
    return [bool]$script:BundletoolPath
}

function Find-Java {
    if ($script:JavaPath -and (Test-Path -LiteralPath $script:JavaPath)) { return $true }
    $cands = @(
        (Join-Path $PSScriptRoot "tools\jre\bin\java.exe"),
        (Join-Path $PSScriptRoot "tools\java\bin\java.exe")
    )
    if ($env:JAVA_HOME) { $cands += (Join-Path $env:JAVA_HOME "bin\java.exe") }
    if ($env:ProgramFiles) { $cands += (Join-Path $env:ProgramFiles "Android\Android Studio\jbr\bin\java.exe") }
    $script:JavaPath = Find-OptionalTool "" $cands "java"
    return [bool]$script:JavaPath
}

function Find-Gnirehtet {
    if ($script:GnirehtetPath -and (Test-Path -LiteralPath $script:GnirehtetPath)) { return $true }
    $cands = @(
        (Join-Path $PSScriptRoot "tools\gnirehtet\gnirehtet.exe"),
        (Join-Path $PSScriptRoot "tools\gnirehtet.exe"),
        (Join-Path $env:USERPROFILE "Downloads\gnirehtet-rust-win64\gnirehtet.exe")
    )
    $script:GnirehtetPath = Find-OptionalTool $script:GnirehtetConfigFile $cands "gnirehtet"
    return [bool]$script:GnirehtetPath
}

# --- Diagnostics report (versions, paths, devices, config without secrets, recent log) ---
function Get-ToolVersion([string]$path) {
    if (-not $path -or -not [IO.File]::Exists($path)) { return 'missing' }
    $meta = [Diagnostics.FileVersionInfo]::GetVersionInfo($path)
    if ($meta.FileMajorPart) { return "$($meta.FileMajorPart).$($meta.FileMinorPart).$($meta.FileBuildPart)" }
    return 'detected'
}

function Get-ShareableDiagnostics {
    # Only fields from this list, so the text can be posted publicly: no serial numbers, addresses, paths or names.
    $on = { param($v) if ($v) { 'yes' } else { 'no' } }
    $lines = @(
        "ADB Monitor $($script:AppVersion)",
        "Windows $([Environment]::OSVersion.Version) / PowerShell $($PSVersionTable.PSVersion)",
        "Installed=$(& $on (-not $script:IsPortable)) Language=$($script:Lang) Scale=$([int]((Get-UiScale) * 100))%",
        "ProgramFolderWritable=$(& $on (Test-DirectoryWritable $PSScriptRoot)) SettingsWritable=$(& $on (Test-DirectoryWritable $script:AppDataDir))",
        "AdbState=$($script:LastState) LastRead=$($script:LastProbeResult) Failures=$($script:ProbeFailures) Restarts=$($script:AdbRestarts) Tracker=$(& $on $script:TrackerProc)",
        "ChargeLimit=$($script:ChargeLimit) RootCutoff=$(& $on $script:AutoChargeCutoff) Plug=$($script:PlugType) Toasts=$(& $on $script:UseToasts) CrashWatch=$(& $on $script:CrashWatchEnabled)"
    )
    foreach ($tool in 'Adb', 'Scrcpy', 'Ffmpeg', 'Aapt2', 'Bundletool', 'Java', 'Gnirehtet') {
        $lines += "$tool = $(Get-ToolVersion ([string](Get-Variable -Name ($tool + 'Path') -Scope Script -ValueOnly -ErrorAction SilentlyContinue)))"
    }
    $index = 0
    foreach ($d in @($script:ConnectedDevices)) { $index++; $lines += "Device $index ($(if ($d.Type -eq 'USB') { 'USB' } else { 'Wi-Fi' }))" }
    if ($script:DeviceCaps) { $lines += "Active device: Android $($script:DeviceCaps.Release) (API $($script:DeviceCaps.Sdk)), $($script:DeviceCaps.Manufacturer)" }
    $lines += "Last errors: $(@($script:RecentErrors).Count)"
    foreach ($e in @($script:RecentErrors)) { $lines += "  $e" }
    return (($lines -join "`r`n") + "`r`n")
}

function Save-Diagnostics {
    try {
        $content = Get-ShareableDiagnostics
        if (-not (Confirm-SafeAction ($content + "`r`n" + (T 'SaveReport')) (T 'DiagTitle'))) { return }
        $file = Join-Path (Get-LogDirectory) ("Diagnostics_ADBMonitor_" + (Get-Date).ToString("yyyy-MM-dd_HH-mm-ss-fff") + ".txt")
        Write-AtomicText $file $content
        Complete-Job (T "DiagTitle") (T "DiagSaved" @((Split-Path $file -Leaf))) 'ok' $file
        Show-SavedLogInExplorer $file
    } catch {
        Write-AppLog "Save-Diagnostics" $_
        Show-Balloon (T "DiagTitle") $_.Exception.Message ([System.Windows.Forms.ToolTipIcon]::Error)
    }
}

# --- Event-driven device detection: "adb track-devices" instead of blind 3 s polling ---
function Stop-DeviceTracker {
    $p = $script:TrackerProc
    $script:TrackerProc = $null
    Stop-ToolProcess $p
    Remove-FileQuiet @($script:TrackerOut, $script:TrackerErr)
    $script:TrackerOut = $null
    $script:TrackerErr = $null
    $script:TrackerProven = $false
}

function Start-DeviceTracker {
    if ((Test-MonitorPaused) -or -not $script:AdbPath -or -not [IO.File]::Exists($script:AdbPath) -or $script:ProbeFailures) { return }
    if ($script:TrackerProc -and -not $script:TrackerProc.HasExited) { return }
    if (((Get-Date) - $script:TrackerLastStart).TotalSeconds -lt 10) { return }
    Stop-DeviceTracker
    $script:TrackerLastStart = Get-Date
    try {
        $id = [guid]::NewGuid().ToString("N")
        $script:TrackerOut = Join-Path $env:TEMP "adb_monitor_track_$id.out"
        $script:TrackerErr = Join-Path $env:TEMP "adb_monitor_track_$id.err"
        $script:TrackerLen = -1
        $script:TrackerProc = Start-Process -FilePath $script:AdbPath -ArgumentList "track-devices" -RedirectStandardOutput $script:TrackerOut -RedirectStandardError $script:TrackerErr -WindowStyle Hidden -PassThru
        if ($script:TrackerProc) { $null = $script:TrackerProc.Handle }
    } catch {
        Write-AppLog "Start-DeviceTracker" $_
        $script:TrackerProc = $null
    }
}

function Get-TrackerLength {
    # adb prints the current list right away: output proves that the tracker really works.
    if (-not $script:TrackerProc -or $script:TrackerProc.HasExited -or -not $script:TrackerOut) { return -1 }
    $info = [IO.FileInfo]::new($script:TrackerOut)
    if (-not $info.Exists) { return -1 }
    if ($info.Length -gt 0) { $script:TrackerProven = $true }
    return $info.Length
}

function Update-DeviceTracker {
    if (Test-MonitorPaused) { return }
    if (-not $script:TrackerProc -or $script:TrackerProc.HasExited) { $script:TrackerProven = $false; Start-DeviceTracker }
    $len = Get-TrackerLength
    # With working notifications the list is read only as a safety net; after a failure every 3 seconds.
    if ($timer) {
        $wanted = if ($script:TrackerProven -and -not $script:ProbeFailures) { 10000 } else { 3000 }
        if ($timer.Interval -ne $wanted) { $timer.Interval = $wanted }
    }
    if ($len -lt 0 -or $len -eq $script:TrackerLen) { return }
    $first = ($script:TrackerLen -lt 0)
    $script:TrackerLen = $len
    if (-not $first) { Request-StatusRefresh $false }
}

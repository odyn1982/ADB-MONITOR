#Requires -Version 5.1
# Real start of the program (EXE -> Windows PowerShell 5.1) with a fake phone, then a walk through every window.
# Use: powershell -NoProfile -STA -ExecutionPolicy Bypass -File tests\Run-Smoke.ps1 -Lang EN -Out preview
param([ValidateSet('PL', 'EN')][string]$Lang = 'PL', [string]$Out = (Join-Path (Split-Path -Parent $PSScriptRoot) 'preview'))
$ErrorActionPreference = 'Stop'
. (Join-Path $PSScriptRoot 'WindowTools.ps1')
$root = Split-Path -Parent $PSScriptRoot
$app = Join-Path ([IO.Path]::GetTempPath()) ('adbm-smoke-' + [guid]::NewGuid().ToString('N'))
[void][IO.Directory]::CreateDirectory($Out)

function New-LabCopy {
    # A portable copy: settings and logs stay in its own folder.
    [void][IO.Directory]::CreateDirectory((Join-Path $app 'out'))
    Copy-Item -LiteralPath (Join-Path $root 'adb_monitor.ps1') -Destination $app
    Copy-Item -LiteralPath (Join-Path $root 'icons') -Destination $app -Recurse
    & (Join-Path $PSScriptRoot 'fake-adb\Build-FakeAdb.ps1') -OutputDirectory (Join-Path $app 'tools\adb')
    & (Join-Path $root 'build\Build-Launcher.ps1') -OutputDirectory $app
    [IO.File]::WriteAllText((Join-Path $app 'Start_ADB_Monitor.bat'), '')
    [IO.File]::WriteAllLines((Join-Path $app 'adb_monitor_config.txt'), [string[]]@('ConfigVersion=3', "Language=$Lang", 'UpdateCheckMode=off', 'ShowAdvanced=1', "ResultsDir=$(Join-Path $app 'out')"))
}

function Start-Launcher {
    # Without this variable: a parent with -ExecutionPolicy Bypass would pass its own policy on to the program.
    $saved = $env:PSExecutionPolicyPreference
    $env:PSExecutionPolicyPreference = $null
    try { return (Start-Process -FilePath (Join-Path $app 'ADB_Monitor.exe') -PassThru) } finally { $env:PSExecutionPolicyPreference = $saved }
}

function Test-RealStart {
    $launcher = Start-Launcher
    $monitor = Wait-Until { Get-MonitorProcess $app } 20 'PowerShell started by ADB_Monitor.exe'
    $calls = Join-Path $app 'tools\adb\calls.log'
    [void](Wait-Until { (Test-Path -LiteralPath $calls) -and [IO.File]::ReadAllText($calls).Contains('dumpsys battery') } 30 'the first battery reading')
    Start-Sleep -Seconds 8
    if (-not $launcher.HasExited -or $launcher.ExitCode -ne 0) { throw "ADB_Monitor.exe: exit code $($launcher.ExitCode)" }
    if (-not (Get-Process -Id $monitor.ProcessId -ErrorAction SilentlyContinue)) { throw 'The program ended by itself' }
    $windows = @([TestWindows]::Top() | Where-Object { [TestWindows]::Owner($_) -eq $monitor.ProcessId } | ForEach-Object { [TestWindows]::Text($_) })
    if ($windows.Count) { throw "Windows nobody asked for: $($windows -join '; ')" }
    $log = Join-Path $app 'adb_monitor_debug.log'
    if ((Test-Path -LiteralPath $log) -and ([IO.File]::ReadAllText($log) -match 'Unexpected error|Main loop|Poll')) { throw "Errors in the log:`n$([IO.File]::ReadAllText($log))" }
    Write-Host "Real start: OK, $([IO.File]::ReadAllLines($calls).Count) commands to the fake phone"
    Stop-LabProcesses $app
}

function Test-BlockedStart {
    # A policy of the organization (AllSigned) cannot be bypassed: the launcher has to say so instead of staying silent.
    $key = 'HKLM:\SOFTWARE\Policies\Microsoft\Windows\PowerShell'
    if (Test-Path -LiteralPath $key) { Write-Host 'Blocked start: skipped, this computer has its own policy'; return }
    $env:ADB_MONITOR_LAUNCHER_LOG = Join-Path $app 'launcher.txt'
    try {
        [void](New-Item -Path $key -Force)
        Set-ItemProperty -LiteralPath $key -Name EnableScripts -Value 1 -Type DWord
        Set-ItemProperty -LiteralPath $key -Name ExecutionPolicy -Value 'AllSigned'
        $launcher = Start-Launcher
        if (-not $launcher.WaitForExit(20000)) { throw 'The launcher did not end' }
        if ($launcher.ExitCode -ne 4) { throw "Blocked start: exit code $($launcher.ExitCode)" }
        Write-Host "Blocked start: OK, message: $(([IO.File]::ReadAllText($env:ADB_MONITOR_LAUNCHER_LOG)) -replace '\s+', ' ')"
    } finally {
        Remove-Item -LiteralPath $key -Recurse -Force
        $env:ADB_MONITOR_LAUNCHER_LOG = $null
    }
}

New-LabCopy
try {
    if ($env:GITHUB_ACTIONS -eq 'true') {
        # Only on a throwaway test computer: the default policy of Windows, then a policy of an organization.
        $before = Get-ExecutionPolicy -Scope CurrentUser
        Set-ExecutionPolicy Restricted -Scope CurrentUser -Force -ErrorAction SilentlyContinue
        try { Test-RealStart; Test-BlockedStart } finally { Set-ExecutionPolicy $before -Scope CurrentUser -Force -ErrorAction SilentlyContinue }
    } else { Test-RealStart }

    $arguments = "-NoProfile -STA -ExecutionPolicy Bypass -File `"$(Join-Path $PSScriptRoot 'Smoke.ps1')`" -App `"$app`" -Out `"$Out`" -Lang $Lang"
    $walk = Start-Process -FilePath (Join-Path $env:SystemRoot 'System32\WindowsPowerShell\v1.0\powershell.exe') -ArgumentList $arguments -PassThru -WindowStyle Hidden
    $null = $walk.Handle
    if (-not $walk.WaitForExit(240000)) { $walk.Kill(); throw 'The walk through the windows did not end in 240 s' }
    $report = Join-Path $Out "smoke_$Lang.txt"
    if (Test-Path -LiteralPath $report) { Get-Content -LiteralPath $report -Encoding UTF8 | ForEach-Object { Write-Host $_ } }
    if ($walk.ExitCode -ne 0) { throw "Smoke test failed ($($walk.ExitCode))" }
} finally { Stop-LabProcesses $app }

#Requires -Version 5.1
# Real installation, first start, update and removal, clicked like a person would do it, with a fake adb.exe.
# It changes shortcuts and settings of the current Windows user, so it runs only on a throwaway test computer.
param([ValidateSet('PL', 'EN')][string]$Lang = 'EN', [string]$Out = (Join-Path (Split-Path -Parent $PSScriptRoot) 'preview'),
      [string]$ReleaseZip = '')
$ErrorActionPreference = 'Stop'
if ($env:GITHUB_ACTIONS -ne 'true') { throw 'Only for GitHub Actions: this test installs and removes the program.' }
. (Join-Path $PSScriptRoot 'WindowTools.ps1')
$root = Split-Path -Parent $PSScriptRoot
$package = Join-Path ([IO.Path]::GetTempPath()) ('adbm-package-' + [guid]::NewGuid().ToString('N'))
$program = Join-Path $env:LOCALAPPDATA 'ADBMonitor'
$settings = Join-Path $env:LOCALAPPDATA 'ADB Monitor'
foreach ($d in $program, $settings) { if (Test-Path -LiteralPath $d) { throw "$d already exists" } }
[void][IO.Directory]::CreateDirectory($Out)
$version = [regex]::Match([IO.File]::ReadAllText((Join-Path $root 'adb_monitor.ps1')), 'AppVersion\s*=\s*"([\d.]+)"').Groups[1].Value
$pl = $Lang -eq 'PL'
$text = if ($pl) {
    @{ Setup = "Instalator ADB Monitor v$version"; Install = 'Zainstaluj'; Uninstall = "Deinstalator ADB Monitor v$version"; Link = 'Odinstaluj ADB Monitor.lnk'; No = 'Nie' }
} else {
    @{ Setup = "ADB Monitor v$version Setup"; Install = 'Install'; Uninstall = "ADB Monitor v$version Uninstaller"; Link = 'Uninstall ADB Monitor.lnk'; No = 'No' }
}
$links = @{
    Desktop   = Join-Path ([Environment]::GetFolderPath('Desktop')) 'ADB Monitor.lnk'
    Autostart = Join-Path ([Environment]::GetFolderPath('Startup')) 'ADB Monitor.lnk'
    Menu      = Join-Path ([Environment]::GetFolderPath('Programs')) 'ADB Monitor\ADB Monitor.lnk'
    Remove    = Join-Path ([Environment]::GetFolderPath('Programs')) "ADB Monitor\$($text.Link)"
}

function Assert-That([bool]$ok, [string]$what) {
    if (-not $ok) { throw "FAILED: $what" }
    Write-Host "  ok: $what"
}

function New-Package {
    [void][IO.Directory]::CreateDirectory($package)
    if ($ReleaseZip) {
        Add-Type -AssemblyName System.IO.Compression.FileSystem
        [IO.Compression.ZipFile]::ExtractToDirectory($ReleaseZip, $package)
        $check = Start-Process -FilePath (Join-Path $package 'ADB_Monitor.exe') -ArgumentList '--check' -WindowStyle Hidden -PassThru -Wait
        Assert-That ($check.ExitCode -eq 0) 'launcher from the release ZIP'
    } else {
        foreach ($f in 'Install_ADB_Monitor.bat', 'Uninstall_ADB_Monitor.bat', 'adb_monitor.ps1', 'INSTRUKCJA.txt', 'README_EN.txt', 'CHANGELOG.md', 'icons') { Copy-Item -LiteralPath (Join-Path $root $f) -Destination $package -Recurse }
        & (Join-Path $root 'build\Build-Launcher.ps1') -OutputDirectory $package
    }
    & (Join-Path $PSScriptRoot 'fake-adb\Build-FakeAdb.ps1') -OutputDirectory (Join-Path $package 'tools\adb')
}

function Start-Bat([string]$path) {
    $saved = $env:PSExecutionPolicyPreference
    $env:PSExecutionPolicyPreference = $null
    try { Start-Process -FilePath $path -WindowStyle Hidden } finally { $env:PSExecutionPolicyPreference = $saved }
}

function Invoke-Installer([string]$picture, [bool]$expectAdbQuestion) {
    Start-Bat (Join-Path $package 'Install_ADB_Monitor.bat')
    $first = Wait-Until { foreach ($t in "Instalator ADB Monitor v$version", "ADB Monitor v$version Setup") { $h = Find-TestWindow $t $false; if ($h) { return $h } } } 40 'the installer window'
    $combo = [TestWindows]::Children($first) | Where-Object { [TestWindows]::Class($_) -like '*COMBOBOX*' } | Select-Object -First 1
    [TestWindows]::Select($combo, $(if ($pl) { 0 } else { 1 }))
    $window = Wait-Until { Find-TestWindow $text.Setup $false } 10 'the installer in the chosen language'
    Save-WindowPicture $window (Join-Path $Out "$($picture)_$Lang.png")
    [TestWindows]::Click((Wait-Until { Find-TestButton $window $text.Install } 10 'the Install button'))
    if ($expectAdbQuestion) {
        $question = Wait-Until { Find-TestWindow $text.Setup $true } 30 'the question about the running ADB'
        Assert-That ((Get-DialogText $question).Contains((Join-Path $program 'tools\adb\adb.exe'))) 'the installer asks about its own running ADB'
        [TestWindows]::Answer($question, 6)
        Start-Sleep -Seconds 1
    }
    $done = Wait-Until { Find-TestWindow $text.Setup $true } 60 'the last message of the installer'
    $message = Get-DialogText $done
    Save-WindowPicture $done (Join-Path $Out "$picture-done_$Lang.png")
    [TestWindows]::Close($done)
    Assert-That ($message.Contains($program)) "the installer finished: $($message -replace '\s+', ' ')"
}

New-Package
try {
    Write-Host '1. New installation'
    Invoke-Installer 'setup' $false
    foreach ($name in $links.Keys) { Assert-That (Test-Path -LiteralPath $links[$name]) "shortcut: $name" }
    $shell = New-Object -ComObject WScript.Shell
    foreach ($link in $links.Menu, $links.Desktop, $links.Autostart) {
        Assert-That ($shell.CreateShortcut($link).TargetPath -eq (Join-Path $program 'ADB_Monitor.exe')) 'shortcut starts the launcher'
    }
    Assert-That (-not (Test-Path -LiteralPath (Join-Path $program '.adb-monitor-install'))) 'install committed'
    foreach ($f in 'adb_monitor.ps1', 'ADB_Monitor.exe', 'Uninstall_ADB_Monitor.bat', 'tools\adb\adb.exe') { Assert-That (Test-Path -LiteralPath (Join-Path $program $f)) "file: $f" }
    Assert-That (-not (Test-Path -LiteralPath (Join-Path $program 'adb_monitor_config.txt'))) 'no settings in the program folder'
    $config = Join-Path $settings 'adb_monitor_config.txt'
    Assert-That ([IO.File]::ReadAllText($config) -match "Language=$Lang") 'settings in the user profile'

    Write-Host '2. First start'
    # The fake adb of the package brings its answers along, the installer copies only the real files.
    Copy-Item -Path (Join-Path $package 'tools\adb\*.txt') -Destination (Join-Path $program 'tools\adb')
    $monitor = Wait-Until { Get-MonitorProcess $program } 30 'the program after the installation'
    $consent = Wait-Until { foreach ($h in [TestWindows]::Top()) { if ([TestWindows]::Owner($h) -eq $monitor.ProcessId -and (Find-TestButton $h $text.No)) { return $h } } } 40 'the question about updates'
    Save-WindowPicture $consent (Join-Path $Out "first-start_$Lang.png")
    [TestWindows]::Click((Find-TestButton $consent $text.No))
    [void](Wait-Until { [IO.File]::ReadAllText($config) -match 'UpdateCheckMode=off' } 15 'the saved answer about updates')
    $panel = Wait-Until { foreach ($h in [TestWindows]::Top()) { if ([TestWindows]::Owner($h) -eq $monitor.ProcessId) { return $h } } } 15 'the panel after the first start'
    Start-Sleep -Seconds 6
    Save-WindowPicture $panel (Join-Path $Out "first-panel_$Lang.png")
    Assert-That (-not ([IO.File]::ReadAllText($config) -match 'FirstRun')) 'the first start is done only once'

    Write-Host '3. Update while the ADB of the program still runs'
    Stop-Process -Id $monitor.ProcessId -Force
    [void](Wait-Until { -not (Get-MonitorProcess $program) } 10 'the end of the program')
    if (-not (Get-Process -Name adb -ErrorAction SilentlyContinue)) { Start-Process -FilePath (Join-Path $program 'tools\adb\adb.exe') -ArgumentList 'track-devices -l' -WindowStyle Hidden }
    [IO.File]::Delete($links.Desktop)
    [IO.File]::WriteAllText($config, [IO.File]::ReadAllText($config).Replace('ChargeLimit=0', 'ChargeLimit=85'))
    Invoke-Installer 'setup-update' $true
    Assert-That (-not (Test-Path -LiteralPath $links.Desktop)) 'the removed desktop shortcut did not come back'
    Assert-That (Test-Path -LiteralPath $links.Autostart) 'the start with Windows is still on'
    Assert-That ([IO.File]::ReadAllText($config) -match 'ChargeLimit=85') 'the update kept the settings'
    [void](Wait-Until { Get-MonitorProcess $program } 30 'the program after the update')
    Start-Sleep -Seconds 4
    Stop-LabProcesses $program

    Write-Host '4. The uninstaller of the unpacked download means the installed program'
    Start-Bat (Join-Path $package 'Uninstall_ADB_Monitor.bat')
    $question = Wait-Until { Find-TestWindow $text.Uninstall $true } 40 'the question about removal'
    $asked = Get-DialogText $question
    Assert-That ($asked.Contains($program) -and -not $asked.Contains($package)) 'it names the folder of the installed program'
    [TestWindows]::Answer($question, 7)
    [void](Wait-Until { -not [TestWindows]::Visible($question) } 10 'the answer "No"')
    Assert-That (Test-Path -LiteralPath (Join-Path $program 'adb_monitor.ps1')) 'after "No" nothing is removed'

    Write-Host '5. Removal'
    [IO.File]::WriteAllText((Join-Path $settings 'charging-recovery.json'), '[{"Serial":"LAB0001","Kind":"root"}]')
    Start-Bat (Join-Path $program 'Uninstall_ADB_Monitor.bat')
    foreach ($step in 'the question about removal', 'the question about settings', 'the question about paused charging') {
        $question = Wait-Until { Find-TestWindow $text.Uninstall $true } 40 $step
        [TestWindows]::Answer($question, 6)
        [void](Wait-Until { -not [TestWindows]::Visible($question) } 10 "the answer to: $step")
    }
    $done = Wait-Until { Find-TestWindow $text.Uninstall $true } 40 'the last message of the uninstaller'
    [TestWindows]::Close($done)
    foreach ($name in $links.Keys) { Assert-That (-not (Test-Path -LiteralPath $links[$name])) "shortcut removed: $name" }
    Assert-That (-not (Test-Path -LiteralPath (Split-Path -Parent $links.Menu))) 'the Start Menu folder is gone'
    Assert-That (-not (Test-Path -LiteralPath $settings)) 'the settings are gone'
    Assert-That (-not (Test-Path -LiteralPath (Join-Path $program 'adb_monitor.ps1'))) 'the program is gone'
    Assert-That (Test-Path -LiteralPath (Join-Path $program 'tools\adb\adb.exe')) 'the external tools stay'
    Assert-That (-not (Test-Path -LiteralPath 'HKCU:\Software\Microsoft\Windows\CurrentVersion\Uninstall\ADBMonitor')) 'the entry in Windows settings is gone'
    Write-Host 'Installation test: OK'
} finally { Stop-LabProcesses $program }

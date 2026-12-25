@echo off
setlocal
set "BAT_FILE=%~f0"
powershell.exe -NoProfile -STA -ExecutionPolicy Bypass -WindowStyle Hidden -Command "$c=[System.IO.File]::ReadAllText($env:BAT_FILE,[System.Text.Encoding]::UTF8);$m='###PS_'+'START###';$i=$c.IndexOf($m);if($i -ge 0){&([scriptblock]::Create($c.Substring($i+$m.Length)))}"
exit /b %errorlevel%
###PS_START###
# ============================================================
# ADB Monitor v3.0.0 - Uninstaller (PL / EN)
# ============================================================
Add-Type -AssemblyName System.Windows.Forms
Add-Type -AssemblyName System.Drawing

$regPath      = "HKCU:\Software\Microsoft\Windows\CurrentVersion\Uninstall\ADBMonitor"
$InstallerDir = Split-Path -Parent $env:BAT_FILE
$InstallDir   = $null

# 1) Folder next to this .bat (normal case), 2) InstallLocation from the registry, 3) default %LOCALAPPDATA%\ADBMonitor
$candidates = @($InstallerDir)
try { $candidates += (Get-ItemProperty -LiteralPath $regPath -Name "InstallLocation" -ErrorAction SilentlyContinue).InstallLocation } catch { $null = $_ }
$candidates += (Join-Path $env:LOCALAPPDATA "ADBMonitor")
foreach ($c in $candidates) {
    if ($c -and (Test-Path -LiteralPath (Join-Path $c "adb_monitor.ps1"))) { $InstallDir = $c; break }
}
if (-not $InstallDir) { $InstallDir = $InstallerDir }
$InstallDir = [System.IO.Path]::GetFullPath($InstallDir).TrimEnd('\')

# Safety: never treat a drive root or a user/system folder as the application folder
function Test-SafeAppDir([string]$dir) {
    if (-not $dir) { return $false }
    $root = [System.IO.Path]::GetPathRoot($dir)
    if (-not $root -or $dir.Length -le $root.TrimEnd('\').Length) { return $false }
    $protected = @(
        $env:USERPROFILE, $env:LOCALAPPDATA, $env:APPDATA, $env:SystemRoot, $env:ProgramFiles, ${env:ProgramFiles(x86)}, $env:TEMP,
        [Environment]::GetFolderPath("Desktop"), [Environment]::GetFolderPath("MyDocuments"),
        (Join-Path $env:USERPROFILE "Downloads")
    )
    foreach ($pd in $protected) {
        if (-not $pd) { continue }
        try { if ($dir -ieq [System.IO.Path]::GetFullPath($pd).TrimEnd('\')) { return $false } } catch { $null = $_ }
    }
    return (Test-Path -LiteralPath (Join-Path $dir "adb_monitor.ps1"))
}
$appDirOk = Test-SafeAppDir $InstallDir

# Move working directory out of $InstallDir so Windows does not lock the folder
try { Set-Location -LiteralPath $env:TEMP } catch { $null = $_ }

# Settings of an installed copy (since 3.0.0). Older versions kept them in the program folder.
$SettingsDir = Join-Path $env:LOCALAPPDATA "ADB Monitor"

# Detect language from config or Windows UI
$uiLang = [System.Globalization.CultureInfo]::CurrentUICulture.TwoLetterISOLanguageName.ToUpper()
$Lang = if ($uiLang -eq "PL") { "PL" } else { "EN" }
foreach ($cfgFile in @((Join-Path $InstallDir "adb_monitor_config.txt"), (Join-Path $SettingsDir "adb_monitor_config.txt"))) {
    if (-not (Test-Path -LiteralPath $cfgFile)) { continue }
    foreach ($ln in (Get-Content -LiteralPath $cfgFile -Encoding UTF8 -ErrorAction SilentlyContinue)) {
        if ($ln -match '^\s*Language\s*=\s*(PL|EN)\s*$') { $Lang = $matches[1].ToUpper() }
    }
}

function Remove-OwnFiles([string]$dir, [string[]]$names) {
    # Only files known by name; the folder itself goes only when nothing else is left in it.
    if (-not (Test-Path -LiteralPath $dir)) { return }
    foreach ($name in $names) {
        $path = Join-Path $dir $name
        if (Test-Path -LiteralPath $path -PathType Leaf) { Remove-Item -LiteralPath $path -Force -ErrorAction SilentlyContinue }
    }
}

function Remove-EmptyFolder([string]$dir) {
    if ((Test-Path -LiteralPath $dir) -and @(Get-ChildItem -LiteralPath $dir -Force -ErrorAction SilentlyContinue).Count -eq 0) {
        try { [System.IO.Directory]::Delete($dir, $false) } catch { $null = $_ }
    }
}

function Remove-Shortcuts([string]$desktop, [string]$startup, [string]$programs) {
    Remove-OwnFiles $desktop @("ADB Monitor.lnk")
    Remove-OwnFiles $startup @("ADB Monitor.lnk")
    $startMenuDir = Join-Path $programs "ADB Monitor"
    Remove-OwnFiles $startMenuDir @("ADB Monitor.lnk", "Odinstaluj ADB Monitor.lnk", "Uninstall ADB Monitor.lnk")
    Remove-EmptyFolder $startMenuDir
}

$T = if ($Lang -eq "PL") {
    @{
        Title       = "Deinstalator ADB Monitor v3.0.0"
        Confirm     = "Czy na pewno chcesz odinstalować ADB Monitor z folderu:`r`n$InstallDir`r`n`r`nZostaną usunięte skróty (Menu Start, Pulpit, Autostart), pliki programu, oraz wpis w programach Windows. Narzędzia zewnętrzne pozostaną na dysku."
        KeepCfg     = "Czy usunąć także ustawienia programu (język, limit ładowania, ścieżki narzędzi)?`r`n`r`nTAK = usuń program i ustawienia`r`nNIE = zachowaj ustawienia na przyszłość"
        NotAppDir   = "Folder:`r`n$InstallDir`r`nnie wygląda na folder ADB Monitor (brak adb_monitor.ps1 lub folder systemowy / główny dysku).`r`n`r`nZostaną usunięte tylko skróty i wpis w programach Windows - żadne pliki nie zostaną skasowane.`r`n`r`nKontynuować?"
        Done        = "ADB Monitor został pomyślnie odinstalowany."
        Leftover    = "`r`n`r`nFolder zawiera inne pliki, więc nie został usunięty:`r`n$InstallDir"
    }
} else {
    @{
        Title       = "ADB Monitor v3.0.0 Uninstaller"
        Confirm     = "Are you sure you want to uninstall ADB Monitor from:`r`n$InstallDir`r`n`r`nThis will remove Start Menu, Desktop, Startup shortcuts, the program files, and the Windows Apps entry. External tools will be preserved."
        KeepCfg     = "Do you also want to delete the settings (language, charge limit, tool paths)?`r`n`r`nYES = delete the program and its settings`r`nNO = keep the settings for later"
        NotAppDir   = "The folder:`r`n$InstallDir`r`ndoes not look like an ADB Monitor folder (no adb_monitor.ps1, or a system / drive root folder).`r`n`r`nOnly shortcuts and the Windows Apps entry will be removed - no files will be deleted.`r`n`r`nContinue?"
        Done        = "ADB Monitor has been uninstalled successfully."
        Leftover    = "`r`n`r`nThe folder contains other files, so it was kept:`r`n$InstallDir"
    }
}

$yesNo = [System.Windows.Forms.MessageBoxButtons]::YesNo
$qIcon = [System.Windows.Forms.MessageBoxIcon]::Question
if ($appDirOk) {
    $ans = [System.Windows.Forms.MessageBox]::Show($T.Confirm, $T.Title, $yesNo, $qIcon)
} else {
    $ans = [System.Windows.Forms.MessageBox]::Show($T.NotAppDir, $T.Title, $yesNo, [System.Windows.Forms.MessageBoxIcon]::Warning)
}
if ($ans -ne [System.Windows.Forms.DialogResult]::Yes) { exit 0 }

$removeAll = $false
if ($appDirOk) {
    $delCfg = [System.Windows.Forms.MessageBox]::Show($T.KeepCfg, $T.Title, $yesNo, $qIcon)
    $removeAll = ($delCfg -eq [System.Windows.Forms.DialogResult]::Yes)
}

# Never kill a running monitor or discard a pending power recovery.
if ($appDirOk) {
    $running = $null
    if ([Threading.Mutex]::TryOpenExisting('Local\ADBMonitorTrayApp',[ref]$running)) {
        $running.Dispose()
        $msg = if ($Lang -eq 'PL') { 'Zamknij ADB Monitor z menu zasobnika i spróbuj ponownie.' } else { 'Exit ADB Monitor from the tray and retry.' }
        [void][Windows.Forms.MessageBox]::Show($msg,'ADB Monitor')
        exit 1
    }
    foreach ($dir in $InstallDir, $SettingsDir) {
        $recovery = Join-Path $dir 'charging-recovery.json'
        if ([IO.File]::Exists($recovery) -and [IO.File]::ReadAllText($recovery).Trim() -ne '[]') {
            $msg = if ($Lang -eq 'PL') { 'Ładowanie telefonu jest nadal wstrzymane. Uruchom ADB Monitor, podłącz telefon i wznów ładowanie, a potem odinstaluj program.' } else { 'Charging of the phone is still paused. Start ADB Monitor, connect the phone and resume charging, then uninstall the program.' }
            [void][Windows.Forms.MessageBox]::Show($msg, 'ADB Monitor')
            exit 1
        }
    }
}

# 2. Remove shortcuts
Remove-Shortcuts ([Environment]::GetFolderPath("Desktop")) ([Environment]::GetFolderPath("Startup")) ([Environment]::GetFolderPath("Programs"))

# 3. Remove HKCU Uninstall registry entry and the toast notification app id
if (Test-Path -LiteralPath $regPath) {
    Remove-Item -LiteralPath $regPath -Recurse -Force -ErrorAction SilentlyContinue
}
$toastKey = "HKCU:\Software\Classes\AppUserModelId\ADBMonitor.Tray"
if (Test-Path -LiteralPath $toastKey) {
    Remove-Item -LiteralPath $toastKey -Recurse -Force -ErrorAction SilentlyContinue
}

# 3b. Settings and program data outside the program folder (ADBMonitor_data: up to 2.8.0, read-only program folder)
$dataFiles = @("uad_lists.json", "app_names.json", "adb_monitor_debug.log", "adb_monitor_debug.log.1")
$settingsFiles = @("adb_monitor_config.txt", "adb_monitor_config.txt.damaged", "adb_path.txt", "scrcpy_path.txt", "ffmpeg_path.txt",
                   "gnirehtet_path.txt", "aapt2_path.txt", "bundletool_path.txt", "charging-recovery.json")
foreach ($dir in $SettingsDir, (Join-Path $env:LOCALAPPDATA "ADBMonitor_data")) {
    Remove-OwnFiles $dir $dataFiles
    if ($removeAll) { Remove-OwnFiles $dir $settingsFiles }
    Remove-EmptyFolder $dir
}

# 4. Remove ONLY files that belong to ADB Monitor (no blind "rmdir /s" of the whole folder)
$delayedCmd = $null
$leftover = $false
if ($appDirOk) {
    $items = @("adb_monitor.ps1", "ADB_Monitor.exe", "charging-recovery.json", "INSTRUKCJA.txt", "README_EN.txt", "CHANGELOG.md", "Start_ADB_Monitor.bat") + $dataFiles
    if ($removeAll) { $items += $settingsFiles }
    $iconsDir = Join-Path $InstallDir 'icons'
    if ([IO.Directory]::Exists($iconsDir) -and -not ([IO.File]::GetAttributes($iconsDir) -band [IO.FileAttributes]::ReparsePoint)) {
        foreach ($name in 'connected-error.ico','usb-connected-256.ico','usb-disconnected-256.ico','usb-disconnected-256_2.ico') {
            $items += "icons\$name"
        }
    }
    Remove-OwnFiles $InstallDir ($items + "tools\README_TOOLS.txt")
    Remove-EmptyFolder $iconsDir
    Remove-EmptyFolder (Join-Path $InstallDir 'tools')
    $selfUninst = Join-Path $InstallDir "Uninstall_ADB_Monitor.bat"
    $others = @(Get-ChildItem -LiteralPath $InstallDir -Force -ErrorAction SilentlyContinue | Where-Object { $_.Name -ne "Uninstall_ADB_Monitor.bat" })
    if ($others.Count -gt 0 -and $removeAll) { $leftover = $true }
    if (Test-Path -LiteralPath $selfUninst) {
        # "rd" WITHOUT /s removes the folder only if it is empty after deleting this .bat
        $delayedCmd = "/d /s /c `"ping -n 3 127.0.0.1 >nul & del /f /q `"$selfUninst`" & rd `"$InstallDir`" 2>nul`""
    } elseif ($others.Count -eq 0) {
        try { [System.IO.Directory]::Delete($InstallDir, $false) } catch { $null = $_ }
    }
}

$doneText = $T.Done
if ($leftover) { $doneText += $T.Leftover }
[System.Windows.Forms.MessageBox]::Show($doneText, $T.Title, [System.Windows.Forms.MessageBoxButtons]::OK, [System.Windows.Forms.MessageBoxIcon]::Information) | Out-Null

# Schedule delayed self-removal AFTER the MessageBox closes so no handle locks $InstallDir
if ($delayedCmd) {
    Start-Process "cmd.exe" -WorkingDirectory $env:TEMP -ArgumentList $delayedCmd -WindowStyle Hidden
}

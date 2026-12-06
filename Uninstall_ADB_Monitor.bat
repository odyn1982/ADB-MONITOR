@echo off
setlocal
set "BAT_FILE=%~f0"
powershell.exe -NoProfile -STA -ExecutionPolicy Bypass -WindowStyle Hidden -Command "$c=[System.IO.File]::ReadAllText($env:BAT_FILE,[System.Text.Encoding]::UTF8);$m='###PS_'+'START###';$i=$c.IndexOf($m);if($i -ge 0){&([scriptblock]::Create($c.Substring($i+$m.Length)))}"
exit /b %errorlevel%
###PS_START###
# ============================================================
# ADB Monitor v2.7.0 - Uninstaller (PL / EN)
# ============================================================
Add-Type -AssemblyName System.Windows.Forms
Add-Type -AssemblyName System.Drawing

$regPath      = "HKCU:\Software\Microsoft\Windows\CurrentVersion\Uninstall\ADBMonitor"
$InstallerDir = Split-Path -Parent $env:BAT_FILE
$InstallDir   = $null

# 1) Folder next to this .bat (normal case), 2) InstallLocation from the registry, 3) default %LOCALAPPDATA%\ADBMonitor
$candidates = @($InstallerDir)
try { $candidates += (Get-ItemProperty -LiteralPath $regPath -Name "InstallLocation" -ErrorAction SilentlyContinue).InstallLocation } catch {}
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
        try { if ($dir -ieq [System.IO.Path]::GetFullPath($pd).TrimEnd('\')) { return $false } } catch {}
    }
    return (Test-Path -LiteralPath (Join-Path $dir "adb_monitor.ps1"))
}
$appDirOk = Test-SafeAppDir $InstallDir

# Move working directory out of $InstallDir so Windows does not lock the folder
try { Set-Location -LiteralPath $env:TEMP } catch {}

# Detect language from config or Windows UI
$uiLang = [System.Globalization.CultureInfo]::CurrentUICulture.TwoLetterISOLanguageName.ToUpper()
$Lang = if ($uiLang -eq "PL") { "PL" } else { "EN" }
$cfgFile = Join-Path $InstallDir "adb_monitor_config.txt"
if (Test-Path -LiteralPath $cfgFile) {
    try {
        foreach ($ln in (Get-Content -LiteralPath $cfgFile -Encoding UTF8 -ErrorAction SilentlyContinue)) {
            if ($ln -match '^\s*Language\s*=\s*(PL|EN)\s*$') { $Lang = $matches[1].ToUpper() }
        }
    } catch {}
}

$T = if ($Lang -eq "PL") {
    @{
        Title       = "Deinstalator ADB Monitor v2.7.0"
        Confirm     = "Czy na pewno chcesz odinstalować ADB Monitor z folderu:`r`n$InstallDir`r`n`r`nZostaną usunięte skróty (Menu Start, Pulpit, Autostart), pliki programu, folder tools\ oraz wpis w programach Windows."
        KeepCfg     = "Czy usunąć także zapisane ustawienia (adb_monitor_config.txt, ścieżki narzędzi, komendy Shizuku/Porter)?`r`n`r`nTAK = usuń wszystko całkowicie`r`nNIE = zachowaj plik konfiguracji na przyszłość"
        NotAppDir   = "Folder:`r`n$InstallDir`r`nnie wygląda na folder ADB Monitor (brak adb_monitor.ps1 lub folder systemowy / główny dysku).`r`n`r`nZostaną usunięte tylko skróty i wpis w programach Windows - żadne pliki nie zostaną skasowane.`r`n`r`nKontynuować?"
        Done        = "ADB Monitor został pomyślnie odinstalowany."
        Leftover    = "`r`n`r`nFolder zawiera inne pliki, więc nie został usunięty:`r`n$InstallDir"
    }
} else {
    @{
        Title       = "ADB Monitor v2.7.0 Uninstaller"
        Confirm     = "Are you sure you want to uninstall ADB Monitor from:`r`n$InstallDir`r`n`r`nThis will remove Start Menu, Desktop, Startup shortcuts, the program files, the tools\ folder, and the Windows Apps entry."
        KeepCfg     = "Do you also want to delete saved settings (adb_monitor_config.txt, tool paths, Shizuku/Porter commands)?`r`n`r`nYES = delete everything completely`r`nNO = keep configuration files for future use"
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

# 1. Stop ADB Monitor started from THIS folder and adb / scrcpy / ffmpeg running from it
if ($appDirOk) {
    $prefix = $InstallDir + '\'
    try {
        $procs = Get-CimInstance Win32_Process -Filter "Name = 'powershell.exe' OR Name = 'pwsh.exe'" -ErrorAction SilentlyContinue
        foreach ($p in $procs) {
            if ($p.ProcessId -ne $PID -and $p.CommandLine -and $p.CommandLine -match 'adb_monitor.*\.ps1' -and
                $p.CommandLine.IndexOf($InstallDir, [System.StringComparison]::OrdinalIgnoreCase) -ge 0) {
                try { Stop-Process -Id $p.ProcessId -Force -ErrorAction SilentlyContinue } catch {}
            }
        }
        $toolProcs = Get-CimInstance Win32_Process -Filter "Name = 'adb.exe' OR Name = 'scrcpy.exe' OR Name = 'ffmpeg.exe' OR Name = 'ffprobe.exe' OR Name = 'gnirehtet.exe' OR Name = 'aapt2.exe'" -ErrorAction SilentlyContinue
        foreach ($ap in $toolProcs) {
            if ($ap.ExecutablePath -and $ap.ExecutablePath.StartsWith($prefix, [System.StringComparison]::OrdinalIgnoreCase)) {
                try { Stop-Process -Id $ap.ProcessId -Force -ErrorAction SilentlyContinue } catch {}
            }
        }
    } catch {}
    Start-Sleep -Milliseconds 600
}

# 2. Remove shortcuts
foreach ($sc in @(
    (Join-Path ([Environment]::GetFolderPath("Desktop")) "ADB Monitor.lnk"),
    (Join-Path ([Environment]::GetFolderPath("Startup")) "ADB Monitor.lnk")
)) {
    if (Test-Path -LiteralPath $sc) { Remove-Item -LiteralPath $sc -Force -ErrorAction SilentlyContinue }
}
$startMenuDir = Join-Path ([Environment]::GetFolderPath("Programs")) "ADB Monitor"
if (Test-Path -LiteralPath $startMenuDir) {
    Remove-Item -LiteralPath $startMenuDir -Recurse -Force -ErrorAction SilentlyContinue
}

# 3. Remove HKCU Uninstall registry entry and the toast notification app id
if (Test-Path -LiteralPath $regPath) {
    Remove-Item -LiteralPath $regPath -Recurse -Force -ErrorAction SilentlyContinue
}
$toastKey = "HKCU:\Software\Classes\AppUserModelId\ADBMonitor.Tray"
if (Test-Path -LiteralPath $toastKey) {
    Remove-Item -LiteralPath $toastKey -Recurse -Force -ErrorAction SilentlyContinue
}

# 3b. Fallback data folder (used when the program folder was read-only): debug log and UAD list only
$dataDir = Join-Path $env:LOCALAPPDATA "ADBMonitor_data"
foreach ($df in @("uad_lists.json", "adb_monitor_debug.log", "adb_monitor_debug.log.1")) {
    $dp = Join-Path $dataDir $df
    if (Test-Path -LiteralPath $dp) { Remove-Item -LiteralPath $dp -Force -ErrorAction SilentlyContinue }
}
if ((Test-Path -LiteralPath $dataDir) -and @(Get-ChildItem -LiteralPath $dataDir -Force -ErrorAction SilentlyContinue).Count -eq 0) {
    Remove-Item -LiteralPath $dataDir -Force -ErrorAction SilentlyContinue
}

# 4. Remove ONLY files that belong to ADB Monitor (no blind "rmdir /s" of the whole folder)
$delayedCmd = $null
$leftover = $false
if ($appDirOk) {
    $items = @("adb_monitor.ps1", "icons", "tools", "platform-tools", "INSTRUKCJA.txt", "README_EN.txt", "CHANGELOG.md", "Start_ADB_Monitor.bat",
               "uad_lists.json", "adb_monitor_debug.log", "adb_monitor_debug.log.1")
    if ($removeAll) {
        $items += @("adb_monitor_config.txt", "adb_path.txt", "scrcpy_path.txt", "ffmpeg_path.txt",
                    "gnirehtet_path.txt", "aapt2_path.txt", "bundletool_path.txt")
    }
    foreach ($item in $items) {
        $p = Join-Path $InstallDir $item
        if (Test-Path -LiteralPath $p) { Remove-Item -LiteralPath $p -Recurse -Force -ErrorAction SilentlyContinue }
    }
    $selfUninst = Join-Path $InstallDir "Uninstall_ADB_Monitor.bat"
    $others = @(Get-ChildItem -LiteralPath $InstallDir -Force -ErrorAction SilentlyContinue | Where-Object { $_.Name -ne "Uninstall_ADB_Monitor.bat" })
    if ($others.Count -gt 0 -and $removeAll) { $leftover = $true }
    if (Test-Path -LiteralPath $selfUninst) {
        # "rd" WITHOUT /s removes the folder only if it is empty after deleting this .bat
        $delayedCmd = "/d /s /c `"ping -n 3 127.0.0.1 >nul & del /f /q `"$selfUninst`" & rd `"$InstallDir`" 2>nul`""
    } elseif ($others.Count -eq 0) {
        try { [System.IO.Directory]::Delete($InstallDir, $false) } catch {}
    }
}

$doneText = $T.Done
if ($leftover) { $doneText += $T.Leftover }
[System.Windows.Forms.MessageBox]::Show($doneText, $T.Title, [System.Windows.Forms.MessageBoxButtons]::OK, [System.Windows.Forms.MessageBoxIcon]::Information) | Out-Null

# Schedule delayed self-removal AFTER the MessageBox closes so no handle locks $InstallDir
if ($delayedCmd) {
    Start-Process "cmd.exe" -WorkingDirectory $env:TEMP -ArgumentList $delayedCmd -WindowStyle Hidden
}

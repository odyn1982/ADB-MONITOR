@echo off
setlocal
set "BAT_FILE=%~f0"
powershell.exe -NoProfile -STA -ExecutionPolicy Bypass -WindowStyle Hidden -Command "$c=[System.IO.File]::ReadAllText($env:BAT_FILE,[System.Text.Encoding]::UTF8);$m='###PS_'+'START###';$i=$c.IndexOf($m);if($i -ge 0){&([scriptblock]::Create($c.Substring($i+$m.Length)))}"
exit /b %errorlevel%
###PS_START###
# ============================================================
# ADB Monitor v2.6 - Uninstaller (PL / EN)
# ============================================================
Add-Type -AssemblyName System.Windows.Forms
Add-Type -AssemblyName System.Drawing

$InstallerDir = Split-Path -Parent $env:BAT_FILE
$InstallDir   = $InstallerDir
if (-not (Test-Path (Join-Path $InstallDir "adb_monitor.ps1"))) {
    $fallback = Join-Path $env:LOCALAPPDATA "ADBMonitor"
    if (Test-Path $fallback) { $InstallDir = $fallback }
}

# Move working directory out of $InstallDir so Windows does not lock the folder during rmdir
try { Set-Location $env:TEMP } catch {}

# Detect language from config or Windows UI
$uiLang = [System.Globalization.CultureInfo]::CurrentUICulture.TwoLetterISOLanguageName.ToUpper()
$Lang = if ($uiLang -eq "PL") { "PL" } else { "EN" }
$cfgFile = Join-Path $InstallDir "adb_monitor_config.txt"
if (Test-Path $cfgFile) {
    try {
        foreach ($ln in (Get-Content $cfgFile -Encoding UTF8 -ErrorAction SilentlyContinue)) {
            if ($ln -match '^\s*Language\s*=\s*(PL|EN)\s*$') { $Lang = $matches[1].ToUpper() }
        }
    } catch {}
}

$T = if ($Lang -eq "PL") {
    @{
        Title       = "Deinstalator ADB Monitor v2.6"
        Confirm     = "Czy na pewno chcesz odinstalować ADB Monitor z folderu:`r`n$InstallDir`r`n`r`nZostaną usunięte skróty (Menu Start, Pulpit, Autostart), folder tools\ oraz wpis w programach Windows."
        KeepCfg     = "Czy usunąć także zapisane ustawienia (adb_monitor_config.txt, ścieżki narzędzi, komendy Shizuku/Porter)?`r`n`r`nTAK = usuń wszystko całkowicie`r`nNIE = zachowaj plik konfiguracji na przyszłość"
        Done        = "ADB Monitor został pomyślnie odinstalowany."
    }
} else {
    @{
        Title       = "ADB Monitor v2.6 Uninstaller"
        Confirm     = "Are you sure you want to uninstall ADB Monitor from:`r`n$InstallDir`r`n`r`nThis will remove Start Menu, Desktop, Startup shortcuts, the tools\ folder, and the Windows Apps entry."
        KeepCfg     = "Do you also want to delete saved settings (adb_monitor_config.txt, tool paths, Shizuku/Porter commands)?`r`n`r`nYES = delete everything completely`r`nNO = keep configuration files for future use"
        Done        = "ADB Monitor has been uninstalled successfully."
    }
}

$ans = [System.Windows.Forms.MessageBox]::Show($T.Confirm, $T.Title, [System.Windows.Forms.MessageBoxButtons]::YesNo, [System.Windows.Forms.MessageBoxIcon]::Question)
if ($ans -ne [System.Windows.Forms.DialogResult]::Yes) { exit 0 }

$delCfg = [System.Windows.Forms.MessageBox]::Show($T.KeepCfg, $T.Title, [System.Windows.Forms.MessageBoxButtons]::YesNo, [System.Windows.Forms.MessageBoxIcon]::Question)
$removeAll = ($delCfg -eq [System.Windows.Forms.DialogResult]::Yes)

# 1. Stop running ADB Monitor & local adb.exe processes
try {
    $procs = Get-CimInstance Win32_Process -Filter "Name = 'powershell.exe' OR Name = 'pwsh.exe'" -ErrorAction SilentlyContinue
    foreach ($p in $procs) {
        if ($p.ProcessId -ne $PID -and $p.CommandLine -match 'adb_monitor.*\.ps1') {
            try { Stop-Process -Id $p.ProcessId -Force -ErrorAction SilentlyContinue } catch {}
        }
    }
    $adbProcs = Get-CimInstance Win32_Process -Filter "Name = 'adb.exe'" -ErrorAction SilentlyContinue
    foreach ($ap in $adbProcs) {
        if ($ap.ExecutablePath -and $ap.ExecutablePath -like "$InstallDir*") {
            try { Stop-Process -Id $ap.ProcessId -Force -ErrorAction SilentlyContinue } catch {}
        }
    }
} catch {}
Start-Sleep -Milliseconds 400

# 2. Remove shortcuts
$shortcuts = @(
    (Join-Path ([Environment]::GetFolderPath("Desktop")) "ADB Monitor.lnk"),
    (Join-Path ([Environment]::GetFolderPath("Startup")) "ADB Monitor.lnk")
)
foreach ($sc in $shortcuts) {
    if (Test-Path $sc) { Remove-Item $sc -Force -ErrorAction SilentlyContinue }
}
$startMenuDir = Join-Path ([Environment]::GetFolderPath("Programs")) "ADB Monitor"
if (Test-Path $startMenuDir) {
    Remove-Item $startMenuDir -Recurse -Force -ErrorAction SilentlyContinue
}

# 3. Remove HKCU Uninstall registry entry
$regPath = "HKCU:\Software\Microsoft\Windows\CurrentVersion\Uninstall\ADBMonitor"
if (Test-Path $regPath) {
    Remove-Item $regPath -Recurse -Force -ErrorAction SilentlyContinue
}

# 4. Remove application files (keep self-deletion until after MessageBox closes)
$delayedCmd = $null
if (Test-Path $InstallDir) {
    if ($removeAll) {
        $delayedCmd = "/c ping -n 2 127.0.0.1 >nul & rmdir /s /q `"$InstallDir`""
    } else {
        foreach ($item in @("adb_monitor.ps1", "icons", "tools", "platform-tools", "INSTRUKCJA.txt", "README_EN.txt", "Start_ADB_Monitor.bat")) {
            $p = Join-Path $InstallDir $item
            if (Test-Path $p) { Remove-Item $p -Recurse -Force -ErrorAction SilentlyContinue }
        }
        $selfUninst = Join-Path $InstallDir "Uninstall_ADB_Monitor.bat"
        if (Test-Path $selfUninst) {
            $delayedCmd = "/c ping -n 2 127.0.0.1 >nul & del /f /q `"$selfUninst`""
        }
    }
}

[System.Windows.Forms.MessageBox]::Show($T.Done, $T.Title, [System.Windows.Forms.MessageBoxButtons]::OK, [System.Windows.Forms.MessageBoxIcon]::Information) | Out-Null

# Schedule delayed cleanup AFTER user closes MessageBox so no handle locks $InstallDir
if ($delayedCmd) {
    Start-Process "cmd.exe" -WorkingDirectory $env:TEMP -ArgumentList $delayedCmd -WindowStyle Hidden
}

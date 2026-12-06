# ============================================================
# ADB Monitor Installer v2.2 (PL / EN)
# ============================================================
$script:AppVersion = "2.2"

[Console]::OutputEncoding = [System.Text.Encoding]::UTF8
$OutputEncoding = [System.Text.Encoding]::UTF8

$InstallDir  = Join-Path $env:LOCALAPPDATA "ADBMonitor"
$StartupDir  = [Environment]::GetFolderPath("Startup")
$DesktopDir  = [Environment]::GetFolderPath("Desktop")
$StartMenuDir = Join-Path ([Environment]::GetFolderPath("Programs")) ""

$PlScriptSrc = Join-Path $PSScriptRoot "adb_monitor.ps1"
$EnScriptSrc = Join-Path $PSScriptRoot "adb_monitor_en.ps1"
$PlDocSrc    = Join-Path $PSScriptRoot "INSTRUKCJA.txt"
$EnDocSrc    = Join-Path $PSScriptRoot "README_EN.txt"

$HasPl = Test-Path $PlScriptSrc
$HasEn = Test-Path $EnScriptSrc

function Stop-RunningAdbMonitor {
    try {
        $procs = Get-CimInstance Win32_Process -Filter "Name = 'powershell.exe' OR Name = 'pwsh.exe'" -ErrorAction SilentlyContinue |
            Where-Object { $_.CommandLine -and $_.CommandLine -match 'adb_monitor(_en)?\.ps1' }
        foreach ($p in $procs) {
            Stop-Process -Id $p.ProcessId -Force -ErrorAction SilentlyContinue
        }
        Start-Sleep -Milliseconds 400
    } catch {}
}

function Find-ExistingAdb {
    $cmd = Get-Command adb -ErrorAction SilentlyContinue
    if ($cmd -and (Test-Path $cmd.Source)) { return $cmd.Source }

    $candidates = @(
        (Join-Path $PSScriptRoot "adb.exe"),
        (Join-Path $PSScriptRoot "platform-tools\adb.exe"),
        (Join-Path $InstallDir "platform-tools\adb.exe"),
        (Join-Path $InstallDir "adb.exe"),
        "$env:LOCALAPPDATA\Android\Sdk\platform-tools\adb.exe",
        "C:\platform-tools\adb.exe",
        "C:\adb\adb.exe",
        "${env:ProgramFiles(x86)}\Minimal ADB and Fastboot\adb.exe",
        "$env:ProgramFiles\Minimal ADB and Fastboot\adb.exe",
        "$env:USERPROFILE\Downloads\platform-tools\adb.exe",
        "$env:USERPROFILE\Desktop\platform-tools\adb.exe"
    )
    foreach ($p in $candidates) {
        if ($p -and (Test-Path $p)) { return $p }
    }
    return $null
}

function New-TrayShortcut([string]$lnkPath, [string]$targetScript, [string]$workDir, [string]$desc) {
    $ws = New-Object -ComObject WScript.Shell
    $sc = $ws.CreateShortcut($lnkPath)
    $sc.TargetPath = "$env:SystemRoot\System32\WindowsPowerShell\v1.0\powershell.exe"
    $sc.Arguments = "-NoProfile -WindowStyle Hidden -ExecutionPolicy Bypass -File `"$targetScript`""
    $sc.WorkingDirectory = $workDir
    $sc.IconLocation = "$env:SystemRoot\System32\WindowsPowerShell\v1.0\powershell.exe,0"
    $sc.Description = $desc
    $sc.Save()
}

function Read-YesNo([string]$prompt, [bool]$defaultYes = $true) {
    $hint = if ($defaultYes) { "[T/n]" } else { "[t/N]" }
    $ans = (Read-Host "$prompt $hint").Trim()
    if (-not $ans) { return $defaultYes }
    return ($ans -match '^(t|tak|y|yes)$')
}

function Read-YesNoEn([string]$prompt, [bool]$defaultYes = $true) {
    $hint = if ($defaultYes) { "[Y/n]" } else { "[y/N]" }
    $ans = (Read-Host "$prompt $hint").Trim()
    if (-not $ans) { return $defaultYes }
    return ($ans -match '^(y|yes|t|tak)$')
}

Clear-Host
Write-Host "============================================================" -ForegroundColor Cyan
Write-Host "  ADB MONITOR v$($script:AppVersion) - INSTALLER / INSTALATOR" -ForegroundColor Cyan
Write-Host "============================================================" -ForegroundColor Cyan
Write-Host ""
Write-Host "Wybierz opcję / Choose an option:"
if ($HasPl) { Write-Host "  [1] Zainstaluj wersję polską  (adb_monitor.ps1)" }
if ($HasEn) { Write-Host "  [2] Install English version   (adb_monitor_en.ps1)" }
Write-Host "  [3] Odinstaluj / Uninstall ADB Monitor"
Write-Host "  [0] Wyjście / Exit"
Write-Host ""

$choice = (Read-Host "Wybór / Choice").Trim()

if ($choice -eq "0" -or -not $choice) { exit }

# --- UNINSTALL ---
if ($choice -eq "3") {
    Write-Host ""
    Write-Host "Zatrzymywanie ADB Monitor / Stopping ADB Monitor..." -ForegroundColor Yellow
    Stop-RunningAdbMonitor

    $shortcuts = @(
        (Join-Path $StartupDir "ADB Monitor.lnk"),
        (Join-Path $DesktopDir "ADB Monitor.lnk"),
        (Join-Path $StartMenuDir "ADB Monitor.lnk")
    )
    foreach ($sc in $shortcuts) {
        if (Test-Path $sc) {
            Remove-Item $sc -Force -ErrorAction SilentlyContinue
            Write-Host "  Usunięto skrót / Removed shortcut: $sc"
        }
    }

    if (Test-Path $InstallDir) {
        Remove-Item $InstallDir -Recurse -Force -ErrorAction SilentlyContinue
        Write-Host "  Usunięto folder / Removed folder: $InstallDir"
    }

    Write-Host ""
    Write-Host "Gotowe! ADB Monitor został odinstalowany." -ForegroundColor Green
    Write-Host "Done! ADB Monitor has been uninstalled. (Saved logs on Desktop were kept.)" -ForegroundColor Green
    Write-Host ""
    Read-Host "Naciśnij Enter, aby zamknąć / Press Enter to close"
    exit
}

$isPl = ($choice -eq "1")
if ($isPl -and -not $HasPl) {
    Write-Host "Brak pliku adb_monitor.ps1 obok instalatora!" -ForegroundColor Red
    Read-Host "Naciśnij Enter, aby zamknąć"
    exit 1
}
if (-not $isPl -and $choice -ne "2") {
    Write-Host "Nieprawidłowy wybór / Invalid selection." -ForegroundColor Red
    Read-Host "Naciśnij Enter / Press Enter"
    exit 1
}
if (-not $isPl -and -not $HasEn) {
    Write-Host "Missing adb_monitor_en.ps1 next to the installer!" -ForegroundColor Red
    Read-Host "Press Enter to close"
    exit 1
}

$srcScript   = if ($isPl) { $PlScriptSrc } else { $EnScriptSrc }
$srcDoc      = if ($isPl) { $PlDocSrc } else { $EnDocSrc }
$scriptName  = Split-Path $srcScript -Leaf
$docName     = Split-Path $srcDoc -Leaf
$dstScript   = Join-Path $InstallDir $scriptName
$dstDoc      = Join-Path $InstallDir $docName

Write-Host ""
if ($isPl) {
    Write-Host "Folder instalacji: $InstallDir" -ForegroundColor Gray
    Write-Host "Zatrzymywanie ewentualnej starszej kopii..." -ForegroundColor Yellow
} else {
    Write-Host "Install folder: $InstallDir" -ForegroundColor Gray
    Write-Host "Stopping any running instance..." -ForegroundColor Yellow
}
Stop-RunningAdbMonitor

New-Item -ItemType Directory -Path $InstallDir -Force | Out-Null
Copy-Item -Path $srcScript -Destination $dstScript -Force
if (Test-Path $srcDoc) {
    Copy-Item -Path $srcDoc -Destination $dstDoc -Force
}

# --- Locate or download Android Platform-Tools (adb.exe) ---
$adbFound = Find-ExistingAdb
if ($adbFound) {
    if ($isPl) {
        Write-Host "Znaleziono adb.exe: $adbFound" -ForegroundColor Green
    } else {
        Write-Host "Found adb.exe: $adbFound" -ForegroundColor Green
    }
    Set-Content -Path (Join-Path $InstallDir "adb_path.txt") -Value $adbFound -Force -Encoding UTF8
} else {
    Write-Host ""
    if ($isPl) {
        Write-Host "Nie znaleziono adb.exe (Android Platform-Tools) na tym komputerze." -ForegroundColor Yellow
        $dl = Read-YesNo "Czy pobrać automatycznie oficjalne Android Platform-Tools od Google?" $true
    } else {
        Write-Host "Could not find adb.exe (Android Platform-Tools) on this PC." -ForegroundColor Yellow
        $dl = Read-YesNoEn "Download official Google Android Platform-Tools automatically?" $true
    }

    if ($dl) {
        $zipUrl  = "https://dl.google.com/android/repository/platform-tools-latest-windows.zip"
        $zipTmp  = Join-Path $env:TEMP "adb_monitor_platform_tools.zip"
        $ptDir   = Join-Path $InstallDir "platform-tools"
        try {
            [Net.ServicePointManager]::SecurityProtocol = [Net.SecurityProtocolType]::Tls12
            if ($isPl) { Write-Host "Pobieranie platform-tools-latest-windows.zip..." -ForegroundColor Cyan }
            else { Write-Host "Downloading platform-tools-latest-windows.zip..." -ForegroundColor Cyan }

            Invoke-WebRequest -Uri $zipUrl -OutFile $zipTmp -UseBasicParsing

            if ($isPl) { Write-Host "Rozpakowywanie do $InstallDir..." -ForegroundColor Cyan }
            else { Write-Host "Extracting to $InstallDir..." -ForegroundColor Cyan }

            if (Test-Path $ptDir) { Remove-Item $ptDir -Recurse -Force -ErrorAction SilentlyContinue }
            Expand-Archive -Path $zipTmp -DestinationPath $InstallDir -Force
            Remove-Item $zipTmp -Force -ErrorAction SilentlyContinue

            $downloadedAdb = Join-Path $ptDir "adb.exe"
            if (Test-Path $downloadedAdb) {
                $adbFound = $downloadedAdb
                Set-Content -Path (Join-Path $InstallDir "adb_path.txt") -Value $adbFound -Force -Encoding UTF8
                if ($isPl) { Write-Host "Zainstalowano adb.exe: $adbFound" -ForegroundColor Green }
                else { Write-Host "Installed adb.exe: $adbFound" -ForegroundColor Green }
            }
        } catch {
            if ($isPl) {
                Write-Host "Nie udało się pobrać Platform-Tools: $($_.Exception.Message)" -ForegroundColor Red
                Write-Host "Przy pierwszym uruchomieniu program poprosi o ręczne wskazanie adb.exe." -ForegroundColor Yellow
            } else {
                Write-Host "Failed to download Platform-Tools: $($_.Exception.Message)" -ForegroundColor Red
                Write-Host "On first launch, ADB Monitor will let you browse for adb.exe manually." -ForegroundColor Yellow
            }
        }
    }
}

# --- Shortcuts ---
Write-Host ""
if ($isPl) {
    $addStartup = Read-YesNo "Dodać ADB Monitor do Autostartu Windows?" $true
    $addDesktop = Read-YesNo "Utworzyć skrót na Pulpicie?" $true
} else {
    $addStartup = Read-YesNoEn "Add ADB Monitor to Windows Startup?" $true
    $addDesktop = Read-YesNoEn "Create a Desktop shortcut?" $true
}

$desc = if ($isPl) { "ADB Monitor - narzędzie w zasobniku dla smartfonów Android" } else { "ADB Monitor - Windows system tray tool for Android smartphones" }

# Always add Start Menu shortcut
New-TrayShortcut (Join-Path $StartMenuDir "ADB Monitor.lnk") $dstScript $InstallDir $desc

if ($addDesktop) {
    New-TrayShortcut (Join-Path $DesktopDir "ADB Monitor.lnk") $dstScript $InstallDir $desc
}
if ($addStartup) {
    New-TrayShortcut (Join-Path $StartupDir "ADB Monitor.lnk") $dstScript $InstallDir $desc
} else {
    $oldStartup = Join-Path $StartupDir "ADB Monitor.lnk"
    if (Test-Path $oldStartup) { Remove-Item $oldStartup -Force -ErrorAction SilentlyContinue }
}

Write-Host ""
if ($isPl) {
    Write-Host "============================================================" -ForegroundColor Green
    Write-Host "  INSTALACJA ZAKOŃCZONA POMYŚLNIE!" -ForegroundColor Green
    Write-Host "============================================================" -ForegroundColor Green
    $runNow = Read-YesNo "Uruchomić ADB Monitor teraz?" $true
} else {
    Write-Host "============================================================" -ForegroundColor Green
    Write-Host "  INSTALLATION COMPLETED SUCCESSFULLY!" -ForegroundColor Green
    Write-Host "============================================================" -ForegroundColor Green
    $runNow = Read-YesNoEn "Launch ADB Monitor now?" $true
}

if ($runNow) {
    Start-Process -FilePath "$env:SystemRoot\System32\WindowsPowerShell\v1.0\powershell.exe" `
        -ArgumentList "-NoProfile -WindowStyle Hidden -ExecutionPolicy Bypass -File `"$dstScript`"" `
        -WorkingDirectory $InstallDir
    if ($isPl) {
        Write-Host "ADB Monitor uruchomiony — szukaj kolorowej kropki obok zegara (w zasobniku)." -ForegroundColor Cyan
    } else {
        Write-Host "ADB Monitor is running — look for the colored dot in your system tray." -ForegroundColor Cyan
    }
    Start-Sleep -Seconds 2
}

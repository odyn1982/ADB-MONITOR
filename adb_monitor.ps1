Add-Type -AssemblyName System.Windows.Forms
Add-Type -AssemblyName System.Drawing

# Zabezpieczenie przed uruchomieniem dwóch kopii naraz
$createdNew = $false
$mutex = New-Object System.Threading.Mutex($true, "Global\ADBMonitorTrayApp", [ref]$createdNew)
if (-not $createdNew) { exit }

$script:AdbConfigFile    = Join-Path $PSScriptRoot "adb_path.txt"
$script:ScrcpyConfigFile = Join-Path $PSScriptRoot "scrcpy_path.txt"
$script:AdbPath          = $null
$script:ScrcpyPath       = $null
$script:LastState        = "init"
$script:ActiveSerial     = $null
$script:UsbSerial        = $null
$script:ActiveModel      = "Smartfon Android"
$script:UsbPhoneName     = $null
$script:BatteryText      = ""
$script:LastBatteryCheck = [DateTime]::MinValue
$script:LastAutoRestart  = [DateTime]::MinValue
$script:UsbCheckCounter  = 0

# --- Kolorowe ikony do zasobnika ---
function New-DotIcon([System.Drawing.Color]$color) {
    $bmp = New-Object System.Drawing.Bitmap(16, 16)
    $g = [System.Drawing.Graphics]::FromImage($bmp)
    $g.SmoothingMode = [System.Drawing.Drawing2D.SmoothingMode]::AntiAlias
    $brush = New-Object System.Drawing.SolidBrush($color)
    $g.FillEllipse($brush, 2, 2, 12, 12)
    $pen = New-Object System.Drawing.Pen([System.Drawing.Color]::White, 1)
    $g.DrawEllipse($pen, 2, 2, 12, 12)
    $g.Dispose(); $brush.Dispose(); $pen.Dispose()
    return [System.Drawing.Icon]::FromHandle($bmp.GetHicon())
}

$iconGray   = New-DotIcon([System.Drawing.Color]::Gray)
$iconGreen  = New-DotIcon([System.Drawing.Color]::LimeGreen)
$iconYellow = New-DotIcon([System.Drawing.Color]::Orange)
$iconRed    = New-DotIcon([System.Drawing.Color]::Crimson)

# --- Szukanie adb.exe i scrcpy.exe ---
function Select-ExeManual([string]$title, [string]$filter, [string]$configFile) {
    $dlg = New-Object System.Windows.Forms.OpenFileDialog
    $dlg.Title = $title
    $dlg.Filter = $filter
    if ($dlg.ShowDialog() -eq [System.Windows.Forms.DialogResult]::OK) {
        Set-Content -Path $configFile -Value $dlg.FileName -Force -Encoding UTF8
        return $dlg.FileName
    }
    return $null
}

function Find-Adb {
    if (Test-Path $script:AdbConfigFile) {
        $saved = (Get-Content $script:AdbConfigFile -First 1 -Encoding UTF8).Trim()
        if ($saved -and (Test-Path $saved)) { $script:AdbPath = $saved; return $true }
    }

    $cmd = Get-Command adb -ErrorAction SilentlyContinue
    if ($cmd) { $script:AdbPath = $cmd.Source; return $true }

    $candidates = @(
        (Join-Path $PSScriptRoot "adb.exe"),
        "$env:LOCALAPPDATA\Android\Sdk\platform-tools\adb.exe",
        "C:\platform-tools\adb.exe",
        "C:\adb\adb.exe",
        "${env:ProgramFiles(x86)}\Minimal ADB and Fastboot\adb.exe",
        "$env:ProgramFiles\Minimal ADB and Fastboot\adb.exe",
        "$env:USERPROFILE\Downloads\platform-tools\adb.exe",
        "$env:USERPROFILE\Desktop\platform-tools\adb.exe"
    )

    foreach ($path in $candidates) {
        if ($path -and (Test-Path $path)) { $script:AdbPath = $path; return $true }
    }

    [System.Windows.Forms.MessageBox]::Show(
        "Nie znaleziono adb.exe w typowych lokalizacjach. Wskaż plik adb.exe w następnym oknie.",
        "ADB Monitor",
        [System.Windows.Forms.MessageBoxButtons]::OK,
        [System.Windows.Forms.MessageBoxIcon]::Information
    ) | Out-Null

    $picked = Select-ExeManual "Wskaż plik adb.exe" "ADB (adb.exe)|adb.exe|Wszystkie pliki (*.*)|*.*" $script:AdbConfigFile
    if ($picked) { $script:AdbPath = $picked; return $true }
    return $false
}

function Find-Scrcpy {
    if (Test-Path $script:ScrcpyConfigFile) {
        $saved = (Get-Content $script:ScrcpyConfigFile -First 1 -Encoding UTF8).Trim()
        if ($saved -and (Test-Path $saved)) { $script:ScrcpyPath = $saved; return $true }
    }

    $cmd = Get-Command scrcpy -ErrorAction SilentlyContinue
    if ($cmd) { $script:ScrcpyPath = $cmd.Source; return $true }

    $adbDir = Split-Path $script:AdbPath -Parent
    $candidates = @(
        (Join-Path $adbDir "scrcpy.exe"),
        (Join-Path $PSScriptRoot "scrcpy.exe"),
        "C:\scrcpy\scrcpy.exe",
        "$env:USERPROFILE\Downloads\scrcpy\scrcpy.exe"
    )
    foreach ($path in $candidates) {
        if ($path -and (Test-Path $path)) { $script:ScrcpyPath = $path; return $true }
    }

    $picked = Select-ExeManual "Wskaż plik scrcpy.exe" "scrcpy (scrcpy.exe)|scrcpy.exe|Wszystkie pliki (*.*)|*.*" $script:ScrcpyConfigFile
    if ($picked) { $script:ScrcpyPath = $picked; return $true }
    return $false
}

if (-not (Find-Adb)) { exit }

# --- Ciche uruchamianie ADB ---
function Invoke-Adb([string]$arguments, [int]$timeoutMs = 4000, [bool]$includeError = $false) {
    try {
        $psi = New-Object System.Diagnostics.ProcessStartInfo
        $psi.FileName = $script:AdbPath
        $psi.Arguments = $arguments
        $psi.RedirectStandardOutput = $true
        $psi.RedirectStandardError = $true
        $psi.UseShellExecute = $false
        $psi.CreateNoWindow = $true
        $p = [System.Diagnostics.Process]::Start($psi)
        $outTask = $p.StandardOutput.ReadToEndAsync()
        $errTask = $p.StandardError.ReadToEndAsync()
        if ($p.WaitForExit($timeoutMs)) {
            if ($includeError) { return ($outTask.Result + "`n" + $errTask.Result).Trim() }
            return $outTask.Result
        } else {
            try { $p.Kill() } catch {}
            return "TIMEOUT"
        }
    } catch {
        return "ERROR"
    }
}

# --- Wykrywanie telefonów Android na USB (Samsung, LG i inne — z pominięciem pendrive'ów i dysków) ---
$script:AndroidPhoneVendors = @{
    "04E8" = "Samsung"
    "1004" = "LG"
    "18D1" = "Google"
    "2717" = "Xiaomi"
    "22B8" = "Motorola"
    "12D1" = "Huawei / Honor"
    "2A70" = "OnePlus"
    "22D9" = "OPPO / Realme"
    "0FCE" = "Sony"
    "2E04" = "Nokia"
    "0B05" = "ASUS"
    "0BB4" = "HTC"
    "17EF" = "Lenovo"
    "2D95" = "vivo"
    "19D2" = "ZTE"
    "1BBB" = "Alcatel / TCL"
    "2A45" = "Meizu"
    "2B4C" = "Nothing"
    "2916" = "Fairphone"
    "05C6" = "Android (Qualcomm)"
    "0E8D" = "Android (MediaTek)"
}

function Test-IsAndroidPhoneEntity($dev) {
    if ($null -eq $dev) { return $null }

    $id     = if ($dev.PNPDeviceID)  { [string]$dev.PNPDeviceID }  else { "" }
    $cls    = if ($dev.PNPClass)     { [string]$dev.PNPClass }     else { "" }
    $svc    = if ($dev.Service)      { [string]$dev.Service }      else { "" }
    $name   = if ($dev.Name)         { [string]$dev.Name }         else { "" }
    $desc   = if ($dev.Description)  { [string]$dev.Description }  else { "" }
    $compat = if ($dev.CompatibleID) { ($dev.CompatibleID -join ";") } else { "" }
    $hw     = if ($dev.HardwareID)   { ($dev.HardwareID -join ";") }   else { "" }
    $meta   = "$name $desc"

    # 1. Bezwzględne wykluczenie pendrive'ów, dysków SSD/HDD, czytników kart, hubów, myszy, klawiatur, monitorów itd.
    if ($id -match 'USBSTOR|UASP|SCSI|STORAGE\\|DISK&VEN_|CDROM&VEN_|VOLUME#') { return $null }
    if ($cls -match '^(DiskDrive|Volume|CDROM|SCSIAdapter|FloppyDisk|TapeDrive|HIDClass|Keyboard|Mouse|Monitor|Printer|Camera|MEDIA|AudioEndpoint|Bluetooth|Net|Biometric|SmartCardReader)$') { return $null }
    if ($svc -match '^(USBSTOR|UASPStor|disk|cdrom|USBHUB|USBHUB3|HidUsb|kbdhid|mouhid|usbaudio|usbaudio2|usbvideo|usbprint|BTHUSB|BTHPORT)$') { return $null }
    if ($compat -match 'USB\\Class_(01|03|07|08|09|0E|E0)\b') { return $null }
    if ($meta -match 'Mass Storage|Pami[eę][cć] masow|Flash Drive|Pendrive|Disk Drive|Dysk |Card Reader|Czytnik kart|USB Hub|Koncentrator|Keyboard|Klawiatura|Mouse|Mysz|Printer|Drukarka|Scanner|Skaner|Headset|Microphone|Mikrofon|Webcam|Kamera internet|Monitor|Bluetooth|DVD|Blu-ray|Optical|CD-ROM') { return $null }

    $vid = $null
    if ($id -match 'VID_([0-9A-F]{4})') { $vid = $matches[1].ToUpper() }
    $pidHex = $null
    if ($id -match 'PID_([0-9A-F]{4})') { $pidHex = $matches[1].ToUpper() }
    $brand = if ($vid -and $script:AndroidPhoneVendors.ContainsKey($vid)) { $script:AndroidPhoneVendors[$vid] } else { $null }

    # 2. Uniwersalne interfejsy Android ADB / Fastboot (dowolna marka)
    if ($compat -match 'USB\\Class_FF&SubClass_42&Prot_0[13]' -or
        $hw -match 'USB\\Class_FF&SubClass_42&Prot_0[13]' -or
        $cls -match '^(AndroidUsbDeviceClass|ADBInterface|AndroidPhone|SAMSUNG_Android)$' -or
        $meta -match 'Android ADB|ADB Interface|Android Bootloader|Fastboot|Android Composite') {
        return $(if ($brand) { $brand } else { "Smartfon Android" })
    }

    # 3. Urządzenia przenośne MTP/WPD bezpośrednio na USB (nie USBSTOR)
    if (($cls -eq 'WPD' -or $compat -match 'USB\\MS_COMP_MTP' -or $hw -match 'MS_COMP_MTP') -and $id -match 'USB(\\|#)VID_') {
        if ($brand) { return $brand }
        if ($meta -match 'Android|Phone|Telefon|Smartfon|Galaxy|Pixel|Xiaomi|Redmi|POCO|Xperia|OnePlus|Huawei|Honor|Moto|LG|LGE|Nokia|Nothing|Realme|OPPO|vivo') {
            return "Smartfon Android"
        }
    }

    # 4. Dedykowane sterowniki/modemy mobilne (Samsung, LG, Android)
    if ($svc -match '^(ssudbus|dg_ssudbus|ssudmdm|ssudqcfilter|lgandnetbus|lgandnetmodem|lgandnetdiag|lgusbmodem|androidusb)$' -or
        ($brand -and $meta -match 'SAMSUNG Mobile|Samsung Android|LGE Android|LGE Mobile|LG Mobile|Android USB|MTP USB')) {
        return $(if ($brand) { $brand } else { "Smartfon Android" })
    }

    # 5. Znane identyfikatory PID smartfonów Samsung i LG (np. tryb samego ładowania / Download Mode)
    if ($vid -eq '04E8' -and $pidHex -match '^(685D|685E|6860|6861|6862|6863|6864|6865|6866|6877|68C3)$') {
        return "Samsung"
    }
    if ($vid -eq '1004' -and $pidHex -match '^(61F9|61FA|61FC|61FE|627F|628A|62CE|631C|631D|631E|631F|633A|633B|633C|633E|633F|6344|6348)$') {
        return "LG"
    }

    return $null
}

function Get-ConnectedAndroidUsb {
    try {
        $filter = "Status = 'OK' AND (PNPDeviceID LIKE 'USB\\VID_%' OR PNPDeviceID LIKE 'SWD\\WPDBUSENUM\\%')"
        $devs = Get-CimInstance -ClassName Win32_PnPEntity -Filter $filter -ErrorAction SilentlyContinue
        foreach ($dev in $devs) {
            $detected = Test-IsAndroidPhoneEntity $dev
            if ($detected) { return $detected }
        }
        return $null
    } catch {
        return $null
    }
}

# --- Poziom baterii ---
function Get-BatteryInfo([string]$serial) {
    if (-not $serial) { return "" }
    $out = Invoke-Adb "-s `"$serial`" shell dumpsys battery" 3000
    if ($out -match 'level:\s*(\d+)') {
        $lvl = $matches[1]
        $chg = ""
        if ($out -match 'status:\s*(\d+)') {
            switch ($matches[1]) {
                "2" { $chg = " (Ładowanie)" }
                "5" { $chg = " (Pełna)" }
            }
        }
        return "$lvl%$chg"
    }
    return ""
}

# --- Konfiguracja ikony i menu w zasobniku ---
$notify = New-Object System.Windows.Forms.NotifyIcon
$notify.Icon = $iconGray
$notify.Text = "ADB Monitor: Uruchamianie..."
$notify.Visible = $true

$menu = New-Object System.Windows.Forms.ContextMenuStrip

$itemStatus = $menu.Items.Add("Status: Sprawdzanie...")
$itemStatus.Enabled = $false
$menu.Items.Add("-") | Out-Null

# Sekcja MTP
$itemOpenPhone = $menu.Items.Add("Otwórz Phone (Pamięć telefonu)")
$itemOpenCard  = $menu.Items.Add("Otwórz Card (Karta SD)")
$menuPhotos    = New-Object System.Windows.Forms.ToolStripMenuItem("Otwórz Zdjęcia (DCIM\Camera)")
$itemPhotoCard = $menuPhotos.DropDownItems.Add("Z karty SD (Card\DCIM\Camera)")
$itemPhotoPhone = $menuPhotos.DropDownItems.Add("Z pamięci telefonu (Phone\DCIM\Camera)")
$menu.Items.Add($menuPhotos) | Out-Null
$menu.Items.Add("-") | Out-Null

# Sekcja Wi-Fi
$menuWifi       = New-Object System.Windows.Forms.ToolStripMenuItem("ADB po Wi-Fi")
$itemWifiConn   = $menuWifi.DropDownItems.Add("Połącz przez Wi-Fi (z kabla USB)")
$itemWifiDiscon = $menuWifi.DropDownItems.Add("Rozłącz wszystkie połączenia Wi-Fi")
$menu.Items.Add($menuWifi) | Out-Null

# Sekcja Narzędzia
$menuTools      = New-Object System.Windows.Forms.ToolStripMenuItem("Narzędzia ADB")
$itemCmd        = $menuTools.DropDownItems.Add("Otwórz konsolę ADB (CMD)")
$itemScreenshot = $menuTools.DropDownItems.Add("Zrób zrzut ekranu (Pulpit + Schowek)")
$itemApk        = $menuTools.DropDownItems.Add("Zainstaluj plik APK...")
$itemScrcpy     = $menuTools.DropDownItems.Add("Pokaż ekran telefonu (scrcpy)")
$menuTools.DropDownItems.Add("-") | Out-Null

$menuReboot     = New-Object System.Windows.Forms.ToolStripMenuItem("Restart telefonu")
$itemRebNormal  = $menuReboot.DropDownItems.Add("Zwykły restart")
$itemRebRecov   = $menuReboot.DropDownItems.Add("Tryb Recovery")
$itemRebBoot    = $menuReboot.DropDownItems.Add("Tryb Bootloader / Fastboot")
$itemRebDown    = $menuReboot.DropDownItems.Add("Tryb Download (Odin - Samsung)")
$menuTools.DropDownItems.Add($menuReboot) | Out-Null
$menu.Items.Add($menuTools) | Out-Null
$menu.Items.Add("-") | Out-Null

# Sekcja podstawowa
$itemCheck   = $menu.Items.Add("Sprawdź teraz")
$itemRestart = $menu.Items.Add("Restartuj serwer ADB")

$menuPaths      = New-Object System.Windows.Forms.ToolStripMenuItem("Ustawienia ścieżek")
$itemPathAdb    = $menuPaths.DropDownItems.Add("Zmień ścieżkę adb.exe")
$itemPathScrcpy = $menuPaths.DropDownItems.Add("Zmień ścieżkę scrcpy.exe")
$menu.Items.Add($menuPaths) | Out-Null
$menu.Items.Add("-") | Out-Null

$itemExit = $menu.Items.Add("Zakończ")
$notify.ContextMenuStrip = $menu

function Set-TrayText([string]$text) {
    if ($text.Length -gt 63) { $text = $text.Substring(0, 60) + "..." }
    $notify.Text = $text
}

function Show-Balloon([string]$title, [string]$msg, [System.Windows.Forms.ToolTipIcon]$iconType) {
    $notify.BalloonTipTitle = $title
    $notify.BalloonTipText = $msg
    $notify.BalloonTipIcon = $iconType
    $notify.ShowBalloonTip(3500)
}

# --- Otwieranie MTP (Phone / Card / DCIM\Camera) ---
function Get-MtpChild($folder, [string]$pattern) {
    if (-not $folder) { return $null }
    foreach ($it in $folder.Items()) {
        if ($it.Name -match $pattern) { return $it }
    }
    return $null
}

function Open-PhoneStorage([string]$targetType, [bool]$openCamera = $false) {
    try {
        $shell = New-Object -ComObject Shell.Application
        $computer = $shell.NameSpace(17)
        $foundDevice = $null

        foreach ($dev in $computer.Items()) {
            if (-not $dev.IsFolder) { continue }
            $devPath = [string]$dev.Path
            if ($devPath -match '^[A-Za-z]:\\?$' -or $devPath -match 'usbstor|disk&ven_|cdrom') { continue }
            if ($devPath -notlike '*\\?\*' -and $dev.Name -notmatch 'Galaxy|Note|Samsung|LG|LGE|LM-|Pixel|Xiaomi|Redmi|POCO|Moto|Motorola|Huawei|Honor|OnePlus|OPPO|Realme|Xperia|Sony|Nokia|ASUS|HTC|Lenovo|vivo|Nothing|Android') { continue }

            $foundDevice = $dev
            $folder = $dev.GetFolder
            if (-not $folder) { continue }

            foreach ($sub in $folder.Items()) {
                $match = $false
                if ($targetType -eq "Card" -and ($sub.Name -eq "Card" -or $sub.Name -match 'Karta|SD|Zewn[eę]trz|External')) {
                    $match = $true
                } elseif ($targetType -eq "Phone" -and ($sub.Name -eq "Phone" -or ($sub.Name -match 'Telefon|Pami[eę][cć]|Internal|Wewn[eę]trz|Shared|Storage' -and $sub.Name -notmatch 'Karta|SD|Card|Zewn[eę]trz|External'))) {
                    $match = $true
                }

                if ($match) {
                    if (-not $openCamera) {
                        $sub.InvokeVerb()
                        return
                    }
                    $dcim = Get-MtpChild $sub.GetFolder '^DCIM$'
                    if ($dcim) {
                        $cam = Get-MtpChild $dcim.GetFolder '^Camera$'
                        if ($cam) { $cam.InvokeVerb(); return }
                        $dcim.InvokeVerb(); return
                    }
                    Show-Balloon "ADB Monitor" "Nie znaleziono folderu DCIM w '$($sub.Name)'. Otwieram katalog główny." ([System.Windows.Forms.ToolTipIcon]::Info)
                    $sub.InvokeVerb()
                    return
                }
            }
        }

        if ($foundDevice) {
            Show-Balloon "ADB Monitor" "Wykryto $($foundDevice.Name), ale nie widać '$targetType'. Odblokuj ekran (tryb MTP)." ([System.Windows.Forms.ToolTipIcon]::Warning)
        } else {
            Show-Balloon "ADB Monitor" "Nie znaleziono telefonu w Komputerze (MTP). Sprawdź kabel USB." ([System.Windows.Forms.ToolTipIcon]::Warning)
        }
    } catch {
        Show-Balloon "ADB Monitor" "Błąd otwierania '$targetType': $($_.Exception.Message)" ([System.Windows.Forms.ToolTipIcon]::Error)
    }
}

# --- Narzędzia ADB ---
function Connect-AdbWifi {
    if (-not $script:UsbSerial) {
        Show-Balloon "ADB Wi-Fi" "Najpierw podłącz telefon kablem USB (i upewnij się, że kropka jest zielona)." ([System.Windows.Forms.ToolTipIcon]::Warning)
        return
    }
    [System.Windows.Forms.Application]::DoEvents()
    $route = Invoke-Adb "-s `"$($script:UsbSerial)`" shell ip route" 4000
    $ip = $null
    if ($route -match 'src\s+(\d+\.\d+\.\d+\.\d+)') {
        $ip = $matches[1]
    } else {
        $addr = Invoke-Adb "-s `"$($script:UsbSerial)`" shell ip -f inet addr show wlan0" 4000
        if ($addr -match 'inet\s+(\d+\.\d+\.\d+\.\d+)/') { $ip = $matches[1] }
    }

    if (-not $ip) {
        Show-Balloon "ADB Wi-Fi" "Nie wykryto adresu IP telefonu. Włącz Wi-Fi w telefonie (ta sama sieć co PC)." ([System.Windows.Forms.ToolTipIcon]::Warning)
        return
    }

    Show-Balloon "ADB Wi-Fi" "Przełączanie na tryb Wi-Fi ($ip`:5555)..." ([System.Windows.Forms.ToolTipIcon]::Info)
    Invoke-Adb "-s `"$($script:UsbSerial)`" tcpip 5555" 4000 | Out-Null
    Start-Sleep -Milliseconds 1500
    $res = Invoke-Adb "connect $ip`:5555" 5000 $true
    if ($res -match "connected to") {
        Show-Balloon "ADB Wi-Fi - Połączono!" "Połączono z $ip`:5555. Możesz teraz odpiąć kabel USB." ([System.Windows.Forms.ToolTipIcon]::Info)
        $script:LastState = "retry"
        Update-AdbStatus $false
    } else {
        Show-Balloon "ADB Wi-Fi - Błąd" "Nie udało się połączyć z $ip`:5555. ($res)" ([System.Windows.Forms.ToolTipIcon]::Error)
    }
}

function Take-Screenshot {
    if (-not $script:ActiveSerial) {
        Show-Balloon "Zrzut ekranu" "Brak podłączonego telefonu przez ADB." ([System.Windows.Forms.ToolTipIcon]::Warning)
        return
    }
    [System.Windows.Forms.Application]::DoEvents()
    try {
        $desktop = [Environment]::GetFolderPath("Desktop")
        $stamp = (Get-Date).ToString("yyyy-MM-dd_HH-mm-ss")
        $outFile = Join-Path $desktop "Screenshot_$stamp.png"

        $psi = New-Object System.Diagnostics.ProcessStartInfo
        $psi.FileName = $script:AdbPath
        $psi.Arguments = "-s `"$($script:ActiveSerial)`" exec-out screencap -p"
        $psi.RedirectStandardOutput = $true
        $psi.UseShellExecute = $false
        $psi.CreateNoWindow = $true
        $p = [System.Diagnostics.Process]::Start($psi)
        $fs = [System.IO.File]::Create($outFile)
        $p.StandardOutput.BaseStream.CopyTo($fs)
        $fs.Close()
        $p.WaitForExit(6000) | Out-Null

        if ((Get-Item $outFile).Length -gt 100) {
            $bytes = [System.IO.File]::ReadAllBytes($outFile)
            $ms = New-Object System.IO.MemoryStream(,$bytes)
            $img = [System.Drawing.Image]::FromStream($ms)
            [System.Windows.Forms.Clipboard]::SetImage($img)
            $img.Dispose(); $ms.Dispose()
            Show-Balloon "Zrzut ekranu gotowy!" "Zapisano na Pulpicie (Screenshot_$stamp.png) i skopiowano do schowka." ([System.Windows.Forms.ToolTipIcon]::Info)
        } else {
            Remove-Item $outFile -Force -ErrorAction SilentlyContinue
            Show-Balloon "Zrzut ekranu - Błąd" "Nie udało się pobrać obrazu z telefonu." ([System.Windows.Forms.ToolTipIcon]::Error)
        }
    } catch {
        Show-Balloon "Zrzut ekranu - Błąd" $_.Exception.Message ([System.Windows.Forms.ToolTipIcon]::Error)
    }
}

function Install-Apk {
    if (-not $script:ActiveSerial) {
        Show-Balloon "Instalacja APK" "Brak podłączonego telefonu przez ADB." ([System.Windows.Forms.ToolTipIcon]::Warning)
        return
    }
    $dlg = New-Object System.Windows.Forms.OpenFileDialog
    $dlg.Title = "Wybierz plik APK do zainstalowania na telefonie"
    $dlg.Filter = "Pliki APK (*.apk)|*.apk|Wszystkie pliki (*.*)|*.*"
    if ($dlg.ShowDialog() -ne [System.Windows.Forms.DialogResult]::OK) { return }

    $apk = $dlg.FileName
    $name = Split-Path $apk -Leaf
    Show-Balloon "Instalacja APK" "Instalowanie $name na telefonie..." ([System.Windows.Forms.ToolTipIcon]::Info)
    [System.Windows.Forms.Application]::DoEvents()

    $res = Invoke-Adb "-s `"$($script:ActiveSerial)`" install -r `"$apk`"" 60000 $true
    if ($res -match "Success") {
        Show-Balloon "Instalacja zakończona!" "Pomyślnie zainstalowano: $name" ([System.Windows.Forms.ToolTipIcon]::Info)
    } else {
        Show-Balloon "Błąd instalacji APK" "Nie udało się zainstalować $name`: $res" ([System.Windows.Forms.ToolTipIcon]::Error)
    }
}

function Start-Scrcpy {
    if (-not $script:ActiveSerial) {
        Show-Balloon "scrcpy" "Brak podłączonego telefonu przez ADB." ([System.Windows.Forms.ToolTipIcon]::Warning)
        return
    }
    if (-not (Find-Scrcpy)) { return }
    try {
        Start-Process -FilePath $script:ScrcpyPath -ArgumentList "-s `"$($script:ActiveSerial)`"" -WindowStyle Hidden
    } catch {
        Show-Balloon "scrcpy - Błąd" $_.Exception.Message ([System.Windows.Forms.ToolTipIcon]::Error)
    }
}

function Invoke-PhoneReboot([string]$mode, [string]$label) {
    if (-not $script:ActiveSerial) {
        Show-Balloon "Restart telefonu" "Brak podłączonego telefonu przez ADB." ([System.Windows.Forms.ToolTipIcon]::Warning)
        return
    }
    $ans = [System.Windows.Forms.MessageBox]::Show(
        "Czy na pewno chcesz uruchomić ponownie telefon ($label)?",
        "Potwierdzenie restartu",
        [System.Windows.Forms.MessageBoxButtons]::YesNo,
        [System.Windows.Forms.MessageBoxIcon]::Question
    )
    if ($ans -eq [System.Windows.Forms.DialogResult]::Yes) {
        $arg = if ($mode) { "-s `"$($script:ActiveSerial)`" reboot $mode" } else { "-s `"$($script:ActiveSerial)`" reboot" }
        Invoke-Adb $arg 4000 | Out-Null
        Show-Balloon "Restart telefonu" "Wysłano polecenie: $label." ([System.Windows.Forms.ToolTipIcon]::Info)
    }
}

function Restart-AdbServer([bool]$showInfo = $true) {
    $notify.Icon = $iconYellow
    Set-TrayText "ADB Monitor: Restartowanie serwera..."
    $itemStatus.Text = "Status: Restartowanie ADB..."
    Invoke-Adb "kill-server" 3000 | Out-Null
    Start-Sleep -Milliseconds 1000
    Invoke-Adb "start-server" 5000 | Out-Null
    if ($showInfo) {
        Show-Balloon "ADB Monitor" "Serwer ADB został zrestartowany." ([System.Windows.Forms.ToolTipIcon]::Info)
    }
}

# --- Główna pętla diagnostyczna (co 3 sekundy) ---
function Update-AdbStatus([bool]$forceBalloon = $false) {
    $output = Invoke-Adb "devices -l" 4000

    if ($output -eq "TIMEOUT") {
        $notify.Icon = $iconYellow
        Set-TrayText "ADB Monitor: Zawieszenie - restartuję..."
        if (((Get-Date) - $script:LastAutoRestart).TotalSeconds -gt 30) {
            $script:LastAutoRestart = Get-Date
            Show-Balloon "ADB Monitor" "Serwer ADB zawiesił się. Automatyczny restart..." ([System.Windows.Forms.ToolTipIcon]::Warning)
            Restart-AdbServer $false
        }
        return
    }

    $state = "none"
    $model = "Smartfon Android"
    $usbSerial = $null
    $wifiSerial = $null

    foreach ($rawLine in ($output -split "`r?`n")) {
        $line = $rawLine.Trim()
        if (-not $line -or $line.StartsWith("List of devices") -or $line.StartsWith("*")) { continue }

        if ($line -match '^(\S+)\s+device(\s|$)') {
            $ser = $matches[1]
            if ($ser -like '*:*') { if (-not $wifiSerial) { $wifiSerial = $ser } }
            else { if (-not $usbSerial) { $usbSerial = $ser } }
            if ($line -match 'model:(\S+)') { $model = $matches[1].Replace("_", " ") }
            $state = "device"
        } elseif ($line -match '^(\S+)\s+unauthorized(\s|$)' -and $state -ne "device") {
            $state = "unauthorized"
        } elseif ($line -match '^(\S+)\s+offline(\s|$)' -and $state -ne "device" -and $state -ne "unauthorized") {
            $state = "offline"
        }
    }

    $script:UsbSerial = $usbSerial
    $script:ActiveSerial = if ($usbSerial) { $usbSerial } else { $wifiSerial }
    $script:ActiveModel = $model

    # Jeśli ADB nic nie widzi, sprawdzamy co 6s czy Windows widzi smartfon Android na USB (ignorując pendrive'y)
    if ($state -eq "none") {
        $script:UsbCheckCounter++
        if ($forceBalloon -or $script:LastState -eq "usb_no_adb" -or ($script:UsbCheckCounter % 2 -eq 1)) {
            $usbPhone = Get-ConnectedAndroidUsb
            if ($usbPhone) {
                $state = "usb_no_adb"
                $script:UsbPhoneName = $usbPhone
            } else {
                $script:UsbPhoneName = $null
            }
        }
    } else {
        $script:UsbCheckCounter = 0
        $script:UsbPhoneName = $null
    }

    # Odświeżanie baterii przy połączeniu lub co 30s
    if ($state -eq "device") {
        $needBat = ($script:LastState -ne "device") -or $forceBalloon -or (((Get-Date) - $script:LastBatteryCheck).TotalSeconds -ge 30)
        if ($needBat) {
            $script:BatteryText = Get-BatteryInfo $script:ActiveSerial
            $script:LastBatteryCheck = Get-Date
            $connType = if ($usbSerial -and $wifiSerial) { "USB+WiFi" } elseif ($wifiSerial) { "Wi-Fi" } else { "USB" }
            $batStr = if ($script:BatteryText) { " | Bat: $($script:BatteryText)" } else { "" }
            Set-TrayText "ADB [$connType]: $model$batStr"
            $itemStatus.Text = "Status: $model [$connType]$batStr"
        }
    } else {
        $script:BatteryText = ""
    }

    if ($state -eq $script:LastState -and -not $forceBalloon) { return }
    $prevState = $script:LastState
    $script:LastState = $state

    switch ($state) {
        "device" {
            $notify.Icon = $iconGreen
            $connType = if ($usbSerial -and $wifiSerial) { "USB + Wi-Fi" } elseif ($wifiSerial) { "Wi-Fi" } else { "USB" }
            $batStr = if ($script:BatteryText) { " (Bateria: $($script:BatteryText))" } else { "" }
            Show-Balloon "ADB Połączono ($connType)" "Wykryto: $model$batStr" ([System.Windows.Forms.ToolTipIcon]::Info)
        }
        "unauthorized" {
            $notify.Icon = $iconYellow
            Set-TrayText "ADB Monitor: Nieautoryzowany!"
            $itemStatus.Text = "Status: Nieautoryzowany"
            Show-Balloon "ADB - Wymagana zgoda" "Odblokuj telefon i kliknij Zezwalaj na debugowanie USB." ([System.Windows.Forms.ToolTipIcon]::Warning)
        }
        "offline" {
            $notify.Icon = $iconYellow
            Set-TrayText "ADB Monitor: Offline (restartuję...)"
            $itemStatus.Text = "Status: Offline"
            if (((Get-Date) - $script:LastAutoRestart).TotalSeconds -gt 30) {
                $script:LastAutoRestart = Get-Date
                Show-Balloon "ADB - Telefon Offline" "Automatycznie restartuję serwer ADB..." ([System.Windows.Forms.ToolTipIcon]::Warning)
                Restart-AdbServer $false
                $script:LastState = "retry"
            }
        }
        "usb_no_adb" {
            $notify.Icon = $iconRed
            $phoneLabel = if ($script:UsbPhoneName) { $script:UsbPhoneName } else { "Smartfon Android" }
            Set-TrayText "ADB Monitor: $phoneLabel (USB, brak ADB!)"
            $itemStatus.Text = "Status: $phoneLabel - USB wykryte, brak ADB!"
            Show-Balloon "Wykryto telefon ($phoneLabel) na USB, ale ADB go nie widzi!" "Sprawdź Debugowanie USB, tryb przesyłania plików (MTP) lub kliknij Restartuj serwer ADB." ([System.Windows.Forms.ToolTipIcon]::Warning)
        }
        default {
            $notify.Icon = $iconGray
            Set-TrayText "ADB Monitor: Brak podłączonego telefonu"
            $itemStatus.Text = "Status: Brak telefonu"
            if ($prevState -eq "device" -or $forceBalloon) {
                Show-Balloon "ADB Rozłączono" "Nie wykryto podłączonego smartfona." ([System.Windows.Forms.ToolTipIcon]::None)
            }
        }
    }
}

# --- Zdarzenia menu ---
$itemOpenPhone.Add_Click({ Open-PhoneStorage "Phone" $false })
$itemOpenCard.Add_Click({ Open-PhoneStorage "Card" $false })
$itemPhotoCard.Add_Click({ Open-PhoneStorage "Card" $true })
$itemPhotoPhone.Add_Click({ Open-PhoneStorage "Phone" $true })

$itemWifiConn.Add_Click({ Connect-AdbWifi })
$itemWifiDiscon.Add_Click({
    Invoke-Adb "disconnect" 4000 | Out-Null
    Show-Balloon "ADB Wi-Fi" "Rozłączono wszystkie połączenia bezprzewodowe." ([System.Windows.Forms.ToolTipIcon]::Info)
    $script:LastState = "retry"
    Update-AdbStatus $false
})

$itemCmd.Add_Click({
    $adbDir = Split-Path $script:AdbPath -Parent
    Start-Process "cmd.exe" -WorkingDirectory $adbDir -ArgumentList "/k title Konsola ADB & adb devices"
})
$itemScreenshot.Add_Click({ Take-Screenshot })
$itemApk.Add_Click({ Install-Apk })
$itemScrcpy.Add_Click({ Start-Scrcpy })

$itemRebNormal.Add_Click({ Invoke-PhoneReboot "" "Zwykły restart" })
$itemRebRecov.Add_Click({ Invoke-PhoneReboot "recovery" "Tryb Recovery" })
$itemRebBoot.Add_Click({ Invoke-PhoneReboot "bootloader" "Tryb Bootloader / Fastboot" })
$itemRebDown.Add_Click({ Invoke-PhoneReboot "download" "Tryb Download (Odin)" })

$itemCheck.Add_Click({ Update-AdbStatus $true })
$notify.Add_DoubleClick({ Update-AdbStatus $true })

$itemRestart.Add_Click({
    Restart-AdbServer $true
    $script:LastState = "retry"
    Update-AdbStatus $false
})

$itemPathAdb.Add_Click({
    $p = Select-ExeManual "Wskaż plik adb.exe" "ADB (adb.exe)|adb.exe|Wszystkie pliki (*.*)|*.*" $script:AdbConfigFile
    if ($p) { $script:AdbPath = $p; $script:LastState = "retry"; Update-AdbStatus $true }
})

$itemPathScrcpy.Add_Click({
    $p = Select-ExeManual "Wskaż plik scrcpy.exe" "scrcpy (scrcpy.exe)|scrcpy.exe|Wszystkie pliki (*.*)|*.*" $script:ScrcpyConfigFile
    if ($p) { $script:ScrcpyPath = $p; Show-Balloon "ADB Monitor" "Zapisano ścieżkę scrcpy.exe." ([System.Windows.Forms.ToolTipIcon]::Info) }
})

$itemExit.Add_Click({
    $timer.Stop()
    $notify.Visible = $false
    $notify.Dispose()
    [System.Windows.Forms.Application]::Exit()
})

# Timer co 3 sekundy
$timer = New-Object System.Windows.Forms.Timer
$timer.Interval = 3000
$timer.Add_Tick({ Update-AdbStatus $false })
$timer.Start()

Update-AdbStatus $false
[System.Windows.Forms.Application]::Run()
$mutex.ReleaseMutex()
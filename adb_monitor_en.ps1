# ============================================================
# ADB Monitor v2.4 (EN)
# ============================================================
Add-Type -AssemblyName System.Windows.Forms
Add-Type -AssemblyName System.Drawing

# Prevent running multiple instances simultaneously
$createdNew = $false
$mutex = New-Object System.Threading.Mutex($true, "Global\ADBMonitorTrayApp", [ref]$createdNew)
if (-not $createdNew) { exit }

$script:AppVersion          = "2.4"
$script:AdbConfigFile       = Join-Path $PSScriptRoot "adb_path.txt"
$script:ScrcpyConfigFile    = Join-Path $PSScriptRoot "scrcpy_path.txt"
$script:MonitorConfigFile   = Join-Path $PSScriptRoot "adb_monitor_config.txt"
$script:AdbPath             = $null
$script:ScrcpyPath          = $null
$script:LastState           = "init"
$script:ActiveSerial        = $null
$script:UsbSerial           = $null
$script:ActiveModel         = "Android Smartphone"
$script:UsbPhoneName        = $null
$script:BatteryText         = ""
$script:BatteryDetailText   = "Battery: no data"
$script:BatteryIsCharging   = $false
$script:LastBatteryCheck    = [DateTime]::MinValue
$script:LastAutoRestart     = [DateTime]::MinValue
$script:UsbCheckCounter     = 0
$script:ChargeLimit         = 80
$script:AutoChargeCutoff    = $false
$script:ChargeLimitPopup    = $true
$script:ChargeCutoffHook    = ""
$script:ChargeLimitNotified = $false
$script:ChargeCutoffActive  = $false
$script:AutoReconnectBridge = $false
$script:ShizukuCommand      = ""
$script:PorterCommand       = ""
$script:BridgeStatusText    = "Shizuku / Porter: not checked"
$script:LogcatProcess       = $null
$script:LogcatRawFile       = $null
$script:LogcatErrFile       = $null
$script:LogcatFinalFile     = $null
$script:LogcatHeaderText    = $null
$script:BugreportProcess    = $null
$script:BugreportTargetZip  = $null
$script:BugreportOutFile    = $null
$script:BugreportErrFile    = $null

# --- Load and save settings ---
function Load-MonitorConfig {
    if (-not (Test-Path $script:MonitorConfigFile)) { return }
    try {
        foreach ($line in (Get-Content $script:MonitorConfigFile -Encoding UTF8 -ErrorAction SilentlyContinue)) {
            if ($line -match '^\s*([^=]+)=(.*)$') {
                $k = $matches[1].Trim()
                $v = $matches[2].Trim()
                switch ($k) {
                    "ChargeLimit"         { $n = 0; if ([int]::TryParse($v, [ref]$n)) { $script:ChargeLimit = $n } }
                    "AutoChargeCutoff"    { $script:AutoChargeCutoff = ($v -eq "1" -or $v -eq "True") }
                    "ChargeLimitPopup"    { $script:ChargeLimitPopup = ($v -eq "1" -or $v -eq "True") }
                    "ChargeCutoffHook"    { $script:ChargeCutoffHook = $v }
                    "AutoReconnectBridge" { $script:AutoReconnectBridge = ($v -eq "1" -or $v -eq "True") }
                    "ShizukuCommand"      { $script:ShizukuCommand = $v }
                    "PorterCommand"       { $script:PorterCommand = $v }
                }
            }
        }
    } catch {}
}

function Save-MonitorConfig {
    try {
        $lines = @(
            "ChargeLimit=$($script:ChargeLimit)",
            "AutoChargeCutoff=$(if ($script:AutoChargeCutoff) { 1 } else { 0 })",
            "ChargeLimitPopup=$(if ($script:ChargeLimitPopup) { 1 } else { 0 })",
            "ChargeCutoffHook=$($script:ChargeCutoffHook)",
            "AutoReconnectBridge=$(if ($script:AutoReconnectBridge) { 1 } else { 0 })",
            "ShizukuCommand=$($script:ShizukuCommand)",
            "PorterCommand=$($script:PorterCommand)"
        )
        Set-Content -Path $script:MonitorConfigFile -Value $lines -Force -Encoding UTF8
    } catch {}
}

Load-MonitorConfig

# --- Command input dialog (WinForms) ---
function Show-CommandInputDialog([string]$title, [string]$promptText, [string]$defaultValue = "") {
    $form = New-Object System.Windows.Forms.Form
    $form.Text = $title
    $form.Size = New-Object System.Drawing.Size(640, 215)
    $form.StartPosition = [System.Windows.Forms.FormStartPosition]::CenterScreen
    $form.FormBorderStyle = [System.Windows.Forms.FormBorderStyle]::FixedDialog
    $form.MaximizeBox = $false
    $form.MinimizeBox = $false
    $form.TopMost = $true

    $lbl = New-Object System.Windows.Forms.Label
    $lbl.Location = New-Object System.Drawing.Point(14, 14)
    $lbl.Size = New-Object System.Drawing.Size(596, 60)
    $lbl.Text = $promptText
    $form.Controls.Add($lbl)

    $tb = New-Object System.Windows.Forms.TextBox
    $tb.Location = New-Object System.Drawing.Point(14, 82)
    $tb.Size = New-Object System.Drawing.Size(596, 24)
    $tb.Text = $defaultValue
    $form.Controls.Add($tb)

    $btnOk = New-Object System.Windows.Forms.Button
    $btnOk.Text = "Save"
    $btnOk.Location = New-Object System.Drawing.Point(434, 126)
    $btnOk.Size = New-Object System.Drawing.Size(84, 30)
    $btnOk.DialogResult = [System.Windows.Forms.DialogResult]::OK
    $form.Controls.Add($btnOk)

    $btnCancel = New-Object System.Windows.Forms.Button
    $btnCancel.Text = "Cancel"
    $btnCancel.Location = New-Object System.Drawing.Point(526, 126)
    $btnCancel.Size = New-Object System.Drawing.Size(84, 30)
    $btnCancel.DialogResult = [System.Windows.Forms.DialogResult]::Cancel
    $form.Controls.Add($btnCancel)

    $form.AcceptButton = $btnOk
    $form.CancelButton = $btnCancel

    $res = $form.ShowDialog()
    $val = $tb.Text.Trim()
    $form.Dispose()

    if ($res -eq [System.Windows.Forms.DialogResult]::OK) {
        return $val
    }
    return $null
}

# --- Colored system tray icons ---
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

# --- Locate adb.exe and scrcpy.exe ---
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
        "Could not find adb.exe in standard locations. Please select adb.exe in the next window.",
        "ADB Monitor",
        [System.Windows.Forms.MessageBoxButtons]::OK,
        [System.Windows.Forms.MessageBoxIcon]::Information
    ) | Out-Null

    $picked = Select-ExeManual "Select adb.exe" "ADB (adb.exe)|adb.exe|All files (*.*)|*.*" $script:AdbConfigFile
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

    $picked = Select-ExeManual "Select scrcpy.exe" "scrcpy (scrcpy.exe)|scrcpy.exe|All files (*.*)|*.*" $script:ScrcpyConfigFile
    if ($picked) { $script:ScrcpyPath = $picked; return $true }
    return $false
}

if (-not (Find-Adb)) { exit }

# --- Silent ADB execution ---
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

# --- Detect Android phones on USB (Samsung, LG, and others — excluding flash drives and disks) ---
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

    # 1. Strictly exclude flash drives, SSD/HDDs, card readers, hubs, mice, keyboards, monitors, etc.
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

    # 2. Universal Android ADB / Fastboot interfaces (any brand)
    if ($compat -match 'USB\\Class_FF&SubClass_42&Prot_0[13]' -or
        $hw -match 'USB\\Class_FF&SubClass_42&Prot_0[13]' -or
        $cls -match '^(AndroidUsbDeviceClass|ADBInterface|AndroidPhone|SAMSUNG_Android)$' -or
        $meta -match 'Android ADB|ADB Interface|Android Bootloader|Fastboot|Android Composite') {
        return $(if ($brand) { $brand } else { "Android Smartphone" })
    }

    # 3. Portable MTP/WPD devices directly on USB (non-USBSTOR)
    if (($cls -eq 'WPD' -or $compat -match 'USB\\MS_COMP_MTP' -or $hw -match 'MS_COMP_MTP') -and $id -match 'USB(\\|#)VID_') {
        if ($brand) { return $brand }
        if ($meta -match 'Android|Phone|Telefon|Smartfon|Galaxy|Pixel|Xiaomi|Redmi|POCO|Xperia|OnePlus|Huawei|Honor|Moto|LG|LGE|Nokia|Nothing|Realme|OPPO|vivo') {
            return "Android Smartphone"
        }
    }

    # 4. Dedicated mobile drivers/modems (Samsung, LG, Android)
    if ($svc -match '^(ssudbus|dg_ssudbus|ssudmdm|ssudqcfilter|lgandnetbus|lgandnetmodem|lgandnetdiag|lgusbmodem|androidusb)$' -or
        ($brand -and $meta -match 'SAMSUNG Mobile|Samsung Android|LGE Android|LGE Mobile|LG Mobile|Android USB|MTP USB')) {
        return $(if ($brand) { $brand } else { "Android Smartphone" })
    }

    # 5. Known Samsung & LG smartphone PIDs (e.g., charge-only / Download Mode)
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

# --- Advanced battery telemetry (W, A, V, time to full, limit & alert/cutoff) ---
function Format-DurationMinutes([double]$minutes) {
    $totalMin = [int][Math]::Round($minutes)
    if ($totalMin -lt 1) { return "<1 min" }
    if ($totalMin -lt 60) { return "$totalMin min" }
    $h = [int][Math]::Floor($totalMin / 60)
    $m = $totalMin % 60
    if ($m -eq 0) { return "${h}h" }
    return "${h}h ${m}m"
}

function Parse-BatteryStatsRemaining([string]$text) {
    if ($text -match 'Charge time remaining:\s*\+?([^\r\n]+)') {
        $rawTime = $matches[1].Trim()
        if ($rawTime -match '^0\s*ms$' -or $rawTime -match '^-') { return "" }
        $hours = 0; $mins = 0
        if ($rawTime -match '(\d+)\s*d') { $hours += ([int]$matches[1] * 24) }
        if ($rawTime -match '(\d+)\s*h') { $hours += [int]$matches[1] }
        if ($rawTime -match '(\d+)\s*m(?!s)') { $mins += [int]$matches[1] }
        $tot = ($hours * 60) + $mins
        if ($tot -gt 0 -and $tot -lt 1440) { return (Format-DurationMinutes $tot) }
    }
    return ""
}

function Get-BatteryTelemetry([string]$serial) {
    if (-not $serial) { return $null }
    $shellCmd = 'dumpsys battery; echo ===SYSFS===; for f in current_now current_avg voltage_now charge_counter charge_full charge_full_design; do if [ -r /sys/class/power_supply/battery/$f ]; then echo SYS_$f=$(cat /sys/class/power_supply/battery/$f 2>/dev/null); fi; done; echo ===TIME===; dumpsys batterystats 2>/dev/null | grep -i Charge.time.remaining | head -n 1'
    $out = Invoke-Adb "-s `"$serial`" shell `"$shellCmd`"" 4500
    if (-not $out -or $out -eq "TIMEOUT" -or $out -eq "ERROR") { return $null }

    $level = -1
    if ($out -match '(?m)^\s*level:\s*(\d+)') { $level = [int]$matches[1] }
    if ($level -lt 0) { return $null }

    $statusCode = ""
    if ($out -match '(?m)^\s*status:\s*(\d+)') { $statusCode = $matches[1] }
    $isCharging = ($statusCode -eq "2")
    $isFull     = ($statusCode -eq "5")

    $tempC = $null
    if ($out -match '(?m)^\s*temperature:\s*(-?\d+)') {
        $tempC = [Math]::Round(([double]$matches[1] / 10.0), 1)
    }

    # Voltage (V)
    $volts = $null
    if ($out -match '(?m)^SYS_voltage_now=(-?\d+)') {
        $rawV = [double]$matches[1]
        if ($rawV -gt 100000) { $volts = $rawV / 1000000.0 }
        elseif ($rawV -gt 100) { $volts = $rawV / 1000.0 }
    }
    if ($null -eq $volts -and $out -match '(?m)^\s*voltage:\s*(\d+)') {
        $rawV = [double]$matches[1]
        if ($rawV -gt 100000) { $volts = $rawV / 1000000.0 }
        elseif ($rawV -gt 100) { $volts = $rawV / 1000.0 }
    }

    # Current (A)
    $amps = $null
    $rawCurr = $null
    if ($out -match '(?m)^SYS_current_now=(-?\d+)') { $rawCurr = [double]$matches[1] }
    elseif ($out -match '(?m)^SYS_current_avg=(-?\d+)') { $rawCurr = [double]$matches[1] }
    elseif ($out -match '(?m)^\s*current now:\s*(-?\d+)') { $rawCurr = [double]$matches[1] }

    if ($null -ne $rawCurr -and $rawCurr -ne 0) {
        $absCurr = [Math]::Abs($rawCurr)
        if ($absCurr -gt 10000) { $amps = $absCurr / 1000000.0 }
        else { $amps = $absCurr / 1000.0 }
    }

    # Power (W) = V * A
    $watts = $null
    if ($null -ne $volts -and $null -ne $amps -and $volts -gt 2.0 -and $volts -lt 12.0) {
        $watts = $volts * $amps
    }

    # Estimated time to full charge
    $timeRem = ""
    if ($isCharging -and $level -lt 100) {
        $timeRem = Parse-BatteryStatsRemaining $out
        if (-not $timeRem -and $null -ne $amps -and $amps -gt 0.05) {
            $curAh = $null; $fullAh = $null
            if ($out -match '(?m)^SYS_charge_counter=(\d+)') {
                $v = [double]$matches[1]; $curAh = if ($v -gt 20000) { $v / 1000000.0 } else { $v / 1000.0 }
            } elseif ($out -match '(?m)^\s*Charge counter:\s*(\d+)') {
                $v = [double]$matches[1]; $curAh = if ($v -gt 20000) { $v / 1000000.0 } else { $v / 1000.0 }
            }
            if ($out -match '(?m)^SYS_charge_full=(\d+)') {
                $v = [double]$matches[1]; $fullAh = if ($v -gt 20000) { $v / 1000000.0 } else { $v / 1000.0 }
            } elseif ($out -match '(?m)^SYS_charge_full_design=(\d+)') {
                $v = [double]$matches[1]; $fullAh = if ($v -gt 20000) { $v / 1000000.0 } else { $v / 1000.0 }
            } elseif ($null -ne $curAh -and $level -gt 5) {
                $fullAh = $curAh / ($level / 100.0)
            }
            if ($null -ne $curAh -and $null -ne $fullAh -and $fullAh -gt $curAh) {
                $remAh = $fullAh - $curAh
                $estMin = (($remAh / $amps) * 60.0) * 1.15
                if ($estMin -gt 0 -and $estMin -lt 1440) {
                    $timeRem = "~" + (Format-DurationMinutes $estMin)
                }
            }
        }
    }

    $shortParts = @("$level%")
    $detailParts = @("$level%")

    if ($isCharging) {
        if ($null -ne $watts -and $null -ne $amps) {
            $wStr = "{0:F1}W" -f $watts
            $aStr = "{0:F2}A" -f $amps
            $shortParts += $wStr
            $shortParts += $aStr
            $detailParts += "Charging: $wStr / $aStr"
        } else {
            $shortParts += "(Chg)"
            $detailParts += "Charging"
        }
        if ($timeRem) {
            $shortParts += "($timeRem)"
            $detailParts += "To full: $timeRem"
        }
    } elseif ($isFull) {
        $shortParts += "(Full)"
        $detailParts += "Full"
    } else {
        if ($null -ne $watts -and $null -ne $amps) {
            $detailParts += ("Discharging: -{0:F1}W / -{1:F2}A" -f $watts, $amps)
        }
    }

    if ($null -ne $volts) { $detailParts += ("{0:F2}V" -f $volts) }
    if ($null -ne $tempC) { $detailParts += ("{0:F1}°C" -f $tempC) }
    if ($script:ChargeCutoffActive) { $detailParts += "[Cutoff active]" }

    return @{
        Level      = $level
        IsCharging = $isCharging
        IsFull     = $isFull
        Volts      = $volts
        Amps       = $amps
        Watts      = $watts
        TempC      = $tempC
        TimeRem    = $timeRem
        ShortText  = ($shortParts -join " ")
        DetailText = ($detailParts -join " | ")
    }
}

function Set-PhoneChargingState([string]$serial, [bool]$enable) {
    if (-not $serial) { return @{ Success = $false; Reason = "NO_DEVICE" } }
    if ($enable) {
        $sh = 'su -c ''DONE=0; for p in /sys/class/power_supply/battery/batt_slate_mode /sys/class/power_supply/battery/input_suspend; do if [ -w $p ]; then echo 0 > $p 2>/dev/null && DONE=1; fi; done; for p in /sys/class/power_supply/battery/charging_enabled /sys/class/power_supply/battery/battery_charging_enabled /sys/class/power_supply/usb/charging_enabled; do if [ -w $p ]; then echo 1 > $p 2>/dev/null && DONE=1; fi; done; if [ $DONE -eq 1 ]; then echo OK; else echo NO_NODE; fi'''
    } else {
        $sh = 'su -c ''for p in /sys/class/power_supply/battery/batt_slate_mode /sys/class/power_supply/battery/input_suspend; do if [ -w $p ]; then echo 1 > $p 2>/dev/null && echo OK:$p && exit 0; fi; done; for p in /sys/class/power_supply/battery/charging_enabled /sys/class/power_supply/battery/battery_charging_enabled /sys/class/power_supply/usb/charging_enabled; do if [ -w $p ]; then echo 0 > $p 2>/dev/null && echo OK:$p && exit 0; fi; done; echo NO_NODE'''
    }
    $res = Invoke-Adb "-s `"$serial`" shell `"$sh`"" 5000 $true
    if ($res -match 'OK(:(\S+))?') {
        return @{ Success = $true; Node = $matches[2] }
    }
    if ($res -match 'not found|Permission denied|inaccessible|denied') {
        return @{ Success = $false; Reason = "NO_ROOT" }
    }
    return @{ Success = $false; Reason = "UNSUPPORTED" }
}

function Invoke-ChargeLimitHook {
    if (-not $script:ChargeCutoffHook) { return $false }
    try {
        Start-Process "cmd.exe" -ArgumentList "/c $($script:ChargeCutoffHook)" -WindowStyle Hidden
        return $true
    } catch {
        return $false
    }
}

function Test-BatteryChargeLimit($batInfo, [string]$serial) {
    if ($null -eq $batInfo -or -not $serial) { return }
    $limit = $script:ChargeLimit

    # Reset notification flag once battery drops at least 3% below limit or charger is unplugged
    if (-not $batInfo.IsCharging -and -not $batInfo.IsFull) {
        if (-not $script:ChargeCutoffActive) { $script:ChargeLimitNotified = $false }
        if ($script:ChargeCutoffActive -and $limit -gt 0 -and $batInfo.Level -le ($limit - 5)) {
            $res = Set-PhoneChargingState $serial $true
            if ($res.Success) {
                $script:ChargeCutoffActive = $false
                $script:ChargeLimitNotified = $false
                Show-Balloon "Battery - Charging resumed" "Battery dropped to $($batInfo.Level)%. Charging resumed (limit: $limit%)." ([System.Windows.Forms.ToolTipIcon]::Info)
            }
        }
        return
    }

    if ($limit -le 0) { return }
    if ($batInfo.Level -le ($limit - 3)) {
        $script:ChargeLimitNotified = $false
        return
    }

    if ($batInfo.Level -ge $limit -and -not $script:ChargeLimitNotified) {
        $script:ChargeLimitNotified = $true
        try { [System.Media.SystemSounds]::Exclamation.Play() } catch {}

        $cutSucceeded = $false
        $extraNote = ""

        if ($script:AutoChargeCutoff) {
            $cut = Set-PhoneChargingState $serial $false
            if ($cut.Success) {
                $script:ChargeCutoffActive = $true
                $cutSucceeded = $true
                Show-Balloon "Charge limit $limit% reached!" "Battery is at $($batInfo.Level)%. Hardware charging cutoff applied (root)." ([System.Windows.Forms.ToolTipIcon]::Info)
            } else {
                $extraNote = if ($cut.Reason -eq "NO_ROOT") {
                    "`r`n`r`nNote: On-device hardware charging cutoff requires root — unrooted Android blocks modifying charging state."
                } else {
                    "`r`n`r`nNote: This kernel does not support sysfs charging cutoff."
                }
            }
        }

        if (-not $cutSucceeded -and $script:ChargeCutoffHook) {
            if (Invoke-ChargeLimitHook) {
                $extraNote += "`r`n`r`nExecuted custom PC cutoff command."
            }
        }

        if (-not $cutSucceeded) {
            Show-Balloon "Charge limit $limit% reached! ($($batInfo.Level)%)" "Unplug the USB cable to protect your battery." ([System.Windows.Forms.ToolTipIcon]::Warning)
            if ($script:ChargeLimitPopup) {
                if ($timer) { $timer.Stop() }
                try {
                    [System.Windows.Forms.MessageBox]::Show(
                        "Battery on $($script:ActiveModel) reached $($batInfo.Level)% (configured limit: $limit%).`r`nYou can unplug the USB cable now to protect battery health.$extraNote",
                        "ADB Monitor - Charge Limit $limit%",
                        [System.Windows.Forms.MessageBoxButtons]::OK,
                        [System.Windows.Forms.MessageBoxIcon]::Information,
                        [System.Windows.Forms.MessageBoxDefaultButton]::Button1,
                        [System.Windows.Forms.MessageBoxOptions]::DefaultDesktopOnly
                    ) | Out-Null
                } finally {
                    if ($timer) { $timer.Start() }
                }
            }
        }
    }
}

# --- Shizuku, Porter (d4rken-org/porter) and SD Maid SE support ---
function Normalize-AdbCommandArgs([string]$rawCmd) {
    if (-not $rawCmd) { return "" }
    $cmd = $rawCmd.Trim()
    $cmd = $cmd -replace '^&\s*', ''
    $cmd = $cmd -replace '^"[^"]*adb(?:\.exe)?"\s+', ''
    $cmd = $cmd -replace "^'[^']*adb(?:\.exe)?'\s+", ''
    $cmd = $cmd -replace '^(?:\.[\\/])?(?:[^\s]*[\\/])?adb(?:\.exe)?\s+', ''
    $cmd = $cmd -replace '^-s\s+\S+\s+', ''
    $cmd = $cmd.Trim()
    if (-not $cmd) { return "" }
    if ($cmd -notmatch '^(?i)shell\s+') {
        $cmd = "shell $cmd"
    }
    return $cmd
}

function Get-PrivilegeBridgeStatus([string]$serial) {
    if (-not $serial) { return $null }
    # Note: the space after $( in "$( (ps ..." is critical for Android mksh (without it $(( is parsed as arithmetic!)
    $sh = 'echo SHIZUKU_PKG=$(pm path moe.shizuku.privileged.api 2>/dev/null | head -n 1); echo PORTER_PKG=$(pm list packages 2>/dev/null | grep -i eu.darken.porter | head -n 1 | cut -d: -f2); echo SDMSE_PKG=$(pm list packages 2>/dev/null | grep -i eu.darken.sdmse | head -n 1 | cut -d: -f2); echo SHIZUKU_RUN=$( (ps -A -o ARGS 2>/dev/null || ps -A 2>/dev/null || ps 2>/dev/null) | grep -E ''shizuku_server|rikka\.shizuku\.server|app_process.*shizuku'' | grep -v grep | head -n 1); echo PORTER_RUN=$( (ps -A -o ARGS 2>/dev/null || ps -A 2>/dev/null || ps 2>/dev/null) | grep -iE ''porter_server|eu\.darken\.porter.*(server|daemon|starter)|app_process.*porter'' | grep -v grep | head -n 1)'
    $out = Invoke-Adb "-s `"$serial`" shell `"$sh`"" 5000
    if (-not $out -or $out -eq "TIMEOUT" -or $out -eq "ERROR") { return $null }

    $shizukuInstalled = ($out -match '(?m)^SHIZUKU_PKG=package:')
    $porterPkg = if ($out -match '(?m)^PORTER_PKG=(\S+)') { $matches[1].Trim() } else { $null }
    $sdmsePkg  = if ($out -match '(?m)^SDMSE_PKG=(\S+)')  { $matches[1].Trim() } else { $null }

    $shizukuRunning = ($out -match '(?m)^SHIZUKU_RUN=\S+')
    $porterRunning  = ($out -match '(?m)^PORTER_RUN=\S+')

    # Porter uses Shizuku protocol compatibility (often also as shizuku_server)
    if (-not $porterRunning -and $porterPkg -and -not $shizukuInstalled -and $shizukuRunning) {
        $porterRunning = $true
        $shizukuRunning = $false
    }

    return @{
        ShizukuInstalled = $shizukuInstalled
        ShizukuRunning   = $shizukuRunning
        PorterPackage    = $porterPkg
        PorterRunning    = $porterRunning
        SdMaidPackage    = $sdmsePkg
    }
}

function Update-BridgeMenuStatus($st) {
    if ($null -eq $st) {
        $script:BridgeStatusText = "Status: No ADB connection"
    } else {
        $sStr = if ($st.ShizukuRunning) { "Running" } elseif ($st.ShizukuInstalled) { "Stopped" } else { "Not installed" }
        $pStr = if ($st.PorterRunning)  { "Running" } elseif ($st.PorterPackage)    { "Stopped" } else { "Not installed" }
        $mStr = if ($st.SdMaidPackage)  { "OK" } else { "Not installed" }
        $script:BridgeStatusText = "Shizuku: $sStr | Porter: $pStr | SD Maid SE: $mStr"
    }
    if ($itemBridgeStatus) { $itemBridgeStatus.Text = $script:BridgeStatusText }
}

function Find-BridgeStartCommand([string]$serial, [string]$pkgName, [string[]]$preferredBins) {
    if (-not $serial -or -not $pkgName) { return $null }
    $pathOut = Invoke-Adb "-s `"$serial`" shell pm path $pkgName" 5000
    if (-not $pathOut -or $pathOut -eq "TIMEOUT" -or $pathOut -eq "ERROR") { return $null }

    $apkPath = $null
    foreach ($ln in ($pathOut -split "`r?`n")) {
        $t = $ln.Trim()
        if ($t -match '^package:(.+/base\.apk)$') { $apkPath = $matches[1].Trim(); break }
    }
    if (-not $apkPath) {
        foreach ($ln in ($pathOut -split "`r?`n")) {
            $t = $ln.Trim()
            if ($t -match '^package:(.+\.apk)$') { $apkPath = $matches[1].Trim(); break }
        }
    }
    if (-not $apkPath) { return $null }

    $idx = $apkPath.LastIndexOf('/')
    if ($idx -le 0) { return $null }
    $appDir = $apkPath.Substring(0, $idx)

    # Direct check of known paths (reliable on unrooted Android 10 without find)
    $abiList = @("arm64", "arm", "x86_64", "x86")
    $checks = New-Object System.Collections.Generic.List[string]
    foreach ($abi in $abiList) {
        foreach ($bin in $preferredBins) {
            $checks.Add("if [ -x $appDir/lib/$abi/$bin ]; then echo FOUND:$appDir/lib/$abi/$bin; exit 0; fi")
        }
    }
    $checks.Add('for d in ' + "$appDir/lib/arm64 $appDir/lib/arm $appDir/lib/x86_64 $appDir/lib/x86" + '; do for f in $d/lib*porter*.so $d/lib*shizuku*.so $d/lib*starter*.so; do if [ -x $f ]; then echo FOUND:$f; exit 0; fi; done; done')
    $checks.Add("for s in /storage/emulated/0/Android/data/$pkgName/start.sh /storage/emulated/0/Android/data/$pkgName/files/start.sh /sdcard/Android/data/$pkgName/start.sh; do if [ -f `$s ]; then echo FOUND_SH:`$s; exit 0; fi; done")

    $probeCmd = ($checks -join "; ")
    $res = Invoke-Adb "-s `"$serial`" shell `"$probeCmd`"" 5000
    if ($res -match '(?m)^FOUND:(\S+)') {
        return "adb shell $($matches[1].Trim())"
    }
    if ($res -match '(?m)^FOUND_SH:(\S+)') {
        return "adb shell sh $($matches[1].Trim())"
    }
    return $null
}

function Edit-BridgeCommand([string]$kind) {
    $isPorter = ($kind -eq "Porter")
    $current = if ($isPorter) { $script:PorterCommand } else { $script:ShizukuCommand }

    # Pre-fill auto-detected command if empty and phone is connected
    if (-not $current -and $script:ActiveSerial) {
        if ($isPorter) {
            $st0 = Get-PrivilegeBridgeStatus $script:ActiveSerial
            if ($st0 -and $st0.PorterPackage) {
                $detected = Find-BridgeStartCommand $script:ActiveSerial $st0.PorterPackage @("libporter.so", "libshizuku.so", "libstarter.so")
                if ($detected) { $current = $detected }
            }
        } else {
            $detected = Find-BridgeStartCommand $script:ActiveSerial "moe.shizuku.privileged.api" @("libshizuku.so", "libstarter.so")
            if ($detected) { $current = $detected }
        }
    }

    $hint = if ($isPorter) {
        "Paste the exact command from Porter (Start by connecting to a computer -> View command).`r`nThe script will save it and automatically use your adb.exe path. Leave empty to use auto-detection."
    } else {
        "Paste the exact startup command from Shizuku (e.g., adb shell /data/app/.../libshizuku.so).`r`nThe script will save it and automatically use your adb.exe path. Leave empty to use auto-detection."
    }

    $entered = Show-CommandInputDialog "Startup Command: $kind" $hint $current
    if ($null -eq $entered) { return $false }

    if ($isPorter) { $script:PorterCommand = $entered } else { $script:ShizukuCommand = $entered }
    Save-MonitorConfig

    if ($entered) {
        Show-Balloon "$kind - Command saved" "Saved custom startup command for $kind." ([System.Windows.Forms.ToolTipIcon]::Info)
    } else {
        Show-Balloon "$kind - Auto-detection" "Cleared custom command. The script will auto-detect $kind path." ([System.Windows.Forms.ToolTipIcon]::Info)
    }
    return $true
}

function Start-BridgeService([string]$kind, [string]$serial, [bool]$silent = $false) {
    if (-not $serial) {
        if (-not $silent) { Show-Balloon $kind "No phone connected via ADB." ([System.Windows.Forms.ToolTipIcon]::Warning) }
        return $false
    }

    $isPorter = ($kind -eq "Porter")
    $st0 = Get-PrivilegeBridgeStatus $serial
    $pkg = if ($isPorter) {
        if ($st0 -and $st0.PorterPackage) { $st0.PorterPackage } else { $null }
    } else {
        if ($st0 -and $st0.ShizukuInstalled) { "moe.shizuku.privileged.api" } else { $null }
    }

    $savedCmd = if ($isPorter) { $script:PorterCommand } else { $script:ShizukuCommand }
    $bins = if ($isPorter) { @("libporter.so", "libshizuku.so", "libstarter.so") } else { @("libshizuku.so", "libstarter.so") }

    if (-not $pkg -and -not $savedCmd) {
        if (-not $silent) { Show-Balloon $kind "$kind is not installed on this phone." ([System.Windows.Forms.ToolTipIcon]::Warning) }
        return $false
    }

    $cmdToRun = $savedCmd
    $usedSaved = [bool]$savedCmd

    if (-not $cmdToRun -and $pkg) {
        $cmdToRun = Find-BridgeStartCommand $serial $pkg $bins
    }

    # If still no command found, prompt user and save it
    if (-not $cmdToRun) {
        if (-not $silent) {
            $edited = Edit-BridgeCommand $kind
            if ($edited) {
                $cmdToRun = if ($isPorter) { $script:PorterCommand } else { $script:ShizukuCommand }
                $usedSaved = [bool]$cmdToRun
            }
        }
        if (-not $cmdToRun) {
            if (-not $silent) {
                Show-Balloon "$kind - Command missing" "Could not auto-detect startup command. Paste it in: Shizuku / Porter -> Set $kind startup command..." ([System.Windows.Forms.ToolTipIcon]::Warning)
            }
            return $false
        }
    }

    $adbArgs = Normalize-AdbCommandArgs $cmdToRun
    $res = Invoke-Adb "-s `"$serial`" $adbArgs" 12000 $true

    # If saved command has an outdated app folder hash after an update -> try auto-refreshing it
    if ($usedSaved -and $pkg -and ($res -match 'No such file|not found|inaccessible')) {
        $freshCmd = Find-BridgeStartCommand $serial $pkg $bins
        if ($freshCmd -and $freshCmd -ne $cmdToRun) {
            if ($isPorter) { $script:PorterCommand = $freshCmd } else { $script:ShizukuCommand = $freshCmd }
            Save-MonitorConfig
            $adbArgs = Normalize-AdbCommandArgs $freshCmd
            $res = Invoke-Adb "-s `"$serial`" $adbArgs" 12000 $true
        }
    }

    Start-Sleep -Milliseconds 1300
    $st = Get-PrivilegeBridgeStatus $serial
    Update-BridgeMenuStatus $st

    $ok = if ($isPorter) {
        ($st -and ($st.PorterRunning -or $st.ShizukuRunning))
    } else {
        ($st -and $st.ShizukuRunning)
    }

    if ($ok) {
        if (-not $silent) {
            Show-Balloon "$kind started!" "$kind service is now running via ADB." ([System.Windows.Forms.ToolTipIcon]::Info)
        }
        return $true
    }

    if (-not $silent) {
        $shortErr = if ($res) { ($res -replace '\s+', ' ').Trim() } else { "No response from ADB" }
        if ($shortErr.Length -gt 140) { $shortErr = $shortErr.Substring(0, 140) + "..." }
        Show-Balloon "$kind - Service not detected" "Command ran, but the service process did not report back. Output: $shortErr" ([System.Windows.Forms.ToolTipIcon]::Warning)
    }
    return $false
}

function Start-ShizukuServer([string]$serial, [bool]$silent = $false) {
    return (Start-BridgeService "Shizuku" $serial $silent)
}

function Start-PorterServer([string]$serial, [bool]$silent = $false) {
    return (Start-BridgeService "Porter" $serial $silent)
}

function Invoke-CheckAndReconnectBridge([bool]$autoMode = $false) {
    if (-not $script:ActiveSerial) {
        if (-not $autoMode) { Show-Balloon "Shizuku / Porter" "No phone connected via ADB." ([System.Windows.Forms.ToolTipIcon]::Warning) }
        return
    }
    $serial = $script:ActiveSerial
    $st = Get-PrivilegeBridgeStatus $serial
    Update-BridgeMenuStatus $st
    if ($null -eq $st) { return }

    $restarted = @()
    if (($st.PorterPackage -or $script:PorterCommand) -and -not $st.PorterRunning -and -not $st.ShizukuRunning) {
        if (Start-PorterServer $serial $true) { $restarted += "Porter" }
    }
    if (($st.ShizukuInstalled -or $script:ShizukuCommand) -and -not $st.ShizukuRunning -and -not ($restarted -contains "Porter")) {
        if (Start-ShizukuServer $serial $true) { $restarted += "Shizuku" }
    }

    $stAfter = Get-PrivilegeBridgeStatus $serial
    Update-BridgeMenuStatus $stAfter

    if ($restarted.Count -gt 0) {
        Show-Balloon "Reconnected!" "Automatically started: $($restarted -join ', '). ($($script:BridgeStatusText))" ([System.Windows.Forms.ToolTipIcon]::Info)
    } elseif (-not $autoMode) {
        Show-Balloon "Shizuku / Porter / SD Maid SE Status" $script:BridgeStatusText ([System.Windows.Forms.ToolTipIcon]::Info)
    }
}

function Start-SdMaidSeWithBridge {
    if (-not $script:ActiveSerial) {
        Show-Balloon "SD Maid SE" "No phone connected via ADB." ([System.Windows.Forms.ToolTipIcon]::Warning)
        return
    }
    $serial = $script:ActiveSerial
    [System.Windows.Forms.Application]::DoEvents()
    $st = Get-PrivilegeBridgeStatus $serial
    Update-BridgeMenuStatus $st

    if (-not ($st -and $st.SdMaidPackage)) {
        Show-Balloon "SD Maid SE" "SD Maid SE (eu.darken.sdmse) is not installed on this phone." ([System.Windows.Forms.ToolTipIcon]::Warning)
        return
    }

    $pkg = $st.SdMaidPackage
    $bridgeInfo = ""
    if (($st.PorterPackage -or $script:PorterCommand) -and -not $st.PorterRunning -and -not $st.ShizukuRunning) {
        if (Start-PorterServer $serial $true) { $bridgeInfo = "Started Porter. " }
    } elseif (($st.ShizukuInstalled -or $script:ShizukuCommand) -and -not $st.ShizukuRunning -and -not $st.PorterRunning) {
        if (Start-ShizukuServer $serial $true) { $bridgeInfo = "Started Shizuku. " }
    }

    Invoke-Adb "-s `"$serial`" shell `"appops set $pkg GET_USAGE_STATS allow; appops set $pkg MANAGE_EXTERNAL_STORAGE allow`"" 4000 | Out-Null
    Invoke-Adb "-s `"$serial`" shell monkey -p $pkg -c android.intent.category.LAUNCHER 1" 4000 | Out-Null

    $stFinal = Get-PrivilegeBridgeStatus $serial
    Update-BridgeMenuStatus $stFinal
    Show-Balloon "SD Maid SE ready!" "${bridgeInfo}Granted ADB permissions and launched SD Maid SE on the phone." ([System.Windows.Forms.ToolTipIcon]::Info)
}

# --- Tray icon and context menu setup ---
$notify = New-Object System.Windows.Forms.NotifyIcon
$notify.Icon = $iconGray
$notify.Text = "ADB Monitor: Starting..."
$notify.Visible = $true

$menu = New-Object System.Windows.Forms.ContextMenuStrip

$itemVersion = $menu.Items.Add("ADB Monitor v$($script:AppVersion)")
$itemVersion.Enabled = $false
$itemStatus = $menu.Items.Add("Status: Checking...")
$itemStatus.Enabled = $false
$menu.Items.Add("-") | Out-Null

# MTP Section
$itemOpenPhone = $menu.Items.Add("Open Phone (Internal Storage)")
$itemOpenCard  = $menu.Items.Add("Open Card (SD Card)")
$menuPhotos    = New-Object System.Windows.Forms.ToolStripMenuItem("Open Photos (DCIM\Camera)")
$itemPhotoCard = $menuPhotos.DropDownItems.Add("From SD Card (Card\DCIM\Camera)")
$itemPhotoPhone = $menuPhotos.DropDownItems.Add("From Internal Storage (Phone\DCIM\Camera)")
$menu.Items.Add($menuPhotos) | Out-Null
$menu.Items.Add("-") | Out-Null

# Wi-Fi Section
$menuWifi       = New-Object System.Windows.Forms.ToolStripMenuItem("ADB over Wi-Fi")
$itemWifiConn   = $menuWifi.DropDownItems.Add("Connect via Wi-Fi (from USB cable)")
$itemWifiDiscon = $menuWifi.DropDownItems.Add("Disconnect all Wi-Fi connections")
$menu.Items.Add($menuWifi) | Out-Null

# Tools Section
$menuTools      = New-Object System.Windows.Forms.ToolStripMenuItem("ADB Tools")
$itemCmd        = $menuTools.DropDownItems.Add("Open ADB Console (CMD)")
$itemScreenshot = $menuTools.DropDownItems.Add("Take Screenshot (Desktop + Clipboard)")
$itemApk        = $menuTools.DropDownItems.Add("Install APK file...")
$itemScrcpy     = $menuTools.DropDownItems.Add("Mirror Phone Screen (scrcpy)")
$menuTools.DropDownItems.Add("-") | Out-Null

$menuLogs       = New-Object System.Windows.Forms.ToolStripMenuItem("Error Logs / Diagnostics (ROM)")
$itemLogcatNow  = $menuLogs.DropDownItems.Add("Save current logcat (all buffers)")
$itemLogcatErr  = $menuLogs.DropDownItems.Add("Save errors & crashes only (logcat E/F + crash)")
$itemLogcatLive = $menuLogs.DropDownItems.Add("Record live logcat (clear & capture bug)")
$menuLogs.DropDownItems.Add("-") | Out-Null
$itemDmesg      = $menuLogs.DropDownItems.Add("Save kernel log (dmesg - requires root)")
$itemBugreport  = $menuLogs.DropDownItems.Add("Generate full bug report (bugreport.zip)")
$menuLogs.DropDownItems.Add("-") | Out-Null
$itemOpenLogs   = $menuLogs.DropDownItems.Add("Open logs folder (Desktop\ADB_Logs)")
$menuTools.DropDownItems.Add($menuLogs) | Out-Null
$menuTools.DropDownItems.Add("-") | Out-Null

$menuReboot     = New-Object System.Windows.Forms.ToolStripMenuItem("Reboot Phone")
$itemRebNormal  = $menuReboot.DropDownItems.Add("Normal Reboot")
$itemRebRecov   = $menuReboot.DropDownItems.Add("Recovery Mode")
$itemRebBoot    = $menuReboot.DropDownItems.Add("Bootloader / Fastboot Mode")
$itemRebDown    = $menuReboot.DropDownItems.Add("Download Mode (Odin - Samsung)")
$menuTools.DropDownItems.Add($menuReboot) | Out-Null
$menu.Items.Add($menuTools) | Out-Null

# Battery & Charging Section
$menuBattery        = New-Object System.Windows.Forms.ToolStripMenuItem("Battery & Charging")
$itemBatSummary     = $menuBattery.DropDownItems.Add("Battery: no data")
$itemBatSummary.Enabled = $false
$itemBatRefresh     = $menuBattery.DropDownItems.Add("Refresh power (W / A) & time now")
$menuBattery.DropDownItems.Add("-") | Out-Null

$menuChargeLimit    = New-Object System.Windows.Forms.ToolStripMenuItem("Charge Limit (alert / cutoff)")
$script:LimitMenuItems = @{}
foreach ($limVal in @(0, 75, 80, 85, 90, 95)) {
    $lbl = if ($limVal -eq 0) { "Disabled" } elseif ($limVal -eq 80) { "80% (recommended)" } else { "$limVal%" }
    $mi = New-Object System.Windows.Forms.ToolStripMenuItem($lbl)
    $mi.Tag = $limVal
    $mi.Checked = ($script:ChargeLimit -eq $limVal)
    $menuChargeLimit.DropDownItems.Add($mi) | Out-Null
    $script:LimitMenuItems[$limVal] = $mi
}
$menuBattery.DropDownItems.Add($menuChargeLimit) | Out-Null

$itemBatPopupToggle = New-Object System.Windows.Forms.ToolStripMenuItem("Show popup alert at limit (recommended without root)")
$itemBatPopupToggle.CheckOnClick = $true
$itemBatPopupToggle.Checked = $script:ChargeLimitPopup
$menuBattery.DropDownItems.Add($itemBatPopupToggle) | Out-Null

$itemBatHook        = $menuBattery.DropDownItems.Add("PC command at limit (e.g., Wi-Fi smart plug / uhubctl)...")
$menuBattery.DropDownItems.Add("-") | Out-Null

$itemBatCutoffToggle = New-Object System.Windows.Forms.ToolStripMenuItem("Hardware charge cutoff on phone (root only)")
$itemBatCutoffToggle.CheckOnClick = $true
$itemBatCutoffToggle.Checked = $script:AutoChargeCutoff
$menuBattery.DropDownItems.Add($itemBatCutoffToggle) | Out-Null

$itemBatResume      = $menuBattery.DropDownItems.Add("Resume charging now (undo cutoff - root)")
$menu.Items.Add($menuBattery) | Out-Null

# Shizuku / Porter / SD Maid SE Section
$menuBridge         = New-Object System.Windows.Forms.ToolStripMenuItem("Shizuku / Porter / SD Maid SE")
$itemBridgeStatus   = $menuBridge.DropDownItems.Add("Shizuku / Porter: not checked")
$itemBridgeStatus.Enabled = $false
$menuBridge.DropDownItems.Add("-") | Out-Null
$itemBridgeCheck    = $menuBridge.DropDownItems.Add("Check status & reconnect (Shizuku / Porter)")
$itemStartShizuku   = $menuBridge.DropDownItems.Add("Start / Reconnect Shizuku")
$itemStartPorter    = $menuBridge.DropDownItems.Add("Start / Reconnect Porter (d4rken)")
$itemRunSdMaid      = $menuBridge.DropDownItems.Add("Prepare & launch SD Maid SE")
$menuBridge.DropDownItems.Add("-") | Out-Null
$itemEditShizukuCmd = $menuBridge.DropDownItems.Add("Set / edit Shizuku startup command...")
$itemEditPorterCmd  = $menuBridge.DropDownItems.Add("Set / edit Porter startup command...")
$menuBridge.DropDownItems.Add("-") | Out-Null
$itemBridgeAuto     = New-Object System.Windows.Forms.ToolStripMenuItem("Auto-start Shizuku/Porter on connect")
$itemBridgeAuto.CheckOnClick = $true
$itemBridgeAuto.Checked = $script:AutoReconnectBridge
$menuBridge.DropDownItems.Add($itemBridgeAuto) | Out-Null
$menu.Items.Add($menuBridge) | Out-Null
$menu.Items.Add("-") | Out-Null

# Basic Section
$itemCheck   = $menu.Items.Add("Check now")
$itemRestart = $menu.Items.Add("Restart ADB Server")

$menuPaths      = New-Object System.Windows.Forms.ToolStripMenuItem("Path Settings")
$itemPathAdb    = $menuPaths.DropDownItems.Add("Change adb.exe path")
$itemPathScrcpy = $menuPaths.DropDownItems.Add("Change scrcpy.exe path")
$menu.Items.Add($menuPaths) | Out-Null
$menu.Items.Add("-") | Out-Null

$itemExit = $menu.Items.Add("Exit")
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

# --- Open MTP storage (Phone / Card / DCIM\Camera) ---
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
                    Show-Balloon "ADB Monitor" "DCIM folder not found in '$($sub.Name)'. Opening root folder." ([System.Windows.Forms.ToolTipIcon]::Info)
                    $sub.InvokeVerb()
                    return
                }
            }
        }

        if ($foundDevice) {
            Show-Balloon "ADB Monitor" "Detected $($foundDevice.Name), but '$targetType' is not visible. Unlock the screen (MTP mode)." ([System.Windows.Forms.ToolTipIcon]::Warning)
        } else {
            Show-Balloon "ADB Monitor" "No phone found in This PC (MTP). Check the USB cable." ([System.Windows.Forms.ToolTipIcon]::Warning)
        }
    } catch {
        Show-Balloon "ADB Monitor" "Error opening '$targetType': $($_.Exception.Message)" ([System.Windows.Forms.ToolTipIcon]::Error)
    }
}

# --- ADB Tools ---
function Connect-AdbWifi {
    if (-not $script:UsbSerial) {
        Show-Balloon "ADB Wi-Fi" "First connect your phone via USB cable (and ensure the tray icon is green)." ([System.Windows.Forms.ToolTipIcon]::Warning)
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
        Show-Balloon "ADB Wi-Fi" "Could not detect phone IP address. Enable Wi-Fi on your phone (same network as PC)." ([System.Windows.Forms.ToolTipIcon]::Warning)
        return
    }

    Show-Balloon "ADB Wi-Fi" "Switching to Wi-Fi mode ($ip`:5555)..." ([System.Windows.Forms.ToolTipIcon]::Info)
    Invoke-Adb "-s `"$($script:UsbSerial)`" tcpip 5555" 4000 | Out-Null
    Start-Sleep -Milliseconds 1500
    $res = Invoke-Adb "connect $ip`:5555" 5000 $true
    if ($res -match "connected to") {
        Show-Balloon "ADB Wi-Fi - Connected!" "Connected to $ip`:5555. You can now unplug the USB cable." ([System.Windows.Forms.ToolTipIcon]::Info)
        $script:LastState = "retry"
        Update-AdbStatus $false
    } else {
        Show-Balloon "ADB Wi-Fi - Error" "Failed to connect to $ip`:5555. ($res)" ([System.Windows.Forms.ToolTipIcon]::Error)
    }
}

function Take-Screenshot {
    if (-not $script:ActiveSerial) {
        Show-Balloon "Screenshot" "No phone connected via ADB." ([System.Windows.Forms.ToolTipIcon]::Warning)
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
            Show-Balloon "Screenshot saved!" "Saved to Desktop (Screenshot_$stamp.png) and copied to clipboard." ([System.Windows.Forms.ToolTipIcon]::Info)
        } else {
            Remove-Item $outFile -Force -ErrorAction SilentlyContinue
            Show-Balloon "Screenshot - Error" "Failed to capture image from phone." ([System.Windows.Forms.ToolTipIcon]::Error)
        }
    } catch {
        Show-Balloon "Screenshot - Error" $_.Exception.Message ([System.Windows.Forms.ToolTipIcon]::Error)
    }
}

function Install-Apk {
    if (-not $script:ActiveSerial) {
        Show-Balloon "Install APK" "No phone connected via ADB." ([System.Windows.Forms.ToolTipIcon]::Warning)
        return
    }
    $dlg = New-Object System.Windows.Forms.OpenFileDialog
    $dlg.Title = "Select APK file to install on the phone"
    $dlg.Filter = "APK files (*.apk)|*.apk|All files (*.*)|*.*"
    if ($dlg.ShowDialog() -ne [System.Windows.Forms.DialogResult]::OK) { return }

    $apk = $dlg.FileName
    $name = Split-Path $apk -Leaf
    Show-Balloon "Install APK" "Installing $name on the phone..." ([System.Windows.Forms.ToolTipIcon]::Info)
    [System.Windows.Forms.Application]::DoEvents()

    $res = Invoke-Adb "-s `"$($script:ActiveSerial)`" install -r `"$apk`"" 60000 $true
    if ($res -match "Success") {
        Show-Balloon "Installation complete!" "Successfully installed: $name" ([System.Windows.Forms.ToolTipIcon]::Info)
    } else {
        Show-Balloon "APK Install Error" "Failed to install $name`: $res" ([System.Windows.Forms.ToolTipIcon]::Error)
    }
}

function Start-Scrcpy {
    if (-not $script:ActiveSerial) {
        Show-Balloon "scrcpy" "No phone connected via ADB." ([System.Windows.Forms.ToolTipIcon]::Warning)
        return
    }
    if (-not (Find-Scrcpy)) { return }
    try {
        Start-Process -FilePath $script:ScrcpyPath -ArgumentList "-s `"$($script:ActiveSerial)`"" -WindowStyle Hidden
    } catch {
        Show-Balloon "scrcpy - Error" $_.Exception.Message ([System.Windows.Forms.ToolTipIcon]::Error)
    }
}

function Invoke-PhoneReboot([string]$mode, [string]$label) {
    if (-not $script:ActiveSerial) {
        Show-Balloon "Reboot Phone" "No phone connected via ADB." ([System.Windows.Forms.ToolTipIcon]::Warning)
        return
    }
    $ans = [System.Windows.Forms.MessageBox]::Show(
        "Are you sure you want to reboot the phone ($label)?",
        "Confirm Reboot",
        [System.Windows.Forms.MessageBoxButtons]::YesNo,
        [System.Windows.Forms.MessageBoxIcon]::Question
    )
    if ($ans -eq [System.Windows.Forms.DialogResult]::Yes) {
        $arg = if ($mode) { "-s `"$($script:ActiveSerial)`" reboot $mode" } else { "-s `"$($script:ActiveSerial)`" reboot" }
        Invoke-Adb $arg 4000 | Out-Null
        Show-Balloon "Reboot Phone" "Sent command: $label." ([System.Windows.Forms.ToolTipIcon]::Info)
    }
}

# --- Event logs & bug reports (logcat / dmesg / bugreport for ROM developers) ---
function Get-LogDirectory {
    $desktop = [Environment]::GetFolderPath("Desktop")
    $dir = Join-Path $desktop "ADB_Logs"
    if (-not (Test-Path $dir)) {
        New-Item -ItemType Directory -Path $dir -Force | Out-Null
    }
    return $dir
}

function Get-SafeFileName([string]$name) {
    if (-not $name) { return "Android" }
    $clean = ($name -replace '[^a-zA-Z0-9._-]', '_').Trim('_')
    if (-not $clean) { return "Android" }
    return $clean
}

function Format-FileSize([long]$bytes) {
    if ($bytes -ge 1MB) { return ("{0:N2} MB" -f ($bytes / 1MB)) }
    if ($bytes -ge 1KB) { return ("{0:N1} KB" -f ($bytes / 1KB)) }
    return "$bytes B"
}

function Invoke-AdbUtf8([string]$arguments, [int]$timeoutMs = 15000) {
    try {
        $psi = New-Object System.Diagnostics.ProcessStartInfo
        $psi.FileName = $script:AdbPath
        $psi.Arguments = $arguments
        $psi.RedirectStandardOutput = $true
        $psi.RedirectStandardError = $true
        $psi.StandardOutputEncoding = [System.Text.Encoding]::UTF8
        $psi.StandardErrorEncoding = [System.Text.Encoding]::UTF8
        $psi.UseShellExecute = $false
        $psi.CreateNoWindow = $true
        $p = [System.Diagnostics.Process]::Start($psi)
        $outTask = $p.StandardOutput.ReadToEndAsync()
        $errTask = $p.StandardError.ReadToEndAsync()
        if ($p.WaitForExit($timeoutMs)) {
            return @{
                Success  = ($p.ExitCode -eq 0)
                Output   = $outTask.Result
                Error    = $errTask.Result
                TimedOut = $false
            }
        } else {
            try { $p.Kill() } catch {}
            return @{ Success = $false; Output = ""; Error = "ADB command timed out."; TimedOut = $true }
        }
    } catch {
        return @{ Success = $false; Output = ""; Error = $_.Exception.Message; TimedOut = $false }
    }
}

function Get-DeviceLogHeader([string]$serial, [string]$logTitle) {
    $propCmd = 'echo MFR=$(getprop ro.product.manufacturer); echo MOD=$(getprop ro.product.model); echo DEV=$(getprop ro.product.device); echo REL=$(getprop ro.build.version.release); echo SDK=$(getprop ro.build.version.sdk); echo SEC=$(getprop ro.build.version.security_patch); echo BLD=$(getprop ro.build.display.id); echo FPR=$(getprop ro.build.fingerprint); echo KRN=$(uname -a)'
    $res = Invoke-AdbUtf8 "-s `"$serial`" shell `"$propCmd`"" 5000
    $raw = if ($res.Output) { $res.Output } else { "" }

    $getVal = {
        param([string]$key)
        if ($raw -match "(?m)^$key=(.*)$") { return $matches[1].Trim() }
        return "-"
    }

    $mfr = & $getVal "MFR"
    $mod = & $getVal "MOD"
    $dev = & $getVal "DEV"
    $rel = & $getVal "REL"
    $sdk = & $getVal "SDK"
    $sec = & $getVal "SEC"
    $bld = & $getVal "BLD"
    $fpr = & $getVal "FPR"
    $krn = & $getVal "KRN"
    $now = (Get-Date).ToString("yyyy-MM-dd HH:mm:ss")

    $lines = @(
        "================================================================",
        "  ADB Monitor v$($script:AppVersion) - $logTitle",
        "================================================================",
        "Timestamp       : $now",
        "Device          : $mfr $mod ($dev)",
        "ADB Serial      : $serial",
        "Android / SDK   : $rel (API $sdk)",
        "Security Patch  : $sec",
        "Build / ROM     : $bld",
        "Fingerprint     : $fpr",
        "Kernel          : $krn",
        "================================================================",
        ""
    )
    return ($lines -join "`r`n")
}

function Show-SavedLogInExplorer([string]$filePath) {
    try {
        Start-Process "explorer.exe" -ArgumentList "/select,`"$filePath`""
    } catch {}
}

function Save-LogcatSnapshot([bool]$errorsOnly = $false) {
    if (-not $script:ActiveSerial) {
        Show-Balloon "Logcat" "No phone connected via ADB." ([System.Windows.Forms.ToolTipIcon]::Warning)
        return
    }
    $serial = $script:ActiveSerial
    $label = if ($errorsOnly) { "Logcat (Errors & Crashes)" } else { "Logcat (Full Buffer Dump)" }
    Show-Balloon "Logcat" "Capturing logcat from phone..." ([System.Windows.Forms.ToolTipIcon]::Info)
    [System.Windows.Forms.Application]::DoEvents()

    try {
        $logDir = Get-LogDirectory
        $safeModel = Get-SafeFileName $script:ActiveModel
        $stamp = (Get-Date).ToString("yyyy-MM-dd_HH-mm-ss")
        $prefix = if ($errorsOnly) { "Logcat_Errors" } else { "Logcat" }
        $outFile = Join-Path $logDir "${prefix}_${safeModel}_${stamp}.txt"

        $header = Get-DeviceLogHeader $serial $label
        if ($errorsOnly) {
            $res = Invoke-AdbUtf8 "-s `"$serial`" logcat -b main -b system -b crash -d -v threadtime *:E" 20000
            if (-not $res.Success -and -not $res.Output) {
                $res = Invoke-AdbUtf8 "-s `"$serial`" logcat -d -v threadtime *:E" 20000
            }
        } else {
            $res = Invoke-AdbUtf8 "-s `"$serial`" logcat -b all -d -v threadtime" 25000
            if (-not $res.Success -and -not $res.Output) {
                $res = Invoke-AdbUtf8 "-s `"$serial`" logcat -d -v threadtime" 25000
            }
        }

        if ($res.TimedOut) {
            Show-Balloon "Logcat - Error" "Timed out waiting for logcat from phone." ([System.Windows.Forms.ToolTipIcon]::Error)
            return
        }

        $body = if ($res.Output) { $res.Output } else { "(No entries in logcat buffer)" }
        $utf8NoBom = New-Object System.Text.UTF8Encoding($false)
        [System.IO.File]::WriteAllText($outFile, ($header + $body), $utf8NoBom)

        $sizeStr = Format-FileSize ((Get-Item $outFile).Length)
        $fileName = Split-Path $outFile -Leaf
        Show-Balloon "Logcat saved!" "$fileName ($sizeStr) in Desktop\ADB_Logs." ([System.Windows.Forms.ToolTipIcon]::Info)
        Show-SavedLogInExplorer $outFile
    } catch {
        Show-Balloon "Logcat - Error" $_.Exception.Message ([System.Windows.Forms.ToolTipIcon]::Error)
    }
}

function Toggle-LiveLogcat {
    if ($script:LogcatProcess) {
        Stop-LiveLogcat $false
        return
    }
    if (-not $script:ActiveSerial) {
        Show-Balloon "Live Logcat" "No phone connected via ADB." ([System.Windows.Forms.ToolTipIcon]::Warning)
        return
    }

    $serial = $script:ActiveSerial
    [System.Windows.Forms.Application]::DoEvents()

    try {
        $logDir = Get-LogDirectory
        $safeModel = Get-SafeFileName $script:ActiveModel
        $stamp = (Get-Date).ToString("yyyy-MM-dd_HH-mm-ss")

        $finalFile = Join-Path $logDir "Logcat_Live_${safeModel}_${stamp}.txt"
        $rawFile   = Join-Path $env:TEMP "adb_monitor_logcat_${stamp}.raw"
        $errFile   = Join-Path $env:TEMP "adb_monitor_logcat_${stamp}.err"

        $header = Get-DeviceLogHeader $serial "Live Logcat (Bug Recording)"
        Invoke-Adb "-s `"$serial`" logcat -c" 4000 | Out-Null

        $argStr = "-s `"$serial`" logcat -v threadtime"
        $p = Start-Process -FilePath $script:AdbPath -ArgumentList $argStr -RedirectStandardOutput $rawFile -RedirectStandardError $errFile -WindowStyle Hidden -PassThru

        $script:LogcatProcess    = $p
        $script:LogcatRawFile    = $rawFile
        $script:LogcatErrFile    = $errFile
        $script:LogcatFinalFile  = $finalFile
        $script:LogcatHeaderText = $header

        $itemLogcatLive.Text = "Stop live logcat recording (RECORDING...)"
        Show-Balloon "Live logcat started!" "Buffer cleared. Reproduce the bug on your phone, then click 'Stop live logcat recording'." ([System.Windows.Forms.ToolTipIcon]::Info)
    } catch {
        Show-Balloon "Live Logcat - Error" $_.Exception.Message ([System.Windows.Forms.ToolTipIcon]::Error)
    }
}

function Stop-LiveLogcat([bool]$autoStopped = $false) {
    $p = $script:LogcatProcess
    $rawFile = $script:LogcatRawFile
    $errFile = $script:LogcatErrFile
    $finalFile = $script:LogcatFinalFile
    $headerText = $script:LogcatHeaderText

    $script:LogcatProcess    = $null
    $script:LogcatRawFile    = $null
    $script:LogcatErrFile    = $null
    $script:LogcatFinalFile  = $null
    $script:LogcatHeaderText = $null
    $itemLogcatLive.Text     = "Record live logcat (clear & capture bug)"

    if ($p) {
        try {
            if (-not $p.HasExited) {
                $p.Kill()
                $p.WaitForExit(3000) | Out-Null
            }
        } catch {}
    }

    try {
        if ($finalFile) {
            $utf8NoBom = New-Object System.Text.UTF8Encoding($false)
            $fsOut = [System.IO.File]::Create($finalFile)
            try {
                if ($headerText) {
                    $hdrBytes = $utf8NoBom.GetBytes($headerText)
                    $fsOut.Write($hdrBytes, 0, $hdrBytes.Length)
                }
                if ($rawFile -and (Test-Path $rawFile)) {
                    $fsIn = [System.IO.File]::OpenRead($rawFile)
                    try { $fsIn.CopyTo($fsOut) } finally { $fsIn.Close() }
                }
            } finally {
                $fsOut.Close()
            }

            $sizeStr = Format-FileSize ((Get-Item $finalFile).Length)
            $fileName = Split-Path $finalFile -Leaf
            if ($autoStopped) {
                Show-Balloon "Live logcat stopped" "Saved captured log ($fileName, $sizeStr) in Desktop\ADB_Logs." ([System.Windows.Forms.ToolTipIcon]::Info)
            } else {
                Show-Balloon "Live logcat saved!" "$fileName ($sizeStr) in Desktop\ADB_Logs." ([System.Windows.Forms.ToolTipIcon]::Info)
                Show-SavedLogInExplorer $finalFile
            }
        }
    } catch {
        Show-Balloon "Live Logcat - Save Error" $_.Exception.Message ([System.Windows.Forms.ToolTipIcon]::Error)
    } finally {
        if ($rawFile -and (Test-Path $rawFile)) { Remove-Item $rawFile -Force -ErrorAction SilentlyContinue }
        if ($errFile -and (Test-Path $errFile)) { Remove-Item $errFile -Force -ErrorAction SilentlyContinue }
    }
}

function Save-DmesgLog {
    if (-not $script:ActiveSerial) {
        Show-Balloon "Kernel Log (dmesg)" "No phone connected via ADB." ([System.Windows.Forms.ToolTipIcon]::Warning)
        return
    }
    $serial = $script:ActiveSerial
    Show-Balloon "Kernel Log (dmesg)" "Fetching kernel log from phone..." ([System.Windows.Forms.ToolTipIcon]::Info)
    [System.Windows.Forms.Application]::DoEvents()

    try {
        $res = Invoke-AdbUtf8 "-s `"$serial`" shell dmesg" 15000
        $text = if ($res.Output) { $res.Output } else { "" }
        $denied = (-not $text.Trim()) -or ($text -match 'Operation not permitted|Permission denied|klogctl') -or ($res.Error -match 'Operation not permitted|Permission denied')

        if ($denied) {
            $resSu = Invoke-AdbUtf8 "-s `"$serial`" shell `"su -c dmesg`"" 15000
            $textSu = if ($resSu.Output) { $resSu.Output } else { "" }
            if ($textSu.Trim() -and $textSu -notmatch 'Operation not permitted|Permission denied|not found|inaccessible') {
                $text = $textSu
                $denied = $false
            }
        }

        if ($denied) {
            Show-Balloon "Kernel Log (dmesg) - Access Denied" "Reading dmesg requires root. Use 'Generate full bug report (bugreport.zip)' instead — it includes kernel logs without root." ([System.Windows.Forms.ToolTipIcon]::Warning)
            return
        }

        $logDir = Get-LogDirectory
        $safeModel = Get-SafeFileName $script:ActiveModel
        $stamp = (Get-Date).ToString("yyyy-MM-dd_HH-mm-ss")
        $outFile = Join-Path $logDir "Dmesg_${safeModel}_${stamp}.txt"

        $header = Get-DeviceLogHeader $serial "Kernel Log (dmesg)"
        $utf8NoBom = New-Object System.Text.UTF8Encoding($false)
        [System.IO.File]::WriteAllText($outFile, ($header + $text), $utf8NoBom)

        $sizeStr = Format-FileSize ((Get-Item $outFile).Length)
        $fileName = Split-Path $outFile -Leaf
        Show-Balloon "Kernel log (dmesg) saved!" "$fileName ($sizeStr) in Desktop\ADB_Logs." ([System.Windows.Forms.ToolTipIcon]::Info)
        Show-SavedLogInExplorer $outFile
    } catch {
        Show-Balloon "Kernel Log (dmesg) - Error" $_.Exception.Message ([System.Windows.Forms.ToolTipIcon]::Error)
    }
}

function Start-Bugreport {
    if ($script:BugreportProcess) {
        Show-Balloon "Bugreport.zip" "A full bug report is already being generated. Please wait for the completion notice." ([System.Windows.Forms.ToolTipIcon]::Info)
        return
    }
    if (-not $script:ActiveSerial) {
        Show-Balloon "Bugreport.zip" "No phone connected via ADB." ([System.Windows.Forms.ToolTipIcon]::Warning)
        return
    }

    $serial = $script:ActiveSerial
    try {
        $logDir = Get-LogDirectory
        $safeModel = Get-SafeFileName $script:ActiveModel
        $stamp = (Get-Date).ToString("yyyy-MM-dd_HH-mm-ss")
        $outZip = Join-Path $logDir "Bugreport_${safeModel}_${stamp}.zip"
        $brOut  = Join-Path $env:TEMP "adb_monitor_bugreport_${stamp}.out"
        $brErr  = Join-Path $env:TEMP "adb_monitor_bugreport_${stamp}.err"

        $argStr = "-s `"$serial`" bugreport `"$outZip`""
        $p = Start-Process -FilePath $script:AdbPath -ArgumentList $argStr -RedirectStandardOutput $brOut -RedirectStandardError $brErr -WindowStyle Hidden -PassThru

        $script:BugreportProcess   = $p
        $script:BugreportTargetZip = $outZip
        $script:BugreportOutFile   = $brOut
        $script:BugreportErrFile   = $brErr

        $itemBugreport.Text    = "Generating bugreport.zip (in progress...)"
        $itemBugreport.Enabled = $false
        Show-Balloon "Generating bugreport.zip..." "Collecting full bug report (logcat, dmesg, dumpsys). This may take 1–3 minutes — you will be notified when done." ([System.Windows.Forms.ToolTipIcon]::Info)
    } catch {
        Show-Balloon "Bugreport.zip - Error" $_.Exception.Message ([System.Windows.Forms.ToolTipIcon]::Error)
    }
}

function Check-BackgroundLogs {
    if ($script:LogcatProcess -and $script:LogcatProcess.HasExited) {
        Stop-LiveLogcat $true
    }

    if ($script:BugreportProcess -and $script:BugreportProcess.HasExited) {
        $zipPath = $script:BugreportTargetZip
        $brOut   = $script:BugreportOutFile
        $brErr   = $script:BugreportErrFile

        $script:BugreportProcess   = $null
        $script:BugreportTargetZip = $null
        $script:BugreportOutFile   = $null
        $script:BugreportErrFile   = $null
        $itemBugreport.Text        = "Generate full bug report (bugreport.zip)"
        $itemBugreport.Enabled     = $true

        $errMsg = ""
        if ($brErr -and (Test-Path $brErr)) {
            $errMsg = (Get-Content $brErr -Raw -ErrorAction SilentlyContinue)
            if ($errMsg) { $errMsg = $errMsg.Trim() }
        }
        if ($brOut -and (Test-Path $brOut)) { Remove-Item $brOut -Force -ErrorAction SilentlyContinue }
        if ($brErr -and (Test-Path $brErr)) { Remove-Item $brErr -Force -ErrorAction SilentlyContinue }

        if ($zipPath -and (Test-Path $zipPath) -and ((Get-Item $zipPath).Length -gt 1024)) {
            $sizeStr = Format-FileSize ((Get-Item $zipPath).Length)
            $fileName = Split-Path $zipPath -Leaf
            Show-Balloon "Bugreport.zip ready!" "$fileName ($sizeStr) saved in Desktop\ADB_Logs." ([System.Windows.Forms.ToolTipIcon]::Info)
            Show-SavedLogInExplorer $zipPath
        } else {
            if (-not $errMsg) { $errMsg = "Failed to create bugreport.zip (check phone connection)." }
            Show-Balloon "Bugreport.zip Error" $errMsg ([System.Windows.Forms.ToolTipIcon]::Error)
        }
    }
}

function Open-LogsFolder {
    try {
        $dir = Get-LogDirectory
        Start-Process "explorer.exe" -ArgumentList "`"$dir`""
    } catch {
        Show-Balloon "Logs Folder - Error" $_.Exception.Message ([System.Windows.Forms.ToolTipIcon]::Error)
    }
}

function Restart-AdbServer([bool]$showInfo = $true) {
    $notify.Icon = $iconYellow
    Set-TrayText "ADB Monitor: Restarting server..."
    $itemStatus.Text = "Status: Restarting ADB..."
    Invoke-Adb "kill-server" 3000 | Out-Null
    Start-Sleep -Milliseconds 1000
    Invoke-Adb "start-server" 5000 | Out-Null
    if ($showInfo) {
        Show-Balloon "ADB Monitor" "ADB server has been restarted." ([System.Windows.Forms.ToolTipIcon]::Info)
    }
}

# --- Main diagnostic loop (every 3 seconds) ---
function Update-AdbStatus([bool]$forceBalloon = $false) {
    Check-BackgroundLogs
    $output = Invoke-Adb "devices -l" 4000

    if ($output -eq "TIMEOUT") {
        $notify.Icon = $iconYellow
        Set-TrayText "ADB Monitor: Hung - restarting..."
        if (((Get-Date) - $script:LastAutoRestart).TotalSeconds -gt 30) {
            $script:LastAutoRestart = Get-Date
            Show-Balloon "ADB Monitor" "ADB server hung. Restarting automatically..." ([System.Windows.Forms.ToolTipIcon]::Warning)
            Restart-AdbServer $false
        }
        return
    }

    $state = "none"
    $model = "Android Smartphone"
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

    if ($state -eq "device") {
        $batInterval = if ($script:BatteryIsCharging) { 15 } else { 30 }
        $needBat = ($script:LastState -ne "device") -or $forceBalloon -or (((Get-Date) - $script:LastBatteryCheck).TotalSeconds -ge $batInterval)
        if ($needBat) {
            $batInfo = Get-BatteryTelemetry $script:ActiveSerial
            $script:LastBatteryCheck = Get-Date
            $connType = if ($usbSerial -and $wifiSerial) { "USB+WiFi" } elseif ($wifiSerial) { "Wi-Fi" } else { "USB" }
            if ($batInfo) {
                $script:BatteryText       = $batInfo.ShortText
                $script:BatteryDetailText = $batInfo.DetailText
                $script:BatteryIsCharging = $batInfo.IsCharging
                $itemBatSummary.Text      = "Battery: $($batInfo.DetailText)"
                Set-TrayText "ADB [$connType]: $model | $($batInfo.ShortText)"
                $itemStatus.Text          = "Status: $model [$connType] | $($batInfo.DetailText)"
                Test-BatteryChargeLimit $batInfo $script:ActiveSerial
            } else {
                Set-TrayText "ADB [$connType]: $model"
                $itemStatus.Text = "Status: $model [$connType]"
            }
        }
    } else {
        $script:BatteryText         = ""
        $script:BatteryDetailText   = "Battery: no data"
        $script:BatteryIsCharging   = $false
        $script:ChargeLimitNotified = $false
        $script:ChargeCutoffActive  = $false
        $itemBatSummary.Text        = "Battery: no data"
        Update-BridgeMenuStatus $null
    }

    if ($state -eq $script:LastState -and -not $forceBalloon) { return }
    $prevState = $script:LastState
    $script:LastState = $state

    switch ($state) {
        "device" {
            $notify.Icon = $iconGreen
            $connType = if ($usbSerial -and $wifiSerial) { "USB + Wi-Fi" } elseif ($wifiSerial) { "Wi-Fi" } else { "USB" }
            $batStr = if ($script:BatteryDetailText -and $script:BatteryDetailText -ne "Battery: no data") { " ($($script:BatteryDetailText))" } else { "" }
            Show-Balloon "ADB Connected ($connType)" "Detected: $model$batStr" ([System.Windows.Forms.ToolTipIcon]::Info)
            if ($prevState -ne "device") {
                if ($script:AutoReconnectBridge) {
                    Invoke-CheckAndReconnectBridge $true
                } else {
                    $stBridge = Get-PrivilegeBridgeStatus $script:ActiveSerial
                    Update-BridgeMenuStatus $stBridge
                }
            }
        }
        "unauthorized" {
            $notify.Icon = $iconYellow
            Set-TrayText "ADB Monitor: Unauthorized!"
            $itemStatus.Text = "Status: Unauthorized"
            Show-Balloon "ADB - Authorization Required" "Unlock your phone and tap Allow USB Debugging." ([System.Windows.Forms.ToolTipIcon]::Warning)
        }
        "offline" {
            $notify.Icon = $iconYellow
            Set-TrayText "ADB Monitor: Offline (restarting...)"
            $itemStatus.Text = "Status: Offline"
            if (((Get-Date) - $script:LastAutoRestart).TotalSeconds -gt 30) {
                $script:LastAutoRestart = Get-Date
                Show-Balloon "ADB - Device Offline" "Automatically restarting ADB server..." ([System.Windows.Forms.ToolTipIcon]::Warning)
                Restart-AdbServer $false
                $script:LastState = "retry"
            }
        }
        "usb_no_adb" {
            $notify.Icon = $iconRed
            $phoneLabel = if ($script:UsbPhoneName) { $script:UsbPhoneName } else { "Android Smartphone" }
            Set-TrayText "ADB Monitor: $phoneLabel (USB, no ADB!)"
            $itemStatus.Text = "Status: $phoneLabel - USB detected, no ADB!"
            Show-Balloon "Phone detected ($phoneLabel) on USB, but ADB cannot see it!" "Check USB Debugging, File Transfer (MTP) mode, or click Restart ADB Server." ([System.Windows.Forms.ToolTipIcon]::Warning)
        }
        default {
            $notify.Icon = $iconGray
            Set-TrayText "ADB Monitor: No phone connected"
            $itemStatus.Text = "Status: No phone"
            if ($prevState -eq "device" -or $forceBalloon) {
                Show-Balloon "ADB Disconnected" "No connected smartphone detected." ([System.Windows.Forms.ToolTipIcon]::None)
            }
        }
    }
}

# --- Menu event handlers ---
$itemOpenPhone.Add_Click({ Open-PhoneStorage "Phone" $false })
$itemOpenCard.Add_Click({ Open-PhoneStorage "Card" $false })
$itemPhotoCard.Add_Click({ Open-PhoneStorage "Card" $true })
$itemPhotoPhone.Add_Click({ Open-PhoneStorage "Phone" $true })

$itemWifiConn.Add_Click({ Connect-AdbWifi })
$itemWifiDiscon.Add_Click({
    Invoke-Adb "disconnect" 4000 | Out-Null
    Show-Balloon "ADB Wi-Fi" "Disconnected all wireless connections." ([System.Windows.Forms.ToolTipIcon]::Info)
    $script:LastState = "retry"
    Update-AdbStatus $false
})

$itemCmd.Add_Click({
    $adbDir = Split-Path $script:AdbPath -Parent
    Start-Process "cmd.exe" -WorkingDirectory $adbDir -ArgumentList "/k title ADB Console & adb devices"
})
$itemScreenshot.Add_Click({ Take-Screenshot })
$itemApk.Add_Click({ Install-Apk })
$itemScrcpy.Add_Click({ Start-Scrcpy })

$itemLogcatNow.Add_Click({ Save-LogcatSnapshot $false })
$itemLogcatErr.Add_Click({ Save-LogcatSnapshot $true })
$itemLogcatLive.Add_Click({ Toggle-LiveLogcat })
$itemDmesg.Add_Click({ Save-DmesgLog })
$itemBugreport.Add_Click({ Start-Bugreport })
$itemOpenLogs.Add_Click({ Open-LogsFolder })

$itemRebNormal.Add_Click({ Invoke-PhoneReboot "" "Normal Reboot" })
$itemRebRecov.Add_Click({ Invoke-PhoneReboot "recovery" "Recovery Mode" })
$itemRebBoot.Add_Click({ Invoke-PhoneReboot "bootloader" "Bootloader / Fastboot Mode" })
$itemRebDown.Add_Click({ Invoke-PhoneReboot "download" "Download Mode (Odin)" })

# Battery & charge limit events
$itemBatRefresh.Add_Click({
    if (-not $script:ActiveSerial) {
        Show-Balloon "Battery" "No phone connected via ADB." ([System.Windows.Forms.ToolTipIcon]::Warning)
        return
    }
    $script:LastBatteryCheck = [DateTime]::MinValue
    Update-AdbStatus $false
    Show-Balloon "Battery & Charging" $script:BatteryDetailText ([System.Windows.Forms.ToolTipIcon]::Info)
})

foreach ($limKey in @($script:LimitMenuItems.Keys)) {
    $mi = $script:LimitMenuItems[$limKey]
    $mi.Add_Click({
        param($sender, $e)
        $chosen = [int]$sender.Tag
        $script:ChargeLimit = $chosen
        $script:ChargeLimitNotified = $false
        foreach ($k in $script:LimitMenuItems.Keys) {
            $script:LimitMenuItems[$k].Checked = ($k -eq $chosen)
        }
        Save-MonitorConfig
        $msg = if ($chosen -eq 0) { "Charge limit has been disabled." } else { "Charge limit set to $chosen%." }
        Show-Balloon "Charge Limit" $msg ([System.Windows.Forms.ToolTipIcon]::Info)
    })
}

$itemBatPopupToggle.Add_Click({
    $script:ChargeLimitPopup = $itemBatPopupToggle.Checked
    Save-MonitorConfig
    $msg = if ($script:ChargeLimitPopup) { "A prominent popup alert with sound will appear when the limit is reached." } else { "Popup alert disabled — only a tray notification will appear." }
    Show-Balloon "Charge Alert" $msg ([System.Windows.Forms.ToolTipIcon]::Info)
})

$itemBatHook.Add_Click({
    $hint = "Optional: enter a Windows (CMD) command to run when the charge limit is reached`r`n(e.g., turn off a Wi-Fi smart plug via curl or disable a PPPS USB hub port via uhubctl). Leave empty to disable."
    $val = Show-CommandInputDialog "PC Command at Charge Limit" $hint $script:ChargeCutoffHook
    if ($null -ne $val) {
        $script:ChargeCutoffHook = $val
        Save-MonitorConfig
        $msg = if ($val) { "Saved PC command to run at charge limit." } else { "Cleared custom PC command at charge limit." }
        Show-Balloon "Charge Limit" $msg ([System.Windows.Forms.ToolTipIcon]::Info)
    }
})

$itemBatCutoffToggle.Add_Click({
    $script:AutoChargeCutoff = $itemBatCutoffToggle.Checked
    $script:ChargeLimitNotified = $false
    Save-MonitorConfig
    if ($script:AutoChargeCutoff) {
        Show-Balloon "Charge Cutoff (root only)" "Enabled on-device hardware cutoff attempt (root only; without root the alert will still trigger)." ([System.Windows.Forms.ToolTipIcon]::Info)
    } else {
        Show-Balloon "Charge Cutoff" "Disabled on-device cutoff — only the alert will trigger at limit." ([System.Windows.Forms.ToolTipIcon]::Info)
    }
})

$itemBatResume.Add_Click({
    if (-not $script:ActiveSerial) {
        Show-Balloon "Battery" "No phone connected via ADB." ([System.Windows.Forms.ToolTipIcon]::Warning)
        return
    }
    $res = Set-PhoneChargingState $script:ActiveSerial $true
    $script:ChargeCutoffActive = $false
    if ($res.Success) {
        Show-Balloon "Charging resumed!" "Restored normal battery charging on the phone." ([System.Windows.Forms.ToolTipIcon]::Info)
    } else {
        Show-Balloon "Battery" "No active hardware cutoff detected or device is not rooted." ([System.Windows.Forms.ToolTipIcon]::Warning)
    }
})

# Shizuku / Porter / SD Maid SE events
$itemBridgeCheck.Add_Click({ Invoke-CheckAndReconnectBridge $false })
$itemStartShizuku.Add_Click({ Start-ShizukuServer $script:ActiveSerial $false | Out-Null })
$itemStartPorter.Add_Click({ Start-PorterServer $script:ActiveSerial $false | Out-Null })
$itemRunSdMaid.Add_Click({ Start-SdMaidSeWithBridge })
$itemEditShizukuCmd.Add_Click({ Edit-BridgeCommand "Shizuku" | Out-Null })
$itemEditPorterCmd.Add_Click({ Edit-BridgeCommand "Porter" | Out-Null })
$itemBridgeAuto.Add_Click({
    $script:AutoReconnectBridge = $itemBridgeAuto.Checked
    Save-MonitorConfig
    $msg = if ($script:AutoReconnectBridge) { "Enabled auto-starting Shizuku/Porter when phone connects." } else { "Disabled auto-starting Shizuku/Porter." }
    Show-Balloon "Shizuku / Porter" $msg ([System.Windows.Forms.ToolTipIcon]::Info)
})

$itemCheck.Add_Click({ Update-AdbStatus $true })
$notify.Add_DoubleClick({ Update-AdbStatus $true })

$itemRestart.Add_Click({
    Restart-AdbServer $true
    $script:LastState = "retry"
    Update-AdbStatus $false
})

$itemPathAdb.Add_Click({
    $p = Select-ExeManual "Select adb.exe" "ADB (adb.exe)|adb.exe|All files (*.*)|*.*" $script:AdbConfigFile
    if ($p) { $script:AdbPath = $p; $script:LastState = "retry"; Update-AdbStatus $true }
})

$itemPathScrcpy.Add_Click({
    $p = Select-ExeManual "Select scrcpy.exe" "scrcpy (scrcpy.exe)|scrcpy.exe|All files (*.*)|*.*" $script:ScrcpyConfigFile
    if ($p) { $script:ScrcpyPath = $p; Show-Balloon "ADB Monitor" "Saved scrcpy.exe path." ([System.Windows.Forms.ToolTipIcon]::Info) }
})

$itemExit.Add_Click({
    $timer.Stop()
    if ($script:LogcatProcess) { Stop-LiveLogcat $true }
    if ($script:BugreportProcess) {
        try { if (-not $script:BugreportProcess.HasExited) { $script:BugreportProcess.Kill() } } catch {}
        if ($script:BugreportOutFile -and (Test-Path $script:BugreportOutFile)) { Remove-Item $script:BugreportOutFile -Force -ErrorAction SilentlyContinue }
        if ($script:BugreportErrFile -and (Test-Path $script:BugreportErrFile)) { Remove-Item $script:BugreportErrFile -Force -ErrorAction SilentlyContinue }
    }
    $notify.Visible = $false
    $notify.Dispose()
    [System.Windows.Forms.Application]::Exit()
})

# 3-second polling timer
$timer = New-Object System.Windows.Forms.Timer
$timer.Interval = 3000
$timer.Add_Tick({ Update-AdbStatus $false })
$timer.Start()

Update-AdbStatus $false
[System.Windows.Forms.Application]::Run()
$mutex.ReleaseMutex()

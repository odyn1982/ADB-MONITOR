# --- Detect Android phones on USB (excluding flash drives and disks) ---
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

    if ($compat -match 'USB\\Class_FF&SubClass_42&Prot_0[13]' -or
        $hw -match 'USB\\Class_FF&SubClass_42&Prot_0[13]' -or
        $cls -match '^(AndroidUsbDeviceClass|ADBInterface|AndroidPhone|SAMSUNG_Android)$' -or
        $meta -match 'Android ADB|ADB Interface|Android Bootloader|Fastboot|Android Composite') {
        return $(if ($brand) { $brand } else { (T "DefaultPhone") })
    }

    if (($cls -eq 'WPD' -or $compat -match 'USB\\MS_COMP_MTP' -or $hw -match 'MS_COMP_MTP') -and $id -match 'USB(\\|#)VID_') {
        if ($brand) { return $brand }
        if ($meta -match 'Android|Phone|Telefon|Smartfon|Galaxy|Pixel|Xiaomi|Redmi|POCO|Xperia|OnePlus|Huawei|Honor|Moto|LG|LGE|Nokia|Nothing|Realme|OPPO|vivo') {
            return (T "DefaultPhone")
        }
    }

    if ($svc -match '^(ssudbus|dg_ssudbus|ssudmdm|ssudqcfilter|lgandnetbus|lgandnetmodem|lgandnetdiag|lgusbmodem|androidusb)$' -or
        ($brand -and $meta -match 'SAMSUNG Mobile|Samsung Android|LGE Android|LGE Mobile|LG Mobile|Android USB|MTP USB')) {
        return $(if ($brand) { $brand } else { (T "DefaultPhone") })
    }

    if ($vid -eq '04E8' -and $pidHex -match '^(685D|685E|6860|6861|6862|6863|6864|6865|6866|6877|68C3)$') {
        return "Samsung"
    }
    if ($vid -eq '1004' -and $pidHex -match '^(61F9|61FA|61FC|61FE|627F|628A|62CE|631C|631D|631E|631F|633A|633B|633C|633E|633F|6344|6348)$') {
        return "LG"
    }

    return $null
}

# The Windows device list is slow (up to a second), so it is read in the background.
$script:UsbQueryScript = @'
$filter = "Status = 'OK' AND (PNPDeviceID LIKE 'USB\\VID_%' OR PNPDeviceID LIKE 'SWD\\WPDBUSENUM\\%')"
Get-CimInstance -ClassName Win32_PnPEntity -Filter $filter -ErrorAction Stop | Select-Object PNPDeviceID, PNPClass, Service, Name, Description, CompatibleID, HardwareID
'@

function Request-UsbPhoneCheck {
    [void](Start-ScriptAsync 'usb' $script:UsbQueryScript 15000 { param($reply, $ctx) Complete-UsbPhoneCheck $reply })
}

function Complete-UsbPhoneCheck($reply) {
    $name = $null
    foreach ($dev in @($reply.Items)) {
        $name = Test-IsAndroidPhoneEntity $dev
        if ($name) { break }
    }
    if ($script:LastState -notin 'none', 'usb_no_adb') { $name = $null }
    if ($name -cne $script:UsbPhoneName) {
        $script:UsbPhoneName = $name
        Request-StatusRefresh $false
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

$script:BatteryShellCmd = 'dumpsys battery; echo ===SYSFS===; for f in current_now current_avg voltage_now charge_counter charge_full charge_full_design; do if [ -r /sys/class/power_supply/battery/$f ]; then echo SYS_$f=$(cat /sys/class/power_supply/battery/$f 2>/dev/null); fi; done; echo ===TIME===; dumpsys batterystats 2>/dev/null | grep -i Charge.time.remaining | head -n 1'

function Request-BatteryRead {
    # Runs in the background: the tray menu and every window stay usable while the phone answers.
    if (-not $script:ActiveSerial) { return }
    $ctx = @{ Serial = $script:ActiveSerial; Generation = $script:Generation }
    $cmd = "-s `"$($ctx.Serial)`" shell `"$($script:BatteryShellCmd)`""
    if (Start-AdbAsync 'battery' $cmd 8000 { param($reply, $ctx) Complete-BatteryRead $reply $ctx } $ctx) { $script:LastBatteryCheck = Get-Date }
}

function Set-BatteryDisplay($info) {
    $script:LastBatInfo = $info
    $script:BatteryText = if ($info) { $info.ShortText } else { '' }
    $script:BatteryDetailText = if ($info) { $info.DetailText } else { T 'BatNoData' }
    $script:BatteryIsCharging = [bool]$info.IsCharging
}

function Complete-BatteryRead($reply, $ctx) {
    if (-not (Test-CallTarget $ctx)) { $script:LastBatteryCheck = [DateTime]::MinValue; return }
    $info = if ($reply.Success) { ConvertFrom-BatteryText $reply.Output $ctx.Serial } else { $null }
    Set-BatteryDisplay $info
    Show-DeviceStatusText
    Show-ConnectedNotice
    if ($info) { Test-BatteryChargeLimit $info $ctx.Serial }
}

function Get-MilliValue([string]$text, [string]$pattern) {
    # Phones report amperes-hours in mAh or in uAh; both become Ah.
    if ($text -notmatch $pattern) { return $null }
    $v = [double]$matches[1]
    if ($v -gt 20000) { return ($v / 1000000.0) }
    return ($v / 1000.0)
}

function Get-BatteryVolts([string]$out) {
    foreach ($pattern in '(?m)^SYS_voltage_now=(-?\d+)', '(?m)^\s*voltage:\s*(\d+)') {
        if ($out -match $pattern) {
            $rawV = [double]$matches[1]
            if ($rawV -gt 100000) { return ($rawV / 1000000.0) }
            if ($rawV -gt 100) { return ($rawV / 1000.0) }
        }
    }
    return $null
}

function Get-BatteryAmps([string]$out) {
    foreach ($pattern in '(?m)^SYS_current_now=(-?\d+)', '(?m)^SYS_current_avg=(-?\d+)', '(?m)^\s*current now:\s*(-?\d+)') {
        if ($out -match $pattern) {
            $abs = [Math]::Abs([double]$matches[1])
            if ($abs -eq 0) { return $null }
            if ($abs -gt 10000) { return ($abs / 1000000.0) }
            return ($abs / 1000.0)
        }
    }
    return $null
}

function Get-BatteryTimeToFull([string]$out, [int]$level, $amps) {
    $time = Parse-BatteryStatsRemaining $out
    if ($time -or $null -eq $amps -or $amps -le 0.05) { return $time }
    $curAh = Get-MilliValue $out '(?m)^SYS_charge_counter=(\d+)'
    if ($null -eq $curAh) { $curAh = Get-MilliValue $out '(?m)^\s*Charge counter:\s*(\d+)' }
    if ($null -eq $curAh) { return '' }
    $fullAh = Get-MilliValue $out '(?m)^SYS_charge_full=(\d+)'
    if ($null -eq $fullAh) { $fullAh = Get-MilliValue $out '(?m)^SYS_charge_full_design=(\d+)' }
    if ($null -eq $fullAh -and $level -gt 5) { $fullAh = $curAh / ($level / 100.0) }
    if ($null -eq $fullAh -or $fullAh -le $curAh) { return '' }
    $minutes = ((($fullAh - $curAh) / $amps) * 60.0) * 1.15
    if ($minutes -gt 0 -and $minutes -lt 1440) { return ("~" + (Format-DurationMinutes $minutes)) }
    return ''
}

function ConvertFrom-BatteryText([string]$out, [string]$serial) {
    if ($out -notmatch '(?m)^\s*level:\s*(\d+)') { return $null }
    $level = [int]$matches[1]
    $code = if ($out -match '(?m)^\s*status:\s*(\d+)') { $matches[1] } else { "" }
    $info = @{ Level = $level; IsCharging = ($code -eq "2"); IsFull = ($code -eq "5"); TempC = $null; Watts = $null; TimeRem = "" }
    if ($out -match '(?m)^\s*temperature:\s*(-?\d+)') { $info.TempC = [Math]::Round(([double]$matches[1] / 10.0), 1) }
    $info.Volts = Get-BatteryVolts $out
    $info.Amps = Get-BatteryAmps $out
    if ($null -ne $info.Volts -and $null -ne $info.Amps -and $info.Volts -gt 2.0 -and $info.Volts -lt 12.0) { $info.Watts = $info.Volts * $info.Amps }
    if ($info.IsCharging -and $level -lt 100) { $info.TimeRem = Get-BatteryTimeToFull $out $level $info.Amps }
    Add-BatteryTexts $info $serial
    return $info
}

function Add-BatteryTexts($info, [string]$serial) {
    $short = @("$($info.Level)%")
    $detail = @("$($info.Level)%")
    $hasPower = ($null -ne $info.Watts -and $null -ne $info.Amps)
    $w = if ($hasPower) { "{0:F1}W" -f $info.Watts } else { "" }
    $a = if ($hasPower) { "{0:F2}A" -f $info.Amps } else { "" }
    if ($info.IsCharging) {
        if ($hasPower) { $short += $w; $detail += (T "BatChargingFmt" @($w, $a)) }
        else { $short += (T "BatChargingShort"); $detail += (T "BatCharging") }
        if ($info.TimeRem) { $short += "($($info.TimeRem))"; $detail += (T "BatToFullFmt" @($info.TimeRem)) }
    } elseif ($info.IsFull) {
        $short += (T "BatFullShort")
        $detail += (T "BatFull")
    } elseif ($hasPower) { $detail += (T "BatDischargingFmt" @($w, $a)) }
    if ($null -ne $info.Volts) { $detail += ("{0:F2}V" -f $info.Volts) }
    if ($null -ne $info.TempC) { $detail += ("{0:F1}°C" -f $info.TempC) }
    if ($script:ChargeCutoffActive -and $script:ChargeCutoffSerial -eq $serial) { $detail += (T "BatCutoffActive") }
    $info.ShortText = $short -join " "
    $info.DetailText = $detail -join " | "
}

function Get-ChargingCommand([string]$serial, [bool]$enable) {
    if ($enable) {
        $inner = 'DONE=0; for p in /sys/class/power_supply/battery/batt_slate_mode /sys/class/power_supply/battery/input_suspend; do if [ -w $p ]; then echo 0 > $p 2>/dev/null && DONE=1; fi; done; for p in /sys/class/power_supply/battery/charging_enabled /sys/class/power_supply/battery/battery_charging_enabled /sys/class/power_supply/usb/charging_enabled; do if [ -w $p ]; then echo 1 > $p 2>/dev/null && DONE=1; fi; done; if [ $DONE -eq 1 ]; then echo OK; else echo NO_NODE; fi'
    } else {
        $inner = 'for p in /sys/class/power_supply/battery/batt_slate_mode /sys/class/power_supply/battery/input_suspend; do if [ -w $p ]; then echo 1 > $p 2>/dev/null && echo OK:$p && exit 0; fi; done; for p in /sys/class/power_supply/battery/charging_enabled /sys/class/power_supply/battery/battery_charging_enabled /sys/class/power_supply/usb/charging_enabled; do if [ -w $p ]; then echo 0 > $p 2>/dev/null && echo OK:$p && exit 0; fi; done; echo NO_NODE'
    }
    $direct = ($script:DeviceCaps -and $script:DeviceCaps.Serial -eq $serial -and $script:DeviceCaps.RootMethod -eq "adb root")
    $sh = if ($direct) { $inner } else { "su -c '$inner'" }
    return "-s `"$serial`" shell `"$sh`""
}

function Read-ChargingReply($reply) {
    if ($reply.TimedOut) { return @{ Success = $false; Reason = "TIMEOUT" } }
    $text = "$($reply.Output)`n$($reply.Error)"
    if ($text -cmatch '(?m)^OK(:(\S+))?\s*$') { return @{ Success = $true; Node = $matches[2] } }
    # Untouched = the phone said that nothing was written, so there is nothing to restore later.
    if ($text -match 'not found|Permission denied|inaccessible|denied') { return @{ Success = $false; Reason = "NO_ROOT"; Untouched = $true } }
    if ($text -match '(?m)^NO_NODE\s*$') { return @{ Success = $false; Reason = "UNSUPPORTED"; Untouched = $true } }
    return @{ Success = $false; Reason = "UNKNOWN" }
}

function Set-PhoneChargingState([string]$serial, [bool]$enable) {
    if (-not $serial) { return @{ Success = $false; Reason = "NO_DEVICE" } }
    return (Read-ChargingReply (Invoke-AdbUtf8 (Get-ChargingCommand $serial $enable) 5000))
}

function Invoke-ChargeLimitHook {
    if (-not $script:ChargeCutoffHook) { return $false }
    try {
        # /s /c "..." keeps the user's own quotes intact (e.g. "C:\Program Files\x.exe" "arg with space")
        Start-Process "cmd.exe" -ArgumentList "/s /c `"$($script:ChargeCutoffHook)`"" -WindowStyle Hidden
        return $true
    } catch {
        Write-AppLog 'Command at the limit' $_
        return $false
    }
}

function Save-ChargeRecovery {
    try {
        Write-AtomicText $script:RecoveryFile (ConvertTo-Json -InputObject @($script:Recovery.Values) -Compress)
        return $true
    } catch { Write-AppLog 'Charging state' $_; return $false }
}

function Read-ChargeRecovery {
    $script:Recovery = @{}
    if (-not [IO.File]::Exists($script:RecoveryFile)) { return }
    try {
        $raw = [IO.File]::ReadAllText($script:RecoveryFile).Trim()
        if (-not $raw.StartsWith('[') -or -not $raw.EndsWith(']')) { throw 'Expected an array' }
        # Windows PowerShell 5.1 returns a JSON array as one pipeline object.
        $entries = ConvertFrom-Json -InputObject $raw -ErrorAction Stop
        foreach ($entry in $entries) {
            if (-not $entry.Serial -or $entry.Kind -notin 'root','plug' -or $script:Recovery.ContainsKey($entry.Serial)) {
                throw 'Invalid charging recovery entry'
            }
            $script:Recovery[$entry.Serial] = $entry
        }
    } catch {
        $script:Recovery = @{}
        $script:RecoveryBlocked = $true
        Write-AppLog 'Unreadable charging state' $_
        Show-Balloon 'ADB Monitor' (T 'RecoveryDamaged') ([Windows.Forms.ToolTipIcon]::Warning)
    }
}

function Set-ChargeRecovery([string]$serial,[string]$kind) {
    if ($script:RecoveryBlocked -or $script:Recovery.ContainsKey($serial)) { return $false }
    if ($kind -eq 'plug' -and @($script:Recovery.Values | Where-Object { $_.Kind -eq 'plug' }).Count) { return $false }
    $script:Recovery[$serial] = @{Serial=$serial; Kind=$kind; Model=[string]$script:ActiveModel; HostName=$script:PlugHost; Entity=$script:PlugEntity; Type=$script:PlugType}
    if (Save-ChargeRecovery) { return $true }
    $script:Recovery.Remove($serial)
    return $false
}

function Remove-ChargeRecovery([string]$serial) {
    $entry = $script:Recovery[$serial]
    $script:Recovery.Remove($serial)
    if (Save-ChargeRecovery) { return $true }
    $script:Recovery[$serial] = $entry
    return $false
}

# --- Notes about a phone that is not connected, and the way out when charging cannot be given back ---
function Get-PhoneKey([string]$serial) {
    # What stays the same when a phone reconnects: Wi-Fi debugging changes the port, a cable shows the bare serial number.
    if ($serial -match '^adb-(.+)-[A-Za-z0-9]+(?: \(\d+\))?\._adb-tls-connect\._tcp\.?$') { return $matches[1] }
    return ($serial -replace ':\d+$', '')
}

function Update-RecoverySerial([string]$serial, [string]$model) {
    # The same phone under a new address takes its note along.
    if (-not $serial -or $script:Recovery.ContainsKey($serial)) { return }
    foreach ($old in @($script:Recovery.Keys)) {
        $entry = $script:Recovery[$old]
        if ((Get-PhoneKey $old) -cne (Get-PhoneKey $serial) -or ($entry.Model -and $entry.Model -ne $model)) { continue }
        $script:Recovery.Remove($old)
        $entry.Serial = $serial
        $script:Recovery[$serial] = $entry
        if (-not (Save-ChargeRecovery)) { Write-AppLog "Charging note of $old was not renamed" }
        return
    }
}

function Get-RecoveryName($entry) {
    if ($entry.Model) { return [string]$entry.Model }
    return [string]$entry.Serial
}

function Get-RecoveryNotice($entry) {
    return (T $(if ($entry.Kind -eq 'plug') { 'RestorePlugOther' } else { 'RestoreRootOther' }) @((Get-RecoveryName $entry)))
}

function Request-RecoveryNotice {
    # Waits a moment: the phone may only have been reconnected.
    if (-not $script:Recovery.Count) { return }
    [void](Start-DelayedCall 'recovery-notice' 15000 {
        foreach ($entry in @($script:Recovery.Values)) {
            if ($entry.Serial -cne $script:ActiveSerial) { Show-Balloon 'ADB Monitor' (Get-RecoveryNotice $entry) ([Windows.Forms.ToolTipIcon]::Warning) }
        }
    })
}

function Clear-DamagedRecovery {
    # The unreadable file is kept under another name; from now on cut-offs can be written down again.
    try {
        [IO.File]::Copy($script:RecoveryFile, "$($script:RecoveryFile).damaged", $true)
        [IO.File]::Delete($script:RecoveryFile)
        $script:RecoveryBlocked = $false
        return $true
    } catch { Write-AppLog 'Damaged charging state' $_; return $false }
}

function Get-RecoveryProblem($entry, $result) {
    $name = Get-RecoveryName $entry
    if ($entry.Kind -eq 'root') { return (T $(if ($entry.Serial -ceq $script:ActiveSerial) { 'ResumeRootFailed' } else { 'ResumeRootAway' }) @($name)) }
    return (T 'ResumePlugFailed' @($entry.HostName, $name, $result))
}

function Resolve-ChargeRecovery {
    # Gives charging back to every phone. If that is impossible, the user decides whether the note is still needed.
    # Returns $true when nothing is left to give back.
    $forget = @{ Id = 'forget'; Text = (T 'ResumeForget') }
    $close = @{ Id = ''; Text = (T 'BtnClose') }
    if ($script:RecoveryBlocked) {
        if ((Show-ChoiceDialog (T 'BatPrefix') (T 'RecoveryDamaged') @($forget, $close) '') -ne 'forget') { return $false }
        if (-not (Clear-DamagedRecovery)) { return $false }
    }
    foreach ($serial in @($script:Recovery.Keys)) {
        while ($script:Recovery.ContainsKey($serial)) {
            if (Resume-TrackedCharging $serial) {
                Show-Balloon (T 'ResumeDoneTitle') (T 'ResumeDoneBody') ([Windows.Forms.ToolTipIcon]::Info)
                continue
            }
            $text = Get-RecoveryProblem $script:Recovery[$serial] $script:ResumeError
            $pick = Show-ChoiceDialog (T 'BatPrefix') $text @(@{ Id = 'retry'; Text = (T 'ResumeRetry'); Kind = 'Primary' }, $forget, $close) ''
            if ($pick -eq 'forget' -and (Complete-ResumeCharging $serial)) { continue }
            if ($pick -ne 'retry') { return $false }
        }
    }
    return $true
}

function Restore-ChargingAtExit {
    foreach ($serial in @($script:Recovery.Keys)) {
        $entry = $script:Recovery[$serial]
        if (Resume-TrackedCharging $serial) { continue }
        Write-AppLog 'Charging recovery pending'
        Show-AppMessage (T $(if ($entry.Kind -eq 'plug') { 'ExitPlugOff' } else { 'ExitRootOff' }) @((Get-RecoveryName $entry))) 'ADB Monitor' 'Warning'
    }
}

function Get-ResumeEntry([string]$serial) {
    # Only the phone and the plug recorded at cut-off time may be switched back on.
    if (-not $serial -or -not $script:Recovery.ContainsKey($serial)) { return $null }
    $entry = $script:Recovery[$serial]
    if ($entry.Serial -cne $serial) { return $null }
    if ($entry.Kind -eq 'plug') {
        if ($entry.HostName -ne $script:PlugHost -or $entry.Entity -cne $script:PlugEntity -or $entry.Type -ne $script:PlugType) { return $null }
    } elseif ($script:ActiveSerial -cne $serial) { return $null }
    return $entry
}

function Complete-ResumeCharging([string]$serial) {
    if (-not (Remove-ChargeRecovery $serial)) { return $false }
    if ($script:ActiveSerial -and $serial -cne $script:ActiveSerial) { return $true }
    $script:ChargeCutTime = $null
    $script:ChargeCutoffActive = $false
    $script:ChargeCutoffSerial = $null
    $script:ChargeLimitNotified = $false
    $script:ChargeCutoffReconnect = $false
    $script:ResumeAttempts = 0
    $script:ResumeNextTry = [DateTime]::MinValue
    return $true
}

function Resume-TrackedCharging([string]$serial) {
    # Used by menu commands and at exit, when the result is needed at once.
    $script:ResumeError = ''
    $entry = Get-ResumeEntry $serial
    if ($null -eq $entry) { $script:ResumeError = T 'PlugChanged'; return $false }
    if ($entry.Kind -eq 'plug') {
        $reply = Invoke-SmartPlug $true
        $script:ResumeError = $reply.Msg
        $ok = $reply.Ok
    } else { $ok = (Set-PhoneChargingState $serial $true).Success }
    if (-not $ok) { return $false }
    return (Complete-ResumeCharging $serial)
}

function Resume-ChargingQuietly([string]$serial, [int]$timeoutMs) {
    # For the end of the Windows session: a plain wait with a limit, no window and no message loop.
    $entry = Get-ResumeEntry $serial
    if ($null -eq $entry) { return $false }
    if ($entry.Kind -eq 'plug') {
        $call = New-ConfiguredPlugCall $true
        if ($call.Error) { return $false }
        $clock = [Diagnostics.Stopwatch]::StartNew()
        foreach ($request in $call.Request, $call.Verify) {
            $remaining = $timeoutMs - [int]$clock.ElapsedMilliseconds
            if ($remaining -le 0) { return $false }
            $sent = Send-HttpRequest $request $remaining
            try {
                if (-not $sent.Task.Wait($remaining)) { $sent.Cancel.Cancel(); return $false }
                $reply = Get-HttpReply $sent.Task
                if (-not $reply.Success) { return $false }
            } finally { $sent.Cancel.Dispose() }
        }
        return (Test-PlugState $call $reply)
    }
    $p = [Diagnostics.Process]::Start((New-AdbStartInfo (Get-ChargingCommand $serial $true)))
    try {
        $out = $p.StandardOutput.ReadToEndAsync()
        if (-not $p.WaitForExit($timeoutMs)) { $p.Kill(); return $false }
        return ($out.Wait(300) -and (Read-ChargingReply @{ TimedOut = $false; Output = $out.Result; Error = '' }).Success)
    } finally { $p.Dispose() }
}

function Start-ResumeCharging([string]$serial) {
    # Automatic resume. After a failure: next try in 1, 5 and then every 15 minutes.
    if ((Get-Date) -lt $script:ResumeNextTry -or (Test-AsyncPending 'charge') -or (Test-AsyncPending 'plug*')) { return }
    $entry = Get-ResumeEntry $serial
    if ($null -eq $entry) { Complete-AutoResume $false $serial; return }
    $ctx = @{ Serial = $serial }
    if ($entry.Kind -eq 'plug') {
        Start-SmartPlugAsync $true { param($reply, $ctx) Complete-AutoResume ([bool]$reply.Success) $ctx.Serial } $ctx
    } else {
        [void](Start-AdbAsync 'charge' (Get-ChargingCommand $serial $true) 5000 {
            param($reply, $ctx) Complete-AutoResume (Read-ChargingReply $reply).Success $ctx.Serial
        } $ctx)
    }
}

function Complete-AutoResume([bool]$ok, [string]$serial) {
    if ($script:SessionEnding -or $script:ExitRequested) { return }
    if ($serial -cne $script:ActiveSerial) {
        if ($ok) { [void](Remove-ChargeRecovery $serial) }
        return
    }
    if ($ok) { $ok = Complete-ResumeCharging $serial }
    if ($ok) {
        Show-Balloon (T 'BatPrefix') (T 'ResumeDoneBody') ([Windows.Forms.ToolTipIcon]::Info)
        return
    }
    $script:ResumeAttempts++
    $wait = switch ($script:ResumeAttempts) { 1 { 1 } 2 { 5 } default { 15 } }
    $script:ResumeNextTry = (Get-Date).AddMinutes($wait)
    if (((Get-Date) - $script:ResumeLastNotice).TotalMinutes -ge 15) {
        $script:ResumeLastNotice = Get-Date
        Show-Balloon (T 'BatPrefix') (T 'ResumeFailed' @($wait)) ([Windows.Forms.ToolTipIcon]::Warning)
    }
}

function Test-BatteryChargeLimit($batInfo, [string]$serial) {
    if ($script:SessionEnding -or $script:ExitRequested -or $null -eq $batInfo -or -not $serial) { return }
    $limit = $script:ChargeLimit
    $entry = $script:Recovery[$serial]
    if ($entry) {
        $script:ChargeCutoffActive = ($entry.Kind -eq 'root')
        $script:ChargeCutoffSerial = $serial
        $threshold = if ($script:ChargeCutoffReconnect) { $limit - 1 } else { $limit - 5 }
        $mayResume = ($entry.Kind -eq 'root' -or $script:PlugAutoOn)
        if ($limit -le 0 -or ($batInfo.Level -le $threshold -and $mayResume)) { Start-ResumeCharging $serial; return }
        # Charging has really stopped. If it starts again (another charger), the limit has to work once more.
        if (-not $batInfo.IsCharging) { $script:ChargeCutTime = $null; $script:ChargeLimitNotified = $false; return }
        # A cut-off that was confirmed but changed nothing must not silence the alarm.
        if ($script:ChargeCutTime -and $batInfo.Level -ge $limit) {
            if (((Get-Date) - $script:ChargeCutTime).TotalSeconds -ge 60) {
                $script:ChargeCutTime = $null
                Complete-ChargeAlarm @{ Serial = $serial; Level = $batInfo.Level; Limit = $limit; Reasons = @('NO_EFFECT') }
            }
            return
        }
    } else { $script:ChargeCutoffReconnect = $false }

    if (-not $batInfo.IsCharging -and -not $batInfo.IsFull) { $script:ChargeLimitNotified = $false; return }
    Show-ChargeLimitHint $batInfo
    if ($limit -le 0) { return }
    if ($batInfo.Level -le ($limit - 3)) { $script:ChargeLimitNotified = $false; return }
    if ($batInfo.Level -ge $limit -and -not $script:ChargeLimitNotified) {
        $script:ChargeLimitNotified = $true
        Start-ChargeCut @{ Serial = $serial; Level = $batInfo.Level; Limit = $limit; Reasons = @(); Recorded = [bool]$entry }
    }
}

function Show-ChargeLimitHint($batInfo) {
    # The limit is off by default. The first charging shows once where to turn it on.
    if ($script:ChargeHintShown -or $script:ChargeLimit -gt 0 -or $script:ChargeLimitSaved -or -not $batInfo.IsCharging) { return }
    $script:ChargeHintShown = $true
    Save-MonitorConfig
    Show-Balloon (T 'LimitTitle') (T 'LimitHintBody') ([System.Windows.Forms.ToolTipIcon]::Info)
}

# Reaching the limit: root cut-off -> smart plug -> user's own command. Whatever fails, the alarm is shown.
function Get-CutReasonText([string]$reason) {
    switch ($reason) {
        'NO_ROOT'     { return (T 'CutReasonNoRoot') }
        'UNSUPPORTED' { return (T 'CutReasonUnsupported') }
        'TIMEOUT'     { return (T 'CutReasonTimeout') }
        'NOT_SAVED'   { return (T 'CutReasonNotSaved') }
        'NO_EFFECT'   { return (T 'CutReasonNoEffect') }
        'UNKNOWN'     { return (T 'CutReasonUnknown') }
        default       { return $reason }
    }
}

function Start-ChargeCut([hashtable]$ctx) {
    $ctx.Generation = $script:Generation
    $entry = $script:Recovery[$ctx.Serial]
    $useRoot = $script:AutoChargeCutoff -and ($null -eq $script:DeviceCaps -or $script:DeviceCaps.HasRoot)
    # A cut-off already recorded for this phone is repeated the same way, so it can be undone the same way.
    if ($entry) { $useRoot = ($entry.Kind -eq 'root') }
    if (-not $useRoot) { Start-PlugCut $ctx; return }
    if (-not $entry -and -not (Set-ChargeRecovery $ctx.Serial 'root')) {
        # Without a saved note the phone could stay cut off after a crash, so the cut-off is not attempted.
        $ctx.Reasons += 'NOT_SAVED'
        Complete-ChargeAlarm $ctx
        return
    }
    $cmd = Get-ChargingCommand $ctx.Serial $false
    if (-not (Start-AdbAsync 'charge' $cmd 5000 { param($reply, $ctx) Complete-RootCut (Read-ChargingReply $reply) $ctx } $ctx)) { $script:ChargeLimitNotified = $false }
}

function Complete-RootCut($cut, [hashtable]$ctx) {
    if ($script:SessionEnding -or $ctx.Serial -cne $script:ActiveSerial -or
        ($ctx.ContainsKey('Generation') -and $ctx.Generation -ne $script:Generation)) { return }
    if ($cut.Success) {
        $script:ChargeCutTime = Get-Date
        $script:ChargeCutoffActive = $true
        $script:ChargeCutoffSerial = $ctx.Serial
        Show-Balloon (T "LimitReachedTitle" @($ctx.Limit)) (T "LimitReachedRootBody" @($ctx.Level)) ([System.Windows.Forms.ToolTipIcon]::Info)
        return
    }
    $ctx.Reasons += $cut.Reason
    if ($cut.Untouched -and -not $ctx.Recorded -and (Remove-ChargeRecovery $ctx.Serial)) { Start-PlugCut $ctx; return }
    # The phone may have been cut off without confirming it: the note stays and only the alarm follows.
    Complete-ChargeAlarm $ctx
}

function Start-PlugCut([hashtable]$ctx) {
    if (-not $script:PlugType -or $script:PlugType -eq "None") { Complete-ChargeAlarm $ctx; return }
    if (-not $script:Recovery[$ctx.Serial] -and -not (Set-ChargeRecovery $ctx.Serial 'plug')) {
        $ctx.Reasons += 'NOT_SAVED'
        Complete-ChargeAlarm $ctx
        return
    }
    Start-SmartPlugAsync $false { param($reply, $ctx) Complete-PlugCut $reply $ctx } $ctx
}

function Complete-PlugCut($reply, [hashtable]$ctx) {
    if ($script:SessionEnding -or $ctx.Serial -cne $script:ActiveSerial -or
        ($ctx.ContainsKey('Generation') -and $ctx.Generation -ne $script:Generation)) { return }
    if ($reply.Success) {
        $script:ChargeCutTime = Get-Date
        Show-Balloon (T "LimitReachedTitle" @($ctx.Limit)) (T "PlugOffBody" @($ctx.Level)) ([System.Windows.Forms.ToolTipIcon]::Info)
        return
    }
    $ctx.Reasons += (T 'CutReasonPlug' @($reply.Error))
    # The plug was never reached or refused the command: it is still on, so there is nothing to give back later.
    if (-not $ctx.Recorded -and ($reply.NotSent -or ($reply.Status -ge 400 -and $reply.Status -lt 500))) { [void](Remove-ChargeRecovery $ctx.Serial) }
    Complete-ChargeAlarm $ctx
}

function Complete-ChargeAlarm([hashtable]$ctx) {
    if ($script:SessionEnding -or $script:ExitRequested -or $ctx.Serial -cne $script:ActiveSerial) { return }
    try { [System.Media.SystemSounds]::Exclamation.Play() } catch { Write-AppLog 'Alarm sound' $_ }
    $note = ''
    if ($script:ChargeCutoffHook -and (Invoke-ChargeLimitHook)) { $note = T "LimitNoteHookRan" }
    $reason = @($ctx.Reasons | ForEach-Object { Get-CutReasonText $_ }) -join '; '
    $body = if ($reason) { T 'CutFailedBody' @($ctx.Level, $reason) } else { T "LimitReachedWarnBody" }
    Show-Balloon (T "LimitReachedWarnTitle" @($ctx.Limit, $ctx.Level)) $body ([System.Windows.Forms.ToolTipIcon]::Warning)
    # The alarm window never covers another window that is already open; the notification above is enough then.
    if (-not $script:ChargeLimitPopup -or $script:DialogDepth -gt 0 -or $script:UiBusy) { return }
    $text = (T "LimitPopupBody" @($script:ActiveModel, $ctx.Level, $ctx.Limit)) + $(if ($reason) { "`r`n`r`n" + $body } else { '' }) + $note
    [void](Invoke-InDialog {
        [System.Windows.Forms.MessageBox]::Show($text, (T "LimitPopupTitle" @($ctx.Limit)), 'OK', 'Information', 'Button1', [System.Windows.Forms.MessageBoxOptions]::DefaultDesktopOnly)
    })
}

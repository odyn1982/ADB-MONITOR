# --- Device Capabilities (Android API, Manufacturer & Root Detection) ---
function Get-RootStatusLabel($caps) {
    if ($null -eq $caps) { return "-" }
    switch ($caps.RootStatus) {
        "ROOT"      { return (T "CapsRootOk" @($caps.RootMethod)) }
        "SU_DENIED" { return (T "CapsRootDenied") }
        default     { return (T "CapsRootNo") }
    }
}

$script:CapsShellCmd = 'echo REL=$(getprop ro.build.version.release); echo SDK=$(getprop ro.build.version.sdk); echo MFR=$(getprop ro.product.manufacturer); echo UID=$(id -u 2>/dev/null || id 2>/dev/null); echo SUBIN=$(which su 2>/dev/null); if [ -x /system/bin/su ] || [ -x /system/xbin/su ] || [ -x /sbin/su ] || [ -x /su/bin/su ] || [ -x /debug_ramdisk/su ] || [ -x /vendor/bin/su ]; then echo SUFILE=1; else echo SUFILE=0; fi'

function ConvertFrom-CapsText([string]$out) {
    # NeedsSuTest: the su program exists, but only running it tells whether root access is granted.
    if ($out -notmatch '(?m)^SDK=') { return $null }
    $uidStr = if ($out -match '(?m)^UID=(.+)$') { $matches[1].Trim() } else { "" }
    $adbRoot = ($uidStr -eq "0" -or $uidStr -match 'uid=0\b')
    return @{
        Release      = $(if ($out -match '(?m)^REL=(.+)$') { $matches[1].Trim() } else { "?" })
        Sdk          = $(if ($out -match '(?m)^SDK=(\d+)') { [int]$matches[1] } else { 0 })
        Manufacturer = $(if ($out -match '(?m)^MFR=(.+)$') { $matches[1].Trim() } else { "" })
        AdbRoot      = $adbRoot
        NeedsSuTest  = (-not $adbRoot -and ($out -match '(?m)^SUBIN=\S' -or $out -match '(?m)^SUFILE=1'))
    }
}

function New-DeviceCaps([string]$serial, $info, [string]$suOutput) {
    $rootStatus = "NO_ROOT"
    $rootMethod = ""
    if ($info.AdbRoot) { $rootStatus = "ROOT"; $rootMethod = "adb root" }
    elseif ($info.NeedsSuTest) {
        $rootStatus = "SU_DENIED"
        if ($suOutput -match 'uid=0\b') { $rootStatus = "ROOT"; $rootMethod = "su" }
    }
    $sdk = $info.Sdk
    $isSamsung = ($info.Manufacturer -match '(?i)samsung')
    $hasRoot = ($rootStatus -eq "ROOT")
    return @{
        Serial              = $serial
        Release             = $info.Release
        Sdk                 = $sdk
        Manufacturer        = $info.Manufacturer
        IsSamsung           = $isSamsung
        RootStatus          = $rootStatus
        RootMethod          = $rootMethod
        HasRoot             = $hasRoot
        CanPairWifi11       = ($sdk -ge 30)
        CanManageExtStorage = ($sdk -ge 30)
        CanRestoreExisting  = ($sdk -ge 26)
        CanBugreportZip     = ($sdk -ge 24)
        CanDebloat          = ($sdk -ge 21)
        CanScrcpy           = ($sdk -ge 21)
        CanScreenRecord     = ($sdk -ge 19)
        CanDmesg            = $hasRoot
        CanHardwareCutoff   = $hasRoot
        CanDownloadMode     = $isSamsung
    }
}

function Get-DeviceCapabilities([string]$serial) {
    # Waits for the phone: only for commands the user started.
    if (-not $serial) { return $null }
    $info = ConvertFrom-CapsText (Invoke-AdbUtf8 "-s `"$serial`" shell `"$($script:CapsShellCmd)`"" 4500).Output
    if (-not $info) { return $null }
    $su = if ($info.NeedsSuTest) { (Invoke-AdbUtf8 "-s `"$serial`" shell `"su -c id`"" 2500).Output } else { '' }
    return (New-DeviceCaps $serial $info $su)
}

function Request-DeviceCapabilities {
    # Background version: the su question on the phone (Magisk) never freezes the program.
    $ctx = @{ Serial = $script:ActiveSerial; Generation = $script:Generation }
    if (-not (Start-AdbAsync 'caps' "-s `"$($ctx.Serial)`" shell `"$($script:CapsShellCmd)`"" 8000 {
        param($reply, $ctx) Complete-CapsRead (ConvertFrom-CapsText $reply.Output) $ctx
    } $ctx)) { $script:CapsSerial = '' }
}

function Complete-CapsRead($info, $ctx) {
    if (-not (Test-CallTarget $ctx)) { return }
    if (-not $info) {
        # Try again with the next device check, but not forever.
        $script:CapsAttempts++
        if ($script:CapsAttempts -lt 3) { $script:CapsSerial = '' }
        return
    }
    if (-not $info.NeedsSuTest) { $script:DeviceCaps = New-DeviceCaps $ctx.Serial $info ''; return }
    $ctx.Info = $info
    if (-not (Start-AdbAsync 'caps-su' "-s `"$($ctx.Serial)`" shell `"su -c id`"" 4000 {
        param($reply, $ctx)
        if (Test-CallTarget $ctx) { $script:DeviceCaps = New-DeviceCaps $ctx.Serial $ctx.Info $reply.Output }
    } $ctx)) { $script:CapsSerial = '' }
}

function Get-CapsSummary {
    if (-not $script:ActiveSerial) { return '' }
    $caps = $script:DeviceCaps
    if ($null -eq $caps) { return (T "CapsReading") }
    return (T "CapsSummaryFmt" @($caps.Release, $caps.Sdk, (Get-RootStatusLabel $caps)))
}

# --- "What works on this phone" report ---
# Feature text, minimum Android, needs root, capability field (or a minimum API number), note when it is not available
$script:FeatureTable = @(
    @{ Feature = 'CompatFeatBase';      Android = '5.0'; Api = 21 }
    @{ Feature = 'CompatFeatWifiUsb';   Android = '5.0'; Api = 21 }
    @{ Feature = 'CompatFeatPair11';    Android = '11';  Api = 30; Note = 'CompatAltPair11' }
    @{ Feature = 'CompatFeatBattery';   Android = '5.0'; Api = 21 }
    @{ Feature = 'CompatFeatCutoff';    Android = '5.0'; Api = 21; Root = $true; Note = 'CompatAltCutoff' }
    @{ Feature = 'CompatFeatShizuku';   Android = '6.0'; Api = 23 }
    @{ Feature = 'CompatFeatLogcat';    Android = '5.0'; Api = 21 }
    @{ Feature = 'CompatFeatBugreport'; Android = '7.0'; Api = 24 }
    @{ Feature = 'CompatFeatDmesg';     Android = '5.0'; Api = 21; Root = $true; Note = 'CompatAltDmesg' }
    @{ Feature = 'CompatFeatScreenRec'; Android = '4.4'; Api = 19 }
    @{ Feature = 'CompatFeatScrcpy';    Android = '5.0'; Api = 21 }
    @{ Feature = 'CompatFeatDebloat';   Android = '5.0'; Api = 21 }
    @{ Feature = 'CompatFeatRestore';   Android = '8.0'; Api = 26 }
    @{ Feature = 'CompatFeatDownload';  Samsung = $true; Note = 'CompatAltSamsung' }
)

function Get-FeatureLines($row, $caps) {
    $limited = ($row.Root -or $row.Samsung -or $row.Api -ge 30)
    $ok = if ($null -eq $caps) { -not $limited }
        elseif ($row.Samsung) { $caps.IsSamsung }
        else { $caps.Sdk -ge $row.Api -and (-not $row.Root -or $caps.HasRoot) }
    $status = if ($ok) { 'CompatStatusOk' } elseif ($null -eq $caps) { 'CompatStatusNote' } else { 'CompatStatusNo' }
    $min = if ($row.Samsung) { 'Samsung (Odin)' } else { "Android $($row.Android)+ (API $($row.Api))" }
    $lines = @("$(T $status)$(T $row.Feature)", ("              Min: {0,-22}| {1}" -f $min, (T $(if ($row.Root) { 'CompatReqRoot' } else { 'CompatReqNoRoot' }))))
    if (-not $ok -and $row.Note) { $lines += "              -> $(T $row.Note)" }
    if ($row.Feature -eq 'CompatFeatShizuku' -and $caps -and $caps.Sdk -ge 23 -and $caps.Sdk -lt 30) {
        $lines += "              -> $(T 'CompatAltShizuku10') $(T 'CompatAltSdMaid10')"
    }
    return ($lines + '')
}

function Get-FeatureReport($caps) {
    $bar = '=' * 72
    $lines = @($bar, "  ADB Monitor v$($script:AppVersion) - $(T 'CompatTitle')", $bar)
    if ($null -eq $caps) { $lines += (T "CompatNoPhone") }
    else {
        $lines += (T "CompatHeaderDevice" @($script:ActiveModel, $(if ($caps.Manufacturer) { $caps.Manufacturer } else { "-" })))
        $lines += (T "CompatHeaderAndroid" @($caps.Release, $caps.Sdk))
        $lines += (T "CompatHeaderRoot" @((Get-RootStatusLabel $caps)))
    }
    $lines += @($bar, '')
    foreach ($row in $script:FeatureTable) { $lines += Get-FeatureLines $row $caps }
    return ($lines -join "`r`n")
}

function Show-FeatureCompatibilityDialog {
    $caps = $script:DeviceCaps
    if ($script:ActiveSerial -and $null -eq $caps) {
        $caps = Get-DeviceCapabilities $script:ActiveSerial
        if ($caps -and $caps.Serial -ceq $script:ActiveSerial) { $script:DeviceCaps = $caps }
    }
    Show-ReportDialog (T "CompatTitle") (Get-FeatureReport $caps)
}

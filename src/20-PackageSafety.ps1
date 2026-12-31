# --- Package safety: never disable / uninstall / wipe packages that keep the phone working ---
$script:CriticalPackages = @(
    "android", "com.android.systemui", "com.android.settings", "com.android.phone", "com.android.shell",
    "com.android.providers.settings", "com.android.providers.telephony", "com.android.providers.contacts",
    "com.android.providers.media", "com.android.providers.media.module", "com.google.android.providers.media.module",
    "com.android.providers.downloads", "com.android.packageinstaller", "com.google.android.packageinstaller",
    "com.android.permissioncontroller", "com.google.android.permissioncontroller", "com.android.server.telecom",
    "com.android.networkstack", "com.google.android.networkstack", "com.android.networkstack.tethering",
    "com.google.android.networkstack.tethering", "com.android.externalstorage", "com.android.keychain",
    "com.android.location.fused", "com.android.inputdevices", "com.android.ext.services", "com.google.android.ext.services",
    "com.android.bluetooth", "com.android.se", "com.android.wifi.resources", "com.google.android.wifi.resources",
    "com.samsung.android.kgclient", "com.samsung.android.knox.attestation", "com.android.localtransport",
    "com.android.providers.blockednumber", "com.android.carrierconfig", "com.android.statementservice"
)
$script:WarnPackagePatterns = @(
    "*launcher*", "*inputmethod*", "*keyboard*", "*honeyboard*", "com.google.android.gms*", "com.google.android.gsf*",
    "com.android.vending", "*webview*", "com.android.mtp", "com.android.nfc", "com.android.providers.*",
    "com.android.emergency", "*setupwizard*", "*.emergency*", "com.android.cellbroadcast*", "com.google.android.cellbroadcast*"
)

function Get-UadListPath { return (Join-Path $script:AppDataDir "uad_lists.json") }

function ConvertTo-UadEntry($d) {
    $e = @{ Removal = ""; List = ""; Description = "" }
    if ($d.ContainsKey("removal"))     { $e.Removal = [string]$d["removal"] }
    if ($d.ContainsKey("list"))        { $e.List = [string]$d["list"] }
    if ($d.ContainsKey("description")) { $e.Description = [string]$d["description"] }
    return $e
}

function ConvertFrom-UadJson([string]$json) {
    Add-Type -AssemblyName System.Web.Extensions
    $ser = New-Object System.Web.Script.Serialization.JavaScriptSerializer
    $ser.MaxJsonLength = [int]::MaxValue
    $obj = $ser.DeserializeObject($json)
    $map = @{}
    if ($obj -is [System.Collections.IDictionary]) {
        foreach ($k in @($obj.Keys)) {
            $v = $obj[$k]
            if ($v -is [System.Collections.IDictionary]) { $map[[string]$k] = (ConvertTo-UadEntry $v) }
        }
    } elseif ($obj -is [object[]]) {
        foreach ($v in $obj) {
            if ($v -is [System.Collections.IDictionary] -and $v.ContainsKey("id")) { $map[[string]$v["id"]] = (ConvertTo-UadEntry $v) }
        }
    }
    return $map
}

function Import-UadList {
    if ($null -ne $script:UadList) { return ($script:UadList.Count -gt 0) }
    $script:UadList = @{}
    $path = Get-UadListPath
    if (-not (Test-Path -LiteralPath $path)) { return $false }
    try {
        $script:UadList = ConvertFrom-UadJson ([System.IO.File]::ReadAllText($path, [System.Text.Encoding]::UTF8))
    } catch {
        Write-AppLog "Import-UadList" $_
        $script:UadList = @{}
    }
    return ($script:UadList.Count -gt 0)
}

function Test-UadList($map) {
    # The list decides which apps are called safe to remove, so a truncated or replaced file is refused:
    # it must be large and must still mark the basic system apps as not removable.
    if ($map.Count -lt 1000) { return $false }
    $known = @($map.Values | Where-Object { $_.Removal -in 'Recommended', 'Advanced', 'Expert', 'Unsafe' }).Count
    if ($known -lt $map.Count * 0.9) { return $false }
    foreach ($pkg in 'com.android.systemui', 'com.android.settings') {
        if ($map.ContainsKey($pkg) -and $map[$pkg].Removal -eq 'Recommended') { return $false }
    }
    return $true
}

function Update-UadList {
    $tmp = Join-Path $env:TEMP ("adb_monitor_uad_" + [guid]::NewGuid().ToString("N") + ".json")
    try {
        if ($script:UadListUrl -notmatch '^https://') { throw (T "UadInvalid") }
        Save-HttpFile $script:UadListUrl $tmp 120000 (T "UadDownloading")
        $map = ConvertFrom-UadJson ([System.IO.File]::ReadAllText($tmp, [System.Text.Encoding]::UTF8))
        if (-not (Test-UadList $map)) { throw (T "UadInvalid") }
        Copy-Item -LiteralPath $tmp -Destination (Get-UadListPath) -Force
        $script:UadList = $map
        Show-Balloon (T "UadTitle") (T "UadDone" @($map.Count)) ([System.Windows.Forms.ToolTipIcon]::Info)
    } catch {
        Write-AppLog "Update-UadList" $_
        Show-Balloon (T "UadTitle") (T "UadFail" @($_.Exception.Message)) ([System.Windows.Forms.ToolTipIcon]::Error)
    } finally { Remove-FileQuiet $tmp }
}

function Get-UadEntry([string]$pkg) {
    if (-not (Import-UadList)) { return $null }
    if ($script:UadList.ContainsKey($pkg)) { return $script:UadList[$pkg] }
    return $null
}

function Get-PackageRisk([string]$pkg, $entry = $null) {
    if ($script:CriticalPackages -contains $pkg) { return @{ Level = "Blocked"; Reason = (T "RiskCritical") } }
    $u = if ($PSBoundParameters.ContainsKey('entry')) { $entry } else { Get-UadEntry $pkg }
    if ($u) {
        if ($u.Removal -eq "Unsafe") { return @{ Level = "Blocked"; Reason = (T "RiskUadUnsafe") } }
        if ($u.Removal -eq "Expert") { return @{ Level = "Warn"; Reason = (T "RiskUadExpert") } }
        if ($u.Removal -eq "Advanced") { return @{ Level = "Warn"; Reason = (T "RiskUadAdvanced") } }
    }
    foreach ($pat in $script:WarnPackagePatterns) {
        if ($pkg -like $pat) { return @{ Level = "Warn"; Reason = (T "RiskImportant") } }
    }
    return @{ Level = "Ok"; Reason = "" }
}

function Confirm-PackageRisk([string]$pkg, [string]$actionLabel) {
    # $true = the action may go on (after the normal confirmation)
    $risk = Get-PackageRisk $pkg
    if ($risk.Level -eq "Blocked") {
        Show-AppMessage (T "RiskBlockedMsg" @($pkg, $actionLabel, $risk.Reason)) (T "AppMgrTitle") 'Stop'
        return $false
    }
    if ($risk.Level -eq "Warn") { return (Confirm-SafeAction (T "RiskWarnMsg" @($pkg, $actionLabel, $risk.Reason)) (T "AppMgrTitle")) }
    return $true
}

function Get-PackageInfoLine([string]$pkg) {
    $u = Get-UadEntry $pkg
    if ($u) { return (Format-ShortText $u.Description 400) }
    if ($null -ne $script:UadList -and $script:UadList.Count -gt 0) { return (T "UadUnknownPkg") }
    return (T "UadNoList")
}

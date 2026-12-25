# --- Reading "adb devices -l" ---
function Get-AdbTransport([string]$serial) {
    # Wi-Fi: an address with a port, or a name found by mDNS (adb-XXXX._adb-tls-connect._tcp)
    if ($serial -match ':\d+$' -or $serial -match '\._adb(-tls-connect)?\._tcp\.?$') { return 'Wi-Fi' }
    return 'USB'
}

function ConvertFrom-AdbDeviceLine([string]$line) {
    # An mDNS name may contain a space, e.g. "adb-XXXX (2)._adb-tls-connect._tcp"
    $states = 'device|offline|unauthorized|authorizing|recovery|sideload|bootloader|rescue|connecting|no permissions'
    if ($line -notmatch "^(?<serial>\S.*?)\s+(?<state>$states)(?=\s|;|$)(?<rest>.*)$") { return $null }
    $serial = $matches['serial']; $state = $matches['state']; $rest = $matches['rest']
    $model = if ($rest -match '\bmodel:(\S+)') { $matches[1].Replace('_', ' ') } else { '' }
    return [pscustomobject]@{ Serial = $serial; State = $state; Model = $model; Type = (Get-AdbTransport $serial) }
}

function Read-DeviceSnapshot([string]$text) {
    # Splits the list into ready phones and one overall state. Pure function: text in, result out.
    $ready = @(); $offlineWifi = @(); $states = @(); $others = @()
    foreach ($raw in ($text -split "`r?`n")) {
        $line = $raw.Trim()
        if (-not $line -or $line.StartsWith("List of devices") -or $line.StartsWith("*")) { continue }
        $d = ConvertFrom-AdbDeviceLine $line
        if ($null -eq $d) { continue }
        $states += $d.State
        if ($d.State -eq 'device') {
            $ready += @{ Serial = $d.Serial; Model = $(if ($d.Model) { $d.Model } else { T "DefaultPhone" }); Type = $d.Type }
        } else {
            $others += $d
            if ($d.State -eq 'offline' -and $d.Type -eq 'Wi-Fi') { $offlineWifi += $d.Serial }
        }
    }
    $state = 'none'
    foreach ($s in 'device', 'unauthorized', 'authorizing', 'no permissions', 'sideload', 'recovery', 'rescue', 'bootloader', 'offline', 'connecting') {
        if ($states -contains $s) { $state = $s; break }
    }
    if ($state -eq 'connecting') { $state = 'authorizing' }
    if ($state -in 'rescue', 'bootloader') { $state = 'recovery' }
    if ($state -eq 'no permissions') { $state = 'no_permission' }
    return @{ State = $state; Devices = $ready; Others = $others; OfflineWifi = $offlineWifi }
}

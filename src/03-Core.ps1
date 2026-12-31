# --- Settings file and start with Windows ---
$script:ConfigKeys = @(
    'ConfigVersion', 'FirstRun', 'Language', 'ChargeLimit', 'ChargeHintShown', 'AutoChargeCutoff', 'ChargeLimitPopup', 'ChargeCutoffHook',
    'AutoReconnectBridge', 'ShizukuCommand', 'PorterCommand', 'GitHubRepo', 'UseToasts', 'CrashWatch',
    'PlugType', 'PlugHost', 'PlugEntity', 'PlugTokenEnc', 'PlugOrigin', 'PlugAutoOn', 'UadListUrl',
    'RememberUsb', 'SavedUsbSerial', 'TcpEndpoint', 'TcpOwner',
    'UpdateCheckMode', 'LastUpdateCheck', 'ClassicMenu', 'ShowAdvanced', 'ResultsDir'
)

function Test-GitHubRepoName([string]$name) {
    # owner/repository: GitHub allows letters, digits and hyphens in the owner; letters, digits, . _ - in the name
    return ($name -match '^[A-Za-z0-9](?:[A-Za-z0-9-]{0,37}[A-Za-z0-9])?/[A-Za-z0-9._-]{1,100}$' -and $name -notmatch '/\.{1,2}$')
}

function Read-ConfigFile([string]$path) {
    # Returns a hashtable, or $null when the file exists but holds nothing readable.
    $values = @{}
    $text = [System.IO.File]::ReadAllText($path, [System.Text.Encoding]::UTF8)
    foreach ($line in ($text -split "`r?`n")) {
        if ($line -match '^\s*([^=]+)=(.*)$') {
            $k = $matches[1].Trim()
            if ($script:ConfigKeys -contains $k) { $values[$k] = $matches[2].Trim() }
        }
    }
    if ($values.Count -eq 0) { return $null }
    return $values
}

function Set-ConfigValue([string]$k, [string]$v) {
    $on = ($v -eq "1" -or $v -eq "True")
    switch ($k) {
        "Language"            { $u = $v.ToUpper(); if ($u -eq "PL" -or $u -eq "EN") { $script:Lang = $u } }
        "ChargeLimit"         { $n = 0; if ([int]::TryParse($v, [ref]$n) -and @(0, 75, 80, 85, 90, 95) -contains $n) { $script:ChargeLimit = $n; $script:ChargeLimitSaved = $true } }
        "FirstRun"            { $script:FirstRun = $on }   # written only by the installer
        "ChargeHintShown"     { $script:ChargeHintShown = $on }
        "AutoChargeCutoff"    { $script:AutoChargeCutoff = $on }
        "ChargeLimitPopup"    { $script:ChargeLimitPopup = $on }
        "ChargeCutoffHook"    { $script:ChargeCutoffHook = $v }
        "AutoReconnectBridge" { $script:AutoReconnectBridge = $on }
        "ShizukuCommand"      { $script:ShizukuCommand = $v }
        "PorterCommand"       { $script:PorterCommand = $v }
        "GitHubRepo"          { if (Test-GitHubRepoName $v) { $script:GitHubRepo = $v } }
        "UseToasts"           { $script:UseToasts = $on }
        "CrashWatch"          { $script:CrashWatchEnabled = $on }
        "PlugType"            { if (@("None", "Shelly1", "Shelly2", "Tasmota", "HomeAssistant") -contains $v) { $script:PlugType = $v } }
        "PlugHost"            { $script:PlugHost = $v }
        "PlugEntity"          { $script:PlugEntity = $v }
        "PlugTokenEnc"        { $script:PlugTokenEnc = $v }
        "PlugOrigin"          { $script:PlugOrigin = $v }
        "PlugAutoOn"          { $script:PlugAutoOn = $on }
        "UadListUrl"          { if ($v -match '^https://') { $script:UadListUrl = $v } }
        "UpdateCheckMode"     { if (@("ask", "weekly", "off") -contains $v) { $script:UpdateCheckMode = $v } }
        "LastUpdateCheck"     {
            $d = [DateTime]::MinValue
            if ([DateTime]::TryParseExact($v, 'yyyy-MM-dd HH:mm', [Globalization.CultureInfo]::InvariantCulture, 'None', [ref]$d)) { $script:LastUpdateCheck = $d }
        }
        "ClassicMenu"         { $script:ClassicMenu = $on }
        "TcpEndpoint"         { if ($v -match ':5555$' -and (Test-PairAddress $v)) { $script:TcpEndpoint = $v } }
        "TcpOwner"            { if (Test-PersistentSerial $v) { $script:TcpOwner = $v } }
        "RememberUsb"         { $script:RememberUsb = $on }
        "SavedUsbSerial"      { if (Test-PersistentSerial $v) { $script:SavedUsbSerial = $v } }
        "ShowAdvanced"        { $script:ShowAdvanced = $on }
        "ResultsDir"          { $script:ResultsDir = $v }
    }
}

function Load-MonitorConfig {
    $script:ConfigDamaged = $false
    $script:ChargeLimitSaved = $false
    if (-not (Test-Path -LiteralPath $script:MonitorConfigFile)) { $script:FirstRun = $true; return }
    $values = $null
    try { $values = Read-ConfigFile $script:MonitorConfigFile } catch { Write-AppLog 'Load settings' $_ }
    if ($null -eq $values) {
        $script:ConfigDamaged = $true
        Write-AppLog 'Settings file is damaged; defaults are used'
        try { [IO.File]::Copy($script:MonitorConfigFile, "$($script:MonitorConfigFile).damaged", $true) } catch { Write-AppLog 'Keep damaged settings' $_ }
        return
    }
    foreach ($k in $values.Keys) { Set-ConfigValue $k $values[$k] }
    if ($script:RememberUsb -and $script:SavedUsbSerial) { $script:PreferredSerial = $script:SavedUsbSerial }
    # Up to 2.8.0 the limit was 80% by default and could be missing from the file: keep what the user had.
    if (-not $values.ContainsKey('ConfigVersion')) {
        if (-not $script:ChargeLimitSaved) { $script:ChargeLimit = 80; $script:ChargeLimitSaved = $true }
        $script:ShowAdvanced = $true   # every command was visible before, so nothing disappears after an update
    }
    if ($script:PlugOrigin -ne $script:PlugHost.TrimEnd('/') -or $script:PlugOrigin -notmatch '^https://') { $script:PlugTokenEnc = '' }
}

function Get-ConfigText {
    $flag = { param($v) if ($v) { 1 } else { 0 } }
    $lines = @(
        "ConfigVersion=3",
        "Language=$($script:Lang)",
        "ChargeLimit=$($script:ChargeLimit)",
        "ChargeHintShown=$(& $flag $script:ChargeHintShown)",
        "AutoChargeCutoff=$(& $flag $script:AutoChargeCutoff)",
        "ChargeLimitPopup=$(& $flag $script:ChargeLimitPopup)",
        "ChargeCutoffHook=$($script:ChargeCutoffHook)",
        "AutoReconnectBridge=$(& $flag $script:AutoReconnectBridge)",
        "ShizukuCommand=$($script:ShizukuCommand)",
        "PorterCommand=$($script:PorterCommand)",
        "GitHubRepo=$($script:GitHubRepo)",
        "UseToasts=$(& $flag $script:UseToasts)",
        "CrashWatch=$(& $flag $script:CrashWatchEnabled)",
        "PlugType=$($script:PlugType)",
        "PlugHost=$($script:PlugHost)",
        "PlugEntity=$($script:PlugEntity)",
        "PlugTokenEnc=$($script:PlugTokenEnc)",
        "PlugOrigin=$($script:PlugOrigin)",
        "PlugAutoOn=$(& $flag $script:PlugAutoOn)",
        "UadListUrl=$($script:UadListUrl)",
        "UpdateCheckMode=$($script:UpdateCheckMode)",
        "LastUpdateCheck=$(if ($script:LastUpdateCheck -gt [DateTime]::MinValue) { $script:LastUpdateCheck.ToString('yyyy-MM-dd HH:mm', [Globalization.CultureInfo]::InvariantCulture) })",
        "ClassicMenu=$(& $flag $script:ClassicMenu)",
        "TcpEndpoint=$($script:TcpEndpoint)",
        "TcpOwner=$($script:TcpOwner)",
        "RememberUsb=$(& $flag $script:RememberUsb)",
        "SavedUsbSerial=$($script:SavedUsbSerial)",
        "ShowAdvanced=$(& $flag $script:ShowAdvanced)",
        "ResultsDir=$($script:ResultsDir)"
    )
    return (($lines -join "`r`n") + "`r`n")
}

function Save-MonitorConfig {
    try {
        Write-AtomicText $script:MonitorConfigFile (Get-ConfigText)
        $script:ConfigSaved = $true
    } catch {
        $script:ConfigSaved = $false
        Write-AppLog "Save-MonitorConfig" $_
        Show-SaveWarning
    }
}

function Show-SaveWarning {
    # One message per run is enough: the folder will not become writable by itself.
    if ($script:SaveWarningShown) { return }
    $script:SaveWarningShown = $true
    Show-Balloon 'ADB Monitor' (T 'SessionOnly' @($script:AppDataDir)) ([System.Windows.Forms.ToolTipIcon]::Warning)
}

function Get-ResultsDirectory {
    # Folder for screenshots, recordings, logs and reports. Default: Desktop.
    if ($script:ResultsDir) {
        if ([IO.Directory]::Exists($script:ResultsDir)) { return $script:ResultsDir }
        throw (T 'ResultsUnavailable' @($script:ResultsDir))
    }
    return [Environment]::GetFolderPath("Desktop")
}

# --- Windows Autostart helper ---
function Test-WindowsAutostart {
    return (Test-Path -LiteralPath $script:StartupShortcutPath)
}

function New-AutostartShortcut {
    $wsh = New-Object -ComObject WScript.Shell
    $sc = $wsh.CreateShortcut($script:StartupShortcutPath)
    $launcher = Join-Path $PSScriptRoot 'ADB_Monitor.exe'
    if ([IO.File]::Exists($launcher)) { $sc.TargetPath = $launcher; $sc.Arguments = '' }
    else {
        $sc.TargetPath = "$env:SystemRoot\System32\WindowsPowerShell\v1.0\powershell.exe"
        $sc.Arguments = "-NoProfile -STA -ExecutionPolicy Bypass -WindowStyle Hidden -File `"$PSCommandPath`""
    }
    $sc.WorkingDirectory = $PSScriptRoot
    $sc.WindowStyle = 7
    $sc.Description = "ADB Monitor v$($script:AppVersion)"
    $icoCandidate = Join-Path $PSScriptRoot "icons\usb-connected-256.ico"
    if (-not (Test-Path -LiteralPath $icoCandidate)) { $icoCandidate = Join-Path $PSScriptRoot "usb-connected-256.ico" }
    if (Test-Path -LiteralPath $icoCandidate) { $sc.IconLocation = $icoCandidate }
    $sc.Save()
}

function Set-WindowsAutostart([bool]$enable) {
    try {
        if ($enable) {
            if ($script:IsPortable -and -not (Confirm-SafeAction (T "AutostartPortableWarn" @($PSScriptRoot)) (T "AutostartTitle"))) { return $false }
            New-AutostartShortcut
            Show-Balloon (T "AutostartTitle") (T "AutostartOn") ([System.Windows.Forms.ToolTipIcon]::Info)
        } else {
            if (Test-Path -LiteralPath $script:StartupShortcutPath) {
                Remove-Item -LiteralPath $script:StartupShortcutPath -Force -ErrorAction Stop
            }
            Show-Balloon (T "AutostartTitle") (T "AutostartOff") ([System.Windows.Forms.ToolTipIcon]::Info)
        }
        return $true
    } catch {
        Write-AppLog 'Autostart' $_
        Show-Balloon (T "AutostartTitle") (T "AutostartErr" @($_.Exception.Message)) ([System.Windows.Forms.ToolTipIcon]::Error)
        return $false
    }
}

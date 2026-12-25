# --- Application state (defaults; no side effects, so tests can load this file) ---
$script:AppVersion          = "3.0.0"
$script:DefaultGitHubRepo   = "odyn1982/ADB-MONITOR"
$script:DefaultUadListUrl   = "https://raw.githubusercontent.com/Universal-Debloater-Alliance/universal-android-debloater-next-generation/main/resources/assets/uad_lists.json"
$script:IsPortable          = (Test-Path -LiteralPath (Join-Path $PSScriptRoot "Start_ADB_Monitor.bat"))
$script:StartupShortcutPath = Join-Path ([Environment]::GetFolderPath("Startup")) "ADB Monitor.lnk"

# Settings (adb_monitor_config.txt)
$script:ChargeLimit         = 0
$script:ChargeLimitSaved    = $false
$script:ChargeHintShown     = $false
$script:AutoChargeCutoff    = $false
$script:ChargeLimitPopup    = $true
$script:ChargeCutoffHook    = ""
$script:AutoReconnectBridge = $false
$script:ShizukuCommand      = ""
$script:PorterCommand       = ""
$script:GitHubRepo          = $script:DefaultGitHubRepo
$script:UseToasts           = $true
$script:CrashWatchEnabled   = $false
$script:PlugType            = "None"
$script:PlugHost            = ""
$script:PlugEntity          = ""
$script:PlugTokenEnc        = ""
$script:PlugOrigin          = ""
$script:PlugAutoOn          = $true
$script:UadListUrl          = $script:DefaultUadListUrl
$script:UpdateCheckMode     = "ask"
$script:LastUpdateCheck     = [DateTime]::MinValue
$script:UpdateInfo          = $null
$script:AppStarted          = Get-Date
$script:ClassicMenu         = $false
$script:ShowAdvanced        = $false
$script:ResultsDir          = ""
$script:ConfigDamaged       = $false
$script:FirstRun            = $false

# Tools
$script:AdbPath             = $null
$script:ScrcpyPath          = $null
$script:FfmpegPath          = $null
$script:Aapt2Path           = $null
$script:BundletoolPath      = $null
$script:JavaPath            = $null
$script:GnirehtetPath       = $null
$script:ScrcpyVersion       = $null
$script:ScrcpyVersionFor    = $null

# Device
$script:LastState           = "init"
$script:ActiveSerial        = $null
$script:ActiveModel         = ""
$script:PreferredSerial     = ""
$script:ConnectedDevices    = @()
$script:UsbSerial           = $null
$script:UsbPhoneName        = $null
$script:UsbCheckCounter     = 0
$script:Generation          = 0
$script:DeviceCaps          = $null
$script:CapsSerial          = ""
$script:CapsAttempts        = 0
$script:StatusText          = ""
$script:StatusForce         = $false
$script:ConnectNotice       = $false
$script:IsUpdating          = $false

# ADB health
$script:ProbeFailures       = 0
$script:AdbRestarts         = 0
$script:AdbNextRestart      = [DateTime]::MinValue
$script:AdbProblem          = ""
$script:OfflineReads        = 0
$script:ReselectPhone       = $false
$script:LastAdbTimeout      = $null
$script:LastProbeResult     = ""
$script:LastErrorShown      = [DateTime]::MinValue
$script:RecentErrors        = New-Object System.Collections.Queue

# Battery and charging
$script:BatteryText         = ""
$script:BatteryDetailText   = ""
$script:BatteryIsCharging   = $false
$script:LastBatInfo         = $null
$script:LastBatteryCheck    = [DateTime]::MinValue
$script:ChargeLimitNotified = $false
$script:ChargeCutTime       = $null
$script:ResumeError         = ""
$script:ChargeCutoffActive  = $false
$script:ChargeCutoffSerial  = $null
$script:ChargeCutoffReconnect = $false
$script:Recovery            = @{}
$script:RecoveryBlocked     = $false
$script:ResumeAttempts      = 0
$script:ResumeNextTry       = [DateTime]::MinValue
$script:ResumeLastNotice    = [DateTime]::MinValue

# Shizuku / Porter
$script:LastBridgeStatus    = $null
$script:BridgeStatusText    = ""

# Long-running processes
$script:LogcatProcess       = $null
$script:LogcatRawFile       = $null
$script:LogcatErrFile       = $null
$script:LogcatFinalFile     = $null
$script:LogcatHeaderText    = $null
$script:LogcatStarted       = $null
$script:ScreenRecProcess    = $null
$script:ScreenRecRemotePath = $null
$script:ScreenRecLocalPath  = $null
$script:ScreenRecSerial     = $null
$script:ScreenRecStarted    = $null
$script:GnirehtetProcess    = $null
$script:GnirehtetSerial     = $null
$script:GnirehtetStarted    = $null
$script:ToolRuns            = New-Object System.Collections.Generic.List[object]
$script:OtgProcess          = $null
$script:TrackerProc         = $null
$script:TrackerOut          = $null
$script:TrackerErr          = $null
$script:TrackerLen          = -1
$script:TrackerProven       = $false
$script:TrackerLastStart    = [DateTime]::MinValue
$script:CrashProc           = $null
$script:CrashOut            = $null
$script:CrashErr            = $null
$script:CrashOffset         = 0
$script:CrashSerial         = $null
$script:CrashStart          = [DateTime]::MinValue
$script:CrashLastStart      = [DateTime]::MinValue
$script:CrashLastData       = [DateTime]::MinValue
$script:CrashBuffer         = ""
$script:CrashLastByPkg      = @{}

# Background work
$script:BgTasks             = New-Object System.Collections.Generic.List[object]
$script:AsyncCalls          = New-Object System.Collections.Generic.List[object]
$script:AsyncTimer          = $null
$script:HttpClient          = $null
$script:RecentJobs          = New-Object System.Collections.Queue
$script:BgTimer             = $null
$script:BgPolling           = $false
$script:SelfUpdateRunning   = $false
$script:ExitRequested       = $false
$script:SessionEnding       = $false
$script:CloseWhenDone       = $false

# User interface
$script:Theme               = $null
$script:UiBusy              = $false
$script:UiCancelled         = $false
$script:UiOperation         = ""
$script:DialogDepth         = 0
$script:DialogSerial        = $null
$script:PanelForm           = $null
$script:DropForm            = $null
$script:PendingDrops        = New-Object System.Collections.Queue
$script:DropBusy            = $false
$script:UadList             = $null
$script:AppLabels           = @{}
$script:ToastAppId          = "ADBMonitor.Tray"
$script:ToastAppIdInUse     = $null
$script:ToastReady          = $null
$script:ToastFailCount      = 0
$script:PathSaved           = $false
$script:ConfigSaved         = $false
$script:SaveWarningShown    = $false

# Default language from Windows UI culture (auto PL or EN)
$uiTwoLetter = [System.Globalization.CultureInfo]::CurrentUICulture.TwoLetterISOLanguageName.ToUpper()
$script:Lang = if ($uiTwoLetter -eq "PL") { "PL" } else { "EN" }

# --- Where settings, logs and tool paths are kept ---
$script:DataFileNames = @(
    'adb_monitor_config.txt', 'adb_path.txt', 'scrcpy_path.txt', 'ffmpeg_path.txt',
    'aapt2_path.txt', 'bundletool_path.txt', 'gnirehtet_path.txt', 'charging-recovery.json'
)

function Test-DirectoryWritable([string]$dir) {
    try {
        $probe = Join-Path $dir (".adb_monitor_write_" + [guid]::NewGuid().ToString('N'))
        [System.IO.File]::WriteAllText($probe, "x")
        [System.IO.File]::Delete($probe)
        return $true
    } catch { return $false }
}

function Get-DefaultDataDir([string]$programDir, [bool]$portable) {
    # Portable copy: settings travel with the program. Installed copy: the Windows user profile,
    # so an update or a read-only program folder never touches the settings.
    if ($portable -and (Test-DirectoryWritable $programDir)) { return $programDir }
    return (Join-Path $env:LOCALAPPDATA "ADB Monitor")
}

function Move-LegacySettings([string]$fromDir, [string]$toDir) {
    # One-time copy of settings kept next to the program by versions up to 2.8.0
    if ($fromDir -eq $toDir) { return 0 }
    if (Test-Path -LiteralPath (Join-Path $toDir 'adb_monitor_config.txt')) { return 0 }
    $copied = 0
    foreach ($name in $script:DataFileNames) {
        $old = Join-Path $fromDir $name
        $new = Join-Path $toDir $name
        if ((Test-Path -LiteralPath $old) -and -not (Test-Path -LiteralPath $new)) {
            [System.IO.File]::Copy($old, $new)
            $copied++
            # A note about switched-off charging may exist only once: the uninstaller looks for it in both folders.
            if ($name -eq 'charging-recovery.json') { [System.IO.File]::Delete($old) }
        }
    }
    return $copied
}

function Initialize-DataDir([string]$programDir, [bool]$portable) {
    $dir = Get-DefaultDataDir $programDir $portable
    if (-not (Test-Path -LiteralPath $dir)) { New-Item -ItemType Directory -Path $dir -Force | Out-Null }
    $script:AppDataDir           = $dir
    $script:MonitorConfigFile    = Join-Path $dir "adb_monitor_config.txt"
    $script:AdbConfigFile        = Join-Path $dir "adb_path.txt"
    $script:ScrcpyConfigFile     = Join-Path $dir "scrcpy_path.txt"
    $script:FfmpegConfigFile     = Join-Path $dir "ffmpeg_path.txt"
    $script:Aapt2ConfigFile      = Join-Path $dir "aapt2_path.txt"
    $script:BundletoolConfigFile = Join-Path $dir "bundletool_path.txt"
    $script:GnirehtetConfigFile  = Join-Path $dir "gnirehtet_path.txt"
    $script:RecoveryFile         = Join-Path $dir 'charging-recovery.json'
    $script:MigratedSettings     = 0
    try { $script:MigratedSettings = Move-LegacySettings $programDir $dir }
    catch { Write-AppLog 'Settings migration' $_ }
}

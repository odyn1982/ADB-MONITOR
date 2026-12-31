# ============================================================
# ADB Monitor v3.0.1 (PL / EN) - Full Edition
# ============================================================
# adb_monitor.ps1 is merged from the src\ folder by build\Merge-Source.ps1.
# Change the files in src\, not the merged script.
param(
    [string]$Language = "",
    [string]$UpdateReady = ""
)

Add-Type -AssemblyName System.Windows.Forms, System.Drawing, System.Net.Http
Add-Type -Namespace AdbMonitor -Name Native -MemberDefinition @'
[System.Runtime.InteropServices.DllImport("user32.dll")]
public static extern bool SetProcessDPIAware();
[System.Runtime.InteropServices.DllImport("user32.dll", SetLastError = true)]
public static extern bool DestroyIcon(System.IntPtr hIcon);
[System.Runtime.InteropServices.DllImport("user32.dll")]
public static extern bool SetForegroundWindow(System.IntPtr hWnd);
[System.Runtime.InteropServices.DllImport("user32.dll")]
public static extern bool ShowWindow(System.IntPtr hWnd, int command);
'@
# Must run before the first window: otherwise Windows stretches (blurs) every window at 125%+.
[void][AdbMonitor.Native]::SetProcessDPIAware()
[Windows.Forms.Application]::EnableVisualStyles()

# Prevent running multiple instances simultaneously
# Local\ = per Windows session (a second logged-on user can run their own copy).
# After a self-update the previous instance may still be shutting down: wait briefly instead of exiting at once.
$createdNew = $false
$mutex = New-Object System.Threading.Mutex($true, "Local\ADBMonitorTrayApp", [ref]$createdNew)
if (-not $createdNew) {
    $gotMutex = $false
    try { $gotMutex = $mutex.WaitOne(5000) } catch [System.Threading.AbandonedMutexException] { $gotMutex = $true }
    if (-not $gotMutex) { $mutex.Dispose(); exit }
}

# --- Application state (defaults; no side effects, so tests can load this file) ---
$script:AppVersion          = "3.0.1"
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
$script:TcpEndpoint         = ''
$script:TcpOwner            = ''
$script:RememberUsb         = $false
$script:SavedUsbSerial      = ''
$script:BridgeRetry         = $null
$script:ReadingApps         = $null
$script:StoppingShells      = New-Object System.Collections.Generic.List[object]
$script:JobSerial           = ''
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

function Merge-RecoveryNotes([string]$fromDir, [string]$toDir) {
    $old = Join-Path $fromDir 'charging-recovery.json'
    $new = Join-Path $toDir 'charging-recovery.json'
    if ($old -eq $new -or -not [IO.File]::Exists($old)) { return 0 }
    $entries = [ordered]@{}
    $before = @{}
    foreach ($path in $new, $old) {
        if (-not [IO.File]::Exists($path)) { continue }
        $raw = [IO.File]::ReadAllText($path).Trim()
        $before[$path] = $raw
        if (-not $raw.StartsWith('[') -or -not $raw.EndsWith(']')) { throw "Invalid charging-recovery.json ($path)" }
        $data = ConvertFrom-Json -InputObject $raw -ErrorAction Stop
        foreach ($entry in $data) {
            $id = [string]$entry.Serial
            if (-not $id -or $entry.Kind -notin 'root','plug') { throw "Invalid charging-recovery.json ($path)" }
            if ($entries.Contains($id)) {
                if ((ConvertTo-Json $entries[$id] -Compress -Depth 10) -cne (ConvertTo-Json $entry -Compress -Depth 10)) {
                    throw "Conflicting charging-recovery.json ($old, $new)"
                }
            } else { $entries[$id] = $entry }
        }
    }
    $payload = ConvertTo-Json -InputObject @($entries.Values) -Compress -Depth 10
    $tmp = "$new.$([guid]::NewGuid().ToString('N')).tmp"
    try {
        [IO.File]::WriteAllText($tmp, $payload, [Text.UTF8Encoding]::new($true))
        if ($before.ContainsKey($new)) {
            if ([IO.File]::ReadAllText($new).Trim() -cne $before[$new]) { throw "Changed: $new" }
            [IO.File]::Replace($tmp, $new, "$tmp.bak")
        } else { [IO.File]::Move($tmp,$new) }
        if ([IO.File]::ReadAllText($new) -cne $payload -or [IO.File]::ReadAllText($old).Trim() -cne $before[$old]) {
            throw "Check charging-recovery.json ($old, $new)"
        }
        [IO.File]::Delete($old)
        [IO.File]::Delete("$tmp.bak")
        return 1
    } finally { [IO.File]::Delete($tmp) }
}

function Move-LegacySettings([string]$fromDir, [string]$toDir) {
    if ($fromDir -eq $toDir) { return 0 }
    $copied = Merge-RecoveryNotes $fromDir $toDir
    foreach ($name in $script:DataFileNames) {
        if ($name -eq 'charging-recovery.json') { continue }
        $old = Join-Path $fromDir $name
        $new = Join-Path $toDir $name
        if ([IO.File]::Exists($old) -and -not [IO.File]::Exists($new)) {
            [IO.File]::Copy($old, $new)
            $copied++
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
    $script:MigrationFailed     = $false
    try { $script:MigratedSettings = Move-LegacySettings $programDir $dir }
    catch { $script:MigrationFailed = $true; $script:RecoveryBlocked = $true; Write-AppLog 'Settings migration' $_ }
}

# --- Texts, log, safe writes and small helpers used everywhere ---
function T([string]$key, [object[]]$fmtArgs = $null) {
    $dict = if ($script:Strings.ContainsKey($script:Lang)) { $script:Strings[$script:Lang] } else { $script:Strings["EN"] }
    $txt = if ($dict.ContainsKey($key)) { $dict[$key] } elseif ($script:Strings["EN"].ContainsKey($key)) { $script:Strings["EN"][$key] } else { $key }
    # Compare with $null: in PowerShell 5.1 a one-element array holding 0 or "" is "false".
    if ($null -ne $fmtArgs -and $fmtArgs.Count -gt 0) {
        try { return ([string]::Format($txt, $fmtArgs)) } catch { return $txt }
    }
    return $txt
}

function Get-AppLogPath {
    return (Join-Path $script:AppDataDir "adb_monitor_debug.log")
}

function Add-RecentError([string]$message, $exception, [int]$line) {
    # Kept for the shareable report: only the error type and place, never paths, names or serial numbers.
    if ($script:RecentErrors -isnot [System.Collections.Queue]) { return }
    $place = if ($message -match '^[A-Za-z][A-Za-z0-9 -]{0,40}$') { $message } else { 'other' }
    $type = if ($exception -is [System.Exception]) { $exception.GetType().Name } else { 'message' }
    $at = if ($line -gt 0) { " line $line" } else { "" }
    $script:RecentErrors.Enqueue(("{0:yyyy-MM-dd HH:mm:ss}  {1}: {2}{3}" -f (Get-Date), $place, $type, $at))
    while ($script:RecentErrors.Count -gt 10) { [void]$script:RecentErrors.Dequeue() }
}

function Write-AppLog([string]$message, $errorRecord = $null) {
    try {
        $path = Get-AppLogPath
        $fi = New-Object System.IO.FileInfo($path)
        if ($fi.Exists -and $fi.Length -gt 1MB) {
            $old = "$path.1"
            if (Test-Path -LiteralPath $old) { Remove-Item -LiteralPath $old -Force -ErrorAction SilentlyContinue }
            Move-Item -LiteralPath $path -Destination $old -Force -ErrorAction SilentlyContinue
        }
        $line = (Get-Date).ToString("yyyy-MM-dd HH:mm:ss") + " " + $message
        if ($null -ne $errorRecord) {
            $isRecord = $errorRecord -is [System.Management.Automation.ErrorRecord]
            $ex = if ($isRecord) { $errorRecord.Exception } else { $errorRecord }
            $lineNo = if ($isRecord -and $errorRecord.InvocationInfo) { $errorRecord.InvocationInfo.ScriptLineNumber } else { 0 }
            if ($ex -is [System.Exception]) { $line += " | " + $ex.GetType().Name + ": " + $ex.Message } else { $line += " | " + [string]$ex }
            if ($lineNo) { $line += " (line $lineNo)" }
            Add-RecentError $message $ex $lineNo
        }
        [System.IO.File]::AppendAllText($path, $line + "`r`n", (New-Object System.Text.UTF8Encoding($false)))
    } catch { return }   # logging must never break the operation it describes
}

function Write-UnexpectedError($exception) {
    # An error that no button or timer expected: kept in the log, shown once per 10 minutes.
    $record = if ($exception -is [System.Management.Automation.RuntimeException]) { $exception.ErrorRecord } else { $null }
    Write-AppLog 'Unexpected error' $(if ($record) { $record } else { $exception })
    if (((Get-Date) - $script:LastErrorShown).TotalMinutes -lt 10) { return }
    $script:LastErrorShown = Get-Date
    Show-Balloon 'ADB Monitor' (T 'UnexpectedErr') ([System.Windows.Forms.ToolTipIcon]::Warning)
}

function Write-AtomicText([string]$path,[string]$value) {
    $tmp = "$path.$([guid]::NewGuid().ToString('N')).tmp"
    try {
        [IO.File]::WriteAllText($tmp,$value,[Text.UTF8Encoding]::new($true))
        if ([IO.File]::Exists($path)) {
            [IO.File]::Replace($tmp,$path,"$tmp.bak")
            try { [IO.File]::Delete("$tmp.bak") } catch { Write-AppLog 'Remove config backup' $_ }
        }
        else { [IO.File]::Move($tmp,$path) }
    } finally { if ([IO.File]::Exists($tmp)) { [IO.File]::Delete($tmp) } }
}

function Remove-FileQuiet([string[]]$paths) {
    foreach ($p in $paths) {
        if ($p -and (Test-Path -LiteralPath $p)) { Remove-Item -LiteralPath $p -Force -ErrorAction SilentlyContinue }
    }
}

function Format-ShortText([string]$text, [int]$max = 160) {
    $one = ($text -replace '\s+', ' ').Trim()
    if ($one.Length -gt $max) { return $one.Substring(0, $max) + "..." }
    return $one
}

function Test-ProfileTarget([string]$serial) {
    if ($serial -and $serial -ceq $script:ActiveSerial) {
        $profileResult = Invoke-AdbUtf8 "-s `"$serial`" shell am get-current-user" 4000
        if ($profileResult.Success -and $profileResult.Output.Trim() -eq '0') { return $true }
    }
    Show-Balloon 'ADB Monitor' (T 'ProfileRequired') ([Windows.Forms.ToolTipIcon]::Warning)
    return $false
}

function Test-PairAddress([string]$address) {
    if ($address -notmatch '^(\d+\.\d+\.\d+\.\d+):(\d{1,5})$') { return $false }
    $ip = $null
    return ([int]$matches[2] -gt 0 -and [int]$matches[2] -le 65535 -and [Net.IPAddress]::TryParse($matches[1],[ref]$ip))
}

function Test-AdbSuccess($result) {
    # Android often prints a refusal and still ends with code 0, e.g. "java.lang.SecurityException: Permission Denial".
    return ($result.Success -and ($result.Output + " " + $result.Error) -notmatch '(?i)exception|\b(error|denied|denial|failure|timeout|failed|unknown)\b')
}

function Show-CommandResult([bool]$ok,[string]$title,[string]$done) {
    if ($ok) { Show-Balloon $title $done ([Windows.Forms.ToolTipIcon]::Info) }
    else { Show-Balloon $title (T 'NotVerified') ([Windows.Forms.ToolTipIcon]::Warning) }
}

# Every command that needs a phone starts with this check. Returns the serial or $null.
function Get-RequiredSerial([string]$title) {
    if ($script:ActiveSerial) { return $script:ActiveSerial }
    Show-Balloon $title (T "NoAdbConnected") ([System.Windows.Forms.ToolTipIcon]::Warning)
    return $null
}

function ConvertTo-WinCrtDoubleQuoted([string]$text, [bool]$followedByDoubleQuote = $true) {
    if ($null -eq $text) { return "" }
    $sb = New-Object System.Text.StringBuilder
    $bs = 0
    foreach ($ch in $text.ToCharArray()) {
        if ($ch -eq '\') {
            $bs++
            [void]$sb.Append('\')
        } elseif ($ch -eq '"') {
            if ($bs -gt 0) { [void]$sb.Append(('\' * $bs)) }
            $bs = 0
            [void]$sb.Append('\"')
        } else {
            $bs = 0
            [void]$sb.Append($ch)
        }
    }
    if ($followedByDoubleQuote -and $bs -gt 0) { [void]$sb.Append(('\' * $bs)) }
    return $sb.ToString()
}

function ConvertTo-AsciiTranslit([string]$text) {
    if (-not $text) { return "" }
    # Explicit Polish/Central-European characters that FormD does not decompose
    $map = @{
        [char]0x0142 = 'l'; [char]0x0141 = 'L'
        [char]0x00DF = 'ss'
        [char]0x2013 = '-'; [char]0x2014 = '-'
        [char]0x201C = '"'; [char]0x201D = '"'; [char]0x201E = '"'
        [char]0x2018 = "'"; [char]0x2019 = "'"
    }
    $pre = New-Object System.Text.StringBuilder
    foreach ($ch in $text.ToCharArray()) {
        if ($map.ContainsKey($ch)) { [void]$pre.Append($map[$ch]) }
        else { [void]$pre.Append($ch) }
    }
    $norm = $pre.ToString().Normalize([System.Text.NormalizationForm]::FormD)
    $out = New-Object System.Text.StringBuilder
    foreach ($ch in $norm.ToCharArray()) {
        $cat = [System.Globalization.CharUnicodeInfo]::GetUnicodeCategory($ch)
        if ($cat -eq [System.Globalization.UnicodeCategory]::NonSpacingMark) { continue }
        $code = [int]$ch
        if ($code -ge 32 -and $code -le 126) { [void]$out.Append($ch) }
    }
    return $out.ToString()
}

# --- Localization Dictionary (PL / EN) ---
$script:Strings = @{
    PL = @{
        RememberUsb              = "Zapamiętaj ręcznie wybrany telefon USB"
        VerifyTarget             = "Sprawdzam połączenie z {0}. Polecenia telefonu są wstrzymane."
        ReadInterrupted          = "Odczyt przerwany. Odśwież dane."
        ClearCacheAsk            = "{0} [{1}] — Android może usunąć pamięć podręczną wielu aplikacji. Kontynuować?"
        ApkUnverified            = "Nie udało się potwierdzić zgodności lub wersji. Mimo to zainstalować {0} na {1}?"
        ChangesInterrupted       = "Potwierdzone zmiany: {0} z {1}. Operacja przerwana. Odczytaj uprawnienia ponownie."
        ResultsUnavailable       = "Folder {0} jest niedostępny. Zapis wstrzymany. Sprawdź dysk lub wybierz inny folder w ustawieniach."
        WifiUnconfirmed          = "Nie potwierdzono powrotu do USB. Podłącz telefon kablem i sprawdź stan debugowania."
        WifiRisk                 = "Włączenie ADB przez port 5555 może udostępnić debugowanie w sieci lokalnej. Kontynuować na {0} tylko w zaufanej sieci?"
        UpdateInterrupted        = "Aktualizacja została przerwana. Przed ponowieniem sprawdź kopię wskazaną w pliku .adb-monitor-update w folderze programu."
        PlugNotVerified          = "Odebrano odpowiedź, ale stan gniazdka jest niepotwierdzony. Sprawdź zasilanie."
        LinkStopUnknown          = "Nie potwierdzono zatrzymania na telefonie. Sprawdź stan połączenia."
        WifiRecovered            = "Nie udało się potwierdzić powrotu {0} do USB. Czy ręcznie sprawdzono i wyłączono port 5555 na tamtym telefonie? Potwierdzenie usunie przypomnienie."
        ProfileRequired          = "Wybierz właściwe urządzenie i przełącz Androida na profil właściciela (user 0)."
        NotVerified              = "Telefon nie potwierdził polecenia. Sprawdź jego stan i spróbuj ponownie."
        SessionOnly              = "Nie udało się zapisać ustawień w {0}. Zmiany znikną po zamknięciu programu."
        BusyJobs                 = "Trwa: {0}. Możesz poczekać albo przerwać to w panelu zadań."
        RestorePending           = "Ładowanie tego telefonu zostało wcześniej odcięte. Sprawdź zasilanie i wybierz: panel ▸ Bateria ▸ Wznów ładowanie."
        RestorePlugOther         = "Gniazdko z ładowarką jest wyłączone od osiągnięcia limitu, a telefon {0} nie jest połączony. Aby je włączyć, wybierz: panel ▸ Bateria ▸ Wznów ładowanie."
        RestoreRootOther         = "Ładowanie telefonu {0} jest odcięte, a telefon nie jest połączony. Podłącz go i wybierz: panel ▸ Bateria ▸ Wznów ładowanie."
        RecoveryDamaged          = "Nie można odczytać zapisu o odciętym ładowaniu, więc nowe odcięcia są wstrzymane. Sprawdź, czy telefon się ładuje, i wybierz: panel ▸ Bateria ▸ Wznów ładowanie."
        ResumePlugFailed         = "Nie udało się włączyć gniazdka {0} ({2}). Włącz je ręcznie albo sprawdź sieć i spróbuj ponownie.`r`n`r`nJeśli telefon {1} już się ładuje, możesz usunąć ten zapis."
        ResumeRootFailed         = "Telefon {0} nie potwierdził włączenia ładowania. Sprawdź połączenie i zgodę na root. Pomaga też ponowne uruchomienie telefonu.`r`n`r`nJeśli telefon już się ładuje, możesz usunąć ten zapis."
        ResumeRootAway           = "Ładowanie telefonu {0} jest odcięte. Podłącz ten telefon i spróbuj ponownie.`r`n`r`nJeśli telefon ładuje się normalnie, możesz usunąć ten zapis."
        ResumeRetry              = "Spróbuj ponownie"
        ResumeForget             = "Ładuje się — usuń zapis"
        PlugChanged              = "w ustawieniach jest teraz inne gniazdko"
        ExitPlugOff              = "Gniazdko z ładowarką telefonu {0} jest nadal wyłączone. Włącz je ręcznie. Program spróbuje ponownie po następnym uruchomieniu."
        ExitRootOff              = "Ładowanie telefonu {0} jest nadal odcięte. Uruchom ponownie telefon albo podłącz go po następnym uruchomieniu programu."
        CutReasonNoEffect        = "telefon ładuje się mimo odcięcia"
        RecCutShort              = "Nagrywanie trzeba było przerwać siłą. Sprawdź, czy plik się odtwarza."
        WaitUnpack               = "Rozpakowuję aplikację…"
        PickFiles                = "Wybierz pliki…"
        MtpChoice                = "Który telefon otworzyć?"
        ConnectRetry             = "Sparowano. Połączenie z {0} nie powiodło się. Sprawdź port połączenia."
        RecoveryLog              = "Błąd zapisu. Sprawdź źródło nagrania w {0}."
        SaveReport               = "Zapisać ten raport?"
        ArchiveLimit             = "Nieprawidłowa lub zbyt duża paczka."
        ConfirmInstall           = "Zainstalować {0} na {1}? Nie udało się sprawdzić, czy aplikacja pasuje do telefonu."
        ConfirmSplit             = "Te pliki to części jednej aplikacji. Zainstalować je razem?"
        DropSummary              = "Telefon: {0}`r`nAplikacje do instalacji: {1}`r`nInne pliki: {2} (trafią do folderu Download). Kopiowanie zastąpi pliki o tych samych nazwach. Istniejące foldery pozostaną bez zmian."
        ConfirmCopy              = "Skopiować na {1}?`r`nLiczba plików: {0}. Trafią do folderu Download. Pliki o tych samych nazwach zostaną zastąpione."
        ProcessDone              = "Proces zakończony"
        PinnedMissing            = "Nie widzę wybranego telefonu {0}"
        MenuJobs                 = "&Zadania i historia…"
        MenuMirror               = "Pokaż ekran telefonu"
        JobCancel                = "P&rzerwij"
        JobEmpty                 = "Nic nie jest w toku"
        Waiting                  = "Oczekiwanie na odpowiedź…"
        DefaultPhone             = "Smartfon Android"
        BtnSave                  = "Zapisz"
        BtnCancel                = "Anuluj"
        BtnClose                 = "Zamknij"
        BtnCopy                  = "Kopiuj do schowka"
        BtnRefresh               = "Odśwież"
        SelectAdbTitle           = "Wskaż plik adb.exe"
        SelectAdbFilter          = "ADB (adb.exe)|adb.exe|Wszystkie pliki (*.*)|*.*"
        SelectScrcpyTitle        = "Wskaż plik scrcpy.exe"
        SelectScrcpyFilter       = "scrcpy (scrcpy.exe)|scrcpy.exe|Wszystkie pliki (*.*)|*.*"
        BatNoData                = "Bateria: brak danych"
        BatPrefix                = "Bateria"
        BatChargingShort         = "(ładowanie)"
        BatCharging              = "Ładowanie"
        BatChargingFmt           = "Ładowanie: {0} / {1}"
        BatToFullFmt             = "Do pełna: {0}"
        BatFullShort             = "(pełna)"
        BatFull                  = "Pełna"
        BatDischargingFmt        = "Rozładowywanie: -{0} / -{1}"
        BatCutoffActive          = "ładowanie odcięte"
        BatResumedTitle          = "Ładowanie wznowione"
        BatResumedBody           = "Poziom spadł do {0}%, więc ładowanie znów działa (limit {1}%)."
        LimitReachedTitle        = "Limit ładowania {0}% osiągnięty!"
        LimitReachedRootBody     = "Bateria ma {0}%. Odcięto ładowanie sprzętowo (root)."
        LimitNoteHookRan         = "`r`n`r`nUruchomiono własną komendę PC odcięcia ładowania."
        LimitReachedWarnTitle    = "Limit ładowania {0}% osiągnięty! ({1}%)"
        LimitReachedWarnBody     = "Odłącz kabel USB, aby chronić baterię."
        LimitPopupTitle          = "ADB Monitor - Limit ładowania {0}%"
        LimitPopupBody           = "Bateria w telefonie {0} osiągnęła {1}% (ustawiony limit: {2}%).`r`nOdłącz teraz kabel USB, aby chronić baterię."
        BridgeNoAdb              = "Status: Brak połączenia ADB"
        BridgeRunning            = "Aktywny"
        BridgeStopped            = "Zatrzymany"
        BridgeNotInstalled       = "Brak"
        BridgeStatusFmt          = "Shizuku: {0} | Porter: {1} | SD Maid SE: {2}"
        CmdHintPorter            = "Skopiuj polecenie z aplikacji Porter: Start by connecting to a computer ▸ View command.`r`nPuste pole = program znajdzie je sam."
        CmdHintShizuku           = "Skopiuj polecenie z aplikacji Shizuku, np. adb shell /data/app/…/libshizuku.so.`r`nPuste pole = program znajdzie je sam."
        CmdDialogTitle           = "Komenda startowa: {0}"
        CmdSavedTitle            = "{0} - Zapisano komendę"
        CmdSavedBody             = "Zapamiętano własną komendę startową dla {0}."
        CmdAutoTitle             = "{0} - Auto-wykrywanie"
        CmdAutoBody              = "Wyczyszczono własną komendę. Skrypt będzie wykrywał ścieżkę {0} automatycznie."
        NoAdbConnected           = "Brak podłączonego telefonu przez ADB."
        AppNotInstalled          = "Aplikacja {0} nie jest zainstalowana na tym telefonie."
        BridgeNoCmdTitle         = "{0} - Brak komendy"
        BridgeNoCmdBody          = "Nie znaleziono polecenia startowego. Wklej je: panel ▸ ⋯ ▸ Shizuku / Porter ▸ Polecenie startowe {0}."
        BridgeStartedTitle       = "{0} uruchomiony!"
        BridgeStartedBody        = "Usługa {0} działa poprawnie przez ADB."
        BridgeNoResponse         = "telefon nie odpowiedział"
        BridgeNotDetectedTitle   = "{0} - Nie wykryto usługi"
        BridgeNotDetectedBody    = "Wykonano komendę, ale proces nie zgłosił się. Odpowiedź: {0}"
        BridgeReconnectedTitle   = "Połączono ponownie!"
        BridgeReconnectedBody    = "Automatycznie uruchomiono: {0}. ({1})"
        BridgeStatusBalloon      = "Status Shizuku / Porter / SD Maid SE"
        SdMaidNotInstalled       = "Aplikacja SD Maid SE (eu.darken.sdmse) nie jest zainstalowana na telefonie."
        SdMaidStartedBridge      = "Uruchomiono {0}. "
        SdMaidReadyTitle         = "SD Maid SE gotowy!"
        SdMaidReadyBody          = "{0}Przyznano uprawnienia ADB i uruchomiono SD Maid SE na telefonie."
        TrayStarting             = "ADB Monitor: uruchamianie…"
        MenuDevices              = "Aktywny telefon"
        MenuDevicesAuto          = "Wybieraj automatycznie (najpierw USB)"
        MenuDevicesNone          = "brak podłączonych telefonów"
        DeviceSwitchedTitle      = "Aktywny telefon"
        DeviceSwitchedBody       = "{0}"
        DeviceAutoBody           = "Telefon wybierany automatycznie, najpierw USB."
        MenuOpenPhone            = "Otwórz pamięć telefonu"
        MenuOpenCard             = "Otwórz kartę SD"
        MenuPhotos               = "Zdjęcia"
        MenuPhotoCard            = "Otwórz zdjęcia na karcie SD"
        MenuPhotoPhone           = "Otwórz zdjęcia w telefonie"
        MenuQuick                = "Komputer i telefon"
        MenuOpenUrlClip          = "Otwórz na telefonie link ze schowka"
        MenuTypeClip             = "Wpisz na telefonie tekst ze schowka"
        MenuPushFile             = "Wyślij pliki na telefon…"
        MenuScreenRec            = "Nagraj ekran telefonu (do 3 minut)"
        MenuScreenRecStop        = "Zatrzymaj nagrywanie ekranu"
        MenuWifi                 = "Połączenie Wi-Fi"
        MenuWifiConn             = "Przenieś z kabla na Wi-Fi"
        MenuWifiPair11           = "Sparuj kodem (Android 11 lub nowszy)…"
        MenuWifiDiscon           = "Rozłącz połączenia Wi-Fi"
        MenuTools                = "Narzędzia"
        MenuDeviceInfo           = "Informacje o telefonie…"
        MenuCmd                  = "Otwórz konsolę ADB"
        MenuScreenshot           = "Zrób zrzut ekranu"
        MenuApk                  = "Zainstaluj aplikację z pliku…"
        MenuScrcpy               = "Podgląd ekranu — inne tryby"
        MenuScrcpyOff            = "Z wygaszonym ekranem telefonu"
        MenuScrcpyWifi           = "Oszczędny, dla wolnego Wi-Fi"
        MenuScrcpyRec            = "Z nagrywaniem do pliku MP4 (bez limitu czasu)"
        MenuApps                 = "Aplikacje"
        MenuAppManager           = "Menedżer aplikacji…"

        MenuTrimCache            = "Wyczyść pamięć podręczną aplikacji"
        MenuForceStopFg          = "Zatrzymaj aplikację z ekranu telefonu"
        MenuLogs                 = "Logi i raporty"
        MenuLogcatNow            = "Zapisz cały log systemu"
        MenuLogcatErr            = "Zapisz tylko błędy i awarie"
        MenuLogcatLive           = "Zapisuj log na żywo"
        MenuLogcatStop           = "Zatrzymaj log na żywo i zapisz"
        MenuDmesg                = "Zapisz log jądra (dmesg)"
        MenuBugreport            = "Pełny raport telefonu (bugreport)"
        MenuOpenLogs             = "Otwórz folder z logami"
        MenuReboot               = "Ponowne uruchomienie telefonu"
        MenuRebNormal            = "Uruchom ponownie"
        MenuRebRecov             = "Uruchom w trybie recovery"
        MenuRebBoot              = "Uruchom w trybie bootloader / fastboot"
        MenuRebDown              = "Uruchom w trybie Download (Samsung)"
        MenuBattery              = "Bateria i ładowanie"
        MenuBatRefresh           = "Odczytaj stan baterii teraz"
        MenuChargeLimit          = "Limit ładowania"
        LimitOff                 = "Wyłączony"
        Limit80Rec               = "80% (zalecany)"
        MenuBatPopup             = "Pokazuj okno z alarmem przy limicie"
        MenuBatHook              = "Polecenie Windows przy limicie…"
        MenuBatCutoff            = "Odcinaj ładowanie w telefonie (tylko root)"
        MenuBatResume            = "Wznów ładowanie"
        MenuBridge               = "Shizuku / Porter / SD Maid SE"
        MenuBridgeCheck          = "Sprawdź i uruchom, jeśli trzeba"
        MenuStartShizuku         = "Uruchom Shizuku"
        MenuStartPorter          = "Uruchom Porter"
        MenuRunSdMaid            = "Przygotuj i uruchom SD Maid SE"
        MenuEditShizuku          = "Polecenie startowe Shizuku…"
        MenuEditPorter           = "Polecenie startowe Porter…"
        MenuBridgeAuto           = "Uruchamiaj Shizuku / Porter po podłączeniu telefonu"
        MenuCheckNow             = "Sprawdź teraz"
        MenuRestartAdb           = "Uruchom serwer ADB ponownie"
        MenuSettings             = "Ustawienia"
        MenuLanguage             = "Język / Language"
        MenuAutostart            = "Uruchamiaj z Windows"
        MenuCheckUpdates         = "Sprawdź aktualizacje…"
        MenuSetGitHubRepo        = "Źródło aktualizacji…"
        MenuPathAdb              = "Wskaż adb.exe…"
        MenuPathScrcpy           = "Wskaż scrcpy.exe…"
        MenuExit                 = "Za&kończ"
        MtpNoDcim                = "W `„{0}`” nie ma folderu DCIM. Otwieram folder główny."
        MtpNoStorage             = "{0} jest podłączony, ale nie pokazuje: {1}. Odblokuj ekran i wybierz w telefonie `„Przesyłanie plików`”."
        MtpNotFound              = "Komputer nie widzi pamięci telefonu. Podłącz kabel, odblokuj ekran i wybierz `„Przesyłanie plików`”."
        MtpError                 = "Nie udało się otworzyć pamięci telefonu: {0}"
        WifiNeedUsb              = "Podłącz telefon kablem i poczekaj na stan `„Połączono, USB`”. Potem spróbuj ponownie."
        WifiNoIp                 = "Nie wykryto adresu IP telefonu. Włącz Wi-Fi w telefonie (ta sama sieć co PC)."
        WifiConnTitle            = "Połączono przez Wi-Fi"
        WifiConnBody             = "Połączono z {0}:5555. Możesz teraz odpiąć kabel USB."
        WifiErrTitle             = "Połączenie przez Wi-Fi nie powiodło się"
        WifiErrBody              = "{0} nie odpowiada na porcie 5555. {1}"
        WifiDisconnBody          = "Połączenia Wi-Fi są zamknięte."
        PairDialogTitle          = "Sparuj telefon kodem"
        PairDialogInfo           = "W telefonie otwórz: Opcje programisty ▸ Debugowanie bezprzewodowe ▸ Sparuj urządzenie za pomocą kodu."
        PairLblAddr              = "Adres i port z okna z kodem, np. 192.168.1.50:37123"
        PairLblCode              = "Kod parowania (6 cyfr)"
        PairLblConn              = "Adres i port z głównego ekranu (opcjonalnie), np. 192.168.1.50:41235"
        PairBtnPair              = "&Sparuj"
        PairOkOnlyTitle          = "Sparowano"
        PairOkOnlyBody           = "Sparowano z {0}. Aby się połączyć, wybierz telefon na liście Wi-Fi."
        PairOkConnTitle          = "Sparowano i połączono"
        PairOkConnBody           = "Połączono z {0}."
        PairFailBody             = "Nie sparowano z {0}: {1}"
        CmdTitle                 = "Konsola ADB"
        ShotTitle                = "Zrzut ekranu"
        ShotDoneTitle            = "Zrzut ekranu gotowy"
        ShotDoneBody             = "{0} — zapisano i skopiowano do schowka."
        ShotErrTitle             = "Zrzut ekranu nie powstał"
        ShotErrEmpty             = "Telefon nie przysłał obrazu. Odblokuj ekran i spróbuj ponownie."
        ApkTitle                 = "Instalacja aplikacji"
        ApkDialogTitle           = "Wybierz plik APK do zainstalowania na telefonie"
        ApkDialogFilter          = "Pakiety Android (*.apk;*.apks;*.xapk;*.apkm;*.aab)|*.apk;*.apks;*.xapk;*.apkm;*.aab|Wszystkie pliki (*.*)|*.*"
        ApkInstalling            = "Instalowanie {0} na telefonie..."
        ApkDoneTitle             = "Aplikacja zainstalowana"
        ApkDoneBody              = "{0}"
        ApkErrTitle              = "Instalacja nie powiodła się"
        ApkErrBody               = "{0}: {1}"
        ScrcpyErrTitle           = "Podgląd ekranu"
        ScrcpyRecStartTitle      = "Nagrywanie scrcpy rozpoczęte"
        ScrcpyRecStartBody       = "Nagrywam do pliku {0}. Zamknij okno scrcpy, aby zakończyć."
        UrlTitle                 = "Link na telefon"
        UrlInvalid               = "W schowku PC nie ma poprawnego adresu URL (http:// lub https://)."
        UrlSent                  = "Otwarto na telefonie: {0}"
        UrlErr                   = "Nie udało się otworzyć linku: {0}"
        TextTitle                = "Tekst na telefon"
        TextEmpty                = "Schowek PC jest pusty lub nie zawiera tekstu."
        TextTooLong              = "Tekst w schowku jest bardzo długi ({0} znaków). Skopiuj krótszy fragment (maks. 500 znaków)."
        TextSent                 = "Wpisano tekst ze schowka ({0} zn.) w aktywne pole na telefonie."
        PushTitle                = "Wyślij plik na telefon"
        PushDialogTitle          = "Wybierz plik(i) do wysłania do /sdcard/Download"
        PushDialogFilter         = "Wszystkie pliki (*.*)|*.*"
        PushSending              = "Wysyłanie {0} plik(ów) na telefon..."
        PushDoneTitle            = "Pliki są na telefonie"
        PushDoneBody             = "Skopiowano {0} z {1} do folderu Download."
        PushErrTitle             = "Błąd wysyłania pliku"
        PushErrBody              = "Nie udało się wysłać pliku: {0}"
        RecTitle                 = "Nagrywanie ekranu"
        RecStartedTitle          = "Nagrywam ekran telefonu"
        RecStartedBody           = "Android nagrywa najwyżej 3 minuty. Wybierz `„Zatrzymaj nagrywanie`”, aby pobrać plik."
        RecStopping              = "Kończę nagranie i pobieram plik…"
        RecSavedTitle            = "Nagranie gotowe"
        RecSavedBody             = "{0} ({1})"
        RecErrTitle              = "Nagrywanie ekranu nie powiodło się"
        RecPullKept              = "Nie udało się pobrać nagrania ({0}). Plik pozostał na telefonie: {1}"
        BgBusyUpdate             = "Najpierw wznów ładowanie telefonu (panel ▸ Bateria)."
        UpdCopyFailed            = "Aktualizacja nie powiodła się. Sprawdź stan instalacji i kopię zapasową. {0}"
        DevInfoTitle             = "Informacje o urządzeniu"
        DevInfoFetching          = "Pobieranie informacji o telefonie..."
        DevInfoStorage           = "Pamięć wewnętrzna / Karta SD (df -h)"
        DevInfoScreen            = "Ekran (rozdzielczość / DPI)"
        DevInfoWifiIp            = "Adres IP Wi-Fi"
        DevInfoBattery           = "Bateria"
        DevInfoBridge            = "Shizuku / Porter / SD Maid SE"
        AppMgrTitle              = "Aplikacje"
        AppMgrFilterLbl          = "&Szukaj:"
        AppMgrCatUser            = "Użytkownika"
        AppMgrCatSystem          = "Systemowe"
        AppMgrCatDisabled        = "Wyłączone"
        AppMgrCatAll             = "Wszystkie zainstalowane"
        AppMgrCatUninstalled     = "Odinstalowane (do przywrócenia)"
        AppMgrBtnPull            = "&Eksportuj APK"
        AppMgrBtnForceStop       = "Za&trzymaj"
        AppMgrBtnClear           = "Wyczyść &dane…"
        AppMgrBtnDisable         = "&Wyłącz…"
        AppMgrBtnUninstall       = "Odi&nstaluj…"
        AppMgrBtnRestore         = "&Przywróć"
        AppMgrConfirmDisable     = "Wyłączyć aplikację {0}? Przywrócisz ją przyciskiem `„Przywróć`”."
        AppMgrConfirmUninstall   = "Odinstalować aplikację {0}? Dane zostaną na telefonie. Aplikację systemową przywrócisz w kategorii `„Odinstalowane`”."
        AppMgrConfirmClear       = "Usunąć WSZYSTKIE dane aplikacji {0}? Tego nie można cofnąć."
        AppMgrActionFail         = "{0} — nie udało się. {1}"
        AppMgrPulling            = "Pobieram APK: {0}"
        AppMgrPullDone           = "Zapisano APK ({0}) w {1}."
        AppMgrPullFail           = "Nie udało się pobrać APK: {0}"
        ApkFolderName            = "ADB_APK"
        TrimCacheTitle           = "Czyszczenie cache aplikacji"
        TrimCacheRunning         = "Wysyłanie polecenia czyszczenia pamięci podręcznej (pm trim-caches)..."
        TrimCacheDone            = "Zakończono czyszczenie cache aplikacji na telefonie."
        TrimCacheErr             = "Nie udało się wyczyścić cache: {0}"
        FgStopTitle              = "Zatrzymanie aplikacji"
        FgStopNotFound           = "Nie wiem, która aplikacja jest na ekranie. Odblokuj telefon i spróbuj ponownie."
        UpdTitle                 = "Aktualizacja ADB Monitor"
        UpdRepoDialogTitle       = "Repozytorium GitHub (aktualizacje)"
        UpdRepoDialogHint        = "Podaj nazwę repozytorium GitHub w formacie wlasciciel/repozytorium (domyślnie: odyn1982/ADB-MONITOR).`r`nZostaw puste, aby przywrócić domyślne repozytorium aktualizacji."
        UpdRepoSaved             = "Zapisano repozytorium GitHub: {0}"
        UpdRepoCleared           = "Przywrócono domyślne repozytorium GitHub: {0}"
        UpdChecking              = "Sprawdzanie najnowszej wersji w GitHub ({0})..."
        UpdUpToDate              = "Masz już najnowszą wersję ADB Monitor (v{0}).`r`nNajnowsze wydanie w GitHub ({1}): v{2}"
        UpdError                 = "Nie udało się sprawdzić aktualizacji dla {0}:`r`n{1}"
        RebootTitle              = "Restart telefonu"
        RebootConfirmBody        = "Czy na pewno chcesz uruchomić ponownie telefon ({0})?"
        RebootSent               = "Wysłano polecenie: {0}."
        LogFolderName            = "ADB_Logi"
        AdbTimeout               = "Przekroczono limit czasu ADB."
        HdrDate                  = "Data zapisu     "
        HdrDevice                = "Urządzenie      "
        HdrSerial                = "Serial ADB      "
        HdrAndroid               = "Android / SDK   "
        HdrSecPatch              = "Poprawki bezp.  "
        HdrBuild                 = "Build / ROM     "
        HdrFingerprint           = "Fingerprint     "
        HdrKernel                = "Kernel          "
        LogcatTitle              = "Dziennik logcat"
        LogcatLblErr             = "Logcat (błędy i awarie aplikacji)"
        LogcatLblAll             = "Logcat (pełny zapis)"
        LogcatFetching           = "Pobieranie dziennika z telefonu..."
        LogcatPrefixErr          = "Logcat_Bledy"
        LogcatErrTitle           = "Nie udało się zapisać logu"
        LogcatTimeout            = "Przekroczono czas oczekiwania na logcat z telefonu."
        LogcatEmpty              = "(Brak wpisów w buforze logcat)"
        LogcatSavedTitle         = "Log zapisany"
        LogcatSavedBody          = "{0} ({1}) w {2}."
        LiveLogTitle             = "Nagrywanie logcat"
        LiveLogHdr               = "Logcat na żywo (nagranie błędu)"
        LiveLogStartedTitle      = "Zapisuję log na żywo"
        LiveLogStartedBody       = "Odtwórz błąd na telefonie, a potem zatrzymaj zapis w panelu."
        LiveLogErrTitle          = "Nagrywanie logcat - Błąd"
        LiveLogStoppedTitle      = "Zapis logu przerwany"
        LiveLogStoppedBody       = "Zapisano dotychczasowy log ({0}, {1}) w {2}."
        LiveLogSavedTitle        = "Log na żywo zapisany"
        LiveLogSaveErrTitle      = "Nagrywanie logcat - Błąd zapisu"
        DmesgTitle               = "Log jądra (dmesg)"
        DmesgFetching            = "Pobieranie logu jądra z telefonu..."
        DmesgDeniedTitle         = "Log jądra (dmesg) - Brak uprawnień"
        DmesgDeniedBody          = "Log jądra wymaga roota. Bez roota zawiera go `„Pełny raport telefonu (bugreport)`”."
        DmesgHdr                 = "Log jądra systemu (dmesg)"
        DmesgSavedTitle          = "Log jądra zapisany"
        DmesgErrTitle            = "Log jądra (dmesg) - Błąd"
        BugTitle                 = "Raport telefonu"
        BugBusyBody              = "Raport już powstaje. Dam znać, gdy będzie gotowy."
        BugStartTitle            = "Zbieram raport telefonu"
        BugStartBody             = "To potrwa od 1 do 3 minut. Dam znać, gdy będzie gotowy."
        BugErrTitle              = "Raport bugreport.zip - Błąd"
        BugReadyTitle            = "Raport telefonu gotowy"
        BugReadyBody             = "{0} ({1}) zapisano w {2}."
        BugFailTitle             = "Raport telefonu nie powstał"
        BugFailDefault           = "Telefon nie przysłał raportu. Sprawdź połączenie."
        LogDirErrTitle           = "Folder z logami - Błąd"
        AdbRestartTray           = "Uruchamiam ponownie serwer ADB…"
        AdbRestartStatus         = "Uruchamiam ponownie serwer ADB…"
        AdbRestartDone           = "Serwer ADB działa."
        AdbHungTray              = "ADB nie odpowiada — uruchamiam ponownie"
        AdbHungBody              = "Serwer ADB przestał odpowiadać. Uruchamiam go ponownie."
        ConnTitle                = "Połączono, {0}"
        ConnBody                 = "{0}{1}"
        UnauthStatus             = "Potwierdź na telefonie"
        UnauthTitle              = "Potwierdź komputer na telefonie"
        UnauthBody               = "Odblokuj telefon i wybierz `„Zezwalaj`” w pytaniu o debugowanie USB."
        OfflineStatus            = "Telefon nie odpowiada"
        OfflineTitle             = "Telefon nie odpowiada"
        OfflineBody              = "Telefon {0} przestał odpowiadać. Usunąłem stare połączenie. Włącz Wi-Fi w telefonie i połącz ponownie."
        UsbNoAdbStatus           = "{0}: włącz debugowanie USB"
        UsbNoAdbTitle            = "{0} jest na kablu, ale ADB go nie widzi"
        UsbNoAdbBody             = "Włącz w telefonie `„Debugowanie USB`” (Ustawienia ▸ Opcje programisty) i podłącz kabel ponownie."
        NoPhoneStatus            = "Brak telefonu"
        DisconnTitle             = "Telefon odłączony"
        DisconnBody              = "Nie widzę żadnego telefonu."
        LimitTitle               = "Limit ładowania"
        LimitDisabledBody        = "Limit ładowania został wyłączony."
        LimitSetBody             = "Ustawiono limit ładowania na {0}%."
        PopupTitle               = "Alarm ładowania"
        PopupOnBody              = "Po osiągnięciu limitu pojawi się wyraźne okno alarmu z dźwiękiem."
        PopupOffBody             = "Wyłączono okno alarmu — pojawi się tylko dymek w zasobniku."
        HookDialogTitle          = "Polecenie Windows przy limicie"
        HookDialogHint           = "Polecenie (CMD), które program wykona po osiągnięciu limitu, np. wyłączenie gniazdka przez curl albo portu USB przez uhubctl. Puste pole = nic nie uruchamiaj."
        HookSavedBody            = "Zapisano komendę PC uruchamianą przy limicie ładowania."
        HookClearedBody          = "Wyłączono dodatkową komendę PC przy limicie."
        CutoffRootTitle          = "Odcięcie ładowania (tylko root)"
        CutoffOnBody             = "Włączono próbę odcięcia w telefonie (działa wyłącznie z rootem; bez roota zadziała alarm)."
        CutoffTitle              = "Odcięcie ładowania"
        CutoffOffBody            = "Wyłączono odcięcie w telefonie — przy limicie zadziała alarm."
        ResumeDoneTitle          = "Wznowiono ładowanie!"
        ResumeDoneBody           = "Przywrócono normalne ładowanie baterii na telefonie."
        BridgeAutoOn             = "Włączono automatyczne uruchamianie Shizuku/Porter po podłączeniu telefonu."
        BridgeAutoOff            = "Wyłączono automatyczne uruchamianie Shizuku/Porter."
        LangChangedTitle         = "Język"
        LangChangedBody          = "Program mówi teraz po polsku."
        AutostartTitle           = "Autostart Windows"
        AutostartOn              = "ADB Monitor będzie uruchamiać się automatycznie ze startem Windows."
        AutostartOff             = "Wyłączono automatyczne uruchamianie ADB Monitor z Windows."
        AutostartErr             = "Nie udało się zmienić ustawienia autostartu: {0}"
        CapsRootOk               = "Root: TAK ({0})"
        CapsRootDenied           = "Root: wykryto su (brak zgody)"
        CapsRootNo               = "Brak roota"
        CapsSummaryFmt           = "Android {0} (API {1}) · {2}"
        CapTagNoRoot             = "wym. root"
        CapTagAndroid5           = "wym. Android 5+"
        CapTagAndroid44          = "wym. Android 4.4+"
        CapTagSamsung            = "tylko Samsung"
        MenuFeatureCompat        = "Co działa na tym telefonie…"
        CompatTitle              = "Zgodność funkcji z podłączonym telefonem"
        CompatNoPhone            = "Brak podłączonego telefonu przez ADB — wyświetlam ogólne wymagania funkcji."
        CompatHeaderDevice       = "Telefon      : {0} ({1})"
        CompatHeaderAndroid      = "System       : Android {0} (API {1})"
        CompatHeaderRoot         = "Uprawnienia  : {0}"
        CompatStatusOk           = "[OK]          "
        CompatStatusNo           = "[NIEDOSTĘPNE] "
        CompatStatusNote         = "[UWAGA]       "
        CompatReqNoRoot          = "bez roota"
        CompatReqRoot            = "WYMAGANY ROOT"
        CompatAltDmesg           = "Bez roota: `„Pełny raport telefonu (bugreport)`” zawiera log jądra."
        CompatAltCutoff          = "Bez roota: użyj przypomnienia przy limicie albo gniazdka smart."
        CompatAltPair11          = "Starszy Android: podłącz kabel i wybierz `„Przenieś z kabla na Wi-Fi`”."
        CompatAltSamsung         = "Tryb Download (Odin) dotyczy wyłącznie telefonów Samsung."
        CompatAltSdMaid10        = "Na Android 10 (API 29) pomijane jest MANAGE_EXTERNAL_STORAGE (tylko Android 11+); reszta uprawnień działa."
        CompatAltShizuku10       = "Do Androida 10 Shizuku i Porter uruchamia się przez kabel USB; robi to ten program."
        CompatFeatBase           = "Podstawowe ADB (MTP, Zrzut ekranu, APK, URL, Tekst, Push)"
        CompatFeatWifiUsb        = "ADB po Wi-Fi z kabla USB (tcpip 5555)"
        CompatFeatPair11         = "Parowanie Wi-Fi bez kabla (adb pair)"
        CompatFeatBattery        = "Telemetria baterii (W, A, V, czas) + alarm limitu"
        CompatFeatCutoff         = "Sprzętowe odcięcie ładowania w telefonie (sysfs)"
        CompatFeatShizuku        = "Shizuku / Porter / SD Maid SE przez ADB"
        CompatFeatLogcat         = "Logcat (zrzut, błędy, nagrywanie na żywo)"
        CompatFeatBugreport      = "Pełny raport błędów (bugreport.zip z logiem jądra)"
        CompatFeatDmesg          = "Bezpośredni log jądra (dmesg)"
        CompatFeatScreenRec      = "Nagrywanie ekranu MP4 (screenrecord, do 3 min)"
        CompatFeatScrcpy         = "Podgląd i nagrywanie ekranu (scrcpy)"
        CompatFeatDebloat        = "Menedżer aplikacji (wyłączanie, eksport APK, zatrzymywanie)"
        CompatFeatRestore        = "Przywracanie odinstalowanych aplikacji (install-existing)"
        CompatFeatDownload       = "Restart do trybu Download (Odin)"
        DevInfoRoot              = "Root"
        PairWarnOldAndroid       = "Aktywny telefon ma Android {0} (API {1}). Kod parowania działa od Androida 11; starszy telefon przenieś z kabla na Wi-Fi."
        UpdNewAvailAuto          = "Dostępna jest wersja {0}. Ustawienia zostaną zachowane."
        UpdApplyingTitle         = "Instalowanie aktualizacji v{0}!"
        UpdApplyingBody          = "Pobrano v{0}. ADB Monitor za chwilę zrestartuje się w nowej wersji (ustawienia zachowane)."
        UpdAutoFail              = "Automatyczna aktualizacja nie powiodła się:`r`n{0}`r`n`r`nCzy otworzyć stronę pobierania na GitHubie w przeglądarce?"
        UpdNoScriptInZip         = "W pobranym archiwum ZIP nie znaleziono pliku adb_monitor.ps1."
        UpdInvalidFile           = "Pobrany plik jest za mały lub uszkodzony."
        CapTagAndroid7           = "wym. Android 7+"
        TextSentAscii            = "Wpisano tekst ze schowka ({0} zn.) na telefonie (zamieniono znaki spoza ASCII — ograniczenie ADB)."
        TextNoAsciiLeft          = "Tekst w schowku nie zawiera znaków możliwych do wpisania przez ADB (input text obsługuje tylko ASCII)."
        AppMgrRestoreAndroid8    = "Przywracanie odinstalowanych aplikacji działa od Androida 8."
        AutostartPortableWarn    = "ADB Monitor działa w trybie przenośnym (Portable, np. z pendrive'a).`r`nSkrót w Autostarcie Windows zapisze bieżącą literę dysku ({0}) i przestanie działać po wyjęciu pendrive'a lub zmianie jego litery.`r`n`r`nCzy mimo to chcesz włączyć Autostart Windows?"
        UpdNoReleases            = "Repozytorium {0} nie ma jeszcze opublikowanego wydania (GitHub Release).`r`nUwaga: wersje robocze (Draft) oraz Pre-release nie są traktowane jako najnowsze wydanie.`r`n`r`nCzy otworzyć stronę Releases na GitHubie w przeglądarce?"
        SelectFfmpegTitle        = "Wskaż plik ffmpeg.exe"
        SelectFfmpegFilter       = "FFmpeg (ffmpeg.exe)|ffmpeg.exe|Wszystkie pliki (*.*)|*.*"
        MenuPathFfmpeg           = "Wskaż ffmpeg.exe…"
        MenuOpenTools            = "Otwórz folder narzędzi"
        ToolsDirErrTitle         = "Folder narzędzi (tools\) - Błąd"
        MenuConvertVideo         = "Konwertuj wideo (ffmpeg: GIF / lekki MP4 / MP3)..."
        ConvTitle                = "Konwersja wideo (ffmpeg)"
        ConvPickTitle            = "Wybierz plik wideo do konwersji (np. nagranie ekranu)"
        ConvPickFilter           = "Pliki wideo (*.mp4;*.mkv;*.mov;*.webm;*.avi)|*.mp4;*.mkv;*.mov;*.webm;*.avi|Wszystkie pliki (*.*)|*.*"
        ConvPrompt               = "Wybierz format docelowy dla pliku: {0}"
        ConvOptMp4               = "Lekki MP4 (H.264, maks. 720p, CRF 26 — idealny na GitHub / Discord)"
        ConvOptGif               = "Animowany GIF (12 fps, szer. 480px, paleta kolorów)"
        ConvOptMp3               = "Tylko dźwięk MP3 (192 kbps)"
        ConvBtnStart             = "Konwertuj"
        ConvWorking              = "Konwertowanie {0} za pomocą ffmpeg (proszę czekać)..."
        ConvDoneTitle            = "Konwersja zakończona!"
        ConvDoneBody             = "Zapisano {0} ({1} -> {2})."
        ConvErrTitle             = "Konwersja wideo (ffmpeg) - Błąd"
        ConvErrMsg               = "Nie udało się przekonwertować pliku ({0})."
        ApkContainerEmpty        = "Archiwum {0} nie zawiera plików APK."
        ApkInfoTitle             = "Instalacja na: {0}"
        ApkInfoParts             = "części: {0}"
        ApkInfoTooNew            = "Potrzebny Android z SDK {0} lub nowszym, telefon ma SDK {1}"
        ApkInfoInstall           = "&Zainstaluj"
        ApkObbFail               = "{0}: aplikacja zainstalowana, ale nie wszystkie pliki OBB zostały skopiowane."
        BundletoolMissing        = "{0} wymaga programu bundletool i Javy (11 lub nowszej).`r`nUmieść bundletool-all-*.jar w folderze tools\bundletool albo wskaż go w Ustawienia ▸ Narzędzia."
        DropTitle                = "Upuść pliki na telefon"
        DropHint                 = "Przeciągnij tutaj pliki`r`nAPK, APKS, XAPK, APKM, AAB: instalacja`r`ninne pliki i foldery: kopia w folderze Download"
        CrashTitle               = "Awaria aplikacji: {0}"
        CrashBody                = "{0}: {1}`r`nSzczegóły zapisane w folderze logów."
        AppLogTitle              = "Log aplikacji"
        AppLogOldAndroid         = "Filtrowanie logcat po procesie (--pid) wymaga Androida 7.0+."
        AppLogNotRunning         = "Aplikacja {0} nie jest uruchomiona. Uruchom ją na telefonie i spróbuj ponownie."
        AppMgrBtnPerms           = "&Uprawnienia…"
        AppMgrBtnDoze            = "Oszczędzanie &baterii…"
        AppMgrBtnAppLog          = "Zapisz &log"
        AppMgrBtnUad             = "Pobierz oceny ryzyka (UAD)"
        BatHealthTitle           = "Kondycja baterii"
        BatHealthNA              = "brak danych"
        BatHealthModel           = "Telefon"
        BatHealthLevel           = "Poziom"
        BatHealthStatus          = "Stan ładowania"
        BatHealthState           = "Kondycja"
        BatHealthTemp            = "Temperatura"
        BatHealthVolt            = "Napięcie"
        BatHealthTech            = "Technologia"
        BatHealthCharge          = "Ładunek teraz"
        BatHealthCycles          = "Cykle ładowania"
        BatHealthFull            = "Pojemność pełna"
        BatHealthDesign          = "Pojemność fabryczna"
        BatHealthPct             = "Kondycja (pełna/fabr.)"
        BatHealthNote            = "Dane pochodzą z dumpsys battery i sysfs. Cykle i pojemność podaje tylko część producentów (zwykle Android 14+ lub root)."
        DiagTitle                = "Raport ADB Monitor"
        DiagSaved                = "Zapisano raport diagnostyczny w {0}."
        DozeTitle                = "Oszczędzanie baterii"
        DozeSystem               = "{0} jest na systemowej białej liście - nie można tego zmienić."
        DozeAskRemove            = "{0} jest wyłączona z optymalizacji baterii.`r`nPrzywrócić optymalizację (zalecane dla baterii)?"
        DozeAskAdd               = "Wyłączyć optymalizację baterii dla {0}?`r`nAplikacja będzie mogła działać w tle (np. powiadomienia), kosztem baterii."
        DozeFail                 = "Nie udało się: {0}"
        GnirNoApk                = "Brak gnirehtet.apk obok gnirehtet.exe. Pobierz pełną paczkę gnirehtet (Rust) do tools\gnirehtet."
        GnirStarted              = "Udostępnianie internetu z PC do telefonu (reverse tethering) włączone. Zatwierdź prośbę VPN na telefonie."
        GnirStopped              = "Reverse tethering (gnirehtet) zatrzymany."
        MdnsTitle                = "Połącz przez Wi-Fi"
        MdnsHint                 = "Telefon i komputer muszą być w tej samej sieci Wi-Fi. Lista pokazuje telefony z Androidem 11 lub nowszym, które mają włączone `„Debugowanie bezprzewodowe`”."
        MdnsConnect              = "&Połącz"
        MdnsTagPair              = "wymaga kodu"
        MdnsTagConnect           = "gotowy"
        MdnsNone                 = "Nic nie znaleziono. Włącz `„Debugowanie bezprzewodowe`” na telefonie i kliknij Odśwież."
        MdnsConnected            = "Połączono z {0}"
        MdnsConnectFail          = "Nie udało się połączyć z {0}:`r`n{1}"
        MenuBatHealth            = "Kondycja baterii…"
        MenuCrashWatch           = "Powiadamiaj o awariach aplikacji"
        MenuDiag                 = "Raport ADB Monitor do zgłoszenia…"
        MenuDropWin              = "Okno do upuszczania plików"
        MenuGnirehtet            = "Internet z komputera przez USB (gnirehtet)"
        MenuGnirehtetStop        = "Zatrzymaj internet z komputera"
        MenuPathAapt2            = "Wskaż aapt2.exe…"
        MenuPathBundletool       = "Wskaż bundletool.jar…"
        MenuPathGnir             = "Wskaż gnirehtet.exe…"
        MenuPhoneSet             = "Ustawienia telefonu"
        MenuPortFwd              = "Przekierowanie portów…"
        MenuPsAnim05             = "Animacje: szybsze (0,5×)"
        MenuPsAnim1              = "Animacje: zwykłe (1×)"
        MenuPsAnim0              = "Animacje: wyłączone"
        MenuPsDarkOn             = "Tryb ciemny: włącz"
        MenuPsDarkOff            = "Tryb ciemny: wyłącz"
        MenuPsStayOn             = "Nie wygaszaj ekranu podczas ładowania"
        MenuPsStayOff            = "Wygaszaj ekran jak zwykle"
        MenuPsDpi                = "Gęstość ekranu (DPI)..."
        MenuPsRes                = "Rozdzielczość ekranu..."
        MenuPsReset              = "Przywróć fabryczną gęstość i rozdzielczość"
        MenuPlug                 = "Gniazdko smart przy limicie…"
        MenuScrcpyAudioRec       = "Nagraj obraz i dźwięk bez okna (MKV)"
        MenuScrcpyAudioRecStop   = "Zatrzymaj nagrywanie obrazu i dźwięku"
        MenuScrcpyCamera         = "Obraz z aparatu telefonu"
        MenuScrcpyNewDisp        = "Aplikacja na osobnym ekranie…"
        MenuScrcpyOtg            = "Klawiatura i mysz komputera na telefonie (OTG)"
        MenuSideload             = "Wgraj aktualizację OTA z pliku…"
        MenuToasts               = "Powiadomienia Windows"
        MenuUadUpdate            = "Pobierz oceny ryzyka aplikacji (UAD)"
        NeedAndroid              = "Ta funkcja wymaga {0} lub nowszego."
        OtgUsbOnly               = "Tryb OTG działa tylko przez kabel USB."
        OtgConfirm               = "Tryb OTG zajmuje telefon: do zamknięcia okna scrcpy ADB nie będzie działać, a zadania w tle zostaną przerwane. Uruchomić?"
        OtgTray                  = "Tryb OTG — ADB wstrzymane"
        OtgStarted               = "Tryb OTG uruchomiony. Zamknij okno scrcpy, aby wrócić do ADB."
        OtgEnded                 = "Tryb OTG zakończony - ADB wznowione."
        PermTitle                = "Uprawnienia aplikacji"
        PermNone                 = "{0} nie ma uprawnień, które można zmieniać."
        PermDialogTitle          = "Uprawnienia: {0}"
        PermHint                 = "Zaznaczone = przyznane. Zmieniaj ostrożnie - odebranie uprawnienia może zatrzymać aplikację."
        PermApply                = "Zastosuj"
        PermPartial              = "Zmieniono: {0}. Błędy: {1}"
        PermDone                 = "Zmieniono {0} uprawnień dla {1}."
        PhoneSetTitle            = "Ustawienia telefonu"
        PhoneSetDone             = "Android przyjął polecenie zmiany ustawienia."
        PhoneSetFail             = "Nie udało się zmienić ustawienia (telefon mógł odmówić)."
        PhoneDpiTitle            = "Gęstość ekranu (DPI)"
        PhoneDpiPrompt           = "Fabryczna: {0}, obecna: {1}. Podaj nową wartość (120-800):"
        PhoneResTitle            = "Rozdzielczość ekranu"
        PhoneResPrompt           = "Fabryczna: {0}, obecna: {1}. Podaj nową (np. 1080x2400):"
        PhoneValueInvalid        = "Nieprawidłowa wartość."
        PhoneKeepPrompt          = "Zachować nowe ustawienie ekranu?`r`nNie (domyślnie) = przywróć poprzednie."
        PhoneReverted            = "Przywrócono poprzednie ustawienie ekranu."
        PlugTitle                = "Gniazdko smart przy limicie ładowania"
        PlugLblType              = "Typ gniazdka:"
        PlugTypeNone             = "(wyłączone)"
        PlugLblHost              = "Adres (IP / URL HA):"
        PlugLblEntity            = "Encja HA (switch.xxx):"
        PlugLblToken             = "Token HA:"
        PlugTokenSaved           = "Token zapisany (zaszyfrowany DPAPI). Wpisz nowy, aby zmienić."
        PlugTokenHint            = "Long-lived access token z profilu Home Assistant. Zapisywany zaszyfrowany (DPAPI)."
        PlugAutoOn               = "Włącz gniazdko ponownie, gdy bateria spadnie 5% poniżej limitu"
        PlugHelp                 = "Gdy telefon bez roota osiągnie limit, ADB Monitor wyłączy gniazdko z ładowarką. Shelly/Tasmota: adres IP w sieci lokalnej. Home Assistant: np. https://homeassistant.local:8123."
        PlugTestOff              = "Test: wyłącz"
        PlugTestOn               = "Test: włącz"
        PlugTestResult           = "Wynik: {0}"
        PlugSaved                = "Zapisano ustawienia gniazdka."
        PlugBadConfig            = "Nieprawidłowy adres lub encja gniazdka."
        PlugNoToken              = "Brak tokenu Home Assistant."
        PlugOffBody              = "Bateria {0}% - gniazdko smart z ładowarką wyłączone."
        PortTitle                = "Przekierowanie portów"
        PortTypeReverse          = "reverse: telefon -> PC"
        PortTypeForward          = "forward: PC -> telefon"
        PortHint                 = "reverse pozwala aplikacji na telefonie łączyć się z localhost:PORT na PC (np. serwer deweloperski). forward odwrotnie."
        PortBtnAdd               = "Dodaj"
        PortBtnRemove            = "Usuń zaznaczone"
        PortRowReverse           = "reverse  telefon {0}  ->  PC {1}"
        PortRowForward           = "forward  PC {0}  ->  telefon {1}"
        PortNone                 = "(brak przekierowań)"
        PortInvalid              = "Podaj porty z zakresu 1-65535."
        RiskCritical             = "pakiet krytyczny dla działania systemu (ryzyko bootloopa)"
        RiskUadUnsafe            = "lista UAD: 'Unsafe' - usunięcie może zepsuć system"
        RiskUadExpert            = "lista UAD: 'Expert' - tylko dla zaawansowanych"
        RiskUadAdvanced          = "lista UAD: 'Advanced' - może wyłączyć ważne funkcje"
        RiskImportant            = "ważny komponent systemu (telefon, SMS, Google Play, sieć)"
        RiskBlockedMsg           = "Operacja '{1}' dla {0} została ZABLOKOWANA:`r`n{2}`r`n`r`nTo zabezpieczenie chroni przed bootloopem i utratą danych."
        RiskWarnMsg              = "UWAGA - {0}:`r`n{2}`r`n`r`nCzy na pewno wykonać '{1}'?"
        ScrcpyTooOld             = "Ta funkcja wymaga scrcpy {0} lub nowszego (masz {1})."
        ScrcpyAudioRecStarted    = "Nagrywanie obrazu i dźwięku: {0}. Zatrzymaj z menu scrcpy."
        ScrcpyRecEmpty           = "Nagranie scrcpy jest puste lub nie powstało."
        ScrcpyNewDispTitle       = "Wirtualny ekran scrcpy"
        ScrcpyNewDispPrompt      = "Nazwa pakietu aplikacji do uruchomienia (puste = pusty ekran):"
        SelectAapt2Title         = "Wskaż aapt2.exe"
        SelectAapt2Filter        = "aapt2.exe|aapt2.exe|Programy (*.exe)|*.exe"
        SelectBundletoolTitle    = "Wskaż bundletool (.jar)"
        SelectBundletoolFilter   = "bundletool (*.jar)|*.jar"
        SelectGnirTitle          = "Wskaż gnirehtet.exe"
        SelectGnirFilter         = "gnirehtet.exe|gnirehtet.exe|Programy (*.exe)|*.exe"
        SideloadTitle            = "Aktualizacja OTA (sideload)"
        SideloadIntro            = "1. Uruchom telefon w trybie recovery (panel ▸ ⋯ ▸ Ponowne uruchomienie telefonu).`r`n2. W recovery wybierz `„Apply update from ADB`”.`r`n3. Kliknij OK i wskaż oficjalny plik OTA (.zip) dla TEGO modelu.`r`n`r`nNieodpowiedni plik może uszkodzić system."
        SideloadNoDevice         = "Nie widać telefonu w trybie sideload. Wybierz w recovery 'Apply update from ADB' i spróbuj ponownie."
        SideloadPick             = "Wskaż plik OTA (.zip)"
        SideloadConfirm          = "Wgrać {0} ({1}) na urządzenie {2}?`r`nNie odłączaj kabla do końca operacji."
        SideloadStarted          = "Wysyłanie {0}... Nie odłączaj kabla."
        SideloadDone             = "{0} wysłany. Dokończ instalację w recovery."
        SideloadFail             = "Sideload nie powiódł się: {0}"
        ToolPathSaved            = "Zapisano ścieżkę: {0}"
        UadTitle                 = "Lista UAD"
        UadDownloading           = "Pobieranie listy pakietów Universal Android Debloater..."
        UadInvalid               = "Pobrany plik nie wygląda na listę UAD."
        UadDone                  = "Lista UAD zapisana ({0} pakietów)."
        UadFail                  = "Nie udało się pobrać listy UAD: {0}"
        UadUnknownPkg            = "Brak opisu tej aplikacji na liście UAD."
        UadNoList                = "Aby widzieć opisy i oceny ryzyka, kliknij `„Pobierz oceny ryzyka (UAD)`”."
        UpdNoHash                = "Brak sumy SHA-256 dla {0}. Dostępna tylko instalacja ręczna."
        UpdHashMismatch          = "Suma SHA-256 pobranego pliku nie zgadza się z opublikowaną - aktualizacja przerwana (plik usunięty)."
        UpdSignatureMismatch     = "Nowa wersja nie ma ważnego podpisu tym samym certyfikatem co obecna - aktualizacja przerwana."
        CutReasonNoRoot          = "brak zgody na dostęp root"
        CutReasonUnsupported     = "ten telefon nie obsługuje odcięcia"
        CutReasonTimeout         = "telefon nie odpowiedział"
        CutReasonNotSaved        = "nie można zapisać stanu ładowania"
        CutReasonUnknown         = "telefon nie potwierdził polecenia"
        CutReasonPlug            = "gniazdko: {0}"
        CutFailedBody            = "Bateria ma {0}%, ale nie udało się wyłączyć ładowania ({1}). Odłącz ładowarkę."
        ResumeFailed             = "Nie udało się wznowić ładowania. Następna próba za {0} min. Możesz też wybrać: panel ▸ Bateria ▸ Wznów ładowanie."
        LimitHintBody            = "Możesz ustawić przypomnienie przy 80%, aby oszczędzać baterię: panel ▸ Bateria ▸ Limit ładowania."
        HttpTimeout              = "serwer nie odpowiedział na czas"
        OperationStopped         = "Przerwano na życzenie."
        BtnStop                  = "&Przerwij"
        WaitPhone                = "Czekam na odpowiedź telefonu…"
        WaitPlug                 = "Łączę się z gniazdkiem…"
        PlugBusy                 = "poprzednie polecenie jeszcze trwa"
        PlugErrHost              = "Podaj adres IP lub nazwę gniazdka, np. 192.168.1.60."
        PlugErrHaHost            = "Podaj adres Home Assistant zaczynający się od https://, np. https://dom.local:8123."
        PlugErrEntity            = "Podaj encję, np. switch.ladowarka."
        PlugTesting              = "Sprawdzam połączenie z gniazdkiem…"
        PlugTestOk               = "gniazdko odpowiedziało poprawnie."
        BtnCopied                = "Skopiowano"
        BtnNext                  = "Dalej"
        BtnOpenPage              = "Otwórz stronę"
        WaitDownload             = "Pobieram: {0}"
        WaitBattery              = "Czytam stan baterii…"
        WaitBridge               = "Uruchamiam: {0}"
        WaitShot                 = "Robię zrzut ekranu…"
        WaitWifi                 = "Łączę przez Wi-Fi…"
        PhoneChanged             = "Aktywny telefon zmienił się w trakcie. Nic nie wysłano — spróbuj ponownie."
        ConfigDamagedBody        = "Plik ustawień był uszkodzony, więc działam z ustawieniami domyślnymi. Kopia: {0}"
        AdbMissingShort          = "Brak adb.exe"
        AdbMissingBody           = "Nie znaleziono adb.exe w {0}. Wskaż plik w Ustawienia ▸ Narzędzia."
        AdbRetryBody             = "ADB nie odpowiedział. Spróbuję ponownie za 3 sekundy."
        AdbGaveUpShort           = "ADB nie odpowiada"
        AdbGaveUpBody            = "Trzy próby ponownego uruchomienia ADB nie pomogły. Odłącz i podłącz telefon, potem wybierz `„Sprawdź teraz`”."
        StateConnected           = "Połączono, {0}"
        StateConfirm             = "Potwierdź na telefonie"
        StateWaiting             = "Tryb serwisowy"
        StateNoAnswer            = "ADB nie odpowiada"
        StateNoAccess            = "Brak dostępu do telefonu"
        StateNoPhone             = "Brak telefonu"
        AuthorizingStatus        = "Telefon potwierdza połączenie…"
        NoPermStatus             = "Windows nie ma dostępu do telefonu"
        NoPermBody               = "Odłącz kabel i podłącz go ponownie. Jeśli to nie pomoże, zainstaluj sterownik USB producenta telefonu."
        RecoveryStatus           = "Telefon w trybie recovery"
        RecoveryBody             = "Telefon jest w trybie recovery. Uruchom go normalnie, aby korzystać ze wszystkich funkcji."
        SideloadStatus           = "Telefon czeka na plik OTA"
        SideloadStateBody        = "Telefon jest w trybie sideload i czeka na plik aktualizacji."
        OfflineUsbBody           = "Telefon na kablu USB nie odpowiada. Odblokuj ekran albo odłącz i podłącz kabel."
        CapsReading              = "Czytam dane telefonu…"
        ChargingAt               = "ładowanie {0}"
        BatDischarging           = "Rozładowywanie"
        BatNotcharging           = "Nie ładuje się"
        BatUnknown               = "nieznany"
        BatGood                  = "dobra"
        BatOverheat              = "przegrzana"
        BatDead                  = "zużyta"
        BatOvervoltage           = "za wysokie napięcie"
        BatFailure               = "usterka"
        BatCold                  = "za zimna"
        TrayStatusHint           = "Otwiera panel telefonu"
        TrayShot                 = "Zrób &zrzut ekranu"
        TrayMirror               = "&Pokaż ekran"
        TrayRecord               = "&Nagraj ekran"
        TraySend                 = "&Wyślij pliki…"
        TrayDevices              = "&Urządzenia"
        TrayPanel                = "&Otwórz panel"
        TraySettings             = "U&stawienia…"
        PanelShot                = "Zrzut"
        PanelMirror              = "Ekran"
        PanelRecord              = "Nagraj"
        PanelRecordStop          = "Zatrzymaj"
        PanelSend                = "Wyślij…"
        PanelApps                = "&Aplikacje ▾"
        PanelFiles               = "&Pliki ▾"
        PanelBattery             = "&Bateria ▾"
        PanelDiagnostics         = "&Diagnostyka ▾"
        PanelMore                = "⋯"
        PanelMoreName            = "Więcej poleceń"
        PanelDrop                = "Upuść APK lub pliki tutaj"
        PanelChange              = "&Zmień…"
        PanelLimitOff            = "Limit ładowania: wyłączony"
        PanelLimit               = "Limit {0}%: {1}"
        LimitHowNotice           = "przypomnienie"
        LimitHowRoot             = "odcięcie w telefonie"
        LimitHowPlug             = "wyłączenie gniazdka"
        LimitHowActive           = "ładowanie odcięte"
        PanelRunning             = "Trwa: {0}"
        StepsTitle               = "Podłącz telefon w trzech krokach"
        Step1                    = "Podłącz telefon kablem USB, który przesyła dane, i odblokuj ekran."
        Step2                    = "Włącz w telefonie `„Debugowanie USB`”: Ustawienia ▸ Opcje programisty."
        Step3                    = "Wybierz `„Zezwalaj`” w pytaniu, które pokaże się na telefonie."
        StepsPickAdb             = "Wskaż adb.exe…"
        Job_push                 = "Kopiowanie na telefon"
        Job_apk                  = "Instalacja aplikacji"
        Job_bundle               = "Instalacja aplikacji (bundletool)"
        Job_sideload             = "Aktualizacja OTA"
        Job_recpull              = "Pobieranie nagrania"
        Job_apkpull              = "Eksport APK"
        Job_bridge               = "Uruchamianie Shizuku / Porter"
        Job_scrcpyrec            = "Nagrywanie scrcpy"
        Job_convert              = "Konwersja wideo"
        Job_bugreport            = "Raport błędów telefonu"
        Job_screenrec            = "Nagrywanie ekranu"
        Job_drops                = "Pliki czekające na wysłanie"
        Job_logcat               = "Podgląd dziennika na żywo"
        Job_gnirehtet            = "Internet z komputera"
        JobProgress              = "{0} z {1}"
        JobStopped               = "Przerwano: {0}"
        JobsRunning              = "W toku: {0}"
        JobsHistory              = "Ostatnie wyniki"
        HistoryEmpty             = "Brak zakończonych zadań. Wynik kopiowania i instalacji pojawi się tutaj."
        JobColName               = "Zadanie"
        JobColTime               = "Czas"
        JobColWhen               = "Godzina"
        JobColResult             = "Wynik"
        JobShowFile              = "P&okaż plik"
        ExitTitle                = "Zakończ ADB Monitor"
        ExitBody                 = "Te zadania jeszcze trwają:"
        ExitWait                 = "Zamknij po zakończeniu"
        ExitStop                 = "Przerwij i zamknij"
        ExitBack                 = "Wróć"
        ExitSideload             = "Aktualizacji OTA nie można przerwać: telefon mógłby się nie uruchomić."
        ExitWaiting              = "Program zamknie się sam po zakończeniu zadań."
        StorageCard              = "karta SD"
        StoragePhone             = "pamięć telefonu"
        DropBtnBoth              = "Zainstaluj i skopiuj"
        DropBtnCopy              = "Tylko skopiuj"
        ShotDoneFile             = "{0} — zapisano. Nie udało się skopiować do schowka."
        MenuWifiWindow           = "Połącz przez Wi-Fi…"
        WifiBtnFromUsb           = "Przenieś z &kabla na Wi-Fi"
        WifiBtnCode              = "Sparuj &kodem…"
        MdnsSearching            = "Szukam telefonów w sieci…"
        MdnsFail                 = "Nie udało się przeszukać sieci: {0}"
        MdnsCount                = "Znalezione telefony: {0}"
        MdnsColAddress           = "Adres"
        MdnsColState             = "Co dalej"
        MdnsColName              = "Nazwa w sieci"
        PairErrAddr              = "Podaj adres i port, np. 192.168.1.50:37123."
        PairErrCode              = "Kod ma 6 cyfr."
        PairErrConn              = "Podaj adres i port połączenia albo zostaw to pole puste."
        PairWorking              = "Paruję…"
        PairConnecting           = "Łączę z {0}…"
        ApkCompatible            = "Zgodna z tym telefonem"
        ApkCompatUnknown         = "Nie udało się sprawdzić zgodności z telefonem"
        ApkWrongAbi              = "Aplikacja dla innego procesora ({0}), telefon ma {1}"
        ApkChecking              = "Sprawdzam wersję na telefonie…"
        ApkNewInstall            = "Nowa aplikacja na tym telefonie"
        ApkUpdate                = "Aktualizacja {0} → {1}, dane zostaną"
        ApkSame                  = "Ta sama wersja {0} jest już zainstalowana"
        ApkOlder                 = "Na telefonie jest nowsza wersja {0}. Android może odmówić instalacji {1}"
        ApkAsks                  = "Prosi o: {0}"
        ApkAsksNone              = "Nie prosi o wrażliwe uprawnienia"
        ApkAllPerms              = "&Wszystkie ({0})"
        PermCamera               = "aparat"
        PermMic                  = "mikrofon"
        PermLocation             = "lokalizacja"
        PermContacts             = "kontakty"
        PermSms                  = "SMS-y"
        PermCalls                = "telefon i połączenia"
        PermCalendar             = "kalendarz"
        PermFiles                = "pliki i zdjęcia"
        PermOverlay              = "wyświetlanie nad innymi aplikacjami"
        AppBtnName               = "Pokaż na&zwę"
        AppGrpInfo               = "Informacje"
        AppGrpState              = "Stan"
        AppGrpRisk               = "Ryzykowne"
        AppColName               = "Nazwa"
        AppColPackage            = "Pakiet"
        AppColRisk               = "Ryzyko"
        AppColState              = "Stan"
        AppState_enabled         = "wł."
        AppState_disabled        = "wył."
        AppState_removed         = "odinstalowana"
        AppRiskLow               = "niskie"
        AppRiskHigh              = "! wysokie"
        AppRiskBlocked           = "× blokada"
        AppMgrCount              = "{0} z {1} aplikacji"
        AppMgrLoading            = "Czytam listę aplikacji…"
        AppMgrPartial            = "telefon przysłał niepełną listę"
        AppMgrLoadFail           = "Nie udało się odczytać listy: {0} Widoczne dane mogą być stare. Kliknij Odśwież."
        AppPickOne               = "Wybierz aplikację z listy"
        AppNameNoTool            = "Nazwę odczytuje program aapt2. Wskaż go w Ustawienia ▸ Narzędzia."
        AppNameReading           = "Czytam nazwę: {0}"
        AppNameFail              = "Nie udało się odczytać nazwy: {0}"
        AppExportTitle           = "Eksport APK"
        AppAct_stop              = "Zatrzymaj"
        AppAct_disable           = "Wyłącz"
        AppAct_clear             = "Wyczyść dane"
        AppAct_uninstall         = "Odinstaluj"
        AppAct_restore           = "Przywróć"
        AppAskStop               = "Zatrzymać aplikację {0}? Niezapisane dane w niej przepadną."
        AppDoneStop              = "Zatrzymano: {0}"
        AppDoneDisable           = "Wyłączono: {0}"
        AppDoneClear             = "Usunięto dane: {0}"
        AppDoneUninstall         = "Odinstalowano: {0}"
        AppDoneRestore           = "Przywrócono: {0}"
        DozeAdded                = "{0} może teraz działać w tle bez ograniczeń."
        DozeRemoved              = "{0} znów podlega oszczędzaniu baterii."
        PortLblPc                = "Port na komputerze"
        PortLblPhone             = "Port na telefonie"
        ScrcpyMirrorFail         = "Podgląd ekranu nie działa: {0} Sprawdź kabel i zgodę na telefonie."
        ScrcpyRecFail            = "Nagranie nie powstało: {0}"
        ScrcpyLost               = "telefon został odłączony."
        ScrcpyHintPhone          = "telefon nie jest gotowy (odblokuj go i potwierdź debugowanie)."
        ScrcpyHintEncoder        = "ten telefon nie obsługuje wybranego sposobu nagrywania. Użyj trybu oszczędnego."
        ScrcpyHintOther          = "scrcpy zakończył się błędem. Szczegóły są w dzienniku programu."
        UpdWeeklyFound           = "Dostępna jest wersja {0}. Otwórz panel ▸ ⋯ ▸ Sprawdź aktualizacje."
        UpdBtnUpdate             = "&Zaktualizuj"
        UpdBtnNotes              = "&Co nowego"
        UpdBtnLater              = "&Później"
        UpdNotesTitle            = "Co nowego w wersji {0}"
        UpdRepoInvalid           = "Wpisz nazwę w postaci właściciel/repozytorium."
        UpdRepoForeign           = "Program będzie pobierał i uruchamiał nowe wersje z `„{0}`”. Kto ma dostęp do tego repozytorium, ten może uruchomić swój kod na tym komputerze. Zmienić?"
        UpdStillRunning          = "Poprzednia wersja nadal działa, więc nic nie zmieniono. Zamknij ADB Monitor i spróbuj ponownie."
        ConsentTitle             = "Sprawdzanie aktualizacji"
        ConsentBody              = "Czy raz w tygodniu sprawdzać, czy jest nowa wersja? Program pyta wtedy stronę GitHub i nie wysyła żadnych danych o telefonie. Zmienisz to w Ustawieniach."
        ConsentYes               = "Tak, raz w tygodniu"
        ConsentNo                = "Nie"
        SetPageGeneral           = "Ogólne"
        SetPageBattery           = "Bateria"
        SetPageTools             = "Narzędzia"
        SetPageUpdates           = "Aktualizacje"
        SetPageAdvanced          = "Zaawansowane"
        SetAdvanced              = "Pokaż funkcje &zaawansowane"
        SetResults               = "Wyniki zapisuj w"
        SetBrowse                = "…"
        SetLimit                 = "Limit ładowania"
        SetLimitNote             = "Przy limicie program przypomina o odłączeniu ładowarki. Sam wyłączy ładowanie tylko z gniazdkiem smart albo na telefonie z rootem."
        SetHook                  = "Polecenie Windows przy limicie"
        SetVersion               = "Wersja"
        SetLastCheck             = "Ostatnie sprawdzenie"
        SetNever                 = "jeszcze nie"
        SetWeekly                = "Sprawdzaj raz w &tygodniu"
        SetWeeklyNote            = "Program pyta GitHub o numer najnowszej wersji. Instaluje ją dopiero po Twojej zgodzie."
        SetCheckNow              = "Sprawdź &teraz"
        SetClassic               = "&Klasyczne menu (wszystkie polecenia w menu przy zegarze)"
        ToolFound                = "znaleziono"
        ToolMissing              = "brak"
        ToolPick                 = "Wskaż…"
        MenuDiagWindow           = "Diagnostyka połączenia i logi…"
        DiagWindowTitle          = "Diagnostyka"
        DiagSecConnection        = "Połączenie"
        DiagSecLogs              = "Logi"
        DiagSecReports           = "Raporty"
        DiagAdbFound             = "adb.exe znaleziony ({0})"
        DiagServerOk             = "serwer ADB działa"
        DiagServerWait           = "serwer ADB jeszcze nie odpowiedział"
        DiagServerBad            = "serwer ADB nie odpowiada"
        DiagPhoneOk              = "{0}: telefon autoryzowany, {1}"
        DiagTimeout              = "ostatnie przekroczenie czasu ADB: {0}"
        DiagRestarts             = "ponowne uruchomienia serwera ADB: {0}"
        DiagRestartAdb           = "Uruchom serwer ADB &ponownie"
        DiagApp                  = "Aplikacja"
        DiagAllApps              = "Wszystkie"
        DiagRange                = "Zakres"
        DiagRangeErr             = "Tylko błędy"
        DiagRangeAll             = "Wszystko"
        DiagSaveLog              = "&Zapisz log"
        DiagLiveStart            = "Podgląd na ż&ywo"
        DiagLiveStop             = "Zatrzymaj i zapisz"
        DiagOpenLogs             = "&Folder z logami"
        DiagBugreport            = "Pełny raport telefonu (&bugreport)"
        DiagOwnReport            = "Raport ADB &Monitor do zgłoszenia"
        DiagBadPackage           = "Wybierz aplikację z listy albo wpisz nazwę pakietu, np. com.example.app."
        UnexpectedErr            = "Coś poszło nie tak. Szczegóły są w dzienniku programu."
        AppRiskUnknown           = "? bez oceny"
    }
    EN = @{
        RememberUsb              = "Remember the manually selected USB phone"
        VerifyTarget             = "Checking connection to {0}. Phone commands are paused."
        ReadInterrupted          = "Read interrupted. Refresh to try again."
        ClearCacheAsk            = "{0} [{1}] — Android may clear cached files for multiple apps. Continue?"
        ApkUnverified            = "Compatibility or version could not be verified. Install {0} on {1} anyway?"
        ChangesInterrupted       = "Confirmed changes: {0} of {1}. Operation interrupted. Read permissions again."
        ResultsUnavailable       = "The folder {0} is unavailable. Saving stopped. Check the drive or select another folder in Settings."
        WifiUnconfirmed          = "USB mode was not confirmed. Connect a cable and check the debugging mode."
        WifiRisk                 = "ADB on port 5555 may expose debugging on the local network. Continue on {0} only on a trusted network?"
        UpdateInterrupted        = "Update interrupted. Before retrying, check the backup referenced by .adb-monitor-update in the program folder."
        PlugNotVerified          = "The plug state could not be verified. Check the power supply."
        LinkStopUnknown          = "Stop was not confirmed on the phone. Check the connection."
        WifiRecovered            = "USB mode for {0} was not confirmed. Have you manually checked and disabled port 5555 on that phone? Confirming clears the reminder."
        ProfileRequired          = "Select the intended device and switch Android to the owner profile (user 0)."
        NotVerified              = "The phone did not confirm the command. Check its state and try again."
        SessionOnly              = "Settings could not be saved in {0}. The changes will be lost when the program closes."
        BusyJobs                 = "In progress: {0}. You can wait or stop it in the jobs panel."
        RestorePending           = "Charging of this phone was cut off earlier. Check the power and choose: panel ▸ Battery ▸ Resume charging."
        RestorePlugOther         = "The charger's plug has been off since the limit was reached, and the phone {0} is not connected. To switch it on, choose: panel ▸ Battery ▸ Resume charging."
        RestoreRootOther         = "Charging of the phone {0} is cut off and the phone is not connected. Connect it and choose: panel ▸ Battery ▸ Resume charging."
        RecoveryDamaged          = "The note about switched-off charging cannot be read, so new cut-offs are on hold. Check that the phone charges and choose: panel ▸ Battery ▸ Resume charging."
        ResumePlugFailed         = "The plug {0} could not be switched on ({2}). Switch it on by hand, or check the network and try again.`r`n`r`nIf the phone {1} is charging, you can remove this note."
        ResumeRootFailed         = "The phone {0} did not confirm that charging is on. Check the connection and the root permission. Restarting the phone also helps.`r`n`r`nIf the phone is charging, you can remove this note."
        ResumeRootAway           = "Charging of the phone {0} is cut off. Connect this phone and try again.`r`n`r`nIf the phone charges normally, you can remove this note."
        ResumeRetry              = "Try again"
        ResumeForget             = "It charges — remove the note"
        PlugChanged              = "another plug is set now"
        ExitPlugOff              = "The charger's plug of the phone {0} is still off. Switch it on by hand. The program will try again after its next start."
        ExitRootOff              = "Charging of the phone {0} is still cut off. Restart the phone, or connect it after the next start of the program."
        CutReasonNoEffect        = "the phone keeps charging"
        RecCutShort              = "The recording had to be ended by force. Check that the file plays."
        WaitUnpack               = "Unpacking the app…"
        PickFiles                = "Choose files…"
        MtpChoice                = "Which phone should be opened?"
        ConnectRetry             = "Paired. Connection to {0} failed. Check the connection port."
        RecoveryLog              = "Save failed. Check the source recording at {0}."
        SaveReport               = "Save this report?"
        ArchiveLimit             = "Invalid or oversized archive."
        ConfirmInstall           = "Install {0} on {1}? Whether the app fits the phone could not be checked."
        ConfirmSplit             = "These files are parts of one app. Install them together?"
        DropSummary              = "Phone: {0}`r`nApps to install: {1}`r`nOther files: {2} (they go to the Download folder). Copying replaces files with the same names. Existing folders are preserved."
        ConfirmCopy              = "Copy to {1}?`r`nNumber of files: {0}. They go to the Download folder. Files with the same names are replaced."
        ProcessDone              = "Process finished"
        PinnedMissing            = "The chosen phone {0} is not connected"
        MenuJobs                 = "&Jobs and history…"
        MenuMirror               = "Show the phone screen"
        JobCancel                = "&Stop"
        JobEmpty                 = "Nothing is running"
        Waiting                  = "Waiting for response…"
        DefaultPhone             = "Android Smartphone"
        BtnSave                  = "Save"
        BtnCancel                = "Cancel"
        BtnClose                 = "Close"
        BtnCopy                  = "Copy to Clipboard"
        BtnRefresh               = "Refresh"
        SelectAdbTitle           = "Select adb.exe"
        SelectAdbFilter          = "ADB (adb.exe)|adb.exe|All files (*.*)|*.*"
        SelectScrcpyTitle        = "Select scrcpy.exe"
        SelectScrcpyFilter       = "scrcpy (scrcpy.exe)|scrcpy.exe|All files (*.*)|*.*"
        BatNoData                = "Battery: no data"
        BatPrefix                = "Battery"
        BatChargingShort         = "(charging)"
        BatCharging              = "Charging"
        BatChargingFmt           = "Charging: {0} / {1}"
        BatToFullFmt             = "To full: {0}"
        BatFullShort             = "(full)"
        BatFull                  = "Full"
        BatDischargingFmt        = "Discharging: -{0} / -{1}"
        BatCutoffActive          = "charging cut off"
        BatResumedTitle          = "Charging resumed"
        BatResumedBody           = "The level dropped to {0}%, so charging is on again (limit {1}%)."
        LimitReachedTitle        = "Charge limit {0}% reached!"
        LimitReachedRootBody     = "Battery is at {0}%. Hardware charging cutoff applied (root)."
        LimitNoteHookRan         = "`r`n`r`nExecuted custom PC cutoff command."
        LimitReachedWarnTitle    = "Charge limit {0}% reached! ({1}%)"
        LimitReachedWarnBody     = "Unplug the USB cable to protect your battery."
        LimitPopupTitle          = "ADB Monitor - Charge Limit {0}%"
        LimitPopupBody           = "Battery on {0} reached {1}% (your limit: {2}%).`r`nUnplug the USB cable now to protect the battery."
        BridgeNoAdb              = "Status: No ADB connection"
        BridgeRunning            = "Running"
        BridgeStopped            = "Stopped"
        BridgeNotInstalled       = "Not installed"
        BridgeStatusFmt          = "Shizuku: {0} | Porter: {1} | SD Maid SE: {2}"
        CmdHintPorter            = "Copy the command from the Porter app: Start by connecting to a computer ▸ View command.`r`nEmpty field = the program finds it by itself."
        CmdHintShizuku           = "Copy the command from the Shizuku app, e.g. adb shell /data/app/…/libshizuku.so.`r`nEmpty field = the program finds it by itself."
        CmdDialogTitle           = "Startup Command: {0}"
        CmdSavedTitle            = "{0} - Command saved"
        CmdSavedBody             = "Saved custom startup command for {0}."
        CmdAutoTitle             = "{0} - Auto-detection"
        CmdAutoBody              = "Cleared custom command. The script will auto-detect {0} path."
        NoAdbConnected           = "No phone connected via ADB."
        AppNotInstalled          = "{0} is not installed on this phone."
        BridgeNoCmdTitle         = "{0} - Command missing"
        BridgeNoCmdBody          = "No start command was found. Paste it: panel ▸ ⋯ ▸ Shizuku / Porter ▸ {0} start command."
        BridgeStartedTitle       = "{0} started!"
        BridgeStartedBody        = "{0} service is now running via ADB."
        BridgeNoResponse         = "the phone did not answer"
        BridgeNotDetectedTitle   = "{0} - Service not detected"
        BridgeNotDetectedBody    = "Command ran, but the service process did not report back. Output: {0}"
        BridgeReconnectedTitle   = "Reconnected!"
        BridgeReconnectedBody    = "Automatically started: {0}. ({1})"
        BridgeStatusBalloon      = "Shizuku / Porter / SD Maid SE Status"
        SdMaidNotInstalled       = "SD Maid SE (eu.darken.sdmse) is not installed on this phone."
        SdMaidStartedBridge      = "Started {0}. "
        SdMaidReadyTitle         = "SD Maid SE ready!"
        SdMaidReadyBody          = "{0}Granted ADB permissions and launched SD Maid SE on the phone."
        TrayStarting             = "ADB Monitor: starting…"
        MenuDevices              = "Active phone"
        MenuDevicesAuto          = "Choose automatically (USB first)"
        MenuDevicesNone          = "no phones connected"
        DeviceSwitchedTitle      = "Active phone"
        DeviceSwitchedBody       = "{0}"
        DeviceAutoBody           = "The phone is chosen automatically, USB first."
        MenuOpenPhone            = "Open phone storage"
        MenuOpenCard             = "Open SD card"
        MenuPhotos               = "Photos"
        MenuPhotoCard            = "Open photos on the SD card"
        MenuPhotoPhone           = "Open photos on the phone"
        MenuQuick                = "PC and phone"
        MenuOpenUrlClip          = "Open the copied link on the phone"
        MenuTypeClip             = "Type the copied text on the phone"
        MenuPushFile             = "Send files to the phone…"
        MenuScreenRec            = "Record the phone screen (up to 3 minutes)"
        MenuScreenRecStop        = "Stop screen recording"
        MenuWifi                 = "Wi-Fi connection"
        MenuWifiConn             = "Switch from cable to Wi-Fi"
        MenuWifiPair11           = "Pair with a code (Android 11 or later)…"
        MenuWifiDiscon           = "Disconnect Wi-Fi connections"
        MenuTools                = "Tools"
        MenuDeviceInfo           = "Phone information…"
        MenuCmd                  = "Open the ADB console"
        MenuScreenshot           = "Take a screenshot"
        MenuApk                  = "Install an app from a file…"
        MenuScrcpy               = "Screen view — other modes"
        MenuScrcpyOff            = "With the phone screen off"
        MenuScrcpyWifi           = "Low bandwidth, for slow Wi-Fi"
        MenuScrcpyRec            = "With recording to MP4 (no time limit)"
        MenuApps                 = "Apps"
        MenuAppManager           = "App manager…"

        MenuTrimCache            = "Clear app caches"
        MenuForceStopFg          = "Stop the app on the phone screen"
        MenuLogs                 = "Logs and reports"
        MenuLogcatNow            = "Save the whole system log"
        MenuLogcatErr            = "Save only errors and crashes"
        MenuLogcatLive           = "Record the log live"
        MenuLogcatStop           = "Stop the live log and save it"
        MenuDmesg                = "Save the kernel log (dmesg)"
        MenuBugreport            = "Full phone report (bugreport)"
        MenuOpenLogs             = "Open the log folder"
        MenuReboot               = "Restart the phone"
        MenuRebNormal            = "Restart"
        MenuRebRecov             = "Restart to recovery"
        MenuRebBoot              = "Restart to bootloader / fastboot"
        MenuRebDown              = "Restart to Download mode (Samsung)"
        MenuBattery              = "Battery and charging"
        MenuBatRefresh           = "Read the battery now"
        MenuChargeLimit          = "Charge limit"
        LimitOff                 = "Disabled"
        Limit80Rec               = "80% (recommended)"
        MenuBatPopup             = "Show an alarm window at the limit"
        MenuBatHook              = "Windows command at the limit…"
        MenuBatCutoff            = "Cut charging on the phone (root only)"
        MenuBatResume            = "Resume charging"
        MenuBridge               = "Shizuku / Porter / SD Maid SE"
        MenuBridgeCheck          = "Check and start if needed"
        MenuStartShizuku         = "Start Shizuku"
        MenuStartPorter          = "Start Porter"
        MenuRunSdMaid            = "Prepare and start SD Maid SE"
        MenuEditShizuku          = "Shizuku start command…"
        MenuEditPorter           = "Porter start command…"
        MenuBridgeAuto           = "Start Shizuku / Porter when a phone connects"
        MenuCheckNow             = "Check now"
        MenuRestartAdb           = "Restart the ADB server"
        MenuSettings             = "Settings"
        MenuLanguage             = "Language / Język"
        MenuAutostart            = "Run at Windows startup"
        MenuCheckUpdates         = "Check for updates…"
        MenuSetGitHubRepo        = "Update source…"
        MenuPathAdb              = "Select adb.exe…"
        MenuPathScrcpy           = "Select scrcpy.exe…"
        MenuExit                 = "E&xit"
        MtpNoDcim                = "`“{0}`” has no DCIM folder. Opening the main folder."
        MtpNoStorage             = "{0} is connected but does not show: {1}. Unlock the screen and choose `“File transfer`” on the phone."
        MtpNotFound              = "The PC cannot see the phone storage. Connect the cable, unlock the screen and choose `“File transfer`”."
        MtpError                 = "Could not open the phone storage: {0}"
        WifiNeedUsb              = "Connect the phone by cable and wait for `“Connected, USB`”. Then try again."
        WifiNoIp                 = "Could not detect phone IP address. Enable Wi-Fi on your phone (same network as PC)."
        WifiConnTitle            = "Connected over Wi-Fi"
        WifiConnBody             = "Connected to {0}:5555. You can now unplug the USB cable."
        WifiErrTitle             = "The Wi-Fi connection failed"
        WifiErrBody              = "{0} does not answer on port 5555. {1}"
        WifiDisconnBody          = "Wi-Fi connections are closed."
        PairDialogTitle          = "Pair the phone with a code"
        PairDialogInfo           = "On the phone open: Developer options ▸ Wireless debugging ▸ Pair device with pairing code."
        PairLblAddr              = "Address and port shown with the code, e.g. 192.168.1.50:37123"
        PairLblCode              = "Pairing code (6 digits)"
        PairLblConn              = "Address and port from the main screen (optional), e.g. 192.168.1.50:41235"
        PairBtnPair              = "&Pair"
        PairOkOnlyTitle          = "Paired"
        PairOkOnlyBody           = "Paired with {0}. To connect, choose the phone in the Wi-Fi list."
        PairOkConnTitle          = "Paired and connected"
        PairOkConnBody           = "Connected to {0}."
        PairFailBody             = "Not paired with {0}: {1}"
        CmdTitle                 = "ADB Console"
        ShotTitle                = "Screenshot"
        ShotDoneTitle            = "Screenshot saved"
        ShotDoneBody             = "{0} — saved and copied to the clipboard."
        ShotErrTitle             = "No screenshot was taken"
        ShotErrEmpty             = "The phone sent no picture. Unlock the screen and try again."
        ApkTitle                 = "App installation"
        ApkDialogTitle           = "Select APK file to install on the phone"
        ApkDialogFilter          = "Android packages (*.apk;*.apks;*.xapk;*.apkm;*.aab)|*.apk;*.apks;*.xapk;*.apkm;*.aab|All files (*.*)|*.*"
        ApkInstalling            = "Installing {0} on the phone..."
        ApkDoneTitle             = "App installed"
        ApkDoneBody              = "{0}"
        ApkErrTitle              = "Installation failed"
        ApkErrBody               = "{0}: {1}"
        ScrcpyErrTitle           = "Screen view"
        ScrcpyRecStartTitle      = "scrcpy recording started"
        ScrcpyRecStartBody       = "Recording to {0}. Close the scrcpy window to finish."
        UrlTitle                 = "Open URL on Phone"
        UrlInvalid               = "PC clipboard does not contain a valid URL (http:// or https://)."
        UrlSent                  = "Opened on phone: {0}"
        UrlErr                   = "Could not open URL: {0}"
        TextTitle                = "Type Text on Phone"
        TextEmpty                = "PC clipboard is empty or contains no text."
        TextTooLong              = "Clipboard text is too long ({0} chars). Copy a shorter string (max 500 chars)."
        TextSent                 = "Typed clipboard text ({0} chars) into the active field on phone."
        PushTitle                = "Send File to Phone"
        PushDialogTitle          = "Select file(s) to push to /sdcard/Download"
        PushDialogFilter         = "All files (*.*)|*.*"
        PushSending              = "Sending {0} file(s) to phone..."
        PushDoneTitle            = "Files are on the phone"
        PushDoneBody             = "Copied {0} of {1} to the Download folder."
        PushErrTitle             = "File Push Error"
        PushErrBody              = "Failed to push file: {0}"
        RecTitle                 = "Screen Recording"
        RecStartedTitle          = "Recording the phone screen"
        RecStartedBody           = "Android records for 3 minutes at most. Choose `“Stop recording`” to get the file."
        RecStopping              = "Finishing the recording and downloading the file…"
        RecSavedTitle            = "Recording saved"
        RecSavedBody             = "{0} ({1})"
        RecErrTitle              = "Screen recording failed"
        RecPullKept              = "Could not download the recording ({0}). The file was kept on the phone: {1}"
        BgBusyUpdate             = "First resume charging of the phone (panel ▸ Battery)."
        UpdCopyFailed            = "Update failed. Check the installation and backup. {0}"
        DevInfoTitle             = "Device Information"
        DevInfoFetching          = "Fetching device info..."
        DevInfoStorage           = "Internal Storage / SD Card (df -h)"
        DevInfoScreen            = "Display (resolution / DPI)"
        DevInfoWifiIp            = "Wi-Fi IP Address"
        DevInfoBattery           = "Battery"
        DevInfoBridge            = "Shizuku / Porter / SD Maid SE"
        AppMgrTitle              = "Apps"
        AppMgrFilterLbl          = "&Search:"
        AppMgrCatUser            = "User apps"
        AppMgrCatSystem          = "System apps"
        AppMgrCatDisabled        = "Disabled"
        AppMgrCatAll             = "All installed"
        AppMgrCatUninstalled     = "Uninstalled (can be restored)"
        AppMgrBtnPull            = "&Export APK"
        AppMgrBtnForceStop       = "S&top"
        AppMgrBtnClear           = "Clear &data…"
        AppMgrBtnDisable         = "D&isable…"
        AppMgrBtnUninstall       = "U&ninstall…"
        AppMgrBtnRestore         = "Res&tore"
        AppMgrConfirmDisable     = "Disable the app {0}? You can bring it back with `“Restore`”."
        AppMgrConfirmUninstall   = "Uninstall the app {0}? Its data stays on the phone. A system app can be brought back in the `“Uninstalled`” category."
        AppMgrConfirmClear       = "Delete ALL data of the app {0}? This cannot be undone."
        AppMgrActionFail         = "{0} — failed. {1}"
        AppMgrPulling            = "Downloading the APK: {0}"
        AppMgrPullDone           = "APK ({0}) saved in {1}."
        AppMgrPullFail           = "The APK could not be downloaded: {0}"
        ApkFolderName            = "ADB_APK"
        TrimCacheTitle           = "Clear App Caches"
        TrimCacheRunning         = "Clearing app caches system-wide (pm trim-caches)..."
        TrimCacheDone            = "Finished trimming app caches on the phone."
        TrimCacheErr             = "Failed to trim caches: {0}"
        FgStopTitle              = "Stop an app"
        FgStopNotFound           = "It is not clear which app is on the screen. Unlock the phone and try again."
        UpdTitle                 = "ADB Monitor update"
        UpdRepoDialogTitle       = "GitHub Repository (Updates)"
        UpdRepoDialogHint        = "Enter GitHub repository in owner/repo format (default: odyn1982/ADB-MONITOR).`r`nLeave empty to restore the default update repository."
        UpdRepoSaved             = "Saved GitHub repository: {0}"
        UpdRepoCleared           = "Restored default GitHub repository: {0}"
        UpdChecking              = "Checking latest release on GitHub ({0})..."
        UpdUpToDate              = "You already have the latest version of ADB Monitor (v{0}).`r`nLatest GitHub release ({1}): v{2}"
        UpdError                 = "Could not check updates for {0}:`r`n{1}"
        RebootTitle              = "Reboot Phone"
        RebootConfirmBody        = "Are you sure you want to reboot the phone ({0})?"
        RebootSent               = "Sent command: {0}."
        LogFolderName            = "ADB_Logs"
        AdbTimeout               = "ADB command timed out."
        HdrDate                  = "Timestamp       "
        HdrDevice                = "Device          "
        HdrSerial                = "ADB Serial      "
        HdrAndroid               = "Android / SDK   "
        HdrSecPatch              = "Security Patch  "
        HdrBuild                 = "Build / ROM     "
        HdrFingerprint           = "Fingerprint     "
        HdrKernel                = "Kernel          "
        LogcatTitle              = "Logcat"
        LogcatLblErr             = "Logcat (errors and app crashes)"
        LogcatLblAll             = "Logcat (full log)"
        LogcatFetching           = "Capturing logcat from phone..."
        LogcatPrefixErr          = "Logcat_Errors"
        LogcatErrTitle           = "The log could not be saved"
        LogcatTimeout            = "Timed out waiting for logcat from phone."
        LogcatEmpty              = "(No entries in logcat buffer)"
        LogcatSavedTitle         = "Log saved"
        LogcatSavedBody          = "{0} ({1}) in {2}."
        LiveLogTitle             = "Live Logcat"
        LiveLogHdr               = "Live Logcat (Bug Recording)"
        LiveLogStartedTitle      = "Recording the log live"
        LiveLogStartedBody       = "Reproduce the problem on the phone, then stop recording in the panel."
        LiveLogErrTitle          = "Live Logcat - Error"
        LiveLogStoppedTitle      = "Log recording ended"
        LiveLogStoppedBody       = "Saved captured log ({0}, {1}) in {2}."
        LiveLogSavedTitle        = "Live log saved"
        LiveLogSaveErrTitle      = "Live Logcat - Save Error"
        DmesgTitle               = "Kernel Log (dmesg)"
        DmesgFetching            = "Fetching kernel log from phone..."
        DmesgDeniedTitle         = "Kernel Log (dmesg) - Access Denied"
        DmesgDeniedBody          = "The kernel log needs root. Without root it is part of `“Full phone report (bugreport)`”."
        DmesgHdr                 = "Kernel Log (dmesg)"
        DmesgSavedTitle          = "Kernel log saved"
        DmesgErrTitle            = "Kernel Log (dmesg) - Error"
        BugTitle                 = "Phone report"
        BugBusyBody              = "The report is already being made. You will be told when it is ready."
        BugStartTitle            = "Collecting the phone report"
        BugStartBody             = "This takes 1 to 3 minutes. You will be told when it is ready."
        BugErrTitle              = "Bugreport.zip - Error"
        BugReadyTitle            = "Phone report ready"
        BugReadyBody             = "{0} ({1}) saved in {2}."
        BugFailTitle             = "No phone report was made"
        BugFailDefault           = "The phone sent no report. Check the connection."
        LogDirErrTitle           = "Logs Folder - Error"
        AdbRestartTray           = "Restarting the ADB server…"
        AdbRestartStatus         = "Restarting the ADB server…"
        AdbRestartDone           = "The ADB server is running."
        AdbHungTray              = "ADB is not responding — restarting it"
        AdbHungBody              = "The ADB server stopped responding. Restarting it."
        ConnTitle                = "Connected, {0}"
        ConnBody                 = "{0}{1}"
        UnauthStatus             = "Confirm on the phone"
        UnauthTitle              = "Accept this computer on the phone"
        UnauthBody               = "Unlock the phone and tap `“Allow`” in the USB debugging question."
        OfflineStatus            = "The phone is not responding"
        OfflineTitle             = "The phone is not responding"
        OfflineBody              = "The phone at {0} stopped responding. The old connection was removed. Turn on Wi-Fi on the phone and connect again."
        UsbNoAdbStatus           = "{0}: turn on USB debugging"
        UsbNoAdbTitle            = "{0} is on the cable, but ADB cannot see it"
        UsbNoAdbBody             = "Turn on `“USB debugging`” on the phone (Settings ▸ Developer options) and reconnect the cable."
        NoPhoneStatus            = "No phone"
        DisconnTitle             = "Phone disconnected"
        DisconnBody              = "No phone is connected."
        LimitTitle               = "Charge Limit"
        LimitDisabledBody        = "Charge limit has been disabled."
        LimitSetBody             = "Charge limit set to {0}%."
        PopupTitle               = "Charge Alert"
        PopupOnBody              = "A prominent popup alert with sound will appear when the limit is reached."
        PopupOffBody             = "Popup alert disabled — only a tray notification will appear."
        HookDialogTitle          = "Windows command at the limit"
        HookDialogHint           = "A command (CMD) that runs when the limit is reached, e.g. switching a plug off with curl or a USB port with uhubctl. Empty field = run nothing."
        HookSavedBody            = "Saved PC command to run at charge limit."
        HookClearedBody          = "Cleared custom PC command at charge limit."
        CutoffRootTitle          = "Charge Cutoff (root only)"
        CutoffOnBody             = "Enabled on-device hardware cutoff attempt (root only; without root the alert will still trigger)."
        CutoffTitle              = "Charge Cutoff"
        CutoffOffBody            = "Disabled on-device cutoff — only the alert will trigger at limit."
        ResumeDoneTitle          = "Charging resumed!"
        ResumeDoneBody           = "Restored normal battery charging on the phone."
        BridgeAutoOn             = "Enabled auto-starting Shizuku/Porter when phone connects."
        BridgeAutoOff            = "Disabled auto-starting Shizuku/Porter."
        LangChangedTitle         = "Language"
        LangChangedBody          = "The program is now in English."
        AutostartTitle           = "Windows Startup"
        AutostartOn              = "ADB Monitor will now start automatically with Windows."
        AutostartOff             = "Disabled automatic startup of ADB Monitor with Windows."
        AutostartErr             = "Could not update Windows startup setting: {0}"
        CapsRootOk               = "Root: YES ({0})"
        CapsRootDenied           = "Root: su found (access denied)"
        CapsRootNo               = "No root"
        CapsSummaryFmt           = "Android {0} (API {1}) · {2}"
        CapTagNoRoot             = "req. root"
        CapTagAndroid5           = "req. Android 5+"
        CapTagAndroid44          = "req. Android 4.4+"
        CapTagSamsung            = "Samsung only"
        MenuFeatureCompat        = "What works on this phone…"
        CompatTitle              = "Feature Compatibility for Connected Phone"
        CompatNoPhone            = "No phone connected via ADB — showing general feature requirements."
        CompatHeaderDevice       = "Device       : {0} ({1})"
        CompatHeaderAndroid      = "System       : Android {0} (API {1})"
        CompatHeaderRoot         = "Privileges   : {0}"
        CompatStatusOk           = "[OK]          "
        CompatStatusNo           = "[UNAVAILABLE] "
        CompatStatusNote         = "[NOTE]        "
        CompatReqNoRoot          = "no root"
        CompatReqRoot            = "ROOT REQUIRED"
        CompatAltDmesg           = "Without root: `“Full phone report (bugreport)`” contains the kernel log."
        CompatAltCutoff          = "Without root: use the reminder at the limit or a smart plug."
        CompatAltPair11          = "Older Android: connect the cable and choose `“Switch from cable to Wi-Fi`”."
        CompatAltSamsung         = "Download Mode (Odin) is supported on Samsung devices only."
        CompatAltSdMaid10        = "On Android 10 (API 29), MANAGE_EXTERNAL_STORAGE (Android 11+) is skipped cleanly; other ops work."
        CompatAltShizuku10       = "Up to Android 10 Shizuku and Porter are started over the USB cable; this program does it."
        CompatFeatBase           = "Core ADB (MTP, Screenshot, APK, URL, Text, Push)"
        CompatFeatWifiUsb        = "ADB over Wi-Fi from USB cable (tcpip 5555)"
        CompatFeatPair11         = "Wireless pairing without cable (adb pair)"
        CompatFeatBattery        = "Battery telemetry (W, A, V, ETA) + charge limit alert"
        CompatFeatCutoff         = "On-device hardware charge cutoff (sysfs)"
        CompatFeatShizuku        = "Shizuku / Porter / SD Maid SE over ADB"
        CompatFeatLogcat         = "Logcat (full dump, errors only, live recording)"
        CompatFeatBugreport      = "Full bug report (bugreport.zip incl. kernel log)"
        CompatFeatDmesg          = "Direct kernel log (dmesg)"
        CompatFeatScreenRec      = "Screen recording MP4 (screenrecord, up to 3 min)"
        CompatFeatScrcpy         = "Screen mirroring & recording (scrcpy)"
        CompatFeatDebloat        = "App manager (disabling, APK export, stopping)"
        CompatFeatRestore        = "Restore uninstalled apps (install-existing)"
        CompatFeatDownload       = "Reboot to Download Mode (Odin)"
        DevInfoRoot              = "Root"
        PairWarnOldAndroid       = "The active phone has Android {0} (API {1}). Pairing codes work from Android 11; switch an older phone from cable to Wi-Fi."
        UpdNewAvailAuto          = "Version {0} is available. Your settings will be kept."
        UpdApplyingTitle         = "Installing update v{0}!"
        UpdApplyingBody          = "Downloaded v{0}. ADB Monitor will now restart into the new version (settings preserved)."
        UpdAutoFail              = "Automatic update failed:`r`n{0}`r`n`r`nOpen the GitHub download page in your browser instead?"
        UpdNoScriptInZip         = "Could not find adb_monitor.ps1 inside the downloaded ZIP archive."
        UpdInvalidFile           = "Downloaded file is too small or corrupted."
        CapTagAndroid7           = "req. Android 7+"
        TextSentAscii            = "Typed clipboard text ({0} chars) on phone (non-ASCII characters normalized — ADB limitation)."
        TextNoAsciiLeft          = "Clipboard text has no characters supported by ADB input text (ASCII only)."
        AppMgrRestoreAndroid8    = "Restoring uninstalled apps works from Android 8."
        AutostartPortableWarn    = "ADB Monitor is running in Portable mode (e.g., from a USB drive).`r`nA Windows Startup shortcut will point to the current drive path ({0}) and will break if the drive is unplugged or gets another letter.`r`n`r`nEnable Windows Startup anyway?"
        UpdNoReleases            = "Repository {0} has no published GitHub Release yet.`r`nNote: Draft and Pre-release tags are not returned as the latest release.`r`n`r`nOpen the GitHub Releases page in your browser?"
        SelectFfmpegTitle        = "Select ffmpeg.exe"
        SelectFfmpegFilter       = "FFmpeg (ffmpeg.exe)|ffmpeg.exe|All files (*.*)|*.*"
        MenuPathFfmpeg           = "Select ffmpeg.exe…"
        MenuOpenTools            = "Open the tools folder"
        ToolsDirErrTitle         = "Tools Folder (tools\) - Error"
        MenuConvertVideo         = "Convert video (ffmpeg: GIF / smaller MP4 / MP3)..."
        ConvTitle                = "Video Conversion (ffmpeg)"
        ConvPickTitle            = "Select a video file to convert (e.g., screen recording)"
        ConvPickFilter           = "Video files (*.mp4;*.mkv;*.mov;*.webm;*.avi)|*.mp4;*.mkv;*.mov;*.webm;*.avi|All files (*.*)|*.*"
        ConvPrompt               = "Choose target format for: {0}"
        ConvOptMp4               = "Smaller MP4 (H.264, max 720p, CRF 26 — great for GitHub / Discord)"
        ConvOptGif               = "Animated GIF (12 fps, 480px width, high-quality palette)"
        ConvOptMp3               = "Extract Audio MP3 (192 kbps)"
        ConvBtnStart             = "Convert"
        ConvWorking              = "Converting {0} with ffmpeg (please wait)..."
        ConvDoneTitle            = "Conversion complete!"
        ConvDoneBody             = "Saved {0} ({1} -> {2})."
        ConvErrTitle             = "Video Conversion (ffmpeg) - Error"
        ConvErrMsg               = "Failed to convert video ({0})."
        ApkContainerEmpty        = "The archive {0} contains no APK files."
        ApkInfoTitle             = "Install on: {0}"
        ApkInfoParts             = "parts: {0}"
        ApkInfoTooNew            = "Needs Android SDK {0} or later, the phone has SDK {1}"
        ApkInfoInstall           = "&Install"
        ApkObbFail               = "{0}: app installed, but not all OBB files were copied."
        BundletoolMissing        = "{0} needs bundletool and Java (11 or later).`r`nPut bundletool-all-*.jar in the tools\bundletool folder or select it in Settings ▸ Tools."
        DropTitle                = "Drop files to phone"
        DropHint                 = "Drag files here`r`nAPK, APKS, XAPK, APKM, AAB: installation`r`nother files and folders: copied to Download"
        CrashTitle               = "App crash: {0}"
        CrashBody                = "{0}: {1}`r`nDetails saved in the logs folder."
        AppLogTitle              = "App log"
        AppLogOldAndroid         = "Filtering logcat by process (--pid) needs Android 7.0+."
        AppLogNotRunning         = "{0} is not running. Start it on the phone and try again."
        AppMgrBtnPerms           = "&Permissions…"
        AppMgrBtnDoze            = "&Battery saving…"
        AppMgrBtnAppLog          = "Save &log"
        AppMgrBtnUad             = "Download risk ratings (UAD)"
        BatHealthTitle           = "Battery health"
        BatHealthNA              = "n/a"
        BatHealthModel           = "Phone"
        BatHealthLevel           = "Level"
        BatHealthStatus          = "Charge status"
        BatHealthState           = "Health"
        BatHealthTemp            = "Temperature"
        BatHealthVolt            = "Voltage"
        BatHealthTech            = "Technology"
        BatHealthCharge          = "Charge now"
        BatHealthCycles          = "Charge cycles"
        BatHealthFull            = "Full capacity"
        BatHealthDesign          = "Design capacity"
        BatHealthPct             = "Health (full/design)"
        BatHealthNote            = "Data comes from dumpsys battery and sysfs. Cycles and capacity are reported only by some vendors (usually Android 14+ or root)."
        DiagTitle                = "ADB Monitor report"
        DiagSaved                = "Saved diagnostic report to {0}."
        DozeTitle                = "Battery saving"
        DozeSystem               = "{0} is on the system whitelist - it cannot be changed."
        DozeAskRemove            = "{0} is excluded from battery optimization.`r`nRestore optimization (better for battery)?"
        DozeAskAdd               = "Exclude {0} from battery optimization?`r`nThe app will be able to run in the background (e.g. notifications), at the cost of battery."
        DozeFail                 = "Failed: {0}"
        GnirNoApk                = "gnirehtet.apk not found next to gnirehtet.exe. Download the full gnirehtet (Rust) package into tools\gnirehtet."
        GnirStarted              = "Sharing the PC internet with the phone (reverse tethering) is on. Accept the VPN request on the phone."
        GnirStopped              = "Reverse tethering (gnirehtet) stopped."
        MdnsTitle                = "Connect over Wi-Fi"
        MdnsHint                 = "The phone and the PC must be on the same Wi-Fi network. The list shows phones with Android 11 or later that have `“Wireless debugging`” turned on."
        MdnsConnect              = "&Connect"
        MdnsTagPair              = "needs a code"
        MdnsTagConnect           = "ready"
        MdnsNone                 = "Nothing found. Turn on `“Wireless debugging`” on the phone and click Refresh."
        MdnsConnected            = "Connected to {0}"
        MdnsConnectFail          = "Could not connect to {0}:`r`n{1}"
        MenuBatHealth            = "Battery health…"
        MenuCrashWatch           = "Notify about app crashes"
        MenuDiag                 = "ADB Monitor report to share…"
        MenuDropWin              = "Window for dropping files"
        MenuGnirehtet            = "Internet from the PC over USB (gnirehtet)"
        MenuGnirehtetStop        = "Stop internet from the PC"
        MenuPathAapt2            = "Select aapt2.exe…"
        MenuPathBundletool       = "Select bundletool.jar…"
        MenuPathGnir             = "Select gnirehtet.exe…"
        MenuPhoneSet             = "Phone settings"
        MenuPortFwd              = "Port forwarding…"
        MenuPsAnim05             = "Animations: faster (0.5×)"
        MenuPsAnim1              = "Animations: normal (1×)"
        MenuPsAnim0              = "Animations: off"
        MenuPsDarkOn             = "Dark mode: on"
        MenuPsDarkOff            = "Dark mode: off"
        MenuPsStayOn             = "Stay awake while charging"
        MenuPsStayOff            = "Turn the screen off as usual"
        MenuPsDpi                = "Screen density (DPI)..."
        MenuPsRes                = "Screen resolution..."
        MenuPsReset              = "Restore factory density and resolution"
        MenuPlug                 = "Smart plug at the limit…"
        MenuScrcpyAudioRec       = "Record picture and sound without a window (MKV)"
        MenuScrcpyAudioRecStop   = "Stop recording picture and sound"
        MenuScrcpyCamera         = "Picture from the phone camera"
        MenuScrcpyNewDisp        = "App on a separate display…"
        MenuScrcpyOtg            = "PC keyboard and mouse on the phone (OTG)"
        MenuSideload             = "Install an OTA update from a file…"
        MenuToasts               = "Windows notifications"
        MenuUadUpdate            = "Download app risk ratings (UAD)"
        NeedAndroid              = "This feature needs {0} or newer."
        OtgUsbOnly               = "OTG mode works over USB cable only."
        OtgConfirm               = "OTG mode takes over the phone: until the scrcpy window is closed ADB will not work and background jobs will be stopped. Start it?"
        OtgTray                  = "OTG mode — ADB paused"
        OtgStarted               = "OTG mode started. Close the scrcpy window to return to ADB."
        OtgEnded                 = "OTG mode ended - ADB resumed."
        PermTitle                = "App permissions"
        PermNone                 = "{0} has no changeable permissions."
        PermDialogTitle          = "Permissions: {0}"
        PermHint                 = "Checked = granted. Change carefully - revoking a permission may stop the app."
        PermApply                = "Apply"
        PermPartial              = "Changed: {0}. Errors: {1}"
        PermDone                 = "Changed {0} permissions for {1}."
        PhoneSetTitle            = "Phone settings"
        PhoneSetDone             = "Android accepted the settings command."
        PhoneSetFail             = "Could not change the setting (the phone may have refused)."
        PhoneDpiTitle            = "Screen density (DPI)"
        PhoneDpiPrompt           = "Physical: {0}, current: {1}. Enter a new value (120-800):"
        PhoneResTitle            = "Screen resolution"
        PhoneResPrompt           = "Physical: {0}, current: {1}. Enter a new one (e.g. 1080x2400):"
        PhoneValueInvalid        = "Invalid value."
        PhoneKeepPrompt          = "Keep the new display setting?`r`nNo (default) = restore the previous one."
        PhoneReverted            = "Previous display setting restored."
        PlugTitle                = "Smart plug at charge limit"
        PlugLblType              = "Plug type:"
        PlugTypeNone             = "(disabled)"
        PlugLblHost              = "Address (IP / HA URL):"
        PlugLblEntity            = "HA entity (switch.xxx):"
        PlugLblToken             = "HA token:"
        PlugTokenSaved           = "Token saved (DPAPI-encrypted). Type a new one to change it."
        PlugTokenHint            = "Long-lived access token from your Home Assistant profile. Stored encrypted (DPAPI)."
        PlugAutoOn               = "Switch the plug on again when the battery drops 5% below the limit"
        PlugHelp                 = "When a non-rooted phone reaches the limit, ADB Monitor switches off the charger's plug. Shelly/Tasmota: local IP address. Home Assistant: e.g. https://homeassistant.local:8123."
        PlugTestOff              = "Test: off"
        PlugTestOn               = "Test: on"
        PlugTestResult           = "Result: {0}"
        PlugSaved                = "Smart plug settings saved."
        PlugBadConfig            = "Invalid plug address or entity."
        PlugNoToken              = "Home Assistant token missing."
        PlugOffBody              = "Battery {0}% - smart plug with the charger switched off."
        PortTitle                = "Port forwarding"
        PortTypeReverse          = "reverse: phone -> PC"
        PortTypeForward          = "forward: PC -> phone"
        PortHint                 = "reverse lets an app on the phone reach localhost:PORT on the PC (e.g. a dev server). forward is the other way round."
        PortBtnAdd               = "Add"
        PortBtnRemove            = "Remove selected"
        PortRowReverse           = "reverse  phone {0}  ->  PC {1}"
        PortRowForward           = "forward  PC {0}  ->  phone {1}"
        PortNone                 = "(no forwards)"
        PortInvalid              = "Enter ports between 1 and 65535."
        RiskCritical             = "package critical for the system (bootloop risk)"
        RiskUadUnsafe            = "UAD list: 'Unsafe' - removal can break the system"
        RiskUadExpert            = "UAD list: 'Expert' - for advanced users only"
        RiskUadAdvanced          = "UAD list: 'Advanced' - may break important features"
        RiskImportant            = "important system component (phone, SMS, Google Play, network)"
        RiskBlockedMsg           = "Action '{1}' for {0} is BLOCKED:`r`n{2}`r`n`r`nThis safeguard prevents bootloops and data loss."
        RiskWarnMsg              = "WARNING - {0}:`r`n{2}`r`n`r`nReally run '{1}'?"
        ScrcpyTooOld             = "This feature needs scrcpy {0} or newer (you have {1})."
        ScrcpyAudioRecStarted    = "Recording video and audio: {0}. Stop it from the scrcpy menu."
        ScrcpyRecEmpty           = "The scrcpy recording is empty or was not created."
        ScrcpyNewDispTitle       = "scrcpy virtual display"
        ScrcpyNewDispPrompt      = "Package name of the app to start (empty = blank display):"
        SelectAapt2Title         = "Select aapt2.exe"
        SelectAapt2Filter        = "aapt2.exe|aapt2.exe|Programs (*.exe)|*.exe"
        SelectBundletoolTitle    = "Select bundletool (.jar)"
        SelectBundletoolFilter   = "bundletool (*.jar)|*.jar"
        SelectGnirTitle          = "Select gnirehtet.exe"
        SelectGnirFilter         = "gnirehtet.exe|gnirehtet.exe|Programs (*.exe)|*.exe"
        SideloadTitle            = "OTA update (sideload)"
        SideloadIntro            = "1. Restart the phone to recovery (panel ▸ ⋯ ▸ Restart the phone).`r`n2. In recovery choose `“Apply update from ADB`”.`r`n3. Click OK and pick the official OTA file (.zip) for THIS model.`r`n`r`nA wrong file can damage the system."
        SideloadNoDevice         = "No phone in sideload mode. Choose 'Apply update from ADB' in recovery and try again."
        SideloadPick             = "Select the OTA file (.zip)"
        SideloadConfirm          = "Flash {0} ({1}) to device {2}?`r`nDo not unplug the cable until it finishes."
        SideloadStarted          = "Sending {0}... Do not unplug the cable."
        SideloadDone             = "{0} sent. Finish the installation in recovery."
        SideloadFail             = "Sideload failed: {0}"
        ToolPathSaved            = "Path saved: {0}"
        UadTitle                 = "UAD list"
        UadDownloading           = "Downloading the Universal Android Debloater package list..."
        UadInvalid               = "The downloaded file does not look like a UAD list."
        UadDone                  = "UAD list saved ({0} packages)."
        UadFail                  = "Could not download the UAD list: {0}"
        UadUnknownPkg            = "The UAD list has no description of this app."
        UadNoList                = "To see descriptions and risk ratings, click `“Download risk ratings (UAD)`”."
        UpdNoHash                = "Missing SHA-256 for {0}. Only manual installation is available."
        UpdHashMismatch          = "The SHA-256 of the downloaded file does not match the published one - update aborted (file deleted)."
        UpdSignatureMismatch     = "The new version is not validly signed with the same certificate as the current one - update aborted."
        CutReasonNoRoot          = "root access was not granted"
        CutReasonUnsupported     = "this phone does not support cut-off"
        CutReasonTimeout         = "the phone did not respond"
        CutReasonNotSaved        = "the charging state could not be saved"
        CutReasonUnknown         = "the phone did not confirm the command"
        CutReasonPlug            = "plug: {0}"
        CutFailedBody            = "Battery is at {0}%, but charging could not be stopped ({1}). Unplug the charger."
        ResumeFailed             = "Charging could not be resumed. Next try in {0} min. You can also choose: panel ▸ Battery ▸ Resume charging."
        LimitHintBody            = "You can set a reminder at 80% to save the battery: panel ▸ Battery ▸ Charge limit."
        HttpTimeout              = "the server did not respond in time"
        OperationStopped         = "Stopped as requested."
        BtnStop                  = "S&top"
        WaitPhone                = "Waiting for the phone…"
        WaitPlug                 = "Contacting the smart plug…"
        PlugBusy                 = "the previous command is still running"
        PlugErrHost              = "Enter the plug's IP address or name, e.g. 192.168.1.60."
        PlugErrHaHost            = "Enter the Home Assistant address starting with https://, e.g. https://home.local:8123."
        PlugErrEntity            = "Enter the entity, e.g. switch.charger."
        PlugTesting              = "Checking the connection to the plug…"
        PlugTestOk               = "the plug responded correctly."
        BtnCopied                = "Copied"
        BtnNext                  = "Next"
        BtnOpenPage              = "Open page"
        WaitDownload             = "Downloading: {0}"
        WaitBattery              = "Reading the battery…"
        WaitBridge               = "Starting: {0}"
        WaitShot                 = "Taking a screenshot…"
        WaitWifi                 = "Connecting over Wi-Fi…"
        PhoneChanged             = "The active phone changed in the meantime. Nothing was sent — try again."
        ConfigDamagedBody        = "The settings file was damaged, so default settings are used. Copy: {0}"
        AdbMissingShort          = "adb.exe is missing"
        AdbMissingBody           = "adb.exe was not found in {0}. Select it in Settings ▸ Tools."
        AdbRetryBody             = "ADB did not answer. Trying again in 3 seconds."
        AdbGaveUpShort           = "ADB is not responding"
        AdbGaveUpBody            = "Restarting ADB three times did not help. Unplug and reconnect the phone, then choose `“Check now`”."
        StateConnected           = "Connected, {0}"
        StateConfirm             = "Confirm on the phone"
        StateWaiting             = "Service mode"
        StateNoAnswer            = "ADB is not responding"
        StateNoAccess            = "No access to the phone"
        StateNoPhone             = "No phone"
        AuthorizingStatus        = "The phone is confirming the connection…"
        NoPermStatus             = "Windows cannot access the phone"
        NoPermBody               = "Unplug the cable and connect it again. If that does not help, install the USB driver of the phone maker."
        RecoveryStatus           = "Phone in recovery mode"
        RecoveryBody             = "The phone is in recovery mode. Start it normally to use all features."
        SideloadStatus           = "Phone waiting for an OTA file"
        SideloadStateBody        = "The phone is in sideload mode and waits for an update file."
        OfflineUsbBody           = "The phone on the USB cable is not responding. Unlock the screen or reconnect the cable."
        CapsReading              = "Reading phone data…"
        ChargingAt               = "charging {0}"
        BatDischarging           = "Discharging"
        BatNotcharging           = "Not charging"
        BatUnknown               = "unknown"
        BatGood                  = "good"
        BatOverheat              = "overheated"
        BatDead                  = "dead"
        BatOvervoltage           = "voltage too high"
        BatFailure               = "failure"
        BatCold                  = "too cold"
        TrayStatusHint           = "Opens the phone panel"
        TrayShot                 = "Take a &screenshot"
        TrayMirror               = "S&how screen"
        TrayRecord               = "&Record screen"
        TraySend                 = "Send &files…"
        TrayDevices              = "&Devices"
        TrayPanel                = "Open &panel"
        TraySettings             = "Se&ttings…"
        PanelShot                = "Screenshot"
        PanelMirror              = "Screen"
        PanelRecord              = "Record"
        PanelRecordStop          = "Stop"
        PanelSend                = "Send…"
        PanelApps                = "&Apps ▾"
        PanelFiles               = "&Files ▾"
        PanelBattery             = "&Battery ▾"
        PanelDiagnostics         = "&Diagnostics ▾"
        PanelMore                = "⋯"
        PanelMoreName            = "More commands"
        PanelDrop                = "Drop APKs or files here"
        PanelChange              = "&Change…"
        PanelLimitOff            = "Charge limit: off"
        PanelLimit               = "Limit {0}%: {1}"
        LimitHowNotice           = "reminder"
        LimitHowRoot             = "cut-off on the phone"
        LimitHowPlug             = "plug switched off"
        LimitHowActive           = "charging is cut off"
        PanelRunning             = "Running: {0}"
        StepsTitle               = "Connect a phone in three steps"
        Step1                    = "Connect the phone with a USB data cable and unlock its screen."
        Step2                    = "Turn on `“USB debugging`” on the phone: Settings ▸ Developer options."
        Step3                    = "Tap `“Allow`” in the question that appears on the phone."
        StepsPickAdb             = "Select adb.exe…"
        Job_push                 = "Copying to the phone"
        Job_apk                  = "App installation"
        Job_bundle               = "App installation (bundletool)"
        Job_sideload             = "OTA update"
        Job_recpull              = "Downloading the recording"
        Job_apkpull              = "APK export"
        Job_bridge               = "Starting Shizuku / Porter"
        Job_scrcpyrec            = "scrcpy recording"
        Job_convert              = "Video conversion"
        Job_bugreport            = "Phone bug report"
        Job_screenrec            = "Screen recording"
        Job_drops                = "Files waiting to be sent"
        Job_logcat               = "Live log"
        Job_gnirehtet            = "Internet from the PC"
        JobProgress              = "{0} of {1}"
        JobStopped               = "Stopped: {0}"
        JobsRunning              = "In progress: {0}"
        JobsHistory              = "Latest results"
        HistoryEmpty             = "No finished jobs. Results of copying and installing will appear here."
        JobColName               = "Job"
        JobColTime               = "Time"
        JobColWhen               = "Time"
        JobColResult             = "Result"
        JobShowFile              = "Sho&w file"
        ExitTitle                = "Exit ADB Monitor"
        ExitBody                 = "These jobs are still running:"
        ExitWait                 = "Exit when done"
        ExitStop                 = "Stop and exit"
        ExitBack                 = "Back"
        ExitSideload             = "The OTA update cannot be stopped: the phone might not start again."
        ExitWaiting              = "The program will close by itself when the jobs are done."
        StorageCard              = "SD card"
        StoragePhone             = "phone storage"
        DropBtnBoth              = "Install and copy"
        DropBtnCopy              = "Copy only"
        ShotDoneFile             = "{0} — saved. Copying to the clipboard failed."
        MenuWifiWindow           = "Connect over Wi-Fi…"
        WifiBtnFromUsb           = "Switch from &cable to Wi-Fi"
        WifiBtnCode              = "Pair with a &code…"
        MdnsSearching            = "Looking for phones on the network…"
        MdnsFail                 = "Could not search the network: {0}"
        MdnsCount                = "Phones found: {0}"
        MdnsColAddress           = "Address"
        MdnsColState             = "Next step"
        MdnsColName              = "Network name"
        PairErrAddr              = "Enter an address and port, e.g. 192.168.1.50:37123."
        PairErrCode              = "The code has 6 digits."
        PairErrConn              = "Enter the connection address and port, or leave this field empty."
        PairWorking              = "Pairing…"
        PairConnecting           = "Connecting to {0}…"
        ApkCompatible            = "Works on this phone"
        ApkCompatUnknown         = "Compatibility with the phone could not be checked"
        ApkWrongAbi              = "Built for another processor ({0}), the phone has {1}"
        ApkChecking              = "Checking the version on the phone…"
        ApkNewInstall            = "New app on this phone"
        ApkUpdate                = "Update {0} → {1}, data is kept"
        ApkSame                  = "The same version {0} is already installed"
        ApkOlder                 = "The phone has the newer version {0}. Android may refuse to install {1}"
        ApkAsks                  = "Asks for: {0}"
        ApkAsksNone              = "Asks for no sensitive permissions"
        ApkAllPerms              = "&All ({0})"
        PermCamera               = "camera"
        PermMic                  = "microphone"
        PermLocation             = "location"
        PermContacts             = "contacts"
        PermSms                  = "text messages"
        PermCalls                = "phone and calls"
        PermCalendar             = "calendar"
        PermFiles                = "files and photos"
        PermOverlay              = "drawing over other apps"
        AppBtnName               = "Show na&me"
        AppGrpInfo               = "Information"
        AppGrpState              = "State"
        AppGrpRisk               = "Risky"
        AppColName               = "Name"
        AppColPackage            = "Package"
        AppColRisk               = "Risk"
        AppColState              = "State"
        AppState_enabled         = "on"
        AppState_disabled        = "off"
        AppState_removed         = "uninstalled"
        AppRiskLow               = "low"
        AppRiskHigh              = "! high"
        AppRiskBlocked           = "× blocked"
        AppMgrCount              = "{0} of {1} apps"
        AppMgrLoading            = "Reading the app list…"
        AppMgrPartial            = "the phone sent an incomplete list"
        AppMgrLoadFail           = "The list could not be read: {0} The data shown may be old. Click Refresh."
        AppPickOne               = "Choose an app from the list"
        AppNameNoTool            = "Names are read by aapt2. Select it in Settings ▸ Tools."
        AppNameReading           = "Reading the name: {0}"
        AppNameFail              = "The name could not be read: {0}"
        AppExportTitle           = "APK export"
        AppAct_stop              = "Stop"
        AppAct_disable           = "Disable"
        AppAct_clear             = "Clear data"
        AppAct_uninstall         = "Uninstall"
        AppAct_restore           = "Restore"
        AppAskStop               = "Stop the app {0}? Unsaved data in it will be lost."
        AppDoneStop              = "Stopped: {0}"
        AppDoneDisable           = "Disabled: {0}"
        AppDoneClear             = "Data deleted: {0}"
        AppDoneUninstall         = "Uninstalled: {0}"
        AppDoneRestore           = "Restored: {0}"
        DozeAdded                = "{0} can now run in the background without limits."
        DozeRemoved              = "{0} is subject to battery saving again."
        PortLblPc                = "Port on the PC"
        PortLblPhone             = "Port on the phone"
        ScrcpyMirrorFail         = "The screen view does not work: {0} Check the cable and the permission on the phone."
        ScrcpyRecFail            = "No recording was made: {0}"
        ScrcpyLost               = "the phone was disconnected."
        ScrcpyHintPhone          = "the phone is not ready (unlock it and allow debugging)."
        ScrcpyHintEncoder        = "this phone does not support the chosen encoder. Use the low-bandwidth mode."
        ScrcpyHintOther          = "scrcpy ended with an error. Details are in the program log."
        UpdWeeklyFound           = "Version {0} is available. Open the panel ▸ ⋯ ▸ Check for updates."
        UpdBtnUpdate             = "&Update"
        UpdBtnNotes              = "&What’s new"
        UpdBtnLater              = "&Later"
        UpdNotesTitle            = "What’s new in version {0}"
        UpdRepoInvalid           = "Enter the name as owner/repository."
        UpdRepoForeign           = "The program will download and run new versions from `“{0}`”. Whoever controls that repository can run code on this computer. Change it?"
        UpdStillRunning          = "The previous version is still running, so nothing was changed. Close ADB Monitor and try again."
        ConsentTitle             = "Checking for updates"
        ConsentBody              = "Check once a week whether a new version is available? The program then asks GitHub and sends no data about your phone. You can change this in Settings."
        ConsentYes               = "Yes, once a week"
        ConsentNo                = "No"
        SetPageGeneral           = "General"
        SetPageBattery           = "Battery"
        SetPageTools             = "Tools"
        SetPageUpdates           = "Updates"
        SetPageAdvanced          = "Advanced"
        SetAdvanced              = "Show &advanced features"
        SetResults               = "Save results in"
        SetBrowse                = "…"
        SetLimit                 = "Charge limit"
        SetLimitNote             = "At the limit the program reminds you to unplug the charger. It stops charging by itself only with a smart plug or on a rooted phone."
        SetHook                  = "Windows command at the limit"
        SetVersion               = "Version"
        SetLastCheck             = "Last check"
        SetNever                 = "not yet"
        SetWeekly                = "Check once a &week"
        SetWeeklyNote            = "The program asks GitHub for the latest version number. It installs it only when you agree."
        SetCheckNow              = "Check &now"
        SetClassic               = "&Classic menu (all commands in the tray menu)"
        ToolFound                = "found"
        ToolMissing              = "missing"
        ToolPick                 = "Select…"
        MenuDiagWindow           = "Connection check and logs…"
        DiagWindowTitle          = "Diagnostics"
        DiagSecConnection        = "Connection"
        DiagSecLogs              = "Logs"
        DiagSecReports           = "Reports"
        DiagAdbFound             = "adb.exe found ({0})"
        DiagServerOk             = "the ADB server is running"
        DiagServerWait           = "the ADB server has not answered yet"
        DiagServerBad            = "the ADB server is not responding"
        DiagPhoneOk              = "{0}: phone authorised, {1}"
        DiagTimeout              = "last ADB timeout: {0}"
        DiagRestarts             = "ADB server restarts: {0}"
        DiagRestartAdb           = "&Restart the ADB server"
        DiagApp                  = "App"
        DiagAllApps              = "All"
        DiagRange                = "Range"
        DiagRangeErr             = "Errors only"
        DiagRangeAll             = "Everything"
        DiagSaveLog              = "&Save log"
        DiagLiveStart            = "Record &live"
        DiagLiveStop             = "Stop and save"
        DiagOpenLogs             = "&Log folder"
        DiagBugreport            = "Full phone report (&bugreport)"
        DiagOwnReport            = "ADB &Monitor report to share"
        DiagBadPackage           = "Choose an app from the list or type a package name, e.g. com.example.app."
        UnexpectedErr            = "Something went wrong. Details are in the program log."
        AppRiskUnknown           = "? not rated"
    }
}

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

# --- System tray icons (embedded USB icons: green / gray / red / orange + external .ico support) ---
$script:IconConnectedBase64    = "iVBORw0KGgoAAAANSUhEUgAAACAAAAAgCAYAAABzenr0AAAEIklEQVR42q3XS4hcRRQG4K/qdvdMTx4jEUEjig9EfGAQQQRBCAq6Ed3EvSDEjbhQBA1Jdyeg6DIuxBDFjZsoggtFceFCFDeuFMXoIgsxKILPzExP33vLRapnuufR0x2t4dJzi1Pn/uc/5/xVFWw1Ohp6Sl1HzHveioFLGXOa+t7WdXjN54bRmOggmBPtAgszfnwZceeVkwEkSQC/ueA11JIgSNmizr9xbF1USw4L9kuqSwcwdJ38rufYTAx0PaqwfwTsJQIYwnjGLpfZZ0VLQ9LUN/ALaLpCoW0Fpcq1fnZeMY3jnVIQci0kuyWVD8y7ScTAl3oO5qJ9TfSQQsJ5P7sdVV7t/2BgCKiFVv6/OTLfFNbeW7O4jDt0QdjwvqgtaovYOzK/R1s0Lwou8880sc+SAvhLsui0JVdl2D+OWL5ryVkDCX/YbbAJ/CUBGDpJglKt6+iWdj0nt+iCOLn+dwYQxlLUV+hoOSfaK9kn+Tb3+AOib7Lt6Px6EGE2AOeFLEP9vLR2ytK2UN/ZQmxuUwuorSLZvzWIxpaRv650CsFNVhFcpeNDQTVWF5Pr53qriK5xSOGwQWYibaR5/L0joCU4o+Vhq2pBnK25yHHXmqLKp/72iAUXdKVRdSy22AUrBx2xx2HLyjWbUqWUJj6VSqnMCQl5VyjtdqOkrecjtym8sw4gbGAj6WgIvtN0Q96E45SUJw1BC31Ua95rBSq/Sm7UszSaijjiYDgWJItqcep8U2sJKmctOSH5R5FBEdQi9mha3PCtLaOLTNfDI3KVJJXkcT3H1B4UlBtKbr2tu+uBxakkePKozCv0vajniwzpFlFBbsWh18Fmv5vbcF6wsi2AOkcyVMjKnIYlX4mO64i4TsNJFZK4UyhxhkhrDTGfh1J2f1FoCo/rqfTUOK1hQaWehsnpAcyJSmfVBhqCWqmtMNBxzNdIjnnagoP6SmG6A0mcKvImVr0nOSA6JFi1W9MFn+MVSXDczZpe0ldt0pf/BCCtUf22nhUd7+t7TOUnPKEr6Qpqb2hoj4iQ/4uBaKDW9KaOe8AJ7/vVAT3fC5LacxbcOwv12wNYGddqQcinu0VNHzjqLrDXX1m+7zCnZ3k26iczkDbIUBAMVNin5WMdd+spnREFb4la+YYQJiazuVneNutAW7I8JiBDEIVVtZbLFT7R9aRv3WfenZZVU1Cf8pHNdtvxReF8ypzL/aDh6nyTi5vYKfIZuMZqvitNKuKLm9EfVlzvZX+O3q7imOkZhVf18Yn5vJXKojN8gqBW6ysNVNt8fN0+GWgLgk+97E+HFKM1Nh7doXz3S4644Du7tEQh69/wT55pCIo1YR5/wtq6BS3Lzhl4VhLcOvlEZI2ejis1vSi5X21BrSmIU/R4ktSCUmFZ8JmBF/Sc23CxBf8CqJB7ouIHQqQAAAAASUVORK5CYII="
$script:IconDisconnectedBase64 = "iVBORw0KGgoAAAANSUhEUgAAACAAAAAgCAYAAABzenr0AAAFeUlEQVR42q1XzYscRRR/71XXTH/sZjcrgs4hB8VLVvHkzYsmQQWDHtyIige99EkQ4gcqblWZjZKjySHsIMSLoFnNLSAKevDiH7BEEA97SUZFUJNMd3VXdz0P6ZbOZHZ3NklB09XVVa9+9T5+7xXClKaUCowxldb6gzAM37PWOriN1u/3ZVEUX2it01bm5JxgJwGI2CeiBAAgjuM9bZ7nORARAMCOC3cEwMyMiAAAf43H47MA4G8MITdTfPOm7joi8sycIuKAmevbBtAIA2b+2xizuhcNaK2fF0IMOmBvD0CL4/jx48ni4uKStbYXBAFLKQvn3B8AAFLKe4UQkbUWqqqqDxw4cGU0GolZBO9mAmx8gefm5riu64thGD5EROCc+9kY80TjtGeJ6GkhBAPA6MqVKw8DQN2YD+6GBlpAPQDoNX3ZGZeI2H739iKTdokCnPheiKKIoigiANjXGZ+PoojCMCREXLx+/TrOCmAmEwAAXL16lRcWFj7Lsuz+Jrx+60z9OsuyX51zDAD/zM3NOZxF/zPwALZAqqryWusPp80zxpyeEgXEzHcEALsmKopCKKV6W1tbtG/fPl5aWuJLly7VAACHDx+mzc1NAgDojncOgXsCMBqNsOGholGCHw6H2XZCNjY2biGb5eVlj4jgvS8BgAeDAW53ylvGmBkQkbXWX4Rh+LK19joz/4SIddcvdmmPR1G0UBTFt5ubm882IBEAeCcAqJRCAOgh4vler3e0LEuPiNTr7Sm6oCxLYGYvpaS6rn+8du3ac3Ecj7XW3GVHmsiCwhjjEfHd+fn5o2VZVgBAzAzW2tpaWxdFUbX9yaf7j294IDnnqiRJnkiS5CNjjN/Y2KDtNIAAwEqpABF/kVI+4Jy7CWQjFJoTTHKI7zBnV64XQkBd138y84PGmKxriq7wthsz84L3nrr2ZmYQQqCUEqWU1MmEAABeSklSSgyCACfCD733BADzUsqFib2mMiG1au9uEAQBAMDfzrmnyrI8lyQJAUAFAC6OYyrL8hvn3CHv/e9SSpgAeFNYa61xRyqeQsGAiJVz7hljzHfGmNezLDsXRVEQRZHMsuyb0Wj0kjHmB+fck8ycT3Nw5xzumgvCMMTJUGu0IYjoCADA+vq6VEq9bq39Ms/zi8x8rJ0rhDhCRHIy3O64Hqjr2sdxfEJrzWmanlRKkVLqpQ5vuNXV1TeiKPrUWst3JRlNaIGstVW/31/TWsfMrJRSLe+DUurdfr//SVEUNTPTrMmI9kIu3nsWQgAzPzoYDHAwGIi28kHER6SU4L33s26+VwA+SRKZZdkFrfXR/fv3+zRN3XA4dMvLy6i1fmU8Hn+eJImcEgF3bAIvpcQ8zy8w84tpmgbD4dAppd4BgLljx46trq+vyzRNX9Nak5TyVeecn+WAtwCw1vKUShb9jfZ2e7lYXV19IwzDU0QEWusiTdOTTeFyfHFxcQURQ56hIAi2uw9MDiGiEEJ8uba29lxVVS+EYXi6KIqKmSGKorUmiQ0R8SsiiqqqajXQymIpJe8KIIoizvPcT/gROeeg3+8/VpblJhEtFUXB3nuBiGit9UEQnKiq6s1er3dPURSAiJPq56Zkm+6E7YaXL1+2iGgR0XdNgYhQlqUnoiXvfXNp+r9ko6qqWAhxT5O+byIxRGRmLq214yZsp6ZjPn/+vDhz5kwBAN+HYUje+6pRYfuQ995vQ9/Q/KPuGmZ2URQhIv546tSpf1dWVsS29cDKyopnZmTmD8bj8S9JkvSICIkImwaISJ1+98HmHyAituviOO7leb7lnHuLmfHgwYM7VkTQXj6VUvdJKT9m5kPe+9h7Lxu74u6kyR4RKyFEjog/OefeN8ZsTVxsAQDgP1u3EdadYwhBAAAAAElFTkSuQmCC"
$script:IconUsbNoAdbBase64     = "iVBORw0KGgoAAAANSUhEUgAAACAAAAAgCAYAAABzenr0AAADIklEQVR42q2Xv2sVQRDHP3v3EjUSE3+S+KOIYCEoltYiQUsr/wCbVGlFjT9A0FawSSOGFHZJI2gjmMJG/QMsVNDKqESjYKLmvbuxuFkyrHv37vLewrL3dmdnvzs78515jkgTaDnoCMwAV4E2W2sDwCMHU15nKNDqomAbsJPe2lDVYjcAouMKMAvkgDPzuY5JsC8HpoCDQNYLAN9WHdxscm2BCwpA+gEgkeIp9gCDqvQv8EXX9wM79DsDPgFpHcXdADjzFAI8AY7p3EsHZ3RxFjivMsvAiW6mb2oB3wa1ew+33j5gZGq3uhbwbcQ43C4zP2zmRyP7+gJAgAfAuP5+b9YWgLcq80N5w/UTgANyBzdKhO5HoiDpCYAUh1olqRTvmxinzAwPJMZS1gGdVFijDIBzIFKEGnr79YqLZJELeJLaUF2uFgAV9JztQ25c4KkeVNfBJnQ8IpA6aIterIq9nBSks13gsRTIMx230v3e5wLDqttVAWjpeEs3to2yjva2+Q67XcsDHfdUd1rldAi0BN4p+vD2ufas5La5OdjOZwLLopnRWiEpSZ+ecFwkLH105EH2S8x6uCdRshr5L8nEEk9JegVYBc4BcyrTUdJJgEXgLPA52BMCIerI5glGBb4Zk3sztgVOG/mHxswLorlA4LjAutnrx3WBwyFJtUrYL+apKTAJvBIYcHBJihQ8DFw06XdSE5M0yQnWArsFvgfobUjN2FuIYTqB6cBZu1qgCQAbUnc0WhLTr5hwzYPIKQWQNKwHPIudUvOmxvQnjfM5aK657hMsqtlTszfVcS7Cnn15Ak8yi2p67/GXBW7rt5+bD8iqMYBYGOb6tkeN/LS55YyZ32fCMN8qgJWIBUTgtRSZcdo4pXfM6wIHBJaCPV7HmsChOgBGBL6WRIEE1gkBrkTkvcwvKf4ndI2CP9rzyJ+KXP8bSEBYvkraG6FgHz0bwFoQTZsAtGpJXVEFPTNcL6YnJQeEScnu8QXqkoOfeoZUFSROYEzgTQ+FSNg/CEz4gqeq7kc268Ex4K5muCHl96QGyYhaogP8Bl4A1xx8jJVk/wBxmn/o7+g0jgAAAABJRU5ErkJggg=="
$script:IconWarningBase64      = "iVBORw0KGgoAAAANSUhEUgAAACAAAAAgCAYAAABzenr0AAAEZ0lEQVR42q3XT4hkVxUG8N+9r/703+lhguCMBJOoETeGGBBBEBoXrqJuMgunUQaEcZdNUEwwMxMhAXdmk03UYGey6IiQRQTJohcSd650DI4iAUNAEZxJqqu7qt57x0W97q7pru6uTubBpXi37j33O+d+55zvJVOe2NRKq8pY94xlP9YzctonYUFb3410yZW4qpWuKw8ua51gpCtblLB8SgA9ZISF45a1TjATEsJ/feAlSS0kSTT/181vPrCvxhXZBVQfBwAF+F9a8+xpAhCv+rbChQmwHxFA42H82qK2cwY6loSegU/7N3jPJ8ybN0CobHl/D/pJhmegEknYFmpvmvcX3NT2alpVplWl7CX8VXYTm85ro2p2uxcR2GVEB53mrT0x35b23junMZlP8P+gDysWZYsyzkysW96bT866PYvvs0QgJgz1hCUv6znfwP7HBIDf+NAtI4Hb5oyMZgPRmokDIWmp0yU/mbroO16ckgX5eP6fACDGh+9f0ZwiNnTclJ0Tzou9HH9I9nazdnd+uI8vHB2N6QCWpUREMmi21umK/jGOHCo2cUPd7B0mIi5MB9Ga6vljTc1OPmcw9ivW/U5W3cWL4/nzoB1k98eGIl00ipDSgcJ0l7EIyTXJAzq6NnQ9blsty+aYndvYQaU2Jxva1Pct/7LlmpgEcXcaXlOk62ptP3LW47aVUkOmvsrWCaNvZMvAlrLpGtmO0opVc55L19Vev/vMNBn6RMSmlve9o+Ohhkh5xpCHlmQO2w0rGv5oofQfyz6Tvqk/eRV58vKbur4grKjkU9x3bU5SuqXnp0JPqwEVklrGsjtWTq6EpSzN6PV+uQqhUruc1jwr+QbKA/DH6mJ81eloAGcPVMCTj68sKWx7Pn3XH8HIF7QUYk8vjG0ODts9XAf60pQeMCk00kSFrMxr6fmT+z0XV2UPe0DhxSaR873rhqHWkZU0DB+brwyFy1ZViYh1L1uwoKeSFeL4gjwrw1mQDd0SRlqSWmlJYeBqWvPn5vAnnbFqSynfG0Ey9ryLHb818ojwhGxoRduH3rbmZxFSrPu8thf0VbOqoVkjEAqM3EiX7aQ1b9h2UeU9fB/hmiT7hY75Jv/TvQSQDdXm/TLWfQXS97zhnx5xyd9SEj7rh5Z8VV8pze79dAALTfmYVEVjcbGi6814xWPgSz4QxGu+qOu6LdVpDz86AgeldJYMVThn3u/jhi+nVaXXZeEVhU6T8ekYaRO6hzPicBqOZVU9xUBhqNZ1n8Jb8ZofGPmaRY/qzeR9KA8DONyMfq7rPn/X8anmizAfKEXjptNtYO4030rHNakCtdvaHkwX3ZnajBIRG4r0pAHesiirlQ0f9keW1GrbSjuqIw7fXx9GliRspovuxIbiaD3whDpCMvKMO95xRkchNe1pPMaFOEtasmKvMO+O3HBmdyzr6HtX5akIyc1jFNGuKkpJxK980oLnha+rLai1G3GSTtDRIdSSUmFb9gdbnk6XvTtNkv0fecutj49VUfQAAAAASUVORK5CYII="

# Icon.FromHandle() does not own the HICON: clone it into a managed icon and destroy the native handle
function ConvertTo-OwnedIcon([System.Drawing.Bitmap]$bmp) {
    $hIcon = $bmp.GetHicon()
    try {
        $tmp = [System.Drawing.Icon]::FromHandle($hIcon)
        $owned = $tmp.Clone()
        $tmp.Dispose()
        return $owned
    } finally {
        try { [void][AdbMonitor.Native]::DestroyIcon($hIcon) } catch { Write-AppLog 'Release icon' $_ }
    }
}

function New-DotIcon([System.Drawing.Color]$color) {
    $bmp = New-Object System.Drawing.Bitmap(16, 16)
    $g = [System.Drawing.Graphics]::FromImage($bmp)
    $g.SmoothingMode = [System.Drawing.Drawing2D.SmoothingMode]::AntiAlias
    $brush = New-Object System.Drawing.SolidBrush($color)
    $g.FillEllipse($brush, 2, 2, 12, 12)
    $pen = New-Object System.Drawing.Pen([System.Drawing.Color]::White, 1)
    $g.DrawEllipse($pen, 2, 2, 12, 12)
    $ico = ConvertTo-OwnedIcon $bmp
    $g.Dispose(); $brush.Dispose(); $pen.Dispose(); $bmp.Dispose()
    return $ico
}

function Load-TrayIcon([string[]]$fileNames, [string]$fallbackBase64, [System.Drawing.Color]$dotFallbackColor) {
    foreach ($fn in $fileNames) {
        foreach ($dir in @($PSScriptRoot, (Join-Path $PSScriptRoot "icons"))) {
            if (-not $dir) { continue }
            $p = Join-Path $dir $fn
            if (Test-Path -LiteralPath $p) {
                try { return (New-Object System.Drawing.Icon($p, 32, 32)) } catch { Write-AppLog 'Load icon' $_ }
            }
        }
    }
    if ($fallbackBase64) {
        try {
            $bytes = [Convert]::FromBase64String($fallbackBase64)
            $ms = New-Object System.IO.MemoryStream(,$bytes)
            $bmp = New-Object System.Drawing.Bitmap($ms)
            $ico = ConvertTo-OwnedIcon $bmp
            $bmp.Dispose()
            $ms.Dispose()
            return $ico
        } catch { Write-AppLog 'Load icon' $_ }
    }
    return (New-DotIcon $dotFallbackColor)
}

# Every state has its own shape, so it can be read without telling colours apart:
# connected = check mark, waiting for the phone = padlock, problem = exclamation mark, no phone = plain outline.
function Add-IconBadge([System.Drawing.Icon]$icon, [string]$shape) {
    $bmp = New-Object System.Drawing.Bitmap(32, 32)
    $g = [System.Drawing.Graphics]::FromImage($bmp)
    try {
        $g.SmoothingMode = [System.Drawing.Drawing2D.SmoothingMode]::AntiAlias
        $g.DrawIcon($icon, (New-Object System.Drawing.Rectangle(0, 0, 32, 32)))
        Add-BadgeShape $g $shape
        return (ConvertTo-OwnedIcon $bmp)
    } finally { $g.Dispose(); $bmp.Dispose() }
}

function Add-BadgeShape($g, [string]$shape) {
    $hex = @{ connected = '#1E7A3C'; waiting = '#8A5A00'; problem = '#B3261E' }[$shape]
    if (-not $hex) { return }
    $fill = New-Object System.Drawing.SolidBrush([System.Drawing.ColorTranslator]::FromHtml($hex))
    $white = New-Object System.Drawing.SolidBrush([System.Drawing.Color]::White)
    $line = New-Object System.Drawing.Pen([System.Drawing.Color]::White, 3)
    try {
        $g.FillEllipse($white, 11, 11, 21, 21)
        $g.FillEllipse($fill, 12, 12, 19, 19)
        switch ($shape) {
            'connected' { $g.DrawLines($line, [System.Drawing.PointF[]]@([System.Drawing.PointF]::new(16.5, 21.5), [System.Drawing.PointF]::new(20, 25), [System.Drawing.PointF]::new(26.5, 18))) }
            'waiting'   { $g.FillRectangle($white, 17, 21, 9, 6); $line.Width = 2; $g.DrawArc($line, 18.5, 16, 6, 8, 180, 180) }
            'problem'   { $g.FillRectangle($white, 20, 15, 3, 9); $g.FillRectangle($white, 20, 25.5, 3, 3) }
        }
    } finally { $fill.Dispose(); $white.Dispose(); $line.Dispose() }
}

function Initialize-TrayIcons {
    $gray = Load-TrayIcon @("usb-disconnected-256_2.ico", "usb-disconnected-gray.ico", "disconnected-gray.ico", "disconnected.ico") $script:IconDisconnectedBase64 ([System.Drawing.Color]::Gray)
    $green = Load-TrayIcon @("usb-connected-256.ico", "connected.ico") $script:IconConnectedBase64 ([System.Drawing.Color]::LimeGreen)
    $orange = Load-TrayIcon @("connected-error.ico", "usb-warning-256.ico", "warning.ico") $script:IconWarningBase64 ([System.Drawing.Color]::Orange)
    $red = Load-TrayIcon @("usb-disconnected-256.ico", "usb-no-adb.ico", "error.ico") $script:IconUsbNoAdbBase64 ([System.Drawing.Color]::Crimson)
    $script:AppWindowIcon = $green
    $script:TrayIcons = @{
        none      = $gray
        connected = Add-IconBadge $green 'connected'
        waiting   = Add-IconBadge $orange 'waiting'
        problem   = Add-IconBadge $red 'problem'
    }
    $orange.Dispose()
    $red.Dispose()
}

# --- One look for every window: colours, fonts, spacing and the factories that apply them ---
# Sizes are given for 100% scaling; AutoScaleMode = Dpi converts them on the user's screen.
function New-AppTheme {
    $hex = { param($h) [System.Drawing.ColorTranslator]::FromHtml($h) }
    if ([System.Windows.Forms.SystemInformation]::HighContrast) {
        $sys = [System.Drawing.SystemColors]
        $c = @{ Back=$sys::Window; Surface=$sys::Window; Text=$sys::WindowText; Muted=$sys::WindowText; Border=$sys::WindowText
                Accent=$sys::Highlight; OnAccent=$sys::HighlightText; Success=$sys::WindowText; Warning=$sys::WindowText; Danger=$sys::WindowText }
    } else {
        $c = @{ Back=(& $hex '#F7F8F7'); Surface=(& $hex '#FFFFFF'); Text=(& $hex '#1B1F1C'); Muted=(& $hex '#5A635D'); Border=(& $hex '#C9D1CB')
                Accent=(& $hex '#185C2E'); OnAccent=(& $hex '#FFFFFF'); Success=(& $hex '#1E7A3C'); Warning=(& $hex '#8A5A00'); Danger=(& $hex '#B3261E') }
    }
    $base = [System.Drawing.SystemFonts]::MessageBoxFont
    return @{
        Color = $c
        Font  = @{
            Body  = New-Object System.Drawing.Font($base.FontFamily, 9)
            Bold  = New-Object System.Drawing.Font($base.FontFamily, 9, [System.Drawing.FontStyle]::Bold)
            Title = New-Object System.Drawing.Font($base.FontFamily, 12, [System.Drawing.FontStyle]::Bold)
            Mono  = New-Object System.Drawing.Font('Consolas', 9.5)
        }
        Space = @{ S = 4; M = 8; L = 12; XL = 16 }
    }
}

function Get-AppTheme {
    if ($null -eq $script:Theme) { $script:Theme = New-AppTheme }
    return $script:Theme
}

function Remove-AppTheme {
    if ($null -eq $script:Theme) { return }
    foreach ($f in $script:Theme.Font.Values) { $f.Dispose() }
    $script:Theme = $null
}

function Get-UiScale {
    $g = [System.Drawing.Graphics]::FromHwnd([IntPtr]::Zero)
    try { return ($g.DpiX / 96.0) } finally { $g.Dispose() }
}

function New-AppForm([string]$title, [int]$width, [int]$height, [switch]$Resizable) {
    # height 0: as high as its content
    $theme = Get-AppTheme
    $f = New-Object System.Windows.Forms.Form
    $f.SuspendLayout()
    $f.AutoScaleDimensions = New-Object System.Drawing.SizeF(96, 96)
    $f.AutoScaleMode = [System.Windows.Forms.AutoScaleMode]::Dpi
    $f.Font = $theme.Font.Body
    $f.Text = $title
    $f.BackColor = $theme.Color.Back
    $f.ForeColor = $theme.Color.Text
    $f.ClientSize = New-Object System.Drawing.Size($width, [Math]::Max(120, $height))
    $f.StartPosition = [System.Windows.Forms.FormStartPosition]::CenterScreen
    $f.Padding = New-Object System.Windows.Forms.Padding($theme.Space.XL)
    $f.MaximizeBox = [bool]$Resizable
    $f.MinimizeBox = $false
    $f.ShowInTaskbar = $true
    $f.KeyPreview = $true
    if ($script:AppWindowIcon) { $f.Icon = $script:AppWindowIcon }
    if (-not $Resizable) { $f.FormBorderStyle = [System.Windows.Forms.FormBorderStyle]::FixedDialog }
    if ($height -le 0) { $f.Add_Load({ param($s, $e) Set-ContentHeight $s }) }
    $f.Add_Load({ param($s, $e) Limit-FormToScreen $s })
    # A program started with "hidden" or "minimized" gets its first window that way: Windows ignores the first request to show it.
    $f.Add_Shown({ param($s, $e) [void][AdbMonitor.Native]::ShowWindow($s.Handle, 1) })
    return $f
}

function Set-ContentHeight($form) {
    # Measured after scaling, so it is right at every DPI setting and in both languages.
    $inner = $form.ClientSize.Width - $form.Padding.Horizontal
    $height = $form.Padding.Vertical
    foreach ($c in $form.Controls) { if ($c.Visible) { $height += $c.GetPreferredSize((New-Object System.Drawing.Size($inner, 0))).Height + $c.Margin.Vertical } }
    $form.ClientSize = New-Object System.Drawing.Size($form.ClientSize.Width, $height)
    $area = [System.Windows.Forms.Screen]::FromControl($form).WorkingArea
    $form.Location = New-Object System.Drawing.Point(($area.Left + ($area.Width - $form.Width) / 2), ($area.Top + [Math]::Max(0, ($area.Height - $form.Height) / 2)))
}

function Limit-FormToScreen($form) {
    # Small screens and large scaling: never let a window grow beyond the visible area.
    $area = [System.Windows.Forms.Screen]::FromControl($form).WorkingArea
    $w = [Math]::Min($form.Width, $area.Width)
    $h = [Math]::Min($form.Height, $area.Height)
    if ($w -ne $form.Width -or $h -ne $form.Height) {
        $form.MinimumSize = New-Object System.Drawing.Size([Math]::Min($form.MinimumSize.Width, $w), [Math]::Min($form.MinimumSize.Height, $h))
        $form.Size = New-Object System.Drawing.Size($w, $h)
        $form.AutoScroll = $true
    }
    $x = [Math]::Max($area.Left, [Math]::Min($form.Left, $area.Right - $form.Width))
    $y = [Math]::Max($area.Top, [Math]::Min($form.Top, $area.Bottom - $form.Height))
    if ($x -ne $form.Left -or $y -ne $form.Top) { $form.Location = New-Object System.Drawing.Point($x, $y) }
}

function New-AppLabel([string]$text, [ValidateSet('Body','Bold','Title','Muted','Success','Warning','Danger','Mono')][string]$Kind = 'Body') {
    $theme = Get-AppTheme
    $l = New-Object System.Windows.Forms.Label
    $l.AutoSize = $true
    $l.UseMnemonic = $false   # phone and app names may contain "&"
    $l.Text = $text
    $l.Margin = New-Object System.Windows.Forms.Padding(0, $theme.Space.S, $theme.Space.M, $theme.Space.S)
    $l.Font = $(if ($theme.Font.ContainsKey($Kind)) { $theme.Font[$Kind] } else { $theme.Font.Body })
    if ($theme.Color.ContainsKey($Kind)) { $l.ForeColor = $theme.Color[$Kind] }
    return $l
}

function New-AppButton([string]$text, [ValidateSet('Primary','Secondary','Danger')][string]$Kind = 'Secondary', [scriptblock]$OnClick = $null) {
    $theme = Get-AppTheme
    $b = New-Object System.Windows.Forms.Button
    $b.Text = $text
    $b.AccessibleName = $text.Replace('&', '')
    $b.AutoSize = $true
    $b.AutoSizeMode = [System.Windows.Forms.AutoSizeMode]::GrowAndShrink
    $b.MinimumSize = New-Object System.Drawing.Size(88, 32)
    $b.Padding = New-Object System.Windows.Forms.Padding($theme.Space.M, 0, $theme.Space.M, 0)
    $b.Margin = New-Object System.Windows.Forms.Padding($theme.Space.S)
    $b.FlatStyle = [System.Windows.Forms.FlatStyle]::Flat
    $b.FlatAppearance.BorderColor = $theme.Color.Border
    $b.BackColor = $theme.Color.Surface
    $b.ForeColor = $theme.Color.Text
    if ($Kind -eq 'Primary') {
        $b.BackColor = $theme.Color.Accent; $b.ForeColor = $theme.Color.OnAccent; $b.FlatAppearance.BorderColor = $theme.Color.Accent
        # A disabled primary button must not look ready to click.
        $b.Add_EnabledChanged({ param($s, $e) $c = (Get-AppTheme).Color; $s.BackColor = $(if ($s.Enabled) { $c.Accent } else { $c.Surface }); $s.FlatAppearance.BorderColor = $(if ($s.Enabled) { $c.Accent } else { $c.Border }) })
    }
    if ($Kind -eq 'Danger') {
        $b.ForeColor = $theme.Color.Danger; $b.FlatAppearance.BorderColor = $theme.Color.Danger
        $b.Add_EnabledChanged({ param($s, $e) $c = (Get-AppTheme).Color; $s.FlatAppearance.BorderColor = $(if ($s.Enabled) { $c.Danger } else { $c.Border }) })
    }
    if ($OnClick) { $b.Add_Click($OnClick) }
    return $b
}

function New-AppGrid([string[]]$columns, [string]$dock = 'Fill') {
    # columns: 'auto', '100%' or a width in pixels. Rows are added in order by Add-GridRow.
    $g = New-Object System.Windows.Forms.TableLayoutPanel
    $g.Dock = $dock
    $g.ColumnCount = $columns.Count
    $g.RowCount = 0
    $g.Margin = New-Object System.Windows.Forms.Padding(0)
    if ($dock -ne 'Fill') { $g.AutoSize = $true; $g.AutoSizeMode = 'GrowAndShrink' }
    foreach ($c in $columns) {
        $style = if ($c -eq 'auto') { New-Object System.Windows.Forms.ColumnStyle([System.Windows.Forms.SizeType]::AutoSize) }
            elseif ($c -match '^(\d+)%$') { New-Object System.Windows.Forms.ColumnStyle([System.Windows.Forms.SizeType]::Percent, [int]$matches[1]) }
            else { New-Object System.Windows.Forms.ColumnStyle([System.Windows.Forms.SizeType]::Absolute, [int]$c) }
        [void]$g.ColumnStyles.Add($style)
    }
    return $g
}

function Add-GridRow($grid, [object[]]$controls, [string]$height = 'auto', [int]$Span = 0) {
    # One row of a grid. $null leaves a cell empty; Span stretches the last control over the next columns.
    $row = $grid.RowCount
    $grid.RowCount = $row + 1
    $style = if ($height -eq 'auto') { New-Object System.Windows.Forms.RowStyle([System.Windows.Forms.SizeType]::AutoSize) }
        elseif ($height -match '^(\d+)%$') { New-Object System.Windows.Forms.RowStyle([System.Windows.Forms.SizeType]::Percent, [int]$matches[1]) }
        else { New-Object System.Windows.Forms.RowStyle([System.Windows.Forms.SizeType]::Absolute, [int]$height) }
    [void]$grid.RowStyles.Add($style)
    $col = 0
    foreach ($c in $controls) {
        if ($c) {
            $grid.Controls.Add($c, $col, $row)
            if ($Span -gt 1 -and $c -eq $controls[-1]) { $grid.SetColumnSpan($c, $Span) }
        }
        $col++
    }
}

function New-ButtonRow([object[]]$buttons, [switch]$Left, [switch]$NoWrap) {
    # Bottom row of a window. Buttons are given in reading order; by default they sit on the right.
    $p = New-Object System.Windows.Forms.FlowLayoutPanel
    $p.AutoSize = $true
    $p.AutoSizeMode = 'GrowAndShrink'
    $p.WrapContents = ($Left -and -not $NoWrap)
    $p.Margin = New-Object System.Windows.Forms.Padding(0)
    $list = @($buttons | Where-Object { $_ })
    if (-not $Left) { $p.Dock = 'Bottom'; $p.FlowDirection = 'RightToLeft'; [array]::Reverse($list) } else { $p.Dock = 'Fill' }
    $n = $list.Count
    foreach ($b in $list) { $n--; $b.TabIndex = $(if ($Left) { $list.Count - $n } else { $n }); $p.Controls.Add($b) }
    return $p
}

function New-AppTextBox([string]$name, [string]$text = '', [switch]$ReadOnlyReport) {
    $tb = New-Object System.Windows.Forms.TextBox
    $tb.Dock = 'Fill'
    $tb.AccessibleName = $name
    if ($ReadOnlyReport) {
        $tb.Multiline = $true
        $tb.ReadOnly = $true
        $tb.WordWrap = $false
        $tb.ScrollBars = 'Both'
        $tb.Font = (Get-AppTheme).Font.Mono
        $tb.BackColor = (Get-AppTheme).Color.Surface
    }
    $tb.Text = $text
    if ($ReadOnlyReport) { $tb.Select(0, 0) }
    return $tb
}

function New-AppCheckBox([string]$text, [bool]$checked) {
    $c = New-Object System.Windows.Forms.CheckBox
    $c.Text = $text
    $c.AccessibleName = $text.Replace('&', '')
    $c.AutoSize = $true
    $c.Checked = $checked
    $c.Margin = New-Object System.Windows.Forms.Padding(0, 4, 8, 4)
    return $c
}

function New-AppComboBox([string]$name, [object[]]$items, [int]$selected = 0) {
    $c = New-Object System.Windows.Forms.ComboBox
    $c.DropDownStyle = 'DropDownList'
    $c.Dock = 'Fill'
    $c.AccessibleName = $name
    foreach ($i in $items) { [void]$c.Items.Add($i) }
    if ($selected -ge 0 -and $selected -lt $c.Items.Count) { $c.SelectedIndex = $selected }
    return $c
}

# --- Showing windows ---
# While a window is open the monitor keeps running; only the switch to another phone is held back.
function Enter-AppDialog {
    if ($script:DialogDepth -eq 0) { $script:DialogSerial = $script:ActiveSerial }
    $script:DialogDepth++
}

function Exit-AppDialog {
    $script:DialogDepth = [Math]::Max(0, $script:DialogDepth - 1)
    if ($script:DialogDepth -eq 0) { $script:DialogSerial = $null }
}

function Invoke-InDialog([scriptblock]$action) {
    Enter-AppDialog
    try { return (& $action) } finally { Exit-AppDialog }
}

function Show-AppDialog($form) {
    $form.ResumeLayout($true)
    Enter-AppDialog
    try { return $form.ShowDialog() } finally { Exit-AppDialog }
}

function Show-AppMessage([string]$message, [string]$title = 'ADB Monitor', [string]$icon = 'Information') {
    [void](Invoke-InDialog { [Windows.Forms.MessageBox]::Show($message, $title, 'OK', $icon) })
}

function Confirm-SafeAction([string]$message, [string]$title = 'ADB Monitor') {
    # The safe answer is the default: Enter never starts a risky action.
    $answer = Invoke-InDialog { [Windows.Forms.MessageBox]::Show($message, $title, 'YesNo', 'Warning', 'Button2') }
    return ($answer -eq [Windows.Forms.DialogResult]::Yes)
}

function Show-ChoiceDialog([string]$title, [string]$body, [object[]]$choices, [string]$cancelId = '') {
    # Buttons named after what they do. choices: @{ Id; Text; Kind }. Returns the chosen Id, or cancelId.
    $form = New-AppForm $title 460 0
    $grid = New-AppGrid @('100%') 'Top'
    $text = New-AppLabel $body
    $text.MaximumSize = New-Object System.Drawing.Size(430, 0)
    Add-GridRow $grid @($text)
    $buttons = @()
    foreach ($c in $choices) {
        $b = New-AppButton $c.Text $(if ($c.Kind) { $c.Kind } else { 'Secondary' })
        $b.Tag = $c.Id
        $b.Add_Click({ param($s, $e) $f = $s.FindForm(); $f.Tag = $s.Tag; $f.DialogResult = 'OK' })
        if ($c.Kind -eq 'Primary') { $form.AcceptButton = $b }
        if ($c.Id -eq $cancelId) { $form.CancelButton = $b }
        $buttons += $b
    }
    $form.Controls.Add($grid)
    $form.Controls.Add((New-ButtonRow $buttons))
    try {
        if ((Show-AppDialog $form) -eq 'OK' -and $form.Tag) { return [string]$form.Tag }
        return $cancelId
    } finally { $form.Dispose() }
}

function Show-CommandInputDialog([string]$title, [string]$promptText, [string]$defaultValue = "", [scriptblock]$Validate = $null) {
    # One text field. Validate gets the text and returns a problem description, or nothing when it is fine.
    $form = New-AppForm $title 560 0
    $grid = New-AppGrid @('100%') 'Top'
    $lbl = New-AppLabel $promptText
    $lbl.MaximumSize = New-Object System.Drawing.Size(528, 0)
    $tb = New-AppTextBox $title $defaultValue
    $err = New-AppLabel '' 'Danger'
    $err.MaximumSize = $lbl.MaximumSize
    # Room for a problem description of up to two lines
    $err.MinimumSize = New-Object System.Drawing.Size(0, 32)
    foreach ($c in $lbl, $tb, $err) { Add-GridRow $grid @($c) }
    $ok = New-AppButton (T "BtnSave") 'Primary'
    $cancel = New-AppButton (T "BtnCancel")
    $cancel.DialogResult = 'Cancel'
    $ok.Add_Click({
        $problem = if ($Validate) { & $Validate $tb.Text.Trim() } else { $null }
        if ($problem) { $err.Text = $problem; [void]$tb.Focus(); return }
        $form.DialogResult = 'OK'
    })
    $form.Controls.Add($grid)
    $form.Controls.Add((New-ButtonRow @($ok, $cancel)))
    $form.AcceptButton = $ok
    $form.CancelButton = $cancel
    try {
        if ((Show-AppDialog $form) -eq 'OK') { return $tb.Text.Trim() }
        return $null
    } finally { $form.Dispose() }
}

function Show-ReportDialog([string]$title, [string]$text, [int]$width = 720, [int]$height = 540) {
    # A longer text to read, copy or print. Opens at the top, without the whole text selected.
    $form = New-AppForm $title $width $height -Resizable
    $form.MinimumSize = New-Object System.Drawing.Size(420, 300)
    $tb = New-AppTextBox $title $text -ReadOnlyReport
    $copy = New-AppButton (T "BtnCopy") 'Secondary' {
        [System.Windows.Forms.Clipboard]::SetText($tb.Text)
        $copy.Text = T "BtnCopied"
    }
    $close = New-AppButton (T "BtnClose") 'Primary'
    $close.DialogResult = 'Cancel'
    $form.Controls.Add($tb)
    $form.Controls.Add((New-ButtonRow @($copy, $close)))
    $form.CancelButton = $close
    $form.ActiveControl = $close
    try { [void](Show-AppDialog $form) } finally { $form.Dispose() }
}

# --- Finding adb.exe, scrcpy.exe and ffmpeg.exe ---
function Select-ExeManual([string]$title, [string]$filter, [string]$configFile) {
    $dlg = New-Object System.Windows.Forms.OpenFileDialog
    $dlg.Title = $title
    $dlg.Filter = $filter
    try {
        if ((Invoke-InDialog { $dlg.ShowDialog() }) -ne [System.Windows.Forms.DialogResult]::OK) { return $null }
        if ($configFile) { Save-ToolPath $dlg.FileName $configFile }
        return $dlg.FileName
    } finally { $dlg.Dispose() }
}

function Save-ToolPath([string]$chosen, [string]$configFile) {
    # Tools kept next to the program are stored with a relative path, so a portable copy can be moved.
    $toSave = $chosen
    try {
        $rootFull = [System.IO.Path]::GetFullPath($PSScriptRoot).TrimEnd('\') + '\'
        $fileFull = [System.IO.Path]::GetFullPath($chosen)
        if ($fileFull.StartsWith($rootFull, [System.StringComparison]::OrdinalIgnoreCase)) { $toSave = $fileFull.Substring($rootFull.Length) }
        Write-AtomicText $configFile ($toSave + "`r`n")
        $script:PathSaved = $true
    } catch {
        $script:PathSaved = $false
        Write-AppLog 'Save tool path' $_
        Show-SaveWarning
    }
}

function Read-ToolPath([string]$configFile) {
    if (-not (Test-Path -LiteralPath $configFile)) { return $null }
    $saved = ([string](Get-Content -LiteralPath $configFile -First 1 -Encoding UTF8)).Trim()
    if (-not $saved) { return $null }
    if (-not [System.IO.Path]::IsPathRooted($saved)) { $saved = Join-Path $PSScriptRoot $saved }
    return $saved
}

function Find-ToolPath([string]$configFile, [string[]]$local, [string]$command, [string[]]$system) {
    # Order: path chosen by the user, tools\ and the program folder, PATH, usual places.
    $saved = Read-ToolPath $configFile
    if ($saved -and (Test-Path -LiteralPath $saved)) { return $saved }
    foreach ($path in $local) { if ($path -and (Test-Path -LiteralPath $path)) { return $path } }
    $cmd = Get-Command $command -CommandType Application -ErrorAction SilentlyContinue | Select-Object -First 1
    if ($cmd) { return $cmd.Source }
    foreach ($path in $system) { if ($path -and (Test-Path -LiteralPath $path)) { return $path } }
    return $null
}

function Find-AdbPath {
    $local = @("tools\adb\adb.exe", "tools\adb.exe", "platform-tools\adb.exe", "adb.exe") | ForEach-Object { Join-Path $PSScriptRoot $_ }
    $system = @(
        "$env:LOCALAPPDATA\Android\Sdk\platform-tools\adb.exe",
        "C:\platform-tools\adb.exe",
        "C:\adb\adb.exe",
        "${env:ProgramFiles(x86)}\Minimal ADB and Fastboot\adb.exe",
        "$env:ProgramFiles\Minimal ADB and Fastboot\adb.exe",
        "$env:USERPROFILE\Downloads\platform-tools\adb.exe",
        "$env:USERPROFILE\Desktop\platform-tools\adb.exe"
    )
    return (Find-ToolPath $script:AdbConfigFile $local 'adb' $system)
}

function Find-Adb {
    $path = Find-AdbPath
    if (-not $path) { return $false }
    Set-AdbPath $path
    return $true
}

function Set-AdbPath([string]$path) {
    $script:AdbPath = $path
    # scrcpy / gnirehtet started from here use the same adb (avoids two adb servers fighting over the port)
    $env:ADB = $path
}

function Find-Scrcpy([bool]$allowPrompt = $true) {
    $local = @("tools\scrcpy\scrcpy.exe", "tools\scrcpy.exe", "scrcpy.exe") | ForEach-Object { Join-Path $PSScriptRoot $_ }
    if ($script:AdbPath) { $local += (Join-Path (Split-Path $script:AdbPath -Parent) "scrcpy.exe") }
    $path = Find-ToolPath $script:ScrcpyConfigFile $local 'scrcpy' @("C:\scrcpy\scrcpy.exe", "$env:USERPROFILE\Downloads\scrcpy\scrcpy.exe")
    if (-not $path -and $allowPrompt) { $path = Select-ExeManual (T "SelectScrcpyTitle") (T "SelectScrcpyFilter") $script:ScrcpyConfigFile }
    if ($path) { $script:ScrcpyPath = $path }
    return [bool]$path
}

function Find-Ffmpeg([bool]$allowPrompt = $true) {
    $local = @("tools\ffmpeg\ffmpeg.exe", "tools\ffmpeg.exe", "ffmpeg.exe") | ForEach-Object { Join-Path $PSScriptRoot $_ }
    $system = @("C:\ffmpeg\bin\ffmpeg.exe", "C:\ffmpeg\ffmpeg.exe", "$env:USERPROFILE\Downloads\ffmpeg\bin\ffmpeg.exe")
    $path = Find-ToolPath $script:FfmpegConfigFile $local 'ffmpeg' $system
    if (-not $path -and $allowPrompt) { $path = Select-ExeManual (T "SelectFfmpegTitle") (T "SelectFfmpegFilter") $script:FfmpegConfigFile }
    if ($path) { $script:FfmpegPath = $path }
    return [bool]$path
}

# --- Waiting for an operation the user started ---
# Nothing is shown for the first 0.7 s, then a small window with the operation's name; "Stop" appears after 3 s.
# The monitor's own background reads never come here (see 05-Async).
function Test-OperationDone($operation, [bool]$isProcess) {
    if ($isProcess) { return $operation.HasExited }
    return $operation.IsCompleted
}

function New-WaitForm([string]$name) {
    $form = New-AppForm (T 'Waiting') 360 96
    $form.Opacity = 0
    $form.ShowInTaskbar = $false
    $grid = New-AppGrid @('100%')
    $bar = New-Object System.Windows.Forms.ProgressBar
    $bar.Dock = 'Fill'
    $bar.Style = 'Marquee'
    $bar.AccessibleName = T 'Waiting'
    $stop = New-AppButton (T 'BtnStop')
    $stop.Name = 'Stop'
    $stop.Anchor = 'Right'
    $stop.Visible = $false
    $stop.Add_Click({ param($s, $e) $s.FindForm().DialogResult = 'Abort' })
    Add-GridRow $grid @((New-AppLabel $name))
    Add-GridRow $grid @($bar) '18'
    Add-GridRow $grid @($stop)
    $form.Controls.Add($grid)
    $form.Tag = $stop
    $form.CancelButton = $stop
    return $form
}

function Update-WaitForm($w) {
    $ms = $w.Clock.ElapsedMilliseconds
    if (Test-OperationDone $w.Op $w.IsProcess) { $w.Form.DialogResult = 'OK' }
    elseif ($ms -ge $w.Limit) { $w.Form.DialogResult = 'Retry' }
    elseif ($ms -ge 3000) { $w.Form.Tag.Visible = $true }
    if ($ms -ge 700 -and $w.Form.Opacity -lt 1) { $w.Form.Opacity = 1 }
}

function Wait-UiOperation($operation, [int]$timeoutMs, [string]$name = '', [switch]$Process) {
    $script:UiCancelled = $false
    $clock = [Diagnostics.Stopwatch]::StartNew()
    $brief = [Math]::Min(150, $timeoutMs)
    if ($Process) { if ($operation.WaitForExit($brief)) { return $true } }
    else { try { if ($operation.Wait($brief)) { return $true } } catch { return $true } }   # a faulted task is finished too
    if ($clock.ElapsedMilliseconds -ge $timeoutMs) { return $false }
    if (-not $name) { $name = if ($script:UiOperation) { $script:UiOperation } else { T 'WaitPhone' } }
    $form = New-WaitForm $name
    $tick = New-Object System.Windows.Forms.Timer
    $previousMenu = $notify.ContextMenuStrip
    $wasBusy = $script:UiBusy
    $script:UiBusy = $true
    try {
        $notify.ContextMenuStrip = $null
        $tick.Interval = 40
        # State travels in Tag: a nested window opened meanwhile must not change what this timer looks at.
        $tick.Tag = @{ Form = $form; Op = $operation; IsProcess = [bool]$Process; Clock = $clock; Limit = $timeoutMs }
        $tick.Add_Tick({ param($s, $e) Update-WaitForm $s.Tag })
        $tick.Start()
        $result = Show-AppDialog $form
        # Abort: the button; Cancel: the X of the window; Retry: the time is over.
        if ($result -in 'Abort', 'Cancel') { $script:UiCancelled = $true }
        return ($result -eq 'OK')
    } finally {
        $tick.Dispose()
        $form.Dispose()
        $notify.ContextMenuStrip = $previousMenu
        $script:UiBusy = $wasBusy
    }
}

function Wait-UiDelay([int]$ms, [string]$name = '') {
    return (Wait-UiOperation ([Threading.Tasks.Task]::Delay($ms)) ($ms + 2000) $name)
}

function Invoke-NamedOperation([string]$name, [scriptblock]$action) {
    # Several adb calls that belong to one command share one name in the waiting window.
    $previous = $script:UiOperation
    $script:UiOperation = $name
    try { return (& $action) } finally { $script:UiOperation = $previous }
}

function New-AdbStartInfo([string]$arguments) {
    $psi = New-Object System.Diagnostics.ProcessStartInfo
    $psi.FileName = $script:AdbPath
    $psi.Arguments = $arguments
    $psi.RedirectStandardOutput = $true
    $psi.RedirectStandardError = $true
    $psi.StandardOutputEncoding = [System.Text.Encoding]::UTF8
    $psi.StandardErrorEncoding = [System.Text.Encoding]::UTF8
    $psi.UseShellExecute = $false
    $psi.CreateNoWindow = $true
    return $psi
}

function Get-TaskText($task, [int]$waitMs = 2000) {
    if ($null -eq $task) { return "" }
    try { if (Wait-UiOperation $task $waitMs) { return [string]$task.Result } } catch { Write-AppLog 'Read output' $_ }
    return ""
}

function Invoke-AdbUtf8([string]$arguments, [int]$timeoutMs = 15000) {
    $p = $null
    try {
        $p = [System.Diagnostics.Process]::Start((New-AdbStartInfo $arguments))
        $outTask = $p.StandardOutput.ReadToEndAsync()
        $errTask = $p.StandardError.ReadToEndAsync()
        if (Wait-UiOperation $p $timeoutMs -Process) {
            $stdout = Get-TaskText $outTask
            if ($script:UiCancelled) { return (New-AdbReply $false '' (T 'OperationStopped') $false $true) }
            $stderr = Get-TaskText $errTask
            if ($script:UiCancelled) { return (New-AdbReply $false '' (T 'OperationStopped') $false $true) }
            return (New-AdbReply ($p.ExitCode -eq 0) $stdout $stderr)
        }
        $cancelled = $script:UiCancelled
        try { $p.Kill() } catch { Write-AppLog 'Stop adb' $_ }
        if ($cancelled) { return (New-AdbReply $false '' (T 'OperationStopped') $false $true) }
        $script:LastAdbTimeout = Get-Date
        return (New-AdbReply $false '' (T 'AdbTimeout') $true)
    } catch {
        Write-AppLog 'Run adb' $_
        return (New-AdbReply $false '' $_.Exception.Message)
    } finally {
        if ($p) { $p.Dispose() }
    }
}

function Invoke-Adb([string]$arguments, [int]$timeoutMs = 4000, [bool]$includeError = $false) {
    $reply = Invoke-AdbUtf8 $arguments $timeoutMs
    if ($reply.TimedOut) { return 'TIMEOUT' }
    if (-not $reply.Success -and -not $reply.Output -and -not $includeError) { return 'ERROR' }
    if ($includeError) {
        $text = ($reply.Output + "`n" + $reply.Error).Trim()
        if (-not $reply.Success) { return "ERROR $text" }
        return $text
    }
    return $reply.Output
}

# --- Background adb jobs (long push / pull / install never block the tray UI thread) ---
# A "chain" runs adb commands one after another as hidden processes (output redirected to files)
# and is polled by the separate 1.5-second $script:BgTimer through Update-BackgroundAdbTasks.
function Start-AdbChainStep($task) {
    $argStr = $task.ArgList[$task.Index]
    $id = [guid]::NewGuid().ToString("N")
    $task.OutFile = Join-Path $env:TEMP "adb_monitor_bg_$id.out"
    $task.ErrFile = Join-Path $env:TEMP "adb_monitor_bg_$id.err"
    $exe = if ($task.Exe) { $task.Exe } else { $script:AdbPath }
    $task.Started = Get-Date
    $task.LastActivity = $task.Started
    $task.Bytes = 0
    $task.Proc = Start-Process -FilePath $exe -ArgumentList $argStr -RedirectStandardOutput $task.OutFile -RedirectStandardError $task.ErrFile -WindowStyle Hidden -PassThru -ErrorAction Stop
    if ($task.Proc) { try { $null = $task.Proc.Handle } catch { Write-AppLog 'Start adb' $_ } }
}

function Start-AdbChain([string]$kind, [string[]]$argList, [hashtable]$ctx, [string]$exe = "", [bool]$stopOnError = $false) {
    if (-not $argList -or $argList.Count -eq 0) { return $null }
    if ($script:ExitRequested -or $script:SelfUpdateRunning) { throw (T 'OperationStopped') }
    if (-not $ctx.Serial) { $ctx.Serial = $script:ActiveSerial }
    $ctx.Generation = $script:Generation
    $task = @{
        Id          = [guid]::NewGuid().ToString('N')
        Created     = Get-Date
        Cancelled   = $false
        Exe         = $exe
        StopOnError = $stopOnError
        Kind    = $kind
        ArgList = @($argList)
        Index   = 0
        Results = New-Object System.Collections.Generic.List[object]
        Ctx     = $ctx
        Proc    = $null
        OutFile = $null
        ErrFile = $null
    }
    try { Start-AdbChainStep $task } catch {
        foreach ($file in $task.OutFile,$task.ErrFile) {
            if ($file -and [IO.File]::Exists($file)) { [IO.File]::Delete($file) }
        }
        throw
    }
    $script:BgTasks.Add($task)
    return $task
}

function Read-BgFileText([string]$path) {
    if (-not $path -or -not (Test-Path -LiteralPath $path)) { return "" }
    try { return [System.IO.File]::ReadAllText($path, [System.Text.Encoding]::UTF8) } catch { return "" }
}

function Test-AdbTransferOk($result) {
    if ($null -eq $result) { return $false }
    $txt = [string]$result.Text
    # The line with the result starts with the name of the file, which may contain any words.
    $rest = @($txt -split "`n" | Where-Object { $_ -notmatch '(?i)\d+ files? (pushed|pulled)\b' }) -join "`n"
    return (($null -ne $result.ExitCode -and $result.ExitCode -eq 0) -and $txt -match '(?i)\b(pushed|pulled)\b' -and $rest -notmatch '(?i)\berror:|failed to|no devices|device offline|not found')
}

function Stop-AllBackgroundAdbTasks {
    foreach ($task in $script:BgTasks.ToArray()) {
        try { if ($task.Proc -and -not $task.Proc.HasExited) { $task.Proc.Kill() } } catch { Write-AppLog 'Stop adb' $_ }
        try { if ($task.Proc) { $task.Proc.Dispose() } } catch { Write-AppLog 'Stop adb' $_ }
        foreach ($f in @($task.OutFile, $task.ErrFile)) {
            if ($f -and (Test-Path -LiteralPath $f)) { Remove-Item -LiteralPath $f -Force -ErrorAction SilentlyContinue }
        }
        if ($task.Kind -eq 'push' -and $task.Ctx.Parts) { Write-AppLog "Stopped during temporary upload to $($task.Ctx.Serial)" }
        # Interrupted pulls: drop partial local files (the phone copy of a recording is kept)
        $partials = @()
        if ($task.Kind -eq "recpull") { $partials = @($task.Ctx.Local) }
        elseif ($task.Kind -eq "apkpull") { $partials = @($task.Ctx.Targets) }
        foreach ($pf in $partials) {
            if ($pf -and (Test-Path -LiteralPath $pf)) { Remove-Item -LiteralPath $pf -Force -ErrorAction SilentlyContinue }
        }
        if ($task.Ctx -and $task.Ctx.TempDir) { Remove-TempDirSafe $task.Ctx.TempDir }
    }
    $script:BgTasks.Clear()
}

function Update-BackgroundAdbTasks {
    foreach ($task in $script:BgTasks.ToArray()) {
        $p = $task.Proc
        if ($p -and -not $p.HasExited) {
            $bytes = 0L
            foreach ($path in @($task.OutFile,$task.ErrFile,$task.Ctx.Local) + @($task.Ctx.Targets)) {
                if ($path -and [IO.File]::Exists($path)) { $bytes += [IO.FileInfo]::new($path).Length }
            }
            # A copy to the phone prints nothing until its end; its processor time shows that it works.
            if ($task.Kind -in 'push', 'apk', 'bundle') { try { $bytes += [long]$p.TotalProcessorTime.TotalMilliseconds } catch { Write-AppLog 'Job activity' $_ } }
            if ($bytes -ne $task.Bytes) { $task.Bytes = $bytes; $task.LastActivity = Get-Date }
            if ($task.Kind -ne 'sideload' -and ((Get-Date) - $task.LastActivity).TotalMinutes -gt 30) {
                try { $p.Kill(); $task.Cancelled = $true } catch { Write-AppLog 'Job timeout' $_ }
            }
            continue
        }
        $exitCode = $null
        if ($p) { try { $exitCode = $p.ExitCode } catch { $exitCode = $null }; $p.Dispose() }
        $txt = ((Read-BgFileText $task.OutFile) + "`n" + (Read-BgFileText $task.ErrFile)).Trim()
        foreach ($f in @($task.OutFile, $task.ErrFile)) {
            if ($f -and (Test-Path -LiteralPath $f)) { Remove-Item -LiteralPath $f -Force -ErrorAction SilentlyContinue }
        }
        if (-not $p) { $txt = "ERROR" }
        $task.Results.Add(@{ Args = $task.ArgList[$task.Index]; Text = $txt; ExitCode = $exitCode })
        $task.Proc = $null
        $task.Index++
        $stepFailed = $task.Cancelled -or -not $p -or ($task.StopOnError -and ($null -eq $exitCode -or $exitCode -ne 0))
        if ($task.Kind -eq 'push' -and $task.Ctx.Parts) {
            $last = $task.Results[$task.Results.Count - 1]
            if ($task.Index % 2 -eq 1) { $stepFailed = $stepFailed -or -not (Test-AdbTransferOk $last) }
            else { $stepFailed = $stepFailed -or $last.Text -notmatch '(?m)^ADB_MONITOR_PUBLISHED\s*$' }
        }
        # Every step names its phone, so the work goes on while that phone is connected, active or not.
        if ($task.Index -lt $task.ArgList.Count -and $task.Ctx.Serial -and @($script:ConnectedDevices | ForEach-Object { $_.Serial }) -cnotcontains $task.Ctx.Serial) {
            $stepFailed = $true
            $task.Cancelled = $true
        }
        if ($task.Index -lt $task.ArgList.Count -and -not $stepFailed) {
            try { Start-AdbChainStep $task; continue } catch {
                Write-AppLog "Background step start ($($task.Kind))" $_
                $task.Results.Add(@{ Args = ""; Text = $_.Exception.Message; ExitCode = -1 })
            }
        }
        [void]$script:BgTasks.Remove($task)
        try { Complete-AdbChain $task } catch { Write-AppLog "Complete-AdbChain $($task.Kind)" $_ }
    }
}

function Test-BackgroundAdbBusy([string]$kind) {
    foreach ($task in $script:BgTasks) { if ($task.Kind -eq $kind) { return $true } }
    return $false
}

# --- Background calls: adb and HTTP without blocking the window message loop ---
# The monitor's own reads (device list, battery, capabilities, Shizuku) and all network traffic go through
# here: a process or task is started, a short timer collects the result and runs the callback on the UI thread.
function New-AdbReply([bool]$ok, [string]$out, [string]$err, [bool]$timedOut = $false, [bool]$cancelled = $false) {
    return @{ Success = $ok; Output = $out; Error = $err; TimedOut = $timedOut; Cancelled = $cancelled }
}

function Test-AsyncPending([string]$key) {
    foreach ($c in $script:AsyncCalls) { if ($c.Key -like $key) { return $true } }
    return $false
}

function Add-AsyncCall([hashtable]$call) {
    $script:AsyncCalls.Add($call)
    if ($script:AsyncTimer) { $script:AsyncTimer.Start() }
}

function Start-AdbAsync([string]$key, [string]$arguments, [int]$timeoutMs, [scriptblock]$onDone, [hashtable]$ctx = @{}) {
    # One call per key at a time. Returns $false when the same read is already running.
    if ($script:ExitRequested -or (Test-AsyncPending $key)) { return $false }
    $call = @{ Key = $key; Kind = 'adb'; Clock = [Diagnostics.Stopwatch]::StartNew(); TimeoutMs = $timeoutMs; OnDone = $onDone; Ctx = $ctx }
    try {
        $call.Proc = [Diagnostics.Process]::Start((New-AdbStartInfo $arguments))
        $call.Out = $call.Proc.StandardOutput.ReadToEndAsync()
        $call.Err = $call.Proc.StandardError.ReadToEndAsync()
    } catch {
        Write-AppLog "Background adb $key" $_
        $call.Failed = $_.Exception.Message
    }
    Add-AsyncCall $call
    return $true
}

function Start-ScriptAsync([string]$key, [string]$script, [int]$timeoutMs, [scriptblock]$onDone, [hashtable]$ctx = @{}, $arguments = $null) {
    # For slow Windows queries (WMI): the text runs in its own runspace and cannot see this program's variables.
    if ($script:ExitRequested -or (Test-AsyncPending $key)) { return $false }
    $call = @{ Key = $key; Kind = 'ps'; Clock = [Diagnostics.Stopwatch]::StartNew(); TimeoutMs = $timeoutMs; OnDone = $onDone; Ctx = $ctx }
    try {
        $call.Shell = [PowerShell]::Create().AddScript($script)
        if ($null -ne $arguments) { [void]$call.Shell.AddArgument($arguments) }
        $call.Handle = $call.Shell.BeginInvoke()
    } catch {
        Write-AppLog "Background query $key" $_
        $call.Failed = $_.Exception.Message
    }
    Add-AsyncCall $call
    return $true
}

function Start-DelayedCall([string]$key, [int]$delayMs, [scriptblock]$onDone, [hashtable]$ctx = @{}) {
    if ($script:ExitRequested -or (Test-AsyncPending $key)) { return }
    Add-AsyncCall @{ Key = $key; Kind = 'delay'; Clock = [Diagnostics.Stopwatch]::StartNew(); TimeoutMs = $delayMs; OnDone = $onDone; Ctx = $ctx }
}

function Receive-AsyncCall($call) {
    # Returns the reply once the call is finished, otherwise $null.
    if ($call.Failed) { return (New-AdbReply $false '' $call.Failed) }
    $elapsed = $call.Clock.ElapsedMilliseconds
    switch ($call.Kind) {
        'delay' { if ($elapsed -ge $call.TimeoutMs) { return (New-AdbReply $true '' '') } }
        'http'  { if ($call.Task.IsCompleted) { return (Get-HttpReply $call.Task) } }
        'ps' {
            if ($call.Handle.IsCompleted) {
                $r = New-AdbReply $true '' ''
                $r.Items = @($call.Shell.EndInvoke($call.Handle))
                if ($call.Shell.HadErrors) { return (New-AdbReply $false '' (T 'NotVerified')) }
                return $r
            }
            if ($elapsed -ge $call.TimeoutMs) { return (New-AdbReply $false '' (T 'HttpTimeout') $true) }
        }
        'adb' {
            if ($call.Proc.HasExited) {
                if (-not $call.ExitedAt) { $call.ExitedAt = $elapsed }
                $ready = $call.Out.IsCompleted -and $call.Err.IsCompleted
                # A server started by this call may keep the output pipe open: do not wait for it for ever.
                if ($ready -or $elapsed - $call.ExitedAt -gt 1500) {
                    $o = if ($call.Out.IsCompleted) { [string]$call.Out.Result } else { '' }
                    $e = if ($call.Err.IsCompleted) { [string]$call.Err.Result } else { '' }
                    return (New-AdbReply ($call.Proc.ExitCode -eq 0) $o $e)
                }
            } elseif ($elapsed -ge $call.TimeoutMs) {
                return (New-AdbReply $false '' (T 'AdbTimeout') $true)
            }
        }
    }
    return $null
}

function Close-AsyncCall($call) {
    if ($call.Proc) {
        try { if (-not $call.Proc.HasExited) { $call.Proc.Kill() } } catch { Write-AppLog 'Stop background call' $_ }
        $call.Proc.Dispose()
        $call.Proc = $null
    }
    if ($call.Cancel) { $call.Cancel.Dispose(); $call.Cancel = $null }
    if ($call.Shell) {
        # BeginStop, not Stop: a hung query must not block the window thread.
        if (-not $call.Handle -or $call.Handle.IsCompleted) { $call.Shell.Dispose() }
        else {
            # Poll the stop handle without blocking WinForms. Keep one owner until Dispose.
            $stop = $call.Shell.BeginStop($null, $null)
            $script:StoppingShells.Add(@{ Shell = $call.Shell; Stop = $stop })
        }
        $call.Shell = $null
    }
}

function Invoke-AsyncPump {
    foreach ($pending in $script:StoppingShells.ToArray()) {
        if (-not $pending.Stop.IsCompleted) { continue }
        try { $pending.Shell.EndStop($pending.Stop) } catch { Write-AppLog 'Stop worker' $_ }
        finally { $pending.Shell.Dispose(); [void]$script:StoppingShells.Remove($pending) }
    }
    foreach ($call in $script:AsyncCalls.ToArray()) {
        if (-not $script:AsyncCalls.Contains($call)) { continue }
        $reply = $null
        try { $reply = Receive-AsyncCall $call } catch { Write-AppLog "Background call $($call.Key)" $_; $reply = New-AdbReply $false '' $_.Exception.Message }
        if ($null -eq $reply) { continue }
        [void]$script:AsyncCalls.Remove($call)
        Close-AsyncCall $call
        if ($reply.TimedOut -and $call.Kind -eq 'adb') { $script:LastAdbTimeout = Get-Date }
        try { & $call.OnDone $reply $call.Ctx } catch { Write-AppLog "Result of $($call.Key)" $_ }
    }
    if (-not $script:StoppingShells.Count -and $script:AsyncCalls.Count -eq 0 -and $script:AsyncTimer) { $script:AsyncTimer.Stop() }
}

function Stop-AsyncCalls([string]$keyPattern = '*', [string]$kind = '') {
    foreach ($call in $script:AsyncCalls.ToArray()) {
        if ($call.Key -like $keyPattern -and (-not $kind -or $call.Kind -eq $kind)) {
            [void]$script:AsyncCalls.Remove($call)
            if ($call.Cancel) { try { $call.Cancel.Cancel() } catch { Write-AppLog 'Cancel request' $_ } }
            Close-AsyncCall $call
        }
    }
}

function Stop-AdbReads {
    # Before a restart of ADB or after sleep. An interrupted cut-off has no result: it must be tried again.
    if (Test-AsyncPending 'charge') { $script:ChargeLimitNotified = $false }
    $interrupted = @($script:AsyncCalls | Where-Object { $_.Kind -eq 'adb' -and $_.Ctx.Ui -and $_.Key -in 'pair','pair-connect','mdns','mdns-connect','apk-check' })
    Stop-AsyncCalls '*' 'adb'
    Stop-AsyncCalls 'apps-parse'
    $script:CapsSerial = ''
    $script:BridgeRetry = $null
    $failure = New-AdbReply $false '' (T 'ReadInterrupted') $false $true
    if ($script:ReadingApps) { Complete-AppList $failure $script:ReadingApps }
    foreach ($call in $interrupted) {
        if (-not $call.Ctx.Ui.Form.IsDisposed) {
            try { & $call.OnDone $failure $call.Ctx } catch { Write-AppLog 'Interrupted read' $_ }
        }
    }
}

function Test-CallTarget($ctx) {
    # A result that belongs to a phone which is no longer the active one is dropped.
    return (-not $script:SessionEnding -and -not $script:ExitRequested -and $ctx.Serial -and $ctx.Serial -ceq $script:ActiveSerial -and $ctx.Generation -eq $script:Generation)
}

# --- HTTP ---
function Get-AppHttpClient([bool]$followRedirects = $true) {
    if (-not $script:HttpClient) { $script:HttpClient = @{} }
    $key = [string]$followRedirects
    if (-not $script:HttpClient[$key]) {
        [Net.ServicePointManager]::SecurityProtocol = [Net.ServicePointManager]::SecurityProtocol -bor [Net.SecurityProtocolType]::Tls12
        $handler = New-Object System.Net.Http.HttpClientHandler
        $handler.AllowAutoRedirect = $followRedirects
        $client = New-Object System.Net.Http.HttpClient($handler)
        $client.Timeout = [Threading.Timeout]::InfiniteTimeSpan   # each request has its own limit
        $client.MaxResponseContentBufferSize = 32MB
        [void]$client.DefaultRequestHeaders.TryAddWithoutValidation('User-Agent', 'ADB-Monitor')
        $script:HttpClient[$key] = $client
    }
    return $script:HttpClient[$key]
}

function Send-HttpRequest([hashtable]$request, [int]$timeoutMs) {
    # request: @{ Uri; Method; Headers; Body; NoRedirect }. Returns @{ Task; Cancel }.
    $method = if ($request.Method) { $request.Method } else { 'GET' }
    $msg = New-Object System.Net.Http.HttpRequestMessage((New-Object System.Net.Http.HttpMethod($method)), [Uri]$request.Uri)
    if ($request.Headers) { foreach ($h in $request.Headers.Keys) { [void]$msg.Headers.TryAddWithoutValidation($h, [string]$request.Headers[$h]) } }
    if ($request.Body) { $msg.Content = New-Object System.Net.Http.StringContent([string]$request.Body, [Text.Encoding]::UTF8, 'application/json') }
    $cancel = New-Object System.Threading.CancellationTokenSource($timeoutMs)
    return @{ Task = (Get-AppHttpClient (-not $request.NoRedirect)).SendAsync($msg, $cancel.Token); Cancel = $cancel }
}

function Get-HttpReply($task) {
    $reply = @{ Success = $false; Status = 0; Text = ''; Error = ''; TimedOut = $false; NotSent = $false }
    if ($task.IsCanceled) { $reply.TimedOut = $true; $reply.Error = T 'HttpTimeout'; return $reply }
    if ($task.IsFaulted) {
        $ex = $task.Exception.GetBaseException()
        $reply.Error = $ex.Message
        # No connection at all: the other side cannot have carried out the request.
        $reply.NotSent = ($ex -is [Net.Sockets.SocketException] -and [string]$ex.SocketErrorCode -in 'ConnectionRefused', 'HostNotFound', 'HostUnreachable', 'NetworkUnreachable', 'NoData') -or
            ($ex -is [Net.WebException] -and [string]$ex.Status -eq 'NameResolutionFailure')
        return $reply
    }
    $res = $task.Result
    try {
        $reply.Status = [int]$res.StatusCode
        $reply.Success = $res.IsSuccessStatusCode
        $reply.Text = $res.Content.ReadAsStringAsync().Result   # already buffered by SendAsync
        if (-not $reply.Success) { $reply.Error = "HTTP $($reply.Status)" }
    } finally { $res.Dispose() }
    return $reply
}

function Start-HttpAsync([string]$key, [hashtable]$request, [int]$timeoutMs, [scriptblock]$onDone, [hashtable]$ctx = @{}) {
    if ($script:ExitRequested -or (Test-AsyncPending $key)) { return $false }
    $call = @{ Key = $key; Kind = 'http'; Clock = [Diagnostics.Stopwatch]::StartNew(); TimeoutMs = $timeoutMs; OnDone = $onDone; Ctx = $ctx }
    try {
        $sent = Send-HttpRequest $request $timeoutMs
        $call.Task = $sent.Task
        $call.Cancel = $sent.Cancel
    } catch {
        Write-AppLog "Request $key" $_
        $call.Failed = $_.Exception.Message
    }
    Add-AsyncCall $call
    return $true
}

function Invoke-HttpAndWait([hashtable]$request, [int]$timeoutMs, [string]$operation) {
    # For actions started by the user and for closing the program, when the answer is needed at once.
    $sent = $null
    try {
        $sent = Send-HttpRequest $request $timeoutMs
        if (-not (Wait-UiOperation $sent.Task $timeoutMs $operation)) { $sent.Cancel.Cancel(); return @{ Success = $false; Status = 0; Text = ''; Error = (T 'HttpTimeout'); TimedOut = $true } }
        return (Get-HttpReply $sent.Task)
    } catch {
        Write-AppLog 'Request' $_
        return @{ Success = $false; Status = 0; Text = ''; Error = $_.Exception.Message; TimedOut = $false }
    } finally { if ($sent) { $sent.Cancel.Dispose() } }
}

function Save-HttpFile([string]$uri, [string]$path, [int]$timeoutMs, [string]$operation) {
    # Download started by the user; throws a readable reason when it does not end with a complete file.
    $sent = Send-HttpRequest @{ Uri = $uri } $timeoutMs
    try {
        if (-not (Wait-UiOperation $sent.Task $timeoutMs $operation)) {
            $sent.Cancel.Cancel()
            throw $(if ($script:UiCancelled) { T 'OperationStopped' } else { T 'HttpTimeout' })
        }
        if ($sent.Task.IsCanceled) { throw (T 'HttpTimeout') }
        if ($sent.Task.IsFaulted) { throw $sent.Task.Exception.GetBaseException().Message }
        $res = $sent.Task.Result
        try {
            if (-not $res.IsSuccessStatusCode) { throw "HTTP $([int]$res.StatusCode)" }
            [IO.File]::WriteAllBytes($path, $res.Content.ReadAsByteArrayAsync().Result)
        } finally { $res.Dispose() }
    } finally { $sent.Cancel.Dispose() }
}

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

# Note: the space after $( in "$( (ps ..." is critical for Android mksh (without it, double-paren is arithmetic!)
$script:BridgeShellCmd = 'echo SHIZUKU_PKG=$(pm path moe.shizuku.privileged.api 2>/dev/null | head -n 1); echo PORTER_PKG=$(pm list packages 2>/dev/null | grep -i eu.darken.porter | head -n 1 | cut -d: -f2); echo SDMSE_PKG=$(pm list packages 2>/dev/null | grep -i eu.darken.sdmse | head -n 1 | cut -d: -f2); echo SHIZUKU_RUN=$( (ps -A -o ARGS 2>/dev/null || ps -A 2>/dev/null || ps 2>/dev/null) | grep -E ''shizuku_server|rikka\.shizuku\.server|app_process.*shizuku'' | grep -v grep | head -n 1); echo PORTER_RUN=$( (ps -A -o ARGS 2>/dev/null || ps -A 2>/dev/null || ps 2>/dev/null) | grep -iE ''porter_server|eu\.darken\.porter.*(server|daemon|starter)|app_process.*porter'' | grep -v grep | head -n 1)'
$script:ShizukuPackage = "moe.shizuku.privileged.api"

function ConvertFrom-BridgeText([string]$out) {
    if ($out -notmatch '(?m)^SHIZUKU_PKG=') { return $null }
    $st = @{
        ShizukuInstalled = ($out -match '(?m)^SHIZUKU_PKG=package:')
        ShizukuRunning   = ($out -match '(?m)^SHIZUKU_RUN=\S+')
        PorterPackage    = $(if ($out -match '(?m)^PORTER_PKG=(\S+)') { $matches[1].Trim() } else { $null })
        PorterRunning    = ($out -match '(?m)^PORTER_RUN=\S+')
        SdMaidPackage    = $(if ($out -match '(?m)^SDMSE_PKG=(\S+)') { $matches[1].Trim() } else { $null })
    }
    # Porter starts the same server as Shizuku: without Shizuku installed the running one belongs to Porter.
    if (-not $st.PorterRunning -and $st.PorterPackage -and -not $st.ShizukuInstalled -and $st.ShizukuRunning) {
        $st.PorterRunning = $true
        $st.ShizukuRunning = $false
    }
    return $st
}

function Get-PrivilegeBridgeStatus([string]$serial) {
    if (-not $serial) { return $null }
    $reply = Invoke-AdbUtf8 "-s `"$serial`" shell `"$($script:BridgeShellCmd)`"" 5000
    return (ConvertFrom-BridgeText $reply.Output)
}

function Request-BridgeStatus([bool]$autoStart, [string]$startedKind = '') {
    # Background version for the monitor: after connecting and after an automatic start.
    if (-not $script:ActiveSerial) { return }
    $ctx = @{ Serial = $script:ActiveSerial; Generation = $script:Generation; AutoStart = $autoStart; StartedKind = $startedKind }
    if (-not (Start-AdbAsync 'bridge' "-s `"$($ctx.Serial)`" shell `"$($script:BridgeShellCmd)`"" 8000 {
        param($reply, $ctx) Complete-BridgeStatus (ConvertFrom-BridgeText $reply.Output) $ctx
    } $ctx)) { $script:BridgeRetry = $ctx }
}

function Complete-BridgeStatus($st, $ctx) {
    if (-not (Test-CallTarget $ctx)) { return }
    Update-BridgeStatusText $st
    if ($ctx.StartedKind) { Show-BridgeStartResult $st $ctx.StartedKind; return }
    if ($st -and $ctx.AutoStart) { Start-BridgeAutomatically $st $ctx }
}

function Show-BridgeStartResult($st, [string]$kind, [string]$reason = '') {
    if (Test-BridgeRunning $st $kind) {
        Show-Balloon (T "BridgeReconnectedTitle") (T "BridgeReconnectedBody" @($kind, $script:BridgeStatusText)) ([System.Windows.Forms.ToolTipIcon]::Info)
        return
    }
    if (-not $reason) { $reason = T 'BridgeNoResponse' }
    Show-Balloon (T "BridgeNotDetectedTitle" @($kind)) (T "BridgeNotDetectedBody" @((Format-ShortText $reason 140))) ([System.Windows.Forms.ToolTipIcon]::Warning)
}

function Test-BridgeRunning($st, [string]$kind) {
    if (-not $st) { return $false }
    return ($st.ShizukuRunning -or ($kind -eq 'Porter' -and $st.PorterRunning))
}

function Update-BridgeStatusText($st) {
    $script:LastBridgeStatus = $st
    if ($null -eq $st) { $script:BridgeStatusText = T "BridgeNoAdb"; return }
    $sStr = if ($st.ShizukuRunning) { T "BridgeRunning" } elseif ($st.ShizukuInstalled) { T "BridgeStopped" } else { T "BridgeNotInstalled" }
    $pStr = if ($st.PorterRunning)  { T "BridgeRunning" } elseif ($st.PorterPackage)    { T "BridgeStopped" } else { T "BridgeNotInstalled" }
    $mStr = if ($st.SdMaidPackage)  { "OK" } else { T "BridgeNotInstalled" }
    $script:BridgeStatusText = T "BridgeStatusFmt" @($sStr, $pStr, $mStr)
}

function Get-BridgeToStart($st) {
    # Porter first: it also covers Shizuku. Nothing is started when one of them already runs.
    if ($st.PorterRunning -or $st.ShizukuRunning) { return $null }
    if ($st.PorterPackage -or $script:PorterCommand) { return "Porter" }
    if ($st.ShizukuInstalled -or $script:ShizukuCommand) { return "Shizuku" }
    return $null
}

function Get-BridgeProfile([string]$kind, $st) {
    if ($kind -eq 'Porter') {
        return @{ Package = $(if ($st) { $st.PorterPackage } else { $null }); Bins = @("libporter.so", "libshizuku.so", "libstarter.so"); Command = $script:PorterCommand }
    }
    return @{ Package = $(if ($st -and $st.ShizukuInstalled) { $script:ShizukuPackage } else { $null }); Bins = @("libshizuku.so", "libstarter.so"); Command = $script:ShizukuCommand }
}

function Set-BridgeCommand([string]$kind, [string]$command) {
    if ($kind -eq 'Porter') { $script:PorterCommand = $command } else { $script:ShizukuCommand = $command }
    Save-MonitorConfig
}

function Start-BridgeAutomatically($st, $ctx) {
    if (Test-BackgroundAdbBusy "bridge") { return }
    $kind = Get-BridgeToStart $st
    if (-not $kind) { return }
    $app = Get-BridgeProfile $kind $st
    $next = @{ Serial = $ctx.Serial; Generation = $ctx.Generation; Kind = $kind; Package = $app.Package; Bins = $app.Bins }
    if ($app.Command) { Start-BridgeChain $app.Command $next; return }
    if (-not $app.Package) { return }
    [void](Start-AdbAsync 'bridge-path' "-s `"$($ctx.Serial)`" shell pm path $($app.Package)" 5000 { param($reply, $ctx) Complete-BridgePath $reply $ctx } $next)
}

function Complete-BridgePath($reply, $ctx) {
    $dir = Get-BridgeAppDir $reply.Output
    if (-not $dir -or -not (Test-CallTarget $ctx)) { return }
    $cmd = Get-BridgeProbeCommand $dir $ctx.Package $ctx.Bins
    [void](Start-AdbAsync 'bridge-probe' "-s `"$($ctx.Serial)`" shell `"$cmd`"" 5000 {
        param($reply, $ctx)
        $found = Read-BridgeProbe $reply.Output
        if ($found -and (Test-CallTarget $ctx)) { Start-BridgeChain $found $ctx }
    } $ctx)
}

function Start-BridgeChain([string]$command, $ctx) {
    try { [void](Start-AdbChain "bridge" @("-s `"$($ctx.Serial)`" $(Normalize-AdbCommandArgs $command)") @{ Kind = $ctx.Kind; Serial = $ctx.Serial }) }
    catch { Write-AppLog 'Automatic Shizuku start' $_ }
}

# --- Finding the start command inside the installed app ---
function Get-BridgeAppDir([string]$pathOut) {
    foreach ($pattern in '(?m)^\s*package:(.+/base\.apk)\s*$', '(?m)^\s*package:(.+\.apk)\s*$') {
        if ($pathOut -match $pattern) {
            $apk = $matches[1].Trim()
            $idx = $apk.LastIndexOf('/')
            if ($idx -gt 0) { return $apk.Substring(0, $idx) }
        }
    }
    return $null
}

function Get-BridgeProbeCommand([string]$appDir, [string]$pkgName, [string[]]$bins) {
    $checks = New-Object System.Collections.Generic.List[string]
    foreach ($abi in "arm64", "arm", "x86_64", "x86") {
        foreach ($bin in $bins) { $checks.Add("if [ -x $appDir/lib/$abi/$bin ]; then echo FOUND:$appDir/lib/$abi/$bin; exit 0; fi") }
    }
    $checks.Add('for d in ' + "$appDir/lib/arm64 $appDir/lib/arm $appDir/lib/x86_64 $appDir/lib/x86" + '; do for f in $d/lib*porter*.so $d/lib*shizuku*.so $d/lib*starter*.so; do if [ -x $f ]; then echo FOUND:$f; exit 0; fi; done; done')
    $checks.Add("for s in /storage/emulated/0/Android/data/$pkgName/start.sh /storage/emulated/0/Android/data/$pkgName/files/start.sh /sdcard/Android/data/$pkgName/start.sh; do if [ -f `$s ]; then echo FOUND_SH:`$s; exit 0; fi; done")
    return ($checks -join "; ")
}

function Read-BridgeProbe([string]$res) {
    if ($res -match '(?m)^FOUND:(\S+)') { return "adb shell $($matches[1].Trim())" }
    if ($res -match '(?m)^FOUND_SH:(\S+)') { return "adb shell sh $($matches[1].Trim())" }
    return $null
}

function Find-BridgeStartCommand([string]$serial, [string]$pkgName, [string[]]$bins) {
    if (-not $serial -or -not $pkgName) { return $null }
    $dir = Get-BridgeAppDir (Invoke-AdbUtf8 "-s `"$serial`" shell pm path $pkgName" 5000).Output
    if (-not $dir) { return $null }
    return (Read-BridgeProbe (Invoke-AdbUtf8 "-s `"$serial`" shell `"$(Get-BridgeProbeCommand $dir $pkgName $bins)`"" 5000).Output)
}

# --- Commands started by the user ---
function Edit-BridgeCommand([string]$kind) {
    $st = if ($script:ActiveSerial) { Get-PrivilegeBridgeStatus $script:ActiveSerial } else { $null }
    $app = Get-BridgeProfile $kind $st
    $current = $app.Command
    if (-not $current -and $app.Package) { $current = Find-BridgeStartCommand $script:ActiveSerial $app.Package $app.Bins }
    $hint = if ($kind -eq 'Porter') { T "CmdHintPorter" } else { T "CmdHintShizuku" }
    $entered = Show-CommandInputDialog (T "CmdDialogTitle" @($kind)) $hint $current
    if ($null -eq $entered) { return $false }
    Set-BridgeCommand $kind $entered
    if (-not $script:ConfigSaved) { return $false }
    if ($entered) { Show-Balloon (T "CmdSavedTitle" @($kind)) (T "CmdSavedBody" @($kind)) ([System.Windows.Forms.ToolTipIcon]::Info) }
    else { Show-Balloon (T "CmdAutoTitle" @($kind)) (T "CmdAutoBody" @($kind)) ([System.Windows.Forms.ToolTipIcon]::Info) }
    return $true
}

function Get-BridgeCommandToRun([string]$kind, [string]$serial, $app, [bool]$silent) {
    if ($app.Command) { return $app.Command }
    $found = Find-BridgeStartCommand $serial $app.Package $app.Bins
    if ($found -or $silent) { return $found }
    if (Edit-BridgeCommand $kind) { return (Get-BridgeProfile $kind $null).Command }
    return $null
}

function Start-BridgeService([string]$kind, [string]$serial, [bool]$silent = $false) {
    if (-not $serial) {
        if (-not $silent) { Show-Balloon $kind (T "NoAdbConnected") ([System.Windows.Forms.ToolTipIcon]::Warning) }
        return $false
    }
    return (Invoke-NamedOperation (T 'WaitBridge' @($kind)) { Invoke-BridgeStart $kind $serial $silent })
}

function Invoke-BridgeStart([string]$kind, [string]$serial, [bool]$silent) {
    $app = Get-BridgeProfile $kind (Get-PrivilegeBridgeStatus $serial)
    if (-not $app.Package -and -not $app.Command) {
        if (-not $silent) { Show-Balloon $kind (T "AppNotInstalled" @($kind)) ([System.Windows.Forms.ToolTipIcon]::Warning) }
        return $false
    }
    $cmd = Get-BridgeCommandToRun $kind $serial $app $silent
    if (-not $cmd) {
        if (-not $silent) { Show-Balloon (T "BridgeNoCmdTitle" @($kind)) (T "BridgeNoCmdBody" @($kind)) ([System.Windows.Forms.ToolTipIcon]::Warning) }
        return $false
    }
    $res = Invoke-Adb "-s `"$serial`" $(Normalize-AdbCommandArgs $cmd)" 12000 $true
    if ($app.Command -and $app.Package -and ($res -match 'No such file|not found|inaccessible')) {
        # The app was updated and its folder has a new name: look the command up again and keep the new one.
        $fresh = Find-BridgeStartCommand $serial $app.Package $app.Bins
        if ($fresh -and $fresh -ne $cmd) {
            Set-BridgeCommand $kind $fresh
            $res = Invoke-Adb "-s `"$serial`" $(Normalize-AdbCommandArgs $fresh)" 12000 $true
        }
    }
    if (-not (Wait-UiDelay 1300 (T 'WaitBridge' @($kind)))) { return $false }
    $st = Get-PrivilegeBridgeStatus $serial
    Update-BridgeStatusText $st
    $ok = Test-BridgeRunning $st $kind
    if (-not $silent) {
        if ($ok) { Show-Balloon (T "BridgeStartedTitle" @($kind)) (T "BridgeStartedBody" @($kind)) ([System.Windows.Forms.ToolTipIcon]::Info) }
        else { Show-BridgeStartResult $st $kind $res }
    }
    return $ok
}

function Invoke-CheckAndReconnectBridge {
    $serial = Get-RequiredSerial "Shizuku / Porter"
    if (-not $serial) { return }
    $st = Get-PrivilegeBridgeStatus $serial
    Update-BridgeStatusText $st
    if ($null -eq $st) { Show-Balloon "Shizuku / Porter" (T 'BridgeNoResponse') ([System.Windows.Forms.ToolTipIcon]::Warning); return }
    $kind = Get-BridgeToStart $st
    if ($kind) { [void](Start-BridgeService $kind $serial $false); return }
    Show-Balloon (T "BridgeStatusBalloon") $script:BridgeStatusText ([System.Windows.Forms.ToolTipIcon]::Info)
}

function Start-SdMaidSeWithBridge {
    $serial = Get-RequiredSerial "SD Maid SE"
    if (-not $serial) { return }
    $st = Get-PrivilegeBridgeStatus $serial
    Update-BridgeStatusText $st
    if (-not ($st -and $st.SdMaidPackage)) {
        Show-Balloon "SD Maid SE" (T "SdMaidNotInstalled") ([System.Windows.Forms.ToolTipIcon]::Warning)
        return
    }
    $pkg = $st.SdMaidPackage
    $bridgeInfo = ""
    $kind = Get-BridgeToStart $st
    if ($kind -and (Start-BridgeService $kind $serial $true)) { $bridgeInfo = T "SdMaidStartedBridge" @($kind) }
    $ops = "appops set $pkg GET_USAGE_STATS allow"
    if ($script:DeviceCaps -and $script:DeviceCaps.CanManageExtStorage) { $ops += "; appops set $pkg MANAGE_EXTERNAL_STORAGE allow" }
    [void](Invoke-Adb "-s `"$serial`" shell `"$ops`"" 4000)
    $run = Invoke-AdbUtf8 "-s `"$serial`" shell monkey -p $pkg -c android.intent.category.LAUNCHER 1" 6000
    Request-BridgeStatus $false
    if ($run.Success) { Show-Balloon (T "SdMaidReadyTitle") (T "SdMaidReadyBody" @($bridgeInfo)) ([System.Windows.Forms.ToolTipIcon]::Info) }
    else { Show-CommandResult $false 'SD Maid SE' '' }
}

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

# --- Every command of the program in one table: menus, the panel and the tests read it from here ---
# Key: text; Run: action (gets the entry itself); Cap/Tag: phone feature it needs and the note shown without it;
# Adv: only with "Show advanced features"; Check: tick; Text: other text in some state; On: extra condition; Any: works while a window is open.
$script:AppCommands = @{
    # Phone and screen
    screenshot   = @{ Key = 'MenuScreenshot'; Any = $true; Run = { Take-Screenshot } }
    mirror       = @{ Key = 'MenuMirror'; Any = $true; Cap = 'CanScrcpy'; Tag = 'CapTagAndroid5'; Run = { Start-ScrcpyProfile '' } }
    record       = @{ Key = 'MenuScreenRec'; Any = $true; Cap = 'CanScreenRecord'; Tag = 'CapTagAndroid44'; Text = { if ($script:ScreenRecProcess) { T 'MenuScreenRecStop' } }; Run = { Toggle-ScreenRecord } }
    mirroroff    = @{ Key = 'MenuScrcpyOff'; Cap = 'CanScrcpy'; Tag = 'CapTagAndroid5'; Run = { Start-ScrcpyProfile 'screenoff' } }
    mirrorwifi   = @{ Key = 'MenuScrcpyWifi'; Cap = 'CanScrcpy'; Tag = 'CapTagAndroid5'; Run = { Start-ScrcpyProfile 'wifi' } }
    mirrorrec    = @{ Key = 'MenuScrcpyRec'; Cap = 'CanScrcpy'; Tag = 'CapTagAndroid5'; Run = { Start-ScrcpyProfile 'record' } }
    audiorec     = @{ Key = 'MenuScrcpyAudioRec'; Cap = 'CanScrcpy'; Tag = 'CapTagAndroid5'; Text = { if (Get-AudioRecording) { T 'MenuScrcpyAudioRecStop' } }; Run = { Start-ScrcpyExtra 'audiorec' } }
    camera       = @{ Key = 'MenuScrcpyCamera'; Cap = 'CanScrcpy'; Tag = 'CapTagAndroid5'; Run = { Start-ScrcpyExtra 'camera' } }
    newdisplay   = @{ Key = 'MenuScrcpyNewDisp'; Cap = 'CanScrcpy'; Tag = 'CapTagAndroid5'; Run = { Start-ScrcpyExtra 'newdisplay' } }
    otg          = @{ Key = 'MenuScrcpyOtg'; Run = { Start-ScrcpyExtra 'otg' } }

    # Files
    push         = @{ Key = 'MenuPushFile'; Run = { Select-AndSendFiles } }
    dropwin      = @{ Key = 'MenuDropWin'; Run = { Show-DropWindow } }
    openphone    = @{ Key = 'MenuOpenPhone'; Run = { Open-PhoneStorage 'Phone' $false } }
    opencard     = @{ Key = 'MenuOpenCard'; Run = { Open-PhoneStorage 'Card' $false } }
    photophone   = @{ Key = 'MenuPhotoPhone'; Run = { Open-PhoneStorage 'Phone' $true } }
    photocard    = @{ Key = 'MenuPhotoCard'; Run = { Open-PhoneStorage 'Card' $true } }
    openurl      = @{ Key = 'MenuOpenUrlClip'; Run = { Open-ClipboardUrlOnPhone } }
    typeclip     = @{ Key = 'MenuTypeClip'; Run = { Send-ClipboardTextToPhone } }
    convert      = @{ Key = 'MenuConvertVideo'; Run = { Convert-VideoWithFfmpeg } }

    # Apps
    appmanager   = @{ Key = 'MenuAppManager'; Cap = 'CanDebloat'; Tag = 'CapTagAndroid5'; Run = { Show-AppManagerDialog 0 } }
    apk          = @{ Key = 'MenuApk'; Run = { Install-Apk } }
    stopapp      = @{ Key = 'MenuForceStopFg'; Cap = 'CanDebloat'; Tag = 'CapTagAndroid5'; Run = { Stop-ForegroundApp } }
    trimcache    = @{ Key = 'MenuTrimCache'; Cap = 'CanDebloat'; Tag = 'CapTagAndroid5'; Run = { Clear-PhoneAppCaches } }
    uadupdate    = @{ Key = 'MenuUadUpdate'; Run = { Update-UadList } }

    # Battery and charging
    batrefresh   = @{ Key = 'MenuBatRefresh'; Run = { Show-BatteryNow } }
    bathealth    = @{ Key = 'MenuBatHealth'; Run = { Show-BatteryHealthDialog } }
    popup        = @{ Key = 'MenuBatPopup'; Check = { $script:ChargeLimitPopup }; Run = { Switch-ChargePopup } }
    plug         = @{ Key = 'MenuPlug'; Run = { Show-SmartPlugDialog } }
    resume       = @{ Key = 'MenuBatResume'; On = { $script:Recovery.Count -gt 0 -or $script:RecoveryBlocked }; Run = { Resume-ChargingByUser } }
    cutoff       = @{ Key = 'MenuBatCutoff'; Adv = $true; Cap = 'HasRoot'; Tag = 'CapTagNoRoot'; Check = { $script:AutoChargeCutoff }; Run = { Switch-RootCutoff } }
    hook         = @{ Key = 'MenuBatHook'; Adv = $true; Run = { Edit-ChargeHook } }

    # Diagnostics
    diagnostics  = @{ Key = 'MenuDiagWindow'; Run = { Show-DiagnosticsDialog } }
    deviceinfo   = @{ Key = 'MenuDeviceInfo'; Run = { Show-DeviceInfoDialog } }
    compat       = @{ Key = 'MenuFeatureCompat'; Run = { Show-FeatureCompatibilityDialog } }
    logcat       = @{ Key = 'MenuLogcatNow'; Run = { Save-LogcatSnapshot $false } }
    logcaterr    = @{ Key = 'MenuLogcatErr'; Run = { Save-LogcatSnapshot $true } }
    logcatlive   = @{ Key = 'MenuLogcatLive'; Text = { if ($script:LogcatProcess) { T 'MenuLogcatStop' } }; Run = { Toggle-LiveLogcat } }
    dmesg        = @{ Key = 'MenuDmesg'; Adv = $true; Cap = 'CanDmesg'; Tag = 'CapTagNoRoot'; Run = { Save-DmesgLog } }
    bugreport    = @{ Key = 'MenuBugreport'; Cap = 'CanBugreportZip'; Tag = 'CapTagAndroid7'; Run = { Start-Bugreport } }
    crashwatch   = @{ Key = 'MenuCrashWatch'; Check = { $script:CrashWatchEnabled }; Run = { Set-CrashWatch (-not $script:CrashWatchEnabled) } }
    openlogs     = @{ Key = 'MenuOpenLogs'; Run = { Open-LogsFolder } }
    diag         = @{ Key = 'MenuDiag'; Run = { Save-Diagnostics } }

    # Phone settings
    anim05       = @{ Key = 'MenuPsAnim05'; Run = { Invoke-PhoneSettingAction 'anim05' } }
    anim1        = @{ Key = 'MenuPsAnim1'; Run = { Invoke-PhoneSettingAction 'anim1' } }
    anim0        = @{ Key = 'MenuPsAnim0'; Run = { Invoke-PhoneSettingAction 'anim0' } }
    darkon       = @{ Key = 'MenuPsDarkOn'; Run = { Invoke-PhoneSettingAction 'darkon' } }
    darkoff      = @{ Key = 'MenuPsDarkOff'; Run = { Invoke-PhoneSettingAction 'darkoff' } }
    stayon       = @{ Key = 'MenuPsStayOn'; Run = { Invoke-PhoneSettingAction 'stayon' } }
    stayoff      = @{ Key = 'MenuPsStayOff'; Run = { Invoke-PhoneSettingAction 'stayoff' } }
    density      = @{ Key = 'MenuPsDpi'; Adv = $true; Run = { Invoke-PhoneSettingAction 'density' } }
    resolution   = @{ Key = 'MenuPsRes'; Adv = $true; Run = { Invoke-PhoneSettingAction 'resolution' } }
    screenreset  = @{ Key = 'MenuPsReset'; Adv = $true; Run = { Invoke-PhoneSettingAction 'reset' } }

    # Restart of the phone
    reboot       = @{ Key = 'MenuRebNormal'; Run = { Invoke-PhoneReboot '' (T 'MenuRebNormal') } }
    recovery     = @{ Key = 'MenuRebRecov'; Run = { Invoke-PhoneReboot 'recovery' (T 'MenuRebRecov') } }
    bootloader   = @{ Key = 'MenuRebBoot'; Adv = $true; Run = { Invoke-PhoneReboot 'bootloader' (T 'MenuRebBoot') } }
    download     = @{ Key = 'MenuRebDown'; Adv = $true; Cap = 'CanDownloadMode'; Tag = 'CapTagSamsung'; Run = { Invoke-PhoneReboot 'download' (T 'MenuRebDown') } }
    sideload     = @{ Key = 'MenuSideload'; Adv = $true; Run = { Start-OtaSideload } }

    # Shizuku / Porter
    bridgecheck  = @{ Key = 'MenuBridgeCheck'; Run = { Invoke-CheckAndReconnectBridge } }
    shizuku      = @{ Key = 'MenuStartShizuku'; Run = { [void](Start-BridgeByUser 'Shizuku') } }
    porter       = @{ Key = 'MenuStartPorter'; Run = { [void](Start-BridgeByUser 'Porter') } }
    sdmaid       = @{ Key = 'MenuRunSdMaid'; Run = { Start-SdMaidSeWithBridge } }
    shizukucmd   = @{ Key = 'MenuEditShizuku'; Adv = $true; Run = { [void](Edit-BridgeCommand 'Shizuku') } }
    portercmd    = @{ Key = 'MenuEditPorter'; Adv = $true; Run = { [void](Edit-BridgeCommand 'Porter') } }
    bridgeauto   = @{ Key = 'MenuBridgeAuto'; Check = { $script:AutoReconnectBridge }; Run = { Switch-BridgeAuto } }

    # Connection and the program itself
    wifi         = @{ Key = 'MenuWifiWindow'; Run = { Show-WifiDialog } }
    wificable    = @{ Key = 'MenuWifiConn'; Run = { Connect-AdbWifi } }
    wifipair     = @{ Key = 'MenuWifiPair11'; Run = { Pair-AdbWifi11 } }
    wifioff      = @{ Key = 'MenuWifiDiscon'; Run = { Disconnect-WifiCommand } }
    portfwd      = @{ Key = 'MenuPortFwd'; Adv = $true; Run = { Show-PortForwardDialog } }
    gnirehtet    = @{ Key = 'MenuGnirehtet'; Adv = $true; Text = { if ($script:GnirehtetProcess) { T 'MenuGnirehtetStop' } }; Run = { Switch-Gnirehtet } }
    cmd          = @{ Key = 'MenuCmd'; Adv = $true; Run = { Open-AdbConsole } }
    jobs         = @{ Key = 'MenuJobs'; Run = { Show-JobsDialog } }
    check        = @{ Key = 'MenuCheckNow'; Any = $true; Run = { Request-StatusRefresh $true } }
    restartadb   = @{ Key = 'MenuRestartAdb'; Run = { Restart-AdbServer } }
    updates      = @{ Key = 'MenuCheckUpdates'; Run = { Check-GitHubUpdates } }
    repo         = @{ Key = 'MenuSetGitHubRepo'; Run = { [void](Edit-GitHubRepo) } }
    panel        = @{ Key = 'TrayPanel'; Any = $true; Run = { Show-Panel } }
    settings     = @{ Key = 'TraySettings'; Run = { Show-SettingsDialog } }
    exit         = @{ Key = 'MenuExit'; Any = $true; Run = { Request-AppExit } }
    langpl       = @{ Label = 'Polski (PL)'; Check = { $script:Lang -eq 'PL' }; Run = { Set-AppLanguage 'PL' } }
    langen       = @{ Label = 'English (EN)'; Check = { $script:Lang -eq 'EN' }; Run = { Set-AppLanguage 'EN' } }
    autostart    = @{ Key = 'MenuAutostart'; Check = { Test-WindowsAutostart }; Run = { [void](Set-WindowsAutostart (-not (Test-WindowsAutostart))) } }
    toasts       = @{ Key = 'MenuToasts'; Check = { $script:UseToasts }; Run = { Set-UseToasts (-not $script:UseToasts); Save-MonitorConfig } }
    pathadb      = @{ Key = 'MenuPathAdb'; Run = { [void](Select-AdbExecutable) } }
    pathscrcpy   = @{ Key = 'MenuPathScrcpy'; Run = { [void](Select-ToolByUser 'Scrcpy') } }
    pathffmpeg   = @{ Key = 'MenuPathFfmpeg'; Run = { [void](Select-ToolByUser 'Ffmpeg') } }
    pathgnir     = @{ Key = 'MenuPathGnir'; Run = { [void](Select-ToolByUser 'Gnirehtet') } }
    pathaapt2    = @{ Key = 'MenuPathAapt2'; Run = { [void](Select-ToolByUser 'Aapt2') } }
    pathbundle   = @{ Key = 'MenuPathBundletool'; Run = { [void](Select-ToolByUser 'Bundletool') } }
    toolsdir     = @{ Key = 'MenuOpenTools'; Run = { Open-ToolsFolder } }

    # Shorter names of the same actions, with an access key, for the tray menu
    traymirror   = @{ Key = 'TrayMirror'; Same = 'mirror' }
    trayshot     = @{ Key = 'TrayShot'; Same = 'screenshot' }
    trayrecord   = @{ Key = 'TrayRecord'; Same = 'record' }
    traysend     = @{ Key = 'TraySend'; Same = 'push' }
}
foreach ($value in 0, 75, 80, 85, 90, 95) {
    $script:AppCommands["limit$value"] = @{ Value = $value; Label = "$value%"; Check = { param($c) $script:ChargeLimit -eq $c.Value }; Run = { param($c) Set-ChargeLimit $c.Value } }
}
$script:AppCommands['limit0'].Key = 'LimitOff'
$script:AppCommands['limit80'].Key = 'Limit80Rec'

function Get-CommandEntry([string]$id) {
    # The entry with everything taken over from the command it is another name for.
    $own = $script:AppCommands[$id]
    if (-not $own -or -not $own.Same) { return $own }
    $entry = $script:AppCommands[$own.Same].Clone()
    if (-not ($entry.Text -and (& $entry.Text $entry))) { $entry.Key = $own.Key }
    return $entry
}

function Get-CommandState([string]$id) {
    # Text, tick and availability of a command right now.
    $c = Get-CommandEntry $id
    $text = if ($c.Text) { [string](& $c.Text $c) } else { '' }
    if (-not $text) { $text = if ($c.Key) { T $c.Key } else { $c.Label } }
    $enabled = (-not $c.On -or [bool](& $c.On $c))
    $caps = $script:DeviceCaps
    if ($c.Cap -and $caps -and $caps.Sdk -gt 0 -and -not $caps[$c.Cap]) { $enabled = $false; $text = "$text [$(T $c.Tag)]" }
    if (-not $c.Any -and ($script:DialogDepth -gt 0 -or $script:UiBusy)) { $enabled = $false }
    return @{ Text = $text; Enabled = $enabled; Checked = [bool]($c.Check -and (& $c.Check $c)) }
}

function Test-CommandVisible([string]$id, [bool]$showAll) {
    return ($showAll -or $script:ShowAdvanced -or -not (Get-CommandEntry $id).Adv)
}

function Invoke-AppCommand([string]$id) {
    if ($script:ExitRequested) { return }
    $c = Get-CommandEntry $id
    if (-not $c) { return }
    # A waiting operation or an open window comes first; two of them at once would mix up their results.
    if ($id -ne 'exit' -and ($script:UiBusy -or ($script:DialogDepth -gt 0 -and -not $c.Any))) { Show-OpenWindow; return }
    try { $null = & $c.Run $c } catch {
        Write-AppLog "Command $id" $_
        Show-Balloon 'ADB Monitor' $_.Exception.Message ([System.Windows.Forms.ToolTipIcon]::Error)
    }
}

function Show-OpenWindow {
    $form = @([System.Windows.Forms.Application]::OpenForms | Where-Object { $_.Visible -and $_ -ne $script:PanelForm -and $_ -ne $script:DropForm }) | Select-Object -Last 1
    if ($form) { $form.Activate(); [void][AdbMonitor.Native]::SetForegroundWindow($form.Handle) }
}

# --- Actions behind single menu entries ---
function Test-PersistentSerial([string]$serial) {
    return ($serial -cmatch '^[A-Za-z0-9_-]{1,128}$' -and $serial -notmatch '^(emulator-|unknown$|0+$)')
}

function Get-PersistentSelection {
    $serial = $script:PreferredSerial
    if (-not $script:RememberUsb -or -not (Test-PersistentSerial $serial)) { return '' }
    if ($serial -ceq $script:SavedUsbSerial) { return $serial }
    $usb = @($script:ConnectedDevices | Where-Object { $_.Type -eq 'USB' -and $_.Serial -ceq $serial })
    if ($usb.Count -eq 1) { return $serial }
    return ''
}

function Select-PhoneByUser([string]$serial, [string]$label) {
    if ($script:DialogDepth -or $script:UiBusy -or $script:SessionEnding) { return }
    # Revoke the old target before any event can issue another phone command.
    $script:PreferredSerial = $serial
    $script:ReselectPhone = $true
    Set-ActiveDevice $null
    $script:LastState = 'retry'
    $pending = T 'VerifyTarget' @($(if ($serial) { "$label [$serial]" } else { T 'MenuDevicesAuto' }))
    Set-TrayState 'waiting' $pending
    if ($script:RememberUsb) {
        $script:SavedUsbSerial = Get-PersistentSelection
        Save-MonitorConfig
    }
    Request-StatusRefresh $false
}

function Set-ChargeLimit([int]$value, [bool]$notifyUser = $true) {
    # Turning the limit off first gives charging back to every phone it was taken from.
    if ($value -eq 0 -and -not (Resolve-ChargeRecovery)) { return $false }
    $script:ChargeLimit = $value
    $script:ChargeLimitNotified = $false
    Save-MonitorConfig
    $msg = if ($value -eq 0) { T "LimitDisabledBody" } else { T "LimitSetBody" @($value) }
    if ($notifyUser) { Show-Balloon (T "LimitTitle") $msg ([System.Windows.Forms.ToolTipIcon]::Info) }
    return $true
}

function Switch-ChargePopup {
    $script:ChargeLimitPopup = -not $script:ChargeLimitPopup
    Save-MonitorConfig
    Show-Balloon (T "PopupTitle") $(if ($script:ChargeLimitPopup) { T "PopupOnBody" } else { T "PopupOffBody" }) ([System.Windows.Forms.ToolTipIcon]::Info)
}

function Switch-RootCutoff {
    $script:AutoChargeCutoff = -not $script:AutoChargeCutoff
    $script:ChargeLimitNotified = $false
    Save-MonitorConfig
    if ($script:AutoChargeCutoff) { Show-Balloon (T "CutoffRootTitle") (T "CutoffOnBody") ([System.Windows.Forms.ToolTipIcon]::Info) }
    else { Show-Balloon (T "CutoffTitle") (T "CutoffOffBody") ([System.Windows.Forms.ToolTipIcon]::Info) }
}

function Edit-ChargeHook {
    $val = Show-CommandInputDialog (T "HookDialogTitle") (T "HookDialogHint") $script:ChargeCutoffHook
    if ($null -eq $val) { return }
    $script:ChargeCutoffHook = $val
    Save-MonitorConfig
    Show-Balloon (T "LimitTitle") $(if ($val) { T "HookSavedBody" } else { T "HookClearedBody" }) ([System.Windows.Forms.ToolTipIcon]::Info)
}

function Resume-ChargingByUser {
    # Works without the phone too: a smart plug can always be switched on.
    [void](Resolve-ChargeRecovery)
}

function Show-BatteryNow {
    if (-not (Get-RequiredSerial (T "BatPrefix"))) { return }
    $script:ConnectNotice = $false
    Stop-AsyncCalls 'battery'
    $ctx = @{ Serial = $script:ActiveSerial; Generation = $script:Generation }
    $reply = Invoke-NamedOperation (T 'WaitBattery') { Invoke-AdbUtf8 "-s `"$($ctx.Serial)`" shell `"$($script:BatteryShellCmd)`"" 8000 }
    if (-not (Test-CallTarget $ctx)) { return }
    Complete-BatteryRead $reply $ctx
    $icon = if ($script:LastBatInfo) { 'Info' } else { 'Warning' }
    Show-Balloon (T "BatPrefix") $script:BatteryDetailText $icon
}

function Set-CrashWatch([bool]$on) {
    $script:CrashWatchEnabled = $on
    if ($on) { $script:CrashLastStart = [DateTime]::MinValue } else { Stop-CrashWatcher }
    Save-MonitorConfig
}

function Set-UseToasts([bool]$on) {
    $script:UseToasts = $on
    $script:ToastFailCount = 0
}

function Start-BridgeByUser([string]$kind) {
    $serial = Get-RequiredSerial 'Shizuku / Porter'
    if ($serial) { return (Start-BridgeService $kind $serial $false) }
    return $false
}

function Switch-BridgeAuto {
    $script:AutoReconnectBridge = -not $script:AutoReconnectBridge
    Save-MonitorConfig
    Show-Balloon "Shizuku / Porter" $(if ($script:AutoReconnectBridge) { T "BridgeAutoOn" } else { T "BridgeAutoOff" }) ([System.Windows.Forms.ToolTipIcon]::Info)
}

function Open-AdbConsole {
    # A command window where adb, scrcpy and ffmpeg can be started by name.
    if (-not (Test-AdbPresent)) { Show-AdbMissing; return }
    $dirs = @(Split-Path $script:AdbPath -Parent)
    if ((Find-Scrcpy $false) -and $script:ScrcpyPath) { $dirs += Split-Path $script:ScrcpyPath -Parent }
    if ((Find-Ffmpeg $false) -and $script:FfmpegPath) { $dirs += Split-Path $script:FfmpegPath -Parent }
    $pathAdd = ($dirs | Select-Object -Unique) -join ";"
    Start-Process "cmd.exe" -WorkingDirectory $dirs[0] -ArgumentList "/k title $(T 'CmdTitle') & set `"ADB=$($script:AdbPath)`" & set `"PATH=$pathAdd;%PATH%`" & adb devices"
}

$script:ToolChoices = @{
    Scrcpy     = @{ Title = 'SelectScrcpyTitle'; Filter = 'SelectScrcpyFilter'; File = 'ScrcpyConfigFile'; Path = 'ScrcpyPath' }
    Ffmpeg     = @{ Title = 'SelectFfmpegTitle'; Filter = 'SelectFfmpegFilter'; File = 'FfmpegConfigFile'; Path = 'FfmpegPath' }
    Gnirehtet  = @{ Title = 'SelectGnirTitle'; Filter = 'SelectGnirFilter'; File = 'GnirehtetConfigFile'; Path = 'GnirehtetPath' }
    Aapt2      = @{ Title = 'SelectAapt2Title'; Filter = 'SelectAapt2Filter'; File = 'Aapt2ConfigFile'; Path = 'Aapt2Path' }
    Bundletool = @{ Title = 'SelectBundletoolTitle'; Filter = 'SelectBundletoolFilter'; File = 'BundletoolConfigFile'; Path = 'BundletoolPath' }
}

function Select-ToolByUser([string]$tool) {
    if ($tool -eq 'Adb') { return (Select-AdbExecutable) }
    $c = $script:ToolChoices[$tool]
    $p = Select-ExeManual (T $c.Title) (T $c.Filter) (Get-Variable -Name $c.File -Scope Script -ValueOnly)
    if (-not $p) { return $false }
    Set-Variable -Name $c.Path -Scope Script -Value $p
    if ($script:PathSaved) { Show-Balloon "ADB Monitor" (T "ToolPathSaved" @($p)) ([System.Windows.Forms.ToolTipIcon]::Info) }
    return $true
}

function Set-AppLanguage([string]$newLang) {
    if ($script:Lang -eq $newLang) { return }
    $script:Lang = $newLang
    Save-MonitorConfig
    Update-UiLanguage
    Show-Balloon (T "LangChangedTitle") (T "LangChangedBody") ([System.Windows.Forms.ToolTipIcon]::Info)
}

function Update-UiLanguage {
    # Menus are built when they open; windows that stay in memory are made again in the new language.
    if ($script:DropForm) { $script:DropForm.Close(); Show-DropWindow }
    if ($script:PanelForm) {
        $wasOpen = $script:PanelForm.Visible
        $script:PanelForm.Dispose()
        $script:PanelForm = $null
        if ($wasOpen) { Show-Panel }
    }
    Update-BridgeStatusText $script:LastBridgeStatus
    if ($script:LastBatInfo) { Add-BatteryTexts $script:LastBatInfo $script:ActiveSerial }
    Set-BatteryDisplay $script:LastBatInfo
    if ($script:LastState -eq 'device') { Show-DeviceStatusText }
    elseif ($script:AdbProblem) { Set-TrayState 'problem' (T @{ missing = 'AdbMissingShort'; hung = 'AdbHungTray'; gave_up = 'AdbGaveUpShort' }[$script:AdbProblem]) }
    else { $view = Get-StateView $script:LastState $null; Set-TrayState $view.Icon $view.Text }
}

# --- Diagnostics: what is wrong with the connection, logs and reports in one window ---
function Get-ConnectionChecks {
    # Ordered from the computer to the phone, so the first problem on the list is the one to fix.
    $found = [bool]($script:AdbPath -and [IO.File]::Exists($script:AdbPath))
    $version = if ($found) { Get-ToolVersion $script:AdbPath } else { '' }
    $checks = @(@{ State = $(if ($found) { 'ok' } else { 'error' }); Text = $(if ($found) { T 'DiagAdbFound' @($(if ($version -eq 'detected') { Split-Path $script:AdbPath -Parent } else { $version })) } else { T 'AdbMissingShort' }) })
    if ($found) {
        $server = switch ($script:LastProbeResult) { 'ok' { 'ok' } '' { 'warn' } default { 'error' } }
        $checks += @{ State = $server; Text = (T $(switch ($server) { 'ok' { 'DiagServerOk' } 'warn' { 'DiagServerWait' } default { 'DiagServerBad' } })) }
    }
    if ($script:LastState -eq 'device') { $checks += @{ State = 'ok'; Text = (T 'DiagPhoneOk' @($script:ActiveModel, (Get-AdbTransport $script:ActiveSerial))) } }
    elseif ($found) { $checks += @{ State = $(if ($script:LastState -in 'none', 'missing', 'init', 'lost', 'retry') { 'warn' } else { 'error' }); Text = $(if ($script:StatusText) { $script:StatusText } else { T 'StateNoPhone' }) } }
    if ($script:LastAdbTimeout) { $checks += @{ State = 'warn'; Text = (T 'DiagTimeout' @($script:LastAdbTimeout.ToString('HH:mm'))) } }
    if ($script:AdbRestarts) { $checks += @{ State = 'warn'; Text = (T 'DiagRestarts' @($script:AdbRestarts)) } }
    return $checks
}

function Update-ConnectionChecks($ui) {
    $checks = @(Get-ConnectionChecks)
    for ($i = 0; $i -lt $ui.Checks.Count; $i++) {
        $has = ($i -lt $checks.Count)
        Set-TextIfChanged $ui.Checks[$i] $(if ($has) { "$(Get-ResultMark $checks[$i].State) $($checks[$i].Text)" } else { '' })
        $ui.Checks[$i].Visible = ($has -or $i -lt 4)
        if ($has) { $ui.Checks[$i].ForeColor = (Get-AppTheme).Color[@{ ok = 'Success'; warn = 'Warning'; error = 'Danger' }[$checks[$i].State]] }
    }
    Set-TextIfChanged $ui.Live $(if ($script:LogcatProcess) { T 'DiagLiveStop' } else { T 'DiagLiveStart' })
}

function Save-ChosenLog($ui) {
    # Whole system, or only the app typed or picked in the list.
    $pkg = $ui.App.Text.Trim()
    if ($ui.App.SelectedIndex -eq 0 -or -not $pkg -or $pkg -eq (T 'DiagAllApps')) { Save-LogcatSnapshot ($ui.Range.SelectedIndex -eq 0); return }
    $serial = Get-RequiredSerial (T 'AppLogTitle')
    if (-not $serial) { return }
    if ($pkg -notmatch '^[A-Za-z0-9_.]+$') { Show-AppMessage (T 'DiagBadPackage') (T 'DiagWindowTitle'); return }
    Save-AppLogcat $serial $pkg ($ui.Range.SelectedIndex -eq 0)
}

function Request-UserPackages($ui) {
    if (-not $script:ActiveSerial) { return }
    [void](Start-AdbAsync 'diag-apps' "-s `"$($script:ActiveSerial)`" shell pm list packages --user 0 -3" 10000 {
        param($reply, $ctx)
        if (-not $reply.Success -or $ctx.Ui.Form.IsDisposed) { return }
        foreach ($p in ((ConvertFrom-PackageSection $reply.Output) | Sort-Object)) { [void]$ctx.Ui.App.Items.Add($p) }
    } @{ Ui = $ui })
}

function New-DiagnosticsForm {
    $form = New-AppForm (T 'DiagWindowTitle') 560 0
    $ui = @{
        Form = $form; Checks = @(1..5 | ForEach-Object { New-AppLabel '' })
        App     = New-AppComboBox (T 'DiagApp') @((T 'DiagAllApps')) 0
        Range   = New-AppComboBox (T 'DiagRange') @((T 'DiagRangeErr'), (T 'DiagRangeAll')) 0
        Crash   = New-AppCheckBox (T 'MenuCrashWatch') $script:CrashWatchEnabled
        Restart = New-AppButton (T 'DiagRestartAdb') 'Secondary' { param($s, $e) Restart-AdbServer; Update-ConnectionChecks $s.FindForm().Tag }
        Save    = New-AppButton (T 'DiagSaveLog') 'Primary' { param($s, $e) Save-ChosenLog $s.FindForm().Tag }
        Live    = New-AppButton (T 'DiagLiveStart') 'Secondary' { param($s, $e) Toggle-LiveLogcat; Update-ConnectionChecks $s.FindForm().Tag }
    }
    $ui.App.DropDownStyle = 'DropDown'
    $grid = New-AppGrid @('100%') 'Top'
    Add-GridRow $grid @((New-AppLabel (T 'DiagSecConnection') 'Bold'))
    foreach ($l in $ui.Checks) { $l.MaximumSize = New-Object System.Drawing.Size(520, 0); $l.Margin = New-Object System.Windows.Forms.Padding(8, 2, 0, 2); Add-GridRow $grid @($l) }
    Add-GridRow $grid @((New-ButtonRow @($ui.Restart) -Left))
    Add-GridRow $grid @((New-AppLabel (T 'DiagSecLogs') 'Bold'))
    $filter = New-AppGrid @('auto', '60%', 'auto', '40%') 'Top'
    $lblApp = New-AppLabel (T 'DiagApp')
    $lblRange = New-AppLabel (T 'DiagRange')
    $lblApp.Anchor = 'Left'
    $lblRange.Anchor = 'Left'
    Add-GridRow $filter @($lblApp, $ui.App, $lblRange, $ui.Range)
    Add-GridRow $grid @($filter)
    $folder = New-AppButton (T 'DiagOpenLogs') 'Secondary' { Open-LogsFolder }
    Add-GridRow $grid @((New-ButtonRow @($ui.Save, $ui.Live, $folder) -Left))
    Add-GridRow $grid @($ui.Crash)
    Add-GridRow $grid @((New-AppLabel (T 'DiagSecReports') 'Bold'))
    $bug = New-AppButton (T 'DiagBugreport') 'Secondary' { Start-Bugreport }
    $own = New-AppButton (T 'DiagOwnReport') 'Secondary' { Save-Diagnostics }
    Add-GridRow $grid @((New-ButtonRow @($bug, $own) -Left))
    $close = New-AppButton (T 'BtnClose')
    $close.DialogResult = 'Cancel'
    $form.Controls.Add($grid)
    $form.Controls.Add((New-ButtonRow @($close)))
    $form.CancelButton = $close
    $form.ActiveControl = $close
    $form.Tag = $ui
    return $form
}

function Show-DiagnosticsDialog {
    $form = New-DiagnosticsForm
    $ui = $form.Tag
    $ui.Crash.Add_CheckedChanged({ Set-CrashWatch $ui.Crash.Checked })
    $tick = New-Object System.Windows.Forms.Timer
    $tick.Interval = 1000
    $tick.Tag = $ui
    $tick.Add_Tick({ param($s, $e) Update-ConnectionChecks $s.Tag })
    $form.Add_Shown({ Request-UserPackages $ui })
    try {
        Update-ConnectionChecks $ui
        $tick.Start()
        [void](Show-AppDialog $form)
    } finally { $tick.Dispose(); Stop-AsyncCalls 'diag-apps'; $form.Dispose() }
}

# --- Menus, built from the command table each time they open (always current text, language and state) ---
# '-' separator; 'id' command; @{ Sub; Items } submenu; '@...' a part that depends on the phone.
$script:TrayLayout = @('@status', '-', 'trayshot', 'traymirror', 'trayrecord', 'traysend', '-', @{ Sub = 'TrayDevices'; Items = @('@devices', '-', 'wifi') }, 'panel', 'settings', '-', 'exit')

$script:LimitLayout = @('limit0', 'limit75', 'limit80', 'limit85', 'limit90', 'limit95')
$script:MirrorLayout = @('mirroroff', 'mirrorwifi', 'mirrorrec', '-', 'audiorec', 'camera', 'newdisplay', 'otg')
$script:PhoneSetLayout = @('anim05', 'anim1', 'anim0', '-', 'darkon', 'darkoff', 'stayon', 'stayoff', '-', 'density', 'resolution', 'screenreset')
$script:BridgeLayout = @('@bridge', '-', 'bridgecheck', 'shizuku', 'porter', 'sdmaid', '-', 'shizukucmd', 'portercmd', '-', 'bridgeauto')
$script:RebootLayout = @('reboot', 'recovery', 'bootloader', 'download', 'sideload')

$script:PanelLayouts = [ordered]@{
    PanelApps        = @('appmanager', 'apk', '-', 'stopapp', 'trimcache', 'uadupdate')
    PanelFiles       = @('push', 'dropwin', '-', 'openphone', 'opencard', 'photophone', 'photocard', '-', 'openurl', 'typeclip', 'convert')
    PanelBattery     = @('batrefresh', 'bathealth', '-', @{ Sub = 'MenuChargeLimit'; Items = $script:LimitLayout }, 'popup', 'plug', 'resume', '-', 'cutoff', 'hook')
    PanelDiagnostics = @('diagnostics', 'deviceinfo', 'compat', '-', 'logcat', 'logcaterr', 'logcatlive', 'openlogs', 'crashwatch', '-', 'dmesg', 'bugreport', 'diag')
    PanelMore        = @(@{ Sub = 'MenuScrcpy'; Items = $script:MirrorLayout }, @{ Sub = 'MenuPhoneSet'; Items = $script:PhoneSetLayout }, @{ Sub = 'MenuBridge'; Items = $script:BridgeLayout }, @{ Sub = 'MenuReboot'; Items = $script:RebootLayout },
        '-', 'wifi', 'wifioff', 'portfwd', 'gnirehtet', 'cmd', '-', 'jobs', 'check', 'restartadb', 'updates', 'settings')
}

# "Classic menu" from the settings: every command in the tray menu, in the order known from version 2.8.0
$script:ClassicLayout = @(
    '@version', '@status', '@caps', @{ Sub = 'MenuDevices'; Items = @('@devices') }, 'jobs', 'screenshot', 'mirror', '-',
    'openphone', 'opencard', @{ Sub = 'MenuPhotos'; Items = @('photocard', 'photophone') }, '-',
    @{ Sub = 'MenuQuick'; Items = @('openurl', 'typeclip', 'push', 'dropwin', '-', 'record', 'convert', '-', 'gnirehtet') },
    @{ Sub = 'MenuWifi'; Items = @('wificable', 'wifipair', 'wifi', '-', 'wifioff') },
    @{ Sub = 'MenuTools'; Items = @('deviceinfo', 'compat', 'cmd', 'apk', 'portfwd',
        @{ Sub = 'MenuPhoneSet'; Items = $script:PhoneSetLayout }, @{ Sub = 'MenuScrcpy'; Items = $script:MirrorLayout }, '-',
        @{ Sub = 'MenuApps'; Items = @('appmanager', '-', 'trimcache', 'stopapp', '-', 'uadupdate') },
        @{ Sub = 'MenuLogs'; Items = @('logcat', 'logcaterr', 'logcatlive', '-', 'dmesg', 'bugreport', 'crashwatch', '-', 'openlogs') }, '-',
        @{ Sub = 'MenuReboot'; Items = $script:RebootLayout }) },
    @{ Sub = 'MenuBattery'; Items = @('@battery', 'batrefresh', 'bathealth', '-', @{ Sub = 'MenuChargeLimit'; Items = $script:LimitLayout }, 'popup', 'hook', 'plug', '-', 'cutoff', 'resume') },
    @{ Sub = 'MenuBridge'; Items = $script:BridgeLayout }, '-', 'panel', 'diagnostics', 'check', 'restartadb',
    @{ Sub = 'MenuSettings'; Items = @('settings', '-', @{ Sub = 'MenuLanguage'; Items = @('langpl', 'langen') }, 'autostart', 'toasts', '-', 'updates', 'repo', '-',
        'pathadb', 'pathscrcpy', 'pathffmpeg', 'pathgnir', 'pathaapt2', 'pathbundle', 'toolsdir', 'diag') }, '-', 'exit'
)

function Get-LayoutCommands([object[]]$layout) {
    # Ids of all commands in a layout, submenus included.
    foreach ($entry in $layout) {
        if ($entry -is [hashtable]) { Get-LayoutCommands $entry.Items }
        elseif ($entry -notmatch '^[-@]') { $entry }
    }
}

function New-CommandItem([string]$id) {
    $state = Get-CommandState $id
    $item = New-Object System.Windows.Forms.ToolStripMenuItem($state.Text)
    $item.Tag = $id
    $item.Enabled = $state.Enabled
    $item.Checked = $state.Checked
    $item.Add_Click({ param($s, $e) Invoke-AppCommand ([string]$s.Tag) })
    return $item
}

function New-InfoItem([string]$text) {
    $item = New-Object System.Windows.Forms.ToolStripMenuItem($text.Replace('&', '&&'))
    $item.Enabled = $false
    return $item
}

function Add-DeviceItems($items) {
    $auto = New-Object System.Windows.Forms.ToolStripMenuItem((T "MenuDevicesAuto"))
    $auto.Checked = -not $script:PreferredSerial
    $auto.Enabled = ($script:DialogDepth -eq 0)
    $auto.Add_Click({ Select-PhoneByUser '' '' })
    [void]$items.Add($auto)
    if (@($script:ConnectedDevices).Count -eq 0) { [void]$items.Add((New-InfoItem (T "MenuDevicesNone"))); return }
    foreach ($d in $script:ConnectedDevices) {
        $label = "$($d.Model) [$($d.Type)] ($($d.Serial))"
        $item = New-Object System.Windows.Forms.ToolStripMenuItem($label.Replace('&', '&&'))
        $item.Tag = $d.Serial
        $item.Checked = ($script:ActiveSerial -ceq $d.Serial)
        $item.Enabled = ($script:DialogDepth -eq 0)
        $item.Add_Click({ param($s, $e) Select-PhoneByUser ([string]$s.Tag) $s.Text.Replace('&&', '&') })
        [void]$items.Add($item)
    }
}

function Add-SpecialItem($items, [string]$name) {
    switch ($name) {
        '@status' {
            # The first row says how the phone is connected; a click opens the panel with everything else.
            $item = New-Object System.Windows.Forms.ToolStripMenuItem(([string]$script:StatusText).Replace('&', '&&'))
            $item.Font = (Get-AppTheme).Font.Bold
            $item.AccessibleDescription = T 'TrayStatusHint'
            $item.ToolTipText = T 'TrayStatusHint'
            $item.Add_Click({ Invoke-AppCommand 'panel' })
            [void]$items.Add($item)
        }
        '@devices' { Add-DeviceItems $items }
        '@version' { [void]$items.Add((New-InfoItem "ADB Monitor v$($script:AppVersion) ($($script:Lang))")) }
        '@caps'    { $text = Get-CapsSummary; if ($text) { [void]$items.Add((New-InfoItem $text)) } }
        '@battery' { [void]$items.Add((New-InfoItem $script:BatteryDetailText)) }
        '@bridge'  { [void]$items.Add((New-InfoItem $script:BridgeStatusText)) }
    }
}

function Add-MenuItems($items, [object[]]$layout, [bool]$showAll) {
    $separator = $false
    foreach ($entry in $layout) {
        if ($entry -is [string] -and $entry -eq '-') { $separator = ($items.Count -gt 0); continue }
        if ($entry -is [string] -and $entry[0] -ne '@' -and -not (Test-CommandVisible $entry $showAll)) { continue }
        # A separator is added only when something follows it.
        if ($separator) { [void]$items.Add((New-Object System.Windows.Forms.ToolStripSeparator)); $separator = $false }
        if ($entry -is [hashtable]) {
            $sub = New-Object System.Windows.Forms.ToolStripMenuItem((T $entry.Sub))
            Add-MenuItems $sub.DropDownItems $entry.Items $showAll
            [void]$items.Add($sub)
        } elseif ($entry[0] -eq '@') { Add-SpecialItem $items $entry }
        else { [void]$items.Add((New-CommandItem $entry)) }
    }
}

function Update-MenuItems($menu, [object[]]$layout, [bool]$showAll) {
    $old = @($menu.Items)
    $menu.SuspendLayout()
    $menu.Items.Clear()
    Add-MenuItems $menu.Items $layout $showAll
    $menu.ResumeLayout($true)
    foreach ($item in $old) { $item.Dispose() }
}

function New-TrayMenu {
    $menu = New-Object System.Windows.Forms.ContextMenuStrip
    $menu.Add_Opening({
        param($s, $e)
        Update-MenuItems $s $(if ($script:ClassicMenu) { $script:ClassicLayout } else { $script:TrayLayout }) $script:ClassicMenu
        $e.Cancel = $false
    })
    return $menu
}

function New-PanelMenu([string]$name) {
    $menu = New-Object System.Windows.Forms.ContextMenuStrip
    $menu.Tag = $name
    $menu.Add_Opening({ param($s, $e) Update-MenuItems $s $script:PanelLayouts[[string]$s.Tag] $false; $e.Cancel = $false })
    return $menu
}

# --- Panel of the active phone: which phone, in what state, what can be done, what is going on ---
function New-ChecklistBox {
    # Shown instead of the phone data when no phone is ready: three steps, the finished ones are ticked.
    $grid = New-AppGrid @('100%') 'Top'
    $ui = @{ Grid = $grid; Steps = @(); Problem = New-AppLabel '' 'Danger' }
    Add-GridRow $grid @((New-AppLabel (T 'StepsTitle') 'Bold'))
    foreach ($i in 1..3) {
        $step = New-AppLabel (T "Step$i")
        $step.MaximumSize = New-Object System.Drawing.Size(380, 0)
        $ui.Steps += $step
        Add-GridRow $grid @($step)
    }
    $ui.Problem.MaximumSize = New-Object System.Drawing.Size(380, 0)
    Add-GridRow $grid @($ui.Problem)
    $ui.Adb = New-AppButton (T 'StepsPickAdb') 'Secondary' { [void](Select-AdbExecutable) }
    $wifi = New-AppButton (T 'MenuWifiWindow') 'Secondary' { Invoke-AppCommand 'wifi' }
    $check = New-AppButton (T 'MenuCheckNow') 'Primary' { Invoke-AppCommand 'check' }
    Add-GridRow $grid @((New-ButtonRow @($check, $wifi, $ui.Adb) -Left))
    return $ui
}

function New-PhoneBox {
    $grid = New-AppGrid @('100%') 'Top'
    $ui = @{
        Grid = $grid; Shown = @()
        Details = New-AppLabel '' 'Muted'
        Battery = New-AppLabel '' 'Bold'
        Power   = New-AppLabel ''
        Limit   = New-AppLabel ''
        Bar     = New-Object System.Windows.Forms.ProgressBar
    }
    $ui.Bar.Dock = 'Fill'
    $ui.Bar.Style = 'Continuous'
    $ui.Bar.AccessibleName = T 'BatPrefix'
    $ui.Bar.Margin = New-Object System.Windows.Forms.Padding(0, 6, 8, 6)
    $bat = New-AppGrid @('auto', '100%', 'auto') 'Top'
    Add-GridRow $bat @($ui.Battery, $ui.Bar, $ui.Power) '28'
    $limit = New-AppGrid @('100%', 'auto') 'Top'
    $change = New-AppButton (T 'PanelChange') 'Secondary' { param($s, $e) Show-LimitMenu $s }
    $ui.Limit.Anchor = 'Left'
    Add-GridRow $limit @($ui.Limit, $change)
    $actions = New-AppGrid @('25%', '25%', '25%', '25%') 'Top'
    $row = foreach ($a in @('screenshot', 'PanelShot'), @('mirror', 'PanelMirror'), @('record', 'PanelRecord'), @('push', 'PanelSend')) {
        $b = New-AppButton (T $a[1]) $(if ($a[0] -eq 'screenshot') { 'Primary' } else { 'Secondary' })
        $b.Tag = $a[0]
        $b.Dock = 'Fill'
        $b.MinimumSize = New-Object System.Drawing.Size(80, 40)
        $b.AccessibleName = (T $script:AppCommands[$a[0]].Key)
        $b.Add_Click({ param($s, $e) Invoke-AppCommand ([string]$s.Tag) })
        if ($a[0] -eq 'record') { $ui.Record = $b }
        $b
    }
    Add-GridRow $actions $row
    foreach ($c in $ui.Details, $bat, $limit, $actions) { Add-GridRow $grid @($c) }
    return $ui
}

function Show-LimitMenu($button) {
    $menu = $button.FindForm().Tag.LimitMenu
    $menu.Show($button, (New-Object System.Drawing.Point(0, $button.Height)))
}

function New-JobsBox {
    $grid = New-AppGrid @('100%', 'auto') 'Bottom'
    $ui = @{ Grid = $grid; JobId = ''; File = ''; Running = New-AppLabel ''; Result = New-AppLabel '' }
    foreach ($l in $ui.Running, $ui.Result) {
        $l.AutoSize = $false
        $l.AutoEllipsis = $true
        $l.Dock = 'Fill'
        $l.TextAlign = 'MiddleLeft'
        $l.MinimumSize = New-Object System.Drawing.Size(0, 36)
    }
    $ui.Stop = New-AppButton (T 'JobCancel') 'Secondary' { param($s, $e) $p = $s.FindForm().Tag; [void](Stop-RunningJob $p.Jobs.JobId); Update-Panel $p }
    $ui.Show = New-AppButton (T 'JobShowFile') 'Secondary' { param($s, $e) $f = $s.FindForm().Tag.Jobs.File; if ($f -and (Test-Path -LiteralPath $f)) { Show-SavedLogInExplorer $f } }
    Add-GridRow $grid @($ui.Running, $ui.Stop)
    Add-GridRow $grid @($ui.Result, $ui.Show)
    return $ui
}

function New-DropBox {
    $drop = New-Object System.Windows.Forms.Label
    $drop.Text = T 'PanelDrop'
    $drop.Dock = 'Fill'
    $drop.TextAlign = 'MiddleCenter'
    $drop.BorderStyle = 'FixedSingle'
    $drop.ForeColor = (Get-AppTheme).Color.Muted
    $drop.Margin = New-Object System.Windows.Forms.Padding(4, 8, 4, 8)
    Register-FileDrop $drop
    return $drop
}

function New-PanelForm {
    $form = New-AppForm 'ADB Monitor' 440 520
    $form.FormBorderStyle = 'FixedSingle'
    $form.MinimizeBox = $true
    $form.StartPosition = 'Manual'
    $ui = @{ Form = $form; Devices = New-AppComboBox (T 'MenuDevices') @(); DeviceKey = '-'; State = New-AppLabel '' 'Bold'; Phone = New-PhoneBox; Steps = New-ChecklistBox; Jobs = New-JobsBox; Drop = New-DropBox; MenuButtons = @() }
    $ui.State.Anchor = 'Right'
    $ui.State.TextAlign = 'MiddleRight'
    $ui.Devices.Add_SelectionChangeCommitted({ param($s, $e) Select-PanelDevice $s.FindForm().Tag })
    $ui.LimitMenu = New-Object System.Windows.Forms.ContextMenuStrip
    $ui.LimitMenu.Add_Opening({ param($s, $e) Update-MenuItems $s $script:LimitLayout $true; $e.Cancel = $false })
    $top = New-AppGrid @('100%', 'auto') 'Top'
    Add-GridRow $top @($ui.Devices, $ui.State)
    $menus = New-Object System.Windows.Forms.FlowLayoutPanel
    $menus.AutoSize = $true
    $menus.Dock = 'Fill'
    foreach ($name in $script:PanelLayouts.Keys) {
        $b = New-AppButton (T $name)
        $b.MinimumSize = New-Object System.Drawing.Size(40, 32)
        $b.Padding = New-Object System.Windows.Forms.Padding(2, 0, 2, 0)
        $b.Margin = New-Object System.Windows.Forms.Padding(2, 4, 2, 4)
        if ($name -eq 'PanelMore') { $b.AccessibleName = T 'PanelMoreName' }
        $b.Tag = New-PanelMenu $name
        $b.Add_Click({ param($s, $e) $s.Tag.Show($s, (New-Object System.Drawing.Point(0, $s.Height))) })
        $ui.MenuButtons += $b
        $menus.Controls.Add($b)
    }
    $grid = New-AppGrid @('100%')
    Add-GridRow $grid @($top)
    Add-GridRow $grid @($ui.Phone.Grid)
    Add-GridRow $grid @($ui.Steps.Grid)
    Add-GridRow $grid @($ui.Drop) '100%'
    Add-GridRow $grid @($menus)
    Add-GridRow $grid @($ui.Jobs.Grid)
    $form.Controls.Add($grid)
    Register-FileDrop $form
    $form.Tag = $ui
    return $form
}

# --- Keeping the panel up to date (only while it is visible) ---
function Set-TextIfChanged($control, [string]$text) { if ($control.Text -cne $text) { $control.Text = $text } }

function Get-StateWord {
    # Word, mark and colour of the connection state; the same words as in the tray menu.
    if ($script:LastState -eq 'device') { return @{ Text = "$([char]0x2713) $(T 'StateConnected' @((Get-AdbTransport $script:ActiveSerial)))"; Kind = 'Success' } }
    if ($script:LastState -in 'unauthorized', 'authorizing', 'recovery', 'sideload') { return @{ Text = "! $(T $(if ($script:LastState -in 'recovery', 'sideload') { 'StateWaiting' } else { 'StateConfirm' }))"; Kind = 'Warning' } }
    if ($script:LastState -in 'adb_hung', 'no_adb') { return @{ Text = "$([char]0x00D7) $(T $(if ($script:LastState -eq 'no_adb') { 'AdbMissingShort' } else { 'StateNoAnswer' }))"; Kind = 'Danger' } }
    if ($script:LastState -in 'usb_no_adb', 'offline', 'no_permission') { return @{ Text = "$([char]0x00D7) $(T 'StateNoAccess')"; Kind = 'Danger' } }
    return @{ Text = (T 'StateNoPhone'); Kind = 'Muted' }
}

function Update-PanelDevices($ui) {
    $devices = @($script:ConnectedDevices)
    $key = (@($devices | ForEach-Object { "$($_.Serial)|$($_.Model)" }) + "$($script:ActiveSerial)>$($script:PreferredSerial)") -join ';'
    if ($ui.DeviceKey -ceq $key -or $ui.Devices.DroppedDown) { return }
    $ui.DeviceKey = $key
    $ui.Serials = @($devices | ForEach-Object { $_.Serial }) + ''
    $ui.Devices.Items.Clear()
    foreach ($d in $devices) { [void]$ui.Devices.Items.Add("$($d.Model) ($($d.Type)) [$($d.Serial)]") }
    [void]$ui.Devices.Items.Add($(if ($devices.Count) { T 'MenuDevicesAuto' } else { T 'StateNoPhone' }))
    $target = if ($script:ActiveSerial) { $script:ActiveSerial } else { $script:PreferredSerial }
    $ui.Devices.SelectedIndex = [array]::IndexOf([string[]]$ui.Serials, [string]$target)
}

function Select-PanelDevice($ui) {
    $i = $ui.Devices.SelectedIndex
    if ($i -lt 0 -or @($script:ConnectedDevices).Count -eq 0) { return }
    Select-PhoneByUser ([string]$ui.Serials[$i]) ([string]$ui.Devices.Items[$i])
    $ui.DeviceKey = '-'
}

function Get-LimitText {
    if ($script:ChargeLimit -eq 0) { return (T 'PanelLimitOff') }
    $how = if ($script:ActiveSerial -and $script:Recovery.ContainsKey($script:ActiveSerial)) { 'LimitHowActive' }
        elseif ($script:AutoChargeCutoff -and $script:DeviceCaps -and $script:DeviceCaps.HasRoot) { 'LimitHowRoot' }
        elseif ($script:PlugType -ne 'None') { 'LimitHowPlug' } else { 'LimitHowNotice' }
    return (T 'PanelLimit' @($script:ChargeLimit, (T $how)))
}

function Update-PhoneBox($box) {
    $caps = $script:DeviceCaps
    $details = if ($caps) { "Android $($caps.Release) $([char]0x00B7) $($script:ActiveSerial)" } else { "$(T 'CapsReading') $([char]0x00B7) $($script:ActiveSerial)" }
    Set-TextIfChanged $box.Details $details
    $info = $script:LastBatInfo
    Set-TextIfChanged $box.Battery $(if ($info) { "$(T 'BatPrefix') $($info.Level)%" } else { T 'BatNoData' })
    $level = if ($info) { [Math]::Max(0, [Math]::Min(100, [int]$info.Level)) } else { 0 }
    if ($box.Bar.Value -ne $level) { $box.Bar.Value = $level }
    $power = @()
    if ($info -and (Get-PowerLabel)) { $power += Get-PowerLabel }
    if ($info -and $null -ne $info.TempC) { $power += "{0:F0}°C" -f $info.TempC }
    Set-TextIfChanged $box.Power ($power -join " $([char]0x00B7) ")
    Set-TextIfChanged $box.Limit (Get-LimitText)
    Set-TextIfChanged $box.Record $(if ($script:ScreenRecProcess) { T 'PanelRecordStop' } else { T 'PanelRecord' })
}

function Update-StepsBox($box) {
    # Step 1: cable or Wi-Fi seen by Windows; step 2: debugging on; step 3: this computer accepted on the phone.
    $state = $script:LastState
    $done = switch ($state) { 'usb_no_adb' { 1 } { $_ -in 'unauthorized', 'authorizing' } { 2 } default { 0 } }
    for ($i = 0; $i -lt 3; $i++) {
        $mark = if ($i -lt $done) { [string][char]0x2713 } else { "$($i + 1)." }
        Set-TextIfChanged $box.Steps[$i] "$mark $(T "Step$($i + 1)")"
        $box.Steps[$i].ForeColor = (Get-AppTheme).Color[$(if ($i -lt $done) { 'Success' } else { 'Text' })]
    }
    $problem = switch ($state) {
        'no_adb'   { T 'AdbMissingBody' @($(if ($script:AdbPath) { Split-Path $script:AdbPath -Parent } else { Join-Path $PSScriptRoot 'tools\adb' })) }
        'adb_hung' { T $(if ($script:AdbProblem -eq 'gave_up') { 'AdbGaveUpBody' } else { 'AdbHungBody' }) }
        { $_ -in 'offline', 'no_permission', 'recovery', 'sideload', 'missing', 'usb_no_adb' } { (Get-StateView $state $null).Body }
        default    { '' }
    }
    Set-TextIfChanged $box.Problem $problem
    $box.Adb.Visible = ($state -eq 'no_adb')
}

function Update-JobsBox($box) {
    $jobs = @(Get-RunningJobs)
    $job = $jobs | Select-Object -First 1
    $box.JobId = if ($job) { $job.Id } else { '' }
    $more = if ($jobs.Count -gt 1) { " (+$($jobs.Count - 1))" } else { '' }
    Set-TextIfChanged $box.Running $(if ($job) { (T 'PanelRunning' @($job.Text)) + $more } else { '' })
    $box.Running.Visible = [bool]$job
    $box.Stop.Visible = [bool]($job -and $job.CanCancel)
    $last = $script:RecentJobs.ToArray() | Select-Object -Last 1
    Set-TextIfChanged $box.Result $(if ($last) { "{0:HH:mm} {1} {2}" -f $last.When, (Get-ResultMark $last.State), $last.Text } else { T 'HistoryEmpty' })
    $box.File = if ($last) { [string]$last.File } else { '' }
    $box.Show.Visible = [bool]$box.File
}

function Update-Panel($ui) {
    if ($ui.Form.IsDisposed) { return }
    $word = Get-StateWord
    Set-TextIfChanged $ui.State $word.Text
    $ui.State.ForeColor = (Get-AppTheme).Color[$word.Kind]
    Update-PanelDevices $ui
    $ready = ($script:LastState -eq 'device' -and [bool]$script:ActiveSerial)
    if ($ui.Phone.Grid.Visible -ne $ready -or $ui.Steps.Grid.Visible -eq $ready) {
        $ui.Phone.Grid.Visible = $ready
        $ui.Steps.Grid.Visible = -not $ready
        $ui.Drop.Visible = $ready
    }
    # Diagnostics and "More" stay available without a phone.
    for ($i = 0; $i -lt 3; $i++) { $ui.MenuButtons[$i].Enabled = $ready }
    $ui.MenuButtons[2].Enabled = $ready -or (Get-CommandState 'resume').Enabled
    if ($ready) { Update-PhoneBox $ui.Phone } else { Update-StepsBox $ui.Steps }
    Update-JobsBox $ui.Jobs
}

function Initialize-Panel {
    # Made once in advance, so a click on the tray icon shows it without waiting.
    if ($script:PanelForm -and -not $script:PanelForm.IsDisposed) { return }
    $form = New-PanelForm
    $tick = New-Object System.Windows.Forms.Timer
    $tick.Interval = 1000
    $tick.Tag = $form.Tag
    $tick.Add_Tick({ param($s, $e) Update-Panel $s.Tag })
    $form.Tag.Timer = $tick
    $form.Add_VisibleChanged({ param($s, $e) if ($s.Visible) { Update-Panel $s.Tag; $s.Tag.Timer.Start() } else { $s.Tag.Timer.Stop() } })
    $form.Add_FormClosing({ param($s, $e) if ($e.CloseReason -eq 'UserClosing') { $e.Cancel = $true; $s.Hide() } })
    $form.Add_KeyDown({ param($s, $e) if ($e.KeyCode -eq 'Escape') { $s.Hide() } })
    $form.Add_Disposed({ param($s, $e) $s.Tag.Timer.Dispose(); $s.Tag.LimitMenu.Dispose(); foreach ($b in $s.Tag.MenuButtons) { $b.Tag.Dispose() } })
    $form.ResumeLayout($true)
    $null = $form.Handle
    Update-Panel $form.Tag
    $script:PanelForm = $form
}

function Set-PanelPosition($form) {
    # Next to the tray: the bottom right corner of the screen with the mouse, clear of the taskbar.
    $area = [System.Windows.Forms.Screen]::FromPoint([System.Windows.Forms.Cursor]::Position).WorkingArea
    $form.Location = New-Object System.Drawing.Point(($area.Right - $form.Width - 12), ([Math]::Max($area.Top, $area.Bottom - $form.Height - 12)))
}

function Show-Panel {
    if ($script:DialogDepth -gt 0) { Show-OpenWindow; return }
    Initialize-Panel
    $form = $script:PanelForm
    if (-not $form.Visible) { Set-PanelPosition $form; $form.Show() }
    if ($form.WindowState -eq 'Minimized') { $form.WindowState = 'Normal' }
    $form.Activate()
    [void][AdbMonitor.Native]::SetForegroundWindow($form.Handle)
}

# --- Settings: everything that used to be spread over the menu, in five short pages ---
function Add-SettingRow($grid, [string]$caption, $control) {
    $label = New-AppLabel $caption
    $label.Anchor = 'Left'
    Add-GridRow $grid @($label, $control)
}

function New-SettingsPage {
    return (New-AppGrid @('190', '100%') 'Top')
}

function New-GeneralPage($ui) {
    $page = New-SettingsPage
    $ui.Language = New-AppComboBox (T 'MenuLanguage') @('Polski', 'English') $(if ($script:Lang -eq 'PL') { 0 } else { 1 })
    $ui.Autostart = New-AppCheckBox (T 'MenuAutostart') (Test-WindowsAutostart)
    $ui.Toasts = New-AppCheckBox (T 'MenuToasts') $script:UseToasts
    $ui.Advanced = New-AppCheckBox (T 'SetAdvanced') $script:ShowAdvanced
    $ui.RememberUsb = New-AppCheckBox (T 'RememberUsb') $script:RememberUsb
    # The chosen folder is shown even when its drive is not connected now, so that "Save" does not lose it.
    $ui.Results = New-AppTextBox (T 'SetResults') $(if ($script:ResultsDir) { $script:ResultsDir } else { Get-ResultsDirectory })
    $ui.Results.ReadOnly = $true
    $pick = New-AppButton (T 'SetBrowse') 'Secondary' {
        param($s, $e)
        $dlg = New-Object System.Windows.Forms.FolderBrowserDialog
        try {
            $dlg.Description = T 'SetResults'
            $dlg.SelectedPath = $s.FindForm().Tag.Results.Text
            if ($dlg.ShowDialog($s.FindForm()) -eq 'OK') { $s.FindForm().Tag.Results.Text = $dlg.SelectedPath }
        } finally { $dlg.Dispose() }
    }
    $pick.MinimumSize = New-Object System.Drawing.Size(40, 32)
    $pick.AccessibleName = T 'SetResults'
    $folder = New-AppGrid @('100%', 'auto') 'Top'
    $ui.Results.Anchor = 'Left, Right'
    Add-GridRow $folder @($ui.Results, $pick)
    Add-SettingRow $page (T 'MenuLanguage') $ui.Language
    foreach ($c in $ui.Autostart, $ui.Toasts, $ui.Advanced, $ui.RememberUsb) { Add-GridRow $page @($c) -Span 2 }
    Add-SettingRow $page (T 'SetResults') $folder
    return $page
}

function New-BatteryPage($ui) {
    $page = New-SettingsPage
    $ui.LimitValues = @(0, 75, 80, 85, 90, 95)
    $names = foreach ($v in $ui.LimitValues) { if ($v -eq 0) { T 'LimitOff' } elseif ($v -eq 80) { T 'Limit80Rec' } else { "$v%" } }
    $ui.Limit = New-AppComboBox (T 'SetLimit') $names ([array]::IndexOf($ui.LimitValues, [int]$script:ChargeLimit))
    $ui.Popup = New-AppCheckBox (T 'MenuBatPopup') $script:ChargeLimitPopup
    $ui.Cutoff = New-AppCheckBox (T 'MenuBatCutoff') $script:AutoChargeCutoff
    $ui.Hook = New-AppTextBox (T 'SetHook') $script:ChargeCutoffHook
    $plug = New-AppButton (T 'MenuPlug') 'Secondary' { Show-SmartPlugDialog }
    $note = New-AppLabel (T 'SetLimitNote') 'Muted'
    $note.MaximumSize = New-Object System.Drawing.Size(430, 0)
    Add-SettingRow $page (T 'SetLimit') $ui.Limit
    Add-GridRow $page @($note) -Span 2
    Add-GridRow $page @($ui.Popup) -Span 2
    Add-GridRow $page @((New-ButtonRow @($plug) -Left)) -Span 2
    Add-GridRow $page @($ui.Cutoff) -Span 2
    Add-SettingRow $page (T 'SetHook') $ui.Hook
    return $page
}

$script:ToolRows = @(@('Adb', 'adb', $true), @('Scrcpy', 'scrcpy', $false), @('Ffmpeg', 'ffmpeg', $false), @('Aapt2', 'aapt2', $false), @('Bundletool', 'bundletool', $false), @('Gnirehtet', 'gnirehtet', $false))

function Update-ToolRows($ui) {
    # State and version next to each tool. The searches look only at known folders and never ask anything.
    $saved = @{}
    $detected = @{}
    foreach ($row in $script:ToolRows) {
        $saved[$row[0]] = Get-Variable -Name "$($row[0])Path" -Scope Script -ValueOnly
    }
    try {
        $detected.Adb = if ([IO.File]::Exists($script:AdbPath)) { $script:AdbPath } else { Find-AdbPath }
        [void](Find-Scrcpy $false)
        [void](Find-Ffmpeg $false)
        [void](Find-Aapt2)
        [void](Find-Bundletool)
        [void](Find-Gnirehtet)
        foreach ($name in $saved.Keys) {
            if ($name -ne 'Adb') { $detected[$name] = Get-Variable -Name "${name}Path" -Scope Script -ValueOnly }
        }
    } finally {
        foreach ($name in $saved.Keys) { Set-Variable -Name "${name}Path" -Scope Script -Value $saved[$name] }
    }
    foreach ($row in $script:ToolRows) {
        $path = [string]$detected[$row[0]]
        if ($ui.ToolDraft.ContainsKey($row[0])) { $path = $ui.ToolDraft[$row[0]] }
        $version = Get-ToolVersion $path
        $label = $ui.Tools[$row[0]]
        if ($version -eq 'missing') {
            $label.Text = if ($row[2]) { "$([char]0x00D7) $(T 'ToolMissing')" } else { T 'ToolMissing' }
            $label.ForeColor = (Get-AppTheme).Color[$(if ($row[2]) { 'Danger' } else { 'Muted' })]
        } else {
            $label.Text = "$([char]0x2713) $(if ($version -eq 'detected') { T 'ToolFound' } else { $version })"
            $label.ForeColor = (Get-AppTheme).Color.Success
        }
        $ui.Tip.SetToolTip($label, $path)
    }
}

function New-ToolsPage($ui) {
    $page = New-AppGrid @('120', '100%', 'auto') 'Top'
    $ui.Tools = @{}
    $ui.ToolDraft = @{}
    $ui.Tip = New-Object System.Windows.Forms.ToolTip
    foreach ($row in $script:ToolRows) {
        $name = New-AppLabel $row[1]
        $state = New-AppLabel ''
        $name.Anchor = 'Left'
        $state.Anchor = 'Left'
        $ui.Tools[$row[0]] = $state
        $pick = New-AppButton (T 'ToolPick')
        $pick.AccessibleName = "$((T 'ToolPick').Replace('&', '')) $($row[1])"
        $pick.Tag = $row[0]
        $pick.Add_Click({ param($s, $e) $tag = $s.FindForm().Tag; Select-ToolDraft $tag ([string]$s.Tag) })
        Add-GridRow $page @($name, $state, $pick)
    }
    $open = New-AppButton (T 'MenuOpenTools') 'Secondary' { Open-ToolsFolder }
    Add-GridRow $page @((New-ButtonRow @($open) -Left)) -Span 3
    return $page
}

function New-UpdatesPage($ui) {
    $page = New-SettingsPage
    $ui.Weekly = New-AppCheckBox (T 'SetWeekly') ($script:UpdateCheckMode -eq 'weekly')
    $last = if ($script:LastUpdateCheck -gt [DateTime]::MinValue) { $script:LastUpdateCheck.ToString('g') } else { T 'SetNever' }
    $note = New-AppLabel (T 'SetWeeklyNote') 'Muted'
    $note.MaximumSize = New-Object System.Drawing.Size(430, 0)
    $check = New-AppButton (T 'SetCheckNow') 'Secondary' { Check-GitHubUpdates }
    Add-SettingRow $page (T 'SetVersion') (New-AppLabel $script:AppVersion 'Bold')
    Add-SettingRow $page (T 'SetLastCheck') (New-AppLabel $last)
    Add-GridRow $page @($ui.Weekly) -Span 2
    Add-GridRow $page @($note) -Span 2
    Add-GridRow $page @((New-ButtonRow @($check) -Left)) -Span 2
    return $page
}

function New-AdvancedPage($ui) {
    $page = New-SettingsPage
    $ui.Classic = New-AppCheckBox (T 'SetClassic') $script:ClassicMenu
    $ui.Crash = New-AppCheckBox (T 'MenuCrashWatch') $script:CrashWatchEnabled
    $ui.Bridge = New-AppCheckBox (T 'MenuBridgeAuto') $script:AutoReconnectBridge
    foreach ($c in $ui.Classic, $ui.Crash, $ui.Bridge) { Add-GridRow $page @($c) -Span 2 }
    $repo = New-AppButton (T 'MenuSetGitHubRepo') 'Secondary' { [void](Edit-GitHubRepo) }
    $shizuku = New-AppButton (T 'MenuEditShizuku') 'Secondary' { [void](Edit-BridgeCommand 'Shizuku') }
    $porter = New-AppButton (T 'MenuEditPorter') 'Secondary' { [void](Edit-BridgeCommand 'Porter') }
    $diag = New-AppButton (T 'MenuDiag') 'Secondary' { Save-Diagnostics }
    foreach ($b in $shizuku, $porter, $repo, $diag) { Add-GridRow $page @((New-ButtonRow @($b) -Left)) -Span 2 }
    return $page
}

function New-SettingsList {
    $list = New-Object System.Windows.Forms.ListBox
    $list.Dock = 'Fill'
    $list.BorderStyle = 'FixedSingle'
    $list.IntegralHeight = $false
    $list.AccessibleName = T 'MenuSettings'
    # Drawn here only to get rows high enough to click.
    $list.DrawMode = 'OwnerDrawFixed'
    $list.ItemHeight = [int](32 * (Get-UiScale))
    $list.Add_DrawItem({
        param($s, $e)
        if ($e.Index -lt 0) { return }
        $e.DrawBackground()
        $box = New-Object System.Drawing.Rectangle(($e.Bounds.X + 8), $e.Bounds.Y, ($e.Bounds.Width - 8), $e.Bounds.Height)
        [System.Windows.Forms.TextRenderer]::DrawText($e.Graphics, [string]$s.Items[$e.Index], $e.Font, $box, $e.ForeColor, ([System.Windows.Forms.TextFormatFlags]'Left, VerticalCenter, EndEllipsis, NoPrefix'))
        $e.DrawFocusRectangle()
    })
    foreach ($k in 'SetPageGeneral', 'SetPageBattery', 'SetPageTools', 'SetPageUpdates', 'SetPageAdvanced') { [void]$list.Items.Add((T $k)) }
    return $list
}

function New-SettingsForm {
    $form = New-AppForm (T 'MenuSettings') 680 420
    $ui = @{ Form = $form; Pages = @() }
    $list = New-SettingsList
    $pages = @((New-GeneralPage $ui), (New-BatteryPage $ui), (New-ToolsPage $ui), (New-UpdatesPage $ui), (New-AdvancedPage $ui))
    $stack = New-Object System.Windows.Forms.Panel
    $stack.Dock = 'Fill'
    $stack.Margin = New-Object System.Windows.Forms.Padding(16, 0, 0, 0)
    foreach ($p in $pages) {
        # The page keeps the height of its content; the panel around it scrolls when the window is small.
        $holder = New-Object System.Windows.Forms.Panel
        $holder.Dock = 'Fill'
        $holder.AutoScroll = $true
        $holder.Visible = $false
        $holder.Controls.Add($p)
        $stack.Controls.Add($holder)
        $ui.Pages += $holder
    }
    $grid = New-AppGrid @('150', '100%')
    Add-GridRow $grid @($list, $stack) '100%'
    $save = New-AppButton (T 'BtnSave') 'Primary'
    $save.DialogResult = 'OK'
    $cancel = New-AppButton (T 'BtnCancel')
    $cancel.DialogResult = 'Cancel'
    $form.Controls.Add($grid)
    $form.Controls.Add((New-ButtonRow @($save, $cancel)))
    $form.AcceptButton = $save
    $form.CancelButton = $cancel
    $ui.List = $list
    $form.Tag = $ui
    $list.Add_SelectedIndexChanged({ param($s, $e) Show-SettingsPage $s.FindForm().Tag $s.SelectedIndex })
    $list.SelectedIndex = 0
    Show-SettingsPage $ui 0
    return $form
}

function Show-SettingsPage($ui, [int]$index) {
    for ($i = 0; $i -lt $ui.Pages.Count; $i++) { $ui.Pages[$i].Visible = ($i -eq $index) }
    if ($index -eq 2 -and -not $ui.ToolsRead) { $ui.ToolsRead = $true; Update-ToolRows $ui }
}

function Select-ToolDraft($ui, [string]$name) {
    $choice = $script:ToolChoices[$name]
    if ($name -eq 'Adb') { $choice = @{Title='SelectAdbTitle'; Filter='SelectAdbFilter'} }
    $chosen = Select-ExeManual (T $choice.Title) (T $choice.Filter) ''
    if (-not $chosen) { return }
    $ui.ToolDraft[$name] = $chosen
    Update-ToolRows $ui
}

function Save-ToolDraft($ui) {
    foreach ($name in $ui.ToolDraft.Keys) {
        $path = $ui.ToolDraft[$name]
        if (-not [IO.File]::Exists($path)) { Show-SaveWarning; continue }
        Save-ToolPath $path (Get-Variable -Name "${name}ConfigFile" -Scope Script -ValueOnly)
        if (-not $script:PathSaved) { continue }
        if ($name -eq 'Adb') {
            Stop-AdbReads
            Stop-DeviceTracker
            Stop-CrashWatcher
            Clear-ActiveDevice
            Set-AdbPath $path
            $script:LastState = 'retry'
            Request-StatusRefresh $true
        } else { Set-Variable -Name "${name}Path" -Scope Script -Value $path }
    }
}

function Save-SettingsForm($ui) {
    Save-ToolDraft $ui
    $script:RememberUsb = $ui.RememberUsb.Checked
    $script:SavedUsbSerial = Get-PersistentSelection
    $script:ShowAdvanced = $ui.Advanced.Checked
    $script:ClassicMenu = $ui.Classic.Checked
    $script:AutoReconnectBridge = $ui.Bridge.Checked
    $script:ChargeLimitPopup = $ui.Popup.Checked
    $script:ChargeCutoffHook = $ui.Hook.Text.Trim()
    if ($script:UseToasts -ne $ui.Toasts.Checked) { Set-UseToasts $ui.Toasts.Checked }
    if ($script:AutoChargeCutoff -ne $ui.Cutoff.Checked) { $script:AutoChargeCutoff = $ui.Cutoff.Checked; $script:ChargeLimitNotified = $false }
    # The Desktop is the default and is not written down, so the settings also fit another computer.
    $script:ResultsDir = if ($ui.Results.Text -eq [Environment]::GetFolderPath('Desktop')) { '' } else { $ui.Results.Text }
    if ($ui.Weekly.Checked) { $script:UpdateCheckMode = 'weekly' } elseif ($script:UpdateCheckMode -eq 'weekly') { $script:UpdateCheckMode = 'off' }
    $limit = [int]$ui.LimitValues[$ui.Limit.SelectedIndex]
    if ($limit -ne $script:ChargeLimit) { [void](Set-ChargeLimit $limit $false) }
    if ($ui.Crash.Checked -ne $script:CrashWatchEnabled) { Set-CrashWatch $ui.Crash.Checked }
    if ($ui.Autostart.Checked -ne (Test-WindowsAutostart)) { [void](Set-WindowsAutostart $ui.Autostart.Checked) }
    Save-MonitorConfig
    $lang = if ($ui.Language.SelectedIndex -eq 0) { 'PL' } else { 'EN' }
    if ($lang -ne $script:Lang) { Set-AppLanguage $lang }
}

function Show-SettingsDialog([int]$page = 0) {
    $form = New-SettingsForm
    $form.Tag.List.SelectedIndex = $page
    try { if ((Show-AppDialog $form) -eq 'OK') { Save-SettingsForm $form.Tag } }
    finally { $form.Tag.Tip.Dispose(); $form.Dispose() }
}

# --- Windows toast notifications (WinRT, PowerShell 5.1) with balloon fallback ---
function Register-ToastAppId {
    if ($null -ne $script:ToastReady) { return $script:ToastReady }
    try {
        $null = [Windows.UI.Notifications.ToastNotificationManager, Windows.UI.Notifications, ContentType = WindowsRuntime]
        $null = [Windows.Data.Xml.Dom.XmlDocument, Windows.Data.Xml.Dom.XmlDocument, ContentType = WindowsRuntime]
        if ($script:IsPortable) {
            # Portable: leave no registry traces on someone else's PC -> use PowerShell's own app id
            $script:ToastAppIdInUse = '{1AC14E77-02E7-4E5D-B744-2EB1AE5198B7}\WindowsPowerShell\v1.0\powershell.exe'
        } else {
            $key = "HKCU:\Software\Classes\AppUserModelId\$($script:ToastAppId)"
            if (-not (Test-Path -LiteralPath $key)) { New-Item -Path $key -Force | Out-Null }
            Set-ItemProperty -LiteralPath $key -Name "DisplayName" -Value "ADB Monitor"
            $ico = Join-Path $PSScriptRoot "icons\usb-connected-256.ico"
            if (Test-Path -LiteralPath $ico) { Set-ItemProperty -LiteralPath $key -Name "IconUri" -Value $ico }
            $script:ToastAppIdInUse = $script:ToastAppId
        }
        $script:ToastReady = $true
    } catch {
        Write-AppLog "Toast notifications unavailable" $_
        $script:ToastReady = $false
    }
    return $script:ToastReady
}

function Show-Toast([string]$title, [string]$msg, [string]$kind) {
    if (-not (Register-ToastAppId)) { return $false }
    try {
        $t = [System.Security.SecurityElement]::Escape($title)
        $m = [System.Security.SecurityElement]::Escape($msg)
        $audio = if ($kind -eq "Info" -or $kind -eq "None") { "<audio silent=`"true`"/>" } else { "" }
        $xmlText = "<toast><visual><binding template=`"ToastGeneric`"><text>$t</text><text>$m</text></binding></visual>$audio</toast>"
        $doc = New-Object Windows.Data.Xml.Dom.XmlDocument
        $doc.LoadXml($xmlText)
        $toast = New-Object Windows.UI.Notifications.ToastNotification($doc)
        $toast.Tag = "adbm" + [guid]::NewGuid().ToString("N").Substring(0, 10)
        $toast.Group = "ADBMonitor"
        $toast.ExpirationTime = [DateTimeOffset]::Now.AddHours(12)
        [Windows.UI.Notifications.ToastNotificationManager]::CreateToastNotifier($script:ToastAppIdInUse).Show($toast)
        return $true
    } catch {
        $script:ToastFailCount++
        Write-AppLog "Show-Toast failed ($($script:ToastFailCount))" $_
        return $false
    }
}

function Show-Balloon([string]$title, [string]$msg, [System.Windows.Forms.ToolTipIcon]$iconType) {
    if ($script:UseToasts -and $script:ToastFailCount -lt 3) {
        if (Show-Toast $title $msg ([string]$iconType)) { return }
    }
    $notify.BalloonTipTitle = $title
    $notify.BalloonTipText = $msg
    $notify.BalloonTipIcon = $iconType
    $notify.ShowBalloonTip(3500)
}

# --- Phone storage in Windows Explorer (MTP) ---
$script:MtpPhoneNames   = 'Galaxy|Note|Samsung|LG|LGE|LM-|Pixel|Xiaomi|Redmi|POCO|Moto|Huawei|Honor|OnePlus|OPPO|Realme|Xperia|Sony|Nokia|ASUS|HTC|Lenovo|vivo|Nothing|Android|Phone|Telefon'
$script:MtpCardNames    = 'Karta|SD|Card|Zewn[eę]trz|External'
$script:MtpStorageNames = 'Phone|Telefon|Pami[eę][cć]|Internal|Wewn[eę]trz|Shared|Storage'

function Test-MtpDevice([string]$name, [string]$path) {
    # Drives, card readers and optical drives are not phones.
    if ($path -match '^[A-Za-z]:\\?$|usbstor|disk&ven_|cdrom') { return $false }
    return ($path -like '*\\?\*' -or $name -match $script:MtpPhoneNames)
}

function Test-MtpStorage([string]$name, [string]$targetType) {
    $isCard = ($name -match $script:MtpCardNames)
    if ($targetType -eq 'Card') { return $isCard }
    return (-not $isCard -and $name -match $script:MtpStorageNames)
}

function Get-MtpChild($folder, [string]$pattern) {
    if (-not $folder) { return $null }
    foreach ($it in $folder.Items()) {
        if ($it.Name -match $pattern) { return $it }
    }
    return $null
}

function Select-MtpDevice([object[]]$devices) {
    # More than one phone: the user picks, because Windows names do not tell which one is the active phone.
    if ($devices.Count -le 1) { return ($devices | Select-Object -First 1) }
    $choices = @()
    for ($i = 0; $i -lt $devices.Count; $i++) { $choices += @{ Id = [string]$i; Text = [string]$devices[$i].Name } }
    $picked = Show-ChoiceDialog 'ADB Monitor' (T 'MtpChoice') ($choices + @{ Id = ''; Text = (T 'BtnCancel') }) ''
    if ($picked -eq '') { return $null }
    return $devices[[int]$picked]
}

function Open-MtpFolder($storage, [bool]$openCamera) {
    if (-not $openCamera) { $storage.InvokeVerb(); return }
    $dcim = Get-MtpChild $storage.GetFolder '^DCIM$'
    if (-not $dcim) {
        Show-Balloon "ADB Monitor" (T "MtpNoDcim" @($storage.Name)) ([System.Windows.Forms.ToolTipIcon]::Info)
        $storage.InvokeVerb()
        return
    }
    $camera = Get-MtpChild $dcim.GetFolder '^Camera$'
    if ($camera) { $camera.InvokeVerb() } else { $dcim.InvokeVerb() }
}

function Open-PhoneStorage([string]$targetType, [bool]$openCamera = $false) {
    try {
        $shell = New-Object -ComObject Shell.Application
        $devices = @($shell.NameSpace(17).Items() | Where-Object { $_.IsFolder -and (Test-MtpDevice ([string]$_.Name) ([string]$_.Path)) })
        if ($devices.Count -eq 0) {
            Show-Balloon "ADB Monitor" (T "MtpNotFound") ([System.Windows.Forms.ToolTipIcon]::Warning)
            return
        }
        $device = Select-MtpDevice $devices
        if (-not $device) { return }
        foreach ($sub in $device.GetFolder.Items()) {
            if (Test-MtpStorage ([string]$sub.Name) $targetType) { Open-MtpFolder $sub $openCamera; return }
        }
        $what = if ($targetType -eq 'Card') { T 'StorageCard' } else { T 'StoragePhone' }
        Show-Balloon "ADB Monitor" (T "MtpNoStorage" @($device.Name, $what)) ([System.Windows.Forms.ToolTipIcon]::Warning)
    } catch {
        Write-AppLog 'Open phone storage' $_
        Show-Balloon "ADB Monitor" (T "MtpError" @($_.Exception.Message)) ([System.Windows.Forms.ToolTipIcon]::Error)
    }
}

# --- Clipboard -> phone ---
function Get-ClipboardText {
    try { return ([string][System.Windows.Forms.Clipboard]::GetText()).Trim() }
    catch { Write-AppLog 'Clipboard' $_; return '' }
}

function Open-ClipboardUrlOnPhone {
    $serial = Get-RequiredSerial (T "UrlTitle")
    if (-not $serial) { return }
    $clip = Get-ClipboardText
    if ($clip -match '^www\.') { $clip = "https://$clip" }
    if ($clip -notmatch '^(?i)https?://\S+$') {
        Show-Balloon (T "UrlTitle") (T "UrlInvalid") ([System.Windows.Forms.ToolTipIcon]::Warning)
        return
    }
    $safeUrl = ConvertTo-WinCrtDoubleQuoted ($clip.Replace("'", "'\''")) $false
    $res = Invoke-Adb "-s `"$serial`" shell `"am start -a android.intent.action.VIEW -d '$safeUrl'`"" 5000 $true
    if ($res -match '^(ERROR|TIMEOUT)|Error:|Exception') {
        Show-Balloon (T "UrlTitle") (T "UrlErr" @((Format-ShortText $res))) ([System.Windows.Forms.ToolTipIcon]::Error)
    } else {
        Show-Balloon (T "UrlTitle") (T "UrlSent" @(([uri]$clip).Host)) ([System.Windows.Forms.ToolTipIcon]::Info)
    }
}

function Send-ClipboardTextToPhone {
    $serial = Get-RequiredSerial (T "TextTitle")
    if (-not $serial) { return }
    $clean = ((Get-ClipboardText) -replace "`r?`n", " ").Trim()
    $problem = if (-not $clean) { T "TextEmpty" } elseif ($clean.Length -gt 500) { T "TextTooLong" @($clean.Length) } else { '' }
    $asciiText = if ($problem) { '' } else { ConvertTo-AsciiTranslit $clean }
    if (-not $problem -and -not $asciiText) { $problem = T "TextNoAsciiLeft" }
    if ($problem) { Show-Balloon (T "TextTitle") $problem ([System.Windows.Forms.ToolTipIcon]::Warning); return }

    # Escape characters for Android `input text` inside single-quoted shell arg + Windows CRT argument quoting
    $escaped = ConvertTo-WinCrtDoubleQuoted ($asciiText.Replace("'", "'\''").Replace(" ", "%s")) $false
    $ok = Test-AdbSuccess (Invoke-AdbUtf8 "-s `"$serial`" shell `"input text '$escaped'`"" 8000)
    $done = if ($asciiText -cne $clean) { T "TextSentAscii" @($asciiText.Length) } else { T "TextSent" @($asciiText.Length) }
    Show-CommandResult $ok (T "TextTitle") $done
}

# --- Copying files to the phone (background job, see 24-Jobs) ---
function Select-OpenFiles([string]$title, [string]$filter, [string]$folder = '') {
    $dlg = New-Object System.Windows.Forms.OpenFileDialog
    $dlg.Title = $title
    $dlg.Filter = $filter
    $dlg.Multiselect = $true
    if ($folder) { $dlg.InitialDirectory = $folder }
    try {
        if ((Invoke-InDialog { $dlg.ShowDialog() }) -ne [System.Windows.Forms.DialogResult]::OK) { return @() }
        return @($dlg.FileNames)
    } finally { $dlg.Dispose() }
}

function Push-FilesToPhone([string[]]$preselected = @()) {
    $serial = Get-RequiredSerial (T "PushTitle")
    if (-not $serial) { return }
    $files = @($preselected | Where-Object { $_ })
    if ($files.Count -eq 0) { $files = @(Select-OpenFiles (T "PushDialogTitle") (T "PushDialogFilter")) }
    if ($files.Count -eq 0) { return }
    if ($serial -cne $script:ActiveSerial) { Show-Balloon (T "PushTitle") (T "PhoneChanged") ([System.Windows.Forms.ToolTipIcon]::Warning); return }
    $argList = @()
    $leafs = @()
    $parts = @()
    $directories = @()
    foreach ($f in $files) {
        $name = Split-Path ($f.TrimEnd('\')) -Leaf
        $leaf = $name
        # Two files with the same name from different folders: the second one gets a number.
        for ($n = 2; $leafs -contains $leaf; $n++) { $leaf = "$([IO.Path]::GetFileNameWithoutExtension($name)) ($n)$([IO.Path]::GetExtension($name))" }
        $leafs += $leaf
        # Never push into a user's existing path. Publish only after a successful transfer.
        $part = '/sdcard/Download/.adb-monitor-' + [guid]::NewGuid().ToString('N') + '.part'
        $parts += $part
        $isDir = [IO.Directory]::Exists($f)
        $directories += $isDir
        $target = "/sdcard/Download/" + $leaf.Replace("'", "'\''")
        $argList += "-s `"$serial`" push `"$($f.TrimEnd('\'))`" `"$part`""
        if ($isDir) {
            # Never merge a directory with an existing tree. Preserve incomplete folders.
            $check = "[ -d '$part' ] && [ ! -e '$target' ]"
        } else {
            $bytes = [IO.FileInfo]::new($f).Length
            $check = "[ -f '$part' ] && [ `$(stat -c %s '$part') = $bytes ] && [ ! -d '$target' ]"
        }
        $argList += "-s `"$serial`" shell `"$check && mv -f '$part' '$target' && echo ADB_MONITOR_PUBLISHED`""
    }
    try {
        Start-AdbChain "push" $argList @{ Serial = $serial; Leafs = $leafs; Sources = $files; Parts = $parts; Directories = $directories } '' $true | Out-Null
        Show-Balloon (T "PushTitle") (T "PushSending" @($files.Count)) ([System.Windows.Forms.ToolTipIcon]::Info)
    } catch {
        Write-AppLog 'Copy to phone' $_
        Show-Balloon (T "PushErrTitle") (T "PushErrBody" @($_.Exception.Message)) ([System.Windows.Forms.ToolTipIcon]::Error)
    }
}

# --- Screen recording made by the phone itself (up to 3 minutes, no extra tools) ---
function Toggle-ScreenRecord {
    if ($script:ScreenRecProcess) { Stop-ScreenRecord $false; return }
    if (Test-AsyncPending 'rec:*') { Show-BusyMessage; return }
    $serial = Get-RequiredSerial (T "RecTitle")
    if (-not $serial) { return }
    try {
        $stamp = (Get-Date).ToString("yyyy-MM-dd_HH-mm-ss") + '_' + [guid]::NewGuid().ToString('N')
        $remote = "/sdcard/Download/_adb_rec_${stamp}.mp4"
        $local  = Join-Path (Get-ResultsDirectory) "ScreenRecord_$(Get-SafeFileName $script:ActiveModel)_${stamp}.mp4"
        $p = Start-Process -FilePath $script:AdbPath -ArgumentList "-s `"$serial`" shell screenrecord --time-limit 180 `"$remote`"" -WindowStyle Hidden -PassThru
        $script:ScreenRecProcess    = $p
        $script:ScreenRecRemotePath = $remote
        $script:ScreenRecLocalPath  = $local
        $script:ScreenRecSerial     = $serial
        $script:ScreenRecStarted    = Get-Date
        Show-Balloon (T "RecStartedTitle") (T "RecStartedBody") ([System.Windows.Forms.ToolTipIcon]::Info)
    } catch {
        Write-AppLog 'Screen recording' $_
        Show-Balloon (T "RecErrTitle") $_.Exception.Message ([System.Windows.Forms.ToolTipIcon]::Error)
    }
}

function Get-RecordingToStop {
    # Hands over the running recording: from now on the program treats it as stopped.
    # Signal 2 lets Android write the end of the MP4 file; without it the recording cannot be played.
    $ctx = @{
        Proc = $script:ScreenRecProcess; Serial = $script:ScreenRecSerial
        Remote = $script:ScreenRecRemotePath; Local = $script:ScreenRecLocalPath
        # Only signal a recorder whose command line contains our unique output token.
        Command = "-s `"$($script:ScreenRecSerial)`" shell `"" + ('for p in $(pidof screenrecord); do grep -Fq ''{0}'' /proc/$p/cmdline && kill -2 $p && exit 0; done; exit 1' -f $script:ScreenRecRemotePath) + '"'
    }
    $script:ScreenRecProcess    = $null
    $script:ScreenRecRemotePath = $null
    $script:ScreenRecLocalPath  = $null
    $script:ScreenRecSerial     = $null
    return $ctx
}

function Close-ScreenRecord {
    # When the program closes: copying could take minutes, so the recording stays on the phone.
    if (-not $script:ScreenRecProcess) { return }
    $ctx = Get-RecordingToStop
    if (-not $ctx.Proc.HasExited) { [void](Invoke-AdbUtf8 $ctx.Command 3000) }
    Stop-ToolProcess $ctx.Proc
    Write-AppLog "Recording kept on phone: $($ctx.Remote)"
}

function Stop-ScreenRecord([bool]$autoStopped = $false) {
    if (-not $script:ScreenRecProcess) { return }
    $ctx = Get-RecordingToStop
    if (-not $autoStopped) { Show-Balloon (T "RecTitle") (T "RecStopping") ([System.Windows.Forms.ToolTipIcon]::Info) }
    $key = "rec:$($ctx.Remote)"
    if ($autoStopped -or ($ctx.Proc -and $ctx.Proc.HasExited)) {
        Start-DelayedCall "${key}:pull" 250 { param($reply, $ctx) Start-RecordingPull $ctx } $ctx
        return
    }
    if (-not (Start-AdbAsync $key $ctx.Command 4000 {
        param($reply, $ctx)
        $ctx.Deadline = (Get-Date).AddSeconds(6)
        Wait-RecordingExit $ctx
    } $ctx)) { Wait-RecordingExit $ctx }
}

function Wait-RecordingExit($ctx) {
    if ($ctx.Proc.HasExited) { Start-RecordingPull $ctx; return }
    if ($ctx.Deadline -and (Get-Date) -lt $ctx.Deadline) {
        Start-DelayedCall "rec:$($ctx.Remote):wait" 300 { param($reply, $ctx) Wait-RecordingExit $ctx } $ctx
        return
    }
    # Keep the original process under observation if Android refused the signal.
    if (-not $script:ScreenRecProcess) {
        $script:ScreenRecProcess = $ctx.Proc
        $script:ScreenRecRemotePath = $ctx.Remote
        $script:ScreenRecLocalPath = $ctx.Local
        $script:ScreenRecSerial = $ctx.Serial
    } else { $ctx.Proc.Dispose() }
    Complete-Job (T 'RecErrTitle') (T 'RecPullKept' @((T 'NotVerified'), $ctx.Remote)) 'warn' '' $ctx.Serial
}

function Start-RecordingPull($ctx) {
    Stop-ToolProcess $ctx.Proc
    try {
        Start-AdbChain "recpull" @("-s `"$($ctx.Serial)`" pull `"$($ctx.Remote)`" `"$($ctx.Local)`"") @{ Serial = $ctx.Serial; Remote = $ctx.Remote; Local = $ctx.Local } | Out-Null
    } catch {
        Write-AppLog 'Recording copy' $_
        Show-Balloon (T "RecErrTitle") (T "RecPullKept" @($_.Exception.Message, $ctx.Remote)) ([System.Windows.Forms.ToolTipIcon]::Error)
    }
}

# --- ADB over Wi-Fi: from a cable, and wireless pairing (Android 11+) ---
function Get-PhoneWifiAddress([string]$serial) {
    # The Wi-Fi interface first: with mobile data or a VPN on, the first address of "ip route" is often another one.
    $addr = Invoke-Adb "-s `"$serial`" shell ip -f inet addr show wlan0" 4000
    if ($addr -match 'inet\s+(\d+\.\d+\.\d+\.\d+)/') { return $matches[1] }
    if ($script:UiCancelled) { return $null }
    $route = Invoke-Adb "-s `"$serial`" shell ip route" 4000
    if ($route -match '(?m)dev\s+(wlan|swlan|wifi)\S*.*?src\s+(\d+\.\d+\.\d+\.\d+)') { return $matches[2] }
    return $null
}

function Connect-AdbWifi {
    $target = $script:UsbSerial
    if (-not $target -or $target -cne $script:ActiveSerial) {
        Show-Balloon "ADB Wi-Fi" (T "WifiNeedUsb") ([System.Windows.Forms.ToolTipIcon]::Warning)
        return
    }
    if ($script:TcpOwner -and $script:TcpOwner -cne $target) {
        if (-not (Confirm-SafeAction (T 'WifiRecovered' @($script:TcpOwner)) 'ADB Wi-Fi')) { return }
        $script:TcpOwner = ''
        $script:TcpEndpoint = ''
        Save-MonitorConfig
    }
    if (-not (Confirm-SafeAction (T 'WifiRisk' @($target)) 'ADB Wi-Fi') -or $target -cne $script:ActiveSerial) { return }
    Invoke-NamedOperation (T 'WaitWifi') {
        $ip = Get-PhoneWifiAddress $target
        if (-not $ip) { Show-Balloon "ADB Wi-Fi" (T "WifiNoIp") ([System.Windows.Forms.ToolTipIcon]::Warning); return }
        if (-not (Test-AdbSuccess (Invoke-AdbUtf8 "-s `"$target`" tcpip 5555" 4000))) {
            Show-Balloon 'ADB Wi-Fi' (T 'NotVerified') ([Windows.Forms.ToolTipIcon]::Warning)
            return
        }
        $script:TcpEndpoint = "$ip" + ':5555'
        $script:TcpOwner = $target
        Save-MonitorConfig
        if (-not (Wait-UiDelay 1500)) { Show-Balloon 'ADB Wi-Fi' (T 'WifiUnconfirmed') 'Warning'; return }
        $res = Invoke-Adb "connect $ip`:5555" 6000 $true
        if ($res -match '^(already )?connected to') {
            Show-Balloon (T "WifiConnTitle") (T "WifiConnBody" @($ip)) ([System.Windows.Forms.ToolTipIcon]::Info)
            Request-StatusRefresh $false
        } else {
            Show-Balloon (T "WifiErrTitle") ((T "WifiErrBody" @($ip, (Format-ShortText $res 120))) + " " + (T "WifiUnconfirmed")) ([System.Windows.Forms.ToolTipIcon]::Error)
        }
    }
}

function Disconnect-WifiCommand {
    # Also switches adbd back to USB mode, so port 5555 does not stay open on the phone's network
    $ok = Invoke-NamedOperation (T 'WaitWifi') { Disconnect-AdbWifiSecure }
    if ($ok) { Show-CommandResult $true 'ADB Wi-Fi' (T 'WifiDisconnBody') }
    else { Show-Balloon 'ADB Wi-Fi' (T 'WifiUnconfirmed') 'Warning' }
    Request-StatusRefresh $false
}

# --- Pairing window: problems and progress are shown inside it, the typed values stay ---
function New-PairForm([string]$prefillAddress) {
    $form = New-AppForm (T "PairDialogTitle") 520 330
    $caps = $script:DeviceCaps
    $intro = if ($caps -and $caps.Sdk -gt 0 -and -not $caps.CanPairWifi11) { T "PairWarnOldAndroid" @($caps.Release, $caps.Sdk) } else { T "PairDialogInfo" }
    $ui = @{
        Form   = $form
        Intro  = New-AppLabel $intro 'Muted'
        Addr   = New-AppTextBox (T "PairLblAddr") $prefillAddress
        Code   = New-AppTextBox (T "PairLblCode")
        Conn   = New-AppTextBox (T "PairLblConn")
        Status = New-AppLabel '' 'Danger'
        Pair   = New-AppButton (T "PairBtnPair") 'Primary'
        Paired = $false
    }
    $ui.Code.MaxLength = 6
    $ui.Intro.MaximumSize = New-Object System.Drawing.Size(488, 0)
    $ui.Status.MaximumSize = $ui.Intro.MaximumSize
    $grid = New-AppGrid @('100%')
    Add-GridRow $grid @($ui.Intro)
    Add-GridRow $grid @((New-AppLabel (T "PairLblAddr")))
    Add-GridRow $grid @($ui.Addr)
    Add-GridRow $grid @((New-AppLabel (T "PairLblCode")))
    Add-GridRow $grid @($ui.Code)
    Add-GridRow $grid @((New-AppLabel (T "PairLblConn")))
    Add-GridRow $grid @($ui.Conn)
    Add-GridRow $grid @($ui.Status)
    Add-GridRow $grid @($null) '100%'
    $cancel = New-AppButton (T "BtnCancel")
    $cancel.DialogResult = 'Cancel'
    $form.Controls.Add($grid)
    $form.Controls.Add((New-ButtonRow @($ui.Pair, $cancel)))
    $form.AcceptButton = $ui.Pair
    $form.CancelButton = $cancel
    $form.Tag = $ui
    return $form
}

function Set-PairStatus($ui, [string]$text, [string]$kind, [bool]$busy) {
    if ($ui.Form.IsDisposed) { return }
    $ui.Status.ForeColor = (Get-AppTheme).Color[$kind]
    $ui.Status.Text = $text
    $ui.Pair.Enabled = -not $busy
}

function Start-PairAttempt($ui) {
    $addr = $ui.Addr.Text.Trim(); $code = $ui.Code.Text.Trim(); $conn = $ui.Conn.Text.Trim()
    if ($ui.Paired) {
        # Pairing worked before, only the second address was wrong.
        if (-not (Test-PairAddress $conn)) { Set-PairStatus $ui (T 'PairErrConn') 'Danger' $false; [void]$ui.Conn.Focus(); return }
        Start-PairConnect $ui $conn
        return
    }
    if (-not (Test-PairAddress $addr)) { Set-PairStatus $ui (T 'PairErrAddr') 'Danger' $false; [void]$ui.Addr.Focus(); return }
    if ($code -notmatch '^[0-9]{6}$') { Set-PairStatus $ui (T 'PairErrCode') 'Danger' $false; [void]$ui.Code.Focus(); return }
    if ($conn -and -not (Test-PairAddress $conn)) { Set-PairStatus $ui (T 'PairErrConn') 'Danger' $false; [void]$ui.Conn.Focus(); return }
    Set-PairStatus $ui (T 'PairWorking') 'Muted' $true
    [void](Start-AdbAsync 'pair' "pair $addr $code" 15000 { param($reply, $ctx) Complete-PairAttempt $reply $ctx } @{ Ui = $ui; Addr = $addr; Conn = $conn })
}

function Complete-PairAttempt($reply, $ctx) {
    $text = ($reply.Output + "`n" + $reply.Error).Trim()
    if ($text -notmatch '(?m)^Successfully paired') {
        Set-PairStatus $ctx.Ui (T 'PairFailBody' @($ctx.Addr, (Format-ShortText $text 120))) 'Danger' $false
        return
    }
    $ctx.Ui.Paired = $true
    if ($ctx.Conn) { Start-PairConnect $ctx.Ui $ctx.Conn; return }
    Show-Balloon (T "PairOkOnlyTitle") (T "PairOkOnlyBody" @($ctx.Addr)) ([System.Windows.Forms.ToolTipIcon]::Info)
    if (-not $ctx.Ui.Form.IsDisposed) { $ctx.Ui.Form.DialogResult = 'OK' }
}

function Start-PairConnect($ui, [string]$conn) {
    Set-PairStatus $ui (T 'PairConnecting' @($conn)) 'Muted' $true
    [void](Start-AdbAsync 'pair-connect' "connect $conn" 8000 {
        param($reply, $ctx)
        if ($reply.Output -match '^(already )?connected to') {
            Show-Balloon (T "PairOkConnTitle") (T "PairOkConnBody" @($ctx.Conn)) ([System.Windows.Forms.ToolTipIcon]::Info)
            Request-StatusRefresh $false
            if (-not $ctx.Ui.Form.IsDisposed) { $ctx.Ui.Form.DialogResult = 'OK' }
            return
        }
        Set-PairStatus $ctx.Ui (T 'ConnectRetry' @($ctx.Conn)) 'Warning' $false
        if (-not $ctx.Ui.Form.IsDisposed) { [void]$ctx.Ui.Conn.Focus() }
    } @{ Ui = $ui; Conn = $conn })
}

function Pair-AdbWifi11([string]$prefillAddress = "") {
    $form = New-PairForm $prefillAddress
    $ui = $form.Tag
    $ui.Pair.Add_Click({ Start-PairAttempt $ui })
    if ($prefillAddress) { $form.ActiveControl = $ui.Code }
    try { [void](Show-AppDialog $form) }
    finally { Stop-AsyncCalls 'pair*'; $form.Dispose() }
}

# --- App manager: one reading of the phone's app lists, a table and the actions on one app ---
$script:AppListCmd = 'echo ===ALL=== && pm list packages --user 0 -u && echo ===INST=== && pm list packages --user 0 && echo ===SYS=== && pm list packages --user 0 -s && echo ===DIS=== && pm list packages --user 0 -d && echo ===END==='

function ConvertFrom-PackageSection([string]$text) {
    $set = New-Object 'System.Collections.Generic.HashSet[string]'
    foreach ($line in ($text -split "`r?`n")) {
        if (-not $line.Trim()) { continue }
        if ($line.Trim() -notmatch '^package:([a-zA-Z0-9_.]+)$') { return $null }
        [void]$set.Add($matches[1])
    }
    return , $set
}

function ConvertFrom-AppListText([string]$text) {
    # $null when the answer is not complete: a cut-off list would show installed apps as removed.
    if ($text -notmatch '(?s)^\s*===ALL===(.*?)===INST===(.*?)===SYS===(.*?)===DIS===(.*?)===END===\s*$') { return $null }
    $sections = $matches
    $all = ConvertFrom-PackageSection $sections[1]
    $installed = ConvertFrom-PackageSection $sections[2]
    $system = ConvertFrom-PackageSection $sections[3]
    $disabled = ConvertFrom-PackageSection $sections[4]
    if (-not $installed.Count -or $null -eq $system -or $null -eq $disabled -or $null -eq $all) { return $null }
    if (-not $all.IsSupersetOf($installed) -or -not $all.IsSupersetOf($system) -or -not $installed.IsSupersetOf($disabled)) { return $null }
    if ($null -eq $script:UadList) { [void](Import-UadList) }
    $apps = foreach ($pkg in ($all | Sort-Object)) {
        $state = if (-not $installed.Contains($pkg)) { 'removed' } elseif ($disabled.Contains($pkg)) { 'disabled' } else { 'enabled' }
        $entry = $script:UadList[$pkg]
        @{ Pkg = $pkg; State = $state; System = $system.Contains($pkg); Name = [string]$script:AppLabels[$pkg]
           Risk = (Get-PackageRisk $pkg -entry $entry).Level; Info = [string]$entry.Description }
    }
    return , @($apps)
}

function Select-Apps([object[]]$apps, [int]$category, [string]$query) {
    # Searches the visible name, the package and the description from the UAD list.
    $q = $query.Trim()
    $found = New-Object System.Collections.Generic.List[object]
    $cmp = [System.StringComparison]::OrdinalIgnoreCase
    foreach ($a in $apps) {
        if (($category -eq 0 -and ($a.System -or $a.State -eq 'removed')) -or
            ($category -eq 1 -and (-not $a.System -or $a.State -eq 'removed')) -or
            ($category -eq 2 -and $a.State -ne 'disabled') -or
            ($category -eq 3 -and $a.State -eq 'removed') -or
            ($category -eq 4 -and $a.State -ne 'removed') -or $category -notin 0,1,2,3,4) { continue }
        if ($q -and $a.Pkg.IndexOf($q, $cmp) -lt 0 -and $a.Name.IndexOf($q, $cmp) -lt 0 -and $a.Info.IndexOf($q, $cmp) -lt 0) { continue }
        $found.Add($a)
    }
    return , $found.ToArray()
}

# --- App names shown on the phone (read on demand from the APK, remembered between runs) ---
function Get-AppLabelPath { return (Join-Path $script:AppDataDir 'app_names.json') }

function Import-AppLabels {
    $script:AppLabels = @{}
    $path = Get-AppLabelPath
    if (-not [IO.File]::Exists($path)) { return }
    try {
        $data = [IO.File]::ReadAllText($path, [Text.Encoding]::UTF8) | ConvertFrom-Json
        foreach ($p in $data.PSObject.Properties) { $script:AppLabels[$p.Name] = [string]$p.Value }
    } catch { Write-AppLog 'App names' $_ }
}

function Save-AppLabel([string]$pkg, [string]$label) {
    $script:AppLabels[$pkg] = $label
    try { Write-AtomicText (Get-AppLabelPath) ($script:AppLabels | ConvertTo-Json -Compress) } catch { Write-AppLog 'Save app names' $_ }
}

function Read-AppLabel([string]$serial, [string]$pkg) {
    # Downloads only the main APK of one app, reads its name with aapt2 and deletes the file.
    $remote = @(Get-PackageApkPaths $serial $pkg) | Sort-Object { $_ -notmatch '/base\.apk$' } | Select-Object -First 1
    if (-not $remote) { return $null }
    $tmp = Join-Path $env:TEMP ("adb_monitor_name_" + [guid]::NewGuid().ToString('N') + ".apk")
    try {
        if (-not (Invoke-AdbUtf8 "-s `"$serial`" pull `"$remote`" `"$tmp`"" 120000).Success) { return $null }
        $info = Get-ApkInfo $tmp
        if ($info -and $info.Label) { return [string]$info.Label }
        return $null
    } finally { Remove-FileQuiet @($tmp) }
}

# --- Actions on one app ---
# Args: what is sent; Ok: the answer that proves success. Everything except these patterns is reported as a failure.
$script:AppActions = @{
    stop      = @{ Args = 'shell am force-stop --user 0 {0}'; Ok = ''; Ask = 'AppAskStop'; Done = 'AppDoneStop' }
    disable   = @{ Args = 'shell pm disable-user --user 0 {0}'; Ok = 'new state:\s*disabled'; Ask = 'AppMgrConfirmDisable'; Done = 'AppDoneDisable' }
    clear     = @{ Args = 'shell pm clear --user 0 {0}'; Ok = '(?m)^Success\b'; Ask = 'AppMgrConfirmClear'; Done = 'AppDoneClear' }
    uninstall = @{ Args = 'shell pm uninstall -k --user 0 {0}'; Ok = '(?m)^Success\b'; Ask = 'AppMgrConfirmUninstall'; Done = 'AppDoneUninstall' }
}

function Invoke-AppAction([string]$serial, [string]$pkg, [string]$action) {
    # Same order everywhere: blocked system packages, question with "No" as the default, right phone and user, checked answer.
    if ($pkg -notmatch '^[A-Za-z0-9_.]+$') { return $false }
    $spec = $script:AppActions[$action]
    $label = T "AppAct_$action"
    if (-not (Confirm-PackageRisk $pkg $label)) { return $false }
    if (-not (Confirm-SafeAction ("$($script:ActiveModel) [$serial]`r`n`r`n" + (T $spec.Ask @($pkg))) (T "AppMgrTitle")) -or -not (Test-ProfileTarget $serial)) { return $false }
    $r = Invoke-AdbUtf8 "-s `"$serial`" $($spec.Args -f $pkg)" 15000
    $ok = (Test-AdbSuccess $r) -and (-not $spec.Ok -or $r.Output -match $spec.Ok)
    if ($ok) { Complete-Job (T "AppMgrTitle") (T $spec.Done @($pkg)) }
    else { Complete-Job (T "AppMgrTitle") (T "AppMgrActionFail" @($label, (Format-ShortText "$($r.Output) $($r.Error)"))) 'warn' }
    return $ok
}

function Restore-App([string]$serial, $app) {
    if (-not (Test-ProfileTarget $serial)) { return $false }
    if ($app.State -eq 'removed') {
        if ($script:DeviceCaps -and $script:DeviceCaps.Sdk -gt 0 -and -not $script:DeviceCaps.CanRestoreExisting) {
            Show-AppMessage (T "AppMgrRestoreAndroid8") (T "AppMgrTitle")
            return $false
        }
        $r = Invoke-AdbUtf8 "-s `"$serial`" shell cmd package install-existing --user 0 $($app.Pkg)" 15000
        if (-not (Test-AdbSuccess $r) -or "$($r.Output)" -notmatch 'installed for user') {
            Complete-Job (T "AppMgrTitle") (T "AppMgrActionFail" @((T 'AppAct_restore'), (Format-ShortText "$($r.Output) $($r.Error)"))) 'warn'
            return $false
        }
    }
    $r = Invoke-AdbUtf8 "-s `"$serial`" shell pm enable --user 0 $($app.Pkg)" 8000
    $ok = ("$($r.Output)" -match 'new state:\s*enabled')
    if ($ok) { Complete-Job (T "AppMgrTitle") (T "AppDoneRestore" @($app.Pkg)) }
    else { Complete-Job (T "AppMgrTitle") (T "AppMgrActionFail" @((T 'AppAct_restore'), (Format-ShortText "$($r.Output) $($r.Error)"))) 'warn' }
    return $ok
}

# --- Window ---
function New-AppListView {
    $list = New-JobsList (T 'AppMgrTitle') @(@((T 'AppColName'), 190), @((T 'AppColPackage'), 270), @((T 'AppColRisk'), 110), @((T 'AppColState'), 110))
    # Virtual list: rows are created only when visible, so thousands of apps filter at once.
    $list.VirtualMode = $true
    return $list
}

function New-AppRow($app) {
    # A system app that no list describes is "not rated", never "low".
    $rated = (-not $app.System -or $null -ne (Get-UadEntry $app.Pkg))
    $risk = switch ($app.Risk) { 'Blocked' { T 'AppRiskBlocked' } 'Warn' { T 'AppRiskHigh' } default { if ($rated) { T 'AppRiskLow' } else { T 'AppRiskUnknown' } } }
    $name = if ($app.Name) { $app.Name } else { [string][char]0x2014 }
    return (New-Object System.Windows.Forms.ListViewItem(, [string[]]@($name, $app.Pkg, $risk, (T "AppState_$($app.State)"))))
}

function Get-SelectedApp($ui) {
    if ($ui.List.SelectedIndices.Count -eq 0) { return $null }
    $i = $ui.List.SelectedIndices[0]
    if ($i -lt 0 -or $i -ge $ui.Shown.Count) { return $null }
    return $ui.Shown[$i]
}

function Update-AppFilter($ui) {
    $selected = Get-SelectedApp $ui
    $ui.List.VirtualListSize = 0
    $ui.Shown = Select-Apps $ui.Apps $ui.Category.SelectedIndex $ui.Search.Text
    $ui.List.VirtualListSize = $ui.Shown.Count
    $ui.List.SelectedIndices.Clear()
    if ($selected) {
        $i = [array]::IndexOf($ui.Shown, $selected)
        if ($i -ge 0) { [void]$ui.List.SelectedIndices.Add($i); $ui.List.EnsureVisible($i) }
    }
    $ui.List.Invalidate()
    if ($ui.Loaded -and -not $ui.Busy) { Set-AppManagerStatus $ui (T 'AppMgrCount' @($ui.Shown.Count, $ui.Apps.Count)) 'Muted' }
    Update-AppDetails $ui
}

function Set-AppManagerStatus($ui, [string]$text, [string]$kind) {
    $ui.Status.Text = $text
    $ui.Status.ForeColor = (Get-AppTheme).Color[$kind]
}

function Update-AppDetails($ui) {
    $app = Get-SelectedApp $ui
    $usable = ($null -ne $app -and -not $ui.Busy -and -not $ui.Failed)
    $installed = ($usable -and $app.State -ne 'removed')
    foreach ($id in 'perms', 'log', 'export', 'name', 'stop', 'doze', 'clear', 'uninstall') { $ui.Buttons[$id].Enabled = $installed }
    $ui.Buttons.disable.Enabled = ($installed -and $app.State -eq 'enabled')
    $ui.Buttons.restore.Enabled = ($usable -and $app.State -ne 'enabled')
    if (-not $app) {
        $ui.Title.Text = T 'AppPickOne'
        $ui.Info.Text = ''
        return
    }
    $ui.Title.Text = if ($app.Name) { "$($app.Name) $([char]0x00B7) $($app.Pkg)" } else { $app.Pkg }
    $risk = Get-PackageRisk $app.Pkg
    $ui.Info.Text = ((@($risk.Reason, (Get-PackageInfoLine $app.Pkg)) | Where-Object { $_ }) -join ' ')
    if ($usable) { Request-AppVersion $ui $app }
}

function Request-AppVersion($ui, $app) {
    if ($app.State -eq 'removed') { return }
    if ($app.Version) { $ui.Title.Text += " $([char]0x00B7) $($app.Version)"; return }
    Stop-AsyncCalls 'app-version'
    [void](Start-AdbAsync 'app-version' "-s `"$($ui.Serial)`" shell `"dumpsys package $($app.Pkg) | grep -m1 versionName`"" 6000 {
        param($reply, $ctx)
        if ($ctx.Ui.Form.IsDisposed -or $reply.Output -notmatch 'versionName=(\S+)') { return }
        $ctx.App.Version = $matches[1]
        if ([object]::ReferenceEquals((Get-SelectedApp $ctx.Ui), $ctx.App)) { $ctx.Ui.Title.Text += " $([char]0x00B7) $($ctx.App.Version)" }
    } @{ Ui = $ui; App = $app })
}

function Start-AppListParse($reply, $ui) {
    if (-not $reply.Success -or $ui.Form.IsDisposed) { Complete-AppList $reply $ui; return }
    # Bind input as data. The worker only receives the parser and read-only snapshots, never controls.
    $code = 'param($data)' + "`n"
    foreach ($name in 'ConvertFrom-PackageSection','ConvertFrom-AppListText','Get-PackageRisk','T') {
        $code += "function $name {" + (Get-Item "function:$name").Definition + "}`n"
    }
    $code += '$script:UadList=$data.Uad; $script:AppLabels=$data.Labels; $script:CriticalPackages=$data.Critical; $script:WarnPackagePatterns=$data.Warn; $script:Strings=$data.Strings; $script:Lang=$data.Lang; @{ Apps = ConvertFrom-AppListText $data.Text }'
    $data = @{ Text = $reply.Output; Uad = $script:UadList; Labels = $script:AppLabels; Critical = $script:CriticalPackages
               Warn = $script:WarnPackagePatterns; Strings = $script:Strings; Lang = $script:Lang }
    if (-not (Start-ScriptAsync 'apps-parse' $code 20000 {
        param($result, $ctx)
        if ($result.Success) { $result.Parsed = $true; $result.Apps = $result.Items[0].Apps }
        Complete-AppList $result $ctx.Ui
    } @{ Ui = $ui } $data)) { Complete-AppList (New-AdbReply $false '' (T 'ReadInterrupted')) $ui }
}

function Request-AppList($ui) {
    if ($ui.Busy) { return }
    $script:ReadingApps = $ui
    $ui.Busy = $true
    $ui.Refresh.Enabled = $false
    Set-AppManagerStatus $ui (T 'AppMgrLoading') 'Muted'
    Update-AppDetails $ui
    if (-not (Start-AdbAsync 'apps' "-s `"$($ui.Serial)`" shell `"$($script:AppListCmd)`"" 20000 { param($reply, $ctx) Start-AppListParse $reply $ctx.Ui } @{ Ui = $ui })) {
        Complete-AppList (New-AdbReply $false '' (T 'NoAdbConnected')) $ui
    }
}

function Complete-AppList($reply, $ui) {
    if ($script:ReadingApps -eq $ui) { $script:ReadingApps = $null }
    if ($ui.Form.IsDisposed) { return }
    $ui.Busy = $false
    $ui.Refresh.Enabled = $true
    $apps = $null
    if ($reply.Success) {
        if ($reply.Parsed) { $apps = $reply.Apps } else { $apps = ConvertFrom-AppListText $reply.Output }
    }
    if ($null -eq $apps) {
        # The previous list stays visible, but nothing can be done with outdated data.
        $ui.Failed = $true
        $why = if ($reply.Error) { Format-ShortText $reply.Error } elseif ($reply.Success) { T 'AppMgrPartial' } else { T 'NotVerified' }
        Set-AppManagerStatus $ui (T 'AppMgrLoadFail' @($why)) 'Danger'
        Update-AppDetails $ui
        return
    }
    $ui.Failed = $false
    $ui.Loaded = $true
    $ui.Apps = $apps
    Update-AppFilter $ui
}

function Invoke-AppButton($ui, [string]$id) {
    $app = Get-SelectedApp $ui
    if (-not $app) { return }
    $serial = $ui.Serial
    switch ($id) {
        'perms'   { if (Test-ProfileTarget $serial) { Show-AppPermissionsDialog $serial $app.Pkg } }
        'doze'    { if (Test-ProfileTarget $serial) { Switch-DozeWhitelist $serial $app.Pkg } }
        'log'     { Save-AppLogcat $serial $app.Pkg }
        'export'  { [void](Export-PackageApk $serial $app.Pkg) }
        'name'    { Show-AppLabel $ui $app }
        'restore' { if (Restore-App $serial $app) { Request-AppList $ui } }
        default   { if ((Invoke-AppAction $serial $app.Pkg $id) -and $id -in 'disable', 'uninstall') { Request-AppList $ui } }
    }
}

function Show-AppLabel($ui, $app) {
    if (-not (Find-Aapt2)) { Show-AppMessage (T 'AppNameNoTool') (T 'AppMgrTitle'); return }
    $label = Invoke-NamedOperation (T 'AppNameReading' @($app.Pkg)) { Read-AppLabel $ui.Serial $app.Pkg }
    if (-not $label) { Set-AppManagerStatus $ui (T 'AppNameFail' @($app.Pkg)) 'Warning'; return }
    Save-AppLabel $app.Pkg $label
    $app.Name = $label
    $ui.List.Invalidate()
    Update-AppDetails $ui
}

function New-AppActionRow($ui, [string]$caption, [object[]]$buttons) {
    # One group of buttons: caption, then @(id, text key, kind) entries.
    $row = @()
    foreach ($b in $buttons) {
        $button = New-AppButton (T $b[1]) $b[2]
        $button.Tag = $b[0]
        $button.Add_Click({ param($s, $e) Invoke-AppButton $s.FindForm().Tag ([string]$s.Tag) })
        $ui.Buttons[$b[0]] = $button
        $row += $button
    }
    $label = New-AppLabel $caption 'Muted'
    $label.Anchor = 'Left'
    Add-GridRow $ui.Actions @($label, (New-ButtonRow $row -Left -NoWrap))
}

function New-AppManagerForm([string]$serial, [int]$category) {
    $form = New-AppForm "$(T 'AppMgrTitle') $([char]0x2014) $($script:ActiveModel)" 760 600 -Resizable
    $form.MinimumSize = New-Object System.Drawing.Size(600, 480)
    $ui = @{
        Form = $form; Serial = $serial; Apps = @(); Shown = @(); Busy = $false; Failed = $false; Loaded = $false; Buttons = @{}
        Search   = New-AppTextBox (T 'AppMgrFilterLbl')
        Category = New-AppComboBox (T 'AppColState') @((T "AppMgrCatUser"), (T "AppMgrCatSystem"), (T "AppMgrCatDisabled"), (T "AppMgrCatAll"), (T "AppMgrCatUninstalled")) $category
        Refresh  = New-AppButton (T 'BtnRefresh')
        List     = New-AppListView
        Status   = New-AppLabel (T 'AppMgrLoading') 'Muted'
        Title    = New-AppLabel (T 'AppPickOne') 'Bold'
        Info     = New-AppLabel ''
        Actions  = New-AppGrid @('110', '100%') 'Top'
    }
    $top = New-AppGrid @('auto', '100%', '200', 'auto') 'Top'
    $find = New-AppLabel (T 'AppMgrFilterLbl')
    $find.UseMnemonic = $true
    $find.Anchor = 'Left'
    $ui.Search.Anchor = 'Left, Right'
    $ui.Category.Anchor = 'Left, Right'
    Add-GridRow $top @($find, $ui.Search, $ui.Category, $ui.Refresh)
    $ui.Info.AutoSize = $false
    $ui.Info.AutoEllipsis = $true
    $ui.Info.Dock = 'Fill'
    New-AppActionRow $ui (T 'AppGrpInfo') @(@('perms', 'AppMgrBtnPerms', 'Secondary'), @('log', 'AppMgrBtnAppLog', 'Secondary'), @('export', 'AppMgrBtnPull', 'Secondary'), @('name', 'AppBtnName', 'Secondary'))
    New-AppActionRow $ui (T 'AppGrpState') @(@('stop', 'AppMgrBtnForceStop', 'Secondary'), @('doze', 'AppMgrBtnDoze', 'Secondary'), @('restore', 'AppMgrBtnRestore', 'Secondary'))
    New-AppActionRow $ui (T 'AppGrpRisk') @(@('disable', 'AppMgrBtnDisable', 'Danger'), @('clear', 'AppMgrBtnClear', 'Danger'), @('uninstall', 'AppMgrBtnUninstall', 'Danger'))
    $grid = New-AppGrid @('100%')
    Add-GridRow $grid @($top)
    Add-GridRow $grid @($ui.List) '100%'
    Add-GridRow $grid @($ui.Status)
    Add-GridRow $grid @($ui.Title)
    Add-GridRow $grid @($ui.Info) '40'
    Add-GridRow $grid @($ui.Actions)
    $ui.Uad = New-AppButton (T 'AppMgrBtnUad')
    $close = New-AppButton (T 'BtnClose')
    $close.DialogResult = 'Cancel'
    $form.Controls.Add($grid)
    $form.Controls.Add((New-ButtonRow @($ui.Uad, $close)))
    $form.CancelButton = $close
    $form.Tag = $ui
    return $form
}

function Update-AppRisks($ui) {
    # After the UAD list was downloaded: the same apps, new ratings and descriptions.
    foreach ($app in $ui.Apps) {
        $app.Risk = (Get-PackageRisk $app.Pkg).Level
        $u = Get-UadEntry $app.Pkg
        $app.Info = if ($u) { [string]$u.Description } else { '' }
    }
    Update-AppFilter $ui
}

function Show-AppManagerDialog([int]$initialCategory = 0) {
    $serial = Get-RequiredSerial (T "AppMgrTitle")
    if (-not $serial) { return }
    [void](Import-UadList)
    Import-AppLabels
    $form = New-AppManagerForm $serial $initialCategory
    $ui = $form.Tag
    $ui.List.Add_RetrieveVirtualItem({ param($s, $e) $e.Item = New-AppRow $s.FindForm().Tag.Shown[$e.ItemIndex] })
    $ui.List.Add_SelectedIndexChanged({ Update-AppDetails $ui })
    $filterTimer = New-Object Windows.Forms.Timer
    $filterTimer.Interval = 150
    $filterTimer.Add_Tick({ $filterTimer.Stop(); Update-AppFilter $ui })
    $ui.Search.Add_TextChanged({ $filterTimer.Stop(); $filterTimer.Start() })
    $ui.Category.Add_SelectedIndexChanged({ Update-AppFilter $ui })
    $ui.Refresh.Add_Click({ Request-AppList $ui })
    $ui.Uad.Add_Click({ Update-UadList; Update-AppRisks $ui })
    $form.Add_KeyDown({
        param($s, $e)
        if ($e.Control -and $e.KeyCode -eq 'F') { [void]$ui.Search.Focus(); $ui.Search.SelectAll(); $e.SuppressKeyPress = $true }
        if ($e.KeyCode -eq 'F5' -and -not $ui.Busy) { Request-AppList $ui; $e.SuppressKeyPress = $true }
    })
    $form.Add_Shown({ [void]$ui.Search.Focus(); Request-AppList $ui })
    try { [void](Show-AppDialog $form) }
    finally { $filterTimer.Dispose(); $script:ReadingApps = $null; Stop-AsyncCalls 'app*'; $form.Dispose() }
}

# --- Screenshot, APK selection, video conversion, phone information, APK export ---
function Save-PhoneScreen([string]$serial, [string]$file) {
    # Binary copy straight to a file. Bounded: a phone that hangs must not block the program.
    $psi = New-AdbStartInfo "-s `"$serial`" exec-out `"screencap -p 2>/dev/null`""
    $psi.StandardOutputEncoding = $null
    $psi.RedirectStandardError = $false
    $psi.StandardErrorEncoding = $null
    $p = [System.Diagnostics.Process]::Start($psi)
    $fs = $null
    try {
        $fs = [System.IO.File]::Create($file)
        $copy = $p.StandardOutput.BaseStream.CopyToAsync($fs)
        return ((Wait-UiOperation $copy 20000 (T 'WaitShot')) -and -not $copy.IsFaulted -and (Wait-UiOperation $p 3000 -Process) -and $p.ExitCode -eq 0)
    } finally {
        if (-not $p.HasExited) { try { $p.Kill() } catch { Write-AppLog 'Screenshot' $_ } }
        if ($fs) { $fs.Dispose() }
        $p.Dispose()
    }
}

function Test-PngFile([string]$file) {
    # Some phones answer with a text instead of a picture.
    $head = New-Object byte[] 8
    $fs = [IO.File]::OpenRead($file)
    try { return ($fs.Length -gt 100 -and $fs.Read($head, 0, 8) -eq 8 -and [BitConverter]::ToString($head) -eq '89-50-4E-47-0D-0A-1A-0A') } finally { $fs.Dispose() }
}

function Copy-ImageToClipboard([string]$file) {
    $ms = New-Object System.IO.MemoryStream(, [System.IO.File]::ReadAllBytes($file))
    $img = $null
    try {
        $img = [System.Drawing.Image]::FromStream($ms)
        [System.Windows.Forms.Clipboard]::SetImage($img)
        return $true
    } catch { Write-AppLog 'Screenshot to clipboard' $_; return $false }
    finally {
        if ($img) { $img.Dispose() }
        $ms.Dispose()
    }
}

function Take-Screenshot {
    $serial = Get-RequiredSerial (T "ShotTitle")
    if (-not $serial) { return }
    $file = Join-Path (Get-ResultsDirectory) ("Screenshot_" + (Get-Date).ToString("yyyy-MM-dd_HH-mm-ss_fff") + ".png")
    try {
        if (-not (Save-PhoneScreen $serial $file) -or -not (Test-PngFile $file)) {
            Remove-FileQuiet @($file)
            Complete-Job (T "ShotErrTitle") $(if ($script:UiCancelled) { T 'OperationStopped' } else { T "ShotErrEmpty" }) 'error'
            return
        }
        $copied = Copy-ImageToClipboard $file
        Complete-Job (T "ShotDoneTitle") $(if ($copied) { T "ShotDoneBody" @((Split-Path $file -Leaf)) } else { T "ShotDoneFile" @((Split-Path $file -Leaf)) }) 'ok' $file
    } catch {
        Write-AppLog 'Screenshot' $_
        Complete-Job (T "ShotErrTitle") $_.Exception.Message 'error'
    }
}

function Install-Apk {
    if (-not (Get-RequiredSerial (T "ApkTitle"))) { return }
    $files = @(Select-OpenFiles (T "ApkDialogTitle") (T "ApkDialogFilter"))
    # APK, split APK set, APKS / XAPK / APKM containers and AAB (bundletool) - all in the background
    if ($files.Count) { Install-PackageFiles $files }
}

# --- Video conversion (ffmpeg, background) ---
function Get-FreeFileName([string]$path) {
    # Never overwrites a file: adds _1, _2, ... until the name is free.
    if (-not (Test-Path -LiteralPath $path)) { return $path }
    $dir = Split-Path $path -Parent
    $stem = [System.IO.Path]::GetFileNameWithoutExtension($path)
    $ext = [System.IO.Path]::GetExtension($path)
    $n = 1
    do { $free = Join-Path $dir "${stem}_$n$ext"; $n++ } while (Test-Path -LiteralPath $free)
    return $free
}

function Get-ConversionPlan([string]$source, [string]$mode) {
    $base = Join-Path (Split-Path $source -Parent) ([System.IO.Path]::GetFileNameWithoutExtension($source))
    switch ($mode) {
        'gif'   { $file = "$base.gif"; $options = '-vf "fps=12,scale=480:-1:flags=lanczos,split[s0][s1];[s0]palettegen[p];[s1][p]paletteuse"' }
        'mp3'   { $file = "$base.mp3"; $options = '-vn -c:a libmp3lame -b:a 192k' }
        default {
            $file = "${base}_compact.mp4"
            $options = '-vf "scale=''if(gte(iw,ih),-2,trunc(min(720,iw)/2)*2)'':''if(gte(iw,ih),trunc(min(720,ih)/2)*2,-2)''" -pix_fmt yuv420p -c:v libx264 -crf 26 -preset fast -c:a aac -b:a 128k -movflags +faststart'
        }
    }
    $target = Get-FreeFileName $file
    return @{ Target = $target; Arguments = "-nostdin -y -i `"$source`" $options `"$target`"" }
}

function Select-ConversionMode([string]$name) {
    $form = New-AppForm (T "ConvTitle") 500 0
    $grid = New-AppGrid @('100%') 'Top'
    Add-GridRow $grid @((New-AppLabel (T "ConvPrompt" @($name)) 'Bold'))
    $options = @()
    foreach ($o in @('mp4', 'ConvOptMp4'), @('gif', 'ConvOptGif'), @('mp3', 'ConvOptMp3')) {
        $rb = New-Object System.Windows.Forms.RadioButton
        $rb.Text = T $o[1]
        $rb.Tag = $o[0]
        $rb.AutoSize = $true
        $rb.Checked = ($o[0] -eq 'mp4')
        $options += $rb
        Add-GridRow $grid @($rb)
    }
    $go = New-AppButton (T "ConvBtnStart") 'Primary'
    $go.DialogResult = 'OK'
    $cancel = New-AppButton (T "BtnCancel")
    $cancel.DialogResult = 'Cancel'
    $form.Controls.Add($grid)
    $form.Controls.Add((New-ButtonRow @($go, $cancel)))
    $form.AcceptButton = $go
    $form.CancelButton = $cancel
    try {
        if ((Show-AppDialog $form) -ne 'OK') { return $null }
        return [string]($options | Where-Object { $_.Checked } | Select-Object -First 1).Tag
    } finally { $form.Dispose() }
}

function Convert-VideoWithFfmpeg {
    if (@($script:ToolRuns | Where-Object { $_.Kind -eq 'convert' }).Count) { Show-BusyMessage; return }
    if (-not (Find-Ffmpeg $true)) { return }
    $source = Select-OpenFiles (T "ConvPickTitle") (T "ConvPickFilter") (Get-ResultsDirectory) | Select-Object -First 1
    if (-not $source) { return }
    $name = Split-Path $source -Leaf
    $mode = Select-ConversionMode $name
    if (-not $mode) { return }
    $plan = Get-ConversionPlan $source $mode
    try {
        [void](Start-ToolRun 'convert' $script:FfmpegPath $plan.Arguments @{ Name = $name; Source = $source; File = $plan.Target })
        Show-Balloon (T "ConvTitle") (T "ConvWorking" @($name)) ([System.Windows.Forms.ToolTipIcon]::Info)
    } catch {
        Write-AppLog 'Video conversion' $_
        Show-Balloon (T "ConvErrTitle") (T "ConvErrMsg" @($_.Exception.Message)) ([System.Windows.Forms.ToolTipIcon]::Error)
    }
}

function Complete-Conversion($run) {
    $size = if ([IO.File]::Exists($run.File)) { [IO.FileInfo]::new($run.File).Length } else { 0 }
    if (-not $run.Cancelled -and $run.ExitCode -eq 0 -and $size -gt 512) {
        $before = if ([IO.File]::Exists($run.Source)) { Format-FileSize ([IO.FileInfo]::new($run.Source).Length) } else { '?' }
        Complete-Job (T "ConvDoneTitle") (T "ConvDoneBody" @((Split-Path $run.File -Leaf), $before, (Format-FileSize $size))) 'ok' $run.File
        return
    }
    # A half-written video looks like a finished one, so it is removed.
    Remove-FileQuiet @($run.File)
    if ($run.Cancelled) { Complete-Job (T 'JobStopped' @((Get-JobName 'convert'))) $run.Name 'stopped'; return }
    Complete-Job (T "ConvErrTitle") (T "ConvErrMsg" @((Get-LastLine $run.ErrText))) 'error'
}

function Open-ToolsFolder {
    try {
        $dir = Join-Path $PSScriptRoot "tools"
        if (-not (Test-Path -LiteralPath $dir)) { New-Item -ItemType Directory -Path $dir -Force | Out-Null }
        Start-Process "explorer.exe" -ArgumentList "`"$dir`""
    } catch {
        Write-AppLog 'Open tools folder' $_
        Show-Balloon (T "ToolsDirErrTitle") $_.Exception.Message ([System.Windows.Forms.ToolTipIcon]::Error)
    }
}

# --- Phone information ---
$script:PhoneInfoCmd = 'echo ===IP===; ip route 2>/dev/null; echo ===WLAN===; ip -f inet addr show wlan0 2>/dev/null; echo ===SIZE===; wm size 2>/dev/null; echo ===DENS===; wm density 2>/dev/null; echo ===DF===; df -h /data /storage/emulated /storage/*-* 2>/dev/null'

function Get-MarkedSection([string]$text, [string]$name) {
    # Text between ===NAME=== and the next ===MARK===
    if ($text -match "(?s)===$name===\r?\n?(.*?)(?:===[A-Z]+===|$)") { return $matches[1].Trim() }
    return ''
}

function ConvertFrom-PhoneInfo([string]$raw) {
    $last = { param([string]$text) $l = @(($text -split "`r?`n") | Where-Object { $_.Trim() }) | Select-Object -Last 1; if ($l) { $l.Trim() } else { '-' } }
    $ip = '-'
    if ((Get-MarkedSection $raw 'WLAN') -match 'inet\s+(\d+\.\d+\.\d+\.\d+)/') { $ip = $matches[1] }
    elseif ((Get-MarkedSection $raw 'IP') -match '(?m)dev\s+(?:wlan|swlan|wifi)\S*.*?src\s+(\d+\.\d+\.\d+\.\d+)') { $ip = $matches[1] }
    $storage = @((Get-MarkedSection $raw 'DF') -split "`r?`n" | ForEach-Object { $_.TrimEnd() } | Where-Object { $_ } | Select-Object -Unique) -join "`r`n"
    return @{
        Ip      = $ip
        Size    = (& $last (Get-MarkedSection $raw 'SIZE'))
        Density = (& $last (Get-MarkedSection $raw 'DENS'))
        Storage = $(if ($storage) { $storage } else { '-' })
    }
}

function Show-DeviceInfoDialog {
    $serial = Get-RequiredSerial (T "DevInfoTitle")
    if (-not $serial) { return }
    $text = Invoke-NamedOperation (T "DevInfoFetching") {
        $header = Get-DeviceLogHeader $serial (T "DevInfoTitle")
        $info = ConvertFrom-PhoneInfo (Invoke-AdbUtf8 "-s `"$serial`" shell `"$($script:PhoneInfoCmd)`"" 6000).Output
        if ($null -eq $script:DeviceCaps -or $script:DeviceCaps.Serial -cne $serial) { [void](Get-DeviceCapabilities $serial) }
        $header + (@(
            "$(T 'DevInfoRoot') : $(Get-RootStatusLabel $script:DeviceCaps)",
            "$(T 'DevInfoWifiIp') : $($info.Ip)",
            "$(T 'DevInfoScreen') : $($info.Size) | $($info.Density)",
            "$(T 'DevInfoBattery') : $($script:BatteryDetailText)",
            "$(T 'DevInfoBridge') : $($script:BridgeStatusText)",
            "", "--- $(T 'DevInfoStorage') ---", $info.Storage
        ) -join "`r`n")
    }
    Show-ReportDialog "$(T 'DevInfoTitle') $([char]0x2014) $($script:ActiveModel)" $text 720 520
}

# --- Saving installed apps as APK files ---
function Get-PackageApkPaths([string]$serial, [string]$pkg) {
    if ($pkg -notmatch '^[A-Za-z0-9_.]+$') { return @() }
    $out = Invoke-Adb "-s `"$serial`" shell pm path $pkg" 6000
    return @(($out -split "`r?`n") | ForEach-Object { if ($_.Trim() -match '^package:(.+\.apk)$') { $matches[1].Trim() } })
}

function Export-PackageApk([string]$serial, [string]$pkg) {
    $paths = @(Get-PackageApkPaths $serial $pkg)
    if ($paths.Count -eq 0) { Complete-Job (T "AppExportTitle") (T "AppMgrPullFail" @($pkg)) 'error'; return $false }
    $dir = Join-Path (Get-ResultsDirectory) (T "ApkFolderName")
    $name = "$(Get-SafeFileName $pkg)_" + (Get-Date).ToString("yyyy-MM-dd_HH-mm-ss")
    $subDir = $null
    if ($paths.Count -eq 1) { $targets = @((Join-Path $dir "$name.apk")) }
    else {
        # A split app consists of several APK files, so it gets its own folder.
        $subDir = Join-Path $dir $name
        $targets = @($paths | ForEach-Object { Join-Path $subDir ($_.Substring($_.LastIndexOf('/') + 1)) })
    }
    $commands = @(for ($i = 0; $i -lt $paths.Count; $i++) { "-s `"$serial`" pull `"$($paths[$i])`" `"$($targets[$i])`"" })
    try {
        New-Item -ItemType Directory -Path (Split-Path $targets[0] -Parent) -Force | Out-Null
        [void](Start-AdbChain "apkpull" $commands @{ Serial = $serial; Pkg = $pkg; SafePkg = (Get-SafeFileName $pkg); Targets = $targets; SubDir = $subDir })
        Show-Balloon (T "AppExportTitle") (T "AppMgrPulling" @($pkg)) ([System.Windows.Forms.ToolTipIcon]::Info)
        return $true
    } catch {
        Write-AppLog 'APK export' $_
        Complete-Job (T "AppExportTitle") (T "AppMgrPullFail" @($pkg)) 'error'
        return $false
    }
}

# --- Caches and the app on screen ---
function Clear-PhoneAppCaches {
    $serial = Get-RequiredSerial (T "TrimCacheTitle")
    if (-not $serial) { return }
    if (-not (Confirm-SafeAction (T 'ClearCacheAsk' @($script:ActiveModel, $serial)) (T 'TrimCacheTitle'))) { return }
    if ($serial -cne $script:ActiveSerial) { return }
    $res = Invoke-NamedOperation (T "TrimCacheRunning") { Invoke-AdbUtf8 "-s `"$serial`" shell pm trim-caches 999999999999" 30000 }
    $text = "$($res.Output) $($res.Error)"
    if ($res.Success -and $text -notmatch 'Exception|Error|Permission denied') { Complete-Job (T "TrimCacheTitle") (T "TrimCacheDone") }
    else { Complete-Job (T "TrimCacheTitle") (T "TrimCacheErr" @((Format-ShortText $text))) 'warn' }
}

function Get-ForegroundPackage([string]$serial) {
    $sh = 'dumpsys window 2>/dev/null | grep -E ''mCurrentFocus|mFocusedApp'' | head -n 4; dumpsys activity activities 2>/dev/null | grep -E ''mResumedActivity|topResumedActivity'' | head -n 2'
    if ((Invoke-Adb "-s `"$serial`" shell `"$sh`"" 5000) -match '([a-zA-Z0-9_]+\.[a-zA-Z0-9_.]+)/[a-zA-Z0-9_.$]+') { return $matches[1] }
    return $null
}

function Stop-ForegroundApp {
    $serial = Get-RequiredSerial (T "FgStopTitle")
    if (-not $serial) { return }
    $pkg = Get-ForegroundPackage $serial
    if (-not $pkg) { Show-Balloon (T "FgStopTitle") (T "FgStopNotFound") ([System.Windows.Forms.ToolTipIcon]::Warning); return }
    Invoke-AppAction $serial $pkg 'stop'
}

# --- Update check on GitHub, download, verification and replacement of the program files ---
function Edit-GitHubRepo {
    $val = Show-CommandInputDialog (T "UpdRepoDialogTitle") (T "UpdRepoDialogHint") $script:GitHubRepo {
        param($text)
        $name = ConvertTo-RepoName $text
        if ($name -and -not (Test-GitHubRepoName $name)) { T 'UpdRepoInvalid' }
    }
    if ($null -eq $val) { return $false }
    $name = ConvertTo-RepoName $val
    if (-not $name) { $name = $script:DefaultGitHubRepo }
    # An update runs with the user's rights, so another source needs a deliberate "Yes".
    if ($name -ne $script:DefaultGitHubRepo -and $name -ne $script:GitHubRepo -and -not (Confirm-SafeAction (T 'UpdRepoForeign' @($name)) (T 'UpdTitle'))) { return $false }
    $script:GitHubRepo = $name
    Save-MonitorConfig
    if (-not $script:ConfigSaved) { return $false }
    $msg = if ($name -eq $script:DefaultGitHubRepo) { T "UpdRepoCleared" @($name) } else { T "UpdRepoSaved" @($name) }
    Show-Balloon (T "UpdTitle") $msg ([System.Windows.Forms.ToolTipIcon]::Info)
    return $true
}

function ConvertTo-RepoName([string]$text) {
    return ($text.Trim() -replace '^https?://github\.com/', '' -replace '\.git/?$', '').Trim('/')
}

function ConvertTo-Version4([string]$text) {
    $parts = @(([string]$text).Split('.') | Where-Object { $_ -ne "" })
    if ($parts.Count -eq 0) { throw "empty version" }
    while ($parts.Count -lt 4) { $parts += "0" }
    return [version](($parts[0..3]) -join '.')
}

function Test-NewerVersion([string]$candidate, [string]$current) {
    # Normalized to 4 parts: [version]"2.6.0" must equal [version]"2.6" (Build -1 vs 0)
    try { return ((ConvertTo-Version4 $candidate) -gt (ConvertTo-Version4 $current)) }
    catch { return ($candidate -and $candidate -ne $current) }
}

function Select-UpdateAsset([object[]]$assets) {
    foreach ($pattern in '(?i)adb.?monitor.*\.zip$', '(?i)\.zip$', '(?i)adb.?monitor.*\.ps1$', '(?i)\.ps1$') {
        $found = $assets | Where-Object { $_.name -match $pattern -and $_.browser_download_url } | Select-Object -First 1
        if ($found) { return $found }
    }
    return $null
}

function ConvertFrom-ReleaseReply([string]$json, [string]$repo) {
    $rel = $json | ConvertFrom-Json
    $tag = ([string]$rel.tag_name).Trim()
    $page = "https://github.com/$repo/releases"
    if ([string]$rel.html_url -match '^https://github\.com/') { $page = [string]$rel.html_url }
    return @{
        Release = $rel
        Version = (($tag -replace '^v', '') -replace '[^0-9.].*$', '')
        Page    = $page
        Notes   = [string]$rel.body
        Asset   = (Select-UpdateAsset @($rel.assets))
    }
}

# --- Checking ---
function Start-UpdateCheck([bool]$manual) {
    # manual: the user asked, so every outcome is reported. Otherwise only a newer version is mentioned, once.
    $repo = $script:GitHubRepo
    $request = @{ Uri = "https://api.github.com/repos/$repo/releases/latest"; Headers = @{ Accept = "application/vnd.github+json" } }
    if ($manual) { Show-Balloon (T "UpdTitle") (T "UpdChecking" @($repo)) ([System.Windows.Forms.ToolTipIcon]::Info) }
    [void](Start-HttpAsync 'update' $request 15000 { param($reply, $ctx) Complete-UpdateCheck $reply $ctx } @{ Manual = $manual; Repo = $repo })
}

function Check-GitHubUpdates { Start-UpdateCheck $true }

function Complete-UpdateCheck($reply, $ctx) {
    if (-not $reply.Success) {
        Write-AppLog "Update check: $($reply.Error)"
        if ($ctx.Manual) { Show-UpdateCheckError $reply $ctx.Repo }
        # No network: try again tomorrow instead of in a week.
        else { $script:LastUpdateCheck = (Get-Date).AddDays(-6); Save-MonitorConfig }
        return
    }
    $info = ConvertFrom-ReleaseReply $reply.Text $ctx.Repo
    $newer = Test-NewerVersion $info.Version $script:AppVersion
    $script:UpdateInfo = if ($newer) { $info } else { $null }
    if ($ctx.Manual) {
        if ($newer) { Show-UpdateDialog $info }
        else { Show-AppMessage (T "UpdUpToDate" @($script:AppVersion, $ctx.Repo, $info.Version)) (T "UpdTitle") }
        return
    }
    if ($newer) { Show-Balloon (T "UpdTitle") (T "UpdWeeklyFound" @($info.Version)) ([System.Windows.Forms.ToolTipIcon]::Info) }
}

function Show-UpdateCheckError($reply, [string]$repo) {
    $text = if ($reply.Status -eq 404) { T "UpdNoReleases" @($repo) } else { T "UpdError" @($repo, $reply.Error) }
    $choice = Show-ChoiceDialog (T "UpdTitle") $text @(@{ Id = 'page'; Text = (T 'BtnOpenPage') }, @{ Id = ''; Text = (T 'BtnClose'); Kind = 'Primary' }) ''
    if ($choice -eq 'page') { Start-Process "https://github.com/$repo/releases" }
}

function Invoke-ScheduledUpdateCheck {
    # Only after the user agreed; at most one request a week, never in the first minute after start.
    if ($script:UpdateCheckMode -ne 'weekly' -or $script:DialogDepth -gt 0) { return }
    if (((Get-Date) - $script:AppStarted).TotalSeconds -lt 60 -or ((Get-Date) - $script:LastUpdateCheck).TotalDays -lt 7) { return }
    $script:LastUpdateCheck = Get-Date
    Save-MonitorConfig
    Start-UpdateCheck $false
}

function Set-UpdateConsent([bool]$weekly) {
    $script:UpdateCheckMode = if ($weekly) { 'weekly' } else { 'off' }
    Save-MonitorConfig
}

function Show-UpdateDialog($info) {
    while ($true) {
        $buttons = @()
        if ($info.Asset) { $buttons += @{ Id = 'update'; Text = (T 'UpdBtnUpdate'); Kind = 'Primary' } }
        $buttons += @{ Id = 'notes'; Text = (T 'UpdBtnNotes') }
        if (-not $info.Asset) { $buttons += @{ Id = 'page'; Text = (T 'BtnOpenPage'); Kind = 'Primary' } }
        $buttons += @{ Id = 'later'; Text = (T 'UpdBtnLater') }
        switch (Show-ChoiceDialog (T "UpdTitle") (T "UpdNewAvailAuto" @($info.Version)) $buttons 'later') {
            'notes'  { Show-ReportDialog (T 'UpdNotesTitle' @($info.Version)) $(if ($info.Notes) { $info.Notes -replace "`r?`n", "`r`n" } else { $info.Page }) }
            'update' { Start-ConfirmedUpdate $info; return }
            'page'   { Start-Process $info.Page; return }
            default  { return }
        }
    }
}

function Start-ConfirmedUpdate($info) {
    $sha = Get-ReleaseAssetSha256 $info.Release $info.Asset
    if (-not $sha) {
        Show-AppMessage (T 'UpdNoHash' @($info.Asset.name)) (T 'UpdTitle') 'Warning'
        Start-Process $info.Page
        return
    }
    Invoke-SelfUpdate ([string]$info.Asset.browser_download_url) ([string]$info.Asset.name) $info.Version $info.Page ([string]$sha)
}

# --- Applying ---
function Test-UpdateBusy {
    # Work that would be lost, or charging that still has to be given back.
    return ((Test-JobsRunning) -or $script:Recovery.Count -gt 0 -or [bool]$script:RecoveryBlocked)
}

function Test-UpdateScript([string]$path,[string]$version) {
    $parseErrors = $null
    $ast = [Management.Automation.Language.Parser]::ParseFile($path,[ref]$null,[ref]$parseErrors)
    if ($parseErrors.Count -or -not $ast.ParamBlock.Parameters.Where({ $_.Name.VariablePath.UserPath -eq 'UpdateReady' })) { return $false }
    return ($ast.Extent.Text -match ('(?m)^\s*\$script:AppVersion\s*=\s*"' + [regex]::Escape($version) + '"\s*$'))
}

function Save-UpdatePackage([string]$url, [string]$assetName, [string]$sha256, [string]$dir) {
    if ($sha256 -notmatch '^[0-9a-f]{64}$' -or $assetName -ne [IO.Path]::GetFileName($assetName) -or $url -notmatch '^https://github\.com/') { throw (T 'UpdInvalidFile') }
    $path = Join-Path $dir $assetName
    Save-HttpFile $url $path 600000 (T 'WaitDownload' @($assetName))
    if ((Get-Item -LiteralPath $path).Length -lt 4096) { throw (T "UpdInvalidFile") }
    # Integrity: the downloaded file must match the SHA-256 published with the release
    $actual = (Get-FileHash -LiteralPath $path -Algorithm SHA256).Hash.ToLowerInvariant()
    if ($actual -ne $sha256.ToLowerInvariant()) {
        Write-AppLog "Update hash mismatch: expected $sha256, got $actual"
        throw (T "UpdHashMismatch")
    }
    return $path
}

function Expand-UpdatePackage([string]$package, [string]$dir) {
    # Copies only the known program files to a separate folder. Returns that folder.
    $stage = Join-Path $dir "staged"
    New-Item -ItemType Directory -Path $stage -Force | Out-Null
    $staged = Join-Path $stage "adb_monitor.ps1"
    if ($package -match '(?i)\.ps1$') {
        $head = Get-Content -LiteralPath $package -TotalCount 5 -Encoding UTF8 -ErrorAction SilentlyContinue
        if (($head -join "`n") -notmatch 'ADB Monitor') { throw (T "UpdInvalidFile") }
        Copy-Item -LiteralPath $package -Destination $staged -Force
        return $stage
    }
    if ($package -notmatch '(?i)\.zip$') { throw (T "UpdInvalidFile") }
    $extract = Join-Path $dir "extracted"
    Expand-Archive -LiteralPath $package -DestinationPath $extract -Force
    $main = Get-ChildItem -LiteralPath $extract -Recurse -File -Filter "adb_monitor.ps1" | Select-Object -First 1
    if (-not $main) { throw (T "UpdNoScriptInZip") }
    Copy-Item -LiteralPath $main.FullName -Destination $staged -Force
    foreach ($name in "ADB_Monitor.exe", "CHANGELOG.md", "INSTRUKCJA.txt", "README_EN.txt", "Uninstall_ADB_Monitor.bat", "icons", "tools\README_TOOLS.txt") {
        $source = Join-Path $main.DirectoryName $name
        if (-not (Test-Path -LiteralPath $source)) { continue }
        $target = Join-Path $stage $name
        New-Item -ItemType Directory -Path (Split-Path $target -Parent) -Force | Out-Null
        Copy-Item -LiteralPath $source -Destination $target -Recurse -Force
    }
    return $stage
}

function Get-UpdateHashes([string]$stagedScript) {
    $dir = Split-Path -Parent $stagedScript
    $hashes = @{ 'adb_monitor.ps1' = (Get-FileHash -LiteralPath $stagedScript -Algorithm SHA256).Hash }
    $manifest = @{}
    foreach ($line in [IO.File]::ReadLines($stagedScript)) {
        if ($line -match '^# ADB-Payload ([A-Fa-f0-9]{64}) (.+)$') {
            if ($manifest.ContainsKey($matches[2])) { throw (T 'UpdInvalidFile') }
            $manifest[$matches[2]] = $matches[1]
        }
    }
    foreach ($name in 'INSTRUKCJA.txt','README_EN.txt','CHANGELOG.md','Uninstall_ADB_Monitor.bat','ADB_Monitor.exe',
    'tools\README_TOOLS.txt','icons\connected-error.ico','icons\usb-connected-256.ico',
    'icons\usb-disconnected-256.ico','icons\usb-disconnected-256_2.ico') {
        $path = Join-Path $dir $name
        if (-not [IO.File]::Exists($path)) { throw (T 'UpdInvalidFile') }
        $digest = (Get-FileHash -LiteralPath $path -Algorithm SHA256).Hash
        if ($digest -ne $manifest[$name]) { throw (T 'UpdHashMismatch') }
        $hashes[$name] = $digest
    }
    return $hashes
}

function Test-UpdateSignature([string]$stagedScript) {
    $current = Get-AuthenticodeSignature -LiteralPath $PSCommandPath -ErrorAction Stop
    $new = Get-AuthenticodeSignature -LiteralPath $stagedScript -ErrorAction Stop
    if ($current.Status -eq 'NotSigned') { return ($new.Status -in 'Valid','NotSigned') }
    if ($current.Status -ne 'Valid' -or -not $current.SignerCertificate) { return $false }
    return ($new.Status -eq 'Valid' -and $new.SignerCertificate -and $new.SignerCertificate.Thumbprint -eq $current.SignerCertificate.Thumbprint)
}

# Runs after this program has closed. Only a new copy that signals readiness commits the replaced files.
$script:UpdateHelper = @'
param([string]$PlanFile)
$ErrorActionPreference = 'Stop'
$plan = Get-Content -LiteralPath $PlanFile -Raw -Encoding UTF8 | ConvertFrom-Json
$psExe = "$PSHOME\powershell.exe"
$launch = "-NoProfile -STA -ExecutionPolicy Bypass -WindowStyle Hidden -File `"$($plan.TargetScript)`""
$signal = 'Local\ADBMonitorReady_' + [guid]::NewGuid().ToString('N')
$ready = [Threading.EventWaitHandle]::new($false,'ManualReset',$signal)
$changed = [Collections.Stack]::new()
$child = $null
$oldRunning = $false
$backup = Join-Path $plan.CleanupDir 'backup'
[void][IO.Directory]::CreateDirectory($backup)
try {
    # Nothing is replaced while the previous copy still runs.
    $parent = Get-Process -Id $plan.ParentPid -ErrorAction SilentlyContinue
    if ($parent -and -not $parent.WaitForExit($plan.WaitMs)) { $oldRunning = $true; throw $plan.StillRunning }
    if ($plan.Marker) {
        if ([IO.File]::Exists($plan.Marker)) { throw 'Unfinished update' }
        [IO.File]::WriteAllText($plan.Marker, $backup)
        $ownsMarker = $true
    }
    foreach ($name in 'INSTRUKCJA.txt','README_EN.txt','CHANGELOG.md','Uninstall_ADB_Monitor.bat','ADB_Monitor.exe',
        'tools\README_TOOLS.txt','icons\connected-error.ico','icons\usb-connected-256.ico',
        'icons\usb-disconnected-256.ico','icons\usb-disconnected-256_2.ico','adb_monitor.ps1') {
        $src = Join-Path $plan.StageDir $name
        if (-not [IO.File]::Exists($src)) {
            if ($plan.Hashes) { throw "Missing payload: $name" }
            continue
        }
        $dest = Join-Path $plan.TargetDir $name
        if ($name -eq 'adb_monitor.ps1') { $dest = $plan.TargetScript }
        $folder = [IO.Path]::GetDirectoryName($dest)
        if (-not [IO.Directory]::Exists($folder)) { [void][IO.Directory]::CreateDirectory($folder) }
        if ([IO.File]::GetAttributes($folder) -band [IO.FileAttributes]::ReparsePoint) { throw 'Unexpected target link' }
        $saved = Join-Path $backup ([IO.Path]::GetFileName($name))
        $exists = [IO.File]::Exists($dest)
        if ($exists) { [IO.File]::Copy($dest,$saved) }
        $tmp = "$dest.$([guid]::NewGuid().ToString('N')).tmp"
        try {
            [IO.File]::Copy($src,$tmp)
            if ($plan.Hashes -and (Get-FileHash -LiteralPath $tmp -Algorithm SHA256).Hash -ne $plan.Hashes.$name) { throw "Changed payload: $name" }
            if ($exists) { [IO.File]::Replace($tmp,$dest,"$tmp.old") }
            else { [IO.File]::Move($tmp,$dest) }
            $changed.Push(@{Dest=$dest; Backup=$saved; Existed=$exists})
        } finally {
            [IO.File]::Delete($tmp)
            [IO.File]::Delete("$tmp.old")
        }
    }
    $child = Start-Process -FilePath $psExe -ArgumentList "$launch -UpdateReady $signal" -WindowStyle Hidden -PassThru
    while (-not $ready.WaitOne(250)) {
        if ($child.HasExited -or ((Get-Date)-$child.StartTime).TotalSeconds -gt 60) { throw 'No startup confirmation' }
    }
    if ($ownsMarker) { [IO.File]::Delete($plan.Marker) }
} catch {
    $why = $_.Exception.Message
    if ($child -and -not $child.HasExited) { $child.Kill(); [void]$child.WaitForExit(5000) }
    $restored = $true
    foreach ($entry in $changed) {
        try {
            if ($entry.Existed) { [IO.File]::Copy($entry.Backup,$entry.Dest,$true) }
            else { [IO.File]::Delete($entry.Dest) }
        } catch { $restored = $false; $why += " " + $_.Exception.Message }
    }
    if ($restored -and $ownsMarker) { [IO.File]::Delete($plan.Marker) }
    if ($plan.LogFile) { try { [IO.File]::AppendAllText($plan.LogFile, "$(Get-Date -Format 'yyyy-MM-dd HH:mm:ss') Update $($plan.NewVer) not applied: $why`r`n") } catch { $why += ' (log)' } }
    if ($restored -and -not $oldRunning) { Start-Process -FilePath $psExe -ArgumentList $launch -WindowStyle Hidden }
    Add-Type -AssemblyName System.Windows.Forms
    [void][Windows.Forms.MessageBox]::Show(($plan.FailBody -f "$why ($backup)"),$plan.FailTitle)
    return
} finally {
    $ready.Dispose()
    if ($child) { $child.Dispose() }
}
$regPath = 'HKCU:\Software\Microsoft\Windows\CurrentVersion\Uninstall\ADBMonitor'
if ((Get-ItemProperty $regPath -ErrorAction SilentlyContinue).InstallLocation -eq $plan.TargetDir) {
    Set-ItemProperty $regPath DisplayVersion $plan.NewVer -ErrorAction SilentlyContinue
}
Remove-Item -LiteralPath $plan.CleanupDir -Recurse -Force -ErrorAction SilentlyContinue
'@

function Start-UpdateHelper([string]$stage, [string]$root, [string]$version, [hashtable]$hashes) {
    # The plan is JSON: immune to drive-root trailing backslashes like E:\ and spaces
    $plan = Join-Path $root "update_plan.json"
    @{
        ParentPid = $PID; WaitMs = 30000; StageDir = $stage; TargetDir = $PSScriptRoot; TargetScript = $PSCommandPath
        Hashes = $hashes; Marker = (Join-Path $PSScriptRoot '.adb-monitor-update')
        NewVer = $version; CleanupDir = $root; LogFile = (Get-AppLogPath)
        FailTitle = (T "UpdTitle"); FailBody = (T "UpdCopyFailed"); StillRunning = (T 'UpdStillRunning')
    } | ConvertTo-Json -Depth 2 | Set-Content -LiteralPath $plan -Force -Encoding UTF8
    $helper = Join-Path $root "apply_update.ps1"
    Set-Content -LiteralPath $helper -Value $script:UpdateHelper -Force -Encoding UTF8
    $psExe = "$env:SystemRoot\System32\WindowsPowerShell\v1.0\powershell.exe"
    Start-Process -FilePath $psExe -ArgumentList "-NoProfile -STA -ExecutionPolicy Bypass -WindowStyle Hidden -File `"$helper`" -PlanFile `"$plan`"" -WorkingDirectory $env:TEMP -WindowStyle Hidden
}

function Invoke-SelfUpdate([string]$downloadUrl, [string]$assetName, [string]$newVersion, [string]$fallbackHtmlUrl, [string]$expectedSha256 = "") {
    if ($script:SelfUpdateRunning) { return }
    if (Test-UpdateBusy) { Show-BusyMessage; return }
    $root = Join-Path $env:TEMP ("ADBMonitor_Update_" + [guid]::NewGuid().ToString('N'))
    $script:SelfUpdateRunning = $true
    try {
        New-Item -ItemType Directory -Path $root -Force | Out-Null
        $package = Save-UpdatePackage $downloadUrl $assetName $expectedSha256 $root
        $stage = Expand-UpdatePackage $package $root
        $staged = Join-Path $stage "adb_monitor.ps1"
        $hashes = Get-UpdateHashes $staged
        if (-not (Test-UpdateSignature $staged)) { throw (T "UpdSignatureMismatch") }
        if (-not (Test-UpdateScript $staged $newVersion)) { throw (T 'UpdInvalidFile') }
        if (Test-UpdateBusy) { throw (Get-BusyText) }
        Start-UpdateHelper $stage $root $newVersion $hashes
        Show-Balloon (T "UpdApplyingTitle" @($newVersion)) (T "UpdApplyingBody" @($newVersion)) ([System.Windows.Forms.ToolTipIcon]::Info)
        Close-AppCleanly
    } catch {
        Write-AppLog "Self-update" $_
        if (Test-Path -LiteralPath $root) { Remove-Item -LiteralPath $root -Recurse -Force -ErrorAction SilentlyContinue }
        $choice = Show-ChoiceDialog (T "UpdTitle") (T "UpdAutoFail" @($_.Exception.Message)) @(@{ Id = 'page'; Text = (T 'BtnOpenPage'); Kind = 'Primary' }, @{ Id = ''; Text = (T 'BtnClose') }) ''
        if ($choice -eq 'page' -and $fallbackHtmlUrl) { Start-Process $fallbackHtmlUrl }
    } finally { $script:SelfUpdateRunning = $false }
}

# --- Restarting the phone ---
function Invoke-PhoneReboot([string]$mode, [string]$label) {
    $serial = Get-RequiredSerial (T "RebootTitle")
    if (-not $serial) { return }
    if (-not (Confirm-SafeAction "$($script:ActiveModel) [$serial]`r`n$(T 'RebootConfirmBody' @($label))" (T "RebootTitle"))) { return }
    if ($serial -cne $script:ActiveSerial) { return }
    Show-CommandResult (Test-AdbSuccess (Invoke-AdbUtf8 "-s `"$serial`" reboot $mode" 4000)) (T 'RebootTitle') (T 'RebootSent' @($label))
}

# --- Event logs & bug reports (logcat / dmesg / bugreport) ---
function Get-LogDirectory {
    # Keep using a log folder that already exists (ADB_Logi / ADB_Logs) so switching language does not split logs
    $root = Get-ResultsDirectory
    $dir = Join-Path $root (T "LogFolderName")
    if (Test-Path -LiteralPath $dir) { return $dir }
    foreach ($lang in 'PL', 'EN') {
        $other = Join-Path $root $script:Strings[$lang]["LogFolderName"]
        if (Test-Path -LiteralPath $other) { return $other }
    }
    New-Item -ItemType Directory -Path $dir -Force | Out-Null
    return $dir
}

function Get-SafeFileName([string]$name) {
    $clean = ($name -replace '[^a-zA-Z0-9._-]', '_').Trim('_')
    if (-not $clean) { return "Android" }
    return $clean
}

function Get-LogFilePath([string]$prefix, [string]$extension = '.txt') {
    return (Join-Path (Get-LogDirectory) ("${prefix}_$(Get-SafeFileName $script:ActiveModel)_" + (Get-Date).ToString("yyyy-MM-dd_HH-mm-ss") + $extension))
}

function Format-FileSize([long]$bytes) {
    if ($bytes -ge 1MB) { return ("{0:N2} MB" -f ($bytes / 1MB)) }
    if ($bytes -ge 1KB) { return ("{0:N1} KB" -f ($bytes / 1KB)) }
    return "$bytes B"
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
        "$(T 'HdrDate'): $now",
        "$(T 'HdrDevice'): $mfr $mod ($dev)",
        "$(T 'HdrSerial'): $serial",
        "$(T 'HdrAndroid'): $rel (API $sdk)",
        "$(T 'HdrSecPatch'): $sec",
        "$(T 'HdrBuild'): $bld",
        "$(T 'HdrFingerprint'): $fpr",
        "$(T 'HdrKernel'): $krn",
        "================================================================",
        ""
    )
    return ($lines -join "`r`n")
}

function Show-SavedLogInExplorer([string]$filePath) {
    try { Start-Process "explorer.exe" -ArgumentList "/select,`"$filePath`"" } catch { Write-AppLog 'Open folder' $_ }
}

function Complete-LogSave([string]$title, [string]$file, [string]$text) {
    # Writes the log, puts it in the job history and shows it in its folder.
    [System.IO.File]::WriteAllText($file, $text, (New-Object System.Text.UTF8Encoding($false)))
    $size = Format-FileSize ([IO.FileInfo]::new($file).Length)
    Complete-Job $title (T "LogcatSavedBody" @((Split-Path $file -Leaf), $size, (Split-Path (Split-Path $file -Parent) -Leaf))) 'ok' $file
    Show-SavedLogInExplorer $file
}

function Read-LogcatText([string]$serial, [bool]$errorsOnly) {
    # The second command is for older phones that do not know all the buffers.
    $commands = if ($errorsOnly) { @('logcat -b main -b system -b crash -d -v threadtime *:E', 'logcat -d -v threadtime *:E') }
        else { @('logcat -b all -d -v threadtime', 'logcat -d -v threadtime') }
    foreach ($c in $commands) {
        $res = Invoke-AdbUtf8 "-s `"$serial`" $c" 25000
        if ($res.TimedOut) { throw (T "LogcatTimeout") }
        if ($res.Cancelled) { throw (T 'OperationStopped') }
        if ($res.Success -or $res.Output) { return $res.Output }
    }
    throw (Format-ShortText $res.Error)
}

function Save-LogcatSnapshot([bool]$errorsOnly = $false) {
    $serial = Get-RequiredSerial (T "LogcatTitle")
    if (-not $serial) { return }
    try {
        $file = Get-LogFilePath $(if ($errorsOnly) { T "LogcatPrefixErr" } else { "Logcat" })
        $text = Invoke-NamedOperation (T "LogcatFetching") {
            $header = Get-DeviceLogHeader $serial $(if ($errorsOnly) { T "LogcatLblErr" } else { T "LogcatLblAll" })
            $body = Read-LogcatText $serial $errorsOnly
            $header + $(if ($body) { $body } else { T "LogcatEmpty" })
        }
        Complete-LogSave (T "LogcatSavedTitle") $file $text
    } catch {
        Write-AppLog 'Save logcat' $_
        Complete-Job (T "LogcatErrTitle") $_.Exception.Message 'error'
    }
}

# --- Live log written to a file until the user stops it ---
function Toggle-LiveLogcat {
    if ($script:LogcatProcess) { Stop-LiveLogcat $false; return }
    $serial = Get-RequiredSerial (T "LiveLogTitle")
    if (-not $serial) { return }
    try {
        $header = Get-DeviceLogHeader $serial (T 'LiveLogHdr')
        if ($serial -cne $script:ActiveSerial -or $script:UiCancelled) { return }
        Start-LiveSegment $serial $header
        Show-Balloon (T "LiveLogStartedTitle") (T "LiveLogStartedBody") ([System.Windows.Forms.ToolTipIcon]::Info)
    } catch {
        Write-AppLog 'Live log' $_
        Show-Balloon (T "LiveLogErrTitle") $_.Exception.Message ([System.Windows.Forms.ToolTipIcon]::Error)
    }
}

function Start-LiveSegment([string]$serial, [string]$header) {
    $id = [guid]::NewGuid().ToString('N')
    $final = Get-LogFilePath "Logcat_Live_$($id.Substring(0,8))"
    $raw = "$final.raw"
    $err = "$final.err"
    [IO.File]::WriteAllText("$raw.info", $header)
    $script:LogcatSerial = $serial
    $script:LogcatProcess    = Start-Process -FilePath $script:AdbPath -ArgumentList "-s `"$serial`" logcat -T 1 -v threadtime" -RedirectStandardOutput $raw -RedirectStandardError $err -WindowStyle Hidden -PassThru
    $script:LogcatRawFile    = $raw
    $script:LogcatErrFile    = $err
    $script:LogcatFinalFile  = $final
    $script:LogcatHeaderText = $header
    $script:LogcatStarted    = Get-Date
}

function Join-LogFile([string]$rawFile, [string]$headerText, [string]$finalFile) {
    # Header + raw data into a .part file; the final name appears only when the size is right.
    if (-not $rawFile -or -not [IO.File]::Exists($rawFile) -or [IO.FileInfo]::new($rawFile).Length -eq 0) { throw (T 'NotVerified') }
    $part = "$finalFile.$([guid]::NewGuid().ToString('N')).part"
    $header = (New-Object System.Text.UTF8Encoding($false)).GetBytes([string]$headerText)
    try {
        $out = [IO.File]::Open($part, [IO.FileMode]::CreateNew)
        try {
            $out.Write($header, 0, $header.Length)
            $in = [IO.File]::OpenRead($rawFile)
            try { $in.CopyTo($out) } finally { $in.Dispose() }
        } finally { $out.Dispose() }
        if ([IO.FileInfo]::new($part).Length -ne [IO.FileInfo]::new($rawFile).Length + $header.Length) { throw (T 'NotVerified') }
        [IO.File]::Move($part, $finalFile)
    } finally { Remove-FileQuiet @($part) }
}

function Complete-LiveSegment($ctx, [bool]$saved) {
    if (-not $saved -or -not [IO.File]::Exists($ctx.Final)) {
        Complete-Job (T 'LiveLogSaveErrTitle') (T 'RecoveryLog' @($ctx.Raw)) 'error' $ctx.Raw $ctx.Serial
        return
    }
    Remove-FileQuiet @($ctx.Raw, "$($ctx.Raw).info")
    $body = @((Split-Path $ctx.Final -Leaf), (Format-FileSize ([IO.FileInfo]::new($ctx.Final).Length)), (Split-Path (Split-Path $ctx.Final -Parent) -Leaf))
    if ($ctx.Rotate) { Add-JobResult (T 'LogcatSavedBody' $body) 'ok' $ctx.Final $ctx.Serial; return }
    if ($ctx.Auto) { Complete-Job (T 'LiveLogStoppedTitle') (T 'LiveLogStoppedBody' $body) 'warn' $ctx.Final $ctx.Serial; return }
    Complete-Job (T 'LiveLogSavedTitle') (T 'LogcatSavedBody' $body) 'ok' $ctx.Final $ctx.Serial
    Show-SavedLogInExplorer $ctx.Final
}

function Stop-LiveLogcat([bool]$autoStopped = $false, [bool]$rotate = $false) {
    $ctx = @{ Raw = $script:LogcatRawFile; Final = $script:LogcatFinalFile; Header = $script:LogcatHeaderText
              Serial = $script:LogcatSerial; Auto = $autoStopped; Rotate = $rotate; Failure = (T 'NotVerified') }
    $errFile = $script:LogcatErrFile
    Stop-ToolProcess $script:LogcatProcess
    foreach ($name in 'Process','RawFile','ErrFile','FinalFile','HeaderText','Started','Serial') { Set-Variable -Name "Logcat$name" -Value $null -Scope Script }
    Remove-FileQuiet @($errFile)
    if ($script:SessionEnding -or $script:ExitRequested) {
        # The raw log and its header already live together in the selected results directory.
        Write-AppLog "Live log retained: $($ctx.Raw)"
        return
    }
    if (-not $ctx.Final -or -not [IO.Directory]::Exists([IO.Path]::GetDirectoryName($ctx.Final))) {
        Complete-LiveSegment $ctx $false
        return
    }
    $code = 'param($data) function T { $data.Failure } function Remove-FileQuiet($paths) { foreach ($p in $paths) { [IO.File]::Delete($p) } } ' +
        'function Join-LogFile {' + (Get-Item function:Join-LogFile).Definition + '}; Join-LogFile $data.Raw $data.Header $data.Final; "saved"'
    if (-not (Start-ScriptAsync "log-save:$($ctx.Raw)" $code 120000 {
        param($reply, $ctx)
        Complete-LiveSegment $ctx ($reply.Success -and $reply.Items -contains 'saved')
    } $ctx $ctx)) { Complete-LiveSegment $ctx $false }
    if ($rotate -and $script:ActiveSerial -ceq $ctx.Serial) { Start-LiveSegment $ctx.Serial $ctx.Header }
}

# --- Kernel log and the full bug report ---
function Read-DmesgText([string]$serial) {
    # Empty when Android refuses: usually only a rooted phone gives this log.
    # A real log is long and may contain the same words, so only errors and very short answers are searched.
    $refused = 'Operation not permitted|Permission denied|klogctl|not found|inaccessible'
    foreach ($c in 'shell dmesg', 'shell "su -c dmesg"') {
        $res = Invoke-AdbUtf8 "-s `"$serial`" $c" 15000
        $out = [string]$res.Output
        $answer = [string]$res.Error + $(if ($out.Length -lt 400) { " $out" })
        if ($out.Trim() -and $answer -notmatch $refused) { return $out }
    }
    return ''
}

function Save-DmesgLog {
    $serial = Get-RequiredSerial (T "DmesgTitle")
    if (-not $serial) { return }
    try {
        $text = Invoke-NamedOperation (T "DmesgFetching") { Read-DmesgText $serial }
        if (-not $text) { Complete-Job (T "DmesgDeniedTitle") (T "DmesgDeniedBody") 'warn'; return }
        Complete-LogSave (T "DmesgSavedTitle") (Get-LogFilePath 'Dmesg') ((Get-DeviceLogHeader $serial (T "DmesgHdr")) + $text)
    } catch {
        Write-AppLog 'Save dmesg' $_
        Complete-Job (T "DmesgErrTitle") $_.Exception.Message 'error'
    }
}

function Start-Bugreport {
    if (@($script:ToolRuns | Where-Object { $_.Kind -eq 'bugreport' }).Count) { Show-Balloon (T "BugTitle") (T "BugBusyBody") ([System.Windows.Forms.ToolTipIcon]::Info); return }
    $serial = Get-RequiredSerial (T "BugTitle")
    if (-not $serial) { return }
    try {
        $zip = Get-LogFilePath 'Bugreport' '.zip'
        [void](Start-ToolRun 'bugreport' $script:AdbPath "-s `"$serial`" bugreport `"$zip`"" @{ Serial = $serial; File = $zip; Name = $script:ActiveModel })
        Show-Balloon (T "BugStartTitle") (T "BugStartBody") ([System.Windows.Forms.ToolTipIcon]::Info)
    } catch {
        Write-AppLog 'Bug report' $_
        Show-Balloon (T "BugErrTitle") $_.Exception.Message ([System.Windows.Forms.ToolTipIcon]::Error)
    }
}

function Complete-Bugreport($run) {
    $size = if ([IO.File]::Exists($run.File)) { [IO.FileInfo]::new($run.File).Length } else { 0 }
    if (-not $run.Cancelled -and $run.ExitCode -eq 0 -and $size -gt 1024) {
        Complete-Job (T "BugReadyTitle") (T "BugReadyBody" @((Split-Path $run.File -Leaf), (Format-FileSize $size), (Split-Path (Split-Path $run.File -Parent) -Leaf))) 'ok' $run.File
        Show-SavedLogInExplorer $run.File
        return
    }
    Remove-FileQuiet @($run.File)
    if ($run.Cancelled) { Complete-Job (T 'JobStopped' @((Get-JobName 'bugreport'))) $run.Name 'stopped'; return }
    $why = Get-LastLine $run.ErrText
    Complete-Job (T "BugFailTitle") $(if ($why) { $why } else { T "BugFailDefault" }) 'error'
}

function Check-BackgroundLogs {
    # Live log and phone recording may end by themselves (phone unplugged, time limit).
    if ($script:LogcatProcess -and $script:LogcatProcess.HasExited) { Stop-LiveLogcat $true }
    elseif ($script:LogcatProcess -and $script:LogcatRawFile -and [IO.File]::Exists($script:LogcatRawFile) -and
            [IO.FileInfo]::new($script:LogcatRawFile).Length -ge 64MB -and -not (Test-AsyncPending 'log-save:*')) {
        Stop-LiveLogcat $false $true
    }
    if ($script:ScreenRecProcess -and $script:ScreenRecProcess.HasExited) { Stop-ScreenRecord $true }
}

function Open-LogsFolder {
    try { Start-Process "explorer.exe" -ArgumentList "`"$(Get-LogDirectory)`"" }
    catch {
        Write-AppLog 'Open log folder' $_
        Show-Balloon (T "LogDirErrTitle") $_.Exception.Message ([System.Windows.Forms.ToolTipIcon]::Error)
    }
}

# --- External programs: short questions (version, APK data) and long runs (scrcpy, ffmpeg, bug report) ---
function New-ToolStartInfo([string]$exe, [string]$arguments, [string]$workDir = "", [bool]$capture = $true) {
    $psi = New-Object System.Diagnostics.ProcessStartInfo
    $psi.FileName = $exe
    $psi.Arguments = $arguments
    $psi.UseShellExecute = $false
    $psi.CreateNoWindow = $true
    $psi.WorkingDirectory = if ($workDir) { $workDir } else { Split-Path -Parent $exe }
    if ($capture) {
        $psi.RedirectStandardOutput = $true
        $psi.RedirectStandardError = $true
        $psi.StandardOutputEncoding = [System.Text.Encoding]::UTF8
        $psi.StandardErrorEncoding = [System.Text.Encoding]::UTF8
    }
    # scrcpy and gnirehtet must use the same adb server as this program.
    if ($script:AdbPath) { $psi.EnvironmentVariables["ADB"] = $script:AdbPath }
    return $psi
}

function Invoke-ToolCapture([string]$exe, [string]$arguments, [int]$timeoutMs = 15000, [string]$workDir = "") {
    $res = @{ ExitCode = $null; Text = ""; TimedOut = $false; Cancelled = $false }
    $p = $null
    try {
        $p = [System.Diagnostics.Process]::Start((New-ToolStartInfo $exe $arguments $workDir))
        $outTask = $p.StandardOutput.ReadToEndAsync()
        $errTask = $p.StandardError.ReadToEndAsync()
        if (Wait-UiOperation $p $timeoutMs -Process) { $res.ExitCode = $p.ExitCode }
        else {
            $res.Cancelled = $script:UiCancelled
            $res.TimedOut = -not $res.Cancelled
            try { $p.Kill() } catch { Write-AppLog "Stop $exe" $_ }
        }
        $res.Text = ((Get-TaskText $outTask 2000) + "`n" + (Get-TaskText $errTask 1000)).Trim()
    } catch {
        $res.Text = $_.Exception.Message
        Write-AppLog "Invoke-ToolCapture $exe" $_
    } finally { if ($p) { $p.Dispose() } }
    return $res
}

function Start-HiddenTool([string]$exe, [string]$arguments, [string]$workDir = "") {
    return [System.Diagnostics.Process]::Start((New-ToolStartInfo $exe $arguments $workDir $false))
}

function Stop-ToolProcess($p) {
    if (-not $p) { return }
    try { if (-not $p.HasExited) { $p.Kill(); if (-not $script:SessionEnding) { [void]$p.WaitForExit(3000) } } } catch { Write-AppLog 'Stop program' $_ }
    $p.Dispose()
}

# Drain both streams continuously without keeping hours of diagnostic output in memory.
# A job object is used only for converters. Never attach a shared adb server to this job.
function Initialize-ToolRuntime {
    if ('AdbMonitor.ToolRuntime' -as [type]) { return }
    Add-Type -TypeDefinition @'
using System;
using System.IO;
using System.Text;
using System.Threading.Tasks;
using System.Runtime.InteropServices;
using Microsoft.Win32.SafeHandles;
namespace AdbMonitor {
    public static class ToolRuntime {
        public static async Task<string> Drain(StreamReader reader) {
            var tail = new StringBuilder(32768);
            var buffer = new char[4096];
            try {
                int n;
                while ((n = await reader.ReadAsync(buffer,0,buffer.Length).ConfigureAwait(false)) > 0) {
                    tail.Append(buffer,0,n);
                    if (tail.Length > 32768) tail.Remove(0,tail.Length - 32768);
                }
            } catch (IOException) {} catch (ObjectDisposedException) {}
            return tail.ToString();
        }
        [DllImport("kernel32.dll", CharSet=CharSet.Unicode)]
        static extern SafeFileHandle CreateJobObject(IntPtr attributes, string name);
        [DllImport("kernel32.dll")]
        static extern bool AssignProcessToJobObject(SafeFileHandle job, IntPtr process);
        [DllImport("kernel32.dll")]
        static extern bool TerminateJobObject(SafeFileHandle job, uint exitCode);
        public static SafeFileHandle Own(IntPtr process) {
            var job = CreateJobObject(IntPtr.Zero, null);
            if (!job.IsInvalid && AssignProcessToJobObject(job, process)) return job;
            job.Dispose();
            return null;
        }
        public static void Finish(SafeFileHandle job) {
            if (job != null && !job.IsClosed) { TerminateJobObject(job,1); job.Dispose(); }
        }
    }
}
'@
}

function Stop-OwnedChildren($run) {
    if ($run.Job) { [AdbMonitor.ToolRuntime]::Finish($run.Job); $run.Job = $null }
}

# A run is watched until it ends, so the user always learns the result or the reason of a failure.
# Kinds: mirror (scrcpy window), scrcpyrec (recording), convert (ffmpeg), bugreport.
function Start-ToolRun([string]$kind, [string]$exe, [string]$arguments, [hashtable]$info) {
    $run = @{
        Id = [guid]::NewGuid().ToString('N'); Kind = $kind; Name = ''; File = ''; Source = ''; Serial = ''
        HasWindow = $false; Started = Get-Date; Cancelled = $false; Killed = $false; KillAt = $null; ExitCode = $null; ErrText = ''
    }
    foreach ($k in $info.Keys) { $run[$k] = $info[$k] }
    Initialize-ToolRuntime
    $run.Proc = [System.Diagnostics.Process]::Start((New-ToolStartInfo $exe $arguments))
    try {
        if ($kind -eq 'convert' -and -not $run.Proc.HasExited) { $run.Job = [AdbMonitor.ToolRuntime]::Own($run.Proc.Handle) }
        $run.Out = [AdbMonitor.ToolRuntime]::Drain($run.Proc.StandardOutput)
        $run.Err = [AdbMonitor.ToolRuntime]::Drain($run.Proc.StandardError)
    } catch { Stop-OwnedChildren $run; Stop-ToolProcess $run.Proc; throw }
    $script:ToolRuns.Add($run)
    return $run
}

function Get-FinishedText($task) {
    try { if ($task.IsCompleted) { return [string]$task.Result } } catch { Write-AppLog 'Read program output' $_ }
    return ''
}

function Get-LastLine([string]$text) {
    $line = @(($text -split "`r?`n") | Where-Object { $_.Trim() }) | Select-Object -Last 1
    return (Format-ShortText ([string]$line))
}

function Stop-ToolRun($run) {
    # A window is asked to close first, so an MP4 file gets its ending; after a few seconds the program is ended.
    $run.Cancelled = $true
    try {
        if ($run.HasWindow -and $run.Proc.CloseMainWindow()) { $run.KillAt = (Get-Date).AddSeconds($(if ($run.Kind -eq 'scrcpyrec') { 10 } else { 3 })) }
        elseif ($run.Job) { Stop-OwnedChildren $run }
        else { $run.Proc.Kill() }
    } catch { Write-AppLog 'Stop program' $_ }
}

function Update-ToolRuns {
    foreach ($run in $script:ToolRuns.ToArray()) {
        if (-not $run.Proc.HasExited) {
            if ($run.KillAt -and (Get-Date) -ge $run.KillAt) { $run.KillAt = $null; $run.Killed = $true; try { $run.Proc.Kill() } catch { Write-AppLog 'Stop program' $_ } }
            continue
        }
        Stop-OwnedChildren $run
        if (-not $run.Err.IsCompleted -or -not $run.Out.IsCompleted) {
            if (-not $run.DrainUntil) { $run.DrainUntil = (Get-Date).AddSeconds(2) }
            if ((Get-Date) -lt $run.DrainUntil) { continue }
        }
        [void]$script:ToolRuns.Remove($run)
        $run.ExitCode = $run.Proc.ExitCode
        $run.ErrText = Get-FinishedText $run.Err
        $run.OutText = Get-FinishedText $run.Out
        $run.Proc.Dispose()
        $previous = $script:JobSerial
        $script:JobSerial = $run.Serial
        try {
            switch ($run.Kind) {
            'mirror'    { Complete-MirrorRun $run }
            'scrcpyrec' { Complete-ScrcpyRecording $run }
            'convert'   { Complete-Conversion $run }
            'bugreport' { Complete-Bugreport $run }
            }
        } finally { $script:JobSerial = $previous }
    }
}

function Stop-AllToolRuns {
    # On exit. Recordings are kept; unfinished conversions and reports are deleted.
    foreach ($run in $script:ToolRuns.ToArray()) {
        # A plain mirror was launched for independent interactive use. Leave its window open.
        if ($run.Kind -eq 'mirror') { $run.Proc.Dispose(); continue }
        Stop-ToolRun $run
        if ($run.KillAt) { [void]$run.Proc.WaitForExit([Math]::Max(0, [int]($run.KillAt - (Get-Date)).TotalMilliseconds)) }
        Stop-OwnedChildren $run
        Stop-ToolProcess $run.Proc
        if ($run.Kind -in 'convert', 'bugreport') { Remove-FileQuiet @($run.File) }
    }
    $script:ToolRuns.Clear()
}

# --- Optional tools: aapt2, bundletool (+ Java), gnirehtet ---
function Find-OptionalTool([string]$configFile, [string[]]$candidates, [string]$cmdName) {
    if ($configFile -and (Test-Path -LiteralPath $configFile)) {
        $saved = ([string](Get-Content -LiteralPath $configFile -First 1 -Encoding UTF8)).Trim()
        if ($saved) {
            if (-not [System.IO.Path]::IsPathRooted($saved)) { $saved = Join-Path $PSScriptRoot $saved }
            if (Test-Path -LiteralPath $saved) { return $saved }
        }
    }
    foreach ($c in $candidates) {
        if ($c -and (Test-Path -LiteralPath $c)) { return $c }
    }
    if ($cmdName) {
        $cmd = Get-Command $cmdName -CommandType Application -ErrorAction SilentlyContinue | Select-Object -First 1
        if ($cmd) { return $cmd.Source }
    }
    return $null
}

function Get-SdkBuildToolsDirs {
    $dirs = @()
    foreach ($sr in @($env:ANDROID_HOME, $env:ANDROID_SDK_ROOT, (Join-Path $env:LOCALAPPDATA "Android\Sdk"))) {
        if (-not $sr) { continue }
        $bt = Join-Path $sr "build-tools"
        if (Test-Path -LiteralPath $bt) {
            $dirs += @(Get-ChildItem -LiteralPath $bt -Directory -ErrorAction SilentlyContinue | Sort-Object {
                try { ConvertTo-Version4 ($_.Name -replace '[^0-9.].*$', '') } catch { [version]"0.0.0.0" }
            } -Descending | ForEach-Object { $_.FullName })
        }
    }
    return $dirs
}

function Find-Aapt2 {
    if ($script:Aapt2Path -and (Test-Path -LiteralPath $script:Aapt2Path)) { return $true }
    $cands = @((Join-Path $PSScriptRoot "tools\aapt2\aapt2.exe"), (Join-Path $PSScriptRoot "tools\aapt2.exe"))
    foreach ($d in (Get-SdkBuildToolsDirs)) { $cands += (Join-Path $d "aapt2.exe") }
    $script:Aapt2Path = Find-OptionalTool $script:Aapt2ConfigFile $cands "aapt2"
    return [bool]$script:Aapt2Path
}

function Find-Bundletool {
    if ($script:BundletoolPath -and (Test-Path -LiteralPath $script:BundletoolPath)) { return $true }
    $cands = @()
    foreach ($dir in @((Join-Path $PSScriptRoot "tools\bundletool"), (Join-Path $PSScriptRoot "tools"))) {
        if (Test-Path -LiteralPath $dir) {
            $cands += @(Get-ChildItem -LiteralPath $dir -Filter "bundletool*.jar" -File -ErrorAction SilentlyContinue | Sort-Object LastWriteTime -Descending | ForEach-Object { $_.FullName })
        }
    }
    $script:BundletoolPath = Find-OptionalTool $script:BundletoolConfigFile $cands ""
    return [bool]$script:BundletoolPath
}

function Find-Java {
    if ($script:JavaPath -and (Test-Path -LiteralPath $script:JavaPath)) { return $true }
    $cands = @(
        (Join-Path $PSScriptRoot "tools\jre\bin\java.exe"),
        (Join-Path $PSScriptRoot "tools\java\bin\java.exe")
    )
    if ($env:JAVA_HOME) { $cands += (Join-Path $env:JAVA_HOME "bin\java.exe") }
    if ($env:ProgramFiles) { $cands += (Join-Path $env:ProgramFiles "Android\Android Studio\jbr\bin\java.exe") }
    $script:JavaPath = Find-OptionalTool "" $cands "java"
    return [bool]$script:JavaPath
}

function Find-Gnirehtet {
    if ($script:GnirehtetPath -and (Test-Path -LiteralPath $script:GnirehtetPath)) { return $true }
    $cands = @(
        (Join-Path $PSScriptRoot "tools\gnirehtet\gnirehtet.exe"),
        (Join-Path $PSScriptRoot "tools\gnirehtet.exe"),
        (Join-Path $env:USERPROFILE "Downloads\gnirehtet-rust-win64\gnirehtet.exe")
    )
    $script:GnirehtetPath = Find-OptionalTool $script:GnirehtetConfigFile $cands "gnirehtet"
    return [bool]$script:GnirehtetPath
}

# --- Diagnostics report (versions, paths, devices, config without secrets, recent log) ---
function Get-ToolVersion([string]$path) {
    if (-not $path -or -not [IO.File]::Exists($path)) { return 'missing' }
    $meta = [Diagnostics.FileVersionInfo]::GetVersionInfo($path)
    if ($meta.FileMajorPart) { return "$($meta.FileMajorPart).$($meta.FileMinorPart).$($meta.FileBuildPart)" }
    return 'detected'
}

function Get-ShareableDiagnostics {
    # Only fields from this list, so the text can be posted publicly: no serial numbers, addresses, paths or names.
    $on = { param($v) if ($v) { 'yes' } else { 'no' } }
    $lines = @(
        "ADB Monitor $($script:AppVersion)",
        "Windows $([Environment]::OSVersion.Version) / PowerShell $($PSVersionTable.PSVersion)",
        "Installed=$(& $on (-not $script:IsPortable)) Language=$($script:Lang) Scale=$([int]((Get-UiScale) * 100))%",
        "ProgramFolderWritable=$(& $on (Test-DirectoryWritable $PSScriptRoot)) SettingsWritable=$(& $on (Test-DirectoryWritable $script:AppDataDir))",
        "AdbState=$($script:LastState) LastRead=$($script:LastProbeResult) Failures=$($script:ProbeFailures) Restarts=$($script:AdbRestarts) Tracker=$(& $on $script:TrackerProc)",
        "ChargeLimit=$($script:ChargeLimit) RootCutoff=$(& $on $script:AutoChargeCutoff) Plug=$($script:PlugType) Toasts=$(& $on $script:UseToasts) CrashWatch=$(& $on $script:CrashWatchEnabled)"
    )
    foreach ($tool in 'Adb', 'Scrcpy', 'Ffmpeg', 'Aapt2', 'Bundletool', 'Java', 'Gnirehtet') {
        $lines += "$tool = $(Get-ToolVersion ([string](Get-Variable -Name ($tool + 'Path') -Scope Script -ValueOnly -ErrorAction SilentlyContinue)))"
    }
    $index = 0
    foreach ($d in @($script:ConnectedDevices)) { $index++; $lines += "Device $index ($(if ($d.Type -eq 'USB') { 'USB' } else { 'Wi-Fi' }))" }
    if ($script:DeviceCaps) { $lines += "Active device: Android $($script:DeviceCaps.Release) (API $($script:DeviceCaps.Sdk)), $($script:DeviceCaps.Manufacturer)" }
    $lines += "Last errors: $(@($script:RecentErrors).Count)"
    foreach ($e in @($script:RecentErrors)) { $lines += "  $e" }
    return (($lines -join "`r`n") + "`r`n")
}

function Save-Diagnostics {
    try {
        $content = Get-ShareableDiagnostics
        if (-not (Confirm-SafeAction ($content + "`r`n" + (T 'SaveReport')) (T 'DiagTitle'))) { return }
        $file = Join-Path (Get-LogDirectory) ("Diagnostics_ADBMonitor_" + (Get-Date).ToString("yyyy-MM-dd_HH-mm-ss-fff") + ".txt")
        Write-AtomicText $file $content
        Complete-Job (T "DiagTitle") (T "DiagSaved" @((Split-Path $file -Leaf))) 'ok' $file
        Show-SavedLogInExplorer $file
    } catch {
        Write-AppLog "Save-Diagnostics" $_
        Show-Balloon (T "DiagTitle") $_.Exception.Message ([System.Windows.Forms.ToolTipIcon]::Error)
    }
}

# --- Event-driven device detection: "adb track-devices" instead of blind 3 s polling ---
function Stop-DeviceTracker {
    $p = $script:TrackerProc
    $script:TrackerProc = $null
    Stop-ToolProcess $p
    Remove-FileQuiet @($script:TrackerOut, $script:TrackerErr)
    $script:TrackerOut = $null
    $script:TrackerErr = $null
    $script:TrackerProven = $false
}

function Start-DeviceTracker {
    if ((Test-MonitorPaused) -or -not $script:AdbPath -or -not [IO.File]::Exists($script:AdbPath) -or $script:ProbeFailures) { return }
    if ($script:TrackerProc -and -not $script:TrackerProc.HasExited) { return }
    if (((Get-Date) - $script:TrackerLastStart).TotalSeconds -lt 10) { return }
    Stop-DeviceTracker
    $script:TrackerLastStart = Get-Date
    try {
        $id = [guid]::NewGuid().ToString("N")
        $script:TrackerOut = Join-Path $env:TEMP "adb_monitor_track_$id.out"
        $script:TrackerErr = Join-Path $env:TEMP "adb_monitor_track_$id.err"
        $script:TrackerLen = -1
        $script:TrackerProc = Start-Process -FilePath $script:AdbPath -ArgumentList "track-devices" -RedirectStandardOutput $script:TrackerOut -RedirectStandardError $script:TrackerErr -WindowStyle Hidden -PassThru
        if ($script:TrackerProc) { $null = $script:TrackerProc.Handle }
    } catch {
        Write-AppLog "Start-DeviceTracker" $_
        $script:TrackerProc = $null
    }
}

function Get-TrackerLength {
    # adb prints the current list right away: output proves that the tracker really works.
    if (-not $script:TrackerProc -or $script:TrackerProc.HasExited -or -not $script:TrackerOut) { return -1 }
    $info = [IO.FileInfo]::new($script:TrackerOut)
    if (-not $info.Exists) { return -1 }
    if ($info.Length -gt 0) { $script:TrackerProven = $true }
    return $info.Length
}

function Update-DeviceTracker {
    if (Test-MonitorPaused) { return }
    if (-not $script:TrackerProc -or $script:TrackerProc.HasExited) { $script:TrackerProven = $false; Start-DeviceTracker }
    $len = Get-TrackerLength
    # With working notifications the list is read only as a safety net; after a failure every 3 seconds.
    if ($timer) {
        $wanted = if ($script:TrackerProven -and -not $script:ProbeFailures) { 10000 } else { 3000 }
        if ($timer.Interval -ne $wanted) { $timer.Interval = $wanted }
    }
    if ($len -lt 0 -or $len -eq $script:TrackerLen) { return }
    $first = ($script:TrackerLen -lt 0)
    $script:TrackerLen = $len
    if (-not $first) { Request-StatusRefresh $false }
}

# --- APK / split APK / APKS / XAPK / APKM / AAB installation ---
function Get-PackageFileKind([string]$path) {
    $ext = [System.IO.Path]::GetExtension([string]$path).ToLowerInvariant()
    if ($ext -eq ".apk") { return "apk" }
    if ($ext -eq ".apks" -or $ext -eq ".xapk" -or $ext -eq ".apkm") { return "container" }
    if ($ext -eq ".aab") { return "aab" }
    return ""
}

function Test-SplitApkSet([string[]]$apkFiles) {
    # Several .apk files that look like parts of ONE app (base.apk + split_*.apk / config.*.apk)
    if (@($apkFiles).Count -lt 2) { return $false }
    foreach ($f in $apkFiles) {
        if ((Split-Path $f -Leaf) -match '(?i)^(base|split_.+|config\..+|.+\.config\..+)\.apk$') { return $true }
    }
    return $false
}

function Expand-ZipEntry($entry, [string]$target) {
    # Large packages take a while: the window keeps working and shows "Stop".
    $from = $entry.Open()
    $to = $null
    try {
        $to = [IO.File]::Open($target, 'CreateNew')
        $copy = $from.CopyToAsync($to)
        if (-not (Wait-UiOperation $copy 1800000 (T 'WaitUnpack'))) { throw (T 'OperationStopped') }
        if ($copy.IsFaulted) { throw $copy.Exception.GetBaseException().Message }
    } finally {
        if ($to) { $to.Dispose() }
        $from.Dispose()
    }
}

function Expand-ApkContainer([string]$path) {
    Add-Type -AssemblyName System.IO.Compression.FileSystem
    $dir = Join-Path $env:TEMP ("adb_monitor_apks_" + [guid]::NewGuid().ToString("N"))
    New-Item -ItemType Directory -Path $dir -Force | Out-Null
    $apks = New-Object System.Collections.Generic.List[string]
    $obbs = New-Object System.Collections.Generic.List[object]
    $hasToc = $false
    $zip = $null
    $complete = $false
    $names = @{}
    [long]$total = 0
    try {
        $zip = [System.IO.Compression.ZipFile]::OpenRead($path)
        if ($zip.Entries.Count -gt 4096) { throw (T 'ArchiveLimit') }
        foreach ($e in $zip.Entries) {
            if (-not $e.Name) { continue }
            if ($e.FullName -ieq "toc.pb") { $hasToc = $true; continue }
            $isApk = ($e.Name -match '(?i)\.apk$')
            $obbPkg = $null
            if ($e.FullName -match '(?i)(?:^|/)Android/obb/([A-Za-z0-9_.]+)/([A-Za-z0-9_.-]+\.obb)$') { $obbPkg = $matches[1] }
            if (-not $isApk -and -not $obbPkg) { continue }
            # Zip-slip safe: every entry is flattened to one file name inside our own temp folder
            $safe = ($e.FullName -replace '[\\/:*?"<>|]', '_')
            $total += $e.Length
            if ($names.ContainsKey($safe) -or $total -gt 8GB -or $safe.Length -gt 180) { throw (T 'ArchiveLimit') }
            $names[$safe] = $true
            $dst = Join-Path $dir $safe
            Expand-ZipEntry $e $dst
            if ($isApk) { $apks.Add($dst) } else { $obbs.Add(@{ Local = $dst; Pkg = $obbPkg; Name = $e.Name }) }
        }
        $complete = $true
    } finally {
        if ($zip) { $zip.Dispose() }
        if (-not $complete) { Remove-TempDirSafe $dir }
    }
    return @{ Dir = $dir; Apks = $apks.ToArray(); Obbs = $obbs.ToArray(); HasToc = $hasToc }
}

function ConvertFrom-AaptBadging([string]$text) {
    $info = @{ Package = ""; VersionName = ""; VersionCode = ""; Label = ""; MinSdk = ""; TargetSdk = ""; Icon = ""; Permissions = @(); Abis = "" }
    $iconDensity = -1
    $altLabel = ""
    foreach ($raw in ([string]$text -split "`r?`n")) {
        $ln = $raw.Trim()
        if ($ln -match "^package: name='([^']*)'") {
            # The name goes into a command for the phone, so it has to be a real package name.
            $info.Package = if ($matches[1] -match '^[A-Za-z0-9_.]+$') { $matches[0] } else { '' }
            if ($ln -match "versionCode='([^']*)'") { $info.VersionCode = $matches[1] }
            if ($ln -match "versionName='([^']*)'") { $info.VersionName = $matches[1] }
        } elseif ($ln -match "^(?:minSdkVersion|sdkVersion):'([^']*)'") {
            $info.MinSdk = $matches[1]
        } elseif ($ln -match "^targetSdkVersion:'([^']*)'") {
            $info.TargetSdk = $matches[1]
        } elseif ($ln -match "^application-label:'([^']*)'") {
            $info.Label = $matches[1]
        } elseif ($ln -match "^application-label-[A-Za-z_-]+:'([^']*)'") {
            if (-not $altLabel) { $altLabel = $matches[1] }
        } elseif ($ln -match "^application-icon-(\d+):'([^']*)'") {
            $d = [int]$matches[1]
            if ($d -gt $iconDensity) { $iconDensity = $d; $info.Icon = $matches[2] }
        } elseif ($ln -match "^application: label='([^']*)' icon='([^']*)'") {
            if (-not $info.Label) { $info.Label = $matches[1] }
            if (-not $info.Icon) { $info.Icon = $matches[2] }
        } elseif ($ln -match "^uses-permission(?:-sdk-23)?: name='([^']*)'") {
            if ($info.Permissions -notcontains $matches[1]) { $info.Permissions += $matches[1] }
        } elseif ($ln -match "^native-code: (.+)$") {
            $info.Abis = ($matches[1] -replace "'", "").Trim()
        }
    }
    if (-not $info.Label) { $info.Label = $altLabel }
    return $info
}

function Get-ApkInfo([string]$apk) {
    if (-not (Find-Aapt2)) { return $null }
    $r = Invoke-ToolCapture $script:Aapt2Path "dump badging `"$apk`"" 20000
    if ($r.TimedOut -or -not $r.Text) { return $null }
    $info = ConvertFrom-AaptBadging $r.Text
    if (-not $info.Package) { return $null }
    return $info
}

function Get-ApkIconImage([string]$apk, [string]$iconEntry) {
    if (-not $iconEntry -or $iconEntry -notmatch '(?i)\.png$') { return $null }
    try {
        Add-Type -AssemblyName System.IO.Compression.FileSystem
        $zip = [System.IO.Compression.ZipFile]::OpenRead($apk)
        try {
            $entry = $zip.GetEntry($iconEntry)
            if (-not $entry) { return $null }
            $s = $entry.Open()
            $ms = [IO.MemoryStream]::new()
            $img = $null
            try {
                if ($entry.Length -gt 4MB) { return $null }
                $s.CopyTo($ms)
                $ms.Position = 0
                $img = [Drawing.Image]::FromStream($ms)
                if ($img.Width -gt 2048 -or $img.Height -gt 2048) { return $null }
                return [Drawing.Bitmap]::new($img)
            } finally {
                if ($img) { $img.Dispose() }
                $ms.Dispose()
                $s.Dispose()
            }
        } finally {
            $zip.Dispose()
        }
    } catch {
        return $null
    }
}

# --- Question before an installation: first "will it work", then the details ---
$script:SensitivePermissions = @(
    @('CAMERA', 'PermCamera'), @('RECORD_AUDIO', 'PermMic'), @('LOCATION', 'PermLocation'), @('CONTACTS', 'PermContacts'),
    @('SMS|RECEIVE_MMS', 'PermSms'), @('CALL_LOG|CALL_PHONE|READ_PHONE', 'PermCalls'), @('CALENDAR', 'PermCalendar'),
    @('EXTERNAL_STORAGE|READ_MEDIA', 'PermFiles'), @('BIND_ACCESSIBILITY|SYSTEM_ALERT_WINDOW', 'PermOverlay')
)

function Get-SensitivePermissionNames([string[]]$permissions) {
    $names = @()
    foreach ($p in $script:SensitivePermissions) { if (@($permissions | Where-Object { $_ -match "($($p[0]))" }).Count) { $names += T $p[1] } }
    return $names
}

function ConvertFrom-InstalledApp([string]$text) {
    # Reply of: getprop ro.product.cpu.abilist; dumpsys package X | grep -m2 version
    $info = @{ Abis = @(); VersionName = ''; VersionCode = 0L }
    if ($text -match '(?m)^ABI=(\S+)') { $info.Abis = $matches[1].Split(',') }
    if ($text -match 'versionCode=(\d+)') { $info.VersionCode = [long]$matches[1] }
    if ($text -match 'versionName=(\S+)') { $info.VersionName = $matches[1] }
    return $info
}

function Get-ApkVerdict($info, [int]$deviceSdk, $installed) {
    # Lines for the window: Kind Success/Warning/Danger. A Danger line blocks the installation.
    $lines = @()
    $minSdk = 0
    [void][int]::TryParse([string]$info.MinSdk, [ref]$minSdk)
    $apkAbis = @([string]$info.Abis -split '\s+' | Where-Object { $_ })
    $wrongAbi = ($installed -and $installed.Abis.Count -and $apkAbis.Count -and -not @($apkAbis | Where-Object { $installed.Abis -contains $_ }).Count)
    if ($deviceSdk -gt 0 -and $minSdk -gt $deviceSdk) { $lines += @{ Kind = 'Danger'; Text = (T "ApkInfoTooNew" @($minSdk, $deviceSdk)) } }
    elseif ($wrongAbi) { $lines += @{ Kind = 'Danger'; Text = (T 'ApkWrongAbi' @(($apkAbis -join ', '), ($installed.Abis -join ', '))) } }
    elseif ($deviceSdk -gt 0 -and $installed -and $minSdk -gt 0 -and (-not $apkAbis.Count -or $installed.Abis.Count)) { $lines += @{ Kind = 'Success'; Text = (T 'ApkCompatible') } }
    else { $lines += @{ Kind = 'Warning'; Text = (T 'ApkCompatUnknown') } }
    if (-not $installed) { return $lines }
    if ($installed.VersionCode -eq 0) {
        if ($installed.Absent) { $lines += @{ Kind = 'Success'; Text = (T 'ApkNewInstall') } }
        else { $lines += @{ Kind = 'Warning'; Text = (T 'NotVerified') } }
        return $lines
    }
    $code = 0L
    [void][long]::TryParse([string]$info.VersionCode, [ref]$code)
    $versions = @($installed.VersionName, $info.VersionName)
    if ($code -lt $installed.VersionCode) { $lines += @{ Kind = 'Warning'; Text = (T 'ApkOlder' $versions) } }
    elseif ($code -eq $installed.VersionCode) { $lines += @{ Kind = 'Success'; Text = (T 'ApkSame' @($info.VersionName)) } }
    else { $lines += @{ Kind = 'Success'; Text = (T 'ApkUpdate' $versions) } }
    return $lines
}

function Update-ApkVerdict($ui, $installed) {
    $marks = @{ Success = [string][char]0x2713; Warning = '!'; Danger = [string][char]0x00D7 }
    $lines = @(Get-ApkVerdict $ui.Info $ui.DeviceSdk $installed)
    for ($i = 0; $i -lt $ui.Lines.Count; $i++) {
        $has = ($i -lt $lines.Count)
        $ui.Lines[$i].Text = if ($has) { "$($marks[$lines[$i].Kind]) $($lines[$i].Text)" } else { '' }
        if ($has) { $ui.Lines[$i].ForeColor = (Get-AppTheme).Color[$lines[$i].Kind] }
    }
    $ui.Unverified = (-not $installed -or $lines[0].Kind -eq 'Warning' -or ($installed.VersionCode -eq 0 -and -not $installed.Absent))
    $ui.Install.Enabled = -not @($lines | Where-Object { $_.Kind -eq 'Danger' }).Count
}

function New-ApkConfirmForm([string]$apk, $info, [string]$displayName, [int]$partCount) {
    $caps = $script:DeviceCaps
    $android = if ($caps -and $caps.Sdk) { " (Android $($caps.Release))" } else { '' }
    $form = New-AppForm (T "ApkInfoTitle" @("$($script:ActiveModel)$android")) 560 0
    $pic = New-Object System.Windows.Forms.PictureBox
    $pic.Size = New-Object System.Drawing.Size(56, 56)
    $pic.SizeMode = 'Zoom'
    $pic.Image = Get-ApkIconImage $apk $info.Icon
    $name = if ($info.Label) { $info.Label } else { $displayName }
    $kind = [System.IO.Path]::GetExtension($displayName).TrimStart('.').ToUpper()
    $details = @($info.Package, (Format-FileSize ([IO.FileInfo]::new($apk).Length)))
    $details += if ($partCount -gt 1) { T 'ApkInfoParts' @($partCount) } elseif ($kind) { $kind } else { 'APK' }
    $ui = @{
        Form = $form; Info = $info; DeviceSdk = $(if ($caps) { [int]$caps.Sdk } else { 0 }); Icon = $pic
        Lines   = @((New-AppLabel ''), (New-AppLabel (T 'ApkChecking') 'Muted'))
        Install = New-AppButton (T "ApkInfoInstall") 'Primary'
    }
    $head = New-AppGrid @('68', '100%') 'Top'
    $title = New-AppGrid @('100%') 'Top'
    Add-GridRow $title @((New-AppLabel "$name $($info.VersionName)" 'Title'))
    Add-GridRow $title @((New-AppLabel ($details -join " $([char]0x00B7) ") 'Muted'))
    Add-GridRow $head @($pic, $title)
    $body = New-AppGrid @('100%', 'auto') 'Top'
    foreach ($l in $ui.Lines) { $l.MaximumSize = New-Object System.Drawing.Size(520, 0); Add-GridRow $body @($l) -Span 2 }
    $asks = @(Get-SensitivePermissionNames $info.Permissions)
    $permText = if ($asks.Count) { "! $(T 'ApkAsks' @($asks -join ', '))" } else { "$([char]0x2713) $(T 'ApkAsksNone')" }
    $perm = New-AppLabel $permText $(if ($asks.Count) { 'Warning' } else { 'Success' })
    $perm.MaximumSize = New-Object System.Drawing.Size(390, 0)
    $all = New-AppButton (T 'ApkAllPerms' @(@($info.Permissions).Count))
    $all.Add_Click({ param($s, $e) Show-ReportDialog (T 'PermTitle') ((@($s.FindForm().Tag.Info.Permissions) | Sort-Object) -join "`r`n") 560 420 })
    $all.Enabled = (@($info.Permissions).Count -gt 0)
    Add-GridRow $body @($perm, $all)
    $cancel = New-AppButton (T "BtnCancel")
    $cancel.DialogResult = 'Cancel'
    $ui.Install.DialogResult = 'OK'
    $grid = New-AppGrid @('100%') 'Top'
    Add-GridRow $grid @($head)
    Add-GridRow $grid @($body)
    $form.Controls.Add($grid)
    $form.Controls.Add((New-ButtonRow @($ui.Install, $cancel)))
    # Enter must not install anything by accident.
    $form.AcceptButton = $cancel
    $form.CancelButton = $cancel
    $form.ActiveControl = $cancel
    $form.Tag = $ui
    Update-ApkVerdict $ui $null
    $ui.Install.Enabled = $false
    $ui.Lines[1].Text = T 'ApkChecking'
    return $form
}

function Confirm-ApkInstall([string]$apk, [string]$displayName, [int]$partCount = 1) {
    $info = Get-ApkInfo $apk
    if (-not $info) { return (Confirm-SafeAction (T 'ConfirmInstall' @($displayName, "$($script:ActiveModel) [$($script:ActiveSerial)]")) (T 'ApkTitle')) }
    $form = New-ApkConfirmForm $apk $info $displayName $partCount
    $ui = $form.Tag
    $serial = $script:ActiveSerial
    $generation = $script:Generation
    $form.Add_Shown({
        $cmd = "echo ABI=`$(getprop ro.product.cpu.abilist); pm list packages --user 0 $($info.Package) && echo ===LISTED===; dumpsys package $($info.Package) | grep -E 'versionCode=|versionName=' | head -n 2"
        if (-not (Start-AdbAsync 'apk-check' "-s `"$serial`" shell `"$cmd`"" 8000 {
            param($reply, $ctx)
            if ($ctx.Ui.Form.IsDisposed) { return }
            $installed = $null
            if ($reply.Success -and (Test-CallTarget $ctx) -and $reply.Output -match '(?m)^ABI=\S+') {
                $installed = ConvertFrom-InstalledApp $reply.Output
                $installed.Absent = ($reply.Output -match '===LISTED===' -and $reply.Output -notmatch ('(?m)^package:' + [regex]::Escape($ctx.Ui.Info.Package) + '\s*$') -and $reply.Output -notmatch 'Exception|Error')
            }
            Update-ApkVerdict $ctx.Ui $installed
        } @{ Ui = $ui; Serial = $serial; Generation = $generation })) { Update-ApkVerdict $ui $null }
    })
    try {
        if ((Show-AppDialog $form) -ne 'OK' -or -not $ui.Install.Enabled) { return $false }
        if ($ui.Unverified -and -not (Confirm-SafeAction (T 'ApkUnverified' @($displayName, $serial)) (T 'ApkTitle'))) { return $false }
        return (Test-CallTarget @{ Serial = $serial; Generation = $generation })
    }
    finally {
        Stop-AsyncCalls 'apk-check'
        if ($ui.Icon.Image) { $ui.Icon.Image.Dispose() }
        $form.Dispose()
    }
}

function Remove-TempDirSafe([string]$dir) {
    # Only our own temp folders may ever be deleted recursively
    if ($dir -and [IO.Path]::GetDirectoryName([IO.Path]::GetFullPath($dir)).TrimEnd('\') -eq [IO.Path]::GetFullPath($env:TEMP).TrimEnd('\') -and
        [IO.Path]::GetFileName($dir) -match '^adb_monitor_(apks|aab)_[a-f0-9]{32}$' -and [IO.Directory]::Exists($dir)) {
        Remove-Item -LiteralPath $dir -Recurse -Force -ErrorAction SilentlyContinue
    }
}

function Start-ApkInstallJob([string]$serial, [string[]]$apks, $obbs, [string]$tempDir, [string]$displayName) {
    $apks = @($apks)
    $base = $apks | Where-Object { (Split-Path $_ -Leaf) -match '(?i)base' } | Select-Object -First 1
    if (-not $base) { $base = $apks | Sort-Object { (Get-Item -LiteralPath $_).Length } -Descending | Select-Object -First 1 }
    if (-not (Confirm-ApkInstall $base $displayName $apks.Count)) {
        Remove-TempDirSafe $tempDir
        return
    }
    $quoted = ($apks | ForEach-Object { "`"$_`"" }) -join " "
    $verb = if ($apks.Count -gt 1) { "install-multiple --user 0 -r" } else { "install --user 0 -r" }
    $argList = @("-s `"$serial`" $verb $quoted")
    foreach ($o in @($obbs)) {
        if (-not $o) { continue }
        $argList += "-s `"$serial`" shell mkdir -p /sdcard/Android/obb/$($o.Pkg)"
        $argList += "-s `"$serial`" push `"$($o.Local)`" `"/sdcard/Android/obb/$($o.Pkg)/$($o.Name)`""
    }
    if (-not (Test-ProfileTarget $serial)) { Remove-TempDirSafe $tempDir; return }
    try { Start-AdbChain "apk" $argList @{ Name = $displayName; TempDir = $tempDir; Serial = $serial } "" $true | Out-Null }
    catch { Remove-TempDirSafe $tempDir; throw }
    Show-Balloon (T "ApkTitle") (T "ApkInstalling" @($displayName)) ([System.Windows.Forms.ToolTipIcon]::Info)
}

function Start-BundletoolInstall([string]$serial, [string]$file, [bool]$isApks) {
    $name = Split-Path $file -Leaf
    if (-not (Find-Bundletool) -or -not (Find-Java)) {
        Show-AppMessage (T "BundletoolMissing" @($name)) (T "ApkTitle")
        return
    }
    if (-not (Confirm-SafeAction (T 'ConfirmInstall' @($name, "$($script:ActiveModel) [$serial]")) (T 'ApkTitle')) -or -not (Test-ProfileTarget $serial)) { return }
    $jar = $script:BundletoolPath
    $adbArg = "--adb=`"$($script:AdbPath)`" --device-id=`"$serial`""
    $argList = @()
    $tmpDir = ""
    $apksPath = $file
    if (-not $isApks) {
        $tmpDir = Join-Path $env:TEMP ("adb_monitor_aab_" + [guid]::NewGuid().ToString("N"))
        New-Item -ItemType Directory -Path $tmpDir -Force | Out-Null
        $apksPath = Join-Path $tmpDir "app.apks"
        $argList += "-jar `"$jar`" build-apks --bundle=`"$file`" --output=`"$apksPath`" --connected-device $adbArg --overwrite"
    }
    $argList += "-jar `"$jar`" install-apks --apks=`"$apksPath`" $adbArg"
    try { Start-AdbChain "bundle" $argList @{ Name = $name; Serial = $serial; TempDir = $tmpDir } $script:JavaPath $true | Out-Null }
    catch { Remove-TempDirSafe $tmpDir; throw }
    Show-Balloon (T "ApkTitle") (T "ApkInstalling" @($name)) ([System.Windows.Forms.ToolTipIcon]::Info)
}

function Install-PackageFiles([string[]]$files) {
    $serial = Get-RequiredSerial (T "ApkTitle")
    if (-not $serial) { return }
    $files = @($files | Where-Object { $_ -and (Test-Path -LiteralPath $_ -PathType Leaf) })
    $plain = @($files | Where-Object { (Get-PackageFileKind $_) -eq "apk" })
    if (Test-SplitApkSet $plain) { Invoke-InstallStep 'split APK' { Install-SplitSet $serial $plain } }
    else { foreach ($a in $plain) { Invoke-InstallStep (Split-Path $a -Leaf) { Start-ApkInstallJob $serial @($a) @() "" (Split-Path $a -Leaf) } } }
    foreach ($f in $files) {
        switch (Get-PackageFileKind $f) {
            'aab'       { Invoke-InstallStep (Split-Path $f -Leaf) { Start-BundletoolInstall $serial $f $false } }
            'container' { Invoke-InstallStep (Split-Path $f -Leaf) { Install-ApkContainer $serial $f } }
        }
    }
}

function Invoke-InstallStep([string]$name, [scriptblock]$step) {
    # One damaged file must not keep the others from being installed.
    try { & $step } catch {
        Write-AppLog "Install" $_
        Complete-Job (T "ApkErrTitle") (T "ApkErrBody" @($name, $_.Exception.Message)) 'error'
    }
}

function Install-SplitSet([string]$serial, [string[]]$apks) {
    $names = ($apks | ForEach-Object { Split-Path $_ -Leaf }) -join "`r`n"
    if (-not (Confirm-SafeAction ("$(T 'ConfirmSplit')`r`n`r`n$names") (T 'ApkTitle'))) { return }
    Start-ApkInstallJob $serial $apks @() "" ((Split-Path $apks[0] -Leaf) + " (+" + ($apks.Count - 1) + ")")
}

function Install-ApkContainer([string]$serial, [string]$file) {
    $name = Split-Path $file -Leaf
    $c = Expand-ApkContainer $file
    if ($c.HasToc) {
        # bundletool .apks: contains splits for every device -> only bundletool can pick the right ones
        Remove-TempDirSafe $c.Dir
        Start-BundletoolInstall $serial $file $true
        return
    }
    if (@($c.Apks).Count -eq 0) { Remove-TempDirSafe $c.Dir; throw (T "ApkContainerEmpty" @($name)) }
    Start-ApkInstallJob $serial $c.Apks $c.Obbs $c.Dir $name
}

# --- Drag & drop: packages are installed, everything else goes to /sdcard/Download ---
function Register-FileDrop($control) {
    # Used by the panel and the small drop window. Handlers use only their own arguments: the windows are not modal.
    $control.AllowDrop = $true
    $control.Add_DragEnter({
        param($s, $e)
        $e.Effect = if ($e.Data.GetDataPresent([System.Windows.Forms.DataFormats]::FileDrop)) { [System.Windows.Forms.DragDropEffects]::Copy } else { [System.Windows.Forms.DragDropEffects]::None }
    })
    $control.Add_DragDrop({ param($s, $e) Add-FileBatch @($e.Data.GetData([System.Windows.Forms.DataFormats]::FileDrop)) })
}

function Show-DropWindow {
    if ($script:DropForm -and -not $script:DropForm.IsDisposed) { $script:DropForm.Activate(); return }
    $f = New-AppForm (T "DropTitle") 400 220
    # The only window that stays on top: files are dragged onto it from other windows.
    $f.TopMost = $true
    $f.FormBorderStyle = 'FixedToolWindow'
    $hint = New-Object System.Windows.Forms.Label
    $hint.Name = 'DropHint'
    $hint.Dock = 'Fill'
    $hint.TextAlign = 'MiddleCenter'
    $hint.BorderStyle = 'FixedSingle'
    $hint.Text = T "DropHint"
    Register-FileDrop $f
    Register-FileDrop $hint
    $pick = New-AppButton (T 'PickFiles') 'Primary' { Select-AndSendFiles }
    $pick.Name = 'Choose'
    $f.Controls.Add($hint)
    $f.Controls.Add((New-ButtonRow @($pick)))
    $f.Add_FormClosed({ $script:DropForm = $null })
    $script:DropForm = $f
    $f.ResumeLayout($true)
    $f.Show()
}

function Select-AndSendFiles {
    if (-not (Get-RequiredSerial (T 'PushTitle'))) { return }
    $files = @(Select-OpenFiles (T 'PushDialogTitle') (T 'PushDialogFilter'))
    if ($files.Count) { Add-FileBatch $files }
}

function Add-FileBatch([string[]]$paths) {
    if (-not $script:ActiveSerial -or $script:SelfUpdateRunning) {
        Show-Balloon 'ADB Monitor' (T 'NoAdbConnected') ([Windows.Forms.ToolTipIcon]::Warning)
        return
    }
    $script:PendingDrops.Enqueue(@{ Serial = $script:ActiveSerial; Generation = $script:Generation; Files = $paths })
}

function Invoke-DroppedFiles([string[]]$paths) {
    $paths = @($paths | Where-Object { $_ -and (Test-Path -LiteralPath $_) })
    if ($paths.Count -eq 0) { return }
    $pkgs = @($paths | Where-Object { (Test-Path -LiteralPath $_ -PathType Leaf) -and (Get-PackageFileKind $_) })
    $rest = @($paths | Where-Object { $pkgs -notcontains $_ })
    $target = $script:ActiveSerial
    $who = "$($script:ActiveModel) [$target]"
    if ($pkgs.Count) {
        $choices = @(
            @{ Id = 'install'; Text = $(if ($rest.Count) { T 'DropBtnBoth' } else { T 'ApkInfoInstall' }); Kind = 'Primary' },
            @{ Id = 'copy'; Text = (T 'DropBtnCopy') }, @{ Id = ''; Text = (T 'BtnCancel') })
        switch (Show-ChoiceDialog (T 'DropTitle') (T 'DropSummary' @($who, $pkgs.Count, $rest.Count)) $choices '') {
            ''     { return }
            'copy' { $rest = $paths; $pkgs = @() }
        }
    } elseif ((Show-ChoiceDialog (T 'PushTitle') (T 'ConfirmCopy' @($rest.Count, $who)) @(@{ Id = 'copy'; Text = (T 'DropBtnCopy'); Kind = 'Primary' }, @{ Id = ''; Text = (T 'BtnCancel') }) '') -ne 'copy') { return }
    if ($target -cne $script:ActiveSerial) { Show-Balloon 'ADB Monitor' (T 'PhoneChanged') ([Windows.Forms.ToolTipIcon]::Warning); return }
    if ($pkgs.Count) { Install-PackageFiles $pkgs }
    if ($rest.Count -and $target -ceq $script:ActiveSerial) { Push-FilesToPhone $rest }
}

# --- Live crash notifications (logcat -b crash, no root needed) ---
function Get-CrashEventsFromText([string]$text) {
    $events = New-Object System.Collections.Generic.List[object]
    $cur = $null
    foreach ($raw in ([string]$text -split "`r?`n")) {
        $msg = $raw
        # threadtime: "12-06 20:00:00.000  1234  1234 E AndroidRuntime: FATAL EXCEPTION: main"
        if ($raw -match '^\d\d-\d\d\s+\S+\s+\d+\s+\d+\s+[VDIWEFA]\s+[^:]*?\s*:\s?(.*)$') { $msg = $matches[1] }
        $msg = $msg.TrimEnd()
        if ($msg -match '^FATAL EXCEPTION:') {
            $cur = @{ Kind = "Java"; Package = ""; Summary = "" }
            $events.Add($cur)
            continue
        }
        if ($msg -match '^Fatal signal \d+ \((\w+)\).*?pid \d+ \(([^)]+)\)') {
            $cur = @{ Kind = "Native"; Package = $matches[2]; Summary = $matches[1] }
            $events.Add($cur)
            continue
        }
        if ($msg -match '>>> (\S+) <<<') {
            if (-not $cur -or $cur.Kind -ne "Native" -or ($cur.Package -and $cur.Package -ne $matches[1])) {
                $cur = @{ Kind = "Native"; Package = $matches[1]; Summary = "" }
                $events.Add($cur)
            } elseif (-not $cur.Package) {
                $cur.Package = $matches[1]
            }
            continue
        }
        if (-not $cur) { continue }
        if ($cur.Kind -eq "Java") {
            if (-not $cur.Package -and $msg -match '^Process: ([^,\s]+), PID') { $cur.Package = $matches[1]; continue }
            if (-not $cur.Summary -and $msg -match '^([A-Za-z_][\w.$]*(?:Exception|Error)\b.*)$') {
                $s = $matches[1]
                if ($s.Length -gt 160) { $s = $s.Substring(0, 160) + "..." }
                $cur.Summary = $s
            }
        } elseif ($cur.Kind -eq "Native" -and -not $cur.Summary -and $msg -match '^signal \d+ \((\w+)\)') {
            $cur.Summary = $matches[1]
        }
    }
    # One notification per app and kind
    $seen = @{}
    $out = @()
    foreach ($ev in $events) {
        if (-not $ev.Package) { continue }
        $k = $ev.Kind + "|" + $ev.Package
        if ($seen.ContainsKey($k)) { continue }
        $seen[$k] = $true
        $out += $ev
    }
    return $out
}

function Stop-CrashWatcher {
    $p = $script:CrashProc
    $script:CrashProc = $null
    Stop-ToolProcess $p
    Remove-FileQuiet @($script:CrashOut, $script:CrashErr)
    $script:CrashOut = $null
    $script:CrashErr = $null
    $script:CrashBuffer = ""
    $script:CrashSerial = $null
}

function Start-CrashWatcher([string]$serial) {
    Stop-CrashWatcher
    try {
        $id = [guid]::NewGuid().ToString("N")
        $script:CrashOut = Join-Path $env:TEMP "adb_monitor_crash_$id.out"
        $script:CrashErr = Join-Path $env:TEMP "adb_monitor_crash_$id.err"
        $script:CrashOffset = 0
        $script:CrashSerial = $serial
        $script:CrashDecoder = [Text.Encoding]::UTF8.GetDecoder()
        $script:CrashStart = Get-Date
        $script:CrashProc = Start-Process -FilePath $script:AdbPath -ArgumentList "-s `"$serial`" logcat -b crash -v threadtime -T 1" -RedirectStandardOutput $script:CrashOut -RedirectStandardError $script:CrashErr -WindowStyle Hidden -PassThru
        if ($script:CrashProc) { $null = $script:CrashProc.Handle }
    } catch {
        Write-AppLog "Start-CrashWatcher" $_
        $script:CrashProc = $null
    }
}

function Update-CrashWatcher {
    $serial = $script:ActiveSerial
    if (-not $script:CrashWatchEnabled -or -not $serial -or (Test-MonitorPaused) -or $script:ProbeFailures) {
        if ($script:CrashProc) { Stop-CrashWatcher }
        return
    }
    if (-not $script:CrashProc -or $script:CrashProc.HasExited -or $script:CrashSerial -cne $serial) {
        if (((Get-Date) - $script:CrashLastStart).TotalSeconds -lt 10) { return }
        $script:CrashLastStart = Get-Date
        Start-CrashWatcher $serial
        return
    }
    $size = if ([IO.File]::Exists($script:CrashOut)) { [IO.FileInfo]::new($script:CrashOut).Length } else { return }
    # Skip what "-T 1" prints from the past during the first seconds
    if (((Get-Date) - $script:CrashStart).TotalSeconds -lt 3) { $script:CrashOffset = $size; return }
    if (Test-CrashFileFull $size) { Start-CrashWatcher $serial; return }
    if ($size -gt $script:CrashOffset -and $script:CrashBuffer.Length -lt 1MB) { Read-CrashOutput $size; return }
    # A crash block is complete once nothing new arrived for ~1.5 s
    if (-not $script:CrashBuffer -or ((Get-Date) - $script:CrashLastData).TotalSeconds -lt 1.4) { return }
    $block = $script:CrashBuffer
    $script:CrashBuffer = ""
    $events = @(Get-CrashEventsFromText $block)
    if ($events.Count) { Save-CrashBlock $block; Show-CrashEvents $events }
}

function Test-CrashFileFull([long]$size) {
    # The temporary file is started anew: at 32 MB when everything was read, at 64 MB in any case.
    $errSize = if ($script:CrashErr -and [IO.File]::Exists($script:CrashErr)) { [IO.FileInfo]::new($script:CrashErr).Length } else { 0 }
    if ($size -gt 64MB -or $errSize -gt 4MB) { Write-AppLog 'Crash watcher limit reached. Rotating input.'; return $true }
    return ($size -gt 32MB -and $script:CrashOffset -ge $size -and -not $script:CrashBuffer)
}

function Read-CrashOutput([long]$size) {
    $fs = [System.IO.File]::Open($script:CrashOut, 'Open', 'Read', 'ReadWrite')
    try {
        [void]$fs.Seek($script:CrashOffset, [System.IO.SeekOrigin]::Begin)
        $len = [int][Math]::Min($size - $script:CrashOffset, 1MB)
        $buf = New-Object byte[] $len
        $read = $fs.Read($buf, 0, $len)
        $script:CrashOffset += $read
        # One decoder for the whole stream: a character cut between two reads is not damaged.
        $chars = New-Object char[] ($read + 2)
        $count = $script:CrashDecoder.GetChars($buf, 0, $read, $chars, 0, $false)
        $script:CrashBuffer += [string]::new($chars, 0, $count)
    } finally { $fs.Dispose() }
    $script:CrashLastData = Get-Date
}

function Save-CrashBlock([string]$block) {
    try {
        $file = Join-Path (Get-LogDirectory) ("Crashes_$(Get-SafeFileName $script:ActiveModel)_" + (Get-Date).ToString("yyyy-MM-dd") + ".txt")
        $text = "`r`n===== " + (Get-Date).ToString("yyyy-MM-dd HH:mm:ss") + " =====`r`n" + $block.TrimEnd() + "`r`n"
        [System.IO.File]::AppendAllText($file, $text, (New-Object System.Text.UTF8Encoding($false)))
        $script:CrashWriteWarning = $false
    } catch {
        Write-AppLog 'Crash log write' $_
        if (-not $script:CrashWriteWarning) {
            $script:CrashWriteWarning = $true
            Complete-Job (T 'LogcatErrTitle') $_.Exception.Message 'warn' '' $script:CrashSerial
        }
    }
}

function Show-CrashEvents([object[]]$events) {
    foreach ($ev in $events) {
        # An app that crashes in a loop is reported at most every 15 seconds.
        $last = $script:CrashLastByPkg[$ev.Package]
        if ($last -and ((Get-Date) - $last).TotalSeconds -lt 15) { continue }
        $script:CrashLastByPkg[$ev.Package] = Get-Date
        Show-Balloon (T "CrashTitle" @($ev.Package)) (T "CrashBody" @($ev.Kind, $(if ($ev.Summary) { $ev.Summary } else { "-" }))) ([System.Windows.Forms.ToolTipIcon]::Warning)
    }
}

# --- Logcat of one app (--pid, Android 7+) ---
function Save-AppLogcat([string]$serial, [string]$pkg, [bool]$errorsOnly = $false) {
    if (-not $serial -or $pkg -notmatch '^[A-Za-z0-9_.]+$') { return }
    if ($script:DeviceCaps -and $script:DeviceCaps.Sdk -gt 0 -and $script:DeviceCaps.Sdk -lt 24) {
        Show-Balloon (T "AppLogTitle") (T "AppLogOldAndroid") ([System.Windows.Forms.ToolTipIcon]::Warning)
        return
    }
    $pids = @([string](Invoke-Adb "-s `"$serial`" shell pidof $pkg" 5000) -split '\s+' | Where-Object { $_ -match '^\d+$' })
    if ($pids.Count -eq 0) { Show-Balloon (T "AppLogTitle") (T "AppLogNotRunning" @($pkg)) ([System.Windows.Forms.ToolTipIcon]::Warning); return }
    try {
        $filter = if ($errorsOnly) { ' *:E' } else { '' }
        $parts = foreach ($processId in $pids) {
            $res = Invoke-AdbUtf8 "-s `"$serial`" logcat -d -v threadtime --pid=$processId$filter" 30000
            if (-not $res.Success) { throw $res.Error }
            if ($res.Output) { "PID $processId`r`n$($res.Output)" }
        }
        $header = Get-DeviceLogHeader $serial "Logcat: $pkg (PID $($pids -join ', '))$filter"
        $file = Join-Path (Get-LogDirectory) ("Logcat_App_$(Get-SafeFileName $pkg)_" + (Get-Date).ToString("yyyy-MM-dd_HH-mm-ss-fff") + ".txt")
        Complete-LogSave (T "AppLogTitle") $file ($header + $(if ($parts) { $parts -join "`r`n" } else { T 'LogcatEmpty' }))
    } catch {
        Write-AppLog "Save-AppLogcat" $_
        Complete-Job (T "AppLogTitle") $_.Exception.Message 'error'
    }
}

# --- Battery health (cycles, design vs. current capacity) ---
function ConvertFrom-BatteryHealth([string]$text) {
    $r = @{ Level = ""; Status = ""; Health = ""; TempC = ""; VoltageMv = ""; Technology = ""; ChargeCounterMah = ""; Cycles = ""; FullMah = ""; DesignMah = ""; HealthPct = "" }
    $healthMap = @{ "1" = "Unknown"; "2" = "Good"; "3" = "Overheat"; "4" = "Dead"; "5" = "Over voltage"; "6" = "Failure"; "7" = "Cold" }
    $statusMap = @{ "1" = "Unknown"; "2" = "Charging"; "3" = "Discharging"; "4" = "Not charging"; "5" = "Full" }
    $sysfs = @{}
    foreach ($raw in ([string]$text -split "`r?`n")) {
        $ln = $raw.Trim()
        if ($ln -match '^SYSFS_(\w+?)_(\w+)=(.*)$') { $sysfs["$($matches[1])/$($matches[2])"] = $matches[3].Trim(); continue }
        if ($ln -match '^level:\s*(\d+)') { $r.Level = $matches[1] } elseif ($ln -match '^status:\s*(\d+)') { $r.Status = if ($statusMap.ContainsKey($matches[1])) { $statusMap[$matches[1]] } else { $matches[1] } } elseif ($ln -match '^health:\s*(\d+)') { $r.Health = if ($healthMap.ContainsKey($matches[1])) { $healthMap[$matches[1]] } else { $matches[1] } } elseif ($ln -match '^temperature:\s*(-?\d+)') { $r.TempC = ("{0:N1}" -f ([double]$matches[1] / 10)) } elseif ($ln -match '^voltage:\s*(\d+)') { $r.VoltageMv = $matches[1] } elseif ($ln -match '^technology:\s*(.+)$') { $r.Technology = $matches[1] } elseif ($ln -match '^Charge counter:\s*(\d+)') { $r.ChargeCounterMah = [string][Math]::Round([double]$matches[1] / 1000) } elseif ($ln -match '(?i)^cycle[ _]?count:\s*(\d+)') { $r.Cycles = $matches[1] }
    }
    foreach ($d in @("battery", "bms")) {
        if (-not $r.Cycles) {
            foreach ($n in @("cycle_count", "battery_cycle")) {
                $v = $sysfs["$d/$n"]
                if ($v -match '^\d+$') { $r.Cycles = $v; break }
            }
        }
        $full = $sysfs["$d/charge_full"]
        $design = $sysfs["$d/charge_full_design"]
        if (-not $r.FullMah -and $full -match '^\d+$' -and [double]$full -gt 0) { $r.FullMah = $full }
        if (-not $r.DesignMah -and $design -match '^\d+$' -and [double]$design -gt 0) { $r.DesignMah = $design }
    }
    # sysfs reports uAh (values > 100000) or mAh
    foreach ($k in @("FullMah", "DesignMah")) {
        if ($r[$k] -and [double]$r[$k] -gt 100000) { $r[$k] = [string][Math]::Round([double]$r[$k] / 1000) }
    }
    if ($r.FullMah -and $r.DesignMah) {
        $ratio = [double]$r.FullMah / [double]$r.DesignMah
        if ($ratio -gt 0.3 -and $ratio -lt 1.3) { $r.HealthPct = [string][Math]::Round($ratio * 100) }
    }
    return $r
}

$script:BatteryHealthCmd = 'dumpsys battery; for d in battery bms; do for f in cycle_count battery_cycle charge_full charge_full_design; do v=$(cat /sys/class/power_supply/$d/$f 2>/dev/null) && echo SYSFS_${d}_$f=$v; done; done'

function Get-HealthReport($h) {
    $row = {
        param([string]$key, [string]$value, [string]$unit = '')
        $shown = if ($value) { $value + $unit } else { T "BatHealthNA" }
        return ("{0,-28}: {1}" -f (T $key), $shown)
    }
    $word = { param([string]$value) if ($value -match '^[A-Za-z ]+$') { T ('Bat' + ($value -replace ' ', '')) } else { $value } }
    return (@(
        (& $row 'BatHealthModel' $script:ActiveModel),
        (& $row 'BatHealthLevel' $h.Level ' %'),
        (& $row 'BatHealthStatus' (& $word $h.Status)),
        (& $row 'BatHealthState' (& $word $h.Health)),
        (& $row 'BatHealthTemp' $h.TempC " $([char]0x00B0)C"),
        (& $row 'BatHealthVolt' $h.VoltageMv ' mV'),
        (& $row 'BatHealthTech' $h.Technology),
        (& $row 'BatHealthCharge' $h.ChargeCounterMah ' mAh'),
        "",
        (& $row 'BatHealthCycles' $h.Cycles),
        (& $row 'BatHealthFull' $h.FullMah ' mAh'),
        (& $row 'BatHealthDesign' $h.DesignMah ' mAh'),
        (& $row 'BatHealthPct' $h.HealthPct ' %'),
        "",
        (T "BatHealthNote")
    ) -join "`r`n")
}

function Show-BatteryHealthDialog {
    $serial = Get-RequiredSerial (T "BatHealthTitle")
    if (-not $serial) { return }
    $reply = Invoke-AdbUtf8 "-s `"$serial`" shell `"$($script:BatteryHealthCmd)`"" 8000
    if ($reply.Output -notmatch '(?m)^\s*level:') { Show-CommandResult $false (T "BatHealthTitle") ''; return }
    Show-ReportDialog (T "BatHealthTitle") (Get-HealthReport (ConvertFrom-BatteryHealth $reply.Output)) 600 420
}

# --- Phone settings shortcuts (animations, dark mode, stay awake, DPI, resolution) ---
function Get-PhoneSettingCommands([string]$action) {
    $anim = { param($v) @('window_animation_scale', 'transition_animation_scale', 'animator_duration_scale' | ForEach-Object { "settings put global $_ $v" }) }
    switch ($action) {
        'anim05'  { return (& $anim '0.5') }
        'anim1'   { return (& $anim '1') }
        'anim0'   { return (& $anim '0') }
        'darkon'  { return @('cmd uimode night yes') }
        'darkoff' { return @('cmd uimode night no') }
        'stayon'  { return @('settings put global stay_on_while_plugged_in 7') }
        'stayoff' { return @('settings put global stay_on_while_plugged_in 0') }
        'reset'   { return @('wm size reset', 'wm density reset') }
    }
    return @()
}

function Invoke-PhoneSettingAction([string]$action) {
    $serial = Get-RequiredSerial (T "PhoneSetTitle")
    if (-not $serial) { return }
    if ($action -eq 'density') { Set-PhoneDisplayValue $serial 'density'; return }
    if ($action -eq 'resolution') { Set-PhoneDisplayValue $serial 'size'; return }
    $ok = Invoke-NamedOperation (T "PhoneSetTitle") {
        $allOk = $true
        foreach ($command in @(Get-PhoneSettingCommands $action)) {
            $reply = Invoke-AdbUtf8 "-s `"$serial`" shell $command" 4000
            if ($reply.Cancelled -or $reply.TimedOut -or $serial -cne $script:ActiveSerial) { return $false }
            if (-not (Test-AdbSuccess $reply)) { $allOk = $false }
        }
        return $allOk
    }
    if ($ok) { Show-Balloon (T "PhoneSetTitle") (T "PhoneSetDone") ([System.Windows.Forms.ToolTipIcon]::Info) }
    else { Show-Balloon (T "PhoneSetTitle") (T "PhoneSetFail") ([System.Windows.Forms.ToolTipIcon]::Warning) }
}

function Read-DisplayState([string]$text, [string]$what) {
    # Physical = built-in value, Now = value in use, Previous = argument that restores the current state
    if ($text -notmatch 'Physical (?:size|density):\s*(\d+(?:x\d+)?)') { return $null }
    $physical = $matches[1]
    $override = if ($text -match 'Override (?:size|density):\s*(\d+(?:x\d+)?)') { $matches[1] } else { '' }
    return @{ What = $what; Physical = $physical; Now = $(if ($override) { $override } else { $physical }); Previous = $(if ($override) { $override } else { 'reset' }) }
}

function Test-DisplayValue([string]$value, $state) {
    # Values outside these limits can make the phone unusable, so they are not sent at all.
    if ($state.What -eq 'density') {
        $phys = [int]$state.Physical
        $n = 0
        if (-not [int]::TryParse($value, [ref]$n)) { return $false }
        return ($n -ge 120 -and $n -le 800 -and $n -ge [int]($phys * 0.5) -and $n -le [int]($phys * 1.6))
    }
    if ($value -notmatch '^(\d{3,4})x(\d{3,4})$') { return $false }
    $w = [int]$matches[1]; $h = [int]$matches[2]
    $pw, $ph = $state.Physical -split 'x' | ForEach-Object { [int]$_ }
    return ($w -le $pw -and $h -le $ph -and $w -ge [int]($pw / 2) -and $h -ge [int]($ph / 2))
}

function Set-PhoneDisplayValue([string]$serial, [string]$what) {
    $command = "-s `"$serial`" shell wm $what"
    $state = Read-DisplayState (Invoke-Adb $command 4000) $what
    if (-not $state) { Show-CommandResult $false (T 'PhoneSetTitle') ''; return }
    $title = if ($what -eq 'density') { T "PhoneDpiTitle" } else { T "PhoneResTitle" }
    $prompt = if ($what -eq 'density') { T "PhoneDpiPrompt" @($state.Physical, $state.Now) } else { T "PhoneResPrompt" @($state.Physical, $state.Now) }
    $requested = Show-CommandInputDialog $title $prompt $state.Now { param($value) if (-not (Test-DisplayValue $value $state)) { T "PhoneValueInvalid" } }
    if (-not $requested -or $script:ActiveSerial -cne $serial) { return }
    $sent = Invoke-AdbUtf8 "$command $requested" 5000
    $readback = Invoke-AdbUtf8 $command 5000
    if (-not (Test-AdbSuccess $sent) -or -not $readback.Success -or $readback.Output -notmatch "(?m):\s*$requested\s*$") {
        if ($sent.Success -and $script:ActiveSerial -ceq $serial) { [void](Invoke-AdbUtf8 "$command $($state.Previous)" 5000) }
        Show-CommandResult $false (T 'PhoneSetTitle') ''
        return
    }
    # No answer, Esc or Enter puts the previous value back.
    if (-not (Confirm-SafeAction (T "PhoneKeepPrompt") (T "PhoneSetTitle"))) {
        $revert = Invoke-AdbUtf8 "$command $($state.Previous)" 5000
        Show-CommandResult (Test-AdbSuccess $revert) (T 'PhoneSetTitle') (T 'PhoneReverted')
    }
}

# --- Runtime permissions of an app ---
function ConvertFrom-RuntimePermissions([string]$text) {
    $list = New-Object System.Collections.Generic.List[object]
    $seen = @{}
    $inSection = $false
    $sectionIndent = 0
    $userId = 0
    foreach ($raw in ([string]$text -split "`r?`n")) {
        $indent = $raw.Length - $raw.TrimStart().Length
        $t = $raw.Trim()
        if ($t -match '^User\s+(\d+):') { $userId = [int]$matches[1]; $inSection = $false; continue }
        if ($t -eq 'runtime permissions:' -and $userId -eq 0) { $inSection = $true; $sectionIndent = $indent; continue }
        if (-not $inSection) { continue }
        if ($indent -gt $sectionIndent -and $t -match '^([A-Za-z0-9_.]+): granted=(true|false)') {
            if (-not $seen.ContainsKey($matches[1])) {
                $seen[$matches[1]] = $true
                $list.Add(@{ Name = $matches[1]; Granted = ($matches[2] -eq "true") })
            }
        } else {
            $inSection = $false
        }
    }
    # Not @($list): PowerShell 5.1 throws "Argument types do not match" for a List[object] of hashtables
    return $list.ToArray()
}

function Show-AppPermissionsDialog([string]$serial, [string]$pkg) {
    if ($pkg -notmatch '^[A-Za-z0-9_.]+$') { return }
    $res = Invoke-AdbUtf8 "-s `"$serial`" shell dumpsys package $pkg" 20000
    if (-not $res.Success) { Show-CommandResult $false (T 'PermTitle') ''; return }
    $perms = @(ConvertFrom-RuntimePermissions $res.Output)
    if ($perms.Count -eq 0) {
        Show-AppMessage (T "PermNone" @($pkg)) (T "PermTitle")
        return
    }
    $wanted = Select-AppPermissions $pkg $perms
    if ($null -eq $wanted) { return }
    Set-AppPermissions $serial $pkg $perms $wanted
}

function Select-AppPermissions([string]$pkg, [object[]]$perms) {
    $form = New-AppForm (T "PermDialogTitle" @($pkg)) 560 440 -Resizable
    $form.MinimumSize = New-Object System.Drawing.Size(420, 300)
    $list = New-Object System.Windows.Forms.CheckedListBox
    $list.Dock = 'Fill'
    $list.CheckOnClick = $true
    $list.IntegralHeight = $false
    $list.AccessibleName = T "PermTitle"
    foreach ($p in $perms) { [void]$list.Items.Add($p.Name, [bool]$p.Granted) }
    $hint = New-AppLabel (T "PermHint") 'Muted'
    $hint.MaximumSize = New-Object System.Drawing.Size(528, 0)
    $grid = New-AppGrid @('100%')
    Add-GridRow $grid @($hint)
    Add-GridRow $grid @($list) '100%'
    $apply = New-AppButton (T "PermApply") 'Primary'
    $apply.DialogResult = 'OK'
    $cancel = New-AppButton (T "BtnCancel")
    $cancel.DialogResult = 'Cancel'
    $form.Controls.Add($grid)
    $form.Controls.Add((New-ButtonRow @($apply, $cancel)))
    $form.CancelButton = $cancel
    try {
        if ((Show-AppDialog $form) -ne 'OK') { return $null }
        $wanted = @{}
        for ($i = 0; $i -lt $list.Items.Count; $i++) { $wanted[[string]$list.Items[$i]] = $list.GetItemChecked($i) }
        return $wanted
    } finally { $form.Dispose() }
}

function Set-AppPermissions([string]$serial, [string]$pkg, [object[]]$perms, [hashtable]$wanted) {
    $changes = @($perms | Where-Object { [bool]$wanted[$_.Name] -ne [bool]$_.Granted })
    if ($changes.Count -eq 0) { return }
    if (-not (Test-ProfileTarget $serial)) { return }
    $changed = 0
    $failed = @()
    foreach ($p in $changes) {
        if ($script:ActiveSerial -cne $serial) { $failed += $p.Name; continue }
        $verb = if ($wanted[$p.Name]) { "grant" } else { "revoke" }
        $reply = Invoke-AdbUtf8 "-s `"$serial`" shell pm $verb --user 0 $pkg $($p.Name)" 6000
        if ($reply.Cancelled -or $reply.TimedOut) {
            Show-Balloon (T 'PermTitle') (T 'ChangesInterrupted' @($changed, $changes.Count)) ([Windows.Forms.ToolTipIcon]::Warning)
            return
        }
        if (Test-AdbSuccess $reply) { $changed++ } else { $failed += $p.Name }
    }
    if ($failed.Count) { Show-Balloon (T "PermTitle") (T "PermPartial" @($changed, ($failed -join "; "))) ([System.Windows.Forms.ToolTipIcon]::Warning) }
    else { Show-Balloon (T "PermTitle") (T "PermDone" @($changed, $pkg)) ([System.Windows.Forms.ToolTipIcon]::Info) }
}

# --- Battery optimization (Doze) exemption ---
function Switch-DozeWhitelist([string]$serial, [string]$pkg) {
    if ($pkg -notmatch '^[A-Za-z0-9_.]+$') { return }
    $read = Invoke-AdbUtf8 "-s `"$serial`" shell dumpsys deviceidle whitelist" 6000
    if (-not $read.Success) { Show-CommandResult $false (T "DozeTitle") ''; return }
    $kinds = @($read.Output -split "`r?`n" | ForEach-Object { , ($_.Trim().Split(',')) } | Where-Object { $_.Count -ge 2 -and $_[1] -eq $pkg } | ForEach-Object { $_[0] })
    $isUser = ($kinds -contains 'user')
    if ($kinds.Count -and -not $isUser) { Show-AppMessage (T "DozeSystem" @($pkg)) (T "DozeTitle"); return }
    $question = if ($isUser) { T "DozeAskRemove" @($pkg) } else { T "DozeAskAdd" @($pkg) }
    if (-not (Confirm-SafeAction $question (T "DozeTitle"))) { return }
    $sign = if ($isUser) { "-" } else { "+" }
    $r = Invoke-Adb "-s `"$serial`" shell dumpsys deviceidle whitelist $sign$pkg" 6000 $true
    if ($r -match '(?i)^(Added|Removed)') { Show-Balloon (T "DozeTitle") $(if ($isUser) { T "DozeRemoved" @($pkg) } else { T "DozeAdded" @($pkg) }) ([System.Windows.Forms.ToolTipIcon]::Info) }
    else { Show-Balloon (T "DozeTitle") (T "DozeFail" @((Format-ShortText $r))) ([System.Windows.Forms.ToolTipIcon]::Warning) }
}

# --- Port forwarding (adb reverse / forward) ---
function Get-PortForwards([string]$serial) {
    $rows = @()
    $reverse = Invoke-AdbUtf8 "-s `"$serial`" reverse --list" 4000
    if (-not (Test-AdbSuccess $reverse)) { throw (T 'NotVerified') }
    $forward = Invoke-AdbUtf8 "forward --list" 4000
    if (-not (Test-AdbSuccess $forward)) { throw (T 'NotVerified') }
    foreach ($ln in ($reverse.Output -split "`r?`n")) {
        if ($ln.Trim() -match '\s(tcp:\d+)\s+(tcp:\d+)$') {
            $rows += @{ Type = "reverse"; Remote = $matches[1]; Local = $matches[2]; Text = (T "PortRowReverse" @($matches[1], $matches[2])) }
        }
    }
    foreach ($ln in ($forward.Output -split "`r?`n")) {
        if ($ln.Trim() -match '^(\S.*?)\s+(tcp:\d+)\s+(\S+)$' -and $matches[1] -ceq $serial) {
            $rows += @{ Type = "forward"; Local = $matches[2]; Remote = $matches[3]; Text = (T "PortRowForward" @($matches[2], $matches[3])) }
        }
    }
    return $rows
}

function Update-PortList($ui) {
    $ui.Verified = $false
    try { $entries = @(Get-PortForwards $ui.Serial) }
    catch {
        $ui.Error.Text = T 'NotVerified'
        $ui.Remove.Enabled = $false
        return
    }
    $ui.Verified = $true
    $ui.Entries = $entries
    $ui.List.Items.Clear()
    foreach ($e in $ui.Entries) { [void]$ui.List.Items.Add($e.Text) }
    if (-not $ui.Entries.Count) { [void]$ui.List.Items.Add((T "PortNone")) }
    $ui.Remove.Enabled = $false
}

function Add-PortForward($ui) {
    $phone = 0; $pc = 0
    $ui.Error.Text = ''
    if (-not [int]::TryParse($ui.Phone.Text.Trim(), [ref]$phone) -or $phone -lt 1 -or $phone -gt 65535) { $ui.Error.Text = T "PortInvalid"; [void]$ui.Phone.Focus(); return }
    if (-not [int]::TryParse($ui.Pc.Text.Trim(), [ref]$pc) -or $pc -lt 1 -or $pc -gt 65535) { $ui.Error.Text = T "PortInvalid"; [void]$ui.Pc.Focus(); return }
    $what = if ($ui.Type.SelectedIndex -eq 0) { "reverse tcp:$phone tcp:$pc" } else { "forward tcp:$pc tcp:$phone" }
    $reply = Invoke-AdbUtf8 "-s `"$($ui.Serial)`" $what" 5000
    if (-not (Test-AdbSuccess $reply)) { $ui.Error.Text = T 'NotVerified'; return }
    Update-PortList $ui
}

function Remove-PortForward($ui) {
    $i = $ui.List.SelectedIndex
    if ($i -lt 0 -or $i -ge $ui.Entries.Count) { return }
    $e = $ui.Entries[$i]
    $what = if ($e.Type -eq "reverse") { "reverse --remove $($e.Remote)" } else { "forward --remove $($e.Local)" }
    $reply = Invoke-AdbUtf8 "-s `"$($ui.Serial)`" $what" 4000
    if (-not (Test-AdbSuccess $reply)) { $ui.Error.Text = T 'NotVerified'; return }
    Update-PortList $ui
    if (-not $ui.Verified) { return }
    $remaining = @($ui.Entries | Where-Object { $_.Type -eq $e.Type -and $_.Local -eq $e.Local -and $_.Remote -eq $e.Remote })
    $ui.Error.Text = if ($remaining.Count) { T 'NotVerified' } else { '' }
}

function Show-PortForwardDialog {
    $serial = Get-RequiredSerial (T "PortTitle")
    if (-not $serial) { return }
    $form = New-AppForm (T "PortTitle") 560 400 -Resizable
    $form.MinimumSize = New-Object System.Drawing.Size(480, 360)
    $list = New-Object System.Windows.Forms.ListBox
    $list.Dock = 'Fill'
    $list.IntegralHeight = $false
    $list.AccessibleName = T "PortTitle"
    $ui = @{
        Serial = $serial; Entries = @(); List = $list
        Type   = New-AppComboBox (T "PortTitle") @((T "PortTypeReverse"), (T "PortTypeForward"))
        Phone  = New-AppTextBox (T "PortLblPhone") '8080'
        Pc     = New-AppTextBox (T "PortLblPc") '8080'
        Error  = New-AppLabel '' 'Danger'
        Remove = New-AppButton (T "PortBtnRemove")
    }
    $hint = New-AppLabel (T "PortHint") 'Muted'
    $hint.MaximumSize = New-Object System.Drawing.Size(528, 0)
    $grid = New-AppGrid @('100%', 'auto', '70', 'auto', '70')
    Add-GridRow $grid @($list) '100%' -Span 5
    Add-GridRow $grid @($ui.Type, (New-AppLabel (T "PortLblPhone")), $ui.Phone, (New-AppLabel (T "PortLblPc")), $ui.Pc)
    Add-GridRow $grid @($hint) -Span 5
    Add-GridRow $grid @($ui.Error) -Span 5
    $add = New-AppButton (T "PortBtnAdd") 'Primary' { Add-PortForward $ui }
    $ui.Remove.Add_Click({ Remove-PortForward $ui })
    $close = New-AppButton (T "BtnClose")
    $close.DialogResult = 'Cancel'
    $list.Add_SelectedIndexChanged({ $ui.Remove.Enabled = ($ui.Verified -and $ui.List.SelectedIndex -ge 0 -and $ui.List.SelectedIndex -lt $ui.Entries.Count) })
    $form.Controls.Add($grid)
    $form.Controls.Add((New-ButtonRow @($add, $ui.Remove, $close)))
    $form.CancelButton = $close
    $form.Add_Shown({ Update-PortList $ui })
    try { [void](Show-AppDialog $form) } finally { $form.Dispose() }
}

# --- OTA sideload (phone in Recovery -> "Apply update from ADB") ---
function Get-SideloadSerial([string]$devicesText) {
    # Exactly one phone may wait in sideload mode: with two the update could go to the wrong one.
    $found = @($devicesText -split "`r?`n" | ForEach-Object { ConvertFrom-AdbDeviceLine $_.Trim() } | Where-Object { $_ -and $_.State -eq 'sideload' })
    if ($found.Count -ne 1) { return $null }
    return $found[0].Serial
}

function Start-OtaSideload {
    $go = Show-ChoiceDialog (T "SideloadTitle") (T "SideloadIntro") @(@{ Id = 'next'; Text = (T 'BtnNext'); Kind = 'Primary' }, @{ Id = ''; Text = (T 'BtnCancel') }) ''
    if ($go -ne 'next') { return }
    $ser = Get-SideloadSerial (Invoke-Adb "devices" 4000)
    if (-not $ser) { Show-AppMessage (T "SideloadNoDevice") (T "SideloadTitle") 'Warning'; return }
    $zip = Select-OpenFiles (T "SideloadPick") "OTA (*.zip)|*.zip" | Select-Object -First 1
    if (-not $zip) { return }
    $name = Split-Path $zip -Leaf
    $size = Format-FileSize ((Get-Item -LiteralPath $zip).Length)
    if (-not (Confirm-SafeAction (T "SideloadConfirm" @($name, $size, $ser)) (T "SideloadTitle"))) { return }
    Start-AdbChain "sideload" @("-s `"$ser`" sideload `"$zip`"") @{ Serial = $ser; Name = $name } | Out-Null
    Show-Balloon (T "SideloadTitle") (T "SideloadStarted" @($name)) ([System.Windows.Forms.ToolTipIcon]::Info)
}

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

# --- scrcpy: version check, recording with audio, camera, separate app window, OTG ---
function Get-ScrcpyVersion {
    if (-not $script:ScrcpyPath) { return $null }
    if ($script:ScrcpyVersionFor -eq $script:ScrcpyPath -and $script:ScrcpyVersion) { return $script:ScrcpyVersion }
    $r = Invoke-ToolCapture $script:ScrcpyPath "--version" 8000
    $v = $null
    if ($r.Text -match 'scrcpy\s+v?(\d+\.\d+(?:\.\d+)?)') {
        try { $v = ConvertTo-Version4 $matches[1] } catch { $v = $null }
    }
    $script:ScrcpyVersion = $v
    $script:ScrcpyVersionFor = $script:ScrcpyPath
    return $v
}

function Test-ScrcpyAtLeast([string]$minVersion) {
    $v = Get-ScrcpyVersion
    if (-not $v) { return $true }   # unknown version: let scrcpy itself report problems
    if ($v -ge (ConvertTo-Version4 $minVersion)) { return $true }
    Show-Balloon (T "ScrcpyErrTitle") (T "ScrcpyTooOld" @($minVersion, ($v.ToString()))) ([System.Windows.Forms.ToolTipIcon]::Warning)
    return $false
}

function Test-AndroidAtLeast([int]$sdk, [string]$label) {
    if ($script:DeviceCaps -and $script:DeviceCaps.Sdk -gt 0 -and $script:DeviceCaps.Sdk -lt $sdk) {
        Show-Balloon "scrcpy" (T "NeedAndroid" @($label)) ([System.Windows.Forms.ToolTipIcon]::Warning)
        return $false
    }
    return $true
}

# --- Starting scrcpy. Every start is watched: a failure is shown with its reason. ---
function Get-ScrcpyRecordPath([string]$extension) {
    return (Join-Path (Get-ResultsDirectory) ("ScrcpyRec_$(Get-SafeFileName $script:ActiveModel)_" + (Get-Date).ToString("yyyy-MM-dd_HH-mm-ss") + $extension))
}

function Start-ScrcpyRun([string]$kind, [string]$arguments, [hashtable]$info) {
    try {
        $info.Serial = $script:ActiveSerial
        [void](Start-ToolRun $kind $script:ScrcpyPath "-s `"$($script:ActiveSerial)`" $arguments".Trim() $info)
        return $true
    } catch {
        Write-AppLog "scrcpy $kind" $_
        Show-Balloon (T "ScrcpyErrTitle") $_.Exception.Message ([System.Windows.Forms.ToolTipIcon]::Error)
        return $false
    }
}

function Start-ScrcpyProfile([string]$mode) {
    if (-not (Get-RequiredSerial 'scrcpy') -or -not (Find-Scrcpy)) { return }
    switch ($mode) {
        "screenoff" { [void](Start-ScrcpyRun 'mirror' '--turn-screen-off --stay-awake' @{ HasWindow = $true }) }
        "wifi"      { [void](Start-ScrcpyRun 'mirror' '-m 1024 -b 2M --max-fps=30' @{ HasWindow = $true }) }
        "record"    {
            $file = Get-ScrcpyRecordPath '.mp4'
            if (Start-ScrcpyRun 'scrcpyrec' "--record=`"$file`"" @{ HasWindow = $true; File = $file; Name = (Split-Path $file -Leaf) }) {
                Show-Balloon (T "ScrcpyRecStartTitle") (T "ScrcpyRecStartBody" @((Split-Path $file -Leaf))) ([System.Windows.Forms.ToolTipIcon]::Info)
            }
        }
        default     { [void](Start-ScrcpyRun 'mirror' '' @{ HasWindow = $true }) }
    }
}

function Get-AudioRecording { return ($script:ToolRuns | Where-Object { $_.Kind -eq 'scrcpyrec' -and -not $_.HasWindow } | Select-Object -First 1) }

function Start-ScrcpyExtra([string]$mode) {
    if ($mode -eq "audiorec" -and (Get-AudioRecording)) { Stop-ToolRun (Get-AudioRecording); return }
    if (-not (Get-RequiredSerial 'scrcpy') -or -not (Find-Scrcpy)) { return }
    switch ($mode) {
        "audiorec"   { Start-AudioRecording }
        "camera"     {
            if ((Test-ScrcpyAtLeast "2.2") -and (Test-AndroidAtLeast 31 "Android 12")) { [void](Start-ScrcpyRun 'mirror' '--video-source=camera --no-audio' @{ HasWindow = $true }) }
        }
        "newdisplay" { Start-VirtualDisplay }
        "otg"        { Start-ScrcpyOtg }
    }
}

function Start-AudioRecording {
    if (-not (Test-ScrcpyAtLeast "2.0")) { return }
    $v = Get-ScrcpyVersion
    $noWindow = if ($v -and $v -lt (ConvertTo-Version4 "2.5")) { "--no-display" } else { "--no-playback" }
    $audio = if ($script:DeviceCaps -and $script:DeviceCaps.Sdk -gt 0 -and $script:DeviceCaps.Sdk -lt 30) { " --no-audio" } else { "" }
    # MKV stays playable even when the recording is stopped abruptly
    $file = Get-ScrcpyRecordPath '.mkv'
    if (Start-ScrcpyRun 'scrcpyrec' "$noWindow --record=`"$file`" --record-format=mkv$audio" @{ File = $file; Name = (Split-Path $file -Leaf) }) {
        Show-Balloon (T "ScrcpyRecStartTitle") (T "ScrcpyAudioRecStarted" @((Split-Path $file -Leaf))) ([System.Windows.Forms.ToolTipIcon]::Info)
    }
}

function Start-VirtualDisplay {
    if (-not (Test-ScrcpyAtLeast "3.0") -or -not (Test-AndroidAtLeast 29 "Android 10")) { return }
    $pkg = Show-CommandInputDialog (T "ScrcpyNewDispTitle") (T "ScrcpyNewDispPrompt") "" { param($text) if ($text -and $text -notmatch '^[A-Za-z0-9_.]+$') { T "PhoneValueInvalid" } }
    if ($null -eq $pkg) { return }
    $extra = if ($pkg) { " --start-app=$pkg" } else { "" }
    [void](Start-ScrcpyRun 'mirror' "--new-display$extra" @{ HasWindow = $true })
}

function Start-ScrcpyOtg {
    $serial = $script:ActiveSerial
    if (-not (Test-ScrcpyAtLeast "1.24")) { return }
    if ((Get-AdbTransport $serial) -ne 'USB') { Show-Balloon "scrcpy OTG" (T "OtgUsbOnly") ([System.Windows.Forms.ToolTipIcon]::Warning); return }
    if (Test-JobsRunning) { Show-BusyMessage; return }
    if (-not (Confirm-SafeAction (T "OtgConfirm") "scrcpy OTG")) { return }
    # OTG needs exclusive USB access: everything that talks to adb pauses until scrcpy closes
    Stop-AdbReads
    Stop-DeviceTracker
    Stop-CrashWatcher
    [void](Invoke-AdbUtf8 "kill-server" 4000)
    try { $script:OtgProcess = Start-HiddenTool $script:ScrcpyPath "--otg -s `"$serial`"" }
    catch {
        Write-AppLog 'scrcpy OTG' $_
        Show-Balloon (T "ScrcpyErrTitle") $_.Exception.Message ([System.Windows.Forms.ToolTipIcon]::Error)
        Request-StatusRefresh $false
        return
    }
    Set-TrayState 'waiting' (T "OtgTray")
    Show-Balloon "scrcpy OTG" (T "OtgStarted") ([System.Windows.Forms.ToolTipIcon]::Info)
}

function Complete-OtgSession {
    $p = $script:OtgProcess
    $script:OtgProcess = $null
    $p.Dispose()
    $script:TrackerLastStart = [DateTime]::MinValue
    $script:LastState = "retry"
    Show-Balloon "scrcpy OTG" (T "OtgEnded") ([System.Windows.Forms.ToolTipIcon]::Info)
    [void](Start-AdbAsync 'restart2' 'start-server' 8000 { param($reply, $ctx) Request-StatusRefresh $false })
}

# --- What happened when scrcpy ended ---
function Get-ScrcpyFailure($run) {
    # Empty when scrcpy ended normally or the user stopped it. Exit code 2: the phone was disconnected.
    if ($run.Cancelled -or $run.ExitCode -eq 0) { return '' }
    if ($run.ExitCode -eq 2 -and ((Get-Date) - $run.Started).TotalSeconds -gt 5) { return (T 'ScrcpyLost') }
    $all = "$($run.ErrText)`n$($run.OutText)"
    $errors = @(($all -split "`r?`n") | Where-Object { $_ -match 'ERROR' })
    $reason = if ($errors.Count) { Get-LastLine $errors[-1] } else { Get-LastLine $all }
    if (-not $reason) { $reason = "code $($run.ExitCode)" }
    $hint = if ($all -match '(?i)could not find any adb device|device .* not found|unauthorized|disconnected') { T 'ScrcpyHintPhone' }
        elseif ($all -match '(?i)encoder|MediaCodec') { T 'ScrcpyHintEncoder' } else { T 'ScrcpyHintOther' }
    return "$reason $hint"
}

function Complete-MirrorRun($run) {
    $problem = Get-ScrcpyFailure $run
    if ($problem) { Write-AppLog "scrcpy ended with code $($run.ExitCode)"; Complete-Job (T 'ScrcpyErrTitle') (T 'ScrcpyMirrorFail' @($problem)) 'error' }
}

function Complete-ScrcpyRecording($run) {
    $problem = Get-ScrcpyFailure $run
    $size = if ([IO.File]::Exists($run.File)) { [IO.FileInfo]::new($run.File).Length } else { 0 }
    if ($size -gt 1024) {
        # Ended by force: an MP4 file may miss its end and not play.
        if ($run.Killed -and $run.File -like '*.mp4') { $problem = T 'RecCutShort' }
        $body = T "RecSavedBody" @((Split-Path $run.File -Leaf), (Format-FileSize $size))
        if ($problem) { Complete-Job (T "RecSavedTitle") "$body $problem" 'warn' $run.File } else { Complete-Job (T "RecSavedTitle") $body 'ok' $run.File }
        return
    }
    Remove-FileQuiet @($run.File)
    Complete-Job (T "ScrcpyErrTitle") $(if ($problem) { T 'ScrcpyRecFail' @($problem) } else { T "ScrcpyRecEmpty" }) 'error'
}

# --- gnirehtet: the phone uses the computer's internet over USB (reverse tethering) ---
function Switch-Gnirehtet {
    if ($script:GnirehtetProcess) { Stop-Gnirehtet $true; return }
    $serial = Get-RequiredSerial 'gnirehtet'
    if (-not $serial) { return }
    if (-not (Find-Gnirehtet)) {
        $script:GnirehtetPath = Select-ExeManual (T "SelectGnirTitle") "gnirehtet.exe|gnirehtet.exe" $script:GnirehtetConfigFile
        if (-not $script:GnirehtetPath) { return }
    }
    $dir = Split-Path -Parent $script:GnirehtetPath
    if (-not (Test-Path -LiteralPath (Join-Path $dir "gnirehtet.apk"))) { Show-Balloon "gnirehtet" (T "GnirNoApk") ([System.Windows.Forms.ToolTipIcon]::Warning); return }
    try {
        $script:GnirehtetSerial = $serial
        $script:GnirehtetStarted = Get-Date
        $script:GnirehtetProcess = Start-HiddenTool $script:GnirehtetPath "run `"$serial`"" $dir
        Show-Balloon "gnirehtet" (T "GnirStarted") ([System.Windows.Forms.ToolTipIcon]::Info)
    } catch {
        Write-AppLog "gnirehtet start" $_
        Show-Balloon "gnirehtet" $_.Exception.Message ([System.Windows.Forms.ToolTipIcon]::Error)
        $script:GnirehtetProcess = $null
    }
}

function Stop-Gnirehtet([bool]$notifyUser = $false) {
    if (-not $script:GnirehtetProcess) { return }
    $p = $script:GnirehtetProcess
    $script:GnirehtetProcess = $null
    $ok = $false
    try {
        if (-not $p.HasExited) { $p.Kill() }
        $ok = $p.WaitForExit(1500)
    } catch { Write-AppLog 'Stop gnirehtet' $_ }
    if ($ok) { $p.Dispose() } else { $script:GnirehtetProcess = $p }
    if ($ok -and $script:GnirehtetSerial -and $script:GnirehtetPath) {
        $reply = Invoke-ToolCapture $script:GnirehtetPath "stop `"$($script:GnirehtetSerial)`"" 8000 (Split-Path -Parent $script:GnirehtetPath)
        $ok = ($null -ne $reply.ExitCode -and $reply.ExitCode -eq 0 -and $reply.Text -notmatch 'ERROR|failed|denied|offline')
    } else { $ok = $false }
    if ($notifyUser) {
        if ($ok) { Complete-Job 'gnirehtet' (T 'GnirStopped') 'ok' '' $script:GnirehtetSerial }
        else { Complete-Job 'gnirehtet' (T 'LinkStopUnknown') 'warn' '' $script:GnirehtetSerial }
    }
}

# --- Watching external programs that may end by themselves ---
function Update-ExternalTools {
    Update-ToolRuns
    if ($script:GnirehtetProcess -and $script:GnirehtetProcess.HasExited) {
        $script:GnirehtetProcess.Dispose()
        $script:GnirehtetProcess = $null
        Complete-Job 'gnirehtet' (T 'LinkStopUnknown') 'warn' '' $script:GnirehtetSerial
    }
    if ($script:OtgProcess -and $script:OtgProcess.HasExited) { Complete-OtgSession }
}

# --- Smart plug at charge limit (Shelly / Tasmota / Home Assistant) ---
function Get-SmartPlugRequest([string]$type, [string]$plugHost, [string]$entity, [bool]$on) {
    $h = ([string]$plugHost).Trim().TrimEnd('/')
    $plainHost = '^[A-Za-z0-9.\-]+(:\d{1,5})?$'
    switch ($type) {
        "Shelly1" {
            if ($h -notmatch $plainHost) { return $null }
            return @{ Method = "GET"; Uri = "http://$h/relay/0?turn=$(if ($on) { 'on' } else { 'off' })"; Body = $null; Token = $false }
        }
        "Shelly2" {
            if ($h -notmatch $plainHost) { return $null }
            return @{ Method = "GET"; Uri = "http://$h/rpc/Switch.Set?id=0&on=$(if ($on) { 'true' } else { 'false' })"; Body = $null; Token = $false }
        }
        "Tasmota" {
            if ($h -notmatch $plainHost) { return $null }
            return @{ Method = "GET"; Uri = "http://$h/cm?cmnd=Power%20$(if ($on) { 'On' } else { 'Off' })"; Body = $null; Token = $false }
        }
        "HomeAssistant" {
            if ($h -notmatch '^https://[A-Za-z0-9.\-]+(:\d{1,5})?$') { return $null }
            if ($entity -notmatch '^[a-z_]+\.[a-z0-9_]+$') { return $null }
            $svc = if ($on) { "turn_on" } else { "turn_off" }
            return @{ Method = "POST"; Uri = "$h/api/services/homeassistant/$svc"; Body = "{`"entity_id`":`"$entity`"}"; Token = $true }
        }
    }
    return $null
}

function Get-PlugToken {
    if (-not $script:PlugTokenEnc) { return "" }
    try {
        # DPAPI: readable only by this Windows user on this PC
        $sec = ConvertTo-SecureString $script:PlugTokenEnc -ErrorAction Stop
        $bstr = [System.Runtime.InteropServices.Marshal]::SecureStringToBSTR($sec)
        try { return [System.Runtime.InteropServices.Marshal]::PtrToStringBSTR($bstr) } finally { [System.Runtime.InteropServices.Marshal]::ZeroFreeBSTR($bstr) }
    } catch {
        Write-AppLog "Plug token cannot be decrypted (other user or PC?)" $_
        return ""
    }
}

function Set-PlugToken([string]$plain) {
    $script:PlugOrigin = $script:PlugHost.TrimEnd('/')
    if (-not $plain) { $script:PlugTokenEnc = ""; return }
    $ss = New-Object System.Security.SecureString
    foreach ($ch in $plain.ToCharArray()) { $ss.AppendChar($ch) }
    $ss.MakeReadOnly()
    # DPAPI (current Windows user) - the token is never written in plain text
    $script:PlugTokenEnc = ConvertFrom-SecureString $ss
    $ss.Dispose()
}

function New-SmartPlugCall([string]$type, [string]$plugHost, [string]$entity, [string]$token, [bool]$on) {
    # Returns @{ Request } or @{ Error }. Redirects are refused: the token must not follow to another host.
    $req = Get-SmartPlugRequest $type $plugHost $entity $on
    if (-not $req) { return @{ Error = (T "PlugBadConfig") } }
    $headers = @{}
    if ($req.Token) {
        if (-not $token) { return @{ Error = (T "PlugNoToken") } }
        if ($req.Uri -notmatch '^https://') { return @{ Error = (T 'PlugBadConfig') } }
        $headers["Authorization"] = "Bearer $token"
    }
    $base = $plugHost.Trim().TrimEnd('/')
    $stateUri = switch ($type) {
        'Shelly1'       { "http://$base/relay/0" }
        'Shelly2'       { "http://$base/rpc/Switch.GetStatus?id=0" }
        'Tasmota'       { "http://$base/cm?cmnd=Power" }
        'HomeAssistant' { "$base/api/states/$entity" }
    }
    return @{ Request = @{ Uri = $req.Uri; Method = $req.Method; Body = $req.Body; Headers = $headers; NoRedirect = $true }
              Verify = @{ Uri = $stateUri; Method = 'GET'; Headers = $headers; NoRedirect = $true }
              Type = $type; Entity = $entity; On = $on }
}

function Test-PlugState($call, $reply) {
    if (-not $reply.Success -or -not $reply.Text) { return $false }
    try { $state = ConvertFrom-Json -InputObject $reply.Text -ErrorAction Stop } catch { return $false }
    if ($state -is [array] -or $state.error) { return $false }
    $expected = if ($call.On) { 'on' } else { 'off' }
    switch ($call.Type) {
        'Shelly1' { return ($state.ison -is [bool] -and $state.ison -eq $call.On) }
        'Shelly2' { return ($state.output -is [bool] -and $state.output -eq $call.On) }
        'Tasmota' { return ($state.POWER -is [string] -and $state.POWER -eq $expected) }
        'HomeAssistant' { return ($state.entity_id -ceq $call.Entity -and $state.state -eq $expected) }
    }
    return $false
}

function New-ConfiguredPlugCall([bool]$on) {
    if (-not $script:PlugType -or $script:PlugType -eq "None") { return @{ Error = (T 'PlugBadConfig') } }
    if ($script:PlugType -eq 'HomeAssistant' -and $script:PlugHost.TrimEnd('/') -ne $script:PlugOrigin) { return @{ Error = (T 'PlugNoToken') } }
    return (New-SmartPlugCall $script:PlugType $script:PlugHost $script:PlugEntity (Get-PlugToken) $on)
}

function Invoke-SmartPlug([bool]$on) {
    # Waits for the answer: only for user commands and for closing the program.
    $call = New-ConfiguredPlugCall $on
    if ($call.Error) { return @{ Ok = $false; Msg = $call.Error } }
    if (Test-AsyncPending 'plug*') { return @{ Ok = $false; Msg = (T 'PlugBusy') } }
    $r = Invoke-HttpAndWait $call.Request 5000 (T 'WaitPlug')
    if (-not $r.Success) { return @{ Ok = $false; Msg = $r.Error } }
    $ok = Test-PlugState $call (Invoke-HttpAndWait $call.Verify 5000 (T 'WaitPlug'))
    return @{ Ok = $ok; Msg = $(if ($ok) { T 'PlugTestOk' } else { T 'PlugNotVerified' }) }
}

function Start-SmartPlugAsync([bool]$on, [scriptblock]$onDone, [hashtable]$ctx) {
    $call = New-ConfiguredPlugCall $on
    if ($call.Error) { & $onDone @{ Success = $false; Error = $call.Error; NotSent = $true } $ctx; return }
    Start-PlugOperation 'plug' $call $onDone $ctx
}

function Start-PlugOperation([string]$key, $call, [scriptblock]$done, $context) {
    $request = @{ Key = $key; Call = $call; Done = $done; Data = $context }
    if ((Test-AsyncPending 'plug*') -or -not (Start-HttpAsync $key $call.Request 5000 {
        param($reply, $ctx)
        if (-not $reply.Success) { & $ctx.Done $reply $ctx.Data; return }
        # The command was delivered. A failed state query must never be treated as NotSent.
        if (-not (Start-HttpAsync $ctx.Key $ctx.Call.Verify 5000 {
            param($reply, $ctx)
            $verified = Test-PlugState $ctx.Call $reply
            & $ctx.Done @{ Success = $verified; Error = $(if (-not $verified) { T 'PlugNotVerified' }) } $ctx.Data
        } $ctx)) { & $ctx.Done @{ Success = $false; Error = (T 'PlugNotVerified') } $ctx.Data }
    } $request)) { & $done @{ Success = $false; Error = (T 'PlugBusy'); NotSent = $true } $context }
}

$script:PlugTypes = @("None", "Shelly1", "Shelly2", "Tasmota", "HomeAssistant")

function Get-PlugFormProblem([string]$type, [string]$plugHost, [string]$entity, [string]$token) {
    # Which field has to be corrected and what to type there. Nothing when the settings are complete.
    if ($type -eq 'None') { return $null }
    if ($type -ne 'HomeAssistant') {
        if (Get-SmartPlugRequest $type $plugHost '' $false) { return $null }
        return @{ Field = 'Host'; Text = (T 'PlugErrHost') }
    }
    if (-not (Get-SmartPlugRequest $type $plugHost 'switch.test' $false)) { return @{ Field = 'Host'; Text = (T 'PlugErrHaHost') } }
    if (-not (Get-SmartPlugRequest $type $plugHost $entity $false)) { return @{ Field = 'Entity'; Text = (T 'PlugErrEntity') } }
    if (-not $token) { return @{ Field = 'Token'; Text = (T 'PlugNoToken') } }
    return $null
}

function Get-PlugFormValues($ui) {
    $plugHost = $ui.Host.Text.Trim()
    $token = if ($ui.Token.Text) { $ui.Token.Text } elseif ($plugHost.TrimEnd('/') -eq $script:PlugOrigin) { Get-PlugToken } else { '' }
    return @{ Type = $script:PlugTypes[$ui.Type.SelectedIndex]; Host = $plugHost; Entity = $ui.Entity.Text.Trim(); Token = $token }
}

function Test-PlugForm($ui) {
    # Shows the problem under the fields and moves the cursor there; the window stays open.
    $v = Get-PlugFormValues $ui
    $problem = Get-PlugFormProblem $v.Type $v.Host $v.Entity $v.Token
    $ui.Error.ForeColor = (Get-AppTheme).Color.Danger
    if ($problem) { $ui.Error.Text = $problem.Text; [void]$ui[$problem.Field].Focus(); return $null }
    $ui.Error.Text = ''
    return $v
}

function Start-PlugFormTest($ui, [bool]$on) {
    $v = Test-PlugForm $ui
    if (-not $v -or $v.Type -eq 'None') { return }
    $ui.Error.ForeColor = (Get-AppTheme).Color.Muted
    $ui.Error.Text = T 'PlugTesting'
    $call = New-SmartPlugCall $v.Type $v.Host $v.Entity $v.Token $on
    if ($call.Error) { $ui.Error.Text = $call.Error; return }
    Start-PlugOperation 'plugtest' $call {
        param($reply, $ctx)
        if ($ctx.Label.IsDisposed) { return }
        $theme = Get-AppTheme
        $ctx.Label.ForeColor = if ($reply.Success) { $theme.Color.Success } else { $theme.Color.Danger }
        $ctx.Label.Text = T 'PlugTestResult' @($(if ($reply.Success) { T 'PlugTestOk' } else { $reply.Error }))
    } @{ Label = $ui.Error }
}

function New-SmartPlugForm {
    $form = New-AppForm (T "PlugTitle") 520 380 -Resizable
    $form.MinimumSize = New-Object System.Drawing.Size(460, 400)
    $selected = [Math]::Max(0, [Array]::IndexOf($script:PlugTypes, [string]$script:PlugType))
    $ui = @{
        Type   = New-AppComboBox (T "PlugLblType") @((T "PlugTypeNone"), "Shelly (Gen1)", "Shelly Plus / Pro (Gen2+)", "Tasmota", "Home Assistant") $selected
        Host   = New-AppTextBox (T "PlugLblHost") $script:PlugHost
        Entity = New-AppTextBox (T "PlugLblEntity") $script:PlugEntity
        Token  = New-AppTextBox (T "PlugLblToken")
        AutoOn = New-AppCheckBox (T "PlugAutoOn") $script:PlugAutoOn
        Error  = New-AppLabel '' 'Danger'
    }
    $ui.Token.UseSystemPasswordChar = $true
    $grid = New-AppGrid @('auto', '100%')
    $help = New-AppLabel (T "PlugHelp") 'Muted'
    $help.MaximumSize = New-Object System.Drawing.Size(480, 0)
    $ui.Error.MaximumSize = $help.MaximumSize
    $tokenHint = New-AppLabel $(if ($script:PlugTokenEnc) { T "PlugTokenSaved" } else { T "PlugTokenHint" }) 'Muted'
    $tokenHint.MaximumSize = New-Object System.Drawing.Size(330, 0)
    $lblEntity = New-AppLabel (T "PlugLblEntity")
    $lblToken = New-AppLabel (T "PlugLblToken")
    Add-GridRow $grid @((New-AppLabel (T "PlugLblType")), $ui.Type)
    Add-GridRow $grid @((New-AppLabel (T "PlugLblHost")), $ui.Host)
    Add-GridRow $grid @($lblEntity, $ui.Entity)
    Add-GridRow $grid @($lblToken, $ui.Token)
    Add-GridRow $grid @($null, $tokenHint)
    Add-GridRow $grid @($ui.AutoOn) -Span 2
    Add-GridRow $grid @($help) -Span 2
    Add-GridRow $grid @($ui.Error) -Span 2
    Add-GridRow $grid @($null) '100%'
    $ui.HaOnly = @($lblEntity, $ui.Entity, $lblToken, $ui.Token, $tokenHint)
    $form.Controls.Add($grid)
    $form.Tag = $ui
    return $form
}

function Update-PlugFormFields($ui) {
    $isHa = ($script:PlugTypes[$ui.Type.SelectedIndex] -eq 'HomeAssistant')
    foreach ($c in $ui.HaOnly) { $c.Visible = $isHa }
    $ui.Host.Enabled = ($ui.Type.SelectedIndex -gt 0)
    $ui.Error.Text = ''
}

function Test-PlugChange($ui) {
    # A plug that is switched off now must be switched on before its address is replaced, or the user drops it.
    if (-not @($script:Recovery.Values | Where-Object { $_.Kind -eq 'plug' }).Count) { return $true }
    $v = Get-PlugFormValues $ui
    if ($v.Type -eq $script:PlugType -and $v.Host -eq $script:PlugHost -and $v.Entity -ceq [string]$script:PlugEntity) { return $true }
    return (Resolve-ChargeRecovery)
}

function Show-SmartPlugDialog {
    $form = New-SmartPlugForm
    $ui = $form.Tag
    $ui.Type.Add_SelectedIndexChanged({ Update-PlugFormFields $ui })
    $testOff = New-AppButton (T "PlugTestOff") 'Secondary' { Start-PlugFormTest $ui $false }
    $testOn = New-AppButton (T "PlugTestOn") 'Secondary' { Start-PlugFormTest $ui $true }
    $save = New-AppButton (T "BtnSave") 'Primary' { if ((Test-PlugForm $ui) -and (Test-PlugChange $ui)) { $form.DialogResult = 'OK' } }
    $cancel = New-AppButton (T "BtnCancel")
    $cancel.DialogResult = 'Cancel'
    $form.Controls.Add((New-ButtonRow @($testOff, $testOn, $save, $cancel)))
    $form.AcceptButton = $save
    $form.CancelButton = $cancel
    try {
        Update-PlugFormFields $ui
        if ((Show-AppDialog $form) -ne 'OK') { return }
        Save-SmartPlugForm $ui
    } finally {
        Stop-AsyncCalls 'plugtest'
        $form.Dispose()
    }
}

function Save-SmartPlugForm($ui) {
    $v = Get-PlugFormValues $ui
    $script:PlugType   = $v.Type
    $script:PlugHost   = $v.Host
    $script:PlugEntity = $v.Entity
    $script:PlugAutoOn = $ui.AutoOn.Checked
    if ($ui.Token.Text) { Set-PlugToken $ui.Token.Text }
    if ($v.Type -ne "HomeAssistant") { $script:PlugTokenEnc = "" }
    Save-MonitorConfig
    if ($script:ConfigSaved) { Show-Balloon (T "PlugTitle") (T "PlugSaved") ([System.Windows.Forms.ToolTipIcon]::Info) }
}

# --- Self-update integrity: SHA-256 from GitHub (asset digest or checksum file) ---
function Get-Sha256FromChecksumText([string]$text, [string]$fileName, [bool]$allowBareHash = $true) {
    $lines = @(([string]$text -split "`r?`n") | Where-Object { $_.Trim() })
    foreach ($ln in $lines) {
        if ($ln -match '^\s*([0-9a-fA-F]{64})\s+\*?(.+?)\s*$') {
            if ($matches[2] -ieq $fileName) { return $matches[1].ToLowerInvariant() }
        }
    }
    if ($allowBareHash -and $lines.Count -eq 1 -and $lines[0].Trim() -match '^[a-fA-F0-9]{64}$') { return $lines[0].Trim().ToLowerInvariant() }
    return $null
}

function Get-ReleaseAssetSha256($rel, $asset) {
    if ($asset.digest -and ([string]$asset.digest) -match '^sha256:([0-9a-fA-F]{64})$') { return $matches[1].ToLowerInvariant() }
    $assets = @($rel.assets)
    $side = $assets | Where-Object { $_.name -ieq ([string]$asset.name + ".sha256") } | Select-Object -First 1
    if (-not $side) { $side = $assets | Where-Object { $_.name -match '(?i)^(SHA256SUMS|checksums)(\.txt)?$' } | Select-Object -First 1 }
    if (-not $side -or -not $side.browser_download_url) { return $null }
    $reply = Invoke-HttpAndWait @{ Uri = [string]$side.browser_download_url } 15000 (T 'WaitDownload' @([string]$side.name))
    if (-not $reply.Success) { Write-AppLog "Checksum download: $($reply.Error)"; return $null }
    return (Get-Sha256FromChecksumText $reply.Text ([string]$asset.name) ($side.name -ieq ($asset.name + ".sha256")))
}

# Disconnect host sessions and request USB mode for classic tcpip connections.
function Disconnect-AdbWifiSecure {
    # Never switch another phone to USB merely because it also uses 5555.
    $endpoint = $script:TcpEndpoint
    $ok = $true
    if ($endpoint) {
        $found = @($script:ConnectedDevices | Where-Object { $_.Type -eq 'Wi-Fi' -and $_.Serial -ceq $endpoint })
        $ok = $false
        if ($found.Count -eq 1) {
            $identity = Invoke-AdbUtf8 "-s `"$endpoint`" shell getprop ro.serialno" 4000
            if ($identity.Cancelled) { return $false }
            if ($identity.Success -and $script:TcpOwner -and $identity.Output.Trim() -ceq $script:TcpOwner) {
                $reply = Invoke-AdbUtf8 "-s `"$endpoint`" usb" 5000
                if ($reply.Cancelled) { return $false }
                $ok = (Test-AdbSuccess $reply) -and $reply.Output -match 'restarting in USB mode'
                if ($ok) { $script:TcpEndpoint = ''; $script:TcpOwner = ''; Save-MonitorConfig }
            }
        }
    }
    $disconnect = Invoke-AdbUtf8 'disconnect' 4000
    if ($disconnect.Cancelled) { return $false }
    $check = Invoke-AdbUtf8 'devices' 4000
    $left = @($check.Output -split "`r?`n" | ForEach-Object { ConvertFrom-AdbDeviceLine $_.Trim() } | Where-Object { $_ -and $_.Type -eq 'Wi-Fi' })
    return ($ok -and (Test-AdbSuccess $disconnect) -and $check.Success -and $left.Count -eq 0)
}

# --- mDNS discovery of phones with Wireless debugging (Android 11+) ---
function ConvertFrom-MdnsServices([string]$text) {
    $list = @()
    foreach ($raw in ([string]$text -split "`r?`n")) {
        if ($raw -match '^\s*(.+?)\s+(_adb-tls-connect|_adb-tls-pairing|_adb)\._tcp\.?\s+(\d{1,3}(?:\.\d{1,3}){3}):(\d{1,5})\s*$') {
            $kind = switch ($matches[2]) { "_adb-tls-pairing" { "pair" } default { "connect" } }
            $address = "$($matches[3]):$($matches[4])"
            if (Test-PairAddress $address) { $list += @{ Name = $matches[1]; Kind = $kind; Address = $address } }
        }
    }
    return $list
}

function Request-MdnsList($ui) {
    # The search takes a few seconds, so the list fills in while the window stays usable.
    $ui.Status.Text = T 'MdnsSearching'
    $ui.Refresh.Enabled = $false
    $started = Start-AdbAsync 'mdns' 'mdns services' 8000 { param($reply, $ctx) Complete-MdnsList $reply $ctx.Ui } @{ Ui = $ui }
    if (-not $started) { $ui.Refresh.Enabled = $true }
}

function Complete-MdnsList($reply, $ui) {
    if ($ui.Form.IsDisposed) { return }
    $ui.Found = @(if ($reply.Success) { ConvertFrom-MdnsServices $reply.Output })
    $ui.List.Items.Clear()
    foreach ($svc in $ui.Found) {
        $row = $ui.List.Items.Add($svc.Address)
        [void]$row.SubItems.Add($(if ($svc.Kind -eq 'pair') { T 'MdnsTagPair' } else { T 'MdnsTagConnect' }))
        [void]$row.SubItems.Add($svc.Name)
    }
    $ui.Refresh.Enabled = $true
    $ui.Go.Enabled = $false
    $ui.Status.Text = if (-not $reply.Success) { T 'MdnsFail' @((Format-ShortText $reply.Error 100)) } elseif ($ui.Found.Count) { T 'MdnsCount' @($ui.Found.Count) } else { T 'MdnsNone' }
}

function Connect-MdnsSelection($ui) {
    if ($ui.List.SelectedIndices.Count -eq 0 -or (Test-AsyncPending 'mdns-connect')) { return }
    $svc = $ui.Found[$ui.List.SelectedIndices[0]]
    if (-not (Test-PairAddress $svc.Address)) { return }
    if ($svc.Kind -eq 'pair') { $ui.Next = 'pair'; $ui.PairAddress = $svc.Address; $ui.Form.DialogResult = 'OK'; return }
    $ui.Status.Text = T 'PairConnecting' @($svc.Address)
    $ui.Go.Enabled = $false
    [void](Start-AdbAsync 'mdns-connect' "connect $($svc.Address)" 8000 {
        param($reply, $ctx)
        if ($ctx.Ui.Form.IsDisposed) { return }
        if ($reply.Output -match '^(already )?connected to') {
            Show-Balloon "ADB Wi-Fi" (T "MdnsConnected" @($ctx.Address)) ([System.Windows.Forms.ToolTipIcon]::Info)
            Request-StatusRefresh $false
            $ctx.Ui.Form.DialogResult = 'OK'
            return
        }
        $ctx.Ui.Go.Enabled = $true
        $ctx.Ui.Status.Text = T "MdnsConnectFail" @($ctx.Address, (Format-ShortText ($reply.Output + ' ' + $reply.Error) 120))
    } @{ Ui = $ui; Address = $svc.Address })
}

function New-WifiForm {
    $form = New-AppForm (T "MdnsTitle") 560 400 -Resizable
    $form.MinimumSize = New-Object System.Drawing.Size(480, 340)
    $list = New-Object System.Windows.Forms.ListView
    $list.Dock = 'Fill'
    $list.View = 'Details'
    $list.FullRowSelect = $true
    $list.MultiSelect = $false
    $list.HideSelection = $false
    $list.AccessibleName = T "MdnsTitle"
    [void]$list.Columns.Add((T 'MdnsColAddress'), 150)
    [void]$list.Columns.Add((T 'MdnsColState'), 130)
    [void]$list.Columns.Add((T 'MdnsColName'), 220)
    $ui = @{
        Form = $form; List = $list; Found = @(); Next = ''; PairAddress = ''
        Status  = New-AppLabel (T 'MdnsSearching') 'Muted'
        Refresh = New-AppButton (T "BtnRefresh")
        Go      = New-AppButton (T "MdnsConnect") 'Primary'
        Usb     = New-AppButton (T "WifiBtnFromUsb")
        Code    = New-AppButton (T "WifiBtnCode")
    }
    $hint = New-AppLabel (T "MdnsHint") 'Muted'
    $hint.MaximumSize = New-Object System.Drawing.Size(528, 0)
    $ui.Status.MaximumSize = $hint.MaximumSize
    $grid = New-AppGrid @('100%')
    Add-GridRow $grid @($hint)
    Add-GridRow $grid @((New-ButtonRow @($ui.Usb, $ui.Code) -Left))
    Add-GridRow $grid @($list) '100%'
    Add-GridRow $grid @($ui.Status)
    $close = New-AppButton (T "BtnClose")
    $close.DialogResult = 'Cancel'
    $ui.Go.Enabled = $false
    $form.Controls.Add($grid)
    $form.Controls.Add((New-ButtonRow @($ui.Go, $ui.Refresh, $close)))
    $form.CancelButton = $close
    $form.Tag = $ui
    return $form
}

function Show-WifiDialog {
    # One place for every way to connect without a cable: from USB, from the list, with a pairing code.
    $form = New-WifiForm
    $ui = $form.Tag
    $ui.Refresh.Add_Click({ Request-MdnsList $ui })
    $ui.Go.Add_Click({ Connect-MdnsSelection $ui })
    $ui.List.Add_DoubleClick({ Connect-MdnsSelection $ui })
    $ui.List.Add_SelectedIndexChanged({ $ui.Go.Enabled = ($ui.List.SelectedIndices.Count -gt 0) })
    $ui.Usb.Add_Click({ $ui.Next = 'usb'; $form.DialogResult = 'OK' })
    $ui.Code.Add_Click({ $ui.Next = 'pair'; $form.DialogResult = 'OK' })
    $form.Add_Shown({ Request-MdnsList $ui })
    try { [void](Show-AppDialog $form) }
    finally { Stop-AsyncCalls 'mdns*'; $form.Dispose() }
    if ($ui.Next -eq 'usb') { Connect-AdbWifi }
    if ($ui.Next -eq 'pair') { Pair-AdbWifi11 $ui.PairAddress }
}

# --- Running jobs and their results (one list for every kind of work, one place to stop it) ---
function Add-JobResult([string]$text, [string]$state = 'ok', [string]$file = '', [string]$serial = $script:JobSerial) {
    # History of the last 20 results. Only the text the user saw is kept, never the command itself.
    if ($script:RecentJobs -isnot [Collections.Queue]) { return }
    if ($serial) { $text = "[$serial] $text" }
    $script:RecentJobs.Enqueue(@{ Text = $text; State = $state; File = $file; Serial = $serial; When = Get-Date })
    while ($script:RecentJobs.Count -gt 20) { [void]$script:RecentJobs.Dequeue() }
}

function Complete-Job([string]$title, [string]$body, [string]$state = 'ok', [string]$file = '', [string]$serial = $script:JobSerial) {
    # state: ok, warn, error, stopped. The balloon disappears, the history entry stays.
    Add-JobResult "$title $([char]0x2014) $body" $state $file $serial
    $icon = switch ($state) { 'ok' { 'Info' } 'error' { 'Error' } default { 'Warning' } }
    Show-Balloon $title $body ([System.Windows.Forms.ToolTipIcon]$icon)
}

function Get-JobName([string]$kind) {
    if ($script:Strings['EN'].ContainsKey("Job_$kind")) { return (T "Job_$kind") }
    return $kind
}

function New-RunningJob([string]$id, [string]$kind, [string]$detail, $started, [bool]$canCancel, $ref, [bool]$blocks = $true) {
    # Blocks: closing the program would lose the result, so the user is asked first.
    $text = Get-JobName $kind
    $serial = if ($ref.Ctx.Serial) { $ref.Ctx.Serial } elseif ($ref.Serial) { $ref.Serial }
              elseif ($id -eq 'screenrec') { $script:ScreenRecSerial } elseif ($id -eq 'gnirehtet') { $script:GnirehtetSerial }
              elseif ($id -eq 'logcat') { $script:LogcatSerial }
    if ($serial) { $text = "[$serial] $text" }
    if ($detail) { $text += ": $detail" }
    $seconds = if ($started) { [int]((Get-Date) - $started).TotalSeconds } else { 0 }
    return @{ Id = $id; Serial = $serial; Kind = $kind; Text = $text; Seconds = $seconds; CanCancel = $canCancel; Ref = $ref; Blocks = $blocks }
}

function Get-ChainDetail($task) {
    $total = $task.ArgList.Count
    if ($task.Kind -eq 'push') {
        $index = $task.Index
        if ($task.Ctx.Parts) { $total = $task.Ctx.Leafs.Count; $index = [int][Math]::Floor($index / 2) }
        $leaf = [string]$task.Ctx.Leafs[[Math]::Min($index, $total - 1)]
        if ($total -gt 1) { return "$leaf ($(T 'JobProgress' @(($index + 1), $total)))" }
        return $leaf
    }
    if ($task.Ctx.Name) { return [string]$task.Ctx.Name }
    if ($task.Ctx.Pkg) { return [string]$task.Ctx.Pkg }
    if ($task.Ctx.Local) { return (Split-Path ([string]$task.Ctx.Local) -Leaf) }
    return [string]$task.Ctx.Kind
}

function Get-RunningJobs {
    $jobs = @()
    foreach ($task in $script:BgTasks.ToArray()) {
        # An interrupted sideload or installation can leave the phone in a bad state, so it has no "Stop".
        $jobs += New-RunningJob $task.Id $task.Kind (Get-ChainDetail $task) $task.Created ($task.Kind -in 'push', 'apkpull', 'recpull' -and -not ($task.Ctx.Parts -and $task.Index % 2)) $task
    }
    foreach ($run in $script:ToolRuns.ToArray()) {
        if ($run.Kind -eq 'mirror') { continue }
        $jobs += New-RunningJob $run.Id $run.Kind $run.Name $run.Started $true $run
    }
    if ($script:ScreenRecProcess) { $jobs += New-RunningJob 'screenrec' 'screenrec' '' $script:ScreenRecStarted $true $null }
    elseif (Test-AsyncPending 'rec:*') { $jobs += New-RunningJob 'screenrec' 'recpull' '' $null $false $null }
    if ($script:PendingDrops.Count) { $jobs += New-RunningJob 'drops' 'drops' '' $null $true $null }
    if ($script:LogcatProcess) { $jobs += New-RunningJob 'logcat' 'logcat' '' $script:LogcatStarted $true $null $false }
    if ($script:GnirehtetProcess) { $jobs += New-RunningJob 'gnirehtet' 'gnirehtet' '' $script:GnirehtetStarted $true $null $false }
    return $jobs
}

function Test-JobsRunning { return (@(Get-RunningJobs).Count -gt 0) }

function Stop-RunningJob([string]$id) {
    $job = Get-RunningJobs | Where-Object { $_.Id -eq $id } | Select-Object -First 1
    if (-not $job -or -not $job.CanCancel) { return $false }
    switch ($job.Id) {
        'screenrec' { Stop-ScreenRecord $false; return $true }
        'logcat'    { Stop-LiveLogcat $false; return $true }
        'gnirehtet' { Stop-Gnirehtet $true; return $true }
        'drops'     { $script:PendingDrops.Clear(); return $true }
    }
    if ($script:ToolRuns.Contains($job.Ref)) { Stop-ToolRun $job.Ref; return $true }
    try {
        $job.Ref.Cancelled = $true
        if ($job.Ref.Proc -and -not $job.Ref.Proc.HasExited) { $job.Ref.Proc.Kill() }
        return $true
    } catch { Write-AppLog 'Stop job' $_; return $false }
}

function Get-BusyText {
    $names = @(Get-RunningJobs | ForEach-Object { $_.Text })
    if ($names.Count -eq 0) { return (T 'BgBusyUpdate') }
    return (T 'BusyJobs' @($names -join ', '))
}

function Show-BusyMessage {
    Show-Balloon 'ADB Monitor' (Get-BusyText) ([System.Windows.Forms.ToolTipIcon]::Warning)
}

# --- Completion of background adb jobs ---
function Get-ChainError($result, [int]$max = 160) {
    if (-not $result) { return '' }
    return (Format-ShortText ([string]$result.Text) $max)
}

function Test-ChainOk($task, $results) {
    return ($results.Count -eq $task.ArgList.Count -and @($results | Where-Object { $null -eq $_.ExitCode -or $_.ExitCode -ne 0 }).Count -eq 0)
}

function Complete-AdbChain($task) {
    $previous = $script:JobSerial
    $script:JobSerial = $task.Ctx.Serial
    try {
    $ctx = $task.Ctx
    $results = @($task.Results | ForEach-Object { $_ })
    if ($task.Kind -eq 'push' -and $ctx.Parts) {
        $results = @(Get-PushResults $ctx $results)
    }
    if ($ctx.TempDir) { Remove-TempDirSafe $ctx.TempDir }
    if ($task.Cancelled) { Complete-CancelledChain $task $results; return }
    switch ($task.Kind) {
        "push"     { Complete-PushJob $ctx $results }
        "apk"      { Complete-ApkJob $task $results }
        "bundle"   { Complete-BundleJob $task $results }
        "sideload" { Complete-SideloadJob $task $results }
        "recpull"  { Complete-RecordingJob $ctx ($results | Select-Object -First 1) }
        "apkpull"  { Complete-ApkExportJob $ctx $results }
        "bridge"   { Start-DelayedCall 'bridge-check' 800 { param($reply, $ctx) if (Test-CallTarget $ctx) { Request-BridgeStatus $false $ctx.Kind } } $ctx }
        default    {
            if (Test-ChainOk $task $results) { Add-JobResult "$(Get-JobName $task.Kind) $([char]0x2014) $(T 'ProcessDone')" 'ok' }
            else { Add-JobResult "$(Get-JobName $task.Kind) $([char]0x2014) $(T 'NotVerified')" 'warn' }
        }
    }
    } finally { $script:JobSerial = $previous }
}

function Complete-CancelledChain($task, $results) {
    # Nothing half-finished stays behind: neither on the computer nor on the phone.
    $ctx = $task.Ctx
    if ($task.Kind -eq 'recpull') { Remove-FileQuiet @($ctx.Local) }
    if ($task.Kind -eq 'apkpull') { Remove-ApkExport $ctx }
    if ($task.Kind -eq 'push') {
        $done = @($results | Where-Object { Test-AdbTransferOk $_ }).Count
        if ($done) { Request-MediaScan $ctx $results }
        # Only the file that was being copied; one that is complete stays.
        if (-not $ctx.Parts -and $results.Count -and -not (Test-AdbTransferOk $results[-1])) { Remove-PartialPush $ctx ($results.Count - 1) }
    }
    $body = switch ($task.Kind) {
        'recpull' { T 'RecPullKept' @((T 'OperationStopped'), $ctx.Remote) }
        'push'    { T 'PushDoneBody' @($done, $ctx.Leafs.Count) }
        default   { Get-ChainDetail $task }
    }
    Complete-Job (T 'JobStopped' @((Get-JobName $task.Kind))) $body 'stopped'
}

function Get-PushResults($ctx, $steps) {
    for ($i = 0; $i -lt $ctx.Leafs.Count; $i++) {
        $upload = $steps[2 * $i]
        $publish = $steps[2 * $i + 1]
        if ((Test-AdbTransferOk $upload) -and $null -ne $publish.ExitCode -and $publish.ExitCode -eq 0 -and
            $publish.Text -match '(?m)^ADB_MONITOR_PUBLISHED\s*$') { $upload; continue }
        if ($upload) { Remove-PartialPush $ctx $i }
        $reason = if ($publish.Text) { $publish.Text } elseif ($upload.ExitCode -ne 0) { $upload.Text } else { T 'NotVerified' }
        if ($ctx.Directories[$i] -and $upload) { $reason = "$reason $($ctx.Parts[$i])" }
        @{ ExitCode = -1; Text = $reason }
    }
}

function Remove-PartialPush($ctx, [int]$index) {
    if (-not $ctx.Parts -or $index -lt 0 -or $index -ge $ctx.Parts.Count -or $ctx.Directories[$index]) { return }
    $part = $ctx.Parts[$index]
    if ($part -cnotmatch '^/sdcard/Download/\.adb-monitor-[0-9a-f]{32}\.part$') { return }
    [void](Start-AdbAsync "rm:$part" "-s `"$($ctx.Serial)`" shell `"rm -f '$part'`"" 5000 { param($reply, $ctx) })
}

function Complete-PushJob($ctx, $results) {
    $bad = @($results | Where-Object { -not (Test-AdbTransferOk $_) })
    $ok = $results.Count - $bad.Count
    if ($ok) { Request-MediaScan $ctx $results }
    if ($bad.Count -eq 0 -and $ok) { Complete-Job (T "PushDoneTitle") (T "PushDoneBody" @($ok, $results.Count)) }
    elseif ($ok) { Complete-Job (T "PushDoneTitle") ((T "PushDoneBody" @($ok, $results.Count)) + " " + (Get-ChainError $bad[-1])) 'warn' }
    else { Complete-Job (T "PushErrTitle") (T "PushErrBody" @((Get-ChainError ($results | Select-Object -Last 1)))) 'error' }
}

function Request-MediaScan($ctx, $results) {
    # Makes new photos and music visible in the phone's gallery. The result is not needed.
    $commands = @()
    for ($i = 0; $i -lt $results.Count; $i++) {
        if (-not (Test-AdbTransferOk $results[$i])) { continue }
        $uri = [System.Uri]::EscapeDataString([string]$ctx.Leafs[$i]).Replace("'", "%27")
        $commands += "am broadcast -a android.intent.action.MEDIA_SCANNER_SCAN_FILE -d 'file:///sdcard/Download/$uri'"
    }
    for ($i = 0; $i -lt $commands.Count; $i += 20) {
        $part = $commands[$i..([Math]::Min($i + 19, $commands.Count - 1))] -join '; '
        [void](Start-AdbAsync "scan:$($ctx.Serial):$i" "-s `"$($ctx.Serial)`" shell `"$part`"" 20000 { param($reply, $ctx) })
    }
}

function Complete-ApkJob($task, $results) {
    $first = $results | Select-Object -First 1
    if (-not $first -or $first.ExitCode -ne 0 -or [string]$first.Text -cnotmatch '(?m)^Success\s*$') {
        Complete-Job (T "ApkErrTitle") (T "ApkErrBody" @($task.Ctx.Name, (Get-ChainError $first))) 'error'
        return
    }
    # Optional OBB data (XAPK): every push after the install must be verified too
    $expected = @($task.ArgList | Where-Object { $_ -match ' push ' }).Count
    $pushed = @($results | Select-Object -Skip 1 | Where-Object { [string]$_.Args -match ' push ' -and (Test-AdbTransferOk $_) }).Count
    if ($pushed -lt $expected) { Complete-Job (T "ApkDoneTitle") (T "ApkObbFail" @($task.Ctx.Name)) 'warn' }
    else { Complete-Job (T "ApkDoneTitle") (T "ApkDoneBody" @($task.Ctx.Name)) }
}

function Complete-BundleJob($task, $results) {
    if (Test-ChainOk $task $results) { Complete-Job (T "ApkDoneTitle") (T "ApkDoneBody" @($task.Ctx.Name)); return }
    Complete-Job (T "ApkErrTitle") (T "ApkErrBody" @($task.Ctx.Name, (Get-ChainError ($results | Select-Object -Last 1) 200))) 'error'
}

function Complete-SideloadJob($task, $results) {
    if (Test-ChainOk $task $results) { Complete-Job (T "SideloadTitle") (T "SideloadDone" @($task.Ctx.Name)) }
    else { Complete-Job (T "SideloadTitle") (T "SideloadFail" @((Get-ChainError ($results | Select-Object -Last 1)))) 'warn' }
}

function Complete-RecordingJob($ctx, $result) {
    $local = [string]$ctx.Local
    $size = if ($local -and [IO.File]::Exists($local)) { [IO.FileInfo]::new($local).Length } else { 0 }
    if (-not (Test-AdbTransferOk $result) -or $size -le 1024) {
        Remove-FileQuiet @($local)
        Complete-Job (T "RecErrTitle") (T "RecPullKept" @((Get-ChainError $result 120), $ctx.Remote)) 'warn'
        return
    }
    # The copy on the phone is deleted only when both files have the same size.
    $cmd = "[ `$(stat -c %s '$($ctx.Remote)') = $size ] && rm -f '$($ctx.Remote)'"
    [void](Start-AdbAsync "rm:$($ctx.Remote)" "-s `"$($ctx.Serial)`" shell `"$cmd`"" 5000 { param($reply, $ctx) })
    Complete-Job (T "RecSavedTitle") (T "RecSavedBody" @((Split-Path $local -Leaf), (Format-FileSize $size))) 'ok' $local
}

function Remove-ApkExport($ctx) {
    # Never leave truncated APKs that look valid
    Remove-FileQuiet @($ctx.Targets)
    if ($ctx.SubDir -and (Test-Path -LiteralPath $ctx.SubDir)) { Remove-Item -LiteralPath $ctx.SubDir -Recurse -Force -ErrorAction SilentlyContinue }
}

function Complete-ApkExportJob($ctx, $results) {
    $targets = @($ctx.Targets)
    $good = 0
    for ($i = 0; $i -lt $results.Count; $i++) {
        $file = [string]$targets[$i]
        if ((Test-AdbTransferOk $results[$i]) -and [IO.File]::Exists($file) -and [IO.FileInfo]::new($file).Length -gt 1024) { $good++ }
    }
    if ($targets.Count -eq 0 -or $good -ne $targets.Count) {
        Remove-ApkExport $ctx
        Complete-Job (T "AppExportTitle") (T "AppMgrPullFail" @($ctx.Pkg)) 'error'
        return
    }
    $what = if ($ctx.SubDir) { "$($ctx.SafePkg) ($($targets.Count) APK)" } else { Split-Path ([string]$targets[0]) -Leaf }
    Complete-Job (T "AppExportTitle") (T "AppMgrPullDone" @($what, (Split-Path (Split-Path ([string]$targets[0]) -Parent) -Leaf))) 'ok' ([string]$targets[0])
}

# --- Jobs window ---
function Get-JobRow($job) {
    $time = if ($job.Seconds -ge 60) { "$([int][Math]::Floor($job.Seconds / 60)) min $($job.Seconds % 60) s" } else { "$($job.Seconds) s" }
    return @($job.Text, $time)
}

function Get-ResultMark([string]$state) {
    return [string]$(switch ($state) { 'ok' { [char]0x2713 } 'error' { [char]0x00D7 } default { '!' } })
}

function Update-JobsWindow($ui) {
    $jobs = @(Get-RunningJobs)
    $key = ($jobs | ForEach-Object { $_.Id }) -join '|'
    if ($key -ne $ui.Key) {
        $ui.Key = $key
        $ui.Active.Items.Clear()
        foreach ($job in $jobs) {
            $item = New-Object System.Windows.Forms.ListViewItem(, [string[]](Get-JobRow $job))
            $item.Tag = $job.Id
            [void]$ui.Active.Items.Add($item)
        }
        if ($jobs.Count) { $ui.Active.Items[0].Selected = $true }
    } else {
        for ($i = 0; $i -lt $jobs.Count; $i++) {
            $row = Get-JobRow $jobs[$i]
            for ($c = 0; $c -lt 2; $c++) { if ($ui.Active.Items[$i].SubItems[$c].Text -ne $row[$c]) { $ui.Active.Items[$i].SubItems[$c].Text = $row[$c] } }
        }
    }
    $ui.ActiveTitle.Text = if ($jobs.Count) { T 'JobsRunning' @($jobs.Count) } else { T 'JobEmpty' }
    $selected = if ($ui.Active.SelectedIndices.Count) { $jobs[$ui.Active.SelectedIndices[0]] } else { $null }
    $ui.Stop.Enabled = [bool]($selected -and $selected.CanCancel)
    Update-JobsHistory $ui
}

function Update-JobsHistory($ui) {
    $rows = $script:RecentJobs.ToArray()
    $newest = if ($rows.Count) { $rows[-1] } else { $null }
    if ($ui.Loaded -and [object]::ReferenceEquals($ui.Newest, $newest)) { return }
    $ui.Loaded = $true
    $ui.Newest = $newest
    [array]::Reverse($rows)
    $ui.History.Items.Clear()
    foreach ($r in $rows) {
        $item = New-Object System.Windows.Forms.ListViewItem(, [string[]]@(("{0:HH:mm}" -f $r.When), (Get-ResultMark $r.State), $r.Text))
        $item.Tag = $r.File
        $item.ToolTipText = $r.Text
        [void]$ui.History.Items.Add($item)
    }
    if (-not $rows.Count) { [void]$ui.History.Items.Add((New-Object System.Windows.Forms.ListViewItem(, [string[]]@('', '', (T 'HistoryEmpty'))))) }
}

function New-JobsList([string]$name, [object[]]$columns) {
    $list = New-Object System.Windows.Forms.ListView
    $list.Dock = 'Fill'
    $list.View = 'Details'
    $list.FullRowSelect = $true
    $list.MultiSelect = $false
    $list.HideSelection = $false
    $list.ShowItemToolTips = $true
    $list.AccessibleName = $name
    foreach ($c in $columns) { [void]$list.Columns.Add($c[0], [int]$c[1]) }
    return $list
}

function New-JobsForm {
    $title = (T 'MenuJobs').Replace('&', '').TrimEnd([char]0x2026)
    $form = New-AppForm $title 680 430 -Resizable
    $form.MinimumSize = New-Object System.Drawing.Size(480, 360)
    $ui = @{
        Key = '-'; Loaded = $false; Newest = $null
        Active      = New-JobsList (T 'JobEmpty') @(@((T 'JobColName'), 500), @((T 'JobColTime'), 110))
        History     = New-JobsList (T 'JobsHistory') @(@((T 'JobColWhen'), 60), @('', 28), @((T 'JobColResult'), 520))
        ActiveTitle = New-AppLabel (T 'JobEmpty') 'Bold'
        Stop        = New-AppButton (T 'JobCancel')
        Show        = New-AppButton (T 'JobShowFile')
    }
    $grid = New-AppGrid @('100%')
    Add-GridRow $grid @($ui.ActiveTitle)
    Add-GridRow $grid @($ui.Active) '35%'
    Add-GridRow $grid @((New-AppLabel (T 'JobsHistory') 'Bold'))
    Add-GridRow $grid @($ui.History) '65%'
    $close = New-AppButton (T 'BtnClose')
    $close.DialogResult = 'Cancel'
    $ui.Stop.Enabled = $false
    $ui.Show.Enabled = $false
    $form.Controls.Add($grid)
    $form.Controls.Add((New-ButtonRow @($ui.Stop, $ui.Show, $close)))
    $form.CancelButton = $close
    $form.Tag = $ui
    return $form
}

function Show-SelectedResult($ui) {
    if (-not $ui.History.SelectedItems.Count) { return }
    $file = [string]$ui.History.SelectedItems[0].Tag
    if ($file -and (Test-Path -LiteralPath $file)) { Show-SavedLogInExplorer $file }
}

function Show-JobsDialog {
    $form = New-JobsForm
    $ui = $form.Tag
    $ui.Stop.Add_Click({ if ($ui.Active.SelectedItems.Count) { [void](Stop-RunningJob ([string]$ui.Active.SelectedItems[0].Tag)); Update-JobsWindow $ui } })
    $ui.Active.Add_SelectedIndexChanged({ Update-JobsWindow $ui })
    $ui.Show.Add_Click({ Show-SelectedResult $ui })
    $ui.History.Add_DoubleClick({ Show-SelectedResult $ui })
    $ui.History.Add_SelectedIndexChanged({
        $ui.Show.Enabled = ($ui.History.SelectedItems.Count -gt 0 -and $ui.History.SelectedItems[0].Tag -and (Test-Path -LiteralPath ([string]$ui.History.SelectedItems[0].Tag)))
    })
    $tick = New-Object System.Windows.Forms.Timer
    $tick.Interval = 1000
    $tick.Tag = $ui
    $tick.Add_Tick({ param($s, $e) Update-JobsWindow $s.Tag })
    try {
        Update-JobsWindow $ui
        $tick.Start()
        [void](Show-AppDialog $form)
    } finally { $tick.Dispose(); $form.Dispose() }
}

# --- Closing the program ---
function Request-AppExit {
    # Every state can be left in two clicks. Only an update being written to the phone must be waited for.
    if ($script:ExitRequested) { return }
    $jobs = @(Get-RunningJobs | Where-Object { $_.Blocks })
    if ($jobs.Count -eq 0) { Close-AppCleanly; return }
    $list = ($jobs | ForEach-Object { "$([char]0x2022) $((Get-JobRow $_) -join '   ')" }) -join "`r`n"
    $choices = @(@{ Id = 'wait'; Text = (T 'ExitWait'); Kind = 'Primary' })
    $note = ''
    if (@($jobs | Where-Object { $_.Kind -eq 'sideload' }).Count) { $note = "`r`n`r`n" + (T 'ExitSideload') }
    else { $choices += @{ Id = 'stop'; Text = (T 'ExitStop'); Kind = 'Danger' } }
    $choices += @{ Id = 'back'; Text = (T 'ExitBack') }
    switch (Show-ChoiceDialog (T 'ExitTitle') ("$(T 'ExitBody')`r`n`r`n$list$note") $choices 'back') {
        'wait' {
            $script:CloseWhenDone = $true
            Show-Balloon 'ADB Monitor' (T 'ExitWaiting') ([System.Windows.Forms.ToolTipIcon]::Info)
        }
        'stop' { Close-AppCleanly }
        'back' { $script:CloseWhenDone = $false }
    }
}

function Test-CloseWhenDone {
    if (-not $script:CloseWhenDone -or $script:DialogDepth -gt 0) { return }
    if (@(Get-RunningJobs | Where-Object { $_.Blocks }).Count) { return }
    $script:CloseWhenDone = $false
    Close-AppCleanly
}

function Close-AppCleanly {
    # Stops everything started here, gives charging back and ends the message loop.
    if ($script:ExitRequested) { return }
    $script:ExitRequested = $true
    foreach ($t in $timer, $script:BgTimer, $script:AsyncTimer) { if ($t) { $t.Stop() } }
    Stop-AsyncCalls '*'
    Restore-ChargingAtExit
    $steps = @(
        { Stop-DeviceTracker }, { Stop-CrashWatcher }, { Stop-AllToolRuns }, { Stop-Gnirehtet $false },
        { Stop-ToolProcess $script:OtgProcess; $script:OtgProcess = $null }, { Close-AppWindows },
        { if ($script:LogcatProcess) { Stop-LiveLogcat $true } },
        { Close-ScreenRecord },
        { Stop-AllBackgroundAdbTasks }
    )
    # One failing step must not keep the others from running.
    foreach ($step in $steps) { try { & $step } catch { Write-AppLog 'Closing' $_ } }
    [System.Windows.Forms.Application]::Exit()
}

function Close-AppWindows {
    foreach ($f in $script:DropForm, $script:PanelForm) { if ($f) { $f.Dispose() } }
    $script:DropForm = $null
    $script:PanelForm = $null
}

# --- Polling (1.5 s). Runs also while a window is open. ---
function Invoke-BackgroundPoll {
    if ($script:SessionEnding -or $script:UiBusy -or $script:BgPolling -or $script:ExitRequested) { return }
    $script:BgPolling = $true
    try {
        $steps = @{ Jobs = { Update-BackgroundAdbTasks }; Tools = { Update-ExternalTools }; Tracker = { Update-DeviceTracker }; Crashes = { Update-CrashWatcher }; Updates = { Invoke-ScheduledUpdateCheck } }
        foreach ($name in 'Jobs', 'Tools', 'Tracker', 'Crashes', 'Updates') { try { & $steps[$name] } catch { Write-AppLog "Poll $name" $_ } }
    } finally { $script:BgPolling = $false }
    Invoke-PendingDrop
    Test-CloseWhenDone
}

function Invoke-PendingDrop {
    # Files dropped on a window wait here until no dialog is open, and only for the phone they were dropped for.
    if ($script:PendingDrops.Count -eq 0 -or $script:DropBusy -or $script:DialogDepth -gt 0) { return }
    $script:DropBusy = $true
    try {
        $drop = $script:PendingDrops.Dequeue()
        if ($drop.Serial -cne $script:ActiveSerial -or $drop.Generation -ne $script:Generation) {
            Show-Balloon 'ADB Monitor' (T 'PhoneChanged') ([Windows.Forms.ToolTipIcon]::Warning)
        } else { Invoke-DroppedFiles $drop.Files }
    } catch { Write-AppLog 'Dropped files' $_ }
    finally { $script:DropBusy = $false }
}

# --- Device monitoring: a background "adb devices -l" every few seconds ---
function Request-StatusRefresh([bool]$force = $false) {
    # Reads the device list now instead of at the next tick. force = the user asked and expects an answer.
    if ($force) {
        $script:StatusForce = $true
        if ($script:AdbProblem -eq 'gave_up') { $script:AdbProblem = 'hung'; Set-TrayState 'problem' (T 'AdbHungTray') }
        $script:AdbRestarts = 0
        $script:AdbNextRestart = [DateTime]::MinValue
        $script:LastBatteryCheck = [DateTime]::MinValue
    }
    Stop-AsyncCalls 'devices'
    Invoke-DeviceProbe
}

function Test-MonitorPaused {
    # scrcpy OTG owns the USB port exclusively, so nothing may talk to adb until it ends.
    return ($script:ExitRequested -or $script:SessionEnding -or $script:SelfUpdateRunning -or ($script:OtgProcess -and -not $script:OtgProcess.HasExited))
}

function Invoke-DeviceProbe {
    if (Test-MonitorPaused) { return }
    Check-BackgroundLogs
    if (-not (Test-AdbPresent)) { Show-AdbMissing; return }
    [void](Start-AdbAsync 'devices' 'devices -l' 4000 { param($reply, $ctx) Complete-DeviceProbe $reply })
}

function Complete-DeviceProbe($reply) {
    $force = $script:StatusForce
    $script:StatusForce = $false
    if (-not $reply.Success) {
        $script:LastProbeResult = if ($reply.TimedOut) { 'timeout' } else { 'error' }
        Register-ProbeFailure $force
        return
    }
    $script:LastProbeResult = 'ok'
    $script:ProbeFailures = 0
    $script:AdbProblem = ''
    if ($script:AdbRestarts -and ((Get-Date) - $script:AdbNextRestart).TotalMinutes -gt 10) { $script:AdbRestarts = 0 }
    Update-AdbStatus $force $reply.Output
}

# --- ADB problems: a missing file, a single error and a hung server are three different things ---
function Test-AdbPresent {
    if ($script:AdbPath -and [IO.File]::Exists($script:AdbPath)) { return $true }
    $found = Find-AdbPath
    if (-not $found) { return $false }
    Set-AdbPath $found
    return $true
}

function Show-AdbMissing {
    $force = $script:StatusForce
    $script:StatusForce = $false
    $script:LastProbeResult = 'missing'
    $where = if ($script:AdbPath) { Split-Path $script:AdbPath -Parent } else { Join-Path $PSScriptRoot 'tools\adb' }
    $isNew = ($script:LastState -ne 'no_adb')
    if ($isNew) {
        Clear-ActiveDevice
        $script:LastState = 'no_adb'
        $script:AdbProblem = 'missing'
        Set-TrayState 'problem' (T 'AdbMissingShort')
        Write-AppLog 'adb.exe is missing'
    }
    if ($isNew -or $force) { Show-Balloon (T 'AdbMissingShort') (T 'AdbMissingBody' @($where)) ([System.Windows.Forms.ToolTipIcon]::Warning) }
}

function Select-AdbExecutable {
    $p = Select-ExeManual (T "SelectAdbTitle") (T "SelectAdbFilter") $script:AdbConfigFile
    if (-not $p) { return $false }
    Set-AdbPath $p
    Stop-DeviceTracker
    Stop-CrashWatcher
    $script:LastState = "retry"
    Request-StatusRefresh $true
    return $true
}

function Register-ProbeFailure([bool]$force) {
    # One failed read changes nothing on screen: the next one follows in 3 seconds.
    $script:ProbeFailures++
    Write-AppLog "Device list: $($script:LastProbeResult) ($($script:ProbeFailures))"
    $timer.Interval = 3000
    if ($script:ProbeFailures -lt 3) {
        if ($force) { Show-Balloon 'ADB Monitor' (T 'AdbRetryBody') ([System.Windows.Forms.ToolTipIcon]::Warning) }
        return
    }
    if ($script:LastState -ne 'adb_hung') {
        Clear-ActiveDevice
        $script:LastState = 'adb_hung'
        $script:AdbProblem = 'hung'
        Set-TrayState 'problem' (T 'AdbHungTray')
    }
    Request-AdbRestart (T 'AdbHungBody')
}

function Request-AdbRestart([string]$reason) {
    # At most three automatic restarts, further and further apart; after that only the user can ask again.
    if ((Get-Date) -lt $script:AdbNextRestart -or $script:AdbProblem -eq 'gave_up') { return }
    if ($script:UiBusy -or $script:DialogDepth -gt 0 -or (Test-JobsRunning) -or (Test-AsyncPending 'charge')) { return }
    if ($script:AdbRestarts -ge 3) {
        $script:AdbProblem = 'gave_up'
        Set-TrayState 'problem' (T 'AdbGaveUpShort')
        Show-Balloon (T 'AdbGaveUpShort') (T 'AdbGaveUpBody') ([System.Windows.Forms.ToolTipIcon]::Error)
        return
    }
    $wait = @(30, 120, 600)[$script:AdbRestarts]
    $script:AdbRestarts++
    $script:AdbNextRestart = (Get-Date).AddSeconds($wait)
    Show-Balloon "ADB Monitor" $reason ([System.Windows.Forms.ToolTipIcon]::Warning)
    Start-AdbRestartAsync
}

function Start-AdbRestartAsync {
    Stop-AdbReads
    Stop-DeviceTracker
    Stop-CrashWatcher
    $script:TrackerLastStart = [DateTime]::MinValue
    [void](Start-AdbAsync 'restart' 'kill-server' 4000 {
        [void](Start-AdbAsync 'restart2' 'start-server' 8000 { $script:ProbeFailures = 0; Request-StatusRefresh $false })
    })
}

function Restart-AdbServer {
    # The user's own command: refuses while a transfer, recording or report is running.
    if (Test-JobsRunning) { Show-BusyMessage; return }
    Set-TrayState 'waiting' (T "AdbRestartTray")
    Stop-AdbReads
    Stop-DeviceTracker
    Stop-CrashWatcher
    $script:TrackerLastStart = [DateTime]::MinValue
    $script:AdbProblem = ''
    $script:CapsSerial = ''
    $ok = Invoke-NamedOperation (T 'AdbRestartStatus') {
        $stop = Invoke-AdbUtf8 'kill-server' 4000
        $start = Invoke-AdbUtf8 'start-server' 8000
        return ($start.Success -and -not $stop.TimedOut)
    }
    Show-CommandResult $ok 'ADB Monitor' (T 'AdbRestartDone')
    $script:LastState = "retry"
    Request-StatusRefresh $true
}

# --- Active phone ---
function Select-MonitorDevice([object[]]$devices) {
    # While a window is open the phone it was opened for stays active; another phone is never picked under it.
    if ($script:DialogDepth -gt 0 -and $script:DialogSerial) {
        return ($devices | Where-Object { $_.Serial -ceq $script:DialogSerial } | Select-Object -First 1)
    }
    if ($script:PreferredSerial) {
        $choices = @($devices | Where-Object { $_.Serial -ceq $script:PreferredSerial })
        if ($choices.Count -eq 1) { $script:ReselectPhone = $false; return $choices[0] }
        return $null
    }
    $current = $devices | Where-Object { $_.Serial -ceq $script:ActiveSerial } | Select-Object -First 1
    if ($current -and -not $script:ReselectPhone) {
        # A phone plugged in later never takes over by itself: work on the first one would stop.
        # Only the same phone on a cable replaces its own Wi-Fi entry, and not during a job.
        if ($current.Type -eq 'USB') { return $current }
        $cable = $devices | Where-Object { $_.Type -eq 'USB' -and (Test-SamePhone $_ $current) } | Select-Object -First 1
        if ($cable -and -not (Test-JobsRunning)) { return $cable }
        return $current
    }
    $script:ReselectPhone = $false
    $usb = $devices | Where-Object { $_.Type -eq "USB" } | Select-Object -First 1
    if ($usb) { return $usb }
    return ($devices | Select-Object -First 1)
}

function Test-SamePhone($cable, $wifi) {
    # A model or IP address is not proof of identity.
    return ($wifi.Serial -match '^adb-.+\._adb-tls-connect\._tcp\.?$' -and (Get-PhoneKey $wifi.Serial) -ceq $cable.Serial)
}

function Clear-ActiveDevice {
    if ($script:ActiveSerial) { $script:Generation++; Request-RecoveryNotice }
    $script:ActiveSerial = $null
    $script:ActiveModel = T "DefaultPhone"
    $script:UsbSerial = $null
    $script:ConnectedDevices = @()
    $script:CapsSerial = ''
    $script:DeviceCaps = $null
    $script:ConnectNotice = $false
    Reset-BatteryState
    Update-BridgeStatusText $null
}

function Reset-BatteryState {
    $script:LastBatInfo = $null
    $script:BatteryText = ''
    $script:BatteryDetailText = T 'BatNoData'
    $script:BatteryIsCharging = $false
    $script:LastBatteryCheck = [DateTime]::MinValue
    $script:ChargeLimitNotified = $false
    $script:ChargeCutTime = $null
}

function Set-ActiveDevice($device) {
    $newSerial = if ($device) { $device.Serial } else { $null }
    $script:UsbSerial = if ($device -and $device.Type -eq 'USB') { $device.Serial } else { $null }
    $script:ActiveModel = if ($device) { $device.Model } else { T "DefaultPhone" }
    if ($newSerial -ceq $script:ActiveSerial) { return }
    $script:ActiveSerial = $newSerial
    $script:BridgeRetry = $null
    $script:Generation++
    # A cut-off phone keeps its hardware setting until it is reset, so reconnecting it must resume sooner.
    $script:ChargeCutoffReconnect = $true
    $script:ResumeNextTry = [DateTime]::MinValue
    Reset-BatteryState
    $script:DeviceCaps = $null
    $script:CapsSerial = ''
    $script:CapsAttempts = 0
    $script:LastState = if ($newSerial) { 'retry' } else { 'lost' }
    Update-BridgeStatusText $null
    Update-RecoverySerial $newSerial $script:ActiveModel
    Request-RecoveryNotice
    if ($newSerial -and $script:Recovery[$newSerial]) {
        Show-Balloon 'ADB Monitor' (T 'RestorePending') ([Windows.Forms.ToolTipIcon]::Warning)
    }
}

function Update-DeviceReads([bool]$force) {
    # Background reads of the active phone; each result is dropped if the phone changed meanwhile.
    if ($script:CapsSerial -cne $script:ActiveSerial) {
        $script:CapsSerial = $script:ActiveSerial
        Request-DeviceCapabilities
    }
    if ($script:BridgeRetry -and -not (Test-AsyncPending 'bridge')) {
        $retry = $script:BridgeRetry
        $script:BridgeRetry = $null
        if (Test-CallTarget $retry) { Request-BridgeStatus $retry.AutoStart $retry.StartedKind }
    }
    $interval = if ($script:BatteryIsCharging) { 15 } else { 30 }
    if ($force -or ((Get-Date) - $script:LastBatteryCheck).TotalSeconds -ge $interval) { Request-BatteryRead }
}

function Update-AdbStatus([bool]$forceBalloon, [string]$snapshot) {
    # Input: the text of "adb devices -l". Never waits for the phone.
    if ($script:IsUpdating) { return }
    $script:IsUpdating = $true
    try {
        $list = Read-DeviceSnapshot $snapshot
        $state = $list.State
        $script:ConnectedDevices = $list.Devices
        $selected = Select-MonitorDevice $list.Devices
        Set-ActiveDevice $selected
        if ($state -eq 'device' -and -not $selected) { $state = if ($script:PreferredSerial) { 'missing' } else { 'none' } }
        if ($state -eq 'none' -and $script:PreferredSerial -and $list.Others.Count -eq 0) { $state = 'missing' }
        if ($state -in 'none', 'missing') {
            $script:UsbCheckCounter++
            if ($forceBalloon -or $script:UsbCheckCounter % 5 -eq 1) { Request-UsbPhoneCheck }
            if ($script:UsbPhoneName) { $state = 'usb_no_adb' }
        } else {
            $script:UsbCheckCounter = 0
            $script:UsbPhoneName = $null
        }
        if ($state -eq 'device') { Update-DeviceReads $forceBalloon }
        Show-StateChange $state $list $forceBalloon
    } finally { $script:IsUpdating = $false }
}

function Get-StateView([string]$state, $list) {
    # What each connection state looks like: icon shape, short text, notification.
    $phone = if ($script:UsbPhoneName) { $script:UsbPhoneName } else { T "DefaultPhone" }
    switch ($state) {
        'missing'       { return @{ Icon = 'none'; Text = (T 'PinnedMissing' @($script:PreferredSerial)); Title = 'ADB Monitor'; Body = (T 'PinnedMissing' @($script:PreferredSerial)) } }
        'unauthorized'  { return @{ Icon = 'waiting'; Text = (T 'UnauthStatus'); Title = (T 'UnauthTitle'); Body = (T 'UnauthBody') } }
        'authorizing'   { return @{ Icon = 'waiting'; Text = (T 'AuthorizingStatus'); Title = ''; Body = '' } }
        'no_permission' { return @{ Icon = 'problem'; Text = (T 'NoPermStatus'); Title = (T 'NoPermStatus'); Body = (T 'NoPermBody') } }
        'recovery'      { return @{ Icon = 'waiting'; Text = (T 'RecoveryStatus'); Title = (T 'RecoveryStatus'); Body = (T 'RecoveryBody') } }
        'sideload'      { return @{ Icon = 'waiting'; Text = (T 'SideloadStatus'); Title = (T 'SideloadStatus'); Body = (T 'SideloadStateBody') } }
        'usb_no_adb'    { return @{ Icon = 'problem'; Text = (T 'UsbNoAdbStatus' @($phone)); Title = (T 'UsbNoAdbTitle' @($phone)); Body = (T 'UsbNoAdbBody') } }
        'offline'       {
            if ($list -and $list.OfflineWifi.Count) {
                return @{ Icon = 'problem'; Text = (T 'OfflineStatus'); Title = (T 'OfflineTitle'); Body = (T 'OfflineBody' @(($list.OfflineWifi[0] -replace ':\d+$', ''))) }
            }
            return @{ Icon = 'problem'; Text = (T 'OfflineStatus'); Title = (T 'OfflineTitle'); Body = (T 'OfflineUsbBody') }
        }
        default         { return @{ Icon = 'none'; Text = (T 'NoPhoneStatus'); Title = (T 'DisconnTitle'); Body = (T 'DisconnBody') } }
    }
}

function Show-StateChange([string]$state, $list, [bool]$force) {
    $previous = $script:LastState
    $changed = ($state -ne $previous)
    $script:LastState = $state
    if ($state -eq 'device') {
        $script:OfflineReads = 0
        Show-DeviceStatusText
        if ($changed -or $force) {
            $script:ConnectNotice = $true
            if ($changed) { Request-BridgeStatus $script:AutoReconnectBridge }
        }
        return
    }
    # A phone that is only changing its connection is "offline" for a moment: act at the second reading.
    $script:OfflineReads = if ($state -eq 'offline') { $script:OfflineReads + 1 } else { 0 }
    if ($script:OfflineReads -ge 2) { Repair-OfflineDevice $list }
    if (-not $changed -and -not $force) { return }
    $view = Get-StateView $state $list
    Set-TrayState $view.Icon $view.Text
    if (-not $view.Body) { return }
    if ($state -eq 'none' -and -not $force -and $previous -ne 'lost') { return }
    $icon = if ($state -eq 'none') { [System.Windows.Forms.ToolTipIcon]::None } else { [System.Windows.Forms.ToolTipIcon]::Warning }
    Show-Balloon $view.Title $view.Body $icon
}

function Repair-OfflineDevice($list) {
    # A Wi-Fi phone that left the network: only its old entry is removed, the shared adb server keeps running.
    if ($list.OfflineWifi.Count) {
        foreach ($serial in $list.OfflineWifi) {
            [void](Start-AdbAsync "disconnect:$serial" "disconnect `"$serial`"" 4000 { param($reply, $ctx) })
        }
        return
    }
    Request-AdbRestart (T 'OfflineUsbBody')
}

function Show-ConnectedNotice {
    # Shown once per connection, when the first battery reading is in (or could not be read).
    if (-not $script:ConnectNotice -or -not $script:ActiveSerial) { return }
    $script:ConnectNotice = $false
    $type = Get-AdbTransport $script:ActiveSerial
    $bat = if ($script:LastBatInfo) { " ($($script:BatteryDetailText))" } else { "" }
    Show-Balloon (T "ConnTitle" @($type)) (T "ConnBody" @($script:ActiveModel, $bat)) ([System.Windows.Forms.ToolTipIcon]::Info)
}

# --- Texts of the active phone: tooltip, menu row and panel use the same words ---
function Get-ConnectionLabel {
    if (-not $script:ActiveSerial) { return '' }
    $type = Get-AdbTransport $script:ActiveSerial
    $n = @($script:ConnectedDevices).Count
    if ($n -le 1) { return $type }
    $i = 1
    foreach ($d in $script:ConnectedDevices) { if ($d.Serial -ceq $script:ActiveSerial) { break }; $i++ }
    return "$type $i/$n"
}

function Get-PowerLabel {
    if (-not $script:LastBatInfo -or -not $script:LastBatInfo.IsCharging) { return '' }
    if ($null -eq $script:LastBatInfo.Watts) { return (T 'BatCharging') }
    return ("{0:N1} W" -f $script:LastBatInfo.Watts)
}

function Get-TrayTooltip {
    # Windows shows at most 63 characters: the model is shortened first, never the battery or the connection.
    $tail = @()
    if ($script:LastBatInfo) { $tail += "$($script:LastBatInfo.Level)%" }
    $power = Get-PowerLabel
    if ($power) { $tail += $power }
    $tail += (Get-ConnectionLabel)
    $rest = " | " + ($tail -join " | ")
    $model = $script:ActiveModel
    $room = 63 - $rest.Length
    if ($model.Length -gt $room) { $model = $model.Substring(0, [Math]::Max(1, $room - 1)) + [char]0x2026 }
    return $model + $rest
}

function Show-DeviceStatusText {
    if (-not $script:ActiveSerial) { return }
    $parts = @($script:ActiveModel)
    if ($script:LastBatInfo) {
        $parts += "$($script:LastBatInfo.Level)%"
        $power = Get-PowerLabel
        if ($power) { $parts += $(if ($null -ne $script:LastBatInfo.Watts) { T 'ChargingAt' @($power) } else { $power }) }
    }
    $parts += (Get-ConnectionLabel)
    $script:StatusText = $parts -join " $([char]0x00B7) "
    $notify.Icon = $script:TrayIcons['connected']
    Set-TrayText (Get-TrayTooltip)
}

function Set-TrayState([string]$icon, [string]$text) {
    $script:StatusText = $text
    $notify.Icon = $script:TrayIcons[$icon]
    Set-TrayText $text
}

function Set-TrayText([string]$text) {
    if ($text.Length -gt 63) { $text = $text.Substring(0, 62) + [char]0x2026 }
    $notify.Text = $text
}

# --- Start, sleep and end of the Windows session ---
function Show-StartNotices {
    # At most one window: first what went wrong with the settings, then one question about updates.
    if ($script:MigrationFailed) { Show-Balloon 'ADB Monitor' (T 'RecoveryDamaged') ([Windows.Forms.ToolTipIcon]::Warning) }
    if ($script:ConfigDamaged) { Show-Balloon 'ADB Monitor' (T 'ConfigDamagedBody' @("$($script:MonitorConfigFile).damaged")) ([System.Windows.Forms.ToolTipIcon]::Warning) }
    if ($script:FirstRun) { Save-MonitorConfig; Show-Panel }
    Request-RecoveryNotice
    if ($script:UpdateCheckMode -ne 'ask' -or $script:DialogDepth -gt 0) { return }
    $choice = Show-ChoiceDialog (T 'ConsentTitle') (T 'ConsentBody') @(@{ Id = 'weekly'; Text = (T 'ConsentYes'); Kind = 'Primary' }, @{ Id = 'off'; Text = (T 'ConsentNo') }) ''
    # Closed with the X: no answer, so it is asked again at the next start.
    if ($choice) { Set-UpdateConsent ($choice -eq 'weekly') }
}

function Suspend-DeviceReads {
    $script:Generation++
    $script:LastState = 'retry'
    Set-BatteryDisplay $null
    Stop-AdbReads
    Stop-AsyncCalls 'plug'
    Stop-AsyncCalls 'plugtest'
    $script:ChargeLimitNotified = $false
    $script:LastBatteryCheck = [DateTime]::MinValue
}

function Resume-AfterSleep {
    # Everything measured before the sleep is old: read it again, without counting old failures.
    $script:ProbeFailures = 0
    Suspend-DeviceReads
    Stop-DeviceTracker
    $script:TrackerLastStart = [DateTime]::MinValue
    [void](Start-DelayedCall 'resume' 2000 { Request-StatusRefresh $false })
}

function Close-ForSessionEnd {
    # Windows gives a program about 5 seconds: give charging back first (3 s at most), without any window.
    if ($script:ExitRequested -or $script:SessionEnding) { return }
    # Another program may still stop the shutdown and Windows does not tell. If this program is alive a minute later, it goes on.
    $script:SessionEnding = $true
    Suspend-DeviceReads
    [void](Start-DelayedCall 'session-end' 60000 {
        $script:SessionEnding = $false
        Write-AppLog 'Windows did not close the program: monitoring goes on'
        $script:TrackerLastStart = [DateTime]::MinValue
        Request-StatusRefresh $false
    })
    $watch = [Diagnostics.Stopwatch]::StartNew()
    foreach ($serial in @($script:Recovery.Keys)) {
        $left = 3000 - $watch.ElapsedMilliseconds
        if ($left -lt 300) { Write-AppLog 'Session end: charging recovery stays for the next start'; break }
        try { if (Resume-ChargingQuietly $serial ([int]$left)) { Complete-ResumeCharging $serial } } catch { Write-AppLog 'Session end' $_ }
    }
    foreach ($step in { Stop-DeviceTracker }, { Stop-CrashWatcher }, { if ($script:LogcatProcess) { Stop-LiveLogcat $true } }) { try { & $step } catch { Write-AppLog 'Session end' $_ } }
}

# --- Start: the only part of src\ that runs something instead of defining it ---
Initialize-DataDir $PSScriptRoot $script:IsPortable
Load-MonitorConfig
if ($Language -match '^(?i)(PL|EN)$') { $script:Lang = $Language.ToUpper() }
$script:ActiveModel = T "DefaultPhone"
$script:BatteryDetailText = T 'BatNoData'
Update-BridgeStatusText $null

Initialize-TrayIcons
$notify = New-Object System.Windows.Forms.NotifyIcon
$notify.Icon = $script:TrayIcons['none']
$notify.ContextMenuStrip = New-TrayMenu
$notify.Visible = $true
Set-TrayState 'none' (T "TrayStarting")
$notify.Add_MouseClick({ param($s, $e) if ($e.Button -eq 'Left') { Show-Panel } })

# Device list every 3 s (every 10 s while "adb track-devices" reports changes by itself)
$timer = New-Object System.Windows.Forms.Timer
$timer.Interval = 3000
$timer.Add_Tick({ Invoke-DeviceProbe })
# Background jobs, external programs, crash watcher
$script:BgTimer = New-Object System.Windows.Forms.Timer
$script:BgTimer.Interval = 1500
$script:BgTimer.Add_Tick({ Invoke-BackgroundPoll })
# Results of questions sent to the phone and to the network
$script:AsyncTimer = New-Object System.Windows.Forms.Timer
$script:AsyncTimer.Interval = 100
$script:AsyncTimer.Add_Tick({ Invoke-AsyncPump })

$onError = [Threading.ThreadExceptionEventHandler] { param($s, $e) Write-UnexpectedError $e.Exception }
$onSessionEnd = [Microsoft.Win32.SessionEndingEventHandler] { param($s, $e) Close-ForSessionEnd }
$onPower = [Microsoft.Win32.PowerModeChangedEventHandler] { param($s, $e) if ($e.Mode -eq 'Resume') { Resume-AfterSleep } }

try {
    [System.Windows.Forms.Application]::add_ThreadException($onError)
    [Microsoft.Win32.SystemEvents]::add_SessionEnding($onSessionEnd)
    [Microsoft.Win32.SystemEvents]::add_PowerModeChanged($onPower)
    Read-ChargeRecovery
    if (-not (Find-Adb)) { Write-AppLog 'adb.exe not found at start' }
    foreach ($t in $timer, $script:BgTimer, $script:AsyncTimer) { $t.Start() }
    Invoke-DeviceProbe
    if ($UpdateReady -match '^Local\\ADBMonitorReady_[a-f0-9]{32}$') {
        # Only a dispatched callback can confirm that Windows is processing events.
        Start-DelayedCall 'update-ready' 100 {
            try {
                Initialize-Panel
                Update-MenuItems $notify.ContextMenuStrip $script:TrayLayout $false
                if ($script:PanelForm.IsDisposed -or -not $notify.ContextMenuStrip.Items.Count) { throw 'Startup check failed' }
                $signal = [Threading.EventWaitHandle]::OpenExisting($UpdateReady)
                try { [void]$signal.Set() } finally { $signal.Dispose() }
            } catch { Write-AppLog 'Update startup' $_; [Windows.Forms.Application]::Exit() }
        }
    } elseif (Test-Path -LiteralPath (Join-Path $PSScriptRoot '.adb-monitor-update')) {
        Show-Balloon 'ADB Monitor' (T 'UpdateInterrupted') ([Windows.Forms.ToolTipIcon]::Warning)
    }
    [void](Start-DelayedCall 'start-notices' 1500 { Initialize-Panel; Show-StartNotices })
    [System.Windows.Forms.Application]::Run()
} catch {
    Write-AppLog 'Main loop' $_
    throw
} finally {
    # SystemEvents is static: without this the process could stay alive after "Exit".
    [System.Windows.Forms.Application]::remove_ThreadException($onError)
    [Microsoft.Win32.SystemEvents]::remove_SessionEnding($onSessionEnd)
    [Microsoft.Win32.SystemEvents]::remove_PowerModeChanged($onPower)
    $notify.Visible = $false
    foreach ($item in $timer, $script:BgTimer, $script:AsyncTimer, $notify.ContextMenuStrip, $notify) { if ($item) { try { $item.Dispose() } catch { Write-AppLog 'Cleanup' $_ } } }
    foreach ($icon in $script:TrayIcons.Values) { $icon.Dispose() }
    if ($script:AppWindowIcon) { $script:AppWindowIcon.Dispose() }
    Remove-AppTheme
    try { $mutex.ReleaseMutex() } catch { Write-AppLog 'Mutex' $_ }
    $mutex.Dispose()
}

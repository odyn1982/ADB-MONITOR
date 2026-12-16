# ============================================================
# ADB Monitor v2.8.0 (PL / EN) - Full Edition
# ============================================================
param(
    [string]$Language = "",
    [string]$UpdateReady = ""
)

Add-Type -AssemblyName System.Windows.Forms
Add-Type -AssemblyName System.Drawing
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

$script:AppVersion          = "2.8.0"
$script:AdbConfigFile       = Join-Path $PSScriptRoot "adb_path.txt"
$script:ScrcpyConfigFile    = Join-Path $PSScriptRoot "scrcpy_path.txt"
$script:FfmpegConfigFile    = Join-Path $PSScriptRoot "ffmpeg_path.txt"
$script:MonitorConfigFile   = Join-Path $PSScriptRoot "adb_monitor_config.txt"
$script:StartupShortcutPath = Join-Path ([Environment]::GetFolderPath("Startup")) "ADB Monitor.lnk"
$script:AdbPath             = $null
$script:ScrcpyPath          = $null
$script:FfmpegPath          = $null
$script:LastState           = "init"
$script:ActiveSerial        = $null
$script:PreferredSerial     = ""
$script:ConnectedDevices    = @()
$script:LastDeviceSig       = ""
$script:UsbSerial           = $null
$script:ActiveModel         = ""
$script:UsbPhoneName        = $null
$script:BatteryText         = ""
$script:BatteryDetailText   = ""
$script:BatteryIsCharging   = $false
$script:LastBatInfo         = $null
$script:LastBridgeStatus    = $null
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
$script:DefaultGitHubRepo   = "odyn1982/ADB-MONITOR"
$script:GitHubRepo          = $script:DefaultGitHubRepo
$script:BridgeStatusText    = ""
$script:LogcatProcess       = $null
$script:LogcatRawFile       = $null
$script:LogcatErrFile       = $null
$script:LogcatFinalFile     = $null
$script:LogcatHeaderText    = $null
$script:BugreportProcess    = $null
$script:BugreportTargetZip  = $null
$script:BugreportOutFile    = $null
$script:BugreportErrFile    = $null
$script:ScreenRecProcess    = $null
$script:ScreenRecRemotePath = $null
$script:ScreenRecLocalPath  = $null
$script:ScreenRecSerial     = $null
$script:FfmpegProcess       = $null
$script:FfmpegSrcFile       = $null
$script:FfmpegDstFile       = $null
$script:FfmpegOutFile       = $null
$script:FfmpegErrFile       = $null
$script:BgTasks             = New-Object System.Collections.Generic.List[object]
$script:ChargeCutoffSerial  = $null
$script:ChargeCutoffReconnect = $false
$script:SelfUpdateRunning   = $false
$script:ExitRequested       = $false
$script:BgTimer             = $null
$script:BgPolling           = $false
$script:IsUpdating          = $false
$script:DeviceCaps          = $null
$script:CapsSerial          = ""
$script:IsPortable          = (Test-Path -LiteralPath (Join-Path $PSScriptRoot "Start_ADB_Monitor.bat"))
# v2.7
$script:LocItems            = New-Object System.Collections.Generic.List[object]
$script:AppDataDir          = $null
$script:UseToasts           = $true
$script:ToastAppId          = "ADBMonitor.Tray"
$script:ToastAppIdInUse     = $null
$script:ToastReady          = $null
$script:ToastFailCount      = 0
$script:Aapt2ConfigFile     = Join-Path $PSScriptRoot "aapt2_path.txt"
$script:BundletoolConfigFile = Join-Path $PSScriptRoot "bundletool_path.txt"
$script:GnirehtetConfigFile = Join-Path $PSScriptRoot "gnirehtet_path.txt"
$script:Aapt2Path           = $null
$script:BundletoolPath      = $null
$script:JavaPath            = $null
$script:GnirehtetPath       = $null
$script:GnirehtetProcess    = $null
$script:GnirehtetSerial     = $null
$script:ScrcpyRecProcess    = $null
$script:ScrcpyRecPath       = $null
$script:ScrcpyVersion       = $null
$script:ScrcpyVersionFor    = $null
$script:OtgProcess          = $null
$script:TrackerProc         = $null
$script:TrackerOut          = $null
$script:TrackerErr          = $null
$script:TrackerLen          = -1
$script:TrackerProven       = $false
$script:TrackerLastStart    = [DateTime]::MinValue
$script:CrashWatchEnabled   = $false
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
$script:DropForm            = $null
$script:PendingDrops = New-Object System.Collections.Queue
$script:DropBusy = $false
$script:Generation = 0
$script:RecentJobs = New-Object System.Collections.Queue
$script:Recovery = @{}
$script:RecoveryFile = Join-Path $PSScriptRoot 'charging-recovery.json'
$script:PlugOrigin = ""
$script:UiBusy = $false
$script:MdnsPairAddress     = $null
$script:UadList             = $null
$script:UadListUrl          = "https://raw.githubusercontent.com/Universal-Debloater-Alliance/universal-android-debloater-next-generation/main/resources/assets/uad_lists.json"
$script:PlugType            = "None"
$script:PlugHost            = ""
$script:PlugEntity          = ""
$script:PlugTokenEnc        = ""
$script:PlugAutoOn          = $true
$script:PlugOffActive       = $false
$script:PlugOffSerial       = $null

# Default language from Windows UI culture (auto PL or EN)
$uiTwoLetter = [System.Globalization.CultureInfo]::CurrentUICulture.TwoLetterISOLanguageName.ToUpper()
$script:Lang = if ($uiTwoLetter -eq "PL") { "PL" } else { "EN" }

# --- Localization Dictionary (PL / EN) ---
$script:Strings = @{
    PL = @{
        ProfileRequired          = "Wybierz właściwe urządzenie i przełącz Androida na profil właściciela (user 0)."
        NotVerified              = "Nie potwierdzono wykonania polecenia. Sprawdź stan urządzenia."
        SessionOnly              = "Nie udało się zapisać ustawień. Zmiany dotyczą tej sesji."
        BusyJobs                 = "Najpierw zakończ aktywne nagrania, raporty i transfery. Sprawdź panel zadań."
        Interrupted              = "Przerwano. Sprawdź częściowe pliki."
        RestorePending           = "Sprawdź zasilanie i użyj opcji wznowienia ładowania na właściwym urządzeniu."
        PickFiles                = "Wybierz pliki…"
        MtpChoice                = "Otworzyć {0} ({1})? Wybór MTP jest niezależny od ADB."
        ConnectRetry             = "Sparowano. Połączenie z {0} nie powiodło się. Sprawdź port połączenia."
        RecoveryLog              = "Błąd zapisu. Sprawdź źródło nagrania w {0}."
        SaveReport               = "Zapisać pokazany raport?"
        ArchiveLimit             = "Nieprawidłowa lub zbyt duża paczka."
        ConfirmInstall           = "Zainstalować {0} na {1} (user 0)? Nie można potwierdzić zgodności."
        ConfirmSplit             = "Zainstalować poniższe pliki jako jeden pakiet split APK?"
        DropSummary              = "Cel {0}. Instalatory {1}, inne pliki {2}.`r`nTak — instaluj i skopiuj pozostałe. Nie — tylko skopiuj wszystko. Anuluj — przerwij."
        ConfirmCopy              = "Skopiować pliki ({0}) na {1}?"
        ProcessDone              = "Proces zakończony"
        PinnedMissing            = "Brak wybranego urządzenia {0}"
        MenuJobs                 = "&Zadania i historia…"
        MenuMirror               = "Pokaż ekran (scrcpy)"
        JobCancel                = "Przerwij wybrany transfer"
        JobEmpty                 = "Brak aktywnych transferów"
        Waiting                  = "Oczekiwanie na odpowiedź…"
        DefaultPhone             = "Smartfon Android"
        BtnSave                  = "Zapisz"
        BtnCancel                = "Anuluj"
        BtnClose                 = "Zamknij"
        BtnCopy                  = "Kopiuj do schowka"
        BtnRefresh               = "Odśwież"
        CopiedTitle              = "Skopiowano!"
        CopiedBody               = "Informacje o urządzeniu zostały skopiowane do schowka."
        AdbNotFoundMsg           = "Nie znaleziono adb.exe w typowych lokalizacjach. Wskaż plik adb.exe w następnym oknie."
        SelectAdbTitle           = "Wskaż plik adb.exe"
        SelectAdbFilter          = "ADB (adb.exe)|adb.exe|Wszystkie pliki (*.*)|*.*"
        SelectScrcpyTitle        = "Wskaż plik scrcpy.exe"
        SelectScrcpyFilter       = "scrcpy (scrcpy.exe)|scrcpy.exe|Wszystkie pliki (*.*)|*.*"
        ScrcpySaved              = "Zapisano ścieżkę scrcpy.exe."
        BatNoData                = "Bateria: brak danych"
        BatPrefix                = "Bateria"
        BatChargingShort         = "(Ład.)"
        BatCharging              = "Ładowanie"
        BatChargingFmt           = "Ładowanie: {0} / {1}"
        BatToFullFmt             = "Do pełna: {0}"
        BatFullShort             = "(Pełna)"
        BatFull                  = "Pełna"
        BatDischargingFmt        = "Rozładowywanie: -{0} / -{1}"
        BatCutoffActive          = "[Odcięcie aktywne]"
        BatResumedTitle          = "Bateria - Wznowiono ładowanie"
        BatResumedBody           = "Poziom spadł do {0}%. Wznowiono ładowanie (limit: {1}%)."
        LimitReachedTitle        = "Limit ładowania {0}% osiągnięty!"
        LimitReachedRootBody     = "Bateria ma {0}%. Odcięto ładowanie sprzętowo (root)."
        LimitNoteNoRoot          = "`r`n`r`nUwaga: Odcięcie sprzętowe w telefonie wymaga roota — Android bez roota blokuje zmianę stanu ładowania."
        LimitNoteUnsupported     = "`r`n`r`nUwaga: Ten kernel nie wspiera odcięcia sysfs."
        LimitNoteHookRan         = "`r`n`r`nUruchomiono własną komendę PC odcięcia ładowania."
        LimitReachedWarnTitle    = "Limit ładowania {0}% osiągnięty! ({1}%)"
        LimitReachedWarnBody     = "Odłącz kabel USB, aby chronić baterię."
        LimitPopupTitle          = "ADB Monitor - Limit ładowania {0}%"
        LimitPopupBody           = "Bateria w telefonie {0} osiągnęła {1}% (ustawiony limit: {2}%).`r`nOdłącz teraz kabel USB, aby chronić baterię.{3}"
        BridgeNotChecked         = "Shizuku / Porter: nie sprawdzono"
        BridgeNoAdb              = "Status: Brak połączenia ADB"
        BridgeRunning            = "Aktywny"
        BridgeStopped            = "Zatrzymany"
        BridgeNotInstalled       = "Brak"
        BridgeStatusFmt          = "Shizuku: {0} | Porter: {1} | SD Maid SE: {2}"
        CmdHintPorter            = "Wklej dokładną komendę z aplikacji Porter (Start by connecting to a computer -> View command).`r`nSkrypt zapamięta ją na stałe i sam dopasuje ścieżkę adb.exe. Zostaw puste, aby włączyć auto-wykrywanie."
        CmdHintShizuku           = "Wklej dokładną komendę startową z aplikacji Shizuku (np. adb shell /data/app/.../libshizuku.so).`r`nSkrypt zapamięta ją na stałe i sam dopasuje ścieżkę adb.exe. Zostaw puste, aby włączyć auto-wykrywanie."
        CmdDialogTitle           = "Komenda startowa: {0}"
        CmdSavedTitle            = "{0} - Zapisano komendę"
        CmdSavedBody             = "Zapamiętano własną komendę startową dla {0}."
        CmdAutoTitle             = "{0} - Auto-wykrywanie"
        CmdAutoBody              = "Wyczyszczono własną komendę. Skrypt będzie wykrywał ścieżkę {0} automatycznie."
        NoAdbConnected           = "Brak podłączonego telefonu przez ADB."
        AppNotInstalled          = "Aplikacja {0} nie jest zainstalowana na tym telefonie."
        BridgeNoCmdTitle         = "{0} - Brak komendy"
        BridgeNoCmdBody          = "Nie znaleziono automatycznie komendy startowej. Wklej ją w menu: Shizuku / Porter -> Wklej komendę {0}."
        BridgeStartedTitle       = "{0} uruchomiony!"
        BridgeStartedBody        = "Usługa {0} działa poprawnie przez ADB."
        BridgeNoResponse         = "Brak odpowiedzi z ADB"
        BridgeNotDetectedTitle   = "{0} - Nie wykryto usługi"
        BridgeNotDetectedBody    = "Wykonano komendę, ale proces nie zgłosił się. Odpowiedź: {0}"
        BridgeReconnectedTitle   = "Połączono ponownie!"
        BridgeReconnectedBody    = "Automatycznie uruchomiono: {0}. ({1})"
        BridgeStatusBalloon      = "Status Shizuku / Porter / SD Maid SE"
        SdMaidNotInstalled       = "Aplikacja SD Maid SE (eu.darken.sdmse) nie jest zainstalowana na telefonie."
        SdMaidStartedBridge      = "Uruchomiono {0}. "
        SdMaidReadyTitle         = "SD Maid SE gotowy!"
        SdMaidReadyBody          = "{0}Przyznano uprawnienia ADB i uruchomiono SD Maid SE na telefonie."
        TrayStarting             = "ADB Monitor: Uruchamianie..."
        StatusChecking           = "Status: Sprawdzanie..."
        MenuDevices              = "Aktywne urządzenie"
        MenuDevicesAuto          = "Auto (preferuj USB, potem Wi-Fi)"
        MenuDevicesNone          = "(brak podłączonych urządzeń)"
        DeviceSwitchedTitle      = "Zmieniono aktywne urządzenie"
        DeviceSwitchedBody       = "Aktywny telefon: {0}"
        DeviceAutoBody           = "Przywrócono automatyczny wybór urządzenia (USB -> Wi-Fi)."
        MenuOpenPhone            = "Otwórz Phone (Pamięć telefonu)"
        MenuOpenCard             = "Otwórz Card (Karta SD)"
        MenuPhotos               = "Otwórz Zdjęcia (DCIM\Camera)"
        MenuPhotoCard            = "Z karty SD (Card\DCIM\Camera)"
        MenuPhotoPhone           = "Z pamięci telefonu (Phone\DCIM\Camera)"
        MenuQuick                = "Szybkie akcje (PC <-> Telefon)"
        MenuOpenUrlClip          = "Otwórz link ze schowka PC na telefonie"
        MenuTypeClip             = "Wyślij tekst ze schowka PC do pola na telefonie"
        MenuPushFile             = "Wyślij plik(i) na telefon (adb push -> Download)..."
        MenuScreenRec            = "Nagrywaj ekran telefonu (MP4, do 3 min)"
        MenuScreenRecStop        = "Zatrzymaj nagrywanie ekranu (NAGRYWANIE...)"
        MenuWifi                 = "ADB po Wi-Fi"
        MenuWifiConn             = "Połącz przez Wi-Fi (z kabla USB)"
        MenuWifiPair11           = "Paruj bez kabla — Android 11+ (adb pair)..."
        MenuWifiDiscon           = "Rozłącz wszystkie połączenia Wi-Fi"
        MenuTools                = "Narzędzia ADB"
        MenuDeviceInfo           = "Informacje o urządzeniu (pamięć, IP, system)..."
        MenuCmd                  = "Otwórz konsolę ADB (CMD)"
        MenuScreenshot           = "Zrób zrzut ekranu (Pulpit + Schowek)"
        MenuApk                  = "Zainstaluj plik APK..."
        MenuScrcpy               = "Pokaż ekran telefonu (scrcpy)"
        MenuScrcpyStd            = "Standardowy"
        MenuScrcpyOff            = "Z wyłączonym ekranem telefonu (--turn-screen-off)"
        MenuScrcpyWifi           = "Tryb oszczędny po Wi-Fi (1024px / 2M / 30fps)"
        MenuScrcpyRec            = "Nagrywaj ekran przez scrcpy (MP4, bez limitu 3 min)"
        MenuApps                 = "Zarządzanie aplikacjami (bez roota)"
        MenuAppManager           = "Menedżer aplikacji (Debloat / Eksport APK / Force-Stop)..."

        MenuTrimCache            = "Wyczyść pamięć podręczną aplikacji (trim-caches)"
        MenuForceStopFg          = "Wymuś zatrzymanie bieżącej aplikacji na ekranie"
        MenuLogs                 = "Dziennik błędów / Logi (ROM)"
        MenuLogcatNow            = "Zapisz bieżący logcat (wszystkie zdarzenia)"
        MenuLogcatErr            = "Zapisz tylko błędy i crashe (logcat E/F + crash)"
        MenuLogcatLive           = "Nagrywaj logcat na żywo"
        MenuLogcatStop           = "Zatrzymaj nagrywanie logcat (NAGRYWANIE...)"
        MenuDmesg                = "Zapisz log jądra (dmesg - wymaga root)"
        MenuBugreport            = "Generuj pełny raport błędów (bugreport.zip)"
        MenuBugreportBusy        = "Generowanie bugreport.zip (w toku...)"
        MenuOpenLogs             = "Otwórz folder z logami (Pulpit\ADB_Logi)"
        MenuReboot               = "Restart telefonu"
        MenuRebNormal            = "Zwykły restart"
        MenuRebRecov             = "Tryb Recovery"
        MenuRebBoot              = "Tryb Bootloader / Fastboot"
        MenuRebDown              = "Tryb Download (Odin - Samsung)"
        MenuBattery              = "Bateria i ładowanie"
        MenuBatRefresh           = "Odśwież moc (W / A) i czas teraz"
        MenuChargeLimit          = "Limit ładowania (alarm / odcięcie)"
        LimitOff                 = "Wyłączony"
        Limit80Rec               = "80% (zalecany)"
        MenuBatPopup             = "Pokaż okno alarmu przy limicie (zalecane bez roota)"
        MenuBatHook              = "Komenda PC przy limicie (np. gniazdko Wi-Fi / uhubctl)..."
        MenuBatCutoff            = "Odcinaj ładowanie sprzętowo w telefonie (tylko root)"
        MenuBatResume            = "Wznów ładowanie (root lub gniazdko)"
        MenuBridge               = "Shizuku / Porter / SD Maid SE"
        MenuBridgeCheck          = "Sprawdź status i połącz ponownie (Shizuku / Porter)"
        MenuStartShizuku         = "Uruchom / Połącz ponownie Shizuku"
        MenuStartPorter          = "Uruchom / Połącz ponownie Porter (d4rken)"
        MenuRunSdMaid            = "Przygotuj i uruchom SD Maid SE"
        MenuEditShizuku          = "Wklej / zmień komendę startową Shizuku..."
        MenuEditPorter           = "Wklej / zmień komendę startową Porter..."
        MenuBridgeAuto           = "Auto-uruchamianie Shizuku/Porter po podłączeniu"
        MenuCheckNow             = "Sprawdź teraz"
        MenuRestartAdb           = "Restartuj serwer ADB"
        MenuSettings             = "Ustawienia"
        MenuLanguage             = "Język / Language"
        MenuAutostart            = "Uruchamiaj z Windows"
        MenuCheckUpdates         = "Sprawdź aktualizacje (GitHub)..."
        MenuSetGitHubRepo        = "Ustaw repozytorium GitHub do aktualizacji..."
        MenuPathAdb              = "Zmień ścieżkę adb.exe"
        MenuPathScrcpy           = "Zmień ścieżkę scrcpy.exe"
        MenuExit                 = "Zakończ"
        MtpNoDcim                = "Nie znaleziono folderu DCIM w '{0}'. Otwieram katalog główny."
        MtpNoStorage             = "Wykryto {0}, ale nie widać '{1}'. Odblokuj ekran (tryb MTP)."
        MtpNotFound              = "Nie znaleziono telefonu w Komputerze (MTP). Sprawdź kabel USB."
        MtpError                 = "Błąd otwierania '{0}': {1}"
        WifiNeedUsb              = "Najpierw podłącz telefon kablem USB (i upewnij się, że ikona jest zielona)."
        WifiNoIp                 = "Nie wykryto adresu IP telefonu. Włącz Wi-Fi w telefonie (ta sama sieć co PC)."
        WifiSwitching            = "Przełączanie na tryb Wi-Fi ({0}:5555)..."
        WifiConnTitle            = "ADB Wi-Fi - Połączono!"
        WifiConnBody             = "Połączono z {0}:5555. Możesz teraz odpiąć kabel USB."
        WifiErrTitle             = "ADB Wi-Fi - Błąd"
        WifiErrBody              = "Nie udało się połączyć z {0}:5555. ({1})"
        WifiDisconnBody          = "Sesje Wi-Fi rozłączone. Sprawdź debugowanie bezprzewodowe na telefonie."
        PairDialogTitle          = "Parowanie ADB Wi-Fi (Android 11+)"
        PairDialogInfo           = "W telefonie otwórz: Opcje programisty -> Debugowanie bezprzewodowe -> Sparuj urządzenie za pomocą kodu parowania."
        PairLblAddr              = "Adres IP i port parowania (np. 192.168.1.50:37123):"
        PairLblCode              = "6-cyfrowy kod parowania (np. 482910):"
        PairLblConn              = "Opcjonalnie: IP i port połączenia z głównego ekranu (np. 192.168.1.50:41235):"
        PairBtnPair              = "Sparuj i połącz"
        PairMissingFields        = "Podaj adres IP:port parowania oraz 6-cyfrowy kod parowania."
        PairOkOnlyTitle          = "Sparowano urządzenie!"
        PairOkOnlyBody           = "Parowanie z {0} powiodło się. Jeśli podałeś port połączenia, połączysz się automatycznie."
        PairOkConnTitle          = "Sparowano i połączono po Wi-Fi!"
        PairOkConnBody           = "Połączono bezprzewodowo z {0}."
        PairFailTitle            = "Błąd parowania ADB"
        PairFailBody             = "Nie udało się sparować z {0}: {1}"
        CmdTitle                 = "Konsola ADB"
        ShotTitle                = "Zrzut ekranu"
        ShotDoneTitle            = "Zrzut ekranu gotowy!"
        ShotDoneBody             = "Zapisano na Pulpicie ({0}) i skopiowano do schowka."
        ShotErrTitle             = "Zrzut ekranu - Błąd"
        ShotErrEmpty             = "Nie udało się pobrać obrazu z telefonu."
        ApkTitle                 = "Instalacja APK"
        ApkDialogTitle           = "Wybierz plik APK do zainstalowania na telefonie"
        ApkDialogFilter          = "Pakiety Android (*.apk;*.apks;*.xapk;*.apkm;*.aab)|*.apk;*.apks;*.xapk;*.apkm;*.aab|Wszystkie pliki (*.*)|*.*"
        ApkInstalling            = "Instalowanie {0} na telefonie..."
        ApkDoneTitle             = "Instalacja zakończona!"
        ApkDoneBody              = "Pomyślnie zainstalowano: {0}"
        ApkErrTitle              = "Błąd instalacji APK"
        ApkErrBody               = "Nie udało się zainstalować {0}: {1}"
        ScrcpyErrTitle           = "scrcpy - Błąd"
        ScrcpyRecStartTitle      = "Nagrywanie scrcpy rozpoczęte"
        ScrcpyRecStartBody       = "Nagrywanie ekranu do pliku {0} na Pulpicie. Zamknij okno scrcpy, aby zakończyć nagranie."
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
        PushDoneTitle            = "Wysłano na telefon!"
        PushDoneBody             = "Przesłano {0} z {1} plik(ów) do /sdcard/Download."
        PushErrTitle             = "Błąd wysyłania pliku"
        PushErrBody              = "Nie udało się wysłać pliku: {0}"
        RecTitle                 = "Nagrywanie ekranu"
        RecStartedTitle          = "Nagrywanie ekranu rozpoczęte!"
        RecStartedBody           = "Trwa nagrywanie ekranu telefonu (limit Androida: 3 min). Kliknij ponownie w menu, aby zatrzymać i pobrać MP4 na Pulpit."
        RecStopping              = "Zatrzymywanie nagrania i pobieranie pliku MP4 na Pulpit..."
        RecSavedTitle            = "Zapisano nagranie ekranu!"
        RecSavedBody             = "{0} ({1}) zapisano na Pulpicie."
        RecErrTitle              = "Nagrywanie ekranu - Błąd"
        RecPullKept              = "Nie udało się pobrać nagrania ({0}). Plik pozostał na telefonie: {1}"
        BgBusyUpdate             = "Zakończ zadania i nagrania oraz wznów ładowanie przed aktualizacją."
        UpdCopyFailed            = "Aktualizacja nie powiodła się. Sprawdź stan instalacji i kopię zapasową. {0}"
        DevInfoTitle             = "Informacje o urządzeniu"
        DevInfoFetching          = "Pobieranie informacji o telefonie..."
        DevInfoStorage           = "Pamięć wewnętrzna / Karta SD (df -h)"
        DevInfoScreen            = "Ekran (rozdzielczość / DPI)"
        DevInfoWifiIp            = "Adres IP Wi-Fi"
        DevInfoBattery           = "Bateria"
        DevInfoBridge            = "Shizuku / Porter / SD Maid SE"
        AppMgrTitle              = "Menedżer aplikacji ADB (bez roota)"
        AppMgrFilterLbl          = "Filtruj:"
        AppMgrCatUser            = "Aplikacje użytkownika (3rd party)"
        AppMgrCatSystem          = "Aplikacje systemowe"
        AppMgrCatDisabled        = "Wyłączone (Disabled)"
        AppMgrCatAll             = "Wszystkie zainstalowane"
        AppMgrCatUninstalled     = "Odinstalowane dla użytkownika (do przywrócenia)"
        AppMgrBtnPull            = "Eksportuj APK"
        AppMgrBtnForceStop       = "Force-Stop"
        AppMgrBtnClear           = "Wyczyść dane"
        AppMgrBtnDisable         = "Wyłącz (Debloat)"
        AppMgrBtnUninstall       = "Odinstaluj (user 0)"
        AppMgrBtnRestore         = "Włącz / Przywróć"
        AppMgrCountFmt           = "Znaleziono pakietów: {0}"
        AppMgrSelectOne          = "Najpierw zaznacz pakiet aplikacji na liście."
        AppMgrConfirmDisable     = "Czy wyłączyć aplikację {0} dla profilu 0? (Można ją później przywrócić przyciskiem 'Włącz / Przywróć')."
        AppMgrConfirmUninstall   = "Czy odinstalować {0} dla profilu 0 (pm uninstall -k --user 0)?`r`nOstrożnie z kluczowymi usługami systemu! Pakiet można później przywrócić z zakładki 'Odinstalowane dla użytkownika'."
        AppMgrConfirmClear       = "Czy na pewno wyczyścić WSZYSTKIE dane i pamięć podręczną aplikacji {0}? (Wyloguje aplikację i usunie jej ustawienia)."
        AppMgrActionOk           = "Gotowe ({0}): {1}"
        AppMgrActionFail         = "Niepowodzenie ({0}): {1}"
        AppMgrPulling            = "Pobieranie APK dla {0}..."
        AppMgrPullDone           = "Zapisano APK ({0}) w {1}."
        AppMgrPullFail           = "Nie udało się pobrać APK dla {0}."
        ApkFolderName            = "ADB_APK"
        ApkFolderDisp            = "Pulpit\ADB_APK"
        TrimCacheTitle           = "Czyszczenie cache aplikacji"
        TrimCacheRunning         = "Wysyłanie polecenia czyszczenia pamięci podręcznej (pm trim-caches)..."
        TrimCacheDone            = "Zakończono czyszczenie cache aplikacji na telefonie."
        TrimCacheErr             = "Nie udało się wyczyścić cache: {0}"
        FgStopTitle              = "Wymuszenie zatrzymania aplikacji"
        FgStopNotFound           = "Nie udało się ustalić aplikacji otwartej obecnie na ekranie telefonu."
        FgStopConfirm            = "Czy wymusić zatrzymanie (force-stop) aplikacji na wierzchu:`r`n{0}?"
        FgStopDone               = "Zatrzymano aplikację: {0}."
        UpdTitle                 = "Aktualizacje ADB Monitor (GitHub)"
        UpdRepoDialogTitle       = "Repozytorium GitHub (aktualizacje)"
        UpdRepoDialogHint        = "Podaj nazwę repozytorium GitHub w formacie wlasciciel/repozytorium (domyślnie: odyn1982/ADB-MONITOR).`r`nZostaw puste, aby przywrócić domyślne repozytorium aktualizacji."
        UpdRepoSaved             = "Zapisano repozytorium GitHub: {0}"
        UpdRepoCleared           = "Przywrócono domyślne repozytorium GitHub: {0}"
        UpdChecking              = "Sprawdzanie najnowszej wersji w GitHub ({0})..."
        UpdUpToDate              = "Masz już najnowszą wersję ADB Monitor (v{0}).`r`nNajnowsze wydanie w GitHub ({1}): v{2}"
        UpdNewAvail              = "Dostępna jest nowsza wersja ADB Monitor: v{0} (obecna: v{1})!`r`nWydanie: {2}`r`n`r`nCzy otworzyć stronę pobierania na GitHubie w przeglądarce?"
        UpdError                 = "Nie udało się sprawdzić aktualizacji dla {0}:`r`n{1}"
        RebootTitle              = "Restart telefonu"
        RebootConfirmTitle       = "Potwierdzenie restartu"
        RebootConfirmBody        = "Czy na pewno chcesz uruchomić ponownie telefon ({0})?"
        RebootSent               = "Wysłano polecenie: {0}."
        LogFolderName            = "ADB_Logi"
        LogFolderDisp            = "Pulpit\ADB_Logi"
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
        LogcatLblErr             = "Logcat (Błędy i Crashe)"
        LogcatLblAll             = "Logcat (Pełny zrzut bufora)"
        LogcatFetching           = "Pobieranie dziennika z telefonu..."
        LogcatPrefixErr          = "Logcat_Bledy"
        LogcatErrTitle           = "Dziennik logcat - Błąd"
        LogcatTimeout            = "Przekroczono czas oczekiwania na logcat z telefonu."
        LogcatEmpty              = "(Brak wpisów w buforze logcat)"
        LogcatSavedTitle         = "Zapisano dziennik logcat!"
        LogcatSavedBody          = "{0} ({1}) w {2}."
        LiveLogTitle             = "Nagrywanie logcat"
        LiveLogHdr               = "Logcat na żywo (nagranie błędu)"
        LiveLogStartedTitle      = "Nagrywanie logcat rozpoczęte!"
        LiveLogStartedBody       = "Odtwórz błąd na telefonie i zatrzymaj nagrywanie logcat."
        LiveLogErrTitle          = "Nagrywanie logcat - Błąd"
        LiveLogStoppedTitle      = "Nagrywanie logcat zatrzymane"
        LiveLogStoppedBody       = "Zapisano dotychczasowy log ({0}, {1}) w {2}."
        LiveLogSavedTitle        = "Zapisano nagranie logcat!"
        LiveLogSaveErrTitle      = "Nagrywanie logcat - Błąd zapisu"
        DmesgTitle               = "Log jądra (dmesg)"
        DmesgFetching            = "Pobieranie logu jądra z telefonu..."
        DmesgDeniedTitle         = "Log jądra (dmesg) - Brak uprawnień"
        DmesgDeniedBody          = "Odczyt dmesg wymaga roota. Użyj opcji 'Generuj pełny raport błędów (bugreport.zip)' — zawiera log jądra bez roota."
        DmesgHdr                 = "Log jądra systemu (dmesg)"
        DmesgSavedTitle          = "Zapisano log jądra (dmesg)!"
        DmesgErrTitle            = "Log jądra (dmesg) - Błąd"
        BugTitle                 = "Raport bugreport.zip"
        BugBusyBody              = "Generowanie pełnego raportu błędów już trwa. Poczekaj na komunikat o zakończeniu."
        BugStartTitle            = "Generowanie bugreport.zip..."
        BugStartBody             = "Trwa zbieranie pełnego raportu błędów (logcat, dmesg, dumpsys). To może potrwać 1–3 minuty — dam znać po zakończeniu."
        BugErrTitle              = "Raport bugreport.zip - Błąd"
        BugReadyTitle            = "Pełny raport bugreport.zip gotowy!"
        BugReadyBody             = "{0} ({1}) zapisano w {2}."
        BugFailTitle             = "Błąd generowania bugreport.zip"
        BugFailDefault           = "Nie udało się utworzyć pliku bugreport.zip (sprawdź połączenie z telefonem)."
        LogDirErrTitle           = "Folder z logami - Błąd"
        AdbRestartTray           = "ADB Monitor: Restartowanie serwera..."
        AdbRestartStatus         = "Status: Restartowanie ADB..."
        AdbRestartDone           = "Serwer ADB został zrestartowany."
        AdbHungTray              = "ADB Monitor: Zawieszenie - restartuję..."
        AdbHungBody              = "Serwer ADB zawiesił się. Automatyczny restart..."
        ConnTitle                = "ADB Połączono ({0})"
        ConnBody                 = "Wykryto: {0}{1}"
        UnauthTray               = "ADB Monitor: Nieautoryzowany!"
        UnauthStatus             = "Status: Nieautoryzowany"
        UnauthTitle              = "ADB - Wymagana zgoda"
        UnauthBody               = "Odblokuj telefon i kliknij Zezwalaj na debugowanie USB."
        OfflineTray              = "ADB Monitor: Offline (restartuję...)"
        OfflineStatus            = "Status: Offline"
        OfflineTitle             = "ADB - Telefon Offline"
        OfflineBody              = "Automatycznie restartuję serwer ADB..."
        UsbNoAdbTray             = "ADB Monitor: {0} (USB, brak ADB!)"
        UsbNoAdbStatus           = "Status: {0} - USB wykryte, brak ADB!"
        UsbNoAdbTitle            = "Wykryto telefon ({0}) na USB, ale ADB go nie widzi!"
        UsbNoAdbBody             = "Sprawdź Debugowanie USB, tryb przesyłania plików (MTP) lub kliknij Restartuj serwer ADB."
        NoPhoneTray              = "ADB Monitor: Brak podłączonego telefonu"
        NoPhoneStatus            = "Status: Brak telefonu"
        DisconnTitle             = "ADB Rozłączono"
        DisconnBody              = "Nie wykryto podłączonego smartfona."
        LimitTitle               = "Limit ładowania"
        LimitDisabledBody        = "Limit ładowania został wyłączony."
        LimitSetBody             = "Ustawiono limit ładowania na {0}%."
        PopupTitle               = "Alarm ładowania"
        PopupOnBody              = "Po osiągnięciu limitu pojawi się wyraźne okno alarmu z dźwiękiem."
        PopupOffBody             = "Wyłączono okno alarmu — pojawi się tylko dymek w zasobniku."
        HookDialogTitle          = "Komenda PC przy limicie baterii"
        HookDialogHint           = "Opcjonalnie: wpisz komendę Windows (CMD), która ma się wykonać po osiągnięciu limitu baterii`r`n(np. wyłączenie gniazdka Wi-Fi przez curl lub odcięcie portu USB w hubie z PPPS przez uhubctl). Zostaw puste, aby wyłączyć."
        HookSavedBody            = "Zapisano komendę PC uruchamianą przy limicie ładowania."
        HookClearedBody          = "Wyłączono dodatkową komendę PC przy limicie."
        CutoffRootTitle          = "Odcięcie ładowania (tylko root)"
        CutoffOnBody             = "Włączono próbę odcięcia w telefonie (działa wyłącznie z rootem; bez roota zadziała alarm)."
        CutoffTitle              = "Odcięcie ładowania"
        CutoffOffBody            = "Wyłączono odcięcie w telefonie — przy limicie zadziała alarm."
        ResumeDoneTitle          = "Wznowiono ładowanie!"
        ResumeDoneBody           = "Przywrócono normalne ładowanie baterii na telefonie."
        ResumeNoneBody           = "Nie wykryto aktywnego odcięcia sprzętowego lub brak roota."
        BridgeAutoOn             = "Włączono automatyczne uruchamianie Shizuku/Porter po podłączeniu telefonu."
        BridgeAutoOff            = "Wyłączono automatyczne uruchamianie Shizuku/Porter."
        LangChangedTitle         = "Język zmieniony"
        LangChangedBody          = "Przełączono interfejs ADB Monitor na język polski."
        AutostartTitle           = "Autostart Windows"
        AutostartOn              = "ADB Monitor będzie uruchamiać się automatycznie ze startem Windows."
        AutostartOff             = "Wyłączono automatyczne uruchamianie ADB Monitor z Windows."
        AutostartErr             = "Nie udało się zmienić ustawienia autostartu: {0}"
        CapsChecking             = "System: brak połączenia"
        CapsRootOk               = "Root: TAK ({0})"
        CapsRootDenied           = "Root: wykryto su (brak zgody)"
        CapsRootNo               = "Brak roota"
        CapsSummaryFmt           = "Android {0} (API {1}) | {2}"
        CapsUnknown              = "System: nieznany"
        CapTagNoRoot             = "wym. root"
        CapTagAndroid11          = "wym. Android 11+"
        CapTagAndroid5           = "wym. Android 5+"
        CapTagAndroid44          = "wym. Android 4.4+"
        CapTagSamsung            = "tylko Samsung"
        MenuFeatureCompat        = "Zgodność funkcji (Android / Root)..."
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
        CompatAltDmesg           = "Alternatywa bez roota: użyj 'Generuj pełny raport błędów (bugreport.zip)' — zawiera log jądra!"
        CompatAltCutoff          = "Alternatywa bez roota: użyj 'Okno alarmu przy limicie' lub 'Komenda PC przy limicie' (gniazdko Wi-Fi / uhubctl)."
        CompatAltPair11          = "Alternatywa na Android 10: użyj 'Połącz przez Wi-Fi (z kabla USB)' — działa bez roota!"
        CompatAltSamsung         = "Tryb Download (Odin) dotyczy wyłącznie telefonów Samsung."
        CompatAltSdMaid10        = "Na Android 10 (API 29) pomijane jest MANAGE_EXTERNAL_STORAGE (tylko Android 11+); reszta uprawnień działa."
        CompatAltShizuku10       = "Na Android 10 aktywacja Shizuku/Porter wymaga kabla USB (ten skrypt robi to automatycznie!)."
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
        CompatFeatDebloat        = "Menedżer aplikacji (Debloat / Eksport APK / Force-Stop)"
        CompatFeatRestore        = "Przywracanie odinstalowanych aplikacji (install-existing)"
        CompatFeatDownload       = "Restart do trybu Download (Odin)"
        DevInfoRoot              = "Root"
        PairWarnOldAndroid       = "Uwaga: aktywny telefon ma Android {0} (API {1}). Parowanie bez kabla wymaga Androida 11+ na docelowym telefonie (dla Androida 10 użyj 'Połącz przez Wi-Fi z kabla USB')."
        UpdNewAvailAuto          = "Dostępna jest nowsza wersja ADB Monitor: v{0} (obecna: v{1})!`r`nWydanie: {2}`r`nPlik aktualizacji: {3} ({4})`r`n`r`nTAK = Pobierz i zaktualizuj automatycznie teraz (ustawienia zostaną zachowane)`r`nNIE = Otwórz stronę wydania na GitHubie w przeglądarce`r`nANULUJ = Zamknij"
        UpdDownloading           = "Pobieranie aktualizacji v{0} ({1})..."
        UpdExtracting            = "Rozpakowywanie aktualizacji v{0}..."
        UpdApplyingTitle         = "Instalowanie aktualizacji v{0}!"
        UpdApplyingBody          = "Pobrano v{0}. ADB Monitor za chwilę zrestartuje się w nowej wersji (ustawienia zachowane)."
        UpdAutoFail              = "Automatyczna aktualizacja nie powiodła się:`r`n{0}`r`n`r`nCzy otworzyć stronę pobierania na GitHubie w przeglądarce?"
        UpdNoScriptInZip         = "W pobranym archiwum ZIP nie znaleziono pliku adb_monitor.ps1."
        UpdInvalidFile           = "Pobrany plik jest za mały lub uszkodzony."
        CapTagAndroid7           = "wym. Android 7+"
        CapTagAndroid8           = "wym. Android 8+"
        TextSentAscii            = "Wpisano tekst ze schowka ({0} zn.) na telefonie (zamieniono znaki spoza ASCII — ograniczenie ADB)."
        TextNoAsciiLeft          = "Tekst w schowku nie zawiera znaków możliwych do wpisania przez ADB (input text obsługuje tylko ASCII)."
        AppMgrRestoreAndroid8    = "Przywracanie odinstalowanych aplikacji (install-existing) wymaga Androida 8.0+ (API 26)."
        AutostartPortableWarn    = "ADB Monitor działa w trybie przenośnym (Portable, np. z pendrive'a).`r`nSkrót w Autostarcie Windows zapisze bieżącą literę dysku ({0}) i przestanie działać po wyjęciu pendrive'a lub zmianie jego litery.`r`n`r`nCzy mimo to chcesz włączyć Autostart Windows?"
        UpdNoReleases            = "Repozytorium {0} nie ma jeszcze opublikowanego wydania (GitHub Release).`r`nUwaga: wersje robocze (Draft) oraz Pre-release nie są traktowane jako najnowsze wydanie.`r`n`r`nCzy otworzyć stronę Releases na GitHubie w przeglądarce?"
        SelectFfmpegTitle        = "Wskaż plik ffmpeg.exe"
        SelectFfmpegFilter       = "FFmpeg (ffmpeg.exe)|ffmpeg.exe|Wszystkie pliki (*.*)|*.*"
        FfmpegSaved              = "Zapisano ścieżkę ffmpeg.exe."
        MenuPathFfmpeg           = "Zmień ścieżkę ffmpeg.exe"
        MenuOpenTools            = "Otwórz folder narzędzi (tools\)"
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
        MenuConvertVideoBusy     = "Konwertowanie wideo w toku (ffmpeg)..."
        ConvBusyBody             = "Konwersja wideo w tle już trwa. Poczekaj na powiadomienie o zakończeniu."
        ApkContainerEmpty        = "Archiwum {0} nie zawiera plików APK."
        ApkInfoTitle             = "Instalacja: {0}"
        ApkInfoName              = "Nazwa: {0}"
        ApkInfoPkg               = "Pakiet: {0}"
        ApkInfoVer               = "Wersja: {0} (kod {1})"
        ApkInfoSdk               = "Min. SDK: {0}   Docelowe SDK: {1}"
        ApkInfoAbi               = "Architektury: {0}"
        ApkInfoParts             = "Części (split APK): {0}"
        ApkInfoTooNew            = "Instalacja zablokowana. Wymagane SDK {0}, dostępne SDK {1}. Wybierz zgodną wersję."
        ApkInfoPerms             = "Uprawnienia ({0}):"
        ApkInfoInstall           = "Instaluj"
        ApkObbFail               = "{0}: aplikacja zainstalowana, ale nie wszystkie pliki OBB zostały skopiowane."
        BundletoolMissing        = "{0} wymaga narzędzia bundletool (plik .jar) oraz Javy.`r`nUmieść bundletool-all-*.jar w folderze tools\bundletool i zainstaluj Javę (JRE 11+) albo wskaż ścieżki w Ustawieniach."
        DropTitle                = "Upuść pliki na telefon"
        DropHint                 = "Przeciągnij tutaj pliki:`r`n- APK / APKS / XAPK / APKM / AAB - instalacja`r`n- inne pliki i foldery - kopiowanie do Download"
        CrashTitle               = "Awaria aplikacji: {0}"
        CrashBody                = "{0}: {1}`r`nSzczegóły zapisane w folderze logów."
        AppLogTitle              = "Logcat aplikacji"
        AppLogOldAndroid         = "Filtrowanie logcat po procesie (--pid) wymaga Androida 7.0+."
        AppLogNotRunning         = "Aplikacja {0} nie jest uruchomiona. Uruchom ją na telefonie i spróbuj ponownie."
        AppLogSaved              = "Zapisano logcat aplikacji: {0}"
        AppMgrBtnPerms           = "Uprawnienia..."
        AppMgrBtnDoze            = "Optymalizacja baterii"
        AppMgrBtnAppLog          = "Logcat aplikacji"
        AppMgrBtnUad             = "Pobierz listę UAD"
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
        DiagTitle                = "Diagnostyka"
        DiagSaved                = "Zapisano raport diagnostyczny w {0}."
        DozeTitle                = "Optymalizacja baterii (Doze)"
        DozeSystem               = "{0} jest na systemowej białej liście - nie można tego zmienić."
        DozeAskRemove            = "{0} jest wyłączona z optymalizacji baterii.`r`nPrzywrócić optymalizację (zalecane dla baterii)?"
        DozeAskAdd               = "Wyłączyć optymalizację baterii dla {0}?`r`nAplikacja będzie mogła działać w tle (np. powiadomienia), kosztem baterii."
        DozeDone                 = "Gotowe: {0}"
        DozeFail                 = "Nie udało się: {0}"
        GnirNoApk                = "Brak gnirehtet.apk obok gnirehtet.exe. Pobierz pełną paczkę gnirehtet (Rust) do tools\gnirehtet."
        GnirStarted              = "Udostępnianie internetu z PC do telefonu (reverse tethering) włączone. Zatwierdź prośbę VPN na telefonie."
        GnirStopped              = "Reverse tethering (gnirehtet) zatrzymany."
        MdnsTitle                = "Telefony w sieci (mDNS)"
        MdnsHint                 = "Urządzenia z włączonym debugowaniem bezprzewodowym (Android 11+) w tej samej sieci Wi-Fi. Pozycje 'parowanie' wymagają kodu z telefonu."
        MdnsConnect              = "Połącz / sparuj"
        MdnsTagPair              = "parowanie"
        MdnsTagConnect           = "połączenie"
        MdnsNone                 = "Nic nie znaleziono. Włącz 'Debugowanie bezprzewodowe' na telefonie i kliknij Odśwież."
        MdnsConnected            = "Połączono z {0}"
        MdnsConnectFail          = "Nie udało się połączyć z {0}:`r`n{1}"
        MenuBatHealth            = "Kondycja baterii (cykle, pojemność)..."
        MenuCrashWatch           = "Powiadamiaj o awariach aplikacji"
        MenuDiag                 = "Zapisz diagnostykę..."
        MenuDropWin              = "Okno 'upuść pliki'..."
        MenuGnirehtet            = "Internet z PC przez USB (gnirehtet)"
        MenuGnirehtetStop        = "Zatrzymaj gnirehtet"
        MenuMdns                 = "Znajdź telefony w sieci (mDNS)..."
        MenuPathAapt2            = "Ścieżka aapt2..."
        MenuPathBundletool       = "Ścieżka bundletool (.jar)..."
        MenuPathGnir             = "Ścieżka gnirehtet..."
        MenuPhoneSet             = "Ustawienia telefonu"
        MenuPortFwd              = "Przekierowanie portów (forward / reverse)..."
        MenuPsAnim05             = "Animacje 0.5x (szybciej)"
        MenuPsAnim1              = "Animacje 1x (domyślnie)"
        MenuPsAnim0              = "Animacje wyłączone"
        MenuPsDarkOn             = "Tryb ciemny: włącz"
        MenuPsDarkOff            = "Tryb ciemny: wyłącz"
        MenuPsStayOn             = "Nie wygaszaj ekranu podczas ładowania"
        MenuPsStayOff            = "Wygaszaj ekran normalnie"
        MenuPsDpi                = "Gęstość ekranu (DPI)..."
        MenuPsRes                = "Rozdzielczość ekranu..."
        MenuPsReset              = "Przywróć DPI i rozdzielczość"
        MenuPlug                 = "Gniazdko smart przy limicie..."
        MenuScrcpyAudioRec       = "Nagrywaj obraz + dźwięk (MKV)"
        MenuScrcpyAudioRecStop   = "Zatrzymaj nagrywanie scrcpy"
        MenuScrcpyCamera         = "Kamera telefonu jako podgląd"
        MenuScrcpyNewDisp        = "Aplikacja na wirtualnym ekranie..."
        MenuScrcpyOtg            = "Tryb OTG (klawiatura i mysz bez ADB)"
        MenuSideload             = "Aktualizacja OTA (adb sideload)..."
        MenuToasts               = "Nowoczesne powiadomienia Windows"
        MenuUadUpdate            = "Pobierz/odśwież listę UAD (ocena ryzyka)"
        NeedAndroid              = "Ta funkcja wymaga {0} lub nowszego."
        OtgUsbOnly               = "Tryb OTG działa tylko przez kabel USB."
        OtgConfirm               = "Tryb OTG przejmuje telefon na wyłączność: serwer ADB zostanie zatrzymany do zamknięcia okna scrcpy (nagrywanie, logcat i zadania w tle zostaną przerwane).`r`nKontynuować?"
        OtgTray                  = "ADB Monitor: tryb OTG (ADB wstrzymane)"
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
        PlugOnBody               = "Bateria {0}% (limit {1}%) - gniazdko smart włączone ponownie."
        PlugNoteFail             = "`r`nNie udało się wyłączyć gniazdka smart (szczegóły w logu diagnostycznym)."
        PortTitle                = "Przekierowanie portów"
        PortTypeReverse          = "reverse: telefon -> PC"
        PortTypeForward          = "forward: PC -> telefon"
        PortLblPorts             = "Port PC / port telefonu:"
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
        RiskTagBlocked           = "ZABLOKOWANY"
        RiskTagWarn              = "RYZYKO"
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
        SideloadIntro            = "1. Uruchom telefon w trybie recovery (menu Restart).`r`n2. W recovery wybierz 'Apply update from ADB'.`r`n3. Kliknij OK i wskaż oficjalny plik OTA (.zip) dla TEGO modelu.`r`n`r`nNieodpowiedni plik może uszkodzić system!"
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
        UadUnknownPkg            = "Pakietu nie ma na liście UAD."
        UadNoList                = "Brak listy UAD - kliknij 'Pobierz listę UAD', aby widzieć opis i ocenę ryzyka pakietów."
        UpdNoHash                = "Brak sumy SHA-256 dla {0}. Dostępna tylko instalacja ręczna."
        UpdHashMismatch          = "Suma SHA-256 pobranego pliku nie zgadza się z opublikowaną - aktualizacja przerwana (plik usunięty)."
        UpdSignatureMismatch     = "Nowa wersja nie ma ważnego podpisu tym samym certyfikatem co obecna - aktualizacja przerwana."
    }
    EN = @{
        ProfileRequired          = "Select the intended device and switch Android to the owner profile (user 0)."
        NotVerified              = "Command completion unconfirmed. Check the device."
        SessionOnly              = "Could not save settings. Changes apply to this session only."
        BusyJobs                 = "Finish active recordings, reports and transfers first. Check the jobs panel."
        Interrupted              = "Interrupted. Check partial files."
        RestorePending           = "Check power and resume charging on the original device."
        PickFiles                = "Choose files…"
        MtpChoice                = "Open {0} ({1})? MTP selection is independent of ADB."
        ConnectRetry             = "Paired. Connection to {0} failed. Check the connection port."
        RecoveryLog              = "Save failed. Check the source recording at {0}."
        SaveReport               = "Save the report shown above?"
        ArchiveLimit             = "Invalid or oversized archive."
        ConfirmInstall           = "Install {0} on {1} (user 0)? Compatibility is unconfirmed."
        ConfirmSplit             = "Install these files as a single split APK?"
        DropSummary              = "Target {0}. Packages {1}, other files {2}.`r`nYes — install and copy the rest. No — copy all only. Cancel — abort."
        ConfirmCopy              = "Copy files ({0}) to {1}?"
        ProcessDone              = "Process finished"
        PinnedMissing            = "Selected device missing {0}"
        MenuJobs                 = "&Jobs and history…"
        MenuMirror               = "Mirror screen (scrcpy)"
        JobCancel                = "Cancel selected transfer"
        JobEmpty                 = "No active transfers"
        Waiting                  = "Waiting for response…"
        DefaultPhone             = "Android Smartphone"
        BtnSave                  = "Save"
        BtnCancel                = "Cancel"
        BtnClose                 = "Close"
        BtnCopy                  = "Copy to Clipboard"
        BtnRefresh               = "Refresh"
        CopiedTitle              = "Copied!"
        CopiedBody               = "Device information has been copied to clipboard."
        AdbNotFoundMsg           = "Could not find adb.exe in standard locations. Please select adb.exe in the next window."
        SelectAdbTitle           = "Select adb.exe"
        SelectAdbFilter          = "ADB (adb.exe)|adb.exe|All files (*.*)|*.*"
        SelectScrcpyTitle        = "Select scrcpy.exe"
        SelectScrcpyFilter       = "scrcpy (scrcpy.exe)|scrcpy.exe|All files (*.*)|*.*"
        ScrcpySaved              = "Saved scrcpy.exe path."
        BatNoData                = "Battery: no data"
        BatPrefix                = "Battery"
        BatChargingShort         = "(Chg)"
        BatCharging              = "Charging"
        BatChargingFmt           = "Charging: {0} / {1}"
        BatToFullFmt             = "To full: {0}"
        BatFullShort             = "(Full)"
        BatFull                  = "Full"
        BatDischargingFmt        = "Discharging: -{0} / -{1}"
        BatCutoffActive          = "[Cutoff active]"
        BatResumedTitle          = "Battery - Charging resumed"
        BatResumedBody           = "Battery dropped to {0}%. Charging resumed (limit: {1}%)."
        LimitReachedTitle        = "Charge limit {0}% reached!"
        LimitReachedRootBody     = "Battery is at {0}%. Hardware charging cutoff applied (root)."
        LimitNoteNoRoot          = "`r`n`r`nNote: On-device hardware charging cutoff requires root — unrooted Android blocks modifying charging state."
        LimitNoteUnsupported     = "`r`n`r`nNote: This kernel does not support sysfs charging cutoff."
        LimitNoteHookRan         = "`r`n`r`nExecuted custom PC cutoff command."
        LimitReachedWarnTitle    = "Charge limit {0}% reached! ({1}%)"
        LimitReachedWarnBody     = "Unplug the USB cable to protect your battery."
        LimitPopupTitle          = "ADB Monitor - Charge Limit {0}%"
        LimitPopupBody           = "Battery on {0} reached {1}% (configured limit: {2}%).`r`nYou can unplug the USB cable now to protect battery health.{3}"
        BridgeNotChecked         = "Shizuku / Porter: not checked"
        BridgeNoAdb              = "Status: No ADB connection"
        BridgeRunning            = "Running"
        BridgeStopped            = "Stopped"
        BridgeNotInstalled       = "Not installed"
        BridgeStatusFmt          = "Shizuku: {0} | Porter: {1} | SD Maid SE: {2}"
        CmdHintPorter            = "Paste the exact command from Porter (Start by connecting to a computer -> View command).`r`nThe script will save it and automatically use your adb.exe path. Leave empty to use auto-detection."
        CmdHintShizuku           = "Paste the exact startup command from Shizuku (e.g., adb shell /data/app/.../libshizuku.so).`r`nThe script will save it and automatically use your adb.exe path. Leave empty to use auto-detection."
        CmdDialogTitle           = "Startup Command: {0}"
        CmdSavedTitle            = "{0} - Command saved"
        CmdSavedBody             = "Saved custom startup command for {0}."
        CmdAutoTitle             = "{0} - Auto-detection"
        CmdAutoBody              = "Cleared custom command. The script will auto-detect {0} path."
        NoAdbConnected           = "No phone connected via ADB."
        AppNotInstalled          = "{0} is not installed on this phone."
        BridgeNoCmdTitle         = "{0} - Command missing"
        BridgeNoCmdBody          = "Could not auto-detect startup command. Paste it in: Shizuku / Porter -> Set {0} startup command..."
        BridgeStartedTitle       = "{0} started!"
        BridgeStartedBody        = "{0} service is now running via ADB."
        BridgeNoResponse         = "No response from ADB"
        BridgeNotDetectedTitle   = "{0} - Service not detected"
        BridgeNotDetectedBody    = "Command ran, but the service process did not report back. Output: {0}"
        BridgeReconnectedTitle   = "Reconnected!"
        BridgeReconnectedBody    = "Automatically started: {0}. ({1})"
        BridgeStatusBalloon      = "Shizuku / Porter / SD Maid SE Status"
        SdMaidNotInstalled       = "SD Maid SE (eu.darken.sdmse) is not installed on this phone."
        SdMaidStartedBridge      = "Started {0}. "
        SdMaidReadyTitle         = "SD Maid SE ready!"
        SdMaidReadyBody          = "{0}Granted ADB permissions and launched SD Maid SE on the phone."
        TrayStarting             = "ADB Monitor: Starting..."
        StatusChecking           = "Status: Checking..."
        MenuDevices              = "Active Device"
        MenuDevicesAuto          = "Auto (prefer USB, then Wi-Fi)"
        MenuDevicesNone          = "(no connected devices)"
        DeviceSwitchedTitle      = "Active device switched"
        DeviceSwitchedBody       = "Active phone: {0}"
        DeviceAutoBody           = "Restored automatic device selection (USB -> Wi-Fi)."
        MenuOpenPhone            = "Open Phone (Internal Storage)"
        MenuOpenCard             = "Open Card (SD Card)"
        MenuPhotos               = "Open Photos (DCIM\Camera)"
        MenuPhotoCard            = "From SD Card (Card\DCIM\Camera)"
        MenuPhotoPhone           = "From Internal Storage (Phone\DCIM\Camera)"
        MenuQuick                = "Quick Actions (PC <-> Phone)"
        MenuOpenUrlClip          = "Open URL from PC clipboard on phone"
        MenuTypeClip             = "Type text from PC clipboard into phone field"
        MenuPushFile             = "Send file(s) to phone (adb push -> Download)..."
        MenuScreenRec            = "Record phone screen (MP4, up to 3 min)"
        MenuScreenRecStop        = "Stop screen recording (RECORDING...)"
        MenuWifi                 = "ADB over Wi-Fi"
        MenuWifiConn             = "Connect via Wi-Fi (from USB cable)"
        MenuWifiPair11           = "Pair wirelessly — Android 11+ (adb pair)..."
        MenuWifiDiscon           = "Disconnect all Wi-Fi connections"
        MenuTools                = "ADB Tools"
        MenuDeviceInfo           = "Device Info (storage, IP, system)..."
        MenuCmd                  = "Open ADB Console (CMD)"
        MenuScreenshot           = "Take Screenshot (Desktop + Clipboard)"
        MenuApk                  = "Install APK file..."
        MenuScrcpy               = "Mirror Phone Screen (scrcpy)"
        MenuScrcpyStd            = "Standard"
        MenuScrcpyOff            = "Turn phone screen off (--turn-screen-off)"
        MenuScrcpyWifi           = "Wi-Fi Low-Bandwidth (1024px / 2M / 30fps)"
        MenuScrcpyRec            = "Record screen via scrcpy (MP4, no 3-min limit)"
        MenuApps                 = "App Management (no root)"
        MenuAppManager           = "App Manager (Debloat / Export APK / Force-Stop)..."

        MenuTrimCache            = "Clear app caches system-wide (trim-caches)"
        MenuForceStopFg          = "Force-Stop current foreground app"
        MenuLogs                 = "Error Logs / Diagnostics (ROM)"
        MenuLogcatNow            = "Save current logcat (all buffers)"
        MenuLogcatErr            = "Save errors & crashes only (logcat E/F + crash)"
        MenuLogcatLive           = "Record live logcat"
        MenuLogcatStop           = "Stop live logcat recording (RECORDING...)"
        MenuDmesg                = "Save kernel log (dmesg - requires root)"
        MenuBugreport            = "Generate full bug report (bugreport.zip)"
        MenuBugreportBusy        = "Generating bugreport.zip (in progress...)"
        MenuOpenLogs             = "Open logs folder (Desktop\ADB_Logs)"
        MenuReboot               = "Reboot Phone"
        MenuRebNormal            = "Normal Reboot"
        MenuRebRecov             = "Recovery Mode"
        MenuRebBoot              = "Bootloader / Fastboot Mode"
        MenuRebDown              = "Download Mode (Odin - Samsung)"
        MenuBattery              = "Battery & Charging"
        MenuBatRefresh           = "Refresh power (W / A) & time now"
        MenuChargeLimit          = "Charge Limit (alert / cutoff)"
        LimitOff                 = "Disabled"
        Limit80Rec               = "80% (recommended)"
        MenuBatPopup             = "Show popup alert at limit (recommended without root)"
        MenuBatHook              = "PC command at limit (e.g., Wi-Fi smart plug / uhubctl)..."
        MenuBatCutoff            = "Hardware charge cutoff on phone (root only)"
        MenuBatResume            = "Resume charging (root or plug)"
        MenuBridge               = "Shizuku / Porter / SD Maid SE"
        MenuBridgeCheck          = "Check status & reconnect (Shizuku / Porter)"
        MenuStartShizuku         = "Start / Reconnect Shizuku"
        MenuStartPorter          = "Start / Reconnect Porter (d4rken)"
        MenuRunSdMaid            = "Prepare & launch SD Maid SE"
        MenuEditShizuku          = "Set / edit Shizuku startup command..."
        MenuEditPorter           = "Set / edit Porter startup command..."
        MenuBridgeAuto           = "Auto-start Shizuku/Porter on connect"
        MenuCheckNow             = "Check now"
        MenuRestartAdb           = "Restart ADB Server"
        MenuSettings             = "Settings"
        MenuLanguage             = "Language / Język"
        MenuAutostart            = "Run at Windows startup"
        MenuCheckUpdates         = "Check for updates (GitHub)..."
        MenuSetGitHubRepo        = "Set GitHub repository for updates..."
        MenuPathAdb              = "Change adb.exe path"
        MenuPathScrcpy           = "Change scrcpy.exe path"
        MenuExit                 = "Exit"
        MtpNoDcim                = "DCIM folder not found in '{0}'. Opening root folder."
        MtpNoStorage             = "Detected {0}, but '{1}' is not visible. Unlock the screen (MTP mode)."
        MtpNotFound              = "No phone found in This PC (MTP). Check the USB cable."
        MtpError                 = "Error opening '{0}': {1}"
        WifiNeedUsb              = "First connect your phone via USB cable (and ensure the tray icon is green)."
        WifiNoIp                 = "Could not detect phone IP address. Enable Wi-Fi on your phone (same network as PC)."
        WifiSwitching            = "Switching to Wi-Fi mode ({0}:5555)..."
        WifiConnTitle            = "ADB Wi-Fi - Connected!"
        WifiConnBody             = "Connected to {0}:5555. You can now unplug the USB cable."
        WifiErrTitle             = "ADB Wi-Fi - Error"
        WifiErrBody              = "Failed to connect to {0}:5555. ({1})"
        WifiDisconnBody          = "Wi-Fi sessions disconnected. Check wireless debugging on the device."
        PairDialogTitle          = "ADB Wi-Fi Pairing (Android 11+)"
        PairDialogInfo           = "On your phone open: Developer options -> Wireless debugging -> Pair device with pairing code."
        PairLblAddr              = "Pairing IP & port (e.g., 192.168.1.50:37123):"
        PairLblCode              = "6-digit pairing code (e.g., 482910):"
        PairLblConn              = "Optional: Connect IP & port from main Wireless debugging screen (e.g., 192.168.1.50:41235):"
        PairBtnPair              = "Pair & Connect"
        PairMissingFields        = "Enter both the pairing IP:port and the 6-digit pairing code."
        PairOkOnlyTitle          = "Device paired!"
        PairOkOnlyBody           = "Successfully paired with {0}. Provide the connect IP:port to connect automatically."
        PairOkConnTitle          = "Paired & connected over Wi-Fi!"
        PairOkConnBody           = "Connected wirelessly to {0}."
        PairFailTitle            = "ADB Pairing Failed"
        PairFailBody             = "Could not pair with {0}: {1}"
        CmdTitle                 = "ADB Console"
        ShotTitle                = "Screenshot"
        ShotDoneTitle            = "Screenshot saved!"
        ShotDoneBody             = "Saved to Desktop ({0}) and copied to clipboard."
        ShotErrTitle             = "Screenshot - Error"
        ShotErrEmpty             = "Failed to capture image from phone."
        ApkTitle                 = "Install APK"
        ApkDialogTitle           = "Select APK file to install on the phone"
        ApkDialogFilter          = "Android packages (*.apk;*.apks;*.xapk;*.apkm;*.aab)|*.apk;*.apks;*.xapk;*.apkm;*.aab|All files (*.*)|*.*"
        ApkInstalling            = "Installing {0} on the phone..."
        ApkDoneTitle             = "Installation complete!"
        ApkDoneBody              = "Successfully installed: {0}"
        ApkErrTitle              = "APK Install Error"
        ApkErrBody               = "Failed to install {0}: {1}"
        ScrcpyErrTitle           = "scrcpy - Error"
        ScrcpyRecStartTitle      = "scrcpy recording started"
        ScrcpyRecStartBody       = "Recording screen to {0} on Desktop. Close the scrcpy window to finish recording."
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
        PushDoneTitle            = "Sent to phone!"
        PushDoneBody             = "Transferred {0} of {1} file(s) to /sdcard/Download."
        PushErrTitle             = "File Push Error"
        PushErrBody              = "Failed to push file: {0}"
        RecTitle                 = "Screen Recording"
        RecStartedTitle          = "Screen recording started!"
        RecStartedBody           = "Recording phone screen (Android limit: 3 min). Click the menu item again to stop and pull MP4 to Desktop."
        RecStopping              = "Stopping recording and pulling MP4 to Desktop..."
        RecSavedTitle            = "Screen recording saved!"
        RecSavedBody             = "{0} ({1}) saved to Desktop."
        RecErrTitle              = "Screen Recording - Error"
        RecPullKept              = "Could not download the recording ({0}). The file was kept on the phone: {1}"
        BgBusyUpdate             = "Finish tasks and recordings and resume charging before updating."
        UpdCopyFailed            = "Update failed. Check the installation and backup. {0}"
        DevInfoTitle             = "Device Information"
        DevInfoFetching          = "Fetching device info..."
        DevInfoStorage           = "Internal Storage / SD Card (df -h)"
        DevInfoScreen            = "Display (resolution / DPI)"
        DevInfoWifiIp            = "Wi-Fi IP Address"
        DevInfoBattery           = "Battery"
        DevInfoBridge            = "Shizuku / Porter / SD Maid SE"
        AppMgrTitle              = "ADB App Manager (no root)"
        AppMgrFilterLbl          = "Filter:"
        AppMgrCatUser            = "User Apps (3rd party)"
        AppMgrCatSystem          = "System Apps"
        AppMgrCatDisabled        = "Disabled Apps"
        AppMgrCatAll             = "All Installed Apps"
        AppMgrCatUninstalled     = "Uninstalled for user (Restore)"
        AppMgrBtnPull            = "Export APK"
        AppMgrBtnForceStop       = "Force-Stop"
        AppMgrBtnClear           = "Clear Data"
        AppMgrBtnDisable         = "Disable (Debloat)"
        AppMgrBtnUninstall       = "Uninstall (user 0)"
        AppMgrBtnRestore         = "Enable / Restore"
        AppMgrCountFmt           = "Packages found: {0}"
        AppMgrSelectOne          = "Please select an app package from the list first."
        AppMgrConfirmDisable     = "Disable {0} for user 0? (You can restore it anytime using 'Enable / Restore')."
        AppMgrConfirmUninstall   = "Uninstall {0} for user 0 (pm uninstall -k --user 0)?`r`nBe careful with critical system packages! You can restore it later from the 'Uninstalled for user' view."
        AppMgrConfirmClear       = "Are you sure you want to clear ALL data and cache for {0}? (This logs you out and resets app settings)."
        AppMgrActionOk           = "Done ({0}): {1}"
        AppMgrActionFail         = "Failed ({0}): {1}"
        AppMgrPulling            = "Pulling APK for {0}..."
        AppMgrPullDone           = "Saved APK ({0}) in {1}."
        AppMgrPullFail           = "Failed to pull APK for {0}."
        ApkFolderName            = "ADB_APK"
        ApkFolderDisp            = "Desktop\ADB_APK"
        TrimCacheTitle           = "Clear App Caches"
        TrimCacheRunning         = "Clearing app caches system-wide (pm trim-caches)..."
        TrimCacheDone            = "Finished trimming app caches on the phone."
        TrimCacheErr             = "Failed to trim caches: {0}"
        FgStopTitle              = "Force-Stop Foreground App"
        FgStopNotFound           = "Could not detect the app currently open on the phone screen."
        FgStopConfirm            = "Force-stop the current foreground app:`r`n{0}?"
        FgStopDone               = "Force-stopped app: {0}."
        UpdTitle                 = "ADB Monitor Updates (GitHub)"
        UpdRepoDialogTitle       = "GitHub Repository (Updates)"
        UpdRepoDialogHint        = "Enter GitHub repository in owner/repo format (default: odyn1982/ADB-MONITOR).`r`nLeave empty to restore the default update repository."
        UpdRepoSaved             = "Saved GitHub repository: {0}"
        UpdRepoCleared           = "Restored default GitHub repository: {0}"
        UpdChecking              = "Checking latest release on GitHub ({0})..."
        UpdUpToDate              = "You already have the latest version of ADB Monitor (v{0}).`r`nLatest GitHub release ({1}): v{2}"
        UpdNewAvail              = "A newer version of ADB Monitor is available: v{0} (current: v{1})!`r`nRelease: {2}`r`n`r`nOpen the GitHub download page in your browser?"
        UpdError                 = "Could not check updates for {0}:`r`n{1}"
        RebootTitle              = "Reboot Phone"
        RebootConfirmTitle       = "Confirm Reboot"
        RebootConfirmBody        = "Are you sure you want to reboot the phone ({0})?"
        RebootSent               = "Sent command: {0}."
        LogFolderName            = "ADB_Logs"
        LogFolderDisp            = "Desktop\ADB_Logs"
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
        LogcatLblErr             = "Logcat (Errors & Crashes)"
        LogcatLblAll             = "Logcat (Full Buffer Dump)"
        LogcatFetching           = "Capturing logcat from phone..."
        LogcatPrefixErr          = "Logcat_Errors"
        LogcatErrTitle           = "Logcat - Error"
        LogcatTimeout            = "Timed out waiting for logcat from phone."
        LogcatEmpty              = "(No entries in logcat buffer)"
        LogcatSavedTitle         = "Logcat saved!"
        LogcatSavedBody          = "{0} ({1}) in {2}."
        LiveLogTitle             = "Live Logcat"
        LiveLogHdr               = "Live Logcat (Bug Recording)"
        LiveLogStartedTitle      = "Live logcat started!"
        LiveLogStartedBody       = "Reproduce the issue on the phone and stop logcat recording."
        LiveLogErrTitle          = "Live Logcat - Error"
        LiveLogStoppedTitle      = "Live logcat stopped"
        LiveLogStoppedBody       = "Saved captured log ({0}, {1}) in {2}."
        LiveLogSavedTitle        = "Live logcat saved!"
        LiveLogSaveErrTitle      = "Live Logcat - Save Error"
        DmesgTitle               = "Kernel Log (dmesg)"
        DmesgFetching            = "Fetching kernel log from phone..."
        DmesgDeniedTitle         = "Kernel Log (dmesg) - Access Denied"
        DmesgDeniedBody          = "Reading dmesg requires root. Use 'Generate full bug report (bugreport.zip)' instead — it includes kernel logs without root."
        DmesgHdr                 = "Kernel Log (dmesg)"
        DmesgSavedTitle          = "Kernel log (dmesg) saved!"
        DmesgErrTitle            = "Kernel Log (dmesg) - Error"
        BugTitle                 = "Bugreport.zip"
        BugBusyBody              = "A full bug report is already being generated. Please wait for the completion notice."
        BugStartTitle            = "Generating bugreport.zip..."
        BugStartBody             = "Collecting full bug report (logcat, dmesg, dumpsys). This may take 1–3 minutes — you will be notified when done."
        BugErrTitle              = "Bugreport.zip - Error"
        BugReadyTitle            = "Bugreport.zip ready!"
        BugReadyBody             = "{0} ({1}) saved in {2}."
        BugFailTitle             = "Bugreport.zip Error"
        BugFailDefault           = "Failed to create bugreport.zip (check phone connection)."
        LogDirErrTitle           = "Logs Folder - Error"
        AdbRestartTray           = "ADB Monitor: Restarting server..."
        AdbRestartStatus         = "Status: Restarting ADB..."
        AdbRestartDone           = "ADB server has been restarted."
        AdbHungTray              = "ADB Monitor: Hung - restarting..."
        AdbHungBody              = "ADB server hung. Restarting automatically..."
        ConnTitle                = "ADB Connected ({0})"
        ConnBody                 = "Detected: {0}{1}"
        UnauthTray               = "ADB Monitor: Unauthorized!"
        UnauthStatus             = "Status: Unauthorized"
        UnauthTitle              = "ADB - Authorization Required"
        UnauthBody               = "Unlock your phone and tap Allow USB Debugging."
        OfflineTray              = "ADB Monitor: Offline (restarting...)"
        OfflineStatus            = "Status: Offline"
        OfflineTitle             = "ADB - Device Offline"
        OfflineBody              = "Automatically restarting ADB server..."
        UsbNoAdbTray             = "ADB Monitor: {0} (USB, no ADB!)"
        UsbNoAdbStatus           = "Status: {0} - USB detected, no ADB!"
        UsbNoAdbTitle            = "Phone detected ({0}) on USB, but ADB cannot see it!"
        UsbNoAdbBody             = "Check USB Debugging, File Transfer (MTP) mode, or click Restart ADB Server."
        NoPhoneTray              = "ADB Monitor: No phone connected"
        NoPhoneStatus            = "Status: No phone"
        DisconnTitle             = "ADB Disconnected"
        DisconnBody              = "No connected smartphone detected."
        LimitTitle               = "Charge Limit"
        LimitDisabledBody        = "Charge limit has been disabled."
        LimitSetBody             = "Charge limit set to {0}%."
        PopupTitle               = "Charge Alert"
        PopupOnBody              = "A prominent popup alert with sound will appear when the limit is reached."
        PopupOffBody             = "Popup alert disabled — only a tray notification will appear."
        HookDialogTitle          = "PC Command at Charge Limit"
        HookDialogHint           = "Optional: enter a Windows (CMD) command to run when the charge limit is reached`r`n(e.g., turn off a Wi-Fi smart plug via curl or disable a PPPS USB hub port via uhubctl). Leave empty to disable."
        HookSavedBody            = "Saved PC command to run at charge limit."
        HookClearedBody          = "Cleared custom PC command at charge limit."
        CutoffRootTitle          = "Charge Cutoff (root only)"
        CutoffOnBody             = "Enabled on-device hardware cutoff attempt (root only; without root the alert will still trigger)."
        CutoffTitle              = "Charge Cutoff"
        CutoffOffBody            = "Disabled on-device cutoff — only the alert will trigger at limit."
        ResumeDoneTitle          = "Charging resumed!"
        ResumeDoneBody           = "Restored normal battery charging on the phone."
        ResumeNoneBody           = "No active hardware cutoff detected or device is not rooted."
        BridgeAutoOn             = "Enabled auto-starting Shizuku/Porter when phone connects."
        BridgeAutoOff            = "Disabled auto-starting Shizuku/Porter."
        LangChangedTitle         = "Language changed"
        LangChangedBody          = "Switched ADB Monitor interface to English."
        AutostartTitle           = "Windows Startup"
        AutostartOn              = "ADB Monitor will now start automatically with Windows."
        AutostartOff             = "Disabled automatic startup of ADB Monitor with Windows."
        AutostartErr             = "Could not update Windows startup setting: {0}"
        CapsChecking             = "System: not connected"
        CapsRootOk               = "Root: YES ({0})"
        CapsRootDenied           = "Root: su found (access denied)"
        CapsRootNo               = "No root"
        CapsSummaryFmt           = "Android {0} (API {1}) | {2}"
        CapsUnknown              = "System: unknown"
        CapTagNoRoot             = "req. root"
        CapTagAndroid11          = "req. Android 11+"
        CapTagAndroid5           = "req. Android 5+"
        CapTagAndroid44          = "req. Android 4.4+"
        CapTagSamsung            = "Samsung only"
        MenuFeatureCompat        = "Feature Compatibility (Android / Root)..."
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
        CompatAltDmesg           = "No-root alternative: use 'Generate full bug report (bugreport.zip)' — includes kernel logs!"
        CompatAltCutoff          = "No-root alternative: use 'Show popup alert at limit' or 'PC command at limit' (smart plug / uhubctl)."
        CompatAltPair11          = "Android 10 alternative: use 'Connect via Wi-Fi (from USB cable)' — works without root!"
        CompatAltSamsung         = "Download Mode (Odin) is supported on Samsung devices only."
        CompatAltSdMaid10        = "On Android 10 (API 29), MANAGE_EXTERNAL_STORAGE (Android 11+) is skipped cleanly; other ops work."
        CompatAltShizuku10       = "On Android 10, starting Shizuku/Porter requires USB ADB (handled automatically by this script!)."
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
        CompatFeatDebloat        = "App Manager (Debloat / Export APK / Force-Stop)"
        CompatFeatRestore        = "Restore uninstalled apps (install-existing)"
        CompatFeatDownload       = "Reboot to Download Mode (Odin)"
        DevInfoRoot              = "Root"
        PairWarnOldAndroid       = "Note: active phone runs Android {0} (API {1}). Wireless pairing requires Android 11+ on the target phone (for Android 10 use 'Connect via Wi-Fi from USB cable')."
        UpdNewAvailAuto          = "A newer version of ADB Monitor is available: v{0} (current: v{1})!`r`nRelease: {2}`r`nUpdate file: {3} ({4})`r`n`r`nYES = Download & update automatically now (settings preserved)`r`nNO = Open the GitHub release page in your browser`r`nCANCEL = Close"
        UpdDownloading           = "Downloading update v{0} ({1})..."
        UpdExtracting            = "Extracting update v{0}..."
        UpdApplyingTitle         = "Installing update v{0}!"
        UpdApplyingBody          = "Downloaded v{0}. ADB Monitor will now restart into the new version (settings preserved)."
        UpdAutoFail              = "Automatic update failed:`r`n{0}`r`n`r`nOpen the GitHub download page in your browser instead?"
        UpdNoScriptInZip         = "Could not find adb_monitor.ps1 inside the downloaded ZIP archive."
        UpdInvalidFile           = "Downloaded file is too small or corrupted."
        CapTagAndroid7           = "req. Android 7+"
        CapTagAndroid8           = "req. Android 8+"
        TextSentAscii            = "Typed clipboard text ({0} chars) on phone (non-ASCII characters normalized — ADB limitation)."
        TextNoAsciiLeft          = "Clipboard text has no characters supported by ADB input text (ASCII only)."
        AppMgrRestoreAndroid8    = "Restoring uninstalled apps (install-existing) requires Android 8.0+ (API 26)."
        AutostartPortableWarn    = "ADB Monitor is running in Portable mode (e.g., from a USB drive).`r`nA Windows Startup shortcut will point to the current drive path ({0}) and will break if the drive is unplugged or gets another letter.`r`n`r`nEnable Windows Startup anyway?"
        UpdNoReleases            = "Repository {0} has no published GitHub Release yet.`r`nNote: Draft and Pre-release tags are not returned as the latest release.`r`n`r`nOpen the GitHub Releases page in your browser?"
        SelectFfmpegTitle        = "Select ffmpeg.exe"
        SelectFfmpegFilter       = "FFmpeg (ffmpeg.exe)|ffmpeg.exe|All files (*.*)|*.*"
        FfmpegSaved              = "Saved ffmpeg.exe path."
        MenuPathFfmpeg           = "Change ffmpeg.exe path"
        MenuOpenTools            = "Open tools folder (tools\)"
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
        MenuConvertVideoBusy     = "Converting video in progress (ffmpeg)..."
        ConvBusyBody             = "A background video conversion is already running. Please wait for completion."
        ApkContainerEmpty        = "The archive {0} contains no APK files."
        ApkInfoTitle             = "Install: {0}"
        ApkInfoName              = "Name: {0}"
        ApkInfoPkg               = "Package: {0}"
        ApkInfoVer               = "Version: {0} (code {1})"
        ApkInfoSdk               = "Min SDK: {0}   Target SDK: {1}"
        ApkInfoAbi               = "ABIs: {0}"
        ApkInfoParts             = "Parts (split APK): {0}"
        ApkInfoTooNew            = "Installation blocked. Requires SDK {0}, device has SDK {1}. Choose a compatible version."
        ApkInfoPerms             = "Permissions ({0}):"
        ApkInfoInstall           = "Install"
        ApkObbFail               = "{0}: app installed, but not all OBB files were copied."
        BundletoolMissing        = "{0} needs bundletool (.jar) and Java.`r`nPut bundletool-all-*.jar into tools\bundletool and install Java (JRE 11+), or set the paths in Settings."
        DropTitle                = "Drop files to phone"
        DropHint                 = "Drag files here:`r`n- APK / APKS / XAPK / APKM / AAB - install`r`n- other files and folders - copy to Download"
        CrashTitle               = "App crash: {0}"
        CrashBody                = "{0}: {1}`r`nDetails saved in the logs folder."
        AppLogTitle              = "App logcat"
        AppLogOldAndroid         = "Filtering logcat by process (--pid) needs Android 7.0+."
        AppLogNotRunning         = "{0} is not running. Start it on the phone and try again."
        AppLogSaved              = "App logcat saved: {0}"
        AppMgrBtnPerms           = "Permissions..."
        AppMgrBtnDoze            = "Battery optimization"
        AppMgrBtnAppLog          = "App logcat"
        AppMgrBtnUad             = "Download UAD list"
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
        DiagTitle                = "Diagnostics"
        DiagSaved                = "Saved diagnostic report to {0}."
        DozeTitle                = "Battery optimization (Doze)"
        DozeSystem               = "{0} is on the system whitelist - it cannot be changed."
        DozeAskRemove            = "{0} is excluded from battery optimization.`r`nRestore optimization (better for battery)?"
        DozeAskAdd               = "Exclude {0} from battery optimization?`r`nThe app will be able to run in the background (e.g. notifications), at the cost of battery."
        DozeDone                 = "Done: {0}"
        DozeFail                 = "Failed: {0}"
        GnirNoApk                = "gnirehtet.apk not found next to gnirehtet.exe. Download the full gnirehtet (Rust) package into tools\gnirehtet."
        GnirStarted              = "Sharing the PC internet with the phone (reverse tethering) is on. Accept the VPN request on the phone."
        GnirStopped              = "Reverse tethering (gnirehtet) stopped."
        MdnsTitle                = "Phones on the network (mDNS)"
        MdnsHint                 = "Devices with Wireless debugging on (Android 11+) in the same Wi-Fi network. 'pairing' entries need the code shown on the phone."
        MdnsConnect              = "Connect / pair"
        MdnsTagPair              = "pairing"
        MdnsTagConnect           = "connect"
        MdnsNone                 = "Nothing found. Turn on 'Wireless debugging' on the phone and click Refresh."
        MdnsConnected            = "Connected to {0}"
        MdnsConnectFail          = "Could not connect to {0}:`r`n{1}"
        MenuBatHealth            = "Battery health (cycles, capacity)..."
        MenuCrashWatch           = "Notify about app crashes"
        MenuDiag                 = "Save diagnostics..."
        MenuDropWin              = "Drop files window..."
        MenuGnirehtet            = "PC internet over USB (gnirehtet)"
        MenuGnirehtetStop        = "Stop gnirehtet"
        MenuMdns                 = "Find phones on the network (mDNS)..."
        MenuPathAapt2            = "aapt2 path..."
        MenuPathBundletool       = "bundletool path (.jar)..."
        MenuPathGnir             = "gnirehtet path..."
        MenuPhoneSet             = "Phone settings"
        MenuPortFwd              = "Port forwarding (forward / reverse)..."
        MenuPsAnim05             = "Animations 0.5x (faster)"
        MenuPsAnim1              = "Animations 1x (default)"
        MenuPsAnim0              = "Animations off"
        MenuPsDarkOn             = "Dark mode: on"
        MenuPsDarkOff            = "Dark mode: off"
        MenuPsStayOn             = "Stay awake while charging"
        MenuPsStayOff            = "Normal screen timeout"
        MenuPsDpi                = "Screen density (DPI)..."
        MenuPsRes                = "Screen resolution..."
        MenuPsReset              = "Reset DPI and resolution"
        MenuPlug                 = "Smart plug at limit..."
        MenuScrcpyAudioRec       = "Record video + audio (MKV)"
        MenuScrcpyAudioRecStop   = "Stop scrcpy recording"
        MenuScrcpyCamera         = "Phone camera preview"
        MenuScrcpyNewDisp        = "App on a virtual display..."
        MenuScrcpyOtg            = "OTG mode (keyboard and mouse without ADB)"
        MenuSideload             = "OTA update (adb sideload)..."
        MenuToasts               = "Modern Windows notifications"
        MenuUadUpdate            = "Download/refresh UAD list (risk ratings)"
        NeedAndroid              = "This feature needs {0} or newer."
        OtgUsbOnly               = "OTG mode works over USB cable only."
        OtgConfirm               = "OTG mode takes the phone exclusively: the ADB server will be stopped until the scrcpy window is closed (recording, logcat and background jobs will be interrupted).`r`nContinue?"
        OtgTray                  = "ADB Monitor: OTG mode (ADB paused)"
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
        PlugOnBody               = "Battery {0}% (limit {1}%) - smart plug switched on again."
        PlugNoteFail             = "`r`nCould not switch off the smart plug (details in the diagnostic log)."
        PortTitle                = "Port forwarding"
        PortTypeReverse          = "reverse: phone -> PC"
        PortTypeForward          = "forward: PC -> phone"
        PortLblPorts             = "PC port / phone port:"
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
        RiskTagBlocked           = "BLOCKED"
        RiskTagWarn              = "RISKY"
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
        SideloadIntro            = "1. Reboot the phone to recovery (Reboot menu).`r`n2. In recovery choose 'Apply update from ADB'.`r`n3. Click OK and pick the official OTA file (.zip) for THIS model.`r`n`r`nA wrong file can damage the system!"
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
        UadUnknownPkg            = "Package not on the UAD list."
        UadNoList                = "No UAD list - click 'Download UAD list' to see package descriptions and risk ratings."
        UpdNoHash                = "Missing SHA-256 for {0}. Only manual installation is available."
        UpdHashMismatch          = "The SHA-256 of the downloaded file does not match the published one - update aborted (file deleted)."
        UpdSignatureMismatch     = "The new version is not validly signed with the same certificate as the current one - update aborted."
    }
}

function Confirm-SafeAction([string]$message) {
    $answer = Invoke-WithPausedTimer {
        [Windows.Forms.MessageBox]::Show($message,'ADB Monitor',[Windows.Forms.MessageBoxButtons]::YesNo,
            [Windows.Forms.MessageBoxIcon]::Warning,[Windows.Forms.MessageBoxDefaultButton]::Button2)
    }
    return ($answer -eq [Windows.Forms.DialogResult]::Yes)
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
    return ($result.Success -and ($result.Output + " " + $result.Error) -notmatch '(?i)\b(error|exception|denied|failure|timeout|failed|unknown)\b')
}

function Show-CommandResult([bool]$ok,[string]$title,[string]$done) {
    if ($ok) { Show-Balloon $title $done ([Windows.Forms.ToolTipIcon]::Info) }
    else { Show-Balloon $title (T 'NotVerified') ([Windows.Forms.ToolTipIcon]::Warning) }
}
function T([string]$key, [object[]]$fmtArgs = @()) {
    $dict = if ($script:Strings.ContainsKey($script:Lang)) { $script:Strings[$script:Lang] } else { $script:Strings["EN"] }
    $txt = if ($dict.ContainsKey($key)) { $dict[$key] } elseif ($script:Strings["EN"].ContainsKey($key)) { $script:Strings["EN"][$key] } else { $key }
    if ($fmtArgs -and $fmtArgs.Count -gt 0) {
        try { return ([string]::Format($txt, $fmtArgs)) } catch { return $txt }
    }
    return $txt
}

# --- Diagnostic log (failures are traced instead of silently swallowed) ---
function Get-AppDataDir {
    # Program folder when writable (installed / portable), otherwise %LOCALAPPDATA%\ADBMonitor_data
    if ($script:AppDataDir) { return $script:AppDataDir }
    $dir = $PSScriptRoot
    try {
        $probe = Join-Path $dir ".adb_monitor_write_test"
        [System.IO.File]::WriteAllText($probe, "x")
        Remove-Item -LiteralPath $probe -Force -ErrorAction SilentlyContinue
    } catch {
        $dir = Join-Path $env:LOCALAPPDATA "ADBMonitor_data"
        if (-not (Test-Path -LiteralPath $dir)) { New-Item -ItemType Directory -Path $dir -Force | Out-Null }
    }
    $script:AppDataDir = $dir
    return $dir
}

function Get-AppLogPath {
    return (Join-Path (Get-AppDataDir) "adb_monitor_debug.log")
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
            $ex = if ($errorRecord -is [System.Management.Automation.ErrorRecord]) { $errorRecord.Exception } else { $errorRecord }
            if ($ex -is [System.Exception]) { $line += " | " + $ex.GetType().Name + ": " + $ex.Message } else { $line += " | " + [string]$ex }
            if ($errorRecord -is [System.Management.Automation.ErrorRecord] -and $errorRecord.InvocationInfo) {
                $line += " (line " + $errorRecord.InvocationInfo.ScriptLineNumber + ")"
            }
        }
        [System.IO.File]::AppendAllText($path, $line + "`r`n", (New-Object System.Text.UTF8Encoding($false)))
    } catch {}
}

# --- Menu items that follow the UI language automatically ---
function Add-LocMenuItem($items, [string]$key, $afterItem = $null) {
    $mi = New-Object System.Windows.Forms.ToolStripMenuItem((T $key))
    if ($afterItem) {
        $idx = $items.IndexOf($afterItem)
        if ($idx -ge 0) { $items.Insert($idx + 1, $mi) } else { $items.Add($mi) | Out-Null }
    } else {
        $items.Add($mi) | Out-Null
    }
    $script:LocItems.Add(@{ Item = $mi; Key = $key })
    return $mi
}

function Add-MenuSeparatorAfter($items, $afterItem) {
    $sep = New-Object System.Windows.Forms.ToolStripSeparator
    $idx = $items.IndexOf($afterItem)
    if ($idx -ge 0) { $items.Insert($idx + 1, $sep) } else { $items.Add($sep) | Out-Null }
    return $sep
}

# --- Load and save settings ---
function Load-MonitorConfig {
    if (-not (Test-Path -LiteralPath $script:MonitorConfigFile)) { return }
    try {
        foreach ($line in (Get-Content -LiteralPath $script:MonitorConfigFile -Encoding UTF8 -ErrorAction SilentlyContinue)) {
            if ($line -match '^\s*([^=]+)=(.*)$') {
                $k = $matches[1].Trim()
                $v = $matches[2].Trim()
                switch ($k) {
                    "Language"            { $u = $v.ToUpper(); if ($u -eq "PL" -or $u -eq "EN") { $script:Lang = $u } }
                    "ChargeLimit"         { $n = 0; if ([int]::TryParse($v, [ref]$n) -and @(0, 75, 80, 85, 90, 95) -contains $n) { $script:ChargeLimit = $n } }
                    "AutoChargeCutoff"    { $script:AutoChargeCutoff = ($v -eq "1" -or $v -eq "True") }
                    "ChargeLimitPopup"    { $script:ChargeLimitPopup = ($v -eq "1" -or $v -eq "True") }
                    "ChargeCutoffHook"    { $script:ChargeCutoffHook = $v }
                    "AutoReconnectBridge" { $script:AutoReconnectBridge = ($v -eq "1" -or $v -eq "True") }
                    "ShizukuCommand"      { $script:ShizukuCommand = $v }
                    "PorterCommand"       { $script:PorterCommand = $v }
                    "GitHubRepo"          { if ($v) { $script:GitHubRepo = $v } }
                    "UseToasts"           { $script:UseToasts = ($v -eq "1" -or $v -eq "True") }
                    "CrashWatch"          { $script:CrashWatchEnabled = ($v -eq "1" -or $v -eq "True") }
                    "PlugType"            { if (@("None", "Shelly1", "Shelly2", "Tasmota", "HomeAssistant") -contains $v) { $script:PlugType = $v } }
                    "PlugHost"            { $script:PlugHost = $v }
                    "PlugEntity"          { $script:PlugEntity = $v }
                    "PlugTokenEnc"        { $script:PlugTokenEnc = $v }
                    "PlugOrigin"           { $script:PlugOrigin = $v }
                    "PlugAutoOn"          { $script:PlugAutoOn = ($v -eq "1" -or $v -eq "True") }
                    "UadListUrl"          { if ($v -match '^https://') { $script:UadListUrl = $v } }
                }
            }
        }
    } catch {}
}

function Save-MonitorConfig {
    try {
        $lines = @(
            "Language=$($script:Lang)",
            "ChargeLimit=$($script:ChargeLimit)",
            "AutoChargeCutoff=$(if ($script:AutoChargeCutoff) { 1 } else { 0 })",
            "ChargeLimitPopup=$(if ($script:ChargeLimitPopup) { 1 } else { 0 })",
            "ChargeCutoffHook=$($script:ChargeCutoffHook)",
            "AutoReconnectBridge=$(if ($script:AutoReconnectBridge) { 1 } else { 0 })",
            "ShizukuCommand=$($script:ShizukuCommand)",
            "PorterCommand=$($script:PorterCommand)",
            "GitHubRepo=$($script:GitHubRepo)",
            "UseToasts=$(if ($script:UseToasts) { 1 } else { 0 })",
            "CrashWatch=$(if ($script:CrashWatchEnabled) { 1 } else { 0 })",
            "PlugType=$($script:PlugType)",
            "PlugHost=$($script:PlugHost)",
            "PlugEntity=$($script:PlugEntity)",
            "PlugTokenEnc=$($script:PlugTokenEnc)",
            "PlugOrigin=$($script:PlugOrigin)",
            "PlugAutoOn=$(if ($script:PlugAutoOn) { 1 } else { 0 })",
            "UadListUrl=$($script:UadListUrl)"
        )
        Write-AtomicText $script:MonitorConfigFile (($lines -join "`r`n") + "`r`n")
        $script:ConfigSaved = $true
    } catch {
        $script:ConfigSaved = $false
        Write-AppLog "Save-MonitorConfig" $_
        [void][Windows.Forms.MessageBox]::Show((T 'SessionOnly'),'ADB Monitor')
    }
}

Load-MonitorConfig
if ($script:PlugOrigin -ne $script:PlugHost.TrimEnd('/') -or $script:PlugOrigin -notmatch '^https://') {
    $script:PlugTokenEnc = ''
}
if ($Language) {
    $argLang = $Language.Trim().ToUpper()
    if ($argLang -eq "PL" -or $argLang -eq "EN") {
        $script:Lang = $argLang
        Save-MonitorConfig
    }
}

$script:ActiveModel       = T "DefaultPhone"
$script:BatteryDetailText = T "BatNoData"
$script:BridgeStatusText  = T "BridgeNotChecked"

# --- Timer pause helper, Windows CRT escaping & ASCII transliteration ---
function Invoke-WithPausedTimer([scriptblock]$action) {
    $wasRunning = ($null -ne $timer -and $timer.Enabled)
    if ($wasRunning) { $timer.Stop() }
    try {
        return (& $action)
    } finally {
        if ($wasRunning -and $timer) { $timer.Start() }
    }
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

# --- Windows Autostart helper ---
function Test-WindowsAutostart {
    return (Test-Path -LiteralPath $script:StartupShortcutPath)
}

function Set-WindowsAutostart([bool]$enable) {
    try {
        if ($enable) {
            if ($script:IsPortable) {
                $ansPort = Invoke-WithPausedTimer {
                    [System.Windows.Forms.MessageBox]::Show(
                        (T "AutostartPortableWarn" @($PSScriptRoot)),
                        (T "AutostartTitle"),
                        [System.Windows.Forms.MessageBoxButtons]::YesNo,
                        [System.Windows.Forms.MessageBoxIcon]::Warning
                    )
                }
                if ($ansPort -ne [System.Windows.Forms.DialogResult]::Yes) { return $false }
            }
            $wsh = New-Object -ComObject WScript.Shell
            $sc = $wsh.CreateShortcut($script:StartupShortcutPath)
            $sc.TargetPath = "$env:SystemRoot\System32\WindowsPowerShell\v1.0\powershell.exe"
            $sc.Arguments = "-NoProfile -STA -ExecutionPolicy Bypass -WindowStyle Hidden -File `"$PSCommandPath`""
            $sc.WorkingDirectory = $PSScriptRoot
            $sc.WindowStyle = 7
            $sc.Description = "ADB Monitor v$($script:AppVersion)"
            $icoCandidate = Join-Path $PSScriptRoot "icons\usb-connected-256.ico"
            if (-not (Test-Path -LiteralPath $icoCandidate)) { $icoCandidate = Join-Path $PSScriptRoot "usb-connected-256.ico" }
            if (Test-Path -LiteralPath $icoCandidate) { $sc.IconLocation = $icoCandidate }
            $sc.Save()
            Show-Balloon (T "AutostartTitle") (T "AutostartOn") ([System.Windows.Forms.ToolTipIcon]::Info)
        } else {
            if (Test-Path -LiteralPath $script:StartupShortcutPath) {
                Remove-Item -LiteralPath $script:StartupShortcutPath -Force -ErrorAction Stop
            }
            Show-Balloon (T "AutostartTitle") (T "AutostartOff") ([System.Windows.Forms.ToolTipIcon]::Info)
        }
        return $true
    } catch {
        Show-Balloon (T "AutostartTitle") (T "AutostartErr" @($_.Exception.Message)) ([System.Windows.Forms.ToolTipIcon]::Error)
        return $false
    }
}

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
    $btnOk.Text = T "BtnSave"
    $btnOk.Location = New-Object System.Drawing.Point(434, 126)
    $btnOk.Size = New-Object System.Drawing.Size(84, 30)
    $btnOk.DialogResult = [System.Windows.Forms.DialogResult]::OK
    $form.Controls.Add($btnOk)

    $btnCancel = New-Object System.Windows.Forms.Button
    $btnCancel.Text = T "BtnCancel"
    $btnCancel.Location = New-Object System.Drawing.Point(526, 126)
    $btnCancel.Size = New-Object System.Drawing.Size(84, 30)
    $btnCancel.DialogResult = [System.Windows.Forms.DialogResult]::Cancel
    $form.Controls.Add($btnCancel)

    $form.AcceptButton = $btnOk
    $form.CancelButton = $btnCancel

    $wasRunning = ($null -ne $timer -and $timer.Enabled)
    if ($wasRunning) { $timer.Stop() }
    $res = [System.Windows.Forms.DialogResult]::Cancel
    $val = ""
    try {
        $res = $form.ShowDialog()
        $val = $tb.Text.Trim()
    } finally {
        $form.Dispose()
        if ($wasRunning) { $timer.Start() }
    }

    if ($res -eq [System.Windows.Forms.DialogResult]::OK) {
        return $val
    }
    return $null
}

# --- System tray icons (embedded USB icons: green / gray / red / orange + external .ico support) ---
$script:IconConnectedBase64    = "iVBORw0KGgoAAAANSUhEUgAAACAAAAAgCAYAAABzenr0AAAEIklEQVR42q3XS4hcRRQG4K/qdvdMTx4jEUEjig9EfGAQQQRBCAq6Ed3EvSDEjbhQBA1Jdyeg6DIuxBDFjZsoggtFceFCFDeuFMXoIgsxKILPzExP33vLRapnuufR0x2t4dJzi1Pn/uc/5/xVFWw1Ohp6Sl1HzHveioFLGXOa+t7WdXjN54bRmOggmBPtAgszfnwZceeVkwEkSQC/ueA11JIgSNmizr9xbF1USw4L9kuqSwcwdJ38rufYTAx0PaqwfwTsJQIYwnjGLpfZZ0VLQ9LUN/ALaLpCoW0Fpcq1fnZeMY3jnVIQci0kuyWVD8y7ScTAl3oO5qJ9TfSQQsJ5P7sdVV7t/2BgCKiFVv6/OTLfFNbeW7O4jDt0QdjwvqgtaovYOzK/R1s0Lwou8880sc+SAvhLsui0JVdl2D+OWL5ryVkDCX/YbbAJ/CUBGDpJglKt6+iWdj0nt+iCOLn+dwYQxlLUV+hoOSfaK9kn+Tb3+AOib7Lt6Px6EGE2AOeFLEP9vLR2ytK2UN/ZQmxuUwuorSLZvzWIxpaRv650CsFNVhFcpeNDQTVWF5Pr53qriK5xSOGwQWYibaR5/L0joCU4o+Vhq2pBnK25yHHXmqLKp/72iAUXdKVRdSy22AUrBx2xx2HLyjWbUqWUJj6VSqnMCQl5VyjtdqOkrecjtym8sw4gbGAj6WgIvtN0Q96E45SUJw1BC31Ua95rBSq/Sm7UszSaijjiYDgWJItqcep8U2sJKmctOSH5R5FBEdQi9mha3PCtLaOLTNfDI3KVJJXkcT3H1B4UlBtKbr2tu+uBxakkePKozCv0vajniwzpFlFBbsWh18Fmv5vbcF6wsi2AOkcyVMjKnIYlX4mO64i4TsNJFZK4UyhxhkhrDTGfh1J2f1FoCo/rqfTUOK1hQaWehsnpAcyJSmfVBhqCWqmtMNBxzNdIjnnagoP6SmG6A0mcKvImVr0nOSA6JFi1W9MFn+MVSXDczZpe0ldt0pf/BCCtUf22nhUd7+t7TOUnPKEr6Qpqb2hoj4iQ/4uBaKDW9KaOe8AJ7/vVAT3fC5LacxbcOwv12wNYGddqQcinu0VNHzjqLrDXX1m+7zCnZ3k26iczkDbIUBAMVNin5WMdd+spnREFb4la+YYQJiazuVneNutAW7I8JiBDEIVVtZbLFT7R9aRv3WfenZZVU1Cf8pHNdtvxReF8ypzL/aDh6nyTi5vYKfIZuMZqvitNKuKLm9EfVlzvZX+O3q7imOkZhVf18Yn5vJXKojN8gqBW6ysNVNt8fN0+GWgLgk+97E+HFKM1Nh7doXz3S4644Du7tEQh69/wT55pCIo1YR5/wtq6BS3Lzhl4VhLcOvlEZI2ejis1vSi5X21BrSmIU/R4ktSCUmFZ8JmBF/Sc23CxBf8CqJB7ouIHQqQAAAAASUVORK5CYII="
$script:IconDisconnectedBase64 = "iVBORw0KGgoAAAANSUhEUgAAACAAAAAgCAYAAABzenr0AAAFeUlEQVR42q1XzYscRRR/71XXTH/sZjcrgs4hB8VLVvHkzYsmQQWDHtyIige99EkQ4gcqblWZjZKjySHsIMSLoFnNLSAKevDiH7BEEA97SUZFUJNMd3VXdz0P6ZbOZHZ3NklB09XVVa9+9T5+7xXClKaUCowxldb6gzAM37PWOriN1u/3ZVEUX2it01bm5JxgJwGI2CeiBAAgjuM9bZ7nORARAMCOC3cEwMyMiAAAf43H47MA4G8MITdTfPOm7joi8sycIuKAmevbBtAIA2b+2xizuhcNaK2fF0IMOmBvD0CL4/jx48ni4uKStbYXBAFLKQvn3B8AAFLKe4UQkbUWqqqqDxw4cGU0GolZBO9mAmx8gefm5riu64thGD5EROCc+9kY80TjtGeJ6GkhBAPA6MqVKw8DQN2YD+6GBlpAPQDoNX3ZGZeI2H739iKTdokCnPheiKKIoigiANjXGZ+PoojCMCREXLx+/TrOCmAmEwAAXL16lRcWFj7Lsuz+Jrx+60z9OsuyX51zDAD/zM3NOZxF/zPwALZAqqryWusPp80zxpyeEgXEzHcEALsmKopCKKV6W1tbtG/fPl5aWuJLly7VAACHDx+mzc1NAgDojncOgXsCMBqNsOGholGCHw6H2XZCNjY2biGb5eVlj4jgvS8BgAeDAW53ylvGmBkQkbXWX4Rh+LK19joz/4SIddcvdmmPR1G0UBTFt5ubm882IBEAeCcAqJRCAOgh4vler3e0LEuPiNTr7Sm6oCxLYGYvpaS6rn+8du3ac3Ecj7XW3GVHmsiCwhjjEfHd+fn5o2VZVgBAzAzW2tpaWxdFUbX9yaf7j294IDnnqiRJnkiS5CNjjN/Y2KDtNIAAwEqpABF/kVI+4Jy7CWQjFJoTTHKI7zBnV64XQkBd138y84PGmKxriq7wthsz84L3nrr2ZmYQQqCUEqWU1MmEAABeSklSSgyCACfCD733BADzUsqFib2mMiG1au9uEAQBAMDfzrmnyrI8lyQJAUAFAC6OYyrL8hvn3CHv/e9SSpgAeFNYa61xRyqeQsGAiJVz7hljzHfGmNezLDsXRVEQRZHMsuyb0Wj0kjHmB+fck8ycT3Nw5xzumgvCMMTJUGu0IYjoCADA+vq6VEq9bq39Ms/zi8x8rJ0rhDhCRHIy3O64Hqjr2sdxfEJrzWmanlRKkVLqpQ5vuNXV1TeiKPrUWst3JRlNaIGstVW/31/TWsfMrJRSLe+DUurdfr//SVEUNTPTrMmI9kIu3nsWQgAzPzoYDHAwGIi28kHER6SU4L33s26+VwA+SRKZZdkFrfXR/fv3+zRN3XA4dMvLy6i1fmU8Hn+eJImcEgF3bAIvpcQ8zy8w84tpmgbD4dAppd4BgLljx46trq+vyzRNX9Nak5TyVeecn+WAtwCw1vKUShb9jfZ2e7lYXV19IwzDU0QEWusiTdOTTeFyfHFxcQURQ56hIAi2uw9MDiGiEEJ8uba29lxVVS+EYXi6KIqKmSGKorUmiQ0R8SsiiqqqajXQymIpJe8KIIoizvPcT/gROeeg3+8/VpblJhEtFUXB3nuBiGit9UEQnKiq6s1er3dPURSAiJPq56Zkm+6E7YaXL1+2iGgR0XdNgYhQlqUnoiXvfXNp+r9ko6qqWAhxT5O+byIxRGRmLq214yZsp6ZjPn/+vDhz5kwBAN+HYUje+6pRYfuQ995vQ9/Q/KPuGmZ2URQhIv546tSpf1dWVsS29cDKyopnZmTmD8bj8S9JkvSICIkImwaISJ1+98HmHyAituviOO7leb7lnHuLmfHgwYM7VkTQXj6VUvdJKT9m5kPe+9h7Lxu74u6kyR4RKyFEjog/OefeN8ZsTVxsAQDgP1u3EdadYwhBAAAAAElFTkSuQmCC"
$script:IconUsbNoAdbBase64     = "iVBORw0KGgoAAAANSUhEUgAAACAAAAAgCAYAAABzenr0AAADIklEQVR42q2Xv2sVQRDHP3v3EjUSE3+S+KOIYCEoltYiQUsr/wCbVGlFjT9A0FawSSOGFHZJI2gjmMJG/QMsVNDKqESjYKLmvbuxuFkyrHv37vLewrL3dmdnvzs78515jkgTaDnoCMwAV4E2W2sDwCMHU15nKNDqomAbsJPe2lDVYjcAouMKMAvkgDPzuY5JsC8HpoCDQNYLAN9WHdxscm2BCwpA+gEgkeIp9gCDqvQv8EXX9wM79DsDPgFpHcXdADjzFAI8AY7p3EsHZ3RxFjivMsvAiW6mb2oB3wa1ew+33j5gZGq3uhbwbcQ43C4zP2zmRyP7+gJAgAfAuP5+b9YWgLcq80N5w/UTgANyBzdKhO5HoiDpCYAUh1olqRTvmxinzAwPJMZS1gGdVFijDIBzIFKEGnr79YqLZJELeJLaUF2uFgAV9JztQ25c4KkeVNfBJnQ8IpA6aIterIq9nBSks13gsRTIMx230v3e5wLDqttVAWjpeEs3to2yjva2+Q67XcsDHfdUd1rldAi0BN4p+vD2ufas5La5OdjOZwLLopnRWiEpSZ+ecFwkLH105EH2S8x6uCdRshr5L8nEEk9JegVYBc4BcyrTUdJJgEXgLPA52BMCIerI5glGBb4Zk3sztgVOG/mHxswLorlA4LjAutnrx3WBwyFJtUrYL+apKTAJvBIYcHBJihQ8DFw06XdSE5M0yQnWArsFvgfobUjN2FuIYTqB6cBZu1qgCQAbUnc0WhLTr5hwzYPIKQWQNKwHPIudUvOmxvQnjfM5aK657hMsqtlTszfVcS7Cnn15Ak8yi2p67/GXBW7rt5+bD8iqMYBYGOb6tkeN/LS55YyZ32fCMN8qgJWIBUTgtRSZcdo4pXfM6wIHBJaCPV7HmsChOgBGBL6WRIEE1gkBrkTkvcwvKf4ndI2CP9rzyJ+KXP8bSEBYvkraG6FgHz0bwFoQTZsAtGpJXVEFPTNcL6YnJQeEScnu8QXqkoOfeoZUFSROYEzgTQ+FSNg/CEz4gqeq7kc268Ex4K5muCHl96QGyYhaogP8Bl4A1xx8jJVk/wBxmn/o7+g0jgAAAABJRU5ErkJggg=="
$script:IconWarningBase64      = "iVBORw0KGgoAAAANSUhEUgAAACAAAAAgCAYAAABzenr0AAAEZ0lEQVR42q3XT4hkVxUG8N+9r/703+lhguCMBJOoETeGGBBBEBoXrqJuMgunUQaEcZdNUEwwMxMhAXdmk03UYGey6IiQRQTJohcSd650DI4iAUNAEZxJqqu7qt57x0W97q7pru6uTubBpXi37j33O+d+55zvJVOe2NRKq8pY94xlP9YzctonYUFb3410yZW4qpWuKw8ua51gpCtblLB8SgA9ZISF45a1TjATEsJ/feAlSS0kSTT/181vPrCvxhXZBVQfBwAF+F9a8+xpAhCv+rbChQmwHxFA42H82qK2cwY6loSegU/7N3jPJ8ybN0CobHl/D/pJhmegEknYFmpvmvcX3NT2alpVplWl7CX8VXYTm85ro2p2uxcR2GVEB53mrT0x35b23junMZlP8P+gDysWZYsyzkysW96bT866PYvvs0QgJgz1hCUv6znfwP7HBIDf+NAtI4Hb5oyMZgPRmokDIWmp0yU/mbroO16ckgX5eP6fACDGh+9f0ZwiNnTclJ0Tzou9HH9I9nazdnd+uI8vHB2N6QCWpUREMmi21umK/jGOHCo2cUPd7B0mIi5MB9Ga6vljTc1OPmcw9ivW/U5W3cWL4/nzoB1k98eGIl00ipDSgcJ0l7EIyTXJAzq6NnQ9blsty+aYndvYQaU2Jxva1Pct/7LlmpgEcXcaXlOk62ptP3LW47aVUkOmvsrWCaNvZMvAlrLpGtmO0opVc55L19Vev/vMNBn6RMSmlve9o+Ohhkh5xpCHlmQO2w0rGv5oofQfyz6Tvqk/eRV58vKbur4grKjkU9x3bU5SuqXnp0JPqwEVklrGsjtWTq6EpSzN6PV+uQqhUruc1jwr+QbKA/DH6mJ81eloAGcPVMCTj68sKWx7Pn3XH8HIF7QUYk8vjG0ODts9XAf60pQeMCk00kSFrMxr6fmT+z0XV2UPe0DhxSaR873rhqHWkZU0DB+brwyFy1ZViYh1L1uwoKeSFeL4gjwrw1mQDd0SRlqSWmlJYeBqWvPn5vAnnbFqSynfG0Ey9ryLHb818ojwhGxoRduH3rbmZxFSrPu8thf0VbOqoVkjEAqM3EiX7aQ1b9h2UeU9fB/hmiT7hY75Jv/TvQSQDdXm/TLWfQXS97zhnx5xyd9SEj7rh5Z8VV8pze79dAALTfmYVEVjcbGi6814xWPgSz4QxGu+qOu6LdVpDz86AgeldJYMVThn3u/jhi+nVaXXZeEVhU6T8ekYaRO6hzPicBqOZVU9xUBhqNZ1n8Jb8ZofGPmaRY/qzeR9KA8DONyMfq7rPn/X8anmizAfKEXjptNtYO4030rHNakCtdvaHkwX3ZnajBIRG4r0pAHesiirlQ0f9keW1GrbSjuqIw7fXx9GliRspovuxIbiaD3whDpCMvKMO95xRkchNe1pPMaFOEtasmKvMO+O3HBmdyzr6HtX5akIyc1jFNGuKkpJxK980oLnha+rLai1G3GSTtDRIdSSUmFb9gdbnk6XvTtNkv0fecutj49VUfQAAAAASUVORK5CYII="

Add-Type -Namespace AdbMonitor -Name NativeIcon -MemberDefinition @'
[System.Runtime.InteropServices.DllImport("user32.dll", SetLastError = true)]
public static extern bool DestroyIcon(System.IntPtr hIcon);
'@ -ErrorAction SilentlyContinue

# Icon.FromHandle() does not own the HICON: clone it into a managed icon and destroy the native handle
function ConvertTo-OwnedIcon([System.Drawing.Bitmap]$bmp) {
    $hIcon = $bmp.GetHicon()
    try {
        $tmp = [System.Drawing.Icon]::FromHandle($hIcon)
        $owned = $tmp.Clone()
        $tmp.Dispose()
        return $owned
    } finally {
        try { [void][AdbMonitor.NativeIcon]::DestroyIcon($hIcon) } catch {}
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
                try { return (New-Object System.Drawing.Icon($p, 32, 32)) } catch {}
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
        } catch {}
    }
    return (New-DotIcon $dotFallbackColor)
}

$iconConnected    = Load-TrayIcon @("usb-connected-256.ico", "connected.ico") $script:IconConnectedBase64 ([System.Drawing.Color]::LimeGreen)
$iconDisconnected = Load-TrayIcon @("usb-disconnected-256_2.ico", "usb-disconnected-gray.ico", "disconnected-gray.ico", "disconnected.ico") $script:IconDisconnectedBase64 ([System.Drawing.Color]::Gray)
$iconUsbNoAdb     = Load-TrayIcon @("usb-disconnected-256.ico", "usb-no-adb.ico", "error.ico") $script:IconUsbNoAdbBase64 ([System.Drawing.Color]::Crimson)
$iconWarning      = Load-TrayIcon @("connected-error.ico", "usb-warning-256.ico", "warning.ico") $script:IconWarningBase64 ([System.Drawing.Color]::Orange)

# --- Locate adb.exe, scrcpy.exe and ffmpeg.exe (with local tools\ priority) ---
function Select-ExeManual([string]$title, [string]$filter, [string]$configFile) {
    $dlg = New-Object System.Windows.Forms.OpenFileDialog
    $dlg.Title = $title
    $dlg.Filter = $filter
    try {
        $res = Invoke-WithPausedTimer { $dlg.ShowDialog() }
        if ($res -eq [System.Windows.Forms.DialogResult]::OK) {
            $chosen = $dlg.FileName
            $toSave = $chosen
            try {
                $rootFull = [System.IO.Path]::GetFullPath($PSScriptRoot).TrimEnd('\') + '\'
                $fileFull = [System.IO.Path]::GetFullPath($chosen)
                if ($fileFull.StartsWith($rootFull, [System.StringComparison]::OrdinalIgnoreCase)) {
                    $toSave = $fileFull.Substring($rootFull.Length)
                }
            } catch {}
            try {
                Write-AtomicText $configFile ($toSave + "`r`n")
                $script:PathSaved = $true
            } catch {
                $script:PathSaved = $false
                Write-AppLog 'Save tool path' $_
                [void][Windows.Forms.MessageBox]::Show((T 'SessionOnly'),'ADB Monitor')
            }
            return $chosen
        }
        return $null
    } finally {
        $dlg.Dispose()
    }
}

function Find-Adb {
    if (Test-Path -LiteralPath $script:AdbConfigFile) {
        $saved = [string](Get-Content -LiteralPath $script:AdbConfigFile -First 1 -Encoding UTF8)
        $saved = $saved.Trim()
        if ($saved) {
            if (-not [System.IO.Path]::IsPathRooted($saved)) { $saved = Join-Path $PSScriptRoot $saved }
            if (Test-Path -LiteralPath $saved) { $script:AdbPath = $saved; return $true }
        }
    }

    # Prefer local tools\ and script folder before global PATH (ideal for Portable & tools\ setup)
    $localCandidates = @(
        (Join-Path $PSScriptRoot "tools\adb\adb.exe"),
        (Join-Path $PSScriptRoot "tools\adb.exe"),
        (Join-Path $PSScriptRoot "platform-tools\adb.exe"),
        (Join-Path $PSScriptRoot "adb.exe")
    )
    foreach ($path in $localCandidates) {
        if ($path -and (Test-Path -LiteralPath $path)) { $script:AdbPath = $path; return $true }
    }

    $cmd = Get-Command adb -ErrorAction SilentlyContinue
    if ($cmd) { $script:AdbPath = $cmd.Source; return $true }

    $systemCandidates = @(
        "$env:LOCALAPPDATA\Android\Sdk\platform-tools\adb.exe",
        "C:\platform-tools\adb.exe",
        "C:\adb\adb.exe",
        "${env:ProgramFiles(x86)}\Minimal ADB and Fastboot\adb.exe",
        "$env:ProgramFiles\Minimal ADB and Fastboot\adb.exe",
        "$env:USERPROFILE\Downloads\platform-tools\adb.exe",
        "$env:USERPROFILE\Desktop\platform-tools\adb.exe"
    )
    foreach ($path in $systemCandidates) {
        if ($path -and (Test-Path -LiteralPath $path)) { $script:AdbPath = $path; return $true }
    }

    [System.Windows.Forms.MessageBox]::Show(
        (T "AdbNotFoundMsg"),
        "ADB Monitor",
        [System.Windows.Forms.MessageBoxButtons]::OK,
        [System.Windows.Forms.MessageBoxIcon]::Information
    ) | Out-Null

    $picked = Select-ExeManual (T "SelectAdbTitle") (T "SelectAdbFilter") $script:AdbConfigFile
    if ($picked) { $script:AdbPath = $picked; return $true }
    return $false
}

function Find-Scrcpy([bool]$allowPrompt = $true) {
    if (Test-Path -LiteralPath $script:ScrcpyConfigFile) {
        $saved = [string](Get-Content -LiteralPath $script:ScrcpyConfigFile -First 1 -Encoding UTF8)
        $saved = $saved.Trim()
        if ($saved) {
            if (-not [System.IO.Path]::IsPathRooted($saved)) { $saved = Join-Path $PSScriptRoot $saved }
            if (Test-Path -LiteralPath $saved) { $script:ScrcpyPath = $saved; return $true }
        }
    }

    $adbDir = if ($script:AdbPath) { Split-Path $script:AdbPath -Parent } else { "" }
    $localCandidates = @(
        (Join-Path $PSScriptRoot "tools\scrcpy\scrcpy.exe"),
        (Join-Path $PSScriptRoot "tools\scrcpy.exe"),
        (Join-Path $PSScriptRoot "scrcpy.exe")
    )
    if ($adbDir) { $localCandidates += (Join-Path $adbDir "scrcpy.exe") }
    foreach ($path in $localCandidates) {
        if ($path -and (Test-Path -LiteralPath $path)) { $script:ScrcpyPath = $path; return $true }
    }

    $cmd = Get-Command scrcpy -ErrorAction SilentlyContinue
    if ($cmd) { $script:ScrcpyPath = $cmd.Source; return $true }

    $systemCandidates = @(
        "C:\scrcpy\scrcpy.exe",
        "$env:USERPROFILE\Downloads\scrcpy\scrcpy.exe"
    )
    foreach ($path in $systemCandidates) {
        if ($path -and (Test-Path -LiteralPath $path)) { $script:ScrcpyPath = $path; return $true }
    }

    if (-not $allowPrompt) { return $false }
    $picked = Select-ExeManual (T "SelectScrcpyTitle") (T "SelectScrcpyFilter") $script:ScrcpyConfigFile
    if ($picked) { $script:ScrcpyPath = $picked; return $true }
    return $false
}

function Find-Ffmpeg([bool]$allowPrompt = $true) {
    if (Test-Path -LiteralPath $script:FfmpegConfigFile) {
        $saved = [string](Get-Content -LiteralPath $script:FfmpegConfigFile -First 1 -Encoding UTF8)
        $saved = $saved.Trim()
        if ($saved) {
            if (-not [System.IO.Path]::IsPathRooted($saved)) { $saved = Join-Path $PSScriptRoot $saved }
            if (Test-Path -LiteralPath $saved) { $script:FfmpegPath = $saved; return $true }
        }
    }

    $localCandidates = @(
        (Join-Path $PSScriptRoot "tools\ffmpeg\ffmpeg.exe"),
        (Join-Path $PSScriptRoot "tools\ffmpeg.exe"),
        (Join-Path $PSScriptRoot "ffmpeg.exe")
    )
    foreach ($path in $localCandidates) {
        if ($path -and (Test-Path -LiteralPath $path)) { $script:FfmpegPath = $path; return $true }
    }

    $cmd = Get-Command ffmpeg -ErrorAction SilentlyContinue
    if ($cmd) { $script:FfmpegPath = $cmd.Source; return $true }

    $systemCandidates = @(
        "C:\ffmpeg\bin\ffmpeg.exe",
        "C:\ffmpeg\ffmpeg.exe",
        "$env:USERPROFILE\Downloads\ffmpeg\bin\ffmpeg.exe"
    )
    foreach ($path in $systemCandidates) {
        if ($path -and (Test-Path -LiteralPath $path)) { $script:FfmpegPath = $path; return $true }
    }

    if (-not $allowPrompt) { return $false }
    $picked = Select-ExeManual (T "SelectFfmpegTitle") (T "SelectFfmpegFilter") $script:FfmpegConfigFile
    if ($picked) { $script:FfmpegPath = $picked; return $true }
    return $false
}

if (-not (Find-Adb)) {
    try { $mutex.ReleaseMutex() } catch {}
    $mutex.Dispose()
    exit
}
# scrcpy / gnirehtet started from here use the same adb (avoids two adb servers fighting over the port)
$env:ADB = $script:AdbPath

# WinForms modal loop keeps paint and keyboard events moving without re-entering commands.
function Wait-UiOperation($operation,[int]$timeoutMs,[switch]$Process) {
    $clock = [Diagnostics.Stopwatch]::StartNew()
    $brief = [Math]::Min(120,$timeoutMs)
    if ($Process) { if ($operation.WaitForExit($brief)) { return $true } }
    elseif ($operation.Wait($brief)) { return $true }
    if ($clock.ElapsedMilliseconds -ge $timeoutMs) { return $false }
    $dialog = [Windows.Forms.Form]::new()
    $tick = [Windows.Forms.Timer]::new()
    $script:UiBusy = $true
    $previousMenu = $notify.ContextMenuStrip
    try {
        $notify.ContextMenuStrip = $null
        $dialog.StartPosition = 'CenterScreen'
        $dialog.ClientSize = [Drawing.Size]::new(340,22)
        $dialog.FormBorderStyle = 'FixedDialog'
        $dialog.Text = T 'Waiting'
        $dialog.ControlBox = $true
        $dialog.MaximizeBox = $false
        $dialog.MinimizeBox = $false
        $progress = [Windows.Forms.ProgressBar]::new()
        $progress.Dock = 'Fill'
        $progress.Style = 'Marquee'
        $dialog.Controls.Add($progress)
        $tick.Interval = 50
        $tick.Add_Tick({
            $done = if ($Process) { $operation.HasExited } else { $operation.IsCompleted }
            if ($done) { $dialog.DialogResult = 'OK' }
            elseif ($clock.ElapsedMilliseconds -ge $timeoutMs) { $dialog.DialogResult = 'Cancel' }
        })
        $tick.Start()
        return ($dialog.ShowDialog() -eq 'OK')
    } finally {
        $tick.Dispose()
        $dialog.Dispose()
        $notify.ContextMenuStrip = $previousMenu
        $script:UiBusy = $false
    }
}

# Periodic device discovery never waits for adb on the message loop.
function Stop-DeviceProbe {
    if ($script:Probe) {
        try { if (-not $script:Probe.Process.HasExited) { $script:Probe.Process.Kill() } }
        catch { Write-AppLog 'Device probe' $_ }
        finally { $script:Probe.Process.Dispose(); $script:Probe = $null }
    }
}

function Invoke-DeviceProbe {
    if ($script:UiBusy -or $script:IsUpdating -or $script:ExitRequested -or $script:SelfUpdateRunning -or
        ($script:OtgProcess -and -not $script:OtgProcess.HasExited)) { return }
    try {
        if (-not $script:Probe) {
            $psi = New-AdbStartInfo 'devices -l'
            $proc = [Diagnostics.Process]::Start($psi)
            $script:Probe = @{ Process=$proc; Clock=[Diagnostics.Stopwatch]::StartNew() }
            $script:Probe.Output = $proc.StandardOutput.ReadToEndAsync()
            $script:Probe.Error = $proc.StandardError.ReadToEndAsync()
            $timer.Interval = 100
            return
        }
        $reply = 'TIMEOUT'
        if ($script:Probe.Process.HasExited -and $script:Probe.Output.IsCompleted) {
            $reply = if ($script:Probe.Process.ExitCode -eq 0) { $script:Probe.Output.Result } else { 'ERROR' }
        } elseif ($script:Probe.Clock.ElapsedMilliseconds -lt 4000) { return }
    } catch { $reply = 'ERROR'; Write-AppLog 'Device discovery' $_ }
    Stop-DeviceProbe
    $timer.Interval = 3000
    Update-AdbStatus $false $reply
}
function Get-TaskText($task, [int]$waitMs = 2000) {
    if ($null -eq $task) { return "" }
    try {
        if (Wait-UiOperation $task $waitMs) { return [string]$task.Result }
    } catch {}
    return ""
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
    if ($task.Proc) { try { $null = $task.Proc.Handle } catch {} }
}

function Start-AdbChain([string]$kind, [string[]]$argList, [hashtable]$ctx, [string]$exe = "", [bool]$stopOnError = $false) {
    if (-not $argList -or $argList.Count -eq 0) { return $null }
    if ($script:ExitRequested -or $script:SelfUpdateRunning) { throw (T 'BusyJobs') }
    if (-not $ctx.Serial) { $ctx.Serial = $script:ActiveSerial }
    $ctx.Generation = $script:Generation
    $task = @{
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
    return (($null -ne $result.ExitCode -and $result.ExitCode -eq 0) -and $txt -match '(?i)\b(pushed|pulled)\b' -and $txt -notmatch '(?i)\berror:|failed to|no devices|device offline|not found')
}

function Stop-AllBackgroundAdbTasks {
    foreach ($task in $script:BgTasks.ToArray()) {
        try { if ($task.Proc -and -not $task.Proc.HasExited) { $task.Proc.Kill() } } catch {}
        try { if ($task.Proc) { $task.Proc.Dispose() } } catch {}
        foreach ($f in @($task.OutFile, $task.ErrFile)) {
            if ($f -and (Test-Path -LiteralPath $f)) { Remove-Item -LiteralPath $f -Force -ErrorAction SilentlyContinue }
        }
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
            if ($bytes -ne $task.Bytes) { $task.Bytes = $bytes; $task.LastActivity = Get-Date }
            if ($task.Kind -ne 'sideload' -and ((Get-Date) - $task.LastActivity).TotalMinutes -gt 30) {
                try { $p.Kill(); $task.Cancelled = $true } catch { Write-AppLog 'Job timeout' $_ }
            }
            continue
        }
        $exitCode = $null
        if ($p) { try { $exitCode = $p.ExitCode } catch {}; try { $p.Dispose() } catch {} }
        $txt = ((Read-BgFileText $task.OutFile) + "`n" + (Read-BgFileText $task.ErrFile)).Trim()
        foreach ($f in @($task.OutFile, $task.ErrFile)) {
            if ($f -and (Test-Path -LiteralPath $f)) { Remove-Item -LiteralPath $f -Force -ErrorAction SilentlyContinue }
        }
        if (-not $p) { $txt = "ERROR" }
        $task.Results.Add(@{ Args = $task.ArgList[$task.Index]; Text = $txt; ExitCode = $exitCode })
        $task.Proc = $null
        $task.Index++
        $stepFailed = $task.Cancelled -or -not $p -or ($task.StopOnError -and ($null -eq $exitCode -or $exitCode -ne 0))
        if ($task.Index -lt $task.ArgList.Count -and $task.Ctx.Serial -and
            ($task.Ctx.Serial -cne $script:ActiveSerial -or $task.Ctx.Generation -ne $script:Generation)) {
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

    $watts = $null
    if ($null -ne $volts -and $null -ne $amps -and $volts -gt 2.0 -and $volts -lt 12.0) {
        $watts = $volts * $amps
    }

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
            $detailParts += (T "BatChargingFmt" @($wStr, $aStr))
        } else {
            $shortParts += (T "BatChargingShort")
            $detailParts += (T "BatCharging")
        }
        if ($timeRem) {
            $shortParts += "($timeRem)"
            $detailParts += (T "BatToFullFmt" @($timeRem))
        }
    } elseif ($isFull) {
        $shortParts += (T "BatFullShort")
        $detailParts += (T "BatFull")
    } else {
        if ($null -ne $watts -and $null -ne $amps) {
            $wStr = "{0:F1}W" -f $watts
            $aStr = "{0:F2}A" -f $amps
            $detailParts += (T "BatDischargingFmt" @($wStr, $aStr))
        }
    }

    if ($null -ne $volts) { $detailParts += ("{0:F2}V" -f $volts) }
    if ($null -ne $tempC) { $detailParts += ("{0:F1}°C" -f $tempC) }
    if ($script:ChargeCutoffActive -and $script:ChargeCutoffSerial -eq $serial) { $detailParts += (T "BatCutoffActive") }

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
        $inner = 'DONE=0; for p in /sys/class/power_supply/battery/batt_slate_mode /sys/class/power_supply/battery/input_suspend; do if [ -w $p ]; then echo 0 > $p 2>/dev/null && DONE=1; fi; done; for p in /sys/class/power_supply/battery/charging_enabled /sys/class/power_supply/battery/battery_charging_enabled /sys/class/power_supply/usb/charging_enabled; do if [ -w $p ]; then echo 1 > $p 2>/dev/null && DONE=1; fi; done; if [ $DONE -eq 1 ]; then echo OK; else echo NO_NODE; fi'
    } else {
        $inner = 'for p in /sys/class/power_supply/battery/batt_slate_mode /sys/class/power_supply/battery/input_suspend; do if [ -w $p ]; then echo 1 > $p 2>/dev/null && echo OK:$p && exit 0; fi; done; for p in /sys/class/power_supply/battery/charging_enabled /sys/class/power_supply/battery/battery_charging_enabled /sys/class/power_supply/usb/charging_enabled; do if [ -w $p ]; then echo 0 > $p 2>/dev/null && echo OK:$p && exit 0; fi; done; echo NO_NODE'
    }
    $useDirectRoot = ($script:DeviceCaps -and $script:DeviceCaps.Serial -eq $serial -and $script:DeviceCaps.RootMethod -eq "adb root")
    $sh = if ($useDirectRoot) { $inner } else { "su -c '$inner'" }
    $res = Invoke-Adb "-s `"$serial`" shell `"$sh`"" 5000 $true
    if ($res -cmatch '(?m)^OK(:(\S+))?\s*$') {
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
        # /s /c "..." keeps the user's own quotes intact (e.g. "C:\Program Files\x.exe" "arg with space")
        Start-Process "cmd.exe" -ArgumentList "/s /c `"$($script:ChargeCutoffHook)`"" -WindowStyle Hidden
        return $true
    } catch {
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
        Show-Balloon 'ADB Monitor' (T 'RestorePending') ([Windows.Forms.ToolTipIcon]::Warning)
    }
}

function Set-ChargeRecovery([string]$serial,[string]$kind) {
    if ($script:RecoveryBlocked -or $script:Recovery.ContainsKey($serial)) { return $false }
    if ($kind -eq 'plug' -and @($script:Recovery.Values | Where-Object { $_.Kind -eq 'plug' }).Count) { return $false }
    $script:Recovery[$serial] = @{Serial=$serial; Kind=$kind; HostName=$script:PlugHost; Entity=$script:PlugEntity; Type=$script:PlugType}
    if (Save-ChargeRecovery) { return $true }
    $script:Recovery.Remove($serial)
    return $false
}

function Resume-TrackedCharging([string]$serial) {
    if (-not $serial -or -not $script:Recovery.ContainsKey($serial)) { return $false }
    $entry = $script:Recovery[$serial]
    if ($entry.Serial -cne $serial) { return $false }
    if ($entry.Kind -eq 'plug') {
        if ($entry.HostName -ne $script:PlugHost -or $entry.Entity -cne $script:PlugEntity -or $entry.Type -ne $script:PlugType) { return $false }
        if (-not (Invoke-SmartPlug $true).Ok) { return $false }
    } else {
        if ($script:ActiveSerial -cne $serial -or -not (Set-PhoneChargingState $serial $true).Success) { return $false }
    }
    $script:Recovery.Remove($serial)
    if (-not (Save-ChargeRecovery)) { $script:Recovery[$serial] = $entry; return $false }
    $script:ChargeCutoffActive = $false
    $script:ChargeCutoffSerial = $null
    $script:ChargeLimitNotified = $false
    return $true
}

function Test-BatteryChargeLimit($batInfo, [string]$serial) {
    if ($null -eq $batInfo -or -not $serial) { return }
    $limit = $script:ChargeLimit
    $entry = $script:Recovery[$serial]
    if ($entry) {
        $script:ChargeCutoffActive = ($entry.Kind -eq 'root')
        $script:ChargeCutoffSerial = $serial
        $threshold = if ($script:ChargeCutoffReconnect) { $limit - 1 } else { $limit - 5 }
        $itemBatResume.Enabled = $true
        if ($limit -le 0 -or ($batInfo.Level -le $threshold -and ($entry.Kind -eq 'root' -or $script:PlugAutoOn))) {
            $ok = Resume-TrackedCharging $serial
            Show-CommandResult $ok (T 'BatPrefix') (T 'ResumeDoneBody')
            if ($ok) { $script:ChargeCutoffReconnect = $false }
        }
        return
    }
    $script:ChargeCutoffReconnect = $false
    if (-not $batInfo.IsCharging -and -not $batInfo.IsFull) {
        $script:ChargeLimitNotified = $false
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

        if ($script:AutoChargeCutoff -and ($null -eq $script:DeviceCaps -or $script:DeviceCaps.HasRoot)) {
        if (-not (Set-ChargeRecovery $serial 'root')) {
            Show-Balloon 'ADB Monitor' (T 'RestorePending') ([Windows.Forms.ToolTipIcon]::Warning)
            return
        }
        $cut = Set-PhoneChargingState $serial $false
            if ($cut.Success) {
                $script:ChargeCutoffActive = $true
                $script:ChargeCutoffSerial = $serial
                $cutSucceeded = $true
                Show-Balloon (T "LimitReachedTitle" @($limit)) (T "LimitReachedRootBody" @($batInfo.Level)) ([System.Windows.Forms.ToolTipIcon]::Info)
            } else {
            if ($cut.Reason -eq 'NO_ROOT') {
                $script:Recovery.Remove($serial)
                [void](Save-ChargeRecovery)
                $extraNote = T "LimitNoteNoRoot"
            } else {
                Show-Balloon 'ADB Monitor' (T 'RestorePending') ([Windows.Forms.ToolTipIcon]::Warning)
                return
            }
            }
        }

        # No root (or root cut failed): a configured smart plug can still stop charging
        if (-not $cutSucceeded -and $script:PlugType -and $script:PlugType -ne "None") {
            if (-not (Set-ChargeRecovery $serial 'plug')) {
                Show-Balloon 'ADB Monitor' (T 'RestorePending') ([Windows.Forms.ToolTipIcon]::Warning)
                return
            }
            if ((Invoke-SmartPlug $false).Ok) {
                $cutSucceeded = $true
                Show-Balloon (T "LimitReachedTitle" @($limit)) (T "PlugOffBody" @($batInfo.Level)) ([System.Windows.Forms.ToolTipIcon]::Info)
            } else {
                Show-Balloon 'ADB Monitor' (T 'RestorePending') ([Windows.Forms.ToolTipIcon]::Warning)
                return
            }
        }

        if (-not $cutSucceeded -and $script:ChargeCutoffHook) {
            if (Invoke-ChargeLimitHook) {
                $extraNote += (T "LimitNoteHookRan")
            }
        }

        if (-not $cutSucceeded) {
            Show-Balloon (T "LimitReachedWarnTitle" @($limit, $batInfo.Level)) (T "LimitReachedWarnBody") ([System.Windows.Forms.ToolTipIcon]::Warning)
            if ($script:ChargeLimitPopup) {
                if ($timer) { $timer.Stop() }
                try {
                    [System.Windows.Forms.MessageBox]::Show(
                        (T "LimitPopupBody" @($script:ActiveModel, $batInfo.Level, $limit, $extraNote)),
                        (T "LimitPopupTitle" @($limit)),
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
    # Note: the space after $( in "$( (ps ..." is critical for Android mksh (without it, double-paren is arithmetic!)
    $sh = 'echo SHIZUKU_PKG=$(pm path moe.shizuku.privileged.api 2>/dev/null | head -n 1); echo PORTER_PKG=$(pm list packages 2>/dev/null | grep -i eu.darken.porter | head -n 1 | cut -d: -f2); echo SDMSE_PKG=$(pm list packages 2>/dev/null | grep -i eu.darken.sdmse | head -n 1 | cut -d: -f2); echo SHIZUKU_RUN=$( (ps -A -o ARGS 2>/dev/null || ps -A 2>/dev/null || ps 2>/dev/null) | grep -E ''shizuku_server|rikka\.shizuku\.server|app_process.*shizuku'' | grep -v grep | head -n 1); echo PORTER_RUN=$( (ps -A -o ARGS 2>/dev/null || ps -A 2>/dev/null || ps 2>/dev/null) | grep -iE ''porter_server|eu\.darken\.porter.*(server|daemon|starter)|app_process.*porter'' | grep -v grep | head -n 1)'
    $out = Invoke-Adb "-s `"$serial`" shell `"$sh`"" 5000
    if (-not $out -or $out -eq "TIMEOUT" -or $out -eq "ERROR") { return $null }

    $shizukuInstalled = ($out -match '(?m)^SHIZUKU_PKG=package:')
    $porterPkg = if ($out -match '(?m)^PORTER_PKG=(\S+)') { $matches[1].Trim() } else { $null }
    $sdmsePkg  = if ($out -match '(?m)^SDMSE_PKG=(\S+)')  { $matches[1].Trim() } else { $null }

    $shizukuRunning = ($out -match '(?m)^SHIZUKU_RUN=\S+')
    $porterRunning  = ($out -match '(?m)^PORTER_RUN=\S+')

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
    $script:LastBridgeStatus = $st
    if ($null -eq $st) {
        $script:BridgeStatusText = T "BridgeNoAdb"
    } else {
        $sStr = if ($st.ShizukuRunning) { T "BridgeRunning" } elseif ($st.ShizukuInstalled) { T "BridgeStopped" } else { T "BridgeNotInstalled" }
        $pStr = if ($st.PorterRunning)  { T "BridgeRunning" } elseif ($st.PorterPackage)    { T "BridgeStopped" } else { T "BridgeNotInstalled" }
        $mStr = if ($st.SdMaidPackage)  { "OK" } else { T "BridgeNotInstalled" }
        $script:BridgeStatusText = T "BridgeStatusFmt" @($sStr, $pStr, $mStr)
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

    $hint = if ($isPorter) { T "CmdHintPorter" } else { T "CmdHintShizuku" }
    $entered = Show-CommandInputDialog (T "CmdDialogTitle" @($kind)) $hint $current
    if ($null -eq $entered) { return $false }

    if ($isPorter) { $script:PorterCommand = $entered } else { $script:ShizukuCommand = $entered }
    Save-MonitorConfig
    if (-not $script:ConfigSaved) { return }

    if ($entered) {
        Show-Balloon (T "CmdSavedTitle" @($kind)) (T "CmdSavedBody" @($kind)) ([System.Windows.Forms.ToolTipIcon]::Info)
    } else {
        Show-Balloon (T "CmdAutoTitle" @($kind)) (T "CmdAutoBody" @($kind)) ([System.Windows.Forms.ToolTipIcon]::Info)
    }
    return $true
}

function Start-BridgeService([string]$kind, [string]$serial, [bool]$silent = $false) {
    if (-not $serial) {
        if (-not $silent) { Show-Balloon $kind (T "NoAdbConnected") ([System.Windows.Forms.ToolTipIcon]::Warning) }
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
        if (-not $silent) { Show-Balloon $kind (T "AppNotInstalled" @($kind)) ([System.Windows.Forms.ToolTipIcon]::Warning) }
        return $false
    }

    $cmdToRun = $savedCmd
    $usedSaved = [bool]$savedCmd

    if (-not $cmdToRun -and $pkg) {
        $cmdToRun = Find-BridgeStartCommand $serial $pkg $bins
    }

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
                Show-Balloon (T "BridgeNoCmdTitle" @($kind)) (T "BridgeNoCmdBody" @($kind)) ([System.Windows.Forms.ToolTipIcon]::Warning)
            }
            return $false
        }
    }

    $adbArgs = Normalize-AdbCommandArgs $cmdToRun
    $res = Invoke-Adb "-s `"$serial`" $adbArgs" 12000 $true

    if ($usedSaved -and $pkg -and ($res -match 'No such file|not found|inaccessible')) {
        $freshCmd = Find-BridgeStartCommand $serial $pkg $bins
        if ($freshCmd -and $freshCmd -ne $cmdToRun) {
            if ($isPorter) { $script:PorterCommand = $freshCmd } else { $script:ShizukuCommand = $freshCmd }
            Save-MonitorConfig
            $adbArgs = Normalize-AdbCommandArgs $freshCmd
            $res = Invoke-Adb "-s `"$serial`" $adbArgs" 12000 $true
        }
    }

    [void](Wait-UiOperation ([Threading.Tasks.Task]::Delay(1300)) 3000)
    $st = Get-PrivilegeBridgeStatus $serial
    Update-BridgeMenuStatus $st

    $ok = if ($isPorter) {
        ($st -and ($st.PorterRunning -or $st.ShizukuRunning))
    } else {
        ($st -and $st.ShizukuRunning)
    }

    if ($ok) {
        if (-not $silent) {
            Show-Balloon (T "BridgeStartedTitle" @($kind)) (T "BridgeStartedBody" @($kind)) ([System.Windows.Forms.ToolTipIcon]::Info)
        }
        return $true
    }

    if (-not $silent) {
        $shortErr = if ($res) { ($res -replace '\s+', ' ').Trim() } else { T "BridgeNoResponse" }
        if ($shortErr.Length -gt 140) { $shortErr = $shortErr.Substring(0, 140) + "..." }
        Show-Balloon (T "BridgeNotDetectedTitle" @($kind)) (T "BridgeNotDetectedBody" @($shortErr)) ([System.Windows.Forms.ToolTipIcon]::Warning)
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
        if (-not $autoMode) { Show-Balloon "Shizuku / Porter" (T "NoAdbConnected") ([System.Windows.Forms.ToolTipIcon]::Warning) }
        return
    }
    $serial = $script:ActiveSerial
    $st = Get-PrivilegeBridgeStatus $serial
    Update-BridgeMenuStatus $st
    if ($null -eq $st) { return }

    if ($autoMode) {
        # Called from the 3-second timer: start the bridge as a background adb job (no 10-40 s tray freeze)
        if (Test-BackgroundAdbBusy "bridge") { return }
        $kindToStart = $null
        if (($st.PorterPackage -or $script:PorterCommand) -and -not $st.PorterRunning -and -not $st.ShizukuRunning) { $kindToStart = "Porter" }
        elseif (($st.ShizukuInstalled -or $script:ShizukuCommand) -and -not $st.ShizukuRunning) { $kindToStart = "Shizuku" }
        if (-not $kindToStart) { return }
        $isPorterAuto = ($kindToStart -eq "Porter")
        $cmdAuto = if ($isPorterAuto) { $script:PorterCommand } else { $script:ShizukuCommand }
        if (-not $cmdAuto) {
            $pkgAuto  = if ($isPorterAuto) { $st.PorterPackage } else { "moe.shizuku.privileged.api" }
            $binsAuto = if ($isPorterAuto) { @("libporter.so", "libshizuku.so", "libstarter.so") } else { @("libshizuku.so", "libstarter.so") }
            if ($pkgAuto) { $cmdAuto = Find-BridgeStartCommand $serial $pkgAuto $binsAuto }
        }
        if (-not $cmdAuto) { return }
        $adbArgsAuto = Normalize-AdbCommandArgs $cmdAuto
        try { Start-AdbChain "bridge" @("-s `"$serial`" $adbArgsAuto") @{ Kind = $kindToStart; Serial = $serial } | Out-Null } catch {}
        return
    }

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
        Show-Balloon (T "BridgeReconnectedTitle") (T "BridgeReconnectedBody" @(($restarted -join ', '), $script:BridgeStatusText)) ([System.Windows.Forms.ToolTipIcon]::Info)
    } elseif (-not $autoMode) {
        Show-Balloon (T "BridgeStatusBalloon") $script:BridgeStatusText ([System.Windows.Forms.ToolTipIcon]::Info)
    }
}

function Start-SdMaidSeWithBridge {
    if (-not $script:ActiveSerial) {
        Show-Balloon "SD Maid SE" (T "NoAdbConnected") ([System.Windows.Forms.ToolTipIcon]::Warning)
        return
    }
    $serial = $script:ActiveSerial

    $st = Get-PrivilegeBridgeStatus $serial
    Update-BridgeMenuStatus $st

    if (-not ($st -and $st.SdMaidPackage)) {
        Show-Balloon "SD Maid SE" (T "SdMaidNotInstalled") ([System.Windows.Forms.ToolTipIcon]::Warning)
        return
    }

    $pkg = $st.SdMaidPackage
    $bridgeInfo = ""
    if (($st.PorterPackage -or $script:PorterCommand) -and -not $st.PorterRunning -and -not $st.ShizukuRunning) {
        if (Start-PorterServer $serial $true) { $bridgeInfo = T "SdMaidStartedBridge" @("Porter") }
    } elseif (($st.ShizukuInstalled -or $script:ShizukuCommand) -and -not $st.ShizukuRunning -and -not $st.PorterRunning) {
        if (Start-ShizukuServer $serial $true) { $bridgeInfo = T "SdMaidStartedBridge" @("Shizuku") }
    }

    if ($script:DeviceCaps -and $script:DeviceCaps.CanManageExtStorage) {
        Invoke-Adb "-s `"$serial`" shell `"appops set $pkg GET_USAGE_STATS allow; appops set $pkg MANAGE_EXTERNAL_STORAGE allow`"" 4000 | Out-Null
    } else {
        Invoke-Adb "-s `"$serial`" shell `"appops set $pkg GET_USAGE_STATS allow`"" 4000 | Out-Null
    }
    Invoke-Adb "-s `"$serial`" shell monkey -p $pkg -c android.intent.category.LAUNCHER 1" 4000 | Out-Null

    $stFinal = Get-PrivilegeBridgeStatus $serial
    Update-BridgeMenuStatus $stFinal
    Show-Balloon (T "SdMaidReadyTitle") (T "SdMaidReadyBody" @($bridgeInfo)) ([System.Windows.Forms.ToolTipIcon]::Info)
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

function Get-DeviceCapabilities([string]$serial) {
    if (-not $serial) { return $null }
    $sh = 'echo REL=$(getprop ro.build.version.release); echo SDK=$(getprop ro.build.version.sdk); echo MFR=$(getprop ro.product.manufacturer); echo UID=$(id -u 2>/dev/null || id 2>/dev/null); echo SUBIN=$(which su 2>/dev/null); if [ -x /system/bin/su ] || [ -x /system/xbin/su ] || [ -x /sbin/su ] || [ -x /su/bin/su ] || [ -x /debug_ramdisk/su ] || [ -x /vendor/bin/su ]; then echo SUFILE=1; else echo SUFILE=0; fi'
    $out = Invoke-Adb "-s `"$serial`" shell `"$sh`"" 4500
    if (-not $out -or $out -eq "TIMEOUT" -or $out -eq "ERROR") { return $null }

    $rel = if ($out -match '(?m)^REL=(.+)$') { $matches[1].Trim() } else { "?" }
    $sdk = 0
    if ($out -match '(?m)^SDK=(\d+)') { $sdk = [int]$matches[1] }
    $mfr = if ($out -match '(?m)^MFR=(.+)$') { $matches[1].Trim() } else { "" }
    $uidStr = if ($out -match '(?m)^UID=(.+)$') { $matches[1].Trim() } else { "" }
    $suBin  = if ($out -match '(?m)^SUBIN=(.+)$') { $matches[1].Trim() } else { "" }
    $suFile = ($out -match '(?m)^SUFILE=1')

    $rootStatus = "NO_ROOT"
    $rootMethod = ""
    if ($uidStr -eq "0" -or $uidStr -match 'uid=0\b') {
        $rootStatus = "ROOT"
        $rootMethod = "adb root"
    } elseif ($suBin -or $suFile) {
        # Test su non-interactively with short timeout so Magisk prompt won't freeze the app
        $suTest = Invoke-Adb "-s `"$serial`" shell `"su -c id`"" 2500 $true
        if ($suTest -match 'uid=0\b') {
            $rootStatus = "ROOT"
            $rootMethod = "su"
        } else {
            $rootStatus = "SU_DENIED"
        }
    }

    $hasRoot   = ($rootStatus -eq "ROOT")
    $isSamsung = ($mfr -match '(?i)samsung')

    return @{
        Serial              = $serial
        Release             = $rel
        Sdk                 = $sdk
        Manufacturer        = $mfr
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

function Update-CapabilitiesMenu($caps) {
    $script:DeviceCaps = $caps
    if (-not $itemCapsStatus) { return }

    if ($null -eq $caps) {
        $itemCapsStatus.Text         = if ($script:ActiveSerial) { T "CapsUnknown" } else { T "CapsChecking" }
        $itemDmesg.Text              = T "MenuDmesg"
        $itemDmesg.Enabled           = $true
        $itemBatCutoffToggle.Text    = T "MenuBatCutoff"
        $itemBatCutoffToggle.Enabled = $true
        $itemBatResume.Text          = T "MenuBatResume"
        $itemBatResume.Enabled = $false
        $itemRebDown.Text            = T "MenuRebDown"
        $itemRebDown.Enabled         = $true
        $itemWifiPair11.Text         = T "MenuWifiPair11"
        $itemWifiPair11.Enabled      = $true
        $menuScrcpy.Text             = T "MenuScrcpy"
        $menuScrcpy.Enabled          = $true
        $menuApps.Text               = T "MenuApps"
        $menuApps.Enabled            = $true
        $itemBugreport.Text          = if ($script:BugreportProcess) { T "MenuBugreportBusy" } else { T "MenuBugreport" }
        $itemBugreport.Enabled       = ($null -eq $script:BugreportProcess)
        $itemScreenRec.Text          = if ($script:ScreenRecProcess) { T "MenuScreenRecStop" } else { T "MenuScreenRec" }
        $itemScreenRec.Enabled       = $true
        return
    }

    $rootLbl = Get-RootStatusLabel $caps
    $itemCapsStatus.Text = T "CapsSummaryFmt" @($caps.Release, $caps.Sdk, $rootLbl)

    # Root-only features
    if ($caps.HasRoot) {
        $itemDmesg.Text              = T "MenuDmesg"
        $itemDmesg.Enabled           = $true
        $itemBatCutoffToggle.Text    = T "MenuBatCutoff"
        $itemBatCutoffToggle.Enabled = $true
        $itemBatResume.Text          = T "MenuBatResume"
            $itemBatResume.Enabled = ($script:ActiveSerial -and $script:Recovery.ContainsKey($script:ActiveSerial))
    } else {
        $tagRoot = T "CapTagNoRoot"
        $itemDmesg.Text              = "$(T 'MenuDmesg') [$tagRoot]"
        $itemDmesg.Enabled           = $false
        $itemBatCutoffToggle.Text    = "$(T 'MenuBatCutoff') [$tagRoot]"
        $itemBatCutoffToggle.Enabled = $false
            $itemBatResume.Text = T 'MenuBatResume'
            $itemBatResume.Enabled = ($script:ActiveSerial -and $script:Recovery.ContainsKey($script:ActiveSerial))
    }

    # Samsung-only Download Mode (Odin)
    if ($caps.Manufacturer -and -not $caps.IsSamsung) {
        $itemRebDown.Text    = "$(T 'MenuRebDown') [$(T 'CapTagSamsung')]"
        $itemRebDown.Enabled = $false
    } else {
        $itemRebDown.Text    = T "MenuRebDown"
        $itemRebDown.Enabled = $true
    }

    # Android 11+ Wireless Pairing (keep clickable in case user wants to pair a 2nd Android 11+ phone, but annotate)
    if ($caps.Sdk -gt 0 -and -not $caps.CanPairWifi11) {
        $itemWifiPair11.Text = "$(T 'MenuWifiPair11') [$(T 'CapTagAndroid11')]"
    } else {
        $itemWifiPair11.Text = T "MenuWifiPair11"
    }
    $itemWifiPair11.Enabled = $true

    # Android 5.0+ scrcpy
    if ($caps.Sdk -gt 0 -and -not $caps.CanScrcpy) {
        $menuScrcpy.Text    = "$(T 'MenuScrcpy') [$(T 'CapTagAndroid5')]"
        $menuScrcpy.Enabled = $false
    } else {
        $menuScrcpy.Text    = T "MenuScrcpy"
        $menuScrcpy.Enabled = $true
    }

    # Android 4.4+ screenrecord
    if ($caps.Sdk -gt 0 -and -not $caps.CanScreenRecord) {
        $itemScreenRec.Text    = "$(T 'MenuScreenRec') [$(T 'CapTagAndroid44')]"
        $itemScreenRec.Enabled = $false
    } else {
        $itemScreenRec.Text    = if ($script:ScreenRecProcess) { T "MenuScreenRecStop" } else { T "MenuScreenRec" }
        $itemScreenRec.Enabled = $true
    }

    # Android 7.0+ bugreport.zip
    if ($caps.Sdk -gt 0 -and -not $caps.CanBugreportZip) {
        $itemBugreport.Text    = "$(T 'MenuBugreport') [$(T 'CapTagAndroid7')]"
        $itemBugreport.Enabled = $false
    } else {
        $itemBugreport.Text    = if ($script:BugreportProcess) { T "MenuBugreportBusy" } else { T "MenuBugreport" }
        $itemBugreport.Enabled = ($null -eq $script:BugreportProcess)
    }

    # Android 5.0+ App Management (Debloat)
    if ($caps.Sdk -gt 0 -and -not $caps.CanDebloat) {
        $menuApps.Text    = "$(T 'MenuApps') [$(T 'CapTagAndroid5')]"
        $menuApps.Enabled = $false
    } else {
        $menuApps.Text    = T "MenuApps"
        $menuApps.Enabled = $true
    }
}

function Show-FeatureCompatibilityDialog {
    $caps = $script:DeviceCaps
    if ($script:ActiveSerial -and ($null -eq $caps -or $caps.Serial -ne $script:ActiveSerial)) {
        $caps = Get-DeviceCapabilities $script:ActiveSerial
        Update-CapabilitiesMenu $caps
    }

    $lines = New-Object System.Collections.Generic.List[string]
    $lines.Add("========================================================================")
    $lines.Add("  ADB Monitor v$($script:AppVersion) - $(T 'CompatTitle')")
    $lines.Add("========================================================================")
    if ($null -eq $caps) {
        $lines.Add((T "CompatNoPhone"))
    } else {
        $mfrDisp = if ($caps.Manufacturer) { $caps.Manufacturer } else { "-" }
        $lines.Add((T "CompatHeaderDevice" @($script:ActiveModel, $mfrDisp)))
        $lines.Add((T "CompatHeaderAndroid" @($caps.Release, $caps.Sdk)))
        $lines.Add((T "CompatHeaderRoot" @((Get-RootStatusLabel $caps))))
    }
    $lines.Add("========================================================================")
    $lines.Add("")

    $addRow = {
        param([string]$statusKey, [string]$featKey, [string]$reqText, [string]$noteText = "")
        $lines.Add("$(T $statusKey)$(T $featKey)")
        $lines.Add("              Min: $reqText")
        if ($noteText) { $lines.Add("              -> $noteText") }
        $lines.Add("")
    }

    $noRootTxt = T "CompatReqNoRoot"
    $rootTxt   = T "CompatReqRoot"

    if ($null -eq $caps) {
        & $addRow "CompatStatusOk"   "CompatFeatBase"      "Android 5.0+ (API 21) | $noRootTxt"
        & $addRow "CompatStatusOk"   "CompatFeatWifiUsb"   "Android 5.0+ (API 21) | $noRootTxt"
        & $addRow "CompatStatusNote" "CompatFeatPair11"    "Android 11+ (API 30)  | $noRootTxt" (T "CompatAltPair11")
        & $addRow "CompatStatusOk"   "CompatFeatBattery"   "Android 5.0+ (API 21) | $noRootTxt"
        & $addRow "CompatStatusNote" "CompatFeatCutoff"    "Android 5.0+ (API 21) | $rootTxt" (T "CompatAltCutoff")
        & $addRow "CompatStatusOk"   "CompatFeatShizuku"   "Android 6.0+ (API 23) | $noRootTxt"
        & $addRow "CompatStatusOk"   "CompatFeatLogcat"    "Android 5.0+ (API 21) | $noRootTxt"
        & $addRow "CompatStatusOk"   "CompatFeatBugreport" "Android 7.0+ (API 24) | $noRootTxt"
        & $addRow "CompatStatusNote" "CompatFeatDmesg"     "Android 5.0+ (API 21) | $rootTxt" (T "CompatAltDmesg")
        & $addRow "CompatStatusOk"   "CompatFeatScreenRec" "Android 4.4+ (API 19) | $noRootTxt"
        & $addRow "CompatStatusOk"   "CompatFeatScrcpy"    "Android 5.0+ (API 21) | $noRootTxt"
        & $addRow "CompatStatusOk"   "CompatFeatDebloat"   "Android 5.0+ (API 21) | $noRootTxt"
        & $addRow "CompatStatusOk"   "CompatFeatRestore"   "Android 8.0+ (API 26) | $noRootTxt"
        & $addRow "CompatStatusNote" "CompatFeatDownload"  "Samsung (Odin)        | $noRootTxt" (T "CompatAltSamsung")
    } else {
        $sdk = $caps.Sdk
        & $addRow $(if ($sdk -ge 21) { "CompatStatusOk" } else { "CompatStatusNo" }) "CompatFeatBase" "Android 5.0+ (API 21) | $noRootTxt"
        & $addRow $(if ($sdk -ge 21) { "CompatStatusOk" } else { "CompatStatusNo" }) "CompatFeatWifiUsb" "Android 5.0+ (API 21) | $noRootTxt"
        & $addRow $(if ($caps.CanPairWifi11) { "CompatStatusOk" } else { "CompatStatusNo" }) "CompatFeatPair11" "Android 11+ (API 30)  | $noRootTxt" $(if (-not $caps.CanPairWifi11) { T "CompatAltPair11" } else { "" })
        & $addRow $(if ($sdk -ge 21) { "CompatStatusOk" } else { "CompatStatusNo" }) "CompatFeatBattery" "Android 5.0+ (API 21) | $noRootTxt"
        & $addRow $(if ($caps.CanHardwareCutoff) { "CompatStatusOk" } else { "CompatStatusNo" }) "CompatFeatCutoff" "Android 5.0+ (API 21) | $rootTxt" $(if (-not $caps.CanHardwareCutoff) { T "CompatAltCutoff" } else { "" })

        $shizNote = ""
        if ($sdk -ge 23 -and $sdk -lt 30) { $shizNote = "$(T 'CompatAltShizuku10') $(T 'CompatAltSdMaid10')" }
        & $addRow $(if ($sdk -ge 23) { "CompatStatusOk" } else { "CompatStatusNo" }) "CompatFeatShizuku" "Android 6.0+ (API 23) | $noRootTxt" $shizNote

        & $addRow "CompatStatusOk" "CompatFeatLogcat" "Android 5.0+ (API 21) | $noRootTxt"
        & $addRow $(if ($caps.CanBugreportZip) { "CompatStatusOk" } else { "CompatStatusNo" }) "CompatFeatBugreport" "Android 7.0+ (API 24) | $noRootTxt"
        & $addRow $(if ($caps.CanDmesg) { "CompatStatusOk" } else { "CompatStatusNo" }) "CompatFeatDmesg" "Android 5.0+ (API 21) | $rootTxt" $(if (-not $caps.CanDmesg) { T "CompatAltDmesg" } else { "" })
        & $addRow $(if ($caps.CanScreenRecord) { "CompatStatusOk" } else { "CompatStatusNo" }) "CompatFeatScreenRec" "Android 4.4+ (API 19) | $noRootTxt"
        & $addRow $(if ($caps.CanScrcpy) { "CompatStatusOk" } else { "CompatStatusNo" }) "CompatFeatScrcpy" "Android 5.0+ (API 21) | $noRootTxt"
        & $addRow $(if ($caps.CanDebloat) { "CompatStatusOk" } else { "CompatStatusNo" }) "CompatFeatDebloat" "Android 5.0+ (API 21) | $noRootTxt"
        & $addRow $(if ($caps.CanRestoreExisting) { "CompatStatusOk" } else { "CompatStatusNo" }) "CompatFeatRestore" "Android 8.0+ (API 26) | $noRootTxt"
        & $addRow $(if ($caps.CanDownloadMode) { "CompatStatusOk" } else { "CompatStatusNo" }) "CompatFeatDownload" "Samsung (Odin)        | $noRootTxt" $(if (-not $caps.CanDownloadMode) { T "CompatAltSamsung" } else { "" })
    }

    $form = New-Object System.Windows.Forms.Form
    $form.Text = T "CompatTitle"
    $form.Size = New-Object System.Drawing.Size(720, 560)
    $form.StartPosition = [System.Windows.Forms.FormStartPosition]::CenterScreen
    $form.TopMost = $true

    $tb = New-Object System.Windows.Forms.TextBox
    $tb.Multiline = $true
    $tb.ReadOnly = $true
    $tb.ScrollBars = [System.Windows.Forms.ScrollBars]::Both
    $tb.WordWrap = $false
    $tb.Font = New-Object System.Drawing.Font("Consolas", 9.5)
    $tb.Location = New-Object System.Drawing.Point(12, 12)
    $tb.Size = New-Object System.Drawing.Size(680, 460)
    $tb.Anchor = "Top,Bottom,Left,Right"
    $tb.Text = ($lines -join "`r`n")
    $form.Controls.Add($tb)

    $btnCopy = New-Object System.Windows.Forms.Button
    $btnCopy.Text = T "BtnCopy"
    $btnCopy.Location = New-Object System.Drawing.Point(446, 482)
    $btnCopy.Size = New-Object System.Drawing.Size(150, 30)
    $btnCopy.Anchor = "Bottom,Right"
    $btnCopy.Add_Click({
        [System.Windows.Forms.Clipboard]::SetText($tb.Text)
        Show-Balloon (T "CopiedTitle") (T "CopiedBody") ([System.Windows.Forms.ToolTipIcon]::Info)
    })
    $form.Controls.Add($btnCopy)

    $btnClose = New-Object System.Windows.Forms.Button
    $btnClose.Text = T "BtnClose"
    $btnClose.Location = New-Object System.Drawing.Point(602, 482)
    $btnClose.Size = New-Object System.Drawing.Size(90, 30)
    $btnClose.Anchor = "Bottom,Right"
    $btnClose.Add_Click({ $form.Close() })
    $form.Controls.Add($btnClose)

    $form.CancelButton = $btnClose
    $wasRunning = ($null -ne $timer -and $timer.Enabled)
    if ($wasRunning) { $timer.Stop() }
    try {
        [void]$form.ShowDialog()
    } finally {
        $form.Dispose()
        if ($wasRunning) { $timer.Start() }
    }
}

# --- Multi-device selector menu updater ---
function Update-DevicesMenu {
    if (-not $menuDevices) { return }
    $oldItems = @($menuDevices.DropDownItems)
    $menuDevices.DropDownItems.Clear()
    foreach ($oi in $oldItems) { try { $oi.Dispose() } catch {} }

    $autoItem = New-Object System.Windows.Forms.ToolStripMenuItem((T "MenuDevicesAuto"))
    $autoItem.Checked = ([string]::IsNullOrEmpty($script:PreferredSerial))
    $autoItem.Add_Click({
        $script:PreferredSerial = ""
        $script:LastDeviceSig   = ""
        $script:LastState       = "retry"
        Update-AdbStatus $false
        Show-Balloon (T "DeviceSwitchedTitle") (T "DeviceAutoBody") ([System.Windows.Forms.ToolTipIcon]::Info)
    })
    $menuDevices.DropDownItems.Add($autoItem) | Out-Null
    $menuDevices.DropDownItems.Add("-") | Out-Null

    if (-not $script:ConnectedDevices -or $script:ConnectedDevices.Count -eq 0) {
        $noneItem = $menuDevices.DropDownItems.Add((T "MenuDevicesNone"))
        $noneItem.Enabled = $false
        return
    }

    foreach ($d in $script:ConnectedDevices) {
        $label = "$($d.Model) [$($d.Type)] ($($d.Serial))"
        $mi = New-Object System.Windows.Forms.ToolStripMenuItem($label)
        $mi.Tag = $d.Serial
        $mi.Checked = ($script:PreferredSerial -eq $d.Serial) -or ([string]::IsNullOrEmpty($script:PreferredSerial) -and $script:ActiveSerial -eq $d.Serial)
        $mi.Add_Click({
            param($sender, $e)
            $chosenSer = [string]$sender.Tag
            $script:PreferredSerial  = $chosenSer
            $script:LastDeviceSig    = ""
            $script:LastBatteryCheck = [DateTime]::MinValue
            $script:LastState        = "retry"
            Update-AdbStatus $false
            Show-Balloon (T "DeviceSwitchedTitle") (T "DeviceSwitchedBody" @($sender.Text)) ([System.Windows.Forms.ToolTipIcon]::Info)
        })
        $menuDevices.DropDownItems.Add($mi) | Out-Null
    }
}

# --- Tray icon and context menu setup ---
$notify = New-Object System.Windows.Forms.NotifyIcon
$notify.Icon = $iconDisconnected
$notify.Text = T "TrayStarting"
$notify.Visible = $true

$menu = New-Object System.Windows.Forms.ContextMenuStrip

$itemVersion = $menu.Items.Add("ADB Monitor v$($script:AppVersion) ($($script:Lang))")
$itemVersion.Enabled = $false
$itemStatus = $menu.Items.Add((T "StatusChecking"))
$itemStatus.Enabled = $false
$itemCapsStatus = $menu.Items.Add((T "CapsChecking"))
$itemCapsStatus.Enabled = $false
$menuDevices = New-Object System.Windows.Forms.ToolStripMenuItem((T "MenuDevices"))
$menu.Items.Add($menuDevices) | Out-Null
$menu.Items.Add("-") | Out-Null

# MTP Section
$itemOpenPhone  = $menu.Items.Add((T "MenuOpenPhone"))
$itemOpenCard   = $menu.Items.Add((T "MenuOpenCard"))
$menuPhotos     = New-Object System.Windows.Forms.ToolStripMenuItem((T "MenuPhotos"))
$itemPhotoCard  = $menuPhotos.DropDownItems.Add((T "MenuPhotoCard"))
$itemPhotoPhone = $menuPhotos.DropDownItems.Add((T "MenuPhotoPhone"))
$menu.Items.Add($menuPhotos) | Out-Null
$menu.Items.Add("-") | Out-Null

# Quick Actions Section (PC <-> Phone)
$menuQuick        = New-Object System.Windows.Forms.ToolStripMenuItem((T "MenuQuick"))
$itemOpenUrlClip  = $menuQuick.DropDownItems.Add((T "MenuOpenUrlClip"))
$itemTypeClip     = $menuQuick.DropDownItems.Add((T "MenuTypeClip"))
$itemPushFile     = $menuQuick.DropDownItems.Add((T "MenuPushFile"))
$menuQuick.DropDownItems.Add("-") | Out-Null
$itemScreenRec    = $menuQuick.DropDownItems.Add((T "MenuScreenRec"))
$itemConvertVideo = $menuQuick.DropDownItems.Add((T "MenuConvertVideo"))
$menu.Items.Add($menuQuick) | Out-Null

# Wi-Fi Section
$menuWifi       = New-Object System.Windows.Forms.ToolStripMenuItem((T "MenuWifi"))
$itemWifiConn   = $menuWifi.DropDownItems.Add((T "MenuWifiConn"))
$itemWifiPair11 = $menuWifi.DropDownItems.Add((T "MenuWifiPair11"))
$menuWifi.DropDownItems.Add("-") | Out-Null
$itemWifiDiscon = $menuWifi.DropDownItems.Add((T "MenuWifiDiscon"))
$menu.Items.Add($menuWifi) | Out-Null

# Tools Section
$menuTools         = New-Object System.Windows.Forms.ToolStripMenuItem((T "MenuTools"))
$itemDeviceInfo    = $menuTools.DropDownItems.Add((T "MenuDeviceInfo"))
$itemFeatureCompat = $menuTools.DropDownItems.Add((T "MenuFeatureCompat"))
$itemCmd        = $menuTools.DropDownItems.Add((T "MenuCmd"))
$itemScreenshot = $menuTools.DropDownItems.Add((T "MenuScreenshot"))
$itemApk        = $menuTools.DropDownItems.Add((T "MenuApk"))

$menuScrcpy     = New-Object System.Windows.Forms.ToolStripMenuItem((T "MenuScrcpy"))
$itemScrcpyStd  = $menuScrcpy.DropDownItems.Add((T "MenuScrcpyStd"))
$itemScrcpyOff  = $menuScrcpy.DropDownItems.Add((T "MenuScrcpyOff"))
$itemScrcpyWifi = $menuScrcpy.DropDownItems.Add((T "MenuScrcpyWifi"))
$itemScrcpyRec  = $menuScrcpy.DropDownItems.Add((T "MenuScrcpyRec"))
$menuTools.DropDownItems.Add($menuScrcpy) | Out-Null
$menuTools.DropDownItems.Add("-") | Out-Null

$menuApps        = New-Object System.Windows.Forms.ToolStripMenuItem((T "MenuApps"))
$itemAppManager  = $menuApps.DropDownItems.Add((T "MenuAppManager"))

$menuApps.DropDownItems.Add("-") | Out-Null
$itemTrimCache   = $menuApps.DropDownItems.Add((T "MenuTrimCache"))
$itemForceStopFg = $menuApps.DropDownItems.Add((T "MenuForceStopFg"))
$menuTools.DropDownItems.Add($menuApps) | Out-Null

$menuLogs       = New-Object System.Windows.Forms.ToolStripMenuItem((T "MenuLogs"))
$itemLogcatNow  = $menuLogs.DropDownItems.Add((T "MenuLogcatNow"))
$itemLogcatErr  = $menuLogs.DropDownItems.Add((T "MenuLogcatErr"))
$itemLogcatLive = $menuLogs.DropDownItems.Add((T "MenuLogcatLive"))
$menuLogs.DropDownItems.Add("-") | Out-Null
$itemDmesg      = $menuLogs.DropDownItems.Add((T "MenuDmesg"))
$itemBugreport  = $menuLogs.DropDownItems.Add((T "MenuBugreport"))
$menuLogs.DropDownItems.Add("-") | Out-Null
$itemOpenLogs   = $menuLogs.DropDownItems.Add((T "MenuOpenLogs"))
$menuTools.DropDownItems.Add($menuLogs) | Out-Null
$menuTools.DropDownItems.Add("-") | Out-Null

$menuReboot     = New-Object System.Windows.Forms.ToolStripMenuItem((T "MenuReboot"))
$itemRebNormal  = $menuReboot.DropDownItems.Add((T "MenuRebNormal"))
$itemRebRecov   = $menuReboot.DropDownItems.Add((T "MenuRebRecov"))
$itemRebBoot    = $menuReboot.DropDownItems.Add((T "MenuRebBoot"))
$itemRebDown    = $menuReboot.DropDownItems.Add((T "MenuRebDown"))
$menuTools.DropDownItems.Add($menuReboot) | Out-Null
$menu.Items.Add($menuTools) | Out-Null

# Battery & Charging Section
$menuBattery        = New-Object System.Windows.Forms.ToolStripMenuItem((T "MenuBattery"))
$itemBatSummary     = $menuBattery.DropDownItems.Add((T "BatNoData"))
$itemBatSummary.Enabled = $false
$itemBatRefresh     = $menuBattery.DropDownItems.Add((T "MenuBatRefresh"))
$menuBattery.DropDownItems.Add("-") | Out-Null

$menuChargeLimit    = New-Object System.Windows.Forms.ToolStripMenuItem((T "MenuChargeLimit"))
$script:LimitMenuItems = @{}
foreach ($limVal in @(0, 75, 80, 85, 90, 95)) {
    $lbl = if ($limVal -eq 0) { T "LimitOff" } elseif ($limVal -eq 80) { T "Limit80Rec" } else { "$limVal%" }
    $mi = New-Object System.Windows.Forms.ToolStripMenuItem($lbl)
    $mi.Tag = $limVal
    $mi.Checked = ($script:ChargeLimit -eq $limVal)
    $menuChargeLimit.DropDownItems.Add($mi) | Out-Null
    $script:LimitMenuItems[$limVal] = $mi
}
$menuBattery.DropDownItems.Add($menuChargeLimit) | Out-Null

$itemBatPopupToggle = New-Object System.Windows.Forms.ToolStripMenuItem((T "MenuBatPopup"))
$itemBatPopupToggle.CheckOnClick = $true
$itemBatPopupToggle.Checked = $script:ChargeLimitPopup
$menuBattery.DropDownItems.Add($itemBatPopupToggle) | Out-Null

$itemBatHook        = $menuBattery.DropDownItems.Add((T "MenuBatHook"))
$menuBattery.DropDownItems.Add("-") | Out-Null

$itemBatCutoffToggle = New-Object System.Windows.Forms.ToolStripMenuItem((T "MenuBatCutoff"))
$itemBatCutoffToggle.CheckOnClick = $true
$itemBatCutoffToggle.Checked = $script:AutoChargeCutoff
$menuBattery.DropDownItems.Add($itemBatCutoffToggle) | Out-Null

$itemBatResume      = $menuBattery.DropDownItems.Add((T "MenuBatResume"))
$menu.Items.Add($menuBattery) | Out-Null

# Shizuku / Porter / SD Maid SE Section
$menuBridge         = New-Object System.Windows.Forms.ToolStripMenuItem((T "MenuBridge"))
$itemBridgeStatus   = $menuBridge.DropDownItems.Add((T "BridgeNotChecked"))
$itemBridgeStatus.Enabled = $false
$menuBridge.DropDownItems.Add("-") | Out-Null
$itemBridgeCheck    = $menuBridge.DropDownItems.Add((T "MenuBridgeCheck"))
$itemStartShizuku   = $menuBridge.DropDownItems.Add((T "MenuStartShizuku"))
$itemStartPorter    = $menuBridge.DropDownItems.Add((T "MenuStartPorter"))
$itemRunSdMaid      = $menuBridge.DropDownItems.Add((T "MenuRunSdMaid"))
$menuBridge.DropDownItems.Add("-") | Out-Null
$itemEditShizukuCmd = $menuBridge.DropDownItems.Add((T "MenuEditShizuku"))
$itemEditPorterCmd  = $menuBridge.DropDownItems.Add((T "MenuEditPorter"))
$menuBridge.DropDownItems.Add("-") | Out-Null
$itemBridgeAuto     = New-Object System.Windows.Forms.ToolStripMenuItem((T "MenuBridgeAuto"))
$itemBridgeAuto.CheckOnClick = $true
$itemBridgeAuto.Checked = $script:AutoReconnectBridge
$menuBridge.DropDownItems.Add($itemBridgeAuto) | Out-Null
$menu.Items.Add($menuBridge) | Out-Null
$menu.Items.Add("-") | Out-Null

# Basic & Settings Section
$itemCheck   = $menu.Items.Add((T "MenuCheckNow"))
$itemRestart = $menu.Items.Add((T "MenuRestartAdb"))

$menuSettings  = New-Object System.Windows.Forms.ToolStripMenuItem((T "MenuSettings"))
$menuLanguage  = New-Object System.Windows.Forms.ToolStripMenuItem((T "MenuLanguage"))
$itemLangPL    = New-Object System.Windows.Forms.ToolStripMenuItem("Polski (PL)")
$itemLangEN    = New-Object System.Windows.Forms.ToolStripMenuItem("English (EN)")
$itemLangPL.Checked = ($script:Lang -eq "PL")
$itemLangEN.Checked = ($script:Lang -eq "EN")
$menuLanguage.DropDownItems.Add($itemLangPL) | Out-Null
$menuLanguage.DropDownItems.Add($itemLangEN) | Out-Null
$menuSettings.DropDownItems.Add($menuLanguage) | Out-Null

$itemAutostart = New-Object System.Windows.Forms.ToolStripMenuItem((T "MenuAutostart"))
$itemAutostart.CheckOnClick = $true
$itemAutostart.Checked = (Test-WindowsAutostart)
$menuSettings.DropDownItems.Add($itemAutostart) | Out-Null
$menuSettings.DropDownItems.Add("-") | Out-Null

$itemCheckUpdates  = $menuSettings.DropDownItems.Add((T "MenuCheckUpdates"))
$itemSetGitHubRepo = $menuSettings.DropDownItems.Add((T "MenuSetGitHubRepo"))
$menuSettings.DropDownItems.Add("-") | Out-Null

$itemPathAdb    = $menuSettings.DropDownItems.Add((T "MenuPathAdb"))
$itemPathScrcpy = $menuSettings.DropDownItems.Add((T "MenuPathScrcpy"))
$itemPathFfmpeg = $menuSettings.DropDownItems.Add((T "MenuPathFfmpeg"))
$itemOpenTools  = $menuSettings.DropDownItems.Add((T "MenuOpenTools"))
$menu.Items.Add($menuSettings) | Out-Null
$menu.Items.Add("-") | Out-Null

$itemExit = $menu.Items.Add((T "MenuExit"))

$itemJobs = Add-LocMenuItem $menu.Items 'MenuJobs' $menuDevices
$itemShotQuick = Add-LocMenuItem $menu.Items 'MenuScreenshot' $itemJobs
$itemMirrorQuick = Add-LocMenuItem $menu.Items 'MenuMirror' $itemShotQuick
$itemDropWin   = Add-LocMenuItem $menuQuick.DropDownItems "MenuDropWin" $itemPushFile
$menuQuick.DropDownItems.Add("-") | Out-Null
$itemGnirehtet = Add-LocMenuItem $menuQuick.DropDownItems "MenuGnirehtet"

$itemMdns      = Add-LocMenuItem $menuWifi.DropDownItems "MenuMdns" $itemWifiPair11

$itemPortFwd   = Add-LocMenuItem $menuTools.DropDownItems "MenuPortFwd" $itemApk
$menuPhoneSet  = Add-LocMenuItem $menuTools.DropDownItems "MenuPhoneSet" $itemPortFwd
$itemPsAnim05  = Add-LocMenuItem $menuPhoneSet.DropDownItems "MenuPsAnim05"
$itemPsAnim1   = Add-LocMenuItem $menuPhoneSet.DropDownItems "MenuPsAnim1"
$itemPsAnim0   = Add-LocMenuItem $menuPhoneSet.DropDownItems "MenuPsAnim0"
$menuPhoneSet.DropDownItems.Add("-") | Out-Null
$itemPsDarkOn  = Add-LocMenuItem $menuPhoneSet.DropDownItems "MenuPsDarkOn"
$itemPsDarkOff = Add-LocMenuItem $menuPhoneSet.DropDownItems "MenuPsDarkOff"
$itemPsStayOn  = Add-LocMenuItem $menuPhoneSet.DropDownItems "MenuPsStayOn"
$itemPsStayOff = Add-LocMenuItem $menuPhoneSet.DropDownItems "MenuPsStayOff"
$menuPhoneSet.DropDownItems.Add("-") | Out-Null
$itemPsDpi     = Add-LocMenuItem $menuPhoneSet.DropDownItems "MenuPsDpi"
$itemPsRes     = Add-LocMenuItem $menuPhoneSet.DropDownItems "MenuPsRes"
$itemPsReset   = Add-LocMenuItem $menuPhoneSet.DropDownItems "MenuPsReset"

$menuScrcpy.DropDownItems.Add("-") | Out-Null
$itemScrcpyAudioRec = Add-LocMenuItem $menuScrcpy.DropDownItems "MenuScrcpyAudioRec"
$itemScrcpyCamera   = Add-LocMenuItem $menuScrcpy.DropDownItems "MenuScrcpyCamera"
$itemScrcpyNewDisp  = Add-LocMenuItem $menuScrcpy.DropDownItems "MenuScrcpyNewDisp"
$itemScrcpyOtg      = Add-LocMenuItem $menuScrcpy.DropDownItems "MenuScrcpyOtg"

$menuApps.DropDownItems.Add("-") | Out-Null
$itemUadUpdate = Add-LocMenuItem $menuApps.DropDownItems "MenuUadUpdate"

$itemCrashWatch = Add-LocMenuItem $menuLogs.DropDownItems "MenuCrashWatch" $itemBugreport
$itemCrashWatch.CheckOnClick = $true
$itemCrashWatch.Checked = $script:CrashWatchEnabled

$itemSideload  = Add-LocMenuItem $menuReboot.DropDownItems "MenuSideload" $itemRebDown

$itemBatHealth = Add-LocMenuItem $menuBattery.DropDownItems "MenuBatHealth" $itemBatRefresh
$itemPlug      = Add-LocMenuItem $menuBattery.DropDownItems "MenuPlug" $itemBatHook

$itemToasts    = Add-LocMenuItem $menuSettings.DropDownItems "MenuToasts" $itemAutostart
$itemToasts.CheckOnClick = $true
$itemToasts.Checked = $script:UseToasts
$itemPathGnir  = Add-LocMenuItem $menuSettings.DropDownItems "MenuPathGnir" $itemPathFfmpeg
$itemPathAapt2 = Add-LocMenuItem $menuSettings.DropDownItems "MenuPathAapt2" $itemPathGnir
$itemPathBtool = Add-LocMenuItem $menuSettings.DropDownItems "MenuPathBundletool" $itemPathAapt2
$itemDiag      = Add-LocMenuItem $menuSettings.DropDownItems "MenuDiag" $itemOpenTools

$notify.ContextMenuStrip = $menu

Update-DevicesMenu

function Apply-UiLanguage {
    $itemVersion.Text         = "ADB Monitor v$($script:AppVersion) ($($script:Lang))"
    $menuDevices.Text         = T "MenuDevices"
    $itemOpenPhone.Text       = T "MenuOpenPhone"
    $itemOpenCard.Text        = T "MenuOpenCard"
    $menuPhotos.Text          = T "MenuPhotos"
    $itemPhotoCard.Text       = T "MenuPhotoCard"
    $itemPhotoPhone.Text      = T "MenuPhotoPhone"
    $menuQuick.Text           = T "MenuQuick"
    $itemOpenUrlClip.Text     = T "MenuOpenUrlClip"
    $itemTypeClip.Text        = T "MenuTypeClip"
    $itemPushFile.Text        = T "MenuPushFile"
    $itemScreenRec.Text       = if ($script:ScreenRecProcess) { T "MenuScreenRecStop" } else { T "MenuScreenRec" }
    $itemConvertVideo.Text    = if ($script:FfmpegProcess) { T "MenuConvertVideoBusy" } else { T "MenuConvertVideo" }
    $menuWifi.Text            = T "MenuWifi"
    $itemWifiConn.Text        = T "MenuWifiConn"
    $itemWifiPair11.Text      = T "MenuWifiPair11"
    $itemWifiDiscon.Text      = T "MenuWifiDiscon"
    $menuTools.Text           = T "MenuTools"
    $itemDeviceInfo.Text      = T "MenuDeviceInfo"
    $itemFeatureCompat.Text   = T "MenuFeatureCompat"
    $itemCmd.Text             = T "MenuCmd"
    $itemScreenshot.Text      = T "MenuScreenshot"
    $itemApk.Text             = T "MenuApk"
    $menuScrcpy.Text          = T "MenuScrcpy"
    $itemScrcpyStd.Text       = T "MenuScrcpyStd"
    $itemScrcpyOff.Text       = T "MenuScrcpyOff"
    $itemScrcpyWifi.Text      = T "MenuScrcpyWifi"
    $itemScrcpyRec.Text       = T "MenuScrcpyRec"
    $menuApps.Text            = T "MenuApps"
    $itemAppManager.Text      = T "MenuAppManager"

    $itemTrimCache.Text       = T "MenuTrimCache"
    $itemForceStopFg.Text     = T "MenuForceStopFg"
    $menuLogs.Text            = T "MenuLogs"
    $itemLogcatNow.Text       = T "MenuLogcatNow"
    $itemLogcatErr.Text       = T "MenuLogcatErr"
    $itemLogcatLive.Text      = if ($script:LogcatProcess) { T "MenuLogcatStop" } else { T "MenuLogcatLive" }
    $itemDmesg.Text           = T "MenuDmesg"
    $itemBugreport.Text       = if ($script:BugreportProcess) { T "MenuBugreportBusy" } else { T "MenuBugreport" }
    $itemOpenLogs.Text        = T "MenuOpenLogs"
    $menuReboot.Text          = T "MenuReboot"
    $itemRebNormal.Text       = T "MenuRebNormal"
    $itemRebRecov.Text        = T "MenuRebRecov"
    $itemRebBoot.Text         = T "MenuRebBoot"
    $itemRebDown.Text         = T "MenuRebDown"
    $menuBattery.Text         = T "MenuBattery"
    $itemBatRefresh.Text      = T "MenuBatRefresh"
    $menuChargeLimit.Text     = T "MenuChargeLimit"
    $script:LimitMenuItems[0].Text  = T "LimitOff"
    $script:LimitMenuItems[80].Text = T "Limit80Rec"
    $itemBatPopupToggle.Text  = T "MenuBatPopup"
    $itemBatHook.Text         = T "MenuBatHook"
    $itemBatCutoffToggle.Text = T "MenuBatCutoff"
    $itemBatResume.Text       = T "MenuBatResume"
    $menuBridge.Text          = T "MenuBridge"
    $itemBridgeCheck.Text     = T "MenuBridgeCheck"
    $itemStartShizuku.Text    = T "MenuStartShizuku"
    $itemStartPorter.Text     = T "MenuStartPorter"
    $itemRunSdMaid.Text       = T "MenuRunSdMaid"
    $itemEditShizukuCmd.Text  = T "MenuEditShizuku"
    $itemEditPorterCmd.Text   = T "MenuEditPorter"
    $itemBridgeAuto.Text      = T "MenuBridgeAuto"
    $itemCheck.Text           = T "MenuCheckNow"
    $itemRestart.Text         = T "MenuRestartAdb"
    $menuSettings.Text        = T "MenuSettings"
    $menuLanguage.Text        = T "MenuLanguage"
    $itemLangPL.Checked       = ($script:Lang -eq "PL")
    $itemLangEN.Checked       = ($script:Lang -eq "EN")
    $itemAutostart.Text       = T "MenuAutostart"
    $itemCheckUpdates.Text    = T "MenuCheckUpdates"
    $itemSetGitHubRepo.Text   = T "MenuSetGitHubRepo"
    $itemPathAdb.Text         = T "MenuPathAdb"
    $itemPathScrcpy.Text      = T "MenuPathScrcpy"
    $itemPathFfmpeg.Text      = T "MenuPathFfmpeg"
    $itemOpenTools.Text       = T "MenuOpenTools"
    $itemExit.Text            = T "MenuExit"
    foreach ($li in $script:LocItems) { try { $li.Item.Text = T $li.Key } catch {} }
    if ($itemScrcpyAudioRec -and $script:ScrcpyRecProcess -and -not $script:ScrcpyRecProcess.HasExited) { $itemScrcpyAudioRec.Text = T "MenuScrcpyAudioRecStop" }
    if ($itemGnirehtet -and $script:GnirehtetProcess -and -not $script:GnirehtetProcess.HasExited) { $itemGnirehtet.Text = T "MenuGnirehtetStop" }

    if ($script:DropForm -and -not $script:DropForm.IsDisposed) {
        $script:DropForm.Text = T 'DropTitle'
        $script:DropForm.Controls['DropHint'].Text = T 'DropHint'
        $script:DropForm.Controls['Choose'].Text = T 'PickFiles'
    }
    Update-DevicesMenu
    Update-CapabilitiesMenu $script:DeviceCaps
    Update-BridgeMenuStatus $script:LastBridgeStatus
    if (-not $script:ActiveSerial) {
        $script:BatteryDetailText = T "BatNoData"
        $itemBatSummary.Text      = T "BatNoData"
        if ($script:LastState -eq "usb_no_adb") {
            $phoneLabel = if ($script:UsbPhoneName) { $script:UsbPhoneName } else { T "DefaultPhone" }
            Set-TrayText (T "UsbNoAdbTray" @($phoneLabel))
            $itemStatus.Text = T "UsbNoAdbStatus" @($phoneLabel)
        } elseif ($script:LastState -eq "unauthorized") {
            Set-TrayText (T "UnauthTray")
            $itemStatus.Text = T "UnauthStatus"
        } elseif ($script:LastState -eq "offline") {
            Set-TrayText (T "OfflineTray")
            $itemStatus.Text = T "OfflineStatus"
        } else {
            Set-TrayText (T "NoPhoneTray")
            $itemStatus.Text = T "NoPhoneStatus"
        }
    } else {
        $script:LastBatteryCheck = [DateTime]::MinValue
        Update-AdbStatus $false
    }
}

function Set-AppLanguage([string]$newLang) {
    if ($script:Lang -eq $newLang) { return }
    $script:Lang = $newLang
    Save-MonitorConfig
    Apply-UiLanguage
    Show-Balloon (T "LangChangedTitle") (T "LangChangedBody") ([System.Windows.Forms.ToolTipIcon]::Info)
}

function Set-TrayText([string]$text) {
    if ($text.Length -gt 63) { $text = $text.Substring(0, 60) + "..." }
    $notify.Text = $text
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

        $devices = @($computer.Items() | Where-Object { $_.IsFolder -and ([string]$_.Path) -notmatch '^[A-Za-z]:\\?$|usbstor|disk&ven_|cdrom' -and
            (([string]$_.Path) -like '*\\?\*' -or $_.Name -match 'Galaxy|Note|Samsung|LG|Pixel|Xiaomi|Redmi|POCO|Moto|Huawei|Honor|OnePlus|Android|Phone|Telefon') })
        foreach ($dev in $devices) {
            if (-not $dev.IsFolder) { continue }
            $devPath = [string]$dev.Path
            if ($devPath -match '^[A-Za-z]:\\?$' -or $devPath -match 'usbstor|disk&ven_|cdrom') { continue }
            if ($devPath -notlike '*\\?\*' -and $dev.Name -notmatch 'Galaxy|Note|Samsung|LG|LGE|LM-|Pixel|Xiaomi|Redmi|POCO|Moto|Motorola|Huawei|Honor|OnePlus|OPPO|Realme|Xperia|Sony|Nokia|ASUS|HTC|Lenovo|vivo|Nothing|Android') { continue }

            if (($devices.Count -gt 1 -or $script:ConnectedDevices.Count -gt 1) -and
                -not (Confirm-SafeAction (T 'MtpChoice' @($dev.Name,$dev.Path)))) { continue }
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
                    Show-Balloon "ADB Monitor" (T "MtpNoDcim" @($sub.Name)) ([System.Windows.Forms.ToolTipIcon]::Info)
                    $sub.InvokeVerb()
                    return
                }
            }
        }

        if ($foundDevice) {
            Show-Balloon "ADB Monitor" (T "MtpNoStorage" @($foundDevice.Name, $targetType)) ([System.Windows.Forms.ToolTipIcon]::Warning)
        } else {
            Show-Balloon "ADB Monitor" (T "MtpNotFound") ([System.Windows.Forms.ToolTipIcon]::Warning)
        }
    } catch {
        Show-Balloon "ADB Monitor" (T "MtpError" @($targetType, $_.Exception.Message)) ([System.Windows.Forms.ToolTipIcon]::Error)
    }
}

# --- Everyday Convenience (PC <-> Phone) ---
function Open-ClipboardUrlOnPhone {
    if (-not $script:ActiveSerial) {
        Show-Balloon (T "UrlTitle") (T "NoAdbConnected") ([System.Windows.Forms.ToolTipIcon]::Warning)
        return
    }
    $clip = ""
    try { $clip = [System.Windows.Forms.Clipboard]::GetText() } catch {}
    if ($clip) { $clip = $clip.Trim() }
    if (-not $clip) {
        Show-Balloon (T "UrlTitle") (T "UrlInvalid") ([System.Windows.Forms.ToolTipIcon]::Warning)
        return
    }
    if ($clip -match '^www\.') { $clip = "https://$clip" }
    if ($clip -notmatch '^(?i)https?://\S+$') {
        Show-Balloon (T "UrlTitle") (T "UrlInvalid") ([System.Windows.Forms.ToolTipIcon]::Warning)
        return
    }

    $safeUrl = ConvertTo-WinCrtDoubleQuoted ($clip.Replace("'", "'\''")) $false
    $res = Invoke-Adb "-s `"$($script:ActiveSerial)`" shell `"am start -a android.intent.action.VIEW -d '$safeUrl'`"" 5000 $true
    if ($res -match '^(ERROR|TIMEOUT)|Error:|Exception') {
        Show-Balloon (T "UrlTitle") (T "UrlErr" @($res)) ([System.Windows.Forms.ToolTipIcon]::Error)
    } else {
        $disp = ([uri]$clip).Host
        Show-Balloon (T "UrlTitle") (T "UrlSent" @($disp)) ([System.Windows.Forms.ToolTipIcon]::Info)
    }
}

function Send-ClipboardTextToPhone {
    if (-not $script:ActiveSerial) {
        Show-Balloon (T "TextTitle") (T "NoAdbConnected") ([System.Windows.Forms.ToolTipIcon]::Warning)
        return
    }
    $clip = ""
    try { $clip = [System.Windows.Forms.Clipboard]::GetText() } catch {}
    if (-not $clip) {
        Show-Balloon (T "TextTitle") (T "TextEmpty") ([System.Windows.Forms.ToolTipIcon]::Warning)
        return
    }
    $clean = ($clip -replace "`r?`n", " ").Trim()
    if (-not $clean) {
        Show-Balloon (T "TextTitle") (T "TextEmpty") ([System.Windows.Forms.ToolTipIcon]::Warning)
        return
    }
    if ($clean.Length -gt 500) {
        Show-Balloon (T "TextTitle") (T "TextTooLong" @($clean.Length)) ([System.Windows.Forms.ToolTipIcon]::Warning)
        return
    }

    $asciiText = ConvertTo-AsciiTranslit $clean
    $wasNormalized = ($asciiText -cne $clean)
    if (-not $asciiText) {
        Show-Balloon (T "TextTitle") (T "TextNoAsciiLeft") ([System.Windows.Forms.ToolTipIcon]::Warning)
        return
    }

    # Escape characters for Android `input text` inside single-quoted shell arg + Windows CRT argument quoting
    $shellSafe = $asciiText.Replace("'", "'\''").Replace(" ", "%s")
    $escaped   = ConvertTo-WinCrtDoubleQuoted $shellSafe $false
    if (-not (Test-AdbSuccess (Invoke-AdbUtf8 "-s `"$($script:ActiveSerial)`" shell `"input text '$escaped'`"" 8000))) {
        Show-Balloon 'ADB Monitor' (T 'NotVerified') ([Windows.Forms.ToolTipIcon]::Warning)
        return
    }
    if ($wasNormalized) {
        Show-Balloon (T "TextTitle") (T "TextSentAscii" @($asciiText.Length)) ([System.Windows.Forms.ToolTipIcon]::Info)
    } else {
        Show-Balloon (T "TextTitle") (T "TextSent" @($asciiText.Length)) ([System.Windows.Forms.ToolTipIcon]::Info)
    }
}

function Push-FilesToPhone([string[]]$preselected = @()) {
    if (-not $script:ActiveSerial) {
        Show-Balloon (T "PushTitle") (T "NoAdbConnected") ([System.Windows.Forms.ToolTipIcon]::Warning)
        return
    }
    $files = @($preselected | Where-Object { $_ })
    if ($files.Count -eq 0) {
        $dlg = New-Object System.Windows.Forms.OpenFileDialog
        $dlg.Title = T "PushDialogTitle"
        $dlg.Filter = T "PushDialogFilter"
        $dlg.Multiselect = $true
        try {
            $dlgRes = Invoke-WithPausedTimer { $dlg.ShowDialog() }
            if ($dlgRes -ne [System.Windows.Forms.DialogResult]::OK) { return }
            $files = @($dlg.FileNames)
        } finally {
            $dlg.Dispose()
        }
    }
    if ($files.Count -eq 0) { return }
    $serial = $script:ActiveSerial

    # Runs in the background (no fixed time limit, no tray freeze) - see Complete-AdbChain "push"
    $argList = @()
    $leafs = @()
    foreach ($f in $files) {
        $leaf = Split-Path ($f.TrimEnd('\')) -Leaf
        $leafs += $leaf
        $argList += "-s `"$serial`" push `"$f`" `"/sdcard/Download/$leaf`""
    }
    try {
        Start-AdbChain "push" $argList @{ Serial = $serial; Leafs = $leafs } | Out-Null
        Show-Balloon (T "PushTitle") (T "PushSending" @($files.Count)) ([System.Windows.Forms.ToolTipIcon]::Info)
    } catch {
        Show-Balloon (T "PushErrTitle") (T "PushErrBody" @($_.Exception.Message)) ([System.Windows.Forms.ToolTipIcon]::Error)
    }
}

function Toggle-ScreenRecord {
    if ($script:ScreenRecProcess) {
        Stop-ScreenRecord $false
        return
    }
    if (-not $script:ActiveSerial) {
        Show-Balloon (T "RecTitle") (T "NoAdbConnected") ([System.Windows.Forms.ToolTipIcon]::Warning)
        return
    }

    $serial = $script:ActiveSerial
    try {
        $desktop   = [Environment]::GetFolderPath("Desktop")
        $safeModel = Get-SafeFileName $script:ActiveModel
        $stamp     = (Get-Date).ToString("yyyy-MM-dd_HH-mm-ss")
        $remoteMp4 = "/sdcard/Download/_adb_rec_${stamp}.mp4"
        $localMp4  = Join-Path $desktop "ScreenRecord_${safeModel}_${stamp}.mp4"

        $argStr = "-s `"$serial`" shell screenrecord --time-limit 180 `"$remoteMp4`""
        $p = Start-Process -FilePath $script:AdbPath -ArgumentList $argStr -WindowStyle Hidden -PassThru

        $script:ScreenRecProcess    = $p
        $script:ScreenRecRemotePath = $remoteMp4
        $script:ScreenRecLocalPath  = $localMp4
        $script:ScreenRecSerial     = $serial

        $itemScreenRec.Text = T "MenuScreenRecStop"
        Show-Balloon (T "RecStartedTitle") (T "RecStartedBody") ([System.Windows.Forms.ToolTipIcon]::Info)
    } catch {
        Show-Balloon (T "RecErrTitle") $_.Exception.Message ([System.Windows.Forms.ToolTipIcon]::Error)
    }
}

function Stop-ScreenRecord([bool]$autoStopped = $false, [bool]$synchronousPull = $false) {
    $p         = $script:ScreenRecProcess
    $remoteMp4 = $script:ScreenRecRemotePath
    $localMp4  = $script:ScreenRecLocalPath
    $serial    = $script:ScreenRecSerial

    $script:ScreenRecProcess    = $null
    $script:ScreenRecRemotePath = $null
    $script:ScreenRecLocalPath  = $null
    $script:ScreenRecSerial     = $null
    $itemScreenRec.Text         = T "MenuScreenRec"

    if (-not $autoStopped) {
        Show-Balloon (T "RecTitle") (T "RecStopping") ([System.Windows.Forms.ToolTipIcon]::Info)

    }

    if ($serial) {
        # Send SIGINT (signal 2) so Android finalizes MP4 header cleanly
        $stopCmd = 'pkill -2 screenrecord 2>/dev/null || kill -2 $(pidof screenrecord 2>/dev/null) 2>/dev/null'
        Invoke-Adb "-s `"$serial`" shell `"$stopCmd`"" 4000 | Out-Null
    }
    if ($p) {
        try {
            if (-not $p.HasExited) { [void](Wait-UiOperation $p 3000 -Process) }
            if (-not $p.HasExited) { $p.Kill() }
        } catch {}
        try { $p.Dispose() } catch {}
    }

    if (-not ($serial -and $remoteMp4 -and $localMp4)) { return }
    [void](Wait-UiOperation ([Threading.Tasks.Task]::Delay(1200)) 3000)

    $ctx = @{ Serial = $serial; Remote = $remoteMp4; Local = $localMp4 }
    $pullArgs = "-s `"$serial`" pull `"$remoteMp4`" `"$localMp4`""
    try {
        if ($synchronousPull) {
            # Keep the original instead of blocking exit on a large pull.
            Write-AppLog "Recording kept on phone: $remoteMp4"
        } else {
            Start-AdbChain "recpull" @($pullArgs) $ctx | Out-Null
        }
    } catch {
        Show-Balloon (T "RecErrTitle") (T "RecPullKept" @($_.Exception.Message, $remoteMp4)) ([System.Windows.Forms.ToolTipIcon]::Error)
    }
}

# --- Wi-Fi ADB (USB -> Wi-Fi + Android 11+ Wireless Pairing) ---
function Connect-AdbWifi {
    if (-not $script:UsbSerial) {
        Show-Balloon "ADB Wi-Fi" (T "WifiNeedUsb") ([System.Windows.Forms.ToolTipIcon]::Warning)
        return
    }
    $target = $script:UsbSerial
    if ($target -cne $script:ActiveSerial) { return }
    # Prefer the Wi-Fi interface: with mobile data / VPN active, the first "src" in ip route is often rmnet/tun
    $ip = $null
    $addr = Invoke-Adb "-s `"$target`" shell ip -f inet addr show wlan0" 4000
    if ($addr -match 'inet\s+(\d+\.\d+\.\d+\.\d+)/') {
        $ip = $matches[1]
    } else {
        $route = Invoke-Adb "-s `"$target`" shell ip route" 4000
        if ($route -match '(?m)dev\s+(wlan|swlan|wifi)\S*.*?src\s+(\d+\.\d+\.\d+\.\d+)') { $ip = $matches[2] }
    }

    if (-not $ip) {
        Show-Balloon "ADB Wi-Fi" (T "WifiNoIp") ([System.Windows.Forms.ToolTipIcon]::Warning)
        return
    }

    Show-Balloon "ADB Wi-Fi" (T "WifiSwitching" @($ip)) ([System.Windows.Forms.ToolTipIcon]::Info)
    if (-not (Test-AdbSuccess (Invoke-AdbUtf8 "-s `"$target`" tcpip 5555" 4000))) {
        Show-Balloon 'ADB Wi-Fi' (T 'NotVerified') ([Windows.Forms.ToolTipIcon]::Warning)
        return
    }
    [void](Wait-UiOperation ([Threading.Tasks.Task]::Delay(1500)) 3000)
    $res = Invoke-Adb "connect $ip`:5555" 5000 $true
    if ($res -match '^(already )?connected to') {
        Show-Balloon (T "WifiConnTitle") (T "WifiConnBody" @($ip)) ([System.Windows.Forms.ToolTipIcon]::Info)
        $script:LastState = "retry"
        Update-AdbStatus $false
    } else {
        Show-Balloon (T "WifiErrTitle") (T "WifiErrBody" @($ip, $res)) ([System.Windows.Forms.ToolTipIcon]::Error)
    }
}

function Pair-AdbWifi11([string]$prefillAddress = "") {
    $form = New-Object System.Windows.Forms.Form
    $form.Text = T "PairDialogTitle"
    $form.Size = New-Object System.Drawing.Size(520, 295)
    $form.StartPosition = [System.Windows.Forms.FormStartPosition]::CenterScreen
    $form.FormBorderStyle = [System.Windows.Forms.FormBorderStyle]::FixedDialog
    $form.MaximizeBox = $false
    $form.MinimizeBox = $false
    $form.TopMost = $true

    $lblInfo = New-Object System.Windows.Forms.Label
    $lblInfo.Location = New-Object System.Drawing.Point(14, 10)
    $lblInfo.Size = New-Object System.Drawing.Size(476, 42)
    $lblInfo.Text = if ($script:DeviceCaps -and $script:DeviceCaps.Sdk -gt 0 -and -not $script:DeviceCaps.CanPairWifi11) { T "PairWarnOldAndroid" @($script:DeviceCaps.Release, $script:DeviceCaps.Sdk) } else { T "PairDialogInfo" }
    $form.Controls.Add($lblInfo)

    $lblAddr = New-Object System.Windows.Forms.Label
    $lblAddr.Location = New-Object System.Drawing.Point(14, 54)
    $lblAddr.Size = New-Object System.Drawing.Size(476, 18)
    $lblAddr.Text = T "PairLblAddr"
    $form.Controls.Add($lblAddr)

    $tbAddr = New-Object System.Windows.Forms.TextBox
    $tbAddr.Location = New-Object System.Drawing.Point(14, 74)
    $tbAddr.Size = New-Object System.Drawing.Size(476, 24)
    if ($prefillAddress) { $tbAddr.Text = $prefillAddress }
    $form.Controls.Add($tbAddr)

    $lblCode = New-Object System.Windows.Forms.Label
    $lblCode.Location = New-Object System.Drawing.Point(14, 106)
    $lblCode.Size = New-Object System.Drawing.Size(476, 18)
    $lblCode.Text = T "PairLblCode"
    $form.Controls.Add($lblCode)

    $tbCode = New-Object System.Windows.Forms.TextBox
    $tbCode.Location = New-Object System.Drawing.Point(14, 126)
    $tbCode.Size = New-Object System.Drawing.Size(200, 24)
    $form.Controls.Add($tbCode)

    $lblConn = New-Object System.Windows.Forms.Label
    $lblConn.Location = New-Object System.Drawing.Point(14, 158)
    $lblConn.Size = New-Object System.Drawing.Size(476, 18)
    $lblConn.Text = T "PairLblConn"
    $form.Controls.Add($lblConn)

    $tbConn = New-Object System.Windows.Forms.TextBox
    $tbConn.Location = New-Object System.Drawing.Point(14, 178)
    $tbConn.Size = New-Object System.Drawing.Size(476, 24)
    $form.Controls.Add($tbConn)

    $btnPair = New-Object System.Windows.Forms.Button
    $btnPair.Text = T "PairBtnPair"
    $btnPair.Location = New-Object System.Drawing.Point(280, 216)
    $btnPair.Size = New-Object System.Drawing.Size(120, 30)
    $btnPair.DialogResult = [System.Windows.Forms.DialogResult]::OK
    $form.Controls.Add($btnPair)

    $btnCancel = New-Object System.Windows.Forms.Button
    $btnCancel.Text = T "BtnCancel"
    $btnCancel.Location = New-Object System.Drawing.Point(408, 216)
    $btnCancel.Size = New-Object System.Drawing.Size(82, 30)
    $btnCancel.DialogResult = [System.Windows.Forms.DialogResult]::Cancel
    $form.Controls.Add($btnCancel)

    $form.AcceptButton = $btnPair
    $form.CancelButton = $btnCancel

    $wasRunning = ($null -ne $timer -and $timer.Enabled)
    if ($wasRunning) { $timer.Stop() }
    $dlgRes = [System.Windows.Forms.DialogResult]::Cancel
    $pairAddr = ""; $pairCode = ""; $connAddr = ""
    try {
        $dlgRes = $form.ShowDialog()
        $pairAddr = $tbAddr.Text.Trim()
        $pairCode = $tbCode.Text.Trim()
        $connAddr = $tbConn.Text.Trim()
    } finally {
        $form.Dispose()
        if ($wasRunning) { $timer.Start() }
    }

    if ($dlgRes -ne [System.Windows.Forms.DialogResult]::OK) { return }
    if (-not (Test-PairAddress $pairAddr) -or $pairCode -notmatch '^[0-9]{6}$' -or ($connAddr -and -not (Test-PairAddress $connAddr))) {
        Show-Balloon (T "PairDialogTitle") (T "PairMissingFields") ([System.Windows.Forms.ToolTipIcon]::Warning)
        return
    }

    $res = Invoke-Adb "pair $pairAddr $pairCode" 10000 $true
    if ($res -match '^Successfully paired') {
        if ($connAddr) {

            $cRes = Invoke-Adb "connect $connAddr" 6000 $true
            if ($cRes -match '^(already )?connected to') {
                Show-Balloon (T "PairOkConnTitle") (T "PairOkConnBody" @($connAddr)) ([System.Windows.Forms.ToolTipIcon]::Info)
                $script:LastState = "retry"
                Update-AdbStatus $false
                return
            }
            Show-Balloon (T 'PairOkOnlyTitle') (T 'ConnectRetry' @($connAddr)) ([Windows.Forms.ToolTipIcon]::Warning)
            $retry = Show-CommandInputDialog (T 'MenuWifi') (T 'PairLblConn') $connAddr
            if ($retry -and (Test-PairAddress $retry)) {
                $reply = Invoke-Adb "connect $retry" 6000 $true
                Show-CommandResult ($reply -match '^(already )?connected to') (T 'MenuWifi') (T 'PairOkConnBody' @($retry))
            }
            return
        }
        Show-Balloon (T "PairOkOnlyTitle") (T "PairOkOnlyBody" @($pairAddr)) ([System.Windows.Forms.ToolTipIcon]::Info)
    } else {
        Show-Balloon (T "PairFailTitle") (T "PairFailBody" @($pairAddr, $res)) ([System.Windows.Forms.ToolTipIcon]::Error)
    }
}

# --- ADB Tools, Device Info, scrcpy Profiles, App Manager ---
function Take-Screenshot {
    if (-not $script:ActiveSerial) {
        Show-Balloon (T "ShotTitle") (T "NoAdbConnected") ([System.Windows.Forms.ToolTipIcon]::Warning)
        return
    }
    $serial = $script:ActiveSerial
    try {
        $desktop = [Environment]::GetFolderPath("Desktop")
        $stamp = (Get-Date).ToString("yyyy-MM-dd_HH-mm-ss_fff")
        $fileName = "Screenshot_$stamp.png"
        $outFile = Join-Path $desktop $fileName

        $psi = New-Object System.Diagnostics.ProcessStartInfo
        $psi.FileName = $script:AdbPath
        $psi.Arguments = "-s `"$serial`" exec-out screencap -p"
        $psi.RedirectStandardOutput = $true
        $psi.UseShellExecute = $false
        $psi.CreateNoWindow = $true
        $p = [System.Diagnostics.Process]::Start($psi)
        $fs = $null
        $copyOk = $false
        try {
            $fs = [System.IO.File]::Create($outFile)
            # Bounded copy: a phone that hangs during screencap must not freeze the tray forever
            $copyTask = $p.StandardOutput.BaseStream.CopyToAsync($fs)
            $copyOk = (Wait-UiOperation $copyTask 20000) -and -not $copyTask.IsFaulted -and
                      (Wait-UiOperation $p 3000 -Process) -and $p.ExitCode -eq 0
        } finally {
            if (-not $p.HasExited) { try { $p.Kill() } catch { Write-AppLog 'Screenshot' $_ } }
            if ($fs) { $fs.Dispose() }
            $p.Dispose()
        }

        if ($copyOk -and (Get-Item -LiteralPath $outFile).Length -gt 100) {
            $bytes = [System.IO.File]::ReadAllBytes($outFile)
            $ms = New-Object System.IO.MemoryStream(,$bytes)
            $img = $null
            try {
                $img = [Drawing.Image]::FromStream($ms)
                [Windows.Forms.Clipboard]::SetImage($img)
            } finally { if ($img) { $img.Dispose() }; $ms.Dispose() }
            Show-Balloon (T "ShotDoneTitle") (T "ShotDoneBody" @($fileName)) ([System.Windows.Forms.ToolTipIcon]::Info)
        } else {
            Remove-Item -LiteralPath $outFile -Force -ErrorAction SilentlyContinue
            Show-Balloon (T "ShotErrTitle") (T "ShotErrEmpty") ([System.Windows.Forms.ToolTipIcon]::Error)
        }
    } catch {
        Show-Balloon (T "ShotErrTitle") $_.Exception.Message ([System.Windows.Forms.ToolTipIcon]::Error)
    }
}

function Install-Apk {
    if (-not $script:ActiveSerial) {
        Show-Balloon (T "ApkTitle") (T "NoAdbConnected") ([System.Windows.Forms.ToolTipIcon]::Warning)
        return
    }
    $dlg = New-Object System.Windows.Forms.OpenFileDialog
    $dlg.Title = T "ApkDialogTitle"
    $dlg.Filter = T "ApkDialogFilter"
    $dlg.Multiselect = $true
    $files = @()
    try {
        $dlgRes = Invoke-WithPausedTimer { $dlg.ShowDialog() }
        if ($dlgRes -ne [System.Windows.Forms.DialogResult]::OK) { return }
        $files = @($dlg.FileNames)
    } finally {
        $dlg.Dispose()
    }
    # APK, split APK set, APKS / XAPK / APKM containers and AAB (bundletool) - all in the background
    Install-PackageFiles $files
}

function Start-ScrcpyProfile([string]$profile) {
    if (-not $script:ActiveSerial) {
        Show-Balloon "scrcpy" (T "NoAdbConnected") ([System.Windows.Forms.ToolTipIcon]::Warning)
        return
    }
    if (-not (Find-Scrcpy)) { return }
    try {
        $serial = $script:ActiveSerial
        $argsStr = "-s `"$serial`""
        switch ($profile) {
            "screenoff" { $argsStr = "-s `"$serial`" --turn-screen-off --stay-awake" }
            "wifi"      { $argsStr = "-s `"$serial`" -m 1024 -b 2M --max-fps=30" }
            "record"    {
                $desktop   = [Environment]::GetFolderPath("Desktop")
                $safeModel = Get-SafeFileName $script:ActiveModel
                $stamp     = (Get-Date).ToString("yyyy-MM-dd_HH-mm-ss")
                $recFile   = "ScrcpyRec_${safeModel}_${stamp}.mp4"
                $recPath   = Join-Path $desktop $recFile
                $argsStr   = "-s `"$serial`" --record=`"$recPath`""
                Show-Balloon (T "ScrcpyRecStartTitle") (T "ScrcpyRecStartBody" @($recFile)) ([System.Windows.Forms.ToolTipIcon]::Info)
            }
        }
        # Pass ADB env var & scrcpy working dir so tools\scrcpy shares ADB Monitor's adb.exe server cleanly
        $psi = New-Object System.Diagnostics.ProcessStartInfo
        $psi.FileName = $script:ScrcpyPath
        $psi.Arguments = $argsStr
        $psi.WorkingDirectory = Split-Path -Parent $script:ScrcpyPath
        $psi.UseShellExecute = $false
        $psi.CreateNoWindow = $true
        if ($script:AdbPath -and (Test-Path -LiteralPath $script:AdbPath)) {
            $psi.EnvironmentVariables["ADB"] = $script:AdbPath
        }
        $proc = [System.Diagnostics.Process]::Start($psi)
        if ($proc) { $proc.Dispose() }
    } catch {
        Show-Balloon (T "ScrcpyErrTitle") $_.Exception.Message ([System.Windows.Forms.ToolTipIcon]::Error)
    }
}

function Convert-VideoWithFfmpeg {
    if ($script:FfmpegProcess) {
        Show-Balloon (T "ConvTitle") (T "ConvBusyBody") ([System.Windows.Forms.ToolTipIcon]::Info)
        return
    }
    if (-not (Find-Ffmpeg $true)) { return }

    $dlg = New-Object System.Windows.Forms.OpenFileDialog
    $dlg.Title = T "ConvPickTitle"
    $dlg.Filter = T "ConvPickFilter"
    $dlg.InitialDirectory = [Environment]::GetFolderPath("Desktop")
    $srcFile = $null
    try {
        $r = Invoke-WithPausedTimer { $dlg.ShowDialog() }
        if ($r -ne [System.Windows.Forms.DialogResult]::OK) { return }
        $srcFile = $dlg.FileName
    } finally {
        $dlg.Dispose()
    }
    if (-not $srcFile -or -not (Test-Path -LiteralPath $srcFile)) { return }

    $leaf = Split-Path -Leaf $srcFile
    $form = New-Object System.Windows.Forms.Form
    $form.Text = T "ConvTitle"
    $form.Size = New-Object System.Drawing.Size(500, 225)
    $form.StartPosition = [System.Windows.Forms.FormStartPosition]::CenterScreen
    $form.FormBorderStyle = [System.Windows.Forms.FormBorderStyle]::FixedDialog
    $form.MaximizeBox = $false
    $form.MinimizeBox = $false
    $form.TopMost = $true

    $lbl = New-Object System.Windows.Forms.Label
    $lbl.Location = New-Object System.Drawing.Point(14, 14)
    $lbl.Size = New-Object System.Drawing.Size(456, 22)
    $lbl.Text = T "ConvPrompt" @($leaf)
    $form.Controls.Add($lbl)

    $rbMp4 = New-Object System.Windows.Forms.RadioButton
    $rbMp4.Location = New-Object System.Drawing.Point(18, 44)
    $rbMp4.Size = New-Object System.Drawing.Size(450, 24)
    $rbMp4.Text = T "ConvOptMp4"
    $rbMp4.Checked = $true
    $form.Controls.Add($rbMp4)

    $rbGif = New-Object System.Windows.Forms.RadioButton
    $rbGif.Location = New-Object System.Drawing.Point(18, 72)
    $rbGif.Size = New-Object System.Drawing.Size(450, 24)
    $rbGif.Text = T "ConvOptGif"
    $form.Controls.Add($rbGif)

    $rbMp3 = New-Object System.Windows.Forms.RadioButton
    $rbMp3.Location = New-Object System.Drawing.Point(18, 100)
    $rbMp3.Size = New-Object System.Drawing.Size(450, 24)
    $rbMp3.Text = T "ConvOptMp3"
    $form.Controls.Add($rbMp3)

    $btnGo = New-Object System.Windows.Forms.Button
    $btnGo.Text = T "ConvBtnStart"
    $btnGo.Location = New-Object System.Drawing.Point(278, 140)
    $btnGo.Size = New-Object System.Drawing.Size(96, 30)
    $btnGo.DialogResult = [System.Windows.Forms.DialogResult]::OK
    $form.Controls.Add($btnGo)

    $btnCancel = New-Object System.Windows.Forms.Button
    $btnCancel.Text = T "BtnCancel"
    $btnCancel.Location = New-Object System.Drawing.Point(382, 140)
    $btnCancel.Size = New-Object System.Drawing.Size(88, 30)
    $btnCancel.DialogResult = [System.Windows.Forms.DialogResult]::Cancel
    $form.Controls.Add($btnCancel)

    $form.AcceptButton = $btnGo
    $form.CancelButton = $btnCancel

    $mode = $null
    try {
        $dRes = Invoke-WithPausedTimer { $form.ShowDialog() }
        if ($dRes -ne [System.Windows.Forms.DialogResult]::OK) { return }
        if ($rbGif.Checked) { $mode = "gif" }
        elseif ($rbMp3.Checked) { $mode = "mp3" }
        else { $mode = "mp4" }
    } finally {
        $form.Dispose()
    }

    $srcDir  = Split-Path -Parent $srcFile
    $baseNam = [System.IO.Path]::GetFileNameWithoutExtension($srcFile)
    $dstFile = switch ($mode) {
        "gif"   { Join-Path $srcDir "${baseNam}.gif" }
        "mp3"   { Join-Path $srcDir "${baseNam}.mp3" }
        default { Join-Path $srcDir "${baseNam}_compact.mp4" }
    }
    # Never overwrite the source (in-place) nor any other existing user file: pick a free name
    $ext = [System.IO.Path]::GetExtension($dstFile)
    $stem = [System.IO.Path]::GetFileNameWithoutExtension($dstFile)
    $n = 1
    while ((Test-Path -LiteralPath $dstFile) -or ([System.IO.Path]::GetFullPath($dstFile) -ieq [System.IO.Path]::GetFullPath($srcFile))) {
        $dstFile = Join-Path $srcDir "${stem}_$n${ext}"
        $n++
    }

    $ffArgs = switch ($mode) {
        "gif" {
            "-nostdin -y -i `"$srcFile`" -vf `"fps=12,scale=480:-1:flags=lanczos,split[s0][s1];[s0]palettegen[p];[s1][p]paletteuse`" `"$dstFile`""
        }
        "mp3" {
            "-nostdin -y -i `"$srcFile`" -vn -c:a libmp3lame -b:a 192k `"$dstFile`""
        }
        default {
            "-nostdin -y -i `"$srcFile`" -vf `"scale='if(gte(iw,ih),-2,trunc(min(720,iw)/2)*2)':'if(gte(iw,ih),trunc(min(720,ih)/2)*2,-2)'`" -pix_fmt yuv420p -c:v libx264 -crf 26 -preset fast -c:a aac -b:a 128k -movflags +faststart `"$dstFile`""
        }
    }

    try {
        $stamp = (Get-Date).ToString("yyyy-MM-dd_HH-mm-ss")
        $ffOut = Join-Path $env:TEMP "adb_monitor_ffmpeg_${stamp}.out"
        $ffErr = Join-Path $env:TEMP "adb_monitor_ffmpeg_${stamp}.err"
        $ffDir = Split-Path -Parent $script:FfmpegPath

        $p = Start-Process -FilePath $script:FfmpegPath -ArgumentList $ffArgs -WorkingDirectory $ffDir -RedirectStandardOutput $ffOut -RedirectStandardError $ffErr -WindowStyle Hidden -PassThru
        if ($p) { try { $null = $p.Handle } catch {} }

        $script:FfmpegProcess = $p
        $script:FfmpegSrcFile = $srcFile
        $script:FfmpegDstFile = $dstFile
        $script:FfmpegOutFile = $ffOut
        $script:FfmpegErrFile = $ffErr

        $itemConvertVideo.Text    = T "MenuConvertVideoBusy"
        $itemConvertVideo.Enabled = $false
        Show-Balloon (T "ConvTitle") (T "ConvWorking" @($leaf)) ([System.Windows.Forms.ToolTipIcon]::Info)
    } catch {
        Show-Balloon (T "ConvErrTitle") (T "ConvErrMsg" @($_.Exception.Message)) ([System.Windows.Forms.ToolTipIcon]::Error)
    }
}

function Open-ToolsFolder {
    try {
        $dir = Join-Path $PSScriptRoot "tools"
        if (-not (Test-Path -LiteralPath $dir)) { New-Item -ItemType Directory -Path $dir -Force | Out-Null }
        Start-Process "explorer.exe" -ArgumentList "`"$dir`""
    } catch {
        Show-Balloon (T "ToolsDirErrTitle") $_.Exception.Message ([System.Windows.Forms.ToolTipIcon]::Error)
    }
}

function Show-DeviceInfoDialog {
    if (-not $script:ActiveSerial) {
        Show-Balloon (T "DevInfoTitle") (T "NoAdbConnected") ([System.Windows.Forms.ToolTipIcon]::Warning)
        return
    }
    $serial = $script:ActiveSerial
    Show-Balloon (T "DevInfoTitle") (T "DevInfoFetching") ([System.Windows.Forms.ToolTipIcon]::Info)


    $hdr  = Get-DeviceLogHeader $serial (T "DevInfoTitle")
    $infoCmd = 'echo ===IP===; ip route 2>/dev/null; echo ===WLAN===; ip -f inet addr show wlan0 2>/dev/null; echo ===SIZE===; wm size 2>/dev/null; echo ===DENS===; wm density 2>/dev/null; echo ===DF===; df -h /data /storage/emulated /storage/*-* 2>/dev/null'
    $res  = Invoke-AdbUtf8 "-s `"$serial`" shell `"$infoCmd`"" 6000
    $raw  = if ($res.Output) { $res.Output } else { "" }

    $ipVal = "-"
    if ($raw -match '(?s)===WLAN===\r?\n(.*?)===SIZE===') {
        if ($matches[1] -match 'inet\s+(\d+\.\d+\.\d+\.\d+)/') { $ipVal = $matches[1] }
    }
    if ($ipVal -eq "-" -and $raw -match '(?s)===IP===\r?\n(.*?)===WLAN===') {
        if ($matches[1] -match '(?m)dev\s+(wlan|swlan|wifi)\S*.*?src\s+(\d+\.\d+\.\d+\.\d+)') { $ipVal = $matches[2] }
    }

    $sizeVal = "-"
    if ($raw -match '(?s)===SIZE===\r?\n(.*?)===DENS===') {
        $sLines = @($matches[1] -split "`r?`n" | ForEach-Object { $_.Trim() } | Where-Object { $_ })
        if ($sLines.Count -gt 0) { $sizeVal = $sLines[$sLines.Count - 1] }
    }

    $densVal = "-"
    if ($raw -match '(?s)===DENS===\r?\n(.*?)===DF===') {
        $dLines = @($matches[1] -split "`r?`n" | ForEach-Object { $_.Trim() } | Where-Object { $_ })
        if ($dLines.Count -gt 0) { $densVal = $dLines[$dLines.Count - 1] }
    }

    $dfText = "-"
    if ($raw -match '(?s)===DF===\r?\n(.*)$') {
        $seenDf = New-Object 'System.Collections.Generic.HashSet[string]'
        $uniqDf = New-Object System.Collections.Generic.List[string]
        foreach ($ln in ($matches[1] -split "`r?`n")) {
            $t = $ln.TrimEnd()
            if ($t -and $seenDf.Add($t)) { $uniqDf.Add($t) }
        }
        if ($uniqDf.Count -gt 0) { $dfText = ($uniqDf -join "`r`n") }
    }

    $batNow = Get-BatteryTelemetry $serial
    $batStr = if ($batNow) { $batNow.DetailText } else { T "BatNoData" }
    $stBr   = Get-PrivilegeBridgeStatus $serial
    Update-BridgeMenuStatus $stBr

    if ($null -eq $script:DeviceCaps -or $script:DeviceCaps.Serial -ne $serial) {
        $cNow = Get-DeviceCapabilities $serial
        Update-CapabilitiesMenu $cNow
    }
    $rootStr = Get-RootStatusLabel $script:DeviceCaps
    $fullText = $hdr +
        "$(T 'DevInfoRoot') : $rootStr`r`n" +
        "$(T 'DevInfoWifiIp') : $ipVal`r`n" +
        "$(T 'DevInfoScreen') : $sizeVal | $densVal`r`n" +
        "$(T 'DevInfoBattery') : $batStr`r`n" +
        "$(T 'DevInfoBridge') : $($script:BridgeStatusText)`r`n`r`n" +
        "--- $(T 'DevInfoStorage') ---`r`n" +
        "$dfText`r`n"

    $form = New-Object System.Windows.Forms.Form
    $form.Text = "$(T 'DevInfoTitle') — $($script:ActiveModel)"
    $form.Size = New-Object System.Drawing.Size(680, 490)
    $form.StartPosition = [System.Windows.Forms.FormStartPosition]::CenterScreen
    $form.TopMost = $true

    $tb = New-Object System.Windows.Forms.TextBox
    $tb.Multiline = $true
    $tb.ReadOnly = $true
    $tb.ScrollBars = [System.Windows.Forms.ScrollBars]::Both
    $tb.WordWrap = $false
    $tb.Font = New-Object System.Drawing.Font("Consolas", 9.5)
    $tb.Location = New-Object System.Drawing.Point(12, 12)
    $tb.Size = New-Object System.Drawing.Size(640, 390)
    $tb.Anchor = "Top,Bottom,Left,Right"
    $tb.Text = $fullText
    $form.Controls.Add($tb)

    $btnCopy = New-Object System.Windows.Forms.Button
    $btnCopy.Text = T "BtnCopy"
    $btnCopy.Location = New-Object System.Drawing.Point(406, 412)
    $btnCopy.Size = New-Object System.Drawing.Size(150, 30)
    $btnCopy.Anchor = "Bottom,Right"
    $btnCopy.Add_Click({
        [System.Windows.Forms.Clipboard]::SetText($tb.Text)
        Show-Balloon (T "CopiedTitle") (T "CopiedBody") ([System.Windows.Forms.ToolTipIcon]::Info)
    })
    $form.Controls.Add($btnCopy)

    $btnClose = New-Object System.Windows.Forms.Button
    $btnClose.Text = T "BtnClose"
    $btnClose.Location = New-Object System.Drawing.Point(562, 412)
    $btnClose.Size = New-Object System.Drawing.Size(90, 30)
    $btnClose.Anchor = "Bottom,Right"
    $btnClose.Add_Click({ $form.Close() })
    $form.Controls.Add($btnClose)

    $form.CancelButton = $btnClose
    $wasRunning = ($null -ne $timer -and $timer.Enabled)
    if ($wasRunning) { $timer.Stop() }
    try {
        [void]$form.ShowDialog()
    } finally {
        $form.Dispose()
        if ($wasRunning) { $timer.Start() }
    }
}

function Export-PackageApk([string]$serial, [string]$pkg) {
    if (-not $serial -or -not $pkg) { return $false }
    $pathsOut = Invoke-Adb "-s `"$serial`" shell pm path $pkg" 6000
    $apkPaths = @()
    foreach ($ln in ($pathsOut -split "`r?`n")) {
        $t = $ln.Trim()
        if ($t -match '^package:(.+\.apk)$') { $apkPaths += $matches[1].Trim() }
    }
    if ($apkPaths.Count -eq 0) {
        Show-Balloon (T "AppMgrBtnPull") (T "AppMgrPullFail" @($pkg)) ([System.Windows.Forms.ToolTipIcon]::Error)
        return $false
    }

    $desktop = [Environment]::GetFolderPath("Desktop")
    $apkDir  = Join-Path $desktop (T "ApkFolderName")
    if (-not (Test-Path -LiteralPath $apkDir)) { New-Item -ItemType Directory -Path $apkDir -Force | Out-Null }

    $safePkg = Get-SafeFileName $pkg
    $stamp   = (Get-Date).ToString("yyyy-MM-dd_HH-mm-ss")
    $targets = @()
    $subDir  = $null
    if ($apkPaths.Count -eq 1) {
        $targets += (Join-Path $apkDir "${safePkg}_${stamp}.apk")
    } else {
        # Split APKs -> save all APKs into dedicated subfolder
        $subDir = Join-Path $apkDir "${safePkg}_${stamp}"
        New-Item -ItemType Directory -Path $subDir -Force | Out-Null
        foreach ($rp in $apkPaths) { $targets += (Join-Path $subDir ($rp.Substring($rp.LastIndexOf('/') + 1))) }
    }
    $argList = @()
    for ($i = 0; $i -lt $apkPaths.Count; $i++) {
        $argList += "-s `"$serial`" pull `"$($apkPaths[$i])`" `"$($targets[$i])`""
    }
    try {
        Start-AdbChain "apkpull" $argList @{ Pkg = $pkg; SafePkg = $safePkg; Targets = $targets; SubDir = $subDir } | Out-Null
        Show-Balloon (T "AppMgrBtnPull") (T "AppMgrPulling" @($pkg)) ([System.Windows.Forms.ToolTipIcon]::Info)
        return $true
    } catch {
        Show-Balloon (T "AppMgrBtnPull") (T "AppMgrPullFail" @($pkg)) ([System.Windows.Forms.ToolTipIcon]::Error)
        return $false
    }
}

function Show-AppManagerDialog([int]$initialCategory = 0) {
    if (-not $script:ActiveSerial) {
        Show-Balloon (T "AppMgrTitle") (T "NoAdbConnected") ([System.Windows.Forms.ToolTipIcon]::Warning)
        return
    }
    $serial = $script:ActiveSerial

    $form = New-Object System.Windows.Forms.Form
    $form.Text = "$(T 'AppMgrTitle') — $($script:ActiveModel) [$serial, user 0]"
    $form.Font = [Drawing.SystemFonts]::MessageBoxFont
    $form.AutoScaleMode = 'Dpi'
    $form.ClientSize = [Drawing.Size]::new(740,540)
    $form.MinimumSize = [Drawing.Size]::new(480,430)
    $form.Padding = [Windows.Forms.Padding]::new(10)
    $form.StartPosition = [System.Windows.Forms.FormStartPosition]::CenterScreen
    $form.TopMost = $false

    $cmbCat = New-Object System.Windows.Forms.ComboBox
    $cmbCat.DropDownStyle = [System.Windows.Forms.ComboBoxStyle]::DropDownList
    $cmbCat.Items.AddRange(@(
        (T "AppMgrCatUser"),
        (T "AppMgrCatSystem"),
        (T "AppMgrCatDisabled"),
        (T "AppMgrCatAll"),
        (T "AppMgrCatUninstalled")
    ))
    $cmbCat.SelectedIndex = $initialCategory

    $lblFilter = New-Object System.Windows.Forms.Label
    $lblFilter.Text = T "AppMgrFilterLbl"

    $tbFilter = New-Object System.Windows.Forms.TextBox

    $btnRefresh = New-Object System.Windows.Forms.Button
    $btnRefresh.Text = T "BtnRefresh"

    $listBox = New-Object System.Windows.Forms.ListBox
    $listBox.Font = New-Object System.Drawing.Font("Consolas", 9.5)

    $lblCount = New-Object System.Windows.Forms.Label

    # UAD description + risk rating of the selected package
    $lblUad = New-Object System.Windows.Forms.Label

    # Row 1 of action buttons
    $btnPull = New-Object System.Windows.Forms.Button
    $btnPull.Text = T "AppMgrBtnPull"

    $btnForceStop = New-Object System.Windows.Forms.Button
    $btnForceStop.Text = T "AppMgrBtnForceStop"

    $btnClear = New-Object System.Windows.Forms.Button
    $btnClear.Text = T "AppMgrBtnClear"

    $btnClose = New-Object System.Windows.Forms.Button
    $btnClose.Text = T "BtnClose"
    $btnClose.Add_Click({ $form.Close() })

    # Row 2 of action buttons (Debloat / Restore)
    $btnDisable = New-Object System.Windows.Forms.Button
    $btnDisable.Text = T "AppMgrBtnDisable"

    $btnUninstall = New-Object System.Windows.Forms.Button
    $btnUninstall.Text = T "AppMgrBtnUninstall"

    $btnRestore = New-Object System.Windows.Forms.Button
    $btnRestore.Text = T "AppMgrBtnRestore"

    # Row 3: permissions, Doze whitelist, per-app logcat, UAD list
    $btnPerms = New-Object System.Windows.Forms.Button
    $btnPerms.Text = T "AppMgrBtnPerms"

    $btnDoze = New-Object System.Windows.Forms.Button
    $btnDoze.Text = T "AppMgrBtnDoze"

    $btnAppLog = New-Object System.Windows.Forms.Button
    $btnAppLog.Text = T "AppMgrBtnAppLog"

    $btnUad = New-Object System.Windows.Forms.Button
    $btnUad.Text = T "AppMgrBtnUad"

    $layout = [Windows.Forms.TableLayoutPanel]::new()
    $layout.Dock = 'Fill'
    $layout.ColumnCount = 1
    $layout.RowCount = 5
    [void]$layout.ColumnStyles.Add([Windows.Forms.ColumnStyle]::new('Percent',100))
    foreach ($row in 0..4) {
        $style = [Windows.Forms.RowStyle]::new('AutoSize')
        if ($row -eq 1) { $style.SizeType = 'Percent'; $style.Height = 100 }
        [void]$layout.RowStyles.Add($style)
    }
    $filters = [Windows.Forms.FlowLayoutPanel]::new()
    $actions = [Windows.Forms.FlowLayoutPanel]::new()
    foreach ($panel in $filters,$actions) {
        $panel.AutoSize = $true
        $panel.AutoSizeMode = 'GrowAndShrink'
        $panel.Dock = 'Fill'
    }
    $cmbCat.Width = 228
    $tbFilter.Width = 180
    $tbFilter.AccessibleName = $lblFilter.Text
    $cmbCat.AccessibleName = T 'AppMgrTitle'
    $listBox.AccessibleName = T 'AppMgrTitle'
    $listBox.IntegralHeight = $false
    $listBox.Dock = 'Fill'
    $listBox.HorizontalScrollbar = $true
    $lblFilter.AutoSize = $true
    $lblFilter.Anchor = 'Left'
    $lblCount.AutoSize = $true
    $lblUad.Dock = 'Fill'
    $lblUad.Height = $form.Font.Height * 3
    $lblUad.AutoEllipsis = $true
    $buttons = @($btnPull,$btnPerms,$btnAppLog,$btnDoze,$btnUad,$btnRestore,$btnForceStop,$btnDisable,$btnClear,$btnUninstall,$btnClose)
    foreach ($button in @($btnRefresh) + $buttons) {
        $button.AutoSize = $true
        $button.MinimumSize = [Drawing.Size]::new(90,30)
        $button.Padding = [Windows.Forms.Padding]::new(5,1,5,1)
    }
    $filters.Controls.AddRange(@($cmbCat,$lblFilter,$tbFilter,$btnRefresh))
    $actions.Controls.AddRange($buttons)
    $layout.Controls.AddRange(@($filters,$listBox,$lblCount,$lblUad,$actions))
    $form.Controls.Add($layout)
    $form.KeyPreview = $true
    $form.Add_KeyDown({
        if ($_.Control -and $_.KeyCode -eq 'F') {
            [void]$tbFilter.Focus()
            $tbFilter.SelectAll()
            $_.SuppressKeyPress = $true
        }
    })
    $script:AppMgrAllPkgs = @()
    [void](Import-UadList)

    $applyFilter = {
        $q = $tbFilter.Text.Trim()
        $listBox.BeginUpdate()
        $listBox.Items.Clear()
        $filtered = if ($q) {
            $script:AppMgrAllPkgs | Where-Object { $_.IndexOf($q, [System.StringComparison]::OrdinalIgnoreCase) -ge 0 }
        } else {
            $script:AppMgrAllPkgs
        }
        foreach ($p in $filtered) { [void]$listBox.Items.Add($p) }
        $listBox.EndUpdate()
        $lblCount.Text = T "AppMgrCountFmt" @($listBox.Items.Count)
        $canInstExist = ($null -eq $script:DeviceCaps -or $script:DeviceCaps.Sdk -eq 0 -or $script:DeviceCaps.CanRestoreExisting)
        if ($cmbCat.SelectedIndex -eq 4 -and -not $canInstExist) {
            $btnRestore.Enabled = $false
            $btnRestore.Text    = "$(T 'AppMgrBtnRestore') [$(T 'CapTagAndroid8')]"
        } else {
            $btnRestore.Enabled = $true
            $btnRestore.Text    = T "AppMgrBtnRestore"
        }
    }

    $loadPackages = {
        $form.Cursor = [System.Windows.Forms.Cursors]::WaitCursor

        try {
            $idx = $cmbCat.SelectedIndex
            $pkgs = @()
            if ($idx -eq 4) {
                # Uninstalled for user 0 = (pm list packages -u) minus (pm list packages)
                $allU = Invoke-Adb "-s `"$serial`" shell pm list packages --user 0 -u" 10000
                $inst = Invoke-Adb "-s `"$serial`" shell pm list packages --user 0" 10000
                $instSet = New-Object 'System.Collections.Generic.HashSet[string]'
                foreach ($ln in ($inst -split "`r?`n")) {
                    if ($ln.Trim() -match '^package:(\S+)$') { [void]$instSet.Add($matches[1]) }
                }
                foreach ($ln in ($allU -split "`r?`n")) {
                    if ($ln.Trim() -match '^package:(\S+)$') {
                        if (-not $instSet.Contains($matches[1])) { $pkgs += $matches[1] }
                    }
                }
            } else {
                $flag = switch ($idx) {
                    0 { "-3" }
                    1 { "-s" }
                    2 { "-d" }
                    default { "" }
                }
                $out = Invoke-Adb "-s `"$serial`" shell pm list packages --user 0 $flag" 10000
                foreach ($ln in ($out -split "`r?`n")) {
                    if ($ln.Trim() -match '^package:(\S+)$') { $pkgs += $matches[1] }
                }
            }
            $script:AppMgrAllPkgs = ($pkgs | Sort-Object -Unique)
            & $applyFilter
        } finally {
            $form.Cursor = [System.Windows.Forms.Cursors]::Default
        }
    }

    $getSelectedPkg = {
        if ($listBox.SelectedItem) { return [string]$listBox.SelectedItem }
        [System.Windows.Forms.MessageBox]::Show((T "AppMgrSelectOne"), (T "AppMgrTitle"), [System.Windows.Forms.MessageBoxButtons]::OK, [System.Windows.Forms.MessageBoxIcon]::Information) | Out-Null
        return $null
    }

    $cmbCat.Add_SelectedIndexChanged($loadPackages)
    $btnRefresh.Add_Click($loadPackages)
    $tbFilter.Add_TextChanged($applyFilter)
    $listBox.Add_SelectedIndexChanged({
        if ($listBox.SelectedItem) {
            try { $lblUad.Text = Get-PackageInfoLine ([string]$listBox.SelectedItem) } catch { $lblUad.Text = "" }
        } else { $lblUad.Text = "" }
    })

    $btnPerms.Add_Click({
        $pkg = & $getSelectedPkg
        if (-not $pkg -or -not (Test-ProfileTarget $serial)) { return }
        Show-AppPermissionsDialog $serial $pkg
    })
    $btnDoze.Add_Click({
        $pkg = & $getSelectedPkg
        if (-not $pkg -or -not (Test-ProfileTarget $serial)) { return }
        Switch-DozeWhitelist $serial $pkg
    })
    $btnAppLog.Add_Click({
        $pkg = & $getSelectedPkg
        if (-not $pkg) { return }
        Save-AppLogcat $serial $pkg
    })
    $btnUad.Add_Click({
        $form.Cursor = [System.Windows.Forms.Cursors]::WaitCursor
        try { Update-UadList } finally { $form.Cursor = [System.Windows.Forms.Cursors]::Default }
        if ($listBox.SelectedItem) { $lblUad.Text = Get-PackageInfoLine ([string]$listBox.SelectedItem) }
    })

    $btnPull.Add_Click({
        $pkg = & $getSelectedPkg
        if (-not $pkg) { return }
        Export-PackageApk $serial $pkg | Out-Null
    })

    $btnForceStop.Add_Click({
        $pkg = & $getSelectedPkg
        if (-not $pkg) { return }
        if (-not (Test-ProfileTarget $serial)) { return }
        $r = Invoke-AdbUtf8 "-s `"$serial`" shell am force-stop --user 0 $pkg" 5000
        Show-CommandResult (Test-AdbSuccess $r) (T 'AppMgrTitle') (T 'AppMgrActionOk' @('Force-Stop',$pkg))
    })

    $btnClear.Add_Click({
        $pkg = & $getSelectedPkg
        if (-not $pkg) { return }
        if (-not (Confirm-PackageRisk $pkg "pm clear")) { return }
        $question = T 'AppMgrConfirmClear' @($pkg)
        if (-not (Confirm-SafeAction "$($form.Text)`r`n$question") -or -not (Test-ProfileTarget $serial)) { return }
        $r = Invoke-Adb "-s `"$serial`" shell pm clear --user 0 $pkg" 8000 $true
        if ($r -match '^Success\b') {
            Show-Balloon (T "AppMgrTitle") (T "AppMgrActionOk" @("pm clear", $pkg)) ([System.Windows.Forms.ToolTipIcon]::Info)
        } else {
            Show-Balloon (T "AppMgrTitle") (T "AppMgrActionFail" @("pm clear", $r)) ([System.Windows.Forms.ToolTipIcon]::Warning)
        }
    })

    $btnDisable.Add_Click({
        $pkg = & $getSelectedPkg
        if (-not $pkg) { return }
        if (-not (Confirm-PackageRisk $pkg "disable")) { return }
        $question = T 'AppMgrConfirmDisable' @($pkg)
        if (-not (Confirm-SafeAction "$($form.Text)`r`n$question") -or -not (Test-ProfileTarget $serial)) { return }
        $r = Invoke-Adb "-s `"$serial`" shell pm disable-user --user 0 $pkg" 8000 $true
        if ($r -notmatch '^ERROR' -and $r -match 'new state:\s*disabled') {
            Show-Balloon (T "AppMgrTitle") (T "AppMgrActionOk" @("disable", $pkg)) ([System.Windows.Forms.ToolTipIcon]::Info)
            & $loadPackages
        } else {
            Show-Balloon (T "AppMgrTitle") (T "AppMgrActionFail" @("disable", $r)) ([System.Windows.Forms.ToolTipIcon]::Warning)
        }
    })

    $btnUninstall.Add_Click({
        $pkg = & $getSelectedPkg
        if (-not $pkg) { return }
        if (-not (Confirm-PackageRisk $pkg "uninstall")) { return }
        $question = T 'AppMgrConfirmUninstall' @($pkg)
        if (-not (Confirm-SafeAction "$($form.Text)`r`n$question") -or -not (Test-ProfileTarget $serial)) { return }
        $r = Invoke-Adb "-s `"$serial`" shell pm uninstall -k --user 0 $pkg" 10000 $true
        if ($r -match '^Success\b') {
            Show-Balloon (T "AppMgrTitle") (T "AppMgrActionOk" @("uninstall", $pkg)) ([System.Windows.Forms.ToolTipIcon]::Info)
            & $loadPackages
        } else {
            Show-Balloon (T "AppMgrTitle") (T "AppMgrActionFail" @("uninstall", $r)) ([System.Windows.Forms.ToolTipIcon]::Warning)
        }
    })

    $btnRestore.Add_Click({
        $pkg = & $getSelectedPkg
        if (-not $pkg) { return }
        $canInstExist = ($null -eq $script:DeviceCaps -or $script:DeviceCaps.Sdk -eq 0 -or $script:DeviceCaps.CanRestoreExisting)
        if ($cmbCat.SelectedIndex -eq 4 -and -not $canInstExist) {
            [System.Windows.Forms.MessageBox]::Show((T "AppMgrRestoreAndroid8"), (T "AppMgrTitle"), [System.Windows.Forms.MessageBoxButtons]::OK, [System.Windows.Forms.MessageBoxIcon]::Information) | Out-Null
            return
        }
        if (-not (Test-ProfileTarget $serial)) { return }
        $r1 = if ($canInstExist) { Invoke-Adb "-s `"$serial`" shell cmd package install-existing --user 0 $pkg" 8000 $true } else { "" }
        $r2 = Invoke-Adb "-s `"$serial`" shell pm enable --user 0 $pkg" 8000 $true
        if ($r2 -match 'new state:\s*enabled') {
            Show-Balloon (T "AppMgrTitle") (T "AppMgrActionOk" @("restore/enable", $pkg)) ([System.Windows.Forms.ToolTipIcon]::Info)
            & $loadPackages
        } else {
            Show-Balloon (T "AppMgrTitle") (T "AppMgrActionFail" @("restore", "$r1 $r2")) ([System.Windows.Forms.ToolTipIcon]::Warning)
        }
    })

    $form.CancelButton = $btnClose
    $form.Add_Shown($loadPackages)
    $wasRunning = ($null -ne $timer -and $timer.Enabled)
    if ($wasRunning) { $timer.Stop() }
    try {
        [void]$form.ShowDialog()
    } finally {
        $form.Dispose()
        if ($wasRunning) { $timer.Start() }
    }
}

function Clear-PhoneAppCaches {
    if (-not $script:ActiveSerial) {
        Show-Balloon (T "TrimCacheTitle") (T "NoAdbConnected") ([System.Windows.Forms.ToolTipIcon]::Warning)
        return
    }
    Show-Balloon (T "TrimCacheTitle") (T "TrimCacheRunning") ([System.Windows.Forms.ToolTipIcon]::Info)

    $res = Invoke-Adb "-s `"$($script:ActiveSerial)`" shell pm trim-caches 999999999999" 20000 $true
    if ($res -match 'Exception|Error|Permission denied|TIMEOUT|ERROR') {
        Show-Balloon (T "TrimCacheTitle") (T "TrimCacheErr" @($res)) ([System.Windows.Forms.ToolTipIcon]::Warning)
    } else {
        Show-Balloon (T "TrimCacheTitle") (T "TrimCacheDone") ([System.Windows.Forms.ToolTipIcon]::Info)
    }
}

function Stop-ForegroundApp {
    if (-not $script:ActiveSerial) {
        Show-Balloon (T "FgStopTitle") (T "NoAdbConnected") ([System.Windows.Forms.ToolTipIcon]::Warning)
        return
    }
    $serial = $script:ActiveSerial
    $sh = 'dumpsys window 2>/dev/null | grep -E ''mCurrentFocus|mFocusedApp'' | head -n 4; dumpsys activity activities 2>/dev/null | grep -E ''mResumedActivity|topResumedActivity'' | head -n 2'
    $out = Invoke-Adb "-s `"$serial`" shell `"$sh`"" 5000
    $pkg = $null
    if ($out -match '([a-zA-Z0-9_]+\.[a-zA-Z0-9_.]+)/[a-zA-Z0-9_.$]+') {
        $pkg = $matches[1]
    }
    if (-not $pkg) {
        Show-Balloon (T "FgStopTitle") (T "FgStopNotFound") ([System.Windows.Forms.ToolTipIcon]::Warning)
        return
    }
    $ans = Invoke-WithPausedTimer { [System.Windows.Forms.MessageBox]::Show((T "FgStopConfirm" @($pkg)), (T "FgStopTitle"), [System.Windows.Forms.MessageBoxButtons]::YesNo, [System.Windows.Forms.MessageBoxIcon]::Question) }
    if ($ans -eq [System.Windows.Forms.DialogResult]::Yes) {
        Invoke-Adb "-s `"$serial`" shell am force-stop $pkg" 5000 | Out-Null
        Show-Balloon (T "FgStopTitle") (T "FgStopDone" @($pkg)) ([System.Windows.Forms.ToolTipIcon]::Info)
    }
}

# --- GitHub Update Checker ---
function Edit-GitHubRepo {
    $val = Show-CommandInputDialog (T "UpdRepoDialogTitle") (T "UpdRepoDialogHint") $script:GitHubRepo
    if ($null -eq $val) { return $false }
    $val = ($val -replace '^https?://github\.com/', '' -replace '\.git$', '').Trim('/')
    if ($val) {
        $script:GitHubRepo = $val
        Save-MonitorConfig
        if (-not $script:ConfigSaved) { return $false }
        Show-Balloon (T "UpdTitle") (T "UpdRepoSaved" @($val)) ([System.Windows.Forms.ToolTipIcon]::Info)
    } else {
        $script:GitHubRepo = $script:DefaultGitHubRepo
        Save-MonitorConfig
        if (-not $script:ConfigSaved) { return $false }
        Show-Balloon (T "UpdTitle") (T "UpdRepoCleared" @($script:DefaultGitHubRepo)) ([System.Windows.Forms.ToolTipIcon]::Info)
    }
    return $true
}

function Close-AppCleanly {
    if ($script:ExitRequested) { return }
    if ($script:BgTasks.Count -or $script:PendingDrops.Count -or $script:ScreenRecProcess -or $script:BugreportProcess -or $script:FfmpegProcess) {
        Show-Balloon 'ADB Monitor' (T 'BusyJobs') ([Windows.Forms.ToolTipIcon]::Warning)
        return
    }
    $script:ExitRequested = $true
    if ($timer) { try { $timer.Stop() } catch {} }
    if ($script:BgTimer) { try { $script:BgTimer.Stop() } catch {} }
    foreach ($serial in @($script:Recovery.Keys)) {
        if (-not (Resume-TrackedCharging $serial)) {
            Write-AppLog 'Charging recovery pending'
            [void][Windows.Forms.MessageBox]::Show("[$serial] $(T 'RestorePending')", 'ADB Monitor')
        }
    }
    try { Stop-DeviceTracker } catch {}
    try { Stop-CrashWatcher } catch {}
    try { Stop-ScrcpyRecording } catch {}
    try { Stop-Gnirehtet $false } catch {}
    if ($script:OtgProcess) {
        try { if (-not $script:OtgProcess.HasExited) { $script:OtgProcess.Kill() } } catch {}
        $script:OtgProcess = $null
    }
    if ($script:DropForm) { try { $script:DropForm.Close(); $script:DropForm.Dispose() } catch {}; $script:DropForm = $null }
    if ($script:LogcatProcess) { Stop-LiveLogcat $true }
    if ($script:ScreenRecProcess) { Stop-ScreenRecord $true $true }
    try { Stop-AllBackgroundAdbTasks } catch { Write-AppLog 'Stop background jobs' $_ }
    if ($script:BugreportProcess) {
        try { if (-not $script:BugreportProcess.HasExited) { $script:BugreportProcess.Kill() } } catch {}
        try { $script:BugreportProcess.Dispose() } catch {}
        $script:BugreportProcess = $null
        if ($script:BugreportOutFile -and (Test-Path -LiteralPath $script:BugreportOutFile)) { Remove-Item -LiteralPath $script:BugreportOutFile -Force -ErrorAction SilentlyContinue }
        if ($script:BugreportErrFile -and (Test-Path -LiteralPath $script:BugreportErrFile)) { Remove-Item -LiteralPath $script:BugreportErrFile -Force -ErrorAction SilentlyContinue }
    }
    if ($script:FfmpegProcess) {
        try { if (-not $script:FfmpegProcess.HasExited) { $script:FfmpegProcess.Kill() } } catch {}
        try { $script:FfmpegProcess.Dispose() } catch {}
        $script:FfmpegProcess = $null
        if ($script:FfmpegOutFile -and (Test-Path -LiteralPath $script:FfmpegOutFile)) { Remove-Item -LiteralPath $script:FfmpegOutFile -Force -ErrorAction SilentlyContinue }
        if ($script:FfmpegErrFile -and (Test-Path -LiteralPath $script:FfmpegErrFile)) { Remove-Item -LiteralPath $script:FfmpegErrFile -Force -ErrorAction SilentlyContinue }
    }
    if ($notify) {
        try { $notify.Visible = $false; $notify.Dispose() } catch {}
    }
    if ($menu) { try { $menu.Dispose() } catch {} }
    foreach ($ic in @($iconConnected, $iconDisconnected, $iconUsbNoAdb, $iconWarning)) {
        if ($ic) { try { $ic.Dispose() } catch {} }
    }
    [System.Windows.Forms.Application]::Exit()
}

function Test-UpdateBusy {
    return ($script:BgTasks.Count -or $script:PendingDrops.Count -or $script:Recovery.Count -or $script:RecoveryBlocked -or
        $script:ScreenRecProcess -or $script:LogcatProcess -or $script:ScrcpyRecProcess -or $script:BugreportProcess -or $script:FfmpegProcess)
}

function Test-UpdateScript([string]$path,[string]$version) {
    $parseErrors = $null
    $ast = [Management.Automation.Language.Parser]::ParseFile($path,[ref]$null,[ref]$parseErrors)
    if ($parseErrors.Count -or -not $ast.ParamBlock.Parameters.Where({ $_.Name.VariablePath.UserPath -eq 'UpdateReady' })) { return $false }
    return ($ast.Extent.Text -match ('(?m)^\s*\$script:AppVersion\s*=\s*"' + [regex]::Escape($version) + '"\s*$'))
}

function Invoke-SelfUpdate([string]$downloadUrl, [string]$assetName, [string]$newVersion, [string]$fallbackHtmlUrl, [string]$expectedSha256 = "") {
    if ($script:SelfUpdateRunning) { return }
    if (Test-UpdateBusy) {
        Show-Balloon (T "UpdTitle") (T "BgBusyUpdate") ([System.Windows.Forms.ToolTipIcon]::Warning)
        return
    }
    $wasRunning = ($null -ne $timer -and $timer.Enabled)
    if ($wasRunning) { $timer.Stop() }

    $updRoot = Join-Path $env:TEMP ("ADBMonitor_Update_" + [guid]::NewGuid().ToString('N'))
    $script:SelfUpdateRunning = $true
    try {
        if ($expectedSha256 -notmatch '^[0-9a-f]{64}$' -or $assetName -ne [IO.Path]::GetFileName($assetName) -or
            $downloadUrl -notmatch '^https://github\.com/') { throw (T 'UpdInvalidFile') }
        New-Item -ItemType Directory -Path $updRoot -Force | Out-Null

        Show-Balloon (T "UpdTitle") (T "UpdDownloading" @($newVersion, $assetName)) ([System.Windows.Forms.ToolTipIcon]::Info)


        $dlPath = Join-Path $updRoot $assetName
        [Net.ServicePointManager]::SecurityProtocol = [Net.SecurityProtocolType]::Tls12
        $wc = New-Object System.Net.WebClient
        $wc.Headers.Add("User-Agent", "ADB-Monitor/$($script:AppVersion)")
        try {
            $dlTask = $wc.DownloadFileTaskAsync($downloadUrl, $dlPath)
            if (-not (Wait-UiOperation $dlTask 600000)) { $wc.CancelAsync(); throw (T 'UpdInvalidFile') }
            if ($dlTask.IsFaulted) { throw $dlTask.Exception.GetBaseException() }
            if ($dlTask.IsCanceled) { throw (T "UpdInvalidFile") }
        } finally {
            $wc.Dispose()
        }

        if (-not (Test-Path -LiteralPath $dlPath) -or ((Get-Item -LiteralPath $dlPath).Length -lt 4096)) {
            throw (T "UpdInvalidFile")
        }

        # Integrity: the downloaded asset must match the SHA-256 published with the release
        if ($expectedSha256) {
            $actual = (Get-FileHash -LiteralPath $dlPath -Algorithm SHA256).Hash.ToLowerInvariant()
            if ($actual -ne $expectedSha256.ToLowerInvariant()) {
                Remove-Item -LiteralPath $dlPath -Force -ErrorAction SilentlyContinue
                Write-AppLog "Update hash mismatch: expected $expectedSha256, got $actual"
                throw (T "UpdHashMismatch")
            }
        }

        $stageDir = Join-Path $updRoot "staged"
        New-Item -ItemType Directory -Path $stageDir -Force | Out-Null
        $stagedScript = $null

        if ($assetName -match '(?i)\.zip$') {
            Show-Balloon (T "UpdTitle") (T "UpdExtracting" @($newVersion)) ([System.Windows.Forms.ToolTipIcon]::Info)


            $extractDir = Join-Path $updRoot "extracted"
            Expand-Archive -LiteralPath $dlPath -DestinationPath $extractDir -Force

            $psFiles = @(Get-ChildItem -LiteralPath $extractDir -Recurse -File -Filter "adb_monitor*.ps1" -ErrorAction SilentlyContinue)
            $mainPs = $psFiles | Where-Object { $_.Name -ieq "adb_monitor.ps1" } | Select-Object -First 1
            if (-not $mainPs) { $mainPs = $psFiles | Sort-Object Length -Descending | Select-Object -First 1 }
            if (-not $mainPs) { throw (T "UpdNoScriptInZip") }

            $srcBase = $mainPs.DirectoryName
            Copy-Item -LiteralPath $mainPs.FullName -Destination (Join-Path $stageDir "adb_monitor.ps1") -Force
            $stagedScript = Join-Path $stageDir "adb_monitor.ps1"

            $srcIcons = Join-Path $srcBase "icons"
            if (Test-Path -LiteralPath $srcIcons) {
                Copy-Item -LiteralPath $srcIcons -Destination (Join-Path $stageDir "icons") -Recurse -Force
            }
            foreach ($extraFile in @("ADB_Monitor.exe", "CHANGELOG.md", "INSTRUKCJA.txt", "README_EN.txt", "Uninstall_ADB_Monitor.bat")) {
                $ef = Join-Path $srcBase $extraFile
                if (Test-Path -LiteralPath $ef) { Copy-Item -LiteralPath $ef -Destination (Join-Path $stageDir $extraFile) -Force }
            }
            $srcToolsReadme = Join-Path $srcBase "tools\README_TOOLS.txt"
            if (Test-Path -LiteralPath $srcToolsReadme) {
                $stTools = Join-Path $stageDir "tools"
                if (-not (Test-Path -LiteralPath $stTools)) { New-Item -ItemType Directory -Path $stTools -Force | Out-Null }
                Copy-Item -LiteralPath $srcToolsReadme -Destination (Join-Path $stTools "README_TOOLS.txt") -Force
            }
        } elseif ($assetName -match '(?i)\.ps1$') {
            $rawCheck = Get-Content -LiteralPath $dlPath -TotalCount 5 -Encoding UTF8 -ErrorAction SilentlyContinue
            if (($rawCheck -join "`n") -notmatch 'ADB Monitor') { throw (T "UpdInvalidFile") }
            Copy-Item -LiteralPath $dlPath -Destination (Join-Path $stageDir "adb_monitor.ps1") -Force
            $stagedScript = Join-Path $stageDir "adb_monitor.ps1"
        } else {
            throw (T "UpdInvalidFile")
        }

        if (-not $stagedScript -or -not (Test-Path -LiteralPath $stagedScript)) {
            throw (T "UpdNoScriptInZip")
        }

        # A signed installation only accepts an update signed by the same certificate
        try { $curSig = Get-AuthenticodeSignature -LiteralPath $PSCommandPath -ErrorAction Stop } catch { $curSig = $null }
        if ($curSig -and $curSig.Status -eq 'Valid' -and $curSig.SignerCertificate) {
            $newSig = Get-AuthenticodeSignature -LiteralPath $stagedScript -ErrorAction SilentlyContinue
            if (-not $newSig -or $newSig.Status -ne 'Valid' -or -not $newSig.SignerCertificate -or $newSig.SignerCertificate.Thumbprint -ne $curSig.SignerCertificate.Thumbprint) {
                throw (T "UpdSignatureMismatch")
            }
        }

        if (-not (Test-UpdateScript $stagedScript $newVersion)) { throw (T 'UpdInvalidFile') }
        if (Test-UpdateBusy) { throw (T 'BusyJobs') }

        # Save update plan as JSON (immune to drive-root trailing backslashes like E:\ and spaces)
        $planPath = Join-Path $updRoot "update_plan.json"
        $planObj = @{
            ParentPid    = $PID
            StageDir     = $stageDir
            TargetDir    = $PSScriptRoot
            TargetScript = $PSCommandPath
            NewVer       = $newVersion
            CleanupDir   = $updRoot
            FailTitle    = (T "UpdTitle")
            FailBody     = (T "UpdCopyFailed")
        }
        $planObj | ConvertTo-Json -Depth 2 | Set-Content -LiteralPath $planPath -Force -Encoding UTF8

        # Only a child that signals readiness commits the staged files.
        $helperPath = Join-Path $updRoot "apply_update.ps1"
        $helperLines = @'
param([string]$PlanFile)
$ErrorActionPreference = 'Stop'
$plan = Get-Content -LiteralPath $PlanFile -Raw -Encoding UTF8 | ConvertFrom-Json
$parent = Get-Process -Id $plan.ParentPid -ErrorAction SilentlyContinue
if ($parent -and -not $parent.WaitForExit(30000)) { throw 'The old instance is still running.' }
$psExe = "$PSHOME\powershell.exe"
$launch = "-NoProfile -STA -ExecutionPolicy Bypass -WindowStyle Hidden -File `"$($plan.TargetScript)`""
$signal = 'Local\ADBMonitorReady_' + [guid]::NewGuid().ToString('N')
$ready = [Threading.EventWaitHandle]::new($false,'ManualReset',$signal)
$changed = [Collections.Stack]::new()
$child = $null
$backup = Join-Path $plan.CleanupDir 'backup'
[void][IO.Directory]::CreateDirectory($backup)
try {
    foreach ($name in 'INSTRUKCJA.txt','README_EN.txt','CHANGELOG.md','Uninstall_ADB_Monitor.bat','ADB_Monitor.exe',
        'tools\README_TOOLS.txt','icons\connected-error.ico','icons\usb-connected-256.ico',
        'icons\usb-disconnected-256.ico','icons\usb-disconnected-256_2.ico','adb_monitor.ps1') {
        $src = Join-Path $plan.StageDir $name
        if (-not [IO.File]::Exists($src)) { continue }
        $dest = Join-Path $plan.TargetDir $name
        if ($name -eq 'adb_monitor.ps1') { $dest = $plan.TargetScript }
        $folder = [IO.Path]::GetDirectoryName($dest)
        if (-not [IO.Directory]::Exists($folder)) { continue }
        if ([IO.File]::GetAttributes($folder) -band [IO.FileAttributes]::ReparsePoint) { throw 'Unexpected target link' }
        $saved = Join-Path $backup ([IO.Path]::GetFileName($name))
        $exists = [IO.File]::Exists($dest)
        if ($exists) { [IO.File]::Copy($dest,$saved) }
        $tmp = "$dest.$([guid]::NewGuid().ToString('N')).tmp"
        try {
            [IO.File]::Copy($src,$tmp)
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
    if ($restored) { Start-Process -FilePath $psExe -ArgumentList $launch -WindowStyle Hidden }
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
        Set-Content -LiteralPath $helperPath -Value $helperLines -Force -Encoding UTF8

        Show-Balloon (T "UpdApplyingTitle" @($newVersion)) (T "UpdApplyingBody" @($newVersion)) ([System.Windows.Forms.ToolTipIcon]::Info)


        $psExe = "$env:SystemRoot\System32\WindowsPowerShell\v1.0\powershell.exe"
        $helperArgs = "-NoProfile -STA -ExecutionPolicy Bypass -WindowStyle Hidden -File `"$helperPath`" -PlanFile `"$planPath`""
        Start-Process -FilePath $psExe -ArgumentList $helperArgs -WorkingDirectory $env:TEMP -WindowStyle Hidden

        Close-AppCleanly
    } catch {
        $updErr = $_.Exception.Message
        Write-AppLog "Self-update failed" $_
        if (Test-Path -LiteralPath $updRoot) { Remove-Item -LiteralPath $updRoot -Recurse -Force -ErrorAction SilentlyContinue }
        if ($wasRunning) { $timer.Start() }
        $ans = Invoke-WithPausedTimer {
            [System.Windows.Forms.MessageBox]::Show(
                (T "UpdAutoFail" @($updErr)),
                (T "UpdTitle"),
                [System.Windows.Forms.MessageBoxButtons]::YesNo,
                [System.Windows.Forms.MessageBoxIcon]::Warning
            )
        }
        if ($ans -eq [System.Windows.Forms.DialogResult]::Yes -and $fallbackHtmlUrl) {
            Start-Process $fallbackHtmlUrl
        }
    } finally {
        $script:SelfUpdateRunning = $false
    }
}

function ConvertTo-Version4([string]$text) {
    $parts = @(([string]$text).Split('.') | Where-Object { $_ -ne "" })
    if ($parts.Count -eq 0) { throw "empty version" }
    while ($parts.Count -lt 4) { $parts += "0" }
    return [version](($parts[0..3]) -join '.')
}

function Check-GitHubUpdates {
    if (-not $script:GitHubRepo) {
        $ok = Edit-GitHubRepo
        if (-not $ok -or -not $script:GitHubRepo) { return }
    }
    $repo = $script:GitHubRepo
    Show-Balloon (T "UpdTitle") (T "UpdChecking" @($repo)) ([System.Windows.Forms.ToolTipIcon]::Info)


    try {
        [Net.ServicePointManager]::SecurityProtocol = [Net.SecurityProtocolType]::Tls12
        $uri = "https://api.github.com/repos/$repo/releases/latest"
        $headers = @{ "User-Agent" = "ADB-Monitor/$($script:AppVersion)"; "Accept" = "application/vnd.github+json" }
        $rel = Invoke-RestMethod -Uri $uri -Headers $headers -TimeoutSec 10 -ErrorAction Stop

        $latestTag = ([string]$rel.tag_name).Trim()
        $cleanLatest = ($latestTag -replace '^v', '') -replace '[^0-9.].*$', ''
        $relName = if ($rel.name) { [string]$rel.name } else { $latestTag }
        $htmlUrl = if ($rel.html_url -and ([string]$rel.html_url) -match '^https://github\.com/') { [string]$rel.html_url } else { "https://github.com/$repo/releases" }

        $isNewer = $false
        try {
            # Normalize to 4 parts: [version]"2.6.0" must equal [version]"2.6" (Build -1 vs 0)
            $vCur = ConvertTo-Version4 $script:AppVersion
            $vNew = ConvertTo-Version4 $cleanLatest
            $isNewer = ($vNew -gt $vCur)
        } catch {
            $isNewer = ($cleanLatest -and $cleanLatest -ne $script:AppVersion)
        }

        if ($isNewer) {
            $chosenAsset = $null
            if ($rel.assets) {
                $assets = @($rel.assets)
                $chosenAsset = $assets | Where-Object { $_.name -match '(?i)adb.?monitor.*\.zip$' } | Select-Object -First 1
                if (-not $chosenAsset) { $chosenAsset = $assets | Where-Object { $_.name -match '(?i)\.zip$' } | Select-Object -First 1 }
                if (-not $chosenAsset) { $chosenAsset = $assets | Where-Object { $_.name -match '(?i)adb.?monitor.*\.ps1$' } | Select-Object -First 1 }
                if (-not $chosenAsset) { $chosenAsset = $assets | Where-Object { $_.name -match '(?i)\.ps1$' } | Select-Object -First 1 }
            }

            if ($chosenAsset -and $chosenAsset.browser_download_url) {
                $sizeStr = Format-FileSize ([long]$chosenAsset.size)
                $ans = Invoke-WithPausedTimer {
                    [System.Windows.Forms.MessageBox]::Show(
                        (T "UpdNewAvailAuto" @($cleanLatest, $script:AppVersion, $relName, [string]$chosenAsset.name, $sizeStr)),
                        (T "UpdTitle"),
                        [System.Windows.Forms.MessageBoxButtons]::YesNoCancel,
                        [System.Windows.Forms.MessageBoxIcon]::Information
                    )
                }
                if ($ans -eq [System.Windows.Forms.DialogResult]::Yes) {
                    $sha = Get-ReleaseAssetSha256 $rel $chosenAsset
                    if (-not $sha) {
                        [void][Windows.Forms.MessageBox]::Show((T 'UpdNoHash' @($chosenAsset.name)),(T 'UpdTitle'))
                        Start-Process $htmlUrl
                        return
                    }
                    Invoke-SelfUpdate ([string]$chosenAsset.browser_download_url) ([string]$chosenAsset.name) $cleanLatest $htmlUrl ([string]$sha)
                } elseif ($ans -eq [System.Windows.Forms.DialogResult]::No) {
                    Start-Process $htmlUrl
                }
            } else {
                $ans = Invoke-WithPausedTimer {
                    [System.Windows.Forms.MessageBox]::Show(
                        (T "UpdNewAvail" @($cleanLatest, $script:AppVersion, $relName)),
                        (T "UpdTitle"),
                        [System.Windows.Forms.MessageBoxButtons]::YesNo,
                        [System.Windows.Forms.MessageBoxIcon]::Information
                    )
                }
                if ($ans -eq [System.Windows.Forms.DialogResult]::Yes) {
                    Start-Process $htmlUrl
                }
            }
        } else {
            Invoke-WithPausedTimer {
                [System.Windows.Forms.MessageBox]::Show(
                    (T "UpdUpToDate" @($script:AppVersion, $repo, $cleanLatest)),
                    (T "UpdTitle"),
                    [System.Windows.Forms.MessageBoxButtons]::OK,
                    [System.Windows.Forms.MessageBoxIcon]::Information
                ) | Out-Null
            } | Out-Null
        }
    } catch {
        Write-AppLog "Update check" $_
        $statusCode = 0
        try { if ($_.Exception.Response -and $_.Exception.Response.StatusCode) { $statusCode = [int]$_.Exception.Response.StatusCode } } catch {}
        if ($statusCode -eq 404 -or $_.Exception.Message -match '\b404\b') {
            $ans404 = Invoke-WithPausedTimer {
                [System.Windows.Forms.MessageBox]::Show(
                    (T "UpdNoReleases" @($repo)),
                    (T "UpdTitle"),
                    [System.Windows.Forms.MessageBoxButtons]::YesNo,
                    [System.Windows.Forms.MessageBoxIcon]::Information
                )
            }
            if ($ans404 -eq [System.Windows.Forms.DialogResult]::Yes) {
                Start-Process "https://github.com/$repo/releases"
            }
        } else {
            Invoke-WithPausedTimer {
                [System.Windows.Forms.MessageBox]::Show(
                    (T "UpdError" @($repo, $_.Exception.Message)),
                    (T "UpdTitle"),
                    [System.Windows.Forms.MessageBoxButtons]::OK,
                    [System.Windows.Forms.MessageBoxIcon]::Warning
                ) | Out-Null
            } | Out-Null
        }
    }
}

function Invoke-PhoneReboot([string]$mode, [string]$label) {
    if (-not $script:ActiveSerial) {
        Show-Balloon (T "RebootTitle") (T "NoAdbConnected") ([System.Windows.Forms.ToolTipIcon]::Warning)
        return
    }
    $serial = $script:ActiveSerial
    if (Confirm-SafeAction "$($script:ActiveModel) [$serial]`r`n$(T 'RebootConfirmBody' @($label))") {
        if ($serial -cne $script:ActiveSerial) { return }
        $result = Invoke-AdbUtf8 "-s `"$serial`" reboot $mode" 4000
        Show-CommandResult (Test-AdbSuccess $result) (T 'RebootTitle') (T 'RebootSent' @($label))
    }
}

# --- Event logs & bug reports (logcat / dmesg / bugreport) ---
function Get-LogDirectory {
    # Keep using a log folder that already exists (ADB_Logi / ADB_Logs) so switching language does not split logs
    $desktop = [Environment]::GetFolderPath("Desktop")
    $dir = Join-Path $desktop (T "LogFolderName")
    if (-not (Test-Path -LiteralPath $dir)) {
        foreach ($alt in @($script:Strings["PL"]["LogFolderName"], $script:Strings["EN"]["LogFolderName"])) {
            $altDir = Join-Path $desktop $alt
            if (Test-Path -LiteralPath $altDir) { return $altDir }
        }
    }
    if (-not (Test-Path -LiteralPath $dir)) {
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

function Invoke-AdbUtf8([string]$arguments, [int]$timeoutMs = 15000) {
    $p = $null
    try {
        $psi = New-AdbStartInfo $arguments
        $p = [System.Diagnostics.Process]::Start($psi)
        $outTask = $p.StandardOutput.ReadToEndAsync()
        $errTask = $p.StandardError.ReadToEndAsync()
        if (Wait-UiOperation $p $timeoutMs -Process) {
            return @{
                Success  = ($p.ExitCode -eq 0)
                Output   = (Get-TaskText $outTask)
                Error    = (Get-TaskText $errTask)
                TimedOut = $false
            }
        } else {
            try { $p.Kill() } catch {}
            return @{ Success = $false; Output = ""; Error = (T "AdbTimeout"); TimedOut = $true }
        }
    } catch {
        return @{ Success = $false; Output = ""; Error = $_.Exception.Message; TimedOut = $false }
    } finally {
        if ($p) { try { $p.Dispose() } catch {} }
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
    try { Start-Process "explorer.exe" -ArgumentList "/select,`"$filePath`"" } catch {}
}

function Save-LogcatSnapshot([bool]$errorsOnly = $false) {
    if (-not $script:ActiveSerial) {
        Show-Balloon (T "LogcatTitle") (T "NoAdbConnected") ([System.Windows.Forms.ToolTipIcon]::Warning)
        return
    }
    $serial = $script:ActiveSerial
    $label = if ($errorsOnly) { T "LogcatLblErr" } else { T "LogcatLblAll" }
    Show-Balloon (T "LogcatTitle") (T "LogcatFetching") ([System.Windows.Forms.ToolTipIcon]::Info)


    try {
        $logDir = Get-LogDirectory
        $safeModel = Get-SafeFileName $script:ActiveModel
        $stamp = (Get-Date).ToString("yyyy-MM-dd_HH-mm-ss")
        $prefix = if ($errorsOnly) { T "LogcatPrefixErr" } else { "Logcat" }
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
            Show-Balloon (T "LogcatErrTitle") (T "LogcatTimeout") ([System.Windows.Forms.ToolTipIcon]::Error)
            return
        }

        $body = if ($res.Output) { $res.Output } else { T "LogcatEmpty" }
        $utf8NoBom = New-Object System.Text.UTF8Encoding($false)
        [System.IO.File]::WriteAllText($outFile, ($header + $body), $utf8NoBom)

        $sizeStr = Format-FileSize ((Get-Item -LiteralPath $outFile).Length)
        $fileName = Split-Path $outFile -Leaf
        Show-Balloon (T "LogcatSavedTitle") (T "LogcatSavedBody" @($fileName, $sizeStr, (T "LogFolderDisp"))) ([System.Windows.Forms.ToolTipIcon]::Info)
        Show-SavedLogInExplorer $outFile
    } catch {
        Show-Balloon (T "LogcatErrTitle") $_.Exception.Message ([System.Windows.Forms.ToolTipIcon]::Error)
    }
}

function Toggle-LiveLogcat {
    if ($script:LogcatProcess) {
        Stop-LiveLogcat $false
        return
    }
    if (-not $script:ActiveSerial) {
        Show-Balloon (T "LiveLogTitle") (T "NoAdbConnected") ([System.Windows.Forms.ToolTipIcon]::Warning)
        return
    }

    $serial = $script:ActiveSerial


    try {
        $logDir = Get-LogDirectory
        $safeModel = Get-SafeFileName $script:ActiveModel
        $stamp = (Get-Date).ToString("yyyy-MM-dd_HH-mm-ss")

        $finalFile = Join-Path $logDir "Logcat_Live_${safeModel}_${stamp}.txt"
        $rawFile   = Join-Path $env:TEMP "adb_monitor_logcat_${stamp}.raw"
        $errFile   = Join-Path $env:TEMP "adb_monitor_logcat_${stamp}.err"

        $header = Get-DeviceLogHeader $serial (T "LiveLogHdr")
        # Preserve the shared device log buffer.

        $argStr = "-s `"$serial`" logcat -T 1 -v threadtime"
        $p = Start-Process -FilePath $script:AdbPath -ArgumentList $argStr -RedirectStandardOutput $rawFile -RedirectStandardError $errFile -WindowStyle Hidden -PassThru

        $script:LogcatProcess    = $p
        $script:LogcatRawFile    = $rawFile
        $script:LogcatErrFile    = $errFile
        $script:LogcatFinalFile  = $finalFile
        $script:LogcatHeaderText = $header

        $itemLogcatLive.Text = T "MenuLogcatStop"
        Show-Balloon (T "LiveLogStartedTitle") (T "LiveLogStartedBody") ([System.Windows.Forms.ToolTipIcon]::Info)
    } catch {
        Show-Balloon (T "LiveLogErrTitle") $_.Exception.Message ([System.Windows.Forms.ToolTipIcon]::Error)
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
    $itemLogcatLive.Text     = T "MenuLogcatLive"

    if ($p) {
        try {
            if (-not $p.HasExited) {
                $p.Kill()
                $p.WaitForExit(3000) | Out-Null
            }
        } catch {}
        try { $p.Dispose() } catch {}
    }

    $published = $false
    $part = $null
    try {
        if (-not $rawFile -or -not [IO.File]::Exists($rawFile) -or [IO.FileInfo]::new($rawFile).Length -eq 0) { throw (T 'NotVerified') }
        if ($finalFile) {
            $utf8NoBom = New-Object System.Text.UTF8Encoding($false)
            $expected = [IO.FileInfo]::new($rawFile).Length + $utf8NoBom.GetByteCount([string]$headerText)
            $part = "$finalFile.$([guid]::NewGuid().ToString('N')).part"
            $fsOut = [IO.File]::Open($part,[IO.FileMode]::CreateNew)
            try {
                if ($headerText) {
                    $hdrBytes = $utf8NoBom.GetBytes($headerText)
                    $fsOut.Write($hdrBytes, 0, $hdrBytes.Length)
                }
                if ($rawFile -and (Test-Path -LiteralPath $rawFile)) {
                    $fsIn = [System.IO.File]::OpenRead($rawFile)
                    try { $fsIn.CopyTo($fsOut) } finally { $fsIn.Close() }
                }
            } finally {
                $fsOut.Close()
            }
            if ([IO.FileInfo]::new($part).Length -ne $expected) { throw (T 'NotVerified') }
            [IO.File]::Move($part,$finalFile)
            $published = $true
            $sizeStr = Format-FileSize ((Get-Item -LiteralPath $finalFile).Length)
            $fileName = Split-Path $finalFile -Leaf
            if ($autoStopped) {
                Show-Balloon (T "LiveLogStoppedTitle") (T "LiveLogStoppedBody" @($fileName, $sizeStr, (T "LogFolderDisp"))) ([System.Windows.Forms.ToolTipIcon]::Info)
            } else {
                Show-Balloon (T "LiveLogSavedTitle") (T "LogcatSavedBody" @($fileName, $sizeStr, (T "LogFolderDisp"))) ([System.Windows.Forms.ToolTipIcon]::Info)
                Show-SavedLogInExplorer $finalFile
            }
        }
    } catch {
        Show-Balloon (T "LiveLogSaveErrTitle") (T "RecoveryLog" @($rawFile)) ([Windows.Forms.ToolTipIcon]::Error)
        Write-AppLog "Live log retained: $rawFile" $_
    } finally {
        if ($part -and [IO.File]::Exists($part)) { Remove-Item -LiteralPath $part -Force -ErrorAction SilentlyContinue }
        if ($published -and $rawFile -and (Test-Path -LiteralPath $rawFile)) { Remove-Item -LiteralPath $rawFile -Force -ErrorAction SilentlyContinue }
        if ($errFile -and (Test-Path -LiteralPath $errFile)) { Remove-Item -LiteralPath $errFile -Force -ErrorAction SilentlyContinue }
    }
}

function Save-DmesgLog {
    if (-not $script:ActiveSerial) {
        Show-Balloon (T "DmesgTitle") (T "NoAdbConnected") ([System.Windows.Forms.ToolTipIcon]::Warning)
        return
    }
    $serial = $script:ActiveSerial
    Show-Balloon (T "DmesgTitle") (T "DmesgFetching") ([System.Windows.Forms.ToolTipIcon]::Info)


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
            Show-Balloon (T "DmesgDeniedTitle") (T "DmesgDeniedBody") ([System.Windows.Forms.ToolTipIcon]::Warning)
            return
        }

        $logDir = Get-LogDirectory
        $safeModel = Get-SafeFileName $script:ActiveModel
        $stamp = (Get-Date).ToString("yyyy-MM-dd_HH-mm-ss")
        $outFile = Join-Path $logDir "Dmesg_${safeModel}_${stamp}.txt"

        $header = Get-DeviceLogHeader $serial (T "DmesgHdr")
        $utf8NoBom = New-Object System.Text.UTF8Encoding($false)
        [System.IO.File]::WriteAllText($outFile, ($header + $text), $utf8NoBom)

        $sizeStr = Format-FileSize ((Get-Item -LiteralPath $outFile).Length)
        $fileName = Split-Path $outFile -Leaf
        Show-Balloon (T "DmesgSavedTitle") (T "LogcatSavedBody" @($fileName, $sizeStr, (T "LogFolderDisp"))) ([System.Windows.Forms.ToolTipIcon]::Info)
        Show-SavedLogInExplorer $outFile
    } catch {
        Show-Balloon (T "DmesgErrTitle") $_.Exception.Message ([System.Windows.Forms.ToolTipIcon]::Error)
    }
}

function Start-Bugreport {
    if ($script:BugreportProcess) {
        Show-Balloon (T "BugTitle") (T "BugBusyBody") ([System.Windows.Forms.ToolTipIcon]::Info)
        return
    }
    if (-not $script:ActiveSerial) {
        Show-Balloon (T "BugTitle") (T "NoAdbConnected") ([System.Windows.Forms.ToolTipIcon]::Warning)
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

        $itemBugreport.Text    = T "MenuBugreportBusy"
        $itemBugreport.Enabled = $false
        Show-Balloon (T "BugStartTitle") (T "BugStartBody") ([System.Windows.Forms.ToolTipIcon]::Info)
    } catch {
        Show-Balloon (T "BugErrTitle") $_.Exception.Message ([System.Windows.Forms.ToolTipIcon]::Error)
    }
}

function Check-BackgroundLogs {
    if ($script:LogcatProcess -and $script:LogcatProcess.HasExited) {
        Stop-LiveLogcat $true
    }

    if ($script:ScreenRecProcess -and $script:ScreenRecProcess.HasExited) {
        Stop-ScreenRecord $true
    }

    if ($script:BugreportProcess -and $script:BugreportProcess.HasExited) {
        $zipPath = $script:BugreportTargetZip
        $brOut   = $script:BugreportOutFile
        $brErr   = $script:BugreportErrFile

        try { $script:BugreportProcess.Dispose() } catch {}
        $script:BugreportProcess   = $null
        $script:BugreportTargetZip = $null
        $script:BugreportOutFile   = $null
        $script:BugreportErrFile   = $null
        $itemBugreport.Text        = T "MenuBugreport"
        $itemBugreport.Enabled     = $true

        $errMsg = ""
        if ($brErr -and (Test-Path -LiteralPath $brErr)) {
            $errMsg = (Get-Content -LiteralPath $brErr -Raw -ErrorAction SilentlyContinue)
            if ($errMsg) { $errMsg = $errMsg.Trim() }
        }
        if ($brOut -and (Test-Path -LiteralPath $brOut)) { Remove-Item -LiteralPath $brOut -Force -ErrorAction SilentlyContinue }
        if ($brErr -and (Test-Path -LiteralPath $brErr)) { Remove-Item -LiteralPath $brErr -Force -ErrorAction SilentlyContinue }

        if ($zipPath -and (Test-Path -LiteralPath $zipPath) -and ((Get-Item -LiteralPath $zipPath).Length -gt 1024)) {
            $sizeStr = Format-FileSize ((Get-Item -LiteralPath $zipPath).Length)
            $fileName = Split-Path $zipPath -Leaf
            Show-Balloon (T "BugReadyTitle") (T "BugReadyBody" @($fileName, $sizeStr, (T "LogFolderDisp"))) ([System.Windows.Forms.ToolTipIcon]::Info)
            Show-SavedLogInExplorer $zipPath
        } else {
            if (-not $errMsg) { $errMsg = T "BugFailDefault" }
            Show-Balloon (T "BugFailTitle") $errMsg ([System.Windows.Forms.ToolTipIcon]::Error)
        }
    }

    if ($script:FfmpegProcess -and $script:FfmpegProcess.HasExited) {
        $pFf     = $script:FfmpegProcess
        $srcFile = $script:FfmpegSrcFile
        $dstFile = $script:FfmpegDstFile
        $ffOut   = $script:FfmpegOutFile
        $ffErr   = $script:FfmpegErrFile
        $exitCd  = try { $pFf.ExitCode } catch { $null }

        $script:FfmpegProcess     = $null
        $script:FfmpegSrcFile     = $null
        $script:FfmpegDstFile     = $null
        $script:FfmpegOutFile     = $null
        $script:FfmpegErrFile     = $null
        $itemConvertVideo.Text    = T "MenuConvertVideo"
        $itemConvertVideo.Enabled = $true
        try { $pFf.Dispose() } catch {}

        $errTxt = ""
        if ($ffErr -and (Test-Path -LiteralPath $ffErr)) {
            $errTxt = (Get-Content -LiteralPath $ffErr -Raw -ErrorAction SilentlyContinue)
        }
        if ($ffOut -and (Test-Path -LiteralPath $ffOut)) { Remove-Item -LiteralPath $ffOut -Force -ErrorAction SilentlyContinue }
        if ($ffErr -and (Test-Path -LiteralPath $ffErr)) { Remove-Item -LiteralPath $ffErr -Force -ErrorAction SilentlyContinue }

        $dstOk = ($dstFile -and (Test-Path -LiteralPath $dstFile) -and ((Get-Item -LiteralPath $dstFile).Length -gt 512))
        if (($null -eq $exitCd -or $exitCd -eq 0) -and $dstOk) {
            $oldSz   = if ($srcFile -and (Test-Path -LiteralPath $srcFile)) { Format-FileSize ((Get-Item -LiteralPath $srcFile).Length) } else { "?" }
            $newSz   = Format-FileSize ((Get-Item -LiteralPath $dstFile).Length)
            $dstLeaf = Split-Path -Leaf $dstFile
            Show-Balloon (T "ConvDoneTitle") (T "ConvDoneBody" @($dstLeaf, $oldSz, $newSz)) ([System.Windows.Forms.ToolTipIcon]::Info)
            Show-SavedLogInExplorer $dstFile
        } else {
            $errSnippet = if ($errTxt) { ($errTxt -split "`r?`n" | Where-Object { $_.Trim() } | Select-Object -Last 2) -join " " } else { "ExitCode=$exitCd" }
            if ($errSnippet.Length -gt 140) { $errSnippet = $errSnippet.Substring(0, 140) + "..." }
            Show-Balloon (T "ConvErrTitle") (T "ConvErrMsg" @($errSnippet)) ([System.Windows.Forms.ToolTipIcon]::Error)
        }
    }
}

function Open-LogsFolder {
    try {
        $dir = Get-LogDirectory
        Start-Process "explorer.exe" -ArgumentList "`"$dir`""
    } catch {
        Show-Balloon (T "LogDirErrTitle") $_.Exception.Message ([System.Windows.Forms.ToolTipIcon]::Error)
    }
}

function Restart-AdbServer([bool]$showInfo = $true) {
    if ($script:BgTasks.Count -or $script:ScreenRecProcess -or $script:LogcatProcess -or $script:BugreportProcess) {
        Show-Balloon 'ADB Monitor' (T 'BusyJobs') ([Windows.Forms.ToolTipIcon]::Warning)
        return
    }
    Stop-DeviceProbe
    $notify.Icon = $iconWarning
    Set-TrayText (T "AdbRestartTray")
    $itemStatus.Text = T "AdbRestartStatus"
    Stop-DeviceTracker
    Stop-CrashWatcher
    $script:TrackerLastStart = [DateTime]::MinValue
    $stop = Invoke-AdbUtf8 'kill-server' 3000
    $start = Invoke-AdbUtf8 'start-server' 5000
    if ($showInfo) {
        Show-CommandResult ((Test-AdbSuccess $stop) -and (Test-AdbSuccess $start)) 'ADB Monitor' (T 'AdbRestartDone')
    }
}

# ======================================================================
#  v2.7 extensions
# ======================================================================

# --- Generic external tool runner (bounded wait, never blocks forever) ---
function Invoke-ToolCapture([string]$exe, [string]$arguments, [int]$timeoutMs = 15000, [string]$workDir = "") {
    $res = @{ ExitCode = $null; Text = ""; TimedOut = $false }
    $p = $null
    try {
        $psi = New-Object System.Diagnostics.ProcessStartInfo
        $psi.FileName = $exe
        $psi.Arguments = $arguments
        $psi.UseShellExecute = $false
        $psi.CreateNoWindow = $true
        $psi.RedirectStandardOutput = $true
        $psi.RedirectStandardError = $true
        $psi.StandardOutputEncoding = [System.Text.Encoding]::UTF8
        $psi.StandardErrorEncoding = [System.Text.Encoding]::UTF8
        if ($workDir) { $psi.WorkingDirectory = $workDir }
        $p = [System.Diagnostics.Process]::Start($psi)
        $outTask = $p.StandardOutput.ReadToEndAsync()
        $errTask = $p.StandardError.ReadToEndAsync()
        if (Wait-UiOperation $p $timeoutMs -Process) {
            $res.ExitCode = $p.ExitCode
        } else {
            $res.TimedOut = $true
            try { $p.Kill() } catch {}
        }
        $res.Text = ((Get-TaskText $outTask 2000) + "`n" + (Get-TaskText $errTask 1000)).Trim()
    } catch {
        $res.Text = $_.Exception.Message
        Write-AppLog "Invoke-ToolCapture $exe" $_
    } finally {
        if ($p) { try { $p.Dispose() } catch {} }
    }
    return $res
}

function Start-HiddenTool([string]$exe, [string]$arguments, [string]$workDir = "") {
    $psi = New-Object System.Diagnostics.ProcessStartInfo
    $psi.FileName = $exe
    $psi.Arguments = $arguments
    $psi.UseShellExecute = $false
    $psi.CreateNoWindow = $true
    $psi.WorkingDirectory = if ($workDir) { $workDir } else { Split-Path -Parent $exe }
    if ($script:AdbPath) { $psi.EnvironmentVariables["ADB"] = $script:AdbPath }
    return [System.Diagnostics.Process]::Start($psi)
}

function Stop-ToolProcess($p) {
    if (-not $p) { return }
    try { if (-not $p.HasExited) { $p.Kill(); $p.WaitForExit(3000) | Out-Null } } catch {}
    try { $p.Dispose() } catch {}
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
function Get-ToolVersionLine([string]$exe, [string]$arguments) {
    if (-not $exe -or -not (Test-Path -LiteralPath $exe)) { return "-" }
    $r = Invoke-ToolCapture $exe $arguments 6000
    $first = @(($r.Text -split "`r?`n") | Where-Object { $_.Trim() }) | Select-Object -First 1
    if ($first) { return ([string]$first).Trim() }
    return "?"
}

function Get-ShareableDiagnostics {
    $sb = [Text.StringBuilder]::new()
    [void]$sb.AppendLine("ADB Monitor $($script:AppVersion)")
    [void]$sb.AppendLine("OS $([Environment]::OSVersion.Version) / PS $($PSVersionTable.PSVersion)")
    [void]$sb.AppendLine("Portable=$($script:IsPortable) Language=$($script:Lang)")
    foreach ($tool in 'Adb','Scrcpy','Ffmpeg','Aapt2','Bundletool','Java','Gnirehtet') {
        $path = Get-Variable -Name ($tool+'Path') -Scope Script -ValueOnly -ErrorAction SilentlyContinue
        $version = 'unknown'
        if ($path -and [IO.File]::Exists($path)) {
            $version = 'detected'
            $meta = [Diagnostics.FileVersionInfo]::GetVersionInfo($path)
            if ($meta.FileMajorPart) { $version = "$($meta.FileMajorPart).$($meta.FileMinorPart).$($meta.FileBuildPart)" }
        }
        [void]$sb.AppendLine("$tool = $version")
    }
    $index = 0
    foreach ($d in $script:ConnectedDevices) {
        $index++
        $transport = if ($d.Type -eq 'USB') { 'USB' } else { 'Wi-Fi' }
        [void]$sb.AppendLine("Device $index ($transport)")
    }
    return $sb.ToString()
}

function Save-Diagnostics {
    try {
        $content = Get-ShareableDiagnostics
        if (-not (Confirm-SafeAction ($content + "`r`n" + (T 'SaveReport')))) { return }
        $file = Join-Path (Get-LogDirectory) ("Diagnostics_ADBMonitor_" + (Get-Date).ToString("yyyy-MM-dd_HH-mm-ss-fff") + ".txt")
        Write-AtomicText $file $content
        Show-Balloon (T "DiagTitle") (T "DiagSaved" @((Split-Path $file -Leaf))) ([System.Windows.Forms.ToolTipIcon]::Info)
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
    foreach ($f in @($script:TrackerOut, $script:TrackerErr)) {
        if ($f -and (Test-Path -LiteralPath $f)) { Remove-Item -LiteralPath $f -Force -ErrorAction SilentlyContinue }
    }
    $script:TrackerOut = $null
    $script:TrackerErr = $null
    $script:TrackerProven = $false
}

function Start-DeviceTracker {
    if ($script:OtgProcess -or $script:ExitRequested -or -not $script:AdbPath) { return }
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

function Update-DeviceTracker {
    if ($script:OtgProcess -or $script:ExitRequested) { return }
    $alive = ($script:TrackerProc -and -not $script:TrackerProc.HasExited)
    if (-not $alive) {
        Start-DeviceTracker
        $alive = ($script:TrackerProc -and -not $script:TrackerProc.HasExited)
    }
    $len = -1
    if ($alive -and $script:TrackerOut) {
        try { $len = (New-Object System.IO.FileInfo($script:TrackerOut)).Length } catch { $len = -1 }
        # adb prints the current list right away: output proves the tracker really works
        if ($len -gt 0) { $script:TrackerProven = $true }
    }
    if ($timer -and -not $script:Probe) {
        $wanted = if ($alive -and $script:TrackerProven) { 10000 } else { 3000 }
        if ($timer.Interval -ne $wanted) { $timer.Interval = $wanted }
    }
    if ($len -ge 0 -and $len -ne $script:TrackerLen) {
        $first = ($script:TrackerLen -lt 0)
        $script:TrackerLen = $len
        # Only when the main timer runs (no modal dialog open): same rule as the regular polling
        if (-not $first -and $timer -and $timer.Enabled -and -not $script:IsUpdating) {
            Update-AdbStatus $false
        }
    }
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
            if ($e.FullName -match '(?i)(?:^|/)Android/obb/([A-Za-z0-9_.]+)/([^/]+\.obb)$') { $obbPkg = $matches[1] }
            if (-not $isApk -and -not $obbPkg) { continue }
            # Zip-slip safe: every entry is flattened to one file name inside our own temp folder
            $safe = ($e.FullName -replace '[\\/:*?"<>|]', '_')
            $total += $e.Length
            if ($names.ContainsKey($safe) -or $total -gt 8GB -or $safe.Length -gt 180) { throw (T 'ArchiveLimit') }
            $names[$safe] = $true
            $dst = Join-Path $dir $safe
            [System.IO.Compression.ZipFileExtensions]::ExtractToFile($e, $dst, $false)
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
            $info.Package = $matches[1]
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

function Confirm-ApkInstall([string]$apk, [string]$displayName, [int]$partCount = 1) {
    $info = Get-ApkInfo $apk
    if (-not $info) { return (Confirm-SafeAction (T 'ConfirmInstall' @($displayName,$script:ActiveSerial))) }

    $form = New-Object System.Windows.Forms.Form
    $form.Text = T "ApkInfoTitle" @($displayName)
    $form.Text += " [$($script:ActiveModel) / $($script:ActiveSerial) / user 0]"
    $form.Font = [Drawing.SystemFonts]::MessageBoxFont
    $form.Size = New-Object System.Drawing.Size(560, 470)
    $form.StartPosition = [System.Windows.Forms.FormStartPosition]::CenterScreen
    $form.FormBorderStyle = [System.Windows.Forms.FormBorderStyle]::FixedDialog
    $form.MaximizeBox = $false
    $form.MinimizeBox = $false
    $form.TopMost = $false

    $pic = New-Object System.Windows.Forms.PictureBox
    $pic.Location = New-Object System.Drawing.Point(14, 14)
    $pic.Size = New-Object System.Drawing.Size(72, 72)
    $pic.SizeMode = [System.Windows.Forms.PictureBoxSizeMode]::Zoom
    $pic.Image = Get-ApkIconImage $apk $info.Icon
    $form.Controls.Add($pic)

    $devSdk = if ($script:DeviceCaps) { [int]$script:DeviceCaps.Sdk } else { 0 }
    $minSdk = 0
    [void][int]::TryParse([string]$info.MinSdk, [ref]$minSdk)
    $lines = @(
        (T "ApkInfoName" @($info.Label)),
        (T "ApkInfoPkg" @($info.Package)),
        (T "ApkInfoVer" @($info.VersionName, $info.VersionCode)),
        (T "ApkInfoSdk" @($info.MinSdk, $info.TargetSdk)),
        (T "ApkInfoAbi" @($(if ($info.Abis) { $info.Abis } else { "-" }))),
        (T "ApkInfoParts" @($partCount))
    )
    $lbl = New-Object System.Windows.Forms.Label
    $lbl.Location = New-Object System.Drawing.Point(98, 14)
    $lbl.Size = New-Object System.Drawing.Size(436, 110)
    $lbl.Text = ($lines -join "`r`n")
    $form.Controls.Add($lbl)

    $lblWarn = New-Object System.Windows.Forms.Label
    $lblWarn.Location = New-Object System.Drawing.Point(14, 128)
    $lblWarn.Size = New-Object System.Drawing.Size(520, 34)
    $lblWarn.ForeColor = if ([Windows.Forms.SystemInformation]::HighContrast) { [Drawing.SystemColors]::WindowText } else { [Drawing.Color]::DarkRed }
    if ($devSdk -gt 0 -and $minSdk -gt 0 -and $devSdk -lt $minSdk) { $lblWarn.Text = T "ApkInfoTooNew" @($minSdk, $devSdk) }
    $form.Controls.Add($lblWarn)

    $lblPerm = New-Object System.Windows.Forms.Label
    $lblPerm.Location = New-Object System.Drawing.Point(14, 164)
    $lblPerm.Size = New-Object System.Drawing.Size(520, 18)
    $lblPerm.Text = T "ApkInfoPerms" @(@($info.Permissions).Count)
    $form.Controls.Add($lblPerm)

    $tbPerm = New-Object System.Windows.Forms.TextBox
    $tbPerm.Multiline = $true
    $tbPerm.ReadOnly = $true
    $tbPerm.ScrollBars = [System.Windows.Forms.ScrollBars]::Vertical
    $tbPerm.Location = New-Object System.Drawing.Point(14, 184)
    $tbPerm.Size = New-Object System.Drawing.Size(520, 190)
    $tbPerm.Text = (@($info.Permissions) -join "`r`n")
    $form.Controls.Add($tbPerm)

    $btnOk = New-Object System.Windows.Forms.Button
    $btnOk.Text = T "ApkInfoInstall"
    $btnOk.Location = New-Object System.Drawing.Point(318, 388)
    $btnOk.Size = New-Object System.Drawing.Size(110, 30)
    $btnOk.DialogResult = [System.Windows.Forms.DialogResult]::OK
    $form.Controls.Add($btnOk)

    $btnCancel = New-Object System.Windows.Forms.Button
    $btnCancel.Text = T "BtnCancel"
    $btnCancel.Location = New-Object System.Drawing.Point(434, 388)
    $btnCancel.Size = New-Object System.Drawing.Size(100, 30)
    $btnCancel.DialogResult = [System.Windows.Forms.DialogResult]::Cancel
    $form.Controls.Add($btnCancel)

    $btnOk.Enabled = -not ($devSdk -gt 0 -and $minSdk -gt $devSdk)
    $form.AcceptButton = $btnCancel
    $form.CancelButton = $btnCancel
    try {
        $res = Invoke-WithPausedTimer { $form.ShowDialog() }
        return ($res -eq [System.Windows.Forms.DialogResult]::OK)
    } finally {
        if ($pic.Image) { $pic.Image.Dispose() }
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
        Invoke-WithPausedTimer {
            [System.Windows.Forms.MessageBox]::Show((T "BundletoolMissing" @($name)), (T "ApkTitle"), [System.Windows.Forms.MessageBoxButtons]::OK, [System.Windows.Forms.MessageBoxIcon]::Information) | Out-Null
        } | Out-Null
        return
    }
    if (-not (Confirm-SafeAction (T 'ConfirmInstall' @($name,$serial))) -or -not (Test-ProfileTarget $serial)) { return }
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
    if (-not $script:ActiveSerial) {
        Show-Balloon (T "ApkTitle") (T "NoAdbConnected") ([System.Windows.Forms.ToolTipIcon]::Warning)
        return
    }
    $serial = $script:ActiveSerial
    $files = @($files | Where-Object { $_ -and (Test-Path -LiteralPath $_ -PathType Leaf) })
    if ($files.Count -eq 0) { return }
    $plain  = @($files | Where-Object { (Get-PackageFileKind $_) -eq "apk" })
    $others = @($files | Where-Object { (Get-PackageFileKind $_) -ne "apk" -and (Get-PackageFileKind $_) -ne "" })

    if ($plain.Count -gt 0) {
        try {
            if (Test-SplitApkSet $plain) {
                if (-not (Confirm-SafeAction ((T 'ConfirmSplit') + "`r`n" + (($plain | ForEach-Object { Split-Path $_ -Leaf }) -join "`r`n")))) { return }
                Start-ApkInstallJob $serial $plain @() "" ((Split-Path $plain[0] -Leaf) + " (+" + ($plain.Count - 1) + ")")
            } else {
                foreach ($a in $plain) { Start-ApkInstallJob $serial @($a) @() "" (Split-Path $a -Leaf) }
            }
        } catch {
            Write-AppLog "Install APK" $_
            Show-Balloon (T "ApkErrTitle") (T "ApkErrBody" @("APK", $_.Exception.Message)) ([System.Windows.Forms.ToolTipIcon]::Error)
        }
    }
    foreach ($f in $others) {
        $name = Split-Path $f -Leaf
        try {
            if ((Get-PackageFileKind $f) -eq "aab") { Start-BundletoolInstall $serial $f $false; continue }
            $c = Expand-ApkContainer $f
            if ($c.HasToc) {
                # bundletool .apks: contains splits for every device -> only bundletool can pick the right ones
                Remove-TempDirSafe $c.Dir
                Start-BundletoolInstall $serial $f $true
                continue
            }
            if (@($c.Apks).Count -eq 0) {
                Remove-TempDirSafe $c.Dir
                Show-Balloon (T "ApkErrTitle") (T "ApkContainerEmpty" @($name)) ([System.Windows.Forms.ToolTipIcon]::Error)
                continue
            }
            Start-ApkInstallJob $serial $c.Apks $c.Obbs $c.Dir $name
        } catch {
            Write-AppLog "Install container $name" $_
            Show-Balloon (T "ApkErrTitle") (T "ApkErrBody" @($name, $_.Exception.Message)) ([System.Windows.Forms.ToolTipIcon]::Error)
        }
    }
}

# --- Drag & drop window: packages are installed, everything else goes to /sdcard/Download ---
function Show-DropWindow {
    if ($script:DropForm -and -not $script:DropForm.IsDisposed) {
        $script:DropForm.Activate()
        return
    }
    $f = New-Object System.Windows.Forms.Form
    $f.Text = T "DropTitle"
    $f.Size = New-Object System.Drawing.Size(400, 240)
    $f.StartPosition = [System.Windows.Forms.FormStartPosition]::CenterScreen
    $f.FormBorderStyle = [System.Windows.Forms.FormBorderStyle]::FixedToolWindow
    $f.TopMost = $true
    $f.AllowDrop = $true

    $lbl = New-Object System.Windows.Forms.Label
    $lbl.Dock = [System.Windows.Forms.DockStyle]::Fill
    $lbl.TextAlign = [System.Drawing.ContentAlignment]::MiddleCenter
    $lbl.Text = T "DropHint"
    $lbl.AllowDrop = $true
    $lbl.BorderStyle = [System.Windows.Forms.BorderStyle]::FixedSingle
    $f.Controls.Add($lbl)

    # Handlers use only their own arguments and $script: state: this window is not modal
    $onEnter = {
        param($sender, $e)
        if ($e.Data.GetDataPresent([System.Windows.Forms.DataFormats]::FileDrop)) {
            $e.Effect = [System.Windows.Forms.DragDropEffects]::Copy
        } else {
            $e.Effect = [System.Windows.Forms.DragDropEffects]::None
        }
    }
    $onDrop = {
        param($sender, $e)
        Add-FileBatch @($e.Data.GetData([System.Windows.Forms.DataFormats]::FileDrop))
    }
    $f.Add_DragEnter($onEnter)
    $f.Add_DragDrop($onDrop)
    $lbl.Add_DragEnter($onEnter)
    $lbl.Add_DragDrop($onDrop)
    $f.Add_FormClosed({ $script:DropForm = $null })
    $lbl.Name = 'DropHint'
    $choose = [Windows.Forms.Button]::new()
    $choose.Name = 'Choose'
    $choose.Text = T 'PickFiles'
    $choose.Dock = 'Bottom'
    $choose.Height = 36
    $choose.Add_Click({
        $picker = [Windows.Forms.OpenFileDialog]::new()
        try {
            $picker.Multiselect = $true
            if ($picker.ShowDialog() -eq 'OK') { Add-FileBatch $picker.FileNames }
        } finally { $picker.Dispose() }
    })
    $f.Controls.Add($choose)
    $script:DropForm = $f
    $f.Show()
}

function Add-FileBatch([string[]]$paths) {
    if (-not $script:ActiveSerial -or $script:SelfUpdateRunning) {
        Show-Balloon 'ADB Monitor' (T 'NoAdbConnected') ([Windows.Forms.ToolTipIcon]::Warning)
        return
    }
    $script:PendingDrops.Enqueue(@{ Serial=$script:ActiveSerial; Generation=$script:Generation; Files=$paths })
}
function Invoke-DroppedFiles([string[]]$paths) {
    $paths = @($paths | Where-Object { $_ -and (Test-Path -LiteralPath $_) })
    if ($paths.Count -eq 0) { return }
    $pkgs = @($paths | Where-Object { (Test-Path -LiteralPath $_ -PathType Leaf) -and (Get-PackageFileKind $_) })
    $rest = @($paths | Where-Object { $pkgs -notcontains $_ })
    $target = $script:ActiveSerial
    $summary = T 'DropSummary' @($target,$pkgs.Count,$rest.Count)
    if ($pkgs.Count) {
        $answer = Invoke-WithPausedTimer {
            [Windows.Forms.MessageBox]::Show($summary,'ADB Monitor','YesNoCancel','Question','Button3')
        }
        if ($answer -eq 'Cancel') { return }
        if ($answer -eq 'No') { $rest = $paths; $pkgs = @() }
    } elseif (-not (Confirm-SafeAction (T 'ConfirmCopy' @($rest.Count,$target)))) { return }
    if ($target -cne $script:ActiveSerial) { return }
    if ($pkgs.Count -gt 0) { Install-PackageFiles $pkgs }
    if ($rest.Count -gt 0 -and $target -ceq $script:ActiveSerial) { Push-FilesToPhone $rest }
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
    foreach ($f in @($script:CrashOut, $script:CrashErr)) {
        if ($f -and (Test-Path -LiteralPath $f)) { Remove-Item -LiteralPath $f -Force -ErrorAction SilentlyContinue }
    }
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
        $script:CrashBuffer = ""
        $script:CrashProc = Start-Process -FilePath $script:AdbPath -ArgumentList "-s `"$serial`" logcat -b crash -v threadtime -T 1" -RedirectStandardOutput $script:CrashOut -RedirectStandardError $script:CrashErr -WindowStyle Hidden -PassThru
        if ($script:CrashProc) { $null = $script:CrashProc.Handle }
    } catch {
        Write-AppLog "Start-CrashWatcher" $_
        $script:CrashProc = $null
    }
}

function Update-CrashWatcher {
    $serial = $script:ActiveSerial
    if (-not $script:CrashWatchEnabled -or -not $serial -or $script:OtgProcess) {
        if ($script:CrashProc) { Stop-CrashWatcher }
        return
    }
    $alive = ($script:CrashProc -and -not $script:CrashProc.HasExited)
    if (-not $alive -or $script:CrashSerial -ne $serial) {
        if (((Get-Date) - $script:CrashLastStart).TotalSeconds -lt 10) { return }
        $script:CrashLastStart = Get-Date
        Start-CrashWatcher $serial
        return
    }
    $fi = New-Object System.IO.FileInfo($script:CrashOut)
    if (-not $fi.Exists) { return }
    # Skip what "-T 1" prints from the past during the first seconds
    if (((Get-Date) - $script:CrashStart).TotalSeconds -lt 3) { $script:CrashOffset = $fi.Length; return }
    $errSize = if ($script:CrashErr -and [IO.File]::Exists($script:CrashErr)) { [IO.FileInfo]::new($script:CrashErr).Length } else { 0 }
    if ($fi.Length -gt 64MB -or $errSize -gt 4MB) {
        Write-AppLog 'Crash watcher limit reached. Rotating input.'
        Start-CrashWatcher $serial
        return
    }
    if ($fi.Length -gt 32MB -and $script:CrashOffset -ge $fi.Length -and -not $script:CrashBuffer) {
        Start-CrashWatcher $serial
        return
    }
    if ($fi.Length -gt $script:CrashOffset -and $script:CrashBuffer.Length -lt 1MB) {
        $fs = [System.IO.File]::Open($script:CrashOut, [System.IO.FileMode]::Open, [System.IO.FileAccess]::Read, [System.IO.FileShare]::ReadWrite)
        try {
            [void]$fs.Seek($script:CrashOffset, [System.IO.SeekOrigin]::Begin)
            $len = [int][Math]::Min($fi.Length - $script:CrashOffset, 1MB)
            $buf = New-Object byte[] $len
            $read = $fs.Read($buf, 0, $len)
            $script:CrashOffset += $read
            $chars = New-Object char[] ($read + 2)
            $count = $script:CrashDecoder.GetChars($buf,0,$read,$chars,0,$false)
            $script:CrashBuffer += [string]::new($chars,0,$count)
        } finally {
            $fs.Dispose()
        }
        $script:CrashLastData = Get-Date
        return
    }
    # A crash block is complete once nothing new arrived for ~1.5 s
    if (-not $script:CrashBuffer -or ((Get-Date) - $script:CrashLastData).TotalSeconds -lt 1.4) { return }
    $block = $script:CrashBuffer
    $script:CrashBuffer = ""
    $events = @(Get-CrashEventsFromText $block)
    if ($events.Count -eq 0) { return }
    if ($fi.Length -gt 32MB -and $script:CrashOffset -ge $fi.Length) { Start-CrashWatcher $serial }
    try {
        $logFile = $null
        $safeModel = Get-SafeFileName $script:ActiveModel
        $logFile = Join-Path (Get-LogDirectory) ("Crashes_${safeModel}_" + (Get-Date).ToString("yyyy-MM-dd") + ".txt")
        $sep = "`r`n===== " + (Get-Date).ToString("yyyy-MM-dd HH:mm:ss") + " =====`r`n"
        [System.IO.File]::AppendAllText($logFile, $sep + $block.TrimEnd() + "`r`n", (New-Object System.Text.UTF8Encoding($false)))
    } catch {
        Write-AppLog "Crash log write" $_
    }
    foreach ($ev in $events) {
        $last = $script:CrashLastByPkg[$ev.Package]
        if ($last -and ((Get-Date) - $last).TotalSeconds -lt 15) { continue }
        $script:CrashLastByPkg[$ev.Package] = Get-Date
        $summary = if ($ev.Summary) { $ev.Summary } else { "-" }
        Show-Balloon (T "CrashTitle" @($ev.Package)) (T "CrashBody" @($ev.Kind, $summary)) ([System.Windows.Forms.ToolTipIcon]::Warning)
    }
}

# --- Logcat of one app (--pid, Android 7+) ---
function Save-AppLogcat([string]$serial, [string]$pkg) {
    if (-not $serial -or $pkg -notmatch '^[A-Za-z0-9_.]+$') { return }
    if ($script:DeviceCaps -and $script:DeviceCaps.Sdk -gt 0 -and $script:DeviceCaps.Sdk -lt 24) {
        Show-Balloon (T "AppLogTitle") (T "AppLogOldAndroid") ([System.Windows.Forms.ToolTipIcon]::Warning)
        return
    }
    $pidOut = [string](Invoke-Adb "-s `"$serial`" shell pidof $pkg" 5000)
    $pids = @($pidOut -split '\s+' | Where-Object { $_ -match '^\d+$' })
    if ($pids.Count -eq 0) {
        Show-Balloon (T "AppLogTitle") (T "AppLogNotRunning" @($pkg)) ([System.Windows.Forms.ToolTipIcon]::Warning)
        return
    }
    try {
        $res = Invoke-AdbUtf8 "-s `"$serial`" logcat -d -v threadtime --pid=$($pids[0])" 30000
        if (-not $res.Success) { throw $res.Error }
        $text = $res.Output
        if (-not $text) { $text = T 'LogcatEmpty' }
        $header = Get-DeviceLogHeader $serial ("Logcat: $pkg (PID $($pids[0]), 1/$($pids.Count))")
        $stamp = (Get-Date).ToString("yyyy-MM-dd_HH-mm-ss-fff")
        $file = Join-Path (Get-LogDirectory) ("Logcat_App_" + (Get-SafeFileName $pkg) + "_$stamp.txt")
        [System.IO.File]::WriteAllText($file, $header + [string]$text, (New-Object System.Text.UTF8Encoding($true)))
        Show-Balloon (T "AppLogTitle") (T "AppLogSaved" @((Split-Path $file -Leaf))) ([System.Windows.Forms.ToolTipIcon]::Info)
        Show-SavedLogInExplorer $file
    } catch {
        Write-AppLog "Save-AppLogcat" $_
        Show-Balloon (T "AppLogTitle") $_.Exception.Message ([System.Windows.Forms.ToolTipIcon]::Error)
    }
}

# --- Generic read-only report window ---
function Show-TextReportDialog([string]$title, [string]$text) {
    $form = New-Object System.Windows.Forms.Form
    $form.Text = $title
    $form.Size = New-Object System.Drawing.Size(640, 460)
    $form.StartPosition = [System.Windows.Forms.FormStartPosition]::CenterScreen
    $form.TopMost = $true
    $tb = New-Object System.Windows.Forms.TextBox
    $tb.Multiline = $true
    $tb.ReadOnly = $true
    $tb.ScrollBars = [System.Windows.Forms.ScrollBars]::Both
    $tb.WordWrap = $false
    $tb.Font = New-Object System.Drawing.Font("Consolas", 9.5)
    $tb.Location = New-Object System.Drawing.Point(12, 12)
    $tb.Size = New-Object System.Drawing.Size(600, 360)
    $tb.Anchor = "Top,Bottom,Left,Right"
    $tb.Text = $text
    $form.Controls.Add($tb)
    $btnCopy = New-Object System.Windows.Forms.Button
    $btnCopy.Text = T "BtnCopy"
    $btnCopy.Location = New-Object System.Drawing.Point(366, 382)
    $btnCopy.Size = New-Object System.Drawing.Size(150, 30)
    $btnCopy.Anchor = "Bottom,Right"
    $btnCopy.Add_Click({ [System.Windows.Forms.Clipboard]::SetText($tb.Text) })
    $form.Controls.Add($btnCopy)
    $btnClose = New-Object System.Windows.Forms.Button
    $btnClose.Text = T "BtnClose"
    $btnClose.Location = New-Object System.Drawing.Point(522, 382)
    $btnClose.Size = New-Object System.Drawing.Size(90, 30)
    $btnClose.Anchor = "Bottom,Right"
    $btnClose.Add_Click({ $form.Close() })
    $form.Controls.Add($btnClose)
    $form.CancelButton = $btnClose
    try {
        Invoke-WithPausedTimer { [void]$form.ShowDialog() } | Out-Null
    } finally {
        $tb.Font.Dispose()
        $form.Dispose()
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

function Show-BatteryHealthDialog {
    $serial = $script:ActiveSerial
    if (-not $serial) {
        Show-Balloon (T "BatHealthTitle") (T "NoAdbConnected") ([System.Windows.Forms.ToolTipIcon]::Warning)
        return
    }
    $cmd = 'dumpsys battery; for d in battery bms; do for f in cycle_count battery_cycle charge_full charge_full_design; do v=$(cat /sys/class/power_supply/$d/$f 2>/dev/null) && echo SYSFS_${d}_$f=$v; done; done'
    $out = Invoke-Adb "-s `"$serial`" shell `"$cmd`"" 8000
    $h = ConvertFrom-BatteryHealth $out
    $na = T "BatHealthNA"
    $lines = @(
        "$(T 'BatHealthModel')      : $($script:ActiveModel)",
        "$(T 'BatHealthLevel')      : $(if ($h.Level) { $h.Level + ' %' } else { $na })",
        "$(T 'BatHealthStatus')     : $(if ($h.Status) { $h.Status } else { $na })",
        "$(T 'BatHealthState')      : $(if ($h.Health) { $h.Health } else { $na })",
        "$(T 'BatHealthTemp')       : $(if ($h.TempC) { $h.TempC + ' C' } else { $na })",
        "$(T 'BatHealthVolt')       : $(if ($h.VoltageMv) { $h.VoltageMv + ' mV' } else { $na })",
        "$(T 'BatHealthTech')       : $(if ($h.Technology) { $h.Technology } else { $na })",
        "$(T 'BatHealthCharge')     : $(if ($h.ChargeCounterMah) { $h.ChargeCounterMah + ' mAh' } else { $na })",
        "",
        "$(T 'BatHealthCycles')     : $(if ($h.Cycles) { $h.Cycles } else { $na })",
        "$(T 'BatHealthFull')       : $(if ($h.FullMah) { $h.FullMah + ' mAh' } else { $na })",
        "$(T 'BatHealthDesign')     : $(if ($h.DesignMah) { $h.DesignMah + ' mAh' } else { $na })",
        "$(T 'BatHealthPct')        : $(if ($h.HealthPct) { $h.HealthPct + ' %' } else { $na })",
        "",
        (T "BatHealthNote")
    )
    Show-TextReportDialog (T "BatHealthTitle") ($lines -join "`r`n")
}

# --- Phone settings shortcuts (animations, dark mode, stay awake, DPI, resolution) ---
function Invoke-PhoneSettingAction([string]$action) {
    $serial = $script:ActiveSerial
    if (-not $serial) {
        Show-Balloon (T "PhoneSetTitle") (T "NoAdbConnected") ([System.Windows.Forms.ToolTipIcon]::Warning)
        return
    }
    $s = "-s `"$serial`" shell"
    $ok = $true
    switch ($action) {
        { $_ -in @("anim05", "anim1", "anim0") } {
            $v = switch ($action) { "anim05" { "0.5" } "anim1" { "1" } default { "0" } }
            foreach ($k in @("window_animation_scale", "transition_animation_scale", "animator_duration_scale")) {
                if (-not (Test-AdbSuccess (Invoke-AdbUtf8 "$s settings put global $k $v" 4000))) { $ok = $false }
            }
        }
        "darkon"  { $r = Invoke-AdbUtf8 "$s cmd uimode night yes" 4000; $ok = Test-AdbSuccess $r }
        "darkoff" { $r = Invoke-AdbUtf8 "$s cmd uimode night no" 4000; $ok = Test-AdbSuccess $r }
        "stayon"  { if (-not (Test-AdbSuccess (Invoke-AdbUtf8 "$s settings put global stay_on_while_plugged_in 7" 4000))) { $ok = $false } }
        "stayoff" { if (-not (Test-AdbSuccess (Invoke-AdbUtf8 "$s settings put global stay_on_while_plugged_in 0" 4000))) { $ok = $false } }
        "reset" {
            if (-not (Test-AdbSuccess (Invoke-AdbUtf8 "$s wm size reset" 4000))) { $ok = $false }
            if (-not (Test-AdbSuccess (Invoke-AdbUtf8 "$s wm density reset" 4000))) { $ok = $false }

        }
        "density"    { Set-PhoneDisplayValue $serial "density"; return }
        "resolution" { Set-PhoneDisplayValue $serial "size"; return }
    }
    if ($ok) {
        Show-Balloon (T "PhoneSetTitle") (T "PhoneSetDone") ([System.Windows.Forms.ToolTipIcon]::Info)
    } else {
        Show-Balloon (T "PhoneSetTitle") (T "PhoneSetFail") ([System.Windows.Forms.ToolTipIcon]::Warning)
    }
}

function Set-PhoneDisplayValue([string]$serial, [string]$what) {
    $cur = [string](Invoke-Adb "-s `"$serial`" shell wm $what" 4000)
    if ($cur -notmatch 'Physical (size|density):') {
        Show-Balloon (T 'PhoneSetTitle') (T 'NotVerified') ([Windows.Forms.ToolTipIcon]::Warning)
        return
    }
    $previous = if ($cur -match 'Override (?:size|density):\s*(\d+(?:x\d+)?)') { $matches[1] } else { 'reset' }
    if ($what -eq "density") {
        $phys = 0
        if ($cur -match 'Physical density:\s*(\d+)') { $phys = [int]$matches[1] }
        $now = if ($cur -match 'Override density:\s*(\d+)') { $matches[1] } else { [string]$phys }
        $val = Show-CommandInputDialog (T "PhoneDpiTitle") (T "PhoneDpiPrompt" @($phys, $now)) $now
        if ($null -eq $val) { return }
        $n = 0
        if (-not [int]::TryParse($val.Trim(), [ref]$n) -or $n -lt 120 -or $n -gt 800 -or ($phys -gt 0 -and ($n -lt [int]($phys * 0.5) -or $n -gt [int]($phys * 1.6)))) {
            Show-Balloon (T "PhoneSetTitle") (T "PhoneValueInvalid") ([System.Windows.Forms.ToolTipIcon]::Warning)
            return
        }
        $requested = [string]$n
    } else {
        $pw = 0; $ph = 0
        if ($cur -match 'Physical size:\s*(\d+)x(\d+)') { $pw = [int]$matches[1]; $ph = [int]$matches[2] }
        $now = if ($cur -match 'Override size:\s*(\d+x\d+)') { $matches[1] } else { "${pw}x${ph}" }
        $val = Show-CommandInputDialog (T "PhoneResTitle") (T "PhoneResPrompt" @("${pw}x${ph}", $now)) $now
        if ($null -eq $val) { return }
        if ($val.Trim() -notmatch '^(\d{3,4})x(\d{3,4})$') {
            Show-Balloon (T "PhoneSetTitle") (T "PhoneValueInvalid") ([System.Windows.Forms.ToolTipIcon]::Warning)
            return
        }
        $w = [int]$matches[1]; $h = [int]$matches[2]
        # Never larger than the panel and never below half of it: the phone stays usable
        if ($pw -le 0 -or $w -gt $pw -or $h -gt $ph -or $w -lt [int]($pw / 2) -or $h -lt [int]($ph / 2)) {
            Show-Balloon (T "PhoneSetTitle") (T "PhoneValueInvalid") ([System.Windows.Forms.ToolTipIcon]::Warning)
            return
        }
        $requested = "${w}x${h}"
    }
    if ($script:ActiveSerial -cne $serial) { return }
    $command = "-s `"$serial`" shell wm $what"
    $sent = Invoke-AdbUtf8 "$command $requested" 5000
    $readback = Invoke-AdbUtf8 $command 5000
    if (-not (Test-AdbSuccess $sent) -or -not $readback.Success -or $readback.Output -notmatch "(?m):\s*$requested\s*$") {
        if ($sent.Success -and $script:ActiveSerial -ceq $serial) {
            [void](Invoke-AdbUtf8 "$command $previous" 5000)
        }
        Show-Balloon (T 'PhoneSetTitle') (T 'NotVerified') ([Windows.Forms.ToolTipIcon]::Warning)
        return
    }
    $keep = Invoke-WithPausedTimer {
        [System.Windows.Forms.MessageBox]::Show((T "PhoneKeepPrompt"), (T "PhoneSetTitle"), [System.Windows.Forms.MessageBoxButtons]::YesNo, [System.Windows.Forms.MessageBoxIcon]::Question, [System.Windows.Forms.MessageBoxDefaultButton]::Button2)
    }
    if ($keep -ne [System.Windows.Forms.DialogResult]::Yes) {
        $revert = Invoke-AdbUtf8 "$command $previous" 5000
        Show-CommandResult (Test-AdbSuccess $revert) (T 'PhoneSetTitle') (T 'PhoneReverted')
    }
}

# --- Runtime permissions of an app ---
function ConvertFrom-RuntimePermissions([string]$text) {
    $list = New-Object System.Collections.Generic.List[object]
    $seen = @{}
    $inSection = $false
    $sectionIndent = 0
    $profile = 0
    foreach ($raw in ([string]$text -split "`r?`n")) {
        $indent = $raw.Length - $raw.TrimStart().Length
        $t = $raw.Trim()
        if ($t -match '^User\s+(\d+):') { $profile = [int]$matches[1]; $inSection = $false; continue }
        if ($t -eq 'runtime permissions:' -and $profile -eq 0) { $inSection = $true; $sectionIndent = $indent; continue }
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
    if (-not $res.Success) {
        Show-Balloon (T 'PermTitle') (T 'NotVerified') ([Windows.Forms.ToolTipIcon]::Warning)
        return
    }
    $perms = @(ConvertFrom-RuntimePermissions $res.Output)
    if ($perms.Count -eq 0) {
        Show-Balloon (T "PermTitle") (T "PermNone" @($pkg)) ([System.Windows.Forms.ToolTipIcon]::Info)
        return
    }
    $form = New-Object System.Windows.Forms.Form
    $form.Text = (T "PermDialogTitle" @($pkg)) + " [$serial, user 0]"
    $form.Size = New-Object System.Drawing.Size(560, 480)
    $form.StartPosition = [System.Windows.Forms.FormStartPosition]::CenterScreen
    $form.TopMost = $true
    $lbl = New-Object System.Windows.Forms.Label
    $lbl.Location = New-Object System.Drawing.Point(12, 10)
    $lbl.Size = New-Object System.Drawing.Size(520, 34)
    $lbl.Text = T "PermHint"
    $form.Controls.Add($lbl)
    $clb = New-Object System.Windows.Forms.CheckedListBox
    $clb.Location = New-Object System.Drawing.Point(12, 46)
    $clb.Size = New-Object System.Drawing.Size(520, 330)
    $clb.CheckOnClick = $true
    foreach ($p in $perms) { [void]$clb.Items.Add($p.Name, [bool]$p.Granted) }
    $form.Controls.Add($clb)
    $btnApply = New-Object System.Windows.Forms.Button
    $btnApply.Text = T "PermApply"
    $btnApply.Location = New-Object System.Drawing.Point(316, 390)
    $btnApply.Size = New-Object System.Drawing.Size(110, 30)
    $btnApply.DialogResult = [System.Windows.Forms.DialogResult]::OK
    $form.Controls.Add($btnApply)
    $btnCancel = New-Object System.Windows.Forms.Button
    $btnCancel.Text = T "BtnCancel"
    $btnCancel.Location = New-Object System.Drawing.Point(432, 390)
    $btnCancel.Size = New-Object System.Drawing.Size(100, 30)
    $btnCancel.DialogResult = [System.Windows.Forms.DialogResult]::Cancel
    $form.Controls.Add($btnCancel)
    $form.CancelButton = $btnCancel
    $wanted = @{}
    try {
        $res = Invoke-WithPausedTimer { $form.ShowDialog() }
        if ($res -ne [System.Windows.Forms.DialogResult]::OK) { return }
        for ($i = 0; $i -lt $clb.Items.Count; $i++) { $wanted[[string]$clb.Items[$i]] = $clb.GetItemChecked($i) }
    } finally {
        $form.Dispose()
    }
    $changed = 0
    $failed = @()
    foreach ($p in $perms) {
        $want = [bool]$wanted[$p.Name]
        if ($want -eq [bool]$p.Granted) { continue }
        $verb = if ($want) { "grant" } else { "revoke" }
        if (-not (Test-ProfileTarget $serial)) { return }
        $result = Invoke-AdbUtf8 "-s `"$serial`" shell pm $verb --user 0 $pkg $($p.Name)" 6000
        if (-not (Test-AdbSuccess $result)) { $failed += $p.Name } else { $changed++ }
    }
    if ($failed.Count -gt 0) {
        Show-Balloon (T "PermTitle") (T "PermPartial" @($changed, ($failed -join "; "))) ([System.Windows.Forms.ToolTipIcon]::Warning)
    } else {
        Show-Balloon (T "PermTitle") (T "PermDone" @($changed, $pkg)) ([System.Windows.Forms.ToolTipIcon]::Info)
    }
}

# --- Battery optimization (Doze) exemption ---
function Switch-DozeWhitelist([string]$serial, [string]$pkg) {
    if ($pkg -notmatch '^[A-Za-z0-9_.]+$') { return }
    $out = [string](Invoke-Adb "-s `"$serial`" shell dumpsys deviceidle whitelist" 6000)
    $isUser = $false; $isSystem = $false
    foreach ($ln in ($out -split "`r?`n")) {
        $parts = $ln.Trim().Split(',')
        if ($parts.Count -ge 2 -and $parts[1] -eq $pkg) {
            if ($parts[0] -eq "user") { $isUser = $true } else { $isSystem = $true }
        }
    }
    if ($isSystem -and -not $isUser) {
        Show-Balloon (T "DozeTitle") (T "DozeSystem" @($pkg)) ([System.Windows.Forms.ToolTipIcon]::Info)
        return
    }
    $q = if ($isUser) { T "DozeAskRemove" @($pkg) } else { T "DozeAskAdd" @($pkg) }
    $ans = Invoke-WithPausedTimer { [System.Windows.Forms.MessageBox]::Show($q, (T "DozeTitle"), [System.Windows.Forms.MessageBoxButtons]::YesNo, [System.Windows.Forms.MessageBoxIcon]::Question) }
    if ($ans -ne [System.Windows.Forms.DialogResult]::Yes) { return }
    $sign = if ($isUser) { "-" } else { "+" }
    $r = [string](Invoke-Adb "-s `"$serial`" shell dumpsys deviceidle whitelist $sign$pkg" 6000 $true)
    if ($r -match '(?i)^(Added|Removed)') {
        Show-Balloon (T "DozeTitle") (T "DozeDone" @($r.Trim())) ([System.Windows.Forms.ToolTipIcon]::Info)
    } else {
        Show-Balloon (T "DozeTitle") (T "DozeFail" @($r.Trim())) ([System.Windows.Forms.ToolTipIcon]::Warning)
    }
}

# --- Port forwarding (adb reverse / forward) ---
function Show-PortForwardDialog {
    $serial = $script:ActiveSerial
    if (-not $serial) {
        Show-Balloon (T "PortTitle") (T "NoAdbConnected") ([System.Windows.Forms.ToolTipIcon]::Warning)
        return
    }
    $form = New-Object System.Windows.Forms.Form
    $form.Text = T "PortTitle"
    $form.Size = New-Object System.Drawing.Size(560, 420)
    $form.StartPosition = [System.Windows.Forms.FormStartPosition]::CenterScreen
    $form.FormBorderStyle = [System.Windows.Forms.FormBorderStyle]::FixedDialog
    $form.MaximizeBox = $false
    $form.TopMost = $true

    $lst = New-Object System.Windows.Forms.ListBox
    $lst.Location = New-Object System.Drawing.Point(12, 12)
    $lst.Size = New-Object System.Drawing.Size(520, 200)
    $lst.Font = New-Object System.Drawing.Font("Consolas", 9.5)
    $form.Controls.Add($lst)

    $cmbType = New-Object System.Windows.Forms.ComboBox
    $cmbType.DropDownStyle = [System.Windows.Forms.ComboBoxStyle]::DropDownList
    $cmbType.Location = New-Object System.Drawing.Point(12, 226)
    $cmbType.Size = New-Object System.Drawing.Size(250, 24)
    $cmbType.Items.AddRange(@((T "PortTypeReverse"), (T "PortTypeForward")))
    $cmbType.SelectedIndex = 0
    $form.Controls.Add($cmbType)

    $lblP = New-Object System.Windows.Forms.Label
    $lblP.Location = New-Object System.Drawing.Point(272, 229)
    $lblP.Size = New-Object System.Drawing.Size(120, 20)
    $lblP.Text = T "PortLblPorts"
    $form.Controls.Add($lblP)

    $tbPhone = New-Object System.Windows.Forms.TextBox
    $tbPhone.Location = New-Object System.Drawing.Point(396, 226)
    $tbPhone.Size = New-Object System.Drawing.Size(64, 24)
    $tbPhone.Text = "8080"
    $form.Controls.Add($tbPhone)

    $tbPc = New-Object System.Windows.Forms.TextBox
    $tbPc.Location = New-Object System.Drawing.Point(468, 226)
    $tbPc.Size = New-Object System.Drawing.Size(64, 24)
    $tbPc.Text = "8080"
    $form.Controls.Add($tbPc)

    $lblHint = New-Object System.Windows.Forms.Label
    $lblHint.Location = New-Object System.Drawing.Point(12, 256)
    $lblHint.Size = New-Object System.Drawing.Size(520, 48)
    $lblHint.Text = T "PortHint"
    $form.Controls.Add($lblHint)

    $btnAdd = New-Object System.Windows.Forms.Button
    $btnAdd.Text = T "PortBtnAdd"
    $btnAdd.Location = New-Object System.Drawing.Point(12, 330)
    $btnAdd.Size = New-Object System.Drawing.Size(130, 30)
    $form.Controls.Add($btnAdd)

    $btnRemove = New-Object System.Windows.Forms.Button
    $btnRemove.Text = T "PortBtnRemove"
    $btnRemove.Location = New-Object System.Drawing.Point(150, 330)
    $btnRemove.Size = New-Object System.Drawing.Size(130, 30)
    $form.Controls.Add($btnRemove)

    $btnClose = New-Object System.Windows.Forms.Button
    $btnClose.Text = T "BtnClose"
    $btnClose.Location = New-Object System.Drawing.Point(432, 330)
    $btnClose.Size = New-Object System.Drawing.Size(100, 30)
    $btnClose.Add_Click({ $form.Close() })
    $form.Controls.Add($btnClose)

    $entries = New-Object System.Collections.Generic.List[object]
    $reload = {
        $entries.Clear()
        $lst.Items.Clear()
        foreach ($ln in ([string](Invoke-Adb "-s `"$serial`" reverse --list" 4000) -split "`r?`n")) {
            if ($ln.Trim() -match '^\S+\s+(tcp:\d+)\s+(tcp:\d+)$') {
                $entries.Add(@{ Type = "reverse"; Remote = $matches[1]; Local = $matches[2] })
                [void]$lst.Items.Add((T "PortRowReverse" @($matches[1], $matches[2])))
            }
        }
        foreach ($ln in ([string](Invoke-Adb "forward --list" 4000) -split "`r?`n")) {
            $parts = $ln.Trim() -split '\s+'
            if ($parts.Count -eq 3 -and $parts[0] -eq $serial -and $parts[1] -match '^tcp:\d+$') {
                $entries.Add(@{ Type = "forward"; Local = $parts[1]; Remote = $parts[2] })
                [void]$lst.Items.Add((T "PortRowForward" @($parts[1], $parts[2])))
            }
        }
        if ($lst.Items.Count -eq 0) { [void]$lst.Items.Add((T "PortNone")) }
    }

    $btnAdd.Add_Click({
        $pp = 0; $pc = 0
        if (-not [int]::TryParse($tbPhone.Text.Trim(), [ref]$pp) -or -not [int]::TryParse($tbPc.Text.Trim(), [ref]$pc) -or $pp -lt 1 -or $pp -gt 65535 -or $pc -lt 1 -or $pc -gt 65535) {
            [System.Windows.Forms.MessageBox]::Show((T "PortInvalid"), (T "PortTitle"), [System.Windows.Forms.MessageBoxButtons]::OK, [System.Windows.Forms.MessageBoxIcon]::Warning) | Out-Null
            return
        }
        $r = if ($cmbType.SelectedIndex -eq 0) {
            Invoke-Adb "-s `"$serial`" reverse tcp:$pp tcp:$pc" 5000 $true
        } else {
            Invoke-Adb "-s `"$serial`" forward tcp:$pc tcp:$pp" 5000 $true
        }
        if ([string]$r -match '(?i)error|cannot|failed') {
            [System.Windows.Forms.MessageBox]::Show([string]$r, (T "PortTitle"), [System.Windows.Forms.MessageBoxButtons]::OK, [System.Windows.Forms.MessageBoxIcon]::Warning) | Out-Null
        }
        & $reload
    })
    $btnRemove.Add_Click({
        $i = $lst.SelectedIndex
        if ($i -lt 0 -or $i -ge $entries.Count) { return }
        $e = $entries[$i]
        if ($e.Type -eq "reverse") {
            Invoke-Adb "-s `"$serial`" reverse --remove $($e.Remote)" 4000 | Out-Null
        } else {
            Invoke-Adb "-s `"$serial`" forward --remove $($e.Local)" 4000 | Out-Null
        }
        & $reload
    })
    $form.CancelButton = $btnClose
    $form.Add_Shown({ & $reload })
    try {
        Invoke-WithPausedTimer { [void]$form.ShowDialog() } | Out-Null
    } finally {
        $lst.Font.Dispose()
        $form.Dispose()
    }
}

# --- OTA sideload (phone in Recovery -> "Apply update from ADB") ---
function Start-OtaSideload {
    $intro = Invoke-WithPausedTimer {
        [System.Windows.Forms.MessageBox]::Show((T "SideloadIntro"), (T "SideloadTitle"), [System.Windows.Forms.MessageBoxButtons]::OKCancel, [System.Windows.Forms.MessageBoxIcon]::Information)
    }
    if ($intro -ne [System.Windows.Forms.DialogResult]::OK) { return }
    $out = [string](Invoke-Adb "devices" 4000)
    $ser = $null
    foreach ($ln in ($out -split "`r?`n")) {
        if ($ln.Trim() -match '^(\S+)\s+sideload$') { if ($ser) { $ser = $null; break }; $ser = $matches[1] }
    }
    if (-not $ser) {
        Invoke-WithPausedTimer {
            [System.Windows.Forms.MessageBox]::Show((T "SideloadNoDevice"), (T "SideloadTitle"), [System.Windows.Forms.MessageBoxButtons]::OK, [System.Windows.Forms.MessageBoxIcon]::Warning) | Out-Null
        } | Out-Null
        return
    }
    $dlg = New-Object System.Windows.Forms.OpenFileDialog
    $dlg.Title = T "SideloadPick"
    $dlg.Filter = "OTA (*.zip)|*.zip"
    $zip = $null
    try {
        $res = Invoke-WithPausedTimer { $dlg.ShowDialog() }
        if ($res -ne [System.Windows.Forms.DialogResult]::OK) { return }
        $zip = $dlg.FileName
    } finally {
        $dlg.Dispose()
    }
    $name = Split-Path $zip -Leaf
    $size = Format-FileSize ((Get-Item -LiteralPath $zip).Length)
    $ans = Invoke-WithPausedTimer {
        [System.Windows.Forms.MessageBox]::Show((T "SideloadConfirm" @($name, $size, $ser)), (T "SideloadTitle"), [System.Windows.Forms.MessageBoxButtons]::YesNo, [System.Windows.Forms.MessageBoxIcon]::Warning, [System.Windows.Forms.MessageBoxDefaultButton]::Button2)
    }
    if ($ans -ne [System.Windows.Forms.DialogResult]::Yes) { return }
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

function Get-UadListPath { return (Join-Path (Get-AppDataDir) "uad_lists.json") }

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

function Update-UadList {
    $tmp = Join-Path $env:TEMP ("adb_monitor_uad_" + [guid]::NewGuid().ToString("N") + ".json")
    Show-Balloon (T "UadTitle") (T "UadDownloading") ([System.Windows.Forms.ToolTipIcon]::Info)
    try {
        [Net.ServicePointManager]::SecurityProtocol = [Net.SecurityProtocolType]::Tls12
        $wc = New-Object System.Net.WebClient
        $wc.Headers.Add("User-Agent", "ADB-Monitor/$($script:AppVersion)")
        try {
            $task = $wc.DownloadFileTaskAsync($script:UadListUrl, $tmp)
        if (-not (Wait-UiOperation $task 120000)) { $wc.CancelAsync() }
            if (-not $task.IsCompleted -or $task.IsFaulted -or $task.IsCanceled) {
                $why = if ($task.Exception) { $task.Exception.GetBaseException().Message } else { "timeout" }
                throw $why
            }
        } finally {
            $wc.Dispose()
        }
        $map = ConvertFrom-UadJson ([System.IO.File]::ReadAllText($tmp, [System.Text.Encoding]::UTF8))
        if ($map.Count -lt 100) { throw (T "UadInvalid") }
        Copy-Item -LiteralPath $tmp -Destination (Get-UadListPath) -Force
        $script:UadList = $map
        Show-Balloon (T "UadTitle") (T "UadDone" @($map.Count)) ([System.Windows.Forms.ToolTipIcon]::Info)
    } catch {
        Write-AppLog "Update-UadList" $_
        Show-Balloon (T "UadTitle") (T "UadFail" @($_.Exception.Message)) ([System.Windows.Forms.ToolTipIcon]::Error)
    } finally {
        if (Test-Path -LiteralPath $tmp) { Remove-Item -LiteralPath $tmp -Force -ErrorAction SilentlyContinue }
    }
}

function Get-UadEntry([string]$pkg) {
    if (-not (Import-UadList)) { return $null }
    if ($script:UadList.ContainsKey($pkg)) { return $script:UadList[$pkg] }
    return $null
}

function Get-PackageRisk([string]$pkg) {
    if ($script:CriticalPackages -contains $pkg) { return @{ Level = "Blocked"; Reason = (T "RiskCritical") } }
    $u = Get-UadEntry $pkg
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
        [System.Windows.Forms.MessageBox]::Show((T "RiskBlockedMsg" @($pkg, $actionLabel, $risk.Reason)), (T "AppMgrTitle"), [System.Windows.Forms.MessageBoxButtons]::OK, [System.Windows.Forms.MessageBoxIcon]::Stop) | Out-Null
        return $false
    }
    if ($risk.Level -eq "Warn") {
        $ans = [System.Windows.Forms.MessageBox]::Show((T "RiskWarnMsg" @($pkg, $actionLabel, $risk.Reason)), (T "AppMgrTitle"), [System.Windows.Forms.MessageBoxButtons]::YesNo, [System.Windows.Forms.MessageBoxIcon]::Warning, [System.Windows.Forms.MessageBoxDefaultButton]::Button2)
        return ($ans -eq [System.Windows.Forms.DialogResult]::Yes)
    }
    return $true
}

function Get-PackageInfoLine([string]$pkg) {
    $u = Get-UadEntry $pkg
    $risk = Get-PackageRisk $pkg
    $txt = ""
    if ($u) {
        $desc = ([string]$u.Description -replace '\s+', ' ').Trim()
        if ($desc.Length -gt 170) { $desc = $desc.Substring(0, 170) + "..." }
        $txt = "UAD: $($u.Removal) ($($u.List)) - $desc"
    } elseif ($null -ne $script:UadList -and $script:UadList.Count -gt 0) {
        $txt = T "UadUnknownPkg"
    } else {
        $txt = T "UadNoList"
    }
    if ($risk.Level -eq "Blocked") { $txt = "[" + (T "RiskTagBlocked") + "] " + $txt } elseif ($risk.Level -eq "Warn") { $txt = "[" + (T "RiskTagWarn") + "] " + $txt }
    return $txt
}

# --- scrcpy: version check, recording with audio, camera, separate app window, OTG ---
function Get-ScrcpyVersion {
    if (-not $script:ScrcpyPath) { return $null }
    if ($script:ScrcpyVersionFor -eq $script:ScrcpyPath -and $script:ScrcpyVersion) { return $script:ScrcpyVersion }
    $r = Invoke-ToolCapture $script:ScrcpyPath "--version" 8000
    $v = $null
    if ($r.Text -match 'scrcpy\s+v?(\d+\.\d+(?:\.\d+)?)') {
        try { $v = ConvertTo-Version4 $matches[1] } catch {}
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

function Start-ScrcpyExtra([string]$mode) {
    if ($mode -eq "audiorec" -and $script:ScrcpyRecProcess) { Stop-ScrcpyRecording; return }
    if (-not $script:ActiveSerial) {
        Show-Balloon "scrcpy" (T "NoAdbConnected") ([System.Windows.Forms.ToolTipIcon]::Warning)
        return
    }
    if (-not (Find-Scrcpy)) { return }
    $serial = $script:ActiveSerial
    try {
        switch ($mode) {
            "audiorec" {
                if (-not (Test-ScrcpyAtLeast "2.0")) { return }
                $v = Get-ScrcpyVersion
                $noWin = if ($v -and $v -lt (ConvertTo-Version4 "2.5")) { "--no-display" } else { "--no-playback" }
                $audio = if ($script:DeviceCaps -and $script:DeviceCaps.Sdk -gt 0 -and $script:DeviceCaps.Sdk -lt 30) { " --no-audio" } else { "" }
                $safeModel = Get-SafeFileName $script:ActiveModel
                $recPath = Join-Path ([Environment]::GetFolderPath("Desktop")) ("ScrcpyRec_${safeModel}_" + (Get-Date).ToString("yyyy-MM-dd_HH-mm-ss") + ".mkv")
                # MKV stays playable even when the recording is stopped abruptly
                $script:ScrcpyRecProcess = Start-HiddenTool $script:ScrcpyPath "-s `"$serial`" $noWin --record=`"$recPath`" --record-format=mkv$audio"
                $script:ScrcpyRecPath = $recPath
                $itemScrcpyAudioRec.Text = T "MenuScrcpyAudioRecStop"
                Show-Balloon (T "ScrcpyRecStartTitle") (T "ScrcpyAudioRecStarted" @((Split-Path $recPath -Leaf))) ([System.Windows.Forms.ToolTipIcon]::Info)
            }
            "camera" {
                if (-not (Test-ScrcpyAtLeast "2.2") -or -not (Test-AndroidAtLeast 31 "Android 12")) { return }
                $p = Start-HiddenTool $script:ScrcpyPath "-s `"$serial`" --video-source=camera --no-audio"
                if ($p) { $p.Dispose() }
            }
            "newdisplay" {
                if (-not (Test-ScrcpyAtLeast "3.0") -or -not (Test-AndroidAtLeast 29 "Android 10")) { return }
                $pkg = Show-CommandInputDialog (T "ScrcpyNewDispTitle") (T "ScrcpyNewDispPrompt") ""
                if ($null -eq $pkg) { return }
                $pkg = $pkg.Trim()
                $extra = ""
                if ($pkg) {
                    if ($pkg -notmatch '^[A-Za-z0-9_.]+$') {
                        Show-Balloon "scrcpy" (T "PhoneValueInvalid") ([System.Windows.Forms.ToolTipIcon]::Warning)
                        return
                    }
                    $extra = " --start-app=$pkg"
                }
                $p = Start-HiddenTool $script:ScrcpyPath "-s `"$serial`" --new-display$extra"
                if ($p) { $p.Dispose() }
            }
            "otg" {
                if (-not (Test-ScrcpyAtLeast "1.24")) { return }
                if ($serial -like "*:*") {
                    Show-Balloon "scrcpy OTG" (T "OtgUsbOnly") ([System.Windows.Forms.ToolTipIcon]::Warning)
                    return
                }
                if (Test-UpdateBusy) {
                    Show-Balloon 'ADB Monitor' (T 'BusyJobs') ([Windows.Forms.ToolTipIcon]::Warning)
                    return
                }
                $ans = Invoke-WithPausedTimer {
                    [System.Windows.Forms.MessageBox]::Show((T "OtgConfirm"), "scrcpy OTG", [System.Windows.Forms.MessageBoxButtons]::YesNo, [System.Windows.Forms.MessageBoxIcon]::Question)
                }
                if ($ans -ne [System.Windows.Forms.DialogResult]::Yes) { return }
                # OTG needs exclusive USB access: pause everything that talks to adb until scrcpy closes
                Stop-DeviceProbe
                Stop-DeviceTracker
                Stop-CrashWatcher
                Invoke-Adb "kill-server" 4000 | Out-Null
                $script:OtgProcess = Start-HiddenTool $script:ScrcpyPath "--otg -s `"$serial`""
                $notify.Icon = $iconWarning
                Set-TrayText (T "OtgTray")
                $itemStatus.Text = T "OtgTray"
                Show-Balloon "scrcpy OTG" (T "OtgStarted") ([System.Windows.Forms.ToolTipIcon]::Info)
            }
        }
    } catch {
        Write-AppLog "Start-ScrcpyExtra $mode" $_
        Show-Balloon (T "ScrcpyErrTitle") $_.Exception.Message ([System.Windows.Forms.ToolTipIcon]::Error)
    }
}

function Stop-ScrcpyRecording {
    $p = $script:ScrcpyRecProcess
    $path = $script:ScrcpyRecPath
    $script:ScrcpyRecProcess = $null
    $script:ScrcpyRecPath = $null
    if ($itemScrcpyAudioRec) { $itemScrcpyAudioRec.Text = T "MenuScrcpyAudioRec" }
    Stop-ToolProcess $p
    if ($path -and (Test-Path -LiteralPath $path) -and (Get-Item -LiteralPath $path).Length -gt 1024) {
        Show-Balloon (T "RecSavedTitle") (T "RecSavedBody" @((Split-Path $path -Leaf), (Format-FileSize ((Get-Item -LiteralPath $path).Length)))) ([System.Windows.Forms.ToolTipIcon]::Info)
        Show-SavedLogInExplorer $path
    } elseif ($path) {
        Show-Balloon (T "ScrcpyErrTitle") (T "ScrcpyRecEmpty") ([System.Windows.Forms.ToolTipIcon]::Warning)
    }
}

# --- gnirehtet: phone uses the PC's internet over USB (reverse tethering) ---
function Switch-Gnirehtet {
    if ($script:GnirehtetProcess) { Stop-Gnirehtet $true; return }
    if (-not $script:ActiveSerial) {
        Show-Balloon "gnirehtet" (T "NoAdbConnected") ([System.Windows.Forms.ToolTipIcon]::Warning)
        return
    }
    if (-not (Find-Gnirehtet)) {
        $picked = Select-ExeManual (T "SelectGnirTitle") "gnirehtet.exe|gnirehtet.exe" $script:GnirehtetConfigFile
        if (-not $picked) { return }
        $script:GnirehtetPath = $picked
    }
    $dir = Split-Path -Parent $script:GnirehtetPath
    if (-not (Test-Path -LiteralPath (Join-Path $dir "gnirehtet.apk"))) {
        Show-Balloon "gnirehtet" (T "GnirNoApk") ([System.Windows.Forms.ToolTipIcon]::Warning)
        return
    }
    try {
        $script:GnirehtetSerial = $script:ActiveSerial
        $script:GnirehtetProcess = Start-HiddenTool $script:GnirehtetPath "run `"$($script:ActiveSerial)`"" $dir
        $itemGnirehtet.Text = T "MenuGnirehtetStop"
        Show-Balloon "gnirehtet" (T "GnirStarted") ([System.Windows.Forms.ToolTipIcon]::Info)
    } catch {
        Write-AppLog "gnirehtet start" $_
        Show-Balloon "gnirehtet" $_.Exception.Message ([System.Windows.Forms.ToolTipIcon]::Error)
        $script:GnirehtetProcess = $null
    }
}

function Stop-Gnirehtet([bool]$notifyUser = $false) {
    $p = $script:GnirehtetProcess
    $ser = $script:GnirehtetSerial
    $script:GnirehtetProcess = $null
    if ($itemGnirehtet) { $itemGnirehtet.Text = T "MenuGnirehtet" }
    Stop-ToolProcess $p
    if ($ser -and $script:GnirehtetPath) {
        Invoke-ToolCapture $script:GnirehtetPath "stop `"$ser`"" 8000 (Split-Path -Parent $script:GnirehtetPath) | Out-Null
    }
    if ($notifyUser) { Show-Balloon "gnirehtet" (T "GnirStopped") ([System.Windows.Forms.ToolTipIcon]::Info) }
}

# --- Watch external tools that may end by themselves ---
function Update-ExternalTools {
    if ($script:ScrcpyRecProcess -and $script:ScrcpyRecProcess.HasExited) { Stop-ScrcpyRecording }
    if ($script:GnirehtetProcess -and $script:GnirehtetProcess.HasExited) {
        $p = $script:GnirehtetProcess
        $script:GnirehtetProcess = $null
        try { $p.Dispose() } catch {}
        if ($itemGnirehtet) { $itemGnirehtet.Text = T "MenuGnirehtet" }
        Show-Balloon "gnirehtet" (T "GnirStopped") ([System.Windows.Forms.ToolTipIcon]::Info)
    }
    if ($script:OtgProcess -and $script:OtgProcess.HasExited) {
        $p = $script:OtgProcess
        $script:OtgProcess = $null
        try { $p.Dispose() } catch {}
        Invoke-Adb "start-server" 6000 | Out-Null
        $script:TrackerLastStart = [DateTime]::MinValue
        $script:LastState = "retry"
        Show-Balloon "scrcpy OTG" (T "OtgEnded") ([System.Windows.Forms.ToolTipIcon]::Info)
        if ($timer -and $timer.Enabled) { Update-AdbStatus $false }
    }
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

function Invoke-SmartPlugWith([string]$type, [string]$plugHost, [string]$entity, [string]$token, [bool]$on) {
    $req = Get-SmartPlugRequest $type $plugHost $entity $on
    if (-not $req) { return @{ Ok = $false; Msg = (T "PlugBadConfig") } }
    try {
        $headers = @{}
        if ($req.Token) {
            if (-not $token) { return @{ Ok = $false; Msg = (T "PlugNoToken") } }
            $headers["Authorization"] = "Bearer $token"
            if ($req.Uri -notmatch '^https://') { return @{ Ok = $false; Msg = (T 'PlugBadConfig') } }
        }
        $params = @{ Uri = $req.Uri; Method = $req.Method; MaximumRedirection = 0; TimeoutSec = 5; UseBasicParsing = $true; Headers = $headers; ErrorAction = "Stop" }
        if ($req.Body) { $params["Body"] = $req.Body; $params["ContentType"] = "application/json" }
        $resp = Invoke-WebRequest @params
        $code = [int]$resp.StatusCode
        return @{ Ok = ($code -ge 200 -and $code -lt 300); Msg = "HTTP $code" }
    } catch {
        Write-AppLog "Smart plug request" $_
        return @{ Ok = $false; Msg = $_.Exception.Message }
    }
}

function Invoke-SmartPlug([bool]$on) {
    if (-not $script:PlugType -or $script:PlugType -eq "None") { return @{ Ok = $false; Msg = "" } }
    if ($script:PlugType -eq 'HomeAssistant' -and $script:PlugHost.TrimEnd('/') -ne $script:PlugOrigin) {
        return @{ Ok = $false; Msg = (T 'PlugNoToken') }
    }
    return (Invoke-SmartPlugWith $script:PlugType $script:PlugHost $script:PlugEntity (Get-PlugToken) $on)
}

function Show-SmartPlugDialog {
    if (@($script:Recovery.Values | Where-Object { $_.Kind -eq 'plug' }).Count) {
        Show-Balloon 'ADB Monitor' (T 'RestorePending') ([Windows.Forms.ToolTipIcon]::Warning)
        return
    }
    $types = @("None", "Shelly1", "Shelly2", "Tasmota", "HomeAssistant")
    $form = New-Object System.Windows.Forms.Form
    $form.Text = T "PlugTitle"
    $form.Size = New-Object System.Drawing.Size(560, 400)
    $form.StartPosition = [System.Windows.Forms.FormStartPosition]::CenterScreen
    $form.FormBorderStyle = [System.Windows.Forms.FormBorderStyle]::FixedDialog
    $form.MaximizeBox = $false
    $form.TopMost = $true

    $y = 14
    $mkLabel = {
        param([string]$text, [int]$top)
        $l = New-Object System.Windows.Forms.Label
        $l.Location = New-Object System.Drawing.Point(14, ($top + 3))
        $l.Size = New-Object System.Drawing.Size(150, 20)
        $l.Text = $text
        $form.Controls.Add($l)
    }
    & $mkLabel (T "PlugLblType") $y
    $cmb = New-Object System.Windows.Forms.ComboBox
    $cmb.DropDownStyle = [System.Windows.Forms.ComboBoxStyle]::DropDownList
    $cmb.Location = New-Object System.Drawing.Point(170, $y)
    $cmb.Size = New-Object System.Drawing.Size(360, 24)
    $cmb.Items.AddRange(@((T "PlugTypeNone"), "Shelly (Gen1)", "Shelly Plus / Pro (Gen2+)", "Tasmota", "Home Assistant"))
    $idx = [Array]::IndexOf($types, [string]$script:PlugType)
    $cmb.SelectedIndex = if ($idx -ge 0) { $idx } else { 0 }
    $form.Controls.Add($cmb)

    $y += 36
    & $mkLabel (T "PlugLblHost") $y
    $tbHost = New-Object System.Windows.Forms.TextBox
    $tbHost.Location = New-Object System.Drawing.Point(170, $y)
    $tbHost.Size = New-Object System.Drawing.Size(360, 24)
    $tbHost.Text = $script:PlugHost
    $form.Controls.Add($tbHost)

    $y += 36
    & $mkLabel (T "PlugLblEntity") $y
    $tbEntity = New-Object System.Windows.Forms.TextBox
    $tbEntity.Location = New-Object System.Drawing.Point(170, $y)
    $tbEntity.Size = New-Object System.Drawing.Size(360, 24)
    $tbEntity.Text = $script:PlugEntity
    $form.Controls.Add($tbEntity)

    $y += 36
    & $mkLabel (T "PlugLblToken") $y
    $tbToken = New-Object System.Windows.Forms.TextBox
    $tbToken.Location = New-Object System.Drawing.Point(170, $y)
    $tbToken.Size = New-Object System.Drawing.Size(360, 24)
    $tbToken.UseSystemPasswordChar = $true
    $form.Controls.Add($tbToken)

    $y += 30
    $lblTok = New-Object System.Windows.Forms.Label
    $lblTok.Location = New-Object System.Drawing.Point(170, $y)
    $lblTok.Size = New-Object System.Drawing.Size(360, 32)
    $lblTok.Text = if ($script:PlugTokenEnc) { T "PlugTokenSaved" } else { T "PlugTokenHint" }
    $form.Controls.Add($lblTok)

    $y += 36
    $chkAuto = New-Object System.Windows.Forms.CheckBox
    $chkAuto.Location = New-Object System.Drawing.Point(14, $y)
    $chkAuto.Size = New-Object System.Drawing.Size(516, 22)
    $chkAuto.Text = T "PlugAutoOn"
    $chkAuto.Checked = $script:PlugAutoOn
    $form.Controls.Add($chkAuto)

    $y += 28
    $lblHelp = New-Object System.Windows.Forms.Label
    $lblHelp.Location = New-Object System.Drawing.Point(14, $y)
    $lblHelp.Size = New-Object System.Drawing.Size(516, 48)
    $lblHelp.Text = T "PlugHelp"
    $form.Controls.Add($lblHelp)

    $tokenFor = {
        if ($tbToken.Text) { return $tbToken.Text }
        if ($tbHost.Text.Trim().TrimEnd('/') -eq $script:PlugOrigin) { return (Get-PlugToken) }
        return ''
    }
    $btnOff = New-Object System.Windows.Forms.Button
    $btnOff.Text = T "PlugTestOff"
    $btnOff.Location = New-Object System.Drawing.Point(14, 310)
    $btnOff.Size = New-Object System.Drawing.Size(110, 30)
    $btnOff.Add_Click({
        $r = Invoke-SmartPlugWith $types[$cmb.SelectedIndex] $tbHost.Text $tbEntity.Text (& $tokenFor) $false
        [System.Windows.Forms.MessageBox]::Show((T "PlugTestResult" @($r.Msg)), (T "PlugTitle"), [System.Windows.Forms.MessageBoxButtons]::OK, $(if ($r.Ok) { [System.Windows.Forms.MessageBoxIcon]::Information } else { [System.Windows.Forms.MessageBoxIcon]::Warning })) | Out-Null
    })
    $form.Controls.Add($btnOff)
    $btnOn = New-Object System.Windows.Forms.Button
    $btnOn.Text = T "PlugTestOn"
    $btnOn.Location = New-Object System.Drawing.Point(130, 310)
    $btnOn.Size = New-Object System.Drawing.Size(110, 30)
    $btnOn.Add_Click({
        $r = Invoke-SmartPlugWith $types[$cmb.SelectedIndex] $tbHost.Text $tbEntity.Text (& $tokenFor) $true
        [System.Windows.Forms.MessageBox]::Show((T "PlugTestResult" @($r.Msg)), (T "PlugTitle"), [System.Windows.Forms.MessageBoxButtons]::OK, $(if ($r.Ok) { [System.Windows.Forms.MessageBoxIcon]::Information } else { [System.Windows.Forms.MessageBoxIcon]::Warning })) | Out-Null
    })
    $form.Controls.Add($btnOn)

    $btnSave = New-Object System.Windows.Forms.Button
    $btnSave.Text = T "BtnSave"
    $btnSave.Location = New-Object System.Drawing.Point(314, 310)
    $btnSave.Size = New-Object System.Drawing.Size(105, 30)
    $btnSave.DialogResult = [System.Windows.Forms.DialogResult]::OK
    $form.Controls.Add($btnSave)
    $btnCancel = New-Object System.Windows.Forms.Button
    $btnCancel.Text = T "BtnCancel"
    $btnCancel.Location = New-Object System.Drawing.Point(425, 310)
    $btnCancel.Size = New-Object System.Drawing.Size(105, 30)
    $btnCancel.DialogResult = [System.Windows.Forms.DialogResult]::Cancel
    $form.Controls.Add($btnCancel)
    $form.CancelButton = $btnCancel

    try {
        $res = Invoke-WithPausedTimer { $form.ShowDialog() }
        if ($res -ne [System.Windows.Forms.DialogResult]::OK) { return }
        $newType = $types[$cmb.SelectedIndex]
        if ($newType -ne "None" -and -not (Get-SmartPlugRequest $newType $tbHost.Text $tbEntity.Text $false)) {
            [System.Windows.Forms.MessageBox]::Show((T "PlugBadConfig"), (T "PlugTitle"), [System.Windows.Forms.MessageBoxButtons]::OK, [System.Windows.Forms.MessageBoxIcon]::Warning) | Out-Null
            return
        }
        if ($newType -eq 'HomeAssistant' -and -not (& $tokenFor)) {
            Show-Balloon (T 'PlugTitle') (T 'PlugNoToken') ([Windows.Forms.ToolTipIcon]::Warning)
            return
        }
        $script:PlugType   = $newType
        $script:PlugHost   = $tbHost.Text.Trim()
        $script:PlugEntity = $tbEntity.Text.Trim()
        $script:PlugAutoOn = $chkAuto.Checked
        if ($tbToken.Text) { Set-PlugToken $tbToken.Text }
        if ($newType -ne "HomeAssistant") { $script:PlugTokenEnc = "" }
        Save-MonitorConfig
        if (-not $script:ConfigSaved) { return }
        Show-Balloon (T "PlugTitle") (T "PlugSaved") ([System.Windows.Forms.ToolTipIcon]::Info)
    } finally {
        $form.Dispose()
    }
}

# --- Self-update integrity: SHA-256 from GitHub (asset digest or checksum file) ---
function Get-Sha256FromChecksumText([string]$text, [string]$fileName, [bool]$allowBareHash = $true) {
    $lines = @(([string]$text -split "`r?`n") | Where-Object { $_.Trim() })
    $hashes = @()
    foreach ($ln in $lines) {
        if ($ln -match '^\s*([0-9a-fA-F]{64})\s+\*?(.+?)\s*$') {
            if ($matches[2] -ieq $fileName) { return $matches[1].ToLowerInvariant() }
            $hashes += $matches[1]
        } elseif ($ln -match '^\s*([0-9a-fA-F]{64})\s*$') {
            $hashes += $matches[1]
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
    if ($side -and $side.browser_download_url) {
        try {
            $resp = Invoke-WebRequest -Uri ([string]$side.browser_download_url) -UseBasicParsing -TimeoutSec 15 -Headers @{ "User-Agent" = "ADB-Monitor/$($script:AppVersion)" } -ErrorAction Stop
            $txt = $resp.Content
            if ($txt -is [byte[]]) { $txt = [System.Text.Encoding]::UTF8.GetString($txt) }
            return (Get-Sha256FromChecksumText ([string]$txt) ([string]$asset.name) ($side.name -ieq ($asset.name + ".sha256")))
        } catch {
            Write-AppLog "Checksum download" $_
        }
    }
    return $null
}

# Disconnect host sessions and request USB mode for classic tcpip connections.
function Disconnect-AdbWifiSecure {
    $ok = $true
    foreach ($d in @($script:ConnectedDevices)) {
        if ($d.Type -eq "Wi-Fi" -and $d.Serial -match ':5555$') {
            # The host cannot independently verify the phone's listening ports.
            if (-not (Test-AdbSuccess (Invoke-AdbUtf8 "-s `"$($d.Serial)`" usb" 5000))) { $ok = $false }
        }
    }
    $disconnect = Invoke-AdbUtf8 'disconnect' 4000
    $check = Invoke-AdbUtf8 'devices' 4000
    return ($ok -and (Test-AdbSuccess $disconnect) -and $check.Success -and $check.Output -notmatch '(?m)^\S+:\d+\s+')
}

# --- mDNS discovery of phones with Wireless debugging (Android 11+) ---
function ConvertFrom-MdnsServices([string]$text) {
    $list = @()
    foreach ($raw in ([string]$text -split "`r?`n")) {
        if ($raw -match '^\s*(\S+)\s+(_adb-tls-connect|_adb-tls-pairing|_adb)\._tcp\.?\s+(\d{1,3}(?:\.\d{1,3}){3}):(\d{1,5})\s*$') {
            $kind = switch ($matches[2]) { "_adb-tls-pairing" { "pair" } default { "connect" } }
            $list += @{ Name = $matches[1]; Kind = $kind; Address = "$($matches[3]):$($matches[4])" }
        }
    }
    return $list
}

function Show-MdnsDiscoveryDialog {
    $form = New-Object System.Windows.Forms.Form
    $form.Text = T "MdnsTitle"
    $form.Size = New-Object System.Drawing.Size(560, 380)
    $form.StartPosition = [System.Windows.Forms.FormStartPosition]::CenterScreen
    $form.FormBorderStyle = [System.Windows.Forms.FormBorderStyle]::FixedDialog
    $form.MaximizeBox = $false
    $form.TopMost = $true
    $lbl = New-Object System.Windows.Forms.Label
    $lbl.Location = New-Object System.Drawing.Point(12, 10)
    $lbl.Size = New-Object System.Drawing.Size(520, 48)
    $lbl.Text = T "MdnsHint"
    $form.Controls.Add($lbl)
    $lst = New-Object System.Windows.Forms.ListBox
    $lst.Location = New-Object System.Drawing.Point(12, 62)
    $lst.Size = New-Object System.Drawing.Size(520, 220)
    $form.Controls.Add($lst)
    $btnRefresh = New-Object System.Windows.Forms.Button
    $btnRefresh.Text = T "BtnRefresh"
    $btnRefresh.Location = New-Object System.Drawing.Point(12, 292)
    $btnRefresh.Size = New-Object System.Drawing.Size(110, 30)
    $form.Controls.Add($btnRefresh)
    $btnGo = New-Object System.Windows.Forms.Button
    $btnGo.Text = T "MdnsConnect"
    $btnGo.Location = New-Object System.Drawing.Point(130, 292)
    $btnGo.Size = New-Object System.Drawing.Size(170, 30)
    $form.Controls.Add($btnGo)
    $btnClose = New-Object System.Windows.Forms.Button
    $btnClose.Text = T "BtnClose"
    $btnClose.Location = New-Object System.Drawing.Point(432, 292)
    $btnClose.Size = New-Object System.Drawing.Size(100, 30)
    $btnClose.Add_Click({ $form.Close() })
    $form.Controls.Add($btnClose)
    $found = New-Object System.Collections.Generic.List[object]
    $reload = {
        $form.Cursor = [System.Windows.Forms.Cursors]::WaitCursor
        try {
            $found.Clear()
            $lst.Items.Clear()
            $chk = [string](Invoke-Adb "mdns check" 5000 $true)
            foreach ($svc in @(ConvertFrom-MdnsServices (Invoke-Adb "mdns services" 6000))) {
                $found.Add($svc)
                $tag = if ($svc.Kind -eq "pair") { T "MdnsTagPair" } else { T "MdnsTagConnect" }
                [void]$lst.Items.Add("[$tag]  $($svc.Address)   $($svc.Name)")
            }
            if ($found.Count -eq 0) {
                [void]$lst.Items.Add((T "MdnsNone"))
                if ($chk -match '(?i)error|unknown|not') { [void]$lst.Items.Add(($chk -split "`r?`n")[0]) }
            }
        } finally {
            $form.Cursor = [System.Windows.Forms.Cursors]::Default
        }
    }
    $btnRefresh.Add_Click($reload)
    $btnGo.Add_Click({
        $i = $lst.SelectedIndex
        if ($i -lt 0 -or $i -ge $found.Count) { return }
        $svc = $found[$i]
        if ($svc.Kind -eq "pair") {
            $script:MdnsPairAddress = $svc.Address
            $form.Close()
            return
        }
        $r = [string](Invoke-Adb "connect $($svc.Address)" 8000 $true)
        if ($r -match '(?i)connected to') {
            Show-Balloon "ADB Wi-Fi" (T "MdnsConnected" @($svc.Address)) ([System.Windows.Forms.ToolTipIcon]::Info)
            $form.Close()
        } else {
            [System.Windows.Forms.MessageBox]::Show((T "MdnsConnectFail" @($svc.Address, $r)), (T "MdnsTitle"), [System.Windows.Forms.MessageBoxButtons]::OK, [System.Windows.Forms.MessageBoxIcon]::Warning) | Out-Null
        }
    })
    $form.CancelButton = $btnClose
    $form.Add_Shown($reload)
    $script:MdnsPairAddress = $null
    try {
        Invoke-WithPausedTimer { [void]$form.ShowDialog() } | Out-Null
    } finally {
        $form.Dispose()
    }
    if ($script:MdnsPairAddress) {
        $addr = $script:MdnsPairAddress
        $script:MdnsPairAddress = $null
        Pair-AdbWifi11 $addr
    } else {
        $script:LastState = "retry"
        if ($timer -and $timer.Enabled) { Update-AdbStatus $false }
    }
}

# --- Completion of background adb jobs (push / install / pulls / bridge start) ---
function Complete-AdbChain($task) {
    $ctx = $task.Ctx
    $results = @($task.Results | ForEach-Object { $_ })
    if ($script:RecentJobs -is [Collections.Queue]) {
        $state = if ($task.Cancelled) { T 'Interrupted' } elseif ($results.Count -ne $task.ArgList.Count -or
            ($task.Kind -eq 'apk' -and $results[0].Text -notmatch '(?m)^Success\s*$') -or
            @($results | Where-Object { $null -eq $_.ExitCode -or $_.ExitCode -ne 0 }).Count) { T 'NotVerified' } else { T 'ProcessDone' }
        $file = if ($task.Kind -eq 'recpull') { $ctx.Local } elseif ($task.Kind -eq 'apkpull') { $ctx.Targets | Select-Object -First 1 }
        $script:RecentJobs.Enqueue(@{
            Text=("{0:HH:mm:ss}   {1}   {2}   {3}" -f (Get-Date),$ctx.Serial,$task.Kind,$state)
            File=$file
        })
        while ($script:RecentJobs.Count -gt 20) { [void]$script:RecentJobs.Dequeue() }
    }
    if ($task.Cancelled) {
        if ($ctx.TempDir) { Remove-TempDirSafe $ctx.TempDir }
        Show-Balloon 'ADB Monitor' (T 'Interrupted') ([Windows.Forms.ToolTipIcon]::Warning)
        return
    }
    switch ($task.Kind) {
        "push" {
            $okCount = 0
            $lastErr = ""
            for ($i = 0; $i -lt $results.Count; $i++) {
                if (Test-AdbTransferOk $results[$i]) {
                    $okCount++
                    $leaf = [string]$ctx.Leafs[$i]
                    $uriLeaf = [System.Uri]::EscapeDataString($leaf).Replace("'", "%27")
                    Invoke-Adb "-s `"$($ctx.Serial)`" shell `"am broadcast -a android.intent.action.MEDIA_SCANNER_SCAN_FILE -d 'file:///sdcard/Download/$uriLeaf'`"" 3000 | Out-Null
                } else {
                    $lastErr = ([string]$results[$i].Text -replace '\s+', ' ').Trim()
                }
            }
            if ($lastErr.Length -gt 160) { $lastErr = $lastErr.Substring(0, 160) + "..." }
            if ($okCount -gt 0 -and $okCount -eq $results.Count) {
                Show-Balloon (T "PushDoneTitle") (T "PushDoneBody" @($okCount, $results.Count)) ([System.Windows.Forms.ToolTipIcon]::Info)
            } elseif ($okCount -gt 0) {
                Show-Balloon (T "PushDoneTitle") ((T "PushDoneBody" @($okCount, $results.Count)) + " | " + $lastErr) ([System.Windows.Forms.ToolTipIcon]::Warning)
            } else {
                Show-Balloon (T "PushErrTitle") (T "PushErrBody" @($lastErr)) ([System.Windows.Forms.ToolTipIcon]::Error)
            }
        }
        "apk" {
            if ($ctx.TempDir) { Remove-TempDirSafe $ctx.TempDir }
            $txt = if ($results.Count -gt 0) { [string]$results[0].Text } else { "" }
            if ($results[0].ExitCode -eq 0 -and $txt -cmatch '(?m)^Success\s*$') {
                # Optional OBB data (XAPK): every push after the install must be verified too
                $obbPush = @($results | Select-Object -Skip 1 | Where-Object { [string]$_.Args -match ' push ' })
                $obbBad = @($obbPush | Where-Object { -not (Test-AdbTransferOk $_) })
                $expected = @($task.ArgList | Where-Object { $_ -match ' push ' }).Count
                if ($obbBad.Count -gt 0 -or $obbPush.Count -lt $expected) {
                    Show-Balloon (T "ApkDoneTitle") (T "ApkObbFail" @($ctx.Name)) ([System.Windows.Forms.ToolTipIcon]::Warning)
                } else {
                    Show-Balloon (T "ApkDoneTitle") (T "ApkDoneBody" @($ctx.Name)) ([System.Windows.Forms.ToolTipIcon]::Info)
                }
            } else {
                $why = ($txt -replace '\s+', ' ').Trim()
                if ($why.Length -gt 160) { $why = $why.Substring(0, 160) + "..." }
                Show-Balloon (T "ApkErrTitle") (T "ApkErrBody" @($ctx.Name, $why)) ([System.Windows.Forms.ToolTipIcon]::Error)
            }
        }
        "bundle" {
            if ($ctx.TempDir) { Remove-TempDirSafe $ctx.TempDir }
            $allOk = ($results.Count -eq @($task.ArgList).Count)
            foreach ($r in $results) { if ($r.ExitCode -ne 0) { $allOk = $false } }
            if ($allOk) {
                Show-Balloon (T "ApkDoneTitle") (T "ApkDoneBody" @($ctx.Name)) ([System.Windows.Forms.ToolTipIcon]::Info)
            } else {
                $last = if ($results.Count -gt 0) { ([string]$results[$results.Count - 1].Text -replace '\s+', ' ').Trim() } else { "" }
                if ($last.Length -gt 200) { $last = "..." + $last.Substring($last.Length - 200) }
                Show-Balloon (T "ApkErrTitle") (T "ApkErrBody" @($ctx.Name, $last)) ([System.Windows.Forms.ToolTipIcon]::Error)
            }
        }
        "sideload" {
            $r = if ($results.Count -gt 0) { $results[0] } else { $null }
            if ($r -and $null -ne $r.ExitCode -and $r.ExitCode -eq 0) {
                Show-Balloon (T "SideloadTitle") (T "SideloadDone" @($ctx.Name)) ([System.Windows.Forms.ToolTipIcon]::Info)
            } else {
                $why = if ($r) { ([string]$r.Text -replace '\s+', ' ').Trim() } else { "" }
                if ($why.Length -gt 160) { $why = $why.Substring(0, 160) + "..." }
                Show-Balloon (T "SideloadTitle") (T "SideloadFail" @($why)) ([System.Windows.Forms.ToolTipIcon]::Warning)
            }
        }
        "recpull" {
            $r = if ($results.Count -gt 0) { $results[0] } else { $null }
            $local = [string]$ctx.Local
            $ok = $false
            if ($r -and (Test-AdbTransferOk $r) -and $local -and (Test-Path -LiteralPath $local)) {
                $ok = ((Get-Item -LiteralPath $local).Length -gt 1024)
            }
            if ($ok) {
                $remoteSize = Invoke-Adb "-s `"$($ctx.Serial)`" shell stat -c %s `"$($ctx.Remote)`"" 4000
                if ($remoteSize -and $remoteSize.Trim() -eq [string][IO.FileInfo]::new($local).Length) {
                    Invoke-Adb "-s `"$($ctx.Serial)`" shell rm -f `"$($ctx.Remote)`"" 4000 | Out-Null
                }
                $sizeStr  = Format-FileSize ((Get-Item -LiteralPath $local).Length)
                $fileName = Split-Path $local -Leaf
                Show-Balloon (T "RecSavedTitle") (T "RecSavedBody" @($fileName, $sizeStr)) ([System.Windows.Forms.ToolTipIcon]::Info)
                Show-SavedLogInExplorer $local
            } else {
                if ($local -and (Test-Path -LiteralPath $local)) { Remove-Item -LiteralPath $local -Force -ErrorAction SilentlyContinue }
                $why = if ($r) { ([string]$r.Text -replace '\s+', ' ').Trim() } else { "" }
                if ($why.Length -gt 120) { $why = $why.Substring(0, 120) + "..." }
                Show-Balloon (T "RecErrTitle") (T "RecPullKept" @($why, $ctx.Remote)) ([System.Windows.Forms.ToolTipIcon]::Warning)
            }
        }
        "apkpull" {
            $targets = @($ctx.Targets)
            $allOk = ($results.Count -eq $targets.Count -and $targets.Count -gt 0)
            for ($i = 0; $i -lt $results.Count; $i++) {
                $tgt = [string]$targets[$i]
                $fileOk = (Test-AdbTransferOk $results[$i]) -and $tgt -and (Test-Path -LiteralPath $tgt)
                if ($fileOk) { $fileOk = ((Get-Item -LiteralPath $tgt).Length -gt 1024) }
                if (-not $fileOk) { $allOk = $false }
            }
            if ($allOk) {
                if ($ctx.SubDir) {
                    Show-Balloon (T "AppMgrBtnPull") (T "AppMgrPullDone" @("$($ctx.SafePkg) ($($targets.Count) APK)", (T "ApkFolderDisp"))) ([System.Windows.Forms.ToolTipIcon]::Info)
                    Start-Process "explorer.exe" -ArgumentList "`"$($ctx.SubDir)`""
                } else {
                    $leaf = Split-Path ([string]$targets[0]) -Leaf
                    Show-Balloon (T "AppMgrBtnPull") (T "AppMgrPullDone" @($leaf, (T "ApkFolderDisp"))) ([System.Windows.Forms.ToolTipIcon]::Info)
                    Show-SavedLogInExplorer ([string]$targets[0])
                }
            } else {
                # Never leave truncated / partial APKs that look valid
                foreach ($tgt in $targets) {
                    if ($tgt -and (Test-Path -LiteralPath $tgt)) { Remove-Item -LiteralPath $tgt -Force -ErrorAction SilentlyContinue }
                }
                if ($ctx.SubDir -and (Test-Path -LiteralPath $ctx.SubDir)) { Remove-Item -LiteralPath $ctx.SubDir -Recurse -Force -ErrorAction SilentlyContinue }
                Show-Balloon (T "AppMgrBtnPull") (T "AppMgrPullFail" @($ctx.Pkg)) ([System.Windows.Forms.ToolTipIcon]::Error)
            }
        }
        "bridge" {
            [void](Wait-UiOperation ([Threading.Tasks.Task]::Delay(800)) 3000)
            if ($ctx.Serial -cne $script:ActiveSerial -or $ctx.Generation -ne $script:Generation) { return }
            $st = Get-PrivilegeBridgeStatus $ctx.Serial
            Update-BridgeMenuStatus $st
            $running = ($st -and ($st.ShizukuRunning -or ($ctx.Kind -eq "Porter" -and $st.PorterRunning)))
            if ($running) {
                Show-Balloon (T "BridgeReconnectedTitle") (T "BridgeReconnectedBody" @($ctx.Kind, $script:BridgeStatusText)) ([System.Windows.Forms.ToolTipIcon]::Info)
            }
        }
    }
}

function Show-JobsDialog {
    $jobs = [Windows.Forms.Form]::new()
    $jobs.Font = [Drawing.SystemFonts]::MessageBoxFont
    $jobs.Text = (T 'MenuJobs').Replace('&','')
    $jobs.ClientSize = [Drawing.Size]::new(620,340)
    $jobs.MinimumSize = [Drawing.Size]::new(380,260)
    $jobs.StartPosition = 'CenterScreen'
    $jobs.Padding = [Windows.Forms.Padding]::new(10)
    $active = [Windows.Forms.ListBox]::new()
    $active.Dock = 'Top'
    $active.Height = 120
    $active.HorizontalScrollbar = $true
    $active.AccessibleName = $jobs.Text
    $history = [Windows.Forms.ListBox]::new()
    $history.Dock = 'Fill'
    $history.HorizontalScrollbar = $true
    $history.AccessibleName = $jobs.Text
    $openResult = {
        if ($history.SelectedIndex -lt 0) { return }
        $path = $history.Tag[$history.SelectedIndex].File
        if ($path -and [IO.File]::Exists($path)) { Show-SavedLogInExplorer $path }
    }
    $history.Add_DoubleClick($openResult)
    $history.Add_KeyDown({ if ($_.KeyCode -eq 'Enter') { & $openResult } })
    $cancel = [Windows.Forms.Button]::new()
    $cancel.Dock = 'Top'
    $cancel.Height = 34
    $cancel.Text = T 'JobCancel'
    $cancel.Enabled = $false
    $jobs.Controls.AddRange(@($history,$cancel,$active))
    $active.Add_SelectedIndexChanged({
        $cancel.Enabled = ($active.SelectedIndex -ge 0 -and $active.Tag.Count -gt $active.SelectedIndex -and
            $active.Tag[$active.SelectedIndex].Kind -in 'push','apkpull','recpull')
    })
    $cancel.Add_Click({
        $job = $active.Tag[$active.SelectedIndex]
        if ($job.Kind -in 'push','recpull','apkpull' -and $script:BgTasks.Contains($job) -and $job.Proc -and -not $job.Proc.HasExited) {
            try { $job.Proc.Kill(); $job.Cancelled = $true; $cancel.Enabled = $false }
            catch { Write-AppLog 'Cancel transfer' $_ }
        }
    })
    $refreshJobs = {
        $previous = $null
        if ($active.SelectedIndex -ge 0 -and $active.Tag.Count) { $previous = $active.Tag[$active.SelectedIndex] }
        $active.BeginUpdate()
        $history.BeginUpdate()
        try {
            $active.Items.Clear()
            $active.Tag = $script:BgTasks.ToArray()
            foreach ($job in $active.Tag) {
                $idx = $active.Items.Add(("{0}    {1}    {2}/{3}    {4:N0} s" -f $job.Ctx.Serial,$job.Kind,($job.Index+1),$job.ArgList.Count,((Get-Date)-$job.Started).TotalSeconds))
                if ($job -eq $previous) { $active.SelectedIndex = $idx }
            }
            if (-not $active.Items.Count) { [void]$active.Items.Add((T 'JobEmpty')) }
            $rows = $script:RecentJobs.ToArray()
            [array]::Reverse($rows)
            if ($history.Tag.Count -ne $rows.Count -or ($rows.Count -and $rows[0] -ne $history.Tag[0])) {
                $history.Items.Clear()
                $history.Tag = $rows
                foreach ($line in $rows) { [void]$history.Items.Add($line.Text) }
            }
        } finally { $active.EndUpdate(); $history.EndUpdate() }
    }
    $refreshTimer = [Windows.Forms.Timer]::new()
    $refreshTimer.Interval = 1000
    $refreshTimer.Add_Tick($refreshJobs)
    try { & $refreshJobs; $refreshTimer.Start(); [void]$jobs.ShowDialog() }
    finally { $refreshTimer.Dispose(); $jobs.Dispose() }
}

# Background jobs continue while modal dialogs pause device monitoring.
function Invoke-BackgroundPoll {
    if ($script:UiBusy -or $script:BgPolling -or $script:ExitRequested) { return }
    $script:BgPolling = $true
    try {
        try { Update-BackgroundAdbTasks } catch { Write-AppLog "Update-BackgroundAdbTasks" $_ }
        try { Update-ExternalTools } catch { Write-AppLog "Update-ExternalTools" $_ }
        try { Update-DeviceTracker } catch { Write-AppLog "Update-DeviceTracker" $_ }
        try { Update-CrashWatcher } catch { Write-AppLog "Update-CrashWatcher" $_ }
    } finally {
        $script:BgPolling = $false
    }
    # Files dropped on the drag & drop window (may open dialogs, so outside the polling guard)
    if ($script:PendingDrops.Count -gt 0 -and -not $script:DropBusy -and $timer.Enabled -and -not $script:IsUpdating) {
        $script:DropBusy = $true
        try {
            Update-AdbStatus $false
            $drop = $script:PendingDrops.Dequeue()
            if ($drop.Serial -cne $script:ActiveSerial -or $drop.Generation -ne $script:Generation) {
                Show-Balloon 'ADB Monitor' (T 'Interrupted') ([Windows.Forms.ToolTipIcon]::Warning)
            } else { Invoke-DroppedFiles $drop.Files }
        } catch { Write-AppLog 'Invoke-DroppedFiles' $_ }
        finally { $script:DropBusy = $false }
    }
}

# --- Main diagnostic loop (every 3 seconds) ---
function Update-AdbStatus([bool]$forceBalloon = $false, $snapshot = $null) {
    if ($script:IsUpdating -or $script:UiBusy) { return }
    if ($null -eq $snapshot -and $script:Probe) { Stop-DeviceProbe; $timer.Interval = 3000 }
    # scrcpy OTG owns the USB device exclusively - do not restart the adb server under it
    if ($script:OtgProcess -and -not $script:OtgProcess.HasExited) { return }
    $script:IsUpdating = $true
    try {
    Check-BackgroundLogs
        $output = if ($null -ne $snapshot) { $snapshot } else { Invoke-Adb 'devices -l' 4000 }

    if ($output -in @("TIMEOUT","ERROR")) {
            if ($script:ActiveSerial) { $script:Generation++ }
            $script:ActiveSerial = $null
            $script:UsbSerial = $null
            $script:ConnectedDevices = @()
            $script:LastDeviceSig = ''
            $script:LastState = 'retry'
            $script:CapsSerial = ''
            $itemStatus.Text = T 'AdbHungTray'
            $itemBatSummary.Text = T 'BatNoData'
            $script:LastBatInfo = $null
            $script:DeviceCaps = $null
            Update-CapabilitiesMenu $null
            Update-BridgeMenuStatus $null
            Update-DevicesMenu
        $notify.Icon = $iconWarning
        Set-TrayText (T "AdbHungTray")
        if (((Get-Date) - $script:LastAutoRestart).TotalSeconds -gt 30) {
            $script:LastAutoRestart = Get-Date
            Show-Balloon "ADB Monitor" (T "AdbHungBody") ([System.Windows.Forms.ToolTipIcon]::Warning)
                if (-not (Test-UpdateBusy)) { Restart-AdbServer $false }
        }
        return
    }

    $state = "none"
    $devicesList = @()
    $usbSerial = $null
    $wifiSerial = $null
    $offlineTcp = @()

    foreach ($rawLine in ($output -split "`r?`n")) {
        $line = $rawLine.Trim()
        if (-not $line -or $line.StartsWith("List of devices") -or $line.StartsWith("*")) { continue }

        if ($line -match '^(\S+)\s+device(\s|$)') {
            $ser = $matches[1]
            $isWifi = ($ser -like '*:*')
            $dType = if ($isWifi) { "Wi-Fi" } else { "USB" }
            $dModel = if ($line -match 'model:(\S+)') { $matches[1].Replace("_", " ") } else { T "DefaultPhone" }
            $devicesList += @{ Serial = $ser; Model = $dModel; Type = $dType }
            if ($isWifi) { if (-not $wifiSerial) { $wifiSerial = $ser } }
            else { if (-not $usbSerial) { $usbSerial = $ser } }
            $state = "device"
        } elseif ($line -match '^(\S+)\s+unauthorized(\s|$)' -and $state -ne "device") {
            $state = "unauthorized"
        } elseif ($line -match '^(\S+)\s+offline(\s|$)') {
            if ($matches[1] -like '*:*') { $offlineTcp += $matches[1] }
            if ($state -ne "device" -and $state -ne "unauthorized") { $state = "offline" }
        }
    }

    $script:ConnectedDevices = $devicesList
    $script:UsbSerial = $usbSerial

    # Resolve active device (respect manual PreferredSerial if still connected, else Auto USB -> Wi-Fi)
    $selectedDev = $null
    if ($script:PreferredSerial) {
        $selectedDev = $devicesList | Where-Object { $_.Serial -ceq $script:PreferredSerial } | Select-Object -First 1
    }
    if (-not $script:PreferredSerial -and -not $selectedDev -and $devicesList.Count -gt 0) {
        $selectedDev = $devicesList | Where-Object { $_.Type -eq "USB" } | Select-Object -First 1
        if (-not $selectedDev) { $selectedDev = $devicesList[0] }
    }

        $previousSerial = $script:ActiveSerial
    $script:ActiveSerial = if ($selectedDev) { $selectedDev.Serial } else { $null }
    $script:ActiveModel  = if ($selectedDev) { $selectedDev.Model } else { T "DefaultPhone" }
        if ($script:PreferredSerial -and -not $selectedDev) { $state = 'missing' }
        $script:UsbSerial = if ($selectedDev -and $selectedDev.Type -eq 'USB') { $selectedDev.Serial } else { $null }
        if ($previousSerial -cne $script:ActiveSerial) {
            $script:Generation++
            $script:ChargeCutoffReconnect = $true
            if ($script:ActiveSerial -and $script:Recovery[$script:ActiveSerial]) {
                Show-Balloon 'ADB Monitor' (T 'RestorePending') ([Windows.Forms.ToolTipIcon]::Warning)
            }
            $script:LastBatteryCheck = [DateTime]::MinValue
            $script:LastBatInfo = $null
            $script:BatteryDetailText = T 'BatNoData'
            $script:BatteryText = ''
            $script:ChargeLimitNotified = $false
            $script:LastState = 'retry'
            $itemBatSummary.Text = T 'BatNoData'
            $itemStatus.Text = T 'StatusChecking'
            Set-TrayText (T 'StatusChecking')
            Update-BridgeMenuStatus $null
        }
    # Rebuild Active Device submenu only when device list or selection changes
    $devSig = (($devicesList | ForEach-Object { "$($_.Serial)|$($_.Model)" }) -join ";") + "#" + $script:PreferredSerial + "#" + $script:ActiveSerial
    if ($devSig -cne $script:LastDeviceSig) {
        $script:LastDeviceSig = $devSig
        Update-DevicesMenu
    }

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

    if ($state -eq "device" -and $selectedDev) {
        if ($script:ChargeCutoffActive -and $script:ChargeCutoffSerial -and $script:ChargeCutoffSerial -ne $script:ActiveSerial) { $script:ChargeCutoffReconnect = $true }
        if ($script:CapsSerial -ne $script:ActiveSerial) {
            $script:CapsSerial = $script:ActiveSerial
            $caps = Get-DeviceCapabilities $script:ActiveSerial
            Update-CapabilitiesMenu $caps
        }
        $batInterval = if ($script:BatteryIsCharging) { 15 } else { 30 }
        $needBat = ($script:LastState -ne "device") -or $forceBalloon -or (((Get-Date) - $script:LastBatteryCheck).TotalSeconds -ge $batInterval)
        if ($needBat) {
            $batInfo = Get-BatteryTelemetry $script:ActiveSerial
            $script:LastBatInfo = $batInfo
            $script:LastBatteryCheck = Get-Date
            $selIdx = 1
            for ($di = 0; $di -lt $devicesList.Count; $di++) {
                if ($devicesList[$di].Serial -eq $selectedDev.Serial) { $selIdx = $di + 1; break }
            }
            $connType = if ($devicesList.Count -gt 1) { "$($selectedDev.Type) $selIdx/$($devicesList.Count)" } elseif ($usbSerial -and $wifiSerial) { "USB+WiFi" } else { $selectedDev.Type }
            if ($batInfo) {
                $script:BatteryText       = $batInfo.ShortText
                $script:BatteryDetailText = $batInfo.DetailText
                $script:BatteryIsCharging = $batInfo.IsCharging
                $itemBatSummary.Text      = "$(T 'BatPrefix'): $($batInfo.DetailText)"
                Set-TrayText "ADB [$connType]: $($script:ActiveSerial) $($script:ActiveModel) | $($batInfo.ShortText)"
                $itemStatus.Text          = "Status: $($script:ActiveSerial) $($script:ActiveModel) [$connType] | $($batInfo.DetailText)"
                Test-BatteryChargeLimit $batInfo $script:ActiveSerial
            } else {
                Set-TrayText "ADB [$connType]: $($script:ActiveSerial) $($script:ActiveModel)"
                $itemStatus.Text = "Status: $($script:ActiveSerial) $($script:ActiveModel) [$connType]"
            }
        }
    } else {
        $script:BatteryText         = ""
        $script:BatteryDetailText   = T "BatNoData"
        $script:BatteryIsCharging   = $false
        $script:LastBatInfo         = $null
        $script:ChargeLimitNotified = $false
        # Do NOT forget an active hardware cutoff: the sysfs node stays set on the phone until it is reset.
        # It is re-enabled when that phone reconnects (Test-BatteryChargeLimit) or when the app exits.
        if ($script:ChargeCutoffActive) { $script:ChargeCutoffReconnect = $true }
        $itemBatSummary.Text        = T "BatNoData"
        if ($script:CapsSerial -ne "") {
            $script:CapsSerial = ""
            Update-CapabilitiesMenu $null
        }
        Update-BridgeMenuStatus $null
    }

    if ($state -eq $script:LastState -and -not $forceBalloon) { return }
    $prevState = $script:LastState
    $script:LastState = $state

    switch ($state) {
        "device" {
            $notify.Icon = $iconConnected
                $connType = $selectedDev.Type
            $batStr = if ($script:BatteryDetailText -and $script:BatteryDetailText -ne (T "BatNoData")) { " ($($script:BatteryDetailText))" } else { "" }
            Show-Balloon (T "ConnTitle" @($connType)) (T "ConnBody" @($script:ActiveModel, $batStr)) ([System.Windows.Forms.ToolTipIcon]::Info)
            if ($prevState -ne "device") {
                if ($script:AutoReconnectBridge) {
                    Invoke-CheckAndReconnectBridge $true
                } else {
                    $stBridge = Get-PrivilegeBridgeStatus $script:ActiveSerial
                    Update-BridgeMenuStatus $stBridge
                }
            }
        }
            'missing' {
                $notify.Icon = $iconWarning
                $itemStatus.Text = T 'PinnedMissing' @($script:PreferredSerial)
                Set-TrayText $itemStatus.Text
                Show-Balloon 'ADB Monitor' $itemStatus.Text ([Windows.Forms.ToolTipIcon]::Warning)
            }
        "unauthorized" {
            $notify.Icon = $iconWarning
            Set-TrayText (T "UnauthTray")
            $itemStatus.Text = T "UnauthStatus"
            Show-Balloon (T "UnauthTitle") (T "UnauthBody") ([System.Windows.Forms.ToolTipIcon]::Warning)
        }
        "offline" {
            $notify.Icon = $iconWarning
            Set-TrayText (T "OfflineTray")
            $itemStatus.Text = T "OfflineStatus"
            if (((Get-Date) - $script:LastAutoRestart).TotalSeconds -gt 30) {
                $script:LastAutoRestart = Get-Date
                Show-Balloon (T "OfflineTitle") (T "OfflineBody") ([System.Windows.Forms.ToolTipIcon]::Warning)
                if ($offlineTcp.Count -gt 0) {
                    # Stale Wi-Fi entry (phone left the network): drop it instead of killing the shared adb server
                    foreach ($ot in $offlineTcp) { Invoke-Adb "disconnect $ot" 4000 | Out-Null }
                } else {
                        if (-not (Test-UpdateBusy)) { Restart-AdbServer $false }
                }
                $script:LastState = "retry"
            }
        }
        "usb_no_adb" {
            $notify.Icon = $iconUsbNoAdb
            $phoneLabel = if ($script:UsbPhoneName) { $script:UsbPhoneName } else { T "DefaultPhone" }
            Set-TrayText (T "UsbNoAdbTray" @($phoneLabel))
            $itemStatus.Text = T "UsbNoAdbStatus" @($phoneLabel)
            Show-Balloon (T "UsbNoAdbTitle" @($phoneLabel)) (T "UsbNoAdbBody") ([System.Windows.Forms.ToolTipIcon]::Warning)
        }
        default {
            $notify.Icon = $iconDisconnected
            Set-TrayText (T "NoPhoneTray")
            $itemStatus.Text = T "NoPhoneStatus"
            if ($prevState -eq "device" -or $forceBalloon) {
                Show-Balloon (T "DisconnTitle") (T "DisconnBody") ([System.Windows.Forms.ToolTipIcon]::None)
            }
        }
    }
    } finally {
        $script:IsUpdating = $false
    }
}

# --- Menu event handlers ---
$itemOpenPhone.Add_Click({ Open-PhoneStorage "Phone" $false })
$itemOpenCard.Add_Click({ Open-PhoneStorage "Card" $false })
$itemPhotoCard.Add_Click({ Open-PhoneStorage "Card" $true })
$itemPhotoPhone.Add_Click({ Open-PhoneStorage "Phone" $true })

# Quick Actions (PC <-> Phone)
$itemOpenUrlClip.Add_Click({ Open-ClipboardUrlOnPhone })
$itemTypeClip.Add_Click({ Send-ClipboardTextToPhone })
$itemPushFile.Add_Click({ Push-FilesToPhone })
$itemScreenRec.Add_Click({ Toggle-ScreenRecord })
$itemConvertVideo.Add_Click({ Convert-VideoWithFfmpeg })

# Wi-Fi
$itemWifiConn.Add_Click({ Connect-AdbWifi })
$itemWifiPair11.Add_Click({ Pair-AdbWifi11 })
$itemWifiDiscon.Add_Click({
    # Also switches adbd back to USB mode, so port 5555 does not stay open on the phone's network
    Show-CommandResult (Disconnect-AdbWifiSecure) 'ADB Wi-Fi' (T 'WifiDisconnBody')
    $script:LastState = "retry"
    Update-AdbStatus $false
})

# ADB Tools & scrcpy profiles
$itemDeviceInfo.Add_Click({ Show-DeviceInfoDialog })
$itemFeatureCompat.Add_Click({ Show-FeatureCompatibilityDialog })
$itemCmd.Add_Click({
    $adbDir = Split-Path $script:AdbPath -Parent
    $extraDirs = New-Object System.Collections.Generic.List[string]
    $extraDirs.Add($adbDir)
    if ((Find-Scrcpy $false) -and $script:ScrcpyPath) {
        $sd = Split-Path $script:ScrcpyPath -Parent
        if (-not $extraDirs.Contains($sd)) { $extraDirs.Add($sd) }
    }
    if ((Find-Ffmpeg $false) -and $script:FfmpegPath) {
        $fd = Split-Path $script:FfmpegPath -Parent
        if (-not $extraDirs.Contains($fd)) { $extraDirs.Add($fd) }
    }
    $pathAdd = ($extraDirs -join ";")
    Start-Process "cmd.exe" -WorkingDirectory $adbDir -ArgumentList "/k title $(T 'CmdTitle') & set `"ADB=$($script:AdbPath)`" & set `"PATH=$pathAdd;%PATH%`" & adb devices"
})
$itemScreenshot.Add_Click({ Take-Screenshot })
$itemApk.Add_Click({ Install-Apk })
$itemScrcpyStd.Add_Click({ Start-ScrcpyProfile "standard" })
$itemScrcpyOff.Add_Click({ Start-ScrcpyProfile "screenoff" })
$itemScrcpyWifi.Add_Click({ Start-ScrcpyProfile "wifi" })
$itemScrcpyRec.Add_Click({ Start-ScrcpyProfile "record" })

# App Management (no root)
$itemAppManager.Add_Click({ Show-AppManagerDialog 0 })

$itemTrimCache.Add_Click({ Clear-PhoneAppCaches })
$itemForceStopFg.Add_Click({ Stop-ForegroundApp })

# Logs & Reboot
$itemLogcatNow.Add_Click({ Save-LogcatSnapshot $false })
$itemLogcatErr.Add_Click({ Save-LogcatSnapshot $true })
$itemLogcatLive.Add_Click({ Toggle-LiveLogcat })
$itemDmesg.Add_Click({ Save-DmesgLog })
$itemBugreport.Add_Click({ Start-Bugreport })
$itemOpenLogs.Add_Click({ Open-LogsFolder })

$itemRebNormal.Add_Click({ Invoke-PhoneReboot "" (T "MenuRebNormal") })
$itemRebRecov.Add_Click({ Invoke-PhoneReboot "recovery" (T "MenuRebRecov") })
$itemRebBoot.Add_Click({ Invoke-PhoneReboot "bootloader" (T "MenuRebBoot") })
$itemRebDown.Add_Click({ Invoke-PhoneReboot "download" (T "MenuRebDown") })

# Battery & charge limit events
$itemBatRefresh.Add_Click({
    if (-not $script:ActiveSerial) {
        Show-Balloon (T "BatPrefix") (T "NoAdbConnected") ([System.Windows.Forms.ToolTipIcon]::Warning)
        return
    }
    $script:LastBatteryCheck = [DateTime]::MinValue
    Update-AdbStatus $false
    Show-Balloon (T "MenuBattery") $script:BatteryDetailText ([System.Windows.Forms.ToolTipIcon]::Info)
})

foreach ($limKey in @($script:LimitMenuItems.Keys)) {
    $mi = $script:LimitMenuItems[$limKey]
    $mi.Add_Click({
        param($sender, $e)
        $chosen = [int]$sender.Tag
        if ($chosen -eq 0 -and $script:Recovery.Count) {
            foreach ($serial in @($script:Recovery.Keys)) {
                if (-not (Resume-TrackedCharging $serial)) {
                    Show-Balloon 'ADB Monitor' (T 'RestorePending') ([Windows.Forms.ToolTipIcon]::Warning)
                    return
                }
            }
        }
        $script:ChargeLimit = $chosen
        $script:ChargeLimitNotified = $false
        foreach ($k in $script:LimitMenuItems.Keys) {
            $script:LimitMenuItems[$k].Checked = ($k -eq $chosen)
        }
        Save-MonitorConfig
        $msg = if ($chosen -eq 0) { T "LimitDisabledBody" } else { T "LimitSetBody" @($chosen) }
        Show-Balloon (T "LimitTitle") $msg ([System.Windows.Forms.ToolTipIcon]::Info)
    })
}

$itemBatPopupToggle.Add_Click({
    $script:ChargeLimitPopup = $itemBatPopupToggle.Checked
    Save-MonitorConfig
    $msg = if ($script:ChargeLimitPopup) { T "PopupOnBody" } else { T "PopupOffBody" }
    Show-Balloon (T "PopupTitle") $msg ([System.Windows.Forms.ToolTipIcon]::Info)
})

$itemBatHook.Add_Click({
    $val = Show-CommandInputDialog (T "HookDialogTitle") (T "HookDialogHint") $script:ChargeCutoffHook
    if ($null -ne $val) {
        $script:ChargeCutoffHook = $val
        Save-MonitorConfig
        $msg = if ($val) { T "HookSavedBody" } else { T "HookClearedBody" }
        Show-Balloon (T "LimitTitle") $msg ([System.Windows.Forms.ToolTipIcon]::Info)
    }
})

$itemBatCutoffToggle.Add_Click({
    $script:AutoChargeCutoff = $itemBatCutoffToggle.Checked
    $script:ChargeLimitNotified = $false
    Save-MonitorConfig
    if ($script:AutoChargeCutoff) {
        Show-Balloon (T "CutoffRootTitle") (T "CutoffOnBody") ([System.Windows.Forms.ToolTipIcon]::Info)
    } else {
        Show-Balloon (T "CutoffTitle") (T "CutoffOffBody") ([System.Windows.Forms.ToolTipIcon]::Info)
    }
})

$itemBatResume.Add_Click({
    if (-not $script:ActiveSerial) {
        Show-Balloon (T "BatPrefix") (T "NoAdbConnected") ([System.Windows.Forms.ToolTipIcon]::Warning)
        return
    }
    if (Resume-TrackedCharging $script:ActiveSerial) {
        Show-Balloon (T "ResumeDoneTitle") (T "ResumeDoneBody") ([System.Windows.Forms.ToolTipIcon]::Info)
    } else {
        Show-Balloon (T "BatPrefix") (T "RestorePending") ([System.Windows.Forms.ToolTipIcon]::Warning)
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
    $msg = if ($script:AutoReconnectBridge) { T "BridgeAutoOn" } else { T "BridgeAutoOff" }
    Show-Balloon "Shizuku / Porter" $msg ([System.Windows.Forms.ToolTipIcon]::Info)
})

# Settings & basic events
$itemLangPL.Add_Click({ Set-AppLanguage "PL" })
$itemLangEN.Add_Click({ Set-AppLanguage "EN" })

$itemAutostart.Add_Click({
    $ok = Set-WindowsAutostart $itemAutostart.Checked
    if (-not $ok) { $itemAutostart.Checked = (Test-WindowsAutostart) }
})

$itemCheckUpdates.Add_Click({ Check-GitHubUpdates })
$itemSetGitHubRepo.Add_Click({ Edit-GitHubRepo | Out-Null })

$itemCheck.Add_Click({ Update-AdbStatus $true })
$notify.Add_DoubleClick({ Update-AdbStatus $true })

$itemRestart.Add_Click({
    Restart-AdbServer $true
    $script:LastState = "retry"
    Update-AdbStatus $false
})

$itemPathAdb.Add_Click({
    $p = Select-ExeManual (T "SelectAdbTitle") (T "SelectAdbFilter") $script:AdbConfigFile
    if ($p) { $script:AdbPath = $p; $env:ADB = $p; Stop-DeviceTracker; Stop-CrashWatcher; $script:LastState = "retry"; Update-AdbStatus $true }
})

$itemPathScrcpy.Add_Click({
    $p = Select-ExeManual (T "SelectScrcpyTitle") (T "SelectScrcpyFilter") $script:ScrcpyConfigFile
    if ($p) { $script:ScrcpyPath = $p; Show-Balloon "ADB Monitor" (T "ScrcpySaved") ([System.Windows.Forms.ToolTipIcon]::Info) }
})

$itemPathFfmpeg.Add_Click({
    $p = Select-ExeManual (T "SelectFfmpegTitle") (T "SelectFfmpegFilter") $script:FfmpegConfigFile
    if ($p) { $script:FfmpegPath = $p; Show-Balloon "ADB Monitor" (T "FfmpegSaved") ([System.Windows.Forms.ToolTipIcon]::Info) }
})

$itemOpenTools.Add_Click({ Open-ToolsFolder })

# --- v2.7 handlers ---
$itemDropWin.Add_Click({ Show-DropWindow })
$itemGnirehtet.Add_Click({ Switch-Gnirehtet })
$itemMdns.Add_Click({ Show-MdnsDiscoveryDialog })
$itemPortFwd.Add_Click({ Show-PortForwardDialog })
$itemPsAnim05.Add_Click({ Invoke-PhoneSettingAction "anim05" })
$itemPsAnim1.Add_Click({ Invoke-PhoneSettingAction "anim1" })
$itemPsAnim0.Add_Click({ Invoke-PhoneSettingAction "anim0" })
$itemPsDarkOn.Add_Click({ Invoke-PhoneSettingAction "darkon" })
$itemPsDarkOff.Add_Click({ Invoke-PhoneSettingAction "darkoff" })
$itemPsStayOn.Add_Click({ Invoke-PhoneSettingAction "stayon" })
$itemPsStayOff.Add_Click({ Invoke-PhoneSettingAction "stayoff" })
$itemPsDpi.Add_Click({ Invoke-PhoneSettingAction "density" })
$itemPsRes.Add_Click({ Invoke-PhoneSettingAction "resolution" })
$itemPsReset.Add_Click({ Invoke-PhoneSettingAction "reset" })
$itemScrcpyAudioRec.Add_Click({ Start-ScrcpyExtra "audiorec" })
$itemScrcpyCamera.Add_Click({ Start-ScrcpyExtra "camera" })
$itemScrcpyNewDisp.Add_Click({ Start-ScrcpyExtra "newdisplay" })
$itemScrcpyOtg.Add_Click({ Start-ScrcpyExtra "otg" })
$itemUadUpdate.Add_Click({ Update-UadList })
$itemCrashWatch.Add_Click({
    $script:CrashWatchEnabled = $itemCrashWatch.Checked
    if (-not $script:CrashWatchEnabled) { Stop-CrashWatcher } else { $script:CrashLastStart = [DateTime]::MinValue }
    Save-MonitorConfig
})
$itemSideload.Add_Click({ Start-OtaSideload })
$itemBatHealth.Add_Click({ Show-BatteryHealthDialog })
$itemPlug.Add_Click({ Show-SmartPlugDialog })
$itemToasts.Add_Click({
    $script:UseToasts = $itemToasts.Checked
    $script:ToastFailCount = 0
    Save-MonitorConfig
})
$itemPathGnir.Add_Click({
    $p = Select-ExeManual (T "SelectGnirTitle") (T "SelectGnirFilter") $script:GnirehtetConfigFile
    if ($p) { $script:GnirehtetPath = $p; if ($script:PathSaved) { Show-Balloon "ADB Monitor" (T "ToolPathSaved" @($p)) ([System.Windows.Forms.ToolTipIcon]::Info) } }
})
$itemPathAapt2.Add_Click({
    $p = Select-ExeManual (T "SelectAapt2Title") (T "SelectAapt2Filter") $script:Aapt2ConfigFile
    if ($p) { $script:Aapt2Path = $p; if ($script:PathSaved) { Show-Balloon "ADB Monitor" (T "ToolPathSaved" @($p)) ([System.Windows.Forms.ToolTipIcon]::Info) } }
})
$itemPathBtool.Add_Click({
    $p = Select-ExeManual (T "SelectBundletoolTitle") (T "SelectBundletoolFilter") $script:BundletoolConfigFile
    if ($p) { $script:BundletoolPath = $p; if ($script:PathSaved) { Show-Balloon "ADB Monitor" (T "ToolPathSaved" @($p)) ([System.Windows.Forms.ToolTipIcon]::Info) } }
})
$itemDiag.Add_Click({ Save-Diagnostics })
$itemShotQuick.Add_Click({ Take-Screenshot })
$itemMirrorQuick.Add_Click({ Start-ScrcpyProfile 'standard' })
$itemJobs.Add_Click({ Show-JobsDialog })
$itemExit.Add_Click({ Close-AppCleanly })

# 3-second polling timer
$timer = New-Object System.Windows.Forms.Timer
$timer.Interval = 3000
$timer.Add_Tick({ Invoke-DeviceProbe })
$timer.Start()

# Background adb jobs timer (push / APK install / pulls / bridge start)
$script:BgTimer = New-Object System.Windows.Forms.Timer
$script:BgTimer.Interval = 1500
$script:BgTimer.Add_Tick({ Invoke-BackgroundPoll })
$script:BgTimer.Start()

try {
    Read-ChargeRecovery
    Invoke-DeviceProbe
    if ($UpdateReady -match '^Local\\ADBMonitorReady_[a-f0-9]{32}$') {
        $signal = [Threading.EventWaitHandle]::OpenExisting($UpdateReady)
        try { [void]$signal.Set() } finally { $signal.Dispose() }
    }
    [System.Windows.Forms.Application]::Run()
} finally {
    Stop-DeviceProbe
    try { $timer.Dispose() } catch {}
    try { $script:BgTimer.Dispose() } catch {}
    try { $mutex.ReleaseMutex() } catch {}
    try { $mutex.Dispose() } catch {}
}

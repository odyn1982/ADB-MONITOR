# ============================================================
# ADB Monitor v2.6.1 (PL / EN) - Full Edition
# ============================================================
param(
    [string]$Language = ""
)

Add-Type -AssemblyName System.Windows.Forms
Add-Type -AssemblyName System.Drawing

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

$script:AppVersion          = "2.6.1"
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

# Default language from Windows UI culture (auto PL or EN)
$uiTwoLetter = [System.Globalization.CultureInfo]::CurrentUICulture.TwoLetterISOLanguageName.ToUpper()
$script:Lang = if ($uiTwoLetter -eq "PL") { "PL" } else { "EN" }

# --- Localization Dictionary (PL / EN) ---
$script:Strings = @{
    PL = @{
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
        MenuPullApk              = "Szybki eksport APK z telefonu..."
        MenuTrimCache            = "Wyczyść pamięć podręczną aplikacji (trim-caches)"
        MenuForceStopFg          = "Wymuś zatrzymanie bieżącej aplikacji na ekranie"
        MenuLogs                 = "Dziennik błędów / Logi (ROM)"
        MenuLogcatNow            = "Zapisz bieżący logcat (wszystkie zdarzenia)"
        MenuLogcatErr            = "Zapisz tylko błędy i crashe (logcat E/F + crash)"
        MenuLogcatLive           = "Nagrywaj logcat na żywo (wyczyść i nagraj błąd)"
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
        MenuBatResume            = "Wznów ładowanie teraz (cofnij odcięcie - root)"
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
        WifiDisconnBody          = "Rozłączono wszystkie połączenia bezprzewodowe."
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
        ApkDialogFilter          = "Pliki APK (*.apk)|*.apk|Wszystkie pliki (*.*)|*.*"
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
        BgBusyUpdate             = "Trwa operacja w tle (wysyłanie / instalacja / pobieranie APK). Poczekaj na jej zakończenie i spróbuj ponownie."
        UpdCopyFailed            = "Nie udało się podmienić plików ADB Monitor (prawdopodobnie zablokowane przez antywirusa lub inny proces).`r`n`r`nSzczegóły: {0}`r`n`r`nPoprzednia wersja pozostała bez zmian."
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
        AppMgrConfirmDisable     = "Czy wyłączyć aplikację {0} dla bieżącego użytkownika? (Można ją później przywrócić przyciskiem 'Włącz / Przywróć')."
        AppMgrConfirmUninstall   = "Czy odinstalować {0} dla bieżącego użytkownika (pm uninstall -k --user 0)?`r`nOstrożnie z kluczowymi usługami systemu! Pakiet można później przywrócić z zakładki 'Odinstalowane dla użytkownika'."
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
        LiveLogStartedBody       = "Bufor wyczyszczony. Odtwórz błąd na telefonie, a potem kliknij 'Zatrzymaj nagrywanie logcat'."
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
    }
    EN = @{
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
        MenuPullApk              = "Quick Export APK from phone..."
        MenuTrimCache            = "Clear app caches system-wide (trim-caches)"
        MenuForceStopFg          = "Force-Stop current foreground app"
        MenuLogs                 = "Error Logs / Diagnostics (ROM)"
        MenuLogcatNow            = "Save current logcat (all buffers)"
        MenuLogcatErr            = "Save errors & crashes only (logcat E/F + crash)"
        MenuLogcatLive           = "Record live logcat (clear & capture bug)"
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
        MenuBatResume            = "Resume charging now (undo cutoff - root)"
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
        WifiDisconnBody          = "Disconnected all wireless connections."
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
        ApkDialogFilter          = "APK files (*.apk)|*.apk|All files (*.*)|*.*"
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
        BgBusyUpdate             = "A background operation is running (push / install / APK export). Wait for it to finish and try again."
        UpdCopyFailed            = "Could not replace ADB Monitor files (probably locked by antivirus or another process).`r`n`r`nDetails: {0}`r`n`r`nThe previous version was left unchanged."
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
        AppMgrConfirmDisable     = "Disable {0} for the current user? (You can restore it anytime using 'Enable / Restore')."
        AppMgrConfirmUninstall   = "Uninstall {0} for the current user (pm uninstall -k --user 0)?`r`nBe careful with critical system packages! You can restore it later from the 'Uninstalled for user' view."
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
        LiveLogStartedBody       = "Buffer cleared. Reproduce the bug on your phone, then click 'Stop live logcat recording'."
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
    }
}

function T([string]$key, [object[]]$fmtArgs = @()) {
    $dict = if ($script:Strings.ContainsKey($script:Lang)) { $script:Strings[$script:Lang] } else { $script:Strings["EN"] }
    $txt = if ($dict.ContainsKey($key)) { $dict[$key] } elseif ($script:Strings["EN"].ContainsKey($key)) { $script:Strings["EN"][$key] } else { $key }
    if ($fmtArgs -and $fmtArgs.Count -gt 0) {
        try { return ([string]::Format($txt, $fmtArgs)) } catch { return $txt }
    }
    return $txt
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
            "GitHubRepo=$($script:GitHubRepo)"
        )
        Set-Content -LiteralPath $script:MonitorConfigFile -Value $lines -Force -Encoding UTF8
    } catch {}
}

Load-MonitorConfig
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
            Set-Content -LiteralPath $configFile -Value $toSave -Force -Encoding UTF8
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

# --- Silent ADB execution ---
function Get-TaskText($task, [int]$waitMs = 2000) {
    if ($null -eq $task) { return "" }
    try {
        if ($task.Wait($waitMs)) { return [string]$task.Result }
    } catch {}
    return ""
}

function Invoke-Adb([string]$arguments, [int]$timeoutMs = 4000, [bool]$includeError = $false) {
    $p = $null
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
            # A freshly spawned adb server may keep the pipe open: never block on .Result without a limit
            $outTxt = Get-TaskText $outTask
            $errTxt = Get-TaskText $errTask
            if ($includeError) { return ($outTxt + "`n" + $errTxt).Trim() }
            return $outTxt
        } else {
            try { $p.Kill() } catch {}
            return "TIMEOUT"
        }
    } catch {
        return "ERROR"
    } finally {
        if ($p) { try { $p.Dispose() } catch {} }
    }
}

# --- Background adb jobs (long push / pull / install never block the tray UI thread) ---
# A "chain" runs adb commands one after another as hidden processes (output redirected to files)
# and is polled by the separate 1.5-second $script:BgTimer through Update-BackgroundAdbTasks.
function Start-AdbChainStep($task) {
    $argStr = $task.ArgList[$task.Index]
    $id = [guid]::NewGuid().ToString("N")
    $task.OutFile = Join-Path $env:TEMP "adb_monitor_bg_$id.out"
    $task.ErrFile = Join-Path $env:TEMP "adb_monitor_bg_$id.err"
    $task.Proc = Start-Process -FilePath $script:AdbPath -ArgumentList $argStr -RedirectStandardOutput $task.OutFile -RedirectStandardError $task.ErrFile -WindowStyle Hidden -PassThru
    if ($task.Proc) { try { $null = $task.Proc.Handle } catch {} }
}

function Start-AdbChain([string]$kind, [string[]]$argList, [hashtable]$ctx) {
    if (-not $argList -or $argList.Count -eq 0) { return $null }
    $task = @{
        Kind    = $kind
        ArgList = @($argList)
        Index   = 0
        Results = New-Object System.Collections.Generic.List[object]
        Ctx     = $ctx
        Proc    = $null
        OutFile = $null
        ErrFile = $null
    }
    Start-AdbChainStep $task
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
    return (($result.ExitCode -eq 0 -or $null -eq $result.ExitCode) -and $txt -match '(?i)\b(pushed|pulled)\b' -and $txt -notmatch '(?i)\berror:|failed to|no devices|device offline|not found')
}

function Stop-AllBackgroundAdbTasks {
    foreach ($task in @($script:BgTasks)) {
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
    }
    $script:BgTasks.Clear()
}

function Update-BackgroundAdbTasks {
    foreach ($task in @($script:BgTasks)) {
        $p = $task.Proc
        if ($p -and -not $p.HasExited) { continue }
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
        if ($task.Index -lt $task.ArgList.Count) {
            try { Start-AdbChainStep $task; continue } catch {
                $task.Results.Add(@{ Args = ""; Text = $_.Exception.Message; ExitCode = -1 })
            }
        }
        [void]$script:BgTasks.Remove($task)
        try { Complete-AdbChain $task } catch {}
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

function Test-BatteryChargeLimit($batInfo, [string]$serial) {
    if ($null -eq $batInfo -or -not $serial) { return }
    $limit = $script:ChargeLimit

    # Phone that was cut off earlier came back (after unplug / app restart): if it is below the limit, re-enable charging now
    if ($script:ChargeCutoffActive -and $script:ChargeCutoffSerial -eq $serial -and $script:ChargeCutoffReconnect) {
        $script:ChargeCutoffReconnect = $false
        if ($limit -le 0 -or $batInfo.Level -lt $limit) {
            $resNow = Set-PhoneChargingState $serial $true
            if ($resNow.Success) {
                $script:ChargeCutoffActive = $false
                $script:ChargeCutoffSerial = $null
                $script:ChargeLimitNotified = $false
                Show-Balloon (T "BatResumedTitle") (T "BatResumedBody" @($batInfo.Level, $limit)) ([System.Windows.Forms.ToolTipIcon]::Info)
                return
            }
        }
    }

    if (-not $batInfo.IsCharging -and -not $batInfo.IsFull) {
        if (-not $script:ChargeCutoffActive) { $script:ChargeLimitNotified = $false }
        if ($script:ChargeCutoffActive -and $script:ChargeCutoffSerial -eq $serial -and $limit -gt 0 -and $batInfo.Level -le ($limit - 5)) {
            $res = Set-PhoneChargingState $serial $true
            if ($res.Success) {
                $script:ChargeCutoffActive = $false
                $script:ChargeCutoffSerial = $null
                $script:ChargeLimitNotified = $false
                Show-Balloon (T "BatResumedTitle") (T "BatResumedBody" @($batInfo.Level, $limit)) ([System.Windows.Forms.ToolTipIcon]::Info)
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

        if ($script:AutoChargeCutoff -and ($null -eq $script:DeviceCaps -or $script:DeviceCaps.HasRoot)) {
            $cut = Set-PhoneChargingState $serial $false
            if ($cut.Success) {
                $script:ChargeCutoffActive = $true
                $script:ChargeCutoffSerial = $serial
                $cutSucceeded = $true
                Show-Balloon (T "LimitReachedTitle" @($limit)) (T "LimitReachedRootBody" @($batInfo.Level)) ([System.Windows.Forms.ToolTipIcon]::Info)
            } else {
                $extraNote = if ($cut.Reason -eq "NO_ROOT") { T "LimitNoteNoRoot" } else { T "LimitNoteUnsupported" }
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
    [System.Windows.Forms.Application]::DoEvents()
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
        $itemBatResume.Enabled       = $true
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
        $itemBatResume.Enabled       = $true
    } else {
        $tagRoot = T "CapTagNoRoot"
        $itemDmesg.Text              = "$(T 'MenuDmesg') [$tagRoot]"
        $itemDmesg.Enabled           = $false
        $itemBatCutoffToggle.Text    = "$(T 'MenuBatCutoff') [$tagRoot]"
        $itemBatCutoffToggle.Enabled = $false
        $itemBatResume.Text          = "$(T 'MenuBatResume') [$tagRoot]"
        $itemBatResume.Enabled       = $false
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
$itemPullApk     = $menuApps.DropDownItems.Add((T "MenuPullApk"))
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
    $itemPullApk.Text         = T "MenuPullApk"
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
    if ($res -match 'Error:|Exception') {
        Show-Balloon (T "UrlTitle") (T "UrlErr" @($res)) ([System.Windows.Forms.ToolTipIcon]::Error)
    } else {
        $disp = if ($clip.Length -gt 75) { $clip.Substring(0, 72) + "..." } else { $clip }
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
    Invoke-Adb "-s `"$($script:ActiveSerial)`" shell `"input text '$escaped'`"" 8000 | Out-Null
    if ($wasNormalized) {
        Show-Balloon (T "TextTitle") (T "TextSentAscii" @($asciiText.Length)) ([System.Windows.Forms.ToolTipIcon]::Info)
    } else {
        Show-Balloon (T "TextTitle") (T "TextSent" @($asciiText.Length)) ([System.Windows.Forms.ToolTipIcon]::Info)
    }
}

function Push-FilesToPhone {
    if (-not $script:ActiveSerial) {
        Show-Balloon (T "PushTitle") (T "NoAdbConnected") ([System.Windows.Forms.ToolTipIcon]::Warning)
        return
    }
    $dlg = New-Object System.Windows.Forms.OpenFileDialog
    $dlg.Title = T "PushDialogTitle"
    $dlg.Filter = T "PushDialogFilter"
    $dlg.Multiselect = $true
    $files = @()
    try {
        $dlgRes = Invoke-WithPausedTimer { $dlg.ShowDialog() }
        if ($dlgRes -ne [System.Windows.Forms.DialogResult]::OK) { return }
        $files = @($dlg.FileNames)
    } finally {
        $dlg.Dispose()
    }
    if ($files.Count -eq 0) { return }
    $serial = $script:ActiveSerial

    # Runs in the background (no fixed time limit, no tray freeze) - see Complete-AdbChain "push"
    $argList = @()
    $leafs = @()
    foreach ($f in $files) {
        $leaf = Split-Path $f -Leaf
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
        [System.Windows.Forms.Application]::DoEvents()
    }

    if ($serial) {
        # Send SIGINT (signal 2) so Android finalizes MP4 header cleanly
        $stopCmd = 'pkill -2 screenrecord 2>/dev/null || kill -2 $(pidof screenrecord 2>/dev/null) 2>/dev/null'
        Invoke-Adb "-s `"$serial`" shell `"$stopCmd`"" 4000 | Out-Null
    }
    if ($p) {
        try {
            if (-not $p.HasExited) { $p.WaitForExit(3000) | Out-Null }
            if (-not $p.HasExited) { $p.Kill() }
        } catch {}
        try { $p.Dispose() } catch {}
    }

    if (-not ($serial -and $remoteMp4 -and $localMp4)) { return }
    Start-Sleep -Milliseconds 1200

    $ctx = @{ Serial = $serial; Remote = $remoteMp4; Local = $localMp4 }
    $pullArgs = "-s `"$serial`" pull `"$remoteMp4`" `"$localMp4`""
    try {
        if ($synchronousPull) {
            # Used on exit / before self-update: generous limit; the phone copy is deleted ONLY after a verified pull
            $txt = Invoke-Adb $pullArgs 600000 $true
            $fake = @{ Kind = "recpull"; Ctx = $ctx; Results = @(@{ Args = $pullArgs; Text = $txt; ExitCode = $(if ($txt -eq "TIMEOUT" -or $txt -eq "ERROR") { 1 } else { 0 }) }) }
            Complete-AdbChain $fake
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
    [System.Windows.Forms.Application]::DoEvents()
    # Prefer the Wi-Fi interface: with mobile data / VPN active, the first "src" in ip route is often rmnet/tun
    $ip = $null
    $addr = Invoke-Adb "-s `"$($script:UsbSerial)`" shell ip -f inet addr show wlan0" 4000
    if ($addr -match 'inet\s+(\d+\.\d+\.\d+\.\d+)/') {
        $ip = $matches[1]
    } else {
        $route = Invoke-Adb "-s `"$($script:UsbSerial)`" shell ip route" 4000
        if ($route -match '(?m)dev\s+(wlan|swlan|wifi)\S*.*?src\s+(\d+\.\d+\.\d+\.\d+)') { $ip = $matches[2] }
    }

    if (-not $ip) {
        Show-Balloon "ADB Wi-Fi" (T "WifiNoIp") ([System.Windows.Forms.ToolTipIcon]::Warning)
        return
    }

    Show-Balloon "ADB Wi-Fi" (T "WifiSwitching" @($ip)) ([System.Windows.Forms.ToolTipIcon]::Info)
    Invoke-Adb "-s `"$($script:UsbSerial)`" tcpip 5555" 4000 | Out-Null
    Start-Sleep -Milliseconds 1500
    $res = Invoke-Adb "connect $ip`:5555" 5000 $true
    if ($res -match "connected to") {
        Show-Balloon (T "WifiConnTitle") (T "WifiConnBody" @($ip)) ([System.Windows.Forms.ToolTipIcon]::Info)
        $script:LastState = "retry"
        Update-AdbStatus $false
    } else {
        Show-Balloon (T "WifiErrTitle") (T "WifiErrBody" @($ip, $res)) ([System.Windows.Forms.ToolTipIcon]::Error)
    }
}

function Pair-AdbWifi11 {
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
    if (-not $pairAddr -or -not $pairCode) {
        Show-Balloon (T "PairDialogTitle") (T "PairMissingFields") ([System.Windows.Forms.ToolTipIcon]::Warning)
        return
    }

    $res = Invoke-Adb "pair $pairAddr $pairCode" 10000 $true
    if ($res -match 'Successfully paired') {
        if ($connAddr) {
            Start-Sleep -Milliseconds 600
            $cRes = Invoke-Adb "connect $connAddr" 6000 $true
            if ($cRes -match 'connected to') {
                Show-Balloon (T "PairOkConnTitle") (T "PairOkConnBody" @($connAddr)) ([System.Windows.Forms.ToolTipIcon]::Info)
                $script:LastState = "retry"
                Update-AdbStatus $false
                return
            }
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
    [System.Windows.Forms.Application]::DoEvents()
    try {
        $desktop = [Environment]::GetFolderPath("Desktop")
        $stamp = (Get-Date).ToString("yyyy-MM-dd_HH-mm-ss")
        $fileName = "Screenshot_$stamp.png"
        $outFile = Join-Path $desktop $fileName

        $psi = New-Object System.Diagnostics.ProcessStartInfo
        $psi.FileName = $script:AdbPath
        $psi.Arguments = "-s `"$($script:ActiveSerial)`" exec-out screencap -p"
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
            $copyOk = $copyTask.Wait(20000)
            if (-not $copyOk) { try { $p.Kill() } catch {} }
            $p.WaitForExit(3000) | Out-Null
        } finally {
            if ($fs) { $fs.Close() }
            $p.Dispose()
        }

        if ($copyOk -and (Get-Item -LiteralPath $outFile).Length -gt 100) {
            $bytes = [System.IO.File]::ReadAllBytes($outFile)
            $ms = New-Object System.IO.MemoryStream(,$bytes)
            $img = [System.Drawing.Image]::FromStream($ms)
            [System.Windows.Forms.Clipboard]::SetImage($img)
            $img.Dispose(); $ms.Dispose()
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
    $apk = $null
    try {
        $dlgRes = Invoke-WithPausedTimer { $dlg.ShowDialog() }
        if ($dlgRes -ne [System.Windows.Forms.DialogResult]::OK) { return }
        $apk = $dlg.FileName
    } finally {
        $dlg.Dispose()
    }
    $name = Split-Path $apk -Leaf
    try {
        # Background install: large APKs over Wi-Fi are no longer killed after 60 s
        Start-AdbChain "apk" @("-s `"$($script:ActiveSerial)`" install -r `"$apk`"") @{ Name = $name } | Out-Null
        Show-Balloon (T "ApkTitle") (T "ApkInstalling" @($name)) ([System.Windows.Forms.ToolTipIcon]::Info)
    } catch {
        Show-Balloon (T "ApkErrTitle") (T "ApkErrBody" @($name, $_.Exception.Message)) ([System.Windows.Forms.ToolTipIcon]::Error)
    }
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
    [System.Windows.Forms.Application]::DoEvents()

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
    $form.Text = "$(T 'AppMgrTitle') — $($script:ActiveModel)"
    $form.Size = New-Object System.Drawing.Size(660, 520)
    $form.StartPosition = [System.Windows.Forms.FormStartPosition]::CenterScreen
    $form.TopMost = $true

    $cmbCat = New-Object System.Windows.Forms.ComboBox
    $cmbCat.Location = New-Object System.Drawing.Point(12, 12)
    $cmbCat.Size = New-Object System.Drawing.Size(270, 24)
    $cmbCat.DropDownStyle = [System.Windows.Forms.ComboBoxStyle]::DropDownList
    $cmbCat.Items.AddRange(@(
        (T "AppMgrCatUser"),
        (T "AppMgrCatSystem"),
        (T "AppMgrCatDisabled"),
        (T "AppMgrCatAll"),
        (T "AppMgrCatUninstalled")
    ))
    $cmbCat.SelectedIndex = $initialCategory
    $form.Controls.Add($cmbCat)

    $lblFilter = New-Object System.Windows.Forms.Label
    $lblFilter.Location = New-Object System.Drawing.Point(290, 15)
    $lblFilter.Size = New-Object System.Drawing.Size(52, 20)
    $lblFilter.Text = T "AppMgrFilterLbl"
    $form.Controls.Add($lblFilter)

    $tbFilter = New-Object System.Windows.Forms.TextBox
    $tbFilter.Location = New-Object System.Drawing.Point(344, 12)
    $tbFilter.Size = New-Object System.Drawing.Size(200, 24)
    $form.Controls.Add($tbFilter)

    $btnRefresh = New-Object System.Windows.Forms.Button
    $btnRefresh.Text = T "BtnRefresh"
    $btnRefresh.Location = New-Object System.Drawing.Point(552, 11)
    $btnRefresh.Size = New-Object System.Drawing.Size(80, 25)
    $form.Controls.Add($btnRefresh)

    $listBox = New-Object System.Windows.Forms.ListBox
    $listBox.Location = New-Object System.Drawing.Point(12, 44)
    $listBox.Size = New-Object System.Drawing.Size(620, 320)
    $listBox.Font = New-Object System.Drawing.Font("Consolas", 9.5)
    $form.Controls.Add($listBox)

    $lblCount = New-Object System.Windows.Forms.Label
    $lblCount.Location = New-Object System.Drawing.Point(12, 370)
    $lblCount.Size = New-Object System.Drawing.Size(620, 18)
    $form.Controls.Add($lblCount)

    # Row 1 of action buttons
    $btnPull = New-Object System.Windows.Forms.Button
    $btnPull.Text = T "AppMgrBtnPull"
    $btnPull.Location = New-Object System.Drawing.Point(12, 396)
    $btnPull.Size = New-Object System.Drawing.Size(145, 30)
    $form.Controls.Add($btnPull)

    $btnForceStop = New-Object System.Windows.Forms.Button
    $btnForceStop.Text = T "AppMgrBtnForceStop"
    $btnForceStop.Location = New-Object System.Drawing.Point(165, 396)
    $btnForceStop.Size = New-Object System.Drawing.Size(145, 30)
    $form.Controls.Add($btnForceStop)

    $btnClear = New-Object System.Windows.Forms.Button
    $btnClear.Text = T "AppMgrBtnClear"
    $btnClear.Location = New-Object System.Drawing.Point(318, 396)
    $btnClear.Size = New-Object System.Drawing.Size(145, 30)
    $form.Controls.Add($btnClear)

    $btnClose = New-Object System.Windows.Forms.Button
    $btnClose.Text = T "BtnClose"
    $btnClose.Location = New-Object System.Drawing.Point(532, 436)
    $btnClose.Size = New-Object System.Drawing.Size(100, 30)
    $btnClose.Add_Click({ $form.Close() })
    $form.Controls.Add($btnClose)

    # Row 2 of action buttons (Debloat / Restore)
    $btnDisable = New-Object System.Windows.Forms.Button
    $btnDisable.Text = T "AppMgrBtnDisable"
    $btnDisable.Location = New-Object System.Drawing.Point(12, 436)
    $btnDisable.Size = New-Object System.Drawing.Size(145, 30)
    $form.Controls.Add($btnDisable)

    $btnUninstall = New-Object System.Windows.Forms.Button
    $btnUninstall.Text = T "AppMgrBtnUninstall"
    $btnUninstall.Location = New-Object System.Drawing.Point(165, 436)
    $btnUninstall.Size = New-Object System.Drawing.Size(145, 30)
    $form.Controls.Add($btnUninstall)

    $btnRestore = New-Object System.Windows.Forms.Button
    $btnRestore.Text = T "AppMgrBtnRestore"
    $btnRestore.Location = New-Object System.Drawing.Point(318, 436)
    $btnRestore.Size = New-Object System.Drawing.Size(145, 30)
    $form.Controls.Add($btnRestore)

    $script:AppMgrAllPkgs = @()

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
        [System.Windows.Forms.Application]::DoEvents()
        try {
            $idx = $cmbCat.SelectedIndex
            $pkgs = @()
            if ($idx -eq 4) {
                # Uninstalled for user 0 = (pm list packages -u) minus (pm list packages)
                $allU = Invoke-Adb "-s `"$serial`" shell pm list packages -u" 10000
                $inst = Invoke-Adb "-s `"$serial`" shell pm list packages" 10000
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
                $out = Invoke-Adb "-s `"$serial`" shell pm list packages $flag" 10000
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

    $btnPull.Add_Click({
        $pkg = & $getSelectedPkg
        if (-not $pkg) { return }
        Export-PackageApk $serial $pkg | Out-Null
    })

    $btnForceStop.Add_Click({
        $pkg = & $getSelectedPkg
        if (-not $pkg) { return }
        $r = Invoke-Adb "-s `"$serial`" shell am force-stop $pkg" 5000 $true
        Show-Balloon (T "AppMgrTitle") (T "AppMgrActionOk" @("Force-Stop", $pkg)) ([System.Windows.Forms.ToolTipIcon]::Info)
    })

    $btnClear.Add_Click({
        $pkg = & $getSelectedPkg
        if (-not $pkg) { return }
        $ans = [System.Windows.Forms.MessageBox]::Show((T "AppMgrConfirmClear" @($pkg)), (T "AppMgrTitle"), [System.Windows.Forms.MessageBoxButtons]::YesNo, [System.Windows.Forms.MessageBoxIcon]::Warning)
        if ($ans -ne [System.Windows.Forms.DialogResult]::Yes) { return }
        $r = Invoke-Adb "-s `"$serial`" shell pm clear $pkg" 8000 $true
        if ($r -match 'Success') {
            Show-Balloon (T "AppMgrTitle") (T "AppMgrActionOk" @("pm clear", $pkg)) ([System.Windows.Forms.ToolTipIcon]::Info)
        } else {
            Show-Balloon (T "AppMgrTitle") (T "AppMgrActionFail" @("pm clear", $r)) ([System.Windows.Forms.ToolTipIcon]::Warning)
        }
    })

    $btnDisable.Add_Click({
        $pkg = & $getSelectedPkg
        if (-not $pkg) { return }
        $ans = [System.Windows.Forms.MessageBox]::Show((T "AppMgrConfirmDisable" @($pkg)), (T "AppMgrTitle"), [System.Windows.Forms.MessageBoxButtons]::YesNo, [System.Windows.Forms.MessageBoxIcon]::Question)
        if ($ans -ne [System.Windows.Forms.DialogResult]::Yes) { return }
        $r = Invoke-Adb "-s `"$serial`" shell pm disable-user --user 0 $pkg" 8000 $true
        if ($r -match 'new state:\s*disabled') {
            Show-Balloon (T "AppMgrTitle") (T "AppMgrActionOk" @("disable", $pkg)) ([System.Windows.Forms.ToolTipIcon]::Info)
            & $loadPackages
        } else {
            Show-Balloon (T "AppMgrTitle") (T "AppMgrActionFail" @("disable", $r)) ([System.Windows.Forms.ToolTipIcon]::Warning)
        }
    })

    $btnUninstall.Add_Click({
        $pkg = & $getSelectedPkg
        if (-not $pkg) { return }
        $ans = [System.Windows.Forms.MessageBox]::Show((T "AppMgrConfirmUninstall" @($pkg)), (T "AppMgrTitle"), [System.Windows.Forms.MessageBoxButtons]::YesNo, [System.Windows.Forms.MessageBoxIcon]::Warning)
        if ($ans -ne [System.Windows.Forms.DialogResult]::Yes) { return }
        $r = Invoke-Adb "-s `"$serial`" shell pm uninstall -k --user 0 $pkg" 10000 $true
        if ($r -match 'Success') {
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
        $r1 = if ($canInstExist) { Invoke-Adb "-s `"$serial`" shell cmd package install-existing $pkg" 8000 $true } else { "" }
        $r2 = Invoke-Adb "-s `"$serial`" shell pm enable $pkg" 8000 $true
        if ($r1 -match 'installed for user' -or $r2 -match 'enabled') {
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
    [System.Windows.Forms.Application]::DoEvents()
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
        Show-Balloon (T "UpdTitle") (T "UpdRepoSaved" @($val)) ([System.Windows.Forms.ToolTipIcon]::Info)
    } else {
        $script:GitHubRepo = $script:DefaultGitHubRepo
        Save-MonitorConfig
        Show-Balloon (T "UpdTitle") (T "UpdRepoCleared" @($script:DefaultGitHubRepo)) ([System.Windows.Forms.ToolTipIcon]::Info)
    }
    return $true
}

function Close-AppCleanly {
    $script:ExitRequested = $true
    if ($timer) { try { $timer.Stop() } catch {} }
    if ($script:BgTimer) { try { $script:BgTimer.Stop() } catch {} }
    # Never leave a phone with charging disabled in sysfs after the app is gone
    if ($script:ChargeCutoffActive -and $script:ChargeCutoffSerial) {
        try { Set-PhoneChargingState $script:ChargeCutoffSerial $true | Out-Null } catch {}
        $script:ChargeCutoffActive = $false
        $script:ChargeCutoffSerial = $null
    }
    if ($script:LogcatProcess) { Stop-LiveLogcat $true }
    if ($script:ScreenRecProcess) { Stop-ScreenRecord $true $true }
    Stop-AllBackgroundAdbTasks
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

function Invoke-SelfUpdate([string]$downloadUrl, [string]$assetName, [string]$newVersion, [string]$fallbackHtmlUrl) {
    if ($script:SelfUpdateRunning) { return }
    if ($script:BgTasks.Count -gt 0) {
        Show-Balloon (T "UpdTitle") (T "BgBusyUpdate") ([System.Windows.Forms.ToolTipIcon]::Warning)
        return
    }
    $wasRunning = ($null -ne $timer -and $timer.Enabled)
    if ($wasRunning) { $timer.Stop() }

    $updRoot = Join-Path $env:TEMP "ADBMonitor_Update"
    $script:SelfUpdateRunning = $true
    try {
        if (Test-Path -LiteralPath $updRoot) { Remove-Item -LiteralPath $updRoot -Recurse -Force -ErrorAction SilentlyContinue }
        New-Item -ItemType Directory -Path $updRoot -Force | Out-Null

        Show-Balloon (T "UpdTitle") (T "UpdDownloading" @($newVersion, $assetName)) ([System.Windows.Forms.ToolTipIcon]::Info)
        [System.Windows.Forms.Application]::DoEvents()

        $dlPath = Join-Path $updRoot $assetName
        [Net.ServicePointManager]::SecurityProtocol = [Net.SecurityProtocolType]::Tls12
        $wc = New-Object System.Net.WebClient
        $wc.Headers.Add("User-Agent", "ADB-Monitor/$($script:AppVersion)")
        try {
            # Asynchronous download + message pump: the tray stays responsive, hard limit 10 min
            $dlTask = $wc.DownloadFileTaskAsync($downloadUrl, $dlPath)
            $dlStart = Get-Date
            while (-not $dlTask.IsCompleted) {
                if ($script:ExitRequested) { $wc.CancelAsync(); return }
                [System.Windows.Forms.Application]::DoEvents()
                Start-Sleep -Milliseconds 100
                if (((Get-Date) - $dlStart).TotalSeconds -gt 600) { $wc.CancelAsync(); throw (T "UpdInvalidFile") }
            }
            if ($dlTask.IsFaulted) { throw $dlTask.Exception.GetBaseException() }
            if ($dlTask.IsCanceled) { throw (T "UpdInvalidFile") }
        } finally {
            $wc.Dispose()
        }

        if (-not (Test-Path -LiteralPath $dlPath) -or ((Get-Item -LiteralPath $dlPath).Length -lt 4096)) {
            throw (T "UpdInvalidFile")
        }

        $stageDir = Join-Path $updRoot "staged"
        New-Item -ItemType Directory -Path $stageDir -Force | Out-Null
        $stagedScript = $null

        if ($assetName -match '(?i)\.zip$') {
            Show-Balloon (T "UpdTitle") (T "UpdExtracting" @($newVersion)) ([System.Windows.Forms.ToolTipIcon]::Info)
            [System.Windows.Forms.Application]::DoEvents()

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
            foreach ($extraFile in @("INSTRUKCJA.txt", "README_EN.txt", "Uninstall_ADB_Monitor.bat")) {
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

        # Stop active recordings/logcat BEFORE launching updater so Close-AppCleanly releases the Mutex immediately
        if ($script:LogcatProcess) { Stop-LiveLogcat $true }
        if ($script:ScreenRecProcess) { Stop-ScreenRecord $true $true }
        if ($script:BugreportProcess) {
            try { if (-not $script:BugreportProcess.HasExited) { $script:BugreportProcess.Kill() } } catch {}
            try { $script:BugreportProcess.Dispose() } catch {}
            $script:BugreportProcess = $null
        }
        if ($script:FfmpegProcess) {
            try { if (-not $script:FfmpegProcess.HasExited) { $script:FfmpegProcess.Kill() } } catch {}
            try { $script:FfmpegProcess.Dispose() } catch {}
            $script:FfmpegProcess = $null
        }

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

        # Detached helper: waits up to 30s for parent exit, retries file copy on AV lock, reports error if failed, then relaunches
        $helperPath = Join-Path $updRoot "apply_update.ps1"
        $helperLines = @(
            'param([string]$PlanFile)',
            'Add-Type -AssemblyName System.Windows.Forms',
            '$plan = Get-Content -LiteralPath $PlanFile -Raw -Encoding UTF8 | ConvertFrom-Json',
            'try { Wait-Process -Id ([int]$plan.ParentPid) -Timeout 30 -ErrorAction SilentlyContinue } catch {}',
            '# Parent still alive after 30 s (hung COM / adb): stop it, otherwise the relaunched copy would find the mutex taken',
            '$old = Get-Process -Id ([int]$plan.ParentPid) -ErrorAction SilentlyContinue',
            'if ($old) { try { Stop-Process -Id $old.Id -Force -ErrorAction SilentlyContinue } catch {}; Start-Sleep -Milliseconds 700 }',
            'Start-Sleep -Milliseconds 800',
            '$copied = $false',
            '$lastErr = ""',
            'for ($try = 1; $try -le 6; $try++) {',
            '    try {',
            '        Copy-Item -LiteralPath (Join-Path $plan.StageDir "adb_monitor.ps1") -Destination $plan.TargetScript -Force -ErrorAction Stop',
            '        $copied = $true',
            '        break',
            '    } catch {',
            '        $lastErr = $_.Exception.Message',
            '        Start-Sleep -Milliseconds 500',
            '    }',
            '}',
            'if ($copied) {',
            '    try {',
            '        $stIcons = Join-Path $plan.StageDir "icons"',
            '        if (Test-Path -LiteralPath $stIcons) {',
            '            $dstIcons = Join-Path $plan.TargetDir "icons"',
            '            if (-not (Test-Path -LiteralPath $dstIcons)) { New-Item -ItemType Directory -Path $dstIcons -Force | Out-Null }',
            '            foreach ($ico in @(Get-ChildItem -LiteralPath $stIcons -Filter "*.ico" -File -ErrorAction SilentlyContinue)) { Copy-Item -LiteralPath $ico.FullName -Destination (Join-Path $dstIcons $ico.Name) -Force -ErrorAction SilentlyContinue }',
            '        }',
            '        foreach ($doc in @("INSTRUKCJA.txt", "README_EN.txt")) {',
            '            $sd = Join-Path $plan.StageDir $doc',
            '            if (Test-Path -LiteralPath $sd) { Copy-Item -LiteralPath $sd -Destination (Join-Path $plan.TargetDir $doc) -Force -ErrorAction SilentlyContinue }',
            '        }',
            '        $stToolsDoc = Join-Path $plan.StageDir "tools\README_TOOLS.txt"',
            '        $dstToolsDir = Join-Path $plan.TargetDir "tools"',
            '        if ((Test-Path -LiteralPath $stToolsDoc) -and (Test-Path -LiteralPath $dstToolsDir)) {',
            '            Copy-Item -LiteralPath $stToolsDoc -Destination (Join-Path $dstToolsDir "README_TOOLS.txt") -Force -ErrorAction SilentlyContinue',
            '        }',
            '        $stUninst = Join-Path $plan.StageDir "Uninstall_ADB_Monitor.bat"',
            '        $dstUninst = Join-Path $plan.TargetDir "Uninstall_ADB_Monitor.bat"',
            '        if ((Test-Path -LiteralPath $stUninst) -and (Test-Path -LiteralPath $dstUninst)) {',
            '            Copy-Item -LiteralPath $stUninst -Destination $dstUninst -Force -ErrorAction SilentlyContinue',
            '        }',
            '        $regPath = "HKCU:\Software\Microsoft\Windows\CurrentVersion\Uninstall\ADBMonitor"',
            '        if (Test-Path $regPath) {',
            '            $instLoc = (Get-ItemProperty -Path $regPath -Name "InstallLocation" -ErrorAction SilentlyContinue).InstallLocation',
            '            if ($instLoc -and ([System.IO.Path]::GetFullPath($instLoc).TrimEnd("\") -ieq [System.IO.Path]::GetFullPath($plan.TargetDir).TrimEnd("\"))) {',
            '                Set-ItemProperty -Path $regPath -Name "DisplayVersion" -Value $plan.NewVer -ErrorAction SilentlyContinue',
            '            }',
            '        }',
            '    } catch {}',
            '} else {',
            '    try {',
            '        Set-Content -Path (Join-Path $env:TEMP "ADBMonitor_Update_Error.log") -Value $lastErr -Force -Encoding UTF8',
            '        [System.Windows.Forms.MessageBox]::Show(([string]$plan.FailBody -f $lastErr), $plan.FailTitle, [System.Windows.Forms.MessageBoxButtons]::OK, [System.Windows.Forms.MessageBoxIcon]::Warning) | Out-Null',
            '    } catch {}',
            '}',
            '$psExe = "$env:SystemRoot\System32\WindowsPowerShell\v1.0\powershell.exe"',
            'Start-Process -FilePath $psExe -ArgumentList "-NoProfile -STA -ExecutionPolicy Bypass -WindowStyle Hidden -File `"$($plan.TargetScript)`"" -WorkingDirectory $plan.TargetDir -WindowStyle Hidden',
            'Start-Sleep -Milliseconds 1500',
            'try { Remove-Item -LiteralPath $plan.CleanupDir -Recurse -Force -ErrorAction SilentlyContinue } catch {}'
        )
        Set-Content -LiteralPath $helperPath -Value $helperLines -Force -Encoding UTF8

        Show-Balloon (T "UpdApplyingTitle" @($newVersion)) (T "UpdApplyingBody" @($newVersion)) ([System.Windows.Forms.ToolTipIcon]::Info)
        [System.Windows.Forms.Application]::DoEvents()
        Start-Sleep -Milliseconds 1000

        $psExe = "$env:SystemRoot\System32\WindowsPowerShell\v1.0\powershell.exe"
        $helperArgs = "-NoProfile -STA -ExecutionPolicy Bypass -WindowStyle Hidden -File `"$helperPath`" -PlanFile `"$planPath`""
        Start-Process -FilePath $psExe -ArgumentList $helperArgs -WorkingDirectory $env:TEMP -WindowStyle Hidden

        Close-AppCleanly
    } catch {
        if (Test-Path -LiteralPath $updRoot) { Remove-Item -LiteralPath $updRoot -Recurse -Force -ErrorAction SilentlyContinue }
        if ($wasRunning) { $timer.Start() }
        $ans = Invoke-WithPausedTimer {
            [System.Windows.Forms.MessageBox]::Show(
                (T "UpdAutoFail" @($_.Exception.Message)),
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
    [System.Windows.Forms.Application]::DoEvents()

    try {
        [Net.ServicePointManager]::SecurityProtocol = [Net.SecurityProtocolType]::Tls12
        $uri = "https://api.github.com/repos/$repo/releases/latest"
        $headers = @{ "User-Agent" = "ADB-Monitor/$($script:AppVersion)"; "Accept" = "application/vnd.github+json" }
        $rel = Invoke-RestMethod -Uri $uri -Headers $headers -TimeoutSec 10 -ErrorAction Stop

        $latestTag = ([string]$rel.tag_name).Trim()
        $cleanLatest = ($latestTag -replace '^v', '') -replace '[^0-9.].*$', ''
        $relName = if ($rel.name) { [string]$rel.name } else { $latestTag }
        $htmlUrl = if ($rel.html_url) { [string]$rel.html_url } else { "https://github.com/$repo/releases" }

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
                    Invoke-SelfUpdate ([string]$chosenAsset.browser_download_url) ([string]$chosenAsset.name) $cleanLatest $htmlUrl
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
    $ans = Invoke-WithPausedTimer {
        [System.Windows.Forms.MessageBox]::Show(
            (T "RebootConfirmBody" @($label)),
            (T "RebootConfirmTitle"),
            [System.Windows.Forms.MessageBoxButtons]::YesNo,
            [System.Windows.Forms.MessageBoxIcon]::Question
        )
    }
    if ($ans -eq [System.Windows.Forms.DialogResult]::Yes) {
        $arg = if ($mode) { "-s `"$($script:ActiveSerial)`" reboot $mode" } else { "-s `"$($script:ActiveSerial)`" reboot" }
        Invoke-Adb $arg 4000 | Out-Null
        Show-Balloon (T "RebootTitle") (T "RebootSent" @($label)) ([System.Windows.Forms.ToolTipIcon]::Info)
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

function Invoke-AdbUtf8([string]$arguments, [int]$timeoutMs = 15000) {
    $p = $null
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
    [System.Windows.Forms.Application]::DoEvents()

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
    [System.Windows.Forms.Application]::DoEvents()

    try {
        $logDir = Get-LogDirectory
        $safeModel = Get-SafeFileName $script:ActiveModel
        $stamp = (Get-Date).ToString("yyyy-MM-dd_HH-mm-ss")

        $finalFile = Join-Path $logDir "Logcat_Live_${safeModel}_${stamp}.txt"
        $rawFile   = Join-Path $env:TEMP "adb_monitor_logcat_${stamp}.raw"
        $errFile   = Join-Path $env:TEMP "adb_monitor_logcat_${stamp}.err"

        $header = Get-DeviceLogHeader $serial (T "LiveLogHdr")
        Invoke-Adb "-s `"$serial`" logcat -c" 4000 | Out-Null

        $argStr = "-s `"$serial`" logcat -v threadtime"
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

    try {
        if ($finalFile) {
            $utf8NoBom = New-Object System.Text.UTF8Encoding($false)
            $fsOut = [System.IO.File]::Create($finalFile)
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
        Show-Balloon (T "LiveLogSaveErrTitle") $_.Exception.Message ([System.Windows.Forms.ToolTipIcon]::Error)
    } finally {
        if ($rawFile -and (Test-Path -LiteralPath $rawFile)) { Remove-Item -LiteralPath $rawFile -Force -ErrorAction SilentlyContinue }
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
    $notify.Icon = $iconWarning
    Set-TrayText (T "AdbRestartTray")
    $itemStatus.Text = T "AdbRestartStatus"
    Invoke-Adb "kill-server" 3000 | Out-Null
    Start-Sleep -Milliseconds 1000
    Invoke-Adb "start-server" 5000 | Out-Null
    if ($showInfo) {
        Show-Balloon "ADB Monitor" (T "AdbRestartDone") ([System.Windows.Forms.ToolTipIcon]::Info)
    }
}

# --- Completion of background adb jobs (push / install / pulls / bridge start) ---
function Complete-AdbChain($task) {
    $ctx = $task.Ctx
    $results = @($task.Results)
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
            $txt = if ($results.Count -gt 0) { [string]$results[0].Text } else { "" }
            if ($txt -cmatch '(?m)^Success\s*$') {
                Show-Balloon (T "ApkDoneTitle") (T "ApkDoneBody" @($ctx.Name)) ([System.Windows.Forms.ToolTipIcon]::Info)
            } else {
                $why = ($txt -replace '\s+', ' ').Trim()
                if ($why.Length -gt 160) { $why = $why.Substring(0, 160) + "..." }
                Show-Balloon (T "ApkErrTitle") (T "ApkErrBody" @($ctx.Name, $why)) ([System.Windows.Forms.ToolTipIcon]::Error)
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
                # The phone copy is removed ONLY after a verified, complete pull
                Invoke-Adb "-s `"$($ctx.Serial)`" shell rm -f `"$($ctx.Remote)`"" 4000 | Out-Null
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
            Start-Sleep -Milliseconds 800
            $st = Get-PrivilegeBridgeStatus $ctx.Serial
            Update-BridgeMenuStatus $st
            $running = ($st -and ($st.ShizukuRunning -or ($ctx.Kind -eq "Porter" -and $st.PorterRunning)))
            if ($running) {
                Show-Balloon (T "BridgeReconnectedTitle") (T "BridgeReconnectedBody" @($ctx.Kind, $script:BridgeStatusText)) ([System.Windows.Forms.ToolTipIcon]::Info)
            }
        }
    }
}

# Separate light timer for background adb jobs: keeps ticking while modal dialogs pause the main timer
function Invoke-BackgroundPoll {
    if ($script:BgPolling -or $script:ExitRequested) { return }
    $script:BgPolling = $true
    try { Update-BackgroundAdbTasks } catch {} finally { $script:BgPolling = $false }
}

# --- Main diagnostic loop (every 3 seconds) ---
function Update-AdbStatus([bool]$forceBalloon = $false) {
    if ($script:IsUpdating) { return }
    $script:IsUpdating = $true
    try {
    Check-BackgroundLogs
    $output = Invoke-Adb "devices -l" 4000

    if ($output -eq "TIMEOUT") {
        $notify.Icon = $iconWarning
        Set-TrayText (T "AdbHungTray")
        if (((Get-Date) - $script:LastAutoRestart).TotalSeconds -gt 30) {
            $script:LastAutoRestart = Get-Date
            Show-Balloon "ADB Monitor" (T "AdbHungBody") ([System.Windows.Forms.ToolTipIcon]::Warning)
            Restart-AdbServer $false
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
        $selectedDev = $devicesList | Where-Object { $_.Serial -eq $script:PreferredSerial } | Select-Object -First 1
    }
    if (-not $selectedDev -and $devicesList.Count -gt 0) {
        $selectedDev = $devicesList | Where-Object { $_.Type -eq "USB" } | Select-Object -First 1
        if (-not $selectedDev) { $selectedDev = $devicesList[0] }
    }

    $script:ActiveSerial = if ($selectedDev) { $selectedDev.Serial } else { $null }
    $script:ActiveModel  = if ($selectedDev) { $selectedDev.Model } else { T "DefaultPhone" }

    # Rebuild Active Device submenu only when device list or selection changes
    $devSig = (($devicesList | ForEach-Object { "$($_.Serial)|$($_.Model)" }) -join ";") + "#" + $script:PreferredSerial + "#" + $script:ActiveSerial
    if ($devSig -ne $script:LastDeviceSig) {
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
                Set-TrayText "ADB [$connType]: $($script:ActiveModel) | $($batInfo.ShortText)"
                $itemStatus.Text          = "Status: $($script:ActiveModel) [$connType] | $($batInfo.DetailText)"
                Test-BatteryChargeLimit $batInfo $script:ActiveSerial
            } else {
                Set-TrayText "ADB [$connType]: $($script:ActiveModel)"
                $itemStatus.Text = "Status: $($script:ActiveModel) [$connType]"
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
            $connType = if ($usbSerial -and $wifiSerial) { "USB + Wi-Fi" } elseif ($selectedDev) { $selectedDev.Type } else { "USB" }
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
                    Restart-AdbServer $false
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
    Invoke-Adb "disconnect" 4000 | Out-Null
    Show-Balloon "ADB Wi-Fi" (T "WifiDisconnBody") ([System.Windows.Forms.ToolTipIcon]::Info)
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
$itemPullApk.Add_Click({ Show-AppManagerDialog 0 })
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
    $res = Set-PhoneChargingState $script:ActiveSerial $true
    $script:ChargeCutoffActive = $false
    $script:ChargeCutoffSerial = $null
    if ($res.Success) {
        Show-Balloon (T "ResumeDoneTitle") (T "ResumeDoneBody") ([System.Windows.Forms.ToolTipIcon]::Info)
    } else {
        Show-Balloon (T "BatPrefix") (T "ResumeNoneBody") ([System.Windows.Forms.ToolTipIcon]::Warning)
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
    if ($p) { $script:AdbPath = $p; $script:LastState = "retry"; Update-AdbStatus $true }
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

$itemExit.Add_Click({ Close-AppCleanly })

# 3-second polling timer
$timer = New-Object System.Windows.Forms.Timer
$timer.Interval = 3000
$timer.Add_Tick({ Update-AdbStatus $false })
$timer.Start()

# Background adb jobs timer (push / APK install / pulls / bridge start)
$script:BgTimer = New-Object System.Windows.Forms.Timer
$script:BgTimer.Interval = 1500
$script:BgTimer.Add_Tick({ Invoke-BackgroundPoll })
$script:BgTimer.Start()

try {
    Update-AdbStatus $false
    [System.Windows.Forms.Application]::Run()
} finally {
    try { $timer.Dispose() } catch {}
    try { $script:BgTimer.Dispose() } catch {}
    try { $mutex.ReleaseMutex() } catch {}
    try { $mutex.Dispose() } catch {}
}

# Changelog — ADB Monitor

Wszystkie istotne zmiany w projekcie. Format oparty na [Keep a Changelog](https://keepachangelog.com/pl/1.1.0/).

## [3.0.1] — 2026-12-31

[Audyt funkcjonalny 3.0.0](docs/audit-functional-3.0.0/AUDYT_ADB_MONITOR_3.0.0_PL.md) i [raport poprawek](docs/AUDIT_FIXES_3.0.1.md).

- Ręczny wybór telefonu od razu blokuje akcje dla poprzedniego urządzenia. Można włączyć zapamiętywanie wybranego telefonu USB. Historia zadań rozróżnia urządzenia.
- Kopiowanie na telefon korzysta z nazw tymczasowych. Nagrywanie zatrzymuje tylko własną sesję. Niedostępny folder wyników wymaga decyzji użytkownika.
- Po uśpieniu można ponowić przerwane odczyty. Lista aplikacji powstaje w tle i wymaga kompletu danych. Sprawdzenie ABI poprzedza potwierdzenie zgodności APK.
- Wznowienie ładowania jest dostępne bez ADB. Migracja zachowuje zapisy odzyskiwania. Sterowanie gniazdkiem wymaga potwierdzenia stanu.
- Zmiany obejmują też ADB przez Wi-Fi, logcat, mDNS, przerwanie wieloetapowych poleceń, ustawienia narzędzi oraz obsługę procesów zewnętrznych.
- Instalator sprawdza pakiet i ADB przed podmianą plików. Skróty prowadzą do programu EXE. Aktualizator sprawdza sumy plików i czeka na gotowość nowej wersji.
- Publikacja wymaga udanego testu instalacji z gotowego ZIP na Windows.

### English

- Device selection, transfers, recording, interrupted reads and charging recovery now track the intended phone.
- App list parsing runs in the background. APK checks distinguish missing data from confirmed compatibility.
- The installer validates ADB and the release files, backs up replaced files and uses the EXE launcher. Updates verify payload hashes and wait for application startup.

## [3.0.0] — 2026-12-25

Wydanie po [audycie wersji 2.8.0](docs/AUDIT_2.8.0_PL.md). Każde ustalenie i jego poprawkę opisuje
[raport zmian](docs/AUDIT_FIXES_3.0.0.md).

### Dodano

- Panel pod lewym przyciskiem ikony: stan telefonu, bateria, cztery najczęstsze czynności, pole
  na pliki i ostatnie zadanie. Bez telefonu pokazuje trzy kroki podłączenia.
- Okno Ustawienia z pięcioma stronami oraz okna Diagnostyka i Wi-Fi.
- Pytanie o zgodę na cotygodniowe sprawdzanie aktualizacji i okno „Co nowego” przed aktualizacją.
- Oznaczenie zgodności, zmiany wersji i wrażliwych uprawnień przed instalacją APK.
- Kolumny z ryzykiem i stanem w menedżerze aplikacji oraz nazwa aplikacji (z aapt2).
- `README.md` z krótkim startem.

### Zmieniono

- Menu ikony ma siedem pozycji. Pełne menu z 2.8.0 zostaje jako „Klasyczne menu”, a rzadkie
  i ryzykowne polecenia włącza „Pokaż funkcje zaawansowane”.
- Limit ładowania jest wyłączony w nowych instalacjach. Aktualizacja zachowuje dotychczasowy.
- Instalator pokazuje narzędzia dodatkowe dopiero po rozwinięciu, pamięta wybrane skróty
  i proponuje zatrzymanie ADB uruchomionego z folderu programu.
- Ustawienia są w `%LOCALAPPDATA%\ADB Monitor`. Program kopiuje tam ustawienia z 2.x.
  Wersja przenośna trzyma je obok programu.
- `ADB_Monitor.exe` działa przy domyślnych zasadach Windows i mówi, dlaczego program się nie uruchomił.

### Poprawiono

- Okna nie zamierają, gdy telefon, sieć lub ADB nie odpowiada.
- Pojedynczy błąd ADB nie restartuje serwera i nie zmienia stanu telefonu. Komunikat podaje przyczynę.
- Zamknięcie w trakcie zadania pyta, czy poczekać, czy przerwać.
- Aktualizacja po przerwaniu wraca do działającej wersji, a pobrany plik jest sprawdzany przed użyciem.
- Menedżer aplikacji nie myli pakietów i nie ukrywa niepełnej listy z telefonu.
- Skróty z Menu Start znikają przy odinstalowaniu. Deinstalator z rozpakowanej paczki usuwa
  zainstalowany program, a deinstalator kopii przenośnej nie rusza zainstalowanej.
- Podłączenie drugiego telefonu nie przerywa kopiowania na pierwszy. Długie kopiowanie nie jest
  przerywane po 30 minutach, a skopiowany w całości plik nie znika po przerwaniu zadania.
- Gdy odcięcie ładowania nie działa, program ostrzega po minucie. Wyłączone gniazdko można włączyć
  także bez telefonu.
- Wydania nie są już usuwane przez cotygodniowe porządki.

### Bezpieczeństwo

- Nazwa pakietu z pliku APK jest sprawdzana, zanim trafi do polecenia dla telefonu.

### Projekt

- Źródła są podzielone na pliki w `src/`. Testy uruchamiają prawdziwy program z atrapą `adb.exe`,
  otwierają wszystkie okna w obu językach oraz instalują, aktualizują i usuwają program.

## [2.8.0] — 2026-12-16

### Dodano

- Panel aktywnych transferów z historią sesji i przerywaniem kopiowania.
- Opcjonalny program uruchamiający `ADB_Monitor.exe` dla Windows PowerShell 5.1.
- Odzyskiwanie stanu ładowania po restarcie i kopie plików podczas aktualizacji.

### Poprawiono

- Kolejkę zadań, wybór telefonu i profilu, logcat, uprawnienia, potwierdzenia operacji i obsługę plików APK.
- Reakcję interfejsu na wolne ADB, układ menedżera, podgląd APK i instalator PL/EN.
- Weryfikację aktualizacji, zapis ustawień i zakres eksportu diagnostycznego.

### Przy aktualizacji

- Przed instalacją zamknij poprzednią kopię i narzędzia. Home Assistant wymaga HTTPS i ponownego podania tokenu.
- Szczegóły zawiera [raport wdrożeniowy](docs/AUDIT_FIXES_2.8.0.md).

## [2.7.0] — 2026-12-06

Wydanie z nowymi funkcjami ADB, integracją z dodatkowymi narzędziami
i zabezpieczeniami przed operacjami, które mogą uszkodzić telefon.

### Bezpieczeństwo

- **Menedżer aplikacji blokuje niebezpieczne operacje.** Wyłączenie, odinstalowanie
  i wyczyszczenie danych pakietów krytycznych (np. `com.android.systemui`, `android`,
  `com.android.settings`, `com.android.phone`, instalator pakietów, kontroler uprawnień,
  stos sieciowy) jest zablokowane. To samo dotyczy pakietów oznaczonych przez
  Universal Android Debloater jako „Unsafe”.
- **Ryzykowne pakiety wymagają dodatkowego potwierdzenia**, domyślnie „Nie”.
  Dotyczy to launcherów, klawiatur, Usług Google Play, Sklepu Play, WebView
  oraz pakietów UAD „Expert” i „Advanced”.
- **Samoaktualizacja sprawdza sumę SHA-256.** Suma pochodzi z pola `digest` zasobu GitHub,
  z pliku `<plik>.sha256` albo z `SHA256SUMS`.
  - Gdy suma się nie zgadza, plik jest usuwany, a aktualizacja przerwana.
  - Gdy wydanie nie publikuje sumy, program pyta; domyślna odpowiedź to „nie instaluj”.
  - Jeśli zainstalowany skrypt ma ważny podpis Authenticode, aktualizacja musi być
    podpisana tym samym certyfikatem.
- **„Rozłącz Wi-Fi” wykonuje teraz `adb usb`** przed rozłączeniem. Port 5555 nie zostaje
  otwarty w sieci.
- **Token Home Assistant jest szyfrowany przez Windows DPAPI.** Raport diagnostyczny ukrywa
  token, adres gniazdka i komendę PC.
- Argumenty poleceń adb nie są zapisywane do dziennika błędów, bo mogą zawierać tekst
  ze schowka, np. hasła.

### Dodane — instalacja aplikacji

- Instalacja wielu plików naraz. Split APK instaluje się przez `adb install-multiple`.
- Paczki APKS, XAPK i APKM są obsługiwane razem z danymi OBB. Rozpakowywanie jest
  zabezpieczone przed zip-slip.
- Pliki AAB instaluje bundletool (wymaga Javy 11+).
- Okno informacji o APK (aapt2): nazwa, wersja, min. i docelowe SDK, architektury,
  uprawnienia, ikona. Ostrzega, gdy telefon ma za stary Android.
- Okno „upuść pliki”: pakiety są instalowane, inne pliki i foldery kopiowane do `Download`.

### Dodane — telefon

- Ustawienia telefonu:
  - skala animacji;
  - tryb ciemny;
  - „nie wygaszaj przy ładowaniu”;
  - DPI i rozdzielczość, z potwierdzeniem i przywróceniem poprzedniej wartości;
  - reset.
- Uprawnienia aplikacji: lista uprawnień runtime, nadawanie i odbieranie.
- Biała lista optymalizacji baterii (Doze).
- Logcat jednej aplikacji (`logcat --pid`, Android 7+).
- Powiadomienia o awariach aplikacji (`logcat -b crash`): dymek i zapis szczegółów.
- Przekierowanie portów: `adb forward` i `adb reverse`.
- Aktualizacja OTA przez `adb sideload`, z potwierdzeniem.
- Kondycja baterii: cykle ładowania, pojemność fabryczna i aktualna, procent zużycia,
  gdy telefon je udostępnia.
- Gniazdko smart przy limicie ładowania (Shelly Gen1/Gen2+, Tasmota, Home Assistant).
  - Bez roota wyłącza ładowarkę przy limicie.
  - Opcjonalnie włącza ją 5% niżej.
  - Przy zamykaniu programu przywraca zasilanie.
- Lista Universal Android Debloater (pobierana na żądanie, GPL-3.0): opis i ocena
  ryzyka pakietu w Menedżerze aplikacji.

### Dodane — narzędzia

- scrcpy:
  - nagrywanie obrazu z dźwiękiem (MKV);
  - kamera telefonu;
  - aplikacja na wirtualnym ekranie (`--new-display`);
  - tryb OTG.

  Program sprawdza wersję scrcpy i Androida.
- gnirehtet: internet z PC do telefonu przez USB.
- Wyszukiwanie telefonów w sieci (`adb mdns services`) z łączeniem lub parowaniem
  jednym kliknięciem.

### Zmienione

- Wykrywanie telefonów zdarzeniami (`adb track-devices`). Gdy działa, odpytywanie spada
  z 3 s do 10 s.
- Nowoczesne powiadomienia Windows 10/11 (WinRT). Można je wyłączyć; po błędach program
  wraca do dymków. W trybie Portable nie zapisuje nic w rejestrze.
- „Zapisz diagnostykę”: wersje narzędzi, ścieżki, urządzenia, ustawienia bez sekretów
  i dziennik błędów programu (`adb_monitor_debug.log`, rotacja przy 1 MB).
- Błędy w zadaniach w tle i w aktualizacji trafiają do dziennika zamiast być ignorowane.
- Instalator ma pola gnirehtet, aapt2 i bundletool z automatycznym wykrywaniem
  (np. Android SDK build-tools, folder Pobrane). Wskazane pliki kopiuje do `tools\gnirehtet\`,
  `tools\aapt2\` i `tools\bundletool\`:
  - gnirehtet razem z `gnirehtet.apk`, bez duplikatu `adb.exe`;
  - aapt2 z wymaganym DLL.

  Ścieżki zapisuje dla programu. Ostrzega, gdy brakuje `gnirehtet.apk` albo Javy.
  Na małych ekranach okno instalatora jest przewijane.
- Deinstalator usuwa:
  - nowe pliki: ścieżki narzędzi, lista UAD, dziennik;
  - klucz powiadomień w rejestrze;
  - procesy gnirehtet i aapt2 uruchomione z folderu programu.

### Projekt

- CI na `windows-latest`: PSScriptAnalyzer (błędy) i testy Pester 5 w Windows PowerShell 5.1.
  Testy sprawdzają:
  - składnię wszystkich skryptów;
  - kompletność tłumaczeń;
  - kodowanie plików;
  - osadzone pliki w instalatorze;
  - parsery i reguły bezpieczeństwa.
- Workflow wydania (tag `v*`): testy, opcjonalne podpisanie, ZIP i plik `.sha256`.
- `build/Sign-Scripts.ps1` podpisuje `adb_monitor.ps1` certyfikatem Authenticode.
  Plików `.bat` nie da się podpisać.

## [2.6.1] — 2026-12-06

Wydanie poprawkowe po audycie technicznym wersji 2.6. Nie dodaje nowych funkcji.
Usuwa błędy, które mogły skasować dane, zawiesić ikonę w zasobniku albo zostawić
telefon z wyłączonym ładowaniem.

### Krytyczne

- **Deinstalator nie kasuje już całego folderu poleceniem `rmdir /s /q`.**
  Wcześniej uruchomienie go z niewłaściwego miejsca (np. z głównego folderu pendrive'a
  albo z Pulpitu) mogło usunąć wszystkie pliki w tym folderze. Teraz:
  - usuwa tylko pliki należące do ADB Monitor (skrypt, `icons\`, `tools\`,
    `platform-tools\`, instrukcje, `Start_ADB_Monitor.bat`, a przy pełnym usunięciu
    także pliki konfiguracji),
  - sam folder usuwa tylko wtedy, gdy po tym jest pusty,
  - odmawia usuwania plików z głównego folderu dysku, folderów użytkownika i systemowych
    oraz z folderu bez `adb_monitor.ps1` — wtedy usuwa tylko skróty i wpis w „Aplikacjach”,
  - folder instalacji ustala na podstawie własnej lokalizacji, potem wpisu `InstallLocation`
    w rejestrze,
  - zamyka tylko te procesy ADB Monitor, adb, scrcpy i ffmpeg, które pochodzą z tego folderu.
- **Nagranie ekranu nie jest już kasowane z telefonu po nieudanym pobraniu.**
  Plik na telefonie jest usuwany dopiero po sprawdzonym, kompletnym pobraniu na PC.
  Jeśli pobranie się nie uda, nagranie zostaje na telefonie, a powiadomienie podaje jego ścieżkę.

### Naprawione — aplikacja (`adb_monitor.ps1`)

- **Długie operacje działają w tle.** Wysyłanie plików na telefon, instalacja APK, eksport APK,
  pobieranie nagrania ekranu i uruchamianie Shizuku/Porter nie blokują już ikony w zasobniku
  i nie mają sztywnego limitu czasu. Obsługuje je osobny timer, który działa także przy
  otwartych oknach dialogowych.
  - Wynik każdego przesłanego pliku jest sprawdzany osobno.
  - Niekompletne pliki APK i nagrań są usuwane, także przy zamknięciu programu.
- **Odcięcie ładowania (root):** ładowanie jest wznawiane przy zamknięciu programu oraz po
  ponownym podłączeniu tego samego telefonu (gdy bateria spadła poniżej limitu). Odcięcie jest
  przypisane do konkretnego telefonu, więc przełączenie urządzenia go nie gubi.
- **Ścieżki z nawiasami `[ ]`** (np. `Pulpit\Pliki [2024]`) działają poprawnie — wszystkie
  operacje na plikach używają `-LiteralPath`.
- **Telefon Wi-Fi w stanie offline** jest rozłączany (`adb disconnect`) zamiast restartu
  całego serwera adb, który zrywał też połączenia USB i scrcpy.
- **Wycieki zasobów:** zwalniane są uchwyty ikon (HICON), pozycje menu urządzeń oraz procesy
  logcat i bugreport.
- **Pojedyncza instancja:** mutex w przestrzeni sesji (`Local\`), poprawnie przejmowany po
  awarii poprzedniej instancji i zawsze zwalniany przy wyjściu.
- **Odczyt wyjścia adb** ma limit czasu, więc serwer adb uruchomiony w tle nie może zawiesić programu.
- **Zrzut ekranu** ma limit czasu 20 s, gdy telefon przestaje odpowiadać.
- **Połączenie Wi-Fi z kabla:** adres IP jest odczytywany najpierw z `wlan0`, dopiero potem
  z tablicy tras — mniej błędnych adresów (np. z sieci komórkowej lub VPN).
- **Konwersja wideo (ffmpeg):**
  - nigdy nie nadpisuje istniejącego pliku (dodaje numer do nazwy),
  - lekki MP4 ma krótszy bok maks. 720 px i nie powiększa mniejszych nagrań,
  - ffmpeg nie czeka już na dane z klawiatury (`-nostdin`).
- **Menedżer aplikacji:** filtr nie rozróżnia wielkości liter, a wyłączenie aplikacji jest
  poprawnie rozpoznawane.
- **Folder logów:** program używa istniejącego folderu `ADB_Logi` lub `ADB_Logs` zamiast tworzyć
  drugi po zmianie języka.
- **Ustawienia:** niepoprawna wartość limitu ładowania w pliku konfiguracji jest ignorowana.

### Naprawione — samoaktualizacja

- Pobieranie nie zamraża okna i ma limit 10 minut.
- Wersje `2.6` i `2.6.0` są traktowane jako równe (wcześniej program proponował „aktualizację”
  do tej samej wersji).
- Aktualizacja nie startuje, gdy trwa operacja w tle.
- Przed aktualizacją trwające nagranie ekranu jest bezpiecznie kończone i pobierane.
- Jeśli podmiana plików się nie uda, pojawia się komunikat po polsku lub angielsku,
  a poprzednia wersja zostaje bez zmian.
- Jeśli stara instancja nie zamknie się w 30 s, jest zamykana wymuszenie, żeby nowa mogła wystartować.

### Naprawione — instalator (`Install_ADB_Monitor.bat`)

- Gdy wybrany folder to główny folder dysku, folder systemowy/użytkownika albo cudzy
  niepusty folder, instalator tworzy w nim własny podfolder zamiast instalować „luzem”.
- Przed nadpisaniem plików zamyka adb, scrcpy i ffmpeg uruchomione dokładnie z folderu docelowego.
- Pobieranie Platform-Tools nie zamraża okna („Nie odpowiada”).
- Okna nie da się zamknąć w trakcie instalacji.
- Kopiowane są wszystkie biblioteki DLL scrcpy oprócz `AdbWin*.dll`, więc obsługiwane są też
  nowsze wydania scrcpy (np. SDL3).
- Skrót „Odinstaluj” ma poprawną ikonę.
- Osadzone kopie deinstalatora i `tools\README_TOOLS.txt` są zgodne z plikami w paczce.

### Dokumentacja

- `INSTRUKCJA.txt`, `README_EN.txt`, `tools\README_TOOLS.txt`:
  - opis operacji w tle i bezpiecznego pobierania nagrań,
  - dopisany plik `ffmpeg_path.txt`,
  - dokładny opis skalowania 720 px i szybkiego eksportu APK,
  - ostrzeżenie, że sprzętowe odcięcie ładowania zostaje w telefonie do wznowienia albo restartu,
  - opis kopiowanych bibliotek scrcpy.

### Uwagi

- Zmiany nie były jeszcze testowane na Windows. Przed szerszym wydaniem warto sprawdzić
  instalację i deinstalację (także Portable na pendrivie), wysyłanie kilku plików,
  nagrywanie ekranu z odłączeniem kabla w trakcie pobierania, eksport split-APK
  oraz samoaktualizację.

## [2.6]

Poprzednia wersja (punkt wyjścia audytu).

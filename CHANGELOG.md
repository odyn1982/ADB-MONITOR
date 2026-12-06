# Changelog — ADB Monitor

Wszystkie istotne zmiany w projekcie. Format oparty na [Keep a Changelog](https://keepachangelog.com/pl/1.1.0/).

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

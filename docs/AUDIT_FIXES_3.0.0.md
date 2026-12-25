# ADB Monitor 3.0.0 — co zostało poprawione po audycie

25 grudnia 2026 · punkt odniesienia: [audyt wersji 2.8.0](AUDIT_2.8.0_PL.md), commit [9dbd8e7](https://github.com/odyn1982/ADB-MONITOR/commit/9dbd8e7193caa65617eba9731f0fb7702f396a38)

## W skrócie

- Wdrożone są zmiany do wszystkich 36 ustaleń: 1 krytycznego, 23 ważnych i 12 usprawnień. Trzy mają część, której nie da się zamknąć w kodzie: licencja (PRODUCT-006), pełna macierz skalowania (UX-002) i próba z czytnikiem ekranu (UX-004).
- Program nadal wydajemy jako jeden plik `adb_monitor.ps1`. Składa go `build/Merge-Source.ps1` z 37 plików w `src/`.
- GitHub Actions uruchamia teraz prawdziwy program w Windows PowerShell 5.1 z atrapą `adb.exe`, otwiera wszystkie okna po polsku i angielsku, a potem instaluje, aktualizuje i usuwa program.
- Nie wykonano żadnej próby na prawdziwym telefonie, gniazdku ani prywatnym komputerze.

## Wyniki sprawdzenia

@@RESULTS@@

## Ustalenie po ustaleniu

Kolumna „Sprawdzone przez” podaje plik testu z folderu `tests/` lub krok w GitHub Actions. Próba okien to `Run-Smoke.ps1`, próba instalacji to `Install-Smoke.ps1`.

### Krytyczne i ważne: technika

| ID | Co się zmieniło | Gdzie | Sprawdzone przez |
|---|---|---|---|
| TECH-001 | Bateria, stan telefonu, Shizuku i możliwości telefonu są czytane w tle. Żaden odczyt uruchamiany przez zegar programu nie otwiera okna oczekiwania. | `src/05-Async.ps1`, `src/06-Battery.ps1`, `src/25-Status.ps1` | Stability, próba okien |
| TECH-002 | Po nieudanym odcięciu ładowania zawsze pojawia się alarm z przyczyną. Nieudane wznowienie jest ponawiane po 1, 5 i 15 minutach. | `Start-ChargeCut`, `Complete-RootCut`, `Complete-ChargeAlarm` | Stability |
| TECH-003 | Jeden parser rozpoznaje USB, Wi-Fi (adres, mDNS, dopisek „(2)”) i emulator oraz stany recovery, sideload, authorizing, offline i brak uprawnień. | `src/05-Transport.ps1` | Stability |
| TECH-004 | Brak `adb.exe`, blokada startu, przekroczony czas i zawieszony serwer to osobne przypadki. Serwer jest restartowany po trzech błędach z rzędu, najwyżej trzy razy, w rosnących odstępach i nigdy podczas zadania. | `Register-ProbeFailure`, `Request-AdbRestart` | Stability |
| TECH-005 | Lista aplikacji pochodzi z jednego odczytu ze znacznikami końca. Niepełna odpowiedź jest nazwana, a działania wyłączone. | `ConvertFrom-AppListText`, `Complete-AppList` | Interface |
| TECH-006 | Otwarte okno nie zatrzymuje odczytu telefonu ani limitu ładowania. Wybrany telefon nie zmienia się pod otwartym oknem. | `Test-MonitorPaused`, `Update-AdbStatus` | Stability |
| TECH-007 | Aktualizacja nie wymaga już Menedżera zadań: instalator pyta, czy zatrzymać ADB uruchomiony z folderu programu. ADB z innego folderu działa dalej. | `Stop-OwnAdb` w instalatorze | Installer, próba instalacji |
| TECH-008 | EXE uruchamia skrypt przy domyślnych zasadach Windows, obserwuje start i podaje powód niepowodzenia. Zwraca wtedy kod 4. | `build/Launcher.cs` | Próba okien: zasady `Restricted` i `AllSigned` |
| TECH-009 | Przy wylogowaniu i wyłączaniu komputera program przywraca ładowanie w czasie, na który pozwala Windows. Po uśpieniu czyta stan od nowa. | `src/26-Lifecycle.ps1` | Stability |
| TECH-010 | Atrapa `adb.exe` w C#, prawdziwy start programu, 22 okna w dwóch językach i zrzuty jako artefakt. | `tests/fake-adb/`, `tests/Smoke.ps1`, `tests/Run-Smoke.ps1` | GitHub Actions |
| TECH-011 | Źródła w `src/`, jedno miejsce na polecenia menu, brak funkcji dłuższych niż 80 linii i nieużywanych. | `src/`, `build/Merge-Source.ps1` | AdbMonitor |
| TECH-012 | Porządki usuwają tylko uruchomienia Actions starsze niż 90 dni. Zadanie nie ma prawa zapisu do wydań. | `.github/workflows/weekly-cleanup.yml` | AdbMonitor, próba z atrapą API |
| TECH-013 | Aktualizacje, sumy kontrolne, lista UAD i gniazdko korzystają z zapytań w tle. | `Send-HttpRequest`, `Start-HttpAsync` | Stability |
| TECH-014 | Deinstalator usuwa skróty w obu językach razem z folderem w Menu Start. Obce pliki zostają. | `Remove-Shortcuts` w deinstalatorze | Installer, próba instalacji |

### Krytyczne i ważne: produkt i interfejs

| ID | Co się zmieniło | Gdzie | Sprawdzone przez |
|---|---|---|---|
| PRODUCT-001 | Limit ładowania jest wyłączony w nowych instalacjach. Program raz podpowiada, gdzie go włączyć. Aktualizacja zachowuje dotychczasowy. | `src/01-State.ps1`, `Show-ChargeLimitHint` | Stability |
| PRODUCT-002 | Zadania można zatrzymać, a „Zakończ” pyta: poczekaj, przerwij albo wróć. Aktualizacji OTA nie można przerwać. | `src/24-Jobs.ps1` | Product |
| PRODUCT-003 | Program pilnuje scrcpy i podaje przyczynę, gdy podgląd lub nagranie się nie uda. Puste nagranie nie jest ogłaszane jako zapisane. | `src/21-Scrcpy.ps1` | Product |
| PRODUCT-004 | Wynik działań na aplikacjach pochodzi z odpowiedzi telefonu. Domyślną odpowiedzią na ryzykowne pytanie jest „Nie”. | `Invoke-AppAction`, `Stop-ForegroundApp` | Product |
| PRODUCT-005 | Menedżer ma kolumny Nazwa, Pakiet, Ryzyko i Stan. Nazwę odczytuje na życzenie aapt2 i program ją zapamiętuje. | `src/13-AppManager.ps1` | Interface |
| PRODUCT-006 | `README.md` z trzema krokami, instrukcje skrócone o połowę, lista kroków w panelu bez telefonu. **Licencji nie dodano: wybiera ją właściciel.** | `README.md`, `INSTRUKCJA.txt`, `README_EN.txt` | Próba okien (panel bez telefonu) |
| UX-001 | Menu ikony ma siedem poleceń i listę urządzeń, reszta jest w panelu. „Klasyczne menu” zostaje w ustawieniach. | `src/09-Menu.ps1`, `src/09-Panel.ps1` | Interface, próba okien |
| UX-002 | Każde okno powstaje w jednej fabryce, skaluje się i układa kontrolki samo. | `src/04-Theme.ps1` | Interface, próba okien przy 100%, w emulatorze przy 125% |
| UX-003 | Komunikaty mówią, co się stało i co zrobić. Błędy ADB nazywają przyczynę. | `src/02-Strings.ps1` | Interface, AdbMonitor |
| UX-004 | Każde pole ma nazwę dla czytnika, przyciski mają skróty literowe, Esc zamyka okna, a cztery ikony różnią się kształtem. | `src/04-Theme.ps1`, `src/04-Icons.ps1` | Interface |

### Usprawnienia

| ID | Co się zmieniło | Gdzie | Sprawdzone przez |
|---|---|---|---|
| TECH-015 | `T` wstawia także 0 i pusty tekst. | `src/02-Common.ps1` | Interface |
| TECH-016 | Ustawienia zainstalowanego programu są w profilu użytkownika. Wersja przenośna trzyma je obok siebie. Brak zapisu jest zgłaszany raz. | `Initialize-DataDir`, `Move-LegacySettings` | Stability, Installer |
| TECH-017 | Gdy stara wersja nie zamknie się na czas, aktualizacja niczego nie zmienia i mówi dlaczego. | `src/14-Updates.ps1` | Safety |
| TECH-018 | Repozytorium musi mieć postać `właściciel/nazwa`, a obce wymaga świadomego „Tak”. | `Edit-GitHubRepo` | Stability, Product |
| UX-005 | Znak „&” w tekstach EN jest widoczny. | `src/02-Strings.ps1` | Interface |
| UX-006 | Ryzykowne działania mają osobny rząd i inny wygląd. | `New-AppManagerForm` | Interface |
| UX-007 | Dymek zaczyna się od modelu, baterii i mocy. Lewy przycisk otwiera panel. | `Get-TrayTooltip` | Interface |
| UX-008 | Jeden styl przycisków, odstępów i czcionek. Okna nie są stale na wierzchu. | `src/04-Theme.ps1` | Interface |
| UX-009 | Błąd w oknie gniazdka zostawia wpisane dane i wskazuje pole. | `Get-PlugFormProblem` | Interface |
| UX-010 | Narzędzia w instalatorze są zwinięte, a aktualizacja pamięta wybrane skróty. | `Install_ADB_Monitor.bat` | Installer, próba instalacji |
| PRODUCT-007 | Raport do zgłoszenia zawiera stan ADB i ostatnie błędy, bez ścieżek, numerów seryjnych i ustawień. | `Get-ShareableDiagnostics` | Product, Safety |
| PRODUCT-008 | Za zgodą użytkownika program raz w tygodniu sprawdza, czy jest nowa wersja, i pokazuje jedno powiadomienie. | `Invoke-ScheduledUpdateCheck` | Product |

@@REVIEW@@

## Zmiany, które zauważysz po aktualizacji

- Lewy przycisk ikony otwiera panel. Dawne menu włączysz w Ustawienia → Zaawansowane → „Klasyczne menu”.
- Program raz zapyta o cotygodniowe sprawdzanie aktualizacji.
- Ustawienia są kopiowane z folderu programu do `%LOCALAPPDATA%\ADB Monitor`. Stare pliki zostają jako kopia.
- Limit ładowania i funkcje zaawansowane pozostają takie jak w 2.8.0.

## Czego nie zrobiono

| Temat | Powód |
|---|---|
| Plik LICENSE | To decyzja prawna właściciela. Bez niej inni nie mają jasnej zgody na używanie i zmienianie kodu. |
| Etap 5 planu: motyw ciemny, nazwy własne telefonów, wyszukiwarka poleceń, WPF | Audyt odkłada go do czasu głosów użytkowników. |
| Próby na prawdziwym telefonie, gniazdku smart, w sieci Wi-Fi i z rootem | Środowisko testowe ich nie ma. Atrapa sprawdza logikę programu, a nie zachowanie konkretnego telefonu. |
| Skalowanie 150–200%, dwa monitory, czytnik ekranu, wysoki kontrast | Maszyna testowa GitHub ma jeden ekran przy 100%. Skalowanie 125% sprawdzono tylko w emulatorze Windows. |
| Podpis cyfrowy plików | Wymaga certyfikatu właściciela. Bez niego SmartScreen może ostrzegać. |

## Co warto sprawdzić na swoim telefonie

1. Podłączenie kablem, odłączenie i powrót po Wi-Fi.
2. Zrzut, podgląd ekranu i krótkie nagranie.
3. Limit ładowania: czy alarm pojawia się przy ustawionym poziomie, a z gniazdkiem smart, czy „Wznów ładowanie” działa.
4. Wylogowanie z Windows w trakcie odciętego ładowania.

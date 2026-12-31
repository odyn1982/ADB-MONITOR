# ADB Monitor 3.0.1 · raport poprawek po audycie funkcjonalnym

31 grudnia 2026 · [raport i materiał dowodowy z 3.0.0](audit-functional-3.0.0/AUDYT_ADB_MONITOR_3.0.0_PL.md) · [odtworzenie prób](audit-functional-3.0.0/Odtwarzanie_PL.md) · [instrukcja audytu](AUDIT_PROMPT_NO_UI.md)

Audyt obejmował commit [a43325c7](https://github.com/odyn1982/ADB-MONITOR/commit/a43325c7ecfc513395e9b38cdbcc166f60d8ed09). Prace rozpoczęto na [963ea1f0](https://github.com/odyn1982/ADB-MONITOR/commit/963ea1f086435cd5a93bedd094bd27dd6c339e9a). Między tymi wersjami zmieniła się dokumentacja PDF. Zachowano układ programu, mechanizm składania źródeł i zgodność z Windows PowerShell 5.1. Zmiany w kontrolkach dotyczą działania poleceń, blokad, komunikatów i opcjonalnego zapamiętania USB.

Poniższy rejestr przypisuje zmiany do wszystkich 32 pozycji. Rozróżnienie między ustaleniami potwierdzonymi, ryzykami i hipotezami pozostaje w pierwotnym raporcie. Ograniczenia weryfikacji podano na końcu.

## Urządzenia, zasilanie i stan aplikacji

| ID | Zmiana | Kod w katalogu [src](../src) |
|---|---|---|
| UI-FUNC-001 | Wybór urządzenia od razu unieważnia stary cel. Akcje czekają na wynik odczytu listy. | 09-Commands, 25-Status |
| TECH-001 | Powiązanie USB z mDNS wymaga zgodności identyfikatora. Sam model nie wystarcza do przejęcia sesji. | 25-Status, 06-Battery |
| TECH-003 | Odmowa zajętego klucza zwalnia oznaczenie odczytu możliwości. Odczyt stanu mostka można ponowić dla bieżącego celu. | 08-Capabilities, 07-Bridge, 25-Status |
| TECH-005 | Koniec sesji unieważnia wcześniejsze wyniki i wstrzymuje automatykę. Po wznowieniu odczyty zaczynają się od nowa. | 05-Async, 06-Battery, 26-Lifecycle |
| UI-FUNC-002 | Przerwany odczyt udostępnia ponowienie w żywym oknie. Zakończenie zadania sprawdza, czy okno nadal istnieje. | 05-Async, 12-Wifi, 13-AppManager, 17-Install, 23-Integrity |
| UI-FUNC-003 | Błąd odczytu usuwa stary procent i szczegóły. Zmiana języka odświeża opis pomiaru. | 06-Battery, 09-Commands |
| UI-FUNC-005 | Dostęp do wznowienia ładowania przez panel pozostaje aktywny przy oczekującym odzyskaniu również bez ADB. | 09-Panel, 09-Commands |
| PROD-002 | Program i instalator łączą zapisy odzyskiwania. Oryginał znika dopiero po odczycie zwrotnym. Konflikt dla jednego urządzenia zatrzymuje migrację. | 01-State, 06-Battery, instalator, [Merge-Source](../build/Merge-Source.ps1) |
| TECH-012 | Po poleceniu dla Shelly 1/2, Tasmota i Home Assistant następuje osobny odczyt stanu. Brak potwierdzenia po wysłaniu polecenia zachowuje możliwość odzyskania. | 22-SmartPlug, 06-Battery |
| PROD-003 | Zgoda na TCP 5555, zapis właściciela i adresu, kontrola tożsamości przed powrotem do USB. Brak połączenia wymaga sprawdzenia telefonu. | 12-Wifi, 23-Integrity, 03-Core |
| UI-FUNC-009 | Parser mDNS zachowuje nazwę zawierającą spacje i sprawdza IPv4 oraz numer portu. | 23-Integrity |
| PROD-008 | Zapamiętanie ręcznie wybranego urządzenia USB jest opcjonalne i domyślnie wyłączone. Automatyczny wybór usuwa zapamiętany numer. Potrzeba użytkowa pozostaje hipotezą. | 03-Core, 09-Settings, 09-Commands |

## Polecenia, pliki i narzędzia

| ID | Zmiana | Kod w katalogu [src](../src) |
|---|---|---|
| TECH-002 | Każdy element trafia najpierw pod własną nazwę tymczasową. Dla pliku program kontroluje rozmiar i dopiero potem zmienia nazwę. Sprzątanie dotyczy tylko rozpoznanych plików roboczych. Katalogi nie są scalane. | 11-Files, 05-Adb, 24-Jobs, 17-Install |
| PROD-001 | Zadania i historia przechowują identyfikator celu z chwili uruchomienia. Zakończenie łańcucha lub procesu używa tego kontekstu. | 24-Jobs, 16-ExternalTools |
| PROD-004 | Nagranie ma unikalną ścieżkę. Sygnał zatrzymania wymaga dopasowania procesu do tej ścieżki. Automatyczny koniec pomija sygnał. Usunięcie źródła wymaga porównania rozmiarów. | 11-Files, 24-Jobs |
| PROD-005 | Brak wskazanego katalogu wyników przerywa zapis. Powrót do zapisu jest możliwy po przywróceniu folderu lub zmianie ustawień. | 03-Core |
| TECH-004 | Lista aplikacji wymaga wszystkich sekcji, poprawnych wierszy i zgodnych zbiorów pakietów. Błąd blokuje działania na poprzednich danych. | 13-AppManager |
| TECH-010 | Parser pracuje w osobnym środowisku wykonawczym PowerShell w tym samym procesie. Krótkie opóźnienie filtra ogranicza przeliczanie podczas pisania. | 13-AppManager, 05-Async |
| UI-FUNC-004 | Instalacja czeka na wynik oceny APK. Niezgodność blokuje akcję, a niepełny wynik wymaga dodatkowego potwierdzenia. | 17-Install |
| UI-FUNC-006 | Wybrany zakres logcat obejmuje wszystkie odnalezione PID aplikacji. Brak procesu daje ostrzeżenie. | 09-Diagnostics, 18-CrashLogs |
| TECH-006 | Zapis ciągły dzieli dane przy progu 64 MiB i łączy segment z nagłówkiem w tle. Koniec sesji pozostawia plik surowy i nagłówek przy wynikach. | 15-Logs, 26-Lifecycle |
| UI-FUNC-007 | Usunięcie przekierowania wymaga udanego odczytu kontrolnego. Dla gnirehtet sprawdzane są zakończenie procesu i wynik polecenia stop. | 19-PhoneSettings, 21-Scrcpy |
| TECH-011 | Przerwanie zatrzymuje kolejne kroki zmiany ustawień, uprawnień i połączenia. Wcześniejsze działania mogą już mieć skutek. | 05-Adb, 12-Wifi, 19-PhoneSettings, 20-PackageSafety |
| UI-FUNC-008 | Wskazane narzędzia są przechowywane w oknie ustawień do zatwierdzenia. Zamknięcie bez zapisu nie przełącza ADB. | 09-Settings, 05-Adb |
| PROD-007 | Globalne czyszczenie pamięci podręcznej wymaga zgody i ponownego sprawdzenia celu. | 13-DeviceTools |
| TECH-013 | Strumienie długich procesów narzędziowych zachowują końcowe 32 Ki znaków każdy. Konwersja korzysta z Windows Job Object, gdy system pozwala go przypisać. Niezależny podgląd i współdzielony serwer ADB pozostają osobne. | 16-ExternalTools, 05-Async |
| TECH-015 | Zamykanie zwalnia ikonę okien. Wybór sumy kontrolnej pomija zbędną kolekcję. | 90-Main, 23-Integrity |

## Instalacja i dystrybucja

| ID | Zmiana | Źródło |
|---|---|---|
| TECH-007 | Po kompilacji, a w razie konfiguracji także po podpisaniu EXE, dziesięć sum SHA-256 trafia do skryptu głównego przed jego podpisaniem. Aktualizator sprawdza komplet i ponownie kontroluje kopie przy podmianie. | [Seal-Release](../build/Seal-Release.ps1), [aktualizator](../src/14-Updates.ps1) |
| TECH-008 | Instalator sprawdza składnię, wersję, manifest wydania i działanie ADB. Oddzielny katalog roboczy, dziennik i kopie pozwalają wycofać błędy zapisu. Pakiet Platform Tools 37.0.4 dla Windows ma przypisaną sumę SHA-256. | [instalator](../Install_ADB_Monitor.bat) |
| TECH-009 | Potwierdzenie rozruchu pochodzi z obsłużonego zdarzenia po inicjalizacji panelu i menu. Brak potwierdzenia uruchamia przywracanie. Przed publikacją testowany jest docelowy ZIP. | [start](../src/90-Main.ps1), [aktualizator](../src/14-Updates.ps1), [wydanie](../.github/workflows/release.yml) |
| PROD-006 | Skróty i start przenośny korzystają z EXE. Kopia źródłowa bez EXE nadal obsługuje uruchomienie skryptu. | [instalator](../Install_ADB_Monitor.bat), [ustawienia](../src/03-Core.ps1) |
| TECH-014 | Przeniesiono 11 prób audytowych do Pester. Dodano testy odmowy, anulowania, migracji i ponowienia odczytu przez kontrolkę. Instalacja testowa weryfikuje cel skrótów. | [testy audytu](../tests/Audit301.Tests.ps1), [regresje](../tests/Release301.Tests.ps1), [instalacja](../tests/Installer.Tests.ps1), [okna](../tests/Smoke.ps1), [test ZIP](../tests/Install-Smoke.ps1) |

## Weryfikacja

**Wynik dla kodu wydania** · [commit ac3cb6c](https://github.com/odyn1982/ADB-MONITOR/commit/ac3cb6c34b1d77cd576d5711dce7b1f131611fae) · [wszystkie cztery zadania CI zakończone powodzeniem](https://github.com/odyn1982/ADB-MONITOR/actions/runs/52962770047).

| Próba na Windows | Wynik |
|---|---|
| [Pester](https://github.com/odyn1982/ADB-MONITOR/actions/runs/52962770047/job/163979432234) | 261 zaliczonych, 0 błędów, 0 pominiętych. Czas całego zestawu 25,9 s. |
| [Analiza i synchronizacja](https://github.com/odyn1982/ADB-MONITOR/actions/runs/52962770047/job/163979432232) | 37 części źródeł i zasoby BAT zgodne. PSScriptAnalyzer sprawdził 25 plików bez komunikatów. |
| [Windows PL](https://github.com/odyn1982/ADB-MONITOR/actions/runs/52962770047/job/163979432200) | EXE 3.0.1.0, 23 okna w 52 s. Instalacja, uruchomienie, aktualizacja, zachowanie ustawień i odinstalowanie zaliczone. |
| [Windows EN](https://github.com/odyn1982/ADB-MONITOR/actions/runs/52962770047/job/163979431779) | EXE 3.0.1.0, 23 okna w 51 s. Sprawdzono także cele trzech skrótów i zachowanie decyzji o usunięciu skrótu z pulpitu. |

W tym przebiegu próba 100 zmian urządzenia zajęła 307 ms, próba parsera 143 ms, anulowanie zadania 88 ms. Test filtrowania 500 aplikacji przeszedł z limitem 100 ms. Podane czasy dotyczą przypadków testowych w CI i obejmują narzut Pester.

Windows PowerShell 5.1 w trybie STA, Pester 5.7.1 i PSScriptAnalyzer 1.24.0. Do testów urządzeń użyto danych syntetycznych i programu zastępującego ADB. Polecenia odtwarzające testy z katalogu repozytorium po załadowaniu tych wersji modułów są poniżej.

```powershell
.\build\Merge-Source.ps1 -Check
.\build\Test-Source.ps1
Invoke-Pester -Path .\tests -Output Detailed
```

- Wszystkie 11 prób przeniesionych z audytu przeszło, w tym dziewięć regresji i dwie kontrole.
- Lokalna kompilacja w oddzielnym katalogu utworzyła EXE o wersji pliku 3.0.1.0. Kontrola po rozpakowaniu do katalogu ze spacją i znakami diakrytycznymi za pierwszym razem zwróciła błąd. Powtórzenie na tym samym pliku i nowy build po ostatnich zmianach dały kod 0. Kontrola skryptu i dziesięciu plików pomocniczych przeszła. Zarówno instalator, jak i aktualizator odrzuciły zmodyfikowaną kopię instrukcji.
- W jednym z przebiegów lokalnych trzy próby z procesami przekroczyły limity czasu. W osobnej próbie zatrzymania zadania dodano synchronizację z jego rzeczywistym startem. Przy powtórzeniu lokalnym test parsera przekroczył budżet czasu. Próby te zaliczono na maszynie CI bez zmiany limitów produkcyjnych. Wyniki końcowe dla wydawanego kodu znajdują się w [CI](https://github.com/odyn1982/ADB-MONITOR/actions/workflows/ci.yml) i w [przebiegu wydania](https://github.com/odyn1982/ADB-MONITOR/actions/workflows/release.yml).
- Testy instalacji zmieniają profil Windows. Są ograniczone do tymczasowych maszyn GitHub Actions. Macierz PL/EN sprawdza m.in. okna programu, przerwanie i ponowienie odczytu aplikacji, start po instalacji, ponowną instalację i odinstalowanie.

## Granice weryfikacji i odzyskiwanie

- Testy nie obejmują fizycznych telefonów, rzeczywistego odcinania zasilania ani pomiarów portu telefonu po zmianie transportu. Nie przeprowadzono badań użytkowników, pełnego testu wylogowania pod obciążeniem, serii 100 przerwań zewnętrznych konwerterów ani pomiaru p95 na referencyjnej maszynie. Test 100 zmian celu symuluje oczekiwanie na odpowiedź.
- Lokalny pakiet nie był podpisany. Podpisywanie w procesie wydania wymaga skonfigurowanego certyfikatu. W wydaniu bez podpisu sumy wykrywają zmiany względem manifestu, ale nie potwierdzają tożsamości wydawcy.
- W razie awarii w trakcie zapisu zachowaj katalog wskazany w `.adb-monitor-install` lub `.adb-monitor-update`. Przy ręcznej naprawie najpierw zabezpiecz ustawienia i oba ewentualne pliki `charging-recovery.json`. Dziennik instalatora `rollback.txt` łączy ścieżki z kopiami. Wymuszone przerwanie procesu może wymagać ręcznej naprawy. Rejestracja deinstalatora ma odrębną obsługę ostrzeżeń.
- Po przerwaniu kopiowania mogą pozostać tymczasowe katalogi na telefonie. Po nagłym zamknięciu programu surowy log i jego nagłówek mogą wymagać ręcznego odczytu. Przed ponowieniem sprawdź zachowane wyniki.

# Audyt ADB Monitor 2.8.0 — techniczny, produktowy i UI/UX

| Repozytorium | [odyn1982/ADB-MONITOR](https://github.com/odyn1982/ADB-MONITOR) |
|---|---|
| Analizowany commit | [`9dbd8e7193caa65617eba9731f0fb7702f396a38`](https://github.com/odyn1982/ADB-MONITOR/commit/9dbd8e7193caa65617eba9731f0fb7702f396a38) (`main`) |
| Wersja programu | 2.8.0 (prompt audytu opisuje 2.7.0; oceniam aktualny kod) |
| Data | 24 grudnia 2026 |
| Tryb | Tylko odczyt. W repozytorium nic nie zmieniono, testy szły na kopii |

**Spis treści:** [1. Podsumowanie](#1-podsumowanie) · [2. Karta ocen](#2-karta-ocen) · [3. Architektura](#3-mapa-architektury) · [4. Rejestr problemów](#4-zbiorczy-rejestr-problemów) · [5. Ustalenia, testy i pomiary](#5-szczegółowe-ustalenia) · [6. Audyt funkcjonalny](#6-audyt-funkcjonalny) · [7. Audyt wizualny](#7-audyt-wizualny) · [8. Quick wins](#8-quick-wins) · [9. Plan rozwoju](#9-plan-rozwoju) · [10. Rekomendacja](#10-rekomendacja-końcowa)

---

## 1. Podsumowanie

**ADB Monitor ma bardzo dobry zakres funkcji i ponadprzeciętne zabezpieczenia, ale wersja 2.8.0 wprowadziła usterkę, która przeszkadza w zwykłej pracy.** Przy każdym cyklicznym odczycie baterii, który trwa dłużej niż 120 ms, na środku ekranu pojawia się okno „Oczekiwanie na odpowiedź…”, a menu zasobnika przestaje działać (TECH-001). Odtworzyłem to na prawdziwym skrypcie z atrapą ADB. Tę jedną rzecz trzeba naprawić przed czymkolwiek innym.

Znalazłem 36 problemów: 1 krytyczny, 23 ważne i 12 usprawnień.

### Największe zalety

- **Bezpieczne operacje na telefonie.** Zadania pamiętają numer seryjny i „generację” połączenia, więc praca zaczęta dla jednego telefonu nie trafia do drugiego. Ryzykowne pytania mają domyślną odpowiedź „Nie”, a pakiety krytyczne są blokowane.
- **Dojrzała aktualizacja.** Obowiązkowa suma SHA-256, kontrola składni i wersji, potwierdzenie startu nowej wersji i automatyczne cofnięcie zmian.
- **Ochrona danych.** Token gniazdka szyfrowany przez DPAPI i przypisany do adresu, zapis atomowy, limity i kontrola ścieżek przy rozpakowywaniu archiwów.
- **Dwa języki bez braków.** Po 644 teksty PL i EN, zgodność pilnowana testem.
- **Szeroki zakres w jednym miejscu.** Zrzuty, podgląd, pliki, aplikacje, logi, bateria i Wi-Fi bez wpisywania poleceń.

### Najważniejsze problemy

1. Okno oczekiwania wyskakujące w trakcie pracy (TECH-001).
2. Limit ładowania, który milknie, gdy odcięcie się nie uda (TECH-002), oraz stoi przy każdym otwartym oknie (TECH-006).
3. Telefony łączone bezprzewodowo opisane jako USB lub niewidoczne (TECH-003).
4. Błędy ADB pokazywane jako „zawieszony serwer” albo pusta lista (TECH-004, TECH-005).
5. Przeszkody przy instalacji: blokada przez własny `adb.exe`, plik EXE bez efektu, skróty po odinstalowaniu (TECH-007, TECH-008, TECH-014).
6. Menu z 96 poleceniami jako jedyny interfejs (UX-001) i komunikaty bez wskazania następnego kroku (UX-003).

### Największe ryzyka

- Testy w CI są zielone mimo TECH-001 i TECH-002, bo żaden nie uruchamia całej aplikacji (TECH-010).
- Jeden plik z 8547 liniami i 139 wspólnymi zmiennymi sprawia, że mała zmiana działa w wielu miejscach naraz (TECH-011).
- Cotygodniowe porządki zostawią tylko trzy najnowsze wydania, więc wkrótce zniknie pierwsza wersja, do której można by wrócić (TECH-012).

### Najbardziej opłacalne poprawki i kierunek

Najpierw wydanie 2.8.1 z TECH-001 do TECH-005 i kilkoma zmianami po kilka linii (sekcja 8). Potem kompaktowy panel urządzenia otwierany z zasobnika i wspólny styl okien. **Nie polecam przepisywania programu na C#**: obecna technologia nie jest przyczyną żadnego z najważniejszych problemów.

### Ograniczenia audytu

| Co sprawdziłem | Czego nie sprawdziłem |
|---|---|
| Cały `adb_monitor.ps1`, instalator, deinstalator, testy, budowanie, workflow i dokumentację | Prawdziwego telefonu, scrcpy, gniazdka, Shizuku ani Home Assistant |
| Działającą aplikację i 12 okien pod Wine 9 z PowerShell 7.4.6 i atrapą ADB | Windows PowerShell 5.1 na prawdziwym Windows 10/11 |
| Menu w PL i EN, 10 okien także w EN | Skalowania DPI powyżej 100%, wielu monitorów, czytnika ekranu |
| Zgodność paczki wydania 2.8.0 z repozytorium | Pracy przez 8 godzin, zużycia pamięci i uchwytów |

Wygląd okna APK i instalatora oceniam na zrzutach z `docs/audit-2.8.0`, wykonanych przez autora. Pod Wine czcionki są zastępcze, więc nie oceniam na tej podstawie typografii. W raporcie „potwierdzone” oznacza wynik próby albo jednoznaczny zapis w kodzie.

---

## 2. Karta ocen

| Obszar | Ocena | Uzasadnienie |
|---|---:|---|
| Architektura | 5/10 | Dobre wzorce zadań w tle i przypisania do telefonu, ale jeden zakres zmiennych i funkcje po 200–300 linii (TECH-011) |
| Jakość kodu | 6/10 | 0 błędów parsera i PSScriptAnalyzer, spójne nazwy; 56 pustych `catch`, popsute wcięcia, martwy kod |
| Wydajność | 5/10 | `track-devices` ogranicza odpytywanie do 10 s, ale synchroniczne odczyty i sieć działają na wątku okien (TECH-001, TECH-013) |
| Stabilność | 5/10 | Dobre odzyskiwanie stanu i aktualizacja z cofnięciem; błędna diagnoza ADB i stojące monitorowanie (TECH-004, TECH-006) |
| Bezpieczeństwo | 8/10 | DPAPI, SHA-256, limity archiwów, blokada pakietów; brak podpisu kodu i ostrzeżenia przy zmianie źródła (TECH-018) |
| Testy i CI | 6/10 | 56 testów, test w Windows PowerShell 5.1 przy każdej zmianie; brak uruchomienia aplikacji i okien (TECH-010) |
| Wartość użytkowa | 8/10 | Zastępuje kilkanaście poleceń i kilka programów jednym |
| Kompletność funkcji | 8/10 | Bardzo szeroki zakres; brakuje nazw aplikacji i anulowania części zadań (PRODUCT-002, PRODUCT-005) |
| Przepływy użytkownika | 5/10 | Zrzut i podgląd w 2 interakcjach; aplikacje w 4, brak prowadzenia przy pierwszym połączeniu |
| Ergonomia codziennej pracy | 4/10 | Okno oczekiwania i alarm włączony bez pytania przerywają pracę (TECH-001, PRODUCT-001) |
| Łatwość rozpoczęcia pracy | 5/10 | Instalator sam pobiera ADB; brak README i krótkiego startu (PRODUCT-006) |
| Obsługa błędów z perspektywy użytkownika | 4/10 | Ogólne, mylące lub brakujące komunikaty (UX-003, PRODUCT-003) |
| Estetyka GUI | 4/10 | Poprawne, surowe okna systemowe; puste przestrzenie, brak hierarchii |
| Spójność wizualna | 4/10 | 15 okien budowanych osobno, zielony akcent tylko w instalatorze (UX-008) |
| Hierarchia informacji | 4/10 | 19 pozycji menu i 11 jednakowych przycisków (UX-001, UX-006) |
| Responsywność i DPI | N/A | Kod wskazuje na ryzyko (UX-002), ale skalowania nie zmierzyłem na Windows |
| Dostępność | 3/10 | Nazwy dostępności w 2 z 15 okien, brak `TabIndex` (UX-004); bez próby z czytnikiem |
| Lokalizacja | 7/10 | Pełne słowniki i znaki diakrytyczne; błąd „&” w EN, mieszanka języków w PL (UX-005) |

```text
Tech Score    = (5+6+5+5+8+6)/6 = 5,8
Product Score = (8+8+5+4+5+4)/6 = 5,7
UI/UX Score   = (4+4+4+3+7)/5   = 4,4   (5 z 6 kategorii, bez Responsywności i DPI)
Overall Score = (5,8+5,7+4,4)/3 = 5,3
```

Oceny są ekspercką interpretacją dowodów, nie pomiarem. Naprawa TECH-001 do TECH-005 i PRODUCT-001 najszybciej podniesie stabilność, ergonomię i obsługę błędów.

---

## 3. Mapa architektury

### 3.1. Stan obecny

```mermaid
flowchart TB
    subgraph PS["adb_monitor.ps1 — jeden proces, jeden wątek okien"]
        CFG["Konfiguracja i teksty PL/EN"]
        MENU["Ikona i menu zasobnika"]
        DLG["15 formularzy"]
        T1["Timer stanu<br/>3 s / 10 s"]
        T2["Timer zadań<br/>1,5 s"]
        STATUS["Update-AdbStatus"]
        INV["Invoke-Adb<br/>z oknem oczekiwania"]
        CHAIN["Start-AdbChain<br/>zadania w tle"]
        STATE[("139 zmiennych script:")]
    end
    T1 --> STATUS --> INV
    T2 --> CHAIN
    MENU --> INV
    MENU --> CHAIN
    DLG --> INV
    STATUS --- STATE
    CHAIN --- STATE
    DLG --- STATE
    CFG --- STATE
    INV --> ADB["adb.exe"]
    CHAIN --> ADB
    ADB --> PHONE["Telefon"]
    MENU --> EXT["scrcpy, ffmpeg, gnirehtet, aapt2, bundletool"]
    STATUS --> PLUG["Gniazdko: Shelly, Tasmota, Home Assistant"]
    MENU --> GH["GitHub: wydania i lista UAD"]
```

### 3.2. Główne przepływy danych

| Przepływ | Droga | Ocena |
|---|---|---|
| Stan telefonu | `track-devices` budzi odczyt `devices -l`, wynik trafia do `Update-AdbStatus` | Dobry, asynchroniczny |
| Bateria | `Update-AdbStatus` → `Invoke-Adb` → okno oczekiwania | Do zmiany (TECH-001) |
| Limit ładowania | Odczyt baterii → root lub gniazdko → `charging-recovery.json` | Zapis stanu dobry, ścieżka błędu wadliwa (TECH-002) |
| Kopiowanie, APK, nagrania | `Start-AdbChain` z numerem seryjnym i generacją → `Complete-AdbChain` | Wzorzec do zachowania |
| Aktualizacja | GitHub → SHA-256 → folder roboczy → pomocnik → sygnał gotowości lub cofnięcie | Bardzo dobry |

### 3.3. Cykl życia

```mermaid
stateDiagram-v2
    [*] --> Start: mutex, konfiguracja, wyszukanie ADB
    Start --> Praca: odczyt recovery, timery, sygnał gotowości
    Praca --> Okno: otwarcie, timer stoi
    Okno --> Praca: zamknięcie
    Praca --> Praca: Zakończ odrzucone, bo trwa zadanie
    Praca --> Wyjscie: Zakończ, brak zadań
    Praca --> Przerwane: wylogowanie Windows
    Wyjscie --> [*]: przywrócenie ładowania, zwolnienie ikon i procesów
    Przerwane --> [*]: bez przywrócenia ładowania
```

### 3.4. Architektura docelowa

Struktura modułów z promptu (`Core`, `Features`, `Integrations`, `UI`) ma rozsądne granice, ale osobne pliki `.psm1` w wydaniu kosztowałyby więcej, niż dają. Każdy moduł w PowerShell 5.1 ma własny zakres `$script:`, więc 139 wspólnych zmiennych trzeba by przenieść naraz. Aktualizacja, instalator i deinstalator znają dziś jeden plik.

**Polecam podział źródeł, a nie wydania:** wiele plików w `src/`, jeden `adb_monitor.ps1` składany przy budowaniu.

```mermaid
flowchart LR
    subgraph SRC["src/ — źródła"]
        A1["Strings"]
        A2["Core: Config, Log"]
        A3["Core: Adb, DeviceParser"]
        A4["Core: Jobs, Http"]
        A5["Features: Battery, Apps, Updates"]
        A6["Integrations: Scrcpy, Ffmpeg, SmartPlug"]
        A7["UI: Theme, Dialogs, Panel, Tray"]
    end
    SRC --> M["build/Merge-Source.ps1"]
    M --> OUT["adb_monitor.ps1 — jeden plik jak dziś"]
    OUT --> CI["Testy, PSScriptAnalyzer, próba uruchomienia"]
    CI --> REL["Instalator i ZIP bez zmian"]
```

| Kwestia | Dziś | Docelowo | Dlaczego |
|---|---|---|---|
| Wywołania ADB | Dwie drogi: blokująca z oknem i w tle | W tle domyślnie; blokująca tylko z formularza | Usuwa przyczynę TECH-001 i TECH-006 |
| Stan | 139 zmiennych `$script:` | Cztery obiekty: `Device`, `Battery`, `Jobs`, `Settings`, przekazywane parametrem | Testy bez całego pliku |
| Parsowanie | W środku `Update-AdbStatus` | Czyste funkcje z tekstem na wejściu | TECH-003 wykrywa zwykły test |
| Okna | Każde od zera | Fabryka z `UI.Theme` | UX-002, UX-004, UX-008 |
| Wydanie | Jeden plik | Jeden plik | Bez zmian dla użytkownika |

Runspace nie jest teraz potrzebny. Proces ADB i tak działa osobno, a odbiór wyniku w timerze pozostaje na wątku okien, czego wymaga Windows Forms. Runspace miałby sens dopiero przy ciężkim przetwarzaniu dużych logów.

---

## 4. Zbiorczy rejestr problemów

Kolejność według priorytetu i wpływu na użytkownika. Nakład: XS do 1 h, S do 1 dnia, M 2–4 dni, L 1–2 tygodnie, XL ponad 2 tygodnie.

| ID | Priorytet | Obszar | Problem | Lokalizacja | Wpływ | Nakład |
|---|---|---|---|---|---|---|
| [TECH-001](#tech-001) | 🔴 Krytyczne | Tech | Odczyt baterii co 15–30 s otwiera okno modalne i odłącza menu zasobnika | [adb_monitor.ps1:2037–2074](https://github.com/odyn1982/ADB-MONITOR/blob/9dbd8e7193caa65617eba9731f0fb7702f396a38/adb_monitor.ps1#L2037-L2074) | Każdy użytkownik z podłączonym telefonem | M |
| [TECH-002](#tech-002) | 🟠 Ważne | Tech | Gdy root lub gniazdko nie odetnie ładowania, okno alarmu się nie pokazuje | [adb_monitor.ps1:2608–2629](https://github.com/odyn1982/ADB-MONITOR/blob/9dbd8e7193caa65617eba9731f0fb7702f396a38/adb_monitor.ps1#L2608-L2629) | Telefon ładuje się do 100% bez ostrzeżenia | S |
| [TECH-006](#tech-006) | 🟠 Ważne | Tech | Otwarcie menedżera aplikacji lub innego okna zatrzymuje główny timer | [adb_monitor.ps1:4846–4856](https://github.com/odyn1982/ADB-MONITOR/blob/9dbd8e7193caa65617eba9731f0fb7702f396a38/adb_monitor.ps1#L4846-L4856) | Limit ładowania nie działa, dopóki okno jest otwarte | M |
| [TECH-003](#tech-003) | 🟠 Ważne | Tech | Numery `adb-…_adb-tls-connect._tcp` rozpoznane jako USB; dopisek „(2)” i stany recovery/sideload/authorizing dają „Brak telefonu” | [adb_monitor.ps1:8085–8100](https://github.com/odyn1982/ADB-MONITOR/blob/9dbd8e7193caa65617eba9731f0fb7702f396a38/adb_monitor.ps1#L8085-L8100) | Użytkownicy debugowania bezprzewodowego, recovery i OTA | S |
| [TECH-004](#tech-004) | 🟠 Ważne | Tech | Brak pliku, blokada antywirusa i pojedynczy timeout dają „Serwer ADB zawiesił się” i restart co 30 s | [adb_monitor.ps1:2085–2106](https://github.com/odyn1982/ADB-MONITOR/blob/9dbd8e7193caa65617eba9731f0fb7702f396a38/adb_monitor.ps1#L2085-L2106) | Błędna diagnoza; restart zrywa połączenia innych narzędzi, np. Android Studio | S |
| [TECH-005](#tech-005) | 🟠 Ważne | Tech | Timeout daje „0 pakietów”; w „Odinstalowane” lista zawiera wszystkie zainstalowane aplikacje | [adb_monitor.ps1:4695–4731](https://github.com/odyn1982/ADB-MONITOR/blob/9dbd8e7193caa65617eba9731f0fb7702f396a38/adb_monitor.ps1#L4695-L4731) | Fałszywy obraz telefonu tuż przed działaniami na pakietach | S |
| [PRODUCT-001](#product-001) | 🟠 Ważne | Product | Domyślnie limit 80%, dźwięk i okno na wierzchu przy pierwszym ładowaniu | [adb_monitor.ps1:49–51](https://github.com/odyn1982/ADB-MONITOR/blob/9dbd8e7193caa65617eba9731f0fb7702f396a38/adb_monitor.ps1#L49-L51) | Nowy użytkownik dostaje alarm, którego nie ustawiał | XS |
| [PRODUCT-003](#product-003) | 🟠 Ważne | Product | Proces jest porzucany zaraz po starcie, także przy nagrywaniu | [adb_monitor.ps1:4201–4238](https://github.com/odyn1982/ADB-MONITOR/blob/9dbd8e7193caa65617eba9731f0fb7702f396a38/adb_monitor.ps1#L4201-L4238) | Kliknięcie „Pokaż ekran” bez efektu i bez powodu | S |
| [UX-003](#ux-003) | 🟠 Ważne | UI/UX | Ogólne lub mylące teksty przy najważniejszych błędach | [adb_monitor.ps1:157–161](https://github.com/odyn1982/ADB-MONITOR/blob/9dbd8e7193caa65617eba9731f0fb7702f396a38/adb_monitor.ps1#L157-L161) | Użytkownik nie wie, czy operacja się udała | M |
| [TECH-007](#tech-007) | 🟠 Ważne | Tech | `Assert-ToolsIdle` przerywa instalację, a aplikacja przy wyjściu nie zatrzymuje swojego serwera ADB | [Install_ADB_Monitor.bat:312–321](https://github.com/odyn1982/ADB-MONITOR/blob/9dbd8e7193caa65617eba9731f0fb7702f396a38/Install_ADB_Monitor.bat#L312-L321) | Aktualizacja instalatorem wymaga Menedżera zadań | S |
| [TECH-008](#tech-008) | 🟠 Ważne | Tech | Launcher nie podaje `-ExecutionPolicy` i zwraca 0 bez sprawdzenia, czy aplikacja wstała | [build/Launcher.cs:20–31](https://github.com/odyn1982/ADB-MONITOR/blob/9dbd8e7193caa65617eba9731f0fb7702f396a38/build/Launcher.cs#L20-L31) | Dwuklik w plik EXE bez efektu na domyślnym Windows | XS |
| [UX-001](#ux-001) | 🟠 Ważne | UI/UX | 19 pozycji pierwszego poziomu, 96 poleceń, do 3 poziomów | [adb_monitor.ps1:3310–3539](https://github.com/odyn1982/ADB-MONITOR/blob/9dbd8e7193caa65617eba9731f0fb7702f396a38/adb_monitor.ps1#L3310-L3539) | Długie szukanie i trudne trafianie w podmenu | L |
| [PRODUCT-002](#product-002) | 🟠 Ważne | Product | Konwersja, bugreport, sideload i bundletool nie mają anulowania, a blokują wyjście | [adb_monitor.ps1:4915–4920](https://github.com/odyn1982/ADB-MONITOR/blob/9dbd8e7193caa65617eba9731f0fb7702f396a38/adb_monitor.ps1#L4915-L4920) | Jedyną drogą jest czekanie albo Menedżer zadań | M |
| [PRODUCT-004](#product-004) | 🟠 Ważne | Product | Wynik polecenia jest ignorowany, a domyślną odpowiedzią jest „Tak” | [adb_monitor.ps1:4873–4894](https://github.com/odyn1982/ADB-MONITOR/blob/9dbd8e7193caa65617eba9731f0fb7702f396a38/adb_monitor.ps1#L4873-L4894) | Fałszywe potwierdzenie; możliwe zatrzymanie elementu systemu | XS |
| [PRODUCT-005](#product-005) | 🟠 Ważne | Product | Lista zawiera `com.sec.android…` zamiast nazw znanych z telefonu | [adb_monitor.ps1:4540–4856](https://github.com/odyn1982/ADB-MONITOR/blob/9dbd8e7193caa65617eba9731f0fb7702f396a38/adb_monitor.ps1#L4540-L4856) | Trudno znaleźć aplikację i łatwo wybrać niewłaściwą | L |
| [UX-002](#ux-002) | 🟠 Ważne | UI/UX | 14 z 15 formularzy nie ma `AutoScaleMode`; 65 współrzędnych na sztywno | [adb_monitor.ps1:7504–7645](https://github.com/odyn1982/ADB-MONITOR/blob/9dbd8e7193caa65617eba9731f0fb7702f396a38/adb_monitor.ps1#L7504-L7645) | Rozmyte lub ucięte okna przy skali większej niż 100% | L |
| [PRODUCT-006](#product-006) | 🟠 Ważne | Product | Repozytorium nie ma README.md ani LICENSE; instrukcja to 433 linie tekstu | Katalog główny repozytorium — brak `README.md` i `LICENSE` | Nowa osoba nie wie, co to jest, czy wolno używać i od czego zacząć | S |
| [TECH-009](#tech-009) | 🟠 Ważne | Tech | Przy wyłączaniu komputera odcięte ładowanie nie jest przywracane | [adb_monitor.ps1:8521–8547](https://github.com/odyn1982/ADB-MONITOR/blob/9dbd8e7193caa65617eba9731f0fb7702f396a38/adb_monitor.ps1#L8521-L8547) | Telefon lub gniazdko mogą zostać wyłączone do następnego uruchomienia programu | M |
| [TECH-013](#tech-013) | 🟠 Ważne | Tech | Aktualizacja do 10 s, suma kontrolna do 15 s, gniazdko do 5 s na wątku okien | [adb_monitor.ps1:5204–5217](https://github.com/odyn1982/ADB-MONITOR/blob/9dbd8e7193caa65617eba9731f0fb7702f396a38/adb_monitor.ps1#L5204-L5217) | Zamrożona ikona i okna przy słabej sieci | M |
| [TECH-014](#tech-014) | 🟠 Ważne | Tech | Usuwa Pulpit i Autostart, a w Menu Start zostają dwa martwe skróty | [Uninstall_ADB_Monitor.bat:111–121](https://github.com/odyn1982/ADB-MONITOR/blob/9dbd8e7193caa65617eba9731f0fb7702f396a38/Uninstall_ADB_Monitor.bat#L111-L121) | Wrażenie niepełnego usunięcia programu | XS |
| [TECH-010](#tech-010) | 🟠 Ważne | Tech | CI sprawdza wycięte funkcje i składnię; regresje TECH-001 i TECH-002 przeszły na zielono | [.github/workflows/ci.yml:1–57](https://github.com/odyn1982/ADB-MONITOR/blob/9dbd8e7193caa65617eba9731f0fb7702f396a38/.github/workflows/ci.yml#L1-L57) | Usterki widoczne od razu po starcie trafiają do wydania | M |
| [TECH-011](#tech-011) | 🟠 Ważne | Tech | 8547 linii, 190 funkcji, 139 zmiennych `$script:` | [adb_monitor.ps1 (cały plik)](https://github.com/odyn1982/ADB-MONITOR/blob/9dbd8e7193caa65617eba9731f0fb7702f396a38/adb_monitor.ps1#L1-L8547) | Każda zmiana grozi regresją w odległym miejscu | XL |
| [UX-004](#ux-004) | 🟠 Ważne | UI/UX | Nazwy dostępności w 2 z 15 okien, brak skrótów literowych, stan tylko kolorem ikony | [adb_monitor.ps1:7504–7645](https://github.com/odyn1982/ADB-MONITOR/blob/9dbd8e7193caa65617eba9731f0fb7702f396a38/adb_monitor.ps1#L7504-L7645) | Osoby korzystające z czytnika, klawiatury lub nierozróżniające barw | M |
| [TECH-012](#tech-012) | 🟠 Ważne | Tech | Workflow zostawia trzy najnowsze wydania i kasuje wszystkie nieudane przebiegi CI | [.github/workflows/weekly-cleanup.yml:1–137](https://github.com/odyn1982/ADB-MONITOR/blob/9dbd8e7193caa65617eba9731f0fb7702f396a38/.github/workflows/weekly-cleanup.yml#L1-L137) | Brak starszych wersji do powrotu i historii błędów | XS |
| [TECH-015](#tech-015) | 🟢 Usprawnienia | Tech | Pusta lista w menedżerze: „Znaleziono pakietów: {0}” | [adb_monitor.ps1:1494–1503](https://github.com/odyn1982/ADB-MONITOR/blob/9dbd8e7193caa65617eba9731f0fb7702f396a38/adb_monitor.ps1#L1494-L1503) | Widoczne przy każdym filtrze bez wyników | XS |
| [UX-005](#ux-005) | 🟢 Usprawnienia | UI/UX | „Pair & Connect” wyświetla się jako „Pair _Connect” | [adb_monitor.ps1:942–943](https://github.com/odyn1982/ADB-MONITOR/blob/9dbd8e7193caa65617eba9731f0fb7702f396a38/adb_monitor.ps1#L942-L943) | Wyraźnie widoczna usterka w wersji EN | XS |
| [UX-009](#ux-009) | 🟢 Usprawnienia | UI/UX | Okno zamyka się przed sprawdzeniem, trzeba wypełniać je od nowa | [adb_monitor.ps1:7607–7632](https://github.com/odyn1982/ADB-MONITOR/blob/9dbd8e7193caa65617eba9731f0fb7702f396a38/adb_monitor.ps1#L7607-L7632) | Szczególnie dotkliwe przy długim tokenie Home Assistant | S |
| [UX-007](#ux-007) | 🟢 Usprawnienia | UI/UX | Numer seryjny zajmuje miejsce baterii; lewy przycisk nic nie robi | [adb_monitor.ps1:3661–3664](https://github.com/odyn1982/ADB-MONITOR/blob/9dbd8e7193caa65617eba9731f0fb7702f396a38/adb_monitor.ps1#L3661-L3664) | Słaba czytelność przy Wi-Fi | XS |
| [UX-006](#ux-006) | 🟢 Usprawnienia | UI/UX | 11 jednakowych przycisków w menedżerze aplikacji | [adb_monitor.ps1:4540–4690](https://github.com/odyn1982/ADB-MONITOR/blob/9dbd8e7193caa65617eba9731f0fb7702f396a38/adb_monitor.ps1#L4540-L4690) | Dłuższe czytanie i większa szansa pomyłki | S |
| [UX-008](#ux-008) | 🟢 Usprawnienia | UI/UX | 15 formularzy tworzonych osobno; 11 zawsze na wierzchu; różne czcionki i marginesy | [adb_monitor.ps1:3148–3264](https://github.com/odyn1982/ADB-MONITOR/blob/9dbd8e7193caa65617eba9731f0fb7702f396a38/adb_monitor.ps1#L3148-L3264) | Wrażenie zbioru narzędzi, nie jednego programu | M |
| [UX-010](#ux-010) | 🟢 Usprawnienia | UI/UX | Sześć ścieżek narzędzi na jednym ekranie; ponowna instalacja znów zaznacza autostart | [Install_ADB_Monitor.bat:771–792](https://github.com/odyn1982/ADB-MONITOR/blob/9dbd8e7193caa65617eba9731f0fb7702f396a38/Install_ADB_Monitor.bat#L771-L792) | Onieśmiela nowych, irytuje aktualizujących | M |
| [PRODUCT-008](#product-008) | 🟢 Usprawnienia | Product | Aktualizacje sprawdza się tylko ręcznie | [adb_monitor.ps1:5204–5210](https://github.com/odyn1982/ADB-MONITOR/blob/9dbd8e7193caa65617eba9731f0fb7702f396a38/adb_monitor.ps1#L5204-L5210) | Użytkownik zostaje na wersji z usterkami | S |
| [PRODUCT-007](#product-007) | 🟢 Usprawnienia | Product | Zawiera wersje narzędzi i liczbę telefonów, bez stanu i ostatnich błędów | [adb_monitor.ps1:5927–5949](https://github.com/odyn1982/ADB-MONITOR/blob/9dbd8e7193caa65617eba9731f0fb7702f396a38/adb_monitor.ps1#L5927-L5949) | Zgłoszenie błędu wymaga dodatkowych pytań | S |
| [TECH-017](#tech-017) | 🟢 Usprawnienia | Tech | Pomocnik aktualizacji kończy się wyjątkiem poza obsługą błędów, gdy stara wersja nie zamknie się w 30 s | [adb_monitor.ps1:5099–5112](https://github.com/odyn1982/ADB-MONITOR/blob/9dbd8e7193caa65617eba9731f0fb7702f396a38/adb_monitor.ps1#L5099-L5112) | Użytkownik nie wie, że aktualizacja się nie odbyła | XS |
| [TECH-016](#tech-016) | 🟢 Usprawnienia | Tech | W folderze bez prawa zapisu ustawienia i stan ładowania przepadają | [adb_monitor.ps1:25–29](https://github.com/odyn1982/ADB-MONITOR/blob/9dbd8e7193caa65617eba9731f0fb7702f396a38/adb_monitor.ps1#L25-L29) | Instalacja przenośna w chronionym folderze | S |
| [TECH-018](#tech-018) | 🟢 Usprawnienia | Tech | Pole repozytorium przyjmuje dowolny tekst, a suma SHA-256 pochodzi z tego samego źródła | [adb_monitor.ps1:4897–4913](https://github.com/odyn1982/ADB-MONITOR/blob/9dbd8e7193caa65617eba9731f0fb7702f396a38/adb_monitor.ps1#L4897-L4913) | Ryzyko uruchomienia obcego kodu po pomyłce lub namowie | XS |

---

## 5. Szczegółowe ustalenia

### 5.1. Ustalenia według priorytetu

**🔴 Krytyczne (1):** [TECH-001](#tech-001)

**🟠 Ważne (23):** [TECH-002](#tech-002), [TECH-006](#tech-006), [TECH-003](#tech-003), [TECH-004](#tech-004), [TECH-005](#tech-005), [PRODUCT-001](#product-001), [PRODUCT-003](#product-003), [UX-003](#ux-003), [TECH-007](#tech-007), [TECH-008](#tech-008), [UX-001](#ux-001), [PRODUCT-002](#product-002), [PRODUCT-004](#product-004), [PRODUCT-005](#product-005), [UX-002](#ux-002), [PRODUCT-006](#product-006), [TECH-009](#tech-009), [TECH-013](#tech-013), [TECH-014](#tech-014), [TECH-010](#tech-010), [TECH-011](#tech-011), [UX-004](#ux-004), [TECH-012](#tech-012)

**🟢 Usprawnienia (12):** [TECH-015](#tech-015), [UX-005](#ux-005), [UX-009](#ux-009), [UX-007](#ux-007), [UX-006](#ux-006), [UX-008](#ux-008), [UX-010](#ux-010), [PRODUCT-008](#product-008), [PRODUCT-007](#product-007), [TECH-017](#tech-017), [TECH-016](#tech-016), [TECH-018](#tech-018)

<a id="tech-001"></a>

### [TECH-001] Okno „Oczekiwanie na odpowiedź…” wyskakuje cyklicznie podczas zwykłej pracy

**Priorytet:** 🔴 Krytyczne · **Obszar:** Tech · **Status dowodu:** Potwierdzone

**Lokalizacja:**

- [adb_monitor.ps1:2037–2074](https://github.com/odyn1982/ADB-MONITOR/blob/9dbd8e7193caa65617eba9731f0fb7702f396a38/adb_monitor.ps1#L2037-L2074) — `Wait-UiOperation`
- [adb_monitor.ps1:2363–2367](https://github.com/odyn1982/ADB-MONITOR/blob/9dbd8e7193caa65617eba9731f0fb7702f396a38/adb_monitor.ps1#L2363-L2367) — `Get-BatteryTelemetry`
- [adb_monitor.ps1:8166–8172](https://github.com/odyn1982/ADB-MONITOR/blob/9dbd8e7193caa65617eba9731f0fb7702f396a38/adb_monitor.ps1#L8166-L8172) — `Update-AdbStatus`
- [adb_monitor.ps1:5373–5396](https://github.com/odyn1982/ADB-MONITOR/blob/9dbd8e7193caa65617eba9731f0fb7702f396a38/adb_monitor.ps1#L5373-L5396) — `Invoke-AdbUtf8`

**Opis problemu**

Każde synchroniczne wywołanie ADB dłuższe niż 120 ms otwiera modalne okno na środku ekranu i na ten czas zdejmuje menu z ikony. Tą samą drogą idzie cykliczny odczyt baterii: co 15 s podczas ładowania i co 30 s poza nim. Użytkownik niczego nie uruchamia, a okno i tak się pojawia. Zamknięcie okna krzyżykiem przerywa odczyt.

**Dowód**

```powershell
$brief = [Math]::Min(120,$timeoutMs)          # 2039
if ($Process) { if ($operation.WaitForExit($brief)) { return $true } }
...
$notify.ContextMenuStrip = $null              # 2048
return ($dialog.ShowDialog() -eq 'OK')        # 2067
```

Próba: prawdziwy `adb_monitor.ps1` pod Wine, atrapa `adb.exe` odpowiadająca na odczyt baterii po 700 ms, 50 s pracy bez dotykania aplikacji. Dziennik widocznych okien:

```text
19:00:45.813 [Oczekiwanie na odpowiedź…]   <- odczyt możliwości telefonu (400 ms)
19:00:48.384 [Oczekiwanie na odpowiedź…]   <- odczyt baterii
19:01:13.546 [Oczekiwanie na odpowiedź…]   <- cykliczny odczyt baterii
```

To regresja: w skrypcie z paczki 2.7.0 funkcji `Wait-UiOperation` nie ma.

Opóźnienia pochodzą z atrapy, a czas widoczności okna (ok. 2,5 s) zawiera narzut Wine. Czas odpowiedzi prawdziwego telefonu nie był mierzony; polecenie łączy jednak `dumpsys battery`, odczyt sysfs i `dumpsys batterystats`, więc zmieszczenie się w 120 ms jest mało prawdopodobne.

**Przyczyna źródłowa**

Poprawka TECH-007 z wersji 2.8.0 miała utrzymać reakcję interfejsu przy wolnym ADB. Zastosowano ją w najniższej warstwie, więc objęła też odczyty wykonywane w tle.

**Wpływ na użytkownika**

Każdy użytkownik z podłączonym telefonem.

**Rekomendowana poprawka**

Odczyt baterii wykonać tak jak istniejący `Invoke-DeviceProbe`: uruchomić proces, a wynik odebrać w ticku timera. Okno oczekiwania zostawić tylko operacjom zaczętym przez użytkownika, z progiem ok. 700 ms i nazwą operacji. Ten sam mechanizm zastosować potem do `Get-DeviceCapabilities`, statusu Shizuku oraz `Task.Delay(800)` w gałęzi `bridge` ([adb_monitor.ps1:7930–7933](https://github.com/odyn1982/ADB-MONITOR/blob/9dbd8e7193caa65617eba9731f0fb7702f396a38/adb_monitor.ps1#L7930-L7933)).

**Przykład implementacji**

Wariant sprawdzony na kopii roboczej. W tej samej próbie okno pojawiło się tylko raz, przy pierwszym odczycie możliwości telefonu; odczyty baterii nie otworzyły żadnego.

```powershell
function Start-BatteryProbe([string]$serial) {
    if ($script:BatProbe -or -not $serial) { return }
    try {
        $proc = [Diagnostics.Process]::Start((New-AdbStartInfo "-s `"$serial`" shell `"$($script:BatteryShellCmd)`""))
        $script:BatProbe = @{
            Process = $proc; Serial = $serial; Generation = $script:Generation
            Clock   = [Diagnostics.Stopwatch]::StartNew()
            Output  = $proc.StandardOutput.ReadToEndAsync()
            Error   = $proc.StandardError.ReadToEndAsync()
        }
    } catch { Write-AppLog 'Battery probe' $_ }
}

function Receive-BatteryProbe {
    $probe = $script:BatProbe
    if (-not $probe) { return }
    $done = $probe.Process.HasExited -and $probe.Output.IsCompleted
    if (-not $done -and $probe.Clock.ElapsedMilliseconds -lt 8000) { return }
    $script:BatProbe = $null
    $raw = ''
    try {
        if (-not $done) { $probe.Process.Kill() }
        elseif ($probe.Process.ExitCode -eq 0) { $raw = $probe.Output.Result }
    } catch { Write-AppLog 'Battery probe' $_ } finally { $probe.Process.Dispose() }
    if (-not $raw -or $probe.Serial -cne $script:ActiveSerial -or $probe.Generation -ne $script:Generation) { return }
    $info = Get-BatteryTelemetry $probe.Serial $raw      # nowy, opcjonalny parametr z gotowym tekstem
    if ($info) { Set-BatteryStatus $info $probe.Serial } # wydzielony blok z linii 8179-8188
}
$script:BgTimer.Add_Tick({ Receive-BatteryProbe; Invoke-BackgroundPoll })
```

W `Update-AdbStatus` zostaje `Start-BatteryProbe $script:ActiveSerial`. Proces trzeba też zakończyć w `Close-AppCleanly` i `Restart-AdbServer`.

**Kryteria akceptacji**

- Przy ADB opóźnionym o 1 s i 5 minutach bezczynności nie pojawia się żadne okno.
- Menu zasobnika otwiera się w trakcie odczytu baterii.
- Wynik odczytu zaczętego dla telefonu A nie trafia do telefonu B.

**Test regresji:** Uruchomić aplikację z atrapą `adb.exe` (opóźnienie 1 s), przez 5 minut zapisywać listę widocznych okien procesu i sprawdzić, że jest pusta.

**Szacowany nakład pracy:** M · **Ryzyko wdrożenia:** Średnie · **Zależności:** Brak. Warto zrobić przed TECH-006.

---

<a id="tech-002"></a>

### [TECH-002] Nieudane odcięcie ładowania wyłącza także alarm limitu

**Priorytet:** 🟠 Ważne · **Obszar:** Tech · **Status dowodu:** Potwierdzone

**Lokalizacja:**

- [adb_monitor.ps1:2608–2629](https://github.com/odyn1982/ADB-MONITOR/blob/9dbd8e7193caa65617eba9731f0fb7702f396a38/adb_monitor.ps1#L2608-L2629) i [adb_monitor.ps1:2632–2645](https://github.com/odyn1982/ADB-MONITOR/blob/9dbd8e7193caa65617eba9731f0fb7702f396a38/adb_monitor.ps1#L2632-L2645) — `Test-BatteryChargeLimit`
- [adb_monitor.ps1:2572–2587](https://github.com/odyn1982/ADB-MONITOR/blob/9dbd8e7193caa65617eba9731f0fb7702f396a38/adb_monitor.ps1#L2572-L2587) — wczesny powrót przy wpisie recovery
- Menu: Bateria i ładowanie ▸ Limit ładowania

**Opis problemu**

Jeśli użytkownik włączył odcinanie przez root lub gniazdko, a odcięcie się nie uda, funkcja kończy się przed kodem alarmu. Nie ma okna, informacji o limicie ani uruchomienia własnej komendy PC; nie jest też próbowane gniazdko jako druga możliwość po nieudanym root. Zostaje jeden dymek, który nie mówi, że limit nie zadziałał. Zapisany wpis recovery blokuje potem kolejne próby i aktualizację programu.

**Dowód**

```powershell
} else {
    Show-Balloon 'ADB Monitor' (T 'RestorePending') ([Windows.Forms.ToolTipIcon]::Warning)
    return                                     # 2626, 2636 i 2642: alarm z 2654 nie jest osiągany
}
```

Symulacja na oryginalnej funkcji, limit 80%:

```text
gniazdko nie odpowiada:  80% -> dymek „Sprawdź zasilanie i użyj opcji wznowienia ładowania…”
                         85%, 95%, 100% -> nic
bez roota i gniazdka:    80% -> komenda PC + dymek „Limit ładowania 80% osiągnięty!” + okno alarmu
```

Po spadku do 75% nieudane wznawianie wyświetla dymek przy każdym odczycie. To regresja: w 2.7.0 ta sama gałąź ustawiała dopisek `LimitNoteUnsupported` i szła dalej do alarmu. Teksty `LimitNoteUnsupported` i `PlugNoteFail` zostały w programie nieużywane.

**Przyczyna źródłowa**

Przy dodawaniu trwałego stanu recovery w 2.8.0 gałęzie błędu dostały `return` zamiast przejścia do alarmu.

**Wpływ na użytkownika**

Telefon ładuje się do 100% bez ostrzeżenia.

**Rekomendowana poprawka**

W gałęziach błędu dopisać powód do `$extraNote` i przejść dalej, aż do alarmu. Wpis recovery zostawić, bo stan telefonu lub gniazdka jest nieznany. Ponowienia wznowienia wykonywać rzadziej, np. po 1, 5 i 15 minutach.

**Przykład implementacji**

Sprawdzone testem (sekcja 5.2) — przed zmianą 2 testy nie przechodzą, po zmianie oba przechodzą:

```diff
             } else {
-                Show-Balloon 'ADB Monitor' (T 'RestorePending') ([Windows.Forms.ToolTipIcon]::Warning)
-                return
+                $extraNote = T 'LimitNoteUnsupported'
             }
...
-        if (-not $cutSucceeded -and $script:PlugType -and $script:PlugType -ne "None") {
+        if (-not $cutSucceeded -and $script:PlugType -and $script:PlugType -ne "None" -and -not $script:Recovery.ContainsKey($serial)) {
             if (-not (Set-ChargeRecovery $serial 'plug')) {
-                Show-Balloon 'ADB Monitor' (T 'RestorePending') ([Windows.Forms.ToolTipIcon]::Warning)
-                return
-            }
-            if ((Invoke-SmartPlug $false).Ok) {
+                $extraNote += T 'PlugNoteFail'
+            } elseif ((Invoke-SmartPlug $false).Ok) {
...
             } else {
-                Show-Balloon 'ADB Monitor' (T 'RestorePending') ([Windows.Forms.ToolTipIcon]::Warning)
-                return
+                $extraNote += T 'PlugNoteFail'
             }
```

Diff celowo nie próbuje gniazdka po nieudanym root, bo jeden wpis recovery opisuje jedno źródło odcięcia. Taką zmianę lepiej zrobić osobno.

**Kryteria akceptacji**

- Przy każdym rodzaju błędu odcięcia pojawia się alarm z powodem.
- Własna komenda PC uruchamia się także po nieudanym odcięciu.
- Nieudane wznawianie nie wyświetla dymka częściej niż raz na 15 minut.

**Test regresji:** Testy Pester z sekcji 5.2, bez telefonu i sieci.

**Szacowany nakład pracy:** S · **Ryzyko wdrożenia:** Niskie · **Zależności:** Brak

---

<a id="tech-006"></a>

### [TECH-006] Monitorowanie i limit ładowania stoją, gdy otwarte jest okno

**Priorytet:** 🟠 Ważne · **Obszar:** Tech · **Status dowodu:** Potwierdzone

**Lokalizacja:**

- [adb_monitor.ps1:4846–4856](https://github.com/odyn1982/ADB-MONITOR/blob/9dbd8e7193caa65617eba9731f0fb7702f396a38/adb_monitor.ps1#L4846-L4856) — menedżer aplikacji
- [adb_monitor.ps1:1646–1655](https://github.com/odyn1982/ADB-MONITOR/blob/9dbd8e7193caa65617eba9731f0fb7702f396a38/adb_monitor.ps1#L1646-L1655) — `Invoke-WithPausedTimer`
- [adb_monitor.ps1:2652–2666](https://github.com/odyn1982/ADB-MONITOR/blob/9dbd8e7193caa65617eba9731f0fb7702f396a38/adb_monitor.ps1#L2652-L2666) — okno alarmu limitu
- [adb_monitor.ps1:3254–3262](https://github.com/odyn1982/ADB-MONITOR/blob/9dbd8e7193caa65617eba9731f0fb7702f396a38/adb_monitor.ps1#L3254-L3262) — zgodność funkcji

**Opis problemu**

Okna zatrzymują timer, który odczytuje stan telefonu i baterię. Pozostawiony na wieczór menedżer aplikacji lub samo okno alarmu oznacza brak kontroli limitu i nieaktualny stan w zasobniku. Program nigdzie o tym nie informuje.

**Dowód**

```powershell
if ($wasRunning) { $timer.Stop() }     # 4849
try { [void]$form.ShowDialog() }
```

Próba: przy otwartym menedżerze `timer glowny Enabled=False`, po zamknięciu `True`. `Show-JobsDialog` nie zatrzymuje timera, więc wzorzec bez pauzy już istnieje w kodzie.

**Przyczyna źródłowa**

Zatrzymanie timera chroniło przed ponownym wejściem w synchroniczne wywołania ADB.

**Wpływ na użytkownika**

Limit ładowania nie działa, dopóki okno jest otwarte.

**Rekomendowana poprawka**

Po TECH-001 odczyty działają w tle, więc pauza przestaje być potrzebna. Okna powinny pamiętać numer seryjny, dla którego je otwarto — dziś już tak robią.

**Przykład implementacji**

```powershell
# zamiast $timer.Stop() / $timer.Start()
$script:DialogDepth++
try { [void]$form.ShowDialog() } finally { $script:DialogDepth--; $form.Dispose() }
# DialogDepth wstrzymuje tylko zmianę aktywnego telefonu i wyskakujące pytania, nie odczyt baterii
```

**Kryteria akceptacji**

- Limit 80% zgłasza alarm przy otwartym menedżerze aplikacji.
- Odłączenie telefonu przy otwartym oknie zmienia ikonę w ciągu 10 s.

**Test regresji:** Atrapa: poziom 79% → 80% przy otwartym oknie; oczekiwany alarm.

**Szacowany nakład pracy:** M · **Ryzyko wdrożenia:** Średnie · **Zależności:** TECH-001

---

<a id="tech-003"></a>

### [TECH-003] Telefon połączony przez mDNS jest opisany jako USB lub wcale niewidoczny

**Priorytet:** 🟠 Ważne · **Obszar:** Tech · **Status dowodu:** Potwierdzone

**Lokalizacja:**

- [adb_monitor.ps1:8085–8100](https://github.com/odyn1982/ADB-MONITOR/blob/9dbd8e7193caa65617eba9731f0fb7702f396a38/adb_monitor.ps1#L8085-L8100) — `Update-AdbStatus`
- [adb_monitor.ps1:7316](https://github.com/odyn1982/ADB-MONITOR/blob/9dbd8e7193caa65617eba9731f0fb7702f396a38/adb_monitor.ps1#L7316) — warunek USB dla scrcpy OTG

**Opis problemu**

Rodzaj połączenia wynika tylko z obecności dwukropka w numerze. ADB łączy sparowane telefony także pod nazwą mDNS bez dwukropka. Taki telefon dostaje etykietę USB, a reguła „najpierw USB” traktuje go jak kabel. Gdy nazwa mDNS zawiera spację, wzorzec `^(\S+)\s+device` jej nie dopasuje i telefon znika. Podobnie nie są rozpoznawane stany `recovery`, `sideload`, `authorizing` i `no permissions`.

**Dowód**

```powershell
if ($line -match '^(\S+)\s+device(\s|$)') {
    $isWifi = ($ser -like '*:*')
```

Wynik `Update-AdbStatus` na przygotowanym tekście `adb devices -l`:

```text
adb-R58M123ABCD-x1Y2z3._adb-tls-connect._tcp device      -> [USB], UsbSerial ustawiony
adb-R58M123ABCD-x1Y2z3 (2)._adb-tls-connect._tcp device  -> Status: Brak telefonu
R58M123ABCD sideload / recovery / authorizing            -> Status: Brak telefonu
```

Oba zapisy nazwy występują w praktyce: [dokumentacja adb w AOSP](https://android.googlesource.com/platform/packages/modules/adb/+/refs/heads/main/docs/dev/adb_wifi.md) i [testy parsera scrcpy](https://github.com/Genymobile/scrcpy/blob/master/app/tests/test_adb_parser.c), które osobno obsługują nazwę z „(2)”.

**Przyczyna źródłowa**

Parsowanie linii jest wpisane w dużą funkcję statusu i nie ma własnych testów.

**Wpływ na użytkownika**

Użytkownicy debugowania bezprzewodowego, recovery i OTA.

**Rekomendowana poprawka**

Wydzielić czystą funkcję parsującą jedną linię i używać jej wszędzie, gdzie potrzebny jest rodzaj połączenia. Dla nowych stanów pokazać osobne komunikaty.

**Przykład implementacji**

Sprawdzone 9 testami (sekcja 5.2):

```powershell
function Get-AdbTransport([string]$serial) {
    if ($serial -match ':\d+$' -or $serial -match '\._adb(-tls-connect)?\._tcp\.?$') { return 'Wi-Fi' }
    return 'USB'
}

function ConvertFrom-AdbDeviceLine([string]$line) {
    $states = 'device|offline|unauthorized|authorizing|recovery|sideload|bootloader|rescue|connecting|no permissions'
    if ($line -notmatch "^(?<serial>\S.*?)\s+(?<state>$states)(?=\s|;|$)(?<rest>.*)$") { return $null }
    $serial = $matches['serial']; $state = $matches['state']; $rest = $matches['rest']
    $model = if ($rest -match '\bmodel:(\S+)') { $matches[1].Replace('_', ' ') } else { '' }
    [pscustomobject]@{ Serial = $serial; State = $state; Model = $model; Transport = (Get-AdbTransport $serial) }
}
```

**Kryteria akceptacji**

- Telefon mDNS ma etykietę Wi-Fi i nie wygrywa z kablem.
- Nazwa z „(2)” działa we wszystkich poleceniach `-s`.
- Recovery, sideload i authorizing mają własny opis stanu.

**Test regresji:** Tabela linii wejściowych w Pesterze; dodatkowo jedno ręczne połączenie bezprzewodowe.

**Szacowany nakład pracy:** S · **Ryzyko wdrożenia:** Niskie · **Zależności:** Brak

---

<a id="tech-004"></a>

### [TECH-004] Każdy błąd ADB jest zgłaszany jako zawieszony serwer i kończy się restartem

**Priorytet:** 🟠 Ważne · **Obszar:** Tech · **Status dowodu:** Potwierdzone

**Lokalizacja:**

- [adb_monitor.ps1:2085–2106](https://github.com/odyn1982/ADB-MONITOR/blob/9dbd8e7193caa65617eba9731f0fb7702f396a38/adb_monitor.ps1#L2085-L2106) — `Invoke-DeviceProbe`
- [adb_monitor.ps1:8050–8073](https://github.com/odyn1982/ADB-MONITOR/blob/9dbd8e7193caa65617eba9731f0fb7702f396a38/adb_monitor.ps1#L8050-L8073) — `Update-AdbStatus`
- [adb_monitor.ps1:5768–5785](https://github.com/odyn1982/ADB-MONITOR/blob/9dbd8e7193caa65617eba9731f0fb7702f396a38/adb_monitor.ps1#L5768-L5785) — `Restart-AdbServer`

**Opis problemu**

Wyjątek przy starcie procesu, kod wyjścia różny od zera i przekroczenie czasu dają ten sam tekst `ERROR` lub `TIMEOUT`. Aplikacja zawsze pokazuje „zawiesił się” i wykonuje `kill-server`. Jeśli pliku `adb.exe` już nie ma, powtarza to bez końca co ok. 30 s.

**Dowód**

```powershell
} catch { $reply = 'ERROR'; Write-AppLog 'Device discovery' $_ }          # 2102
if ($output -in @("TIMEOUT","ERROR")) {                                    # 8050
    Show-Balloon "ADB Monitor" (T "AdbHungBody") ...                       # 8069
```

Symulacja: pierwszy `ERROR` od razu wywołuje komunikat i restart serwera, a po 31 s kolejny `ERROR` powtarza oba.

**Przyczyna źródłowa**

Przyczyna błędu ginie przy zamianie wyjątku na tekst.

**Wpływ na użytkownika**

Błędna diagnoza; restart zrywa połączenia innych narzędzi, np. Android Studio.

**Rekomendowana poprawka**

Rozróżnić trzy przypadki: nie ma pliku lub nie da się go uruchomić (pokaż ścieżkę i otwórz wybór pliku), pojedynczy błąd (ponów po 3 s), trzy timeouty z rzędu (dopiero wtedy restart, najwyżej trzy próby z rosnącą przerwą).

**Przykład implementacji**

```powershell
$kind = if (-not (Test-Path -LiteralPath $script:AdbPath)) { 'Missing' }
        elseif ($output -eq 'TIMEOUT') { 'Timeout' } else { 'Error' }
$script:AdbFailCount++
if ($kind -eq 'Missing') { Show-AdbMissing $script:AdbPath; return }       # raz, z przyciskiem wyboru pliku
if ($script:AdbFailCount -lt 3) { Set-TrayText (T 'AdbRetryTray'); return }
```

Komunikat PL: „Nie znaleziono adb.exe w C:\…\tools\adb. Wskaż plik w Ustawienia ▸ Ścieżki narzędzi.” EN: “adb.exe was not found in C:\…\tools\adb. Select it in Settings ▸ Tool paths.”

**Kryteria akceptacji**

- Po usunięciu `adb.exe` komunikat podaje ścieżkę i nie ma prób restartu.
- Pojedynczy timeout nie wywołuje `kill-server`.
- Po trzech nieudanych restartach próby ustają do ręcznego „Sprawdź teraz”.

**Test regresji:** Atrapa ADB: brak pliku, kod 1 raz, timeout 3 razy; policzyć wywołania `kill-server`.

**Szacowany nakład pracy:** S · **Ryzyko wdrożenia:** Średnie · **Zależności:** TECH-001 (wspólny mechanizm odczytu)

---

<a id="tech-005"></a>

### [TECH-005] Menedżer aplikacji pokazuje błąd ADB jako pustą lub błędną listę

**Priorytet:** 🟠 Ważne · **Obszar:** Tech · **Status dowodu:** Potwierdzone

**Lokalizacja:**

- [adb_monitor.ps1:4695–4731](https://github.com/odyn1982/ADB-MONITOR/blob/9dbd8e7193caa65617eba9731f0fb7702f396a38/adb_monitor.ps1#L4695-L4731) — `$loadPackages` w `Show-AppManagerDialog`

**Opis problemu**

Odpowiedzi `TIMEOUT` i `ERROR` są dzielone na linie jak zwykły wynik. Zwykła kategoria wygląda wtedy na pustą. W kategorii „Odinstalowane” lista powstaje przez odjęcie dwóch wyników, więc gdy drugi się nie uda, za odinstalowane uznawane są wszystkie pakiety.

**Dowód**

```powershell
$allU = Invoke-Adb "-s `"$serial`" shell pm list packages --user 0 -u" 10000
$inst = Invoke-Adb "-s `"$serial`" shell pm list packages --user 0" 10000   # TIMEOUT -> pusty zbiór
```

Próba na działającym oknie, 5 pakietów w telefonie i żadnego odinstalowanego, drugie zapytanie zwraca `TIMEOUT`:

```text
kategoria „Odinstalowane…”: com.app1,com.app2,com.app3,com.app4,com.app5
```

**Przyczyna źródłowa**

`Invoke-Adb` zwraca błąd jako zwykły tekst, a wywołujący nie sprawdza wyniku.

**Wpływ na użytkownika**

Fałszywy obraz telefonu tuż przed działaniami na pakietach.

**Rekomendowana poprawka**

Użyć `Invoke-AdbUtf8` i pola `Success`. Przy błędzie zostawić poprzednią listę, pokazać powód nad nią i przycisk ponowienia; przyciski działań wyłączyć.

**Przykład implementacji**

```powershell
$getList = { param([string]$flag)
    $r = Invoke-AdbUtf8 "-s `"$serial`" shell pm list packages --user 0 $flag" 10000
    if (-not $r.Success) { throw ((T 'AppMgrLoadFail') + ' ' + $r.Error) }
    [regex]::Matches($r.Output, '(?m)^package:(\S+)\s*$') | ForEach-Object { $_.Groups[1].Value }
}
try { $pkgs = @(& $getList $flag) } catch { $lblCount.Text = $_.Exception.Message; & $setActions $false; return }
```

**Kryteria akceptacji**

- Błąd dowolnego zapytania jest widoczny w oknie.
- Kategoria „Odinstalowane” nigdy nie powstaje z niepełnych danych.

**Test regresji:** Atrapa `Invoke-AdbUtf8`: sukces/sukces, błąd/sukces, sukces/błąd.

**Szacowany nakład pracy:** S · **Ryzyko wdrożenia:** Niskie · **Zależności:** Brak

---

<a id="product-001"></a>

### [PRODUCT-001] Alarm przy 80% jest włączony bez pytania

**Priorytet:** 🟠 Ważne · **Obszar:** Product · **Status dowodu:** Potwierdzone

**Lokalizacja:**

- [adb_monitor.ps1:49–51](https://github.com/odyn1982/ADB-MONITOR/blob/9dbd8e7193caa65617eba9731f0fb7702f396a38/adb_monitor.ps1#L49-L51) — wartości domyślne
- [adb_monitor.ps1:2601–2603](https://github.com/odyn1982/ADB-MONITOR/blob/9dbd8e7193caa65617eba9731f0fb7702f396a38/adb_monitor.ps1#L2601-L2603) — dźwięk
- [adb_monitor.ps1:2652–2666](https://github.com/odyn1982/ADB-MONITOR/blob/9dbd8e7193caa65617eba9731f0fb7702f396a38/adb_monitor.ps1#L2652-L2666) — okno

**Opis problemu**

Po instalacji limit ma wartość 80, a okno alarmu jest włączone. Instalator o tym nie pyta. Ktoś, kto zainstalował program dla zrzutów ekranu, przy pierwszym ładowaniu zobaczy okno na wierzchu i usłyszy dźwięk.

**Dowód**

```powershell
$script:ChargeLimit         = 80
$script:ChargeLimitPopup    = $true
```

**Przyczyna źródłowa**

Funkcja rozwojowa stała się ustawieniem domyślnym dla wszystkich.

**Wpływ na użytkownika**

Nowy użytkownik dostaje alarm, którego nie ustawiał.

**Rekomendowana poprawka**

Domyślnie `0` (wyłączony). Przy pierwszym ładowaniu pokazać jednorazowy dymek z propozycją włączenia. Zapisane ustawienia zostawić; kto dotąd korzystał z niezapisanej wartości 80, powinien dostać ją zapisaną przy aktualizacji.

**Przykład implementacji**

```diff
-$script:ChargeLimit         = 80
+$script:ChargeLimit         = 0
```

Dymek PL: „Mogę przypomnieć o odłączeniu ładowarki przy 80%. Włączysz to w menu Bateria ▸ Limit ładowania.” EN: “I can remind you to unplug at 80%. Turn it on in Battery ▸ Charge limit.”

**Kryteria akceptacji**

- Świeża instalacja nie pokazuje alarmu przy 80%.
- Po aktualizacji zapisany limit działa jak wcześniej.

**Test regresji:** Start bez pliku konfiguracji i z plikiem z 2.8.0; atrapa z poziomem 81%.

**Szacowany nakład pracy:** XS · **Ryzyko wdrożenia:** Niskie · **Zależności:** Decyzja produktowa właściciela

---

<a id="product-003"></a>

### [PRODUCT-003] Nieudane uruchomienie scrcpy nie daje żadnej informacji

**Priorytet:** 🟠 Ważne · **Obszar:** Product · **Status dowodu:** Potwierdzone

**Lokalizacja:**

- [adb_monitor.ps1:4201–4238](https://github.com/odyn1982/ADB-MONITOR/blob/9dbd8e7193caa65617eba9731f0fb7702f396a38/adb_monitor.ps1#L4201-L4238) — `Start-ScrcpyProfile`
- [adb_monitor.ps1:7293–7313](https://github.com/odyn1982/ADB-MONITOR/blob/9dbd8e7193caa65617eba9731f0fb7702f396a38/adb_monitor.ps1#L7293-L7313) — kamera i wirtualny ekran w `Start-ScrcpyExtra`

**Opis problemu**

Program uruchamia scrcpy z ukrytą konsolą i natychmiast zwalnia uchwyt. Jeśli scrcpy zakończy się po sekundzie (zła wersja, brak zgody, odłączony telefon), użytkownik nic nie zobaczy. Przy nagrywaniu MP4 dymek „nagrywanie rozpoczęte” pojawia się jeszcze przed startem procesu.

**Dowód**

```powershell
$proc = [System.Diagnostics.Process]::Start($psi)
if ($proc) { $proc.Dispose() }                         # 4233-4234
```

**Przyczyna źródłowa**

Wzorzec „uruchom i zapomnij”.

**Wpływ na użytkownika**

Kliknięcie „Pokaż ekran” bez efektu i bez powodu.

**Rekomendowana poprawka**

Przechwycić stderr, przez 5 s śledzić proces w timerze i przy kodzie różnym od zera pokazać ostatnią linię błędu z podpowiedzią. Nagrywanie trzymać w panelu zadań. Wzorzec śledzenia istnieje już dla nagrania obrazu z dźwiękiem i gnirehtet.

**Przykład implementacji**

```powershell
$psi.RedirectStandardError = $true
$proc = [Diagnostics.Process]::Start($psi)
$script:ScrcpyWatch = @{ Process = $proc; Error = $proc.StandardError.ReadToEndAsync(); Clock = [Diagnostics.Stopwatch]::StartNew(); File = $recPath }
# tick: HasExited i ExitCode -ne 0 -> „Podgląd ekranu nie uruchomił się: <ostatnia linia>. Sprawdź kabel i zgodę na telefonie.”
```

Strumień trzeba czytać przez cały czas działania scrcpy, inaczej pełny bufor zatrzyma proces.

**Kryteria akceptacji**

- Błąd scrcpy w pierwszych 5 s daje komunikat z powodem.
- Zakończone nagranie podaje ścieżkę pliku lub błąd.

**Test regresji:** Atrapa `scrcpy.exe` kończąca się kodem 1 z tekstem błędu.

**Szacowany nakład pracy:** S · **Ryzyko wdrożenia:** Niskie · **Zależności:** Brak

---

<a id="ux-003"></a>

### [UX-003] Komunikaty nie mówią, co się stało i co zrobić

**Priorytet:** 🟠 Ważne · **Obszar:** UI/UX · **Status dowodu:** Potwierdzone

**Lokalizacja:**

- [adb_monitor.ps1:157–161](https://github.com/odyn1982/ADB-MONITOR/blob/9dbd8e7193caa65617eba9731f0fb7702f396a38/adb_monitor.ps1#L157-L161)
- [adb_monitor.ps1:494](https://github.com/odyn1982/ADB-MONITOR/blob/9dbd8e7193caa65617eba9731f0fb7702f396a38/adb_monitor.ps1#L494) i [adb_monitor.ps1:504](https://github.com/odyn1982/ADB-MONITOR/blob/9dbd8e7193caa65617eba9731f0fb7702f396a38/adb_monitor.ps1#L504)
- [adb_monitor.ps1:582](https://github.com/odyn1982/ADB-MONITOR/blob/9dbd8e7193caa65617eba9731f0fb7702f396a38/adb_monitor.ps1#L582) — pytanie o aktualizację
- [adb_monitor.ps1:7805–7808](https://github.com/odyn1982/ADB-MONITOR/blob/9dbd8e7193caa65617eba9731f0fb7702f396a38/adb_monitor.ps1#L7805-L7808) — historia zadań
- [adb_monitor.ps1:7936–7938](https://github.com/odyn1982/ADB-MONITOR/blob/9dbd8e7193caa65617eba9731f0fb7702f396a38/adb_monitor.ps1#L7936-L7938) — brak komunikatu o nieudanym Shizuku

**Opis problemu**

Przykłady: „Nie potwierdzono wykonania polecenia. Sprawdź stan urządzenia.” dla kilkunastu różnych operacji; „Automatycznie restartuję serwer ADB…” także wtedy, gdy program tylko rozłącza stary adres Wi-Fi; okno aktualizacji z przypisaniem znaczeń do TAK/NIE/ANULUJ; historia zadań z wewnętrznymi nazwami `recpull` i `apkpull`; surowy wynik `pm` w dymku. Nieudane uruchomienie Shizuku nie daje żadnego komunikatu.

**Dowód**

```powershell
Show-Balloon (T "OfflineTitle") (T "OfflineBody") ...            # 8245: „Automatycznie restartuję serwer ADB...”
if ($offlineTcp.Count -gt 0) { ... Invoke-Adb "disconnect $ot" } # 8248: a wykonywane jest rozłączenie
```

**Przyczyna źródłowa**

Wspólne teksty dla wielu sytuacji i brak wzorca komunikatu.

**Wpływ na użytkownika**

Użytkownik nie wie, czy operacja się udała.

**Rekomendowana poprawka**

Wzorzec: co się stało, skutek, następny krok. Przyciski z nazwą działania zamiast TAK/NIE/ANULUJ. Gotowe teksty PL i EN: sekcja 7.9.

**Przykład implementacji**

| Dziś | Propozycja PL | Propozycja EN |
|---|---|---|
| „Nie potwierdzono wykonania polecenia…” | „Telefon nie potwierdził zmiany DPI. Poprzednia wartość mogła zostać. Sprawdź ekran telefonu.” | “The phone did not confirm the DPI change. The previous value may still apply. Check the phone screen.” |
| `recpull` | „Pobieranie nagrania” | “Downloading recording” |

**Kryteria akceptacji**

- Każdy komunikat ostrzeżenia nazywa operację.
- Żaden tekst w historii nie jest nazwą wewnętrzną.

**Test regresji:** Test Pester: każda wartość `Kind` ma tekst w obu językach; przegląd listy ostrzeżeń.

**Szacowany nakład pracy:** M · **Ryzyko wdrożenia:** Niskie · **Zależności:** Brak

---

<a id="tech-007"></a>

### [TECH-007] Instalator odmawia aktualizacji, bo w tle działa własny adb.exe

**Priorytet:** 🟠 Ważne · **Obszar:** Tech · **Status dowodu:** Potwierdzone

**Lokalizacja:**

- [Install_ADB_Monitor.bat:312–321](https://github.com/odyn1982/ADB-MONITOR/blob/9dbd8e7193caa65617eba9731f0fb7702f396a38/Install_ADB_Monitor.bat#L312-L321) — `Assert-ToolsIdle`
- [Install_ADB_Monitor.bat:1053–1054](https://github.com/odyn1982/ADB-MONITOR/blob/9dbd8e7193caa65617eba9731f0fb7702f396a38/Install_ADB_Monitor.bat#L1053-L1054)
- [adb_monitor.ps1:4915–4964](https://github.com/odyn1982/ADB-MONITOR/blob/9dbd8e7193caa65617eba9731f0fb7702f396a38/adb_monitor.ps1#L4915-L4964) — `Close-AppCleanly`

**Opis problemu**

Serwer ADB uruchomiony z folderu `tools\adb` zostaje po zamknięciu ADB Monitor. Instalator widzi proces z tego folderu i kończy z prośbą o zamknięcie narzędzia, którego użytkownik nie widzi. Domyślna instalacja używa właśnie tego folderu.

**Dowód**

Funkcja z instalatora uruchomiona na folderze z działającą atrapą `adb.exe`:

```text
Zamknij narzędzie i spróbuj ponownie (…\app\tools\adb\adb.exe).
```

Bez procesu instalacja idzie dalej. W `adb_monitor.ps1` `kill-server` występuje tylko w `Restart-AdbServer` i trybie OTG, nie przy wyjściu.

**Przyczyna źródłowa**

Zabezpieczenie „nie zamykaj cudzego serwera” obejmuje także serwer uruchomiony przez samą aplikację.

**Wpływ na użytkownika**

Aktualizacja instalatorem wymaga Menedżera zadań.

**Rekomendowana poprawka**

W instalatorze, gdy jedynym procesem jest `adb.exe` z folderu instalacji, zapytać i wykonać `adb.exe kill-server` tym samym plikiem. Dla scrcpy i ffmpeg zachować obecną blokadę.

**Przykład implementacji**

```powershell
$own = Join-Path $installDir 'tools\adb\adb.exe'
$busy = @(Get-Process -Name adb -ErrorAction SilentlyContinue | Where-Object { $_.Path -eq $own })
if ($busy.Count -and (Ask-StopAdb)) {      # „Serwer ADB z tego folderu nadal działa. Zatrzymać go i kontynuować?”
    & $own kill-server 2>$null | Out-Null
    foreach ($p in $busy) { [void]$p.WaitForExit(5000) }
}
Assert-ToolsIdle (Join-Path $installDir 'tools')
```

**Kryteria akceptacji**

- Aktualizacja tuż po zamknięciu aplikacji przechodzi bez Menedżera zadań.
- Obcy `adb.exe` spoza folderu instalacji nie jest zatrzymywany.

**Test regresji:** Instalacja na kopii folderu z działającą atrapą serwera; sprawdzić obie odpowiedzi.

**Szacowany nakład pracy:** S · **Ryzyko wdrożenia:** Niskie · **Zależności:** Brak

---

<a id="tech-008"></a>

### [TECH-008] ADB_Monitor.exe może nic nie uruchomić i nic nie powiedzieć

**Priorytet:** 🟠 Ważne · **Obszar:** Tech · **Status dowodu:** Prawdopodobne

**Lokalizacja:**

- [build/Launcher.cs:20–31](https://github.com/odyn1982/ADB-MONITOR/blob/9dbd8e7193caa65617eba9731f0fb7702f396a38/build/Launcher.cs#L20-L31)

**Opis problemu**

Skróty i `Start_ADB_Monitor.bat` używają `-ExecutionPolicy Bypass`, a EXE nie. W Windows dla komputerów domyślna polityka to `Restricted`, która nie pozwala uruchamiać skryptów. Okno konsoli jest ukryte, więc błąd nie jest widoczny.

**Dowód**

```csharp
CreateNoWindow = true,
Arguments = "-NoLogo -NoProfile -STA " + (check ? "-NonInteractive -Command ..." : "-File \"" + script + "\"")
...
if (!check) return 0;
```

Domyślną politykę potwierdza [dokumentacja Microsoft](https://learn.microsoft.com/en-us/powershell/module/microsoft.powershell.core/about/about_execution_policies?view=powershell-5.1). `--check` używa `-Command`, więc nie wykrywa tej sytuacji. Samego EXE nie uruchamiałem na prawdziwym Windows — stąd status „Prawdopodobne”.

**Przyczyna źródłowa**

Launcher powstał jako cienka nakładka i nie powtarza argumentów ze skrótów.

**Wpływ na użytkownika**

Dwuklik w plik EXE bez efektu na domyślnym Windows.

**Rekomendowana poprawka**

Dodać ten sam argument co w skrótach, tylko dla uruchamianego procesu, i przez kilka sekund sprawdzać, czy proces nie zakończył się błędem. Polityka narzucona przez administratora i tak ma pierwszeństwo.

**Przykład implementacji**

```csharp
Arguments = "-NoLogo -NoProfile -STA -ExecutionPolicy Bypass " + (check ? "..." : "-File \"" + script + "\"")
...
if (!check) {
    if (monitor.WaitForExit(4000) && monitor.ExitCode != 0)
        MessageBox.Show("ADB Monitor nie uruchomił się (kod " + monitor.ExitCode + ").\nUruchom Start_ADB_Monitor.bat lub sprawdź zasady wykonywania skryptów.",
                        "ADB Monitor", MessageBoxButtons.OK, MessageBoxIcon.Warning);
    return 0;
}
```

**Kryteria akceptacji**

- EXE uruchamia aplikację przy polityce `Restricted`.
- Przy polityce narzuconej przez GPO pojawia się komunikat.

**Test regresji:** Czysta maszyna wirtualna Windows 10/11: polityka domyślna oraz GPO „AllSigned”.

**Szacowany nakład pracy:** XS · **Ryzyko wdrożenia:** Niskie · **Zależności:** Brak

---

<a id="ux-001"></a>

### [UX-001] Menu zasobnika przerosło swoją formę

**Priorytet:** 🟠 Ważne · **Obszar:** UI/UX · **Status dowodu:** Potwierdzone

**Lokalizacja:**

- [adb_monitor.ps1:3310–3539](https://github.com/odyn1982/ADB-MONITOR/blob/9dbd8e7193caa65617eba9731f0fb7702f396a38/adb_monitor.ps1#L3310-L3539) — budowa menu
- Pełne drzewo w sekcji 7.2

**Opis problemu**

Najczęstsze akcje stoją obok rzadkich i ryzykownych. Zrzut ekranu i scrcpy są w dwóch miejscach. „Restart ▸ OTA sideload” leży w tym samym drzewie co „Informacje o urządzeniu”. Menedżer aplikacji wymaga czterech interakcji. Pozycje bez podłączonego telefonu są w większości aktywne, a odmowa pojawia się dopiero w dymku.

**Dowód**

Drzewo odczytane z działającego menu bez telefonu: 102 pozycje końcowe, z czego 96 to polecenia, a reszta to wiersze informacyjne. Wysokość głównego menu w Wine: 446 px, najdłuższe podmenu 302 px, więc na 1366×768 przy 100% mieści się.

**Przyczyna źródłowa**

Każda nowa funkcja dostawała własną pozycję w jedynym interfejsie.

**Wpływ na użytkownika**

Długie szukanie i trudne trafianie w podmenu.

**Rekomendowana poprawka**

Menu ograniczyć do stanu, 5–6 szybkich akcji, urządzeń i wyjścia. Resztę przenieść do kompaktowego panelu urządzenia (wariant 2 w sekcji 7.3).

**Przykład implementacji**

Docelowe drzewo i makiety: sekcje 7.4 i 7.5.

**Kryteria akceptacji**

- Najwyżej 10 pozycji pierwszego poziomu i 2 poziomy.
- Każde polecenie z 2.8.0 jest nadal dostępne w panelu.
- Zrzut ekranu i podgląd to najwyżej 2 interakcje.

**Test regresji:** Automatyczny odczyt drzewa menu w CI: liczba pozycji i głębokość.

**Szacowany nakład pracy:** L · **Ryzyko wdrożenia:** Średnie · **Zależności:** UX-002, UX-008

---

<a id="product-002"></a>

### [PRODUCT-002] „Zakończ” odmawia zamknięcia, a części zadań nie da się przerwać

**Priorytet:** 🟠 Ważne · **Obszar:** Product · **Status dowodu:** Potwierdzone

**Lokalizacja:**

- [adb_monitor.ps1:4915–4920](https://github.com/odyn1982/ADB-MONITOR/blob/9dbd8e7193caa65617eba9731f0fb7702f396a38/adb_monitor.ps1#L4915-L4920) — `Close-AppCleanly`
- [adb_monitor.ps1:7966–7984](https://github.com/odyn1982/ADB-MONITOR/blob/9dbd8e7193caa65617eba9731f0fb7702f396a38/adb_monitor.ps1#L7966-L7984) — anulowanie w `Show-JobsDialog`

**Opis problemu**

Gdy trwa jakiekolwiek zadanie, „Zakończ” wyświetla dymek i nic nie robi. Komunikat odsyła do panelu zadań, ale tam przerwać można tylko trzy rodzaje transferów. Kod sprzątający po ffmpeg i bugreport w dalszej części funkcji nigdy się nie wykona.

**Dowód**

```powershell
if ($script:BgTasks.Count -or $script:PendingDrops.Count -or $script:ScreenRecProcess -or $script:BugreportProcess -or $script:FfmpegProcess) {
    Show-Balloon 'ADB Monitor' (T 'BusyJobs') ([Windows.Forms.ToolTipIcon]::Warning)
    return
}
```

**Przyczyna źródłowa**

Ochrona przed utratą danych bez drogi wyjścia.

**Wpływ na użytkownika**

Jedyną drogą jest czekanie albo Menedżer zadań.

**Rekomendowana poprawka**

Pokazać listę trwających zadań i trzy wybory: poczekaj i zamknij, przerwij i zamknij, wróć. Sideload i zapis partycji traktować osobno: tylko czekanie. Dodać przerywanie ffmpeg i bugreport do panelu zadań.

**Przykład implementacji**

```text
┌ Trwają zadania ─────────────────────────────────┐
│ Konwersja wideo        klip.mp4       2 min 10 s │
│ Kopiowanie na telefon  3 z 8 plików              │
│                                                  │
│ [Zamknij po zakończeniu] [Przerwij i zamknij] [Wróć] │
└──────────────────────────────────────────────────┘
```

**Kryteria akceptacji**

- Z każdego stanu poza sideload da się zamknąć program w dwóch kliknięciach.
- Przerwana konwersja nie zostawia niepełnego pliku wynikowego.

**Test regresji:** Atrapa ffmpeg działająca 60 s; sprawdzić trzy wybory i pliki tymczasowe.

**Szacowany nakład pracy:** M · **Ryzyko wdrożenia:** Średnie · **Zależności:** Brak

---

<a id="product-004"></a>

### [PRODUCT-004] „Zatrzymaj bieżącą aplikację” zawsze ogłasza sukces

**Priorytet:** 🟠 Ważne · **Obszar:** Product · **Status dowodu:** Potwierdzone

**Lokalizacja:**

- [adb_monitor.ps1:4873–4894](https://github.com/odyn1982/ADB-MONITOR/blob/9dbd8e7193caa65617eba9731f0fb7702f396a38/adb_monitor.ps1#L4873-L4894) — `Stop-ForegroundApp`

**Opis problemu**

Funkcja nie sprawdza odpowiedzi ADB i pomija zabezpieczenia używane w menedżerze aplikacji (`Test-ProfileTarget`, `Confirm-PackageRisk`, domyślne „Nie”). Zatrzymanie aplikacji jest odwracalne, ale niezapisane dane w niej mogą przepaść.

**Dowód**

```powershell
Invoke-Adb "-s `"$serial`" shell am force-stop $pkg" 5000 | Out-Null
Show-Balloon (T "FgStopTitle") (T "FgStopDone" @($pkg)) ...
```

Próba: polecenie zwraca `ERROR`, a program pokazuje „Zatrzymano aplikację: com.android.systemui.”

**Przyczyna źródłowa**

Starsza funkcja nie została objęta wspólnymi zabezpieczeniami z 2.8.0.

**Wpływ na użytkownika**

Fałszywe potwierdzenie; możliwe zatrzymanie elementu systemu.

**Rekomendowana poprawka**

Użyć tej samej ścieżki co menedżer aplikacji.

**Przykład implementacji**

```powershell
if (-not (Confirm-PackageRisk $pkg 'force-stop')) { return }
if (-not (Confirm-SafeAction (T 'FgStopConfirm' @($pkg))) -or -not (Test-ProfileTarget $serial)) { return }
$r = Invoke-AdbUtf8 "-s `"$serial`" shell am force-stop --user 0 $pkg" 5000
Show-CommandResult (Test-AdbSuccess $r) (T 'FgStopTitle') (T 'FgStopDone' @($pkg))
```

**Kryteria akceptacji**

- Błąd ADB nie daje komunikatu o sukcesie.
- Enter w oknie pytania niczego nie zatrzymuje.

**Test regresji:** Atrapa ADB z sukcesem, błędem i pakietem z listy krytycznej.

**Szacowany nakład pracy:** XS · **Ryzyko wdrożenia:** Niskie · **Zależności:** Brak

---

<a id="product-005"></a>

### [PRODUCT-005] Menedżer aplikacji pokazuje tylko techniczne nazwy pakietów

**Priorytet:** 🟠 Ważne · **Obszar:** Product · **Status dowodu:** Potwierdzone

**Lokalizacja:**

- [adb_monitor.ps1:4540–4856](https://github.com/odyn1982/ADB-MONITOR/blob/9dbd8e7193caa65617eba9731f0fb7702f396a38/adb_monitor.ps1#L4540-L4856) — `Show-AppManagerDialog`

**Opis problemu**

Jedynym opisem jest identyfikator pakietu. Opis z listy UAD pojawia się dopiero po jej pobraniu i zaznaczeniu pozycji. Użytkownik podejmuje decyzję o wyłączeniu lub odinstalowaniu na podstawie nazwy, której nie widzi w telefonie.

**Dowód**

Zrzut okna z dokumentacji 2.8.0 i kod: lista jest wypełniana wynikiem `pm list packages`. `adb shell pm` nie zwraca nazw widocznych dla użytkownika.

**Przyczyna źródłowa**

Ograniczenie prostego polecenia `pm list`.

**Wpływ na użytkownika**

Trudno znaleźć aplikację i łatwo wybrać niewłaściwą.

**Rekomendowana poprawka**

Etap 1: kolumny „Pakiet”, „Źródło”, „Ryzyko”, „Stan” i wyszukiwanie także w opisach UAD. Etap 2: nazwę czytać na żądanie dla zaznaczonej aplikacji z pliku APK przez już obsługiwane `aapt2` i zapamiętywać. Nie pobierać wszystkich APK naraz.

**Przykład implementacji**

```powershell
$list = New-Object System.Windows.Forms.ListView
$list.View = 'Details'; $list.FullRowSelect = $true; $list.MultiSelect = $false; $list.VirtualMode = $true
[void]$list.Columns.Add((T 'ColName'), 200); [void]$list.Columns.Add((T 'ColPackage'), 260)
[void]$list.Columns.Add((T 'ColRisk'), 110);  [void]$list.Columns.Add((T 'ColState'), 90)
```

**Kryteria akceptacji**

- Wpisanie znanej nazwy znajduje aplikację, jeśli jest w opisach UAD lub pamięci nazw.
- Lista 500 pozycji filtruje się bez widocznego opóźnienia (budżet 100 ms).

**Test regresji:** Lista 500 pakietów z atrapy, pomiar filtrowania w CI.

**Szacowany nakład pracy:** L · **Ryzyko wdrożenia:** Średnie · **Zależności:** TECH-005

---

<a id="ux-002"></a>

### [UX-002] Okna ze stałymi współrzędnymi i bez skalowania DPI

**Priorytet:** 🟠 Ważne · **Obszar:** UI/UX · **Status dowodu:** Prawdopodobne

**Lokalizacja:**

- [adb_monitor.ps1:7504–7645](https://github.com/odyn1982/ADB-MONITOR/blob/9dbd8e7193caa65617eba9731f0fb7702f396a38/adb_monitor.ps1#L7504-L7645) — `Show-SmartPlugDialog`, 12 pozycji
- [adb_monitor.ps1:6930–7056](https://github.com/odyn1982/ADB-MONITOR/blob/9dbd8e7193caa65617eba9731f0fb7702f396a38/adb_monitor.ps1#L6930-L7056) — `Show-PortForwardDialog`, 9 pozycji
- [adb_monitor.ps1:4016–4127](https://github.com/odyn1982/ADB-MONITOR/blob/9dbd8e7193caa65617eba9731f0fb7702f396a38/adb_monitor.ps1#L4016-L4127) — `Pair-AdbWifi11`, 9 pozycji
- [adb_monitor.ps1:4550](https://github.com/odyn1982/ADB-MONITOR/blob/9dbd8e7193caa65617eba9731f0fb7702f396a38/adb_monitor.ps1#L4550) — jedyny `AutoScaleMode`

**Opis problemu**

Tylko menedżer aplikacji używa kontenerów i skalowania. Pozostałe okna mają stałe rozmiary i pozycje, a 8 z nich blokuje zmianę rozmiaru. Program nie deklaruje obsługi DPI, więc Windows najpewniej rozciąga gotowy obraz, co daje rozmycie. Dłuższy tekst lub większa czcionka systemowa nie ma gdzie się rozwinąć.

**Dowód**

Analiza AST wszystkich 15 formularzy oraz 12 okien wyrenderowanych pod Wine przy 100% — tam nic nie jest ucięte. **Zachowanie przy 125–200% nie zostało sprawdzone na Windows**, dlatego status to „Prawdopodobne”.

**Przyczyna źródłowa**

Okna powstawały pojedynczo, bez wspólnej funkcji tworzącej formularz.

**Wpływ na użytkownika**

Rozmyte lub ucięte okna przy skali większej niż 100%.

**Rekomendowana poprawka**

Wspólna fabryka formularzy i `TableLayoutPanel` w każdym oknie. Zacząć od gniazdka i parowania. Świadomość DPI procesu ustawić dopiero po przebudowie okien, bo wcześniej stałe układy by się rozjechały.

**Przykład implementacji**

Sprawdzony kod wspólnego stylu i przebudowany formularz gniazdka: sekcja 7.7.

**Kryteria akceptacji**

- Macierz z sekcji 7.8: brak ucięć i nakładania w PL i EN.
- Każde okno mieści się na 1366×768 przy 125%.

**Test regresji:** Zrzuty 15 okien w PL i EN dla macierzy DPI; automatyczna kontrola, czy tekst mieści się w kontrolce.

**Szacowany nakład pracy:** L · **Ryzyko wdrożenia:** Średnie · **Zależności:** UX-008

---

<a id="product-006"></a>

### [PRODUCT-006] Brak krótkiego startu i strony głównej projektu

**Priorytet:** 🟠 Ważne · **Obszar:** Product · **Status dowodu:** Potwierdzone

**Lokalizacja:**

- Katalog główny repozytorium — brak `README.md` i `LICENSE`
- [INSTRUKCJA.txt](https://github.com/odyn1982/ADB-MONITOR/blob/9dbd8e7193caa65617eba9731f0fb7702f396a38/INSTRUKCJA.txt#L1-L433)

**Opis problemu**

Strona GitHub pokazuje samą listę plików. Instrukcja jest obszerna, lecz nie ma sekcji „pierwsze 5 minut”. Ma też nieścisłości: pozycja „Szybki eksport APK”, której nie ma w menu, „4 profile” scrcpy przy ośmiu w menu, opis okna informacji o urządzeniu pod pozycją „Zgodność funkcji” oraz dopiski „NOWOŚĆ w v2.6”. Po pierwszym uruchomieniu bez telefonu program pokazuje tylko „Brak telefonu”.

**Dowód**

`git ls-files` nie zawiera README.md ani LICENSE. Bez licencji inni nie mają jasnej zgody na używanie i zmienianie kodu.

**Przyczyna źródłowa**

Dokumentacja rosła razem z programem i jest pisana jak wykaz funkcji.

**Wpływ na użytkownika**

Nowa osoba nie wie, co to jest, czy wolno używać i od czego zacząć.

**Rekomendowana poprawka**

README.md (PL, z linkiem do EN): zdanie o wartości, jeden zrzut, trzy kroki startu, wymagania, link do wydania. Licencję wybiera właściciel. W programie, przy braku telefonu, pokazać krótką listę kontrolną zamiast rozbudowanego kreatora.

**Przykład implementacji**

```text
Brak telefonu
1. Włącz w telefonie: Ustawienia ▸ Opcje programisty ▸ Debugowanie USB.
2. Podłącz kabel, który przesyła dane.
3. Odblokuj telefon i potwierdź „Zezwalaj na debugowanie”.
[Sprawdź teraz]  [Połącz przez Wi-Fi]  [Pomoc]
```

**Kryteria akceptacji**

- README odpowiada na „co to jest” i „jak zacząć” na jednym ekranie.
- Każda pozycja opisana w instrukcji istnieje w menu.

**Test regresji:** Dwie osoby niezwiązane z projektem przechodzą start tylko na podstawie README.

**Szacowany nakład pracy:** S · **Ryzyko wdrożenia:** Niskie · **Zależności:** Wybór licencji przez właściciela

---

<a id="tech-009"></a>

### [TECH-009] Brak reakcji na wylogowanie, zamknięcie i uśpienie Windows

**Priorytet:** 🟠 Ważne · **Obszar:** Tech · **Status dowodu:** Potwierdzone

**Lokalizacja:**

- [adb_monitor.ps1:8521–8547](https://github.com/odyn1982/ADB-MONITOR/blob/9dbd8e7193caa65617eba9731f0fb7702f396a38/adb_monitor.ps1#L8521-L8547) — start i pętla aplikacji
- [adb_monitor.ps1:4924–4929](https://github.com/odyn1982/ADB-MONITOR/blob/9dbd8e7193caa65617eba9731f0fb7702f396a38/adb_monitor.ps1#L4924-L4929) — przywracanie tylko w `Close-AppCleanly`

**Opis problemu**

Przywrócenie ładowania następuje wyłącznie po wybraniu „Zakończ”. Kod nie obsługuje zdarzeń `SessionEnding` ani `PowerModeChanged`. Stan jest zapisany w `charging-recovery.json`, więc nie ginie, ale do ponownego startu programu i podłączenia telefonu ładowanie pozostaje odcięte. Po uśpieniu nie ma też natychmiastowego odświeżenia.

**Dowód**

Wyszukiwanie `SessionEnding`, `PowerModeChanged` i `SystemEvents` w `adb_monitor.ps1` nie zwraca wyników. Skutek na prawdziwym telefonie nie był sprawdzany.

**Przyczyna źródłowa**

Cykl życia zakłada, że użytkownik zamyka program z menu.

**Wpływ na użytkownika**

Telefon lub gniazdko mogą zostać wyłączone do następnego uruchomienia programu.

**Rekomendowana poprawka**

Obsłużyć `SystemEvents.SessionEnding` krótką próbą przywrócenia (do 3 s łącznie) i `PowerModeChanged` z wymuszonym odczytem po wznowieniu. Zdarzenia odpiąć przy wyjściu.

**Przykład implementacji**

```powershell
$script:OnSessionEnding = [Microsoft.Win32.SessionEndingEventHandler]{
    foreach ($serial in @($script:Recovery.Keys)) { try { [void](Resume-TrackedCharging $serial) } catch {} }
}
[Microsoft.Win32.SystemEvents]::add_SessionEnding($script:OnSessionEnding)
# w bloku finally na końcu pliku:
[Microsoft.Win32.SystemEvents]::remove_SessionEnding($script:OnSessionEnding)
```

Wywołania ADB w tej procedurze muszą mieć krótki limit i nie mogą otwierać okna oczekiwania.

**Kryteria akceptacji**

- Po restarcie Windows z aktywnym odcięciem gniazdko jest włączone albo program zgłasza problem przy starcie.
- Po wznowieniu z uśpienia stan telefonu odświeża się w ciągu 5 s.

**Test regresji:** Maszyna wirtualna, atrapa gniazdka HTTP zapisująca żądania, wylogowanie użytkownika.

**Szacowany nakład pracy:** M · **Ryzyko wdrożenia:** Średnie · **Zależności:** TECH-001

---

<a id="tech-013"></a>

### [TECH-013] Zapytania sieciowe zatrzymują cały interfejs

**Priorytet:** 🟠 Ważne · **Obszar:** Tech · **Status dowodu:** Potwierdzone

**Lokalizacja:**

- [adb_monitor.ps1:5204–5217](https://github.com/odyn1982/ADB-MONITOR/blob/9dbd8e7193caa65617eba9731f0fb7702f396a38/adb_monitor.ps1#L5204-L5217) — `Check-GitHubUpdates`
- [adb_monitor.ps1:7663–7680](https://github.com/odyn1982/ADB-MONITOR/blob/9dbd8e7193caa65617eba9731f0fb7702f396a38/adb_monitor.ps1#L7663-L7680) — `Get-ReleaseAssetSha256`
- [adb_monitor.ps1:7475–7502](https://github.com/odyn1982/ADB-MONITOR/blob/9dbd8e7193caa65617eba9731f0fb7702f396a38/adb_monitor.ps1#L7475-L7502) — `Invoke-SmartPlugWith`

**Opis problemu**

Trzy miejsca używają synchronicznego `Invoke-RestMethod`. Dwa pierwsze uruchamia użytkownik. Trzecie włącza się samo po osiągnięciu limitu ładowania, więc nieosiągalne gniazdko blokuje program bez widocznego powodu.

**Dowód**

```powershell
$rel = Invoke-RestMethod -Uri $uri -Headers $headers -TimeoutSec 10 -ErrorAction Stop   # 5217
```

Wartości to limity z kodu, nie pomiary.

**Przyczyna źródłowa**

`Invoke-RestMethod` w PowerShell 5.1 nie ma wariantu asynchronicznego.

**Wpływ na użytkownika**

Zamrożona ikona i okna przy słabej sieci.

**Rekomendowana poprawka**

Jedna wspólna funkcja na `HttpClient` z wynikiem odbieranym w timerze. W zadaniach z okna wystarczy pokazać postęp w tym oknie.

**Przykład implementacji**

```powershell
$script:Http = New-Object System.Net.Http.HttpClient          # Add-Type -AssemblyName System.Net.Http
$script:Http.Timeout = [TimeSpan]::FromSeconds(10)
function Start-HttpJob([string]$uri, [scriptblock]$OnDone) {
    $script:HttpJobs.Add(@{ Task = $script:Http.GetStringAsync($uri); OnDone = $OnDone })
}
# tick: foreach ($j in $script:HttpJobs.ToArray()) { if ($j.Task.IsCompleted) { [void]$script:HttpJobs.Remove($j); & $j.OnDone $j.Task } }
```

**Kryteria akceptacji**

- Przy odłączonej sieci menu otwiera się podczas sprawdzania aktualizacji.
- Wyłączone gniazdko nie zatrzymuje odświeżania stanu.

**Test regresji:** Lokalny serwer HTTP odpowiadający po 8 s i jednoczesne otwieranie menu.

**Szacowany nakład pracy:** M · **Ryzyko wdrożenia:** Średnie · **Zależności:** TECH-001 (ten sam wzorzec)

---

<a id="tech-014"></a>

### [TECH-014] Deinstalator zostawia skróty w Menu Start

**Priorytet:** 🟠 Ważne · **Obszar:** Tech · **Status dowodu:** Potwierdzone

**Lokalizacja:**

- [Uninstall_ADB_Monitor.bat:111–121](https://github.com/odyn1982/ADB-MONITOR/blob/9dbd8e7193caa65617eba9731f0fb7702f396a38/Uninstall_ADB_Monitor.bat#L111-L121)
- [Install_ADB_Monitor.bat:1292–1297](https://github.com/odyn1982/ADB-MONITOR/blob/9dbd8e7193caa65617eba9731f0fb7702f396a38/Install_ADB_Monitor.bat#L1292-L1297)

**Opis problemu**

Instalator tworzy w Menu Start folder „ADB Monitor” z dwoma skrótami. Deinstalator usuwa ten folder tylko wtedy, gdy jest pusty, a skrótów z niego nie usuwa. Okno potwierdzenia obiecuje usunięcie skrótów z Menu Start.

**Dowód**

Linie 111–121 uruchomione na odizolowanym profilu:

```text
przed: Menu Start: ADB Monitor.lnk, Odinstaluj ADB Monitor.lnk; Pulpit: jest
po:    Menu Start: ADB Monitor.lnk, Odinstaluj ADB Monitor.lnk; Pulpit: usunięty
```

**Przyczyna źródłowa**

Zasada „usuwaj tylko własne pliki” objęła folder, ale nie dodano nazw skrótów.

**Wpływ na użytkownika**

Wrażenie niepełnego usunięcia programu.

**Rekomendowana poprawka**

Dodać trzy znane nazwy skrótów (PL i EN) do listy usuwanych.

**Przykład implementacji**

```diff
+$startMenuDir = Join-Path ([Environment]::GetFolderPath("Programs")) "ADB Monitor"
 foreach ($sc in @(
     (Join-Path ([Environment]::GetFolderPath("Desktop")) "ADB Monitor.lnk"),
-    (Join-Path ([Environment]::GetFolderPath("Startup")) "ADB Monitor.lnk")
+    (Join-Path ([Environment]::GetFolderPath("Startup")) "ADB Monitor.lnk"),
+    (Join-Path $startMenuDir "ADB Monitor.lnk"),
+    (Join-Path $startMenuDir "Odinstaluj ADB Monitor.lnk"),
+    (Join-Path $startMenuDir "Uninstall ADB Monitor.lnk")
 )) {
```

Angielską nazwę trzeba uzgodnić z tekstem `UninstallLabel`. Po zmianie należy ponownie osadzić deinstalator w instalatorze.

**Kryteria akceptacji**

- Po odinstalowaniu wersji PL i EN folder w Menu Start znika.
- Obcy plik w tym folderze zostaje.

**Test regresji:** Test Pester: tymczasowy folder „Programs” z dwoma skrótami i jednym obcym plikiem.

**Szacowany nakład pracy:** XS · **Ryzyko wdrożenia:** Niskie · **Zależności:** Brak

---

<a id="tech-010"></a>

### [TECH-010] Testy nie uruchamiają aplikacji ani żadnego okna

**Priorytet:** 🟠 Ważne · **Obszar:** Tech · **Status dowodu:** Potwierdzone

**Lokalizacja:**

- [.github/workflows/ci.yml:1–57](https://github.com/odyn1982/ADB-MONITOR/blob/9dbd8e7193caa65617eba9731f0fb7702f396a38/.github/workflows/ci.yml#L1-L57)
- [tests/AdbMonitor.Tests.ps1:1–80](https://github.com/odyn1982/ADB-MONITOR/blob/9dbd8e7193caa65617eba9731f0fb7702f396a38/tests/AdbMonitor.Tests.ps1#L1-L80) — wczytywanie funkcji przez AST
- Katalog `tests/` — trzy pliki, 56 testów

**Opis problemu**

Testy wyciągają pojedyncze funkcje przez AST. To dobry sposób na funkcje czyste, ale nie wykrywa skutków połączenia timerów, okien i ADB. PSScriptAnalyzer blokuje tylko poziom Error, nie obejmuje PowerShella wewnątrz plików `.bat`, a moduły są pobierane bez stałej wersji.

**Dowód**

- CI dla `3460cb4` (kod wersji 2.8.0): [sukces](https://github.com/odyn1982/ADB-MONITOR/actions/runs/49815251081), mimo TECH-001 i TECH-002.
- Mój przebieg Pester pod Wine: 54 z 56 zaliczone; dwa niepowodzenia wynikają ze środowiska (brak `System.Web.Extensions` w .NET 8 i brak `powershell.exe`).
- PSScriptAnalyzer: 0 błędów, 56 pustych bloków `catch`.

**Przyczyna źródłowa**

Brak atrapy ADB, która pozwoliłaby uruchomić całość bez telefonu.

**Wpływ na użytkownika**

Usterki widoczne od razu po starcie trafiają do wydania.

**Rekomendowana poprawka**

Dodać do `tests/` małą atrapę `adb.exe` budowaną w CI z C# i test uruchomieniowy: start aplikacji na 60 s, brak nieoczekiwanych okien, poprawne wyjście. Przypiąć wersje modułów. Ustawić listę dozwolonych ostrzeżeń zamiast pomijania całego poziomu.

**Przykład implementacji**

```yaml
- name: Smoke test (fake adb)
  shell: powershell
  run: .\tests\Smoke.ps1 -Seconds 60 -AdbDelayMs 1000   # kończy się błędem, gdy proces pokaże okno
- name: Modules
  shell: powershell
  run: Install-Module Pester -RequiredVersion 5.7.1 -Force -SkipPublisherCheck -Scope CurrentUser
```

**Kryteria akceptacji**

- Test uruchomieniowy nie przechodzi na kodzie 2.8.0 i przechodzi po TECH-001.
- CI trwa najwyżej 2 minuty dłużej.

**Test regresji:** Uruchomić nowy krok CI na commicie `3460cb4` i sprawdzić, że wykrywa okno.

**Szacowany nakład pracy:** M · **Ryzyko wdrożenia:** Niskie · **Zależności:** TECH-001

---

<a id="tech-011"></a>

### [TECH-011] Cały program w jednym pliku i współdzielonym stanie

**Priorytet:** 🟠 Ważne · **Obszar:** Tech · **Status dowodu:** Potwierdzone

**Lokalizacja:**

- [adb_monitor.ps1 (cały plik)](https://github.com/odyn1982/ADB-MONITOR/blob/9dbd8e7193caa65617eba9731f0fb7702f396a38/adb_monitor.ps1#L1-L8547)
- [adb_monitor.ps1:8040–8274](https://github.com/odyn1982/ADB-MONITOR/blob/9dbd8e7193caa65617eba9731f0fb7702f396a38/adb_monitor.ps1#L8040-L8274) — `Update-AdbStatus`, 235 linii
- [adb_monitor.ps1:4540–4856](https://github.com/odyn1982/ADB-MONITOR/blob/9dbd8e7193caa65617eba9731f0fb7702f396a38/adb_monitor.ps1#L4540-L4856) — `Show-AppManagerDialog`, 317 linii
- [adb_monitor.ps1:4978–5195](https://github.com/odyn1982/ADB-MONITOR/blob/9dbd8e7193caa65617eba9731f0fb7702f396a38/adb_monitor.ps1#L4978-L5195) — `Invoke-SelfUpdate`, 218 linii

**Opis problemu**

Tłumaczenia, ADB, bateria, okna, aktualizacja i integracje dzielą jeden zakres zmiennych. Błąd z TECH-001 pokazuje skutek: zmiana w `Invoke-Adb` zmieniła zachowanie kilkudziesięciu wywołań naraz. Są też ślady pospiesznych zmian: złe wcięcia, 2 nieużywane funkcje (`Add-MenuSeparatorAfter`, `Get-ToolVersionLine`) i 7 nieużywanych tekstów.

**Dowód**

Pomiar z AST: 190 funkcji, 139 różnych `$script:`, 15 formularzy, 56 pustych `catch`. Przykład wcięć:

```powershell
    try {
    Check-BackgroundLogs                                   # 8047
        $output = if ($null -ne $snapshot) { ...            # 8048
```

**Przyczyna źródłowa**

Plik rósł razem z funkcjami, a jednoplikowa dystrybucja była wygodna.

**Wpływ na użytkownika**

Każda zmiana grozi regresją w odległym miejscu.

**Rekomendowana poprawka**

Dzielić stopniowo: źródła w `src/`, a do wydania nadal jeden plik składany skryptem budującym. Kolejność: teksty, funkcje czyste, ADB, bateria, okna. Szczegóły w sekcji 3.

**Przykład implementacji**

```powershell
# build/Merge-Source.ps1 - wynik jest zwykłym adb_monitor.ps1, więc instalator i aktualizacja bez zmian
$parts = 'Bootstrap','Strings','Core.Config','Core.Adb','Core.Jobs','Battery','Updates','UI.Theme','UI.Dialogs','UI.Tray','Main'
$text = foreach ($p in $parts) { [IO.File]::ReadAllText("$PSScriptRoot\..\src\$p.ps1") }
[IO.File]::WriteAllText($Output, ($text -join "`r`n"), (New-Object Text.UTF8Encoding($true)))
```

**Kryteria akceptacji**

- Po złożeniu plik przechodzi wszystkie dotychczasowe testy.
- Żadna nowa funkcja nie przekracza 80 linii.
- Testy ładują moduł bez wycinania funkcji przez AST.

**Test regresji:** Porównać AST pliku przed podziałem i po złożeniu: ten sam zbiór funkcji i tekstów.

**Szacowany nakład pracy:** XL · **Ryzyko wdrożenia:** Średnie · **Zależności:** TECH-010

---

<a id="ux-004"></a>

### [UX-004] Obsługa z klawiatury i czytnika ekranu jest szczątkowa

**Priorytet:** 🟠 Ważne · **Obszar:** UI/UX · **Status dowodu:** Potwierdzone

**Lokalizacja:**

- [adb_monitor.ps1:7504–7645](https://github.com/odyn1982/ADB-MONITOR/blob/9dbd8e7193caa65617eba9731f0fb7702f396a38/adb_monitor.ps1#L7504-L7645) — pola bez `AccessibleName`
- [adb_monitor.ps1:1866–1869](https://github.com/odyn1982/ADB-MONITOR/blob/9dbd8e7193caa65617eba9731f0fb7702f396a38/adb_monitor.ps1#L1866-L1869) — cztery ikony stanu
- [adb_monitor.ps1:6196](https://github.com/odyn1982/ADB-MONITOR/blob/9dbd8e7193caa65617eba9731f0fb7702f396a38/adb_monitor.ps1#L6196) — jedyna obsługa wysokiego kontrastu

**Opis problemu**

Pola tekstowe mają obok etykiety, ale kolejność dodawania nie zawsze łączy je dla czytnika ekranu. Okna z listami nie mają przycisku domyślnego. Nigdzie nie ustawiono `TabIndex`, więc o kolejności decyduje kolejność dodania kontrolek. Stan w zasobniku rozróżnia głównie kolor; kształt symbolu jest mały.

**Dowód**

AST: `AccessibleName` występuje tylko w `Show-AppManagerDialog` i `Show-JobsDialog`; `TabIndex` — 0 użyć; skrót z `&` ma 1 tekst w języku polskim. Test z czytnikiem ekranu nie był wykonany.

**Przyczyna źródłowa**

Brak wymagań dostępności przy tworzeniu okien.

**Wpływ na użytkownika**

Osoby korzystające z czytnika, klawiatury lub nierozróżniające barw.

**Rekomendowana poprawka**

Nadawać nazwy w fabryce kontrolek, dodać skróty literowe do głównych przycisków, zróżnicować kształt ikon (znak ✓, !, ×, kłódka) i zawsze podawać stan słowem w dymku ikony.

**Przykład implementacji**

```powershell
$tbHost.AccessibleName = T 'PlugLblHost'
$btnSave.Text = '&Zapisz'          # EN: '&Save'
```

**Kryteria akceptacji**

- Każde okno da się obsłużyć bez myszy.
- Accessibility Insights nie zgłasza pól bez nazwy.
- Cztery stany ikony można rozróżnić w skali szarości.

**Test regresji:** Accessibility Insights for Windows na wszystkich oknach; test w skali szarości.

**Szacowany nakład pracy:** M · **Ryzyko wdrożenia:** Niskie · **Zależności:** UX-008

---

<a id="tech-012"></a>

### [TECH-012] Cotygodniowe porządki kasują starsze wydania

**Priorytet:** 🟠 Ważne · **Obszar:** Tech · **Status dowodu:** Potwierdzone

**Lokalizacja:**

- [.github/workflows/weekly-cleanup.yml:1–137](https://github.com/odyn1982/ADB-MONITOR/blob/9dbd8e7193caa65617eba9731f0fb7702f396a38/.github/workflows/weekly-cleanup.yml#L1-L137)

**Opis problemu**

Zadanie działa co tydzień z prawem zapisu do treści repozytorium. Użytkownik, któremu nowa wersja zaszkodzi, może nie mieć już skąd pobrać poprzedniej. Znika też ślad po nieudanych testach. Dziś są dokładnie trzy wydania (2.6.1, 2.7.0, 2.8.0), więc następne usunie 2.6.1.

**Dowód**

```yaml
permissions:
  actions: write
  contents: write
```

```python
if rank >= 7: old_runs.add(item["id"])
elif item["conclusion"] == "failure": failed_recent.add(item["id"])
...
return old_runs, failed_recent, {i["id"] for i in published[3:]}
```

Skrypt zostawia więc 7 ostatnich przebiegów każdego workflow bez nieudanych oraz 3 wydania. Zadanie uruchomiło się 17 i 20 grudnia 2026 z wynikiem „success”.

**Przyczyna źródłowa**

Porządkowanie bez rozróżnienia między danymi tymczasowymi a opublikowanymi.

**Wpływ na użytkownika**

Brak starszych wersji do powrotu i historii błędów.

**Rekomendowana poprawka**

Usunąć kasowanie wydań i prawo `contents: write`. Przebiegi CI usuwać po 90 dniach, bez względu na wynik.

**Przykład implementacji**

```yaml
permissions:
  actions: write     # contents: write nie jest już potrzebne
```

**Kryteria akceptacji**

- Po publikacji 2.9.0 wydanie 2.6.1 nadal istnieje.
- Workflow nie ma prawa zapisu do treści repozytorium.

**Test regresji:** Uruchomić skrypt porządkujący z atrapą API i sprawdzić, że nie wysyła `DELETE` na `/releases/`.

**Szacowany nakład pracy:** XS · **Ryzyko wdrożenia:** Niskie · **Zależności:** Decyzja właściciela, czy stare wydania mają znikać

---

<a id="tech-015"></a>

### [TECH-015] Tekst z „{0}” trafia na ekran, gdy wartość to 0

**Priorytet:** 🟢 Usprawnienia · **Obszar:** Tech · **Status dowodu:** Potwierdzone

**Lokalizacja:**

- [adb_monitor.ps1:1494–1503](https://github.com/odyn1982/ADB-MONITOR/blob/9dbd8e7193caa65617eba9731f0fb7702f396a38/adb_monitor.ps1#L1494-L1503) — `T`
- [adb_monitor.ps1:4684](https://github.com/odyn1982/ADB-MONITOR/blob/9dbd8e7193caa65617eba9731f0fb7702f396a38/adb_monitor.ps1#L4684) — licznik pakietów

**Opis problemu**

Funkcja `T` sprawdza argumenty jako wartość logiczną. W PowerShell jednoelementowa tablica z zerem lub pustym tekstem jest fałszem, więc formatowanie jest pomijane.

**Dowód**

```powershell
if ($fmtArgs -and $fmtArgs.Count -gt 0) {
```

Widoczne na wyrenderowanym oknie PL i EN. Wynik funkcji: `T 'AppMgrCountFmt' @(5)` → „Znaleziono pakietów: 5”, a `@(0)` → „Znaleziono pakietów: {0}”.

**Przyczyna źródłowa**

Reguła konwersji jednoelementowej tablicy na wartość logiczną.

**Wpływ na użytkownika**

Widoczne przy każdym filtrze bez wyników.

**Rekomendowana poprawka**

Porównać z `$null`.

**Przykład implementacji**

```diff
-function T([string]$key, [object[]]$fmtArgs = @()) {
+function T([string]$key, [object[]]$fmtArgs = $null) {
...
-    if ($fmtArgs -and $fmtArgs.Count -gt 0) {
+    if ($null -ne $fmtArgs -and $fmtArgs.Count -gt 0) {
```

**Kryteria akceptacji**

- Zero i pusty tekst są wstawiane poprawnie w obu językach.

**Test regresji:** Test Pester z sekcji 5.2.

**Szacowany nakład pracy:** XS · **Ryzyko wdrożenia:** Niskie · **Zależności:** Brak

---

<a id="ux-005"></a>

### [UX-005] Angielskie napisy gubią znak „&”

**Priorytet:** 🟢 Usprawnienia · **Obszar:** UI/UX · **Status dowodu:** Potwierdzone

**Lokalizacja:**

- [adb_monitor.ps1:942–943](https://github.com/odyn1982/ADB-MONITOR/blob/9dbd8e7193caa65617eba9731f0fb7702f396a38/adb_monitor.ps1#L942-L943)
- [adb_monitor.ps1:952](https://github.com/odyn1982/ADB-MONITOR/blob/9dbd8e7193caa65617eba9731f0fb7702f396a38/adb_monitor.ps1#L952), [adb_monitor.ps1:955](https://github.com/odyn1982/ADB-MONITOR/blob/9dbd8e7193caa65617eba9731f0fb7702f396a38/adb_monitor.ps1#L955)
- [adb_monitor.ps1:983–986](https://github.com/odyn1982/ADB-MONITOR/blob/9dbd8e7193caa65617eba9731f0fb7702f396a38/adb_monitor.ps1#L983-L986) — okno parowania

**Opis problemu**

Pojedynczy `&` w tekście kontrolki lub menu oznacza skrót klawiaturowy. Dotyczy co najmniej 7 widocznych napisów, m.in. „Battery & Charging” i „Pairing IP & port”.

**Dowód**

Widoczne na wyrenderowanym oknie parowania i menu w języku angielskim: „Battery _Charging”, „Pairing IP _port”, „Pair _Connect”.

**Przyczyna źródłowa**

Tekst zwykły i tekst ze skrótem korzystają z tego samego słownika.

**Wpływ na użytkownika**

Wyraźnie widoczna usterka w wersji EN.

**Rekomendowana poprawka**

Podwoić znak w tekstach trafiających do przycisków, etykiet i menu albo zastąpić słowem „and”. Tytuły dymków i okien zostawić bez zmian.

**Przykład implementacji**

```diff
-        MenuBattery              = "Battery & Charging"
+        MenuBattery              = "Battery && Charging"
-        PairBtnPair              = "Pair & Connect"
+        PairBtnPair              = "Pair && Connect"
```

**Kryteria akceptacji**

- Menu i okno parowania w EN pokazują „&”.
- Test wykrywa pojedyncze `&` ze spacją w tekstach `Menu*`, `*Btn*`, `*Lbl*`.

**Test regresji:** Pester: `Menu*`/`*Btn*`/`*Lbl*` nie pasują do `(?<!&)&(?=\s)`.

**Szacowany nakład pracy:** XS · **Ryzyko wdrożenia:** Niskie · **Zależności:** Brak

---

<a id="ux-009"></a>

### [UX-009] Błąd w oknie gniazdka kasuje wpisane dane

**Priorytet:** 🟢 Usprawnienia · **Obszar:** UI/UX · **Status dowodu:** Potwierdzone

**Lokalizacja:**

- [adb_monitor.ps1:7607–7632](https://github.com/odyn1982/ADB-MONITOR/blob/9dbd8e7193caa65617eba9731f0fb7702f396a38/adb_monitor.ps1#L7607-L7632) — `Show-SmartPlugDialog`

**Opis problemu**

Przycisk „Zapisz” ma `DialogResult = OK`, więc okno zamyka się od razu. Dopiero potem kod sprawdza adres i token, pokazuje błąd i kończy funkcję.

**Dowód**

```powershell
$btnSave.DialogResult = [System.Windows.Forms.DialogResult]::OK      # 7611
$res = Invoke-WithPausedTimer { $form.ShowDialog() }                 # 7622
if (... -not (Get-SmartPlugRequest ...)) { MessageBox ...; return }  # 7625
```

**Przyczyna źródłowa**

Walidacja po zamknięciu zamiast przed.

**Wpływ na użytkownika**

Szczególnie dotkliwe przy długim tokenie Home Assistant.

**Rekomendowana poprawka**

Usunąć `DialogResult` z przycisku, sprawdzać w obsłudze kliknięcia i pokazać błąd przy polu.

**Przykład implementacji**

Przebudowany i uruchomiony formularz: sekcja 7.7. Po błędnym zapisie okno zostaje otwarte z komunikatem pod polem.

**Kryteria akceptacji**

- Błędny adres nie zamyka okna.
- Komunikat wskazuje pole i przykład poprawnej wartości.

**Test regresji:** Test okna z niepoprawnym adresem, jak w sekcji 7.7.

**Szacowany nakład pracy:** S · **Ryzyko wdrożenia:** Niskie · **Zależności:** Brak

---

<a id="ux-007"></a>

### [UX-007] Dymek ikony ucina najważniejszą informację

**Priorytet:** 🟢 Usprawnienia · **Obszar:** UI/UX · **Status dowodu:** Potwierdzone

**Lokalizacja:**

- [adb_monitor.ps1:3661–3664](https://github.com/odyn1982/ADB-MONITOR/blob/9dbd8e7193caa65617eba9731f0fb7702f396a38/adb_monitor.ps1#L3661-L3664) — `Set-TrayText`
- [adb_monitor.ps1:8183](https://github.com/odyn1982/ADB-MONITOR/blob/9dbd8e7193caa65617eba9731f0fb7702f396a38/adb_monitor.ps1#L8183) — treść dymku

**Opis problemu**

Tekst zaczyna się od rodzaju połączenia i numeru seryjnego, a limit wynosi 63 znaki. Przy adresie IP znika czas ładowania, a przy nazwie mDNS także bateria. Pojedyncze kliknięcie lewym przyciskiem nie ma reakcji, choć w Windows zwykle otwiera okno programu.

**Dowód**

```text
ADB [Wi-Fi]: 192.168.100.120:5555 SM-S918B | 64% 6.2W 1.50A ...
ADB [USB]: adb-R58M123ABCD-x1Y2z3._adb-tls-connect._tcp SM-S...
```

**Przyczyna źródłowa**

Treść dymku skopiowana ze statusu dla zaawansowanych.

**Wpływ na użytkownika**

Słaba czytelność przy Wi-Fi.

**Rekomendowana poprawka**

Kolejność: model, bateria, moc, połączenie. Numer zostawić w panelu. Lewy klik otwiera panel urządzenia, a do jego powstania — menu.

**Przykład implementacji**

```powershell
Set-TrayText "$($script:ActiveModel) | $($batInfo.ShortText) | $connType"   # „SM S918B | 64% 6.2W (1h 12m) | Wi-Fi”
```

**Kryteria akceptacji**

- Bateria jest widoczna dla USB, IP i mDNS.
- Lewy klik wywołuje reakcję w ciągu 200 ms.

**Test regresji:** Pester: długość i kolejność dla trzech rodzajów numerów.

**Szacowany nakład pracy:** XS · **Ryzyko wdrożenia:** Niskie · **Zależności:** Brak

---

<a id="ux-006"></a>

### [UX-006] Działania ryzykowne wyglądają tak samo jak bezpieczne

**Priorytet:** 🟢 Usprawnienia · **Obszar:** UI/UX · **Status dowodu:** Potwierdzone

**Lokalizacja:**

- [adb_monitor.ps1:4540–4690](https://github.com/odyn1982/ADB-MONITOR/blob/9dbd8e7193caa65617eba9731f0fb7702f396a38/adb_monitor.ps1#L4540-L4690) — przyciski `Show-AppManagerDialog`

**Opis problemu**

„Wyczyść dane” i „Odinstaluj” stoją w jednym rzędzie z „Zamknij”, w tym samym stylu i rozmiarze. Pytania z domyślnym „Nie” i blokada pakietów krytycznych skutecznie ograniczają skutek, dlatego to usprawnienie, a nie błąd ważny. Nazwy mieszają język: „Force-Stop”, „Wyłącz (Debloat)”, „Odinstaluj (user 0)”.

**Dowód**

Zrzut PL i EN wyrenderowanego okna: dwa rzędy, 6 i 5 przycisków, bez wyróżnienia.

**Przyczyna źródłowa**

Kolejne przyciski dokładano do jednego kontenera.

**Wpływ na użytkownika**

Dłuższe czytanie i większa szansa pomyłki.

**Rekomendowana poprawka**

Podział na „Informacje”, „Stan aplikacji” i „Ryzykowne”; ostatnia grupa z czerwonym obramowaniem i odstępem. Zamknięcie osobno, w prawym dolnym rogu.

**Przykład implementacji**

Makieta menedżera aplikacji: sekcja 7.5.

**Kryteria akceptacji**

- Przyciski ryzykowne są w osobnej grupie i nie sąsiadują z „Zamknij”.
- Nazwy PL nie zawierają angielskich poleceń.

**Test regresji:** Zrzut PL i EN; przegląd z listą nazw.

**Szacowany nakład pracy:** S · **Ryzyko wdrożenia:** Niskie · **Zależności:** UX-008

---

<a id="ux-008"></a>

### [UX-008] Brak wspólnego stylu okien

**Priorytet:** 🟢 Usprawnienia · **Obszar:** UI/UX · **Status dowodu:** Potwierdzone

**Lokalizacja:**

- [adb_monitor.ps1:3148–3264](https://github.com/odyn1982/ADB-MONITOR/blob/9dbd8e7193caa65617eba9731f0fb7702f396a38/adb_monitor.ps1#L3148-L3264) — `Show-FeatureCompatibilityDialog`
- [adb_monitor.ps1:6614–6652](https://github.com/odyn1982/ADB-MONITOR/blob/9dbd8e7193caa65617eba9731f0fb7702f396a38/adb_monitor.ps1#L6614-L6652) — `Show-TextReportDialog`
- [adb_monitor.ps1:7943–8011](https://github.com/odyn1982/ADB-MONITOR/blob/9dbd8e7193caa65617eba9731f0fb7702f396a38/adb_monitor.ps1#L7943-L8011) — `Show-JobsDialog`

**Opis problemu**

Okna różnią się wielkością czcionki, wysokością przycisków i odstępami. 11 z 15 ma `TopMost`, więc zasłaniają inne programy, a okna z raportami otwierają się z całym tekstem zaznaczonym na niebiesko. Panel zadań to dwie listy bez nagłówków, pusta historia nie ma opisu. Zielony akcent istnieje tylko w instalatorze.

**Dowód**

Zrzuty okien informacji, zgodności i raportu: cały tekst zaznaczony po otwarciu. W WinForms pole tekstowe zaznacza zawartość przy pierwszym fokusie, jeśli kod nie ustawi zaznaczenia.

**Przyczyna źródłowa**

Brak wspólnych funkcji tworzących kontrolki.

**Wpływ na użytkownika**

Wrażenie zbioru narzędzi, nie jednego programu.

**Rekomendowana poprawka**

Wprowadzić `UI.Theme` (sekcja 7.7). `TopMost` zostawić tylko oknu upuszczania plików. W raportach ustawić `Select(0,0)`.

**Przykład implementacji**

```powershell
$form.Add_Shown({ $tb.Select(0, 0); [void]$btnClose.Focus() })
```

**Kryteria akceptacji**

- Wszystkie okna powstają przez `New-AppForm`.
- Raport otwiera się bez zaznaczenia, od pierwszej linii.

**Test regresji:** Pester: liczba `New-Object System.Windows.Forms.Form` poza fabryką wynosi 0.

**Szacowany nakład pracy:** M · **Ryzyko wdrożenia:** Niskie · **Zależności:** Brak

---

<a id="ux-010"></a>

### [UX-010] Instalator pokazuje wszystko naraz i nie pamięta wyborów

**Priorytet:** 🟢 Usprawnienia · **Obszar:** UI/UX · **Status dowodu:** Potwierdzone

**Lokalizacja:**

- [Install_ADB_Monitor.bat:771–792](https://github.com/odyn1982/ADB-MONITOR/blob/9dbd8e7193caa65617eba9731f0fb7702f396a38/Install_ADB_Monitor.bat#L771-L792)

**Opis problemu**

Okno 620×721 ma folder, sześć narzędzi, cztery opcje i postęp. Przy wysokości 768 i skali 125% musi się przewijać. Pola skrótów i autostartu są zawsze zaznaczone, więc aktualizacja przywraca skróty, które użytkownik usunął.

**Dowód**

```powershell
$chkDesktop.Checked = $true
$chkAutostart.Checked = $true
```

Wygląd oceniony na zrzucie PL z dokumentacji projektu; wersji EN nie oglądałem.

**Przyczyna źródłowa**

Jedno okno dla nowej instalacji i aktualizacji.

**Wpływ na użytkownika**

Onieśmiela nowych, irytuje aktualizujących.

**Rekomendowana poprawka**

Domyślnie folder, opcje i „Zainstaluj”; narzędzia w zwiniętej sekcji „Narzędzia (opcjonalnie)”. Przy wykrytej instalacji odczytać istniejące skróty.

**Przykład implementacji**

```powershell
$isUpgrade = Test-Path -LiteralPath (Join-Path $installDir 'adb_monitor.ps1')
$chkAutostart.Checked = (-not $isUpgrade) -or (Test-Path -LiteralPath (Join-Path ([Environment]::GetFolderPath('Startup')) 'ADB Monitor.lnk'))
```

**Kryteria akceptacji**

- Aktualizacja nie dodaje skrótu, którego nie było.
- Podstawowa instalacja mieści się bez przewijania na 1366×768 przy 125%.

**Test regresji:** Aktualizacja na profilu bez autostartu.

**Szacowany nakład pracy:** M · **Ryzyko wdrożenia:** Niskie · **Zależności:** TECH-007

---

<a id="product-008"></a>

### [PRODUCT-008] Program nie informuje sam o nowej wersji

**Priorytet:** 🟢 Usprawnienia · **Obszar:** Product · **Status dowodu:** Potwierdzone

**Lokalizacja:**

- [adb_monitor.ps1:5204–5210](https://github.com/odyn1982/ADB-MONITOR/blob/9dbd8e7193caa65617eba9731f0fb7702f396a38/adb_monitor.ps1#L5204-L5210) — `Check-GitHubUpdates`
- Menu: Ustawienia ▸ Sprawdź aktualizacje

**Opis problemu**

Nie ma okresowego sprawdzenia ani zapytania o zgodę na nie. Po naprawie TECH-001 i TECH-002 użytkownicy 2.8.0 nie dowiedzą się o wydaniu.

**Dowód**

Funkcja jest wywoływana tylko z obsługi kliknięcia w menu.

**Przyczyna źródłowa**

Świadome ograniczenie ruchu sieciowego lub brak funkcji.

**Wpływ na użytkownika**

Użytkownik zostaje na wersji z usterkami.

**Rekomendowana poprawka**

Pytanie przy pierwszym uruchomieniu, potem najwyżej jedno zapytanie na 7 dni i jeden dymek bez okna. Pobieranie nadal tylko po zgodzie.

**Przykład implementacji**

```powershell
if ($script:AutoCheckUpdates -and ((Get-Date) - $script:LastUpdateCheck).TotalDays -ge 7) { Start-UpdateCheck -Silent }
```

**Kryteria akceptacji**

- Bez zgody program nie łączy się z GitHubem.
- Brak sieci nie daje komunikatu.

**Test regresji:** Atrapa odpowiedzi API: nowsza, ta sama, błąd.

**Szacowany nakład pracy:** S · **Ryzyko wdrożenia:** Niskie · **Zależności:** TECH-013

---

<a id="product-007"></a>

### [PRODUCT-007] Raport diagnostyczny nie pomaga znaleźć przyczyny

**Priorytet:** 🟢 Usprawnienia · **Obszar:** Product · **Status dowodu:** Potwierdzone

**Lokalizacja:**

- [adb_monitor.ps1:5927–5949](https://github.com/odyn1982/ADB-MONITOR/blob/9dbd8e7193caa65617eba9731f0fb7702f396a38/adb_monitor.ps1#L5927-L5949) — `Get-ShareableDiagnostics`

**Opis problemu**

Lista dozwolonych pól dobrze chroni prywatność, ale jest zbyt krótka. Brakuje stanu ADB, ostatnich błędów, uprawnienia zapisu do folderu, ustawień funkcji i skali ekranu.

**Dowód**

Wynik funkcji w środowisku testowym:

```text
ADB Monitor 2.8.0
OS 10.0.19043.0 / PS 7.4.6
Portable= Language=PL
Adb = unknown
Scrcpy = unknown
...
```

**Przyczyna źródłowa**

Ostrożne ograniczenie zakresu po poprzednim audycie.

**Wpływ na użytkownika**

Zgłoszenie błędu wymaga dodatkowych pytań.

**Rekomendowana poprawka**

Dodać pola bez danych osobowych: stan ostatniego odczytu, kody ostatnich 10 błędów bez treści, DPI, możliwość zapisu, wersję Androida i producenta. Numery seryjne i adresy nadal pomijać.

**Przykład implementacji**

```powershell
[void]$sb.AppendLine("AdbState=$($script:LastState) FailCount=$($script:AdbFailCount) Tracker=$([bool]$script:TrackerProc)")
[void]$sb.AppendLine("Writable=$(Test-FolderWritable $PSScriptRoot) Limit=$($script:ChargeLimit) Plug=$($script:PlugType)")
if ($script:DeviceCaps) { [void]$sb.AppendLine("Device: Android $($script:DeviceCaps.Release), $($script:DeviceCaps.Manufacturer)") }
```

`Test-FolderWritable` i `AdbFailCount` to nowe elementy; drugi powstaje w TECH-004.

**Kryteria akceptacji**

- Raport nie zawiera numeru seryjnego, IP ani nazwy użytkownika Windows.
- Na podstawie raportu da się odróżnić TECH-004 „brak pliku” od „timeout”.

**Test regresji:** Rozszerzyć istniejący test „exports a diagnostics allowlist”.

**Szacowany nakład pracy:** S · **Ryzyko wdrożenia:** Niskie · **Zależności:** TECH-004

---

<a id="tech-017"></a>

### [TECH-017] Nieudana aktualizacja może zakończyć się ciszą

**Priorytet:** 🟢 Usprawnienia · **Obszar:** Tech · **Status dowodu:** Potwierdzone

**Lokalizacja:**

- [adb_monitor.ps1:5099–5112](https://github.com/odyn1982/ADB-MONITOR/blob/9dbd8e7193caa65617eba9731f0fb7702f396a38/adb_monitor.ps1#L5099-L5112) — skrypt pomocniczy w `Invoke-SelfUpdate`

**Opis problemu**

Kontrola zamknięcia starego procesu stoi przed blokiem z komunikatem i wycofaniem zmian. Pliki pozostają nienaruszone, ale ukryty proces kończy się bez śladu dla użytkownika.

**Dowód**

```powershell
if ($parent -and -not $parent.WaitForExit(30000)) { throw 'The old instance is still running.' }   # 5104
```

**Przyczyna źródłowa**

Kolejność instrukcji w skrypcie pomocniczym.

**Wpływ na użytkownika**

Użytkownik nie wie, że aktualizacja się nie odbyła.

**Rekomendowana poprawka**

Przenieść warunek do bloku `try`, a w `catch` zapisać log i pokazać komunikat.

**Przykład implementacji**

```powershell
try {
    if ($parent -and -not $parent.WaitForExit(30000)) { throw 'The old instance is still running.' }
    # ... dotychczasowa podmiana plików ...
} catch {
    Add-Type -AssemblyName System.Windows.Forms
    [void][Windows.Forms.MessageBox]::Show("Aktualizacja nie została wykonana. Dotychczasowa wersja jest nienaruszona.`r`n$($_.Exception.Message)", 'ADB Monitor')
}
```

**Kryteria akceptacji**

- Przy zablokowanym starym procesie pojawia się komunikat, a pliki są bez zmian.

**Test regresji:** Uruchomić pomocnika z PID procesu, który nie kończy się przez 30 s (limit skrócony parametrem w teście).

**Szacowany nakład pracy:** XS · **Ryzyko wdrożenia:** Niskie · **Zależności:** Brak

---

<a id="tech-016"></a>

### [TECH-016] Ustawienia zapisywane obok programu

**Priorytet:** 🟢 Usprawnienia · **Obszar:** Tech · **Status dowodu:** Potwierdzone

**Lokalizacja:**

- [adb_monitor.ps1:25–29](https://github.com/odyn1982/ADB-MONITOR/blob/9dbd8e7193caa65617eba9731f0fb7702f396a38/adb_monitor.ps1#L25-L29)
- [adb_monitor.ps1:98–100](https://github.com/odyn1982/ADB-MONITOR/blob/9dbd8e7193caa65617eba9731f0fb7702f396a38/adb_monitor.ps1#L98-L100)
- [adb_monitor.ps1:1595–1596](https://github.com/odyn1982/ADB-MONITOR/blob/9dbd8e7193caa65617eba9731f0fb7702f396a38/adb_monitor.ps1#L1595-L1596) — `catch {}` w `Load-MonitorConfig`

**Opis problemu**

Konfiguracja, ścieżki i `charging-recovery.json` powstają w folderze skryptu. Dla wersji przenośnej to zaleta. Gdy zapis jest niemożliwy, okno „Zmiany dotyczą tej sesji” pojawia się po każdej zmianie, choć `Get-AppDataDir` już umie znaleźć zapasowe miejsce dla logów. Uszkodzony plik ustawień jest pomijany bez informacji.

**Dowód**

```powershell
$script:MonitorConfigFile = Join-Path $PSScriptRoot "adb_monitor_config.txt"
```

**Przyczyna źródłowa**

Jedna reguła ścieżek dla wersji instalowanej i przenośnej.

**Wpływ na użytkownika**

Instalacja przenośna w chronionym folderze.

**Rekomendowana poprawka**

Wersja instalowana: `%LOCALAPPDATA%\ADB Monitor`, z jednorazowym przeniesieniem istniejących plików. Wersja przenośna: jak dziś, a przy braku zapisu jeden komunikat na uruchomienie.

**Przykład implementacji**

```powershell
$script:SettingsDir = if ($script:IsPortable) { $PSScriptRoot } else { Get-AppDataDir }
$script:MonitorConfigFile = Join-Path $script:SettingsDir 'adb_monitor_config.txt'
```

**Kryteria akceptacji**

- Ustawienia przeżywają restart przy programie w folderze tylko do odczytu.
- Aktualizacja z 2.8.0 zachowuje ustawienia.

**Test regresji:** Start z folderu tylko do odczytu na maszynie wirtualnej; migracja pliku z 2.8.0.

**Szacowany nakład pracy:** S · **Ryzyko wdrożenia:** Średnie · **Zależności:** Deinstalator musi znać nowe miejsce

---

<a id="tech-018"></a>

### [TECH-018] Źródło aktualizacji można zmienić bez ostrzeżenia

**Priorytet:** 🟢 Usprawnienia · **Obszar:** Tech · **Status dowodu:** Potwierdzone

**Lokalizacja:**

- [adb_monitor.ps1:4897–4913](https://github.com/odyn1982/ADB-MONITOR/blob/9dbd8e7193caa65617eba9731f0fb7702f396a38/adb_monitor.ps1#L4897-L4913) — `Edit-GitHubRepo`
- [adb_monitor.ps1:7663–7680](https://github.com/odyn1982/ADB-MONITOR/blob/9dbd8e7193caa65617eba9731f0fb7702f396a38/adb_monitor.ps1#L7663-L7680) — `Get-ReleaseAssetSha256`
- [adb_monitor.ps1:7159–7188](https://github.com/odyn1982/ADB-MONITOR/blob/9dbd8e7193caa65617eba9731f0fb7702f396a38/adb_monitor.ps1#L7159-L7188) — `Update-UadList`

**Opis problemu**

SHA-256 wykrywa uszkodzony plik, ale nie dowodzi, kto go wydał, bo sumę publikuje ten sam autor wydania. Kod dobrze kontroluje ciągłość podpisu, jednak skrypty nie są podpisane. Zmiana repozytorium w Ustawieniach nie informuje, że stamtąd będzie pobierany i uruchamiany program. Lista UAD, używana do oceny ryzyka pakietów, jest sprawdzana tylko pod kątem liczby wpisów.

**Dowód**

Przegląd kodu; w repozytorium i paczce brak podpisu Authenticode. Suma opublikowanego ZIP 2.8.0 zgadza się z plikiem `.sha256`, a 11 z 12 plików jest identycznych z repozytorium. Dwunasty to budowany w CI `ADB_Monitor.exe`.

**Przyczyna źródłowa**

Funkcja dla rozwidleń projektu udostępniona każdemu.

**Wpływ na użytkownika**

Ryzyko uruchomienia obcego kodu po pomyłce lub namowie.

**Rekomendowana poprawka**

Sprawdzać format `właściciel/repozytorium`. Przy wartości innej niż domyślna pokazać pytanie z domyślną odpowiedzią „Nie”. Podpis kodu rozważyć przy większej liczbie użytkowników.

**Przykład implementacji**

```powershell
if ($repo -notmatch '^[A-Za-z0-9-]{1,39}/[A-Za-z0-9._-]{1,100}$') { return (Show-RepoFormatError) }
if ($repo -ne $script:DefaultGitHubRepo -and -not (Confirm-SafeAction (T 'RepoChangeWarn' @($repo)))) { return $false }
```

**Kryteria akceptacji**

- Błędny format nie jest zapisywany.
- Zmiana na inne repozytorium wymaga świadomego „Tak”.

**Test regresji:** Testy wartości poprawnych i błędnych, bez sieci.

**Szacowany nakład pracy:** XS · **Ryzyko wdrożenia:** Niskie · **Zależności:** Brak

---

### 5.2. Testy — braki i przykłady

Wyciąganie funkcji przez AST jest rozsądne dla kodu w jednym pliku i dobrze sprawdza funkcje czyste. Nie pokazuje jednak, jak zachowują się razem timery, okna i ADB. Pokrycia procentowego nie podaję, bo nie było mierzone.

| Ryzyko | Brakujący test | Rodzaj | Wykryłby |
|---|---|---|---|
| Wysokie | Start aplikacji z wolną atrapą ADB, brak nieoczekiwanych okien | Uruchomieniowy | TECH-001 |
| Wysokie | Limit ładowania przy błędzie root i gniazdka | Jednostkowy z atrapami | TECH-002 |
| Wysokie | Tabela linii `adb devices -l`: USB, IP, mDNS, stany specjalne | Jednostkowy | TECH-003 |
| Wysokie | Brak pliku, jeden błąd i trzy timeouty ADB | Integracyjny | TECH-004 |
| Wysokie | Lista aplikacji przy nieudanym zapytaniu | Jednostkowy | TECH-005 |
| Wysokie | Instalacja, aktualizacja i usunięcie w tymczasowym profilu | Instalacyjny | TECH-007, TECH-014 |
| Średnie | Zamknięcie programu w trakcie każdego rodzaju zadania | Integracyjny | PRODUCT-002 |
| Średnie | Zmiana aktywnego telefonu w trakcie kopiowania (dwa telefony w atrapie) | Integracyjny | Ochrona istniejącego zabezpieczenia |
| Średnie | EXE przy polityce `Restricted` | Uruchomieniowy | TECH-008 |
| Średnie | Zrzuty okien PL i EN z kontrolą mieszczenia się tekstu | GUI | UX-002, UX-005 |
| Średnie | Zmiana języka w trakcie pracy, odczyt wszystkich pozycji menu | Lokalizacja | Napisy w starym języku |
| Niskie | 8 godzin z atrapą, licznik uchwytów i procesów co 5 minut | Długotrwały | Wycieki zasobów |
| Niskie | PSScriptAnalyzer dla kodu wewnątrz plików `.bat` | Statyczny | Błędy instalatora |

**Przykład 1. Limit ładowania.** Uruchomiony na obu wersjach: kod 2.8.0 — 0 z 2 zaliczone, po zmianie z TECH-002 — 2 z 2.

```powershell
BeforeAll {
    Add-Type -AssemblyName System.Windows.Forms
    $path = if ($env:ADBM_SCRIPT) { $env:ADBM_SCRIPT } else { Join-Path $PSScriptRoot '..\adb_monitor.ps1' }
    $ast = [Management.Automation.Language.Parser]::ParseFile($path, [ref]$null, [ref]$null)
    $fn = $ast.Find({ param($n) $n -is [Management.Automation.Language.FunctionDefinitionAst] -and $n.Name -eq 'Test-BatteryChargeLimit' }, $true)
    . ([scriptblock]::Create($fn.Extent.Text))
    # Atrapy: żadnego telefonu, sieci ani okien
    function T([string]$key, $fmtArgs) { $key }
    function Show-Balloon($title, $body, $icon) { $script:Shown += $title }
    function Set-ChargeRecovery($serial, $kind) { $script:Recovery[$serial] = @{ Serial = $serial; Kind = $kind }; $true }
    function Save-ChargeRecovery { $true }
    function Set-PhoneChargingState($serial, $enable) { @{ Success = $false; Reason = $script:CutReason } }
    function Invoke-SmartPlug($on) { @{ Ok = $false; Msg = 'timeout' } }
    function Invoke-ChargeLimitHook { $true }
}
Describe 'Limit ładowania: nieudane odcięcie nadal alarmuje' {
    BeforeEach {
        $script:Shown = @(); $script:Recovery = @{}; $script:ChargeLimit = 80; $script:ChargeLimitNotified = $false
        $script:ChargeLimitPopup = $false; $script:ChargeCutoffHook = ''; $script:PlugAutoOn = $true
        $script:DeviceCaps = @{ HasRoot = $true }; $script:CutReason = 'UNSUPPORTED'
        $script:itemBatResume = [pscustomobject]@{ Enabled = $false }
    }
    It 'root nie potrafi odciąć ładowania' {
        $script:AutoChargeCutoff = $true; $script:PlugType = 'None'
        Test-BatteryChargeLimit @{ Level = 80; IsCharging = $true; IsFull = $false } 'LAB1'
        $script:Shown | Should -Contain 'LimitReachedWarnTitle'
    }
    It 'gniazdko nie odpowiada' {
        $script:AutoChargeCutoff = $false; $script:PlugType = 'Shelly1'
        Test-BatteryChargeLimit @{ Level = 80; IsCharging = $true; IsFull = $false } 'LAB1'
        $script:Shown | Should -Contain 'LimitReachedWarnTitle'
    }
}
```

**Przykład 2. Rozpoznawanie telefonów i formatowanie tekstu.** 9 z 9 zaliczonych dla funkcji z TECH-003 i TECH-015.

```powershell
Describe 'T' {
    It 'formatuje także zero i pusty tekst' {
        T 'C' @(0)  | Should -Be 'Pakiety: 0'
        T 'C' @('') | Should -Be 'Pakiety: '
        T 'C'       | Should -Be 'Pakiety: {0}'
    }
}
Describe 'Linie adb devices -l' {
    It 'rozpoznaje <Line>' -TestCases @(
        @{ Line='R58M123ABCD device usb:1-1 model:SM_S918B'; Serial='R58M123ABCD'; State='device'; Transport='USB' }
        @{ Line='192.168.1.50:5555 device model:SM_S918B'; Serial='192.168.1.50:5555'; State='device'; Transport='Wi-Fi' }
        @{ Line='adb-R58M123ABCD-x1Y2z3 (2)._adb-tls-connect._tcp device model:SM_S918B'; Serial='adb-R58M123ABCD-x1Y2z3 (2)._adb-tls-connect._tcp'; State='device'; Transport='Wi-Fi' }
        @{ Line='R58M123ABCD sideload usb:1-1'; Serial='R58M123ABCD'; State='sideload'; Transport='USB' }
        @{ Line='R58M123ABCD no permissions; see [http://x] usb:1-1'; Serial='R58M123ABCD'; State='no permissions'; Transport='USB' }
    ) {
        param($Line, $Serial, $State, $Transport)
        $d = ConvertFrom-AdbDeviceLine $Line
        $d.Serial | Should -Be $Serial; $d.State | Should -Be $State; $d.Transport | Should -Be $Transport
    }
}
```

### 5.3. Pomiary wydajności

**Zmierzone w tym audycie** (Wine, atrapa ADB, jedna próba 50 s z jednym telefonem):

| Obserwacja | Wynik |
|---|---|
| Odstęp między `devices -l` po ustabilizowaniu `track-devices` | ok. 10 s |
| Liczba okien oczekiwania w 2.8.0 | 3 |
| Liczba okien oczekiwania po poprawce z TECH-001 (próba 44 s) | 1, tylko pierwszy odczyt możliwości telefonu |

Zużycia CPU, pamięci i uchwytów nie mierzyłem, bo wartości z Wine nie mówią nic o Windows. Poniżej jest **propozycja** pomiarów; budżety to cele do uzgodnienia, nie wyniki.

| Scenariusz | Jak powtórzyć | Proponowany budżet |
|---|---|---|
| Uruchomienie | 10 startów, czas do pierwszego statusu | mediana ≤ 3 s |
| 30 minut bez telefonu | Próbka co 60 s | CPU ≤ 0,5% jednego rdzenia, brak nowych procesów |
| 8 godzin z telefonem | Atrapa ADB, próbka co 5 min | Wzrost pamięci prywatnej ≤ 20 MB, uchwyty GDI/USER ±20 |
| 100 podłączeń i odłączeń | Podmiana pliku `devices.txt` atrapy | Po 60 s liczba procesów `adb` jak na początku |
| Trzy telefony naraz | Trzy numery w atrapie | Zmiana aktywnego ≤ 1 s, brak poleceń do niewłaściwego numeru |
| 50 otwarć każdego okna | Automatyczne otwieranie i zamykanie | Uchwyty GDI i USER wracają do ±5 |
| Lista 500 aplikacji | Atrapa z 500 pakietami | Wyświetlenie ≤ 1 s, filtrowanie ≤ 100 ms |
| Plik 4 GB | `adb push` na prawdziwym telefonie | Menu reaguje ≤ 200 ms, czas do +5% względem samego `adb` |
| Nagrywanie i podgląd logów razem | 3 minuty, prawdziwy telefon | Brak utraty nagrania, reakcja menu ≤ 200 ms |
| Uśpienie i wznowienie | 10 cykli na maszynie wirtualnej | Poprawny stan w ciągu 5 s, jeden `track-devices` |

```powershell
# Próbnik zasobów, uruchamiany obok aplikacji
Add-Type 'using System; using System.Runtime.InteropServices; public static class Gui { [DllImport("user32.dll")] public static extern uint GetGuiResources(IntPtr h, uint f); }'
$p = Get-Process -Id $AppPid
while (-not $p.HasExited) {
    $p.Refresh()
    '{0:s};{1};{2};{3};{4};{5}' -f (Get-Date), $p.CPU, $p.PrivateMemorySize64, $p.HandleCount,
        [Gui]::GetGuiResources($p.Handle, 0), [Gui]::GetGuiResources($p.Handle, 1) | Add-Content usage.csv
    Start-Sleep -Seconds 60
}
```

### 5.4. Bezpieczeństwo

| Obszar | Stan | Uwagi |
|---|---|---|
| Argumenty ADB, nazwy pakietów, schowek | Dobrze | Nazwy pakietów mają ścisły wzorzec, tekst ze schowka jest cytowany. Kod parowania jest przez chwilę widoczny w wierszu poleceń procesu `adb` |
| Archiwa APKS/XAPK/APKM | Dobrze | Kontrola ścieżek, limity rozmiaru, odrzucanie powtórzonych nazw |
| Token gniazdka | Dobrze | DPAPI, tylko HTTPS dla Home Assistant, związanie z adresem. Shelly i Tasmota używają HTTP w sieci lokalnej |
| Aktualizacja programu | Dobrze | Suma, kontrola składni i cofnięcie; luki: TECH-017, TECH-018 |
| Narzędzia pobierane przez instalator | Dostatecznie | HTTPS, ale bez porównania sumy ADB |
| Prywatność logów | Dostatecznie | Historia zadań nie zawiera treści poleceń. Pliki logów telefonu mają numer seryjny i odcisk systemu — warto o tym ostrzec przy zapisie |

### 5.5. Przypadki brzegowe

Pytania: czy użytkownik wie, **co się stało**, jaki jest **skutek** i **co zrobić**. Ocena na podstawie treści komunikatów i kodu, z jedną próbą na atrapie.

| Sytuacja | Co się stało | Skutek | Co zrobić | Uwagi |
|---|:---:|:---:|:---:|---|
| `adb.exe` znika w trakcie pracy | ✗ | ✗ | ✗ | „Serwer zawiesił się” i pętla restartów (TECH-004); próba z wynikiem `ERROR` |
| Zbyt stare scrcpy | ✓ | ✓ | ✓ | „Ta funkcja wymaga scrcpy {0} lub nowszego (masz {1})” |
| Zbyt stare ADB | ✗ | ✗ | ✗ | Wersja nie jest sprawdzana |
| Brak scrcpy, ffmpeg, aapt2 | ✓ | ✓ | ✓ | Prośba o wskazanie pliku |
| Telefon `unauthorized` | ✓ | częściowo | ✓ | „Odblokuj telefon i kliknij Zezwalaj…”; brak rady, gdy pytanie się nie pojawia |
| Telefon `offline` | częściowo | ✗ | ✗ | Zapowiedź restartu, także gdy następuje rozłączenie (UX-003) |
| Dwa telefony tego samego modelu | ✓ | ✓ | ✓ | Lista podaje numer seryjny |
| Utrata Wi-Fi | ✗ | ✗ | ✗ | Ten sam tekst co przy `offline` |
| Odłączenie USB w trakcie zadania | ✓ | ✓ | ✓ | „Przerwano. Sprawdź częściowe pliki.” |
| Brak uprawnień do ustawienia | ✗ | ✗ | częściowo | „Nie potwierdzono wykonania polecenia…” |
| Brak roota | ✓ | ✓ | ✓ | Opcje wyłączone i opisane w zgodności funkcji |
| Shizuku lub Porter nie uruchamia się | ✗ | ✗ | ✗ | Brak komunikatu po nieudanym starcie |
| Uszkodzony plik ładowania | ✓ | ✓ | ✓ | Plik zachowany i zgłoszony |
| Uszkodzony plik ustawień | ✗ | ✗ | ✗ | Pomijany po cichu (TECH-016) |
| Brak miejsca na dysku | niezweryfikowane | niezweryfikowane | niezweryfikowane | Kod nie sprawdza wolnego miejsca; zapis atomowy chroni poprzedni plik |
| Polskie znaki w ścieżkach | — | — | — | Odczyt ADB w UTF-8 i osobna obsługa takich ścieżek; bez próby na prawdziwym telefonie |
| Brak dostępu do GitHuba | ✓ | ✓ | częściowo | Treść błędu sieci w komunikacie; okno stoi do 10 s (TECH-013) |
| Nieudana aktualizacja | ✓ | ✓ | ✓ | Cofnięcie i komunikat; wyjątek: TECH-017 |
| Zamknięcie w trakcie zadania | ✓ | ✓ | częściowo | Odmowa bez możliwości przerwania (PRODUCT-002) |

---

## 6. Audyt funkcjonalny

### 6.1. Dla kogo jest program

Podział i częstotliwość to założenia do potwierdzenia w rozmowach z użytkownikami. Bariery wynikają z kodu i okien.

| Grupa | Najważniejsze zadania | Częstotliwość | Wymagana wiedza | Najcenniejsze funkcje | Największa bariera | Ryzyko błędu |
|---|---|---|---|---|---|---|
| Okazjonalny użytkownik ADB | Zrzut, pliki, podgląd | Kilka razy w miesiącu | Podstawowa | Zrzut do schowka, okno upuszczania | Pierwsze połączenie, długie menu | Średnie |
| Zaawansowany użytkownik Androida | Aplikacje, Shizuku, DPI | Co tydzień | Średnia | Menedżer aplikacji, oceny ryzyka | Nazwy pakietów, komunikaty | Wysokie |
| Programista | APK, logcat, porty | Codziennie | Wysoka | Instalacja, logi, przekierowania | Restart serwera zrywa Android Studio | Niskie |
| Tester | Nagrania, bugreport, wiele wersji | Codziennie | Średnia | Nagrania, raport błędów | Brak anulowania i listy wyników | Średnie |
| Obsługa wielu telefonów | Przełączanie, instalacje | Codziennie | Średnia | Przypisanie zadań do telefonu | Jeden aktywny telefon naraz | Średnie |
| Automatyzacja ładowania | Limit, gniazdko | Stale w tle | Średnia | Limit, Shelly, Home Assistant | Limit milknie przy błędzie | Wysokie |

### 6.2. Osiem pytań o produkt

1. **Główna wartość?** Codzienne operacje na telefonie z zasobnika, bez pamiętania poleceń ADB.
2. **Czy widać ją w pierwszej minucie?** Częściowo. Bez README i z menu na 19 pozycji trzeba jej poszukać.
3. **Czy oszczędza czas?** Według kodu tak: zrzut do schowka zastępuje kilka poleceń i dwa kliknięcia. Czasu nie mierzyłem.
4. **Czy częste operacje są wyeksponowane?** Zrzut i podgląd tak. Aplikacje, logi i nagrywanie nie.
5. **Czy liczba funkcji przeszkadza?** Tak, bo wszystkie mają tę samą wagę w jednym menu.
6. **Najbardziej dojrzałe?** Aktualizacja, zadania w tle, instalacja APK, zrzuty ekranu.
7. **Do dopracowania przed rozbudową?** Limit ładowania, Wi-Fi z mDNS, menedżer aplikacji, uruchamianie scrcpy.
8. **Czy sam zasobnik wystarcza?** Już nie. Potrzebny jest mały panel urządzenia, a zasobnik powinien zostać do szybkich akcji.

### 6.3. Inwentaryzacja funkcji

| Funkcja | Klasa | Zalecenie |
|---|---|---|
| Stan telefonu, bateria, wybór urządzenia | Core | Zachować, pokazać w panelu |
| Zrzut ekranu, podgląd scrcpy | Core | Zachować; usunąć powtórzenia z „Narzędzia ADB” |
| Pliki: wysyłanie, okno upuszczania, pamięć MTP | Core | Połączyć pod „Pliki” |
| Instalacja APK, APKS, XAPK, AAB | Core | Zachować |
| ADB po Wi-Fi: z kabla, parowanie, mDNS | Core | Jedno okno „Połącz przez Wi-Fi” zamiast trzech pozycji |
| Menedżer aplikacji, uprawnienia, Doze | Advanced | Dopracować (PRODUCT-005) |
| Logcat, błędy, bugreport, awarie | Advanced | Zebrać w oknie „Diagnostyka” |
| Przekierowanie portów, konsola | Advanced | Tryb zaawansowany |
| Limit ładowania z oknem | Optional | Domyślnie wyłączony (PRODUCT-001) |
| Gniazdko, komenda PC, odcięcie root | Optional / Incomplete | Naprawić ścieżkę błędu (TECH-002) |
| Shizuku, Porter, SD Maid | Optional | Ukryć, dopóki aplikacji nie ma w telefonie |
| Animacje, DPI, rozdzielczość, tryb ciemny | Optional | Zachować; dobry odczyt i cofanie |
| gnirehtet, OTG, kamera, wirtualny ekran | Optional | Tryb zaawansowany |
| Konwersja wideo ffmpeg | Redundant | Poza główną wartością i wymaga dużego narzędzia. Rozważyć usunięcie z menu po sprawdzeniu, czy ktoś używa |
| Zrzut i scrcpy w dwóch miejscach | Redundant | Zostawić jedno |
| Restart do Download, OTA sideload | Advanced | Osobna grupa z ostrzeżeniem |
| Historia i kolejka zadań | Incomplete | Jest, ale z nazwami wewnętrznymi i częściowym anulowaniem |

**Sprawdzone propozycje z promptu**

| Propozycja | Czy istnieje | Decyzja |
|---|---|---|
| Kreator pierwszego uruchomienia | Nie | Wystarczy lista kontrolna przy braku telefonu (PRODUCT-006) |
| Centrum stanu urządzenia | Częściowo, jako raport tekstowy | Tak, jako panel (UX-001) |
| Szybkie akcje kontekstowe | Częściowo | Tak, w panelu |
| Ulubione i ostatnio używane | Nie | Nie teraz; najpierw krótsze menu |
| Wyszukiwanie poleceń | Nie | Etap 5, jeśli panel nie wystarczy |
| Historia i kolejka | Tak | Poprawić nazwy i anulowanie |
| Anulowanie długich operacji | Częściowo | Tak (PRODUCT-002) |
| Profile i ustawienia dla telefonu | Nie | Etap 5: tylko limit ładowania i nazwa własna |
| Centralna konfiguracja narzędzi | Częściowo, 6 pozycji menu | Jedno okno ustawień z wersjami narzędzi |
| Diagnostyka połączenia | Częściowo | Tak, razem z TECH-004 |
| Tryb prosty i zaawansowany | Nie | Jeden przełącznik chowający zaawansowane grupy, bez dwóch interfejsów |

**Brakuje najbardziej:** nazw aplikacji w menedżerze, przyczyny braku połączenia, anulowania zadań i informacji o nowej wersji.

### 6.4. Przepływy użytkownika

Liczby interakcji policzyłem ze struktury menu i okien; pierwszą jest otwarcie menu zasobnika. Czasu wykonania nie mierzyłem dla żadnego przepływu.

#### UF-01 — Pierwsza instalacja i uruchomienie

- **Cel:** Mieć działający program
- **Warunki:** Windows 10/11, sieć
- **Dziś:** ZIP → instalator → ostrzeżenie SmartScreen → jedno okno z opcjami → „Zainstaluj” → ikona w zasobniku
- **Interakcje / poziomy menu:** ok. 5 / 0
- **Oczekiwanie:** Pobieranie ADB
- **Błędy i odzyskanie:** Brak sieci: można wskazać ADB ręcznie; blokada przez działający `adb.exe` (TECH-007)
- **Co dezorientuje:** Sześć ścieżek narzędzi na pierwszym ekranie; plik EXE może nie zadziałać (TECH-008)
- **Propozycja:** Folder, opcje, „Zainstaluj”; narzędzia w zwiniętej sekcji
- **Korzyść:** Mniej decyzji na start
- **Kryterium akceptacji:** Nowa osoba kończy instalację bez zmiany pól narzędzi

#### UF-02 — Konfiguracja ścieżki do ADB

- **Cel:** Wskazać własne ADB
- **Warunki:** Program działa
- **Dziś:** Menu → Ustawienia → Zmień ścieżkę adb.exe → wybór pliku
- **Interakcje / poziomy menu:** 4 / 2
- **Oczekiwanie:** Brak
- **Błędy i odzyskanie:** Zły plik lub późniejsze usunięcie: „serwer zawiesił się” (TECH-004)
- **Co dezorientuje:** Nie widać, który plik i jaka wersja są używane
- **Propozycja:** Okno „Narzędzia” z wersją, stanem i „Zmień” przy każdym
- **Korzyść:** Jedno miejsce zamiast sześciu pozycji
- **Kryterium akceptacji:** Brak pliku pokazuje ścieżkę i przycisk wyboru

#### UF-03 — Pierwsze podłączenie przez USB

- **Cel:** Zobaczyć telefon w programie
- **Warunki:** Kabel, telefon
- **Dziś:** Podłączenie → dymek; telefon bez debugowania jest wykrywany osobno z podpowiedzią
- **Interakcje / poziomy menu:** 0 / 0
- **Oczekiwanie:** Do 10 s
- **Błędy i odzyskanie:** Kabel bez danych daje tylko „Brak telefonu”
- **Co dezorientuje:** Program działa w zasobniku i nie pokazuje, co zrobić dalej
- **Propozycja:** Lista kontrolna przy braku telefonu (PRODUCT-006)
- **Korzyść:** Mniej porzuconych prób
- **Kryterium akceptacji:** Każdy z trzech powodów braku połączenia ma inny opis

#### UF-04 — Autoryzacja debugowania USB

- **Cel:** Zezwolić na ADB
- **Warunki:** Telefon w stanie `unauthorized`
- **Dziś:** Dymek „Odblokuj telefon i kliknij Zezwalaj” → zgoda na telefonie
- **Interakcje / poziomy menu:** 1 na telefonie / 0
- **Oczekiwanie:** Do wykrycia zgody
- **Błędy i odzyskanie:** Stan `authorizing` pokazany jako brak telefonu (TECH-003); po odmowie brak instrukcji ponowienia
- **Co dezorientuje:** Dymek znika, a w menu zostaje krótki status
- **Propozycja:** Trwała informacja w panelu i „Pokaż zgodę ponownie”
- **Korzyść:** Mniej prób odłączania kabla
- **Kryterium akceptacji:** Stany `authorizing` i `unauthorized` mają własny tekst

#### UF-05 — Parowanie przez Wi-Fi

- **Cel:** Pracować bez kabla
- **Warunki:** Android 11+, ta sama sieć
- **Dziś:** Menu → ADB po Wi-Fi → Paruj → adres, kod, opcjonalny port → „Sparuj i połącz”. Alternatywa: wyszukiwanie mDNS
- **Interakcje / poziomy menu:** 4 + przepisanie 2–3 pól / 2
- **Oczekiwanie:** Kilka sekund, okno oczekiwania
- **Błędy i odzyskanie:** Zły kod: komunikat z odpowiedzią ADB
- **Co dezorientuje:** Dwa różne porty; po udanym parowaniu tekst „jeśli podałeś port…”; telefon opisany jako USB (TECH-003)
- **Propozycja:** Jedno okno: lista znalezionych telefonów, kod, reszta automatycznie
- **Korzyść:** Przepisuje się tylko 6 cyfr
- **Kryterium akceptacji:** Parowanie telefonu z listy wymaga tylko kodu

#### UF-06 — Przełączanie między urządzeniami

- **Cel:** Wybrać drugi telefon
- **Warunki:** Co najmniej 2 telefony
- **Dziś:** Menu → Aktywne urządzenie → telefon
- **Interakcje / poziomy menu:** 3 / 2
- **Oczekiwanie:** Do ok. 1 s
- **Błędy i odzyskanie:** Odłączony wybrany telefon daje stan „brak”, bez przeskoku na inny — to dobre zachowanie
- **Co dezorientuje:** Reguła „Auto” wybiera USB przed Wi-Fi bez wyjaśnienia
- **Propozycja:** Lista telefonów na górze panelu z baterią i rodzajem połączenia
- **Korzyść:** Aktywny telefon zawsze widoczny
- **Kryterium akceptacji:** Nazwa aktywnego telefonu widoczna w każdym oknie działania

#### UF-07 — Uruchomienie scrcpy

- **Cel:** Zobaczyć ekran telefonu
- **Warunki:** scrcpy zainstalowane
- **Dziś:** Menu → Pokaż ekran
- **Interakcje / poziomy menu:** 2 / 1
- **Oczekiwanie:** Start scrcpy
- **Błędy i odzyskanie:** Błąd scrcpy jest niewidoczny (PRODUCT-003)
- **Co dezorientuje:** Kliknięcie bez efektu
- **Propozycja:** Śledzenie przez 5 s i komunikat z powodem
- **Korzyść:** Wiadomo, co naprawić
- **Kryterium akceptacji:** Każda awaria w 5 s daje komunikat

#### UF-08 — Zrzut ekranu

- **Cel:** Obraz na Pulpicie i w schowku
- **Warunki:** Telefon połączony
- **Dziś:** Menu → Zrób zrzut ekranu
- **Interakcje / poziomy menu:** 2 / 1
- **Oczekiwanie:** Okno oczekiwania, gdy trwa ponad 120 ms
- **Błędy i odzyskanie:** Błąd zgłoszony dymkiem, proces ma limit 20 s
- **Co dezorientuje:** Brak skrótu klawiaturowego; okno oczekiwania może zasłonić pracę
- **Propozycja:** Bez okna; dymek „Zapisano i skopiowano”. Skrót globalny jako opcja
- **Korzyść:** Najkrótszy możliwy przepływ
- **Kryterium akceptacji:** Zrzut nie otwiera żadnego okna

#### UF-09 — Nagrywanie ekranu

- **Cel:** Plik MP4 na komputerze
- **Warunki:** Android 4.4+
- **Dziś:** Menu → Szybkie akcje → Nagrywaj; powtórnie, aby zatrzymać
- **Interakcje / poziomy menu:** 3 + 3 / 2
- **Oczekiwanie:** Pobieranie pliku po zakończeniu
- **Błędy i odzyskanie:** Nagranie zostaje w telefonie, dopóki kopia nie ma zgodnego rozmiaru — bardzo dobrze
- **Co dezorientuje:** Cztery różne sposoby nagrywania w dwóch podmenu; brak licznika czasu
- **Propozycja:** Jedno „Nagraj” z wyborem trybu; licznik i „Zatrzymaj” w panelu
- **Korzyść:** Mniej wyborów bez wiedzy o scrcpy
- **Kryterium akceptacji:** Zatrzymanie w 1 kliknięciu z panelu

#### UF-10 — Instalacja APK przez przeciągnięcie

- **Cel:** Zainstalować aplikację
- **Warunki:** Plik APK
- **Dziś:** Menu → Szybkie akcje → Okno „upuść pliki” → upuszczenie → pytanie → okno APK → „Instaluj”
- **Interakcje / poziomy menu:** 6 / 2
- **Oczekiwanie:** Odczyt pakietu, instalacja w tle
- **Błędy i odzyskanie:** Zły SDK lub podpis zatrzymany z opisem
- **Co dezorientuje:** Pytanie TAK/NIE/ANULUJ z różnym znaczeniem przycisków
- **Propozycja:** Upuszczenie na panel; dla samych APK od razu okno instalacji
- **Korzyść:** O 2 kroki mniej
- **Kryterium akceptacji:** Jeden plik APK: upuszczenie i jedno potwierdzenie

#### UF-11 — Pakiet wieloczęściowy

- **Cel:** Zainstalować APKS, XAPK, AAB
- **Warunki:** aapt2 lub bundletool i Java
- **Dziś:** Jak UF-10; program rozpakowuje i wybiera części
- **Interakcje / poziomy menu:** 6 / 2
- **Oczekiwanie:** Rozpakowanie, bundletool
- **Błędy i odzyskanie:** Limity i kontrola archiwum działają; bundletool bez anulowania (PRODUCT-002)
- **Co dezorientuje:** Potrzebne narzędzia poznaje się dopiero po błędzie
- **Propozycja:** Stan narzędzi w oknie instalacji i link do ich ustawień
- **Korzyść:** Brak ślepych prób
- **Kryterium akceptacji:** Brakujące narzędzie jest nazwane przed startem

#### UF-12 — Wyszukanie i zarządzanie aplikacją

- **Cel:** Znaleźć i zmienić aplikację
- **Warunki:** Telefon połączony
- **Dziś:** Menu → Narzędzia ADB → Zarządzanie aplikacjami → Menedżer → kategoria → filtr → zaznaczenie → działanie → pytania
- **Interakcje / poziomy menu:** 7–9 / 3
- **Oczekiwanie:** Lista i każde działanie
- **Błędy i odzyskanie:** Błąd listy wygląda jak pusty wynik (TECH-005)
- **Co dezorientuje:** Nazwy pakietów; 11 jednakowych przycisków; angielskie skróty
- **Propozycja:** Panel → Aplikacje; nazwy, kolumna ryzyka, grupy przycisków
- **Korzyść:** Pewniejszy wybór
- **Kryterium akceptacji:** Znalezienie znanej aplikacji ≤ 15 s w próbie z 5 osobami

#### UF-13 — Przesłanie pliku

- **Cel:** Plik w folderze Download
- **Warunki:** Telefon połączony
- **Dziś:** Menu → Szybkie akcje → Wyślij plik(i) → wybór
- **Interakcje / poziomy menu:** 4 / 2
- **Oczekiwanie:** W tle
- **Błędy i odzyskanie:** Wynik „x z y”, ostatni błąd w dymku
- **Co dezorientuje:** Postęp tylko w panelu zadań; powiadomienie telefonu osobno dla każdego pliku
- **Propozycja:** Upuszczenie na panel, postęp w panelu
- **Korzyść:** Widoczny koniec i wynik
- **Kryterium akceptacji:** Postęp i przerwanie w tym samym widoku

#### UF-14 — Limit ładowania

- **Cel:** Zatrzymać lub przypomnieć przy 80%
- **Warunki:** Opcjonalnie root lub gniazdko
- **Dziś:** Menu → Bateria → Limit → 80%; osobno gniazdko w oknie
- **Interakcje / poziomy menu:** 4 + 6 / 3
- **Oczekiwanie:** Test gniazdka do 5 s
- **Błędy i odzyskanie:** Nieudane odcięcie nie alarmuje (TECH-002); okna wstrzymują limit (TECH-006)
- **Co dezorientuje:** Limit włączony bez pytania; trzy różne sposoby odcięcia w jednym menu
- **Propozycja:** Jedno okno: próg, sposób, „Przetestuj”
- **Korzyść:** Pewność, że limit zadziała
- **Kryterium akceptacji:** Test pokazuje wynik przed zapisem; błąd zawsze alarmuje

#### UF-15 — Diagnostyka awarii aplikacji

- **Cel:** Zebrać log po awarii
- **Warunki:** Telefon połączony
- **Dziś:** Menu → Narzędzia ADB → Dziennik → „Powiadamiaj o awariach” albo zapis błędów; log aplikacji w menedżerze
- **Interakcje / poziomy menu:** 4 / 3
- **Oczekiwanie:** Zapis logu
- **Błędy i odzyskanie:** Zdarzenia rozdzielone na aplikację, bez powtórzeń
- **Co dezorientuje:** Log aplikacji jest w innym miejscu niż pozostałe logi; tylko pierwszy PID
- **Propozycja:** Okno „Diagnostyka” z wyborem aplikacji i zakresu
- **Korzyść:** Jedno miejsce na logi
- **Kryterium akceptacji:** Log wskazanej aplikacji w 3 interakcjach

#### UF-16 — Eksport logów i raportu

- **Cel:** Przekazać dane do zgłoszenia
- **Warunki:** —
- **Dziś:** Menu → Ustawienia → Zapisz diagnostykę → podgląd → „Tak”
- **Interakcje / poziomy menu:** 4 / 2
- **Oczekiwanie:** Brak
- **Błędy i odzyskanie:** Podgląd przed zapisem — dobrze
- **Co dezorientuje:** Raport zbyt ubogi (PRODUCT-007)
- **Propozycja:** Przycisk „Raport do zgłoszenia” w Diagnostyce
- **Korzyść:** Mniej pytań zwrotnych
- **Kryterium akceptacji:** Raport rozróżnia brak pliku i timeout, bez danych osobowych

#### UF-17 — Aktualizacja ADB Monitor

- **Cel:** Najnowsza wersja
- **Warunki:** Sieć
- **Dziś:** Menu → Ustawienia → Sprawdź aktualizacje → TAK/NIE/ANULUJ → restart
- **Interakcje / poziomy menu:** 4 / 2
- **Oczekiwanie:** Do 10 s i 15 s na wątku okien (TECH-013)
- **Błędy i odzyskanie:** Cofnięcie przy błędzie; cisza przy zablokowanym procesie (TECH-017)
- **Co dezorientuje:** Trzeba przeczytać, co znaczy NIE
- **Propozycja:** Okno z przyciskami „Zaktualizuj”, „Co nowego”, „Później”
- **Korzyść:** Brak pomyłek
- **Kryterium akceptacji:** Przyciski mają nazwę działania

#### UF-18 — Odzyskanie połączenia po awarii ADB

- **Cel:** Wrócić do pracy
- **Warunki:** Serwer nie odpowiada lub brak pliku
- **Dziś:** Automatyczny restart co 30 s albo Menu → Restartuj serwer ADB
- **Interakcje / poziomy menu:** 0–2 / 1
- **Oczekiwanie:** Restart do 8 s
- **Błędy i odzyskanie:** Ta sama reakcja na każdy błąd (TECH-004)
- **Co dezorientuje:** „Zawiesił się” przy braku pliku; restart przy samym rozłączeniu Wi-Fi
- **Propozycja:** Rozpoznanie przyczyny i jedna sugerowana akcja
- **Korzyść:** Koniec pętli komunikatów
- **Kryterium akceptacji:** Trzy przyczyny mają trzy różne komunikaty

#### UF-19 — Zmiana języka

- **Cel:** Interfejs w PL lub EN
- **Warunki:** —
- **Dziś:** Menu → Ustawienia → Język → wybór
- **Interakcje / poziomy menu:** 4 / 3
- **Oczekiwanie:** Brak
- **Błędy i odzyskanie:** —
- **Co dezorientuje:** Otwarte okna zostają w starym języku do zamknięcia; w EN znika „&” (UX-005)
- **Propozycja:** Bez zmian, wybór w oknie ustawień
- **Korzyść:** —
- **Kryterium akceptacji:** Po zmianie wszystkie pozycje menu są w nowym języku

#### UF-20 — Bezpieczne zamknięcie

- **Cel:** Zakończyć bez strat
- **Warunki:** Mogą trwać zadania
- **Dziś:** Menu → Zakończ; przy zadaniu odmowa
- **Interakcje / poziomy menu:** 2 / 1
- **Oczekiwanie:** Przywracanie ładowania
- **Błędy i odzyskanie:** Brak drogi wyjścia (PRODUCT-002); wylogowanie nie przywraca ładowania (TECH-009)
- **Co dezorientuje:** Dymek „Najpierw zakończ…” bez przycisku
- **Propozycja:** Lista zadań i trzy wybory
- **Korzyść:** Użytkownik decyduje świadomie
- **Kryterium akceptacji:** Zamknięcie w najwyżej 2 kliknięciach

### 6.5. Pięć przepływów do poprawy — dziś i po zmianie

**UF-14 — limit ładowania**

Dziś:

```mermaid
flowchart LR
    a1["Bateria osiąga 80%"] --> a2{"Włączone odcięcie?"}
    a2 -->|"nie"| a3["Okno alarmu"]
    a2 -->|"tak"| a4{"Udało się?"}
    a4 -->|"tak"| a5["Dymek: odcięto"]
    a4 -->|"nie"| a6["Niejasny dymek"] --> a7["Ładowanie do 100% bez alarmu"]
```

Po zmianie:

```mermaid
flowchart LR
    b1["Bateria osiąga 80%"] --> b2{"Odcięcie udane?"}
    b2 -->|"tak"| b3["Dymek: odcięto"]
    b2 -->|"nie lub wyłączone"| b4["Alarm z powodem i komenda PC"]
    b4 --> b5["Ponowienia po 1, 5 i 15 min"]
```

**UF-18 — awaria ADB**

Dziś:

```mermaid
flowchart LR
    c1["Dowolny błąd ADB"] --> c2["Komunikat: serwer zawiesił się"] --> c3["kill-server i start"] --> c4["Po 30 s od nowa"] --> c1
```

Po zmianie:

```mermaid
flowchart LR
    d1["Błąd ADB"] --> d2{"Przyczyna"}
    d2 -->|"brak pliku"| d3["Pokaż ścieżkę i wybór pliku"]
    d2 -->|"pojedynczy błąd"| d4["Ponów po cichu"]
    d2 -->|"3 timeouty"| d5["Restart, najwyżej 3 próby"]
    d5 -->|"dalej źle"| d6["Stop i przycisk Spróbuj ponownie"]
```

**UF-12 — zarządzanie aplikacją**

Dziś: 7–9 interakcji:

```mermaid
flowchart LR
    e1["Menu"] --> e2["Narzędzia ADB"] --> e3["Zarządzanie aplikacjami"] --> e4["Menedżer"] --> e5["Lista nazw pakietów"] --> e6["11 przycisków"] --> e7["Pytanie"]
```

Po zmianie: 5–6 interakcji:

```mermaid
flowchart LR
    f1["Klik w ikonę"] --> f2["Panel: Aplikacje"] --> f3["Szukaj po nazwie"] --> f4["Karta aplikacji z oceną ryzyka"] --> f5["Pytanie z opisem skutku i cofnięcia"]
```

**UF-03 i UF-04 — pierwsze połączenie**

Dziś:

```mermaid
flowchart LR
    g1["Ikona w zasobniku"] --> g2["Status: Brak telefonu"] --> g3["Szukanie w instrukcji"] --> g4["Podłączenie"] --> g5["Dymek o zgodzie znika"]
```

Po zmianie:

```mermaid
flowchart LR
    h1["Panel przy pierwszym starcie"] --> h2["Trzy kroki z bieżącym stanem"] --> h3["Wykryto kabel"] --> h4["Czekam na zgodę w telefonie"] --> h5["Połączono: dwie szybkie akcje"]
```

**UF-20 — zamknięcie**

Dziś:

```mermaid
flowchart LR
    i1["Zakończ"] --> i2{"Trwa zadanie?"}
    i2 -->|"nie"| i3["Zamknięcie"]
    i2 -->|"tak"| i4["Dymek z odmową"] --> i5["Czekanie lub Menedżer zadań"]
```

Po zmianie:

```mermaid
flowchart LR
    j1["Zakończ"] --> j2{"Trwa zadanie?"}
    j2 -->|"nie"| j3["Zamknięcie"]
    j2 -->|"tak"| j4["Lista zadań"]
    j4 --> j5["Zamknij po zakończeniu"]
    j4 --> j6["Przerwij i zamknij"]
    j4 --> j7["Wróć"]
```

### 6.6. Ergonomia i operacje ryzykowne

| Operacja | Ochrona dziś | Ocena i uzupełnienie |
|---|---|---|
| Odinstalowanie, wyłączenie pakietu | Ocena ryzyka (`Get-PackageRisk`), blokada krytycznych, domyślne „Nie”, profil użytkownika 0 | Bardzo dobrze. Dodać zdanie „Przywrócisz w kategorii Odinstalowane” |
| Czyszczenie danych | Ocena ryzyka i „Nie” | Dobrze. Napisać wprost, że tego nie da się cofnąć |
| Czyszczenie pamięci podręcznej | Pytanie | Dobrze |
| Uprawnienia | Zapis dopiero po „Zastosuj” | Dobrze. Pokazywać nazwy zrozumiałe dla użytkownika obok technicznych |
| Zatrzymanie bieżącej aplikacji | Domyślne „Tak”, brak oceny ryzyka | Do poprawy (PRODUCT-004) |
| Restart i Download | Pytanie | Dobrze |
| OTA sideload | Pytanie, brak przerwania po starcie | Dobrze. Pokazać postęp w panelu |
| DPI i rozdzielczość | Odczyt po zmianie, cofnięcie po braku potwierdzenia | Bardzo dobrze, zachować |

Powiadomień jest dużo: kod wywołuje `Show-Balloon` w 236 miejscach. Zasada na przyszłość: dymek tylko dla wyniku, na który użytkownik czeka, oraz dla problemu wymagającego działania.

---

## 7. Audyt wizualny

### 7.1. Ocena okien

„Wine” oznacza okno wyrenderowane przeze mnie, „zrzut” — obraz z dokumentacji projektu. Ocena dotyczy układu, nie czcionek.

| Okno | Podstawa | Cel jasny? | Telefon widoczny? | Główna akcja? | Uwagi | Ocena |
|---|---|---|---|---|---|---:|
| Menu zasobnika | Wine PL/EN | Częściowo | Tak, w statusie | Nie | 19 pozycji, stan wyszarzony i mało czytelny | 4 |
| Oczekiwanie | Wine | Nie | Nie | Nie | Brak opisu i przycisku „Przerwij” | 2 |
| Menedżer aplikacji | Wine PL/EN, zrzut | Tak | W tytule | Nie | 11 równych przycisków, pusty pas nad nimi | 5 |
| Instalacja APK | Zrzut PL | Tak | Tak | Tak | Dobre czerwone ostrzeżenie; uprawnienia w surowej postaci | 6 |
| Uprawnienia | Wine PL/EN | Tak | W tytule | Tak | Nazwy techniczne, dużo pustego miejsca | 5 |
| Informacje o urządzeniu | Wine PL/EN | Tak | Tak | — | Raport tekstowy, cały zaznaczony po otwarciu | 4 |
| Zgodność funkcji | Wine PL | Częściowo | Tak | — | Długa lista `[OK]`; braki giną w środku | 4 |
| Raport tekstowy | Wine PL/EN | Zależy od tytułu | — | — | Jak wyżej | 4 |
| Parowanie Wi-Fi | Wine PL/EN | Tak | Nie dotyczy | Tak | Dobre przykłady przy polach; trzy pola zamiast jednego | 6 |
| Wyszukiwanie mDNS | Wine PL | Tak | Nie dotyczy | Tak | Dobry tekst pustej listy | 6 |
| Przekierowanie portów | Wine PL/EN | Dla zaawansowanych | W tytule | Tak | Dwa pola pod jedną etykietą | 5 |
| Gniazdko smart | Wine PL/EN | Tak | Nie | Tak | Pola Home Assistant widoczne zawsze; dane giną po błędzie | 4 |
| Zadania i historia | Wine PL/EN | Częściowo | W wierszu | Nie | Dwie listy bez nagłówków | 3 |
| Upuszczanie plików | Wine PL/EN | Tak | Nie | Tak | Proste i czytelne; brak nazwy telefonu | 6 |
| Komenda (pole tekstowe) | Wine PL/EN | Tak | Nie | Tak | Poprawne | 6 |
| Instalator | Zrzut PL | Tak | Nie dotyczy | Tak | Spójny zielony akcent; zbyt gęsty | 5 |
| Konwersja wideo | Nieobejrzane | — | — | — | Tylko przegląd kodu | N/A |

### 7.2. Obecne drzewo menu

```text
ADB Monitor v2.8.0 (PL)                      [informacja]
Status: …                                    [informacja]
System: …                                    [informacja]
Aktywne urządzenie ▸ Auto · lista telefonów
Zadania i historia…
Zrób zrzut ekranu (Pulpit + Schowek)
Pokaż ekran (scrcpy)
────
Otwórz Phone (Pamięć telefonu)
Otwórz Card (Karta SD)
Otwórz Zdjęcia ▸ Z karty SD · Z pamięci telefonu
────
Szybkie akcje ▸ Otwórz link ze schowka · Wyślij tekst ze schowka · Wyślij plik(i) · Okno „upuść pliki”
                ─ Nagrywaj ekran MP4 · Konwertuj wideo ─ Internet z PC przez USB
ADB po Wi-Fi ▸ Połącz z kabla · Paruj Android 11+ · Znajdź telefony (mDNS) ─ Rozłącz wszystkie
Narzędzia ADB ▸
   Informacje o urządzeniu · Zgodność funkcji · Konsola ADB · Zrzut ekranu (powtórzenie)
   Zainstaluj APK · Przekierowanie portów
   Ustawienia telefonu ▸ Animacje 0.5x / 1x / wył. ─ Tryb ciemny wł. / wył. · Nie wygaszaj · Wygaszaj ─ DPI · Rozdzielczość · Reset
   Pokaż ekran (scrcpy) ▸ Standardowy (powtórzenie) · Ekran wył. · Oszczędny · Nagrywaj MP4 ─ Obraz+dźwięk MKV · Kamera · Wirtualny ekran · OTG
   ─ Zarządzanie aplikacjami ▸ Menedżer aplikacji ─ Wyczyść pamięć podręczną · Zatrzymaj bieżącą ─ Pobierz listę UAD
   Dziennik / Logi ▸ Logcat · Błędy · Na żywo ─ dmesg · Bugreport · Powiadamiaj o awariach ─ Otwórz folder
   ─ Restart ▸ Zwykły · Recovery · Bootloader · Download · OTA sideload
Bateria i ładowanie ▸ [podsumowanie] · Odśwież · Kondycja
   ─ Limit ▸ Wył. · 75 · 80 · 85 · 90 · 95
   Okno alarmu · Komenda PC · Gniazdko smart
   ─ Odcinaj ładowanie (root) · Wznów ładowanie
Shizuku / Porter / SD Maid SE ▸ [status] ─ Sprawdź i połącz · Uruchom Shizuku · Uruchom Porter · SD Maid SE
   ─ Komenda Shizuku · Komenda Porter ─ Auto-uruchamianie
────
Sprawdź teraz
Restartuj serwer ADB
Ustawienia ▸ Język ▸ PL · EN · Uruchamiaj z Windows · Nowoczesne powiadomienia ─ Sprawdź aktualizacje · Repozytorium
   ─ Ścieżki: adb · scrcpy · ffmpeg · gnirehtet · aapt2 · bundletool · Folder tools · Diagnostyka
────
Zakończ
```

### 7.3. Trzy kierunki interfejsu

| | 1. Uporządkowane menu | **2. Menu i kompaktowy panel** | 3. Pełne okno główne |
|---|---|---|---|
| Zalety | Najmniej pracy, brak nowych okien | Stan i akcje na jednym ekranie, menu krótkie, nadal lekki program | Miejsce na wszystko, wyszukiwarka, wiele telefonów |
| Wady | Nadal 96 poleceń w menu; brak miejsca na postęp i stan | Nowe okno do utrzymania; trzeba wspólnego stylu | Duży koszt, dwa równoległe interfejsy, zmiana charakteru programu |
| Nakład | S | L | XL |
| Dla okazjonalnego | Trochę lepiej | Najlepiej | Dobrze |
| Dla zaawansowanego | Bez zmian | Lepiej | Najlepiej |
| Ryzyko regresji | Niskie | Średnie | Wysokie |

**Wybór: wariant 2.** Rozwiązuje problem widoczności stanu i liczby poleceń, a nie wymaga przepisania. Wariant 1 jest jego pierwszym krokiem. Do wariantu 3 warto wrócić tylko wtedy, gdy obsługa wielu telefonów naraz stanie się głównym zastosowaniem.

### 7.4. Docelowe menu zasobnika

```text
SM S918B · 64% · ładowanie 6 W · USB        [otwiera panel]
────
Zrób zrzut ekranu
Pokaż ekran
Nagraj ekran
Wyślij pliki…
────
Urządzenia ▸ lista telefonów · Połącz przez Wi-Fi…
Otwórz panel
Ustawienia…
────
Zakończ
```

Dziewięć poleceń, najwyżej dwa poziomy. Pozostałe funkcje trafiają do panelu: Aplikacje, Pliki, Bateria, Diagnostyka, Więcej.

### 7.5. Makiety

**1. Menu zasobnika**

```text
┌─────────────────────────────────────┐
│ ● SM S918B   64%  6 W   USB         │  stan słowem i ikoną, klik otwiera panel
├─────────────────────────────────────┤
│ Zrób zrzut ekranu                   │
│ Pokaż ekran                         │
│ Nagraj ekran                        │
│ Wyślij pliki…                       │
├─────────────────────────────────────┤
│ Urządzenia                       ▸  │
│ Otwórz panel                        │
│ Ustawienia…                         │
├─────────────────────────────────────┤
│ Zakończ                             │
└─────────────────────────────────────┘
```

Najpierw stan, potem cztery najczęstsze akcje. Korzyść: 9 pozycji zamiast 19 i brak powtórzeń.

**2. Panel aktywnego urządzenia (420 × 560)**

```text
┌ ADB Monitor ─────────────────────────────── – × ┐
│ SM S918B ▾                    ● Połączono, USB  │
│ Android 14 · R58M123ABCD                        │
│                                                 │
│ Bateria  64%  ▓▓▓▓▓▓▓▓▓▓░░░░░░  6,2 W · 31°C    │
│ Limit 80%: przypomnienie             [Zmień]    │
│                                                 │
│ [ Zrzut ]  [ Ekran ]  [ Nagraj ]  [ Wyślij ]    │
│                                                 │
│ ┌ Upuść APK lub pliki tutaj ─────────────────┐  │
│ └────────────────────────────────────────────┘  │
│ Aplikacje   Pliki   Bateria   Diagnostyka   ⋯   │
│ ─────────────────────────────────────────────── │
│ Trwa: Kopiowanie 3 z 8          [Przerwij]      │
│ 19:04 Zrzut ekranu — zapisano     [Pokaż]       │
└─────────────────────────────────────────────────┘
```

Kolejność: który telefon, w jakim stanie, co mogę zrobić, co się dzieje. Zastępuje wiersze informacyjne menu, raport o urządzeniu i osobne okno zadań.

**3. Menedżer aplikacji**

```text
┌ Aplikacje — SM S918B ───────────────────────────────────────────── □ × ┐
│ [Szukaj nazwy lub pakietu…            ]  [Użytkownika ▾]  [Odśwież]    │
│ Nazwa              Pakiet                     Ryzyko      Stan         │
│ ────────────────────────────────────────────────────────────────────── │
│ Przykład           com.example.app            niskie      wł.          │
│ Usługi Google Play com.google.android.gms     ! wysokie   wł.          │
│ Interfejs systemu  com.android.systemui       × blokada   wł.          │
│ 3 z 214 aplikacji                                                      │
├────────────────────────────────────────────────────────────────────────┤
│ Przykład · com.example.app · 1.4.2                                     │
│ Informacje  [Uprawnienia…] [Zapisz log] [Eksportuj APK]                │
│ Stan        [Zatrzymaj] [Oszczędzanie baterii…]                        │
│ Ryzykowne   [Wyłącz] [Wyczyść dane…] [Odinstaluj…]                     │
│                                                              [Zamknij] │
└────────────────────────────────────────────────────────────────────────┘
```

Wybór aplikacji u góry, działania na wybranej na dole, ryzykowne w osobnej grupie. Korzyść: ryzyko widać przed zaznaczeniem, a nie po kliknięciu.

**4. Instalacja APK**

```text
┌ Instalacja na: SM S918B (Android 14) ───────────── × ┐
│ [ikona]  Przykład 1.4.2                              │
│          com.example.app · 24 MB · APKS, 3 części    │
│                                                      │
│ ✓ Zgodna z tym telefonem                             │
│ ✓ Aktualizacja 1.4.1 → 1.4.2, dane zostaną           │
│ ! Prosi o: aparat, mikrofon          [Wszystkie 14]  │
│                                                      │
│                         [Zainstaluj]  [Anuluj]       │
└──────────────────────────────────────────────────────┘
```

Najpierw odpowiedź „czy zadziała”, potem szczegóły. Przy niezgodności pierwszy wiersz mówi, czego brakuje, a przycisk jest nieaktywny — tak jak dziś.

**5. Ustawienia**

```text
┌ Ustawienia ───────────────────────────────────────── × ┐
│ Ogólne       │ Język              [Polski ▾]           │
│ Bateria      │ ☑ Uruchamiaj z Windows                  │
│ Narzędzia    │ ☑ Powiadomienia Windows                 │
│ Aktualizacje │ ☐ Pokaż funkcje zaawansowane            │
│ Zaawansowane │                                         │
│              │ Wyniki zapisuj w  [Pulpit      ] [… ]   │
│              │                                         │
│              │                    [Zapisz] [Anuluj]    │
└────────────────────────────────────────────────────────┘
   Narzędzia:  adb 35.0.2  ✓   scrcpy 3.1 ✓   ffmpeg — brak  [Wskaż…]
```

Zastępuje 14 pozycji menu. Stan i wersja narzędzia są obok ścieżki (wersje na makiecie są przykładowe).

**6. Diagnostyka**

```text
┌ Diagnostyka — SM S918B ────────────────────────── □ × ┐
│ Połączenie                                            │
│   ✓ adb.exe znaleziony   ✓ serwer działa              │
│   ✓ telefon autoryzowany ! ostatni timeout: 19:02     │
│                       [Uruchom serwer ADB ponownie]   │
│ Logi                                                  │
│   Aplikacja [Wszystkie ▾]  Zakres [Tylko błędy ▾]     │
│   [Zapisz log]  [Podgląd na żywo]                     │
│   ☐ Powiadamiaj o awariach                            │
│ Raporty                                               │
│   [Pełny raport telefonu (bugreport)]                 │
│   [Raport ADB Monitor do zgłoszenia]                  │
└───────────────────────────────────────────────────────┘
```

Zaczyna od odpowiedzi „co jest nie tak z połączeniem”. Zbiera logi, które dziś są w trzech miejscach.

### 7.6. System wizualny

Zielony akcent pochodzi z istniejącego instalatora. Kontrasty policzone wzorem WCAG 2.x względem tła okna.

| Rola | Jasny | Kontrast | Ciemny | Kontrast |
|---|---|---:|---|---:|
| Tło okna | `#F7F8F7` | — | `#1F1F1F` | — |
| Powierzchnia pól | `#FFFFFF` | — | `#2B2B2B` | — |
| Tekst | `#1B1F1C` | 15,7 | `#F3F3F3` | 14,9 |
| Tekst pomocniczy | `#5A635D` | 5,8 | `#B8B8B8` | 8,3 |
| Akcent i tekst na nim | `#185C2E` / `#FFFFFF` | 8,0 | `#2E9E57` / `#0B1F12` | 5,0 |
| Sukces | `#1E7A3C` | 5,1 | `#6CCB8A` | 8,3 |
| Ostrzeżenie | `#8A5A00` | 5,6 | `#F2C04D` | 9,8 |
| Błąd, akcja destrukcyjna | `#B3261E` | 6,5 (na bieli) | `#FF8A80` | 6,2 |
| Obramowanie | `#C9D1CB` | 1,5 | `#4A4A4A` | — |

Obramowanie `#C9D1CB` jest tylko ozdobne. Pola zachowują systemową ramkę, a fokus systemowe podświetlenie, więc granica kontrolki nie zależy od tego koloru.

| Stan połączenia | Kolor | Kształt ikony | Słowo |
|---|---|---|---|
| Połączono | Sukces | ✓ | „Połączono, USB” / „Połączono, Wi-Fi” |
| Czeka na zgodę | Ostrzeżenie | kłódka | „Potwierdź na telefonie” |
| Problem | Błąd | ! | „ADB nie odpowiada” |
| Brak telefonu | Tekst pomocniczy | pusty zarys | „Brak telefonu” |

- **Typografia:** czcionka systemowa (Segoe UI) 9 pt, tytuł 12 pt pogrubiony, Consolas 9,5 pt tylko dla logów i identyfikatorów.
- **Odstępy:** 4, 8, 12, 16 px. Margines okna 16, między polami 8, między grupami 16.
- **Wysokości przy 100%:** przyciski 32, pola 24–28, wiersz listy co najmniej 22.
- **Przyciski:** jeden główny na okno (wypełniony akcentem), pomocnicze z obramowaniem, destrukcyjne z czerwonym tekstem i obramowaniem, nigdy jako domyślne. „Anuluj” i „Zamknij” po prawej, zgodnie z Windows.
- **Ikony:** jeden zestaw liniowy 16/20/24/32 px. Makiety pokazują układ, bez ikon.
- **Pusty stan:** co to za miejsce i co zrobić. „Brak zakończonych zadań. Wynik kopiowania i instalacji pojawi się tutaj.”
- **Ładowanie:** do 0,7 s nic, potem tekst z nazwą operacji w miejscu treści; „Przerwij” od 3 s.
- **Błąd:** pod polem albo na górze treści, z nazwą operacji i jedną akcją.
- **Postęp:** wartość, gdy jest znana („3 z 8”), w innym razie pasek bez wartości i czas trwania.
- **Motyw ciemny:** technicznie możliwy, lecz WinForms nie zmienia pasków przewijania, list rozwijanych i menu. Polecam najpierw motyw jasny i wysoki kontrast, a ciemny dopiero w etapie 5.

### 7.7. Implementacja stylu i elastycznego układu

Kod uruchomiłem pod Wine w PowerShell 7.4.6 w motywie jasnym i ciemnym, bez błędów. Użyta składnia jest zgodna z Windows PowerShell 5.1, ale na 5.1 trzeba ją jeszcze sprawdzić.

```powershell
# UI\Theme.ps1 - Windows PowerShell 5.1
Add-Type -AssemblyName System.Windows.Forms, System.Drawing

function New-AppTheme([switch]$Dark) {
    $hex = { param($h) [System.Drawing.ColorTranslator]::FromHtml($h) }
    if ([System.Windows.Forms.SystemInformation]::HighContrast) {
        $sys = [System.Drawing.SystemColors]
        $c = @{ Back=$sys::Window; Surface=$sys::Window; Text=$sys::WindowText; Muted=$sys::WindowText; Border=$sys::WindowText
                Accent=$sys::Highlight; OnAccent=$sys::HighlightText; Success=$sys::WindowText; Warning=$sys::WindowText; Danger=$sys::WindowText }
    } elseif ($Dark) {
        $c = @{ Back=(& $hex '#1F1F1F'); Surface=(& $hex '#2B2B2B'); Text=(& $hex '#F3F3F3'); Muted=(& $hex '#B8B8B8'); Border=(& $hex '#4A4A4A')
                Accent=(& $hex '#2E9E57'); OnAccent=(& $hex '#0B1F12'); Success=(& $hex '#6CCB8A'); Warning=(& $hex '#F2C04D'); Danger=(& $hex '#FF8A80') }
    } else {
        $c = @{ Back=(& $hex '#F7F8F7'); Surface=(& $hex '#FFFFFF'); Text=(& $hex '#1B1F1C'); Muted=(& $hex '#5A635D'); Border=(& $hex '#C9D1CB')
                Accent=(& $hex '#185C2E'); OnAccent=(& $hex '#FFFFFF'); Success=(& $hex '#1E7A3C'); Warning=(& $hex '#8A5A00'); Danger=(& $hex '#B3261E') }
    }
    $base = [System.Drawing.SystemFonts]::MessageBoxFont
    @{
        Color = $c
        Font  = @{
            Body  = New-Object System.Drawing.Font($base.FontFamily, 9)
            Title = New-Object System.Drawing.Font($base.FontFamily, 12, [System.Drawing.FontStyle]::Bold)
            Mono  = New-Object System.Drawing.Font('Consolas', 9.5)
        }
        Space = @{ S = 4; M = 8; L = 12; XL = 16 }
    }
}

function Remove-AppTheme($theme) {
    foreach ($f in $theme.Font.Values) { $f.Dispose() }
}

function New-AppForm($theme, [string]$title, [int]$width, [int]$height, [switch]$Resizable) {
    $f = New-Object System.Windows.Forms.Form
    $f.SuspendLayout()
    $f.AutoScaleDimensions = New-Object System.Drawing.SizeF(96, 96)
    $f.AutoScaleMode = [System.Windows.Forms.AutoScaleMode]::Dpi
    $f.Font = $theme.Font.Body
    $f.Text = $title
    $f.BackColor = $theme.Color.Back
    $f.ForeColor = $theme.Color.Text
    $f.ClientSize = New-Object System.Drawing.Size($width, $height)
    $f.StartPosition = [System.Windows.Forms.FormStartPosition]::CenterScreen
    $f.Padding = New-Object System.Windows.Forms.Padding($theme.Space.XL)
    $f.MaximizeBox = [bool]$Resizable
    $f.MinimizeBox = $false
    if (-not $Resizable) { $f.FormBorderStyle = [System.Windows.Forms.FormBorderStyle]::FixedDialog }
    return $f
}

function New-AppLabel($theme, [string]$text, [ValidateSet('Body','Title','Muted','Success','Warning','Danger')][string]$Kind = 'Body') {
    $l = New-Object System.Windows.Forms.Label
    $l.AutoSize = $true
    $l.UseMnemonic = $false
    $l.Text = $text
    $l.Margin = New-Object System.Windows.Forms.Padding(0, $theme.Space.S, $theme.Space.M, $theme.Space.S)
    $l.Font = $(if ($Kind -eq 'Title') { $theme.Font.Title } else { $theme.Font.Body })
    if ($Kind -notin 'Body', 'Title') { $l.ForeColor = $theme.Color[$Kind] }
    return $l
}

function New-AppButton($theme, [string]$text, [ValidateSet('Primary','Secondary','Danger')][string]$Kind = 'Secondary') {
    $b = New-Object System.Windows.Forms.Button
    $b.Text = $text
    $b.AutoSize = $true
    $b.AutoSizeMode = [System.Windows.Forms.AutoSizeMode]::GrowAndShrink
    $b.MinimumSize = New-Object System.Drawing.Size(88, 32)
    $b.Padding = New-Object System.Windows.Forms.Padding($theme.Space.M, 0, $theme.Space.M, 0)
    $b.Margin = New-Object System.Windows.Forms.Padding($theme.Space.S)
    $b.FlatStyle = [System.Windows.Forms.FlatStyle]::Flat
    $b.FlatAppearance.BorderColor = $theme.Color.Border
    $b.BackColor = $theme.Color.Surface
    $b.ForeColor = $theme.Color.Text
    if ($Kind -eq 'Primary') { $b.BackColor = $theme.Color.Accent; $b.ForeColor = $theme.Color.OnAccent; $b.FlatAppearance.BorderColor = $theme.Color.Accent }
    if ($Kind -eq 'Danger')  { $b.ForeColor = $theme.Color.Danger; $b.FlatAppearance.BorderColor = $theme.Color.Danger }
    return $b
}
```

**Okno gniazdka: ze współrzędnych na `TableLayoutPanel`.** Dziś 12 kontrolek ma stałe położenie, np. `$btnSave.Location = New-Object System.Drawing.Point(314, 310)`. Po zmianie układ wynika z treści, a błędny zapis nie zamyka okna (UX-009). W programie teksty należy pobierać przez `T`.

```powershell
function New-SmartPlugForm($theme, [string]$address, [scriptblock]$Validate) {
    $form = New-AppForm $theme 'Gniazdko smart' 480 300 -Resizable
    $form.MinimumSize = New-Object System.Drawing.Size(420, 320)
    $grid = New-Object System.Windows.Forms.TableLayoutPanel
    $grid.Dock = 'Fill'
    $grid.ColumnCount = 2
    [void]$grid.ColumnStyles.Add((New-Object System.Windows.Forms.ColumnStyle([System.Windows.Forms.SizeType]::AutoSize)))
    [void]$grid.ColumnStyles.Add((New-Object System.Windows.Forms.ColumnStyle([System.Windows.Forms.SizeType]::Percent, 100)))

    $title = New-AppLabel $theme 'Wyłącz ładowanie gniazdkiem' 'Title'
    $grid.Controls.Add($title, 0, 0); $grid.SetColumnSpan($title, 2)

    $cmb = New-Object System.Windows.Forms.ComboBox
    $cmb.DropDownStyle = 'DropDownList'; $cmb.Dock = 'Fill'; $cmb.AccessibleName = 'Typ gniazdka'
    [void]$cmb.Items.AddRange(@('Shelly Gen1', 'Shelly Gen2+', 'Tasmota', 'Home Assistant')); $cmb.SelectedIndex = 0
    $grid.Controls.Add((New-AppLabel $theme 'Typ gniazdka'), 0, 1); $grid.Controls.Add($cmb, 1, 1)

    $tb = New-Object System.Windows.Forms.TextBox
    $tb.Dock = 'Fill'; $tb.Text = $address; $tb.AccessibleName = 'Adres gniazdka'
    $grid.Controls.Add((New-AppLabel $theme 'Adres'), 0, 2); $grid.Controls.Add($tb, 1, 2)

    $err = New-AppLabel $theme '' 'Danger'
    $grid.Controls.Add($err, 1, 3)

    $filler = New-Object System.Windows.Forms.Panel; $filler.Dock = 'Fill'
    for ($i = 0; $i -lt 4; $i++) { [void]$grid.RowStyles.Add((New-Object System.Windows.Forms.RowStyle([System.Windows.Forms.SizeType]::AutoSize))) }
    [void]$grid.RowStyles.Add((New-Object System.Windows.Forms.RowStyle([System.Windows.Forms.SizeType]::Percent, 100)))
    $grid.Controls.Add($filler, 0, 4)

    $buttons = New-Object System.Windows.Forms.FlowLayoutPanel
    $buttons.Dock = 'Bottom'; $buttons.FlowDirection = 'RightToLeft'; $buttons.AutoSize = $true; $buttons.WrapContents = $false
    $cancel = New-AppButton $theme 'Anuluj'; $cancel.DialogResult = 'Cancel'
    $save = New-AppButton $theme 'Zapisz' 'Primary'
    # Bez DialogResult na przycisku: okno zamyka sie dopiero po poprawnej walidacji
    $save.Add_Click({
        $problem = & $Validate $cmb.SelectedIndex $tb.Text
        if ($problem) { $err.Text = $problem; [void]$tb.Focus(); return }
        $form.DialogResult = 'OK'
    }.GetNewClosure())
    $buttons.Controls.Add($cancel); $buttons.Controls.Add($save)
    $form.Controls.Add($grid); $form.Controls.Add($buttons)
    $form.AcceptButton = $save; $form.CancelButton = $cancel
    $form.ResumeLayout($true)
    return $form
}
```

Użycie i zwolnienie zasobów:

```powershell
$theme = New-AppTheme
$types = 'Shelly1', 'Shelly2', 'Tasmota', 'HomeAssistant'
$form = New-SmartPlugForm $theme $script:PlugHost {
    param($index, $address)
    if (-not (Get-SmartPlugRequest $types[$index] $address $script:PlugEntity $false)) { T 'PlugBadConfig' }
}
try { $result = $form.ShowDialog() } finally { $form.Dispose(); Remove-AppTheme $theme }
```

Przykład pokazuje samą zasadę: pełne okno potrzebuje jeszcze pól encji i tokenu Home Assistant, widocznych tylko dla tego typu, oraz przycisków testu. W programie motyw powinien powstać raz przy starcie i zostać zwolniony przy wyjściu, a nie dla każdego okna.

### 7.8. Macierz DPI i dostępność

Wszystkie pola są **do wykonania**; sprawdziłem tylko 1366×768 przy 100% pod Wine.

| Rozdzielczość | 100% | 125% | 150% | 175% | 200% |
|---|---|---|---|---|---|
| 1366 × 768 | Wine: bez ucięć | instalator, zgodność | — | — | — |
| 1920 × 1080 | wszystkie | wszystkie | wszystkie | — | — |
| 2560 × 1440 | — | wszystkie | wszystkie | wszystkie | — |
| 3840 × 2160 | — | — | wszystkie | — | wszystkie |

Dodatkowo: przeniesienie okna między monitorami 100% i 150%; czcionka systemowa 150%; nazwa telefonu 40 znaków; ścieżka 200 znaków; każde okno w PL i EN.

Kolejność prac przy DPI: najpierw kontenery i `AutoScaleMode = Dpi` we wszystkich oknach, potem `SetProcessDPIAware()` na samym początku skryptu, przed pierwszym oknem. Odwrotna kolejność dałaby ostre, ale źle ułożone okna.

| Dostępność | Stan | Działanie |
|---|---|---|
| Kontrast | Kolory systemowe, więc dobry; stan w menu wyszarzony | Stan jako aktywna pozycja otwierająca panel |
| Klawiatura | Enter i Esc działają w większości okien; listy raportów bez skrótów | Skróty literowe, `TabIndex` w kolejności czytania |
| Nazwy kontrolek | 2 z 15 okien | W fabryce kontrolek |
| Rozmiar celów | Przyciski ok. 24–34 px | Co najmniej 32 px |
| Wysoki kontrast | Jedno miejsce w kodzie | Obsługa w `New-AppTheme` |
| Barwy | Ikony różni głównie kolor | Cztery kształty z tabeli stanów |

### 7.9. Poprawione komunikaty

| Miejsce | Dziś | PL | EN |
|---|---|---|---|
| Stary adres Wi-Fi (`OfflineBody`) | „Automatycznie restartuję serwer ADB...” | „Telefon 192.168.1.50 przestał odpowiadać. Usunąłem stare połączenie. Włącz Wi-Fi w telefonie i połącz ponownie.” | “The phone at 192.168.1.50 stopped responding. The old connection was removed. Turn on Wi-Fi on the phone and connect again.” |
| Brak ADB (`AdbHungBody`) | „Serwer ADB zawiesił się. Automatyczny restart...” | „Nie znaleziono adb.exe w {0}. Wskaż plik w Ustawienia ▸ Narzędzia.” | “adb.exe was not found in {0}. Select it in Settings ▸ Tools.” |
| Nieudane odcięcie (`RestorePending`) | „Sprawdź zasilanie i użyj opcji wznowienia ładowania na właściwym urządzeniu.” | „Bateria ma {0}%, ale nie udało się wyłączyć ładowania ({1}). Odłącz ładowarkę.” | “Battery is at {0}%, but charging could not be stopped ({1}). Unplug the charger.” |
| Zajęty program (`BusyJobs`) | „Najpierw zakończ aktywne nagrania, raporty i transfery. Sprawdź panel zadań.” | „Trwa: {0}. Możesz poczekać albo przerwać to w panelu zadań.” | “In progress: {0}. You can wait or stop it in the jobs panel.” |
| Parowanie bez portu (`PairOkOnlyBody`) | „Parowanie z {0} powiodło się. Jeśli podałeś port połączenia, połączysz się automatycznie.” | „Sparowano z {0}. Aby się połączyć, wybierz telefon na liście Wi-Fi.” | “Paired with {0}. To connect, choose the phone in the Wi-Fi list.” |
| Kabel przy Wi-Fi (`WifiNeedUsb`) | „…upewnij się, że ikona jest zielona” | „Podłącz telefon kablem i poczekaj na stan „Połączono, USB”. Potem spróbuj ponownie.” | “Connect the phone by cable and wait for “Connected, USB”. Then try again.” |
| Aktualizacja (`UpdNewAvailAuto`) | „TAK = Pobierz… NIE = Otwórz stronę… ANULUJ = Zamknij” | „Dostępna jest wersja {0}. Ustawienia zostaną zachowane.” Przyciski: „Zaktualizuj”, „Co nowego”, „Później” | “Version {0} is available. Your settings will be kept.” Buttons: “Update”, “What’s new”, “Later” |
| Pamięć telefonu (`MenuOpenPhone`) | „Otwórz Phone (Pamięć telefonu)” | „Otwórz pamięć telefonu” | “Open phone storage” |

### 7.10. Technologia interfejsu

Skala 1–10; **wyżej zawsze znaczy lepiej**, także dla kosztu, pamięci i ryzyka. To ocena ekspercka dla projektu jednej osoby, nie pomiar.

| Kryterium | PS + WinForms bez zmian | PS + WinForms ze wspólnym stylem | PS + WPF | C# + WPF | C# + WinUI 3 |
|---|---:|---:|---:|---:|---:|
| Koszt migracji | 10 | 8 | 5 | 3 | 2 |
| Łatwość utrzymania | 4 | 6 | 5 | 8 | 7 |
| Możliwości wizualne | 3 | 5 | 8 | 9 | 10 |
| Obsługa DPI | 3 | 6 | 8 | 9 | 10 |
| Dostępność | 4 | 6 | 7 | 8 | 9 |
| Wydajność | 5 | 6 | 5 | 8 | 8 |
| Zużycie pamięci | 6 | 6 | 5 | 7 | 5 |
| Integracja z ADB | 7 | 8 | 7 | 9 | 9 |
| Dystrybucja i instalacja | 9 | 9 | 8 | 6 | 4 |
| Zgodność z Windows 10 i 11 | 9 | 9 | 9 | 9 | 7 |
| Ryzyko regresji | 8 | 7 | 5 | 3 | 2 |
| Dalszy rozwój | 3 | 6 | 6 | 9 | 9 |
| **Suma (120)** | **71** | **82** | **78** | **88** | **82** |

C# z WPF ma najwyższą sumę, ale prawie cała przewaga dotyczy korzyści po migracji, a koszt i ryzyko wypadają najsłabiej obok WinUI 3. Dla jednej osoby z działającym produktem najlepszy jest teraz **WinForms ze wspólnym stylem**. Do C# i WPF warto wrócić, gdy spełnione będą dwa warunki: podział źródeł i testy z etapu 4 są gotowe, a panel urządzenia napotka konkretne ograniczenie WinForms. Wtedy pierwszy przeniósłbym sam panel, zostawiając logikę w PowerShell.

---

## 8. Quick wins

| Kolejność | Zmiana | Korzyść | Nakład | Ryzyko | Powiązane ID |
|---:|---|---|---|---|---|
| 1 | Odczyt baterii w tle zamiast okna oczekiwania | Koniec przerywania pracy | M | Średnie | TECH-001 |
| 2 | Alarm także po nieudanym odcięciu | Limit ładowania spełnia obietnicę | S | Niskie | TECH-002 |
| 3 | Osobny parser linii ADB | Poprawne Wi-Fi, recovery i sideload | S | Niskie | TECH-003 |
| 4 | Warunek `$null -ne` w `T` i podwójne `&` w EN | Znikają dwie widoczne usterki tekstu | XS | Niskie | TECH-015, UX-005 |
| 5 | Limit ładowania domyślnie wyłączony | Brak niespodziewanego alarmu | XS | Niskie | PRODUCT-001 |
| 6 | Sprawdzanie wyniku „Zatrzymaj bieżącą” i domyślne „Nie” | Prawdziwe komunikaty | XS | Niskie | PRODUCT-004 |
| 7 | `-ExecutionPolicy Bypass` i kontrola startu w EXE | EXE działa na domyślnym Windows | XS | Niskie | TECH-008 |
| 8 | Skróty Menu Start w deinstalatorze | Czyste usunięcie | XS | Niskie | TECH-014 |
| 9 | Model i bateria na początku dymku ikony | Najważniejsza informacja zawsze widoczna | XS | Niskie | UX-007 |
| 10 | README.md z trzema krokami i licencja | Zrozumiały start projektu | S | Niskie | PRODUCT-006 |

Pierwsza pozycja nie jest mała, ale bez niej pozostałe zmiany będą mało odczuwalne.

---

## 9. Plan rozwoju

Nakład dla jednej osoby po godzinach, orientacyjnie: XS do 1 h, S do 1 dnia, M 2–4 dni, L 1–2 tygodnie, XL ponad 2 tygodnie.

### Etap 1 — Stabilizacja (wydania 2.8.1 i 2.8.2)

- **Zakres:** 2.8.1 — TECH-001, TECH-002, TECH-003, TECH-005, TECH-015, PRODUCT-001, PRODUCT-004, UX-005. 2.8.2 — TECH-004, TECH-007, TECH-008, TECH-012, TECH-014, TECH-017 i próba uruchomienia z atrapą (TECH-010).
- **Nakład:** 2–3 tygodnie.
- **Zależności:** TECH-010 korzysta z TECH-001. Pozostałe niezależne.
- **Ryzyka:** przeniesienie baterii do tła zmienia kolejność zdarzeń przy podłączaniu telefonu.
- **Zakończenie:** 5 minut z ADB opóźnionym o 1 s bez okna; komplet testów z sekcji 5.2 zaliczony w PowerShell 5.1; próba na jednym prawdziwym telefonie.
- **Efekt:** program przestaje przeszkadzać, a limit i Wi-Fi działają zgodnie z opisem.

### Etap 2 — Ergonomia i informacja zwrotna (2.9)

- **Zakres:** TECH-006, TECH-009, TECH-013, TECH-018, PRODUCT-002, PRODUCT-003, PRODUCT-006, PRODUCT-007, PRODUCT-008, UX-003, UX-007, UX-009.
- **Nakład:** 3–4 tygodnie.
- **Zależności:** TECH-001 i TECH-004 z etapu 1.
- **Ryzyka:** przerywanie zadań może zostawić niepełne pliki.
- **Zakończenie:** każde zadanie poza sideload da się przerwać; każdy błąd nazywa operację i następny krok.
- **Efekt:** użytkownik zawsze wie, co się dzieje i jak zareagować.

### Etap 3 — Modernizacja GUI (3.0)

- **Zakres:** UX-008, UX-002, UX-004, UX-001, UX-006, UX-010, PRODUCT-005. Kolejność: styl → okna → dostępność → panel → skrócone menu.
- **Nakład:** 5–7 tygodni.
- **Zależności:** wspólny styl przed panelem; TECH-005 przed nową listą aplikacji.
- **Ryzyka:** przyzwyczajenia obecnych użytkowników. Przez jedno wydanie zostawić „Klasyczne menu” w ustawieniach.
- **Zakończenie:** macierz DPI wykonana na Windows; menu ma najwyżej 10 pozycji; żadna funkcja nie zniknęła.
- **Efekt:** spójny program, który można poznać bez instrukcji.

### Etap 4 — Refaktoryzacja (3.1, małymi krokami od etapu 2)

- **Zakres:** TECH-011, TECH-016 i rozszerzenie testów z sekcji 5.2.
- **Nakład:** 4–6 tygodni, rozłożone.
- **Zależności:** próba uruchomienia z TECH-010 jako siatka bezpieczeństwa.
- **Ryzyka:** przeniesienie ustawień między folderami.
- **Zakończenie:** źródła w `src/`, wydanie nadal jednym plikiem, ten sam zbiór funkcji po złożeniu.
- **Efekt:** dla użytkownika mniej regresji i szybsze poprawki.

### Etap 5 — Rozwój strategiczny

- **Zakres:** nazwy własne i limit dla każdego telefonu; motyw ciemny; wyszukiwarka poleceń w panelu; ocena WPF według warunków z sekcji 7.10.
- **Nakład:** L–XL, zależnie od wyboru.
- **Zależności:** etapy 3 i 4 oraz głosy użytkowników, np. zgłoszenia na GitHubie.
- **Ryzyka:** dokładanie funkcji szybciej niż ich utrzymanie.
- **Zakończenie:** każda nowa funkcja ma opisany problem, test i właściwe miejsce w panelu.
- **Efekt:** rozwój wynikający z potrzeb, a nie z liczby możliwości ADB.

Kolejność różni się od promptu w jednym: część refaktoryzacji (parser, zapytania w tle) idzie już w etapie 1, bo bez niej nie da się naprawić najważniejszych błędów.

---

## 10. Rekomendacja końcowa

1. **Czy jest gotowy do codziennego użytku?** Funkcjonalnie tak, ale 2.8.0 jeszcze nie: okno z TECH-001 będzie przeszkadzać. Po 2.8.1 — tak.
2. **Czy jest wystarczająco bezpieczny i stabilny?** Bezpieczny tak jak na narzędzie tej skali. Stabilność wymaga etapu 1. Na limicie ładowania nie należy polegać do czasu naprawy TECH-002 i TECH-006.
3. **Czy architektura pozwala na rozwój?** Na małe zmiany tak. Przed większymi potrzebne są próba uruchomienia w CI i podział źródeł.
4. **Czy liczba funkcji jest ergonomiczna?** Liczba może zostać, forma nie. 96 poleceń nie powinno mieszkać w menu zasobnika.
5. **Czy wygląda profesjonalnie?** Jeszcze nie. Wygląda jak sprawne narzędzie autora: rzetelne treści, surowe i niejednolite okna.
6. **Czy zostać przy PowerShell i WinForms?** Tak, ze wspólnym stylem i skalowaniem.
7. **Trzy zmiany o największym wpływie?** Odczyty w tle (TECH-001 i TECH-006), prawdziwe komunikaty o błędach (TECH-002, TECH-004, UX-003), panel urządzenia (UX-001).
8. **Czego teraz nie robić?** Przepisywania na C#, motywu ciemnego, kolejnych integracji i formatów, rozbudowanego kreatora.
9. **Kolejny etap?** Wydanie 2.8.1 z ośmioma poprawkami z etapu 1, potem 2.8.2 z instalacją i testem uruchomieniowym.
10. **Co zachować?** Przypisanie zadań do numeru seryjnego i generacji; ocenę ryzyka pakietów i domyślne „Nie”; aktualizację z sumą, sygnałem startu i cofnięciem; zapis atomowy i `charging-recovery.json`; ochronę tokenu; sprawdzanie rozmiaru nagrania przed usunięciem z telefonu; zgodność słowników PL i EN pilnowaną testem; jeden plik wydania.

> **Dla właściciela projektu:** zacznij od `Get-BatteryTelemetry`. Przenieś ten jeden odczyt do tła według przykładu z TECH-001 i dodaj test, który uruchamia program z wolną atrapą ADB i sprawdza, że nie pojawia się żadne okno. Ta zmiana usuwa najbardziej dokuczliwą usterkę i daje wzorzec dla kilku następnych poprawek.

---

### Załącznik — jak powstały dowody

| Próba | Środowisko | Wynik |
|---|---|---|
| Parser PowerShell | PowerShell 7.4.6 | 0 błędów, 190 funkcji |
| PSScriptAnalyzer 1.24.0, wszystkie poziomy | PowerShell 7.4.6 | 476 wskazań: 0 błędów; 337 informacji o argumentach pozycyjnych, 56 pustych `catch`, reszta drobna |
| Istniejące testy Pester 5.7.1 | Wine 9 | 54 z 56; dwa niepowodzenia przez brak składników Windows w środowisku |
| Pełna aplikacja z atrapą ADB | Wine 9, 50 s | TECH-001 odtworzone; po poprawce na kopii brak okna przy baterii |
| Limit, stany ADB, zatrzymanie aplikacji, menedżer | Wine 9, funkcje z atrapami | TECH-002 do TECH-006, PRODUCT-004 odtworzone |
| Deinstalator i blokada instalatora | Wine 9, osobny profil | TECH-007, TECH-014 odtworzone |
| Paczka wydania 2.8.0 | Porównanie plików | Suma zgodna, 11 plików identycznych z repozytorium, 12. to budowany EXE |

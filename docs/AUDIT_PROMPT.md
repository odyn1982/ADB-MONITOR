# ADB Monitor — Comprehensive Technical, Product & UI/UX Audit

## 1. Rola i cel audytu

Wciel się w rolę interdyscyplinarnego zespołu ekspertów posiadających
kompetencje w następujących dziedzinach:

- Principal Software Architect
- Senior PowerShell & Windows Desktop Engineer
- Android / ADB Integration Engineer
- Application Security Engineer
- Senior Product Designer
- Senior UI/UX Designer specjalizujący się w aplikacjach desktopowych
- QA Automation Engineer

Przeprowadź kompleksowy, krytyczny i oparty na dowodach audyt
repozytorium ADB-MONITOR.

Repozytorium:
https://github.com/odyn1982/ADB-MONITOR

Przeanalizuj najnowszy dostępny kod gałęzi `main`.

Twoim celem jest ustalenie, jak rozwijać ADB Monitor w kierunku
stabilnego, bezpiecznego, ergonomicznego i atrakcyjnego wizualnie
produktu desktopowego, który realnie ułatwia codzienną obsługę
urządzeń z Androidem.

Oceń aplikację w trzech równoważnych obszarach:

| Obszar | Waga |
|---|---:|
| A. Kod i architektura | 33⅓% |
| B. Wartość użytkowa i funkcjonalność | 33⅓% |
| C. Estetyka i użyteczność GUI | 33⅓% |

Każdy obszar wymaga równie szczegółowej analizy, konkretnych
dowodów oraz propozycji wdrożenia poprawek.

Nie ograniczaj audytu do przeglądu składni PowerShell.

Traktuj ADB Monitor jako rzeczywisty produkt przeznaczony
do wielogodzinnej pracy w środowisku Windows.

Raport przygotuj w języku polskim.

---

## 2. Kontekst projektu

Punktem odniesienia jest [kod z 9b967a09](https://github.com/odyn1982/ADB-MONITOR/tree/9b967a090fab5052a8d3ce2841f409e81a554c22). W raporcie podaj pełny SHA badanego stanu i linki do odpowiednich wierszy w tym commicie.

**Kod i scenariusze weryfikacji**

W wersji 3.0.0 (`src/01-State.ps1`) prześledź start od `src/01-Bootstrap.ps1` po `src/90-Main.ps1`. W `src/05-Transport.ps1`, `src/05-Async.ps1` i `src/24-Jobs.ps1` sprawdź, co dzieje się z wynikiem zlecenia po zmianie urządzenia. Porównaj stan po `Resume-AfterSleep` i `Close-ForSessionEnd` (`src/26-Lifecycle.ps1`). Sprawdź ochronę pakietów w `src/20-PackageSafety.ps1` przed działaniem z menedżera aplikacji.

W Windows PowerShell porównaj `.\build\Merge-Source.ps1 -Check` i `.\build\Test-Source.ps1` z `.github/workflows/ci.yml`. Zestaw pokrycie `tests/AdbMonitor.Tests.ps1` z próbami `tests/Run-Smoke.ps1` i `tests/Install-Smoke.ps1` dla języków macierzy CI. Sprawdź budowanie programu uruchamiającego w `build/Build-Launcher.ps1` i zasady pakowania w `.github/workflows/release.yml`. Próby instalacji ogranicz do odizolowanej maszyny.

**Widoki do porównania**

Porównaj wybór urządzenia w `New-TrayMenu` i `New-PanelMenu` (`src/09-Menu.ps1`) z `New-PanelForm`, `Select-PanelDevice` i `Update-JobsBox` (`src/09-Panel.ps1`). Na makietach pokaż dwa telefony tego samego modelu, zadanie w toku i utratę połączenia. Wskaż, po czym użytkownik rozpoznaje adresata operacji w `Show-AppManagerDialog` (`src/13-AppManager.ps1`). Uwzględnij teksty w `src/02-Strings.ps1` oraz kontrolki ustawień i diagnostyki.

Wersja odniesienia to 3.0.0.
Zweryfikuj go względem aktualnego kodu przed rozpoczęciem audytu.

### 2.1. Charakterystyka aplikacji

ADB Monitor jest narzędziem działającym w zasobniku systemowym
Windows, przeznaczonym do monitorowania i obsługi urządzeń
z Androidem.

Aplikacja udostępnia między innymi:

- Automatyczne wykrywanie urządzeń Android.
- Obsługę wielu urządzeń.
- Monitorowanie połączenia USB i ADB Wi-Fi.
- Parowanie bezprzewodowe i wykrywanie usług mDNS.
- Monitorowanie baterii i kondycji akumulatora.
- Automatyzację limitów ładowania.
- Integrację z inteligentnymi gniazdkami.
- Zarządzanie aplikacjami i uprawnieniami.
- Instalowanie APK oraz pakietów wieloczęściowych.
- Przesyłanie plików i zawartości schowka.
- Obsługę przeciągania i upuszczania plików.
- Wykonywanie zrzutów ekranu.
- Nagrywanie ekranu i integrację ze scrcpy.
- Konwersję materiałów wideo przez FFmpeg.
- Obsługę logcat, dmesg i bugreport.
- Monitorowanie awarii aplikacji Android.
- Integrację z Shizuku i Porter.
- Reverse tethering przez gnirehtet.
- Diagnostykę oraz aktualizacje aplikacji i narzędzi.
- Interfejs w językach polskim i angielskim.

Zweryfikuj faktyczny zakres implementacji każdej funkcji,
jej dostępność oraz dojrzałość.

### 2.2. Stack technologiczny

Uwzględnij specyfikę następujących technologii:

- Windows PowerShell 5.1.
- .NET Framework.
- System.Windows.Forms.
- System.Drawing.
- NotifyIcon i ContextMenuStrip.
- Timery Windows Forms.
- Zewnętrzne procesy systemowe.
- Android Debug Bridge.
- scrcpy.
- FFmpeg.
- gnirehtet.
- aapt2.
- bundletool i Java.
- Pester 5.
- PSScriptAnalyzer.
- GitHub Actions.
- Skrypty instalacyjne Windows.

Sprawdź rzeczywiste wersje, zależności i wymagania
kompatybilności w aktualnym repozytorium.

### 2.3. Kluczowe pliki

Rozpocznij analizę od następujących plików:

| Plik | Przedmiot analizy |
|---|---|
| `adb_monitor.ps1` | Wynik scalania źródeł z katalogu `src/` |
| `Install_ADB_Monitor.bat` | Instalacja i konfiguracja |
| `tests/AdbMonitor.Tests.ps1` | Testy automatyczne |
| `.github/workflows/ci.yml` | Kontrola jakości i CI |
| `build/Render-InstallerPreview.ps1` | Podgląd instalatora |
| `build/Sign-Scripts.ps1` | Podpisywanie skryptów |
| `INSTRUKCJA.txt` | Dokumentacja polska |
| `README_EN.txt` | Dokumentacja angielska |
| `CHANGELOG.md` | Historia produktu |
| `tools/README_TOOLS.txt` | Zależności zewnętrzne |

Przeanalizuj również pozostałe istotne pliki, które znajdziesz
w aktualnej strukturze projektu.

Nie zakładaj, że powyższa lista jest kompletna lub nadal aktualna.

---

## 3. Metodyka audytu

Przed sformułowaniem wniosków wykonaj następujące czynności.

1. Ustal analizowaną gałąź, pełny SHA commita i wersję aplikacji.
2. Przeanalizuj strukturę katalogów oraz zależności.
3. Przeczytaj dokumentację użytkownika i historię zmian.
4. Prześledź uruchamianie, działanie i zamykanie aplikacji.
5. Zidentyfikuj model stanu oraz przepływ danych.
6. Zmapuj funkcje, okna dialogowe i strukturę menu.
7. Przeanalizuj testy automatyczne i konfigurację CI.
8. Porównaj zachowanie wynikające z kodu z dokumentacją.
9. Jeżeli środowisko na to pozwala, wykonaj bezpieczne testy
   dynamiczne i wizualne.
10. Przygotuj raport wraz z planem wdrożenia rekomendacji.

Wyraźnie rozróżniaj:

- **Potwierdzone** — problem jednoznacznie wynika z kodu
  lub został zaobserwowany podczas testu.
- **Prawdopodobne** — istnieje konkretna przesłanka,
  ale wymagane jest potwierdzenie.
- **Hipoteza projektowa** — potencjalne usprawnienie
  wymagające walidacji z użytkownikami.
- **Niezweryfikowane** — brak środowiska lub danych
  potrzebnych do oceny.

Nie wymyślaj wyników testów, pomiarów, numerów linii,
wyglądu okien ani zachowania aplikacji.

Jeżeli nie możesz uruchomić GUI, przeprowadź analizę statyczną
i dokładnie opisz ograniczenia takiej oceny.

Audyt wykonuj w trybie tylko do odczytu względem repozytorium.

Nie modyfikuj kodu, nie wykonuj commitów i nie publikuj zmian.
Nie wykonuj operacji zmieniających stan rzeczywistego telefonu,
komputera ani urządzeń IoT bez odrębnej zgody.

Do testów wykorzystuj izolowane środowisko, emulator,
kontrolowane dane testowe i atrapy zależności.

---

# CZĘŚĆ A — TECH REVIEW

## 4. Architektura i jakość kodu

Przeanalizuj jednostki źródłowe w `src/` i wynik ich scalania w `adb_monitor.ps1`. Wskazuj miejsca poprawek w plikach źródłowych. Oceń kolejność załadowania funkcji i wspólny zakres stanu.

Zweryfikuj, jaki wpływ ma obecna organizacja kodu na:

- Czytelność.
- Utrzymywalność.
- Testowalność.
- Rozszerzalność.
- Izolację błędów.
- Ryzyko regresji.
- Czas wdrażania nowych funkcji.

### 4.1. Podział odpowiedzialności

Sprawdź:

- Rozdzielenie GUI od logiki aplikacji.
- Rozdzielenie logiki ADB od zarządzania procesami.
- Wykorzystanie zmiennych `$script:` i stanu współdzielonego.
- Zależności między funkcjami.
- Powielanie kodu.
- Ukryte efekty uboczne.
- Kolejność inicjalizacji.
- Spójność nazewnictwa.
- Obsługę konfiguracji i lokalizacji.
- Funkcje wykonujące zbyt wiele niezależnych zadań.
- Fragmenty martwego lub przestarzałego kodu.

Przygotuj diagram aktualnej architektury w Mermaid.

Na diagramie wskaż granice między transportem, zadaniami, bieżącym stanem urządzeń i obsługą okien. Wybierz miejsca, w których zmiana kolejności scalania mogłaby zmienić zachowanie. Oceń, czy dalszy podział jest uzasadniony.

Uzasadnij granice modułów, sposób przekazywania stanu,
obsługę zdarzeń i zgodność z PowerShell 5.1.

Porównaj korzyści refaktoryzacji z kosztami zwiększenia
złożoności dystrybucji i utrzymania aplikacji.

---

## 5. Wydajność, współbieżność i stabilność

Przeanalizuj w szczególności funkcje:

- `Invoke-Adb`
- `Invoke-AdbUtf8`
- `Invoke-ToolCapture`
- `Start-AdbChain`
- `Start-AdbChainStep`
- `Complete-AdbChain`
- `Update-BackgroundAdbTasks`
- `Stop-AllBackgroundAdbTasks`
- `Invoke-BackgroundPoll`
- `Start-DeviceTracker`
- `Update-DeviceTracker`
- `Stop-DeviceTracker`
- `Update-AdbStatus`
- `Invoke-InDialog`
- `Close-AppCleanly`

### 5.1. Responsywność

Sprawdź:

- Czy operacje synchroniczne blokują wątek GUI.
- Czy intensywne operacje ADB uniemożliwiają obsługę menu.
- Czy wywołania timerów mogą się wzajemnie zakłócać.
- Czy aplikacja wykonuje zbędne zapytania do urządzeń.
- Jak współpracują `adb track-devices` i okresowe odpytywanie.
- Jakie są mechanizmy timeout, retry i anulowania.
- Jak zachowuje się aplikacja przy niedostępnym ADB.
- Czy aktualizacja stanu może nadpisać nowsze dane.
- Czy operacja rozpoczęta dla jednego urządzenia może zostać
  błędnie wykonana dla innego po zmianie aktywnego urządzenia.

Oceń zasadność zastosowania runspace, kolejek zadań,
mechanizmów asynchronicznych i kontrolowanego odświeżania UI.

Uwzględnij wymagania Windows Forms dotyczące dostępu
do kontrolek z właściwego wątku.

### 5.2. Zarządzanie zasobami

Zweryfikuj cykl życia:

- Obiektów `System.Diagnostics.Process`.
- Timerów.
- Formularzy i kontrolek.
- Powiązań zdarzeń.
- Obiektów Icon, Bitmap, Image, Graphics, Font, Brush i Pen.
- Uchwytów natywnych Windows.
- Plików tymczasowych i strumieni.
- Procesów adb, scrcpy, FFmpeg i gnirehtet.
- Procesów monitorujących logcat i awarie aplikacji.

Sprawdź poprawność użycia `Dispose()`, `Close()`,
`finally` i zwalniania zasobów natywnych.

Przeanalizuj ryzyko wzrostu zużycia pamięci, liczby uchwytów
i pozostawiania osieroconych procesów po wielogodzinnej pracy.

### 5.3. Scenariusze wydajnościowe

Zaproponuj powtarzalne pomiary dla następujących sytuacji:

- Uruchomienie aplikacji.
- 30 minut bez podłączonego urządzenia.
- 8 godzin pracy z telefonem.
- Wielokrotne podłączanie i odłączanie telefonu.
- Obsługa kilku urządzeń jednocześnie.
- Wielokrotne otwieranie i zamykanie formularzy.
- Pobranie listy 500 aplikacji.
- Przesyłanie dużego pliku.
- Jednoczesne nagrywanie i monitorowanie logów.
- Uśpienie oraz wznowienie systemu Windows.

Uwzględnij CPU, pamięć prywatną, liczbę procesów,
uchwyty GDI/USER, opóźnienie UI oraz czas wykonania operacji.

Oddziel rzeczywiste pomiary od proponowanych budżetów wydajności.

---

## 6. Obsługa błędów i przypadków brzegowych

Przeanalizuj zachowanie aplikacji w sytuacjach:

- Brak `adb.exe`.
- Niekompatybilna wersja narzędzia.
- Brak opcjonalnej zależności.
- Telefon w stanie `unauthorized`.
- Telefon w stanie `offline`.
- Kilka urządzeń o identycznej nazwie modelu.
- Utrata połączenia Wi-Fi.
- Odłączenie USB podczas operacji.
- Brak wymaganych uprawnień.
- Brak roota, Shizuku lub Porter.
- Uszkodzony plik konfiguracji.
- Brak miejsca na dysku.
- Ścieżki zawierające spacje i znaki Unicode.
- Niedostępność GitHub API.
- Niepowodzenie aktualizacji.
- Zamknięcie aplikacji podczas pracy procesu w tle.

Sprawdź, czy użytkownik otrzymuje odpowiedź na trzy pytania:

1. Co się wydarzyło?
2. Jaki jest skutek?
3. Co można teraz zrobić?

Wskaż miejsca, w których błędy są ignorowane,
ukrywane lub obsługiwane zbyt ogólnie.

---

## 7. Bezpieczeństwo i prywatność

Przeprowadź defensywny przegląd bezpieczeństwa kodu,
konfiguracji i procesu dystrybucji.

Uwzględnij w szczególności:

- `Normalize-AdbCommandArgs`
- `ConvertTo-WinCrtDoubleQuoted`
- `Invoke-Adb`
- `Invoke-ToolCapture`
- `Load-MonitorConfig`
- `Save-MonitorConfig`
- `Get-PlugToken`
- `Set-PlugToken`
- `Get-SmartPlugRequest`
- `Expand-ApkContainer`
- `Remove-TempDirSafe`
- `Invoke-SelfUpdate`
- `Get-ReleaseAssetSha256`
- `Update-ExternalTools`
- `Update-UadList`
- `Save-Diagnostics`

### 7.1. Granice zaufania

Oceń sposób przetwarzania danych pochodzących z:

- Podłączonego telefonu.
- Nazw pakietów Android.
- Schowka systemowego.
- Plików przeciąganych do GUI.
- Archiwów i pakietów instalacyjnych.
- Konfiguracji użytkownika.
- Zewnętrznych usług i API.
- Zewnętrznych programów wykonywalnych.

Sprawdź walidację, bezpieczne przekazywanie argumentów,
ograniczanie uprawnień i izolację operacji.

### 7.2. Sekrety i dane użytkownika

Zweryfikuj:

- Przechowywanie tokenów inteligentnych gniazdek.
- Ochronę danych konfiguracyjnych.
- Obecność sekretów w logach i diagnostyce.
- Ryzyko ujawnienia danych urządzenia.
- Retencję logów.
- Bezpieczeństwo plików tymczasowych.
- Prywatność zawartości schowka i powiadomień.

Oceń zasadność wykorzystania Windows DPAPI lub innych
mechanizmów systemowych do ochrony sekretów.

### 7.3. Aktualizacje i dystrybucja

Sprawdź:

- Integralność pobieranych plików.
- Weryfikację SHA-256.
- Autentyczność źródła aktualizacji.
- Podpisywanie skryptów.
- Zaufanie do zewnętrznych narzędzi.
- Zachowanie po przerwaniu aktualizacji.
- Możliwość bezpiecznego przywrócenia poprzedniej wersji.
- Zgodność paczki instalacyjnej z kodem źródłowym.

Przedstaw zalecenia naprawcze i bezpieczne testy regresji.

Nie publikuj sekretów ani instrukcji wykorzystania podatności.
Nie wykonuj aktywnych ataków na urządzenia lub usługi.

---

## 8. Testy i jakość procesu wytwarzania

Przeanalizuj:

- `tests/AdbMonitor.Tests.ps1`
- `.github/workflows/ci.yml`
- Skrypty budowania, podpisywania i instalacji.

Oceń aktualne podejście do testowania funkcji poprzez
ekstrakcję kodu z AST PowerShell.

Sprawdź, w jakim stopniu testy odzwierciedlają rzeczywiste
zachowanie aplikacji po jej uruchomieniu.

Uwzględnij:

- Testy jednostkowe.
- Testy integracyjne.
- Testy GUI.
- Testy lokalizacji PL/EN.
- Testy instalacji i aktualizacji.
- Testy zarządzania procesami.
- Testy obsługi wielu urządzeń.
- Testy przypadków brzegowych.
- Testy regresji.
- Testy długotrwałe.
- Analizę statyczną PSScriptAnalyzer.

Przygotuj tabelę brakujących testów uporządkowaną według ryzyka.

Dla najważniejszych braków przygotuj przykładowe testy Pester 5
z wykorzystaniem kontrolowanych danych i atrap zamiast
rzeczywistego telefonu.

Nie podawaj procentowego pokrycia kodu bez rzeczywistego pomiaru.

---

# CZĘŚĆ B — PRODUCT & UTILITY REVIEW

## 9. Wartość produktu

Oceń, czy ADB Monitor skutecznie rozwiązuje problemy
użytkowników urządzeń z Androidem.

Zidentyfikuj główne grupy użytkowników, przykładowo:

- Użytkownik okazjonalnie korzystający z ADB.
- Zaawansowany użytkownik Androida.
- Programista Android.
- Tester aplikacji.
- Osoba obsługująca wiele telefonów.
- Użytkownik automatyzujący ładowanie i diagnostykę.

Dla każdej grupy określ:

- Najważniejsze zadania.
- Częstotliwość korzystania.
- Wymaganą wiedzę techniczną.
- Najbardziej wartościowe funkcje.
- Największe bariery.
- Ryzyko popełnienia błędu.

Odpowiedz na pytania:

1. Jaką główną wartość dostarcza ADB Monitor?
2. Czy tę wartość można zrozumieć w ciągu pierwszej minuty?
3. Czy użytkownik oszczędza czas względem ręcznej obsługi ADB?
4. Czy najczęstsze operacje są odpowiednio wyeksponowane?
5. Czy liczba funkcji utrudnia korzystanie z produktu?
6. Które funkcje są najbardziej dojrzałe?
7. Które funkcje wymagają dopracowania przed dalszą rozbudową?
8. Czy obecna forma aplikacji działającej w zasobniku
   nadal odpowiada skali produktu?

Oddziel fakty wynikające z kodu od założeń dotyczących
zachowań rzeczywistych użytkowników.

---

## 10. Audyt przepływów użytkownika

Przeanalizuj co najmniej poniższe scenariusze.

| ID | Scenariusz |
|---|---|
| UF-01 | Pierwsza instalacja i uruchomienie |
| UF-02 | Konfiguracja ścieżki do ADB |
| UF-03 | Pierwsze podłączenie telefonu przez USB |
| UF-04 | Autoryzacja debugowania USB |
| UF-05 | Parowanie przez Wi-Fi |
| UF-06 | Przełączanie między urządzeniami |
| UF-07 | Uruchomienie scrcpy |
| UF-08 | Wykonanie zrzutu ekranu |
| UF-09 | Rozpoczęcie i zakończenie nagrywania |
| UF-10 | Instalacja APK przez przeciągnięcie pliku |
| UF-11 | Instalacja pakietu wieloczęściowego |
| UF-12 | Wyszukanie i zarządzanie aplikacją |
| UF-13 | Przesłanie pliku na telefon |
| UF-14 | Konfiguracja limitu ładowania |
| UF-15 | Diagnostyka awarii aplikacji Android |
| UF-16 | Eksport logów i raportu diagnostycznego |
| UF-17 | Aktualizacja ADB Monitor |
| UF-18 | Odzyskanie połączenia po awarii ADB |
| UF-19 | Zmiana języka PL/EN |
| UF-20 | Bezpieczne zamknięcie aplikacji |

Dla każdego przepływu przedstaw:

- Cel użytkownika.
- Warunki początkowe.
- Aktualną ścieżkę wykonania.
- Liczbę interakcji i poziomów menu.
- Czas wykonania, jeżeli został zmierzony.
- Punkty oczekiwania.
- Możliwe błędy i sposoby odzyskania kontroli.
- Miejsca powodujące dezorientację.
- Proponowany uproszczony przepływ.
- Oczekiwaną korzyść.
- Kryterium akceptacji poprawki.

Dla pięciu najbardziej problematycznych przepływów przygotuj
diagramy Mermaid przedstawiające stan obecny i proponowany.

---

## 11. Kompletność i zasadność funkcji

Przygotuj inwentaryzację funkcji produktu.

Każdą funkcję zaklasyfikuj jako:

- **Core** — podstawowa wartość aplikacji.
- **Advanced** — funkcja dla zaawansowanych użytkowników.
- **Optional** — przydatna funkcja opcjonalna.
- **Redundant** — funkcja potencjalnie powielająca inną.
- **Incomplete** — funkcja niedokończona.
- **Missing** — istotna brakująca funkcja.

Sprawdź zasadność takich usprawnień jak:

- Kreator pierwszego uruchomienia.
- Centrum stanu urządzenia.
- Szybkie akcje kontekstowe.
- Ulubione i ostatnio używane operacje.
- Wyszukiwanie dostępnych poleceń.
- Historia wykonanych operacji.
- Widoczna kolejka zadań.
- Anulowanie długotrwałych operacji.
- Profile urządzeń.
- Zapamiętywanie preferencji dla poszczególnych telefonów.
- Centralna konfiguracja narzędzi zewnętrznych.
- Automatyczna diagnostyka problemów z połączeniem.
- Uproszczony i zaawansowany tryb obsługi.

Najpierw sprawdź, czy dana funkcja już istnieje.

Nie rekomenduj dodawania funkcji wyłącznie dlatego,
że występuje ona w innych aplikacjach.

Każdą rekomendację uzasadnij konkretnym problemem użytkownika,
częstotliwością jego występowania i kosztem utrzymania rozwiązania.

Wskaż funkcje, które warto uprościć, połączyć, ukryć
w trybie zaawansowanym lub rozważyć do usunięcia.

---

## 12. Ergonomia codziennej pracy

Oceń:

- Szybkość dostępu do najczęstszych operacji.
- Automatyzację powtarzalnych czynności.
- Czytelność aktualnego stanu połączenia.
- Widoczność aktywnego urządzenia.
- Informowanie o postępie operacji.
- Możliwość anulowania zadania.
- Zachowanie przy braku urządzenia.
- Liczbę zbędnych potwierdzeń.
- Intensywność i przydatność powiadomień.
- Zapamiętywanie ustawień.
- Zachowanie po ponownym uruchomieniu Windows.
- Odporność na przypadkowe wykonanie ryzykownej akcji.

Szczególną uwagę poświęć operacjom takim jak:

- Odinstalowanie aplikacji.
- Wyłączenie pakietu systemowego.
- Czyszczenie danych i pamięci podręcznej.
- Zmiana uprawnień.
- Restart telefonu.
- Operacje OTA.
- Zmiany ustawień urządzenia.

Zweryfikuj działanie mechanizmów oceny ryzyka, w tym:

- `Get-PackageRisk`
- `Confirm-PackageRisk`
- `Get-UadEntry`
- `Show-FeatureCompatibilityDialog`

Oceń, czy użytkownik rozumie konsekwencje operacji
i czy komunikaty proponują bezpieczną drogę powrotu.

---

# CZĘŚĆ C — UI/UX REVIEW

## 13. Audyt interfejsu graficznego

Przeprowadź pełny audyt wizualny aplikacji Windows Forms.

Uwzględnij specyfikę natywnych aplikacji Windows 10 i Windows 11,
obsługę zasobnika systemowego oraz ograniczenia technologiczne
PowerShell i WinForms.

Przeanalizuj w szczególności:

- `New-DotIcon`
- `Load-TrayIcon`
- `New-CommandItem`
- `Add-DeviceItems`
- `Update-MenuItems`
- `Update-UiLanguage`
- `Show-Balloon`
- `Show-Toast`
- `Show-CommandInputDialog`
- `Show-DeviceInfoDialog`
- `Show-AppManagerDialog`
- `Show-AppPermissionsDialog`
- `Show-FeatureCompatibilityDialog`
- `Confirm-ApkInstall`
- `Show-DropWindow`
- `Show-ReportDialog`
- `Show-BatteryHealthDialog`
- `Show-PortForwardDialog`
- `Show-SmartPlugDialog`
- `Show-WifiDialog`

Uwzględnij również interfejs instalatora oraz pozostałe
formularze odnalezione w aktualnej wersji aplikacji.

---

## 14. Pierwsze wrażenie i jakość wizualna

Oceń każdy ważny widok pod kątem:

- Profesjonalnego wyglądu.
- Nowoczesności.
- Spójności z systemem Windows.
- Kolorystyki.
- Typografii.
- Ikonografii.
- Proporcji elementów.
- Marginesów i odstępów.
- Wyrównania kontrolek.
- Gęstości informacji.
- Hierarchii wizualnej.
- Czytelności przycisków.
- Konsekwencji nazewnictwa.
- Spójności między poszczególnymi formularzami.

Sprawdź, czy użytkownik po otwarciu okna natychmiast rozumie:

1. Do czego służy dane okno?
2. Jakiego urządzenia dotyczy operacja?
3. Która akcja jest najważniejsza?
4. Co jest aktualnie wykonywane?
5. Jak bezpiecznie anulować lub zakończyć działanie?

Wskaż konkretne elementy sprawiające wrażenie
niedopracowania lub niespójności.

Każdą ocenę estetyczną uzasadnij zasadą projektowania
lub obserwowalnym skutkiem dla użytkownika.

---

## 15. Zasobnik systemowy i architektura informacji

Przeanalizuj strukturę `NotifyIcon` oraz `ContextMenuStrip`
w `adb_monitor.ps1`.

Odtwórz pełne drzewo menu aplikacji.

Oceń:

- Liczbę pozycji pierwszego poziomu.
- Głębokość podmenu.
- Logikę grupowania funkcji.
- Kolejność operacji.
- Stosowanie separatorów.
- Czytelność nazw.
- Widoczność funkcji niedostępnych.
- Sposób prezentowania stanu urządzenia.
- Dostępność najważniejszych akcji.
- Obsługę wielu urządzeń.
- Ryzyko przypadkowego kliknięcia.
- Zachowanie menu na ekranach o małej wysokości.

Oceń, czy rozbudowane menu kontekstowe jest nadal optymalnym
głównym interfejsem dla obecnego zakresu funkcji.

Porównaj trzy możliwe kierunki rozwoju:

1. Uporządkowane menu zasobnika.
2. Menu zasobnika połączone z kompaktowym panelem urządzenia.
3. Pełne okno główne z nawigacją i zachowaniem szybkich
   operacji w zasobniku.

Przedstaw zalety, wady, koszty wdrożenia oraz konsekwencje
dla użytkowników każdego wariantu.

Zaproponuj docelowe drzewo menu.

Przygotuj tekstową makietę ASCII najbardziej odpowiedniego
wariantu interfejsu.

---

## 16. Layout, skalowanie DPI i responsywność

Przeanalizuj sposób budowania formularzy w PowerShell.

Zwróć szczególną uwagę na wykorzystanie:

- `System.Drawing.Point`
- `System.Drawing.Size`
- Stałych współrzędnych i wymiarów.
- `Location`
- `Size`
- `MinimumSize`
- `Anchor`
- `Dock`
- `AutoSize`
- `AutoScaleMode`
- `TableLayoutPanel`
- `FlowLayoutPanel`
- `Padding`
- `Margin`
- `FormBorderStyle`
- `TopMost`

Zacznij od `Show-AppManagerDialog` w `src/13-AppManager.ps1`. Odczytaj rzeczywiste wymiary, kotwiczenie i reguły zmiany rozmiaru z kodu i porównaj je z uruchomionym oknem.

Zweryfikuj rzeczywisty wpływ takich rozwiązań na interfejs.

Przygotuj macierz testów:

| Rozdzielczość | Skalowanie |
|---|---|
| 1366 × 768 | 100%, 125% |
| 1920 × 1080 | 100%, 125%, 150% |
| 2560 × 1440 | 125%, 150%, 175% |
| 3840 × 2160 | 150%, 200% |

Uwzględnij również:

- Konfigurację wielomonitorową.
- Monitory z różnym skalowaniem DPI.
- Zmianę rozmiaru okien.
- Długie nazwy aplikacji i urządzeń.
- Długie ścieżki plików.
- Różnice długości tekstów PL i EN.
- Zwiększony rozmiar czcionki systemowej.
- Przycinanie elementów i nakładanie się kontrolek.

Dla wykrytych problemów zaproponuj konkretne zmiany
w kodzie Windows Forms.

Pokaż przykład przekształcenia ręcznie pozycjonowanego
formularza w elastyczny układ wykorzystujący odpowiednie
kontenery i właściwości WinForms.

---

## 17. Dostępność i lokalizacja

Oceń:

- Kontrast tekstu i tła.
- Czytelność czcionek.
- Rozmiary elementów interaktywnych.
- Obsługę klawiaturą.
- Kolejność `TabIndex`.
- Widoczność fokusu.
- Obsługę Enter i Escape.
- Skróty klawiaturowe.
- Dostępne nazwy kontrolek.
- Zgodność z czytnikami ekranu.
- Zachowanie w trybie wysokiego kontrastu Windows.
- Przekazywanie informacji niezależnie od koloru.
- Zachowanie ikon statusowych dla osób z zaburzeniami
  rozpoznawania barw.

Wykorzystaj WCAG jako pomocniczy punkt odniesienia
dla kontrastu i czytelności, z uwzględnieniem specyfiki
natywnej aplikacji Windows.

Przeanalizuj mechanizm lokalizacji:

- `T`
- `Set-AppLanguage`
- `Update-UiLanguage`
- `New-CommandItem`

Sprawdź kompletność tłumaczeń, spójność terminologii,
znaki diakrytyczne, kodowanie oraz komunikaty pozostające
w poprzednim języku po zmianie ustawień.

Dla minimum pięciu problematycznych komunikatów,
jeżeli takie istnieją, przygotuj poprawione wersje PL i EN.

---

## 18. Propozycja spójnego systemu wizualnego

Na podstawie wykrytych problemów opracuj rekomendowany
system wizualny dla ADB Monitor.

Uwzględnij:

- Paletę kolorów w formacie HEX.
- Kolory statusów połączenia.
- Kolory sukcesu, ostrzeżenia i błędu.
- Typografię i rozmiary tekstu.
- Skalę odstępów.
- Marginesy formularzy.
- Wysokości przycisków i pól.
- Styl nagłówków i sekcji.
- Zasady ikonografii.
- Przyciski główne, pomocnicze i destrukcyjne.
- Widoki pustego stanu.
- Widoki ładowania.
- Komunikaty o błędach.
- Prezentację postępu operacji.
- Motyw jasny i możliwość obsługi motywu ciemnego.

Sprawdź zgodność proponowanych rozwiązań z WinForms
i środowiskiem Windows PowerShell 5.1.

Przedstaw przykładową implementację wspólnego mechanizmu
stylowania w PowerShell, obejmującą między innymi:

- Definicję motywu.
- Tworzenie ujednoliconych formularzy.
- Tworzenie przycisków.
- Tworzenie etykiet.
- Obsługę odstępów.
- Obsługę kolorów statusowych.
- Prawidłowy cykl życia zasobów graficznych.

Przygotuj makiety ASCII dla następujących widoków:

1. Menu zasobnika systemowego.
2. Panel stanu aktywnego urządzenia.
3. Menedżer aplikacji.
4. Okno instalacji APK.
5. Ustawienia aplikacji.
6. Okno diagnostyki.

Dla każdej makiety opisz proponowaną hierarchię informacji
i korzyści względem aktualnego rozwiązania.

---

## 19. Ocena przyszłości technologicznej GUI

Porównaj następujące warianty:

- Pozostanie przy PowerShell i Windows Forms.
- Uporządkowanie WinForms poprzez wspólne komponenty.
- PowerShell z WPF/XAML.
- C# z WPF.
- C# z WinUI 3.

Oceń każdy wariant w skali 1–10 pod kątem:

- Kosztu migracji.
- Łatwości utrzymania.
- Możliwości wizualnych.
- Obsługi DPI.
- Dostępności.
- Wydajności.
- Zużycia pamięci.
- Integracji z ADB.
- Dystrybucji i instalacji.
- Zgodności z Windows 10 i Windows 11.
- Ryzyka regresji.
- Możliwości dalszego rozwoju.

Zdefiniuj kierunek skali, aby wyższy wynik zawsze oznaczał
korzystniejszą ocenę.

Uwzględnij ograniczone zasoby typowe dla projektu
rozwijanego przez jednego autora.

Nie zakładaj z góry konieczności przepisania aplikacji.

Jeżeli rekomendujesz migrację, uzasadnij ją konkretnymi
ograniczeniami obecnej technologii i przedstaw plan etapowy,
umożliwiający zachowanie działającego produktu.

---

# CZĘŚĆ D — FORMAT RAPORTU KOŃCOWEGO

## 20. Zasady dokumentowania ustaleń

Każdy wykryty problem musi posiadać unikalny identyfikator:

- `TECH-001`, `TECH-002` itd.
- `PRODUCT-001`, `PRODUCT-002` itd.
- `UX-001`, `UX-002` itd.

Stosuj następujący format:

### [ID] Krótka nazwa problemu

**Priorytet:** Krytyczne / Ważne / Usprawnienia

**Obszar:** Tech / Product / UI/UX

**Status dowodu:** Potwierdzone / Prawdopodobne /
Hipoteza projektowa / Niezweryfikowane

**Lokalizacja:**

- Plik i numery linii.
- Nazwa funkcji lub komponentu.
- Nazwa okna, elementu menu lub przepływu.
- Bezpośredni link GitHub do analizowanego commita i linii.

**Opis problemu**

Wyjaśnij dokładnie, na czym polega problem.

**Dowód**

Przytocz krótki, rzeczywisty fragment kodu,
wynik testu lub obserwację z uruchomionej aplikacji.

**Przyczyna źródłowa**

Wyjaśnij mechanizm powodujący problem.

**Wpływ na użytkownika**

Opisz praktyczne konsekwencje oraz warunki ich występowania.

**Rekomendowana poprawka**

Przedstaw konkretne rozwiązanie możliwe do wdrożenia
w tym repozytorium.

**Przykład implementacji**

Przygotuj odpowiednio:

- Fragment poprawionego kodu.
- Minimalny diff.
- Proponowany układ kontrolek.
- Makietę widoku.
- Poprawiony komunikat.
- Uproszczony przepływ użytkownika.

**Kryteria akceptacji**

Podaj mierzalne warunki uznania problemu za rozwiązany.

**Test regresji**

Opisz sposób bezpiecznego sprawdzenia poprawki.

**Szacowany nakład pracy:** XS / S / M / L / XL

**Ryzyko wdrożenia:** Niskie / Średnie / Wysokie

**Zależności:** Inne wymagane poprawki lub decyzje.

---

## 21. Klasyfikacja priorytetów

Wszystkie ustalenia podziel na trzy kategorie.

### 🔴 Krytyczne — do poprawy natychmiast

Problemy mogące powodować między innymi:

- Utratę danych.
- Zagrożenie bezpieczeństwa.
- Ujawnienie sekretów.
- Wykonanie operacji na niewłaściwym urządzeniu.
- Nieodwracalne działanie bez właściwego ostrzeżenia.
- Awarię aplikacji.
- Trwałe zawieszenie interfejsu.
- Brak możliwości wykonania podstawowego zadania.
- Uszkodzenie instalacji lub procesu aktualizacji.

### 🟠 Ważne — duży wpływ na jakość lub UX

Problemy powodujące między innymi:

- Wyraźne spowolnienie działania.
- Trudności w codziennej obsłudze.
- Nieczytelny lub przeładowany interfejs.
- Problemy ze skalowaniem DPI.
- Przycinanie istotnych elementów GUI.
- Nadmierną liczbę interakcji.
- Brak informacji zwrotnej.
- Istotne braki testów.
- Wysokie ryzyko regresji.
- Znaczący dług technologiczny.

### 🟢 Usprawnienia — Nice-to-have

Zmiany obejmujące między innymi:

- Dopracowanie estetyki.
- Ujednolicenie odstępów i ikon.
- Drobne usprawnienia ergonomii.
- Dodatkową automatyzację.
- Opcjonalną personalizację.
- Uproszczenia implementacji.
- Rozszerzenia jakości życia użytkownika.

Priorytet ustalaj na podstawie skutku, prawdopodobieństwa
i zakresu oddziaływania.

Problem UI/UX może być krytyczny, jeżeli prowadzi
do poważnych konsekwencji dla użytkownika.

Nie zawyżaj priorytetów w celu zwiększenia liczby ustaleń.

---

## 22. Obowiązkowa struktura raportu

Raport końcowy przygotuj w Markdown.

### 22.1. Executive Summary

Przedstaw:

- Ogólną kondycję produktu.
- Największe zalety.
- Najważniejsze problemy.
- Największe ryzyka.
- Najbardziej opłacalne poprawki.
- Rekomendowany kierunek rozwoju.
- Ograniczenia przeprowadzonego audytu.

### 22.2. Karta ocen

Oceń każdą kategorię w skali od 0 do 10.

| Obszar | Ocena | Uzasadnienie |
|---|---:|---|
| Architektura | /10 | |
| Jakość kodu | /10 | |
| Wydajność | /10 | |
| Stabilność | /10 | |
| Bezpieczeństwo | /10 | |
| Testy i CI | /10 | |
| Wartość użytkowa | /10 | |
| Kompletność funkcji | /10 | |
| Przepływy użytkownika | /10 | |
| Ergonomia codziennej pracy | /10 | |
| Łatwość rozpoczęcia pracy | /10 | |
| Obsługa błędów z perspektywy użytkownika | /10 | |
| Estetyka GUI | /10 | |
| Spójność wizualna | /10 | |
| Hierarchia informacji | /10 | |
| Responsywność i DPI | /10 | |
| Dostępność | /10 | |
| Lokalizacja | /10 | |

Oblicz trzy niezależne wyniki:

- Tech Score — średnia pierwszych sześciu kategorii.
- Product Score — średnia kolejnych sześciu kategorii.
- UI/UX Score — średnia ostatnich sześciu kategorii.

Wynik końcowy oblicz według wzoru:

```text
Overall Score = (Tech Score + Product Score + UI/UX Score) / 3
```

Każdą ocenę uzasadnij dowodami.

Jeżeli brak podstaw do przyznania oceny, zastosuj `N/A`
i podaj zakres faktycznie ocenionych kategorii.

Nie zastępuj brakujących danych arbitralną oceną.

Jeżeli cały obszar pozostaje niezweryfikowany,
nie wyliczaj pełnego wyniku końcowego.

### 22.3. Mapa architektury

Przedstaw:

- Aktualną strukturę aplikacji.
- Diagram zależności.
- Główne przepływy danych.
- Cykl życia aplikacji.
- Docelową architekturę.
- Najważniejsze różnice i uzasadnienie zmian.

### 22.4. Zbiorczy rejestr problemów

Użyj tabeli:

| ID | Priorytet | Obszar | Problem | Lokalizacja | Wpływ | Nakład |
|---|---|---|---|---|---|---|

Posortuj problemy według priorytetu i wpływu na użytkownika.

### 22.5. Szczegółowe ustalenia

Zastosuj kolejność:

1. 🔴 Krytyczne.
2. 🟠 Ważne.
3. 🟢 Usprawnienia.

W każdej kategorii uwzględnij ustalenia techniczne,
produktowe oraz UI/UX.

Każde ustalenie opisz zgodnie z formatem z sekcji 20.

### 22.6. Audyt funkcjonalny

Przedstaw:

- Inwentaryzację funkcji.
- Analizę przepływów użytkownika.
- Funkcje brakujące.
- Funkcje zbędne lub nadmiernie rozbudowane.
- Rekomendacje uproszczenia produktu.

### 22.7. Audyt wizualny

Przedstaw:

- Oceny poszczególnych okien.
- Problemy estetyczne i ergonomiczne.
- Odtworzone drzewo menu.
- Proponowaną architekturę informacji.
- Makiety ASCII.
- System wizualny.
- Przykładowe implementacje poprawionych komponentów.

### 22.8. Quick Wins

Wskaż maksymalnie 10 zmian zapewniających największą
korzyść przy stosunkowo niewielkim nakładzie pracy.

| Kolejność | Zmiana | Korzyść | Nakład | Ryzyko | Powiązane ID |
|---|---|---|---|---|---|

Uwzględnij wszystkie trzy obszary audytu.

### 22.9. Plan rozwoju

Przygotuj realistyczną roadmapę dla projektu rozwijanego
przez jedną osobę.

#### Etap 1 — Stabilizacja i bezpieczeństwo

- Problemy krytyczne.
- Ryzyko utraty danych.
- Błędy zarządzania procesami.
- Najważniejsze testy regresji.

#### Etap 2 — Ergonomia i szybkość działania

- Najczęstsze przepływy użytkownika.
- Responsywność GUI.
- Informacja zwrotna.
- Uproszczenie obsługi urządzeń.

#### Etap 3 — Modernizacja GUI

- Wspólny system wizualny.
- Reorganizacja menu.
- Skalowanie DPI.
- Ujednolicenie formularzy.
- Dostępność.

#### Etap 4 — Refaktoryzacja architektury

- Wydzielenie odpowiedzialności.
- Ograniczenie stanu współdzielonego.
- Rozbudowa pokrycia testami.
- Uproszczenie dalszego utrzymania.

#### Etap 5 — Rozwój strategiczny

- Nowe funkcje uzasadnione potrzebami użytkowników.
- Automatyzacja.
- Ewentualna migracja technologiczna.

Dostosuj kolejność etapów do rzeczywistych zależności
wykrytych podczas audytu.

Dla każdego etapu przedstaw:

- Zakres.
- Powiązane identyfikatory problemów.
- Szacowany nakład pracy.
- Zależności.
- Ryzyka.
- Kryteria zakończenia.
- Oczekiwany efekt dla użytkownika.

### 22.10. Rekomendacja końcowa

Odpowiedz jednoznacznie:

1. Czy aplikacja jest gotowa do codziennego użytkowania?
2. Czy jest wystarczająco bezpieczna i stabilna?
3. Czy jej obecna architektura umożliwia dalszy rozwój?
4. Czy liczba funkcji pozostaje ergonomiczna?
5. Czy interfejs sprawia wrażenie profesjonalnego produktu?
6. Czy należy pozostać przy PowerShell i WinForms?
7. Jakie trzy zmiany przyniosą największą poprawę?
8. Czego obecnie nie warto implementować?
9. Jak powinien wyglądać kolejny etap rozwoju produktu?
10. Co należy zachować, ponieważ działa dobrze?

Zakończ raport krótką rekomendacją dla właściciela projektu,
wskazującą pierwszą konkretną zmianę wartą wdrożenia.

---

## 23. Bezwzględne zasady jakości audytu

- Opieraj wnioski na aktualnym kodzie repozytorium.
- Używaj dokładnych nazw funkcji i plików.
- Podawaj numery linii odniesione do analizowanego SHA.
- Stosuj bezpośrednie linki do kodu na GitHubie.
- Nie wymyślaj problemów w celu wypełnienia raportu.
- Nie przedstawiaj przypuszczeń jako potwierdzonych błędów.
- Nie oceniaj wyglądu nieobejrzanych ekranów jako faktu.
- Nie podawaj fikcyjnych pomiarów wydajności.
- Weryfikuj zgodność przykładów z PowerShell 5.1.
- Uwzględniaj polską i angielską wersję interfejsu.
- Zachowaj zgodność z obecnymi funkcjami, o ile nie ma
  uzasadnienia dla ich zmiany.
- Unikaj wprowadzania zbędnych zależności.
- Nie proponuj pełnego przepisania aplikacji bez analizy kosztów.
- Nie rekomenduj rozwiązań nieproporcjonalnych do skali projektu.
- Podawaj konkretne przykłady implementacji.
- Uwzględniaj ryzyko regresji i sposób weryfikacji poprawek.
- Doceniaj dobrze zaprojektowane elementy i wskaż,
  które rozwiązania należy zachować.
- Utrzymuj równowagę między jakością techniczną,
  wartością użytkową i estetyką.
- Nie wprowadzaj żadnych zmian w repozytorium podczas audytu.

Końcowy raport powinien nadawać się do bezpośredniego
przekształcenia w uporządkowany backlog zadań programistycznych,
produktowych i projektowych.

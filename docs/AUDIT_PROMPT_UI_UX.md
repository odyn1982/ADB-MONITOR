# ADB Monitor — audyt UI/UX, układu i ergonomii (Backend Freeze)

## 1. Rola i cel audytu

Wciel się w rolę interdyscyplinarnego zespołu ekspertów posiadających
kompetencje w następujących dziedzinach:

- Lead Product Designer
- Information Architect
- Senior UI/UX Designer specjalizujący się w aplikacjach desktopowych
  Windows Forms
- Specjalista Ergonomii i Dostępności Desktop

Przeprowadź kompleksowy, krytyczny i oparty na dowodach audyt
interfejsu repozytorium ADB-MONITOR.

Repozytorium:
https://github.com/odyn1982/ADB-MONITOR

Przeanalizuj najnowszy dostępny kod gałęzi `main`.

Twoim celem jest ustalenie, jak ułożyć, połączyć, ukryć lub
wyeksponować istniejące możliwości ADB Monitor, aby stał się
ergonomicznym, czytelnym i atrakcyjnym wizualnie produktem
desktopowym, który realnie ułatwia codzienną obsługę
urządzeń z Androidem.

Załóż, że aplikacja działa poprawnie pod względem technicznym.

Oceń aplikację w dwóch filarach:

| Filar | Waga |
|---|---:|
| I. Architektura informacji, organizacja funkcji i UX | 55% |
| II. Projekt wizualny, układ i komponenty UI | 45% |

Każdy filar wymaga szczegółowej analizy, konkretnych
dowodów oraz propozycji wdrożenia poprawek.

Traktuj ADB Monitor jako rzeczywisty produkt przeznaczony
do wielogodzinnej pracy w środowisku Windows.

Raport przygotuj w języku polskim.

---

## 2. Kontekst projektu

Punktem odniesienia jest [kod z 9b967a09](https://github.com/odyn1982/ADB-MONITOR/tree/9b967a090fab5052a8d3ce2841f409e81a554c22). W raporcie podaj pełny SHA badanego stanu i linki do odpowiednich wierszy w tym commicie.

W ramach Backend / Core Freeze pomiń ocenę SOLID, wydajności zapytań API, zużycia RAM i CPU oraz testów jednostkowych i regresyjnych. Propozycje ogranicz do istniejącej technologii widoków i dostępnych stanów aplikacji, bez przebudowy logiki.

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

Ustal, gdzie w interfejsie znajduje się każda z tych funkcji
i jak użytkownik do niej dociera.

### 2.2. Stos interfejsu

Uwzględnij specyfikę następujących technologii:

- Windows PowerShell 5.1.
- .NET Framework.
- System.Windows.Forms.
- System.Drawing.
- NotifyIcon i ContextMenuStrip.

Zewnętrzne narzędzia, między innymi Android Debug Bridge, scrcpy,
FFmpeg i gnirehtet, traktuj jako kontekst widocznych funkcji.

### 2.3. Kluczowe pliki widoku

Rozpocznij analizę od następujących plików:

| Plik | Przedmiot analizy |
|---|---|
| `adb_monitor.ps1` | Scalony skrypt z menu i oknami z `src/` |
| `Install_ADB_Monitor.bat` | Interfejs instalatora |
| `build/Render-InstallerPreview.ps1` | Podgląd instalatora |
| `INSTRUKCJA.txt` | Dokumentacja polska |
| `README_EN.txt` | Dokumentacja angielska |
| `CHANGELOG.md` | Historia produktu |

W `adb_monitor.ps1` analizuj wyłącznie kod budujący widok,
teksty i reakcje interfejsu.

Nie zakładaj, że powyższa lista jest kompletna lub nadal aktualna.

---

## 3. Metodyka audytu

Przed sformułowaniem wniosków wykonaj następujące czynności.

1. Ustal analizowaną gałąź, pełny SHA commita i wersję aplikacji.
2. Przeczytaj dokumentację użytkownika i historię zmian.
3. Zmapuj funkcje, okna dialogowe i strukturę menu.
4. Prześledź najczęstsze przepływy i policz kliknięcia.
5. Porównaj nazwy i opisy w interfejsie z dokumentacją.
6. Jeżeli środowisko na to pozwala, uruchom aplikację
   i wykonaj zrzuty najważniejszych widoków.
7. Przygotuj raport wraz z makietami i planem wdrożenia rekomendacji.

Wyraźnie rozróżniaj:

- **Potwierdzone** — problem widoczny na ekranie, zrzucie
  lub podczas przejścia przepływu.
- **Prawdopodobne** — problem wynika z kodu widoku,
  ale wymaga potwierdzenia na ekranie.
- **Hipoteza projektowa** — potencjalne usprawnienie
  wymagające walidacji z użytkownikami.
- **Niezweryfikowane** — brak środowiska lub danych
  potrzebnych do oceny.

Każdy wniosek poprzyj dowodem: plikiem i kontrolką, zrzutem
ekranu lub liczbą kliknięć.

Nie wymyślaj zrzutów, liczby kliknięć, numerów linii,
wyglądu okien ani zachowania aplikacji.

Jeżeli nie możesz uruchomić GUI, przeprowadź analizę kodu widoku,
oznacz wnioski jako wymagające potwierdzenia na ekranie
i dokładnie opisz ograniczenia takiej oceny.

Audyt wykonuj w trybie tylko do odczytu względem repozytorium.

Nie modyfikuj kodu, nie wykonuj commitów i nie publikuj zmian.
Nie wykonuj operacji zmieniających stan rzeczywistego telefonu,
komputera ani urządzeń IoT bez odrębnej zgody.

Do oglądania widoków wykorzystuj izolowane środowisko, emulator
i przykładowe dane.

### 3.1. Zasada Backend / Core Freeze

Logika aplikacji jest zamrożona. Oceniaj wyłącznie to,
co użytkownik widzi, czyta i klika.

- Nie audytuj architektury warstw backendowych, jakości kodu
  PowerShell niezwiązanego z widokiem, bezpieczeństwa (AppSec,
  szyfrowanie, walidacje sieciowe, archiwa), wydajności zapytań API,
  wielowątkowości, testów jednostkowych i regresyjnych ani CI/CD
  i publikowania wydań.
- Nie proponuj refaktoryzacji logiki biznesowej ani nowych funkcji
  spoza potrzeb ergonomii. Skup się na tym, jak lepiej ułożyć,
  połączyć, ukryć lub wyeksponować istniejące możliwości.
- Wszystkie propozycje muszą być realistyczne do wdrożenia
  w Windows Forms i Windows PowerShell 5.1, bez przebudowy
  logiki działania.

---

# CZĘŚĆ A — FILAR I: ARCHITEKTURA INFORMACJI, ORGANIZACJA FUNKCJI I UX

Waga filaru: 55%.

## 4. Użytkownicy i ich zadania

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
- Ryzyko pomylenia akcji.

Odpowiedz na pytania:

1. Czy główną wartość ADB Monitor można zrozumieć w ciągu
   pierwszej minuty?
2. Czy użytkownik wykonuje zadania szybciej niż przy ręcznej
   obsłudze ADB?
3. Czy najczęstsze operacje są odpowiednio wyeksponowane?
4. Czy liczba funkcji utrudnia korzystanie z produktu?
5. Czy obecna forma aplikacji działającej w zasobniku
   nadal odpowiada skali produktu?

Oddziel fakty widoczne w interfejsie od założeń dotyczących
zachowań rzeczywistych użytkowników.

---

## 5. Zasobnik systemowy i architektura informacji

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
- Zachowanie menu na ekranach o małej wysokości.

Sprawdź także podział funkcji między menu a oknami podrzędnymi,
w tym `Show-AppManagerDialog`, `Show-SmartPlugDialog`,
`Show-PortForwardDialog` i `Show-WifiDialog`, oraz
rozmieszczenie ustawień aplikacji.

Rozdziel opcje codzienne od zaawansowanych. Wskaż, które pozycje
powinny pojawiać się dopiero na żądanie użytkownika.

Oceń, czy rozbudowane menu kontekstowe jest nadal optymalnym
głównym interfejsem dla obecnego zakresu funkcji.

Porównaj trzy możliwe kierunki rozwoju:

1. Uporządkowane menu zasobnika.
2. Menu zasobnika połączone z kompaktowym panelem urządzenia.
3. Pełne okno główne z nawigacją i zachowaniem szybkich
   operacji w zasobniku.

Przedstaw zalety, wady, koszty wdrożenia oraz konsekwencje
dla użytkowników każdego kierunku.

Zaproponuj docelowe drzewo menu.

---

## 6. Organizacja przycisków i akcji

Dla menu zasobnika i każdego okna sporządź spis przycisków
oraz akcji. Oceń:

- Podział na akcję główną, drugorzędną i destrukcyjną.
- Duplikaty tej samej akcji w menu i oknach.
- Akcje rozproszone, które powinny znajdować się obok siebie.
- Kolejność i położenie przycisków zatwierdzania oraz anulowania.
- Akcje dotyczące wybranego wiersza w menedżerze aplikacji
  i uprawnieniach.
- Dostęp do akcji z menu kontekstowego i paska przycisków.
- Oddzielenie akcji ryzykownych od codziennych.
- Ryzyko przypadkowego kliknięcia.

| Okno lub menu | Akcja | Obecna rola | Problem | Docelowe miejsce i rola |
|---|---|---|---|---|

---

## 7. Audyt przepływów użytkownika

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
- Punkty oczekiwania i sposób ich prezentacji.
- Informację o błędzie i widoczną drogę powrotu.
- Miejsca powodujące dezorientację.
- Proponowany uproszczony przepływ.
- Oczekiwaną korzyść.
- Kryterium akceptacji poprawki.

Dla pięciu najbardziej problematycznych przepływów przygotuj
diagramy Mermaid przedstawiające stan obecny i proponowany.

---

## 8. Przeładowanie funkcjami i ujawnianie stopniowe

Przygotuj inwentaryzację funkcji widocznych w interfejsie.

Każdą funkcję zaklasyfikuj jako:

- **Codzienna** — powinna być dostępna od razu.
- **Okazjonalna** — może wymagać dodatkowego kliknięcia.
- **Zaawansowana** — powinna być ukryta do czasu potrzeby.
- **Powielona** — ta sama możliwość występuje w kilku miejscach.

Dla istniejących możliwości rozważ:

- Skupienie informacji o stanie urządzenia w jednym miejscu.
- Szybkie akcje kontekstowe.
- Ulubione i ostatnio używane operacje.
- Wyszukiwanie dostępnych poleceń.
- Czytelne wskazanie trwających operacji i ich anulowania.
- Zebranie ustawień narzędzi zewnętrznych w jednym oknie.
- Przeniesienie szczegółów do osobnego panelu lub okna.
- Uproszczony i zaawansowany tryb obsługi.

Najpierw sprawdź, czy dane rozwiązanie już istnieje.

Każdą rekomendację uzasadnij konkretnym problemem użytkownika
i częstotliwością jego występowania.

Wskaż elementy, które warto uprościć, połączyć, przenieść
do szczegółów lub ukryć w trybie zaawansowanym.

---

## 9. Ergonomia codziennej pracy

Oceń:

- Szybkość dostępu do najczęstszych operacji.
- Czytelność aktualnego stanu połączenia.
- Widoczność aktywnego urządzenia.
- Informowanie o postępie operacji.
- Możliwość anulowania zadania.
- Zachowanie przy braku urządzenia.
- Liczbę zbędnych potwierdzeń.
- Intensywność i przydatność powiadomień.
- Zapamiętywanie ustawień.
- Odporność na przypadkowe wykonanie ryzykownej akcji.

Szczególną uwagę poświęć operacjom takim jak:

- Odinstalowanie aplikacji.
- Wyłączenie pakietu systemowego.
- Czyszczenie danych i pamięci podręcznej.
- Zmiana uprawnień.
- Restart telefonu.
- Operacje OTA.
- Zmiany ustawień urządzenia.

Oceń, czy użytkownik rozumie konsekwencje operacji prezentowane
przez `Confirm-PackageRisk` i `Show-FeatureCompatibilityDialog`
oraz czy komunikaty proponują bezpieczną drogę powrotu.

---

## 10. Nazewnictwo, etykiety i lokalizacja

Sprawdź teksty widoczne w interfejsie, przełączane przez:

- `T`
- `Set-AppLanguage`
- `Update-UiLanguage`
- `New-CommandItem`

Sprawdź kompletność tłumaczeń, spójność terminologii,
znaki diakrytyczne, kodowanie oraz komunikaty pozostające
w poprzednim języku po zmianie ustawień.

Dla minimum pięciu problematycznych komunikatów,
jeżeli takie istnieją, przygotuj poprawione wersje PL i EN.

Oceń także zrozumiałość skrótów technicznych, długość etykiet,
jednakowe nazywanie tych samych akcji i zgodność nazwy z efektem.

---

# CZĘŚĆ B — FILAR II: PROJEKT WIZUALNY, UKŁAD I KOMPONENTY UI

Waga filaru: 45%.

## 11. Audyt interfejsu graficznego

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

## 12. Pierwsze wrażenie i jakość wizualna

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
- Przewijania poziomego i szerokości kolumn w listach.
- Odróżnienia koloru stanu od koloru przycisku akcji.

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

## 13. Stany interfejsu i komunikaty

Oceń, jak interfejs pokazuje:

- Ładowanie danych i wykrywanie urządzenia.
- Pusty widok, na przykład brak telefonu lub wyników wyszukiwania.
- Postęp długiej operacji i możliwość jej anulowania.
- Powodzenie, częściowe powodzenie i błąd.
- Telefon w stanie `unauthorized` lub `offline`.
- Brak `adb.exe` lub opcjonalnego narzędzia.
- Utratę połączenia Wi-Fi lub odłączenie USB.
- Brak wymaganych uprawnień.
- Ostrzeżenie przed operacją nieodwracalną.

Sprawdź, czy użytkownik otrzymuje odpowiedź na trzy pytania:

1. Co się wydarzyło?
2. Jaki jest skutek?
3. Co można teraz zrobić?

Wskaż stany, które nie mają czytelnej prezentacji,
oraz komunikaty zbyt ogólne lub łatwe do przeoczenia.

---

## 14. Layout, skalowanie DPI i responsywność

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

Obejrzyj okna w następujących konfiguracjach:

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

## 15. Dostępność i ergonomia klawiaturowa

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

---

## 16. Propozycja spójnego systemu wizualnego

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

---

## 17. Obowiązkowe artefakty projektowe

### 17.1. Warianty przeprojektowania

Przygotuj co najmniej dwa warianty dla menu zasobnika, panelu stanu
urządzenia, menedżera aplikacji (`Show-AppManagerDialog`), okna
instalacji APK (`Confirm-ApkInstall`), ustawień i diagnostyki.

- **Wariant zachowawczy** — szybkie uporządkowanie menu, przycisków
  i formularzy przy zachowaniu obecnej struktury okien.
- **Wariant docelowy** — optymalna organizacja ekranu i funkcji,
  oparta na najlepszym kierunku wybranym w sekcji 5.

Dla każdego wariantu podaj zalety, wady, koszt wdrożenia, wpływ
na liczbę kliknięć i konsekwencje dla obecnych użytkowników.

### 17.2. Makiety przed → po

Przygotuj graficzne lub precyzyjne makiety ASCII w układzie
przed → po dla następujących widoków:

1. Menu zasobnika systemowego.
2. Panel stanu aktywnego urządzenia.
3. Menedżer aplikacji.
4. Okno instalacji APK.
5. Ustawienia aplikacji.
6. Okno diagnostyki.
7. Rozmieszczenie przycisków w oknach uprawnień
   (`Show-AppPermissionsDialog`), gniazdka (`Show-SmartPlugDialog`)
   i przekierowania portów (`Show-PortForwardDialog`).

Dla każdej makiety opisz proponowaną hierarchię informacji
i korzyści względem aktualnego rozwiązania.

### 17.3. Gotowe poprawki widoku

Dla każdej istotnej zmiany wskaż plik, funkcję budującą okno
i kontrolkę. Dołącz gotowy fragment Windows Forms w PowerShell
z konkretnymi wartościami układu, kolorów i czcionek.

### 17.4. Nowe teksty interfejsu

Zaproponuj krótsze i czytelniejsze etykiety oraz komunikaty,
z wersją PL i EN.

| Okno i kontrolka | Obecny tekst → proponowany tekst (PL) | Wersja EN | Uzasadnienie |
|---|---|---|---|

---

# CZĘŚĆ C — FORMAT RAPORTU KOŃCOWEGO

## 18. Zasady dokumentowania ustaleń

Każdy wykryty problem musi posiadać unikalny identyfikator:

- `IA-001`, `IA-002` itd. — architektura informacji, filar I.
- `UX-001`, `UX-002` itd. — przepływy i ergonomia, filar I.
- `UI-001`, `UI-002` itd. — projekt wizualny i układ, filar II.

Stosuj następujący format:

### [ID] Krótka nazwa problemu

**Priorytet:** Krytyczne / Ważne / Usprawnienia

**Obszar:** IA / UX / UI

**Status dowodu:** Potwierdzone / Prawdopodobne /
Hipoteza projektowa / Niezweryfikowane

**Lokalizacja:**

- Plik widoku i numery linii.
- Nazwa funkcji budującej okno i kontrolki.
- Nazwa okna, elementu menu lub przepływu.
- Bezpośredni link GitHub do analizowanego commita i linii.

**Opis problemu**

Wyjaśnij dokładnie, na czym polega problem.

**Dowód**

Wskaż widok i kontrolkę, zrzut ekranu, liczbę kliknięć
lub krótki, rzeczywisty fragment kodu widoku.

**Przyczyna źródłowa**

Wyjaśnij, który element układu, nazwy lub przepływu
powoduje problem.

**Wpływ na użytkownika**

Opisz praktyczne konsekwencje oraz warunki ich występowania.

**Rekomendowana poprawka**

Przedstaw konkretne rozwiązanie możliwe do wdrożenia
w tym repozytorium.

**Przykład implementacji**

Przygotuj odpowiednio:

- Fragment poprawionego kodu widoku.
- Proponowany układ kontrolek.
- Makietę widoku.
- Poprawiony komunikat.
- Uproszczony przepływ użytkownika.

**Kryteria akceptacji**

Podaj mierzalne warunki uznania problemu za rozwiązany.

**Sprawdzenie na ekranie**

Opisz, jak potwierdzić poprawkę w działającym interfejsie.

**Szacowany nakład pracy:** XS / S / M / L / XL

**Ryzyko wdrożenia:** Niskie / Średnie / Wysokie

**Zależności:** Inne wymagane poprawki lub decyzje.

---

## 19. Klasyfikacja priorytetów

Wszystkie ustalenia podziel na trzy kategorie.

### 🔴 Krytyczne — do poprawy natychmiast

Problemy mogące powodować między innymi:

- Brak możliwości ukończenia głównego zadania.
- Pomylenie akcji prowadzące do operacji nieodwracalnej.
- Wykonanie operacji na niewłaściwym urządzeniu
  z powodu niejasnego oznaczenia.
- Nieodwracalne działanie bez właściwego ostrzeżenia.
- Niedostępny lub niewidoczny przycisk albo treść.

### 🟠 Ważne — duży wpływ na ergonomię i czytelność

Problemy powodujące między innymi:

- Dezorientację w menu lub oknie.
- Trudności w codziennej obsłudze.
- Nieczytelny lub przeładowany interfejs.
- Problemy ze skalowaniem DPI.
- Przycinanie istotnych elementów GUI.
- Nadmierną liczbę interakcji.
- Brak informacji zwrotnej.
- Niespójne nazwy, przyciski lub zachowanie okien.

### 🟢 Usprawnienia — Nice-to-have

Zmiany obejmujące między innymi:

- Dopracowanie estetyki.
- Ujednolicenie odstępów i ikon.
- Drobne usprawnienia ergonomii.
- Skrócenie i ujednolicenie drobnych etykiet.
- Opcjonalną personalizację widoku.

Priorytet ustalaj na podstawie skutku, prawdopodobieństwa
i zakresu oddziaływania.

Nie zawyżaj priorytetów w celu zwiększenia liczby ustaleń.

---

## 20. Obowiązkowa struktura raportu

Raport końcowy przygotuj w Markdown.

### 20.1. Executive Summary

Przedstaw:

- Ogólną jakość interfejsu i ergonomii.
- Największe zalety.
- Najważniejsze problemy.
- Najbardziej opłacalne poprawki.
- Rekomendowany kierunek zmian w interfejsie.
- Ograniczenia przeprowadzonego audytu.

### 20.2. Karta ocen

Oceń każdą kategorię w skali od 0 do 10.

| Filar | Kategoria | Ocena | Uzasadnienie |
|---|---|---:|---|
| I | Struktura menu i grupowanie funkcji | /10 | |
| I | Organizacja przycisków i akcji | /10 | |
| I | Przepływy użytkownika | /10 | |
| I | Ergonomia codziennej pracy | /10 | |
| I | Łatwość rozpoczęcia pracy | /10 | |
| I | Obciążenie poznawcze i ukrywanie opcji zaawansowanych | /10 | |
| I | Nazewnictwo i lokalizacja | /10 | |
| II | Estetyka GUI | /10 | |
| II | Spójność wizualna i komponenty | /10 | |
| II | Hierarchia wizualna | /10 | |
| II | Stany interfejsu i komunikaty | /10 | |
| II | Responsywność i DPI | /10 | |
| II | Dostępność i obsługa klawiaturą | /10 | |

Oblicz dwa wyniki:

- UX & IA — średnia siedmiu kategorii filaru I.
- UI Design — średnia sześciu kategorii filaru II.

Wynik końcowy oblicz według wzoru:

```text
Ocena końcowa = 0,55 × UX & IA + 0,45 × UI Design
```

Każdą ocenę uzasadnij dowodami.

Jeżeli brak podstaw do przyznania oceny, zastosuj `N/A`
i podaj zakres faktycznie ocenionych kategorii.

Nie zastępuj brakujących danych arbitralną oceną.

Jeżeli cały filar pozostaje niezweryfikowany,
nie wyliczaj pełnego wyniku końcowego.

### 20.3. Mapa interfejsu

Przedstaw:

- Obecne i docelowe drzewo menu.
- Listę okien i przejść między nimi.
- Spis akcji z podziałem na główne, drugorzędne i destrukcyjne.
- Podział funkcji na codzienne, okazjonalne i zaawansowane.

### 20.4. Zbiorczy rejestr problemów

Użyj tabeli:

| ID | Priorytet | Obszar | Problem | Lokalizacja | Wpływ | Nakład |
|---|---|---|---|---|---|---|

Posortuj problemy według priorytetu i wpływu na użytkownika.

### 20.5. Szczegółowe ustalenia

Zastosuj kolejność:

1. 🔴 Krytyczne.
2. 🟠 Ważne.
3. 🟢 Usprawnienia.

W każdej kategorii uwzględnij ustalenia IA, UX oraz UI.

Każde ustalenie opisz zgodnie z formatem z sekcji 18.

### 20.6. Audyt UX i architektury informacji

Przedstaw:

- Analizę przepływów użytkownika z liczbą kliknięć.
- Miejsca dezorientacji i zbędne kroki.
- Powielone lub rozproszone akcje.
- Rekomendacje uproszczenia interfejsu.

### 20.7. Audyt wizualny

Przedstaw:

- Oceny poszczególnych okien.
- Problemy estetyczne i ergonomiczne.
- Wyniki sprawdzenia DPI i dostępności.
- System wizualny.

### 20.8. Artefakty projektowe

Dołącz oba warianty, makiety przed → po, gotowe poprawki widoku
i tabelę tekstów zgodnie z sekcją 17.

### 20.9. Quick Wins

Wskaż maksymalnie 10 zmian zapewniających największą
korzyść przy stosunkowo niewielkim nakładzie pracy.

| Kolejność | Zmiana | Korzyść | Nakład | Ryzyko | Powiązane ID |
|---|---|---|---|---|---|

Uwzględnij oba filary audytu.

### 20.10. Plan wdrożenia

Przygotuj realistyczną roadmapę dla projektu rozwijanego
przez jedną osobę.

#### Etap 1 — Quick Wins i porządkowanie przycisków

- Problemy krytyczne dla użytkownika.
- Role, kolejność i nazwy przycisków.
- Brakujące ostrzeżenia i potwierdzenia.

#### Etap 2 — Główny ekran i przepływy

- Menu zasobnika i stan aktywnego urządzenia.
- Najczęstsze przepływy użytkownika.
- Informacja zwrotna i postęp operacji.

#### Etap 3 — Okna ustawień i nawigacja

- Uporządkowanie ustawień i opcji zaawansowanych.
- Menedżer aplikacji, diagnostyka i okna podrzędne.
- Ujednolicenie formularzy.

#### Etap 4 — System wizualny, DPI i dostępność

- Wspólny system wizualny.
- Skalowanie DPI.
- Obsługa klawiaturą i dostępność.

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

### 20.11. Rekomendacja końcowa

Odpowiedz jednoznacznie:

1. Czy nowy użytkownik potrafi bez instrukcji podłączyć telefon
   i wykonać pierwsze zadanie?
2. Czy struktura menu odpowiada najczęstszym zadaniom?
3. Czy liczba funkcji pozostaje ergonomiczna?
4. Czy zawsze wiadomo, którego urządzenia dotyczy operacja?
5. Czy akcje ryzykowne są wyraźnie odróżnione od codziennych?
6. Czy interfejs sprawia wrażenie profesjonalnego produktu?
7. Czy menu zasobnika powinno pozostać głównym interfejsem?
8. Który wariant przeprojektowania rekomendujesz?
9. Jakie trzy zmiany przyniosą największą poprawę?
10. Co należy zachować, ponieważ działa dobrze?

Zakończ raport krótką rekomendacją dla właściciela projektu,
wskazującą pierwszą konkretną zmianę wartą wdrożenia.

---

## 21. Bezwzględne zasady jakości audytu

- Przestrzegaj zasady Backend / Core Freeze z sekcji 3.1.
- Opieraj wnioski na aktualnym interfejsie i kodzie widoku.
- Używaj dokładnych nazw funkcji i plików.
- Podawaj numery linii odniesione do analizowanego SHA.
- Stosuj bezpośrednie linki do kodu na GitHubie.
- Nie wymyślaj problemów w celu wypełnienia raportu.
- Nie przedstawiaj przypuszczeń jako potwierdzonych problemów.
- Nie oceniaj wyglądu nieobejrzanych ekranów jako faktu.
- Nie podawaj fikcyjnych liczb kliknięć ani współczynników kontrastu.
- Weryfikuj zgodność przykładów z PowerShell 5.1.
- Uwzględniaj polską i angielską wersję interfejsu.
- Zachowaj zgodność z obecnymi funkcjami, o ile nie ma
  uzasadnienia dla ich zmiany.
- Nie proponuj zmiany technologii interfejsu.
- Nie rekomenduj rozwiązań nieproporcjonalnych do skali projektu.
- Podawaj konkretne przykłady implementacji.
- Podawaj sposób sprawdzenia poprawek na ekranie.
- Doceniaj dobrze zaprojektowane elementy i wskaż,
  które rozwiązania należy zachować.
- Utrzymuj równowagę między ergonomią, czytelnością i estetyką.
- Nie wprowadzaj żadnych zmian w repozytorium podczas audytu.

Końcowy raport powinien nadawać się do bezpośredniego
przekształcenia w uporządkowany backlog zadań projektowych
i zmian w interfejsie.

# ADB Monitor 3.0.0 · audyt techniczny i funkcjonalny

**31 grudnia 2026** · [odyn1982/ADB-MONITOR, gałąź main](https://github.com/odyn1982/ADB-MONITOR/tree/a43325c7ecfc513395e9b38cdbcc166f60d8ed09)<br>
**Badany commit** [`a43325c7ecfc513395e9b38cdbcc166f60d8ed09`](https://github.com/odyn1982/ADB-MONITOR/commit/a43325c7ecfc513395e9b38cdbcc166f60d8ed09) z 29 grudnia 2026, 14:08 UTC. Ponownie zweryfikowano HEAD main przed zakończeniem audytu.<br>
**Zakres** [docs/AUDIT_PROMPT_NO_UI.md 1-47](https://github.com/odyn1982/ADB-MONITOR/blob/a43325c7ecfc513395e9b38cdbcc166f60d8ed09/docs/AUDIT_PROMPT_NO_UI.md#L1-L47) · [pełne wymagania audytu](https://github.com/odyn1982/ADB-MONITOR/blob/a43325c7ecfc513395e9b38cdbcc166f60d8ed09/docs/AUDIT_PROMPT_NO_UI.md) · [src/01-State.ps1 1-6](https://github.com/odyn1982/ADB-MONITOR/blob/a43325c7ecfc513395e9b38cdbcc166f60d8ed09/src/01-State.ps1#L1-L6) · [CHANGELOG.md 5-29](https://github.com/odyn1982/ADB-MONITOR/blob/a43325c7ecfc513395e9b38cdbcc166f60d8ed09/CHANGELOG.md#L5-L29)

[Wnioski](#start) · [Oceny](#oceny) · [Architektura i testy](#tech) · [Rejestr](#rejestr) · [Funkcje i 20 przepływów](#produkt) · [Interfejs i polecenia](#okna) · [Kolejność prac](#plan)

<a id="start"></a>

## 1. Executive Summary

**Rekomendacja wydawnicza — najpierw poprawka stabilizacyjna 3.0.x.** Na jednym telefonie aplikacja daje użyteczny skrót do stanu połączenia, zrzutów i diagnostyki. Na stanowisku z kilkoma telefonami nie polecam tej wersji do nienadzorowanej automatyzacji ani równoległych operacji na ważnych danych. Najpoważniejsze przypadki występują w przejściu między stanami. Przykładowo, po wskazaniu telefonu B aplikacja potwierdziła już wybór w powiadomieniu, a funkcja wydająca cel polecenia zwróciła A.

| Decyzja | Podstawa | Pierwsza czynność |
|---|---|---|
| Zabezpieczyć wybór telefonu | UI-FUNC-001, TECH-001. Dwa różne mechanizmy pomyłki, oba odtworzone | Zablokować nowe działania do potwierdzenia numeru. Usunąć wnioskowanie po samym modelu |
| Zachować poprzednie dane | TECH-002 i PROD-002. Sprzątanie transferu oraz konflikt plików migracji | Wyłączyć usuwanie nazw, których własności nie potwierdzono. Dodać test konfliktu |
| Przywrócić kontrolę po przerwie | UI-FUNC-002 i UI-FUNC-005, TECH-003 i TECH-005 | Udostępnić wznowienie bez telefonu. Każde przerwane żądanie musi pozostawić okno w określonym stanie |
| Zachować obecną platformę | Istnieją działające parsery, rozdzielone źródła, kolejka wyników i testy startu PL/EN | Poprawić przejścia stanów przed zmianą technologii |

**Bilans** obejmuje 32 pozycje, w tym 4 krytyczne, 25 ważnych i 3 usprawnienia. Spośród nich 28 ma dowód w kodzie lub próbie, 3 opisują skutki prawdopodobne, a 1 jest hipotezą produktową. Status „potwierdzone” przy ryzyku utraty danych dotyczy decyzji programu, np. zlecenia usunięcia. W audycie nie usuwano danych urządzenia ani użytkownika.

**Mocne strony.** Zostawiłbym rozdzielenie źródeł od jednoplikowej dystrybucji, selekcję urządzeń po serialu w dialogach, zapis odzyskiwania przed odcięciem, ochronę krytycznych pakietów przed potwierdzeniem, podgląd diagnostyki do udostępnienia oraz próby uruchomienia programu w CI. Wysoką opłacalność mają zmiany kilku warunków w obsłudze baterii, menu oraz dostępności celu i poprawienie informacji o wyniku w historii.

**Metoda i ograniczenia.** Lokalny checkout wskazywał `3460cb4b252ab0263d731a055451892b610368b9` (2.8.0), bez dokumentu zlecenia. GitHub i osobny płytki klon wskazały ten sam nowszy SHA. Commit aktualizuje trzy dokumenty audytu. Punktem odniesienia promptu jest 9b967a09, wszystkie odsyłacze do kodu poniżej są przypięte do badanego main. Wszystkie prace z plikami raportu i testami wykonano poza lokalnym katalogiem projektu. Zbadano źródła, wynik scalania, oba BAT, testy, narzędzia budowania, przepływy GitHub Actions, obie instrukcje, opis narzędzi i historię zmian. Wcześniejszy [docs/AUDIT_FIXES_3.0.0.md 12-23](https://github.com/odyn1982/ADB-MONITOR/blob/a43325c7ecfc513395e9b38cdbcc166f60d8ed09/docs/AUDIT_FIXES_3.0.0.md#L12-L23) to kontekst. Ustalenia i identyfikatory są nowe.

Próby lokalne używały Windows PowerShell 5.1, danych syntetycznych, funkcji z repozytorium i atrap. Otwarcia okien, instalację i usuwanie oceniono na podstawie kodu i logów odizolowanego wykonania GitHub Actions dla tego SHA. Nie wykonywałem instalacji ani pełnej sesji GUI na komputerze użytkownika. Nie uruchamiałem prawdziwego ADB, telefonu, IoT, OTA ani aktualizacji produktu. Nie wykonano ośmiogodzinnej próby, badań użytkowników, fizycznego uśpienia, testów OEM ani weryfikacji podpisu opublikowanego ZIP. **Niezweryfikowane** pozostają faktyczne czasy całych przepływów, zachowanie sprzętu i potwierdzenie każdego kliknięcia. UI Freeze obowiązuje w całym raporcie.

<a id="oceny"></a>

## 2. Karta ocen

Skala ekspercka dotyczy badanego kodu. 0 oznacza brak działającej ścieżki, 5 działający wariant podstawowy z istotnymi lukami, 8 dobrze zabezpieczone typowe ścieżki, 10 także powtarzalne potwierdzenie scenariuszy brzegowych. Częstotliwości błędów w populacji i procentu pokrycia kodu nie mierzono. Ocena wydajności dotyczy konstrukcji i lokalnych prób, ocena startu obejmuje symulowany telefon.

| Obszar | Ocena | Uzasadnienie |
|---|---:|---|
| Architektura | 7/10 | 37 jednostek i centralny rejestr komend. Przepływy silnie związane przez stan skryptu, TECH-003, TECH-005 |
| Jakość kodu | 7/10 | Małe funkcje, walidacja i finally. Różne formy wyniku i powtórzone reguły migracji, TECH-011, PROD-002 |
| Wydajność | 6/10 | Odczyty w tle, tracker, lista wirtualna. Praca na wątku okien i zapis dużego logu, TECH-006, TECH-010 |
| Stabilność | 5/10 | Ponowienia i izolacja kroku zamknięcia. Po przerwie część akcji nie wraca do pracy, UI-FUNC-002 |
| Bezpieczeństwo | 5/10 | DPAPI, kontrola profilu i sumy. Realne luki ochrony celu i poprzedniego pliku, TECH-001/002/007 |
| Testy i CI | 8/10 | 229 testów i działająca macierz PL/EN. Brak krytycznych splotów zdarzeń i pełnego testu wydawanego ZIP, TECH-014 |
| Wartość użytkowa | 8/10 | Szybki zrzut, pliki, bateria i diagnostyka dostępne bez budowy poleceń, UF-08/13/16 |
| Kompletność funkcji | 8/10 | Zaimplementowano wszystkie główne rodziny. Część zależy od narzędzi i uprawnień, UF-07/11/14 |
| Przepływy użytkownika | 6/10 | Krótkie ścieżki podstawowe. Odzyskanie i rozróżnienie wyników wymagają dodatkowych czynności, PROD-001/003 |
| Niezawodność codziennej pracy | 5/10 | Zakończenie w tle działa także po zmianie telefonu. Wybór, anulowanie i migracja wymagają zabezpieczenia |
| Poprawność wykrycia urządzenia przy starcie | 7/10 | Pierwszy odczyt przed pętlą i dwa potwierdzenia startu z atrapą. Brak potwierdzenia sprzętowego, wieloznaczność identycznych modeli |
| Obsługa błędów z perspektywy użytkownika | 6/10 | Dobre wskazówki zgody i braku ADB. Niepewne wyniki sieci i odczytów, UI-FUNC-003/007 |
| Lokalizacja | 8/10 | 874 klucze w każdym języku, zgodne indeksy parametrów i smoke. Stara kopia opisu baterii, UI-FUNC-003 |
| Poprawność działania interfejsu | 5/10 | 100 identyfikatorów prowadzi do obsługi. Potwierdzone błędy celu, filtrów, gotowości i wznowienia |

**Tech Score** = 38 / 6 = **6,33/10**. **Product Score** = 53 / 8 = **6,625/10**.<br>
**Overall Score** = (38/6 + 53/8) / 2 = **6,48/10**. Wagi wynoszą 50% i 50%. Oceny dotyczą 6 i 8 kategorii. Dla niezebranych pomiarów sprzętowych obowiązuje N/A.

<a id="tech"></a>

## 3. Mapa architektury i dowody techniczne

### 3.1. Stan obecny i miejsca zmian

```mermaid
flowchart TD
  B["01-Bootstrap · param, WinForms, mutex"] --> S["01-State · domyślne wartości"]
  S --> M["90-Main · konfiguracja, tray, Run"]
  M --> W["Okna, menu i polecenia 04, 09, 13, 17, 19, 22"]
  M --> T["Timery WinForms"]
  T --> P["25-Status · próba devices"]
  P --> A["05-Async · proces, HTTP, runspace"]
  A --> R["05-Transport · parser listy"]
  R --> D["Bieżący stan urządzeń · serial, pokolenie, lista"]
  D --> W
  D --> H["06, 07, 08 · bateria, most, możliwości"]
  H --> A
  W --> X["05-Adb · wywołania i łańcuchy"]
  W --> J["24-Jobs · zadania, historia, wyjście"]
  T --> J
  J --> X
  X --> E["adb.exe i Java"]
  J --> F["16, 18, 21 · tracker, procesy, logi"]
  F --> P
  X --> J
  J --> W
  W --> C["03-Core · zapis ustawień"]
  H --> K["Odzyskiwanie ładowania i gniazdko"]
  M --> L["26-Lifecycle · wznowienie i koniec sesji"]
  L --> K
```

**Budowanie.** [build/Merge-Source.ps1 8-38](https://github.com/odyn1982/ADB-MONITOR/blob/a43325c7ecfc513395e9b38cdbcc166f60d8ed09/build/Merge-Source.ps1#L8-L38) sortuje jednostki porządkiem ordinalnym, sprawdza składnię każdej, normalizuje końce linii, scala z CRLF i porównuje wynik. Druga kontrola porównuje osadzony deinstalator oraz README narzędzi. W trybie Check niczego nie zapisuje. To kontrola zawartości tekstowej, nie porównanie bajtowe BOM. Kod zmieniaj w `src/`, potem wygeneruj `adb_monitor.ps1`. W katalogu głównym pozostały historyczne ZIP 2.6.1 i 2.7.0. Nie są paczką 3.0.0.

**Kolejność ma znaczenie.** [src/01-Bootstrap.ps1 6-35](https://github.com/odyn1982/ADB-MONITOR/blob/a43325c7ecfc513395e9b38cdbcc166f60d8ed09/src/01-Bootstrap.ps1#L6-L35) zawiera blok parametrów, inicjalizację bibliotek, natywnych metod i mutex sesji z oczekiwaniem do 5 s. Musi poprzedzać instrukcje wykonywalne. [src/01-State.ps1 1-35](https://github.com/odyn1982/ADB-MONITOR/blob/a43325c7ecfc513395e9b38cdbcc166f60d8ed09/src/01-State.ps1#L1-L35) · [src/01-State.ps1 169-177](https://github.com/odyn1982/ADB-MONITOR/blob/a43325c7ecfc513395e9b38cdbcc166f60d8ed09/src/01-State.ps1#L169-L177) czyta m.in. kulturę oraz obecność znacznika portable. Przesunięcie inicjalizacji stanu za Load-MonitorConfig wyzerowałoby wartości użytkownika. Definicja T może poprzedzać słownik, gdyż wywołanie następuje później. Inaczej jest z wykonywanymi od razu deklaracjami, np. słownikiem i dopisaniem limitów w [src/09-Commands.ps1 114-123](https://github.com/odyn1982/ADB-MONITOR/blob/a43325c7ecfc513395e9b38cdbcc166f60d8ed09/src/09-Commands.ps1#L114-L123) oraz zagnieżdżonymi tablicami w [src/09-Menu.ps1 5-18](https://github.com/odyn1982/ADB-MONITOR/blob/a43325c7ecfc513395e9b38cdbcc166f60d8ed09/src/09-Menu.ps1#L5-L18). Przeniesienie 90-Main przed definicje pozostawiłoby je niedostępne do wyjścia z Run. Komentarz w Main o jedynym wykonywalnym fragmencie jest uproszczeniem.

**Granice i koszty.** Tekstowe zliczenie nagłówków `function` na początku linii dało 561 nazw, a wyszukanie odwołań `$script:` bez rozróżniania wielkości liter dało 199 różnych nazw. To wskaźnik zależności, nie liczba pól biznesowych. Łatwo dołożyć polecenie do tabeli, trudniej ustalić skutki zmiany pokolenia dla zadań, ładowania i formularzy. Przykładowo Update-AdbStatus jednocześnie rozstrzyga wybór, odczyty i informowanie, a Save-SettingsForm stosuje ustawienia, autostart, monitor awarii i język. Nazwy Start, Complete i Request dobrze objaśniają cykl. Update-ExternalTools oznacza odpytywanie procesów, nie pobieranie aktualizacji. Wspólny zakres upraszcza wydanie, utrudnia izolację testów. Największy koszt kolejnej funkcji to dzisiaj sprawdzanie jej zachowania podczas zmiany celu, wznawiania i wyjścia.

### 3.2. Cykl życia, responsywność i zasoby

| Odcinek | Ustalenie i znaczenie |
|---|---|
| Pierwszy odczyt | [src/90-Main.ps1 2-48](https://github.com/odyn1982/ADB-MONITOR/blob/a43325c7ecfc513395e9b38cdbcc166f60d8ed09/src/90-Main.ps1#L2-L48) · [src/25-Status.ps1 15-65](https://github.com/odyn1982/ADB-MONITOR/blob/a43325c7ecfc513395e9b38cdbcc166f60d8ed09/src/25-Status.ps1#L15-L65) Konfiguracja, język, ikony, zdarzenia, odczyt odzyskiwania, wyszukanie ADB i natychmiastowa próba z limitem 4 s. Stan początkowy nie oznacza jeszcze gotowości telefonu. Panel i komunikaty po 1,5 s. Nie ma gwarancji odpowiedzi ADB przed ukazaniem panelu |
| Tracker i odpytywanie | [src/16-ExternalTools.ps1 238-289](https://github.com/odyn1982/ADB-MONITOR/blob/a43325c7ecfc513395e9b38cdbcc166f60d8ed09/src/16-ExternalTools.ps1#L238-L289) · [src/25-Status.ps1 78-141](https://github.com/odyn1982/ADB-MONITOR/blob/a43325c7ecfc513395e9b38cdbcc166f60d8ed09/src/25-Status.ps1#L78-L141) Zmiana długości wyjścia track-devices wyzwala odczyt pełnej listy. Pierwsze ustawienie długości jest pomijane. Gdy pojawiły się bajty, interwał rośnie z 3 do 10 s. Przy problemie wraca do 3 s. Kolejna próba trackera po 10 s. Po trzech nieudanych próbach urządzeń restart może ruszyć tylko poza zadaniami, oknem i charge. Odstępy 30/120/600 s dotyczą kolejnych dopuszczalnych prób, po trzech zostaje ręczne wznowienie |
| Wybór i wynik | [src/05-Transport.ps1 8-40](https://github.com/odyn1982/ADB-MONITOR/blob/a43325c7ecfc513395e9b38cdbcc166f60d8ed09/src/05-Transport.ps1#L8-L40) · [src/25-Status.ps1 144-252](https://github.com/odyn1982/ADB-MONITOR/blob/a43325c7ecfc513395e9b38cdbcc166f60d8ed09/src/25-Status.ps1#L144-L252) · [src/05-Async.ps1 131-134](https://github.com/odyn1982/ADB-MONITOR/blob/a43325c7ecfc513395e9b38cdbcc166f60d8ed09/src/05-Async.ps1#L131-L134) Parser zwraca gotowe i pozostałe urządzenia. Priorytet stanu device może zasłonić równoczesne unauthorized. Dialog przypina serial, potem preferencja, aktualny wpis i USB. Zmiana czyści szczegóły i zwiększa Generation. Bateria używa obu pól, po spóźnieniu zeruje termin. Caps i bridge mają lukę TECH-003. Bateria co 15 lub 30 s przy najbliższej próbie, nie niezależny zegar czasu rzeczywistego |
| Krótkie wywołania | [src/05-Adb.ps1 132-165](https://github.com/odyn1982/ADB-MONITOR/blob/a43325c7ecfc513395e9b38cdbcc166f60d8ed09/src/05-Adb.ps1#L132-L165) · [src/05-Adb.ps1 175-225](https://github.com/odyn1982/ADB-MONITOR/blob/a43325c7ecfc513395e9b38cdbcc166f60d8ed09/src/05-Adb.ps1#L175-L225) · [src/16-ExternalTools.ps1 20-36](https://github.com/odyn1982/ADB-MONITOR/blob/a43325c7ecfc513395e9b38cdbcc166f60d8ed09/src/16-ExternalTools.ps1#L20-L36) · [src/04-Theme.ps1 221-250](https://github.com/odyn1982/ADB-MONITOR/blob/a43325c7ecfc513395e9b38cdbcc166f60d8ed09/src/04-Theme.ps1#L221-L250) Invoke-AdbUtf8 czyta oba strumienie asynchronicznie i zwalnia proces. Invoke-Adb redukuje wynik do tekstu i czasem traci kod błędu. Invoke-ToolCapture zachowuje kod, lecz scala tekst. Pierwsze oczekiwanie może zabrać do 150 ms na krok. Potem okno modalne z timerem 40 ms, widoczne od 700 ms, Stop od 3 s. Menu jest czasowo odłączone. Invoke-InDialog przywraca głębokość w finally |
| Asynchroniczne | [src/05-Async.ps1 18-112](https://github.com/odyn1982/ADB-MONITOR/blob/a43325c7ecfc513395e9b38cdbcc166f60d8ed09/src/05-Async.ps1#L18-L112) · [src/24-Jobs.ps1 401-423](https://github.com/odyn1982/ADB-MONITOR/blob/a43325c7ecfc513395e9b38cdbcc166f60d8ed09/src/24-Jobs.ps1#L401-L423) Timer 100 ms zbiera gotowe wyniki po usunięciu z kolekcji. WMI używa odrębnego runspace. Po zakończeniu adb odczyt potoku ma dodatkowe okno ok. 1,5 s. Timer 1500 ms izoluje wyjątki poszczególnych kroków. UiBusy wstrzymuje tę pętlę, ale nie każdą odpowiedź async. Dialogi modalne mogą nadal obsługiwać zdarzenia, co wymaga kontroli właściciela i świeżości |
| Łańcuchy | [src/05-Adb.ps1 231-271](https://github.com/odyn1982/ADB-MONITOR/blob/a43325c7ecfc513395e9b38cdbcc166f60d8ed09/src/05-Adb.ps1#L231-L271) · [src/05-Adb.ps1 306-345](https://github.com/odyn1982/ADB-MONITOR/blob/a43325c7ecfc513395e9b38cdbcc166f60d8ed09/src/05-Adb.ps1#L306-L345) · [src/24-Jobs.ps1 99-117](https://github.com/odyn1982/ADB-MONITOR/blob/a43325c7ecfc513395e9b38cdbcc166f60d8ed09/src/24-Jobs.ps1#L99-L117) Start-AdbChain zapisuje kontekst. Start-AdbChainStep uruchamia konkretny argument z wyjściem do pliku GUID. Między krokami Update-BackgroundAdbTasks sprawdza obecność serialu. Trwający krok nie zmienia celu po wyborze B. Gdy A pozostaje na liście, kolejne kroki nadal dotyczą A. Po utracie A dalsze kroki są anulowane. Wynik ostatniego kroku nie wymaga aktywności A. Complete-AdbChain kieruje według rodzaju, a bridge dodatkowo stosuje Test-CallTarget. Nie wolno globalnie odrzucać historii zadań A |
| Timeout i anulowanie | [src/05-Adb.ps1 279-345](https://github.com/odyn1982/ADB-MONITOR/blob/a43325c7ecfc513395e9b38cdbcc166f60d8ed09/src/05-Adb.ps1#L279-L345) · [src/24-Jobs.ps1 42-76](https://github.com/odyn1982/ADB-MONITOR/blob/a43325c7ecfc513395e9b38cdbcc166f60d8ed09/src/24-Jobs.ps1#L42-L76) Aktywność plików i dla części typów czas procesora odnawiają limit bezczynności 30 min. Sideload jest wyjątkiem. Stop jest dostępny m.in. dla push, apkpull, recpull, narzędzi i kolejki upuszczeń. Zatrzymanie tej ostatniej czyści całą kolejkę. Przy wyjściu Stop-AllBackgroundAdbTasks usuwa tymczasowe wyjście, niedokończone lokalne kopie i katalog pakietu. To inna ścieżka niż zwykłe zakończenie anulowanego transferu |
| Uśpienie a wylogowanie | [src/26-Lifecycle.ps1 13-41](https://github.com/odyn1982/ADB-MONITOR/blob/a43325c7ecfc513395e9b38cdbcc166f60d8ed09/src/26-Lifecycle.ps1#L13-L41) · [src/06-Battery.ps1 442-457](https://github.com/odyn1982/ADB-MONITOR/blob/a43325c7ecfc513395e9b38cdbcc166f60d8ed09/src/06-Battery.ps1#L442-L457) Resume-AfterSleep zeruje błędy prób i termin baterii, zatrzymuje odczyty adb i tracker, zleca nową próbę za 2 s. Nie unieważnia wszystkich kontekstów. Close-ForSessionEnd ustawia SessionEnding, planuje powrót po 60 s w razie anulowania zamknięcia, daje ok. 3 s na odzyskiwanie, zatrzymuje tracker, crash i live log. Nie wykonuje całości Close-AppCleanly. TECH-005/006 i UI-FUNC-002 |
| Zwykłe wyjście | [src/24-Jobs.ps1 348-399](https://github.com/odyn1982/ADB-MONITOR/blob/a43325c7ecfc513395e9b38cdbcc166f60d8ed09/src/24-Jobs.ps1#L348-L399) · [src/90-Main.ps1 52-63](https://github.com/odyn1982/ADB-MONITOR/blob/a43325c7ecfc513395e9b38cdbcc166f60d8ed09/src/90-Main.ps1#L52-L63) Poczekaj, przerwij albo wróć. OTA ukrywa przerwanie. Łagodne wyjście zatrzymuje timery, async, przywraca ładowanie i izoluje kolejne kroki. Rejestracje statyczne, menu, NotifyIcon, ikony, fonty i mutex są porządkowane w finally. Awaryjne wyjście z Main nie jest pełnym odpowiednikiem ręcznego zamknięcia |
| Obiekty Windows | [src/04-Icons.ps1 8-29](https://github.com/odyn1982/ADB-MONITOR/blob/a43325c7ecfc513395e9b38cdbcc166f60d8ed09/src/04-Icons.ps1#L8-L29) · [src/04-Icons.ps1 59-100](https://github.com/odyn1982/ADB-MONITOR/blob/a43325c7ecfc513395e9b38cdbcc166f60d8ed09/src/04-Icons.ps1#L59-L100) · [src/04-Theme.ps1 26-35](https://github.com/odyn1982/ADB-MONITOR/blob/a43325c7ecfc513395e9b38cdbcc166f60d8ed09/src/04-Theme.ps1#L26-L35) · [src/09-Panel.ps1 238-251](https://github.com/odyn1982/ADB-MONITOR/blob/a43325c7ecfc513395e9b38cdbcc166f60d8ed09/src/09-Panel.ps1#L238-L251) · [src/17-Install.ps1 116-139](https://github.com/odyn1982/ADB-MONITOR/blob/a43325c7ecfc513395e9b38cdbcc166f60d8ed09/src/17-Install.ps1#L116-L139) Klon uchwytu ikony, DestroyIcon, zwalnianie Graphics, Brush, Pen, Bitmap, strumienia i obrazu to dobre wzorce. Panel jest chowany, jego zegar zatrzymywany i zwalniany przy Dispose wraz z menu. Dialogi krótkie przeważnie używają finally. TECH-015 dotyczy jednej ikony źródłowej. Nie wykazano narastającego wycieku GDI |
| Procesy i dysk | [src/16-ExternalTools.ps1 44-114](https://github.com/odyn1982/ADB-MONITOR/blob/a43325c7ecfc513395e9b38cdbcc166f60d8ed09/src/16-ExternalTools.ps1#L44-L114) · [src/18-CrashLogs.ps1 54-127](https://github.com/odyn1982/ADB-MONITOR/blob/a43325c7ecfc513395e9b38cdbcc166f60d8ed09/src/18-CrashLogs.ps1#L54-L127) · [src/15-Logs.ps1 138-173](https://github.com/odyn1982/ADB-MONITOR/blob/a43325c7ecfc513395e9b38cdbcc166f60d8ed09/src/15-Logs.ps1#L138-L173) Osobne mechanizmy dla adb, narzędzi, trackera, live i crash. Strumień crash jest czytany porcjami do 1 MiB, restartowany od 32 MiB po odczycie lub powyżej 64 MiB i 4 MiB błędów. Pierwsze sekundy są pomijane. Logcat live nie ma tej samej rotacji. Przerwane narzędzia i potomkowie wymagają pomiaru, TECH-006/013 |


### 3.3. Docelowy podział odpowiedzialności

```mermaid
flowchart LR
  UI["WinForms · widoki i identyfikatory komend"] --> Gate["Sprawdzenie gotowości i celu"]
  Gate --> Context["Kontekst zadania · Id, serial, generacja, właściciel"]
  Context --> Queue["Plany zadań i anulowanie"]
  Queue --> Adapters["Adaptery ADB, procesu, pliku, HTTP"]
  Adapters --> Result["Wynik · status, kod, dane, błąd"]
  Result --> History["Historia właściwego zadania"]
  Result --> State["Redukcja stanu po sprawdzeniu kontekstu"]
  State --> UI
  State --> Persist["Konfiguracja i odzyskiwanie"]
```

Zostawić scalanie oraz WinForms. Najpierw wydzielić w aktualnych plikach tworzenie kontekstu i wspólne zakończenie, potem oddzielić czyste przetwarzanie danych od efektów. Przekazywać małe hashtablice PS 5.1, kopiować wartości w chwili zlecenia zamiast udostępniać pracownikowi modyfikowalne obiekty okien. Stan telefonu potrzebuje zgodnego pokolenia, historia potrzebuje pierwotnego celu, a wpis odzyskiwania ma przetrwać rozłączenie. To trzy różne zasady. Kolejka z ograniczoną współbieżnością per telefon przyda się dla zapisów. Zbędne byłoby szeregowanie wszystkich niezależnych odczytów i wielka pula runspace.

Dla wolnego parsera najpierw zmierzyć uproszczone obliczenia. Ewentualny pracownik niech zwraca dane do istniejącej pompy. Zmiany kontrolek i sprawdzanie IsDisposed pozostają na wątku WinForms zgodnie z [zasadami dostępu do kontrolek w .NET](https://learn.microsoft.com/en-us/dotnet/desktop/winforms/controls/how-to-make-thread-safe-calls). W .NET Framework nie zakładać, że samo Kill potwierdza koniec procesu. [Dokumentacja Process.Kill](https://learn.microsoft.com/en-us/dotnet/api/system.diagnostics.process.kill?view=netframework-4.8.1) opisuje asynchroniczne zakończenie. Dla CPU i procesów osobne pomiary są bardziej opłacalne niż migracja całego stosu. Zysk dla jednego autora to mniejsza liczba miejsc do zmiany i testu, przy zachowaniu tego samego ZIP.

### 3.4. Granice zaufania, prywatność i wymagania

| Wejście lub komponent | Co rzeczywiście robi program | Wniosek i próba kontrolna |
|---|---|---|
| Telefon, ADB i tekst | [src/05-Adb.ps1 175-185](https://github.com/odyn1982/ADB-MONITOR/blob/a43325c7ecfc513395e9b38cdbcc166f60d8ed09/src/05-Adb.ps1#L175-L185) · [src/02-Common.ps1 81-131](https://github.com/odyn1982/ADB-MONITOR/blob/a43325c7ecfc513395e9b38cdbcc166f60d8ed09/src/02-Common.ps1#L81-L131) · [src/07-Bridge.ps1 2-15](https://github.com/odyn1982/ADB-MONITOR/blob/a43325c7ecfc513395e9b38cdbcc166f60d8ed09/src/07-Bridge.ps1#L2-L15) · [src/11-Files.ps1 70-106](https://github.com/odyn1982/ADB-MONITOR/blob/a43325c7ecfc513395e9b38cdbcc166f60d8ed09/src/11-Files.ps1#L70-L106) Proces bez powłoki Windows dla standardowych zapytań. Osobne cytowanie CRT i argumentu powłoki Androida dla schowka. Normalizacja komendy mostu usuwa prefiks i dodaje shell | Normalizacja nie jest filtrem dowolnych poleceń. Traktuj komendy użytkownika jako uprzywilejowaną konfigurację. Kontroluj serial, pakiet, argument i wynik w miejscu użycia. Test transportu znaków Unicode, końcowego ukośnika, odstępów i pustego tekstu na atrapie. Schowek ograniczony do 500 znaków, transliteracja może zmieniać treść. Dane i kod parowania pojawiają się w argumentach procesu. Nie archiwizować tych argumentów |
| Pliki i kontenery | [src/17-Install.ps1 2-69](https://github.com/odyn1982/ADB-MONITOR/blob/a43325c7ecfc513395e9b38cdbcc166f60d8ed09/src/17-Install.ps1#L2-L69) · [src/17-Install.ps1 116-138](https://github.com/odyn1982/ADB-MONITOR/blob/a43325c7ecfc513395e9b38cdbcc166f60d8ed09/src/17-Install.ps1#L116-L138) · [src/17-Install.ps1 273-300](https://github.com/odyn1982/ADB-MONITOR/blob/a43325c7ecfc513395e9b38cdbcc166f60d8ed09/src/17-Install.ps1#L273-L300) Rozpoznanie po rozszerzeniu, części po nazwach, ścieżki spłaszczane, CreateNew, zakaz kolizji, do 4096 wpisów i 8 GiB wybranych danych, nazwa do 180 znaków. Obraz do 4 MiB i wymiary sprawdzane po dekodowaniu. Sprzątanie wymaga bezpośredniego rodzica TEMP i wzorca z GUID | Nie utożsamiać heurystyki split z weryfikacją wspólnego pakietu. Sprawdzać zgodność metadanych bazowych i części, wolne miejsce, kompletność OBB i błędy kopiowania. Testować małe syntetyczne archiwa z duplikatami, limitami reprezentowanymi atrapą i odmową zapisu. TECH-002, UI-FUNC-004 |
| Ustawienia i narzędzia | [src/03-Core.ps1 14-80](https://github.com/odyn1982/ADB-MONITOR/blob/a43325c7ecfc513395e9b38cdbcc166f60d8ed09/src/03-Core.ps1#L14-L80) · [src/03-Core.ps1 115-136](https://github.com/odyn1982/ADB-MONITOR/blob/a43325c7ecfc513395e9b38cdbcc166f60d8ed09/src/03-Core.ps1#L115-L136) · [src/02-Common.ps1 57-67](https://github.com/odyn1982/ADB-MONITOR/blob/a43325c7ecfc513395e9b38cdbcc166f60d8ed09/src/02-Common.ps1#L57-L67) · [src/05-Adb.ps1 29-72](https://github.com/odyn1982/ADB-MONITOR/blob/a43325c7ecfc513395e9b38cdbcc166f60d8ed09/src/05-Adb.ps1#L29-L72) · [src/06-Battery.ps1 258-267](https://github.com/odyn1982/ADB-MONITOR/blob/a43325c7ecfc513395e9b38cdbcc166f60d8ed09/src/06-Battery.ps1#L258-L267) Jawna lista kluczy, wartości dopuszczalne, zapis przez plik roboczy. Przy nierozpoznawalnym pliku próba kopii .damaged. Wybór ścieżki zapisanej przed narzędziem lokalnym, PATH i lokalizacjami systemowymi. Hook limitu uruchamia polecenie Windows z prawami użytkownika | Plik z pojedynczym rozpoznawalnym kluczem może przejść częściowo, a bez ConfigVersion obowiązuje migracja 2.x z limitem 80. Nie importować bezwiednie hooka i ścieżek z obcego profilu portable. Wymagać kontroli pochodzenia i wersji EXE. W teście nie wykonuj prawdziwego hooka. Ustawienia poza tokenem są czytelne lokalnie |
| Gniazdka i token | [src/22-SmartPlug.ps1 2-82](https://github.com/odyn1982/ADB-MONITOR/blob/a43325c7ecfc513395e9b38cdbcc166f60d8ed09/src/22-SmartPlug.ps1#L2-L82) · [src/22-SmartPlug.ps1 100-128](https://github.com/odyn1982/ADB-MONITOR/blob/a43325c7ecfc513395e9b38cdbcc166f60d8ed09/src/22-SmartPlug.ps1#L100-L128) · [src/22-SmartPlug.ps1 174-213](https://github.com/odyn1982/ADB-MONITOR/blob/a43325c7ecfc513395e9b38cdbcc166f60d8ed09/src/22-SmartPlug.ps1#L174-L213) · [src/05-Async.ps1 137-160](https://github.com/odyn1982/ADB-MONITOR/blob/a43325c7ecfc513395e9b38cdbcc166f60d8ed09/src/05-Async.ps1#L137-L160) Home Assistant wymaga HTTPS i zgodnego hosta, token tylko dla tego wariantu, brak przekierowań. SecureString i zerowanie BSTR. Shelly 1/2 i Tasmota używają HTTP | Zachować [DPAPI bieżącego konta w Windows PowerShell](https://learn.microsoft.com/en-us/powershell/module/microsoft.powershell.security/convertfrom-securestring?view=powershell-5.1). Nie chroni jawnej wartości w użyciu, a przenośna kopia może wymagać ponownego podania tokenu. Host i origin pochodzą z tego samego profilu. Dla HTTP zakładać zaufaną sieć. Testować inny origin, przekierowanie, brak tokenu i zmianę urządzenia wyłącznie na atrapach. TECH-012 |
| UAD i aplikacje | [src/20-PackageSafety.ps1 64-121](https://github.com/odyn1982/ADB-MONITOR/blob/a43325c7ecfc513395e9b38cdbcc166f60d8ed09/src/20-PackageSafety.ps1#L64-L121) · [src/13-AppManager.ps1 84-121](https://github.com/odyn1982/ADB-MONITOR/blob/a43325c7ecfc513395e9b38cdbcc166f60d8ed09/src/13-AppManager.ps1#L84-L121) · [src/19-PhoneSettings.ps1 148-228](https://github.com/odyn1982/ADB-MONITOR/blob/a43325c7ecfc513395e9b38cdbcc166f60d8ed09/src/19-PhoneSettings.ps1#L148-L228) Pobranie listy na żądanie przez HTTPS, test wielkości co najmniej 1000 i co najmniej 90% znanych klasyfikacji, kontrola dwóch krytycznych wpisów. Blokada lokalna ma pierwszeństwo. Operacje managera sprawdzają profil 0 | Lista zewnętrzna to pomoc, nie autoryzacja. Brak danych nie dowodzi bezpieczeństwa. P14 zwróciła Blocked dla SystemUI i Unsafe oraz Warn dla Expert. Testować pustą i odrzuconą listę, profil inny niż 0 oraz błędną sekcję, TECH-004 |
| Logi, raport i komunikaty | [src/02-Common.ps1 16-46](https://github.com/odyn1982/ADB-MONITOR/blob/a43325c7ecfc513395e9b38cdbcc166f60d8ed09/src/02-Common.ps1#L16-L46) · [src/16-ExternalTools.ps1 201-234](https://github.com/odyn1982/ADB-MONITOR/blob/a43325c7ecfc513395e9b38cdbcc166f60d8ed09/src/16-ExternalTools.ps1#L201-L234) · [src/15-Logs.ps1 31-65](https://github.com/odyn1982/ADB-MONITOR/blob/a43325c7ecfc513395e9b38cdbcc166f60d8ed09/src/15-Logs.ps1#L31-L65) · [src/18-CrashLogs.ps1 131-148](https://github.com/odyn1982/ADB-MONITOR/blob/a43325c7ecfc513395e9b38cdbcc166f60d8ed09/src/18-CrashLogs.ps1#L131-L148) · [src/10-Notifications.ps1 26-55](https://github.com/odyn1982/ADB-MONITOR/blob/a43325c7ecfc513395e9b38cdbcc166f60d8ed09/src/10-Notifications.ps1#L26-L55) Debug po przekroczeniu 1 MiB zachowuje jedną poprzednią kopię, pamięć ostatnich błędów do 10. Diagnostyka do udostępnienia ma listę pól i podgląd przed zapisem. Pokazuje m.in. wersje, producenta, liczbę urządzeń i flagi limitu, root, plug oraz crash | Instrukcje [INSTRUKCJA.txt 131-135](https://github.com/odyn1982/ADB-MONITOR/blob/a43325c7ecfc513395e9b38cdbcc166f60d8ed09/INSTRUKCJA.txt#L131-L135) · [README_EN.txt 131-135](https://github.com/odyn1982/ADB-MONITOR/blob/a43325c7ecfc513395e9b38cdbcc166f60d8ed09/README_EN.txt#L131-L135) zbyt szeroko opisują pominięcie ustawień. Brak surowych sekretów w przejrzanym generatorze raportu, ale zwykły nagłówek logu zawiera serial, a debug może zawierać ścieżki i komunikaty wyjątków. Pliki użytkowe i archiwum awarii nie mają limitu czasu analogicznego do debug. Ograniczyć zakres eksportu i uzgodnić retencję, TECH-006, UI-FUNC-006, PROD-005. Nie zakładać poufności dymków na współdzielonym ekranie |
| Sieć i wydanie | [src/14-Updates.ps1 38-102](https://github.com/odyn1982/ADB-MONITOR/blob/a43325c7ecfc513395e9b38cdbcc166f60d8ed09/src/14-Updates.ps1#L38-L102) · [src/14-Updates.ps1 126-160](https://github.com/odyn1982/ADB-MONITOR/blob/a43325c7ecfc513395e9b38cdbcc166f60d8ed09/src/14-Updates.ps1#L126-L160) · [src/14-Updates.ps1 284-305](https://github.com/odyn1982/ADB-MONITOR/blob/a43325c7ecfc513395e9b38cdbcc166f60d8ed09/src/14-Updates.ps1#L284-L305) · [src/23-Integrity.ps1 2-26](https://github.com/odyn1982/ADB-MONITOR/blob/a43325c7ecfc513395e9b38cdbcc166f60d8ed09/src/23-Integrity.ps1#L2-L26) Repozytorium jest konfigurowalne, domyślnie odyn1982/ADB-MONITOR. Akceptowany jest digest lub zgodna suma z pliku. Kontrola nazwy, HTTPS GitHub, rozmiaru, sumy, AST wersji i UpdateReady. Klient HTTP buforuje do 32 MiB | Przy braku sumy aktualizacja jest wstrzymana. Błąd ręczny oferuje stronę, automatyczny odkłada ponowienie do około doby. Rozpakowanie i obliczenie skrótu są synchroniczne. Testy lokalnych atrap dla błędów i przerwania, TECH-007/009. Nie potwierdzono publikacji konkretnego wydania |
| Windows i zależności | [INSTRUKCJA.txt 12-13](https://github.com/odyn1982/ADB-MONITOR/blob/a43325c7ecfc513395e9b38cdbcc166f60d8ed09/INSTRUKCJA.txt#L12-L13) · [tools/README_TOOLS.txt 7-35](https://github.com/odyn1982/ADB-MONITOR/blob/a43325c7ecfc513395e9b38cdbcc166f60d8ed09/tools/README_TOOLS.txt#L7-L35) · [src/08-Capabilities.ps1 27-57](https://github.com/odyn1982/ADB-MONITOR/blob/a43325c7ecfc513395e9b38cdbcc166f60d8ed09/src/08-Capabilities.ps1#L27-L57) · [src/08-Capabilities.ps1 102-117](https://github.com/odyn1982/ADB-MONITOR/blob/a43325c7ecfc513395e9b38cdbcc166f60d8ed09/src/08-Capabilities.ps1#L102-L117) · [src/21-Scrcpy.ps1 65-104](https://github.com/odyn1982/ADB-MONITOR/blob/a43325c7ecfc513395e9b38cdbcc166f60d8ed09/src/21-Scrcpy.ps1#L65-L104) · [src/16-ExternalTools.ps1 150-192](https://github.com/odyn1982/ADB-MONITOR/blob/a43325c7ecfc513395e9b38cdbcc166f60d8ed09/src/16-ExternalTools.ps1#L150-L192) Windows 10/11 według instrukcji. Windows PowerShell 5.1, .NET Framework, WinForms, Drawing, HttpClient, WinRT opcjonalnie. Jedynym obowiązkowym narzędziem telefonu jest ADB. SDK 19 dla screenrecord, 21 m.in. dla scrcpy i managera, 24 dla ZIP bugreport, 26 dla restore, 30 dla parowania. Kod sprawdza scrcpy 1.24 OTG, 2.0 audio, 2.2 i API 31 aparat, 3.0 i API 29 wirtualny ekran | To progi w projekcie. Nie potwierdzono wszystkich kombinacji sprzętowych. Brak przypiętej wersji FFmpeg, aapt2, gnirehtet, bundletool i platform-tools. Java 11+ jest wymogiem instrukcji, Find-Java sprawdza lokalizację. Nieznana wersja scrcpy dopuszcza próbę. Windows Server w CI nie zastępuje obu desktopowych systemów. Dla Wi-Fi sprawdzono rozróżnienie między [połączeniem ADB](https://developer.android.com/tools/adb) i [trybami adbd usb i tcpip](https://android.googlesource.com/platform/packages/modules/adb/+/refs/heads/main/docs/user/adb.1.md) |

### 3.5. Budowanie, testy i wyniki

**Dowód z GitHub Actions** pochodzi z [uruchomienia 52537866103](https://github.com/odyn1982/ADB-MONITOR/actions/runs/52537866103) dla dokładnie tego commita. Każde z czterech zadań zakończyło się pomyślnie.

| Sprawdzenie | Wynik i ograniczenie |
|---|---|
| [Lint](https://github.com/odyn1982/ADB-MONITOR/actions/runs/52537866103/job/162547690737) | 37 części, zgodny instalator, 22 analizowane pliki bez komunikatów. [.github/workflows/ci.yml 13-28](https://github.com/odyn1982/ADB-MONITOR/blob/a43325c7ecfc513395e9b38cdbcc166f60d8ed09/.github/workflows/ci.yml#L13-L28) · [build/Test-Source.ps1 1-17](https://github.com/odyn1982/ADB-MONITOR/blob/a43325c7ecfc513395e9b38cdbcc166f60d8ed09/build/Test-Source.ps1#L1-L17) · [tests/PSScriptAnalyzerSettings.psd1 1-11](https://github.com/odyn1982/ADB-MONITOR/blob/a43325c7ecfc513395e9b38cdbcc166f60d8ed09/tests/PSScriptAnalyzerSettings.psd1#L1-L11) PSScriptAnalyzer 1.24.0 bada wynik scalania, skrypty build i tests oraz PowerShell wewnątrz BAT. Sześć wyłączeń reguł. Nie obejmuje powłoki BAT ani C# |
| [Pester](https://github.com/odyn1982/ADB-MONITOR/actions/runs/52537866103/job/162547691029) | 5.7.1, 229 zaliczonych, 0 pominiętych, 33,69 s w logu CI. [.github/workflows/ci.yml 30-48](https://github.com/odyn1982/ADB-MONITOR/blob/a43325c7ecfc513395e9b38cdbcc166f60d8ed09/.github/workflows/ci.yml#L30-L48) · [tests/AdbMonitor.Tests.ps1 25-58](https://github.com/odyn1982/ADB-MONITOR/blob/a43325c7ecfc513395e9b38cdbcc166f60d8ed09/tests/AdbMonitor.Tests.ps1#L25-L58) · [tests/AdbMonitor.Tests.ps1 95-117](https://github.com/odyn1982/ADB-MONITOR/blob/a43325c7ecfc513395e9b38cdbcc166f60d8ed09/tests/AdbMonitor.Tests.ps1#L95-L117) Składnia, kodowania, AST, lokalizacja, pomocnicze funkcje, ochrona i workflow. Skala testów wynika z ośmiu plików, nie tylko AdbMonitor.Tests |
| [Windows PL](https://github.com/odyn1982/ADB-MONITOR/actions/runs/52537866103/job/162547691281) i [EN](https://github.com/odyn1982/ADB-MONITOR/actions/runs/52537866103/job/162547691178) | Windows Server 2025, PS 5.1.26100.34029. Po 6 wywołań atrapy przy teście startu. Po 23 okna według licznika skryptu, 49 s i PROBLEMS 0. Panel odpowiednio 197 i 168 ms w tej próbie. W sekcji ERRORS są oczekiwane nieudane wyszukania opcjonalnych gnirehtet, FFmpeg i scrcpy. Uruchomienie tych narzędzi nie zostało tym potwierdzone |
| Start, okna, instalacja | [tests/Run-Smoke.ps1 11-42](https://github.com/odyn1982/ADB-MONITOR/blob/a43325c7ecfc513395e9b38cdbcc166f60d8ed09/tests/Run-Smoke.ps1#L11-L42) · [tests/Run-Smoke.ps1 45-80](https://github.com/odyn1982/ADB-MONITOR/blob/a43325c7ecfc513395e9b38cdbcc166f60d8ed09/tests/Run-Smoke.ps1#L45-L80) · [tests/Smoke.ps1 82-121](https://github.com/odyn1982/ADB-MONITOR/blob/a43325c7ecfc513395e9b38cdbcc166f60d8ed09/tests/Smoke.ps1#L82-L121) · [tests/Install-Smoke.ps1 6-12](https://github.com/odyn1982/ADB-MONITOR/blob/a43325c7ecfc513395e9b38cdbcc166f60d8ed09/tests/Install-Smoke.ps1#L6-L12) · [tests/Install-Smoke.ps1 69-128](https://github.com/odyn1982/ADB-MONITOR/blob/a43325c7ecfc513395e9b38cdbcc166f60d8ed09/tests/Install-Smoke.ps1#L69-L128) Rzeczywisty EXE z atrapą do pierwszej baterii, test blokady polityką w CI, następnie oddzielne wywołania okien. Część przebiegu (np. APK i aktualizacja) jest zasymulowana. Obie instalacje, ponowienie z zachowaniem 85%, odmowa deinstalacji i usunięcie z pozostawieniem narzędzi przeszły. To ponowienie instalatora, bez dowodu zdalnej aktualizacji między dwiema wersjami |
| Lokalne odtworzenie | Windows PowerShell 5.1.19041.6456. System miał Pester 3.4.0 i brak analizatora. Do osobnego katalogu pobrano wersje używane do weryfikacji. Merge -Check potwierdził oba pliki. Test-Source z 1.24.0 potwierdził 22 pliki i zero komunikatów. Launcher skompilowano w odrębnym stage. Pierwsze --check przekroczyło 30 s (kod 3), po powtórzeniu poza piaskownicą zweryfikowano EXE 3.0.0.0. --check tylko parsuje plik, nie dowodzi gotowości pętli |
| Własne próby | [Proby.ps1](Proby.ps1) i [Proby2.ps1](Proby2.ps1) korzystają z odrębnej kopii snapshot i modeli danych. [Audyt.Tests.ps1](Audyt.Tests.ps1.txt) uruchomiono w Pester 5.7.1. Na obecnym kodzie **9 oczekiwań docelowych nie jest spełnionych, 2 kontrole są spełnione**. Nie dodawać tych liczb do wyniku CI |

**Różnica lokalna.** Pierwsza pełna próba Pester w obciążonej piaskownicy z wyłączonym TestRegistry trwała 642,43 s, 224/229 zaliczeń. [tests/Installer.Tests.ps1 142-165](https://github.com/odyn1982/ADB-MONITOR/blob/a43325c7ecfc513395e9b38cdbcc166f60d8ed09/tests/Installer.Tests.ps1#L142-L165) · [Uninstall_ADB_Monitor.bat 16-28](https://github.com/odyn1982/ADB-MONITOR/blob/a43325c7ecfc513395e9b38cdbcc166f60d8ed09/Uninstall_ADB_Monitor.bat#L16-L28) porównanie pisowni ścieżki 8.3 i pełnej przy tym samym katalogu. [tests/Interface.Tests.ps1 259-266](https://github.com/odyn1982/ADB-MONITOR/blob/a43325c7ecfc513395e9b38cdbcc166f60d8ed09/tests/Interface.Tests.ps1#L259-L266) 686 ms wobec 100 ms. [tests/Stability.Tests.ps1 129-151](https://github.com/odyn1982/ADB-MONITOR/blob/a43325c7ecfc513395e9b38cdbcc166f60d8ed09/tests/Stability.Tests.ps1#L129-L151) · [tests/Stability.Tests.ps1 390-399](https://github.com/odyn1982/ADB-MONITOR/blob/a43325c7ecfc513395e9b38cdbcc166f60d8ed09/tests/Stability.Tests.ps1#L390-L399) trzy pozostałe różnice to brak oczekiwanego tekstu po opóźnieniu, obecność PID po 300 ms oraz start HTTP na localhost w 2188 ms przy progu 1500 ms. **Powtórzenie oddzielnie, poza piaskownicą** trwało 382,01 s. Z 229 testów przeszło 227, pominiętych 0. Ponownie zawiódł próg filtra 500 aplikacji (417 ms dla limitu 100 ms). Drugi błąd to 2832 ms dla uruchomienia wolnej atrapy ADB przy wymaganiu poniżej 1500 ms, [tests/Stability.Tests.ps1 129-135](https://github.com/odyn1982/ADB-MONITOR/blob/a43325c7ecfc513395e9b38cdbcc166f60d8ed09/tests/Stability.Tests.ps1#L129-L135). Test mierzy czas do powrotu wywołania. Nie rozstrzyga, jaka część przypadła na inicjalizację środowiska. Zmiana zestawu niepowodzeń i zielone CI osłabiają wniosek o stałym defekcie czasowym. Dla filtra mamy dodatkowo potwierdzoną pracę na wątku WinForms (TECH-010). Rozbieżności traktuję jako materiał do TECH-014. Dla testu ścieżek porównywać obie kanoniczne postaci i właściwość IsInstalled, dla czasów zapisywać środowisko, zimny start i rozkład. Nie ma podstaw, aby z samego testu pisowni wyciągać wniosek o usunięciu innego katalogu.

**Kilka warstw weryfikacji.** [tests/Source.ps1 4-32](https://github.com/odyn1982/ADB-MONITOR/blob/a43325c7ecfc513395e9b38cdbcc166f60d8ed09/tests/Source.ps1#L4-L32) · [tests/Installer.Tests.ps1 5-21](https://github.com/odyn1982/ADB-MONITOR/blob/a43325c7ecfc513395e9b38cdbcc166f60d8ed09/tests/Installer.Tests.ps1#L5-L21) · [tests/AdbMonitor.Tests.ps1 294-306](https://github.com/odyn1982/ADB-MONITOR/blob/a43325c7ecfc513395e9b38cdbcc166f60d8ed09/tests/AdbMonitor.Tests.ps1#L294-L306) testy normalnie ładują źródła poza Bootstrap i Main oraz podmieniają efekty. AST jest używane do kontroli struktury i selektywnego wydobycia funkcji BAT. Jest przydatne, ale omija kolejność wywołań, pętlę wiadomości i zachowanie powłoki. [tests/Product.Tests.ps1 45-144](https://github.com/odyn1982/ADB-MONITOR/blob/a43325c7ecfc513395e9b38cdbcc166f60d8ed09/tests/Product.Tests.ps1#L45-L144) · [tests/Regression.Tests.ps1 15-63](https://github.com/odyn1982/ADB-MONITOR/blob/a43325c7ecfc513395e9b38cdbcc166f60d8ed09/tests/Regression.Tests.ps1#L15-L63) · [tests/Review.Tests.ps1 147-225](https://github.com/odyn1982/ADB-MONITOR/blob/a43325c7ecfc513395e9b38cdbcc166f60d8ed09/tests/Review.Tests.ps1#L147-L225) · [tests/Safety.Tests.ps1 124-178](https://github.com/odyn1982/ADB-MONITOR/blob/a43325c7ecfc513395e9b38cdbcc166f60d8ed09/tests/Safety.Tests.ps1#L124-L178) · [tests/Stability.Tests.ps1 349-389](https://github.com/odyn1982/ADB-MONITOR/blob/a43325c7ecfc513395e9b38cdbcc166f60d8ed09/tests/Stability.Tests.ps1#L349-L389) uzupełniają kontrolę o rzeczywiste krótkie procesy zastępcze, kopie robocze, zmianę telefonu, anulowanie, sesję i wycofanie aktualizacji. [tests/Interface.Tests.ps1 20-55](https://github.com/odyn1982/ADB-MONITOR/blob/a43325c7ecfc513395e9b38cdbcc166f60d8ed09/tests/Interface.Tests.ps1#L20-L55) · [tests/fake-adb/FakeAdb.cs 14-40](https://github.com/odyn1982/ADB-MONITOR/blob/a43325c7ecfc513395e9b38cdbcc166f60d8ed09/tests/fake-adb/FakeAdb.cs#L14-L40) pokrywają rozwiązywanie poleceń oraz sterowane odpowiedzi. Warto zachować wszystkie warstwy.

**Dystrybucja.** [build/Build-Launcher.ps1 5-24](https://github.com/odyn1982/ADB-MONITOR/blob/a43325c7ecfc513395e9b38cdbcc166f60d8ed09/build/Build-Launcher.ps1#L5-L24) · [build/Launcher.cs 16-52](https://github.com/odyn1982/ADB-MONITOR/blob/a43325c7ecfc513395e9b38cdbcc166f60d8ed09/build/Launcher.cs#L16-L52) · [build/Render-InstallerPreview.ps1 5-26](https://github.com/odyn1982/ADB-MONITOR/blob/a43325c7ecfc513395e9b38cdbcc166f60d8ed09/build/Render-InstallerPreview.ps1#L5-L26) kompilacja przez csc Framework v4.0.30319, AnyCPU, porównanie FileVersion, próba parsera. Podgląd instalatora zastępuje końcowe ShowDialog i renderuje formularz, nie testuje wykonania instalacji. [.github/workflows/release.yml 14-57](https://github.com/odyn1982/ADB-MONITOR/blob/a43325c7ecfc513395e9b38cdbcc166f60d8ed09/.github/workflows/release.yml#L14-L57) · [.github/workflows/release.yml 60-80](https://github.com/odyn1982/ADB-MONITOR/blob/a43325c7ecfc513395e9b38cdbcc166f60d8ed09/.github/workflows/release.yml#L60-L80) · [build/Sign-Scripts.ps1 36-59](https://github.com/odyn1982/ADB-MONITOR/blob/a43325c7ecfc513395e9b38cdbcc166f60d8ed09/build/Sign-Scripts.ps1#L36-L59) tag v*, powtórzenie scalania i Pester, opcjonalny podpis PS1, kontrola wersji, dwa BAT, PS1, dokumentacja, icons, instrukcja narzędzi i kompilowany EXE. Następnie ZIP i sha256, szkic i publikacja po przesłaniu obu plików. Narzędzia Android nie są dołączane przez release. Zgodność potwierdzona na poziomie reguł i generowania. Brak dowodu zgodności bajtowej publicznej paczki z tym SHA. [.github/workflows/weekly-cleanup.yml 17-33](https://github.com/odyn1982/ADB-MONITOR/blob/a43325c7ecfc513395e9b38cdbcc166f60d8ed09/.github/workflows/weekly-cleanup.yml#L17-L33) · [.github/workflows/weekly-cleanup.yml 43-70](https://github.com/odyn1982/ADB-MONITOR/blob/a43325c7ecfc513395e9b38cdbcc166f60d8ed09/.github/workflows/weekly-cleanup.yml#L43-L70) osobna retencja ukończonych uruchomień przez 90 dni nie zarządza logami użytkownika.

### 3.6. Powtarzalność i brakujące testy

**Zmierzony mikrotest.** W PS 5.1 wygenerowałem 500 nazw pakietów, 100 oznaczonych jako systemowe i 10 wyłączonych, bez UAD. Dwie serie po sześć pomiarów Stopwatch obejmują parser i osobno Select-Apps dla kategorii wszystkich zainstalowanych i frazy `app4`. Za każdym razem 500 rekordów i 111 trafień. Współbieżne obciążenie oraz izolacja silnie wpływały na wynik. To czas funkcji bez ADB, listy WinForms i rysowania. Nie należy go ekstrapolować na czas ładowania na komputerze użytkownika. Osobna próba pliku fake-adb zwróciła 240 aplikacji, więc nie zastępuje danych syntetycznych.

| Seria w ms, pierwsza próba wliczona | Parser | Filtr |
|---|---|---|
| 1 | 3054, 2256, 2118, 3202, 2971, 3418 | 1178, 678, 608, 496, 555, 412 |
| 2 | 2956, 2337, 2058, 2089, 2017, 859 | 1239, 409, 288, 282, 367, 115 |

**Priorytety uzupełnienia testów.**

| Kolejność | Brak i poziom | Dane kontrolowane i warunek zaliczenia |
|---:|---|---|
| 1 | UI-FUNC-001, TECH-001, integracja poleceń | Identyczne modele i opóźnione devices, A→B→A. Żadnego nowego polecenia pod starym numerem |
| 2 | TECH-002, PROD-002, własność plików | Istniejąca kopia, przerwanie przed zapisem, dwa dzienniki recovery. Wszystkie wcześniejsze bajty pozostają osiągalne |
| 3 | TECH-005/012, UI-FUNC-005, sesja | Mock root i HTTP, odcięcie, przełączenie i zamknięcie w różnej kolejności. Brak odcięcia po rozpoczęciu wylogowania i możliwość odzyskania bez telefonu |
| 4 | TECH-003/004, UI-FUNC-002/004, formularz | Zajęte klucze, błędna sekcja, resume przed odpowiedzią i szybkie OK. Brak fałszywej gotowości |
| 5 | TECH-007/008/009, PROD-006, VM wydania | Z poprzedniej wersji do finalnej paczki, odmowa zapisu, ponowny start, oba języki, portable, kontrola skrótów i cofnięcia |
| 6 | TECH-011/013, PROD-004, kontrakt procesu | Opóźniony potomek, wielokrokowe uprawnienia, naturalny koniec i anulowanie. Zero dalszych niezamierzonych zmian |
| 7 | UI-FUNC-003/006/007/008/009 i PROD-001/003/005 | Test przez kontrolki z danymi z plików. Zmiana języka, odmowa, więcej niż jeden PID i brak miejsca. Wynik odpowiada rzeczywistemu celowi i zakresowi |
| 8 | TECH-006/010/015, długie sesje | Dziennik pomiarów, uchwyty i prywatna pamięć po zwolnieniu, bez stałego przyrostu po rozgrzaniu |

Poniżej trzy testy z uruchomionego zestawu. Pełny [plik Pester 5](Audyt.Tests.ps1.txt) zawiera BeforeAll, Reset-TestState i blokady prawdziwych procesów, ADB oraz HTTP. Uruchamiać obok katalogu `snapshot` z badanym SHA. Instrukcja odtworzenia znajduje się w [załączniku](Odtwarzanie_PL.md). Testy czerwone są kryteriami docelowymi. Po dodaniu kontekstu celu można zastąpić sprawdzanie tekstu w historii sprawdzeniem pola Serial i osobnym testem tłumaczenia.

```powershell
    It 'TECH-001 model sam nie dowodzi tozsamosci' {
        $a=@{Serial='192.0.2.1:5555';Type='Wi-Fi';Model='Twin'}
        $b=@{Serial='BBB';Type='USB';Model='Twin'}
        Set-TestPhone $a.Serial Twin Wi-Fi
        (Select-MonitorDevice @($a,$b)).Serial | Should -BeExactly $a.Serial
    }
    It 'UI-FUNC-001 wybranie B nie pozwala uzyc A' {
        Set-TestPhone AAA
        Select-PhoneByUser 'BBB' 'Twin'
        (Get-RequiredSerial 'test') | Should -Not -Be 'AAA'
    }
    It 'TECH-002 brak sprzatania nieposiadanego pliku' {
        $src=Join-Path $TestDrive 'lab.txt'
        [IO.File]::WriteAllText($src,'abc')
        Remove-PartialPush @{Serial='AAA';Leafs=@('lab.txt');Sources=@($src)} 0
        @($script:Calls | Where-Object { $_.Args.Contains('/sdcard/Download/lab.txt') }).Count | Should -Be 0
    }
```

**Plan pomiarów.** Wszystkie wartości w następnej tabeli są proponowanymi progami, bez przypisywania ich produktowi. Dwie identyczne VM Windows 10 i 11, PS 5.1 STA, PL i EN, ustalone wersje narzędzi, stała liczba vCPU i plan zasilania. Po 5 min rozgrzania próbkuj co 5 s CPU hosta i dzieci, Private Bytes, liczbę procesów i uchwytów, GDI i USER przez GetGuiResources, bajty plików tymczasowych i liczbę poleceń z calls.log. Timer kontrolny 50 ms z zegarem monotonicznym rejestruje opóźnienie UI. Zapisuj p50, p95 i maksimum oraz wynik operacji, oddzielnie start zimny. Odtwarzaj wejście zawsze z tymi samymi odpowiedziami atrapy, trzy sesje długie i co najmniej 30 powtórzeń krótkich. Nie włączaj czasu oczekiwania na użytkownika.

| Scenariusz | Przebieg i dodatkowa miara | Proponowany budżet do walidacji |
|---|---|---|
| Start | Start EXE → ikona → pierwszy poprawny serial, także brak adb | p95 do 5 s dla gotowej atrapy i do 2 s od odpowiedzi do prezentacji |
| 30 min bez telefonu | Pusta lista, tracker sprawny i wyłączony, osobna próba WMI | Średni CPU poniżej 1% całego hosta i stała liczba dzieci po rozgrzaniu |
| 8 h z jednym | Zmiany zasilania, alert i restart narzędzia | Przyrost Private Bytes poniżej 30 MiB, GDI i USER po wyciszeniu poniżej +20 każdego |
| Zmiany USB | 100 cykli połączenie, zgoda, odłączenie | 0 pomyłek celu, p95 wykrycia do 5 s przy sprawnym trackerze |
| Kilka urządzeń | Trzy telefony, dwa identyczne, 100 zmian | Zero obcych wyników, po zatrzymaniu brak zaległych kroków |
| Formularze | 200 otwarć i zamknięć, zmiany języka, Esc, X | Po wyciszeniu najwyżej +10 GDI i +10 USER, brak aktywnych timerów zamkniętych okien |
| 500 aplikacji | Od odpowiedzi do gotowej listy i 30 zmian frazy | p95 całej listy do 1 s, filtra do 100 ms na VM referencyjnej |
| Duży transfer | 2 GiB danych syntetycznych, Stop na 10/50/95%, porównanie z samym klientem | p95 opóźnienia UI do 150 ms, narzut czasu do 15%, zero uszkodzeń poprzedniego celu |
| Nagranie i logi | 30 min powtarzanych sesji po 180 s z logiem 1 MiB/s | p95 UI do 150 ms, pełne rozmiary i brak porzuconych dzieci po 10 s |
| Uśpienie i wznowienie | 20 cykli przy otwartym formularzu i w toku HTTP, osobno przerwane wylogowanie | Do 5 s od gotowości atrapy przywrócona kontrola. Zero ponowionych automatycznie zapisów |

<a id="rejestr"></a>

## 4. Zbiorczy rejestr problemów

Numery dotyczą wyłącznie tego raportu. Wcześniejsze audyty używały podobnych oznaczeń. Kolejność uwzględnia potencjalną szkodę, częstość okazji do błędu i dostępność obejścia. Wiersz wskazuje główny fragment, karta poniżej zawiera pozostałe dowody.

| ID | Priorytet | Obszar | Problem | Lokalizacja | Wpływ | Nakład |
|---|---|---|---|---|---|---|
| [UI-FUNC-001](#ui-func-001) | Krytyczne | UI-FUNC | Po wyborze B polecenie może trafić do A | [src/09-Commands.ps1 168-176](https://github.com/odyn1982/ADB-MONITOR/blob/a43325c7ecfc513395e9b38cdbcc166f60d8ed09/src/09-Commands.ps1#L168-L176) | W oknie między wyborem a odpowiedzią można przekazać prywatny tekst poprzedniemu telefonowi | M |
| [TECH-001](#tech-001) | Krytyczne | Tech | Automatyczna zmiana telefonu na podstawie modelu | [src/25-Status.ps1 144-172](https://github.com/odyn1982/ADB-MONITOR/blob/a43325c7ecfc513395e9b38cdbcc166f60d8ed09/src/25-Status.ps1#L144-L172) | Kolejna operacja lub automatyka ładowania może dotyczyć drugiego telefonu | S |
| [TECH-002](#tech-002) | Krytyczne | Tech | Anulowanie kopii może usunąć wcześniejszy plik | [src/11-Files.ps1 122-142](https://github.com/odyn1982/ADB-MONITOR/blob/a43325c7ecfc513395e9b38cdbcc166f60d8ed09/src/11-Files.ps1#L122-L142) | Przerwanie przed rozpoczęciem właściwego zapisu może skasować poprzednią kopię | M |
| [PROD-002](#prod-002) | Krytyczne | Product | Instalator może utracić zapis o odciętym ładowaniu | [Install_ADB_Monitor.bat 384-406](https://github.com/odyn1982/ADB-MONITOR/blob/a43325c7ecfc513395e9b38cdbcc166f60d8ed09/Install_ADB_Monitor.bat#L384-L406) | W rzadkim przypadku częściowej migracji można bezpowrotnie utracić informację, któremu urządzeniu przywrócić ładowanie | M |
| [UI-FUNC-005](#ui-func-005) | Ważne | UI-FUNC | Polecenie wznowienia jest niedostępne bez telefonu | [src/09-Panel.ps1 108-116](https://github.com/odyn1982/ADB-MONITOR/blob/a43325c7ecfc513395e9b38cdbcc166f60d8ed09/src/09-Panel.ps1#L108-L116) | Użytkownik nie może wykonać zalecanej naprawy | XS |
| [TECH-005](#tech-005) | Ważne | Tech | Wyniki sprzed końca sesji mogą ponownie uruchomić automatykę | [src/26-Lifecycle.ps1 23-40](https://github.com/odyn1982/ADB-MONITOR/blob/a43325c7ecfc513395e9b38cdbcc166f60d8ed09/src/26-Lifecycle.ps1#L23-L40) | Możliwe spóźnione polecenie, mylący alarm lub utrata zgodności z wpisem odzyskiwania podczas zamykania Windows. | M |
| [TECH-003](#tech-003) | Ważne | Tech | Zajęty klucz blokuje rozpoznanie możliwości nowego telefonu | [src/25-Status.ps1 197-228](https://github.com/odyn1982/ADB-MONITOR/blob/a43325c7ecfc513395e9b38cdbcc166f60d8ed09/src/25-Status.ps1#L197-L228) | Brak informacji o SDK i root zmienia dostępność funkcji i utrudnia ponowne połączenie Shizuku lub Porter. | S |
| [UI-FUNC-002](#ui-func-002) | Ważne | UI-FUNC | Po uśpieniu okno może czekać bez końca | [src/26-Lifecycle.ps1 13-20](https://github.com/odyn1982/ADB-MONITOR/blob/a43325c7ecfc513395e9b38cdbcc166f60d8ed09/src/26-Lifecycle.ps1#L13-L20) | Trzeba zamknąć okno i otworzyć je ponownie | M |
| [TECH-004](#tech-004) | Ważne | Tech | Niepełna lista pakietów wygląda na wiarygodną | [src/13-AppManager.ps1 2-23](https://github.com/odyn1982/ADB-MONITOR/blob/a43325c7ecfc513395e9b38cdbcc166f60d8ed09/src/13-AppManager.ps1#L2-L23) | Użytkownik otrzymuje niewłaściwy filtr i zestaw dostępnych poleceń | S |
| [UI-FUNC-004](#ui-func-004) | Ważne | UI-FUNC | APK może dostać potwierdzenie zgodności przed wynikiem | [src/17-Install.ps1 160-199](https://github.com/odyn1982/ADB-MONITOR/blob/a43325c7ecfc513395e9b38cdbcc166f60d8ed09/src/17-Install.ps1#L160-L199) | Można zaakceptować instalację zanim pojawi się informacja o innej architekturze lub zmianie wersji | S |
| [PROD-001](#prod-001) | Ważne | Product | Wynik zadania nie mówi, którego telefonu dotyczy | [src/24-Jobs.ps1 2-14](https://github.com/odyn1982/ADB-MONITOR/blob/a43325c7ecfc513395e9b38cdbcc166f60d8ed09/src/24-Jobs.ps1#L2-L14) | Przy dwóch telefonach operator może błędnie uznać B za zaktualizowany i ponowić pracę na niewłaściwym egzemplarzu. | S |
| [UI-FUNC-006](#ui-func-006) | Ważne | UI-FUNC | Filtr „Tylko błędy” nie obowiązuje dla wybranej aplikacji | [src/09-Diagnostics.ps1 29-36](https://github.com/odyn1982/ADB-MONITOR/blob/a43325c7ecfc513395e9b38cdbcc166f60d8ed09/src/09-Diagnostics.ps1#L29-L36) | Eksport może zawierać dodatkowe prywatne wpisy oraz pominąć awarię innego procesu | S |
| [TECH-006](#tech-006) | Ważne | Tech | Długi logcat może zablokować obsługę końca sesji | [src/15-Logs.ps1 114-173](https://github.com/odyn1982/ADB-MONITOR/blob/a43325c7ecfc513395e9b38cdbcc166f60d8ed09/src/15-Logs.ps1#L114-L173) | Przy dużym logu i wolnym dysku istnieje ryzyko długiej przerwy w obsłudze menu, braku miejsca lub niedokończonego eksportu. | M |
| [PROD-003](#prod-003) | Ważne | Product | Odłączenie Wi-Fi nie zawsze oznacza powrót do USB | [src/12-Wifi.ps1 11-40](https://github.com/odyn1982/ADB-MONITOR/blob/a43325c7ecfc513395e9b38cdbcc166f60d8ed09/src/12-Wifi.ps1#L11-L40) | Po utracie sieci użytkownik nie ma podstawy do wniosku, że telefon wrócił do poprzedniego trybu | S |
| [TECH-007](#tech-007) | Ważne | Tech | Podpis skryptu nie obejmuje wszystkich wymienianych programów | [src/14-Updates.ps1 149-195](https://github.com/odyn1982/ADB-MONITOR/blob/a43325c7ecfc513395e9b38cdbcc166f60d8ed09/src/14-Updates.ps1#L149-L195) | Operator nie może wnioskować z ważnego podpisu PS1 o całej instalacji | M |
| [TECH-008](#tech-008) | Ważne | Tech | Instalator zapisuje upgrade przed weryfikacją kompletności | [Install_ADB_Monitor.bat 1218-1270](https://github.com/odyn1982/ADB-MONITOR/blob/a43325c7ecfc513395e9b38cdbcc166f60d8ed09/Install_ADB_Monitor.bat#L1218-L1270) | Po awarii dysku lub sieci ponowienie może zastać częściowo wymienioną wersję | L |
| [TECH-009](#tech-009) | Ważne | Tech | Potwierdzenie aktualizacji wyprzedza pętlę komunikatów | [src/90-Main.ps1 38-48](https://github.com/odyn1982/ADB-MONITOR/blob/a43325c7ecfc513395e9b38cdbcc166f60d8ed09/src/90-Main.ps1#L38-L48) | Awaria tuż po sygnale może pozostawić nową wersję bez automatycznego cofnięcia | M |
| [UI-FUNC-003](#ui-func-003) | Ważne | UI-FUNC | Błąd odczytu baterii pozostawia dawny wynik i język | [src/06-Battery.ps1 137-149](https://github.com/odyn1982/ADB-MONITOR/blob/a43325c7ecfc513395e9b38cdbcc166f60d8ed09/src/06-Battery.ps1#L137-L149) | Stary procent wygląda jak nowy pomiar, choć panel sygnalizuje brak danych | S |
| [PROD-004](#prod-004) | Ważne | Product | Zatrzymanie nagrania nie rozróżnia właściciela procesu | [src/11-Files.ps1 149-208](https://github.com/odyn1982/ADB-MONITOR/blob/a43325c7ecfc513395e9b38cdbcc166f60d8ed09/src/11-Files.ps1#L149-L208) | Jeśli działa drugi dostępny proces nagrywający, sygnał może dotyczyć obu | M |
| [TECH-010](#tech-010) | Ważne | Tech | Listę aplikacji przelicza wątek obsługujący okna | [src/13-AppManager.ps1 10-47](https://github.com/odyn1982/ADB-MONITOR/blob/a43325c7ecfc513395e9b38cdbcc166f60d8ed09/src/13-AppManager.ps1#L10-L47) | Dłuższe obliczenie opóźnia reakcję na kliknięcia i timery | M |
| [UI-FUNC-007](#ui-func-007) | Ważne | UI-FUNC | Dwa polecenia zatrzymania nie sprawdzają skutku | [src/19-PhoneSettings.ps1 248-288](https://github.com/odyn1982/ADB-MONITOR/blob/a43325c7ecfc513395e9b38cdbcc166f60d8ed09/src/19-PhoneSettings.ps1#L248-L288) | Operator może uznać, że tunel przestał działać albo że port jest wolny, mimo braku odpowiedzi. | S |
| [TECH-011](#tech-011) | Ważne | Tech | Anulowanie pojedynczego kroku nie kończy całej operacji | [src/05-Adb.ps1 132-165](https://github.com/odyn1982/ADB-MONITOR/blob/a43325c7ecfc513395e9b38cdbcc166f60d8ed09/src/05-Adb.ps1#L132-L165) | Po zatrzymaniu mogą nastąpić kolejne zmiany uprawnień | S |
| [PROD-005](#prod-005) | Ważne | Product | Pulpit zastępuje niedostępny folder także przy prywatnych wynikach | [src/03-Core.ps1 133-136](https://github.com/odyn1982/ADB-MONITOR/blob/a43325c7ecfc513395e9b38cdbcc166f60d8ed09/src/03-Core.ps1#L133-L136) | Nagrania, zrzuty lub logi mogą trafić poza wybraną lokalizację, np | S |
| [TECH-012](#tech-012) | Ważne | Tech | Potwierdzenie HTTP jest utożsamiane ze stanem gniazdka | [src/22-SmartPlug.ps1 65-82](https://github.com/odyn1982/ADB-MONITOR/blob/a43325c7ecfc513395e9b38cdbcc166f60d8ed09/src/22-SmartPlug.ps1#L65-L82) | Przy przyjęciu żądania bez skutku komunikat może być mylący | M |
| [PROD-006](#prod-006) | Ważne | Product | Skróty z instalatora omijają diagnostykę programu uruchamiającego | [Install_ADB_Monitor.bat 1255-1260](https://github.com/odyn1982/ADB-MONITOR/blob/a43325c7ecfc513395e9b38cdbcc166f60d8ed09/Install_ADB_Monitor.bat#L1255-L1260) | Przy blokadzie skryptów użytkownik skrótu może nie zobaczyć komunikatu, który widzi przy bezpośrednim uruchomieniu EXE. | S |
| [UI-FUNC-008](#ui-func-008) | Ważne | UI-FUNC | Anuluj w ustawieniach nie wycofuje wyboru narzędzia | [src/09-Settings.ps1 96-100](https://github.com/odyn1982/ADB-MONITOR/blob/a43325c7ecfc513395e9b38cdbcc166f60d8ed09/src/09-Settings.ps1#L96-L100) | Po anulowaniu użytkownik może uruchomić inne ADB lub scrcpy, także po restarcie. | S |
| [PROD-007](#prod-007) | Ważne | Product | Zbiorcze czyszczenie pamięci podręcznej pomija potwierdzenie | [src/09-Commands.ps1 29-33](https://github.com/odyn1982/ADB-MONITOR/blob/a43325c7ecfc513395e9b38cdbcc166f60d8ed09/src/09-Commands.ps1#L29-L33) | Wielu użytkowników lub kilka modeli zwiększa koszt pomyłki | XS |
| [TECH-013](#tech-013) | Ważne | Tech | Brakuje izolacji długich procesów i ich wyjścia | [src/16-ExternalTools.ps1 52-68](https://github.com/odyn1982/ADB-MONITOR/blob/a43325c7ecfc513395e9b38cdbcc166f60d8ed09/src/16-ExternalTools.ps1#L52-L68) | Narzędzie o obfitym wyjściu może zwiększać pamięć | M |
| [TECH-014](#tech-014) | Ważne | Tech | Koniec kroku testów nie oznacza sprawdzenia całego przepływu | [tests/Source.ps1 42-56](https://github.com/odyn1982/ADB-MONITOR/blob/a43325c7ecfc513395e9b38cdbcc166f60d8ed09/tests/Source.ps1#L42-L56) | Możliwe powtórzenie błędu celu, zablokowanego okna lub fałszywego sukcesu bez niepowodzenia CI. | M |
| [UI-FUNC-009](#ui-func-009) | Usprawnienia | UI-FUNC | Usługa mDNS z odstępem znika z listy | [src/05-Transport.ps1 8-14](https://github.com/odyn1982/ADB-MONITOR/blob/a43325c7ecfc513395e9b38cdbcc166f60d8ed09/src/05-Transport.ps1#L8-L14) | W sieci z kolizją nazw użytkownik może być zmuszony przepisać adres | XS |
| [TECH-015](#tech-015) | Usprawnienia | Tech | Zbędne kopie stanu i pracy przy zamykaniu | [src/04-Icons.ps1 87-100](https://github.com/odyn1982/ADB-MONITOR/blob/a43325c7ecfc513395e9b38cdbcc166f60d8ed09/src/04-Icons.ps1#L87-L100) | Mały koszt jednorazowy | XS |
| [PROD-008](#prod-008) | Usprawnienia | Product | Powtarzanie wyboru urządzenia po restarcie | [src/09-Commands.ps1 168-176](https://github.com/odyn1982/ADB-MONITOR/blob/a43325c7ecfc513395e9b38cdbcc166f60d8ed09/src/09-Commands.ps1#L168-L176) | Przy codziennym uruchamianiu z kilkoma urządzeniami operator może powtarzać wybór | S |

## 5. Szczegółowe ustalenia

Nakład jest przybliżony i obejmuje test jednostkowy. XS to do pół dnia, S do dwóch dni, M od trzech do pięciu dni, L od sześciu do dziesięciu dni, XL powyżej dziesięciu. Wspólne poprawki można łączyć. Przykłady to kierunki wdrożenia w źródłach. Nie zmieniono kodu.

### 🔴 Krytyczne

<a id="ui-func-001"></a>

#### [UI-FUNC-001] Po wyborze B polecenie może trafić do A

**Priorytet** Krytyczne · **Obszar** UI-FUNC · **Status dowodu** Potwierdzone

**Lokalizacja** Select-PhoneByUser → Get-RequiredSerial, lista urządzeń, UF-06<br>
[src/09-Commands.ps1 168-176](https://github.com/odyn1982/ADB-MONITOR/blob/a43325c7ecfc513395e9b38cdbcc166f60d8ed09/src/09-Commands.ps1#L168-L176) · [src/02-Common.ps1 107-110](https://github.com/odyn1982/ADB-MONITOR/blob/a43325c7ecfc513395e9b38cdbcc166f60d8ed09/src/02-Common.ps1#L107-L110) · [src/25-Status.ps1 20-39](https://github.com/odyn1982/ADB-MONITOR/blob/a43325c7ecfc513395e9b38cdbcc166f60d8ed09/src/25-Status.ps1#L20-L39) · [src/09-Panel.ps1 144-161](https://github.com/odyn1982/ADB-MONITOR/blob/a43325c7ecfc513395e9b38cdbcc166f60d8ed09/src/09-Panel.ps1#L144-L161) · [src/11-Files.ps1 93-106](https://github.com/odyn1982/ADB-MONITOR/blob/a43325c7ecfc513395e9b38cdbcc166f60d8ed09/src/11-Files.ps1#L93-L106)

**Opis problemu**<br>
Program potwierdza wybór jeszcze przed odpowiedzią ADB. Stary numer nadal jest dostępny dla poleceń, np. wysłania schowka. Panel rozróżnia w rozwijanej liście jedynie model i transport, szczegóły pokazują serial dopiero przy odświeżeniu.

**Dowód**<br>
P02 po wskazaniu BBB zwróciła `BBB / AAA / Active phone | Twin`. To kolejno preferencja, wynik pobrania celu i treść powiadomienia z atrapy.

**Przyczyna źródłowa**<br>
`Request-StatusRefresh` tylko zleca odczyt. `LastState = "retry"` nie jest warunkiem w `Get-RequiredSerial`.

**Wpływ na użytkownika**<br>
W oknie między wyborem a odpowiedzią można przekazać prywatny tekst poprzedniemu telefonowi. Nie wysyłano danych w próbie.

**Rekomendowana poprawka**<br>
Utrzymuj osobno zamiar wyboru i zatwierdzony cel. Blokuj nowe akcje wymagające telefonu, także upuszczanie i skróty. Pozwól dokończyć wcześniej przypisane zadania.

**Przykład implementacji**<br>
Wybór BBB → „Sprawdzam BBB” → aktualna odpowiedź zawiera BBB → zatwierdzenie i komunikat. Przy braku BBB pozostaw stan „Niedostępny”. Dodaj serial do wartości wyboru.

**Kryteria akceptacji**<br>
Przy 100 zmianach A/B i opóźnieniu 0–4 s żaden nowy rozkaz nie trafia do starego celu. Po błędzie nie ma potwierdzenia połączenia.

**Test regresji**<br>
Atrapa zatrzymuje odpowiedź na devices, próba schowka ma wywołać zero procesów. Następnie zwróć B i sprawdź jedno wywołanie dla B.

**Szacowany nakład pracy** M · **Ryzyko wdrożenia** Średnie · **Zależności** Wspólny stan wyboru, razem z TECH-001

<a id="tech-001"></a>

#### [TECH-001] Automatyczna zmiana telefonu na podstawie modelu

**Priorytet** Krytyczne · **Obszar** Tech · **Status dowodu** Potwierdzone

**Lokalizacja** Select-MonitorDevice, Test-SamePhone, UF-03 i UF-06<br>
[src/25-Status.ps1 144-172](https://github.com/odyn1982/ADB-MONITOR/blob/a43325c7ecfc513395e9b38cdbcc166f60d8ed09/src/25-Status.ps1#L144-L172) · [src/06-Battery.ps1 317-335](https://github.com/odyn1982/ADB-MONITOR/blob/a43325c7ecfc513395e9b38cdbcc166f60d8ed09/src/06-Battery.ps1#L317-L335) · [tests/Review.Tests.ps1 157-178](https://github.com/odyn1982/ADB-MONITOR/blob/a43325c7ecfc513395e9b38cdbcc166f60d8ed09/tests/Review.Tests.ps1#L157-L178)

**Opis problemu**<br>
Aktywny telefon po Wi-Fi pod adresem IP, bez przypięcia i zadań, może zostać zastąpiony innym egzemplarzem po USB. Nazwa zastępcza przy braku modelu też może być wspólna.

**Dowód**<br>
P01 wybrała BBB przy wciąż dostępnym 192.0.2.1:5555. Obie atrapy miały model Twin. Test repozytorium w w. 170–178 zakłada, że ten przypadek dowodzi tożsamości.

**Przyczyna źródłowa**<br>
W gałęzi innej niż mDNS wystarcza `return ($cable.Model -eq $wifi.Model)`. Osobno klucz odzyskiwania oparty na IP bez portu i modelu nie potwierdza tożsamości po zmianie dzierżawy.

**Wpływ na użytkownika**<br>
Kolejna operacja lub automatyka ładowania może dotyczyć drugiego telefonu. Potwierdzono wybór, skutków sprzętowych nie badano.

**Rekomendowana poprawka**<br>
Zachowaj bieżący transport przy braku jednoznacznego powiązania. Dla wpisu odzyskiwania o niepewnej tożsamości wstrzymaj automatyczną operację root.

**Przykład implementacji**<br>
W `Test-SamePhone` zachowaj sprawdzanie klucza mDNS, zamień ostatni zwrot na `return $false`. Zmiana IP → USB na żądanie użytkownika.

**Kryteria akceptacji**<br>
Dwa identyczne modele nie powodują przejęcia. Udowodniona para mDNS/USB nadal przełącza się po zakończeniu zadania.

**Test regresji**<br>
Rozdziel obecny test na różne urządzenia, prawdziwą parę mDNS/USB i dwa wpisy bez modelu. Dodaj przypadek ponownego użycia IP.

**Szacowany nakład pracy** S · **Ryzyko wdrożenia** Średnie · **Zależności** Aktualizacja założenia Review.Tests

<a id="tech-002"></a>

#### [TECH-002] Anulowanie kopii może usunąć wcześniejszy plik

**Priorytet** Krytyczne · **Obszar** Tech · **Status dowodu** Potwierdzone

**Lokalizacja** Push-FilesToPhone, Complete-CancelledChain, Remove-PartialPush, UF-10 i UF-13<br>
[src/11-Files.ps1 122-142](https://github.com/odyn1982/ADB-MONITOR/blob/a43325c7ecfc513395e9b38cdbcc166f60d8ed09/src/11-Files.ps1#L122-L142) · [src/24-Jobs.ps1 119-144](https://github.com/odyn1982/ADB-MONITOR/blob/a43325c7ecfc513395e9b38cdbcc166f60d8ed09/src/24-Jobs.ps1#L119-L144) · [src/05-Adb.ps1 314-337](https://github.com/odyn1982/ADB-MONITOR/blob/a43325c7ecfc513395e9b38cdbcc166f60d8ed09/src/05-Adb.ps1#L314-L337) · [src/17-Install.ps1 418-436](https://github.com/odyn1982/ADB-MONITOR/blob/a43325c7ecfc513395e9b38cdbcc166f60d8ed09/src/17-Install.ps1#L418-L436) · [src/02-Strings.ps1 31-32](https://github.com/odyn1982/ADB-MONITOR/blob/a43325c7ecfc513395e9b38cdbcc166f60d8ed09/src/02-Strings.ps1#L31-L32)

**Opis problemu**<br>
Kopiowanie zapisuje bezpośrednio pod końcową nazwą. Po przerwaniu lub uznaniu kroku za nieudany sprzątanie może objąć plik, który istniał przed operacją. Ostrzeżenie o zastąpieniu występuje dla zwykłej kopii, ale znika w wariancie z APK.

**Dowód**<br>
P08 przechwyciła jedno zlecenie usunięcia nazwy docelowej bez jakiegokolwiek potwierdzenia utworzenia pliku. P16 pokazuje tekst mieszanej paczki. Żaden plik telefonu nie został dotknięty.

**Przyczyna źródłowa**<br>
`$leafs -contains $leaf` rozwiązuje jedynie kolizje w bieżącym zestawie. Nieudany wynik transferu nie określa właściciela pliku.

**Wpływ na użytkownika**<br>
Przerwanie przed rozpoczęciem właściwego zapisu może skasować poprzednią kopię. Przerwanie w trakcie może pozostawić nadpisane dane.

**Rekomendowana poprawka**<br>
Najpierw wyłącz usuwanie nazwy końcowej. Następnie zapisuj do unikalnej nazwy roboczej na tym samym woluminie, potwierdź rozmiar i zgodę na zastąpienie przed zmianą nazwy. Oddziel obsługę katalogów.

**Przykład implementacji**<br>
Identyfikator zadania → własny plik częściowy → weryfikacja → publikacja. Przy anulowaniu sprzątaj wyłącznie własny plik częściowy. Ujednolić ostrzeżenia PL/EN.

**Kryteria akceptacji**<br>
Wcześniejsza zawartość jest identyczna po anulowaniu przed startem, podczas i po awarii zapisu. Brak sprzątania obcych nazw i niejawnej zamiany w paczce mieszanej.

**Test regresji**<br>
Atrapa systemu plików z istniejącą nazwą, błędem przed pierwszym bajtem, timeoutem i dwiema równoległymi kopiami. Porównaj oryginalne bajty.

**Szacowany nakład pracy** M · **Ryzyko wdrożenia** Średnie · **Zależności** Osobna decyzja dla katalogów

<a id="prod-002"></a>

#### [PROD-002] Instalator może utracić zapis o odciętym ładowaniu

**Priorytet** Krytyczne · **Obszar** Product · **Status dowodu** Potwierdzone

**Lokalizacja** Save-InstallerSettings i Move-LegacySettings, UF-01, UF-14, UF-17<br>
[Install_ADB_Monitor.bat 384-406](https://github.com/odyn1982/ADB-MONITOR/blob/a43325c7ecfc513395e9b38cdbcc166f60d8ed09/Install_ADB_Monitor.bat#L384-L406) · [src/01-State.ps1 174-177](https://github.com/odyn1982/ADB-MONITOR/blob/a43325c7ecfc513395e9b38cdbcc166f60d8ed09/src/01-State.ps1#L174-L177) · [src/01-State.ps1 195-210](https://github.com/odyn1982/ADB-MONITOR/blob/a43325c7ecfc513395e9b38cdbcc166f60d8ed09/src/01-State.ps1#L195-L210) · [src/06-Battery.ps1 277-305](https://github.com/odyn1982/ADB-MONITOR/blob/a43325c7ecfc513395e9b38cdbcc166f60d8ed09/src/06-Battery.ps1#L277-L305)

**Opis problemu**<br>
Gdy profil nie ma konfiguracji, ale ma już inny plik odzyskiwania, instalator pomija kopiowanie istniejącego celu, po czym usuwa źródło. Migracja przy starcie z kolei kończy się od razu, gdy istnieje konfiguracja, również po przerwanym kopiowaniu.

**Dowód**<br>
P20 z atrapami operacji dyskowych zarejestrowała `copied=False deletionRequested=origin-lab`. Warunek kopiowania w w. 392 zawiera `-not (Test-Path -LiteralPath $new)`. W w. 396 wystarcza obecność obu plików. Nie ma porównania treści.

**Przyczyna źródłowa**<br>
Istnienie pliku zostało utożsamione z zakończoną migracją wszystkich wpisów. Dwie implementacje rozstrzygają konflikt inaczej.

**Wpływ na użytkownika**<br>
W rzadkim przypadku częściowej migracji można bezpowrotnie utracić informację, któremu urządzeniu przywrócić ładowanie. To potwierdzona ścieżka w kodzie, bez zaobserwowanego incydentu.

**Rekomendowana poprawka**<br>
Odczytaj i zweryfikuj obie listy przed zapisem konfiguracji. W razie konfliktu zachowaj obie kopie, zablokuj nowe odcięcia i zgłoś potrzebę rozstrzygnięcia.

**Przykład implementacji**<br>
Źródło A i cel B → kontrola tożsamości i typu → atomowy zapis A+B → ponowny odczyt → dopiero wtedy usunięcie potwierdzonego duplikatu.

**Kryteria akceptacji**<br>
Przy braku konfiguracji, dwóch różnych listach i awarii po każdym kroku żadna unikalna informacja nie znika. Powtórzenie nie duplikuje wpisów.

**Test regresji**<br>
W Pester wyodrębnij tylko funkcję migracji z BAT. Użyj dwóch katalogów TestDrive, dwóch syntetycznych wpisów i atrapy błędu zapisu. Nie uruchamiaj BAT na komputerze użytkownika.

**Szacowany nakład pracy** M · **Ryzyko wdrożenia** Średnie · **Zależności** Wspólny kontrakt migracji

### 🟠 Ważne

<a id="ui-func-005"></a>

#### [UI-FUNC-005] Polecenie wznowienia jest niedostępne bez telefonu

**Priorytet** Ważne · **Obszar** UI-FUNC · **Status dowodu** Potwierdzone

**Lokalizacja** Update-Panel, PanelBattery, UF-14<br>
[src/09-Panel.ps1 108-116](https://github.com/odyn1982/ADB-MONITOR/blob/a43325c7ecfc513395e9b38cdbcc166f60d8ed09/src/09-Panel.ps1#L108-L116) · [src/09-Panel.ps1 220-235](https://github.com/odyn1982/ADB-MONITOR/blob/a43325c7ecfc513395e9b38cdbcc166f60d8ed09/src/09-Panel.ps1#L220-L235) · [src/09-Commands.ps1 39-41](https://github.com/odyn1982/ADB-MONITOR/blob/a43325c7ecfc513395e9b38cdbcc166f60d8ed09/src/09-Commands.ps1#L39-L41) · [src/09-Menu.ps1 14-14](https://github.com/odyn1982/ADB-MONITOR/blob/a43325c7ecfc513395e9b38cdbcc166f60d8ed09/src/09-Menu.ps1#L14-L14) · [src/02-Strings.ps1 9-11](https://github.com/odyn1982/ADB-MONITOR/blob/a43325c7ecfc513395e9b38cdbcc166f60d8ed09/src/02-Strings.ps1#L9-L11) · [src/02-Strings.ps1 886-888](https://github.com/odyn1982/ADB-MONITOR/blob/a43325c7ecfc513395e9b38cdbcc166f60d8ed09/src/02-Strings.ps1#L886-L888) · [INSTRUKCJA.txt 113-116](https://github.com/odyn1982/ADB-MONITOR/blob/a43325c7ecfc513395e9b38cdbcc166f60d8ed09/INSTRUKCJA.txt#L113-L116)

**Opis problemu**<br>
Po odcięciu gniazdka i utracie telefonu powiadomienie PL i EN prowadzi do Panel → Bateria → Wznów. Trzeci przycisk jest jednak wyłączony. Samo gniazdko nie wymaga ADB.

**Dowód**<br>
P17 na modelu formularza dała `Battery=False resume=True`. `for ($i = 0; $i -lt 3; $i++) { $ui.MenuButtons[$i].Enabled = $ready }`. Wpis resume ma własny poprawny predykat Recovery.

**Przyczyna źródłowa**<br>
Warunek nadrzędny zasłania dostępne polecenie potomne.

**Wpływ na użytkownika**<br>
Użytkownik nie może wykonać zalecanej naprawy. Wersja klasyczna menu, sterowanie gniazdkiem poza aplikacją i próba przy wyjściu zmniejszają ryzyko.

**Rekomendowana poprawka**<br>
Przy braku telefonu zezwól na otwarcie grupy, jeśli istnieje zapis lub blokada odzyskiwania. Zachowaj warunki dla odczytów telefonu.

**Przykład implementacji**<br>
Po pętli ustaw `$ui.MenuButtons[2].Enabled = $ready -or (Get-CommandState 'resume').Enabled`. Docelowo używaj nazwy grupy. Przykład w 7.2.

**Kryteria akceptacji**<br>
W PL i EN po utracie ADB komenda jest osiągalna w zwykłym panelu. Brak kontaktu z gniazdkiem nie kasuje zapisu.

**Test regresji**<br>
Formularz z atrapą HTTP, trzy warianty bez telefonu, wpis plug, wpis root i uszkodzony JSON. Brak realnego przełączenia.

**Szacowany nakład pracy** XS · **Ryzyko wdrożenia** Niskie · **Zależności** Brak

<a id="tech-005"></a>

#### [TECH-005] Wyniki sprzed końca sesji mogą ponownie uruchomić automatykę

**Priorytet** Ważne · **Obszar** Tech · **Status dowodu** Prawdopodobne

**Lokalizacja** Close-ForSessionEnd, Invoke-AsyncPump, UF-14 i UF-20<br>
[src/26-Lifecycle.ps1 23-40](https://github.com/odyn1982/ADB-MONITOR/blob/a43325c7ecfc513395e9b38cdbcc166f60d8ed09/src/26-Lifecycle.ps1#L23-L40) · [src/05-Async.ps1 101-122](https://github.com/odyn1982/ADB-MONITOR/blob/a43325c7ecfc513395e9b38cdbcc166f60d8ed09/src/05-Async.ps1#L101-L122) · [src/06-Battery.ps1 137-148](https://github.com/odyn1982/ADB-MONITOR/blob/a43325c7ecfc513395e9b38cdbcc166f60d8ed09/src/06-Battery.ps1#L137-L148) · [src/06-Battery.ps1 543-580](https://github.com/odyn1982/ADB-MONITOR/blob/a43325c7ecfc513395e9b38cdbcc166f60d8ed09/src/06-Battery.ps1#L543-L580) · [src/24-Jobs.ps1 402-411](https://github.com/odyn1982/ADB-MONITOR/blob/a43325c7ecfc513395e9b38cdbcc166f60d8ed09/src/24-Jobs.ps1#L402-L411)

**Opis problemu**<br>
Koniec sesji hamuje nowe próby połączenia, lecz nie zatrzymuje oczekujących odpowiedzi baterii, root i HTTP. Po próbie przywrócenia ładowania mogą jeszcze dotrzeć wcześniejsze wyniki.

**Dowód**<br>
P10 po powrocie z funkcji otrzymała `sessionEnd=True batteryPending=True`. Pompa sprawdza obecność w kolekcji. Wykonanie późniejszego odcięcia jest scenariuszem warunkowym.

**Przyczyna źródłowa**<br>
Brak granicy pokolenia sesji w funkcjach kontynuujących operacje. Ponadto wynik odcięcia dla A korzysta z globalnych pól i bieżącego modelu po przejściu na B.

**Wpływ na użytkownika**<br>
Możliwe spóźnione polecenie, mylący alarm lub utrata zgodności z wpisem odzyskiwania podczas zamykania Windows.

**Rekomendowana poprawka**<br>
Przed odzyskiwaniem zatrzymaj dopływ pomiarów i akcji odcięcia, zachowaj niepewne wpisy do weryfikacji. Pozostaw działanie zegara anulowanego wylogowania.

**Przykład implementacji**<br>
Każdy pomiar niesie pokolenie i model. Podczas SessionEnding nie rozpoczynaj odcięcia ani hooka. Po 60 s zacznij od świeżego pomiaru.

**Kryteria akceptacji**<br>
Zero nowych odcięć od zdarzenia do wznowienia pracy. Opóźnione potwierdzenie A nie zmienia wskazań B.

**Test regresji**<br>
Wstrzyknij opóźnione odpowiedzi battery, charge i plug także po anulowanym zamknięciu. Sprawdź liczbę wywołań i trwałość wpisu.

**Szacowany nakład pracy** M · **Ryzyko wdrożenia** Wysokie · **Zależności** TECH-003 i testy odzyskiwania

<a id="tech-003"></a>

#### [TECH-003] Zajęty klucz blokuje rozpoznanie możliwości nowego telefonu

**Priorytet** Ważne · **Obszar** Tech · **Status dowodu** Potwierdzone

**Lokalizacja** Update-DeviceReads, Request-DeviceCapabilities, UF-06<br>
[src/25-Status.ps1 197-228](https://github.com/odyn1982/ADB-MONITOR/blob/a43325c7ecfc513395e9b38cdbcc166f60d8ed09/src/25-Status.ps1#L197-L228) · [src/08-Capabilities.ps1 69-90](https://github.com/odyn1982/ADB-MONITOR/blob/a43325c7ecfc513395e9b38cdbcc166f60d8ed09/src/08-Capabilities.ps1#L69-L90) · [src/05-Async.ps1 18-31](https://github.com/odyn1982/ADB-MONITOR/blob/a43325c7ecfc513395e9b38cdbcc166f60d8ed09/src/05-Async.ps1#L18-L31) · [src/07-Bridge.ps1 45-58](https://github.com/odyn1982/ADB-MONITOR/blob/a43325c7ecfc513395e9b38cdbcc166f60d8ed09/src/07-Bridge.ps1#L45-L58) · [src/25-Status.ps1 280-286](https://github.com/odyn1982/ADB-MONITOR/blob/a43325c7ecfc513395e9b38cdbcc166f60d8ed09/src/25-Status.ps1#L280-L286)

**Opis problemu**<br>
Odczyt caps dla A może jeszcze trwać, gdy program chce uruchomić odczyt dla B. Próba B jest odrzucona, a stan traktuje ją jak rozpoczętą. Podobnie może przepaść jednorazowa kontrola bridge.

**Dowód**<br>
P03 po usunięciu starego wywołania i wymuszeniu odświeżenia pokazała `caps=BBB calls=battery data=False`. Specjalna ścieżka w oknie zgodności może uzupełnić dane.

**Przyczyna źródłowa**<br>
`$script:CapsSerial = $script:ActiveSerial` poprzedza próbę, której wynik bool jest ignorowany. Odrzucenie starej odpowiedzi jest prawidłowe, brakuje ponowienia.

**Wpływ na użytkownika**<br>
Brak informacji o SDK i root zmienia dostępność funkcji i utrudnia ponowne połączenie Shizuku lub Porter.

**Rekomendowana poprawka**<br>
Zwróć bool z Request-DeviceCapabilities. Zapisuj rozpoczęcie tylko dla przyjętego zlecenia. Uwzględnij też caps-su i przerwanie podczas uśpienia.

**Przykład implementacji**<br>
Stany „oczekuje”, „odczyt”, „gotowe”, „błąd” przechowuj osobno dla pary serial i pokolenie. Po odmowie zaplanuj próbę przy następnym odczycie.

**Kryteria akceptacji**<br>
Po A→B i A→B→A najpóźniej następny wolny cykl pobiera dane aktywnego celu. Stare wyniki nie zmieniają B.

**Test regresji**<br>
Utrzymaj zajęty klucz, zwolnij go po zmianie, sprawdź odczyt caps i bridge. Powtórz z zawieszonym caps-su.

**Szacowany nakład pracy** S · **Ryzyko wdrożenia** Średnie · **Zależności** TECH-001

<a id="ui-func-002"></a>

#### [UI-FUNC-002] Po uśpieniu okno może czekać bez końca

**Priorytet** Ważne · **Obszar** UI-FUNC · **Status dowodu** Potwierdzone

**Lokalizacja** Resume-AfterSleep, Stop-AdbReads, menedżer aplikacji i Wi-Fi, UF-05 i UF-12<br>
[src/26-Lifecycle.ps1 13-20](https://github.com/odyn1982/ADB-MONITOR/blob/a43325c7ecfc513395e9b38cdbcc166f60d8ed09/src/26-Lifecycle.ps1#L13-L20) · [src/05-Async.ps1 115-129](https://github.com/odyn1982/ADB-MONITOR/blob/a43325c7ecfc513395e9b38cdbcc166f60d8ed09/src/05-Async.ps1#L115-L129) · [src/13-AppManager.ps1 197-219](https://github.com/odyn1982/ADB-MONITOR/blob/a43325c7ecfc513395e9b38cdbcc166f60d8ed09/src/13-AppManager.ps1#L197-L219) · [src/13-AppManager.ps1 331-340](https://github.com/odyn1982/ADB-MONITOR/blob/a43325c7ecfc513395e9b38cdbcc166f60d8ed09/src/13-AppManager.ps1#L331-L340) · [src/12-Wifi.ps1 80-102](https://github.com/odyn1982/ADB-MONITOR/blob/a43325c7ecfc513395e9b38cdbcc166f60d8ed09/src/12-Wifi.ps1#L80-L102) · [src/23-Integrity.ps1 55-74](https://github.com/odyn1982/ADB-MONITOR/blob/a43325c7ecfc513395e9b38cdbcc166f60d8ed09/src/23-Integrity.ps1#L55-L74)

**Opis problemu**<br>
Usunięcie oczekującego odczytu ADB nie wywołuje zakończenia. Okna pozostają otwarte. Samo ponowne sprawdzenie urządzeń nie odblokowuje listy.

**Dowód**<br>
P09 po usunięciu „apps” uzyskała `busy=True refresh=False pending=False`. F5 również wymaga braku Busy. W parowaniu analogicznie wyłączany jest przycisk.

**Przyczyna źródłowa**<br>
Stop-AsyncCalls stosuje ten sam tryb do zamkniętego formularza i do tymczasowego przerwania odczytu.

**Wpływ na użytkownika**<br>
Trzeba zamknąć okno i otworzyć je ponownie. Nie wiadomo, czy parowanie zdążyło się zakończyć.

**Rekomendowana poprawka**<br>
Dodaj oddzielne zakończenie OnCancelled, które resetuje kontrolki żywego właściciela. Nie ponawiaj samoczynnie operacji zmieniających stan telefonu.

**Przykład implementacji**<br>
Po resume ustaw Busy na false, Failed na true, Refresh.Enabled na true i komunikat „Przerwano odczyt po uśpieniu. Odśwież listę”.

**Kryteria akceptacji**<br>
Po wznowieniu każde żywe okno ma aktywną próbę lub dostępną akcję ponowienia. Zero zapisów do obiektów po Dispose.

**Test regresji**<br>
W PL/EN zasymuluj resume pomiędzy startem i odpowiedzią apps, mdns, pair i apk-check. Następnie zamknij okno i powtórz.

**Szacowany nakład pracy** M · **Ryzyko wdrożenia** Średnie · **Zależności** Umowa anulowania wywołań

<a id="tech-004"></a>

#### [TECH-004] Niepełna lista pakietów wygląda na wiarygodną

**Priorytet** Ważne · **Obszar** Tech · **Status dowodu** Potwierdzone

**Lokalizacja** ConvertFrom-AppListText i Complete-AppList, UF-12<br>
[src/13-AppManager.ps1 2-23](https://github.com/odyn1982/ADB-MONITOR/blob/a43325c7ecfc513395e9b38cdbcc166f60d8ed09/src/13-AppManager.ps1#L2-L23) · [src/13-AppManager.ps1 167-182](https://github.com/odyn1982/ADB-MONITOR/blob/a43325c7ecfc513395e9b38cdbcc166f60d8ed09/src/13-AppManager.ps1#L167-L182) · [src/13-AppManager.ps1 207-224](https://github.com/odyn1982/ADB-MONITOR/blob/a43325c7ecfc513395e9b38cdbcc166f60d8ed09/src/13-AppManager.ps1#L207-L224)

**Opis problemu**<br>
Błąd sekcji SYS lub DIS przechodzi jak pusta poprawna lista. Program może oznaczyć aplikację systemową jako użytkownika albo wyłączoną jako aktywną.

**Dowód**<br>
P07 z poprawnymi ALL, INST i końcem, ale Error w obu dalszych sekcjach, zwróciła `count=1 system=False state=enabled`.

**Przyczyna źródłowa**<br>
Sprawdzany jest koniec oraz relacja ALL do INST. Sekwencja odczytów kończy się wypisaniem znacznika niezależnie od wyniku sekcji.

**Wpływ na użytkownika**<br>
Użytkownik otrzymuje niewłaściwy filtr i zestaw dostępnych poleceń. Niezależna ochrona pakietów krytycznych pozostaje czynna.

**Rekomendowana poprawka**<br>
Zapisuj status każdej sekcji. Odrzuć brak nagłówka, błąd lub niepełną odpowiedź. Użyj istniejącego stanu Failed.

**Przykład implementacji**<br>
Cztery potwierdzone sekcje → zatwierdzenie listy. DIS puste z sukcesem jest poprawne. DIS bez sukcesu blokuje akcje.

**Kryteria akceptacji**<br>
Żadna z czterech uszkodzonych sekcji nie udostępnia nowych operacji. Po poprawnym odświeżeniu filtry są prawdziwe.

**Test regresji**<br>
Parametryzowany test z brakującymi nagłówkami, błędem w środku, pustym DIS i poprawnymi 500 pakietami.

**Szacowany nakład pracy** S · **Ryzyko wdrożenia** Średnie · **Zależności** Aktualizacja danych fake-adb

<a id="ui-func-004"></a>

#### [UI-FUNC-004] APK może dostać potwierdzenie zgodności przed wynikiem

**Priorytet** Ważne · **Obszar** UI-FUNC · **Status dowodu** Potwierdzone

**Lokalizacja** Get-ApkVerdict i Confirm-ApkInstall, UF-10 i UF-11<br>
[src/17-Install.ps1 160-199](https://github.com/odyn1982/ADB-MONITOR/blob/a43325c7ecfc513395e9b38cdbcc166f60d8ed09/src/17-Install.ps1#L160-L199) · [src/17-Install.ps1 234-268](https://github.com/odyn1982/ADB-MONITOR/blob/a43325c7ecfc513395e9b38cdbcc166f60d8ed09/src/17-Install.ps1#L234-L268) · [src/17-Install.ps1 281-299](https://github.com/odyn1982/ADB-MONITOR/blob/a43325c7ecfc513395e9b38cdbcc166f60d8ed09/src/17-Install.ps1#L281-L299)

**Opis problemu**<br>
Dodatni SDK wystarcza do wyniku Success, choć ABI telefonu jeszcze nie przyszło albo odczyt się nie powiódł. Przycisk pozostaje aktywny. Wersja z aapt2 podaje model bez numeru celu.

**Dowód**<br>
P06 dla minSdk 23, SDK 34, arm64-v8a i braku informacji z telefonu zwróciła „Works on this phone”. `Update-ApkVerdict $ui $null` wykonuje się przed Shown.

**Przyczyna źródłowa**<br>
Wynik nie rozróżnia „czekam”, „nie stwierdzono konfliktu” i „potwierdzono”. Brak versionCode bywa uznany za nową aplikację.

**Wpływ na użytkownika**<br>
Można zaakceptować instalację zanim pojawi się informacja o innej architekturze lub zmianie wersji. Ostateczne rozstrzygnięcie należy do Androida.

**Rekomendowana poprawka**<br>
Zablokuj instalację podczas odczytu. Po błędzie pozwól świadomie kontynuować z ostrzeżeniem, o ile nie ma rozpoznanego konfliktu. Podaj serial.

**Przykład implementacji**<br>
„Nie potwierdzono ABI ani wersji na BBB. Kontynuować?” / „Could not verify ABI or installed version on BBB. Continue?”

**Kryteria akceptacji**<br>
Odpowiedź spóźniona, odrzucona i timeout nie dają statusu Success. Niezgodne ABI blokuje instalację, anulowanie nie zaczyna zadania.

**Test regresji**<br>
Atrapy aapt2 i ADB, szybkie kliknięcie, brak ABI, wersja niższa, wyższa i równa oraz drugi telefon tego samego modelu.

**Szacowany nakład pracy** S · **Ryzyko wdrożenia** Średnie · **Zależności** UI-FUNC-001

<a id="prod-001"></a>

#### [PROD-001] Wynik zadania nie mówi, którego telefonu dotyczy

**Priorytet** Ważne · **Obszar** Product · **Status dowodu** Potwierdzone

**Lokalizacja** Complete-Job, Get-RunningJobs i historia, UF-06, UF-09–13<br>
[src/24-Jobs.ps1 2-14](https://github.com/odyn1982/ADB-MONITOR/blob/a43325c7ecfc513395e9b38cdbcc166f60d8ed09/src/24-Jobs.ps1#L2-L14) · [src/24-Jobs.ps1 29-56](https://github.com/odyn1982/ADB-MONITOR/blob/a43325c7ecfc513395e9b38cdbcc166f60d8ed09/src/24-Jobs.ps1#L29-L56) · [src/24-Jobs.ps1 99-115](https://github.com/odyn1982/ADB-MONITOR/blob/a43325c7ecfc513395e9b38cdbcc166f60d8ed09/src/24-Jobs.ps1#L99-L115) · [src/24-Jobs.ps1 169-185](https://github.com/odyn1982/ADB-MONITOR/blob/a43325c7ecfc513395e9b38cdbcc166f60d8ed09/src/24-Jobs.ps1#L169-L185) · [src/09-Panel.ps1 206-217](https://github.com/odyn1982/ADB-MONITOR/blob/a43325c7ecfc513395e9b38cdbcc166f60d8ed09/src/09-Panel.ps1#L206-L217)

**Opis problemu**<br>
Zadanie dla A może poprawnie skończyć się po przejściu na B. Historia i ostatni wynik w panelu tracą jednak tożsamość celu.

**Dowód**<br>
P05 przy aktywnym BBB i ukończonej instalacji dla AAA dała `App installed — demo.apk`. Wpis ma tylko Text, State, File i When.

**Przyczyna źródłowa**<br>
Identyfikator i kontekst są dostępne w zadaniu, lecz komunikat jest budowany z nazwy pliku. Zapis gotowego tekstu utrwala dawny język.

**Wpływ na użytkownika**<br>
Przy dwóch telefonach operator może błędnie uznać B za zaktualizowany i ponowić pracę na niewłaściwym egzemplarzu.

**Rekomendowana poprawka**<br>
Przenoś do historii identyfikator zadania, krótki jednoznaczny identyfikator celu, klucz tłumaczenia oraz argumenty. Pozostaw lokalną retencję 20 wpisów.

**Przykład implementacji**<br>
„AAA · demo.apk · zainstalowano” w historii. W powiadomieniu użyj bezpiecznego aliasu. Nie pobieraj bieżącego ActiveSerial przy kończeniu.

**Kryteria akceptacji**<br>
Dwa zadania o tej samej nazwie rozróżnialne po zmianie aktywnego urządzenia i języka. Zmiana telefonu nie gubi wyniku A.

**Test regresji**<br>
Uruchom syntetyczne łańcuchy A i B, zakończ w odwrotnej kolejności. Zweryfikuj historię, panel i treść powiadomień.

**Szacowany nakład pracy** S · **Ryzyko wdrożenia** Niskie · **Zależności** Wspólny format kontekstu

<a id="ui-func-006"></a>

#### [UI-FUNC-006] Filtr „Tylko błędy” nie obowiązuje dla wybranej aplikacji

**Priorytet** Ważne · **Obszar** UI-FUNC · **Status dowodu** Potwierdzone

**Lokalizacja** Save-ChosenLog, Save-AppLogcat, UF-15 i UF-16<br>
[src/09-Diagnostics.ps1 29-36](https://github.com/odyn1982/ADB-MONITOR/blob/a43325c7ecfc513395e9b38cdbcc166f60d8ed09/src/09-Diagnostics.ps1#L29-L36) · [src/09-Diagnostics.ps1 48-70](https://github.com/odyn1982/ADB-MONITOR/blob/a43325c7ecfc513395e9b38cdbcc166f60d8ed09/src/09-Diagnostics.ps1#L48-L70) · [src/18-CrashLogs.ps1 150-164](https://github.com/odyn1982/ADB-MONITOR/blob/a43325c7ecfc513395e9b38cdbcc166f60d8ed09/src/18-CrashLogs.ps1#L150-L164) · [src/15-Logs.ps1 83-92](https://github.com/odyn1982/ADB-MONITOR/blob/a43325c7ecfc513395e9b38cdbcc166f60d8ed09/src/15-Logs.ps1#L83-L92)

**Opis problemu**<br>
Domyślny zakres jest uwzględniony tylko przy wszystkich aplikacjach. Dla pojedynczego pakietu polecenie nie dostaje filtra i wybiera wyłącznie pierwszy bieżący PID.

**Dowód**<br>
W P19 oba zakresy przekazały identyczne argumenty `AAA,com.lab.app`. W. 32 odczytuje Range.SelectedIndex. W. 36 przekazuje tylko serial i pakiet. W. 159 w CrashLogs używa `--pid=$($pids[0])` bez filtra priorytetu.

**Przyczyna źródłowa**<br>
Dwa osobne generatory logcat obsługują te same kontrolki w różny sposób.

**Wpływ na użytkownika**<br>
Eksport może zawierać dodatkowe prywatne wpisy oraz pominąć awarię innego procesu. Aplikacji już zatrzymanej nie da się ustalić przez pidof.

**Rekomendowana poprawka**<br>
Przekazuj wybrany zakres do obu gałęzi. Zachowaj informację o liczbie PID i wskaż bufor awarii przy braku procesu.

**Przykład implementacji**<br>
`Save-AppLogcat $serial $pkg ($ui.Range.SelectedIndex -eq 0)` z opcjonalnym parametrem errorsOnly i warunkowym filtrem `*:E`.

**Kryteria akceptacji**<br>
Dla próbki INFO i ERROR oraz obu zakresów zapis jest zgodny z wyborem w PL i EN. Brak PID nie daje pustego sukcesu.

**Test regresji**<br>
Atrapa dwóch PID, pojedynczy PID i proces po zakończeniu. Sprawdź argumenty i treść zachowanego pliku.

**Szacowany nakład pracy** S · **Ryzyko wdrożenia** Niskie · **Zależności** Brak

<a id="tech-006"></a>

#### [TECH-006] Długi logcat może zablokować obsługę końca sesji

**Priorytet** Ważne · **Obszar** Tech · **Status dowodu** Potwierdzone

**Lokalizacja** Join-LogFile, Stop-LiveLogcat, Close-ForSessionEnd, UF-16 i UF-20<br>
[src/15-Logs.ps1 114-173](https://github.com/odyn1982/ADB-MONITOR/blob/a43325c7ecfc513395e9b38cdbcc166f60d8ed09/src/15-Logs.ps1#L114-L173) · [src/26-Lifecycle.ps1 34-40](https://github.com/odyn1982/ADB-MONITOR/blob/a43325c7ecfc513395e9b38cdbcc166f60d8ed09/src/26-Lifecycle.ps1#L34-L40) · [src/16-ExternalTools.ps1 44-47](https://github.com/odyn1982/ADB-MONITOR/blob/a43325c7ecfc513395e9b38cdbcc166f60d8ed09/src/16-ExternalTools.ps1#L44-L47)

**Opis problemu**<br>
Surowy strumień rośnie bez limitu sesji. Zatrzymanie kopiuje go w całości do pliku z nagłówkiem w wątku wywołującym, również przy wylogowaniu.

**Dowód**<br>
`$in.CopyTo($out)` jest synchroniczne. Budżet 3000 ms obejmuje pętlę odzyskiwania ładowania, a nie późniejsze scalanie. Plik roboczy po błędzie bywa zachowany, co jest dobrą ochroną.

**Przyczyna źródłowa**<br>
Ta sama ścieżka kończy zwykły zapis i pilne zamknięcie. W trakcie kopiowania współistnieją dwie kopie.

**Wpływ na użytkownika**<br>
Przy dużym logu i wolnym dysku istnieje ryzyko długiej przerwy w obsłudze menu, braku miejsca lub niedokończonego eksportu.

**Rekomendowana poprawka**<br>
Na koniec sesji zabezpiecz surowy segment i mały opis odzyskania. Podczas pracy rotuj strumień, finalizuj w tle bez dotykania kontrolek.

**Przykład implementacji**<br>
Dziennik segmentów → plik roboczy → walidacja długości → publikacja. Przy wylogowaniu scalanie odłóż do następnego startu.

**Kryteria akceptacji**<br>
Czas ścieżki wylogowania nie zależy od liczby bajtów logu. Błąd dysku zachowuje dane i lokalizację. Program nie usuwa ostatniej poprawnej kopii.

**Test regresji**<br>
W VM zasymuluj wolny strumień, odmowę zapisu i kończenie sesji. Mierz czas od zdarzenia do zwrotu i sprawdź odzyskanie.

**Szacowany nakład pracy** M · **Ryzyko wdrożenia** Średnie · **Zależności** Polityka retencji

<a id="prod-003"></a>

#### [PROD-003] Odłączenie Wi-Fi nie zawsze oznacza powrót do USB

**Priorytet** Ważne · **Obszar** Product · **Status dowodu** Potwierdzone

**Lokalizacja** Connect-AdbWifi i Disconnect-AdbWifiSecure, UF-05, UF-18<br>
[src/12-Wifi.ps1 11-40](https://github.com/odyn1982/ADB-MONITOR/blob/a43325c7ecfc513395e9b38cdbcc166f60d8ed09/src/12-Wifi.ps1#L11-L40) · [src/23-Integrity.ps1 29-40](https://github.com/odyn1982/ADB-MONITOR/blob/a43325c7ecfc513395e9b38cdbcc166f60d8ed09/src/23-Integrity.ps1#L29-L40) · [src/25-Status.ps1 301-309](https://github.com/odyn1982/ADB-MONITOR/blob/a43325c7ecfc513395e9b38cdbcc166f60d8ed09/src/25-Status.ps1#L301-L309) · [INSTRUKCJA.txt 86-91](https://github.com/odyn1982/ADB-MONITOR/blob/a43325c7ecfc513395e9b38cdbcc166f60d8ed09/INSTRUKCJA.txt#L86-L91) · [README_EN.txt 86-91](https://github.com/odyn1982/ADB-MONITOR/blob/a43325c7ecfc513395e9b38cdbcc166f60d8ed09/README_EN.txt#L86-L91)

**Opis problemu**<br>
Po potwierdzonym przejściu na TCP niepowodzenie connect kończy się komunikatem. Próba powrotu do USB przy rozłączeniu obejmuje tylko aktualnie gotowe wpisy Wi-Fi z portem 5555. Wpis niedostępny może być już usunięty.

**Dowód**<br>
Pętla używa `$script:ConnectedDevices`, a końcowy test liczy wpisy Wi-Fi w wyniku devices. Nie sprawdza trybu zdalnego urządzenia, które znikło. Dokumentacja PL i EN obiecuje powrót.

**Przyczyna źródłowa**<br>
Lista połączeń hosta i stan usługi na telefonie są traktowane łącznie.

**Wpływ na użytkownika**<br>
Po utracie sieci użytkownik nie ma podstawy do wniosku, że telefon wrócił do poprzedniego trybu. Stanu portu na sprzęcie nie mierzono.

**Rekomendowana poprawka**<br>
Zapamiętaj zamiar powrotu dla konkretnego telefonu po potwierdzonym przełączeniu. Przy braku potwierdzenia podaj krok odzyskania. Rozdziel go od parowania TLS.

**Przykład implementacji**<br>
„Rozłączono komputer. Nie potwierdzono powrotu telefonu do USB. Podłącz go kablem i sprawdź tryb debugowania.”

**Kryteria akceptacji**<br>
Brak urządzenia po tcpip i błędzie connect nigdy nie oznacza potwierdzonego powrotu. Drugi telefon nie jest przełączany w ramach odzyskania pierwszego.

**Test regresji**<br>
Atrapa przejścia TCP, przerwa, pusta lista i ponowne podłączenie. Osobno sparowane TLS i dwa telefony.

**Szacowany nakład pracy** S · **Ryzyko wdrożenia** Średnie · **Zależności** TECH-001

<a id="tech-007"></a>

#### [TECH-007] Podpis skryptu nie obejmuje wszystkich wymienianych programów

**Priorytet** Ważne · **Obszar** Tech · **Status dowodu** Potwierdzone

**Lokalizacja** Test-UpdateSignature, podpis i paczka, UF-17<br>
[src/14-Updates.ps1 149-195](https://github.com/odyn1982/ADB-MONITOR/blob/a43325c7ecfc513395e9b38cdbcc166f60d8ed09/src/14-Updates.ps1#L149-L195) · [src/14-Updates.ps1 216-235](https://github.com/odyn1982/ADB-MONITOR/blob/a43325c7ecfc513395e9b38cdbcc166f60d8ed09/src/14-Updates.ps1#L216-L235) · [src/23-Integrity.ps1 17-25](https://github.com/odyn1982/ADB-MONITOR/blob/a43325c7ecfc513395e9b38cdbcc166f60d8ed09/src/23-Integrity.ps1#L17-L25) · [.github/workflows/release.yml 28-57](https://github.com/odyn1982/ADB-MONITOR/blob/a43325c7ecfc513395e9b38cdbcc166f60d8ed09/.github/workflows/release.yml#L28-L57) · [build/Sign-Scripts.ps1 27-29](https://github.com/odyn1982/ADB-MONITOR/blob/a43325c7ecfc513395e9b38cdbcc166f60d8ed09/build/Sign-Scripts.ps1#L27-L29) · [build/Sign-Scripts.ps1 51-59](https://github.com/odyn1982/ADB-MONITOR/blob/a43325c7ecfc513395e9b38cdbcc166f60d8ed09/build/Sign-Scripts.ps1#L51-L59)

**Opis problemu**<br>
SHA-256 sprawdza integralność względem informacji z wydania. Podpisanie jest opcjonalne. Nawet przy ważnym podpisie obecnego PS1 dopasowanie certyfikatu dotyczy tylko nowego PS1, a aktualizowane są też EXE i BAT.

**Dowód**<br>
`if (-not $current -or $current.Status -ne 'Valid' -or -not $current.SignerCertificate) { return $true }`. Domyślna lista podpisywania zawiera tylko adb_monitor.ps1.

**Przyczyna źródłowa**<br>
Brak niezależnego potwierdzenia wydawcy całego zestawu plików. Hash i paczka mogą pochodzić z tej samej publikacji.

**Wpływ na użytkownika**<br>
Operator nie może wnioskować z ważnego podpisu PS1 o całej instalacji. Nie stwierdzono ingerencji w wydanie ani stanu sekretów CI.

**Rekomendowana poprawka**<br>
Dla podpisanej linii wydań weryfikuj podpisany manifest wersji i skrótów wszystkich plików przed wymianą. Rozróżnij brak podpisu i błąd jego weryfikacji. Zaplanuj rotację certyfikatu.

**Przykład implementacji**<br>
Lista dozwolonych plików → potwierdzenie wydawcy manifestu → zgodność wszystkich skrótów → dopiero uruchomienie pomocnika.

**Kryteria akceptacji**<br>
Niespójny lub niezweryfikowany zestaw w podpisanej linii zatrzymuje aktualizację przed pierwszym zapisem. Niepodpisana linia jasno opisuje poziom gwarancji.

**Test regresji**<br>
Atrapy weryfikacji dla dobrego i złego podpisu, odmiennego certyfikatu i niezgodnego pliku pomocniczego. Bez dostępu do klucza wydawcy.

**Szacowany nakład pracy** M · **Ryzyko wdrożenia** Średnie · **Zależności** Decyzja o modelu podpisywania

<a id="tech-008"></a>

#### [TECH-008] Instalator zapisuje upgrade przed weryfikacją kompletności

**Priorytet** Ważne · **Obszar** Tech · **Status dowodu** Potwierdzone

**Lokalizacja** Instalator, wybór ADB i ponowna instalacja, UF-01<br>
[Install_ADB_Monitor.bat 1218-1270](https://github.com/odyn1982/ADB-MONITOR/blob/a43325c7ecfc513395e9b38cdbcc166f60d8ed09/Install_ADB_Monitor.bat#L1218-L1270) · [Install_ADB_Monitor.bat 1280-1315](https://github.com/odyn1982/ADB-MONITOR/blob/a43325c7ecfc513395e9b38cdbcc166f60d8ed09/Install_ADB_Monitor.bat#L1280-L1315) · [Install_ADB_Monitor.bat 1327-1344](https://github.com/odyn1982/ADB-MONITOR/blob/a43325c7ecfc513395e9b38cdbcc166f60d8ed09/Install_ADB_Monitor.bat#L1327-L1344) · [Install_ADB_Monitor.bat 1469-1507](https://github.com/odyn1982/ADB-MONITOR/blob/a43325c7ecfc513395e9b38cdbcc166f60d8ed09/Install_ADB_Monitor.bat#L1469-L1507)

**Opis problemu**<br>
Skrypt i ustawienia są kopiowane przed wyborem działającego ADB. Pobieranie HTTPS korzysta ze wspólnych nazw tymczasowych i ruchomej wersji latest. Po błędzie pobierania możliwy jest dalszy przebieg bez kandydata. Błąd rejestracji jest wyciszany.

**Dowód**<br>
W. 1234 kopiuje PS1. W. 1290 pobiera ZIP, w. 1312 pokazuje ostrzeżenie, a w. 1337 działa warunkowo. Brak analogii do stosu cofania pomocnika.

**Przyczyna źródłowa**<br>
Brakuje etapu przygotowania i zatwierdzenia instalacji oraz osobnego wyniku „program bez działającego ADB”. W tej ścieżce nie stwierdzono kontroli skrótu ZIP od dostawcy.

**Wpływ na użytkownika**<br>
Po awarii dysku lub sieci ponowienie może zastać częściowo wymienioną wersję. Użytkownik może dostać sukces mimo braku narzędzia lub wpisu usuwania.

**Rekomendowana poprawka**<br>
Przygotuj pakiet w katalogu GUID, sprawdź zgodność plików i źródła narzędzia, zachowaj działające ADB. Przenieś zapisy na koniec i przywracaj kopie po awarii.

**Przykład implementacji**<br>
Bez dostępnego ADB zaoferuj wskazanie ścieżki albo jawny wynik częściowy. Dla pobrań trzymaj sprawdzoną wersję i skrót w metadanych wydania.

**Kryteria akceptacji**<br>
Przerwanie na każdym etapie pozostawia działający poprzedni zestaw lub jednoznaczny stan naprawy. Dwa katalogi robocze nie współdzielą plików.

**Test regresji**<br>
Tylko VM. Podstaw brak sieci, uszkodzony ZIP, blokadę DLL, brak miejsca i błąd HKCU. Porównaj stan przed i po.

**Szacowany nakład pracy** L · **Ryzyko wdrożenia** Średnie · **Zależności** PROD-002

<a id="tech-009"></a>

#### [TECH-009] Potwierdzenie aktualizacji wyprzedza pętlę komunikatów

**Priorytet** Ważne · **Obszar** Tech · **Status dowodu** Potwierdzone

**Lokalizacja** UpdateReady, pomocnik i release, UF-17<br>
[src/90-Main.ps1 38-48](https://github.com/odyn1982/ADB-MONITOR/blob/a43325c7ecfc513395e9b38cdbcc166f60d8ed09/src/90-Main.ps1#L38-L48) · [src/14-Updates.ps1 240-267](https://github.com/odyn1982/ADB-MONITOR/blob/a43325c7ecfc513395e9b38cdbcc166f60d8ed09/src/14-Updates.ps1#L240-L267) · [.github/workflows/release.yml 14-34](https://github.com/odyn1982/ADB-MONITOR/blob/a43325c7ecfc513395e9b38cdbcc166f60d8ed09/.github/workflows/release.yml#L14-L34) · [.github/workflows/ci.yml 51-76](https://github.com/odyn1982/ADB-MONITOR/blob/a43325c7ecfc513395e9b38cdbcc166f60d8ed09/.github/workflows/ci.yml#L51-L76) · [tests/Safety.Tests.ps1 140-178](https://github.com/odyn1982/ADB-MONITOR/blob/a43325c7ecfc513395e9b38cdbcc166f60d8ed09/tests/Safety.Tests.ps1#L140-L178)

**Opis problemu**<br>
Pomocnik uznaje start po sygnale sprzed Application.Run i opóźnionej inicjalizacji panelu. Nie sprawdza startu przez EXE. Wydanie uruchamia testy jednostkowe, bez wymagania wyniku macierzy smoke dla zbudowanej paczki.

**Dowód**<br>
`$signal.Set()` jest przed Start-DelayedCall i Run. Po odebraniu sygnału pomocnik przechodzi do aktualizacji wersji i usunięcia kopii.

**Przyczyna źródłowa**<br>
Gotowość skryptu do wejścia do pętli jest wcześniejsza niż pierwsza obsłużona wiadomość. Kopia ma zastosowanie tylko podczas pracy pomocnika.

**Wpływ na użytkownika**<br>
Awaria tuż po sygnale może pozostawić nową wersję bez automatycznego cofnięcia. Brak dowodu, że obecne wydanie ulega takiej awarii.

**Rekomendowana poprawka**<br>
Potwierdzaj pierwszy sprawny cykl po inicjalizacji podstawowych elementów, niezależnie od obecności telefonu. Przetestuj finalny ZIP w VM przed publikacją. Zapisuj trwały dziennik przerwanego wdrożenia.

**Przykład implementacji**<br>
Pierwszy Tick → test działania menu i panelu → sygnał. Do tego czasu pozostaw kopie. Przy następnym starcie wykryj niedokończoną wymianę.

**Kryteria akceptacji**<br>
Awaria przed pierwszym Tick przywraca komplet. Zwykły start bez telefonu kończy się poprawnie. Publikacja wymaga pomyślnego testu docelowego ZIP.

**Test regresji**<br>
Proces testowy kończący się przed pierwszą wiadomością, po niej oraz z niedostępnym ADB. Zweryfikuj wszystkie pliki i wersję.

**Szacowany nakład pracy** M · **Ryzyko wdrożenia** Średnie · **Zależności** TECH-007 dla testu podpisanego wariantu

<a id="ui-func-003"></a>

#### [UI-FUNC-003] Błąd odczytu baterii pozostawia dawny wynik i język

**Priorytet** Ważne · **Obszar** UI-FUNC · **Status dowodu** Potwierdzone

**Lokalizacja** Complete-BatteryRead, Show-BatteryNow, Update-UiLanguage, UF-14 i UF-19<br>
[src/06-Battery.ps1 137-149](https://github.com/odyn1982/ADB-MONITOR/blob/a43325c7ecfc513395e9b38cdbcc166f60d8ed09/src/06-Battery.ps1#L137-L149) · [src/09-Commands.ps1 217-223](https://github.com/odyn1982/ADB-MONITOR/blob/a43325c7ecfc513395e9b38cdbcc166f60d8ed09/src/09-Commands.ps1#L217-L223) · [src/09-Commands.ps1 285-298](https://github.com/odyn1982/ADB-MONITOR/blob/a43325c7ecfc513395e9b38cdbcc166f60d8ed09/src/09-Commands.ps1#L285-L298) · [src/09-Menu.ps1 91-94](https://github.com/odyn1982/ADB-MONITOR/blob/a43325c7ecfc513395e9b38cdbcc166f60d8ed09/src/09-Menu.ps1#L91-L94)

**Opis problemu**<br>
W przypadku niepowodzenia LastBatInfo jest czyszczone, lecz szczegółowy komunikat i flaga ładowania mogą zostać. Zmiana języka przelicza opis w obiekcie, bez odświeżenia kopii BatteryDetailText przy istniejącym pomiarze.

**Dowód**<br>
P18 po PL→EN zachowała „Ładowanie” w polu, podczas gdy obiekt zwrócił „Charging”. P04 po timeout dała `data=False detail=88% [OLD] charging=True`. Ręczne odświeżenie pokazuje BatteryDetailText z poziomem Info.

**Przyczyna źródłowa**<br>
Panel, klasyczne menu i dymek czytają różne kopie stanu.

**Wpływ na użytkownika**<br>
Stary procent wygląda jak nowy pomiar, choć panel sygnalizuje brak danych. Przy zmianie języka opis może pozostać w poprzednim języku.

**Rekomendowana poprawka**<br>
Użyj jednej projekcji pomiaru dla wszystkich powierzchni. Przy błędzie unieważnij pola wyświetlania, zachowując oddzielny stan alarmu i odzyskiwania.

**Przykład implementacji**<br>
„Nie udało się odczytać baterii. Ostatni pomiar 88% sprzed 6 min” tylko jeśli zapisano czas. Bez czasu pokaż brak danych.

**Kryteria akceptacji**<br>
Po błędzie żadna powierzchnia nie podaje starego pomiaru jako aktualnego. Po PL→EN szczegóły zmieniają język bez następnego odczytu.

**Test regresji**<br>
Sukces, timeout, zmiana języka, ponowny sukces. Sprawdź również brak ponownego odcięcia przy błędzie.

**Szacowany nakład pracy** S · **Ryzyko wdrożenia** Niskie · **Zależności** Brak

<a id="prod-004"></a>

#### [PROD-004] Zatrzymanie nagrania nie rozróżnia właściciela procesu

**Priorytet** Ważne · **Obszar** Product · **Status dowodu** Prawdopodobne

**Lokalizacja** Get-RecordingToStop i Stop-ScreenRecord, UF-09<br>
[src/11-Files.ps1 149-208](https://github.com/odyn1982/ADB-MONITOR/blob/a43325c7ecfc513395e9b38cdbcc166f60d8ed09/src/11-Files.ps1#L149-L208) · [src/15-Logs.ps1 230-234](https://github.com/odyn1982/ADB-MONITOR/blob/a43325c7ecfc513395e9b38cdbcc166f60d8ed09/src/15-Logs.ps1#L230-L234) · [src/24-Jobs.ps1 192-203](https://github.com/odyn1982/ADB-MONITOR/blob/a43325c7ecfc513395e9b38cdbcc166f60d8ed09/src/24-Jobs.ps1#L192-L203)

**Opis problemu**<br>
Polecenie zakończenia identyfikuje procesy po nazwie. Uruchamia się także po samoczynnym zakończeniu klienta. Pobieranie rusza po stałym czasie bez sprawdzenia odpowiedzi.

**Dowód**<br>
W. 176 używa `pkill -2 screenrecord`, a w. 199–202 nie sprawdzają reply. Przy zapisie jest test wielkości i zabezpieczenie usuwania przez stat.

**Przyczyna źródłowa**<br>
Uchwytem klienta steruje Windows, ale nie jest zachowany identyfikator konkretnej sesji nagrania na Androidzie.

**Wpływ na użytkownika**<br>
Jeśli działa drugi dostępny proces nagrywający, sygnał może dotyczyć obu. Nieukończony MP4 może przejść kontrolę samego rozmiaru.

**Rekomendowana poprawka**<br>
Zachowaj tożsamość nagrania, sprawdź jej zgodność przed zakończeniem i poczekaj na zamknięcie pliku. Po niepewnym wyniku pozostaw kopię w telefonie.

**Przykład implementacji**<br>
Zakończenie naturalne → pomiń sygnał. Ręczne → zakończ wyłącznie potwierdzony proces → odczekaj na zakończenie → zweryfikuj pobranie.

**Kryteria akceptacji**<br>
Dwie symulowane sesje, zero oddziaływań na drugą. Niestabilny rozmiar i nieudane zakończenie pozostawiają źródło.

**Test regresji**<br>
Atrapy dwóch sesji, zanik USB, plik rosnący dłużej niż 1,5 s i własne zakończenie po limicie.

**Szacowany nakład pracy** M · **Ryzyko wdrożenia** Średnie · **Zależności** Obsługa różnych wersji Androida

<a id="tech-010"></a>

#### [TECH-010] Listę aplikacji przelicza wątek obsługujący okna

**Priorytet** Ważne · **Obszar** Tech · **Status dowodu** Potwierdzone

**Lokalizacja** Complete-AppList, Select-Apps, UF-12<br>
[src/13-AppManager.ps1 10-47](https://github.com/odyn1982/ADB-MONITOR/blob/a43325c7ecfc513395e9b38cdbcc166f60d8ed09/src/13-AppManager.ps1#L10-L47) · [src/13-AppManager.ps1 147-159](https://github.com/odyn1982/ADB-MONITOR/blob/a43325c7ecfc513395e9b38cdbcc166f60d8ed09/src/13-AppManager.ps1#L147-L159) · [src/13-AppManager.ps1 207-224](https://github.com/odyn1982/ADB-MONITOR/blob/a43325c7ecfc513395e9b38cdbcc166f60d8ed09/src/13-AppManager.ps1#L207-L224) · [src/13-AppManager.ps1 327-336](https://github.com/odyn1982/ADB-MONITOR/blob/a43325c7ecfc513395e9b38cdbcc166f60d8ed09/src/13-AppManager.ps1#L327-L336) · [src/05-Async.ps1 101-111](https://github.com/odyn1982/ADB-MONITOR/blob/a43325c7ecfc513395e9b38cdbcc166f60d8ed09/src/05-Async.ps1#L101-L111)

**Opis problemu**<br>
Transport jest asynchroniczny, lecz parsowanie, sortowanie, wielokrotne odczyty UAD i filtrowanie na każdy znak odbywają się na wątku odbioru wyniku.

**Dowód**<br>
Lokalne próby dla 500 wpisów zmierzyły czas samych funkcji, podany w rozdziale 3. W. 329 podpina TextChanged bez opóźnienia.

**Przyczyna źródłowa**<br>
Wirtualna lista ogranicza tworzenie wierszy, ale nie ogranicza obliczeń poprzedzających wyświetlenie.

**Wpływ na użytkownika**<br>
Dłuższe obliczenie opóźnia reakcję na kliknięcia i timery. Skali na zwykłym pulpicie nie określono.

**Rekomendowana poprawka**<br>
Najpierw scal odczyty UAD, wykonuj filtr po krótkiej przerwie we wpisywaniu i przerywaj stare wyszukiwanie. Po pomiarze rozważ jeden runspace dla czystego parsera.

**Przykład implementacji**<br>
Timer 150 ms → wersja zapytania → ostatni wynik tej wersji, tylko dla żywego formularza i bieżącej listy.

**Kryteria akceptacji**<br>
Proponowany cel na referencyjnej VM to p95 filtra poniżej 100 ms dla 500 aplikacji i brak zastosowania starszej frazy po nowszej.

**Test regresji**<br>
Powtórz serię z 500 i 2000 rekordów bez UAD i z UAD. Zapisz czasy filtra, odstępy Tick i liczbę wywołań po 10 znakach.

**Szacowany nakład pracy** M · **Ryzyko wdrożenia** Średnie · **Zależności** TECH-004

<a id="ui-func-007"></a>

#### [UI-FUNC-007] Dwa polecenia zatrzymania nie sprawdzają skutku

**Priorytet** Ważne · **Obszar** UI-FUNC · **Status dowodu** Potwierdzone

**Lokalizacja** Remove-PortForward i Stop-Gnirehtet, narzędzia sieciowe<br>
[src/19-PhoneSettings.ps1 248-288](https://github.com/odyn1982/ADB-MONITOR/blob/a43325c7ecfc513395e9b38cdbcc166f60d8ed09/src/19-PhoneSettings.ps1#L248-L288) · [src/21-Scrcpy.ps1 186-195](https://github.com/odyn1982/ADB-MONITOR/blob/a43325c7ecfc513395e9b38cdbcc166f60d8ed09/src/21-Scrcpy.ps1#L186-L195) · [src/16-ExternalTools.ps1 20-36](https://github.com/odyn1982/ADB-MONITOR/blob/a43325c7ecfc513395e9b38cdbcc166f60d8ed09/src/16-ExternalTools.ps1#L20-L36)

**Opis problemu**<br>
Usunięcie przekierowania odrzuca odpowiedź. Błąd obu odczytów listy wygląda jak brak wpisów. Zakończenie gnirehtet może zostać ogłoszone bez potwierdzenia po stronie telefonu.

**Dowód**<br>
`[void](Invoke-AdbUtf8 ... )` w w. 287 i `[void](Invoke-ToolCapture ... )` w w. 192. Następnie Complete-Job dostaje domyślny sukces.

**Przyczyna źródłowa**<br>
Zakończenie lokalnego procesu lub ponowne zapytanie zastępuje walidację operacji.

**Wpływ na użytkownika**<br>
Operator może uznać, że tunel przestał działać albo że port jest wolny, mimo braku odpowiedzi.

**Rekomendowana poprawka**<br>
Sprawdź kod zakończenia, timeout i wynik odczytu. Odróżnij stan „nie ustalono” od poprawnej pustej listy.

**Przykład implementacji**<br>
„Klient Windows zatrzymany. Telefon nie potwierdził zakończenia. Połącz ponownie i sprawdź stan.”

**Kryteria akceptacji**<br>
Każda odmowa i timeout dają ostrzeżenie. Sukces usunięcia przekierowania dopiero po odczycie bez tego wpisu.

**Test regresji**<br>
Atrapa odmawia usunięcia, zwraca pusty błąd albo potwierdza. Sprawdź też dwa telefony i identyczny port.

**Szacowany nakład pracy** S · **Ryzyko wdrożenia** Niskie · **Zależności** Brak

<a id="tech-011"></a>

#### [TECH-011] Anulowanie pojedynczego kroku nie kończy całej operacji

**Priorytet** Ważne · **Obszar** Tech · **Status dowodu** Potwierdzone

**Lokalizacja** Wait-UiOperation, Invoke-ToolCapture, zmiana uprawnień i ustawień, UF-05, UF-12<br>
[src/05-Adb.ps1 132-165](https://github.com/odyn1982/ADB-MONITOR/blob/a43325c7ecfc513395e9b38cdbcc166f60d8ed09/src/05-Adb.ps1#L132-L165) · [src/16-ExternalTools.ps1 20-36](https://github.com/odyn1982/ADB-MONITOR/blob/a43325c7ecfc513395e9b38cdbcc166f60d8ed09/src/16-ExternalTools.ps1#L20-L36) · [src/19-PhoneSettings.ps1 87-100](https://github.com/odyn1982/ADB-MONITOR/blob/a43325c7ecfc513395e9b38cdbcc166f60d8ed09/src/19-PhoneSettings.ps1#L87-L100) · [src/19-PhoneSettings.ps1 216-228](https://github.com/odyn1982/ADB-MONITOR/blob/a43325c7ecfc513395e9b38cdbcc166f60d8ed09/src/19-PhoneSettings.ps1#L216-L228) · [src/12-Wifi.ps1 20-26](https://github.com/odyn1982/ADB-MONITOR/blob/a43325c7ecfc513395e9b38cdbcc166f60d8ed09/src/12-Wifi.ps1#L20-L26)

**Opis problemu**<br>
Anulowanie jest cechą pojedynczego wywołania. Pętle grant/revoke i ustawień przechodzą do kolejnej komendy po nieudanym kroku. Wait-UiDelay odrzuca rezultat, a ToolCapture utożsamia przerwanie z timeoutem.

**Dowód**<br>
W. 225 zwiększa licznik lub dopisuje błąd, lecz nie bada Cancelled. Kolejne Wait-UiOperation zeruje UiCancelled.

**Przyczyna źródłowa**<br>
Brak wyniku całej serii i granicy „nie uruchamiaj następnych kroków”.

**Wpływ na użytkownika**<br>
Po zatrzymaniu mogą nastąpić kolejne zmiany uprawnień. Nie da się wywnioskować, co trzeba cofnąć.

**Rekomendowana poprawka**<br>
Propaguj Cancelled w wyniku narzędzia, przerwij planowanie i odczytaj faktyczny stan po przerwanym zapisie. Rozróżnij wykonane, niepewne i pominięte.

**Przykład implementacji**<br>
`if ($reply.Cancelled) { break }` przed następnym krokiem. Powtórzenie tylko dla nadal różniących się wartości.

**Kryteria akceptacji**<br>
Stop na drugim z pięciu kroków wywołuje najwyżej dwa polecenia zmiany. Wynik nie deklaruje cofnięcia pierwszego.

**Test regresji**<br>
Atrapa sekwencji sukces, Cancelled, trzy pułapki na dodatkowe wywołania. Powtórz dla zamknięcia X i timeoutu.

**Szacowany nakład pracy** S · **Ryzyko wdrożenia** Średnie · **Zależności** Wspólny rezultat operacji

<a id="prod-005"></a>

#### [PROD-005] Pulpit zastępuje niedostępny folder także przy prywatnych wynikach

**Priorytet** Ważne · **Obszar** Product · **Status dowodu** Potwierdzone

**Lokalizacja** Get-ResultsDirectory, zapis zrzutu i logów, UF-08, UF-16<br>
[src/03-Core.ps1 133-136](https://github.com/odyn1982/ADB-MONITOR/blob/a43325c7ecfc513395e9b38cdbcc166f60d8ed09/src/03-Core.ps1#L133-L136) · [src/09-Settings.ps1 18-28](https://github.com/odyn1982/ADB-MONITOR/blob/a43325c7ecfc513395e9b38cdbcc166f60d8ed09/src/09-Settings.ps1#L18-L28) · [src/13-DeviceTools.ps1 42-53](https://github.com/odyn1982/ADB-MONITOR/blob/a43325c7ecfc513395e9b38cdbcc166f60d8ed09/src/13-DeviceTools.ps1#L42-L53) · [src/15-Logs.ps1 2-14](https://github.com/odyn1982/ADB-MONITOR/blob/a43325c7ecfc513395e9b38cdbcc166f60d8ed09/src/15-Logs.ps1#L2-L14) · [src/15-Logs.ps1 54-64](https://github.com/odyn1982/ADB-MONITOR/blob/a43325c7ecfc513395e9b38cdbcc166f60d8ed09/src/15-Logs.ps1#L54-L64) · [tests/Review.Tests.ps1 276-281](https://github.com/odyn1982/ADB-MONITOR/blob/a43325c7ecfc513395e9b38cdbcc166f60d8ed09/tests/Review.Tests.ps1#L276-L281)

**Opis problemu**<br>
Utrata wybranego udziału lub dysku pozostawia ustawioną ścieżkę w konfiguracji, ale nowe dane trafiają do domyślnego miejsca bez uprzedzenia.

**Dowód**<br>
`return [Environment]::GetFolderPath("Desktop")` po nieudanym Test-Path. Nazwa pliku w komunikacie zrzutu nie zawiera katalogu.

**Przyczyna źródłowa**<br>
Brak rozróżnienia „brak preferencji” i „wybrane miejsce niedostępne”.

**Wpływ na użytkownika**<br>
Nagrania, zrzuty lub logi mogą trafić poza wybraną lokalizację, np. na synchronizowany Pulpit. Synchronizacji na tej maszynie nie badano.

**Rekomendowana poprawka**<br>
Zachowaj domyślny Pulpit przy braku ustawienia. Przy awarii własnej ścieżki wymagaj jednorazowego wyboru lub przerwij przed zapisem.

**Przykład implementacji**<br>
„Wybrany folder jest niedostępny. Zapisz ten wynik na Pulpicie?” Domyślnie anuluj. W historii zapisz rzeczywiste miejsce.

**Kryteria akceptacji**<br>
Bez zgody zero zapisów zastępczych. Po ponownym podłączeniu działa pierwotna ścieżka.

**Test regresji**<br>
TestDrive, symulowana niedostępność, odmowa i zgoda. Sprawdź także uprawnienia do zapisu oraz polskie znaki.

**Szacowany nakład pracy** S · **Ryzyko wdrożenia** Niskie · **Zależności** Polityka dla automatycznych logów

<a id="tech-012"></a>

#### [TECH-012] Potwierdzenie HTTP jest utożsamiane ze stanem gniazdka

**Priorytet** Ważne · **Obszar** Tech · **Status dowodu** Potwierdzone

**Lokalizacja** Invoke-SmartPlug, Complete-AutoResume, UF-14<br>
[src/22-SmartPlug.ps1 65-82](https://github.com/odyn1982/ADB-MONITOR/blob/a43325c7ecfc513395e9b38cdbcc166f60d8ed09/src/22-SmartPlug.ps1#L65-L82) · [src/05-Async.ps1 174-181](https://github.com/odyn1982/ADB-MONITOR/blob/a43325c7ecfc513395e9b38cdbcc166f60d8ed09/src/05-Async.ps1#L174-L181) · [src/06-Battery.ps1 428-451](https://github.com/odyn1982/ADB-MONITOR/blob/a43325c7ecfc513395e9b38cdbcc166f60d8ed09/src/06-Battery.ps1#L428-L451) · [src/06-Battery.ps1 475-509](https://github.com/odyn1982/ADB-MONITOR/blob/a43325c7ecfc513395e9b38cdbcc166f60d8ed09/src/06-Battery.ps1#L475-L509) · [src/06-Battery.ps1 583-592](https://github.com/odyn1982/ADB-MONITOR/blob/a43325c7ecfc513395e9b38cdbcc166f60d8ed09/src/06-Battery.ps1#L583-L592)

**Opis problemu**<br>
Kod uznaje odpowiedź HTTP 2xx za sukces sterowania. Przy wznawianiu może na tej podstawie usunąć jedyny zapis odzyskiwania. Kontrola braku efektu po minucie dotyczy odcięcia, nie niezależnego pomiaru stanu przekaźnika.

**Dowód**<br>
`$reply.Success = $res.IsSuccessStatusCode` i `if ($ok) { $ok = Complete-ResumeCharging $serial }`.

**Przyczyna źródłowa**<br>
Wspólna warstwa HTTP nie interpretuje odpowiedzi urządzenia. Zamknięcie sesji ma dodatkową wersję tej logiki.

**Wpływ na użytkownika**<br>
Przy przyjęciu żądania bez skutku komunikat może być mylący. Nie obserwowano zachowania konkretnej wtyczki IoT.

**Rekomendowana poprawka**<br>
Rozdziel przyjęcie polecenia i potwierdzony stan. Wykorzystaj odczyt specyficzny dla obsługiwanego typu, a przy braku możliwości zachowaj stan niepewny.

**Przykład implementacji**<br>
„Żądanie włączenia przyjęte. Sprawdź zasilanie”. Skasuj zapis po potwierdzeniu albo świadomej decyzji użytkownika.

**Kryteria akceptacji**<br>
HTTP 200 z brakiem potwierdzenia stanu nie usuwa automatycznie wpisu. Wznowienie nie wysyła w pętli zduplikowanych żądań.

**Test regresji**<br>
Atrapy 200 z niezgodną odpowiedzią, 202, 401, timeout i brak sieci. Sprawdź ścieżkę ręczną, automatyczną i koniec sesji.

**Szacowany nakład pracy** M · **Ryzyko wdrożenia** Średnie · **Zależności** TECH-005

<a id="prod-006"></a>

#### [PROD-006] Skróty z instalatora omijają diagnostykę programu uruchamiającego

**Priorytet** Ważne · **Obszar** Product · **Status dowodu** Potwierdzone

**Lokalizacja** New-Lnk, New-AutostartShortcut, UF-01<br>
[Install_ADB_Monitor.bat 1255-1260](https://github.com/odyn1982/ADB-MONITOR/blob/a43325c7ecfc513395e9b38cdbcc166f60d8ed09/Install_ADB_Monitor.bat#L1255-L1260) · [Install_ADB_Monitor.bat 1444-1465](https://github.com/odyn1982/ADB-MONITOR/blob/a43325c7ecfc513395e9b38cdbcc166f60d8ed09/Install_ADB_Monitor.bat#L1444-L1465) · [Install_ADB_Monitor.bat 1483-1487](https://github.com/odyn1982/ADB-MONITOR/blob/a43325c7ecfc513395e9b38cdbcc166f60d8ed09/Install_ADB_Monitor.bat#L1483-L1487) · [src/03-Core.ps1 144-155](https://github.com/odyn1982/ADB-MONITOR/blob/a43325c7ecfc513395e9b38cdbcc166f60d8ed09/src/03-Core.ps1#L144-L155) · [build/Launcher.cs 35-46](https://github.com/odyn1982/ADB-MONITOR/blob/a43325c7ecfc513395e9b38cdbcc166f60d8ed09/build/Launcher.cs#L35-L46) · [README_EN.txt 183-184](https://github.com/odyn1982/ADB-MONITOR/blob/a43325c7ecfc513395e9b38cdbcc166f60d8ed09/README_EN.txt#L183-L184)

**Opis problemu**<br>
EXE jest kopiowany, ale skróty programu i start po instalacji korzystają bezpośrednio z ukrytego powershell.exe. Oddzielny test EXE nie obejmuje tego sposobu startu.

**Dowód**<br>
`New-Lnk $item.Path $psExe $psArgs`. Własny skrót autostartu też ustawia TargetPath na PowerShell.

**Przyczyna źródłowa**<br>
Istnieją osobne ścieżki startu, z których tylko launcher sprawdza wczesny kod wyjścia i objaśnia błąd.

**Wpływ na użytkownika**<br>
Przy blokadzie skryptów użytkownik skrótu może nie zobaczyć komunikatu, który widzi przy bezpośrednim uruchomieniu EXE.

**Rekomendowana poprawka**<br>
Użyj zweryfikowanego EXE w skrótach i starcie instalatora. Zachowaj zgodny tryb zapasowy dla kopii źródłowej bez EXE.

**Przykład implementacji**<br>
Wspólna funkcja wyboru celu → EXE jeśli obecny i sprawdzony → w innym razie opisany fallback. Nie zmieniaj zasad systemowych.

**Kryteria akceptacji**<br>
Menu Start, Pulpit i autostart uruchamiają ten sam cel. Przy blokadzie pojawia się jeden komunikat z przyczyną.

**Test regresji**<br>
W VM sprawdź TargetPath i uruchom prawdziwy skrót w obu językach, również z polityką blokującą skrypt.

**Szacowany nakład pracy** S · **Ryzyko wdrożenia** Średnie · **Zależności** TECH-007

<a id="ui-func-008"></a>

#### [UI-FUNC-008] Anuluj w ustawieniach nie wycofuje wyboru narzędzia

**Priorytet** Ważne · **Obszar** UI-FUNC · **Status dowodu** Potwierdzone

**Lokalizacja** New-ToolsPage i Select-ExeManual, UF-02<br>
[src/09-Settings.ps1 96-100](https://github.com/odyn1982/ADB-MONITOR/blob/a43325c7ecfc513395e9b38cdbcc166f60d8ed09/src/09-Settings.ps1#L96-L100) · [src/09-Settings.ps1 177-185](https://github.com/odyn1982/ADB-MONITOR/blob/a43325c7ecfc513395e9b38cdbcc166f60d8ed09/src/09-Settings.ps1#L177-L185) · [src/09-Settings.ps1 218-223](https://github.com/odyn1982/ADB-MONITOR/blob/a43325c7ecfc513395e9b38cdbcc166f60d8ed09/src/09-Settings.ps1#L218-L223) · [src/05-Adb.ps1 2-25](https://github.com/odyn1982/ADB-MONITOR/blob/a43325c7ecfc513395e9b38cdbcc166f60d8ed09/src/05-Adb.ps1#L2-L25) · [src/09-Commands.ps1 267-274](https://github.com/odyn1982/ADB-MONITOR/blob/a43325c7ecfc513395e9b38cdbcc166f60d8ed09/src/09-Commands.ps1#L267-L274)

**Opis problemu**<br>
Wybór EXE od razu zapisuje plik i zmienia ścieżkę. Inne pola są stosowane dopiero po OK.

**Dowód**<br>
`Save-ToolPath $dlg.FileName $configFile` wywołuje się przed zamknięciem nadrzędnych ustawień. Cancel nie ma cofania.

**Przyczyna źródłowa**<br>
Zagnieżdżona akcja klasycznego menu jest używana w oknie z odroczonym zapisem.

**Wpływ na użytkownika**<br>
Po anulowaniu użytkownik może uruchomić inne ADB lub scrcpy, także po restarcie.

**Rekomendowana poprawka**<br>
W ustawieniach trzymaj lokalny wybór aż do Zapisz. W samodzielnym poleceniu nadal zatwierdzaj od razu. Nie wycofuj już wykonanych jawnych testów IoT.

**Przykład implementacji**<br>
Wybierz ścieżkę → zweryfikuj → Zapisz → ustaw zmienną, zapisz ścieżkę, odśwież tracker. Esc porzuca szkic.

**Kryteria akceptacji**<br>
Po Esc ścieżka w pamięci, plik i aktywny tracker pozostają bez zmian. OK stosuje zmianę dokładnie raz.

**Test regresji**<br>
Dwie atrapy plików EXE, wybór i Esc, ponowne otwarcie, wybór i OK. Sprawdź ścieżkę z odstępem.

**Szacowany nakład pracy** S · **Ryzyko wdrożenia** Niskie · **Zależności** Brak

<a id="prod-007"></a>

#### [PROD-007] Zbiorcze czyszczenie pamięci podręcznej pomija potwierdzenie

**Priorytet** Ważne · **Obszar** Product · **Status dowodu** Potwierdzone

**Lokalizacja** Clear-PhoneAppCaches, Aplikacje, UF-12<br>
[src/09-Commands.ps1 29-33](https://github.com/odyn1982/ADB-MONITOR/blob/a43325c7ecfc513395e9b38cdbcc166f60d8ed09/src/09-Commands.ps1#L29-L33) · [src/13-DeviceTools.ps1 238-245](https://github.com/odyn1982/ADB-MONITOR/blob/a43325c7ecfc513395e9b38cdbcc166f60d8ed09/src/13-DeviceTools.ps1#L238-L245) · [src/13-AppManager.ps1 90-101](https://github.com/odyn1982/ADB-MONITOR/blob/a43325c7ecfc513395e9b38cdbcc166f60d8ed09/src/13-AppManager.ps1#L90-L101)

**Opis problemu**<br>
Jedno wywołanie pozycji trimcache uruchamia ogólnosystemowe trim-caches. Ścieżka potwierdzenia dla pojedynczej aplikacji tutaj nie występuje.

**Dowód**<br>
Po `Get-RequiredSerial` następuje bezpośrednio Invoke-NamedOperation. Brakuje prezentacji telefonu i zakresu tuż przed akcją.

**Przyczyna źródłowa**<br>
Operacja globalna znajduje się poza tabelą działań na pakiecie.

**Wpływ na użytkownika**<br>
Wielu użytkowników lub kilka modeli zwiększa koszt pomyłki. Pamięć podręczna może wymagać ponownego pobrania. Nie jest to polecenie pm clear.

**Rekomendowana poprawka**<br>
Dodaj potwierdzenie celu i całego zakresu, domyślnie Nie. Nie obiecuj konkretnej odzyskanej pojemności.

**Przykład implementacji**<br>
„BBB · Android może usunąć pamięć podręczną wielu aplikacji. Kontynuować?” / „BBB · Android may clear caches for multiple apps. Continue?”

**Kryteria akceptacji**<br>
Nie, Esc i zmiana urządzenia nie wysyłają polecenia. Tak wywołuje je jeden raz dla zaakceptowanego celu.

**Test regresji**<br>
Atrapa potwierdzenia zmienia serial w czasie oczekiwania. Sprawdź odmowę oraz odmowę uprawnień po wyrażeniu zgody.

**Szacowany nakład pracy** XS · **Ryzyko wdrożenia** Niskie · **Zależności** UI-FUNC-001

<a id="tech-013"></a>

#### [TECH-013] Brakuje izolacji długich procesów i ich wyjścia

**Priorytet** Ważne · **Obszar** Tech · **Status dowodu** Prawdopodobne

**Lokalizacja** Start-ToolRun, Stop-AllToolRuns i Close-AsyncCall, UF-07, UF-09 i UF-20<br>
[src/16-ExternalTools.ps1 52-68](https://github.com/odyn1982/ADB-MONITOR/blob/a43325c7ecfc513395e9b38cdbcc166f60d8ed09/src/16-ExternalTools.ps1#L52-L68) · [src/16-ExternalTools.ps1 76-114](https://github.com/odyn1982/ADB-MONITOR/blob/a43325c7ecfc513395e9b38cdbcc166f60d8ed09/src/16-ExternalTools.ps1#L76-L114) · [src/05-Adb.ps1 287-303](https://github.com/odyn1982/ADB-MONITOR/blob/a43325c7ecfc513395e9b38cdbcc166f60d8ed09/src/05-Adb.ps1#L287-L303) · [src/05-Async.ps1 87-98](https://github.com/odyn1982/ADB-MONITOR/blob/a43325c7ecfc513395e9b38cdbcc166f60d8ed09/src/05-Async.ps1#L87-L98) · [tests/Stability.Tests.ps1 142-152](https://github.com/odyn1982/ADB-MONITOR/blob/a43325c7ecfc513395e9b38cdbcc166f60d8ed09/tests/Stability.Tests.ps1#L142-L152)

**Opis problemu**<br>
Oba strumienie narzędzi są zbierane w całości. Zamknięcie dla mirror wywołuje Dispose bez zatrzymania okna. Anulowanie innego zadania śledzi główny proces. Rozpoczęte BeginStop bez końcowego Dispose może wydłużyć życie zasobów.

**Dowód**<br>
`if ($run.Kind -eq 'mirror') { $run.Proc.Dispose(); continue }`. Test timeoutu sprawdza PID klienta. Brak danych z długiej sesji o potomkach i uchwytach.

**Przyczyna źródłowa**<br>
Różne klasy pracy nie mają wspólnej umowy określającej właściciela, maksymalny bufor i moment zakończenia.

**Wpływ na użytkownika**<br>
Narzędzie o obfitym wyjściu może zwiększać pamięć. Pozostawienie osobnego podglądu może być intencjonalne. Trwałego wycieku nie potwierdzono.

**Rekomendowana poprawka**<br>
Ogranicz pamiętany stderr do końcowego fragmentu, opróżniając cały strumień. Opisz politykę okien niezależnych. Obserwuj zamknięcie procesów własnych i zwalniaj runspace po zakończeniu zatrzymania.

**Przykład implementacji**<br>
Własny proces → prośba o koniec → ograniczone oczekiwanie poza UI → sprawdzenie PID i wyniku → Dispose. Nie zatrzymuj współdzielonego serwera w ramach sprzątania.

**Kryteria akceptacji**<br>
Po 100 anulowaniach nie zostają nieplanowane procesy testowe ani stale rosnący bufor. Świadomie niezależny podgląd traktuj osobno.

**Test regresji**<br>
Atrapa producenta dużego stderr z jednym potomkiem, powolny runspace, pomiar prywatnej pamięci i liczby PID po okresie wyciszenia.

**Szacowany nakład pracy** M · **Ryzyko wdrożenia** Średnie · **Zależności** Decyzja o zachowaniu podglądu

<a id="tech-014"></a>

#### [TECH-014] Koniec kroku testów nie oznacza sprawdzenia całego przepływu

**Priorytet** Ważne · **Obszar** Tech · **Status dowodu** Potwierdzone

**Lokalizacja** Atrapy, scenariusze CI i testy kontraktów<br>
[tests/Source.ps1 42-56](https://github.com/odyn1982/ADB-MONITOR/blob/a43325c7ecfc513395e9b38cdbcc166f60d8ed09/tests/Source.ps1#L42-L56) · [tests/Smoke.ps1 90-120](https://github.com/odyn1982/ADB-MONITOR/blob/a43325c7ecfc513395e9b38cdbcc166f60d8ed09/tests/Smoke.ps1#L90-L120) · [tests/Install-Smoke.ps1 69-99](https://github.com/odyn1982/ADB-MONITOR/blob/a43325c7ecfc513395e9b38cdbcc166f60d8ed09/tests/Install-Smoke.ps1#L69-L99) · [tests/Interface.Tests.ps1 20-55](https://github.com/odyn1982/ADB-MONITOR/blob/a43325c7ecfc513395e9b38cdbcc166f60d8ed09/tests/Interface.Tests.ps1#L20-L55) · [tests/Review.Tests.ps1 170-178](https://github.com/odyn1982/ADB-MONITOR/blob/a43325c7ecfc513395e9b38cdbcc166f60d8ed09/tests/Review.Tests.ps1#L170-L178)

**Opis problemu**<br>
Wspólna atrapa zawsze akceptuje próbę. Testy okien otwierają metody bezpośrednio. Instalacja sprawdza obecność skrótów. Te próby nie odtwarzają przeciążenia kluczy, nadrzędnych przycisków ani docelowego procesu skrótu.

**Dowód**<br>
`return $true` w atrapie Start-AdbAsync i bezpośrednie `Show-AppManagerDialog` w Smoke. Dodatkowe testy audytu wykazały dziewięć różnic przy zielonym CI.

**Przyczyna źródłowa**<br>
Testy komponentów dobrze sprawdzają wyniki lokalne, lecz wspólne przejścia między komponentami pozostają słabiej chronione.

**Wpływ na użytkownika**<br>
Możliwe powtórzenie błędu celu, zablokowanego okna lub fałszywego sukcesu bez niepowodzenia CI.

**Rekomendowana poprawka**<br>
Dodaj deterministyczną atrapę z kolejką, odmową drugiego klucza i kontrolą kolejności. Rozszerz istniejący smoke o kilka operacji przez rzeczywiste kontrolki.

**Przykład implementacji**<br>
Wybierz B → przytrzymaj devices → wywołaj akcję → sprawdź calls.log. Wznów system podczas apps i sprawdź przycisk.

**Kryteria akceptacji**<br>
Wszystkie dziewięć testów docelowych przechodzi po poprawkach, obie kontrole pozostają zielone, macierz PL i EN obejmuje odzyskanie.

**Test regresji**<br>
Uruchom dostarczony plik Audyt.Tests.ps1 i odwzoruj najważniejsze przypadki w oknach na VM. Zmień dotychczasowe oczekiwanie dla bliźniaczych modeli.

**Szacowany nakład pracy** M · **Ryzyko wdrożenia** Niskie · **Zależności** Przyjąć testy przed poprawkami, włączać kolejno

### 🟢 Usprawnienia

<a id="ui-func-009"></a>

#### [UI-FUNC-009] Usługa mDNS z odstępem znika z listy

**Priorytet** Usprawnienia · **Obszar** UI-FUNC · **Status dowodu** Potwierdzone

**Lokalizacja** ConvertFrom-MdnsServices, Wi-Fi, UF-05<br>
[src/05-Transport.ps1 8-14](https://github.com/odyn1982/ADB-MONITOR/blob/a43325c7ecfc513395e9b38cdbcc166f60d8ed09/src/05-Transport.ps1#L8-L14) · [src/23-Integrity.ps1 44-74](https://github.com/odyn1982/ADB-MONITOR/blob/a43325c7ecfc513395e9b38cdbcc166f60d8ed09/src/23-Integrity.ps1#L44-L74) · [src/12-Wifi.ps1 87-100](https://github.com/odyn1982/ADB-MONITOR/blob/a43325c7ecfc513395e9b38cdbcc166f60d8ed09/src/12-Wifi.ps1#L87-L100)

**Opis problemu**<br>
Parser urządzeń obsługuje odstępy w nazwie, lecz parser przeglądania usług dopuszcza wyłącznie pierwszy ciąg znaków bez odstępu oraz IPv4.

**Dowód**<br>
P21 zwróciła zero usług dla nazwy z dopiskiem (2) i jedną dla prostej nazwy. Nie zweryfikowano, jak często narzędzie zwraca taką nazwę w mdns services.

**Przyczyna źródłowa**<br>
Początek wzorca wymaga `(\S+)`.

**Wpływ na użytkownika**<br>
W sieci z kolizją nazw użytkownik może być zmuszony przepisać adres. Dostępne pozostaje parowanie ręczne.

**Rekomendowana poprawka**<br>
Rozpoznaj od końca typ i adres usługi, zachowaj pełną nazwę i sprawdź adres wspólnym walidatorem. Zachowaj jawny zakres IPv4.

**Przykład implementacji**<br>
Nazwa „adb-TEST (2)” i typ połączenia → jedna pozycja z pełną nazwą.

**Kryteria akceptacji**<br>
Oba warianty dają jedną usługę, błędny port nie daje możliwości Connect.

**Test regresji**<br>
Porównaj P21, typ pairing i connect, tabulatory i błędne porty. Sprawdź podwójne kliknięcie przy zajętym kluczu.

**Szacowany nakład pracy** XS · **Ryzyko wdrożenia** Niskie · **Zależności** Brak

<a id="tech-015"></a>

#### [TECH-015] Zbędne kopie stanu i pracy przy zamykaniu

**Priorytet** Usprawnienia · **Obszar** Tech · **Status dowodu** Potwierdzone

**Lokalizacja** Initialize-TrayIcons, Main i parser sum<br>
[src/04-Icons.ps1 87-100](https://github.com/odyn1982/ADB-MONITOR/blob/a43325c7ecfc513395e9b38cdbcc166f60d8ed09/src/04-Icons.ps1#L87-L100) · [src/90-Main.ps1 52-62](https://github.com/odyn1982/ADB-MONITOR/blob/a43325c7ecfc513395e9b38cdbcc166f60d8ed09/src/90-Main.ps1#L52-L62) · [src/04-Theme.ps1 31-35](https://github.com/odyn1982/ADB-MONITOR/blob/a43325c7ecfc513395e9b38cdbcc166f60d8ed09/src/04-Theme.ps1#L31-L35) · [src/23-Integrity.ps1 2-14](https://github.com/odyn1982/ADB-MONITOR/blob/a43325c7ecfc513395e9b38cdbcc166f60d8ed09/src/23-Integrity.ps1#L2-L14)

**Opis problemu**<br>
Ikona przypisana do AppWindowIcon jest osobnym obiektem źródłowym poza kolekcją zwalnianych wariantów. Dodatkowo parser sum buduje tablicę hashes, z której nie korzysta przy zwrocie.

**Dowód**<br>
`$script:AppWindowIcon = $green`, osobne Add-IconBadge i pętla tylko po TrayIcons.Values. W. 8 i 10 Integrity dopisują zbędne wartości.

**Przyczyna źródłowa**<br>
Niepełny opis własności obiektów i pozostałość po poprzednim algorytmie.

**Wpływ na użytkownika**<br>
Mały koszt jednorazowy. Nie ma dowodu na narastający wyciek każdorazowego otwarcia panelu.

**Rekomendowana poprawka**<br>
Po zamknięciu formularzy zwolnij raz własną ikonę i usuń nieczytany akumulator po przejściu testów sum.

**Przykład implementacji**<br>
`if ($script:AppWindowIcon) { $script:AppWindowIcon.Dispose() }` po zwolnieniu właścicieli.

**Kryteria akceptacji**<br>
Każda ikona ma jednego właściciela. Wyniki wyboru sumy dla pliku, listy i błędnej nazwy pozostają identyczne.

**Test regresji**<br>
Powtórne utworzenie i usunięcie zestawu w procesie testowym oraz regresje Get-Sha256FromChecksumText.

**Szacowany nakład pracy** XS · **Ryzyko wdrożenia** Niskie · **Zależności** Potwierdzić własność w teście GDI

<a id="prod-008"></a>

#### [PROD-008] Powtarzanie wyboru urządzenia po restarcie

**Priorytet** Usprawnienia · **Obszar** Product · **Status dowodu** Hipoteza projektowa

**Lokalizacja** Select-PhoneByUser i konfiguracja, UF-06<br>
[src/09-Commands.ps1 168-176](https://github.com/odyn1982/ADB-MONITOR/blob/a43325c7ecfc513395e9b38cdbcc166f60d8ed09/src/09-Commands.ps1#L168-L176) · [src/03-Core.ps1 83-113](https://github.com/odyn1982/ADB-MONITOR/blob/a43325c7ecfc513395e9b38cdbcc166f60d8ed09/src/03-Core.ps1#L83-L113) · [src/25-Status.ps1 144-165](https://github.com/odyn1982/ADB-MONITOR/blob/a43325c7ecfc513395e9b38cdbcc166f60d8ed09/src/25-Status.ps1#L144-L165)

**Opis problemu**<br>
Preferencja obowiązuje podczas sesji. Zapis konfiguracji nie zawiera PreferredSerial. Potrzeba utrwalania wyboru wśród użytkowników wielourządzeniowych jest hipotezą.

**Dowód**<br>
Po restarcie obowiązuje wybór automatyczny, w pierwszej kolejności USB. Brak danych, ile osób oczekuje trwałego przypięcia.

**Przyczyna źródłowa**<br>
Brak zapisanej deklaracji preferencji oraz trwałej mapy tożsamości.

**Wpływ na użytkownika**<br>
Przy codziennym uruchamianiu z kilkoma urządzeniami operator może powtarzać wybór. Automatyczne przywrócenie po IP zwiększałoby ryzyko.

**Rekomendowana poprawka**<br>
Najpierw zmierz liczbę ponownych wyborów w krótkim badaniu stanowisk QA. Tylko przy realnej potrzebie rozważ dobrowolne przypięcie stabilnej tożsamości.

**Przykład implementacji**<br>
Zapisane USB A jest nieobecne → wstrzymanie działań dla A, bez przejścia na B. Nie zapamiętuj samego adresu IP.

**Kryteria akceptacji**<br>
Warunek inwestycji to co najmniej trzy z pięciu badanych stanowisk z codziennym powtarzaniem wyboru. Przy braku potrzeby zamknij temat.

**Test regresji**<br>
Próby uruchomienia A+B w różnej kolejności, brak A, zmiana IP, wycofanie zgody i wersja portable.

**Szacowany nakład pracy** S · **Ryzyko wdrożenia** Średnie · **Zależności** TECH-001, UI-FUNC-001

<a id="produkt"></a>

## 6. Audyt funkcjonalny

### 6.1. Dla kogo aplikacja ma wartość

Poniższe częstotliwości i bariery są hipotezami pracy, bez telemetrii. Podstawą są istniejące ścieżki i obciążenie operatora przy błędzie.

| Użytkownik | Zadania, możliwy rytm i wiedza | Główna wartość | Bariera i ryzyko |
|---|---|---|---|
| Okazjonalny | Kilka razy w miesiącu, znajomość ustawień Androida | Zrzut, pliki, lista kontrolna USB | Sterownik, zgoda, brak ADB. Pomylenie autoryzacji z awarią |
| Zaawansowany | Kilka sesji w tygodniu, rozumie pakiety, profile i uprawnienia | UAD, eksport, mosty i przywracanie | Uznanie niskiej oceny lub braku wpisu za gwarancję. Czyszczenia danych nie da się cofnąć |
| Programista Android | Wielokrotnie dziennie, rozumie APK, ADB i porty | Szybka instalacja, log po PID, przekierowanie | Równoległe ADB, fałszywy wynik ABI, rozbieżność zakresu logów |
| Tester | Serie powtarzanych prób dziennie, wiedza średnia lub duża | Nagrania, crash, bugreport i historia | Przypisanie materiału do innego telefonu lub pominięcie krótkiego procesu |
| Operator kilku urządzeń | Zmiana celu wiele razy w trakcie sesji, zna identyfikatory | Przypięcie, rozpoznanie USB/Wi-Fi, praca w tle | Pomyłka celu jest kosztowna nawet przy małym prawdopodobieństwie. Największy priorytet |
| Automatyzacja ładowania | Wielogodzinne sesje, od prostego alarmu do administracji IoT | Domyślnie wyłączony limit, alarm, odzyskiwanie i próby wznowienia | Brak zdalnego potwierdzenia stanu i próba powrotu bez telefonu. Wymaga kontroli ręcznej |

**Odpowiedzi produktowe.** (1) Główna wartość to przejście od wykrytego telefonu do gotowego wyniku bez budowania polecenia. (2) Pierwszy panel i trzy kroki pozwalają zrozumieć tę wartość w minutę, jeśli ADB i sterownik już działają. Przy pierwszej instalacji to hipoteza do testu. (3) Zrzut w dwóch interakcjach usuwa potrzebę wskazania urządzenia, wybrania ścieżki i ręcznego kopiowania. Nie mierzono oszczędności w sekundach. (4) Po utracie połączenia monitor potrafi wrócić, ale zlecenia i okna mają odrębne reguły, szczególnie TECH-003 i UI-FUNC-002. (5) Liczba funkcji zwiększa liczbę kombinacji stanów. Grupowanie i tabela poleceń ograniczają koszt wyszukiwania. Brak badania, że sam rozmiar przeszkadza użytkownikom. (6) Najbardziej dojrzałe są rozpoznanie typowych stanów ADB, zwykły zrzut i ochrona działań na pakietach. (7) Priorytet mają cel, transfer, odzyskiwanie i wiarygodność wyniku instalacji. (8) Zasobnik nadaje się do tej roli przy lekkich procedurach zdarzeń. Obecne długie przetwarzanie i brak dowodu z 8 h ograniczają zapewnienie niezawodności.

### 6.2. Inwentaryzacja i dojrzałość

Core to częsta czynność podstawowa, Advanced wymaga wiedzy albo specjalnego dostępu, Optional można pominąć bez utraty głównej roli. Incomplete oznacza niepełną realizację konkretnego kontraktu. Redundant i Missing dotyczą wyłącznie wskazanego fragmentu. Dojrzałość jest oceną ścieżki kodu i prób, a nie deklaracją zgodności każdego telefonu.

| Funkcja | Klasa | Dostępność, dojrzałość i koszt utrzymania |
|---|---|---|
| Start, tray, język, panel, wykrycie USB i stan ADB | Core | Wysoka dla prostego przypadku, automatyczny odczyt i kontrola po utracie. Średnia dla urządzeń nietypowych. [src/90-Main.ps1 2-47](https://github.com/odyn1982/ADB-MONITOR/blob/a43325c7ecfc513395e9b38cdbcc166f60d8ed09/src/90-Main.ps1#L2-L47) · [src/06-Battery.ps1 26-99](https://github.com/odyn1982/ADB-MONITOR/blob/a43325c7ecfc513395e9b38cdbcc166f60d8ed09/src/06-Battery.ps1#L26-L99) |
| Kilka urządzeń i rozróżnienie transportów | Core | Średnia. Preferencja sesji i serial w tray, dialog przypięty, brak pewnej tożsamości IP/USB. TECH-001 |
| Połączenie TCP, parowanie kodem i mDNS | Core | Średnia. Ręczne IPv4, kod sześciocyfrowy, możliwość ponowienia po sparowaniu. PROD-003, UI-FUNC-009. [src/12-Wifi.ps1 87-135](https://github.com/odyn1982/ADB-MONITOR/blob/a43325c7ecfc513395e9b38cdbcc166f60d8ed09/src/12-Wifi.ps1#L87-L135) · [src/23-Integrity.ps1 44-94](https://github.com/odyn1982/ADB-MONITOR/blob/a43325c7ecfc513395e9b38cdbcc166f60d8ed09/src/23-Integrity.ps1#L44-L94) |
| Bateria i poziom ładowania | Core | Odczyt w tle, temperatura, napięcie, natężenie i szacowanie czasu zależne od danych. Ostatni pomiar wymaga spójności. [src/06-Battery.ps1 129-230](https://github.com/odyn1982/ADB-MONITOR/blob/a43325c7ecfc513395e9b38cdbcc166f60d8ed09/src/06-Battery.ps1#L129-L230) |
| Kondycja akumulatora | Optional | Odczyt battery/bms, cykle i proporcja pojemności tylko przy dostępnych danych. Wynik przybliżony, zależny od OEM. [src/19-PhoneSettings.ps1 2-68](https://github.com/odyn1982/ADB-MONITOR/blob/a43325c7ecfc513395e9b38cdbcc166f60d8ed09/src/19-PhoneSettings.ps1#L2-L68) |
| Alarm oraz limity 0, 75, 80, 85, 90, 95 | Core | Nowa instalacja domyślnie 0. 80 przy starej konfiguracji bez wersji i poprawnego limitu. Wznowienie z histerezą, progi zależne od ponownego połączenia. [src/03-Core.ps1 62-80](https://github.com/odyn1982/ADB-MONITOR/blob/a43325c7ecfc513395e9b38cdbcc166f60d8ed09/src/03-Core.ps1#L62-L80) · [src/06-Battery.ps1 490-528](https://github.com/odyn1982/ADB-MONITOR/blob/a43325c7ecfc513395e9b38cdbcc166f60d8ed09/src/06-Battery.ps1#L490-L528) |
| Odcięcie root, polecenie Windows, smart plug | Advanced | Root, Shelly 1/2, Tasmota, Home Assistant. Dziennik i ponowienia dają podstawę, skutek fizyczny niepotwierdzony. Wysoki koszt wariantów. [src/06-Battery.ps1 543-607](https://github.com/odyn1982/ADB-MONITOR/blob/a43325c7ecfc513395e9b38cdbcc166f60d8ed09/src/06-Battery.ps1#L543-L607) · [src/22-SmartPlug.ps1 2-25](https://github.com/odyn1982/ADB-MONITOR/blob/a43325c7ecfc513395e9b38cdbcc166f60d8ed09/src/22-SmartPlug.ps1#L2-L25) |
| Lista, wyszukiwanie, filtry, nazwy, UAD | Core | Lista wirtualna, pobranie nazwy z aapt2 na żądanie, cache po nazwie pakietu, pięć kategorii. TECH-004/010. [src/13-AppManager.ps1 26-78](https://github.com/odyn1982/ADB-MONITOR/blob/a43325c7ecfc513395e9b38cdbcc166f60d8ed09/src/13-AppManager.ps1#L26-L78) |
| Stop, wyłączenie, dane, odinstalowanie, przywracanie, APK pull | Advanced | Profil 0, wielostopniowa kontrola, część działań ma drogę powrotu. Eksport obejmuje również zestaw, bez danych użytkownika. [src/13-AppManager.ps1 84-121](https://github.com/odyn1982/ADB-MONITOR/blob/a43325c7ecfc513395e9b38cdbcc166f60d8ed09/src/13-AppManager.ps1#L84-L121) · [src/13-DeviceTools.ps1 212-234](https://github.com/odyn1982/ADB-MONITOR/blob/a43325c7ecfc513395e9b38cdbcc166f60d8ed09/src/13-DeviceTools.ps1#L212-L234) |
| Uprawnienia i Doze | Advanced | Odczyt runtime i różnicowy zapis, wyjątek Doze odróżnia wpis systemowy. Nie ma gwarancji zbiorczego wycofania. [src/19-PhoneSettings.ps1 148-245](https://github.com/odyn1982/ADB-MONITOR/blob/a43325c7ecfc513395e9b38cdbcc166f60d8ed09/src/19-PhoneSettings.ps1#L148-L245) |
| Instalacja APK i przeciąganie | Core | Średnia. Dwa kroki potwierdzania w drop, kolejka, jawny cel i kontrola profilu. Weryfikacja ABI wymaga poprawy. [src/17-Install.ps1 252-299](https://github.com/odyn1982/ADB-MONITOR/blob/a43325c7ecfc513395e9b38cdbcc166f60d8ed09/src/17-Install.ps1#L252-L299) · [src/17-Install.ps1 370-437](https://github.com/odyn1982/ADB-MONITOR/blob/a43325c7ecfc513395e9b38cdbcc166f60d8ed09/src/17-Install.ps1#L370-L437) |
| Split, APKS, XAPK, APKM, OBB, AAB | Advanced | Dobór po nazwach, obsługa toc.pb przez bundletool oraz Javy dla AAB. Niejednoznaczne zestawy wymagają testów. Wynik OBB liczony oddzielnie. [src/17-Install.ps1 303-366](https://github.com/odyn1982/ADB-MONITOR/blob/a43325c7ecfc513395e9b38cdbcc166f60d8ed09/src/17-Install.ps1#L303-L366) · [src/24-Jobs.ps1 169-185](https://github.com/odyn1982/ADB-MONITOR/blob/a43325c7ecfc513395e9b38cdbcc166f60d8ed09/src/24-Jobs.ps1#L169-L185) |
| Push, foldery MTP, DCIM, karta SD | Core | Kopia do Download i dostęp do pamięci w Eksploratorze. Wybór MTP niezależny od serialu ADB. Potrzebna poprawka anulowania. [src/11-Files.ps1 26-67](https://github.com/odyn1982/ADB-MONITOR/blob/a43325c7ecfc513395e9b38cdbcc166f60d8ed09/src/11-Files.ps1#L26-L67) · [src/11-Files.ps1 122-145](https://github.com/odyn1982/ADB-MONITOR/blob/a43325c7ecfc513395e9b38cdbcc166f60d8ed09/src/11-Files.ps1#L122-L145) |
| URL oraz tekst ze schowka | Optional | URL HTTP(S), transliteracja tekstu. Mały koszt utrzymania, brak obietnicy pełnego Unicode. [src/11-Files.ps1 70-106](https://github.com/odyn1982/ADB-MONITOR/blob/a43325c7ecfc513395e9b38cdbcc166f60d8ed09/src/11-Files.ps1#L70-L106) |
| Zrzut PNG i schowek | Core | Wysoka. Weryfikacja sygnatury i rozróżnienie zapisu od kopiowania do schowka. [src/13-DeviceTools.ps1 2-57](https://github.com/odyn1982/ADB-MONITOR/blob/a43325c7ecfc513395e9b38cdbcc166f60d8ed09/src/13-DeviceTools.ps1#L2-L57) |
| Nagranie Android i pobranie | Core | 180 s, zakończenie, transfer i kontrola rozmiaru. Potrzebna kontrola własności procesu. [src/11-Files.ps1 149-212](https://github.com/odyn1982/ADB-MONITOR/blob/a43325c7ecfc513395e9b38cdbcc166f60d8ed09/src/11-Files.ps1#L149-L212) |
| Podgląd scrcpy i nagrywanie zewnętrzne | Optional | Podgląd, wygaszanie ekranu, ograniczenie jakości, MP4 i MKV. Wersje i możliwość odtworzenia zależne od narzędzia. [src/21-Scrcpy.ps1 36-88](https://github.com/odyn1982/ADB-MONITOR/blob/a43325c7ecfc513395e9b38cdbcc166f60d8ed09/src/21-Scrcpy.ps1#L36-L88) · [src/21-Scrcpy.ps1 131-161](https://github.com/odyn1982/ADB-MONITOR/blob/a43325c7ecfc513395e9b38cdbcc166f60d8ed09/src/21-Scrcpy.ps1#L131-L161) |
| Aparat, wirtualny ekran, OTG, reverse tethering | Advanced | Progi scrcpy, OTG zatrzymuje ADB, osobny gnirehtet.exe i APK. Koszt wysoki, skutki sieciowe wymagają walidacji. [src/21-Scrcpy.ps1 90-129](https://github.com/odyn1982/ADB-MONITOR/blob/a43325c7ecfc513395e9b38cdbcc166f60d8ed09/src/21-Scrcpy.ps1#L90-L129) · [src/21-Scrcpy.ps1 164-205](https://github.com/odyn1982/ADB-MONITOR/blob/a43325c7ecfc513395e9b38cdbcc166f60d8ed09/src/21-Scrcpy.ps1#L164-L205) |
| Konwersja wideo przez FFmpeg | Optional | MP4, GIF i audio, wybór nazwy docelowej, proces w tle, kontrola kodu i wielkości. [src/13-DeviceTools.ps1 68-149](https://github.com/odyn1982/ADB-MONITOR/blob/a43325c7ecfc513395e9b38cdbcc166f60d8ed09/src/13-DeviceTools.ps1#L68-L149) |
| Logcat, crash, dmesg i bugreport | Advanced | Migawka, filtr, transmisja, wpisy crash, root dla części odczytów, ZIP od API 24. Osobne logi użytkowe. [src/15-Logs.ps1 83-137](https://github.com/odyn1982/ADB-MONITOR/blob/a43325c7ecfc513395e9b38cdbcc166f60d8ed09/src/15-Logs.ps1#L83-L137) · [src/15-Logs.ps1 177-233](https://github.com/odyn1982/ADB-MONITOR/blob/a43325c7ecfc513395e9b38cdbcc166f60d8ed09/src/15-Logs.ps1#L177-L233) · [src/18-CrashLogs.ps1 83-165](https://github.com/odyn1982/ADB-MONITOR/blob/a43325c7ecfc513395e9b38cdbcc166f60d8ed09/src/18-CrashLogs.ps1#L83-L165) |
| Shizuku, Porter, SD Maid SE | Advanced | Wykrywanie, własna komenda, ponowna próba i weryfikacja usługi. Zależne od wersji aplikacji. [src/07-Bridge.ps1 84-131](https://github.com/odyn1982/ADB-MONITOR/blob/a43325c7ecfc513395e9b38cdbcc166f60d8ed09/src/07-Bridge.ps1#L84-L131) · [src/07-Bridge.ps1 190-260](https://github.com/odyn1982/ADB-MONITOR/blob/a43325c7ecfc513395e9b38cdbcc166f60d8ed09/src/07-Bridge.ps1#L190-L260) |
| Porty, konsola, ustawienia Androida, restart i OTA | Advanced | Część wymaga opcji zaawansowanej lub klasycznego menu. OTA wymaga jednego celu sideload. [src/19-PhoneSettings.ps1 72-144](https://github.com/odyn1982/ADB-MONITOR/blob/a43325c7ecfc513395e9b38cdbcc166f60d8ed09/src/19-PhoneSettings.ps1#L72-L144) · [src/19-PhoneSettings.ps1 248-346](https://github.com/odyn1982/ADB-MONITOR/blob/a43325c7ecfc513395e9b38cdbcc166f60d8ed09/src/19-PhoneSettings.ps1#L248-L346) · [src/14-Updates.ps1 309-314](https://github.com/odyn1982/ADB-MONITOR/blob/a43325c7ecfc513395e9b38cdbcc166f60d8ed09/src/14-Updates.ps1#L309-L314) |
| Diagnostyka, zgodność, aktualizacja i usuwanie | Core | Dobre kanały pomocy, sprawdzenie teraz lub za zgodą co tydzień, pliki narzędzi wybierane osobno. Weryfikacja ZIP i instalacja wymagają uzupełnienia. [src/09-Diagnostics.ps1 2-43](https://github.com/odyn1982/ADB-MONITOR/blob/a43325c7ecfc513395e9b38cdbcc166f60d8ed09/src/09-Diagnostics.ps1#L2-L43) · [src/14-Updates.ps1 61-107](https://github.com/odyn1982/ADB-MONITOR/blob/a43325c7ecfc513395e9b38cdbcc166f60d8ed09/src/14-Updates.ps1#L61-L107) · [Uninstall_ADB_Monitor.bat 138-185](https://github.com/odyn1982/ADB-MONITOR/blob/a43325c7ecfc513395e9b38cdbcc166f60d8ed09/Uninstall_ADB_Monitor.bat#L138-L185) |
| Spójne zatrzymanie i obserwacja wyniku na każdym urządzeniu | Incomplete | Istnieją zadania, historia i anulowanie części rodzajów. Brak końca żądania po niektórych przerwaniach, TECH-011 i PROD-001 |
| Pełne menu oraz grupy panelu | Redundant | Powielają dostęp do wspólnych poleceń, ale zachowują zgodność 2.x i ścieżkę odzyskiwania. Pozostawić oba do sprawdzenia równoważności. Usunąć powtórzone warunki dostępności |
| Potwierdzony cel niezależny od zmiany widoku, bezpieczna publikacja pliku | Missing | Najwyższa korzyść przy każdej zmianie telefonu i anulowaniu. Koszt średni, UI-FUNC-001, TECH-002 |

### 6.3. Decyzje o rozbudowie

| Pomysł | Stan i decyzja oparta na potrzebie | Częstość okazji i koszt |
|---|---|---|
| Kreator startowy | Istnieją pierwszy panel, zgoda aktualizacji i diagnostyka. Sprawdzić ukończenie pierwszego zrzutu, zrezygnować z osobnego kreatora do czasu danych | Jednorazowe, drugi przebieg do utrzymania byłby kosztowny |
| Centrum stanu i szybkie akcje | Panel, kontekst telefonu, cztery akcje i menu już są. Naprawić ich wspólną bramkę gotowości | Każdy start i przełączenie, koszt średni |
| Ulubione, ostatnio używane, wyszukiwarka komend | Historia rezultatów i wyszukiwarka aplikacji nie wyszukują komend. Brak danych, ile razy operatorzy błądzą. Odłożyć wszystkie trzy | Możliwe codzienne użycie, koszt średni plus lokalizacja. Nie odtwarzać działań destrukcyjnych jednym kliknięciem |
| Historia i kolejka | Dostępne aktywne prace i 20 wyników sesji. PendingDrops kolejkuje, łańcuchy mogą biec równolegle. Dodać cel i status częściowy do istniejącego mechanizmu | Każda dłuższa praca, koszt mały. Trwały dziennik prywatnych danych zbędny |
| Anulowanie | Dostępne selektywnie. Ujednolicić zachowanie X, Stop, wylogowania i zakończenia kroku. Pozostawić zakaz przerwania OTA | Przy każdym zakłóceniu, koszt średni |
| Profile i zapamiętywanie preferencji telefonu | Preferencja wyboru w sesji oraz wpisy recovery nie stanowią profili. Najpierw potwierdzić tożsamość. Tylko badanie PROD-008 | Częste w laboratorium, wysokie koszty migracji automatyki dla wielu telefonów |
| Narzędzia i diagnostyka połączenia | Jest wspólna strona sześciu narzędzi, Java jest wyszukiwana odrębnie. Są ponowienia, restart i rozpoznawanie USB. Łączyć walidację, usunąć rozbieżność Save/Cancel. Brak automatycznej aktualizacji binariów narzędzi | Instalacja i awarie, koszt mały dla walidacji, wysoki dla dystrybucji binariów |
| Tryb prosty i zaawansowany | Już istnieją ShowAdvanced i ClassicMenu. Drugi wymusza widoczność wszystkich pozycji klasycznych. Utrzymać wspólny dispatch i sprawdzać dostępność przy wykonaniu | Każda sesja, mały koszt. Nie dodawać trzeciego trybu |

Nie usuwałbym obecnie trybu klasycznego, narzędzi OEM ani integracji bez danych użycia. Kandydatami do usunięcia są dublujące się reguły migracji, druga logika startu skrótu i martwe obliczenia TECH-015. Ogranicza to pracę autora bez odbierania użytkownikowi funkcji.

### 6.4. Przepływy UF-01–UF-20

Liczby to **szacunek z kodu** dla podanej ścieżki, nie obserwacja użytkownika. Jedna interakcja to otwarcie panelu lub menu, wybór pozycji, potwierdzenie, wybór pliku z akceptacją, wypełnienie pola albo gest telefonu. Nie liczę każdego znaku, czasu pobierania ani nawigacji Eksploratora. L oznacza maksymalną głębokość menu rozwijanego, wliczając pierwsze menu. Strona ustawień i dialog nie zwiększają L. Domyślne menu, o ile nie zaznaczono inaczej. Czas całych UF jest **N/A dla wszystkich 20**. Limity oczekiwania w kodzie i pomiary cząstkowe z rozdziału 3 mają inne znaczenie.

| ID i cel | Warunek, przebieg, interakcje / L | Oczekiwanie, błąd lub niejednoznaczność | Anulowanie, powrót i mierzalna korzyść |
|---|---|---|---|
| **UF-01** Pierwsza instalacja | Rozpakowany ZIP, Windows. Uruchom BAT → Instaluj → zamknij wynik → decyzja o aktualizacjach. 3–5 / L0. [Install_ADB_Monitor.bat 1182-1235](https://github.com/odyn1982/ADB-MONITOR/blob/a43325c7ecfc513395e9b38cdbcc166f60d8ed09/Install_ADB_Monitor.bat#L1182-L1235) · [src/26-Lifecycle.ps1 2-11](https://github.com/odyn1982/ADB-MONITOR/blob/a43325c7ecfc513395e9b38cdbcc166f60d8ed09/src/26-Lifecycle.ps1#L2-L11) | Sieć, pliki, uprawnienia, konflikt używanego adb. Start ze skrótu omija EXE, PROD-006 | Anuluj przed startem bez zapisu. Po awarii ponów z własnym ADB. Kryterium — działający skrót i dokładnie jeden pierwszy start, zachowana poprzednia instalacja po błędzie |
| **UF-02** Ustawić ADB | Brak exe. Lewy klik → Wskaż ADB → wybierz plik. 3 / L0. Alternatywnie tray → Ustawienia → Narzędzia → wybór. [src/09-Panel.ps1 15-18](https://github.com/odyn1982/ADB-MONITOR/blob/a43325c7ecfc513395e9b38cdbcc166f60d8ed09/src/09-Panel.ps1#L15-L18) · [src/25-Status.ps1 67-75](https://github.com/odyn1982/ADB-MONITOR/blob/a43325c7ecfc513395e9b38cdbcc166f60d8ed09/src/25-Status.ps1#L67-L75) | Sprawdzenie urządzeń po zmianie. Samo istnienie pliku nie dowodzi zgodności. UI-FUNC-008 | Anulowanie wyboru nie zmienia konfiguracji. Po zatwierdzeniu następny odczyt i start używają tej samej sprawdzonej wersji |
| **UF-03** Pierwsze USB | Debugowanie włączone, sterownik. Podłącz i odblokuj, opcjonalnie otwórz panel. 1–3 / L0. [src/05-Transport.ps1 17-40](https://github.com/odyn1982/ADB-MONITOR/blob/a43325c7ecfc513395e9b38cdbcc166f60d8ed09/src/05-Transport.ps1#L17-L40) · [src/25-Status.ps1 230-251](https://github.com/odyn1982/ADB-MONITOR/blob/a43325c7ecfc513395e9b38cdbcc166f60d8ed09/src/25-Status.ps1#L230-L251) | Tracker, devices, ewentualnie WMI. Brak sterownika lub kabel tylko do ładowania. Przy drugim telefonie TECH-001 | Odłącz i ponów z innym kablem. Przebieg zaliczony, gdy właściwy serial jest wybrany raz, bateria pochodzi z niego, a urządzenie pamięci nie jest telefonem |
| **UF-04** Autoryzować USB | Stan unauthorized. Odblokuj → zatwierdź na telefonie → opcjonalnie sprawdź. 2–3 / L0. [src/25-Status.ps1 255-297](https://github.com/odyn1982/ADB-MONITOR/blob/a43325c7ecfc513395e9b38cdbcc166f60d8ed09/src/25-Status.ps1#L255-L297) · [src/09-Panel.ps1 187-204](https://github.com/odyn1982/ADB-MONITOR/blob/a43325c7ecfc513395e9b38cdbcc166f60d8ed09/src/09-Panel.ps1#L187-L204) | Oczekiwanie na użytkownika. Gdy drugi telefon jest gotowy, stan zbiorczy może być device | Odmowa pozostawia brak dostępu do tego telefonu. Podłącz ponownie. Kryterium — zero zapytań o prywatne dane dla nieautoryzowanego celu i poprawny stan po zgodzie |
| **UF-05** Sparować Wi-Fi | Android 11+, sieć i kod. Prawy klik → Urządzenia → Wi-Fi → kod → adres, kod, opcjonalny adres połączenia → zatwierdź. 7–8 / L2. [src/12-Wifi.ps1 87-135](https://github.com/odyn1982/ADB-MONITOR/blob/a43325c7ecfc513395e9b38cdbcc166f60d8ed09/src/12-Wifi.ps1#L87-L135) · [src/23-Integrity.ps1 136-150](https://github.com/odyn1982/ADB-MONITOR/blob/a43325c7ecfc513395e9b38cdbcc166f60d8ed09/src/23-Integrity.ps1#L136-L150) | mDNS 8 s, parowanie 15 s, connect 8 s. Parowanie może się udać bez połączenia. UI-FUNC-002/009, PROD-003 | Zamknij, sprawdź wykrycie, po sparowaniu ponów tylko connect. Kryterium — dwa odrębne wyniki i brak niepotwierdzonej obietnicy powrotu do USB |
| **UF-06** Przełączyć telefon | Dwa gotowe urządzenia. Panel → lista → wybór lub tray → Urządzenia → numer. 3 / L0 lub L2. [src/09-Menu.ps1 61-76](https://github.com/odyn1982/ADB-MONITOR/blob/a43325c7ecfc513395e9b38cdbcc166f60d8ed09/src/09-Menu.ps1#L61-L76) · [src/09-Commands.ps1 168-176](https://github.com/odyn1982/ADB-MONITOR/blob/a43325c7ecfc513395e9b38cdbcc166f60d8ed09/src/09-Commands.ps1#L168-L176) | Czekanie na devices, następnie caps, bateria i bridge. UI-FUNC-001, TECH-001/003 | Zamknięcie listy nie zmienia wyboru. Po utracie B pokaż niedostępność, pozwól wybrać A. Kryterium — od wyboru B zero nowych poleceń dla A, historia starych prac nadal opisuje A |
| **UF-07** Uruchomić scrcpy | Aktywny cel i narzędzie. Panel → Ekran. 2, opcjonalny wybór pliku +1 / L0. [src/21-Scrcpy.ps1 36-61](https://github.com/odyn1982/ADB-MONITOR/blob/a43325c7ecfc513395e9b38cdbcc166f60d8ed09/src/21-Scrcpy.ps1#L36-L61) · [src/21-Scrcpy.ps1 131-147](https://github.com/odyn1982/ADB-MONITOR/blob/a43325c7ecfc513395e9b38cdbcc166f60d8ed09/src/21-Scrcpy.ps1#L131-L147) | Uruchomienie procesu, kodek, nieobsługiwana wersja, utrata transportu. Uruchomienie nie gwarantuje obrazu | Zamknij okno narzędzia, przy błędzie sprawdź ścieżkę i połączenie. Kryterium — poprawny serial w argumentach i zrozumiały błąd przy wczesnym zakończeniu |
| **UF-08** Uzyskać obraz | Aktywny telefon, zapis dozwolony. Panel → Zrzut. 2 / L0. [src/13-DeviceTools.ps1 2-57](https://github.com/odyn1982/ADB-MONITOR/blob/a43325c7ecfc513395e9b38cdbcc166f60d8ed09/src/13-DeviceTools.ps1#L2-L57) | Strumień PNG do 20 s, proces do 3 s, schowek może być zajęty. PROD-005 | X zatrzymuje oczekiwanie. Błąd transmisji nie daje sukcesu. Kryterium — poprawny PNG pozostaje po błędzie schowka i nie trafia do nieuzgodnionego katalogu |
| **UF-09** Nagrać i pobrać | Telefon ze screenrecord. Panel → Nagraj → Stop. 3 / L0, automatyczny koniec 2. [src/11-Files.ps1 149-212](https://github.com/odyn1982/ADB-MONITOR/blob/a43325c7ecfc513395e9b38cdbcc166f60d8ed09/src/11-Files.ps1#L149-L212) · [src/24-Jobs.ps1 192-203](https://github.com/odyn1982/ADB-MONITOR/blob/a43325c7ecfc513395e9b38cdbcc166f60d8ed09/src/24-Jobs.ps1#L192-L203) | Do 180 s nagrywania, sygnał i opóźnienie 1,5 s przed pobraniem. Niejednoznaczna finalizacja, PROD-004 | Stop nagrania zleca pobranie. Stop transferu zachowuje kopię telefonu. Kryterium — odtwarzalny plik albo dokładna lokalizacja odzyskania, zero ingerencji w drugą sesję |
| **UF-10** Upuścić APK | Panel, APK, profil 0. Otwórz → upuść → instaluj → potwierdź. 4 / L0. [src/17-Install.ps1 252-299](https://github.com/odyn1982/ADB-MONITOR/blob/a43325c7ecfc513395e9b38cdbcc166f60d8ed09/src/17-Install.ps1#L252-L299) · [src/17-Install.ps1 410-437](https://github.com/odyn1982/ADB-MONITOR/blob/a43325c7ecfc513395e9b38cdbcc166f60d8ed09/src/17-Install.ps1#L410-L437) | Kolejka, aapt2, zapytanie o wersję, sprawdzenie profilu. UI-FUNC-004. Przy kilku plikach kolejne potwierdzenia | Anulowanie przed zgodą daje zero instalacji wybranego APK. Już zlecony pakiet może trwać. Kryterium — tylko dokładny Success z poprawnym kodem i właściwym celem kończy się powodzeniem |
| **UF-11** Wgrać zestaw | Panel → Aplikacje → instalacja → pliki → zgoda zestawu i pakietu. 5–6 / L1. [src/17-Install.ps1 303-366](https://github.com/odyn1982/ADB-MONITOR/blob/a43325c7ecfc513395e9b38cdbcc166f60d8ed09/src/17-Install.ps1#L303-L366) · [src/24-Jobs.ps1 169-185](https://github.com/odyn1982/ADB-MONITOR/blob/a43325c7ecfc513395e9b38cdbcc166f60d8ed09/src/24-Jobs.ps1#L169-L185) | Rozpakowanie, wybór bazy, Java i bundletool przy toc.pb lub AAB. APK może się udać bez kompletu OBB | Przerwij przygotowanie, popraw zestaw, ponów po sprawdzeniu stanu. Kryterium — odróżnienie instalacji częściowej, sprzątnięty własny TEMP, brak drugiej instalacji po samym błędzie OBB |
| **UF-12** Zarządzać aplikacją | Panel → Aplikacje → menedżer → wpisz frazę → wiersz → akcja → potwierdzenie. 7–8 / L1. [src/13-AppManager.ps1 147-182](https://github.com/odyn1982/ADB-MONITOR/blob/a43325c7ecfc513395e9b38cdbcc166f60d8ed09/src/13-AppManager.ps1#L147-L182) · [src/13-AppManager.ps1 320-340](https://github.com/odyn1982/ADB-MONITOR/blob/a43325c7ecfc513395e9b38cdbcc166f60d8ed09/src/13-AppManager.ps1#L320-L340) | Lista do 20 s, UAD, profil i potwierdzenie. TECH-004/010/011. Przy błędzie zachowana lista nie może uprawniać do zmian | Nie lub Esc ma przerywać zapis, F5 ponawia odczyt. Kryterium — zablokowany pakiet nie wysyła żądania, a niepełna lista pozostaje tylko do odczytu |
| **UF-13** Przesłać plik | Panel → Wyślij → wybierz → potwierdź. 4 / L0. [src/17-Install.ps1 404-436](https://github.com/odyn1982/ADB-MONITOR/blob/a43325c7ecfc513395e9b38cdbcc166f60d8ed09/src/17-Install.ps1#L404-L436) · [src/11-Files.ps1 122-145](https://github.com/odyn1982/ADB-MONITOR/blob/a43325c7ecfc513395e9b38cdbcc166f60d8ed09/src/11-Files.ps1#L122-L145) | Oczekiwanie na wolne okno, kopiowanie i odświeżenie multimediów. Kolizja nazw, brak miejsca, utrata USB. TECH-002 | Stop w zadaniach, ponów tylko brakujące. Kryterium — zachowana starsza kopia po awarii, liczba potwierdzonych plików i telefon w wyniku |
| **UF-14** Sterować ładowaniem | Panel → Zmień → limit. 3 / L1. Dla gniazdka dodatkowo Bateria → gniazdko → typ, adres, opcje i zapis. +5–8 / L1. [src/09-Panel.ps1 38-60](https://github.com/odyn1982/ADB-MONITOR/blob/a43325c7ecfc513395e9b38cdbcc166f60d8ed09/src/09-Panel.ps1#L38-L60) · [src/06-Battery.ps1 490-519](https://github.com/odyn1982/ADB-MONITOR/blob/a43325c7ecfc513395e9b38cdbcc166f60d8ed09/src/06-Battery.ps1#L490-L519) | Następny pomiar baterii, uprawnienia root lub odpowiedź sieci. Alarm sam nie odcina zasilania. UI-FUNC-003/005, TECH-012 | Rezygnacja z testu nie cofa wysłanego polecenia. Przy wyłączeniu limitu obsłuż recovery. Kryterium — dostęp do wznowienia bez telefonu i brak utraty zapisu przed potwierdzeniem |
| **UF-15** Rozpoznać awarię Androida | Panel → Diagnostyka → monitor awarii, potem zdarzenie i otwarcie logów. 3 plus otwarcie wyników / L1. [src/18-CrashLogs.ps1 83-165](https://github.com/odyn1982/ADB-MONITOR/blob/a43325c7ecfc513395e9b38cdbcc166f60d8ed09/src/18-CrashLogs.ps1#L83-L165) | Rozruch obserwatora, pomijanie początku, buforowanie do ciszy. PID może zniknąć po awarii | Wyłącz obserwację bez kasowania raportu. Po restarcie sprawdź trwałość preferencji. Kryterium — jedna awaria po rozruchu daje wpis tego telefonu i sygnał zgodny z zapisem |
| **UF-16** Udostępnić diagnostykę | Panel → Diagnostyka → raport → zgoda. 4 / L1. Dla logu okno diagnostyki → wybór pakietu i zakresu → Zapisz, 4–6 / L1. [src/09-Diagnostics.ps1 29-43](https://github.com/odyn1982/ADB-MONITOR/blob/a43325c7ecfc513395e9b38cdbcc166f60d8ed09/src/09-Diagnostics.ps1#L29-L43) · [src/16-ExternalTools.ps1 201-234](https://github.com/odyn1982/ADB-MONITOR/blob/a43325c7ecfc513395e9b38cdbcc166f60d8ed09/src/16-ExternalTools.ps1#L201-L234) | Odczyt logcat, zapis, otwarcie Eksploratora. Raport aplikacji ma węższy zakres niż surowy log. UI-FUNC-006 | Odmowa w podglądzie raportu nie tworzy wynikowego pliku. Kryterium — zgodny zakres, brak numerów i ścieżek w raporcie do zgłoszenia, jasna lokalizacja pełnych logów |
| **UF-17** Zaktualizować | Prawy klik → ustawienia → aktualizacje → sprawdź → aktualizuj. 5–7 / L1 przy dostępnej paczce. [src/14-Updates.ps1 110-139](https://github.com/odyn1982/ADB-MONITOR/blob/a43325c7ecfc513395e9b38cdbcc166f60d8ed09/src/14-Updates.ps1#L110-L139) · [src/14-Updates.ps1 284-305](https://github.com/odyn1982/ADB-MONITOR/blob/a43325c7ecfc513395e9b38cdbcc166f60d8ed09/src/14-Updates.ps1#L284-L305) | API, suma, pobranie do 600 s, rozpakowanie i restart. Zadania i recovery blokują wymianę. TECH-007/009 | Później nie modyfikuje instalacji. Brak sumy zatrzymuje ścieżkę automatyczną. Kryterium — kompletna stara albo gotowa nowa wersja po każdym kontrolowanym błędzie |
| **UF-18** Odzyskać ADB | Dla automatu 0 / L0. Ręcznie panel → Diagnostyka → okno diagnostyki → restart. 4 / L1. [src/25-Status.ps1 78-141](https://github.com/odyn1982/ADB-MONITOR/blob/a43325c7ecfc513395e9b38cdbcc166f60d8ed09/src/25-Status.ps1#L78-L141) · [src/25-Status.ps1 301-309](https://github.com/odyn1982/ADB-MONITOR/blob/a43325c7ecfc513395e9b38cdbcc166f60d8ed09/src/25-Status.ps1#L301-L309) | Po dwóch offline dla Wi-Fi usuwany jest wpis, przy USB możliwy restart współdzielonego serwera. Zadania mogą go blokować | Poczekaj na zadanie lub użyj Sprawdź po usunięciu przyczyny. Kryterium — brak zapętlenia restartów i świeży właściwy serial po powrocie |
| **UF-19** Zmienić PL/EN | Prawy klik → ustawienia → wybór języka → Zapisz. 4–5 / L1. [src/09-Commands.ps1 277-298](https://github.com/odyn1982/ADB-MONITOR/blob/a43325c7ecfc513395e9b38cdbcc166f60d8ed09/src/09-Commands.ps1#L277-L298) · [src/09-Settings.ps1 198-223](https://github.com/odyn1982/ADB-MONITOR/blob/a43325c7ecfc513395e9b38cdbcc166f60d8ed09/src/09-Settings.ps1#L198-L223) | Odtworzenie panelu i drop, menu przy otwarciu, wynik historii już sformatowany. UI-FUNC-003 | Esc zachowuje poprzedni język. Po braku zapisu obowiązuje sesja. Kryterium — wszystkie aktywne opisy po zmianie oraz po ponownym starcie są spójne |
| **UF-20** Bezpiecznie wyjść | Tray → Zakończ → opcjonalnie wybór czekania. 2–3 / L1 plus wyjątki odzyskiwania. [src/24-Jobs.ps1 348-392](https://github.com/odyn1982/ADB-MONITOR/blob/a43325c7ecfc513395e9b38cdbcc166f60d8ed09/src/24-Jobs.ps1#L348-L392) · [src/06-Battery.ps1 396-440](https://github.com/odyn1982/ADB-MONITOR/blob/a43325c7ecfc513395e9b38cdbcc166f60d8ed09/src/06-Battery.ps1#L396-L440) | Zakończenie prac, odzyskanie ładowania, finalizacja plików. OTA bez zwykłego Stop. Live i gnirehtet nie blokują pytania tak jak transfer | Wróć anuluje oczekiwanie na wyjście. Poczekaj nie zabija zadań. Kryterium — brak nieplanowanych dzieci, zachowane źródło nagrania i wpis niepotwierdzonego odzyskania |

### 6.5. Pięć przepływów wymagających zmiany

Diagramy opisują decyzje i stany operacji. Lewa ścieżka przedstawia wynik analizy obecnego kodu, prawa oczekiwane zachowanie.

#### UF-06 · wybór urządzenia

```mermaid
flowchart LR
 subgraph A["Obecnie"]
  A1["Wybór B"] --> A2["Powiadomienie B"]
  A2 --> A3["Przed odpowiedzią aktywny A"]
  A3 --> A4["Możliwa akcja na A"]
 end
 subgraph B["Po poprawce"]
  B1["Wybór B"] --> B2["Wstrzymaj nowe akcje"]
  B2 --> B3{"Świeża lista zawiera B?"}
  B3 -->|Tak| B4["Zatwierdź B i odblokuj"]
  B3 -->|Nie| B5["Brak B, ponów wybór"]
 end
```

#### UF-13 · pliki

```mermaid
flowchart LR
 subgraph A["Obecnie"]
  A1["Kopia do nazwy końcowej"] --> A2["Stop i brak potwierdzenia"]
  A2 --> A3["Sprzątanie nazwy końcowej"]
 end
 subgraph B["Po poprawce"]
  B1["Własna nazwa robocza"] --> B2{"Gotowy plik i zgoda?"}
  B2 -->|Tak| B3["Opublikuj i odśwież media"]
  B2 -->|Nie| B4["Usuń tylko własną część"]
 end
```

#### UF-14 · ładowanie

```mermaid
flowchart LR
 subgraph A["Obecnie"]
  A1["Gniazdko wyłączone"] --> A2["Brak telefonu"]
  A2 --> A3["Panel wyłącza Baterię"]
 end
 subgraph B["Po poprawce"]
  B1["Odczytaj zapis"] --> B2["Udostępnij wznowienie"]
  B2 --> B3{"Włączenie potwierdzone?"}
  B3 -->|Tak| B4["Usuń wpis"]
  B3 -->|Nie| B5["Zachowaj i pozwól ponowić"]
 end
```

#### UF-12 · lista aplikacji

```mermaid
flowchart LR
 subgraph A["Obecnie"]
  A1["Odczyt listy"] --> A2["Wznowienie systemu"]
  A2 --> A3["Brak wywołania, Busy nadal aktywne"]
 end
 subgraph B["Po poprawce"]
  B1["Anulowanie z przyczyną"] --> B2["Odblokuj odświeżenie"]
  B2 --> B3{"Cel i sekcje potwierdzone?"}
  B3 -->|Tak| B4["Dopuść działania po ocenie ryzyka"]
  B3 -->|Nie| B5["Pozostaw tylko odczyt"]
 end
```

#### UF-17 · aktualizacja

```mermaid
flowchart LR
 subgraph A["Obecnie"]
  A1["Suma i kontrola PS1"] --> A2["Wymiana plików"]
  A2 --> A3["Sygnał przed Run"]
  A3 --> A4["Posprzątaj kopie"]
 end
 subgraph B["Po poprawce"]
  B1["Zweryfikuj komplet"] --> B2["Wymiana z dziennikiem"]
  B2 --> B3{"Działa pierwszy cykl?"}
  B3 -->|Tak| B4["Zatwierdź wersję"]
  B3 -->|Nie| B5["Cofnij komplet i sprawdź start"]
 end
```


<a id="okna"></a>

## 7. Funkcjonalna weryfikacja interfejsu

### 7.1. Od zdarzenia do wyniku

**Metoda.** Prześledziłem kod obsługi zdarzeń, warunki aktywacji i dalsze wywołania. Próby P01–P21 wywołują funkcje z kontrolowanymi danymi. Gdy w wierszu jest mowa o reakcji klawisza, oznacza to przypisanie wyczytane z kodu. Fokus konkretnej kontrolki może ją zmienić. Zrzuty i logi otwarcia w CI nie potwierdzają wszystkich kliknięć. Nie oceniam wyglądu.

| Okno lub element | Co wynika z kodu i prób | Ograniczenia i wynik do sprawdzenia |
|---|---|---|
| Powiadomienia i ikona | [src/04-Icons.ps1 33-57](https://github.com/odyn1982/ADB-MONITOR/blob/a43325c7ecfc513395e9b38cdbcc166f60d8ed09/src/04-Icons.ps1#L33-L57) · [src/25-Status.ps1 352-375](https://github.com/odyn1982/ADB-MONITOR/blob/a43325c7ecfc513395e9b38cdbcc166f60d8ed09/src/25-Status.ps1#L352-L375) · [src/90-Main.ps1 9-28](https://github.com/odyn1982/ADB-MONITOR/blob/a43325c7ecfc513395e9b38cdbcc166f60d8ed09/src/90-Main.ps1#L9-L28) · [src/90-Main.ps1 51-59](https://github.com/odyn1982/ADB-MONITOR/blob/a43325c7ecfc513395e9b38cdbcc166f60d8ed09/src/90-Main.ps1#L51-L59) `Load-TrayIcon` obsługuje plik i wariant zastępczy. `Show-DeviceStatusText` buduje opis z modelu, pomiaru i łącza. Lewy przycisk otwiera panel. Koniec sesji zwalnia timery, menu, NotifyIcon i ikony. | Zmiana urządzenia i stary pomiar mają znaczenie także tutaj, UI-FUNC-001/003. Monitorować uchwyty przy wielokrotnym otwieraniu, TECH-015. |
| `Show-Balloon`, `Show-Toast` | [src/10-Notifications.ps1 26-56](https://github.com/odyn1982/ADB-MONITOR/blob/a43325c7ecfc513395e9b38cdbcc166f60d8ed09/src/10-Notifications.ps1#L26-L56) Tekst przechodzi przez kodowanie XML. Nieudana próba pozwala wrócić do powiadomienia zasobnika. Po trzech zliczonych błędach wywołanie toastu jest omijane. | Zlecenie powiadomienia systemowi nie dowodzi odczytania. Przy wyciszeniu sprawdzić, czy wynik jest dostępny w historii z celem, PROD-001. |
| Menu główne, klasyczne, panelowe | [src/09-Menu.ps1 1-35](https://github.com/odyn1982/ADB-MONITOR/blob/a43325c7ecfc513395e9b38cdbcc166f60d8ed09/src/09-Menu.ps1#L1-L35) · [src/09-Menu.ps1 45-76](https://github.com/odyn1982/ADB-MONITOR/blob/a43325c7ecfc513395e9b38cdbcc166f60d8ed09/src/09-Menu.ps1#L45-L76) · [src/09-Menu.ps1 79-138](https://github.com/odyn1982/ADB-MONITOR/blob/a43325c7ecfc513395e9b38cdbcc166f60d8ed09/src/09-Menu.ps1#L79-L138) `Update-MenuItems` buduje pozycje przy otwarciu, zwalnia stare. `New-CommandItem` zapisuje ID w Tag. `@status` uruchamia panel. `@version`, `@caps`, `@battery` i `@bridge` są informacyjne. `Add-DeviceItems` obsługuje wybór automatyczny, brak urządzeń, zaznaczenie i serial kliknięcia. | Przy otwartym dialogu wybór jest zablokowany. Zaznaczenie automatu zależy od preferencji, telefonu od aktywnego serialu. Przy zmianie nie utożsamiać tych dwóch stanów. UI-FUNC-001. |
| Panel główny | [src/09-Panel.ps1 92-127](https://github.com/odyn1982/ADB-MONITOR/blob/a43325c7ecfc513395e9b38cdbcc166f60d8ed09/src/09-Panel.ps1#L92-L127) · [src/09-Panel.ps1 144-160](https://github.com/odyn1982/ADB-MONITOR/blob/a43325c7ecfc513395e9b38cdbcc166f60d8ed09/src/09-Panel.ps1#L144-L160) · [src/09-Panel.ps1 220-251](https://github.com/odyn1982/ADB-MONITOR/blob/a43325c7ecfc513395e9b38cdbcc166f60d8ed09/src/09-Panel.ps1#L220-L251) Wybór zatwierdza zdarzenie użytkownika. Przy rozwiniętej liście aktualizacja pozycji jest wstrzymana. Odświeżanie co sekundę tylko przy widocznym panelu. Escape i zwykłe zamknięcie ukrywają panel. Dispose zwalnia timer i podmenu. | Dwie takie same nazwy modeli i ten sam transport mogą mieć identyczny opis na liście. W P17 połączenia brak, wznowienie jest dostępne w rejestrze, grupa pozostaje zablokowana. UI-FUNC-001/005. |
| `Show-CommandInputDialog`, `Show-ChoiceDialog` i pytania | [src/04-Theme.ps1 221-250](https://github.com/odyn1982/ADB-MONITOR/blob/a43325c7ecfc513395e9b38cdbcc166f60d8ed09/src/04-Theme.ps1#L221-L250) · [src/04-Theme.ps1 252-303](https://github.com/odyn1982/ADB-MONITOR/blob/a43325c7ecfc513395e9b38cdbcc166f60d8ed09/src/04-Theme.ps1#L252-L303) Zapis po walidacji, wynik bez skrajnych spacji, Escape anuluje. Wybór zwraca ID, Enter jest przypisany do Primary. `Confirm-SafeAction` domyślnie wskazuje drugą odpowiedź, czyli odmowę. Głębokość i serial dialogu są obsługiwane w try/finally. | Sprawdzić pusty tekst, niepoprawne dane, X i podwójny Enter z zagnieżdżonym oknem. Polecenia użytkownika i ustawienia wymagają odrębnych reguł walidacji. |
| Oczekiwanie i przerwanie | [src/05-Adb.ps1 101-161](https://github.com/odyn1982/ADB-MONITOR/blob/a43325c7ecfc513395e9b38cdbcc166f60d8ed09/src/05-Adb.ps1#L101-L161) `Wait-UiOperation` czeka do 150 ms przed dialogiem. Timer 40 ms, ujawnienie po 700 ms, przycisk Stop po 3 s. Rozróżniane są Abort, Cancel i przekroczenie czasu. Blokada menu i zajętość są przywracane w finally. | Zamknięcie dotyczy oczekiwania na jeden krok. Następne wywołanie zeruje flagę, TECH-011. Zakończenie procesu potomnego sprawdzać oddzielnie, TECH-013. |
| `Show-ReportDialog`, `Show-DeviceInfoDialog`, `Show-FeatureCompatibilityDialog`, `Show-BatteryHealthDialog` | [src/04-Theme.ps1 306-322](https://github.com/odyn1982/ADB-MONITOR/blob/a43325c7ecfc513395e9b38cdbcc166f60d8ed09/src/04-Theme.ps1#L306-L322) · [src/13-DeviceTools.ps1 186-202](https://github.com/odyn1982/ADB-MONITOR/blob/a43325c7ecfc513395e9b38cdbcc166f60d8ed09/src/13-DeviceTools.ps1#L186-L202) · [src/08-Capabilities.ps1 119-154](https://github.com/odyn1982/ADB-MONITOR/blob/a43325c7ecfc513395e9b38cdbcc166f60d8ed09/src/08-Capabilities.ps1#L119-L154) · [src/19-PhoneSettings.ps1 63-68](https://github.com/odyn1982/ADB-MONITOR/blob/a43325c7ecfc513395e9b38cdbcc166f60d8ed09/src/19-PhoneSettings.ps1#L63-L68) Raport jest tylko do odczytu. Kopiowanie ustawia tekst potwierdzenia po zapisie do schowka. Escape zamyka. Dane pochodzą z różnych odczytów i możliwości urządzenia. | Przy pustym wyniku, niedostępnym schowku i po zmianie telefonu sprawdzić, czy komunikat dotyczy właściwego źródła. TECH-003 i UI-FUNC-003. |
| `Show-AppManagerDialog` | [src/13-AppManager.ps1 147-182](https://github.com/odyn1982/ADB-MONITOR/blob/a43325c7ecfc513395e9b38cdbcc166f60d8ed09/src/13-AppManager.ps1#L147-L182) · [src/13-AppManager.ps1 207-239](https://github.com/odyn1982/ADB-MONITOR/blob/a43325c7ecfc513395e9b38cdbcc166f60d8ed09/src/13-AppManager.ps1#L207-L239) · [src/13-AppManager.ps1 251-264](https://github.com/odyn1982/ADB-MONITOR/blob/a43325c7ecfc513395e9b38cdbcc166f60d8ed09/src/13-AppManager.ps1#L251-L264) · [src/13-AppManager.ps1 288-306](https://github.com/odyn1982/ADB-MONITOR/blob/a43325c7ecfc513395e9b38cdbcc166f60d8ed09/src/13-AppManager.ps1#L288-L306) · [src/13-AppManager.ps1 320-340](https://github.com/odyn1982/ADB-MONITOR/blob/a43325c7ecfc513395e9b38cdbcc166f60d8ed09/src/13-AppManager.ps1#L320-L340) Lista wirtualna, zmiana kategorii, tekst, Ctrl+F, F5 przy braku zajętości, UAD i odświeżenie. Brak zaznaczenia zatrzymuje akcję. Przyciski rozdzielają etykietę, eksport, log, Doze, uprawnienia, przywracanie i działania na pakiecie. Zamknięcie przerywa `app*`. | Niekompletne dane, wielokrotne przeliczanie i utrata odblokowania po wznowieniu, TECH-004/010, UI-FUNC-002. Po zmianie filtra sprawdzić ponownie powiązanie zaznaczenia z pakietem. |
| `Show-AppPermissionsDialog` | [src/19-PhoneSettings.ps1 173-228](https://github.com/odyn1982/ADB-MONITOR/blob/a43325c7ecfc513395e9b38cdbcc166f60d8ed09/src/19-PhoneSettings.ps1#L173-L228) Błąd odczytu i brak uprawnień mają oddzielne wyjścia. Escape anuluje, brak przypisania Zastosuj jako AcceptButton. Stosowane są różnice dla user 0 i raportowane częściowe odmowy. | Sprawdzić przerwanie pierwszej z wielu zmian oraz odczyt stanu po częściowym zapisie. TECH-011. |
| `Confirm-ApkInstall` | [src/17-Install.ps1 230-268](https://github.com/odyn1982/ADB-MONITOR/blob/a43325c7ecfc513395e9b38cdbcc166f60d8ed09/src/17-Install.ps1#L230-L268) Lista wszystkich uprawnień otwiera raport. Domyślne Enter i Escape są przypisane do anulowania. Odpowiedź sprawdza zamknięcie formularza. | UI-FUNC-004. Sprawdzić opóźnienie, błąd pobrania oraz starszą wersję przed i po zakończeniu odczytu. |
| `Show-DropWindow` i panel | [src/17-Install.ps1 370-402](https://github.com/odyn1982/ADB-MONITOR/blob/a43325c7ecfc513395e9b38cdbcc166f60d8ed09/src/17-Install.ps1#L370-L402) Przy ponownym otwarciu istniejące okno jest aktywowane. Zamknięcie zeruje referencję. Wybór plików i FileDrop mają osobne zdarzenia. Upuszczenie przekazuje partię przez `Add-FileBatch`. | Zamknięcie okna przyjmującego pliki nie odwołuje automatycznie rozpoczętego transferu. Sprawdzić partię mieszaną, drugi drop i anulowanie przy kolizji, TECH-002. |
| Konwersja | [src/13-DeviceTools.ps1 93-149](https://github.com/odyn1982/ADB-MONITOR/blob/a43325c7ecfc513395e9b38cdbcc166f60d8ed09/src/13-DeviceTools.ps1#L93-L149) Wybór trybu i pliku, Enter uruchamia wybrany tryb, Escape anuluje. Druga konwersja jest blokowana. Sprawdzane są kod zakończenia i rozmiar. Niedokończony wynik jest sprzątany. | Sprawdzić zajęty plik i przerwanie z poziomu Zadań. Poprawność pliku wideo wymaga próby odtworzenia. TECH-013. |
| `Show-SettingsDialog` | [src/09-Settings.ps1 12-39](https://github.com/odyn1982/ADB-MONITOR/blob/a43325c7ecfc513395e9b38cdbcc166f60d8ed09/src/09-Settings.ps1#L12-L39) · [src/09-Settings.ps1 86-133](https://github.com/odyn1982/ADB-MONITOR/blob/a43325c7ecfc513395e9b38cdbcc166f60d8ed09/src/09-Settings.ps1#L86-L133) · [src/09-Settings.ps1 153-223](https://github.com/odyn1982/ADB-MONITOR/blob/a43325c7ecfc513395e9b38cdbcc166f60d8ed09/src/09-Settings.ps1#L153-L223) Pięć stron, wybór folderu, PL/EN, autostart, bateria, odczyt wersji narzędzi, sprawdzenie aktualizacji, edycje repozytorium i mostów, eksport. Enter zapisuje, Escape zamyka. | Czynności uruchamiane oddzielnymi przyciskami należy rozpatrywać osobno. Wybór narzędzia zostaje zapisany pomimo Anuluj. UI-FUNC-008. |
| `Show-WifiDialog` i parowanie | [src/23-Integrity.ps1 55-94](https://github.com/odyn1982/ADB-MONITOR/blob/a43325c7ecfc513395e9b38cdbcc166f60d8ed09/src/23-Integrity.ps1#L55-L94) · [src/23-Integrity.ps1 136-150](https://github.com/odyn1982/ADB-MONITOR/blob/a43325c7ecfc513395e9b38cdbcc166f60d8ed09/src/23-Integrity.ps1#L136-L150) · [src/12-Wifi.ps1 70-135](https://github.com/odyn1982/ADB-MONITOR/blob/a43325c7ecfc513395e9b38cdbcc166f60d8ed09/src/12-Wifi.ps1#L70-L135) Shown i Odśwież zlecają wyszukiwanie. Połącz i dwuklik prowadzą do tej samej funkcji. Brak wyboru zatrzymuje akcję. Kabel i kod ustawiają następny krok. Enter w parowaniu uruchamia walidację, Escape zamyka. Sprzątanie `mdns*` i `pair*`. | Sprawdzić odświeżenie po wznowieniu, szybki dwuklik, zniknięcie usługi i ponowne użycie kodu po błędzie samego połączenia. UI-FUNC-002/009, PROD-003. |
| `Show-SmartPlugDialog` | [src/22-SmartPlug.ps1 116-129](https://github.com/odyn1982/ADB-MONITOR/blob/a43325c7ecfc513395e9b38cdbcc166f60d8ed09/src/22-SmartPlug.ps1#L116-L129) · [src/22-SmartPlug.ps1 182-213](https://github.com/odyn1982/ADB-MONITOR/blob/a43325c7ecfc513395e9b38cdbcc166f60d8ed09/src/22-SmartPlug.ps1#L182-L213) Zmiana typu, test wyłącz i włącz, walidacja zapisu, Enter i Escape. Zamknięcie przerywa oczekiwanie na `plugtest`. | Test wysyła realne żądanie. Anulowanie dialogu nie cofa odebranego żądania. Zweryfikować dwa szybkie, przeciwne polecenia z atrapą. TECH-012. |
| `Show-PortForwardDialog` | [src/19-PhoneSettings.ps1 263-324](https://github.com/odyn1982/ADB-MONITOR/blob/a43325c7ecfc513395e9b38cdbcc166f60d8ed09/src/19-PhoneSettings.ps1#L263-L324) Wyświetlenie odświeża listę. Dodawanie i usuwanie mają osobne zdarzenia. Usunięcie wymaga indeksu wpisu, Escape zamyka. | Po odrzuceniu usunięcia sprawdzać odpowiedź i zgodność odświeżonej listy, UI-FUNC-007. |
| Diagnostyka i Zadania | [src/09-Diagnostics.ps1 29-43](https://github.com/odyn1982/ADB-MONITOR/blob/a43325c7ecfc513395e9b38cdbcc166f60d8ed09/src/09-Diagnostics.ps1#L29-L43) · [src/09-Diagnostics.ps1 51-102](https://github.com/odyn1982/ADB-MONITOR/blob/a43325c7ecfc513395e9b38cdbcc166f60d8ed09/src/09-Diagnostics.ps1#L51-L102) · [src/24-Jobs.ps1 326-344](https://github.com/odyn1982/ADB-MONITOR/blob/a43325c7ecfc513395e9b38cdbcc166f60d8ed09/src/24-Jobs.ps1#L326-L344) Restart, zakres, pakiet, zapis, bieżący log, katalog, obserwacja awarii i dwa rodzaje raportu. Stop używa ID zaznaczonego zadania. Dwuklik i Pokaż wywołują ten sam odbiornik. Przycisk sprawdza istnienie pliku. Oba timery są zwalniane. | Filtr dla pakietu nie respektuje zakresu. Historia nie daje pewnego przypisania do telefonu. UI-FUNC-006, PROD-001. Zweryfikować usunięcie pliku między wyborem a dwuklikiem. |
| `Show-UpdateDialog` | [src/14-Updates.ps1 110-135](https://github.com/odyn1982/ADB-MONITOR/blob/a43325c7ecfc513395e9b38cdbcc166f60d8ed09/src/14-Updates.ps1#L110-L135) Zależnie od zasobu wywołanie aktualizacji albo otwarcie strony. Notatki wracają do wyboru. Później kończy pętlę. | Pobranie, uruchomienie pomocnika i poprawny start nowej wersji to osobne wyniki. TECH-007/009. |
| Instalator i usuwanie | [Install_ADB_Monitor.bat 989-1076](https://github.com/odyn1982/ADB-MONITOR/blob/a43325c7ecfc513395e9b38cdbcc166f60d8ed09/Install_ADB_Monitor.bat#L989-L1076) · [Install_ADB_Monitor.bat 1077-1149](https://github.com/odyn1982/ADB-MONITOR/blob/a43325c7ecfc513395e9b38cdbcc166f60d8ed09/Install_ADB_Monitor.bat#L1077-L1149) · [Install_ADB_Monitor.bat 1174-1225](https://github.com/odyn1982/ADB-MONITOR/blob/a43325c7ecfc513395e9b38cdbcc166f60d8ed09/Install_ADB_Monitor.bat#L1174-L1225) · [Install_ADB_Monitor.bat 1483-1508](https://github.com/odyn1982/ADB-MONITOR/blob/a43325c7ecfc513395e9b38cdbcc166f60d8ed09/Install_ADB_Monitor.bat#L1483-L1508) · [Uninstall_ADB_Monitor.bat 138-185](https://github.com/odyn1982/ADB-MONITOR/blob/a43325c7ecfc513395e9b38cdbcc166f60d8ed09/Uninstall_ADB_Monitor.bat#L138-L185) PL/EN, rozwinięcie narzędzi, katalog, ADB, wybór i czyszczenie opcjonalnych programów. Portable zapamiętuje i blokuje niezgodne opcje. Enter instaluje, Escape anuluje przed startem. W trakcie pracy zamknięcie jest chronione, obsługa wyjątku przywraca przyciski. Deinstalator uwzględnia pozostały stan odcięcia. | Smoke potwierdza wybrane przejścia. Powtórzyć błąd po częściowym zapisie, różne pliki odzyskiwania, skróty i powrót po aktualizacji, TECH-008, PROD-002/006. |

### 7.2. Stan, język i komunikaty o skutkach

**PL i EN.** [src/02-Common.ps1 2-10](https://github.com/odyn1982/ADB-MONITOR/blob/a43325c7ecfc513395e9b38cdbcc166f60d8ed09/src/02-Common.ps1#L2-L10) · [src/09-Commands.ps1 277-298](https://github.com/odyn1982/ADB-MONITOR/blob/a43325c7ecfc513395e9b38cdbcc166f60d8ed09/src/09-Commands.ps1#L277-L298) · [src/09-Menu.ps1 45-52](https://github.com/odyn1982/ADB-MONITOR/blob/a43325c7ecfc513395e9b38cdbcc166f60d8ed09/src/09-Menu.ps1#L45-L52) `T` przechodzi od bieżącego języka do EN, potem do klucza. Przy błędzie formatowania zwraca tekst źródłowy. P11 porównała klucze obu słowników, po 874, bez różnic. `Set-AppLanguage` wywołuje `Update-UiLanguage`, który odtwarza panel, okno upuszczania i część opisów. Menu odnawia tekst przy otwarciu. P18 wykazała pozostałość polskiego tekstu baterii po przejściu na EN. Równa liczba kluczy nie gwarantuje prawidłowej liczby argumentów ani odświeżenia pól. Osobno sprawdzić po scaleniu PS1 oraz po uruchomieniu BAT znaki „Ł”, „ą”, „ń”, wartości 0 i formaty z kilkoma parametrami w obu kierunkach zmiany języka.

**Ostrzeżenia i kontrola celu.** [src/13-AppManager.ps1 84-121](https://github.com/odyn1982/ADB-MONITOR/blob/a43325c7ecfc513395e9b38cdbcc166f60d8ed09/src/13-AppManager.ps1#L84-L121) · [src/20-PackageSafety.ps1 92-121](https://github.com/odyn1982/ADB-MONITOR/blob/a43325c7ecfc513395e9b38cdbcc166f60d8ed09/src/20-PackageSafety.ps1#L92-L121) · [src/02-Strings.ps1 258-260](https://github.com/odyn1982/ADB-MONITOR/blob/a43325c7ecfc513395e9b38cdbcc166f60d8ed09/src/02-Strings.ps1#L258-L260) · [src/02-Strings.ps1 1135-1137](https://github.com/odyn1982/ADB-MONITOR/blob/a43325c7ecfc513395e9b38cdbcc166f60d8ed09/src/02-Strings.ps1#L1135-L1137) `Invoke-AppAction` dla zatrzymania, wyłączenia, czyszczenia danych i odinstalowania używa blokady pakietu, pytania z modelem i serialem, a następnie kontroli profilu. P14 potwierdza ochronę SystemUI w atrapie. Rozróżniać `clear` od `uninstall -k --user 0`. Przywracanie może wymagać zarówno install-existing, jak i enable. Zachować ostrzeżenia PL/EN, odmowę jako domyślną i kontrolę odpowiedzi. Globalne czyszczenie cache omija ten wzorzec, PROD-007. Przy zmianie rozdzielczości lub DPI istnieje odczyt kontrolny i możliwość cofnięcia. Sideload wymaga jednego celu i odrębnego pytania z plikiem i numerem. [src/19-PhoneSettings.ps1 125-144](https://github.com/odyn1982/ADB-MONITOR/blob/a43325c7ecfc513395e9b38cdbcc166f60d8ed09/src/19-PhoneSettings.ps1#L125-L144) · [src/19-PhoneSettings.ps1 328-346](https://github.com/odyn1982/ADB-MONITOR/blob/a43325c7ecfc513395e9b38cdbcc166f60d8ed09/src/19-PhoneSettings.ps1#L328-L346)

**Długotrwałe operacje.** Przetwarzanie transferów, APK i konwersji ma obsługę wyniku w tle. Długi parser listy, scalanie pliku, krótki odcinek oczekiwania przed oknem i pętle wielokrokowe nadal mogą wpływać na responsywność. TECH-006/010/011/013 rozdzielają te przypadki. Dla UI-FUNC-002 trzeba przywrócić kontrolki również przy porzuconym wyniku. Dla TECH-005 po zakończeniu sesji wolno rozliczyć operację, ale nie uruchamiać kolejnej automatycznej zmiany. Przyciski zakończenia nagrywania, scrcpy i gnirehtet weryfikować przez kontrolowany proces i jego faktyczne wyjście, a nie sam tekst w menu.

**Przykład do wdrożenia w `Update-Panel`, UI-FUNC-005.** Wstawić po obecnej pętli ustawiającej dostępność grup. Warunek zachowuje działanie przy podłączonym telefonie. Wykorzystuje istniejący predykat akcji zamiast kopiować zasady odzyskiwania. Sprawdzanie odczytów wymagających ADB nadal należy do ich odbiorników. W docelowym wariancie powiązać przycisk z nazwą PanelBattery.

```powershell
$canResume = (Get-CommandState 'resume').Enabled
$ui.MenuButtons[2].Enabled = $ready -or $canResume
```

Przykład komunikatu dla UI-FUNC-001 w trakcie zatwierdzania wyboru w PL i EN — „Sprawdzam połączenie z {0} [{1}]. Polecenia dla telefonu są wstrzymane.” / “Checking the connection to {0} [{1}]. Phone commands are paused.” Przy niepowodzeniu zachować blokadę i wskazać możliwość ponownego wyboru. Testować również upuszczenie pliku i skrót z zasobnika, bo nie wymagają przechodzenia przez listę panelu.

### 7.3. Rejestr sprawdzenia poleceń

[src/09-Commands.ps1 125-160](https://github.com/odyn1982/ADB-MONITOR/blob/a43325c7ecfc513395e9b38cdbcc166f60d8ed09/src/09-Commands.ps1#L125-L160) · [src/09-Menu.ps1 1-35](https://github.com/odyn1982/ADB-MONITOR/blob/a43325c7ecfc513395e9b38cdbcc166f60d8ed09/src/09-Menu.ps1#L1-L35) P12 potwierdziła 100 unikalnych ID i brak nierozwiązanych powiązań. Wliczam cztery aliasy zasobnika i sześć wartości limitu. W logach PL i EN wystąpiło 12 pozycji menu zasobnika oraz 25 klasycznego. Grupy panelu miały kolejno 6, 11, 10, 13 i 16 pozycji. To liczby elementów przy otwarciu, obejmujące np. separatory. Wpisy specjalne omówiono w 7.1.

Kolumna trzecia przedstawia dodatkowy warunek lub alias. Kreska oznacza brak takiej adnotacji w rejestrze. Nadal obowiązują stan okna, dostępność rodzica, parametry i sprawdzenia wykonawcy. `zaaw.` to ukrycie poza trybem zaawansowanym lub pełnym menu. Warunek możliwości blokuje komendę po rozpoznaniu dodatniego SDK. `Any` zwalnia z części blokad dialogu. `Invoke-AppCommand` sprawdza zakończenie, zajętość i dialog, przechwytuje wyjątek, lecz nie powtarza całego `Get-CommandState`. Krytyczną decyzję o celu podejmować ponownie przy wysyłaniu. Każdy link po lewej wskazuje definicję, kolejny prowadzi do wykonawcy. Ostatnia kolumna odróżnia ustalenia opisane przez ID od proponowanych prób.

| ID i definicja | Funkcja wykonawcza | Warunek lub alias | Wynik analizy i punkt kontroli |
|---|---|---|---|
| [screenshot](https://github.com/odyn1982/ADB-MONITOR/blob/a43325c7ecfc513395e9b38cdbcc166f60d8ed09/src/09-Commands.ps1#L6) | [Take-Screenshot](https://github.com/odyn1982/ADB-MONITOR/blob/a43325c7ecfc513395e9b38cdbcc166f60d8ed09/src/13-DeviceTools.ps1#L42-L59) | — | Przechwycenie i zapis do katalogu wyników. Zweryfikować cel i brak zapisu w innej lokalizacji, PROD-005. |
| [mirror](https://github.com/odyn1982/ADB-MONITOR/blob/a43325c7ecfc513395e9b38cdbcc166f60d8ed09/src/09-Commands.ps1#L7) | [Start-ScrcpyProfile](https://github.com/odyn1982/ADB-MONITOR/blob/a43325c7ecfc513395e9b38cdbcc166f60d8ed09/src/21-Scrcpy.ps1#L48-L62) | CanScrcpy | Wywołanie profilu domyślnego, wyłączenia ekranu, Wi-Fi lub nagrania według ID. Sprawdzić zamknięcie i zniknięcie celu, TECH-013. |
| [record](https://github.com/odyn1982/ADB-MONITOR/blob/a43325c7ecfc513395e9b38cdbcc166f60d8ed09/src/09-Commands.ps1#L8) | [Toggle-ScreenRecord](https://github.com/odyn1982/ADB-MONITOR/blob/a43325c7ecfc513395e9b38cdbcc166f60d8ed09/src/11-Files.ps1#L149-L169) | CanScreenRecord | Start albo zatrzymanie według uchwytu. Sprawdzić własność zakończonego procesu, PROD-004. |
| [mirroroff](https://github.com/odyn1982/ADB-MONITOR/blob/a43325c7ecfc513395e9b38cdbcc166f60d8ed09/src/09-Commands.ps1#L9) | [Start-ScrcpyProfile](https://github.com/odyn1982/ADB-MONITOR/blob/a43325c7ecfc513395e9b38cdbcc166f60d8ed09/src/21-Scrcpy.ps1#L48-L62) | CanScrcpy | Wywołanie profilu domyślnego, wyłączenia ekranu, Wi-Fi lub nagrania według ID. Sprawdzić zamknięcie i zniknięcie celu, TECH-013. |
| [mirrorwifi](https://github.com/odyn1982/ADB-MONITOR/blob/a43325c7ecfc513395e9b38cdbcc166f60d8ed09/src/09-Commands.ps1#L10) | [Start-ScrcpyProfile](https://github.com/odyn1982/ADB-MONITOR/blob/a43325c7ecfc513395e9b38cdbcc166f60d8ed09/src/21-Scrcpy.ps1#L48-L62) | CanScrcpy | Wywołanie profilu domyślnego, wyłączenia ekranu, Wi-Fi lub nagrania według ID. Sprawdzić zamknięcie i zniknięcie celu, TECH-013. |
| [mirrorrec](https://github.com/odyn1982/ADB-MONITOR/blob/a43325c7ecfc513395e9b38cdbcc166f60d8ed09/src/09-Commands.ps1#L11) | [Start-ScrcpyProfile](https://github.com/odyn1982/ADB-MONITOR/blob/a43325c7ecfc513395e9b38cdbcc166f60d8ed09/src/21-Scrcpy.ps1#L48-L62) | CanScrcpy | Wywołanie profilu domyślnego, wyłączenia ekranu, Wi-Fi lub nagrania według ID. Sprawdzić zamknięcie i zniknięcie celu, TECH-013. |
| [audiorec](https://github.com/odyn1982/ADB-MONITOR/blob/a43325c7ecfc513395e9b38cdbcc166f60d8ed09/src/09-Commands.ps1#L12) | [Start-ScrcpyExtra](https://github.com/odyn1982/ADB-MONITOR/blob/a43325c7ecfc513395e9b38cdbcc166f60d8ed09/src/21-Scrcpy.ps1#L65-L77) | CanScrcpy | Oddzielne argumenty trybów scrcpy. Wymagają prób z właściwą wersją narzędzia i sprzętem. |
| [camera](https://github.com/odyn1982/ADB-MONITOR/blob/a43325c7ecfc513395e9b38cdbcc166f60d8ed09/src/09-Commands.ps1#L13) | [Start-ScrcpyExtra](https://github.com/odyn1982/ADB-MONITOR/blob/a43325c7ecfc513395e9b38cdbcc166f60d8ed09/src/21-Scrcpy.ps1#L65-L77) | CanScrcpy | Oddzielne argumenty trybów scrcpy. Wymagają prób z właściwą wersją narzędzia i sprzętem. |
| [newdisplay](https://github.com/odyn1982/ADB-MONITOR/blob/a43325c7ecfc513395e9b38cdbcc166f60d8ed09/src/09-Commands.ps1#L14) | [Start-ScrcpyExtra](https://github.com/odyn1982/ADB-MONITOR/blob/a43325c7ecfc513395e9b38cdbcc166f60d8ed09/src/21-Scrcpy.ps1#L65-L77) | CanScrcpy | Oddzielne argumenty trybów scrcpy. Wymagają prób z właściwą wersją narzędzia i sprzętem. |
| [otg](https://github.com/odyn1982/ADB-MONITOR/blob/a43325c7ecfc513395e9b38cdbcc166f60d8ed09/src/09-Commands.ps1#L15) | [Start-ScrcpyExtra](https://github.com/odyn1982/ADB-MONITOR/blob/a43325c7ecfc513395e9b38cdbcc166f60d8ed09/src/21-Scrcpy.ps1#L65-L77) | — | Oddzielne argumenty trybów scrcpy. Wymagają prób z właściwą wersją narzędzia i sprzętem. |
| [push](https://github.com/odyn1982/ADB-MONITOR/blob/a43325c7ecfc513395e9b38cdbcc166f60d8ed09/src/09-Commands.ps1#L18) | [Select-AndSendFiles](https://github.com/odyn1982/ADB-MONITOR/blob/a43325c7ecfc513395e9b38cdbcc166f60d8ed09/src/17-Install.ps1#L404-L409) | — | Wybór lub upuszczenie trafia do kolejki. Anulowanie wymaga ochrony wcześniejszego pliku, TECH-002. |
| [dropwin](https://github.com/odyn1982/ADB-MONITOR/blob/a43325c7ecfc513395e9b38cdbcc166f60d8ed09/src/09-Commands.ps1#L19) | [Show-DropWindow](https://github.com/odyn1982/ADB-MONITOR/blob/a43325c7ecfc513395e9b38cdbcc166f60d8ed09/src/17-Install.ps1#L380-L403) | — | Wybór lub upuszczenie trafia do kolejki. Anulowanie wymaga ochrony wcześniejszego pliku, TECH-002. |
| [openphone](https://github.com/odyn1982/ADB-MONITOR/blob/a43325c7ecfc513395e9b38cdbcc166f60d8ed09/src/09-Commands.ps1#L20) | [Open-PhoneStorage](https://github.com/odyn1982/ADB-MONITOR/blob/a43325c7ecfc513395e9b38cdbcc166f60d8ed09/src/11-Files.ps1#L48-L69) | — | Rozdzielono pamięć telefonu i kartę oraz tryb zdjęć. Sprawdzić Windows Shell przy braku karty i dwóch telefonach. |
| [opencard](https://github.com/odyn1982/ADB-MONITOR/blob/a43325c7ecfc513395e9b38cdbcc166f60d8ed09/src/09-Commands.ps1#L21) | [Open-PhoneStorage](https://github.com/odyn1982/ADB-MONITOR/blob/a43325c7ecfc513395e9b38cdbcc166f60d8ed09/src/11-Files.ps1#L48-L69) | — | Rozdzielono pamięć telefonu i kartę oraz tryb zdjęć. Sprawdzić Windows Shell przy braku karty i dwóch telefonach. |
| [photophone](https://github.com/odyn1982/ADB-MONITOR/blob/a43325c7ecfc513395e9b38cdbcc166f60d8ed09/src/09-Commands.ps1#L22) | [Open-PhoneStorage](https://github.com/odyn1982/ADB-MONITOR/blob/a43325c7ecfc513395e9b38cdbcc166f60d8ed09/src/11-Files.ps1#L48-L69) | — | Rozdzielono pamięć telefonu i kartę oraz tryb zdjęć. Sprawdzić Windows Shell przy braku karty i dwóch telefonach. |
| [photocard](https://github.com/odyn1982/ADB-MONITOR/blob/a43325c7ecfc513395e9b38cdbcc166f60d8ed09/src/09-Commands.ps1#L23) | [Open-PhoneStorage](https://github.com/odyn1982/ADB-MONITOR/blob/a43325c7ecfc513395e9b38cdbcc166f60d8ed09/src/11-Files.ps1#L48-L69) | — | Rozdzielono pamięć telefonu i kartę oraz tryb zdjęć. Sprawdzić Windows Shell przy braku karty i dwóch telefonach. |
| [openurl](https://github.com/odyn1982/ADB-MONITOR/blob/a43325c7ecfc513395e9b38cdbcc166f60d8ed09/src/09-Commands.ps1#L24) | [Open-ClipboardUrlOnPhone](https://github.com/odyn1982/ADB-MONITOR/blob/a43325c7ecfc513395e9b38cdbcc166f60d8ed09/src/11-Files.ps1#L75-L92) | — | Odrębne drogi URL i tekstu ze schowka. Powtórzyć dla pustego tekstu i zmiany celu, UI-FUNC-001. |
| [typeclip](https://github.com/odyn1982/ADB-MONITOR/blob/a43325c7ecfc513395e9b38cdbcc166f60d8ed09/src/09-Commands.ps1#L25) | [Send-ClipboardTextToPhone](https://github.com/odyn1982/ADB-MONITOR/blob/a43325c7ecfc513395e9b38cdbcc166f60d8ed09/src/11-Files.ps1#L93-L109) | — | Odrębne drogi URL i tekstu ze schowka. Powtórzyć dla pustego tekstu i zmiany celu, UI-FUNC-001. |
| [convert](https://github.com/odyn1982/ADB-MONITOR/blob/a43325c7ecfc513395e9b38cdbcc166f60d8ed09/src/09-Commands.ps1#L26) | [Convert-VideoWithFfmpeg](https://github.com/odyn1982/ADB-MONITOR/blob/a43325c7ecfc513395e9b38cdbcc166f60d8ed09/src/13-DeviceTools.ps1#L121-L138) | — | Oddzielny wybór trybu i procesu. Kolejny start konwersji jest blokowany, TECH-013. |
| [appmanager](https://github.com/odyn1982/ADB-MONITOR/blob/a43325c7ecfc513395e9b38cdbcc166f60d8ed09/src/09-Commands.ps1#L29) | [Show-AppManagerDialog](https://github.com/odyn1982/ADB-MONITOR/blob/a43325c7ecfc513395e9b38cdbcc166f60d8ed09/src/13-AppManager.ps1#L320-L341) | CanDebloat | Kategoria początkowa 0. Filtr, kompletność i wznowienie wymagają TECH-004, TECH-010, UI-FUNC-002. |
| [apk](https://github.com/odyn1982/ADB-MONITOR/blob/a43325c7ecfc513395e9b38cdbcc166f60d8ed09/src/09-Commands.ps1#L30) | [Install-Apk](https://github.com/odyn1982/ADB-MONITOR/blob/a43325c7ecfc513395e9b38cdbcc166f60d8ed09/src/13-DeviceTools.ps1#L60-L67) | — | Ścieżka potwierdzenia może wydać przedwczesny werdykt, UI-FUNC-004. |
| [stopapp](https://github.com/odyn1982/ADB-MONITOR/blob/a43325c7ecfc513395e9b38cdbcc166f60d8ed09/src/09-Commands.ps1#L31) | [Stop-ForegroundApp](https://github.com/odyn1982/ADB-MONITOR/blob/a43325c7ecfc513395e9b38cdbcc166f60d8ed09/src/13-DeviceTools.ps1#L253-L259) | CanDebloat | Zatrzymanie aplikacji pierwszoplanowej. Powtórzyć po zmianie aktywnego pakietu i przy odmowie. |
| [trimcache](https://github.com/odyn1982/ADB-MONITOR/blob/a43325c7ecfc513395e9b38cdbcc166f60d8ed09/src/09-Commands.ps1#L32) | [Clear-PhoneAppCaches](https://github.com/odyn1982/ADB-MONITOR/blob/a43325c7ecfc513395e9b38cdbcc166f60d8ed09/src/13-DeviceTools.ps1#L238-L246) | CanDebloat | Brak pytania o globalny zakres, PROD-007. |
| [uadupdate](https://github.com/odyn1982/ADB-MONITOR/blob/a43325c7ecfc513395e9b38cdbcc166f60d8ed09/src/09-Commands.ps1#L33) | [Update-UadList](https://github.com/odyn1982/ADB-MONITOR/blob/a43325c7ecfc513395e9b38cdbcc166f60d8ed09/src/20-PackageSafety.ps1#L76-L91) | — | Aktualizacja źródła opisów ryzyka. Przy braku sieci sprawdzić obecną listę i niezależną blokadę pakietów. |
| [batrefresh](https://github.com/odyn1982/ADB-MONITOR/blob/a43325c7ecfc513395e9b38cdbcc166f60d8ed09/src/09-Commands.ps1#L36) | [Show-BatteryNow](https://github.com/odyn1982/ADB-MONITOR/blob/a43325c7ecfc513395e9b38cdbcc166f60d8ed09/src/09-Commands.ps1#L217-L225) | — | Rozdzielone odświeżenie i raport. Po błędzie ręcznego odczytu patrz UI-FUNC-003. |
| [bathealth](https://github.com/odyn1982/ADB-MONITOR/blob/a43325c7ecfc513395e9b38cdbcc166f60d8ed09/src/09-Commands.ps1#L37) | [Show-BatteryHealthDialog](https://github.com/odyn1982/ADB-MONITOR/blob/a43325c7ecfc513395e9b38cdbcc166f60d8ed09/src/19-PhoneSettings.ps1#L63-L71) | — | Rozdzielone odświeżenie i raport. Po błędzie ręcznego odczytu patrz UI-FUNC-003. |
| [popup](https://github.com/odyn1982/ADB-MONITOR/blob/a43325c7ecfc513395e9b38cdbcc166f60d8ed09/src/09-Commands.ps1#L38) | [Switch-ChargePopup](https://github.com/odyn1982/ADB-MONITOR/blob/a43325c7ecfc513395e9b38cdbcc166f60d8ed09/src/09-Commands.ps1#L190-L195) | — | Przełącznik powiadomienia limitu. Sprawdzić stan po ponownym otwarciu menu i zapisie. |
| [plug](https://github.com/odyn1982/ADB-MONITOR/blob/a43325c7ecfc513395e9b38cdbcc166f60d8ed09/src/09-Commands.ps1#L39) | [Show-SmartPlugDialog](https://github.com/odyn1982/ADB-MONITOR/blob/a43325c7ecfc513395e9b38cdbcc166f60d8ed09/src/22-SmartPlug.ps1#L182-L203) | — | Otwiera konfigurację z działającymi wywołaniami testowymi, TECH-012. |
| [resume](https://github.com/odyn1982/ADB-MONITOR/blob/a43325c7ecfc513395e9b38cdbcc166f60d8ed09/src/09-Commands.ps1#L40) | [Resume-ChargingByUser](https://github.com/odyn1982/ADB-MONITOR/blob/a43325c7ecfc513395e9b38cdbcc166f60d8ed09/src/09-Commands.ps1#L212-L216) | recovery | Warunek odzyskiwania może być spełniony przy niedostępnej grupie, UI-FUNC-005. |
| [cutoff](https://github.com/odyn1982/ADB-MONITOR/blob/a43325c7ecfc513395e9b38cdbcc166f60d8ed09/src/09-Commands.ps1#L41) | [Switch-RootCutoff](https://github.com/odyn1982/ADB-MONITOR/blob/a43325c7ecfc513395e9b38cdbcc166f60d8ed09/src/09-Commands.ps1#L196-L203) | zaaw., HasRoot | Oddzielne włączenie metody root i edycja akcji. Przed aktywacją sprawdzić istniejący wpis przywracania, PROD-002. |
| [hook](https://github.com/odyn1982/ADB-MONITOR/blob/a43325c7ecfc513395e9b38cdbcc166f60d8ed09/src/09-Commands.ps1#L42) | [Edit-ChargeHook](https://github.com/odyn1982/ADB-MONITOR/blob/a43325c7ecfc513395e9b38cdbcc166f60d8ed09/src/09-Commands.ps1#L204-L211) | zaaw. | Oddzielne włączenie metody root i edycja akcji. Przed aktywacją sprawdzić istniejący wpis przywracania, PROD-002. |
| [diagnostics](https://github.com/odyn1982/ADB-MONITOR/blob/a43325c7ecfc513395e9b38cdbcc166f60d8ed09/src/09-Commands.ps1#L45) | [Show-DiagnosticsDialog](https://github.com/odyn1982/ADB-MONITOR/blob/a43325c7ecfc513395e9b38cdbcc166f60d8ed09/src/09-Diagnostics.ps1#L89-L103) | — | Wybór filtra aplikacji zmienia semantykę zakresu, UI-FUNC-006. |
| [deviceinfo](https://github.com/odyn1982/ADB-MONITOR/blob/a43325c7ecfc513395e9b38cdbcc166f60d8ed09/src/09-Commands.ps1#L46) | [Show-DeviceInfoDialog](https://github.com/odyn1982/ADB-MONITOR/blob/a43325c7ecfc513395e9b38cdbcc166f60d8ed09/src/13-DeviceTools.ps1#L186-L205) | — | Raport dla aktualnego celu. Po szybkiej zmianie sprawdzić dane i odtworzenie żądania, TECH-003. |
| [compat](https://github.com/odyn1982/ADB-MONITOR/blob/a43325c7ecfc513395e9b38cdbcc166f60d8ed09/src/09-Commands.ps1#L47) | [Show-FeatureCompatibilityDialog](https://github.com/odyn1982/ADB-MONITOR/blob/a43325c7ecfc513395e9b38cdbcc166f60d8ed09/src/08-Capabilities.ps1#L148-L155) | — | Raport dla aktualnego celu. Po szybkiej zmianie sprawdzić dane i odtworzenie żądania, TECH-003. |
| [logcat](https://github.com/odyn1982/ADB-MONITOR/blob/a43325c7ecfc513395e9b38cdbcc166f60d8ed09/src/09-Commands.ps1#L48) | [Save-LogcatSnapshot](https://github.com/odyn1982/ADB-MONITOR/blob/a43325c7ecfc513395e9b38cdbcc166f60d8ed09/src/15-Logs.ps1#L96-L113) | — | Parametr logiczny rozróżnia pełny zapis od błędów. Osobna ścieżka dla pakietu, UI-FUNC-006. |
| [logcaterr](https://github.com/odyn1982/ADB-MONITOR/blob/a43325c7ecfc513395e9b38cdbcc166f60d8ed09/src/09-Commands.ps1#L49) | [Save-LogcatSnapshot](https://github.com/odyn1982/ADB-MONITOR/blob/a43325c7ecfc513395e9b38cdbcc166f60d8ed09/src/15-Logs.ps1#L96-L113) | — | Parametr logiczny rozróżnia pełny zapis od błędów. Osobna ścieżka dla pakietu, UI-FUNC-006. |
| [logcatlive](https://github.com/odyn1982/ADB-MONITOR/blob/a43325c7ecfc513395e9b38cdbcc166f60d8ed09/src/09-Commands.ps1#L50) | [Toggle-LiveLogcat](https://github.com/odyn1982/ADB-MONITOR/blob/a43325c7ecfc513395e9b38cdbcc166f60d8ed09/src/15-Logs.ps1#L114-L137) | — | Dwa kierunki przełącznika. Koszt scalania na końcu sesji, TECH-006. |
| [dmesg](https://github.com/odyn1982/ADB-MONITOR/blob/a43325c7ecfc513395e9b38cdbcc166f60d8ed09/src/09-Commands.ps1#L51) | [Save-DmesgLog](https://github.com/odyn1982/ADB-MONITOR/blob/a43325c7ecfc513395e9b38cdbcc166f60d8ed09/src/15-Logs.ps1#L190-L202) | zaaw., CanDmesg | Różne możliwości i odmowy systemu. Potwierdzać wynik na dysku i cel, PROD-001, PROD-005. |
| [bugreport](https://github.com/odyn1982/ADB-MONITOR/blob/a43325c7ecfc513395e9b38cdbcc166f60d8ed09/src/09-Commands.ps1#L52) | [Start-Bugreport](https://github.com/odyn1982/ADB-MONITOR/blob/a43325c7ecfc513395e9b38cdbcc166f60d8ed09/src/15-Logs.ps1#L203-L216) | CanBugreportZip | Różne możliwości i odmowy systemu. Potwierdzać wynik na dysku i cel, PROD-001, PROD-005. |
| [crashwatch](https://github.com/odyn1982/ADB-MONITOR/blob/a43325c7ecfc513395e9b38cdbcc166f60d8ed09/src/09-Commands.ps1#L53) | [Set-CrashWatch](https://github.com/odyn1982/ADB-MONITOR/blob/a43325c7ecfc513395e9b38cdbcc166f60d8ed09/src/09-Commands.ps1#L226-L231) | — | Odwrócenie bieżącego ustawienia. Sprawdzić zatrzymanie po odłączeniu i zakończeniu sesji. |
| [openlogs](https://github.com/odyn1982/ADB-MONITOR/blob/a43325c7ecfc513395e9b38cdbcc166f60d8ed09/src/09-Commands.ps1#L54) | [Open-LogsFolder](https://github.com/odyn1982/ADB-MONITOR/blob/a43325c7ecfc513395e9b38cdbcc166f60d8ed09/src/15-Logs.ps1#L236-L242) | — | Otwieranie katalogu i eksport diagnostyki mają osobne procedury. Przed przekazaniem sprawdzić zawartość. |
| [diag](https://github.com/odyn1982/ADB-MONITOR/blob/a43325c7ecfc513395e9b38cdbcc166f60d8ed09/src/09-Commands.ps1#L55) | [Save-Diagnostics](https://github.com/odyn1982/ADB-MONITOR/blob/a43325c7ecfc513395e9b38cdbcc166f60d8ed09/src/16-ExternalTools.ps1#L223-L237) | — | Otwieranie katalogu i eksport diagnostyki mają osobne procedury. Przed przekazaniem sprawdzić zawartość. |
| [anim05](https://github.com/odyn1982/ADB-MONITOR/blob/a43325c7ecfc513395e9b38cdbcc166f60d8ed09/src/09-Commands.ps1#L58) | [Invoke-PhoneSettingAction](https://github.com/odyn1982/ADB-MONITOR/blob/a43325c7ecfc513395e9b38cdbcc166f60d8ed09/src/19-PhoneSettings.ps1#L87-L102) | — | Różne wartości tego samego ustawienia. Przy anulowaniu po pierwszym zapisie sprawdzić pozostałe kroki, TECH-011. |
| [anim1](https://github.com/odyn1982/ADB-MONITOR/blob/a43325c7ecfc513395e9b38cdbcc166f60d8ed09/src/09-Commands.ps1#L59) | [Invoke-PhoneSettingAction](https://github.com/odyn1982/ADB-MONITOR/blob/a43325c7ecfc513395e9b38cdbcc166f60d8ed09/src/19-PhoneSettings.ps1#L87-L102) | — | Różne wartości tego samego ustawienia. Przy anulowaniu po pierwszym zapisie sprawdzić pozostałe kroki, TECH-011. |
| [anim0](https://github.com/odyn1982/ADB-MONITOR/blob/a43325c7ecfc513395e9b38cdbcc166f60d8ed09/src/09-Commands.ps1#L60) | [Invoke-PhoneSettingAction](https://github.com/odyn1982/ADB-MONITOR/blob/a43325c7ecfc513395e9b38cdbcc166f60d8ed09/src/19-PhoneSettings.ps1#L87-L102) | — | Różne wartości tego samego ustawienia. Przy anulowaniu po pierwszym zapisie sprawdzić pozostałe kroki, TECH-011. |
| [darkon](https://github.com/odyn1982/ADB-MONITOR/blob/a43325c7ecfc513395e9b38cdbcc166f60d8ed09/src/09-Commands.ps1#L61) | [Invoke-PhoneSettingAction](https://github.com/odyn1982/ADB-MONITOR/blob/a43325c7ecfc513395e9b38cdbcc166f60d8ed09/src/19-PhoneSettings.ps1#L87-L102) | — | Wspólny wykonawca otrzymuje odrębne kierunki zmiany. Sprawdzić odmowę na danej wersji Androida. |
| [darkoff](https://github.com/odyn1982/ADB-MONITOR/blob/a43325c7ecfc513395e9b38cdbcc166f60d8ed09/src/09-Commands.ps1#L62) | [Invoke-PhoneSettingAction](https://github.com/odyn1982/ADB-MONITOR/blob/a43325c7ecfc513395e9b38cdbcc166f60d8ed09/src/19-PhoneSettings.ps1#L87-L102) | — | Wspólny wykonawca otrzymuje odrębne kierunki zmiany. Sprawdzić odmowę na danej wersji Androida. |
| [stayon](https://github.com/odyn1982/ADB-MONITOR/blob/a43325c7ecfc513395e9b38cdbcc166f60d8ed09/src/09-Commands.ps1#L63) | [Invoke-PhoneSettingAction](https://github.com/odyn1982/ADB-MONITOR/blob/a43325c7ecfc513395e9b38cdbcc166f60d8ed09/src/19-PhoneSettings.ps1#L87-L102) | — | Wspólny wykonawca otrzymuje odrębne kierunki zmiany. Sprawdzić odmowę na danej wersji Androida. |
| [stayoff](https://github.com/odyn1982/ADB-MONITOR/blob/a43325c7ecfc513395e9b38cdbcc166f60d8ed09/src/09-Commands.ps1#L64) | [Invoke-PhoneSettingAction](https://github.com/odyn1982/ADB-MONITOR/blob/a43325c7ecfc513395e9b38cdbcc166f60d8ed09/src/19-PhoneSettings.ps1#L87-L102) | — | Wspólny wykonawca otrzymuje odrębne kierunki zmiany. Sprawdzić odmowę na danej wersji Androida. |
| [density](https://github.com/odyn1982/ADB-MONITOR/blob/a43325c7ecfc513395e9b38cdbcc166f60d8ed09/src/09-Commands.ps1#L65) | [Invoke-PhoneSettingAction](https://github.com/odyn1982/ADB-MONITOR/blob/a43325c7ecfc513395e9b38cdbcc166f60d8ed09/src/19-PhoneSettings.ps1#L87-L102) | zaaw. | Wprowadzenie, walidacja i reset. Skontrolować przywrócenie poprzedniego stanu po odmowie. |
| [resolution](https://github.com/odyn1982/ADB-MONITOR/blob/a43325c7ecfc513395e9b38cdbcc166f60d8ed09/src/09-Commands.ps1#L66) | [Invoke-PhoneSettingAction](https://github.com/odyn1982/ADB-MONITOR/blob/a43325c7ecfc513395e9b38cdbcc166f60d8ed09/src/19-PhoneSettings.ps1#L87-L102) | zaaw. | Wprowadzenie, walidacja i reset. Skontrolować przywrócenie poprzedniego stanu po odmowie. |
| [screenreset](https://github.com/odyn1982/ADB-MONITOR/blob/a43325c7ecfc513395e9b38cdbcc166f60d8ed09/src/09-Commands.ps1#L67) | [Invoke-PhoneSettingAction](https://github.com/odyn1982/ADB-MONITOR/blob/a43325c7ecfc513395e9b38cdbcc166f60d8ed09/src/19-PhoneSettings.ps1#L87-L102) | zaaw. | Wprowadzenie, walidacja i reset. Skontrolować przywrócenie poprzedniego stanu po odmowie. |
| [reboot](https://github.com/odyn1982/ADB-MONITOR/blob/a43325c7ecfc513395e9b38cdbcc166f60d8ed09/src/09-Commands.ps1#L70) | [Invoke-PhoneReboot](https://github.com/odyn1982/ADB-MONITOR/blob/a43325c7ecfc513395e9b38cdbcc166f60d8ed09/src/14-Updates.ps1#L309-L315) | — | Zwykły restart i trzy różne argumenty trybu. Testować w atrapie po zmianie celu, UI-FUNC-001. |
| [recovery](https://github.com/odyn1982/ADB-MONITOR/blob/a43325c7ecfc513395e9b38cdbcc166f60d8ed09/src/09-Commands.ps1#L71) | [Invoke-PhoneReboot](https://github.com/odyn1982/ADB-MONITOR/blob/a43325c7ecfc513395e9b38cdbcc166f60d8ed09/src/14-Updates.ps1#L309-L315) | — | Zwykły restart i trzy różne argumenty trybu. Testować w atrapie po zmianie celu, UI-FUNC-001. |
| [bootloader](https://github.com/odyn1982/ADB-MONITOR/blob/a43325c7ecfc513395e9b38cdbcc166f60d8ed09/src/09-Commands.ps1#L72) | [Invoke-PhoneReboot](https://github.com/odyn1982/ADB-MONITOR/blob/a43325c7ecfc513395e9b38cdbcc166f60d8ed09/src/14-Updates.ps1#L309-L315) | zaaw. | Zwykły restart i trzy różne argumenty trybu. Testować w atrapie po zmianie celu, UI-FUNC-001. |
| [download](https://github.com/odyn1982/ADB-MONITOR/blob/a43325c7ecfc513395e9b38cdbcc166f60d8ed09/src/09-Commands.ps1#L73) | [Invoke-PhoneReboot](https://github.com/odyn1982/ADB-MONITOR/blob/a43325c7ecfc513395e9b38cdbcc166f60d8ed09/src/14-Updates.ps1#L309-L315) | zaaw., CanDownloadMode | Zwykły restart i trzy różne argumenty trybu. Testować w atrapie po zmianie celu, UI-FUNC-001. |
| [sideload](https://github.com/odyn1982/ADB-MONITOR/blob/a43325c7ecfc513395e9b38cdbcc166f60d8ed09/src/09-Commands.ps1#L74) | [Start-OtaSideload](https://github.com/odyn1982/ADB-MONITOR/blob/a43325c7ecfc513395e9b38cdbcc166f60d8ed09/src/19-PhoneSettings.ps1#L335-L347) | zaaw. | Wymagany jeden cel w trybie sideload i osobne potwierdzenie ZIP. Testować bez wysyłania aktualizacji. |
| [bridgecheck](https://github.com/odyn1982/ADB-MONITOR/blob/a43325c7ecfc513395e9b38cdbcc166f60d8ed09/src/09-Commands.ps1#L77) | [Invoke-CheckAndReconnectBridge](https://github.com/odyn1982/ADB-MONITOR/blob/a43325c7ecfc513395e9b38cdbcc166f60d8ed09/src/07-Bridge.ps1#L229-L239) | — | Sprawdzenie mostu, wymuszenie konkretnej usługi lub start aplikacji to odrębne akcje. Powtórzyć po zmianie urządzenia. |
| [shizuku](https://github.com/odyn1982/ADB-MONITOR/blob/a43325c7ecfc513395e9b38cdbcc166f60d8ed09/src/09-Commands.ps1#L78) | [Start-BridgeByUser](https://github.com/odyn1982/ADB-MONITOR/blob/a43325c7ecfc513395e9b38cdbcc166f60d8ed09/src/09-Commands.ps1#L237-L242) | — | Sprawdzenie mostu, wymuszenie konkretnej usługi lub start aplikacji to odrębne akcje. Powtórzyć po zmianie urządzenia. |
| [porter](https://github.com/odyn1982/ADB-MONITOR/blob/a43325c7ecfc513395e9b38cdbcc166f60d8ed09/src/09-Commands.ps1#L79) | [Start-BridgeByUser](https://github.com/odyn1982/ADB-MONITOR/blob/a43325c7ecfc513395e9b38cdbcc166f60d8ed09/src/09-Commands.ps1#L237-L242) | — | Sprawdzenie mostu, wymuszenie konkretnej usługi lub start aplikacji to odrębne akcje. Powtórzyć po zmianie urządzenia. |
| [sdmaid](https://github.com/odyn1982/ADB-MONITOR/blob/a43325c7ecfc513395e9b38cdbcc166f60d8ed09/src/09-Commands.ps1#L80) | [Start-SdMaidSeWithBridge](https://github.com/odyn1982/ADB-MONITOR/blob/a43325c7ecfc513395e9b38cdbcc166f60d8ed09/src/07-Bridge.ps1#L240-L260) | — | Sprawdzenie mostu, wymuszenie konkretnej usługi lub start aplikacji to odrębne akcje. Powtórzyć po zmianie urządzenia. |
| [shizukucmd](https://github.com/odyn1982/ADB-MONITOR/blob/a43325c7ecfc513395e9b38cdbcc166f60d8ed09/src/09-Commands.ps1#L81) | [Edit-BridgeCommand](https://github.com/odyn1982/ADB-MONITOR/blob/a43325c7ecfc513395e9b38cdbcc166f60d8ed09/src/07-Bridge.ps1#L167-L181) | zaaw. | Dwie komendy użytkownika i przełącznik automatyki. Sprawdzić anulowanie edycji oraz koniec sesji, TECH-005. |
| [portercmd](https://github.com/odyn1982/ADB-MONITOR/blob/a43325c7ecfc513395e9b38cdbcc166f60d8ed09/src/09-Commands.ps1#L82) | [Edit-BridgeCommand](https://github.com/odyn1982/ADB-MONITOR/blob/a43325c7ecfc513395e9b38cdbcc166f60d8ed09/src/07-Bridge.ps1#L167-L181) | zaaw. | Dwie komendy użytkownika i przełącznik automatyki. Sprawdzić anulowanie edycji oraz koniec sesji, TECH-005. |
| [bridgeauto](https://github.com/odyn1982/ADB-MONITOR/blob/a43325c7ecfc513395e9b38cdbcc166f60d8ed09/src/09-Commands.ps1#L83) | [Switch-BridgeAuto](https://github.com/odyn1982/ADB-MONITOR/blob/a43325c7ecfc513395e9b38cdbcc166f60d8ed09/src/09-Commands.ps1#L243-L248) | — | Dwie komendy użytkownika i przełącznik automatyki. Sprawdzić anulowanie edycji oraz koniec sesji, TECH-005. |
| [wifi](https://github.com/odyn1982/ADB-MONITOR/blob/a43325c7ecfc513395e9b38cdbcc166f60d8ed09/src/09-Commands.ps1#L86) | [Show-WifiDialog](https://github.com/odyn1982/ADB-MONITOR/blob/a43325c7ecfc513395e9b38cdbcc166f60d8ed09/src/23-Integrity.ps1#L136-L151) | — | Lista usług i ręczne parowanie. Pusta lista, wznowienie i nazwa z odstępem, UI-FUNC-002/009. |
| [wificable](https://github.com/odyn1982/ADB-MONITOR/blob/a43325c7ecfc513395e9b38cdbcc166f60d8ed09/src/09-Commands.ps1#L87) | [Connect-AdbWifi](https://github.com/odyn1982/ADB-MONITOR/blob/a43325c7ecfc513395e9b38cdbcc166f60d8ed09/src/12-Wifi.ps1#L11-L34) | — | Połączenie przez kabel i odłączenie Wi-Fi. Wymagane rozróżnienie stanu usługi i transportu, PROD-003. |
| [wifipair](https://github.com/odyn1982/ADB-MONITOR/blob/a43325c7ecfc513395e9b38cdbcc166f60d8ed09/src/09-Commands.ps1#L88) | [Pair-AdbWifi11](https://github.com/odyn1982/ADB-MONITOR/blob/a43325c7ecfc513395e9b38cdbcc166f60d8ed09/src/12-Wifi.ps1#L129-L136) | — | Lista usług i ręczne parowanie. Pusta lista, wznowienie i nazwa z odstępem, UI-FUNC-002/009. |
| [wifioff](https://github.com/odyn1982/ADB-MONITOR/blob/a43325c7ecfc513395e9b38cdbcc166f60d8ed09/src/09-Commands.ps1#L89) | [Disconnect-WifiCommand](https://github.com/odyn1982/ADB-MONITOR/blob/a43325c7ecfc513395e9b38cdbcc166f60d8ed09/src/12-Wifi.ps1#L35-L42) | — | Połączenie przez kabel i odłączenie Wi-Fi. Wymagane rozróżnienie stanu usługi i transportu, PROD-003. |
| [portfwd](https://github.com/odyn1982/ADB-MONITOR/blob/a43325c7ecfc513395e9b38cdbcc166f60d8ed09/src/09-Commands.ps1#L90) | [Show-PortForwardDialog](https://github.com/odyn1982/ADB-MONITOR/blob/a43325c7ecfc513395e9b38cdbcc166f60d8ed09/src/19-PhoneSettings.ps1#L291-L327) | zaaw. | Usuwanie przekierowania i zatrzymanie sieci wymagają potwierdzenia wyniku, UI-FUNC-007. |
| [gnirehtet](https://github.com/odyn1982/ADB-MONITOR/blob/a43325c7ecfc513395e9b38cdbcc166f60d8ed09/src/09-Commands.ps1#L91) | [Switch-Gnirehtet](https://github.com/odyn1982/ADB-MONITOR/blob/a43325c7ecfc513395e9b38cdbcc166f60d8ed09/src/21-Scrcpy.ps1#L164-L185) | zaaw. | Usuwanie przekierowania i zatrzymanie sieci wymagają potwierdzenia wyniku, UI-FUNC-007. |
| [cmd](https://github.com/odyn1982/ADB-MONITOR/blob/a43325c7ecfc513395e9b38cdbcc166f60d8ed09/src/09-Commands.ps1#L92) | [Open-AdbConsole](https://github.com/odyn1982/ADB-MONITOR/blob/a43325c7ecfc513395e9b38cdbcc166f60d8ed09/src/09-Commands.ps1#L249-L266) | zaaw. | Oddzielna konsola. Sprawdzić poprawność wybranego narzędzia i serialu przy dwóch celach. |
| [jobs](https://github.com/odyn1982/ADB-MONITOR/blob/a43325c7ecfc513395e9b38cdbcc166f60d8ed09/src/09-Commands.ps1#L93) | [Show-JobsDialog](https://github.com/odyn1982/ADB-MONITOR/blob/a43325c7ecfc513395e9b38cdbcc166f60d8ed09/src/24-Jobs.ps1#L326-L347) | — | Kontrola aktywnych i wyników. Brakuje powiązania historii z urządzeniem, PROD-001. |
| [check](https://github.com/odyn1982/ADB-MONITOR/blob/a43325c7ecfc513395e9b38cdbcc166f60d8ed09/src/09-Commands.ps1#L94) | [Request-StatusRefresh](https://github.com/odyn1982/ADB-MONITOR/blob/a43325c7ecfc513395e9b38cdbcc166f60d8ed09/src/25-Status.ps1#L2-L14) | — | Ręczne odpytywanie i restart serwera są oddzielne. Powtórzyć przy aktywnym transferze oraz niedostępnym ADB. |
| [restartadb](https://github.com/odyn1982/ADB-MONITOR/blob/a43325c7ecfc513395e9b38cdbcc166f60d8ed09/src/09-Commands.ps1#L95) | [Restart-AdbServer](https://github.com/odyn1982/ADB-MONITOR/blob/a43325c7ecfc513395e9b38cdbcc166f60d8ed09/src/25-Status.ps1#L123-L143) | — | Ręczne odpytywanie i restart serwera są oddzielne. Powtórzyć przy aktywnym transferze oraz niedostępnym ADB. |
| [updates](https://github.com/odyn1982/ADB-MONITOR/blob/a43325c7ecfc513395e9b38cdbcc166f60d8ed09/src/09-Commands.ps1#L96) | [Check-GitHubUpdates](https://github.com/odyn1982/ADB-MONITOR/blob/a43325c7ecfc513395e9b38cdbcc166f60d8ed09/src/14-Updates.ps1#L69-L70) | — | Osobno sprawdzenie wydania i edycja źródła. Sprawdzić weryfikację paczki i powrót po błędzie, TECH-007/009. |
| [repo](https://github.com/odyn1982/ADB-MONITOR/blob/a43325c7ecfc513395e9b38cdbcc166f60d8ed09/src/09-Commands.ps1#L97) | [Edit-GitHubRepo](https://github.com/odyn1982/ADB-MONITOR/blob/a43325c7ecfc513395e9b38cdbcc166f60d8ed09/src/14-Updates.ps1#L2-L20) | — | Osobno sprawdzenie wydania i edycja źródła. Sprawdzić weryfikację paczki i powrót po błędzie, TECH-007/009. |
| [panel](https://github.com/odyn1982/ADB-MONITOR/blob/a43325c7ecfc513395e9b38cdbcc166f60d8ed09/src/09-Commands.ps1#L98) | [Show-Panel](https://github.com/odyn1982/ADB-MONITOR/blob/a43325c7ecfc513395e9b38cdbcc166f60d8ed09/src/09-Panel.ps1#L263-L271) | — | Otwieranie panelu i dialogu ustawień. Warunki rodziców i skutki anulowania, UI-FUNC-005/008. |
| [settings](https://github.com/odyn1982/ADB-MONITOR/blob/a43325c7ecfc513395e9b38cdbcc166f60d8ed09/src/09-Commands.ps1#L99) | [Show-SettingsDialog](https://github.com/odyn1982/ADB-MONITOR/blob/a43325c7ecfc513395e9b38cdbcc166f60d8ed09/src/09-Settings.ps1#L218-L223) | — | Otwieranie panelu i dialogu ustawień. Warunki rodziców i skutki anulowania, UI-FUNC-005/008. |
| [exit](https://github.com/odyn1982/ADB-MONITOR/blob/a43325c7ecfc513395e9b38cdbcc166f60d8ed09/src/09-Commands.ps1#L100) | [Request-AppExit](https://github.com/odyn1982/ADB-MONITOR/blob/a43325c7ecfc513395e9b38cdbcc166f60d8ed09/src/24-Jobs.ps1#L348-L368) | — | Osobna droga żądania wyjścia. Sprawdzić kończenie sesji z logiem oraz oczekującym wynikiem, TECH-005/006. |
| [langpl](https://github.com/odyn1982/ADB-MONITOR/blob/a43325c7ecfc513395e9b38cdbcc166f60d8ed09/src/09-Commands.ps1#L101) | [Set-AppLanguage](https://github.com/odyn1982/ADB-MONITOR/blob/a43325c7ecfc513395e9b38cdbcc166f60d8ed09/src/09-Commands.ps1#L277-L284) | — | Zadane PL albo EN. Sprawdzić po błędzie baterii, UI-FUNC-003. |
| [langen](https://github.com/odyn1982/ADB-MONITOR/blob/a43325c7ecfc513395e9b38cdbcc166f60d8ed09/src/09-Commands.ps1#L102) | [Set-AppLanguage](https://github.com/odyn1982/ADB-MONITOR/blob/a43325c7ecfc513395e9b38cdbcc166f60d8ed09/src/09-Commands.ps1#L277-L284) | — | Zadane PL albo EN. Sprawdzić po błędzie baterii, UI-FUNC-003. |
| [autostart](https://github.com/odyn1982/ADB-MONITOR/blob/a43325c7ecfc513395e9b38cdbcc166f60d8ed09/src/09-Commands.ps1#L103) | [Set-WindowsAutostart](https://github.com/odyn1982/ADB-MONITOR/blob/a43325c7ecfc513395e9b38cdbcc166f60d8ed09/src/03-Core.ps1#L158-L176) | — | Przełączniki używają bieżącego stanu. Sprawdzić faktyczny skrót i przejście na powiadomienia awaryjne, PROD-006. |
| [toasts](https://github.com/odyn1982/ADB-MONITOR/blob/a43325c7ecfc513395e9b38cdbcc166f60d8ed09/src/09-Commands.ps1#L104) | [Set-UseToasts](https://github.com/odyn1982/ADB-MONITOR/blob/a43325c7ecfc513395e9b38cdbcc166f60d8ed09/src/09-Commands.ps1#L232-L236) | — | Przełączniki używają bieżącego stanu. Sprawdzić faktyczny skrót i przejście na powiadomienia awaryjne, PROD-006. |
| [pathadb](https://github.com/odyn1982/ADB-MONITOR/blob/a43325c7ecfc513395e9b38cdbcc166f60d8ed09/src/09-Commands.ps1#L105) | [Select-AdbExecutable](https://github.com/odyn1982/ADB-MONITOR/blob/a43325c7ecfc513395e9b38cdbcc166f60d8ed09/src/25-Status.ps1#L67-L77) | — | Oddzielne selektory narzędzi. W ustawieniach sprawdzić skutki wybrania i anulowania, UI-FUNC-008. |
| [pathscrcpy](https://github.com/odyn1982/ADB-MONITOR/blob/a43325c7ecfc513395e9b38cdbcc166f60d8ed09/src/09-Commands.ps1#L106) | [Select-ToolByUser](https://github.com/odyn1982/ADB-MONITOR/blob/a43325c7ecfc513395e9b38cdbcc166f60d8ed09/src/09-Commands.ps1#L267-L276) | — | Oddzielne selektory narzędzi. W ustawieniach sprawdzić skutki wybrania i anulowania, UI-FUNC-008. |
| [pathffmpeg](https://github.com/odyn1982/ADB-MONITOR/blob/a43325c7ecfc513395e9b38cdbcc166f60d8ed09/src/09-Commands.ps1#L107) | [Select-ToolByUser](https://github.com/odyn1982/ADB-MONITOR/blob/a43325c7ecfc513395e9b38cdbcc166f60d8ed09/src/09-Commands.ps1#L267-L276) | — | Oddzielne selektory narzędzi. W ustawieniach sprawdzić skutki wybrania i anulowania, UI-FUNC-008. |
| [pathgnir](https://github.com/odyn1982/ADB-MONITOR/blob/a43325c7ecfc513395e9b38cdbcc166f60d8ed09/src/09-Commands.ps1#L108) | [Select-ToolByUser](https://github.com/odyn1982/ADB-MONITOR/blob/a43325c7ecfc513395e9b38cdbcc166f60d8ed09/src/09-Commands.ps1#L267-L276) | — | Oddzielne selektory narzędzi. W ustawieniach sprawdzić skutki wybrania i anulowania, UI-FUNC-008. |
| [pathaapt2](https://github.com/odyn1982/ADB-MONITOR/blob/a43325c7ecfc513395e9b38cdbcc166f60d8ed09/src/09-Commands.ps1#L109) | [Select-ToolByUser](https://github.com/odyn1982/ADB-MONITOR/blob/a43325c7ecfc513395e9b38cdbcc166f60d8ed09/src/09-Commands.ps1#L267-L276) | — | Oddzielne selektory narzędzi. W ustawieniach sprawdzić skutki wybrania i anulowania, UI-FUNC-008. |
| [pathbundle](https://github.com/odyn1982/ADB-MONITOR/blob/a43325c7ecfc513395e9b38cdbcc166f60d8ed09/src/09-Commands.ps1#L110) | [Select-ToolByUser](https://github.com/odyn1982/ADB-MONITOR/blob/a43325c7ecfc513395e9b38cdbcc166f60d8ed09/src/09-Commands.ps1#L267-L276) | — | Oddzielne selektory narzędzi. W ustawieniach sprawdzić skutki wybrania i anulowania, UI-FUNC-008. |
| [toolsdir](https://github.com/odyn1982/ADB-MONITOR/blob/a43325c7ecfc513395e9b38cdbcc166f60d8ed09/src/09-Commands.ps1#L111) | [Open-ToolsFolder](https://github.com/odyn1982/ADB-MONITOR/blob/a43325c7ecfc513395e9b38cdbcc166f60d8ed09/src/13-DeviceTools.ps1#L152-L165) | — | Otwieranie katalogu. Sprawdzić po usunięciu nośnika w trybie przenośnym. |
| [traymirror](https://github.com/odyn1982/ADB-MONITOR/blob/a43325c7ecfc513395e9b38cdbcc166f60d8ed09/src/09-Commands.ps1#L114) | [Start-ScrcpyProfile](https://github.com/odyn1982/ADB-MONITOR/blob/a43325c7ecfc513395e9b38cdbcc166f60d8ed09/src/21-Scrcpy.ps1#L48-L62) | CanScrcpy, alias mirror | Wywołanie profilu domyślnego, wyłączenia ekranu, Wi-Fi lub nagrania według ID. Sprawdzić zamknięcie i zniknięcie celu, TECH-013. |
| [trayshot](https://github.com/odyn1982/ADB-MONITOR/blob/a43325c7ecfc513395e9b38cdbcc166f60d8ed09/src/09-Commands.ps1#L115) | [Take-Screenshot](https://github.com/odyn1982/ADB-MONITOR/blob/a43325c7ecfc513395e9b38cdbcc166f60d8ed09/src/13-DeviceTools.ps1#L42-L59) | alias screenshot | Przechwycenie i zapis do katalogu wyników. Zweryfikować cel i brak zapisu w innej lokalizacji, PROD-005. |
| [trayrecord](https://github.com/odyn1982/ADB-MONITOR/blob/a43325c7ecfc513395e9b38cdbcc166f60d8ed09/src/09-Commands.ps1#L116) | [Toggle-ScreenRecord](https://github.com/odyn1982/ADB-MONITOR/blob/a43325c7ecfc513395e9b38cdbcc166f60d8ed09/src/11-Files.ps1#L149-L169) | CanScreenRecord, alias record | Start albo zatrzymanie według uchwytu. Sprawdzić własność zakończonego procesu, PROD-004. |
| [traysend](https://github.com/odyn1982/ADB-MONITOR/blob/a43325c7ecfc513395e9b38cdbcc166f60d8ed09/src/09-Commands.ps1#L117) | [Select-AndSendFiles](https://github.com/odyn1982/ADB-MONITOR/blob/a43325c7ecfc513395e9b38cdbcc166f60d8ed09/src/17-Install.ps1#L404-L409) | alias push | Wybór lub upuszczenie trafia do kolejki. Anulowanie wymaga ochrony wcześniejszego pliku, TECH-002. |
| [limit0](https://github.com/odyn1982/ADB-MONITOR/blob/a43325c7ecfc513395e9b38cdbcc166f60d8ed09/src/09-Commands.ps1#L120) | [Set-ChargeLimit](https://github.com/odyn1982/ADB-MONITOR/blob/a43325c7ecfc513395e9b38cdbcc166f60d8ed09/src/09-Commands.ps1#L179-L189) | — | Argument z ID oznacza wyłączenie lub próg procentowy. Sprawdzić każdy próg z aktywnym odzyskiwaniem, UI-FUNC-005, TECH-012. |
| [limit75](https://github.com/odyn1982/ADB-MONITOR/blob/a43325c7ecfc513395e9b38cdbcc166f60d8ed09/src/09-Commands.ps1#L120) | [Set-ChargeLimit](https://github.com/odyn1982/ADB-MONITOR/blob/a43325c7ecfc513395e9b38cdbcc166f60d8ed09/src/09-Commands.ps1#L179-L189) | — | Argument z ID oznacza wyłączenie lub próg procentowy. Sprawdzić każdy próg z aktywnym odzyskiwaniem, UI-FUNC-005, TECH-012. |
| [limit80](https://github.com/odyn1982/ADB-MONITOR/blob/a43325c7ecfc513395e9b38cdbcc166f60d8ed09/src/09-Commands.ps1#L120) | [Set-ChargeLimit](https://github.com/odyn1982/ADB-MONITOR/blob/a43325c7ecfc513395e9b38cdbcc166f60d8ed09/src/09-Commands.ps1#L179-L189) | — | Argument z ID oznacza wyłączenie lub próg procentowy. Sprawdzić każdy próg z aktywnym odzyskiwaniem, UI-FUNC-005, TECH-012. |
| [limit85](https://github.com/odyn1982/ADB-MONITOR/blob/a43325c7ecfc513395e9b38cdbcc166f60d8ed09/src/09-Commands.ps1#L120) | [Set-ChargeLimit](https://github.com/odyn1982/ADB-MONITOR/blob/a43325c7ecfc513395e9b38cdbcc166f60d8ed09/src/09-Commands.ps1#L179-L189) | — | Argument z ID oznacza wyłączenie lub próg procentowy. Sprawdzić każdy próg z aktywnym odzyskiwaniem, UI-FUNC-005, TECH-012. |
| [limit90](https://github.com/odyn1982/ADB-MONITOR/blob/a43325c7ecfc513395e9b38cdbcc166f60d8ed09/src/09-Commands.ps1#L120) | [Set-ChargeLimit](https://github.com/odyn1982/ADB-MONITOR/blob/a43325c7ecfc513395e9b38cdbcc166f60d8ed09/src/09-Commands.ps1#L179-L189) | — | Argument z ID oznacza wyłączenie lub próg procentowy. Sprawdzić każdy próg z aktywnym odzyskiwaniem, UI-FUNC-005, TECH-012. |
| [limit95](https://github.com/odyn1982/ADB-MONITOR/blob/a43325c7ecfc513395e9b38cdbcc166f60d8ed09/src/09-Commands.ps1#L120) | [Set-ChargeLimit](https://github.com/odyn1982/ADB-MONITOR/blob/a43325c7ecfc513395e9b38cdbcc166f60d8ed09/src/09-Commands.ps1#L179-L189) | — | Argument z ID oznacza wyłączenie lub próg procentowy. Sprawdzić każdy próg z aktywnym odzyskiwaniem, UI-FUNC-005, TECH-012. |

### 7.4. Przypadki brzegowe i treść odpowiedzi

Poniższa tabela łączy warunki z rozdziałów 3, 5 i 6 z wymaganiem odpowiedzi na trzy pytania o zdarzenie, skutek i następny krok. Ostatnia kolumna opisuje **oczekiwany** zakres komunikatu lub testu po poprawce. Podstawy szczegółowe zawierają odpowiednie karty i odsyłacze.

| Warunek | Co wiadomo o bieżącej obsłudze | Co użytkownik powinien móc ustalić |
|---|---|---|
| Brak ADB, niezgodna wersja, brak dodatku | [src/25-Status.ps1 67-75](https://github.com/odyn1982/ADB-MONITOR/blob/a43325c7ecfc513395e9b38cdbcc166f60d8ed09/src/25-Status.ps1#L67-L75) · [src/09-Panel.ps1 15-18](https://github.com/odyn1982/ADB-MONITOR/blob/a43325c7ecfc513395e9b38cdbcc166f60d8ed09/src/09-Panel.ps1#L15-L18) · [src/16-ExternalTools.ps1 150-192](https://github.com/odyn1982/ADB-MONITOR/blob/a43325c7ecfc513395e9b38cdbcc166f60d8ed09/src/16-ExternalTools.ps1#L150-L192) · [src/21-Scrcpy.ps1 65-104](https://github.com/odyn1982/ADB-MONITOR/blob/a43325c7ecfc513395e9b38cdbcc166f60d8ed09/src/21-Scrcpy.ps1#L65-L104) Można wskazać ADB, odczytać stan narzędzi, część trybów scrcpy ma progi. Wersja nieznana nie dowodzi zgodności. | Którego pliku lub funkcji brakuje, które inne działania pozostają dostępne, jak wskazać działającą kopię i ponowić próbę. |
| Unauthorized, offline i brak uprawnień | [src/05-Transport.ps1 17-40](https://github.com/odyn1982/ADB-MONITOR/blob/a43325c7ecfc513395e9b38cdbcc166f60d8ed09/src/05-Transport.ps1#L17-L40) · [src/25-Status.ps1 255-309](https://github.com/odyn1982/ADB-MONITOR/blob/a43325c7ecfc513395e9b38cdbcc166f60d8ed09/src/25-Status.ps1#L255-L309) · [src/09-Panel.ps1 187-204](https://github.com/odyn1982/ADB-MONITOR/blob/a43325c7ecfc513395e9b38cdbcc166f60d8ed09/src/09-Panel.ps1#L187-L204) Osobne stany i wskazówki. Gotowe urządzenie może zdominować zbiorczy wynik. | Rozróżnić autoryzację na konkretnym ekranie telefonu, ponowne połączenie i odmowę jednej funkcji. Nie proponować automatycznego restartu serwera podczas transferu. |
| Dwa identyczne modele, zanik Wi-Fi lub USB | UI-FUNC-001, TECH-001/002, PROD-001/003. Zmiana transportu, zmiana celu i zakończenie zadania są odrębnymi zdarzeniami. | Wskazać serial i ostatni potwierdzony etap. Połączyć ten sam telefon, sprawdzić wynik, ponowić tylko brakujące kroki. |
| Brak root, Shizuku lub Porter i odmowa systemu | [src/08-Capabilities.ps1 102-117](https://github.com/odyn1982/ADB-MONITOR/blob/a43325c7ecfc513395e9b38cdbcc166f60d8ed09/src/08-Capabilities.ps1#L102-L117) · [src/07-Bridge.ps1 84-131](https://github.com/odyn1982/ADB-MONITOR/blob/a43325c7ecfc513395e9b38cdbcc166f60d8ed09/src/07-Bridge.ps1#L84-L131) · [src/07-Bridge.ps1 190-260](https://github.com/odyn1982/ADB-MONITOR/blob/a43325c7ecfc513395e9b38cdbcc166f60d8ed09/src/07-Bridge.ps1#L190-L260) · [src/19-PhoneSettings.ps1 216-228](https://github.com/odyn1982/ADB-MONITOR/blob/a43325c7ecfc513395e9b38cdbcc166f60d8ed09/src/19-PhoneSettings.ps1#L216-L228) Dostępność częściowo zależy od rozpoznanych możliwości. Obecność pakietu i aktywność usługi sprawdzane oddzielnie. | Nazwać brakującą usługę i pominiętą operację. Przed ponowieniem sprawdzić zgodność i stan usługi. Przy częściowej zmianie podać zakres. |
| Uszkodzona konfiguracja, odzyskiwanie i brak miejsca | [src/03-Core.ps1 14-80](https://github.com/odyn1982/ADB-MONITOR/blob/a43325c7ecfc513395e9b38cdbcc166f60d8ed09/src/03-Core.ps1#L14-L80) · [src/03-Core.ps1 115-136](https://github.com/odyn1982/ADB-MONITOR/blob/a43325c7ecfc513395e9b38cdbcc166f60d8ed09/src/03-Core.ps1#L115-L136) · [src/06-Battery.ps1 270-308](https://github.com/odyn1982/ADB-MONITOR/blob/a43325c7ecfc513395e9b38cdbcc166f60d8ed09/src/06-Battery.ps1#L270-L308) Przewidziano ostrzeżenia i próbę zachowania uszkodzonej konfiguracji. Nie każda ścieżka rozstrzyga konflikt. PROD-002/005. | Rozróżnić dane w pamięci i na dysku. Podać faktyczny katalog, brak potwierdzenia zapisu i drogę do bezpiecznej ponownej próby. Nie usuwać jedynej kopii. |
| Spacje, polskie znaki i ścieżki | [src/02-Common.ps1 81-131](https://github.com/odyn1982/ADB-MONITOR/blob/a43325c7ecfc513395e9b38cdbcc166f60d8ed09/src/02-Common.ps1#L81-L131) · [src/11-Files.ps1 70-106](https://github.com/odyn1982/ADB-MONITOR/blob/a43325c7ecfc513395e9b38cdbcc166f60d8ed09/src/11-Files.ps1#L70-L106) Cytowanie argumentu Windows, tekst powłoki telefonu i nazwa usługi podlegają różnym regułom. P21 potwierdza ograniczenie mDNS. | Osobno przejść plik `Zażółć gęślą 1.apk`, Unicode w katalogu narzędzia, tekst schowka i nazwę usługi. Cel i liczba argumentów muszą się zgadzać. |
| GitHub API niedostępne, błąd aktualizacji | [src/14-Updates.ps1 38-102](https://github.com/odyn1982/ADB-MONITOR/blob/a43325c7ecfc513395e9b38cdbcc166f60d8ed09/src/14-Updates.ps1#L38-L102) · [src/14-Updates.ps1 284-305](https://github.com/odyn1982/ADB-MONITOR/blob/a43325c7ecfc513395e9b38cdbcc166f60d8ed09/src/14-Updates.ps1#L284-L305) Sprawdzenie ręczne ma ścieżkę powrotu do strony, automatyczne odkłada próbę. TECH-007/009 opisują wymianę po pobraniu. | Odróżnić brak informacji od braku nowej wersji. Po awarii wskazać, która wersja rzeczywiście działa i czy można ponowić pobranie. |
| Koniec pracy podczas zadania | [src/26-Lifecycle.ps1 13-41](https://github.com/odyn1982/ADB-MONITOR/blob/a43325c7ecfc513395e9b38cdbcc166f60d8ed09/src/26-Lifecycle.ps1#L13-L41) · [src/24-Jobs.ps1 401-423](https://github.com/odyn1982/ADB-MONITOR/blob/a43325c7ecfc513395e9b38cdbcc166f60d8ed09/src/24-Jobs.ps1#L401-L423) Różne ścieżki dla uśpienia, zamknięcia i wylogowania. TECH-005/006/011/013, UI-FUNC-002. | Wyjaśnić, co zatrzymano, czego nie udało się potwierdzić i jak sprawdzić pozostawiony plik, proces lub zasilanie po powrocie. |

<a id="plan"></a>

## 8. Quick Wins

Kolejność poniżej uwzględnia mały nakład. Pełne zabezpieczenie plików i migracji ma pierwszeństwo wydawnicze nawet jeśli wymaga więcej pracy. Zależności i testy opisano przy poszczególnych ID.

| Kolejność | Zmiana | Korzyść | Nakład | Ryzyko | Powiązane ID |
|---|---|---|---|---|---|
| 1 | Wyłączyć domniemanie tożsamości na podstawie modelu. Zmienić odpowiedni test Review | Ochrona drugiego telefonu przy podłączaniu kabla | S | Średnie | TECH-001 |
| 2 | Uzależnić dostęp do grupy Bateria także od możliwości wznowienia | Powrót z odcięcia gniazdka po utracie ADB | XS | Niskie | UI-FUNC-005 |
| 3 | Odrzucać niepełne sekcje wykazu pakietów przed dopuszczeniem modyfikacji | Mniej błędnych decyzji w menedżerze | S | Średnie | TECH-004 |
| 4 | Po zabezpieczeniu wyboru dodać pytanie z celem przed zbiorczym czyszczeniem cache | Ochrona przed przypadkową akcją | XS | Niskie | PROD-007 |
| 5 | Utrzymać wynik APK w stanie oczekiwania do odpowiedzi lub jawnej informacji o jej braku | Użytkownik wie, czego jeszcze nie sprawdzono | S | Średnie | UI-FUNC-004 |
| 6 | Czyścić stary pomiar po błędzie, odtwarzać opis przy zmianie języka | Spójne dane baterii w trzech miejscach | S | Niskie | UI-FUNC-003 |
| 7 | Przekazać wybrany zakres również dla pakietu | Zgodny i mniejszy eksport logu | S | Niskie | UI-FUNC-006 |
| 8 | Zapisać kontekst celu w historii operacji na telefonie | Wynik można przypisać po przełączeniu na drugi telefon | S | Niskie | PROD-001 |
| 9 | Rozliczać odpowiedź zatrzymania gnirehtet i usuwania reguły | Odróżnienie odmowy od sukcesu | S | Niskie | UI-FUNC-007 |
| 10 | Rozpoznać usługę mDNS z odstępem w nazwie, dodać przypadki parsera | Mniej ręcznego przepisywania adresów | XS | Niskie | UI-FUNC-009 |

## 9. Plan rozwoju dla jednej osoby

Szacunki w dniach roboczych skoncentrowanej pracy, razem z testami. Nie obejmują oczekiwania na dostęp do sprzętu lub certyfikatu. To przedziały planistyczne, które warto uściślić po pierwszym wydaniu. Małe zmiany z rozdziału 8 są już wliczone. Każdy etap podzielić na niezależnie odwracalne zmiany. Uruchamiać generowanie plików, kontrolę zgodności, Pester oraz scenariusze PL i EN dla każdej paczki.

### Etap 1 — stabilizacja i bezpieczeństwo · 25–40 dni

**Pierwsze 10–16 dni.** Najpierw utrwalić cztery przypadki krytyczne jako próby regresji. Wdrożyć wspólne zatwierdzenie celu i wyłączyć zgadywanie po modelu (UI-FUNC-001, TECH-001). Wyodrębnić pliki robocze i bezpieczne zachowanie przy kolizji (TECH-002). Wspólnie obsłużyć migrację obu wariantów ustawień, a przy konflikcie zachować obie kopie (PROD-002). Przywrócić dostęp do wznowienia i dodać potwierdzenie cache (UI-FUNC-005, PROD-007). Taki zakres nadaje się na osobną poprawkę 3.0.x.

**Dalszy zakres.** Zabezpieczyć ponowną instalację i aktualizację po uporządkowaniu migracji. Ustalić zasady uwierzytelniania paczki przed zmianą skrótów i potwierdzania startu (TECH-007/008/009, PROD-006). Ograniczyć zatrzymanie nagrania do własnego procesu (PROD-004). Zacząć TECH-014 od testów krytycznych.

**Zależności i ryzyka.** Wymagana decyzja o postępowaniu z niepodpisanym wydaniem, katalogami i odmiennymi zapisami odzyskiwania. Ryzyko dodatkowego wyboru urządzenia oraz niezgodności z poprzednim instalatorem. Nie włączać cichego zastępowania przy braku możliwości sprawdzenia celu.

**Kryterium zakończenia i efekt.** Dwa telefony o tej samej nazwie, spóźniona odpowiedź i anulowany transfer nie powodują żadnego zapisu na innym celu ani usunięcia wcześniejszego pliku. Zestaw konfliktów migracji zachowuje wszystkie wpisy. W VM każda wywołana awaria w trakcie wymiany pozostawia działającą starą albo kompletną nową wersję. Wznowienie przez atrapę gniazdka jest osiągalne bez telefonu. Przerwanie nagrania nie kończy obcej sesji.

### Etap 2 — niezawodność i szybkość działania · 24–38 dni

**Zakres i kolejność.** Wprowadzić wspólny wynik przerwania i odzyskanie dostępności po wznowieniu (TECH-003/011, UI-FUNC-002). Zablokować ponowne efekty po końcu sesji i potwierdzać odtworzenie zasilania (TECH-005/012). Połączyć rozpoznawanie wyników z kontekstem zadania (PROD-001). Następnie dopracować odczyty pakietów, werdykt APK i obsługę dużej listy (TECH-004/010, UI-FUNC-004). Ograniczyć koszt długiego logu (TECH-006). Naprawić odczyty i operacje codzienne (UI-FUNC-003/006/007/008/009, PROD-003/005).

**Zależności i ryzyka.** Potrzebny ustalony serial, generacja i właściciel wyniku z etapu 1 oraz zmieniona atrapa odmowy zajętego klucza. Zachować rozróżnienie między przerwaniem przed wysłaniem i nieznanym skutkiem po wysłaniu. Inaczej mechanizm ponawiania może dwukrotnie wykonać zapis.

**Kryterium zakończenia i efekt.** Wszystkie 11 testów dołączonych do audytu po dostosowaniu do publicznych funkcji przechodzi bez osłabiania warunków. Przejść P17–P21 z nowymi oczekiwaniami. Udokumentować wyniki pomiarów z 3.6 dla 500 pakietów, długiego logu i wznowień. Dla każdej operacji na urządzeniu historia wskazuje cel, stan i możliwość ponowienia. Żadna aktywna kontrolka nie czeka na porzuconą odpowiedź.

### Etap 3 — refaktoryzacja architektury · 12–20 dni

**Zakres.** Wydzielać stopniowo kontrolę celu, własność procesu, trwały zapis oraz odbiór wyniku według 3.3. Rozszerzyć wspólną obsługę zakończenia na zewnętrzne programy, z ograniczeniem buforów i jawnie zdefiniowanymi wyjątkami dla procesów niezależnych (TECH-013). Usunąć zbędne powielenia po pomiarach (TECH-015). Uzupełnić TECH-014 o wykonanie przez prawdziwe kontrolki, migrację i ciągły test wydania na VM. Utrzymać testy z TECH-003/005/006/010 i PROD-001.

**Zależności i ryzyka.** Najpierw zapisać istniejące zachowanie testami. Migrować po jednym przepływie. Zachować ładowanie plików według kolejności i jednoplikowy wynik scalania. Ryzyko utraty zdarzenia przy przenoszeniu między zakresem skryptu i runspace oraz niezamierzonego zamknięcia legalnie niezależnego narzędzia.

**Kryterium zakończenia i efekt.** Kontrolowany proces zwraca dokładnie jeden wynik także przy przerwaniu i błędzie zamknięcia. Próba ośmiogodzinna mieści się w przyjętych limitach zasobów. Spóźnione odpowiedzi w każdym porządku przechodzą jeden test aktualności. Obie wersje językowe przechodzą instalację, pierwsze uruchomienie, aktualizację i powrót. Mniej problemów wymagających restartu aplikacji.

### Etap 4 — rozwój strategiczny · 5–10 dni na ocenę i pilotaż

**Zakres.** Zmierzyć liczbę ponownych wyborów przy pracy z dwoma urządzeniami. Dopiero przy potwierdzonym zapotrzebowaniu dodać opcjonalne zapamiętanie jednoznacznego urządzenia z możliwością wycofania (PROD-008). Automatyzować bezpieczne odczyty. Utrzymać ręczne zatwierdzanie nowych celów i operacji nieodwracalnych. Koszt i korzyść migracji technologicznej oceniać dla pojedynczej zmierzonej funkcji z TECH-010/013.

**Zależności i ryzyka.** Wymagana stabilna identyfikacja z TECH-001 i UI-FUNC-001. Ryzyka obejmują stary adres sieciowy, ujawnienie identyfikatora oraz wzrost kosztu utrzymania. Do pilotażu użyć lokalnego zestawienia prób bez zbierania danych telefonów na serwerze.

**Kryterium zakończenia i efekt.** W 20 ponownych startach z dwoma urządzeniami zero błędnych automatycznych wyborów. Brak przypiętego celu zawsze blokuje zapis. Przy poprawnej identyfikacji użytkownik wykonuje co najmniej o jeden wybór mniej. Jeżeli nie da się spełnić obu warunków, zachować dotychczasowe ręczne wskazywanie. Większą migrację rozważać wyłącznie po pomiarze efektów etapu 3.

## 10. Rekomendacja końcowa

1. **Czy aplikacja nadaje się do codziennego użytku?** Warunkowo tak, do nadzorowanych odczytów i prostych operacji na jednym telefonie. Pracę wielourządzeniową oraz automatyczne odcinanie zasilania odłożyłbym do zamknięcia przypadków krytycznych.
2. **Czy jest wystarczająco bezpieczna i stabilna?** Nie w pełnym zakresie oferowanych działań. Wybór celu, anulowanie kopiowania i konflikt migracji mogą mieć poważne skutki. Na sprzęcie nie oceniono częstości występowania.
3. **Czy architektura pozwala na rozwój?** Tak. Podział źródeł i rejestr poleceń pozwalają przenosić odpowiedzialności małymi krokami. Najważniejsze jest ujednolicenie warunków rozpoczęcia i zakończenia operacji.
4. **Czy można niezawodnie utrzymać tę liczbę funkcji?** Warunkowo. Jedna osoba potrzebuje wspólnej obsługi operacji i małego zestawu powtarzalnych scenariuszy przekrojowych. Do tego czasu zamroziłbym poszerzanie zakresu.
5. **Czy interfejs pokazuje rzeczywisty stan?** Nie zawsze. P02, P04, P17, P18 i P19 dokumentują rozbieżności celu, pomiaru, dostępności, języka i zakresu eksportu.
6. **Czy pozostać przy PowerShell i WinForms?** Tak. Najpilniejsze problemy wynikają z warunków i kolejności działań. Pełna migracja oznaczałaby ponowną weryfikację integracji z Windowsem, instalatora, lokalizacji i 100 poleceń. Brakuje dowodu, że ten koszt jest uzasadniony.
7. **Które trzy zmiany dadzą największą poprawę?** Wiążące zatwierdzenie celu przed poleceniem, izolacja pliku roboczego transferu oraz weryfikowalna migracja stanu ładowania z dostępnym wznowieniem.
8. **Czego teraz nie wdrażać?** Kolejnych automatycznych działań na telefonach, nowych integracji gniazdek, równoległych operacji masowych i pełnego portu technologicznego.
9. **Jaki powinien być następny etap?** Małe wydanie stabilizacyjne 3.0.x z testami wymuszającymi wyścigi i konflikty danych. Obowiązkowo sprawdzić upgrade i powrót w odizolowanym Windows.
10. **Co zachować?** Katalog src i generowanie dystrybucji, menu oparte na ID, kontrolę krytycznych pakietów, potwierdzenia z odmową domyślną, zapis przed odcięciem, podgląd diagnostyki oraz testy PL/EN na Windows.

**Pierwsza zmiana dla właściciela projektu.** Dodaj test z telefonami AAA i BBB. Po wskazaniu BBB, zanim nadejdzie odpowiedź ADB, żadne nowe polecenie telefonu nie może użyć AAA. Zablokuj w tym czasie pobieranie celu i przyjęcie nowych operacji. Po potwierdzeniu BBB sprawdź ten sam przypadek z dwoma identycznymi modelami, także przez skrót zasobnika i upuszczenie pliku.

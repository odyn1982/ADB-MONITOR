# ADB Monitor 2.7.0 • raport audytowy

**16 grudnia 2026 · Windows · decyzja przed kolejnym wydaniem**

Repozytorium [odyn1982/ADB-MONITOR](https://github.com/odyn1982/ADB-MONITOR/tree/eff3d8be659312f8bdc5935fc9170e030d2ee97e) · gałąź `main` · [eff3d8be659312f8bdc5935fc9170e030d2ee97e](https://github.com/odyn1982/ADB-MONITOR/commit/eff3d8be659312f8bdc5935fc9170e030d2ee97e) · [zakres audytu](https://github.com/odyn1982/ADB-MONITOR/blob/eff3d8be659312f8bdc5935fc9170e030d2ee97e/docs/AUDIT_PROMPT.md).

**25 ustaleń** · 6 krytycznych · 16 ważnych · 3 usprawnienia · **5,06/10**

| Gdzie szukać | Zakres |
|---|---|
| §1–3 | Decyzja, dowody, karta 18 ocen i architektura |
| §4–6 | Rejestr, szczegółowe karty ustaleń, poprawki i testy Pester |
| §7 | Funkcje, 20 przepływów i 5 diagramów porównawczych |
| §8–9 | Widoki PL/EN, drzewo menu, 6 makiet, system wizualny i wybór technologii |
| §10–11 | Plan pomiarów, testy, najbliższe poprawki i harmonogram |

## 1. Decyzja dla właściciela produktu

**Wstrzymałbym rekomendowanie wersji 2.7.0 do nienadzorowanej pracy, obsługi wielu telefonów oraz zadań, w których liczy się zachowanie jedynej kopii danych.** Monitorowanie jednego urządzenia i odczyty informacyjne mają wartość już teraz. Przed kolejnym wydaniem trzeba zapewnić, że polecenie trafi do wskazanego celu, użytkownik pozna jego rzeczywisty wynik, a błąd zapisu nie zniszczy danych.

Najpilniejsza zmiana to poprawa trzech konwersji kolekcji w Windows PowerShell 5.1. Błąd występuje także na pustej kolejce. Sam proces ADB może wykonać pierwszy krok, podczas gdy program nie odbiera wyniku. **Nie należy automatycznie powtarzać takiego polecenia.** Trzeba najpierw ustalić stan po stronie telefonu.

Drugi warunek wydania dotyczy celu operacji. Po odłączeniu ręcznie wskazanego A i pozostawieniu B test zwrócił aktywne B oraz napis „PhoneA 90%”. Przy dwóch połączeniach USB wybranie B nie zmienia celu starej ścieżki włączenia Wi-Fi. Wersja poprawkowa powinna wprowadzić jeden model wyboru urządzenia i użytkownika Androida dla całej aplikacji.

Trzeci warunek to odzyskiwanie danych. Przy niedostępnym katalogu docelowym aktualny kod kasuje surowy logcat. Odrębnie, log jednej aplikacji zapisuje nazwę typu .NET zamiast zdarzeń. Oba przypadki odtworzyłem bez telefonu.

**Co zachować.** Ikona w zasobniku sprawdza się jako punkt dostępu do stanu. Warto utrzymać wykrywanie możliwości telefonu, lokalizację, przenośną instalację, ochronę ważnych pakietów, kontrolę spójności wydania i modularność opcjonalnych narzędzi. Największy zwrot przyniesie uporządkowanie istniejących przepływów w WinForms.

### Zakres i wiarygodność

- Przegląd kodu, obu instrukcji, historii zmian, instalatora, deinstalatora, narzędzi kompilacji, CI, testów i paczki. Numery linii odnoszą się do jednego SHA. Nie zakładam, że znane pliki stanowią pełny spis wszystkich obiektów Git.
- Źródła i eksperymenty w oddzielnym katalogu. Bez zmian w repozytorium, uruchamiania pełnego monitora, instalowania aplikacji, modyfikowania telefonu, parowania, normalnego ruchu ADB ani żądań do gniazdek. Dane telefonu, procesów i plików wejściowych były syntetyczne. Testy Pester korzystały z katalogu tymczasowego. Wyłączyłem nieużywaną wtyczkę TestRegistry ze względu na ograniczenia dostępu do rejestru. RemoteSigned dotyczyło tylko procesu testowego.
- **Potwierdzone testem** oznacza odtworzenie w opisanym środowisku. **Potwierdzone w kodzie** odnosi się do mechanizmu. Potencjalny skutek w środowisku użytkownika nie jest informacją o rzeczywistym incydencie. **Prawdopodobne** wymaga pomiaru lub sprzętu. **Hipoteza projektowa** wymaga badania użytkowników. **Niezweryfikowane** pozostają rzeczywista praca telefonu, sieci, aktualizatora, OTA, wielogodzinne obciążenie oraz część dostępności i DPI.
- Nie wykonywałem aktywnych prób przeciwko urządzeniom ani usługom. Wyniki dotyczą jakości projektu i defensywnych kontroli. Nie stanowią certyfikacji bezpieczeństwa.
- Pakiet dowodowy zawiera [testy regresji](Audit.Tests.ps1.txt), [wariant eksperymentalny](Candidate.Tests.ps1.txt), [skrypt widoków](ui.ps1) i sześć ilustracji PNG. W archiwum pliki są obok raportu. Do ponownego wykonania prób umieścić źródła z podanego SHA w podfolderze `src`. W ZIP z raportem nie ma kodu całej aplikacji ani modułów zewnętrznych. Skrypty widoków uruchamiać jedynie z tą rewizją, ponieważ odtwarzają wybrane zakresy linii.

### Wyniki pomiarów i testów

| Próba | Wynik | Co z niego wynika |
|---|---|---|
| Windows PowerShell 5.1.19041.6456, Pester 5.7.1, [tests/AdbMonitor.Tests.ps1 L1–290](https://github.com/odyn1982/ADB-MONITOR/blob/eff3d8be659312f8bdc5935fc9170e030d2ee97e/tests/AdbMonitor.Tests.ps1#L1-L290) | **31/31 zaliczonych** | Potwierdzone m.in. kodowanie, poprawność składni, równość 622 kluczy w każdym języku, wybrane parsery i zabezpieczenia. Brak pomiaru procentowego pokrycia. |
| Dodatkowe testy integracji funkcji na oryginale | **8/8 odtworzyło defekty** | Trzy przypadki kolejki, dwa odczytu wyniku, utrata logu, stary status oraz suma innego pliku. Zestaw celowo dobrany do podejrzanych miejsc, więc nie jest miarą awaryjności całej aplikacji. |
| PowerShell 7.6.9, Pester 5.7.1 | 30/31 | Test tablicy UAD napotkał TypeLoadException dla System.Web.UI.WebResourceAttribute w [adb_monitor.ps1 L6779–6784](https://github.com/odyn1982/ADB-MONITOR/blob/eff3d8be659312f8bdc5935fc9170e030d2ee97e/adb_monitor.ps1#L6779-L6784). To ograniczenie ewentualnej migracji, nie regresja na wspieranym 5.1. |
| PSScriptAnalyzer 1.24.0, PS 5.1 | 0 na poziomie Error w trzech plikach z CI oraz rendererze | W głównym pliku m.in. 312 wskazań parametrów pozycyjnych, 66 pustych catch, 42 dot. ShouldProcess i 5 dot. automatycznych zmiennych. To wskazówki do triage, a nie liczba defektów. |
| ZIP instalatora v2.7.0 z tego SHA | SHA-256 `bbec53947aef30d6c5f41dec0575a2fe32ef9daafd7f1102526c17f3d003858e` zgodna z [ADB_Monitor_v2.7.0_Installer.zip.sha256 L1](https://github.com/odyn1982/ADB-MONITOR/blob/eff3d8be659312f8bdc5935fc9170e030d2ee97e/ADB_Monitor_v2.7.0_Installer.zip.sha256#L1) | Wszystkie 11 wpisów zgodne z repozytorium, w tym 4 ikony. Skrypt główny ma status Authenticode **NotSigned**. Nie sprawdzałem odrębnego pobrania z Releases. |
| WinForms, 96 DPI, PL i EN | 3 widoki × 2 języki, listy po 500 rekordów | Odtworzone z kodu kontrolek i sztucznych danych przez DrawToBitmap. Test geometrii, bez integracji z pulpitem użytkownika. |
| GitHub Actions | Brak przebiegu zwróconego dla analizowanego SHA | Wyniki powyżej są lokalne. Definicję procesu potwierdza [.github/workflows/ci.yml L1–53](https://github.com/odyn1982/ADB-MONITOR/blob/eff3d8be659312f8bdc5935fc9170e030d2ee97e/.github/workflows/ci.yml#L1-L53). |

## 2. Karta ocen

Skala od 0 do 10. 0 oznacza brak funkcji lub całkowitą nieskuteczność, 5 działanie częściowe z istotnymi ograniczeniami, 8 przewidywalne zachowanie w typowych sytuacjach, 10 potwierdzoną dojrzałość także w sytuacjach skrajnych. Ocena ekspercka odzwierciedla dostępne dowody. Ocena wydajności dotyczy konstrukcji i ryzyka opóźnień, dostępności zaś widocznych właściwości i kodu.

| Kategoria | /10 | Uzasadnienie |
|---|---:|---|
| Architektura | 4 | 171 funkcji w jednej jednostce wdrożeniowej, wspólny stan, kilka kontraktów procesów |
| Jakość kodu | 5 | Nazwane operacje i finally, ale niespójny typ wyniku i obsługa wyjątków |
| Wydajność | 5 | Tracker ogranicza odpytywanie, UI czeka na procesy i I/O |
| Stabilność | 3 | Błąd kolejki, utrata materiału przy błędzie zapisu |
| Bezpieczeństwo | 5 | DPAPI, lista ochronna i sumy, ale opcjonalny HTTP z tokenem i niejednoznaczny cel |
| Testy i CI | 6 | Dobra baza testów czystych funkcji, braki na granicach modułów |
| Wartość użytkowa | 8 | Status, diagnostyka, obraz i pakiety w jednym miejscu |
| Kompletność funkcji | 7 | Szeroki zakres, część ścieżek nie kończy się poprawnie |
| Przepływy użytkownika | 4 | Różne cele, przerwane łańcuchy i brak weryfikacji części wyników |
| Ergonomia codziennej pracy | 5 | Szybki odczyt, rozbudowane menu, brak wspólnego stanu zadań |
| Łatwość rozpoczęcia pracy | 6 | Automatyczne wykrywanie i pobranie ADB, wiele opcji na wejściu |
| Obsługa błędów dla użytkownika | 3 | Możliwe pozorne sukcesy i mylenie błędu z pustymi danymi |
| Estetyka GUI | 5 | Czytelne natywne kontrolki, mało wyróżników roli przycisków |
| Spójność wizualna | 5 | Instalator ma własną typografię i nagłówek, pozostałe okna różne układy |
| Hierarchia informacji | 4 | 20 wierszy w menu głównym, równorzędne akcje w menedżerze |
| Responsywność i DPI | 3 | Potwierdzone przycięcie już przy 96 DPI |
| Dostępność | 5 | Natywne kontrolki i Escape, brak jawnych nazw części pól i testu czytnika |
| Lokalizacja | 8 | Spójne klucze i parametry, wyjątki terminologiczne i dynamiczne |

**Tech 28/6 = 4,67 · Product 33/6 = 5,50 · UI/UX 30/6 = 5,00. Wynik ogólny 91/18 = 5,06/10.** Trzy równe wagi, zaokrąglenie na końcu. Wynik nie znosi warunków blokujących wydanie.

## 3. Mapa architektury

Windows PowerShell 5.1, .NET Framework, WinForms, System.Drawing, WinRT dla toastów, CIM dla USB, COM dla MTP i skrótów. ADB to wymagana zależność wykonawcza. Pozostałe programy są opcjonalne. Opis rozmieszczenia zawiera [tools/README_TOOLS.txt L1–50](https://github.com/odyn1982/ADB-MONITOR/blob/eff3d8be659312f8bdc5935fc9170e030d2ee97e/tools/README_TOOLS.txt#L1-L50). Narzędzia pochodzą z urządzenia użytkownika lub są dobierane przez instalator. Wersji zainstalowanych na komputerach użytkowników nie da się ustalić z ZIP.

```mermaid
flowchart TD
  I[Instalator BAT z PowerShell] --> S[Skrypt, konfiguracja i narzędzia]
  S --> M[Mutex sesji, język, Find-Adb]
  M --> U[NotifyIcon i ContextMenuStrip]
  U --> F[Formularze i zdarzenia]
  U --> T[Timer UI 3 lub 10 s]
  U --> B[Timer UI 1,5 s]
  T --> A[Update-AdbStatus]
  B --> J[Zadania, tracker, crash, drop]
  J --> A
  A --> G[Stan script i kontrolki]
  F --> G
  F --> P[Procesy i pliki tymczasowe]
  J --> P
  A --> P
  P --> D[ADB, Android, narzędzia]
  F --> W[GitHub, UAD, gniazdko]
  U --> X[Close-AppCleanly]
```

Start od mutexu [adb_monitor.ps1 L11–22](https://github.com/odyn1982/ADB-MONITOR/blob/eff3d8be659312f8bdc5935fc9170e030d2ee97e/adb_monitor.ps1#L11-L22), słowników i konfiguracji [adb_monitor.ps1 L1468–1535](https://github.com/odyn1982/ADB-MONITOR/blob/eff3d8be659312f8bdc5935fc9170e030d2ee97e/adb_monitor.ps1#L1468-L1535), wyszukania narzędzia [adb_monitor.ps1 L1789–1836](https://github.com/odyn1982/ADB-MONITOR/blob/eff3d8be659312f8bdc5935fc9170e030d2ee97e/adb_monitor.ps1#L1789-L1836) i wyjścia przy anulowaniu [adb_monitor.ps1 L1913–1919](https://github.com/odyn1982/ADB-MONITOR/blob/eff3d8be659312f8bdc5935fc9170e030d2ee97e/adb_monitor.ps1#L1913-L1919). Menu powstaje w [adb_monitor.ps1 L3069–3295](https://github.com/odyn1982/ADB-MONITOR/blob/eff3d8be659312f8bdc5935fc9170e030d2ee97e/adb_monitor.ps1#L3069-L3295). Najpierw uruchamia się odczyt stanu, potem pętla komunikatów [adb_monitor.ps1 L8014–8036](https://github.com/odyn1982/ADB-MONITOR/blob/eff3d8be659312f8bdc5935fc9170e030d2ee97e/adb_monitor.ps1#L8014-L8036). Tracker obserwuje **zmianę długości** pliku i wyzwala ponowny odczyt, bez bezpośredniej interpretacji strumienia [adb_monitor.ps1 L5745–5769](https://github.com/odyn1982/ADB-MONITOR/blob/eff3d8be659312f8bdc5935fc9170e030d2ee97e/adb_monitor.ps1#L5745-L5769). Po potwierdzeniu trackera timer główny przechodzi z 3 na 10 s. Osobny timer co 1,5 s obsługuje m.in. kolejkę i log awarii. Oba pracują w wątku GUI. Zamykanie zatrzymuje timery, próbuje przywrócić ładowanie, sprząta procesy i ikony, po czym kończy pętlę [adb_monitor.ps1 L4646–4695](https://github.com/odyn1982/ADB-MONITOR/blob/eff3d8be659312f8bdc5935fc9170e030d2ee97e/adb_monitor.ps1#L4646-L4695).

### Docelowe granice

```mermaid
flowchart LR
  V[Tray, panel i dialogi] --> C[Kontroler poleceń]
  C --> R[Rejestr sesji i aktywnego celu]
  C --> Q[Kolejka zadań per urządzenie]
  Q --> E[Adapter procesu]
  E --> A[ADB i narzędzia]
  Q --> H[Wyniki i historia]
  H --> V
  C --> K[Ustawienia i lokalizacja]
  Q --> L[Zapisy atomowe i dziennik]
```

Najpierw wydzielić wewnętrzne moduły **Process**, **Session**, **Jobs**, **UI**. W Process jeden wynik z kodem, wyjściem, błędem, czasem i timeoutem. Session utrzymuje identyfikator urządzenia, użytkownika, generację i czas odczytu. Jobs przechowuje oryginalny cel, status i własność plików. UI wysyła żądanie i wyświetla niezmienny wynik. Poboczne Battery, Diagnostics i Updates wydzielać dopiero po ustanowieniu tych kontraktów. Oddzielny moduł dla każdego krótkiego wywołania narzędzia zwiększyłby koszt pakowania. Na początku zachować pojedynczy wynikowy PS1 generowany deterministycznie i podpisywany po złożeniu albo zaktualizować jednocześnie manifest, instalator, aktualizator, deinstalator i test ZIP dla PSM1. Obecny aktualizator kopiuje wskazane pliki [adb_monitor.ps1 L4753–4787](https://github.com/odyn1982/ADB-MONITOR/blob/eff3d8be659312f8bdc5935fc9170e030d2ee97e/adb_monitor.ps1#L4753-L4787).


## 4. Rejestr problemów

**25 ustaleń · 6 krytycznych · 16 ważnych · 3 usprawnienia.** Wpływ opisuje skutek lub ryzyko, szczegóły i poziom pewności znajdują się w kartach poniżej.

| ID | Priorytet | Obszar | Problem | Lokalizacja | Wpływ | Nakład |
|---|---|---|---|---|---|---|
| TECH-001 | Krytyczne | Tech | Kolejka nie obsługuje wyników i może przerwać sprzątanie | [adb_monitor.ps1 L2005–2047](https://github.com/odyn1982/ADB-MONITOR/blob/eff3d8be659312f8bdc5935fc9170e030d2ee97e/adb_monitor.ps1#L2005-L2047) | Pierwszy proces może się zakończyć bez powiadomienia i bez uruchomienia następnego kroku | S |
| PRODUCT-001 | Krytyczne | Product | Wskazany telefon i cel polecenia mogą się różnić | [adb_monitor.ps1 L7631–7696](https://github.com/odyn1982/ADB-MONITOR/blob/eff3d8be659312f8bdc5935fc9170e030d2ee97e/adb_monitor.ps1#L7631-L7696) | Użytkownik może działać na B, widząc A, albo przełączyć w tryb sieciowy A zamiast wybranego B | L |
| TECH-003 | Krytyczne | Tech | Utrata jedynego zapisu live logcat | [adb_monitor.ps1 L5236–5262](https://github.com/odyn1982/ADB-MONITOR/blob/eff3d8be659312f8bdc5935fc9170e030d2ee97e/adb_monitor.ps1#L5236-L5262) | Po błędzie I/O użytkownik może stracić jedyny materiał diagnostyczny | M |
| UX-001 | Krytyczne | UI/UX | Potwierdzenie nie identyfikuje użytkownika Androida | [adb_monitor.ps1 L380–382](https://github.com/odyn1982/ADB-MONITOR/blob/eff3d8be659312f8bdc5935fc9170e030d2ee97e/adb_monitor.ps1#L380-L382) | Przy innym profilu zgoda może dotyczyć osoby innej niż ta wskazana w opisie | M |
| TECH-004 | Krytyczne | Tech | Utrata informacji o wyłączonym ładowaniu | [adb_monitor.ps1 L2325–2399](https://github.com/odyn1982/ADB-MONITOR/blob/eff3d8be659312f8bdc5935fc9170e030d2ee97e/adb_monitor.ps1#L2325-L2399) | Po utracie łączności lub zmianie telefonu użytkownik może pozostać bez ładowania i bez wiarygodnego stanu | L |
| TECH-005 | Krytyczne | Tech | Token Home Assistant może trafić do innego hosta lub przez HTTP | [adb_monitor.ps1 L7095–7144](https://github.com/odyn1982/ADB-MONITOR/blob/eff3d8be659312f8bdc5935fc9170e030d2ee97e/adb_monitor.ps1#L7095-L7144) | Możliwe ujawnienie tokenu przy nieodpowiedniej konfiguracji lub zmianie hosta | M |
| TECH-002 | Ważne | Tech | Log aplikacji i lista uprawnień odczytują obiekt jako tekst | [adb_monitor.ps1 L5111–5142](https://github.com/odyn1982/ADB-MONITOR/blob/eff3d8be659312f8bdc5935fc9170e030d2ee97e/adb_monitor.ps1#L5111-L5142) | Dwie funkcje w Menedżerze nie dostarczają obiecanych danych mimo udanego ADB | S |
| TECH-006 | Ważne | Tech | Niewłaściwa suma i brak automatycznego powrotu po podmianie | [adb_monitor.ps1 L7287–7317](https://github.com/odyn1982/ADB-MONITOR/blob/eff3d8be659312f8bdc5935fc9170e030d2ee97e/adb_monitor.ps1#L7287-L7317) | Błędna diagnoza integralności, możliwy niespójny katalog po przerwaniu aktualizacji | M–L |
| TECH-007 | Ważne | Tech | Oczekiwanie na procesy w wątku menu | [adb_monitor.ps1 L1930–1959](https://github.com/odyn1982/ADB-MONITOR/blob/eff3d8be659312f8bdc5935fc9170e030d2ee97e/adb_monitor.ps1#L1930-L1959) | Wolne ADB lub sieć mogą opóźniać oba timery i powiadomienia | L |
| TECH-008 | Ważne | Tech | Nieograniczony bufor zdarzeń i pliki tymczasowe | [adb_monitor.ps1 L6188–6248](https://github.com/odyn1982/ADB-MONITOR/blob/eff3d8be659312f8bdc5935fc9170e030d2ee97e/adb_monitor.ps1#L6188-L6248) | Długi strumień może zwiększać zużycie pamięci i dysku | M |
| TECH-009 | Ważne | Tech | Instalator może wymusić zamknięcie innej kopii | [Install_ADB_Monitor.bat L1054–1067](https://github.com/odyn1982/ADB-MONITOR/blob/eff3d8be659312f8bdc5935fc9170e030d2ee97e/Install_ADB_Monitor.bat#L1054-L1067) | Przerwanie nagrania, pominięcie przywrócenia ładowania lub utrata własnych dodatków w katalogu narzędzi | M |
| TECH-010 | Ważne | Tech | Diagnostyka obiecuje zbyt szeroką anonimizację | [adb_monitor.ps1 L5668–5706](https://github.com/odyn1982/ADB-MONITOR/blob/eff3d8be659312f8bdc5935fc9170e030d2ee97e/adb_monitor.ps1#L5668-L5706) | Raport przesłany do pomocy może ujawnić identyfikatory, użytkownika Windows lub nietypowe dane w komendach | S |
| PRODUCT-002 | Ważne | Product | Przeciągnięcie plików może zmienić cel lub pominąć potwierdzenie | [adb_monitor.ps1 L6099–6119](https://github.com/odyn1982/ADB-MONITOR/blob/eff3d8be659312f8bdc5935fc9170e030d2ee97e/adb_monitor.ps1#L6099-L6119) | Możliwa instalacja zamiast kopiowania, pominięcie partii lub pomylenie niezależnych APK | M |
| PRODUCT-003 | Ważne | Product | Komunikaty sukcesu bez potwierdzenia operacji | [adb_monitor.ps1 L4510–4515](https://github.com/odyn1982/ADB-MONITOR/blob/eff3d8be659312f8bdc5935fc9170e030d2ee97e/adb_monitor.ps1#L4510-L4515) | Użytkownik może uznać działanie za zakończone albo powtórzyć zmianę, nie znając rzeczywistego stanu. | M |
| PRODUCT-004 | Ważne | Product | Parowanie i połączenie Wi-Fi są mylone | [adb_monitor.ps1 L302–314](https://github.com/odyn1982/ADB-MONITOR/blob/eff3d8be659312f8bdc5935fc9170e030d2ee97e/adb_monitor.ps1#L302-L314) | Użytkownik może ponownie generować kod, choć urządzenie jest już sparowane | S |
| PRODUCT-005 | Ważne | Product | Brak trwałego widoku stanu operacji | [adb_monitor.ps1 L1975–1992](https://github.com/odyn1982/ADB-MONITOR/blob/eff3d8be659312f8bdc5935fc9170e030d2ee97e/adb_monitor.ps1#L1975-L1992) | Po przeoczeniu powiadomienia użytkownik nie wie, czy ponowić czynność | M |
| UX-002 | Ważne | UI/UX | Menedżer przycina przyciski i nie reaguje na resize | [adb_monitor.ps1 L4280–4403](https://github.com/odyn1982/ADB-MONITOR/blob/eff3d8be659312f8bdc5935fc9170e030d2ee97e/adb_monitor.ps1#L4280-L4403) | Powiększenie nie wykorzystuje miejsca, zmniejszenie odcina elementy | M |
| UX-003 | Ważne | UI/UX | Gęsty instalator i ucięta opcja uruchomienia | [Install_ADB_Monitor.bat L573–595](https://github.com/odyn1982/ADB-MONITOR/blob/eff3d8be659312f8bdc5935fc9170e030d2ee97e/Install_ADB_Monitor.bat#L573-L595) | Ustawienia wymagane i dodatkowe narzędzia konkurują o miejsce | S |
| UX-004 | Ważne | UI/UX | Stan zgodności APK nie zmienia domyślnej akcji | [adb_monitor.ps1 L5906–5967](https://github.com/odyn1982/ADB-MONITOR/blob/eff3d8be659312f8bdc5935fc9170e030d2ee97e/adb_monitor.ps1#L5906-L5967) | Enter prowadzi do przewidywalnie nieudanej czynności | S |
| UX-005 | Ważne | UI/UX | Nawigacja i obsługa klawiaturą wymagają uproszczenia | [adb_monitor.ps1 L3074–3293](https://github.com/odyn1982/ADB-MONITOR/blob/eff3d8be659312f8bdc5935fc9170e030d2ee97e/adb_monitor.ps1#L3074-L3293) | Wartość statusu maleje przy długich nazwach | M |
| UX-008 | Ważne | UI/UX | Wskaźnik kondycji opisany w PL jako zużycie | [adb_monitor.ps1 L625](https://github.com/odyn1982/ADB-MONITOR/blob/eff3d8be659312f8bdc5935fc9170e030d2ee97e/adb_monitor.ps1#L625) | Użytkownik może odczytać 86% zachowanej pojemności jako 86% utraty | XS |
| TECH-011 | Ważne | Tech | Rozproszone zależności i ciche błędy zapisu | [adb_monitor.ps1 L1468–1521](https://github.com/odyn1982/ADB-MONITOR/blob/eff3d8be659312f8bdc5935fc9170e030d2ee97e/adb_monitor.ps1#L1468-L1521) | Po nieudanym zapisie opcja może wyglądać na trwałą do ponownego uruchomienia | M |
| PRODUCT-006 | Usprawnienia | Product | Dwa wejścia prowadzą do tego samego menedżera | [adb_monitor.ps1 L244–246](https://github.com/odyn1982/ADB-MONITOR/blob/eff3d8be659312f8bdc5935fc9170e030d2ee97e/adb_monitor.ps1#L244-L246) | Użytkownik oczekuje krótszej drogi i ponownie szuka przycisku. | XS |
| UX-006 | Usprawnienia | UI/UX | Po zmianie języka otwarte okno drop zachowuje stary tekst | [adb_monitor.ps1 L3373–3409](https://github.com/odyn1982/ADB-MONITOR/blob/eff3d8be659312f8bdc5935fc9170e030d2ee97e/adb_monitor.ps1#L3373-L3409) | Niespójność języka do zamknięcia okna. | XS |
| UX-007 | Usprawnienia | UI/UX | Ujednolicenie warstwy wizualnej | [Install_ADB_Monitor.bat L584–609](https://github.com/odyn1982/ADB-MONITOR/blob/eff3d8be659312f8bdc5935fc9170e030d2ee97e/Install_ADB_Monitor.bat#L584-L609) | Role tytułu, opisu i przycisku mogą być mniej czytelne, gdy wszystkie akcje wyglądają podobnie. | M |


## 5. Szczegółowe ustalenia

### 🔴 Krytyczne — do poprawy natychmiast

#### TECH-001 · Kolejka nie obsługuje wyników i może przerwać sprzątanie

**Krytyczne · Tech · Potwierdzone testem**
[adb_monitor.ps1 L2005–2047](https://github.com/odyn1982/ADB-MONITOR/blob/eff3d8be659312f8bdc5935fc9170e030d2ee97e/adb_monitor.ps1#L2005-L2047) [adb_monitor.ps1 L7433–7436](https://github.com/odyn1982/ADB-MONITOR/blob/eff3d8be659312f8bdc5935fc9170e030d2ee97e/adb_monitor.ps1#L7433-L7436) [adb_monitor.ps1 L7561–7569](https://github.com/odyn1982/ADB-MONITOR/blob/eff3d8be659312f8bdc5935fc9170e030d2ee97e/adb_monitor.ps1#L7561-L7569) [adb_monitor.ps1 L4670–4674](https://github.com/odyn1982/ADB-MONITOR/blob/eff3d8be659312f8bdc5935fc9170e030d2ee97e/adb_monitor.ps1#L4670-L4674)

**Dowód i przyczyna** — W Update-BackgroundAdbTasks i Stop-AllBackgroundAdbTasks wyrażenie `@($script:BgTasks)` rzuca „Niezgodne typy argumentów” w PS 5.1 nawet na pustej liście. Tak samo zachowuje się `@($task.Results)` dla listy wyników. Autor już ominął tę pułapkę w [adb_monitor.ps1 L6491–6492](https://github.com/odyn1982/ADB-MONITOR/blob/eff3d8be659312f8bdc5935fc9170e030d2ee97e/adb_monitor.ps1#L6491-L6492). Invoke-BackgroundPoll przechwytuje błąd i zapisuje go do logu. W próbie po tyknięciu nadal pozostawało jedno zadanie.

```powershell
# L2025
foreach ($task in @($script:BgTasks)) {
```

**Wpływ** — Pierwszy proces może się zakończyć bez powiadomienia i bez uruchomienia następnego kroku. Dotyczy push, APK/OBB, bundletool, eksportu, pobrania nagrania, bridge i sideload. Niepusta kolejka blokuje aktualizację [adb_monitor.ps1 L4697–4702](https://github.com/odyn1982/ADB-MONITOR/blob/eff3d8be659312f8bdc5935fc9170e030d2ee97e/adb_monitor.ps1#L4697-L4702). Wyjątek w trakcie zamykania może zatrzymać wykonanie przed Application.Exit. Nie testowałem zamykania pełnego procesu.

**Wdrożenie** — W obu pętlach użyć `$script:BgTasks.ToArray()`. W Complete-AdbChain obsłużyć również zwykłą tablicę z [adb_monitor.ps1 L3710–3716](https://github.com/odyn1982/ADB-MONITOR/blob/eff3d8be659312f8bdc5935fc9170e030d2ee97e/adb_monitor.ps1#L3710-L3716), według przykładu w §6. Oddzielić błędy finalizacji pojedynczego zadania od końcowego Dispose. Dodać ograniczenie czasu bez postępu i anulowanie.

**Odbiór i regresja** — W 5.1 pusta kolejka bez wpisu błędu, zadanie zakończone znika raz, dla trzech kroków dokładnie trzy wyniki. Sprawdzić anulowanie, błąd drugiego kroku i tablicę recpull przy wyjściu.

Nakład **S** · ryzyko wdrożenia **średnie** · zależności — pierwsza poprawka.

#### PRODUCT-001 · Wskazany telefon i cel polecenia mogą się różnić

**Krytyczne · Product · Potwierdzone testem**
[adb_monitor.ps1 L7631–7696](https://github.com/odyn1982/ADB-MONITOR/blob/eff3d8be659312f8bdc5935fc9170e030d2ee97e/adb_monitor.ps1#L7631-L7696) [adb_monitor.ps1 L7715–7733](https://github.com/odyn1982/ADB-MONITOR/blob/eff3d8be659312f8bdc5935fc9170e030d2ee97e/adb_monitor.ps1#L7715-L7733) [adb_monitor.ps1 L3724–3748](https://github.com/odyn1982/ADB-MONITOR/blob/eff3d8be659312f8bdc5935fc9170e030d2ee97e/adb_monitor.ps1#L3724-L3748) [adb_monitor.ps1 L3483–3516](https://github.com/odyn1982/ADB-MONITOR/blob/eff3d8be659312f8bdc5935fc9170e030d2ee97e/adb_monitor.ps1#L3483-L3516)

**Dowód i przyczyna** — Update-AdbStatus po utracie PreferredSerial automatycznie wybiera inny telefon. Warunek odświeżenia baterii pomija zmianę serialu, a `$state -eq $script:LastState` kończy aktualizację przy device → device. Odtworzone „B PhoneA 90%”. W drugiej próbie przy wybranym B pole UsbSerial zawierało A. Connect-AdbWifi korzysta właśnie z UsbSerial. Open-PhoneStorage wybiera pierwszy pasujący zasób MTP.

```powershell
# L7641
$script:ActiveSerial = if ($selectedDev) { $selectedDev.Serial } else { $null }
```

**Wpływ** — Użytkownik może działać na B, widząc A, albo przełączyć w tryb sieciowy A zamiast wybranego B. Przy dwóch identycznych modelach sama nazwa nie rozstrzyga celu. To potwierdzone rozbieżności stanu, nie wykonanie polecenia na sprzęcie.

**Wdrożenie** — Rozdzielić tryby Auto i Przypięty. Po utracie przypiętego celu zablokować zapis, zaoferować wybór. W Auto zmiana serialu natychmiast unieważnia status, baterię, bridge i oczekujące potwierdzenia. Wi-Fi wymaga wskazanego USB, MTP przy niejednoznaczności własnego wyboru. W poleceniach przekazywać zapamiętany serial zgodnie z [dokumentacją ADB](https://developer.android.com/tools/adb).

**Odbiór i regresja** — Dwa telefony tej samej marki, różne kolejności listy, odłączenie i powrót A. Zero operacji na B po przypięciu A, zero danych z A po przejściu na B. Test powtórzyć przy aktywnym menu.

Nakład **L** · ryzyko wdrożenia **wysokie** · zależności — model sesji.

#### TECH-003 · Utrata jedynego zapisu live logcat

**Krytyczne · Tech · Potwierdzone testem**
[adb_monitor.ps1 L5236–5262](https://github.com/odyn1982/ADB-MONITOR/blob/eff3d8be659312f8bdc5935fc9170e030d2ee97e/adb_monitor.ps1#L5236-L5262) [adb_monitor.ps1 L5277–5332](https://github.com/odyn1982/ADB-MONITOR/blob/eff3d8be659312f8bdc5935fc9170e030d2ee97e/adb_monitor.ps1#L5277-L5332)

**Dowód i przyczyna** — Toggle-LiveLogcat czyści bufor telefonu przez `logcat -c`. Stop-LiveLogcat w finally usuwa plik .raw także po wyjątku tworzenia lub kopiowania celu. W TestDrive brak katalogu docelowego spowodował zniknięcie próbki.

```powershell
# L5330
if ($rawFile -and (Test-Path -LiteralPath $rawFile)) { Remove-Item -LiteralPath $rawFile -Force -ErrorAction SilentlyContinue }
```

**Wpływ** — Po błędzie I/O użytkownik może stracić jedyny materiał diagnostyczny. Czyszczenie bufora jest zapowiedziane w menu, lecz nie pozostawia kopii zdarzeń sprzed rozpoczęcia.

**Wdrożenie** — Domyślnie nagrywać bez czyszczenia. Czyszczenie jako oddzielna opcja. Pisać do unikalnego .part w folderze docelowym, zamknąć, sprawdzić liczbę bajtów względem nagłówka i źródła, następnie File.Move. Surowe dane usunąć dopiero po publikacji. Przy błędzie pokazać ścieżkę odzyskania i przycisk ponawiania.

**Odbiór i regresja** — Test braku folderu, braku miejsca i blokady pliku. Zawsze pozostaje kompletny .raw albo kompletny plik docelowy. Powtórzenie nie nadpisuje innego logu.

Nakład **M** · ryzyko wdrożenia **średnie** · zależności — obsługa plików.

#### UX-001 · Potwierdzenie nie identyfikuje użytkownika Androida

**Krytyczne · UI/UX · Potwierdzone w kodzie**
[adb_monitor.ps1 L380–382](https://github.com/odyn1982/ADB-MONITOR/blob/eff3d8be659312f8bdc5935fc9170e030d2ee97e/adb_monitor.ps1#L380-L382) [adb_monitor.ps1 L4517–4558](https://github.com/odyn1982/ADB-MONITOR/blob/eff3d8be659312f8bdc5935fc9170e030d2ee97e/adb_monitor.ps1#L4517-L4558) [adb_monitor.ps1 L5061–5078](https://github.com/odyn1982/ADB-MONITOR/blob/eff3d8be659312f8bdc5935fc9170e030d2ee97e/adb_monitor.ps1#L5061-L5078) [adb_monitor.ps1 L6868–6879](https://github.com/odyn1982/ADB-MONITOR/blob/eff3d8be659312f8bdc5935fc9170e030d2ee97e/adb_monitor.ps1#L6868-L6879)

**Dowód i przyczyna** — Show-AppManagerDialog pyta o „bieżącego użytkownika”, a disable i uninstall używają `--user 0`. Zwykłe okna YesNo dla czyszczenia, wyłączenia i usunięcia nie ustawiają bezpiecznego przycisku domyślnego. Potwierdzenie restartu pokazuje tryb, bez celu. Dodatkowe ostrzeżenie UAD ma bezpieczniejszy wzorzec. [Android opisuje różnice między użytkownikiem 0 i aktywnym](https://source.android.com/docs/devices/admin/multi-user-testing).

```powershell
# L4537
$r = Invoke-Adb "-s `"$serial`" shell pm disable-user --user 0 $pkg" 8000 $true
```

**Wpływ** — Przy innym profilu zgoda może dotyczyć osoby innej niż ta wskazana w opisie. Szczególnie ważne dla usuwania danych i wyłączania aplikacji.

**Wdrożenie** — Wyświetlać model, końcówkę serialu, identyfikator profilu i pakiet. Uzgodnić ten sam jawny identyfikator przy listowaniu i zmianie. Jeśli operacja obsługuje tylko profil 0, nazwać to wprost i zablokować rozbieżność. Ustawić MessageBoxDefaultButton.Button2. Zachować blokady krytycznych pakietów.

**Odbiór i regresja** — Próba dla użytkowników 0 i 10, przełączenie profilu między listą a potwierdzeniem, anulowanie Enter i Esc na domyślnym fokusie nie wykonuje zmiany. Sprawdzić PL i EN.

Nakład **M** · ryzyko wdrożenia **wysokie** · zależności — PRODUCT-001.

#### TECH-004 · Utrata informacji o wyłączonym ładowaniu

**Krytyczne · Tech · Potwierdzone w kodzie**
[adb_monitor.ps1 L2325–2399](https://github.com/odyn1982/ADB-MONITOR/blob/eff3d8be659312f8bdc5935fc9170e030d2ee97e/adb_monitor.ps1#L2325-L2399) [adb_monitor.ps1 L4650–4660](https://github.com/odyn1982/ADB-MONITOR/blob/eff3d8be659312f8bdc5935fc9170e030d2ee97e/adb_monitor.ps1#L4650-L4660) [adb_monitor.ps1 L7856–7869](https://github.com/odyn1982/ADB-MONITOR/blob/eff3d8be659312f8bdc5935fc9170e030d2ee97e/adb_monitor.ps1#L7856-L7869) [adb_monitor.ps1 L7900–7912](https://github.com/odyn1982/ADB-MONITOR/blob/eff3d8be659312f8bdc5935fc9170e030d2ee97e/adb_monitor.ps1#L7900-L7912)

**Dowód i przyczyna** — Ręczne wznowienie zeruje ChargeCutoffSerial przed sprawdzeniem Success. Zamknięcie ignoruje wyniki przywracania. Pole aktywnego odcięcia jest pojedyncze i nie jest zapisywane przez Save-MonitorConfig [adb_monitor.ps1 L1499–1521](https://github.com/odyn1982/ADB-MONITOR/blob/eff3d8be659312f8bdc5935fc9170e030d2ee97e/adb_monitor.ps1#L1499-L1521). Wyłączenie limitu tylko ustawia zero, a automatyczny powrót gniazdka wymaga limitu większego od zera.

```powershell
# L7906
$script:ChargeCutoffActive = $false
```

**Wpływ** — Po utracie łączności lub zmianie telefonu użytkownik może pozostać bez ładowania i bez wiarygodnego stanu. Instrukcja [INSTRUKCJA.txt L298–305](https://github.com/odyn1982/ADB-MONITOR/blob/eff3d8be659312f8bdc5935fc9170e030d2ee97e/INSTRUKCJA.txt#L298-L305) obiecuje automatyczne wznowienie. Nie uruchamiałem fizycznego sterowania.

**Wdrożenie** — Przechowywać stan oczekującego przywrócenia osobno dla urządzenia i konkretnego gniazdka. Powiązać go z konfiguracją z chwili odcięcia. Zerować dopiero po potwierdzonym powodzeniu. Przy zmianie limitu i zamknięciu wyświetlić nierozwiązane przypadki i możliwość ponowienia. Nie włączać obcego gniazdka po zmianie konfiguracji.

**Odbiór i regresja** — Atrapy A/B, timeout wznowienia, wyłączenie limitu, zmiana hosta i ponowne uruchomienie. Rekord A znika wyłącznie po potwierdzeniu dla A. Bez połączenia stan pozostaje widoczny.

Nakład **L** · ryzyko wdrożenia **wysokie** · zależności — PRODUCT-001.

#### TECH-005 · Token Home Assistant może trafić do innego hosta lub przez HTTP

**Krytyczne · Tech · Potwierdzone w kodzie**
[adb_monitor.ps1 L7095–7144](https://github.com/odyn1982/ADB-MONITOR/blob/eff3d8be659312f8bdc5935fc9170e030d2ee97e/adb_monitor.ps1#L7095-L7144) [adb_monitor.ps1 L7228–7248](https://github.com/odyn1982/ADB-MONITOR/blob/eff3d8be659312f8bdc5935fc9170e030d2ee97e/adb_monitor.ps1#L7228-L7248) [adb_monitor.ps1 L7269–7279](https://github.com/odyn1982/ADB-MONITOR/blob/eff3d8be659312f8bdc5935fc9170e030d2ee97e/adb_monitor.ps1#L7269-L7279) [tests/AdbMonitor.Tests.ps1 L230–239](https://github.com/odyn1982/ADB-MONITOR/blob/eff3d8be659312f8bdc5935fc9170e030d2ee97e/tests/AdbMonitor.Tests.ps1#L230-L239)

**Dowód i przyczyna** — Get-SmartPlugRequest dopuszcza http i https dla Home Assistant. Invoke-SmartPlugWith dokłada nagłówek Bearer. Test i zapis zmienionego adresu mogą użyć poprzedniego tokenu, gdy pole jest puste. Test projektu wprost akceptuje HTTP. DPAPI chroni zapis lokalny. [RFC 6750](https://datatracker.ietf.org/doc/html/rfc6750#section-5.2) wymaga ochrony transportu.

```powershell
# L7135
$headers["Authorization"] = "Bearer $token"
```

**Wpływ** — Możliwe ujawnienie tokenu przy nieodpowiedniej konfiguracji lub zmianie hosta. Brak dowodu faktycznego wycieku.

**Wdrożenie** — Dla Home Assistant wymagać HTTPS z walidacją certyfikatu, powiązać zapisany token z hostem i portem. Zmiana adresu wymaga ponownego wpisania. Blokować przekierowania dla żądań uwierzytelnionych. Wskazać ścieżkę migracji dla obecnych instalacji HTTP. Shelly i Tasmota nie korzystają tu z Bearer.

**Odbiór i regresja** — Mock transportu musi wykazać zero wywołań dla HTTP, zmienionego hosta i nieprawidłowego adresu. Poprawny HTTPS wysyła żądanie tylko do przypisanej usługi. Zaktualizować test i pomoc.

Nakład **M** · ryzyko wdrożenia **średnie** · zależności — migracja ustawień.

### 🟠 Ważne — duży wpływ na jakość lub UX

#### TECH-002 · Log aplikacji i lista uprawnień odczytują obiekt jako tekst

**Ważne · Tech · Potwierdzone testem**
[adb_monitor.ps1 L5111–5142](https://github.com/odyn1982/ADB-MONITOR/blob/eff3d8be659312f8bdc5935fc9170e030d2ee97e/adb_monitor.ps1#L5111-L5142) [adb_monitor.ps1 L6262–6285](https://github.com/odyn1982/ADB-MONITOR/blob/eff3d8be659312f8bdc5935fc9170e030d2ee97e/adb_monitor.ps1#L6262-L6285) [adb_monitor.ps1 L6495–6501](https://github.com/odyn1982/ADB-MONITOR/blob/eff3d8be659312f8bdc5935fc9170e030d2ee97e/adb_monitor.ps1#L6495-L6501) [tests/AdbMonitor.Tests.ps1 L167–180](https://github.com/odyn1982/ADB-MONITOR/blob/eff3d8be659312f8bdc5935fc9170e030d2ee97e/tests/AdbMonitor.Tests.ps1#L167-L180)

**Dowód i przyczyna** — Invoke-AdbUtf8 zwraca hashtable z Output, Error, Success i TimedOut. Save-AppLogcat dołącza `[string]$text`. Show-AppPermissionsDialog przekazuje cały wynik parserowi. Próbka z CAMERA dała „header System.Collections.Hashtable” i brak otwarcia dialogu. Parser w izolacji przechodzi test.

```powershell
# L6279
[System.IO.File]::WriteAllText($file, $header + [string]$text, (New-Object System.Text.UTF8Encoding($true)))
```

**Wpływ** — Dwie funkcje w Menedżerze nie dostarczają obiecanych danych mimo udanego ADB. Dodatkowo pobierany jest tylko pierwszy PID.

**Wdrożenie** — Sprawdzać Success, podawać Output i rozdzielić stany pusty, błąd i timeout. Wzorować się na [adb_monitor.ps1 L4129–4130](https://github.com/odyn1982/ADB-MONITOR/blob/eff3d8be659312f8bdc5935fc9170e030d2ee97e/adb_monitor.ps1#L4129-L4130). Dla wielu PID wyświetlić zakres albo umożliwić wybór procesu.

**Odbiór i regresja** — Próba z jednym uprawnieniem otwiera okno, zapis zawiera treść i nie zawiera nazwy typu. Timeout nie daje komunikatu o braku uprawnień ani sukcesie. Sprawdzić też dwa PID.

Nakład **S** · ryzyko wdrożenia **niskie** · zależności — niezależne.

#### TECH-006 · Niewłaściwa suma i brak automatycznego powrotu po podmianie

**Ważne · Tech · Potwierdzone testem**
[adb_monitor.ps1 L7287–7317](https://github.com/odyn1982/ADB-MONITOR/blob/eff3d8be659312f8bdc5935fc9170e030d2ee97e/adb_monitor.ps1#L7287-L7317) [adb_monitor.ps1 L4739–4747](https://github.com/odyn1982/ADB-MONITOR/blob/eff3d8be659312f8bdc5935fc9170e030d2ee97e/adb_monitor.ps1#L4739-L4747) [adb_monitor.ps1 L4796–4804](https://github.com/odyn1982/ADB-MONITOR/blob/eff3d8be659312f8bdc5935fc9170e030d2ee97e/adb_monitor.ps1#L4796-L4804) [adb_monitor.ps1 L4833–4895](https://github.com/odyn1982/ADB-MONITOR/blob/eff3d8be659312f8bdc5935fc9170e030d2ee97e/adb_monitor.ps1#L4833-L4895) [build/Sign-Scripts.ps1 L51–59](https://github.com/odyn1982/ADB-MONITOR/blob/eff3d8be659312f8bdc5935fc9170e030d2ee97e/build/Sign-Scripts.ps1#L51-L59)

**Dowód i przyczyna** — Funkcja Get-Sha256FromChecksumText dla jednej linii z nazwą other.zip zwraca hash przy pytaniu o x.zip. Powoduje to zwykle odrzucenie prawidłowej aktualizacji. Porównanie pliku z sumą nadal działa. Helper nadpisuje skrypt przez Copy-Item, bez kopii przywracanej po nieudanym starcie. Zgodność certyfikatu jest egzekwowana przy ważnym podpisie aktualnej wersji.

```powershell
# L7298
if ($lines.Count -eq 1 -and $hashes.Count -eq 1) { return $hashes[0].ToLowerInvariant() }
```

**Wpływ** — Błędna diagnoza integralności, możliwy niespójny katalog po przerwaniu aktualizacji. Wspólne źródło ZIP i sumy nie dowodzi niezależnie tożsamości wydawcy.

**Wdrożenie** — Dopuścić sam hash tylko w pliku sumy konkretnego zasobu. Odrzucić inną nazwę. Przygotować wersjonowany staging, walidację składni i manifestu, kopię ostatniej dobrej wersji i sygnał gotowości nowej instancji. Przy błędzie przywrócić cały zestaw. Podpisywać finalny PS1 przed zbudowaniem paczki.

**Odbiór i regresja** — Osobne testy gołego hasha, cudzej nazwy, wielu wpisów, braku sumy, niezgodności, blokady pliku i braku sygnału startu. Po błędzie uruchamia się poprzednia wersja.

Nakład **M–L** · ryzyko wdrożenia **wysokie** · zależności — TECH-001.

#### TECH-007 · Oczekiwanie na procesy w wątku menu

**Ważne · Tech · Potwierdzone w kodzie**
[adb_monitor.ps1 L1930–1959](https://github.com/odyn1982/ADB-MONITOR/blob/eff3d8be659312f8bdc5935fc9170e030d2ee97e/adb_monitor.ps1#L1930-L1959) [adb_monitor.ps1 L4430–4465](https://github.com/odyn1982/ADB-MONITOR/blob/eff3d8be659312f8bdc5935fc9170e030d2ee97e/adb_monitor.ps1#L4430-L4465) [adb_monitor.ps1 L3869–3909](https://github.com/odyn1982/ADB-MONITOR/blob/eff3d8be659312f8bdc5935fc9170e030d2ee97e/adb_monitor.ps1#L3869-L3909) [adb_monitor.ps1 L3704–3716](https://github.com/odyn1982/ADB-MONITOR/blob/eff3d8be659312f8bdc5935fc9170e030d2ee97e/adb_monitor.ps1#L3704-L3716) [adb_monitor.ps1 L8016–8030](https://github.com/odyn1982/ADB-MONITOR/blob/eff3d8be659312f8bdc5935fc9170e030d2ee97e/adb_monitor.ps1#L8016-L8030)

**Dowód i przyczyna** — ReadToEndAsync nie usuwa oczekiwania WaitForExit. Dwa wywołania listowania mają po 10 s limitu, kopiowanie zrzutu 20 s plus oczekiwanie 3 s, a synchroniczny pull przy wyjściu 600 s. To parametry, nie zmierzone czasy. DoEvents umożliwia zagnieżdżenie obsługi. [Timer WinForms](https://learn.microsoft.com/en-us/dotnet/api/system.windows.forms.timer) działa w wątku interfejsu.

```powershell
# L3889
$copyOk = $copyTask.Wait(20000)
```

**Wpływ** — Wolne ADB lub sieć mogą opóźniać oba timery i powiadomienia. Długo otwarty modalny menedżer wstrzymuje główny timer [adb_monitor.ps1 L4580–4587](https://github.com/odyn1982/ADB-MONITOR/blob/eff3d8be659312f8bdc5935fc9170e030d2ee97e/adb_monitor.ps1#L4580-L4587). Zakończenie wieloplikowego push ponownie odpytuje telefon dla każdego pliku [adb_monitor.ps1 L7437–7446](https://github.com/odyn1982/ADB-MONITOR/blob/eff3d8be659312f8bdc5935fc9170e030d2ee97e/adb_monitor.ps1#L7437-L7446).

**Wdrożenie** — Wydzielić ograniczoną pulę runspace dla odczytów, jedno aktywne polecenie zmieniające stan na urządzenie. Przekazywać wyniki przez ConcurrentQueue, opróżniać w UI krótkimi partiami. Odrzucać stare generacje, zrezygnować z DoEvents. Wyjście daje opcję zachowania nagrania na telefonie.

**Odbiór i regresja** — Atrapa opóźniona o 10 s. Menu pozostaje dostępne, przycisk anulowania działa, stary wynik nie nadpisuje nowego. Budżet P95 w §10.

Nakład **L** · ryzyko wdrożenia **wysokie** · zależności — TECH-001, PRODUCT-001.

#### TECH-008 · Nieograniczony bufor zdarzeń i pliki tymczasowe

**Ważne · Tech · Prawdopodobne**
[adb_monitor.ps1 L6188–6248](https://github.com/odyn1982/ADB-MONITOR/blob/eff3d8be659312f8bdc5935fc9170e030d2ee97e/adb_monitor.ps1#L6188-L6248) [adb_monitor.ps1 L5790–5816](https://github.com/odyn1982/ADB-MONITOR/blob/eff3d8be659312f8bdc5935fc9170e030d2ee97e/adb_monitor.ps1#L5790-L5816) [adb_monitor.ps1 L5861–5881](https://github.com/odyn1982/ADB-MONITOR/blob/eff3d8be659312f8bdc5935fc9170e030d2ee97e/adb_monitor.ps1#L5861-L5881) [adb_monitor.ps1 L6044–6064](https://github.com/odyn1982/ADB-MONITOR/blob/eff3d8be659312f8bdc5935fc9170e030d2ee97e/adb_monitor.ps1#L6044-L6064)

**Dowód i przyczyna** — Update-CrashWatcher dokleja porcje do CrashBuffer i kończy blok dopiero po ciszy. Limit 1 MB dotyczy porcji. Expand-ApkContainer tworzy katalog przed OpenRead, spłaszcza nazwy i dopuszcza nadpisywanie. Kod nie ustala łącznego budżetu ekstrakcji. Przy wyjątku przed zwrotem katalog może zostać. Obraz i MemoryStream ikony są zwalniane na ścieżce powodzenia.

```powershell
# L6231
$script:CrashBuffer += [System.Text.Encoding]::UTF8.GetString($buf, 0, $read)
```

**Wpływ** — Długi strumień może zwiększać zużycie pamięci i dysku. Uszkodzone archiwum może pozostawić dane. Nie zmierzono trwałego wycieku GDI.

**Wdrożenie** — Ograniczyć bufor i czas grupowania, utrzymywać dekoder UTF-8 między porcjami. Rotować pliki. Kontrolować liczbę plików, rozmiar i unikatowość nazw przed kopiowaniem. Własność katalogu przekazać zadaniu tylko po sukcesie, resztę posprzątać w finally. Dispose także przy błędzie obrazu.

**Odbiór i regresja** — Test strumienia bez pauz, podziału znaku UTF-8, błędu odczytu i przerwania ekstrakcji. Brak osieroconych katalogów i stały limit pamięci bufora.

Nakład **M** · ryzyko wdrożenia **średnie** · zależności — TECH-001.

#### TECH-009 · Instalator może wymusić zamknięcie innej kopii

**Ważne · Tech · Potwierdzone w kodzie**
[Install_ADB_Monitor.bat L1054–1067](https://github.com/odyn1982/ADB-MONITOR/blob/eff3d8be659312f8bdc5935fc9170e030d2ee97e/Install_ADB_Monitor.bat#L1054-L1067) [Install_ADB_Monitor.bat L334–360](https://github.com/odyn1982/ADB-MONITOR/blob/eff3d8be659312f8bdc5935fc9170e030d2ee97e/Install_ADB_Monitor.bat#L334-L360) [Uninstall_ADB_Monitor.bat L95–110](https://github.com/odyn1982/ADB-MONITOR/blob/eff3d8be659312f8bdc5935fc9170e030d2ee97e/Uninstall_ADB_Monitor.bat#L95-L110) [Uninstall_ADB_Monitor.bat L147–168](https://github.com/odyn1982/ADB-MONITOR/blob/eff3d8be659312f8bdc5935fc9170e030d2ee97e/Uninstall_ADB_Monitor.bat#L147-L168)

**Dowód i przyczyna** — W trybie standardowym warunek „nie portable lub ścieżka pasuje” wystarcza do Stop-Process -Force po dopasowaniu fragmentu wiersza poleceń. Brakuje uzgodnienia z aplikacją. Przy odinstalowaniu katalogi tools, icons i platform-tools są usuwane w całości po sprawdzeniu katalogu aplikacji.

```powershell
# L1062
try { Stop-Process -Id $p.ProcessId -Force -ErrorAction SilentlyContinue } catch {}
```

**Wpływ** — Przerwanie nagrania, pominięcie przywrócenia ładowania lub utrata własnych dodatków w katalogu narzędzi. Ochrona katalogów systemowych nie rozstrzyga własności plików w podkatalogach.

**Wdrożenie** — Sprawdzać kanoniczną ścieżkę skryptu i sesję. Poprosić właściwy proces o kontrolowane wyjście, a gdy jest zajęty przerwać instalację. Zachować manifest należących do aplikacji plików i zgłosić pozostawione dodatki.

**Odbiór i regresja** — Test na atrapach z dwiema lokalizacjami i własnym plikiem w tools. Żaden obcy proces ani plik nie zostaje usunięty. Aktywne zadanie zatrzymuje aktualizację.

Nakład **M** · ryzyko wdrożenia **średnie** · zależności — TECH-001, TECH-004.

#### TECH-010 · Diagnostyka obiecuje zbyt szeroką anonimizację

**Ważne · Tech · Potwierdzone w kodzie**
[adb_monitor.ps1 L5668–5706](https://github.com/odyn1982/ADB-MONITOR/blob/eff3d8be659312f8bdc5935fc9170e030d2ee97e/adb_monitor.ps1#L5668-L5706) [adb_monitor.ps1 L1426–1444](https://github.com/odyn1982/ADB-MONITOR/blob/eff3d8be659312f8bdc5935fc9170e030d2ee97e/adb_monitor.ps1#L1426-L1444) [adb_monitor.ps1 L628](https://github.com/odyn1982/ADB-MONITOR/blob/eff3d8be659312f8bdc5935fc9170e030d2ee97e/adb_monitor.ps1#L628) [INSTRUKCJA.txt L389–390](https://github.com/odyn1982/ADB-MONITOR/blob/eff3d8be659312f8bdc5935fc9170e030d2ee97e/INSTRUKCJA.txt#L389-L390)

**Dowód i przyczyna** — Save-Diagnostics ukrywa trzy pola i dołącza pozostałe linie konfiguracji, pełne ścieżki, listę urządzeń oraz do 300 linii logu. Konfiguracja obejmuje także własne komendy i URL. Dziennik błędów zawiera treść wyjątków. Plik powstaje lokalnie.

```powershell
# L5699
foreach ($ln in @(Get-Content -LiteralPath $lp -Encoding UTF8 -Tail 300 -ErrorAction SilentlyContinue)) { [void]$sb.AppendLine($ln) }
```

**Wpływ** — Raport przesłany do pomocy może ujawnić identyfikatory, użytkownika Windows lub nietypowe dane w komendach. Brak dowodu ujawnienia faktycznych sekretów.

**Wdrożenie** — Domyślny eksport z listy dozwolonych pól. Pseudonimy urządzeń, skrócone ścieżki, brak swobodnych komend, parametrów URL i surowych wyjątków. Podgląd i osobna zgoda na szczegóły. Rotacja logu debug już istnieje.

**Odbiór i regresja** — Dodać znaczniki kontrolne do konfiguracji i logów testowych. Żaden nie występuje w wersji do udostępnienia, wersje narzędzi pozostają widoczne.

Nakład **S** · ryzyko wdrożenia **niskie** · zależności — niezależne.

#### PRODUCT-002 · Przeciągnięcie plików może zmienić cel lub pominąć potwierdzenie

**Ważne · Product · Potwierdzone w kodzie**
[adb_monitor.ps1 L6099–6119](https://github.com/odyn1982/ADB-MONITOR/blob/eff3d8be659312f8bdc5935fc9170e030d2ee97e/adb_monitor.ps1#L6099-L6119) [adb_monitor.ps1 L7572–7577](https://github.com/odyn1982/ADB-MONITOR/blob/eff3d8be659312f8bdc5935fc9170e030d2ee97e/adb_monitor.ps1#L7572-L7577) [adb_monitor.ps1 L5885–5889](https://github.com/odyn1982/ADB-MONITOR/blob/eff3d8be659312f8bdc5935fc9170e030d2ee97e/adb_monitor.ps1#L5885-L5889) [adb_monitor.ps1 L6021–6064](https://github.com/odyn1982/ADB-MONITOR/blob/eff3d8be659312f8bdc5935fc9170e030d2ee97e/adb_monitor.ps1#L6021-L6064)

**Dowód i przyczyna** — Show-DropWindow przechowuje pojedyncze PendingDrop z samymi ścieżkami. Druga partia zastępuje pierwszą. Cel ustalany jest przy późniejszej obsłudze. Confirm-ApkInstall bez metadanych zwróciło w próbie True. Ścieżka bundletool też omija ten dialog. Test-SplitApkSet rozpoznaje cały zestaw już po jednej nazwie [adb_monitor.ps1 L5781–5788](https://github.com/odyn1982/ADB-MONITOR/blob/eff3d8be659312f8bdc5935fc9170e030d2ee97e/adb_monitor.ps1#L5781-L5788).

```powershell
# L6102
$script:PendingDrop = @($e.Data.GetData([System.Windows.Forms.DataFormats]::FileDrop))
```

**Wpływ** — Możliwa instalacja zamiast kopiowania, pominięcie partii lub pomylenie niezależnych APK. Jest to również istotne przy mieszanych plikach i zmianie telefonu.

**Wdrożenie** — W DragDrop umieścić w kolejce obiekt z ID, serialem, generacją i listą plików. Pokazać wspólne podsumowanie przed zmianą, z wyborem Kopiuj lub Instaluj. Brak aapt2 oznacza brak metadanych. Wymagać potwierdzenia grupowania, gdy nie można porównać pakietów.

**Odbiór i regresja** — Dwa szybkie dropy tworzą dwie pozycje. Zmiana serialu wstrzymuje obie. APK, AAB i zestaw mieszany wymagają czytelnej zgody. Anulowanie nie wywołuje procesu.

Nakład **M** · ryzyko wdrożenia **średnie** · zależności — TECH-001, PRODUCT-001.

#### PRODUCT-003 · Komunikaty sukcesu bez potwierdzenia operacji

**Ważne · Product · Potwierdzone w kodzie**
[adb_monitor.ps1 L4510–4515](https://github.com/odyn1982/ADB-MONITOR/blob/eff3d8be659312f8bdc5935fc9170e030d2ee97e/adb_monitor.ps1#L4510-L4515) [adb_monitor.ps1 L6394–6427](https://github.com/odyn1982/ADB-MONITOR/blob/eff3d8be659312f8bdc5935fc9170e030d2ee97e/adb_monitor.ps1#L6394-L6427) [adb_monitor.ps1 L6541–6551](https://github.com/odyn1982/ADB-MONITOR/blob/eff3d8be659312f8bdc5935fc9170e030d2ee97e/adb_monitor.ps1#L6541-L6551) [adb_monitor.ps1 L7321–7329](https://github.com/odyn1982/ADB-MONITOR/blob/eff3d8be659312f8bdc5935fc9170e030d2ee97e/adb_monitor.ps1#L7321-L7329) [adb_monitor.ps1 L7793–7798](https://github.com/odyn1982/ADB-MONITOR/blob/eff3d8be659312f8bdc5935fc9170e030d2ee97e/adb_monitor.ps1#L7793-L7798)

**Dowód i przyczyna** — Force-Stop ignoruje wynik. Przy części zmian ustawień wynik trafia do Out-Null. Tekst TIMEOUT nie pasuje do listy błędów uprawnień. Rozłączenie Wi-Fi zgłasza sukces niezależnie od wyniku usb i disconnect. Instrukcja [INSTRUKCJA.txt L381–382](https://github.com/odyn1982/ADB-MONITOR/blob/eff3d8be659312f8bdc5935fc9170e030d2ee97e/INSTRUKCJA.txt#L381-L382) i [README_EN.txt L371–372](https://github.com/odyn1982/ADB-MONITOR/blob/eff3d8be659312f8bdc5935fc9170e030d2ee97e/README_EN.txt#L371-L372) obiecuje zamknięcie portu. Reset ekranu przywraca również animacje [adb_monitor.ps1 L6413–6418](https://github.com/odyn1982/ADB-MONITOR/blob/eff3d8be659312f8bdc5935fc9170e030d2ee97e/adb_monitor.ps1#L6413-L6418), wbrew krótszej etykiecie [adb_monitor.ps1 L667](https://github.com/odyn1982/ADB-MONITOR/blob/eff3d8be659312f8bdc5935fc9170e030d2ee97e/adb_monitor.ps1#L667).

```powershell
# L4514
Show-Balloon (T "AppMgrTitle") (T "AppMgrActionOk" @("Force-Stop", $pkg)) ([System.Windows.Forms.ToolTipIcon]::Info)
```

**Wpływ** — Użytkownik może uznać działanie za zakończone albo powtórzyć zmianę, nie znając rzeczywistego stanu.

**Wdrożenie** — Wspólny wynik procesu i stany Zlecono, Potwierdzono, Nie udało się, Stan nieznany. Odczytać stan po zapisie, rozróżnić utratę kontaktu od potwierdzenia. Rozdzielić reset animacji od parametrów ekranu. Nie gwarantować stanu telefonu po odłączeniu.

**Odbiór i regresja** — Mock timeout, odmowa, kod niezerowy i sukces częściowy. Zero zielonych potwierdzeń błędu. Po częściowym wykonaniu wskazać które kroki wymagają sprawdzenia.

Nakład **M** · ryzyko wdrożenia **średnie** · zależności — TECH-002.

#### PRODUCT-004 · Parowanie i połączenie Wi-Fi są mylone

**Ważne · Product · Potwierdzone w kodzie**
[adb_monitor.ps1 L302–314](https://github.com/odyn1982/ADB-MONITOR/blob/eff3d8be659312f8bdc5935fc9170e030d2ee97e/adb_monitor.ps1#L302-L314) [adb_monitor.ps1 L3839–3860](https://github.com/odyn1982/ADB-MONITOR/blob/eff3d8be659312f8bdc5935fc9170e030d2ee97e/adb_monitor.ps1#L3839-L3860) [adb_monitor.ps1 L7332–7340](https://github.com/odyn1982/ADB-MONITOR/blob/eff3d8be659312f8bdc5935fc9170e030d2ee97e/adb_monitor.ps1#L7332-L7340) [adb_monitor.ps1 L7376–7428](https://github.com/odyn1982/ADB-MONITOR/blob/eff3d8be659312f8bdc5935fc9170e030d2ee97e/adb_monitor.ps1#L7376-L7428)

**Dowód i przyczyna** — Pair-AdbWifi11 sprawdza głównie obecność danych. Po poprawnym pair i nieudanym connect wyświetla PairOkOnlyBody sugerujące automatyczne połączenie. Wykrywanie mDNS rozróżnia typy usług, lecz parser przyjmuje wyłącznie określoną postać IPv4.

```powershell
# L3857
Show-Balloon (T "PairOkOnlyTitle") (T "PairOkOnlyBody" @($pairAddr)) ([System.Windows.Forms.ToolTipIcon]::Info)
```

**Wpływ** — Użytkownik może ponownie generować kod, choć urządzenie jest już sparowane. Brak wykrycia nie wyjaśnia, czy problemem jest sieć czy format.

**Wdrożenie** — Walidować sześć cyfr, adres i zakres portu. Preferować wykrycie usługi połączenia, zachować ręczny wariant. Po błędzie pokazać „Sparowano, nie połączono” i ponowić wyłącznie połączenie. Nie przechowywać kodu w historii.

**Odbiór i regresja** — Symulacja dwóch portów, mDNS niedostępnego, złego kodu i nieudanego connect. Ponowienie po sukcesie parowania nie wymaga kodu.

Nakład **S** · ryzyko wdrożenia **niskie** · zależności — PRODUCT-003.

#### PRODUCT-005 · Brak trwałego widoku stanu operacji

**Ważne · Product · Potwierdzone w kodzie**
[adb_monitor.ps1 L1975–1992](https://github.com/odyn1982/ADB-MONITOR/blob/eff3d8be659312f8bdc5935fc9170e030d2ee97e/adb_monitor.ps1#L1975-L1992) [adb_monitor.ps1 L3464–3472](https://github.com/odyn1982/ADB-MONITOR/blob/eff3d8be659312f8bdc5935fc9170e030d2ee97e/adb_monitor.ps1#L3464-L3472) [adb_monitor.ps1 L7433–7521](https://github.com/odyn1982/ADB-MONITOR/blob/eff3d8be659312f8bdc5935fc9170e030d2ee97e/adb_monitor.ps1#L7433-L7521) [adb_monitor.ps1 L4697–4702](https://github.com/odyn1982/ADB-MONITOR/blob/eff3d8be659312f8bdc5935fc9170e030d2ee97e/adb_monitor.ps1#L4697-L4702)

**Dowód i przyczyna** — BgTasks zawiera numer kroku i wyniki, ale menu nie udostępnia wspólnej listy. Krótkie powiadomienie może być jedyną informacją. Są osobne przełączniki nagrania i logcat, bez wspólnego modelu anulowania.

```powershell
# L1990
$script:BgTasks.Add($task)
```

**Wpływ** — Po przeoczeniu powiadomienia użytkownik nie wie, czy ponowić czynność. Aktualizacja może być niedostępna bez wskazania konkretnego zadania.

**Wdrożenie** — Dodać panel z celem, czasem, krokiem, ostatnim wynikiem i akcją otwarcia pliku. Zostawić 20 ostatnich zdarzeń w pamięci, bez treści poleceń i schowka. Anulować tylko bezpieczne etapy. Dla OTA pokazać ograniczenia zamiast uniwersalnego przerwania.

**Odbiór i regresja** — Przy wyłączonych toastach można wskazać wynik i cel każdej partii oraz poznać przyczynę blokady aktualizacji w maksymalnie dwóch akcjach.

Nakład **M** · ryzyko wdrożenia **średnie** · zależności — TECH-001.

#### UX-002 · Menedżer przycina przyciski i nie reaguje na resize

**Ważne · UI/UX · Potwierdzone testem**
[adb_monitor.ps1 L4280–4403](https://github.com/odyn1982/ADB-MONITOR/blob/eff3d8be659312f8bdc5935fc9170e030d2ee97e/adb_monitor.ps1#L4280-L4403) [adb_monitor.ps1 L4579–4587](https://github.com/odyn1982/ADB-MONITOR/blob/eff3d8be659312f8bdc5935fc9170e030d2ee97e/adb_monitor.ps1#L4579-L4587)

**Dowód i przyczyna** — W Show-AppManagerDialog ustawiono zewnętrzne Size 660 × 580. Obszar klienta wyniósł 644 × 541. Przycisk Zamknij zaczyna się na y=516 i ma 30 px wysokości. Brakuje 5 px w obu językach. Po zmianie na 500 × 400 aż 16 z 18 kontrolek wystawało co najmniej częściowo.

```powershell
# L4356
$btnClose.Location = New-Object System.Drawing.Point(532, 516)
```

**Wpływ** — Powiększenie nie wykorzystuje miejsca, zmniejszenie odcina elementy. Wiele przycisków ma identyczną wagę, w tym Eksportuj i Wyczyść dane.

**Wdrożenie** — Doraźnie ClientSize 644 × 558 i MinimumSize uwzględniające obramowanie. Docelowo elastyczna lista i przewijane akcje zgodnie z §9. Operacje destrukcyjne przenieść do odrębnej sekcji. Zachować Esc.

**Odbiór i regresja** — Test Bounds wszystkich widocznych kontrolek po layout w PL i EN. Przy ograniczonym obszarze każda akcja osiągalna przewijaniem oraz Tab. Brak obciętych krawędzi.

Nakład **M** · ryzyko wdrożenia **niskie** · zależności — brak.

#### UX-003 · Gęsty instalator i ucięta opcja uruchomienia

**Ważne · UI/UX · Potwierdzone testem**
[Install_ADB_Monitor.bat L573–595](https://github.com/odyn1982/ADB-MONITOR/blob/eff3d8be659312f8bdc5935fc9170e030d2ee97e/Install_ADB_Monitor.bat#L573-L595) [Install_ADB_Monitor.bat L656–769](https://github.com/odyn1982/ADB-MONITOR/blob/eff3d8be659312f8bdc5935fc9170e030d2ee97e/Install_ADB_Monitor.bat#L656-L769) [Install_ADB_Monitor.bat L780–825](https://github.com/odyn1982/ADB-MONITOR/blob/eff3d8be659312f8bdc5935fc9170e030d2ee97e/Install_ADB_Monitor.bat#L780-L825) [Install_ADB_Monitor.bat L841–881](https://github.com/odyn1982/ADB-MONITOR/blob/eff3d8be659312f8bdc5935fc9170e030d2ee97e/Install_ADB_Monitor.bat#L841-L881)

**Dowód i przyczyna** — Polska etykieta ChkLaunch w polu 274 × 21 traci końcówkę przy 96 DPI. Wariant EN mieści się. Nagłówek o szerokości 620 w kliencie 604 ma kontrolowane przycięcie tła. Nie uznaję tego za utratę treści.

```powershell
# L799
$chkLaunch.Size = New-Object System.Drawing.Size(274, 21)
```

**Wpływ** — Ustawienia wymagane i dodatkowe narzędzia konkurują o miejsce. Opcja autostartu i uruchomienia jest domyślnie zaznaczona.

**Wdrożenie** — Skrócić ChkLaunch do „Uruchom po instalacji”. Zostawić ADB i instalację na pierwszym ekranie, narzędzia dodatkowe za rozwijanym przyciskiem. Dock Top dla nagłówka i AutoSize dla opcji. Pokazać podsumowanie autostartu.

**Odbiór i regresja** — Oba języki, mały ekran i długie ścieżki. Pełny tekst i dostęp do Instaluj bez ukrytych zależności. Wersja przenośna nie proponuje niedostępnych opcji.

Nakład **S** · ryzyko wdrożenia **niskie** · zależności — test widoków.

#### UX-004 · Stan zgodności APK nie zmienia domyślnej akcji

**Ważne · UI/UX · Potwierdzone testem**
[adb_monitor.ps1 L5906–5967](https://github.com/odyn1982/ADB-MONITOR/blob/eff3d8be659312f8bdc5935fc9170e030d2ee97e/adb_monitor.ps1#L5906-L5967) [adb_monitor.ps1 L5852–5860](https://github.com/odyn1982/ADB-MONITOR/blob/eff3d8be659312f8bdc5935fc9170e030d2ee97e/adb_monitor.ps1#L5852-L5860)

**Dowód i przyczyna** — Przy minSdk 35 i SDK 33 widok pokazuje czerwone ostrzeżenie, a AcceptButton nadal wskazuje Instaluj. W próbce bez ikony pozostało puste 72 × 72, pole pojedynczego uprawnienia zajmuje 190 px. Ekran nie identyfikuje telefonu serialem.

```powershell
# L5959
$form.AcceptButton = $btnOk
```

**Wpływ** — Enter prowadzi do przewidywalnie nieudanej czynności. To ryzyko niepotrzebnej próby, nie dowód zainstalowania niezgodnego pakietu.

**Wdrożenie** — W stanie jednoznacznej niezgodności wyłączyć Instaluj i zaoferować wybór zgodnej wersji. Przy nieznanych danych domyślnie Anuluj. Dodać urządzenie i profil, zwijać puste sekcje. Ostrzeżenie tekstowe i ikona muszą działać bez koloru.

**Odbiór i regresja** — Próby 33/35, 35/35, nieznany SDK, brak ikony, 0 i 100 uprawnień. Enter nie uruchamia operacji przy sprzecznych danych.

Nakład **S** · ryzyko wdrożenia **niskie** · zależności — PRODUCT-002.

#### UX-005 · Nawigacja i obsługa klawiaturą wymagają uproszczenia

**Ważne · UI/UX · Potwierdzone w kodzie**
[adb_monitor.ps1 L3074–3293](https://github.com/odyn1982/ADB-MONITOR/blob/eff3d8be659312f8bdc5935fc9170e030d2ee97e/adb_monitor.ps1#L3074-L3293) [adb_monitor.ps1 L3412–3415](https://github.com/odyn1982/ADB-MONITOR/blob/eff3d8be659312f8bdc5935fc9170e030d2ee97e/adb_monitor.ps1#L3412-L3415) [adb_monitor.ps1 L4286–4359](https://github.com/odyn1982/ADB-MONITOR/blob/eff3d8be659312f8bdc5935fc9170e030d2ee97e/adb_monitor.ps1#L4286-L4359) [adb_monitor.ps1 L6069–6110](https://github.com/odyn1982/ADB-MONITOR/blob/eff3d8be659312f8bdc5935fc9170e030d2ee97e/adb_monitor.ps1#L6069-L6110)

**Dowód i przyczyna** — 16 pozycji i cztery separatory w menu, do trzech poziomów wyboru. Tekst dymka skracany po 60 znakach. Okno drop opiera się na przeciąganiu. W kodzie głównym brak jawnego TabIndex i AccessibleName, co nie wyklucza automatycznych nazw systemowych. Zamknij jest dodane przed częścią akcji.

```powershell
# L3413
if ($text.Length -gt 63) { $text = $text.Substring(0, 60) + "..." }
```

**Wpływ** — Wartość statusu maleje przy długich nazwach. Użytkownik klawiatury musi znać alternatywne ścieżki. Kolejność fokusu wymaga testu.

**Wdrożenie** — Status zaczynać od krótkiego identyfikatora. Panel z najczęstszymi akcjami, jawne etykiety, Alt i Tab, Ctrl+F dla filtrowania, przycisk wyboru pliku obok drop. Nie wymuszać TopMost w każdym oknie.

**Odbiór i regresja** — Zakończyć UF-06, 08, 10, 12 bez myszy. Narrator odczytuje urządzenie i przeznaczenie pól. Długa nazwa nie wypiera informacji o celu.

Nakład **M** · ryzyko wdrożenia **średnie** · zależności — PRODUCT-001.

#### UX-008 · Wskaźnik kondycji opisany w PL jako zużycie

**Ważne · UI/UX · Potwierdzone w kodzie**
[adb_monitor.ps1 L625](https://github.com/odyn1982/ADB-MONITOR/blob/eff3d8be659312f8bdc5935fc9170e030d2ee97e/adb_monitor.ps1#L625) [adb_monitor.ps1 L1249](https://github.com/odyn1982/ADB-MONITOR/blob/eff3d8be659312f8bdc5935fc9170e030d2ee97e/adb_monitor.ps1#L1249) [adb_monitor.ps1 L6356–6359](https://github.com/odyn1982/ADB-MONITOR/blob/eff3d8be659312f8bdc5935fc9170e030d2ee97e/adb_monitor.ps1#L6356-L6359) [adb_monitor.ps1 L6386](https://github.com/odyn1982/ADB-MONITOR/blob/eff3d8be659312f8bdc5935fc9170e030d2ee97e/adb_monitor.ps1#L6386) [tests/AdbMonitor.Tests.ps1 L181–202](https://github.com/odyn1982/ADB-MONITOR/blob/eff3d8be659312f8bdc5935fc9170e030d2ee97e/tests/AdbMonitor.Tests.ps1#L181-L202)

**Dowód i przyczyna** — ConvertFrom-BatteryHealth liczy FullMah / DesignMah. W teście 4300/5000 daje 86. EN pokazuje Health, PL „Zużycie (pełna/fabr.)”. Dodatkowo mapy Good i Charging w [adb_monitor.ps1 L6332–6338](https://github.com/odyn1982/ADB-MONITOR/blob/eff3d8be659312f8bdc5935fc9170e030d2ee97e/adb_monitor.ps1#L6332-L6338) są po angielsku.

```powershell
# L6357
$ratio = [double]$r.FullMah / [double]$r.DesignMah
```

**Wpływ** — Użytkownik może odczytać 86% zachowanej pojemności jako 86% utraty. Równość kluczy nie wykrywa sprzeczności znaczenia.

**Wdrożenie** — Zachować wzór i zmienić PL na „Kondycja (pojemność względem fabrycznej)”, EN na „Health (full vs design capacity)”. Lokalizować nazwy stanów po kodzie liczbowym przy wyświetlaniu.

**Odbiór i regresja** — Dla próbki 4300/5000 obie wersje pokazują 86% kondycji. Dla braku danych wyświetlać „brak odczytu”.

Nakład **XS** · ryzyko wdrożenia **niskie** · zależności — brak.

#### TECH-011 · Rozproszone zależności i ciche błędy zapisu

**Ważne · Tech · Potwierdzone w kodzie**
[adb_monitor.ps1 L1468–1521](https://github.com/odyn1982/ADB-MONITOR/blob/eff3d8be659312f8bdc5935fc9170e030d2ee97e/adb_monitor.ps1#L1468-L1521) [adb_monitor.ps1 L3404–3410](https://github.com/odyn1982/ADB-MONITOR/blob/eff3d8be659312f8bdc5935fc9170e030d2ee97e/adb_monitor.ps1#L3404-L3410) [adb_monitor.ps1 L7273–7282](https://github.com/odyn1982/ADB-MONITOR/blob/eff3d8be659312f8bdc5935fc9170e030d2ee97e/adb_monitor.ps1#L7273-L7282) [.github/workflows/ci.yml L24–40](https://github.com/odyn1982/ADB-MONITOR/blob/eff3d8be659312f8bdc5935fc9170e030d2ee97e/.github/workflows/ci.yml#L24-L40)

**Dowód i przyczyna** — W 8036 wierszach występuje 127 różnych nazw ze scope script, liczonych leksykalnie bez względu na wielkość liter. Save-MonitorConfig wywołuje Set-Content bez jawnego ErrorAction Stop i nie przekazuje wyniku. Interfejs ogłasza zapis. CI filtruje tylko Error.

```powershell
# L1520
Set-Content -LiteralPath $script:MonitorConfigFile -Value $lines -Force -Encoding UTF8
```

**Wpływ** — Po nieudanym zapisie opcja może wyglądać na trwałą do ponownego uruchomienia. Zmiana zależności wymaga znajomości kodu wielu funkcji.

**Wdrożenie** — Zwracać jawny wynik zapisu do pliku tymczasowego z podmianą po walidacji. Zgłaszać stan „tylko na tę sesję”. Wydzielić ustawienia i test ich odczytu. CI ma blokować nowe nierozpatrzone błędy I/O zamiast wymagać jednoczesnej zmiany wszystkich parametrów pozycyjnych.

**Odbiór i regresja** — Katalog tylko do odczytu, zły format i brak miejsca. Poprzedni plik pozostaje poprawny. Po restarcie użytkownik wie, czy preferencje przetrwają.

Nakład **M** · ryzyko wdrożenia **średnie** · zależności — brak.

### 🟢 Usprawnienia — Nice-to-have

#### PRODUCT-006 · Dwa wejścia prowadzą do tego samego menedżera

**Usprawnienia · Product · Potwierdzone w kodzie**
[adb_monitor.ps1 L244–246](https://github.com/odyn1982/ADB-MONITOR/blob/eff3d8be659312f8bdc5935fc9170e030d2ee97e/adb_monitor.ps1#L244-L246) [adb_monitor.ps1 L7827–7828](https://github.com/odyn1982/ADB-MONITOR/blob/eff3d8be659312f8bdc5935fc9170e030d2ee97e/adb_monitor.ps1#L7827-L7828)

**Dowód i przyczyna** — Menedżer i Szybki eksport APK wywołują identyczne Show-AppManagerDialog 0.

```powershell
# L7828
$itemPullApk.Add_Click({ Show-AppManagerDialog 0 })
```

**Wpływ** — Użytkownik oczekuje krótszej drogi i ponownie szuka przycisku.

**Wdrożenie** — Połączyć w „Aplikacje i eksport APK” albo przekazać tryb Export z fokusem filtra i Enter otwierającym potwierdzenie eksportu.

**Odbiór i regresja** — Jedna jednoznaczna ścieżka albo wariant skrócony o minimum jedną interakcję. Bez domyślnego wyboru pierwszego pakietu.

Nakład **XS** · ryzyko wdrożenia **niskie** · zależności — UX-002.

#### UX-006 · Po zmianie języka otwarte okno drop zachowuje stary tekst

**Usprawnienia · UI/UX · Potwierdzone w kodzie**
[adb_monitor.ps1 L3373–3409](https://github.com/odyn1982/ADB-MONITOR/blob/eff3d8be659312f8bdc5935fc9170e030d2ee97e/adb_monitor.ps1#L3373-L3409) [adb_monitor.ps1 L6074–6088](https://github.com/odyn1982/ADB-MONITOR/blob/eff3d8be659312f8bdc5935fc9170e030d2ee97e/adb_monitor.ps1#L6074-L6088)

**Dowód i przyczyna** — Apply-UiLanguage przechodzi przez elementy menu. Tytuł i wskazówka niemodalnego okna są ustawiane przy tworzeniu, a kolejne wywołanie tylko aktywuje istniejącą instancję.

```powershell
# L6085
$lbl.Text = T "DropHint"
```

**Wpływ** — Niespójność języka do zamknięcia okna.

**Wdrożenie** — Nadać etykiecie Name DropHint i aktualizować tytuł oraz Controls[„DropHint”].Text we wspólnej funkcji Refresh-DropLanguage. Odświeżyć również wyświetlane statusy z danych zamiast zapamiętanych tłumaczeń.

**Odbiór i regresja** — PL → EN → PL przy otwartym oknie i uruchomionym nagrywaniu. Etykiety zmieniają się bez utraty stanu i bez duplikacji obsługi zdarzeń.

Nakład **XS** · ryzyko wdrożenia **niskie** · zależności — brak.

#### UX-007 · Ujednolicenie warstwy wizualnej

**Usprawnienia · UI/UX · Hipoteza projektowa**
[Install_ADB_Monitor.bat L584–609](https://github.com/odyn1982/ADB-MONITOR/blob/eff3d8be659312f8bdc5935fc9170e030d2ee97e/Install_ADB_Monitor.bat#L584-L609) [adb_monitor.ps1 L4317–4321](https://github.com/odyn1982/ADB-MONITOR/blob/eff3d8be659312f8bdc5935fc9170e030d2ee97e/adb_monitor.ps1#L4317-L4321) [adb_monitor.ps1 L6290–6321](https://github.com/odyn1982/ADB-MONITOR/blob/eff3d8be659312f8bdc5935fc9170e030d2ee97e/adb_monitor.ps1#L6290-L6321)

**Dowód i przyczyna** — Instalator korzysta z Segoe UI i zielonego nagłówka, dwa odtworzone okna programu mają Microsoft Sans Serif. Lista pakietów ma Consolas. To rzeczywista różnica, jej wpływ na odbiór wymaga walidacji.

```powershell
# L584
$form.Font = New-Object System.Drawing.Font("Segoe UI", 9)
```

**Wpływ** — Role tytułu, opisu i przycisku mogą być mniej czytelne, gdy wszystkie akcje wyglądają podobnie.

**Wdrożenie** — Pilotaż wspólnego stylu w menedżerze i podglądzie APK. Zachować monospace dla danych technicznych. Porównać prototyp z obecnymi widokami na tych samych zadaniach.

**Odbiór i regresja** — W badaniu 5 osób co najmniej 4 wskażą główną akcję i cel w 5 s. Jest to proponowany próg, nie wynik badania.

Nakład **M** · ryzyko wdrożenia **niskie** · zależności — UX-002, UX-004.

## 6. Poprawki do wdrożenia i powtórzenie prób

**Próba kontrolna.** W Windows PowerShell 5.1 te same osiem asercji po minimalnych podmianach w pamięci uzyskało **8/8**. Wariant Candidate zmienia jedynie tekst wybranych funkcji załadowanych przez AST na potrzeby testu. To eksperyment dla tego konkretnego SHA, nie gotowa łatka ani potwierdzenie wszystkich kryteriów akceptacji. Nie sprawdza realnych procesów, użytkowników Androida, komunikacji sieciowej ani całej maszyny stanów. Nie uruchamiano zestawu 31 testów na zintegrowanej poprawce.

### TECH-001 • naprawa w trzech miejscach

```diff
@@ Stop-AllBackgroundAdbTasks
-    foreach ($task in @($script:BgTasks)) {
+    foreach ($task in $script:BgTasks.ToArray()) {
@@ Update-BackgroundAdbTasks
-    foreach ($task in @($script:BgTasks)) {
+    foreach ($task in $script:BgTasks.ToArray()) {
@@ Complete-AdbChain
-    $results = @($task.Results)
+    $results = @($task.Results | ForEach-Object { $_ })
```

Kopia jest potrzebna, bo pętla usuwa zakończone zadania. Trzeci fragment zachowuje obsługę zwykłej tablicy tworzonej podczas wyjścia. Po zmianie sprawdzić również, czy StopOnError przerywa przy nieudanym starcie procesu i nieznanym kodzie. Aktualne [adb_monitor.ps1 L2034–2044](https://github.com/odyn1982/ADB-MONITOR/blob/eff3d8be659312f8bdc5935fc9170e030d2ee97e/adb_monitor.ps1#L2034-L2044) sprawdza niezerowy, znany kod. Dla każdej operacji zmieniającej stan błąd uruchomienia ma kończyć łańcuch. Przed kolejnym krokiem ponownie sprawdzić cel. Osobna ścieżka `finally` ma zawsze sprzątać ikonę, timery i formularze.

### TECH-002 • właściwe odczytanie wyniku

```powershell
# Save-AppLogcat, w istniejacym try
$r = Invoke-AdbUtf8 "-s `"$serial`" logcat -d -v threadtime --pid=$($pids[0])" 30000
if (-not $r.Success) { throw $r.Error }
$text = $r.Output
# Dalej zapis naglowka i $text

# Show-AppPermissionsDialog, przed utworzeniem formularza
$r = Invoke-AdbUtf8 "-s `"$serial`" shell dumpsys package $pkg" 20000
if (-not $r.Success) {
    Show-Balloon (T "PermTitle") $r.Error ([Windows.Forms.ToolTipIcon]::Warning)
    return
}
$perms = @(ConvertFrom-RuntimePermissions $r.Output)
```

Następnie rozszerzyć wynik Invoke-AdbUtf8 o ExitCode, DurationMs i flagę kompletności strumieni. Get-TaskText obecnie nie odróżnia przekroczenia czasu od pustego wyniku [adb_monitor.ps1 L1922–1928](https://github.com/odyn1982/ADB-MONITOR/blob/eff3d8be659312f8bdc5935fc9170e030d2ee97e/adb_monitor.ps1#L1922-L1928). Do UI przekazywać krótki, zlokalizowany opis, surowe szczegóły pozostawić w lokalnej diagnostyce po redakcji.

### TECH-003 i TECH-006 • zasady własności

```powershell
# Stop-LiveLogcat. $part to unikalny plik obok $finalFile.
# Wywolac po zamknieciu wszystkich strumieni. Bledy zachowuja .raw.
if ((Get-Item -LiteralPath $part -ErrorAction Stop).Length -ne $expectedBytes) {
    throw (T "LogIncomplete")
}
[System.IO.File]::Move($part, $finalFile)
$published = $true
# W finally usuwac .raw tylko przy $published -eq $true.
```

Ustawić `$published = $false` przed try. Wyliczyć expectedBytes z długości rzeczywiście zapisanej zakodowanej sekcji nagłówka i stabilnego źródła po zatrzymaniu producenta. Dodać klucz LogIncomplete do PL/EN. Podobnie zabezpieczyć nazwy z dokładnością do sekundy w [adb_monitor.ps1 L3871–3889](https://github.com/odyn1982/ADB-MONITOR/blob/eff3d8be659312f8bdc5935fc9170e030d2ee97e/adb_monitor.ps1#L3871-L3889) i [adb_monitor.ps1 L4247–4264](https://github.com/odyn1982/ADB-MONITOR/blob/eff3d8be659312f8bdc5935fc9170e030d2ee97e/adb_monitor.ps1#L4247-L4264), aby pomyłkowo nie nadpisać lub nie usunąć wcześniejszego eksportu.

```powershell
# Get-Sha256FromChecksumText, po petli szukajacej zgodnej nazwy.
# allowBareHash = $true tylko dla dokladnego <asset>.sha256.
if ($allowBareHash -and $lines.Count -eq 1 -and
    $lines[0].Trim() -match '^[0-9a-fA-F]{64}$') {
    return $lines[0].Trim().ToLowerInvariant()
}
return $null
```

Rozszerzyć sygnaturę o `[bool]$allowBareHash` i przekazać typ źródła z Get-ReleaseAssetSha256. Wariant eksperymentalny sprawdza tylko zgodność samej linii, bez dodatkowego parametru. Przy braku sumy aplikacja pyta z domyślną odmową [adb_monitor.ps1 L4987–5007](https://github.com/odyn1982/ADB-MONITOR/blob/eff3d8be659312f8bdc5935fc9170e030d2ee97e/adb_monitor.ps1#L4987-L5007). Utrzymać tę ochronę przy ręcznym pobieraniu, a dla automatycznej podmiany wymagać zweryfikowanego zasobu.

### PRODUCT-001 • warunek wykonania

```powershell
# Funkcja czysta. Session powstaje po swiezym odczycie celu.
function Test-OperationTarget($job, $session) {
    return ($null -ne $session -and $session.Online -and
        -not [string]::IsNullOrWhiteSpace($job.Serial) -and
        $job.Serial -ceq $session.Serial -and
        $null -ne $job.Generation -and $job.Generation -eq $session.Generation -and
        $null -ne $job.UserId -and $job.UserId -eq $session.UserId)
}
```

To warunek dla operacji profilowych. Operacje obejmujące cały telefon powinny mieć jawny zakres Device i odrębne potwierdzenie. Zwiększać generację przy utracie lub zmianie połączenia. Wynik opóźnionego odczytu zachować w historii pierwotnego zadania, bez wpisywania do bieżącego statusu. Wariant Candidate wymusza tylko odświeżenie po zmianie serialu, co usuwa niespójny napis, ale nie wystarcza do zabezpieczenia celu.

### Reprodukcja Pester 5

W czystym katalogu umieścić zatwierdzone źródła w src i testy z pakietu obok src. Użyć Windows PowerShell 5.1 w oddzielnym procesie. Skrypty testowe wczytują wyłącznie określone funkcje. Nie uruchamiają głównego skryptu ani instalatora. Poniższe polecenia zakładają dostępny Pester 5.7.1. Wywołać kolejno dla trzech ścieżek, każdorazowo w świeżej sesji.

```powershell
Import-Module Pester -RequiredVersion 5.7.1
$cfg = New-PesterConfiguration
$cfg.TestRegistry.Enabled = $false
$cfg.Run.Path = './Audit.Tests.ps1' # lub ./src/tests albo ./Candidate.Tests.ps1
Invoke-Pester -Configuration $cfg
```

Przykład z dodatkowego zestawu po przygotowaniu atrap w BeforeAll i BeforeEach.

```powershell
It 'TECH-001 zatrzymuje pusta kolejke' {
    { Stop-AllBackgroundAdbTasks } | Should -Not -Throw
}
It 'TECH-002 otwiera okno dla wyniku z uprawnieniami' {
    Show-AppPermissionsDialog 'A' 'org.example'
    $script:opened | Should -BeTrue
}
```

Pełna wersja w [Audit.Tests.ps1](Audit.Tests.ps1.txt) zawiera też próbę dla nieistniejącego katalogu. Zmienna TestDrive wskazuje tymczasowy katalog Pester. Po naprawie w repozytorium należy uruchamiać **oryginalne asercje na właściwym kodzie**, bez zastępowania funkcji wersją Candidate.

## 7. Audyt funkcjonalny

### Dla kogo aplikacja ma największą wartość

Hipotezy o częstotliwości wymagają obserwacji użytkowników. Nie ma podstaw do podawania odsetka wykorzystania funkcji ani liczby minut oszczędzanych dziennie.

| Osoba | Zadanie i częstotliwość | Wiedza | Wartość i bariera |
|---|---|---|---|
| Okazjonalny użytkownik | Przesłanie pliku, zrzut, co pewien czas | mała | Brak konieczności pamiętania składni. Trudne rozróżnienie MTP, ADB i parowania |
| Zaawansowany użytkownik | Aplikacje, bateria, scrcpy, codziennie | średnia | Skróty i automatyzacja. Ryzyko zmiany niewłaściwego profilu |
| Programista | Instalacja, logcat, porty, wielokrotnie dziennie | wysoka | Krótka droga do diagnostyki. Błędne logi i restart współdzielonego serwera |
| Tester | Rejestracja i reprodukcja awarii, każda sesja | średnia | Nagrania i raporty. Ryzyko utraty materiału po błędzie zapisu |
| Operator wielu telefonów | Zmiana celu, każda partia | wysoka | Wybór serialu istnieje. Nie można zaufać wszystkim ścieżkom po zmianie |
| Osoba automatyzująca ładowanie | Reguła pracuje stale | średnia lub wysoka | Histereza i powiadomienia. Niepewność wznowienia po awarii |

W pierwszej minucie instalator tłumaczy zakres produktu, ale po przejściu do zasobnika użytkownik musi wiedzieć, jak odszukać ikonę i otworzyć menu. Pokazać jednorazową instrukcję z aktywnym celem i trzema zadaniami. Najwięcej interakcji oszczędzają stała obserwacja połączenia oraz zrzut do pliku i schowka. Dla powtarzalnego instalowania i logowania przewaga nad terminalem zależy od usunięcia TECH-001/002/003.

### Inwentaryzacja możliwości

Klasa określa dominującą rolę lub obecny stan. Zależności i ograniczenia dotyczą wersji z podanego SHA.

| Funkcja | Klasa | Ocena i decyzja |
|---|---|---|
| Zasobnik, stany USB, offline, unauthorized, ponowienie | Core | Zachować [adb_monitor.ps1 L7581–7775](https://github.com/odyn1982/ADB-MONITOR/blob/eff3d8be659312f8bdc5935fc9170e030d2ee97e/adb_monitor.ps1#L7581-L7775). Pokazywać także niegotowe urządzenia obok gotowych |
| Wybór celu, USB i Wi-Fi | Incomplete | Ręczny wybór jest, wymaga spójnej obsługi utraty urządzenia |
| MTP, karta i DCIM | Optional | Wspólny wybór zasobu, bez domyślnego pierwszego telefonu |
| Wi-Fi, kod, mDNS | Core | Połączyć w jeden przepływ z osobnymi wynikami etapów |
| Schowek, URL, pliki, drop | Core | Ostrzec przed transliteracją i ograniczeniami. Nie ujawniać prywatnego URL w dymku [adb_monitor.ps1 L3536–3601](https://github.com/odyn1982/ADB-MONITOR/blob/eff3d8be659312f8bdc5935fc9170e030d2ee97e/adb_monitor.ps1#L3536-L3601) |
| Ekran i scrcpy | Core | Standard, ekran wygaszony, oszczędny i MP4 [adb_monitor.ps1 L3934–3970](https://github.com/odyn1982/ADB-MONITOR/blob/eff3d8be659312f8bdc5935fc9170e030d2ee97e/adb_monitor.ps1#L3934-L3970). Zachować szybki dostęp do standardu |
| Kamera, ekran wirtualny, MKV z dźwiękiem, OTG, gnirehtet | Advanced | Kontrola wersji, stan procesu i konflikt z użyciem ADB [adb_monitor.ps1 L6900–7055](https://github.com/odyn1982/ADB-MONITOR/blob/eff3d8be659312f8bdc5935fc9170e030d2ee97e/adb_monitor.ps1#L6900-L7055). OTG wymaga obecnie aktywnego serialu przy starcie |
| Zrzut, screenrecord i konwersja | Core / Optional | Zrzut bardzo praktyczny. Wyjaśnić różne limity nagrań. FFmpeg MP4, GIF, MP3 przenieść do narzędzi multimedialnych |
| APK, split, APKS, XAPK, APKM, AAB i OBB | Incomplete | Zależnie od formatu aapt2 lub bundletool i Java. Kolejka i potwierdzanie wymagają napraw |
| Lista pakietów, filtr, przywracanie, UAD, Doze | Advanced | Zachować blokady krytycznych pakietów, wskazać profil. Lista UAD jest dodatkiem, brak wpisu nie gwarantuje bezpieczeństwa |
| Uprawnienia i log pojedynczej aplikacji | Incomplete | Naprawić odczyt Output. Dla uprawnień rozdzielić profile |
| Drugi skrót do eksportu APK | Redundant | To samo wywołanie co menedżer. Połączyć |
| Pamięć podręczna, zatrzymanie, ustawienia, porty, restart i OTA | Advanced | Oddzielić od codziennych działań. Sideload już podaje serial i domyślnie odmawia [adb_monitor.ps1 L6712–6746](https://github.com/odyn1982/ADB-MONITOR/blob/eff3d8be659312f8bdc5935fc9170e030d2ee97e/adb_monitor.ps1#L6712-L6746) |
| Bateria i kondycja | Core | Zachować poziom i stan. Poprawić opis kondycji według UX-008 [adb_monitor.ps1 L6375–6386](https://github.com/odyn1982/ADB-MONITOR/blob/eff3d8be659312f8bdc5935fc9170e030d2ee97e/adb_monitor.ps1#L6375-L6386) |
| Root, gniazdka i własna komenda | Advanced | Wyraźny podgląd aktywnej metody i odzyskiwanie osobno dla każdego urządzenia |
| Shizuku, Porter i SD Maid SE | Advanced | Eksponować dopiero przy wykryciu lub w panelu zaawansowanym [adb_monitor.ps1 L2449–2739](https://github.com/odyn1982/ADB-MONITOR/blob/eff3d8be659312f8bdc5935fc9170e030d2ee97e/adb_monitor.ps1#L2449-L2739) |
| Logcat, crash, dmesg, bugreport, diagnostyka | Core / Advanced | Oddzielić raport PC od danych telefonu. Surowe logi traktować jako prywatne |
| Język, autostart, portable, aktualizacje i lokalizacje narzędzi | Core | Zachować. Jeden ekran stanu wersji narzędzi przyspieszy naprawy |
| Wspólna historia, status, bezpieczne ponawianie i anulowanie | Missing | Najważniejsza luka po naprawach poprawności |

Istniejący instalator spełnia część roli kreatora. Zamiast kolejnego kreatora dodać krótki ekran pierwszego połączenia. Priorytet mają panel, szybkie akcje, historia i diagnostyka. Ulubione, wyszukiwanie i zapamiętywanie preferencji per telefon odłożyć do badania częstotliwości. Nie przechowywać automatycznie zgód na operacje ryzykowne. Jeden widok z rozwijanymi szczegółami ograniczy koszt utrzymania dwóch osobnych trybów UI.

### 20 przepływów

W kolumnie I/G podaję szacowaną minimalną liczbę interakcji i głębokość menu dla opisanej ścieżki. Liczę otwarcie menu, każdy wybór także przez najechanie, wypełnienie pola, zatwierdzenie lub gest przeciągnięcia jako jeden krok. Nie liczę samego oczekiwania. Liczby są wyprowadzone z kodu, zależą od warunków początkowych. Czasów od użytkownika do wyniku nie mierzono. Poniższe progi to proponowane kryteria odbioru.

| ID i cel | Warunek, trasa obecna | I/G | Oczekiwanie, problem i odzyskanie | Uproszczenie i miara powodzenia |
|---|---|---:|---|---|
| UF-01 instalacja | Rozpakowany ZIP → BAT → Instaluj → OK, automatyczny start | 3+/0 | Pobieranie i wybór narzędzi. Przy braku sieci wskazać kopię lokalną | Odsłonić tylko ADB i tryb. Do 3 decyzji do pierwszego statusu w ścieżce domyślnej |
| UF-02 ścieżka ADB | Brak ADB → komunikat → wybór → otwarcie pliku | 3/0 | Anulowanie kończy proces [adb_monitor.ps1 L1913–1917](https://github.com/odyn1982/ADB-MONITOR/blob/eff3d8be659312f8bdc5935fc9170e030d2ee97e/adb_monitor.ps1#L1913-L1917). Obecnie ponowny start | Pozostać w stanie konfiguracji. Test wersji i ponowienie w tej samej sesji |
| UF-03 USB | Debugowanie włączone, znany PC → kabel | 1/0 | Tracker lub timer. Przy braku ADB odróżnić kabel i sterownik | Stan i jedna akcja pomocy, bez ręcznego restartu dla udanego połączenia |
| UF-04 autoryzacja | Nowy PC → odblokuj → zaakceptuj na telefonie | 2+/0 | Wiele urządzeń może przesłonić brak zgody. Sprawdzić ponownie | Stan każdego serialu, aktualizacja bez ręcznej zmiany wyboru |
| UF-05 Wi-Fi | Telefon w trybie parowania → Wi-Fi → Paruj → adres, kod, opcjonalny adres, OK | 6–7/2 | Pair do 10 s i connect do 6 s w kodzie. Ponowić tylko połączenie | mDNS wypełnia adres. Po poprawnym pair zero ponownych żądań kodu dla zwykłego retry |
| UF-06 wybór | Dwa telefony → Aktywne urządzenie → B | 3/2 | Odczyty możliwości. Utrata wskazanego celu wymaga wstrzymania | Przypięcie i widoczny serial. Zero rozbieżności celu w 100 przełączeniach atrapy |
| UF-07 scrcpy | Zainstalowane → Narzędzia → scrcpy → Standardowy | 4/3 | Start procesu, brak wersji. Przejść do wskazania pliku | Skrót Pokaż ekran, maks. 2 akcje przy skonfigurowanym narzędziu |
| UF-08 zrzut | Online → Narzędzia → Zrzut | 3/2 | Kopia PNG i schowek. Przy błędzie schowka wskazać zapisany plik | Skrót, 2 akcje. Osobny wynik dla każdego miejsca docelowego |
| UF-09 nagranie | Online → Szybkie → Nagrywaj, powtórz dla Stop | 6/2 | Limit 180 s, finalizacja, pobranie. Przy błędzie zachować kopię telefonu | Widoczny czas, Stop i wynik. Zero usunięć przed pełną walidacją |
| UF-10 drop APK | Szybkie → Okno drop → upuść → opcjonalny podgląd | 4–5/2 | Brak metadanych pomija okno, drugi drop może nadpisać pierwszy | Każda partia z nazwą celu, liczbą aplikacji i zgodą |
| UF-11 split | Narzędzia → APK → zaznacz zestaw → Otwórz → podgląd, jeśli dostępny | 5–6/2 | Rozpakowanie, Java, wybór części. Przy brakach wskazać zależność | Grupowanie i preflight. Wynik osobno dla pakietu oraz OBB |
| UF-12 pakiety | Narzędzia → Aplikacje → Menedżer → filtr → zaznacz → operacja → zgoda | 7–9/3 | Brak wyniku przy błędzie listowania. Odświeżyć bez utraty filtra | Wyszukiwanie z fokusem. P95 filtra poniżej 100 ms dla 500 wpisów i potwierdzony profil |
| UF-13 wyślij plik | Szybkie → Wyślij → wybierz → Otwórz | 5/2 | Przesyłanie i indeksowanie. Przy błędzie ustalić które pliki dotarły | Postęp n/N i ponowienie wyłącznie nieudanych po sprawdzeniu celu |
| UF-14 limit | Bateria → Limit → 80%, osobno konfiguracja wykonawcza | 4+/3 | Próg nie oznacza odcięcia. Przy braku możliwości zaproponować alarm | Jedna karta z metodą i statusem wznowienia. Po wyłączeniu brak porzuconego odcięcia |
| UF-15 awaria | Narzędzia → Logi → Monitoruj awarie, odtwórz problem | 4+/3 | Początkowe 3 s pomijane, zapis po ciszy. Awaryjnie użyć migawki | Widoczny stan Gotowy oraz ostatni incydent z celem. Zdarzenie po gotowości trafia do raportu |
| UF-16 eksport | Narzędzia → Logi → migawka i osobno Ustawienia → Diagnostyka | 7/3 i 2 | Dwa katalogi lub pliki do rozpoznania. Sprawdzić zawartość przed udostępnieniem | Jeden wybór zakresu i podgląd. Zero znaczników danych prywatnych w wersji publicznej |
| UF-17 aktualizacja | Ustawienia → Sprawdź → potwierdź wydanie | 4+/2 | API, suma, pobranie i restart. Przy błędzie pozostać na starej wersji | Stan blokującego zadania i możliwość powrotu. Test przerwania zachowuje działającą wersję |
| UF-18 odzyskanie | Offline → automatyczna próba lub menu → Restartuj | 0–2/1 | Restart wspólnego serwera może zakłócić inne sesje. Najpierw odczyt stanu | Celowane ponowienie, restart jako ostatnia jawna opcja. Bez zrywania zdrowej sesji |
| UF-19 język | Ustawienia → Język → EN | 4/3 | Otwarty drop pozostaje PL. Zamknąć i otworzyć ponownie | Natychmiastowa zmiana wszystkich aktywnych okien i zapis po restarcie |
| UF-20 wyjście | Menu → Zakończ | 2/1 | Oczekiwanie na pull i sprzątanie. Nie wymuszać ubicia procesu podczas zapisu | Przy aktywnej operacji wybór poczekaj lub zachowaj źródło. Pusta kolejka kończy proces w mniej niż 2 s w laboratorium |


### Pięć przepływów wymagających zmiany

Każdy diagram pokazuje obecną ścieżkę ryzyka w pierwszym wierszu, a proponowaną w drugim.

**UF-06 • urządzenia**

```mermaid
flowchart LR
  N00["Dziś — Przypięte A"] --> N01["Odłączenie A"] --> N02["Aktywne B i status A"] --> N03["Ryzyko pomyłki"]
  N10["Cel — Przypięte A"] --> N11["Odłączenie A"] --> N12["Blokada zapisu"] --> N13["Wybór B i świeży status"]
```

**UF-10 • pakiety**

```mermaid
flowchart LR
  N00["Dziś — Pliki"] --> N01["Jeden PendingDrop"] --> N02["Brak metadanych"] --> N03["Start instalacji"]
  N10["Cel — Pliki"] --> N11["Kolejka z serialem"] --> N12["Podsumowanie i wybór"] --> N13["Weryfikacja celu i zgoda"]
```

**UF-12 • uprawnienia**

```mermaid
flowchart LR
  N00["Dziś — Pakiet"] --> N01["Obiekt ADB"] --> N02["Parser tekstowy"] --> N03["Brak uprawnień"]
  N10["Cel — Pakiet"] --> N11["Sprawdzenie Success"] --> N12["Parser Output"] --> N13["Lista lub wyjaśnienie błędu"]
```

**UF-15 • logi**

```mermaid
flowchart LR
  N00["Dziś — Stop"] --> N01["Błąd zapisu"] --> N02["Usunięcie raw"] --> N03["Utracony materiał"]
  N10["Cel — Stop"] --> N11["Zapis tymczasowy"] --> N12["Weryfikacja i publikacja"] --> N13["Dopiero teraz usunięcie źródła"]
```

**UF-20 • wyjście**

```mermaid
flowchart LR
  N00["Dziś — Wyjście"] --> N01["Stop timerów"] --> N02["Wyjątek listy"] --> N03["Niepełne sprzątanie"]
  N10["Cel — Wyjście"] --> N11["Kontrola odcięć i zadań"] --> N12["Migawka kolejki"] --> N13["Zwolnienie zasobów w finally"]
```

## 8. Audyt wizualny i architektura informacji

### Materiał z WinForms

Podglądy pochodzą z bloków budujących kontrolki, bez uruchamiania handlerów instalacji i rzeczywistych narzędzi. Wykorzystano sztuczny model Pixel LAB, listę com.example i pakiet Demo. Obramowania oraz rasteryzacja zależą od środowiska Windows. Kolorów wyrenderowanego podglądu nie traktuję jako pomiaru na monitorze użytkownika. Miniatury reprezentują wersję PL, obok są pliki EN.

**Menedżer aplikacji** · [EN](apps-EN.png)

![Menedżer PL z 500 wpisami i uciętą dolną krawędzią przycisku Zamknij](apps-PL.png)

Lista jest czytelna i dominuje nad akcjami, co ułatwia wyszukanie pakietu. Problemem jest brak wizualnej granicy pomiędzy eksportem, zatrzymaniem i kasowaniem. Informacja o ryzyku UAD ma mało miejsca. Podczas dwóch uruchomień próba samego wypełnienia listy z filtrem pustym trwała 49 i 81 ms dla pierwszego przebiegu PL oraz 2 i 3 ms dla następującego EN. Wynik zależy od rozgrzania środowiska. Nie porównuje wydajności języków ani czasu pobrania pakietów z telefonu.

**Instalacja APK** · [EN](apk-EN.png)

![Podgląd APK na telefonie SDK 33 przy minimum 35](apk-PL.png)

Pozytywnie oceniam pokazanie wersji i uprawnień przed instalacją. Ostrzeżenie jest tekstowe. Przy braku ikony treść wciąż ma duży lewy margines, a akcja domyślna nie reaguje na ostrzeżenie. To najlepsze miejsce na jednoznaczną nazwę celu.

**Instalator** · [EN](installer-EN.png)

![Instalator PL przy braku wykrytych narzędzi](installer-PL.png)

Zielony pas buduje rozpoznawalność. Pierwsze spojrzenie kieruje uwagę na narzędzia, mimo że opcjonalne wiersze większości osób nie są potrzebne przy starcie. Rozdzielić sekcje „Wymagane”, „Dodatkowe narzędzia” i „Uruchamianie”. Krótki tekst przy ADB powinien rozróżniać „wykryto”, „pobierz” i „wskaż plik”.

### Pozostałe widoki i kontrolki

Poniższe oceny wynikają z implementacji. Dla pozostałych okien nie deklaruję obserwacji zachowania w działającej aplikacji.

| Widok i źródło | Ocena oraz poprawka |
|---|---|
| Ikona, dymki, toasty [adb_monitor.ps1 L1709–1761](https://github.com/odyn1982/ADB-MONITOR/blob/eff3d8be659312f8bdc5935fc9170e030d2ee97e/adb_monitor.ps1#L1709-L1761) [adb_monitor.ps1 L3412–3472](https://github.com/odyn1982/ADB-MONITOR/blob/eff3d8be659312f8bdc5935fc9170e030d2ee97e/adb_monitor.ps1#L3412-L3472) | Cztery stany i tekst, fallback balonowy. Zachować klonowanie i DestroyIcon. Testować rozpoznanie w 16/20/24/32 px i skali szarości. Nie pokazywać fragmentów URL i treści awarii na ekranie blokady |
| Show-CommandInputDialog [adb_monitor.ps1 L1640–1689](https://github.com/odyn1982/ADB-MONITOR/blob/eff3d8be659312f8bdc5935fc9170e030d2ee97e/adb_monitor.ps1#L1640-L1689) | OK i Esc, ale podpowiedź ma stałe 60 px. Wielowierszowa pomoc i walidacja w polu, własna komenda wyraźnie oznaczona jako uruchamiana lokalnie |
| Zgodność [adb_monitor.ps1 L2976–3017](https://github.com/odyn1982/ADB-MONITOR/blob/eff3d8be659312f8bdc5935fc9170e030d2ee97e/adb_monitor.ps1#L2976-L3017) oraz urządzenie [adb_monitor.ps1 L4182–4226](https://github.com/odyn1982/ADB-MONITOR/blob/eff3d8be659312f8bdc5935fc9170e030d2ee97e/adb_monitor.ps1#L4182-L4226) | Anchory i kopiowanie są dobrą podstawą. Widok ogólny powinien na początku pokazać model, serial, SDK, stan transportu i dostępne naprawy |
| Parowanie [adb_monitor.ps1 L3758–3859](https://github.com/odyn1982/ADB-MONITOR/blob/eff3d8be659312f8bdc5935fc9170e030d2ee97e/adb_monitor.ps1#L3758-L3859) i mDNS [adb_monitor.ps1 L7343–7428](https://github.com/odyn1982/ADB-MONITOR/blob/eff3d8be659312f8bdc5935fc9170e030d2ee97e/adb_monitor.ps1#L7343-L7428) | Oddzielne porty są opisane, lecz wymagają wiedzy. Wspólne okno z numerowanymi krokami i wykrywaniem, oddzielny błąd połączenia |
| FFmpeg [adb_monitor.ps1 L3995–4045](https://github.com/odyn1982/ADB-MONITOR/blob/eff3d8be659312f8bdc5935fc9170e030d2ee97e/adb_monitor.ps1#L3995-L4045) | Trzy radiobuttony upraszczają wybór. Długie nazwy skracać pośrodku i pokazać pełną ścieżkę wyjściową w podpowiedzi |
| Drop [adb_monitor.ps1 L6069–6119](https://github.com/odyn1982/ADB-MONITOR/blob/eff3d8be659312f8bdc5935fc9170e030d2ee97e/adb_monitor.ps1#L6069-L6119) | Dock Fill i prosta instrukcja. Dodać cel, liczbę oczekujących partii i przycisk Wybierz pliki |
| Raport i kondycja [adb_monitor.ps1 L6289–6328](https://github.com/odyn1982/ADB-MONITOR/blob/eff3d8be659312f8bdc5935fc9170e030d2ee97e/adb_monitor.ps1#L6289-L6328) [adb_monitor.ps1 L6363–6391](https://github.com/odyn1982/ADB-MONITOR/blob/eff3d8be659312f8bdc5935fc9170e030d2ee97e/adb_monitor.ps1#L6363-L6391) | Wspólny formularz raportu z możliwością kopiowania. Oddzielić wynik od surowych danych i 0 od „brak odczytu” |
| Uprawnienia [adb_monitor.ps1 L6495–6553](https://github.com/odyn1982/ADB-MONITOR/blob/eff3d8be659312f8bdc5935fc9170e030d2ee97e/adb_monitor.ps1#L6495-L6553) | Po TECH-002 pokazywać różnicę przed zapisem oraz wynik każdej pozycji. Lista i przyciski wymagają Dock lub Anchor |
| Porty [adb_monitor.ps1 L6583–6709](https://github.com/odyn1982/ADB-MONITOR/blob/eff3d8be659312f8bdc5935fc9170e030d2ee97e/adb_monitor.ps1#L6583-L6709) | Walidacja liczb to zaleta. Dwa podobne pola po 64 px wymagają osobnych etykiet PC i Telefon oraz kierunku ze strzałką i tekstem |
| Smart plug [adb_monitor.ps1 L7153–7284](https://github.com/odyn1982/ADB-MONITOR/blob/eff3d8be659312f8bdc5935fc9170e030d2ee97e/adb_monitor.ps1#L7153-L7284) | Pole hasła maskowane. Pokazywać wymogi danego typu, odsunąć fizyczne Test wyłącz od zapisu i opisać cel. Zmiana hosta unieważnia stary token |
| Aktualizacja [adb_monitor.ps1 L4936–5058](https://github.com/odyn1982/ADB-MONITOR/blob/eff3d8be659312f8bdc5935fc9170e030d2ee97e/adb_monitor.ps1#L4936-L5058) i OTA [adb_monitor.ps1 L6712–6746](https://github.com/odyn1982/ADB-MONITOR/blob/eff3d8be659312f8bdc5935fc9170e030d2ee97e/adb_monitor.ps1#L6712-L6746) | Zachować domyślną odmowę przy braku sumy oraz jawny serial w potwierdzeniu OTA. Rozróżnić wysłanie pliku, wynik recovery i wynik aktualizacji programu |

### Obecne drzewo menu

Odtworzone z [adb_monitor.ps1 L3025–3066](https://github.com/odyn1982/ADB-MONITOR/blob/eff3d8be659312f8bdc5935fc9170e030d2ee97e/adb_monitor.ps1#L3025-L3066) i [adb_monitor.ps1 L3074–3295](https://github.com/odyn1982/ADB-MONITOR/blob/eff3d8be659312f8bdc5935fc9170e030d2ee97e/adb_monitor.ps1#L3074-L3295), z kolejnością elementów dołączonych przez Add-LocMenuItem. Nazwy skrócone, ukośnik pionowy rozdziela równorzędne pozycje, „—” oznacza separator. Status i etykiety start/stop są dynamiczne.

```text
Wersja i język
Status urządzenia
Możliwości, SDK i root
Aktywne urządzenie
  Auto USB/Wi-Fi | — | lista model, typ, serial albo brak urządzeń
—
Otwórz pamięć telefonu
Otwórz kartę SD
Zdjęcia
  Z karty | Z telefonu
—
Szybkie akcje
  URL | Tekst | Wyślij pliki | Drop | — | Nagrywaj/Stop | Konwertuj | — | gnirehtet/Stop
Wi-Fi
  Przełącz USB | Paruj Android 11+ | mDNS | — | Rozłącz wszystkie
Narzędzia ADB
  Informacje | Zgodność | CMD | Zrzut | Instaluj APK | Porty
  Ustawienia telefonu
    Animacje 0,5 / 1 / 0 | — | Ciemny wł./wył. | Nie wygaszaj wł./wył.
    — | DPI | Rozdzielczość | Reset
  scrcpy
    Standard | Wygaszony ekran | Oszczędny | MP4 | —
    MKV audio/Stop | Kamera | Wirtualny ekran | OTG
  —
  Aplikacje
    Menedżer | Eksport | — | Pamięć podręczna | Stop bieżącej | — | UAD
  Logi
    Migawka | Błędy | Live/Stop | — | dmesg | bugreport | Alerty awarii | — | Folder
  —
  Restart
    Zwykły | Recovery | Bootloader | Download | Sideload
Bateria
  Podsumowanie | Odśwież | Kondycja | —
  Limit
    Wył. | 75 | 80 | 85 | 90 | 95
  Okno alarmu | Komenda PC | Gniazdko | — | Odcięcie root | Wznów
Shizuku / Porter / SD Maid SE
  Status | — | Sprawdź | Start Shizuku | Start Porter | SD Maid SE
  — | Edytuj Shizuku | Edytuj Porter | — | Auto
—
Sprawdź teraz
Restartuj serwer ADB
Ustawienia
  Język
    PL | EN
  Autostart | Toasty | — | Aktualizacje | Repozytorium | —
  ADB | scrcpy | FFmpeg | gnirehtet | aapt2 | bundletool | Folder tools | Diagnostyka
—
Zakończ
```

Podwójne kliknięcie ikony wywołuje sprawdzenie [adb_monitor.ps1 L7941–7942](https://github.com/odyn1982/ADB-MONITOR/blob/eff3d8be659312f8bdc5935fc9170e030d2ee97e/adb_monitor.ps1#L7941-L7942). Zachować to zachowanie lub dać możliwość powrotu do niego po wprowadzeniu panelu. Obecne menu ma 20 wierszy pierwszego poziomu, w tym 4 separatory i 3 nagłówki. Wysokości rozwinięcia na małym ekranie nie mierzyłem.

| Wariant | Korzyść | Koszt i wada | Decyzja |
|---|---|---|---|
| Tylko uporządkowane menu | Mało zmian, dobra pamięć mięśniowa | S, trudne śledzenie kilku zadań | Pierwszy krok |
| Zasobnik i mały panel | Widoczny cel, postęp i historia, nadal szybkie skróty | M–L, dwa widoki wymagają jednego źródła stanu | **Docelowo** |
| Pełne okno główne | Dużo miejsca na pakiety i wiele urządzeń | XL, koszt nawigacji, migracji i testów | Odłożyć do potwierdzenia potrzeby równoległej pracy |

### Sześć makiet docelowych

To projekty, a nie aktualne zrzuty. Dane przykładowe.

```text
1. ZASOBNIK
[USB • Pixel …91A2 • profil 0] > Auto / Wybór / Połącz / Odśwież
Otwórz panel urządzenia
Pokaż ekran                  Zrzut ekranu
Wyślij pliki                 Instaluj pakiet…
Zadania (2)                  Aplikacje i eksport…
Więcej > Pamięć i zdjęcia / Schowek / Multimedia / Logi / Bateria
         Mosty / Porty / Ustawienia telefonu / Serwer / Restart i OTA
Ustawienia…                  Zakończ
```

Wiersze z dwiema nazwami oznaczają dwie kolejne pozycje natywnego menu. Zasobnik zachowuje najkrótsze ścieżki, panel daje dostęp do wszystkich wariantów. Wi-Fi i mDNS są pod Połącz.

```text
2. PANEL URZĄDZENIA
Pixel  •  USB  •  …91A2  •  użytkownik 0    [Zmień]
Połączono  |  SDK 35  |  78%  |  odczyt 2 s temu
[Pokaż ekran]  [Zrzut]  [Wyślij]  [Instaluj…]
Zadania                                           1/2
  Zdjęcia → Download     2 z 8      [Anuluj]
  Raport PC              Zapisano   [Otwórz]
[Bateria]  [Aplikacje]  [Diagnostyka]  [Zaawansowane]
```

Najpierw tożsamość i aktualność danych. Brak kontaktu zastępuje przyciski zmieniające stan opcjami Ponów i Wybierz urządzenie.

```text
3. APLIKACJE • …91A2 • użytkownik 0
[Kategoria v] [Filtr pakietów________________] [Odśwież]
Pakiety (500)              | Wybrany pakiet
org.example                | org.example • użytkownika
…                          | Ocena UAD i jej źródło
                           | [Eksportuj APK] [Uprawnienia]
                           | [Logcat] [Bateria] [Przywróć]
                           | Operacje ryzykowne >
                           | Wyczyść / Wyłącz / Odinstaluj
                                                   [Zamknij]
```

Dane wybranego pakietu i ryzyko poprzedzają operacje. Przy małej szerokości szczegóły przechodzą pod listę.

```text
4. INSTALACJA
demo.apk → Pixel …91A2 • profil 0
Demo 1.0 • org.example • 1 plik
! Wymagany SDK 35. Telefon ma SDK 33.
[Uprawnienia (1) v]    [Szczegóły podpisu, jeśli dostępne]
[Wybierz inną wersję]                  [Anuluj] [Instaluj — niedostępne]
```

Niepewne metadane uzasadniają dodatkową zgodę. Znana niezgodność prowadzi do wyboru innego pliku.

```text
5. USTAWIENIA
Ogólne       | Język [Polski v]  [ ] Autostart  [x] Toasty
Narzędzia    | ADB       Wykryto    [Wersja] [Zmień]
Ładowanie    | scrcpy    Brak       [Wskaż]  [Pomoc]
Prywatność   | Java      Brak       potrzebna dla AAB
Aktualizacje | [Sprawdź narzędzia]      [Anuluj] [Zapisz]
```

Jedno miejsce pokazuje, która funkcja zależy od którego programu. Brak opcjonalnej zależności nie sugeruje awarii całej aplikacji.

```text
6. DIAGNOSTYKA
Cel [Komputer + …91A2 v]      Stan ADB [Sprawdź]
[x] Wersje narzędzi  [x] Stan połączenia  [ ] Pełne logi
Zakres [Do udostępnienia v]   Pominięto ścieżki i identyfikatory
[Podgląd]  [Zapisz raport]    [Otwórz katalog]
Ostatni wynik • czas • możliwość ponowienia
```

Zakres ujawnianych danych jest widoczny przed zapisem. Materiał urządzenia nie miesza się z raportem programu bez świadomego wyboru.


## 9. System wizualny, dostępność i technologia

### Zasady komponentów

| Rola | Kolor jasny | Kontrast z bielą | Użycie |
|---|---|---:|---|
| Tło i powierzchnia | #F5F7FA, #FFFFFF | — | Tło okna, pola i lista |
| Treść | #1B2531 | 15,49:1 | Etykiety i tekst |
| Drugorzędny i rozłączony | #526171 | 6,35:1 | Czas ostatniej aktualizacji, objaśnienia |
| Akcent produktu | #185C2E | 8,05:1 | Nagłówek instalatora, główna akcja z białym tekstem |
| Połączono | #12633C | 7,30:1 | Znacznik i słowo Połączono |
| Oczekiwanie lub brak zgody | #8A4B08 | 6,79:1 | Ikona ostrzegawcza, opis następnego kroku |
| Błąd i akcja destrukcyjna | #A32626 | 7,34:1 | Jawna nazwa skutku i potwierdzenie |
| Fokus i działanie informacyjne | #005FB8 | 6,31:1 | Link lub ramka fokusu i tekst |

Wartości obliczone z luminancji sRGB dla podanych par z bielą. To kontrola proponowanej palety. [WCAG 2.2, kontrast minimalny](https://www.w3.org/WAI/WCAG22/Understanding/contrast-minimum.html) stosuję pomocniczo, z progiem 4,5:1 dla typowego tekstu i 3:1 dla dużego. Preferować kolory systemu przy wysokim kontraście. Motyw ciemny wdrażać po walidacji wszystkich kontrolek, także list, menu i ramek. Kandydat to tło #202124, powierzchnia #292B30, tekst #F3F4F6, akcent #86D69A. Nie wymuszać ręcznie ciemnego tła na części formularza.

- Segoe UI 9–10 pt dla treści, 12–14 pt semibold dla nagłówka, Consolas 9,5–10 pt dla identyfikatorów i logów. Skala 4/8/12/16/24 px przy 96 DPI, margines formularza 16, odstęp sekcji 16–24, kontrolki co najmniej 32 px dla przycisków i ok. 28 px dla pól, z uwzględnieniem PreferredSize.
- Jedna akcja główna, drugorzędna obok, destrukcyjna odseparowana i niedomyślna. Ikona 16–20 px obok tekstu. Unikać komunikatu opartego wyłącznie na czerwieni lub zieleni. Wskazówki skrótów i fokus mają być widoczne w całym przepływie.
- Stan pusty pokazuje następny krok. Oczekiwanie podaje nazwę operacji i czas. Przy znanej liczbie plików podawać n/N, w przeciwnym razie użyć postępu nieokreślonego. Przy błędzie zachować wybór i pokazać przyczynę, skutek i dostępną akcję. Nie powtarzać automatycznie operacji o nieznanym wyniku.
- Tab w kolejności czytania. Escape anuluje. Enter uruchamia tylko bezpieczną akcję. Nazwy dostępności dla pól adresu, kodu i filtra, sprawdzenie Narratorem. Okna modalne powinny mieć właściciela, a przymus pierwszego planu pozostawić jako opcję dla drop. W kodzie głównym 13 ustawień TopMost na true.
- Zachować logikę T i Add-LocMenuItem [adb_monitor.ps1 L1396–1403](https://github.com/odyn1982/ADB-MONITOR/blob/eff3d8be659312f8bdc5935fc9170e030d2ee97e/adb_monitor.ps1#L1396-L1403) [adb_monitor.ps1 L1448–1458](https://github.com/odyn1982/ADB-MONITOR/blob/eff3d8be659312f8bdc5935fc9170e030d2ee97e/adb_monitor.ps1#L1448-L1458). Do testów słownika dodać generowane nazwy i kontrolki już otwarte. Ujednolicić „Phone”, „Card”, „3rd party”, „Force-Stop” i „user 0” z polskimi nazwami oraz opisem technicznym w szczegółach.

### Pięć gotowych par komunikatów i wariant dodatkowy

Stosować po wdrożeniu opisanych kontroli. Zmienić także miejsca przekazujące argumenty do T. Nie dopisywać obietnic niepotwierdzonych wynikiem.

| Stan i obecny klucz | PL | EN |
|---|---|---|
| NoAdbConnected [adb_monitor.ps1 L195](https://github.com/odyn1982/ADB-MONITOR/blob/eff3d8be659312f8bdc5935fc9170e030d2ee97e/adb_monitor.ps1#L195) | Nie ma aktywnego urządzenia ADB. Podłącz telefon lub wybierz połączenie Wi-Fi. | No active ADB device. Connect a phone or choose Wi-Fi. |
| Nowy PairConnectFailed zamiast PairOkOnlyBody przy błędzie [adb_monitor.ps1 L310](https://github.com/odyn1982/ADB-MONITOR/blob/eff3d8be659312f8bdc5935fc9170e030d2ee97e/adb_monitor.ps1#L310) | Sparowano {0}, ale połączenie nie powiodło się. Sprawdź port połączenia i ponów bez nowego kodu. | Paired with {0}, but the connection failed. Check the connection port and retry without a new code. |
| OfflineBody [adb_monitor.ps1 L472](https://github.com/odyn1982/ADB-MONITOR/blob/eff3d8be659312f8bdc5935fc9170e030d2ee97e/adb_monitor.ps1#L472) | Urządzenie {0} jest offline. Sprawdzam połączenie. | Device {0} is offline. Checking the connection. |
| WifiDisconnBody przy niepełnym wyniku [adb_monitor.ps1 L301](https://github.com/odyn1982/ADB-MONITOR/blob/eff3d8be659312f8bdc5935fc9170e030d2ee97e/adb_monitor.ps1#L301) | Nie udało się potwierdzić rozłączenia {0}. Sprawdź stan debugowania na telefonie. | Could not confirm disconnection from {0}. Check debugging on the phone. |
| DiagSaved [adb_monitor.ps1 L628](https://github.com/odyn1982/ADB-MONITOR/blob/eff3d8be659312f8bdc5935fc9170e030d2ee97e/adb_monitor.ps1#L628) | Zapisano {0}. Przed wysłaniem sprawdź ścieżki, identyfikatory i treść logów. | Saved {0}. Review paths, identifiers and log contents before sharing. |
| AppMgrConfirmClear [adb_monitor.ps1 L382](https://github.com/odyn1982/ADB-MONITOR/blob/eff3d8be659312f8bdc5935fc9170e030d2ee97e/adb_monitor.ps1#L382) | Usunąć dane {0} na {1}, profil {2}? Aplikacja utraci ustawienia i zapisane sesje. | Delete data for {0} on {1}, profile {2}? The app will lose settings and saved sessions. |

### Przykład elastycznego formularza dla Windows PowerShell 5.1

Przenosi filtr, listę i stopkę z układu ręcznego do kontenerów. To demonstracja układu bez operacji ADB. Pełny produkt wymaga podłączenia zdarzeń, tłumaczeń, sekcji ryzyka i wszystkich działań. W [wersji kontrolnej](LayoutSample.ps1) przy wysokości zewnętrznej 400 px i szerokościach 680, 500 i 400 px przycisk Zamknij mieścił się w stopce. Nie jest to test pełnego menedżera. W aplikacji współdzieloną czcionkę należy zwolnić po zamknięciu ostatniego okna.

```powershell
Add-Type -AssemblyName System.Windows.Forms,System.Drawing
$theme = @{
    Space = 8
    Accent = [Drawing.ColorTranslator]::FromHtml('#185C2E')
    Error = [Drawing.ColorTranslator]::FromHtml('#A32626')
    Font = [Drawing.Font]::new('Segoe UI',9)
}
function New-UiButton([string]$caption,[int]$index) {
    $b = [Windows.Forms.Button]::new()
    $b.Text = $caption
    $b.AccessibleName = $caption.Replace('&','')
    $b.AutoSize = $true
    $b.MinimumSize = [Drawing.Size]::new(104,32)
    $b.TabIndex = $index
    return $b
}
function New-UiLabel([string]$caption,[bool]$warning) {
    $l = [Windows.Forms.Label]::new()
    $l.AutoSize = $true
    $l.Text = $caption
    if (-not [Windows.Forms.SystemInformation]::HighContrast) {
        $l.ForeColor = if ($warning) { $theme.Error } else { $theme.Accent }
    }
    return $l
}
function New-UiForm([string]$caption) {
    $f = [Windows.Forms.Form]::new()
    $f.Text = $caption
    $f.Font = $theme.Font
    $f.AutoScaleDimensions = [Drawing.SizeF]::new(96,96)
    $f.AutoScaleMode = 'Dpi'
    $f.ClientSize = [Drawing.Size]::new(680,520)
    $f.MinimumSize = [Drawing.Size]::new(400,300)
    $f.Padding = [Windows.Forms.Padding]::new(2*$theme.Space)
    return $f
}
$form = New-UiForm 'Aplikacje'
try {
    $grid = [Windows.Forms.TableLayoutPanel]::new()
    $grid.Dock = 'Fill'
    $grid.ColumnCount = 1
    $grid.RowCount = 4
    [void]$grid.ColumnStyles.Add([Windows.Forms.ColumnStyle]::new('Percent',100))
    foreach ($row in 0..3) {
        $style = [Windows.Forms.RowStyle]::new('AutoSize')
        if ($row -eq 2) { $style.SizeType='Percent'; $style.Height=100 }
        [void]$grid.RowStyles.Add($style)
    }
    $grid.Controls.Add((New-UiLabel 'Urządzenie A  •  USB  •  profil 0' $false),0,0)
    $filter = [Windows.Forms.TextBox]::new()
    $filter.Dock='Fill'; $filter.TabIndex=0; $filter.AccessibleName='Filtr pakietów'
    $list = [Windows.Forms.ListBox]::new()
    $list.Dock='Fill'; $list.IntegralHeight=$false
    $list.TabIndex=1; $list.AccessibleName='Pakiety'
    $actions = [Windows.Forms.FlowLayoutPanel]::new()
    $actions.Dock='Fill'; $actions.AutoSize=$true; $actions.WrapContents=$true
    $actions.TabIndex=2
    $export = New-UiButton '&Eksportuj APK' 0
    $export.Enabled=$false
    $close = New-UiButton '&Zamknij' 1
    $close.DialogResult='Cancel'; $form.CancelButton=$close
    $actions.Controls.AddRange([Windows.Forms.Control[]]@($export,$close))
    $grid.Controls.Add($filter,0,1)
    $grid.Controls.Add($list,0,2)
    $grid.Controls.Add($actions,0,3)
    $form.Controls.Add($grid)
    $form.PerformLayout()
    # Tutaj podlacz zdarzenia i pokaz formularz w aplikacji.
} finally {
    $form.Dispose()
    $theme.Font.Dispose()
}
```

### Macierz walidacji DPI

| Rozdzielczość fizyczna | Skala | Priorytet próby |
|---|---|---|
| 1366 × 768 | 100%, 125% | Pasek zadań, przewijanie i widoczność końca menu |
| 1920 × 1080 | 100%, 125%, 150% | PL/EN, nazwy pakietów, przyciski i fokus |
| 2560 × 1440 | 125%, 150%, 175% | Zmiana monitora, geometria po zmianie DPI |
| 3840 × 2160 | 150%, 200% | Ikony, czytelność, tekst systemowy i rozmiary stref kliknięcia |

**Stan** — wykonano render w 96 DPI i próbę zmiany szerokości. Żadnej pełnej kombinacji fizycznego monitora i skali nie oznaczam jako zaliczonej. Dla każdej kombinacji wymusić długi model, ścieżkę z polskimi znakami, tekst +30%, wysoki kontrast, oba języki, zmianę rozmiaru i przejście Tab/Shift+Tab. Sprawdzić również przenoszenie okna między ekranami 100% i 175% w obu kierunkach. Porównać granice z obszarem roboczym aktywnego monitora. Kryterium to brak nieosiągalnych akcji, pełny tekst lub dostępne rozwinięcie, zachowanie fokusu i brak narastającego skalowania. AutoScaleMode nie zapewnia samodzielnie per-monitor DPI w procesie hosta.

### Wybór technologii

Ocena kierunkowa dla jednego autora z działającym kodem PS 5.1. Wyżej zawsze korzystniej. Dla kosztu oznacza to niższy koszt, dla pamięci mniejsze wymagania, dla regresji mniejsze ryzyko. Oceny nie są benchmarkiem. Kolumna Win10 oznacza perspektywę utrzymania instalacji na wymaganych stacjach po sprawdzeniu wersji systemu i runtime.

| Wariant | Koszt | Utrzymanie | Wygląd | DPI | Dostępność | Szybkość | Pamięć | ADB | Instalacja | Win10 | Win11 | Regresja | Rozwój |
|---|---:|---:|---:|---:|---:|---:|---:|---:|---:|---:|---:|---:|---:|
| Obecny PS + WinForms | 10 | 3 | 4 | 3 | 5 | 5 | 7 | 9 | 9 | 9 | 9 | 9 | 4 |
| PS + wspólne WinForms | 8 | 7 | 7 | 7 | 7 | 7 | 7 | 9 | 9 | 9 | 9 | 8 | 7 |
| PS + WPF/XAML | 5 | 5 | 8 | 8 | 7 | 6 | 5 | 8 | 7 | 8 | 8 | 5 | 7 |
| C# + WPF | 3 | 9 | 8 | 8 | 8 | 9 | 7 | 9 | 6 | 8 | 9 | 4 | 9 |
| C# + WinUI 3 | 2 | 7 | 9 | 9 | 8 | 8 | 5 | 8 | 4 | 6 | 9 | 3 | 9 |

**Rekomendacja** — wspólne komponenty WinForms. Pozwalają zachować dystrybucję i szybko objąć testami najbardziej ryzykowne operacje. WPF w PowerShell dodaje drugi model UI bez rozwiązania problemu kontraktów procesów. C# z WPF warto prototypować, jeśli po wydzieleniu usług budżety opóźnień i DPI wciąż nie będą osiągane albo pojawi się potrzeba rozbudowanego panelu wielu urządzeń. Wtedy najpierw wydzielić bibliotekę procesu i modele, uruchomić równoległy panel tylko do odczytu na tych samych atrapach, przenosić akcje pojedynczo, zachować powrót do PS1. WinUI 3 wymaga najpierw walidacji instalacji i integracji z zasobnikiem na docelowych konfiguracjach.

## 10. Ryzyko techniczne, testy i wydajność

### Przegląd uzupełniający

| Granica | Obecna kontrola | Test lub warunek projektowy |
|---|---|---|
| Narzędzia i konfiguracja | Find-Adb korzysta ze ścieżek lokalnych, zapisu i PATH. Przy zmianie ADB [adb_monitor.ps1 L7950–7953](https://github.com/odyn1982/ADB-MONITOR/blob/eff3d8be659312f8bdc5935fc9170e030d2ee97e/adb_monitor.ps1#L7950-L7953) aktualizuje AdbPath. Zmienna środowiskowa jest ustawiona przy starcie [adb_monitor.ps1 L1919](https://github.com/odyn1982/ADB-MONITOR/blob/eff3d8be659312f8bdc5935fc9170e030d2ee97e/adb_monitor.ps1#L1919). Standardowe scrcpy ustawia ją też osobno [adb_monitor.ps1 L3956–3967](https://github.com/odyn1982/ADB-MONITOR/blob/eff3d8be659312f8bdc5935fc9170e030d2ee97e/adb_monitor.ps1#L3956-L3967) | Walidować wersję i pełną ścieżkę, odświeżyć środowisko i tracker po zmianie. Sprawdzić programy niedostępne i niezgodne. Dla Javy i bundletool potwierdzić zgodność w preflight [tools/README_TOOLS.txt L83–92](https://github.com/odyn1982/ADB-MONITOR/blob/eff3d8be659312f8bdc5935fc9170e030d2ee97e/tools/README_TOOLS.txt#L83-L92) |
| Dane telefonu i schowka | Filtr http/https, ucieczka argumentów CRT, transliteracja [adb_monitor.ps1 L1548–1595](https://github.com/odyn1982/ADB-MONITOR/blob/eff3d8be659312f8bdc5935fc9170e030d2ee97e/adb_monitor.ps1#L1548-L1595) [adb_monitor.ps1 L3536–3601](https://github.com/odyn1982/ADB-MONITOR/blob/eff3d8be659312f8bdc5935fc9170e030d2ee97e/adb_monitor.ps1#L3536-L3601). Normalize-AdbCommandArgs porządkuje komendę [adb_monitor.ps1 L2433–2446](https://github.com/odyn1982/ADB-MONITOR/blob/eff3d8be659312f8bdc5935fc9170e030d2ee97e/adb_monitor.ps1#L2433-L2446) | Rozdzielić argumenty Windows i Androida. Używać typowanych pól i sprawdzonych wartości dla poleceń generowanych. Testować spacje, apostrofy, różne alfabety. Pokazać zmianę tekstu przed wysłaniem. Ograniczyć podgląd prywatnych URL |
| Własny hook i mosty | Wartość ChargeCutoffHook jest poleceniem PC [adb_monitor.ps1 L2314–2322](https://github.com/odyn1982/ADB-MONITOR/blob/eff3d8be659312f8bdc5935fc9170e030d2ee97e/adb_monitor.ps1#L2314-L2322), konfiguracja zapisuje też dowolne komendy mostów | Traktować konfigurację jako zaufaną tylko lokalnie. Po przeniesieniu ustawień ponownie uzyskać świadomą zgodę na automatyzację. Odseparować ustawienia wykonywalne od importu zwykłych preferencji |
| UAD | Lista lokalna krytycznych pakietów, dodatkowe oceny i domyślne Nie [adb_monitor.ps1 L6750–6769](https://github.com/odyn1982/ADB-MONITOR/blob/eff3d8be659312f8bdc5935fc9170e030d2ee97e/adb_monitor.ps1#L6750-L6769) [adb_monitor.ps1 L6854–6879](https://github.com/odyn1982/ADB-MONITOR/blob/eff3d8be659312f8bdc5935fc9170e030d2ee97e/adb_monitor.ps1#L6854-L6879). Odczyt sieciowy HTTPS i sprawdzenie liczby wpisów [adb_monitor.ps1 L6812–6845](https://github.com/odyn1982/ADB-MONITOR/blob/eff3d8be659312f8bdc5935fc9170e030d2ee97e/adb_monitor.ps1#L6812-L6845) | Zachować ochronę lokalną bez sieci. Sprawdzać schemat, datę, wersję, rozmiar i ostatnią dobrą kopię. Puste dane oznaczają „brak oceny”. Blokować mieszanie profili w wynikach dumpsys |
| Uprawnienia i system | Root wymagany dla wybranych działań i kontrola możliwości [adb_monitor.ps1 L2749–2850](https://github.com/odyn1982/ADB-MONITOR/blob/eff3d8be659312f8bdc5935fc9170e030d2ee97e/adb_monitor.ps1#L2749-L2850). Brak danych może zostawiać akcje włączone. OTA wybiera pierwszy serial sideload i pokazuje go w zgodzie | Odczyty degradować łagodnie, zmiany blokować przy nieznanym celu, wielu celach recovery lub nieznanym zakresie. Nie podnosić uprawnień monitora. Przywracanie DPI powinno odtwarzać poprzednią wartość, obecny reset [adb_monitor.ps1 L6462–6468](https://github.com/odyn1982/ADB-MONITOR/blob/eff3d8be659312f8bdc5935fc9170e030d2ee97e/adb_monitor.ps1#L6462-L6468) przywraca domyślną |
| Cykl życia | Wiele poprawnych Dispose, usuwanie starych elementów [adb_monitor.ps1 L3025–3029](https://github.com/odyn1982/ADB-MONITOR/blob/eff3d8be659312f8bdc5935fc9170e030d2ee97e/adb_monitor.ps1#L3025-L3029), świadome zwolnienie HICON. Część procesów jest niezależna od aplikacji, m.in. zwykłe scrcpy | Oddzielić procesy monitorowane od pozostawianych użytkownikowi. Zapisać właściciela plików i PID zadania. Nie zabijać współdzielonego serwera podczas transferu lub nagrywania. Odróżnić zamknięcie samodzielnego okna od wycieku |
| Nagranie telefonu | Stop zleca przerwanie screenrecord po nazwie [adb_monitor.ps1 L3686–3705](https://github.com/odyn1982/ADB-MONITOR/blob/eff3d8be659312f8bdc5935fc9170e030d2ee97e/adb_monitor.ps1#L3686-L3705), pull kontroluje komunikat i rozmiar ponad 1024 B [adb_monitor.ps1 L7500–7518](https://github.com/odyn1982/ADB-MONITOR/blob/eff3d8be659312f8bdc5935fc9170e030d2ee97e/adb_monitor.ps1#L7500-L7518) | Zawęzić zatrzymanie do własnej sesji. Przed usunięciem oryginału porównać długości i potwierdzić pełny transfer. Przy nieznanym kodzie wyjścia zachować kopię. Nie porzucać nagrania podczas aktualizacji |
| Dostawa i autostart | Instalator dobiera ADB, pobiera z HTTPS [Install_ADB_Monitor.bat L1125–1157](https://github.com/odyn1982/ADB-MONITOR/blob/eff3d8be659312f8bdc5935fc9170e030d2ee97e/Install_ADB_Monitor.bat#L1125-L1157). Helper uruchamia skrypt z Bypass [Install_ADB_Monitor.bat L1293–1300](https://github.com/odyn1982/ADB-MONITOR/blob/eff3d8be659312f8bdc5935fc9170e030d2ee97e/Install_ADB_Monitor.bat#L1293-L1300). Skrypt podpisujący obsługuje PFX i magazyn certyfikatów [build/Sign-Scripts.ps1 L36–60](https://github.com/odyn1982/ADB-MONITOR/blob/eff3d8be659312f8bdc5935fc9170e030d2ee97e/build/Sign-Scripts.ps1#L36-L60) | Sprawdzić autentyczność zależności przed użyciem, publikować manifest wersji i hashy, chronić klucz w procesie wydawniczym. Zweryfikować politykę uruchamiania na stacjach zarządzanych. Nie zmieniać polityki całego systemu |

### Najważniejsze brakujące testy

| Kolejność | Warunek | Oczekiwana własność | Poziom |
|---|---|---|---|
| 1 | PS 5.1, pusta i pełna kolejka, wyniki tablicowe i List, anulowanie, brak procesu | Każde zadanie kończy się raz. Brak wycieku plików i ponowienia zapisu | Pester + atrapa procesu |
| 2 | USB i Wi-Fi, identyczne modele, profil 10, utrata A między zgodą i wykonaniem | Cel nie zmienia się samoczynnie | Integracyjny, symulator sesji |
| 3 | Brak miejsca, odłączony nośnik, zablokowany log, awaria operacji kopiowania | Zawsze pozostaje jedna pełna kopia | TestDrive + wstrzyknięty błąd I/O |
| 4 | Stan ładowania 80 → 75, timeout, zmiana celu, odłączenie podczas odcięcia, restart | Jedno wznowienie na właściwym urządzeniu lub jawny stan zaległy | Atrapy zegara, root i HTTP |
| 5 | Home Assistant, HTTPS, zmiana hosta, uszkodzony token, diagnostyka | Żaden sekret nie pojawia się poza właściwym kontekstem | Atrapa transportu i znaczniki |
| 6 | Pełny obiekt ADB, odmowa, timeout, wiele PID, brak pakietów | Błąd odróżniony od pustej listy. Zapis zawiera dane | Integracja parserów |
| 7 | Uszkodzona konfiguracja i archiwum, Unicode, brak Java, brak aapt2 | Zrozumiały fallback, brak utraty ustawień i tymczasowych resztek | TestDrive |
| 8 | Wersja podpisana i niepodpisana, API niedostępne, utrata zasilania w kolejnych fazach, przenośna kopia | Rollback lub działająca poprzednia wersja. Obce pliki bez zmian | Izolowana maszyna Windows |
| 9 | PL/EN, długie napisy, Tab, Escape, Narrator, wysokie DPI | Brak obciętych kontrolek i błędnych domyślnych akcji | STA i kontrola manualna |
| 10 | Offline, brak kabla, sleep/resume, kilka urządzeń, intensywne logi | Brak burzy restartów, powiadomień i narastającego zużycia zasobów | Test długotrwały |

Testy AST [tests/AdbMonitor.Tests.ps1 L22–38](https://github.com/odyn1982/ADB-MONITOR/blob/eff3d8be659312f8bdc5935fc9170e030d2ee97e/tests/AdbMonitor.Tests.ps1#L22-L38) są szybkie i bezpiecznie pomijają start zasobnika, ale omijają także inicjalizację oraz łączenie zdarzeń. Pozostawić je dla parserów, a do CI dodać oddzielny scenariusz budujący rzeczywiste menu i wywołujący funkcje na atrapach. Obecny render [build/Render-InstallerPreview.ps1 L5–26](https://github.com/odyn1982/ADB-MONITOR/blob/eff3d8be659312f8bdc5935fc9170e030d2ee97e/build/Render-InstallerPreview.ps1#L5-L26) bazuje na markerze i ostatnim ShowDialog, a CI publikuje PNG bez asercji. Budować formularze przez funkcje fabrykujące i sprawdzać geometrię. Dodać kontrolę skryptów osadzonych w BAT, renderera oraz zgodności ZIP, zachować ograniczenie uprawnień CI do odczytu. Przypiąć sprawdzone wersje modułów zamiast każdorazowego wyboru najnowszej spełniającej minimum.

### Plan pomiarowy

To proponowane budżety, a nie wyniki z urządzenia. Na jednej opisanej stacji Windows, po rozgrzaniu, rejestrować co 5 s czas CPU procesu i dzieci, Private Bytes, HandleCount, liczbę procesów, GDI i USER. Mierzyć opóźnienie UI niezależnym znacznikiem czasu z kolejki komunikatów, zegarem Stopwatch czas od żądania do wyniku i liczbę wywołań ADB. Porównać tę samą wersję narzędzi i te same dane przed i po zmianie. Podawać medianę, P95 i maksimum dla co najmniej 30 powtórzeń krótkich operacji.

| Scenariusz | Sposób i proponowane kryterium |
|---|---|
| Start | 30 startów w kontrolowanej sesji, osobno brak ADB i wolna odpowiedź. P95 dostępnego menu do 2 s, odczyt asynchroniczny |
| 30 minut bez urządzeń | Z trackerem i bez. CPU średnio poniżej 1% całej stacji po rozgrzaniu, brak powtarzalnych wyjątków i stale rosnących plików |
| 8 godzin z urządzeniem | Po 15 min wyznaczyć bazę. Wzrost po ustabilizowaniu poniżej 20 MB Private Bytes i 5% uchwytów. Zbadać każdy trend liniowy |
| 100 odłączeń i powrotów | Zero obcych celów, po stabilizacji wraca liczba monitorowanych procesów, jeden komunikat na zmianę |
| 2–5 urządzeń | Losować kolejność i transport. P95 reakcji menu poniżej 150 ms. Nie mieszać nagrań, statusu i telemetrii |
| 100 otwarć i zamknięć | Menedżer, APK, porty, drop. Po ustabilizowaniu maks. 5 dodatkowych uchwytów każdego typu GDI/USER, brak rosnącej liczby handlerów |
| 500 aplikacji | Mierzyć osobno odczyt ADB, sortowanie, filtr i odmalowanie. P95 filtra poniżej 100 ms |
| Plik 1 GB | Porównać z bezpośrednim ADB na jednym łączu. Narzut poniżej 15%, poprawny rozmiar, przerwanie nie usuwa oryginału |
| Nagranie i logi jednocześnie | 30 min pracy, osobno screenrecord w cyklach i dłuższa sesja scrcpy. Pomiar plików, bufora i strat, kontrola anulowania |
| Uśpienie i wznowienie | 10 cykli. Jeden tracker po powrocie, ponowna walidacja przed zapisem i stan odświeżony w dwóch cyklach wykrywania |

## 11. Kolejność napraw

Szacunki dla jednej osoby znającej kod, obejmują test funkcji. XS do pół dnia, S do 2 dni, M 3–5 dni, L 6–10 dni, XL powyżej 10 dni. Wdrożenie i testy na urządzeniach mogą wydłużyć terminy. Priorytet oznacza konsekwencję problemu, nie kolejność realizacji najłatwiejszych zmian.

### Dziesięć zmian o małym koszcie

| Nr | ID | Zmiana i korzyść | Nakład | Ryzyko |
|---|---|---|---|---|
| 1 | TECH-001 | Dwie migawki list i normalizacja wyników odblokują kolejkę | S | średnie |
| 2 | TECH-003 | Flaga publikacji i zachowanie .raw przy błędzie ochronią log | S | niskie |
| 3 | TECH-002 | Odczyt Output przywróci dwie funkcje | S | niskie |
| 4 | PRODUCT-001 | Unieważnić status po zmianie serialu, tymczasowo blokować zapis po utracie przypięcia | S | średnie |
| 5 | UX-001 | Wpisać profil 0 i serial do zgody, domyślnie Nie | S | niskie |
| 6 | TECH-004 | Zerować stan tylko po udanym wznowieniu właściwego celu | S | średnie |
| 7 | TECH-005 | Wstrzymać wysyłkę tokenu po zmianie hosta i dla HTTP, dodać wskazówkę migracji | S | średnie |
| 8 | TECH-006 | Odrzucić jednowierszową sumę z obcą nazwą | XS | niskie |
| 9 | UX-002, UX-003 | Poprawić rozmiar klienta i ChkLaunch, usunąć dwa widoczne przycięcia | S | niskie |
| 10 | PRODUCT-004, PRODUCT-006 | Nazwać nieudane połączenie i połączyć dwa skróty menedżera | S | niskie |

Są to pierwsze przyrosty. Samo odświeżenie statusu nie rozwiązuje wyboru celu, a zmiana etykiety nie zapewnia obsługi wielu profili. Do zamknięcia ustaleń obowiązują kryteria z §5.

### Roadmapa

| Etap | Zakres i identyfikatory | Szacunek | Zależność i ryzyko | Warunek zakończenia i efekt |
|---|---|---|---|---|
| 1. Stabilizacja | TECH-001–005, PRODUCT-001, UX-001, blokada niepotwierdzonego drop z PRODUCT-002 | 3–6 tyg. | Najpierw testy, następnie spójny cel. Ryzyko starszych urządzeń i konfiguracji HTTP | Cały zestaw bazowy i regresje dotyczące etapu zaliczone na 5.1. Brak obcego celu, utraty logu i porzuconego odcięcia. Do tego czasu ograniczyć ryzykowne funkcje |
| 2. Przewidywalna praca | TECH-006–010, PRODUCT-002–005 | 5–8 tyg. | Stabilny model zadań, wspólne wyniki. Ryzyko wyścigów i przerwania aktualizacji | Pełny test odzyskania wersji, UI w budżecie, jawny wynik i możliwość odzyskania pliku. Tu wydzielić adapter procesu i sesji |
| 3. Interfejs | UX-002–008, PRODUCT-006, panel z PRODUCT-005 | 3–5 tyg. | Kontrakty zadań z etapu 2. Ryzyko utraty przyzwyczajeń oraz błędów DPI | Test klawiatury, renderów i macierzy DPI. Skróty do ekranu i zrzutu w dwóch akcjach |
| 4. Utrzymywalność | TECH-011 i dokończenie podziału Process, Session, Jobs, UI | 2–4 tyg. | Wymaga sprawdzonej dystrybucji. Ryzyko brakujących plików w ZIP | Instalacja, portable, aktualizacja i usunięcie przechodzą na czystej maszynie. Wynik budowania zgodny z manifestem |
| 5. Rozwój | Walidacja hipotez UX-007 i PRODUCT-005. Ewentualny prototyp C# | 1–2 tyg. na badanie | Dopiero po pomiarach. Ryzyko niepotrzebnej drugiej aplikacji | 5 obserwowanych użytkowników wykonuje zadania, zapisane czasy, błędy i decyzja oparta o wynik. Migracja poza szacunkiem |

### Odpowiedzi końcowe

1. **Codzienna praca** — warunkowo odczyty jednego telefonu. Wieloetapowe transfery, praca wielourządzeniowa i nienadzorowane zmiany wymagają poprawy.
2. **Bezpieczeństwo i stabilność** — nie rekomenduję obecnej wersji do zastosowań wymagających gwarantowanego wyniku ani odzyskiwania danych po awarii.
3. **Architektura** — pozwala na wydanie poprawkowe. Dalszy rozwój wymaga jawnego modelu sesji i jednego kontraktu operacji.
4. **Zakres funkcji** — szeroki i użyteczny. Dostęp do rzadkich działań powinien być stopniowany.
5. **Profesjonalny wygląd** — instalator ma rozpoznawalny styl, lecz przycięcia, różne fonty i hierarchia akcji obniżają jakość całości.
6. **Technologia** — zachować PS 5.1 i WinForms w najbliższym cyklu.
7. **Trzy największe korzyści** — działająca kolejka, jednoznaczny cel, zachowanie danych i prawdziwy wynik operacji.
8. **Odłożyć** — kolejne integracje, pełny motyw ciemny, duże przepisanie GUI i osobne tryby pracy przed badaniem użycia.
9. **Następny etap** — wydanie poprawkowe z testami PS 5.1 i małą macierzą urządzeń, później panel.
10. **Zachować** — zasobnik, automatyczne wykrywanie, wersję portable, tłumaczenia, ograniczanie ryzyka pakietów, kontrolę spójności wydania i modularność narzędzi.

**Pierwszy commit naprawczy powinien objąć TECH-001 oraz trzy testy kolejki.** Sprawdzić również wariant zamykania z tablicą recpull. Dopiero po ustabilizowaniu mechanizmu finalizacji mierzyć postęp i optymalizować czas operacji.

# Odtworzenie prób audytu 3.0.0

Badany kod pochodzi z [odyn1982/ADB-MONITOR, commit a43325c7ecfc513395e9b38cdbcc166f60d8ed09](https://github.com/odyn1982/ADB-MONITOR/tree/a43325c7ecfc513395e9b38cdbcc166f60d8ed09). Pełne wyniki, ograniczenia i odnośniki do logów GitHub Actions zawiera [raport](AUDYT_ADB_MONITOR_3.0.0_PL.md).

## Przygotowanie

W repozytorium historyczny zestaw testów nosi nazwę `Audyt.Tests.ps1.txt`, aby Pester go nie uruchamiał. Skopiuj wszystkie pliki tego katalogu do osobnego katalogu prób i tam zmień nazwę zestawu na `Audyt.Tests.ps1`.

Dołączone próby dotyczą tylko wskazanego SHA. Pracuj w osobnym katalogu roboczym na izolowanym Windows z Windows PowerShell 5.1 w trybie STA oraz Pester 5.7.1. Skrypty używają definicji funkcji z projektu, atrap zależności i danych syntetycznych. Nie wymagają telefonu. Zestaw nie zawiera programu, kopii Git ani modułów PowerShell. Katalog `snapshot` odtwórz według poniższej instrukcji.

```powershell
git clone --no-checkout https://github.com/odyn1982/ADB-MONITOR.git snapshot
git -C snapshot checkout --detach a43325c7ecfc513395e9b38cdbcc166f60d8ed09
```

Przed testem zweryfikuj źródła. Nie uruchamiaj prób na zmienionej kopii bez ponownego sprawdzenia atrap. Próba P20 zależy od wersji funkcji instalatora i układu pliku BAT. Nie uruchamia instalatora. Operacje usuwania i kopiowania w tej próbie zostały zastąpione rejestrowaniem zamiaru.

```powershell
$expected = 'a43325c7ecfc513395e9b38cdbcc166f60d8ed09'
if ((git -C snapshot rev-parse HEAD) -ne $expected) { throw 'Inny commit' }
$changed = git -C snapshot status --porcelain
if ($LASTEXITCODE -ne 0 -or $changed) { throw 'Sprawdz kopie testowa' }
```

## Uruchomienie

Z folderu z niniejszym plikiem uruchom oddzielne procesy. Zastosuj obowiązującą lokalnie politykę wykonywania skryptów. Prób nie należy wczytywać przez dot-sourcing do używanej na co dzień konsoli. Funkcje zastępcze i zmienne środowiskowe mają obowiązywać w procesie testowym.

```powershell
powershell.exe -NoProfile -STA -File .\Proby.ps1
powershell.exe -NoProfile -STA -File .\Proby2.ps1
powershell.exe -NoProfile -STA -Command "Import-Module Pester -RequiredVersion 5.7.1 -ErrorAction Stop; Invoke-Pester -Path '.\Audyt.Tests.ps1' -Output Detailed"
```

| Plik | Zakres | Oczekiwany wynik dla badanego kodu |
|---|---|---|
| [Proby.ps1](Proby.ps1) | P01–P16. Wybór celu, wynik zlecenia, uprawnienia, bateria, lista aplikacji, opuszczenie sesji, słowniki, polecenia, kontrola ryzyka pakietów i starszej generacji | P01 zwraca BBB, P02 wciąż zwraca AAA jako cel. P08 rejestruje zamiar usunięcia nazwy końcowej. P11 obejmuje po 874 klucze, P12 daje 100 unikalnych ID. P13 mierzy plik z repozytorium |
| [Proby2.ps1](Proby2.ps1) | P17–P21. Wznowienie bez telefonu, język baterii, zakres logu, migracja i mDNS. Na końcu 6 pomiarów dla syntetycznych 500 aplikacji | P17 daje False i True, P19 identyczne argumenty, P20 pominięcie kopii i zarejestrowane żądanie usunięcia, P21 liczby 0 i 1. Dla każdej serii danych 500 wpisów i 111 trafień. Czasy zależą od środowiska |
| [Audyt.Tests.ps1](Audyt.Tests.ps1.txt) | Niezależny zestaw regresji. 9 wymagań dla poprawek i 2 kontrole | 9 niezaliczonych testów (TECH-001/002/003/004, UI-FUNC-001/002/003/004 i PROD-001). Dwie kontrole przechodzą. Po wprowadzeniu poprawek celem jest 11 z 11 |

Pomiar w `Proby2.ps1` należy powtórzyć w oddzielnym procesie, aby otrzymać drugą serię. Czasy z raportu są obserwacjami lokalnymi. Nie zastępują pomiarów p95 ani wielogodzinnej sesji.

## Rozdzielenie wyników

Zestaw Pester z projektu zawiera 229 testów. Wynik GitHub Actions dla tego SHA to 229 zaliczeń. Dwa lokalne pełne przebiegi dały kolejno 224 i 227 zaliczeń. Konkretne różnice opisano w rozdziale 3.5 raportu. Dodatkowe testy autora audytu są oddzielne. Powtarzanie instalacji, aktualizacji, odinstalowania i prób sprzętowych wymaga odizolowanego stanowiska. Skrypty dołączone do raportu nie wykonują tych operacji.

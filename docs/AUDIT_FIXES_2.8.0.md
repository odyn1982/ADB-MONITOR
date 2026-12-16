# ADB Monitor 2.8.0 • raport zmian po audycie

16 grudnia 2026 | Windows PowerShell 5.1 | PL i EN

## Zakres i decyzja

Punktem odniesienia jest [audyt 2.7.0](audit-2.7.0/AUDYT_ADB_MONITOR_PL.md) dla [eff3d8b](https://github.com/odyn1982/ADB-MONITOR/commit/eff3d8be659312f8bdc5935fc9170e030d2ee97e), wykonany według [instrukcji](AUDIT_PROMPT.md). Poniżej opisano zmiany dla wszystkich 25 ustaleń. Testy regresji odtwarzające osiem wcześniejszych niepowodzeń przechodzą. Nie powtarzano oceny liczbowej 2.7.0 ani badań z użytkownikami.

Wydanie 2.8.0 zachowuje skrypt PowerShell i instalację BAT. Numer minor odzwierciedla nowy panel zadań, program uruchamiający EXE i zmianę wymagań dla Home Assistant. Przed aktualizacją zamknij monitor i narzędzia. Dla Home Assistant skonfiguruj HTTPS z zaufanym certyfikatem i wpisz token ponownie. Przed użyciem automatycznego odcięcia sprawdź ręczne wznowienie ładowania na swoim urządzeniu.

## Krytyczne

| ID | Zmiana w [adb_monitor.ps1](../adb_monitor.ps1) | Weryfikacja i pozostałe ograniczenia |
|---|---|---|
| TECH-001 | `Update-BackgroundAdbTasks` i `Stop-AllBackgroundAdbTasks` iterują po kopii listy. `Complete-AdbChain` obsługuje tablice i listy wyników. Brak procesu kończy łańcuch. Po 30 minutach bez obserwowanego postępu zadanie może być przerwane, z wyjątkiem sideload. | Trzy testy Pester kolejki, kontrola kodu wyjścia i ograniczenie historii. Brak zmian wielkości pliku nie zawsze oznacza zawieszenie. |
| PRODUCT-001 | `Update-AdbStatus` nie przełącza przypiętego celu na inny telefon. Zmiana urządzenia unieważnia poprzedni stan i oczekujące operacje. Wi-Fi korzysta z wybranego USB. Wybór MTP przy wielu kandydatach wymaga potwierdzenia. | Symulowane odłączenie A przy dostępnym B. MTP nie dostarcza tu wiarygodnego powiązania z numerem seryjnym ADB. |
| TECH-003 | `Start-LiveLogcat` zachowuje bufor telefonu. `Stop-LiveLogcat` składa plik tymczasowy, sprawdza długość i publikuje plik przed usunięciem źródła. | Zasymulowany błąd zapisu pozostawia plik źródłowy. Po błędzie skopiuj go ze wskazanego katalogu tymczasowego. |
| UX-001 | `Show-AppManagerDialog`, `Test-ProfileTarget` i `Confirm-SafeAction` wiążą działania z urządzeniem i profilem 0. Potwierdzenie zawiera kontekst pakietu, domyślną decyzją jest odmowa. | Testy profilu 10, profilu 0, obcego serialu i oddzielnych uprawnień użytkowników. Edycja innych profili pozostaje niedostępna. |
| TECH-004 | `Set-ChargeRecovery` utrwala stan przed odcięciem. `Resume-TrackedCharging` sprawdza urządzenie lub konfigurację gniazdka. Niepowodzenie pozostawia wpis w `charging-recovery.json`. Uszkodzony plik blokuje kolejne odcięcie. | Testy restartu z dwoma urządzeniami, awarii zapisu, błędnej konfiguracji i nieudanego przywrócenia. Potwierdzenie usługi nie mierzy fizycznego przepływu prądu. |
| TECH-005 | `Get-SmartPlugRequest` i `Invoke-SmartPlugWith` wymagają HTTPS dla Home Assistant i wyłączają przekierowania. Zmiana hosta albo portu wymaga ponownego podania tokenu. Token pozostaje chroniony przez DPAPI. | Pester odrzuca HTTP i zmianę adresu dla zapisanego tokenu. Do sprawdzenia na własnej instancji z prawidłowym certyfikatem. |

## Ważne

| ID | Zmiana | Dowód lub warunek odbioru |
|---|---|---|
| TECH-002 | `Save-AppLogcat` i `Show-AppPermissionsDialog` rozdzielają status procesu i tekst `Output`. Nagłówek logu określa pierwszy PID oraz liczbę procesów. | Dwa testy integracyjne na danych przykładowych. Pozostałe procesy nie są agregowane. |
| TECH-006 | `Get-Sha256FromChecksumText` odrzuca sumę innego zasobu. `Invoke-SelfUpdate` wymaga sumy, zgodnego numeru, poprawnej składni i sygnału gotowości. Pomocnik tworzy kopie plików, czeka na zakończenie starego procesu i wycofuje zmiany przy braku sygnału. | Test błędnego startu w katalogu tymczasowym sprawdza odzyskanie skryptu i usunięcie nowego pliku. Zastąpiono końcowe okno błędu i ponowny start starej kopii. Mechanizm 2.8.0 chroni przyszłe aktualizacje wykonywane przez tę wersję. |
| TECH-007 | `Invoke-DeviceProbe` odpytuje proces ADB z timera. Dłuższe operacje interaktywne korzystają z `Wait-UiOperation` z limitem i obsługą zdarzeń okna. Usunięto ręczne wywołania DoEvents z monitora i długie pobieranie przy wyjściu. | Rozruch z atrapą ADB. Podczas części działań okno oczekiwania jest modalne. Nie zmierzono P95 na urządzeniu ani nie przeniesiono wszystkich operacji do osobnych wątków. |
| TECH-008 | `Update-CrashWatcher` zachowuje dekoder UTF-8 między porcjami i rotuje pliki. `Expand-ApkContainer` sprawdza liczbę pozycji, rozmiar i kolizje nazw. Ograniczono wielkość ikon i sprzątanie do własnych katalogów. | Test kolizji nazw i dotychczasowe testy archiwów. Awaryjna rotacja po przekroczeniu 64 MiB może pominąć część zdarzeń podczas przeciążenia. |
| TECH-009 | [Instalator](../Install_ADB_Monitor.bat) i [deinstalator](../Uninstall_ADB_Monitor.bat) sprawdzają mutex sesji. Instalator sprawdza aktywne narzędzia. Deinstalator pozostawia narzędzia i obce pliki. | Parsowanie obu skryptów i sprawdzenie osadzonego deinstalatora. Użytkownik sam zamyka działającą kopię. Pełny cykl instalacji wymaga osobnego profilu Windows. |
| TECH-010 | `Get-ShareableDiagnostics` generuje ograniczony zestaw danych. `Save-Diagnostics` pokazuje podgląd przed zapisem. | Test wykluczenia numeru seryjnego, ścieżki, komendy i sekretu. Osobno eksportowane logi oraz bugreport mogą zawierać dane prywatne. |
| PRODUCT-002 | `Add-FileBatch` zapisuje cel i generację dla każdej paczki. `Invoke-DroppedFiles` pozwala skopiować wszystko, instalować pakiety lub anulować. Brak metadanych i grupowanie split APK wymagają zgody. | Test dwóch kolejnych paczek ze zmianą urządzenia. Ręczna weryfikacja instalacji APK, APKS, AAB i OBB nadal potrzebna. |
| PRODUCT-003 | `Test-AdbSuccess` i `Show-CommandResult` rozróżniają błąd i przyjęcie polecenia. DPI i rozdzielczość mają odczyt zwrotny. Ich reset pozostawia animacje. Rozłączenie sprawdza sesje na hoście. | Pester obejmuje odmowę, timeout i brak kodu wyjścia. Po rozłączeniu sprawdź stan debugowania na telefonie. |
| PRODUCT-004 | `Pair-AdbWifi11` sprawdza sześć cyfr, adres IPv4 i port. Po udanym parowaniu można powtórzyć samo połączenie. | Testy adresów i zakresu portów. Potrzebny test w lokalnej sieci Wi-Fi. |
| PRODUCT-005 | `Show-JobsDialog` pokazuje cel, czas kroku, postęp i 20 ostatnich zdarzeń sesji. Dwuklik lub Enter wskazuje dostępny wynik eksportu. Anulowanie dotyczy przesyłania plików i pobierania nagrań lub APK. | Test limitu historii. Po przerwaniu mogą pozostać pliki częściowe. Panel nie zatrzymuje OTA. |
| UX-002 | Menedżer używa TableLayoutPanel i FlowLayoutPanel, elastycznej listy oraz minimalnego rozmiaru okna. | 500 przykładowych pakietów, PL i EN, okno 500 × 400 px. Przy 96 DPI przyciski pozostają w obszarze klienta. |
| UX-003 | Skrócono etykiety uruchamiania po instalacji, a nagłówek dokowano do górnej krawędzi. | Obie wersje językowe przy 96 DPI. Opcjonalne narzędzia pozostały na tym samym ekranie. |
| UX-004 | `Confirm-ApkInstall` blokuje instalację powyżej SDK urządzenia. Enter domyślnie anuluje. | Symulacja minSdk 35 i SDK telefonu 33 w obu językach. |
| UX-005 | Dodano szybkie akcje, skrót Ctrl+F w menedżerze, przycisk wyboru plików i nazwy dostępności. | Kontrola budowy menu oraz widoków PL i EN. Pozostaje test z czytnikiem ekranu. |
| UX-008 | Etykieta kondycji baterii opisuje stosunek pełnej pojemności do fabrycznej. | Zmieniono polski tekst bez odwracania obliczeń. |
| TECH-011 | `Write-AtomicText` zapisuje ustawienia przez plik tymczasowy. Błędy są widoczne w interfejsie. CI obejmuje skrypty budowy i wszystkie testy. | Test niedostępnego katalogu i powtórnego zapisu. Globalny stan skryptu pozostaje obszarem dalszej refaktoryzacji. |

## Usprawnienia

| ID | Zmiana | Weryfikacja |
|---|---|---|
| PRODUCT-006 | Usunięto drugie wejście do tego samego menedżera. | Eksport APK jest dostępny na liście aplikacji. |
| UX-006 | Zmiana języka odświeża tytuł, wskazówkę i przycisk otwartego okna upuszczania. | Kontrola powiązania nazw kontrolek ze słownikami PL i EN. |
| UX-007 | Menedżer i podgląd APK korzystają z systemowego fontu. Ostrzeżenie uwzględnia tryb wysokiego kontrastu. | Porównanie sześciu widoków. Nie wykonano badań preferencji użytkowników. |

## Regresja i kompilacja

| Próba | Wynik lokalny |
|---|---|
| Windows PowerShell 5.1 STA, Pester 5.7.1 | **56/56**. 31 testów istniejących, 8 [regresji z audytu](../tests/Regression.Tests.ps1) i 17 [dodatkowych testów](../tests/Safety.Tests.ps1). Lokalnie wyłączono dysk rejestru Pester. |
| PSScriptAnalyzer 1.24.0, poziom Error | 0 błędów w 7 plikach. Ten wynik nie obejmuje ostrzeżeń. |
| Start monitora | Testowa kopia z atrapą ADB, osobnym mutexem, ukrytą ikoną i wyłączonym śledzeniem w tle przeszła w stan braku urządzeń. |
| [Kompilacja](../build/Build-Launcher.ps1) | .NET Framework csc, WinExe AnyCPU, wersja 2.8.0.0. Program uruchamia sąsiedni skrypt i wymaga Windows PowerShell 5.1. |
| Pakiet lokalny | 12 plików. Po rozpakowaniu zgodne skróty plików, poprawna suma archiwum i kod 0 dla `ADB_Monitor.exe --check`. Opcja sprawdza parsowanie, nie łączy się z telefonem. |

Weryfikacja po pobraniu wymaga sumy opublikowanej razem z konkretnym ZIP-em. GitHub Actions buduje plik ponownie. Znaczniki czasu, kompilacja i ewentualny podpis mogą zmienić jego skrót.

### Widoki po poprawkach

| Okno | Polski | Angielski |
|---|---|---|
| Menedżer | [PL](audit-2.8.0/apps-PL.png) | [EN](audit-2.8.0/apps-EN.png) |
| Podgląd APK | [PL](audit-2.8.0/apk-PL.png) | [EN](audit-2.8.0/apk-EN.png) |
| Instalator | [PL](audit-2.8.0/installer-PL.png) | [EN](audit-2.8.0/installer-EN.png) |

### Odtworzenie testów

Uruchom w katalogu głównym repozytorium w Windows PowerShell 5.1 STA z modułami Pester 5 i PSScriptAnalyzer.

```powershell
Import-Module Pester -MinimumVersion 5.5.0
Invoke-Pester -Path ./tests -Output Detailed
$files = @('adb_monitor.ps1') + (Get-ChildItem build,tests -Filter '*.ps1').FullName
foreach ($file in $files) { Invoke-ScriptAnalyzer -Path $file -Severity Error }
.\build\Build-Launcher.ps1
.\build\Render-InstallerPreview.ps1
```

Skrypty z katalogu `audit-2.7.0` to historyczne materiały dowodowe. Odwołują się do plików wersji eff3d8b umieszczonych w podkatalogu `src` obok tych skryptów. Aktualne testy są w katalogu `tests`.

### Scenariusze do potwierdzenia na sprzęcie

1. Podłączyć dwa telefony. Przypiąć A, dodać paczkę plików, odłączyć A, ponownie go podłączyć. Sprawdzić brak operacji na B.
2. Przełączyć profil właściciela na profil dodatkowy. Sprawdzić blokadę zmian. Wykonać eksport APK i sprawdzić wynik z panelu historii.
3. Na urządzeniu testowym z osobnym zasilaniem sprawdzić odcięcie i przywrócenie po ponownym uruchomieniu, odłączeniu oraz chwilowej niedostępności gniazdka.
4. Sprawdzić parowanie, błędny port połączenia i ponowne połączenie. Zweryfikować stan sieci na telefonie.
5. Na czystym profilu Windows sprawdzić instalację standardową i przenośną, aktualizację, deinstalację, wysokie DPI, duży tekst i nawigację klawiaturą.

Nie wykonywano operacji na prawdziwym urządzeniu, instalacji OTA, przełączania fizycznego zasilania ani deinstalacji na komputerze użytkownika.

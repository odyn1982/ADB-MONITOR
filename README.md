# ADB Monitor

**Telefon z Androidem pod ręką w Windows.** Mały program obok zegara pokazuje, czy telefon jest połączony, i robi najczęstsze rzeczy jednym kliknięciem: zrzut ekranu, podgląd ekranu, nagranie, wysłanie plików, instalację aplikacji, stan baterii i logi.

[English](#english) · [Pobierz najnowszą wersję](https://github.com/odyn1982/ADB-MONITOR/releases/latest) · [Pełna instrukcja](INSTRUKCJA.txt) · [Lista zmian](CHANGELOG.md)

![Panel ADB Monitor z podłączonym telefonem testowym](docs/audit-3.0.0/panel-PL.png)

## Start w trzech krokach

1. [Pobierz ZIP](https://github.com/odyn1982/ADB-MONITOR/releases/latest), rozpakuj go w całości i uruchom `Install_ADB_Monitor.bat`. Instalator pobierze `adb.exe` od Google, jeśli go nie masz.
2. W telefonie włącz **Debugowanie USB**: Ustawienia → Informacje o telefonie → 7 razy „Numer kompilacji”, potem Opcje programisty.
3. Podłącz telefon kablem, odblokuj ekran i wybierz **Zezwalaj**. Zielona ikona obok zegara oznacza, że wszystko działa.

## Wymagania

- Windows 10 lub 11 (program używa wbudowanego PowerShell 5.1)
- telefon z Androidem i kabel USB, który przesyła dane
- bez uprawnień administratora i bez roota w telefonie

[scrcpy](https://github.com/Genymobile/scrcpy) jest potrzebny tylko do podglądu ekranu, a [ffmpeg](https://www.gyan.dev/ffmpeg/builds/) do konwersji nagrań.

## Warto wiedzieć

- **Limit ładowania** domyślnie jest wyłączony. Android bez roota nie pozwala komputerowi zatrzymać ładowania, więc program przypomina o odłączeniu ładowarki albo wyłącza gniazdko smart.
- **Prywatność:** program łączy się z internetem tylko po aktualizacje (za Twoją zgodą) i po narzędzia, które każesz pobrać. Nie wysyła danych o telefonie.
- **Wersję przenośną** na pendrive utworzysz w instalatorze.

## Dla osób zmieniających kod

Źródła są w `src/`. `build/Merge-Source.ps1` składa z nich `adb_monitor.ps1`, a testy w `tests/` działają w Windows PowerShell 5.1 (Pester 5.7.1):

```powershell
.\build\Merge-Source.ps1
.\build\Test-Source.ps1
Invoke-Pester .\tests
.\tests\Run-Smoke.ps1 -Lang PL
```

[Audyt funkcjonalny 3.0.0](docs/audit-functional-3.0.0/AUDYT_ADB_MONITOR_3.0.0_PL.md) obejmuje 32 ustalenia. [Raport poprawek 3.0.1](docs/AUDIT_FIXES_3.0.1.md) opisuje zmiany, wyniki i ograniczenia testów.

Wcześniejsze raporty obejmują [audyt wersji 2.8.0](docs/AUDIT_2.8.0_PL.md) i [co zostało poprawione w 3.0.0](docs/AUDIT_FIXES_3.0.0.md).

---

## English

**Your Android phone at hand in Windows.** A small program next to the clock shows whether the phone is connected and does the most common tasks with one click: screenshots, screen mirroring, recording, sending files, installing apps, battery state and logs. The interface is available in English and Polish.

1. [Download the ZIP](https://github.com/odyn1982/ADB-MONITOR/releases/latest), extract all of it and run `Install_ADB_Monitor.bat`. The installer downloads `adb.exe` from Google if you do not have it.
2. Turn on **USB debugging** on the phone: Settings → About phone → tap "Build number" 7 times, then Developer options.
3. Connect the phone with a cable, unlock the screen and choose **Allow**. A green icon next to the clock means that everything works.

You need Windows 10 or 11 and a USB cable that carries data. Administrator rights and root are not needed. See the [full manual](README_EN.txt).

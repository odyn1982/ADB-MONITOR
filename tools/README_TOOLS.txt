====================================================================
  ADB MONITOR v2.7.0 — FOLDER NARZĘDZI / TOOLS FOLDER (tools\)
====================================================================

[PL] Jak działa folder tools\?
--------------------------------------------------------------------
ADB Monitor automatycznie wykrywa narzędzia umieszczone tutaj
(priorytetowo przed systemowym PATH, dzięki czemu działa w 100%
samodzielnie również z pendrive'a w trybie Portable):

  tools\adb\      -> JEDYNA, najnowsza kopia adb.exe (+ AdbWinApi.dll,
                     AdbWinUsbApi.dll, opcjonalnie libwinpthread-1.dll oraz fastboot.exe
                     i mke2fs/make_f2fs, jeśli pochodzą z Platform-Tools).
                     Instalator porównuje wersje (adb version) między
                     wskazanym/pobranym adb.exe a adb.exe z paczki scrcpy
                     i kopiuje tutaj wyłącznie najnowszą wersję.
  tools\scrcpy\   -> scrcpy.exe + scrcpy-server + wszystkie biblioteki DLL
                     z folderu scrcpy (SDL2/SDL3, avcodec/avformat/avutil,
                     swresample/swscale, libusb itd.) z wyjątkiem AdbWin*.dll
                     (BEZ duplikatu adb.exe!) oraz scrcpy_run.bat do
                     ręcznego uruchamiania scrcpy ze wspólnym tools\adb\adb.exe.
  tools\ffmpeg\   -> ffmpeg.exe (+ opcjonalnie ffprobe.exe oraz DLL,
                     jeśli używasz wersji shared).

Narzędzia opcjonalne (v2.7) - instalator ich nie pobiera; wskaż je w
instalatorze (skopiuje je tutaj) albo wrzuć ręcznie:
  tools\gnirehtet\  -> gnirehtet.exe + gnirehtet.apk (wersja Rust, win64)
                       z github.com/Genymobile/gnirehtet/releases
                       (plik gnirehtet-rust-win64-v*.zip) - internet z PC
                       do telefonu przez USB (reverse tethering).
  tools\aapt2\      -> aapt2.exe (Android SDK build-tools albo plik
                       aapt2-<wersja>-windows.jar z maven.google.com,
                       rozpakowany jak ZIP) - okno
                       z informacjami o APK przed instalacją (nazwa,
                       wersja, min. SDK, uprawnienia, ikona). Wykrywany
                       też automatycznie z %LOCALAPPDATA%\Android\Sdk.
  tools\bundletool\ -> bundletool-all-*.jar (github.com/google/bundletool)
                       do instalacji plików .aab. Wymaga Javy 11+
                       (tools\jre\bin\java.exe, JAVA_HOME lub PATH),
                       np. Eclipse Temurin z adoptium.net.

Lista Universal Android Debloater (opis i ocena ryzyka pakietów w
Menedżerze aplikacji) jest pobierana na żądanie z repozytorium
Universal-Debloater-Alliance (licencja GPL-3.0) i zapisywana jako
uad_lists.json obok programu - nie jest dołączona do paczki.

Dlaczego jedno adb.exe i osobne podfoldery?
* Jedno adb.exe eliminuje błędy "adb server version doesn't match"
  i zrywanie połączeń ADB Wi-Fi / logcat przy uruchamianiu scrcpy.
* Osobne podfoldery scrcpy\ i ffmpeg\ zapobiegają konfliktom wersji
  bibliotek DLL (avcodec/avformat/avutil).
* ADB Monitor automatycznie przekazuje zmienną ADB do scrcpy oraz
  dodaje wszystkie podfoldery tools\ do PATH w konsoli ADB (CMD).


[EN] How does the tools\ folder work?
--------------------------------------------------------------------
ADB Monitor automatically detects tools placed here (with higher
priority than the system PATH, making both standard and Portable USB
setups completely self-contained):

  tools\adb\      -> SINGLE newest adb.exe (+ AdbWinApi.dll,
                     AdbWinUsbApi.dll, optional libwinpthread-1.dll plus fastboot.exe
                     and mke2fs/make_f2fs when installed from Platform-Tools).
                     The installer compares versions (adb version) between
                     selected/downloaded adb.exe and scrcpy's bundled adb.exe
                     and keeps only the newest version here.
  tools\scrcpy\   -> scrcpy.exe + scrcpy-server + every DLL from the scrcpy
                     folder (SDL2/SDL3, avcodec/avformat/avutil, swresample/
                     swscale, libusb, etc.) except AdbWin*.dll
                     (NO duplicate adb.exe!) plus scrcpy_run.bat for manual
                     launches using the shared tools\adb\adb.exe.
  tools\ffmpeg\   -> ffmpeg.exe (+ optional ffprobe.exe and DLLs
                     if using a shared FFmpeg build).

Optional tools (v2.7) - the installer does not download them; pick them in
the installer (it copies them here) or add them manually:
  tools\gnirehtet\  -> gnirehtet.exe + gnirehtet.apk (Rust build, win64)
                       from github.com/Genymobile/gnirehtet/releases
                       (gnirehtet-rust-win64-v*.zip) - PC internet
                       to the phone over USB (reverse tethering).
  tools\aapt2\      -> aapt2.exe (Android SDK build-tools, or the
                       aapt2-<version>-windows.jar from maven.google.com,
                       extracted like a ZIP) - APK info
                       dialog before installing (name, version, min SDK,
                       permissions, icon). Also auto-detected from
                       %LOCALAPPDATA%\Android\Sdk.
  tools\bundletool\ -> bundletool-all-*.jar (github.com/google/bundletool)
                       to install .aab files. Needs Java 11+
                       (tools\jre\bin\java.exe, JAVA_HOME or PATH),
                       e.g. Eclipse Temurin from adoptium.net.

The Universal Android Debloater list (package descriptions and risk
ratings in the App Manager) is downloaded on demand from the
Universal-Debloater-Alliance repository (GPL-3.0 licence) and saved as
uad_lists.json next to the program - it is not bundled.

Why a single adb.exe and separate subfolders?
* A single adb.exe eliminates "adb server version doesn't match" errors
  and prevents ADB Wi-Fi / logcat drops when launching scrcpy.
* Separate scrcpy\ and ffmpeg\ subfolders prevent DLL version conflicts
  (avcodec/avformat/avutil).
* ADB Monitor automatically passes the ADB env variable to scrcpy and
  adds all tools\ subfolders to PATH when opening the ADB Console (CMD).

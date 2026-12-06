====================================================================
  ADB MONITOR v2.6.1 — FOLDER NARZĘDZI / TOOLS FOLDER (tools\)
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

Why a single adb.exe and separate subfolders?
* A single adb.exe eliminates "adb server version doesn't match" errors
  and prevents ADB Wi-Fi / logcat drops when launching scrcpy.
* Separate scrcpy\ and ffmpeg\ subfolders prevent DLL version conflicts
  (avcodec/avformat/avutil).
* ADB Monitor automatically passes the ADB env variable to scrcpy and
  adds all tools\ subfolders to PATH when opening the ADB Console (CMD).

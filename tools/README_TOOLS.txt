====================================================================
  ADB MONITOR v2.6 — FOLDER NARZĘDZI / TOOLS FOLDER (tools\)
====================================================================

[PL] Jak działa folder tools\?
--------------------------------------------------------------------
ADB Monitor automatycznie wykrywa narzędzia umieszczone tutaj
(priorytetowo przed systemowym PATH, dzięki czemu działa w 100%
samodzielnie również z pendrive'a w trybie Portable):

  tools\adb\      -> adb.exe + AdbWinApi.dll, AdbWinUsbApi.dll,
                     libwinpthread-1.dll (oraz opcjonalnie fastboot.exe)
  tools\scrcpy\   -> scrcpy.exe + scrcpy-server + SDL2.dll,
                     avcodec/avformat/avutil/swresample/swscale DLLs,
                     libusb-1.0.dll
  tools\ffmpeg\   -> ffmpeg.exe (+ opcjonalnie ffprobe.exe oraz DLL,
                     jeśli używasz wersji shared)

Dlaczego osobne podfoldery?
scrcpy i ffmpeg korzystają z własnych bibliotek avcodec/avformat/avutil
w różnych wersjach. Osobne podfoldery zapobiegają konfliktom DLL, a
ADB Monitor automatycznie przekazuje zmienną ADB do scrcpy oraz dodaje
wszystkie podfoldery tools\ do PATH w konsoli ADB (CMD).


[EN] How does the tools\ folder work?
--------------------------------------------------------------------
ADB Monitor automatically detects tools placed here (with higher
priority than the system PATH, making both standard and Portable USB
setups completely self-contained):

  tools\adb\      -> adb.exe + AdbWinApi.dll, AdbWinUsbApi.dll,
                     libwinpthread-1.dll (and optional fastboot.exe)
  tools\scrcpy\   -> scrcpy.exe + scrcpy-server + SDL2.dll,
                     avcodec/avformat/avutil/swresample/swscale DLLs,
                     libusb-1.0.dll
  tools\ffmpeg\   -> ffmpeg.exe (+ optional ffprobe.exe and DLLs
                     if using a shared FFmpeg build)

Why separate subfolders?
scrcpy and ffmpeg often ship different versions of avcodec/avformat/
avutil DLLs. Separate subfolders prevent DLL conflicts, while ADB
Monitor automatically passes the ADB env variable to scrcpy and adds
all tools\ subfolders to PATH when opening the ADB Console (CMD).

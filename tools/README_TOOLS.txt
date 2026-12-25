====================================================================
  ADB MONITOR 3.0.0 - FOLDER NARZĘDZI / TOOLS FOLDER (tools\)
====================================================================

[PL]
--------------------------------------------------------------------
Program najpierw szuka narzędzi tutaj, a dopiero potem w systemie. Dzięki temu
wersja przenośna ma wszystko w jednym folderze. Wymagane jest tylko adb.exe.

  tools\adb\         adb.exe, AdbWinApi.dll, AdbWinUsbApi.dll
                     https://developer.android.com/tools/releases/platform-tools
  tools\scrcpy\      scrcpy.exe, scrcpy-server i pliki .dll z paczki scrcpy,
                     bez adb.exe i AdbWin*.dll
                     https://github.com/Genymobile/scrcpy/releases
  tools\ffmpeg\      ffmpeg.exe (oraz .dll, jeśli to wersja „shared”)
                     https://www.gyan.dev/ffmpeg/builds/
  tools\aapt2\       aapt2.exe. Program znajdzie go też w Android SDK.
                     Bez Android Studio: https://maven.google.com/web/index.html,
                     com.android.tools.build -> aapt2 -> plik
                     aapt2-<wersja>-windows.jar rozpakowany jak ZIP.
  tools\bundletool\  bundletool-all-<wersja>.jar (pliki AAB, wymaga Javy 11+)
                     https://github.com/google/bundletool/releases
  tools\jre\         Java 11+ (bin\java.exe), jeśli nie jest zainstalowana
                     https://adoptium.net
  tools\gnirehtet\   gnirehtet.exe i gnirehtet.apk z pliku
                     gnirehtet-rust-win64-v*.zip
                     https://github.com/Genymobile/gnirehtet/releases

Dlaczego jedno adb.exe?
  Dwie różne wersje adb.exe przerywają sobie nawzajem połączenia. Instalator
  porównuje wersje i zostawia nowszą. scrcpy dostaje jej adres od programu.
  Do ręcznego uruchamiania scrcpy służy tools\scrcpy\scrcpy_run.bat.

Lista ocen aplikacji (Universal Android Debloater, licencja GPL-3.0) nie jest
częścią paczki. Program pobiera ją na życzenie do folderu ustawień.


[EN]
--------------------------------------------------------------------
The program looks for tools here first and only then in the system. A portable
copy therefore keeps everything in one folder. Only adb.exe is required.

  tools\adb\         adb.exe, AdbWinApi.dll, AdbWinUsbApi.dll
                     https://developer.android.com/tools/releases/platform-tools
  tools\scrcpy\      scrcpy.exe, scrcpy-server and the .dll files of the scrcpy
                     package, without adb.exe and AdbWin*.dll
                     https://github.com/Genymobile/scrcpy/releases
  tools\ffmpeg\      ffmpeg.exe (and the .dll files of a "shared" build)
                     https://www.gyan.dev/ffmpeg/builds/
  tools\aapt2\       aapt2.exe. The program also finds it in the Android SDK.
                     Without Android Studio: https://maven.google.com/web/index.html,
                     com.android.tools.build -> aapt2 -> file
                     aapt2-<version>-windows.jar extracted like a ZIP.
  tools\bundletool\  bundletool-all-<version>.jar (AAB files, needs Java 11+)
                     https://github.com/google/bundletool/releases
  tools\jre\         Java 11+ (bin\java.exe) if it is not installed
                     https://adoptium.net
  tools\gnirehtet\   gnirehtet.exe and gnirehtet.apk from the file
                     gnirehtet-rust-win64-v*.zip
                     https://github.com/Genymobile/gnirehtet/releases

Why a single adb.exe?
  Two different versions of adb.exe keep breaking each other's connections. The
  installer compares the versions and keeps the newer one. scrcpy gets its
  path from the program. Use tools\scrcpy\scrcpy_run.bat to start scrcpy by hand.

The list of app ratings (Universal Android Debloater, GPL-3.0 licence) is not
part of the package. The program downloads it on request to the settings folder.

====================================================================
  ADB MONITOR 3.0.1 - USER MANUAL (EN)
====================================================================

1. WHAT IT IS
--------------------------------------------------------------------
ADB Monitor shows next to the Windows clock whether an Android phone is
connected to the computer, and keeps the most common tasks at hand:
screenshots, screen mirroring, recording, sending files, installing apps,
battery state and logs.

It runs on Windows 10 and 11 with the built-in PowerShell 5.1. It does not need
administrator rights. The interface is available in English and Polish.


2. QUICK START
--------------------------------------------------------------------
  1. Extract the WHOLE ZIP file and run Install_ADB_Monitor.bat.
     The installer downloads adb.exe from Google if the computer has none.
   Setup checks the SHA-256 digest of Platform Tools 37.0.4 for Windows.
   You can also select a working adb.exe without downloading the package.
  2. On the phone, turn on "USB debugging":
     Settings -> About phone -> tap "Build number" 7 times, then
     Settings -> Developer options -> USB debugging.
  3. Connect the phone with a cable, unlock the screen and choose "Allow"
     in the question on the phone.

A green icon next to the clock means that the phone is ready. Left-click it to
open the panel.

If Windows shows the blue SmartScreen window: "More info" -> "Run anyway". You
can read the .bat and .ps1 files in Notepad first.


3. THE ICON NEXT TO THE CLOCK
--------------------------------------------------------------------
  Green   phone connected (USB or Wi-Fi)
  Gray    no phone; USB sticks and disks are ignored
  Orange  the phone waits for your approval or the connection is changing
  Red     Windows sees the phone but ADB does not (see section 9)

  Left click   opens the panel.
  Right click  short menu: screenshot, screen, recording, sending files,
               device choice, panel, settings, exit.


4. THE PANEL
--------------------------------------------------------------------
The panel shows the selected phone, its battery, the charge limit and the last
job. Without a phone it shows the three steps to connect one.

  Screenshot  saves a PNG on the Desktop and copies the picture
  Screen      shows and controls the phone (needs scrcpy)
  Record      records up to 3 minutes; the second click stops it
  Send…       copies files to the Download folder on the phone

You can drag files from Explorer onto the "Drop APKs or files here" field. App
packages can be installed, other files are copied to Download.

The buttons in the bottom row open the remaining commands:

  Apps          app manager, install from a file, stop the app on the
                screen, caches, UAD risk ratings
  Files         phone storage, SD card and photos in Explorer, copied link
                or text to the phone, video conversion
  Battery       reading, health, limit, smart plug, resume charging
  Diagnostics   connection state, phone information, logs, reports
  ⋯             screen modes, phone settings, Shizuku / Porter, phone
                restart, Wi-Fi, jobs, updates


5. SETTINGS
--------------------------------------------------------------------
  General     language, start with Windows, notifications, results folder
  Battery     charge limit, alarm, smart plug, cut-off with root, Windows
              command at the limit
  Tools       paths of adb, scrcpy, ffmpeg, aapt2, bundletool, gnirehtet
  Updates     check once a week or now
  Advanced    classic menu and other options

"Show advanced features" adds, among others, DPI and resolution, bootloader,
OTA update, port forwarding, the ADB console, gnirehtet and dmesg. "Classic
menu" brings back the large menu known from version 2.x.


6. MAIN FEATURES
--------------------------------------------------------------------
Wi-Fi
  * "Connect over Wi-Fi…" looks for phones in the network. A phone on the cable
    moves to Wi-Fi with one button. With Android 11+ you can pair without a
    cable, with the code from Developer options.
* Use port 5555 on trusted networks only. Choose "Disconnect Wi-Fi
  connections" when finished. The app attempts to restore USB on the phone
  where it enabled the port. If this cannot be confirmed, connect that
  phone by cable and check the debugging settings. Android 11+ pairing
  with a code works independently.

Device selection
* Settings can remember a manually selected USB phone by its serial number.
  This is off by default. Automatic selection clears the saved number.

Installing apps
  * Supported files: APK, split APK sets, APKS, XAPK, APKM (with OBB data) and
    AAB. AAB needs bundletool and Java 11+.
  * With aapt2, the window before the installation shows the name, whether the
    app fits the phone, the version change and sensitive permissions.

App manager
  * Search and filters, APK export, permissions, background work, the log of
    one app, stop, disable, uninstall and restore.
  * Packages that the phone needs to work are blocked. Risky ones need an extra
    confirmation.
  * Changes apply to the main user of the phone (profile 0).

Charge limit (off by default)
  * Android without root does not let a computer stop charging. At the limit the
    program reminds you to unplug the charger.
  * Charging stops by itself only with a smart plug (Shelly, Tasmota, Home
    Assistant) or on a rooted phone.
  * Home Assistant needs an HTTPS address with a trusted certificate. The token
    is encrypted for your Windows account.
  * A cut-off on the phone lasts until you resume charging or restart the
    phone. The program resumes charging when it exits.
  * Panel -> Battery -> "Resume charging" also switches the plug on without the
    phone. If that fails and the phone charges, you can remove the note.

Mirroring and recording with scrcpy
  * The ⋯ menu has: phone screen off, low bandwidth, recording to MP4, picture
    with sound (MKV), phone camera, an app on a separate display, and keyboard
    and mouse (OTG). Some need a newer scrcpy and Android.
  * The program stops its ADB server while OTG is in use.

Jobs
  * Copying, installing and recording run in the background. "Jobs and history"
    shows the progress and the last results. You can stop copying, exports and
    recordings.
  * If you exit while a job is running, the program asks whether to wait or to
    stop it. An OTA update cannot be stopped from the program.

Logs and reports
  * The log of the whole phone or of one app, live recording, the full phone
    report (bugreport) and notifications about app crashes.
  * Logs and the bugreport can contain private data. The "ADB Monitor report to
    share" leaves out paths, serial numbers, settings and raw logs.


7. ADDITIONAL TOOLS
--------------------------------------------------------------------
Only adb.exe is required. Pick the others in the installer or in Settings, or
copy them to the tools\ folder next to the program.

  tools\adb\         adb.exe, AdbWinApi.dll, AdbWinUsbApi.dll  (required)
                     https://developer.android.com/tools/releases/platform-tools
  tools\scrcpy\      scrcpy.exe, scrcpy-server, *.dll - phone screen
                     https://github.com/Genymobile/scrcpy/releases
  tools\ffmpeg\      ffmpeg.exe - recordings to smaller MP4, GIF, MP3
                     https://www.gyan.dev/ffmpeg/builds/
  tools\aapt2\       aapt2.exe - name and permissions before installing
                     (part of Android Studio) or
                     https://maven.google.com/web/index.html
  tools\bundletool\  bundletool-all-<version>.jar - AAB files
                     https://github.com/google/bundletool/releases
  tools\jre\         Java 11+ (bin\java.exe) if it is not installed
                     https://adoptium.net
  tools\gnirehtet\   gnirehtet.exe, gnirehtet.apk - internet from the PC
                     https://github.com/Genymobile/gnirehtet/releases

The phone may also need the USB driver of its maker (Samsung, LG, Google).
Windows usually installs it by itself.


8. FILES, PORTABLE COPY, UPDATE, REMOVAL
--------------------------------------------------------------------
Program     %LOCALAPPDATA%\ADBMonitor
Settings    %LOCALAPPDATA%\ADB Monitor
Results     Desktop: screenshots and recordings, ADB_Logs, ADB_APK
            (you can change the folder in Settings)

If the chosen folder is offline, reconnect it or change it in Settings.
The application will not silently redirect output to the Desktop.
Transfers to a phone use temporary files. After interruption, check Download
for remaining .adb-monitor-*.part files. Existing folders are never merged.

Setup and the updater check the release files. In an unsigned build,
checksums detect changes but cannot establish publisher identity.
After interrupted setup, preserve the backups and rollback.txt. If two
charging-recovery.json files disagree about a phone, keep both and check
the power supply before retrying.

Portable copy: tick the portable copy in the installer and choose a folder, for
example on a USB stick. The program, its settings and tools then stay in one
folder, without shortcuts or entries in Windows. Start it with
Start_ADB_Monitor.bat.

Update: Settings -> Updates -> "Check now", or run the installer of the new
version. The downloaded file is verified with its SHA-256 checksum. Settings are
kept. The first start of 3.x copies settings of version 2.x to the new folder.

Removal: Windows Settings -> Apps -> ADB Monitor. The uninstaller asks whether
to delete the settings. It never deletes screenshots, recordings, logs or APK
files.

ADB_Monitor.exe starts the adb_monitor.ps1 script next to it. If the program
does not start, it shows the reason.


9. WHEN SOMETHING DOES NOT WORK
--------------------------------------------------------------------
Red icon although the phone is connected
  1. Unlock the screen and check that USB debugging is on.
  2. Change the USB mode on the phone to "File transfer".
  3. Use another cable. Some cables only charge.
  4. Install the USB driver of the phone maker.
  5. Panel -> Diagnostics -> "Connection check and logs…" ->
     "Restart the ADB server".

The phone waits for approval
  Unlock the screen and choose "Allow". If there is no question, unplug the
  cable and plug it in again.

Shizuku or Porter does not start after an app update
  Settings -> Advanced: paste the start command from the app. An empty field
  brings back automatic detection.

Reporting a problem
  Panel -> Diagnostics -> "ADB Monitor report to share…", then
  https://github.com/odyn1982/ADB-MONITOR/issues

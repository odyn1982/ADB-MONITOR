====================================================================
  ADB MONITOR v2.3 (Android / Samsung / LG / Universal) - MANUAL
====================================================================

1. WHAT IS ADB MONITOR?
--------------------------------------------------------------------
ADB Monitor is a lightweight Windows system tray utility (PowerShell)
for Android power users, custom ROM testers, and developers. It sits
quietly next to the clock, shows real-time ADB connection & battery
status, and provides 1-click access to MTP storage, wireless ADB,
screenshots, APK installs, scrcpy, reboots, and ROM bug logs.

It automatically distinguishes Android smartphones (Samsung, LG,
Google Pixel, Xiaomi, Motorola, Huawei, OnePlus, Sony, Nokia, etc.)
from USB flash drives, external SSDs/HDDs, hubs, and peripherals —
so plugged-in thumb drives will never trigger false USB alerts.


2. REQUIRED & OPTIONAL FILES
--------------------------------------------------------------------
A) Files included in the ADB Monitor package:
   - adb_monitor_en.ps1     [REQUIRED - English version]
     The main system tray script.
   - Install.bat            [RECOMMENDED - Installer launcher]
     Double-click to install (sets up shortcuts, optional Autostart,
     and can automatically download official ADB Platform-Tools).
   - install.ps1            [REQUIRED BY Install.bat]
     Interactive installer and uninstaller script launched by Install.bat.
   - README_EN.txt          [OPTIONAL] - This guide.
   (If sharing both languages, adb_monitor.ps1 and INSTRUKCJA.txt are
    the Polish equivalents.)

B) External Windows tools required:
   1. Android Platform-Tools (adb.exe) - [REQUIRED]
      Required to communicate with your phone over ADB.
      * The installer (Install.bat) will auto-detect an existing adb.exe
        or offer to download the official Google Platform-Tools ZIP
        automatically.
      * Manual download:
        https://developer.android.com/tools/releases/platform-tools
      * Needed files from Platform-Tools:
        adb.exe, AdbWinApi.dll, AdbWinUsbApi.dll (keep the whole folder).
      * You can also place adb.exe + DLLs directly next to adb_monitor_en.ps1.

   2. Android USB Drivers for Windows - [REQUIRED BY WINDOWS]
      * Samsung : Samsung Android USB Driver
      * LG      : LG Mobile Driver (LGUnitedMobileDriver)
      * Pixel / Generic : Google USB Driver
      (Windows 10/11 often installs MTP/ADB drivers via Windows Update.)

   3. scrcpy (scrcpy.exe) - [OPTIONAL]
      Only needed if you use "Mirror Phone Screen (scrcpy)".
      * Download: https://github.com/Genymobile/scrcpy/releases
      * Set path via tray menu: Path Settings -> Change scrcpy.exe path.

C) Files created automatically at runtime:
   - adb_path.txt / scrcpy_path.txt : saved executable paths.
   - adb_monitor_config.txt         : saved preferences (charge limit,
                                      root cutoff, Shizuku/Porter auto-start).
   - Desktop\ADB_Logs\              : folder where logcat, dmesg, and
                                      bugreport.zip files are saved.


3. INSTALLATION & LAUNCH
--------------------------------------------------------------------
Method 1 (Recommended - Installer):
  1. Extract all files to any folder.
  2. Double-click "Install.bat".
  3. Choose [2] (Install English version) and follow the prompts.
  4. Files are installed to %LOCALAPPDATA%\ADBMonitor (no admin rights
     required). Shortcuts are created in the Start Menu and optionally
     on the Desktop and Windows Startup.

Method 2 (Portable - No Installer):
  Create a Windows shortcut with Target:
    powershell.exe -NoProfile -WindowStyle Hidden -ExecutionPolicy Bypass -File "C:\path\to\adb_monitor_en.ps1"

Uninstall:
  Run "Install.bat" again and choose [3] (Uninstall).
  Your saved logs and screenshots on the Desktop are never deleted.


4. PHONE SETUP (ONCE PER DEVICE)
--------------------------------------------------------------------
  1. On your phone, go to Settings -> About Phone -> Software Information.
  2. Tap "Build number" 7 times to unlock Developer Options.
  3. Open Developer Options and enable "USB debugging".
  4. Connect via USB, unlock the screen, and tap "Allow" on the
     "Allow USB debugging?" prompt (check "Always allow from this computer").


5. SYSTEM TRAY DOT COLORS
--------------------------------------------------------------------
  - GRAY   : No phone connected (USB flash drives & disks are ignored).
  - GREEN  : Phone connected via ADB (USB or Wi-Fi) and ready.
             Hover over the dot to see model, connection type & battery.
  - YELLOW : Authorization required on phone screen (Unauthorized),
             or ADB server is restarting automatically.
  - RED    : Windows detects an Android phone on USB (Samsung, LG, etc.),
             but ADB cannot see it (check USB Debugging, MTP mode,
             data cable, or USB drivers).


6. TRAY MENU FEATURES (RIGHT-CLICK ON THE DOT)
--------------------------------------------------------------------
  - Open Phone / SD Card / Photos (DCIM\Camera)
    One-click Explorer access to Internal Storage, SD Card, or Camera
    photos over MTP.

  - ADB over Wi-Fi
    * Connect over Wi-Fi (from USB cable): detects phone IP, runs
      "adb tcpip 5555", and connects wirelessly so you can unplug USB.
    * Disconnect all Wi-Fi connections.

  - ADB Tools
    * Open ADB Console (CMD)       : opens Command Prompt in adb folder.
    * Take Screenshot              : saves PNG to Desktop + Clipboard.
    * Install APK file...          : installs any .apk via "adb install -r".
    * Mirror Phone Screen (scrcpy) : launches scrcpy for the active device.
    * Bug Logs / Diagnostics (ROM Devs) — saves ready-to-share files to
      Desktop\ADB_Logs with automatic Device/Android/ROM/Kernel header:
        1. Save current logcat (all buffers)
           Dumps all buffers (main, system, crash, radio, events).
        2. Save errors & crashes only (logcat E/F + crash)
           Compact file containing only Error/Fatal entries & crashes.
        3. Record live logcat (clear buffer & capture bug)
           Clears old logs and records in the background. Reproduce the
           bug on your phone, then click "Stop live logcat recording".
        4. Save kernel log (dmesg - requires root)
           Captures kernel messages (requires root / adb root).
        5. Generate full bugreport (bugreport.zip)
           Runs in the background (1-3 min) and builds a complete Android
           bugreport ZIP (logcat, dmesg, dumpsys, ANRs) — works without root!
        6. Open logs folder (Desktop\ADB_Logs).
    * Reboot Phone
      Normal Reboot / Recovery Mode / Bootloader (Fastboot) Mode /
      Download Mode (Odin - Samsung).

  - Battery & Charging (NEW in v2.3)
    * Live charging wattage (W), current (A), voltage (V), temperature (°C),
      and estimated time remaining to full charge (from Android batterystats
      or calculated from live current & capacity).
    * Configurable Charge Limit (default 80%; Off / 75% / 80% / 85% / 90% / 95%)
      with audible Windows notification when reached.
    * Optional "Hardware charge cutoff at limit (requires root)" — attempts
      to halt charging via kernel sysfs nodes (batt_slate_mode, input_suspend,
      charging_enabled); gracefully falls back to alert if unrooted.
    * "Resume charging now" — manually restores charging after cutoff.

  - Shizuku / Porter / SD Maid SE (NEW in v2.3)
    * Checks whether Shizuku, Porter (https://github.com/d4rken-org/porter),
      and SD Maid SE are installed and running.
    * One-click start / reconnect for Shizuku or Porter over ADB.
    * "Prepare & launch SD Maid SE" — ensures Porter/Shizuku is active,
      grants helpful ADB appops, and launches SD Maid SE on the phone.
    * "Auto-start Shizuku / Porter on connect" — automatically revives
      Shizuku or Porter whenever you plug in your phone after a reboot.

  - Check Now / Restart ADB Server / Path Settings / Exit.


7. TROUBLESHOOTING
--------------------------------------------------------------------
  - The dot stays RED when the phone is plugged in:
    1) Make sure USB Debugging is enabled and the screen is unlocked.
    2) Switch USB mode from "Charging only" to "File Transfer (MTP)".
    3) Right-click the tray dot -> "Restart ADB Server".
    4) Try another USB cable (some cables are charge-only).
    5) Install your phone manufacturer's Windows USB drivers.

  - System requirements:
    Windows 10 or Windows 11 (uses built-in Windows PowerShell 5.1,
    no extra runtimes or installations needed).

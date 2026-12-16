====================================================================
  ADB MONITOR v2.8.0 (PL / EN) - COMPLETE USER MANUAL (EN)
====================================================================

1. WHAT IS ADB MONITOR?
--------------------------------------------------------------------
ADB Monitor is a lightweight, bilingual (EN / PL) Windows system tray
utility for Android power users, custom ROM testers, and developers.

It runs on Windows 10 and Windows 11 using built-in Windows PowerShell
5.1 (no extra runtimes, no administrator privileges required) and
supports Samsung, LG, Google Pixel, Xiaomi, Motorola, Huawei, Honor,
OnePlus, OPPO, Realme, Sony, Nokia, ASUS, Nothing, and other Android
smartphones.

It automatically distinguishes Android smartphones from USB flash
drives, external SSDs/HDDs, card readers, USB hubs, mice, and keyboards
— so plugged-in thumb drives will never trigger false USB alerts.


2. PACKAGE CONTENTS & REQUIRED TOOLS
--------------------------------------------------------------------
A) Files included in ADB_Monitor_v2.8.0_Installer.zip:
   - Install_ADB_Monitor.bat    [RECOMMENDED - GUI Installer]
     Bilingual Setup Wizard (EN / PL). Installs per-user (no admin
     rights required), can auto-download official Google adb.exe,
     creates shortcuts, and registers the app in Windows Settings.
   - adb_monitor.ps1            [REQUIRED - Unified EN / PL script]
     Single bilingual script with live language switching and embedded
     USB status icons.
- ADB_Monitor.exe            [OPTIONAL - starts the adjacent script]
  Requires Windows PowerShell 5.1. Use --check to verify script syntax.
  If execution is blocked, run the script in Windows PowerShell for details.
   - Uninstall_ADB_Monitor.bat  [OPTIONAL - GUI Uninstaller]
     Cleanly removes the app, shortcuts, and Windows Apps entry (asks
     whether to keep or delete your saved configuration).
   - icons\                     [OPTIONAL - 4 USB .ico icons]
     * usb-connected-256.ico      (green  - ADB connected + shortcuts)
     * usb-disconnected-256_2.ico (gray   - no phone connected)
     * connected-error.ico        (orange - transitional/warning states)
     * usb-disconnected-256.ico   (red    - USB detected, no ADB)
     Note: all 4 icons are also embedded inside adb_monitor.ps1 so
     portable single-file usage works out of the box.
   - tools\                     [OPTIONAL - External tools folder]
     Dedicated directory for bundled tools in isolated subfolders
     (tools\adb\, tools\scrcpy\, tools\ffmpeg\ — no DLL conflicts).
     The installer automatically selects and copies only needed files!
   - README_EN.txt              - This manual (English).
   - INSTRUKCJA.txt             - Polish manual (Polski).
   - CHANGELOG.md               - Change history.

B) External Windows tools:
   1. Android Platform-Tools (adb.exe) - [REQUIRED]
      * The installer detects any existing adb.exe or downloads the
        official Google Platform-Tools ZIP (~15 MB) automatically.
      * Manual download:
        https://developer.android.com/tools/releases/platform-tools
      * Keep the whole folder (adb.exe, AdbWinApi.dll, AdbWinUsbApi.dll).

   2. Android USB Drivers for Windows - [REQUIRED BY WINDOWS]
      * Samsung : Samsung Android USB Driver
      * LG      : LG Mobile Driver (LGUnitedMobileDriver)
      * Pixel / Generic : Google USB Driver or OEM driver
      (Windows 10/11 often installs MTP/ADB drivers via Windows Update.)

   3. scrcpy (scrcpy.exe) - [OPTIONAL]
      Screen mirroring and unlimited-duration scrcpy recording.
      * Download: https://github.com/Genymobile/scrcpy/releases
      * Pick in the installer (auto-copies scrcpy.exe + scrcpy-server
        + required DLLs + scrcpy_run.bat to tools\scrcpy\ without a
        duplicate adb.exe — the installer compares 'adb version' and
        keeps a single newest copy in tools\adb\).

   4. FFmpeg (ffmpeg.exe) - [OPTIONAL]
      Convert screen recordings (MP4 -> smaller MP4 / animated GIF / MP3).
      * Download: https://www.gyan.dev/ffmpeg/builds/ or github.com/BtbN/FFmpeg-Builds
      * Pick in the installer (auto-copies to tools\ffmpeg\) or via Settings.

   5. gnirehtet (gnirehtet.exe + gnirehtet.apk) - [OPTIONAL, v2.7]
      PC internet to the phone over the USB cable (reverse tethering).
      * Download: https://github.com/Genymobile/gnirehtet/releases
        -> gnirehtet-rust-win64-v*.zip (Rust build, no Java needed).
      * Unzip and pick gnirehtet.exe in the installer, or copy
        gnirehtet.exe and gnirehtet.apk into tools\gnirehtet\ yourself.
        The adb.exe in that package is NOT needed (tools\adb\ is used).
      * On first start accept the VPN request on the phone.

   6. aapt2 (aapt2.exe) - [OPTIONAL, v2.7]
      APK info dialog before installing (name, version, min SDK,
      permissions, icon). Without aapt2 installing still works, just
      without this dialog.
      * With Android Studio nothing is needed - aapt2 is detected
        automatically in %LOCALAPPDATA%\Android\Sdk\build-tools\.
      * Without Android Studio: https://maven.google.com/web/index.html
        -> com.android.tools.build -> aapt2 -> newest version
        -> aapt2-<version>-windows.jar. It is a plain ZIP archive: rename it
        to .zip, extract and copy aapt2.exe into tools\aapt2\ (or pick it
        in the installer).

   7. bundletool (bundletool-all-*.jar) + Java 11+ - [OPTIONAL, v2.7]
      Installs .aab files (Android App Bundle).
      * bundletool: https://github.com/google/bundletool/releases
        -> bundletool-all-<version>.jar -> tools\bundletool\
        (or pick it in the installer).
      * Java (JRE 11 or newer), e.g. Eclipse Temurin: https://adoptium.net
        Install it normally (found via PATH / JAVA_HOME) or - for Portable
        mode - extract the ZIP build so that tools\jre\bin\java.exe exists.
        Android Studio's bundled Java is detected too.

   Target layout of the tools\ folder (everything except adb is optional):
      tools\adb\         adb.exe, AdbWinApi.dll, AdbWinUsbApi.dll
      tools\scrcpy\      scrcpy.exe, scrcpy-server, *.dll
      tools\ffmpeg\      ffmpeg.exe (+ DLLs of a shared build)
      tools\gnirehtet\   gnirehtet.exe, gnirehtet.apk
      tools\aapt2\       aapt2.exe
      tools\bundletool\  bundletool-all-<version>.jar
      tools\jre\         Java (bin\java.exe) - only if Java is not installed
   Paths can be changed later: Settings -> ... path.
   The Universal Android Debloater list does NOT go into tools\ - the app
   downloads it itself (App Manager -> Download UAD list).

C) Files & folders created automatically at runtime:
   - adb_path.txt / scrcpy_path.txt / ffmpeg_path.txt /
     gnirehtet_path.txt / aapt2_path.txt / bundletool_path.txt :
                                      saved executable paths.
   - uad_lists.json                 : downloaded UAD list (risk ratings).
   - adb_monitor_debug.log          : the program's error log.
   - adb_monitor_config.txt         : saved language (EN/PL), charge
                                      limit, popup alert, PC cutoff hook,
                                      Shizuku/Porter commands, GitHub repo.
   - Desktop\ADB_Logs\              : logcat, dmesg, and bugreport.zip.
   - Desktop\ADB_APK\               : exported APK files.


3. INSTALLATION, UPGRADE & UNINSTALL
--------------------------------------------------------------------
Method 1 (Recommended - GUI Installer):
  1. Extract the ENTIRE ZIP archive to any folder (do not launch the
     installer directly from inside the compressed ZIP).
  2. Double-click "Install_ADB_Monitor.bat".
     * If Windows Defender SmartScreen appears, click "More info" ->
       "Run anyway".
  3. Choose your language (English / Polski), install folder (default:
     %LOCALAPPDATA%\ADBMonitor), optional Google Platform-Tools download,
     and shortcuts (Start Menu, Desktop, Windows Startup).
  4. Click "Install".
   * Exit ADB Monitor from the tray and close running tools before upgrading.
     The installer preserves your adb_monitor_config.txt settings.

Method 2 (Portable Mode — e.g., USB Flash Drive):
  A) Via Install_ADB_Monitor.bat wizard (RECOMMENDED):
     1. Check "Portable mode (e.g., USB flash drive)".
     2. Select a destination folder on your USB drive (the wizard
        auto-suggests a connected removable drive, e.g., E:\ADB_Monitor_Portable).
     3. Click "Create Portable" — the wizard copies the script, icons,
        manuals, bundles selected tools (adb / scrcpy / ffmpeg) into
        tools\ using relative paths, and creates "Start_ADB_Monitor.bat".
     4. On any Windows PC (regardless of assigned drive letter),
        double-click "Start_ADB_Monitor.bat" to run ADB Monitor.
        No Windows shortcuts or registry entries are created.
  B) Manual launch of standalone adb_monitor.ps1:
     powershell.exe -NoProfile -STA -WindowStyle Hidden -ExecutionPolicy Bypass -File "C:\path\to\adb_monitor.ps1"
     Optional startup language override: -Language EN or -Language PL.

Uninstall:
  * Start Menu -> ADB Monitor -> Uninstall ADB Monitor, OR
  * Windows Settings -> Apps -> Installed apps -> ADB Monitor -> Uninstall, OR
  * Run "Uninstall_ADB_Monitor.bat" from the install folder.
  Saved logs, screenshots, recordings, and APKs on your Desktop are
  never deleted.
  External tools stay on disk. Remove them separately if no longer needed.


4. PHONE SETUP (ONCE PER DEVICE)
--------------------------------------------------------------------
  1. On your phone, go to Settings -> About Phone -> Software Information.
  2. Tap "Build number" 7 times to unlock Developer Options.
  3. Open Developer Options and enable "USB debugging".
  4. Connect via USB, unlock the screen, and check "Always allow from
     this computer" on the "Allow USB debugging?" prompt, then tap Allow.


5. SYSTEM TRAY USB ICON STATES
--------------------------------------------------------------------
  - GREEN USB ICON (checkmark)  : Phone connected via ADB (USB or Wi-Fi)
                                  and ready. Hover to see model, mode,
                                  battery %, W/A power, and time to full.
  - GRAY USB ICON (X)           : No phone connected (USB flash drives
                                  and external disks are ignored).
  - ORANGE USB ICON (checkmark) : Transitional state — authorization
                                  required on phone (Unauthorized),
                                  Offline, or ADB server restarting.
  - RED USB ICON (X)            : Windows detects an Android phone on
                                  USB, but ADB cannot see it (check USB
                                  Debugging, MTP mode, cable, or drivers).


6. TRAY MENU FEATURES (RIGHT-CLICK ON THE TRAY ICON)
--------------------------------------------------------------------
  [Active Device]
    * Defaults to Auto (prefers USB, then Wi-Fi) or lets you manually
      switch between multiple connected Android devices (USB and Wi-Fi).

  [Open Phone / Card / Photos (DCIM\Camera)]
    * One-click Windows Explorer access to Internal Storage, SD Card,
      or Camera photos over MTP.

  [Quick Actions (PC <-> Phone)]
    * Open URL from PC clipboard on phone
      Opens a copied URL (http/https/www) in your phone's browser.
    * Type text from PC clipboard into phone field
      Types clipboard text (up to 500 chars) directly into the focused
      input field on the phone (great for long passwords or codes).
    * Send file(s) to phone (adb push -> Download)...
      Multi-file picker that pushes files over ADB to /sdcard/Download
      and triggers Android's Media Scanner immediately. The transfer runs
      in the background (no time limit, the tray icon stays responsive)
      and every file's result is verified and reported in a notification.
    * Record phone screen (MP4, up to 3 min)
      Start/Stop toggle — records phone screen, cleanly finalizes the
      MP4 on stop and pulls it to Desktop (in the background). The temp
      file is removed from the phone only AFTER a verified download — if
      the pull fails, the recording stays on the phone (path is shown).
    * Convert video (ffmpeg: GIF / smaller MP4 / MP3)...  (NEW in v2.6)
      Converts recordings to compact MP4 (shorter side max 720 px, smaller
      videos are never upscaled; never overwrites an existing file),
      high-quality animated
      GIF (ideal for GitHub/Discord), or MP3 audio.

  [ADB over Wi-Fi]
    * Connect via Wi-Fi (from USB cable)
      Detects phone IP, runs "adb tcpip 5555", and connects wirelessly.
    * Pair wirelessly — Android 11+ (adb pair)...
      GUI dialog for cable-free Wireless Debugging pairing (pairing
      IP:port, 6-digit code, and optional connect IP:port).
    * Disconnect all Wi-Fi connections.

  [ADB Tools]
    * Device Info (storage, IP, system, root)...
    * Feature Compatibility (Android / Root)...  (NEW in v2.6)
      Automatically detects Android version, API level, manufacturer,
      and root status (adb root / su / no root). Shows which features
      are supported on the connected phone, disables unavailable items
      (e.g., dmesg & sysfs cutoff without root, Odin mode on non-Samsung
      devices), and suggests no-root alternatives.
      Clean summary dialog with "Copy to Clipboard": model, serial,
      Android/SDK, security patch, build/ROM, kernel, Wi-Fi IP, screen
      resolution/DPI, battery, Shizuku/Porter status, and internal /
      SD Card storage usage (df -h).
    * Open ADB Console (CMD)       : opens Command Prompt in adb folder.
    * Take Screenshot              : saves PNG to Desktop + Clipboard.
    * Install APK file...          : installs .apk via "adb install -r" (in the background).
    * Mirror Phone Screen (scrcpy) — 4 profiles:
        1. Standard
        2. Turn phone screen off (--turn-screen-off --stay-awake)
        3. Wi-Fi Low-Bandwidth (1024px / 2M / 30fps)
        4. Record screen via scrcpy (MP4 on Desktop, no 3-min limit)
    * App Management (no root):
        1. App Manager (Debloat / Export APK / Force-Stop)...
           GUI with live search and 5 filters (User, System, Disabled,
           All Installed, Uninstalled for user 0). Supports:
           - Export APK (single or split APKs to Desktop\ADB_APK)
           - Force-Stop and Clear Data (pm clear)
           - Disable / Debloat (pm disable-user --user 0)
           - Uninstall for user 0 (pm uninstall -k --user 0)
           - Enable / Restore (cmd package install-existing + pm enable)
        2. Quick Export APK from phone... (opens the App Manager with
           search; the export runs in the background and incomplete APK
           files are removed automatically).
        3. Clear app caches system-wide (pm trim-caches)
        4. Force-Stop current foreground app.
    * Error Logs / Diagnostics (ROM) — saves to Desktop\ADB_Logs with
      automatic Device / Android / ROM / Kernel header:
        1. Save current logcat (all buffers)
        2. Save errors & crashes only (logcat E/F + crash)
  3. Record live logcat without clearing the buffer. On save failure,
     copy the source file from the temporary directory shown.
        4. Save kernel log (dmesg - requires root)
        5. Generate full bug report (bugreport.zip - works without root!)
        6. Open logs folder (Desktop\ADB_Logs).
    * Reboot Phone:
      Normal Reboot / Recovery / Bootloader (Fastboot) /
      Download Mode (Odin - Samsung).

  [Battery & Charging]
    * Live charging power (W), current (A), voltage (V), temperature
      (°C), and estimated time remaining to full charge.
    * Charge Limit: Disabled / 75% / 80% (recommended) / 85% / 90% / 95%.
    * Show popup alert at limit (recommended without root)
      Plays an alert sound and displays a topmost popup reminding you
      to unplug the USB cable.
    * PC command at limit (e.g., Wi-Fi smart plug / uhubctl)...
      Optional Windows CMD command executed automatically when the limit
      is hit — enables real hardware cutoff via Wi-Fi smart plugs or
      PPPS USB hubs without rooting the phone.
    * Hardware charge cutoff on phone (root only) + Resume charging.
      Note: unrooted Android blocks writing to kernel charging sysfs
      nodes; leave this unchecked on non-rooted devices.
      IMPORTANT: the hardware cutoff is stored on the phone and stays
      active until "Resume charging" or a phone reboot. ADB Monitor
      resumes charging automatically when it exits and when the same
      phone is reconnected (if the battery has dropped below the limit).

  [Shizuku / Porter / SD Maid SE]
    * Live status check for Shizuku, Porter
      (https://github.com/d4rken-org/porter), and SD Maid SE (fixed
      process detection on Android 10+ mksh without root).
    * Auto-detects startup binaries via "pm path" (survives app updates
      when Android randomizes the package folder name).
    * Set / edit Shizuku / Porter startup command...
      Paste the exact command shown in Porter (Start by connecting to a
      computer -> View command) or Shizuku. The script normalizes the
      adb prefix and saves it permanently to adb_monitor_config.txt.
    * Prepare & launch SD Maid SE — starts Porter/Shizuku if needed,
      grants helpful ADB appops, and opens SD Maid SE.
    * Auto-start Shizuku/Porter on connect.

  [Settings]
    * Language / Język         : switch English (EN) <-> Polski (PL)
                                 instantly without restarting.
    * Run at Windows startup   : one-click Autostart toggle.
    * Check for updates (GitHub)... / Set GitHub repository...  (NEW in v2.6)
      Queries https://github.com/odyn1982/ADB-MONITOR for newer releases
      and can AUTOMATICALLY download the release ZIP, update program files
      (preserving your settings & tools\ folder), and relaunch the app!
    * Change adb.exe / scrcpy.exe / ffmpeg.exe path
    * Open tools folder (tools\).


6A. WHAT'S NEW IN v2.7
--------------------------------------------------------------------
  App installation
    * The installer has new gnirehtet / aapt2 / bundletool fields - the
      selected files (with gnirehtet.apk and required DLLs) go into tools\.
    * Install APK... now accepts several files at once (split APK ->
      adb install-multiple) and APKS / XAPK / APKM bundles (with OBB data)
      and AAB (needs bundletool + Java, see tools\).
    * With aapt2 (tools\aapt2\ or the Android SDK) a dialog shows name,
      version, min SDK, ABIs, permissions and icon before installing.
    * Quick actions -> Drop files window: drop packages (install) or any
      files/folders (copy to Download).
  Check the target before installing or copying. App management changes
  require the Android owner profile (user 0). If a pinned device disappears,
  select another target or switch to automatic mode.
* Jobs and history shows the target, step and last 20 session results.
  You can cancel copies and exports. Check for partial files afterwards.
  Phone
    * Tools -> Phone settings: animations 0.5x/1x/off, dark mode, stay awake
      while charging, DPI and resolution (a change must be confirmed, the
      default answer restores the previous value) and reset to defaults.
    * Tools -> Port forwarding (adb forward / adb reverse).
    * Reboot -> OTA update (adb sideload) from recovery.
    * Battery -> Battery health: charge cycles, design and current capacity
      (when the phone reports them; usually Android 14+ or root).
    * Battery -> Smart plug at limit: Shelly (Gen1/Gen2+), Tasmota or Home
      Assistant. Without root the app switches off the charger's plug at the
      limit and can switch it on again 5% lower. The Home Assistant token is
  encrypted with Windows DPAPI. Use HTTPS with a trusted certificate
  and re-enter your token when upgrading from 2.7 or changing host or port.
  Keep charging-recovery.json while a restore is pending. Reconnect the
  same device, verify plug settings and choose Resume charging.
    * Logs -> Notify about app crashes (logcat -b crash): notification with
      the app name, details saved in the logs folder.

  App Manager
    * New buttons: Permissions (grant/revoke), Battery optimization (Doze
      whitelist), App logcat (that process only).
    * The Universal Android Debloater list (downloaded on demand) shows the
      description and risk rating of the selected package.
    * SAFETY: disabling, uninstalling and clearing data of critical packages
      (e.g. systemui, settings, phone, package installer, permissions, network
      stack) and of packages rated 'Unsafe' by UAD is BLOCKED. Risky packages
      (launcher, keyboard, Google Play Services, Play Store, WebView, UAD
      'Expert'/'Advanced') need an extra confirmation (default: No).

  scrcpy and other tools
    * scrcpy: video + audio recording (MKV), phone camera, app on a virtual
      display (scrcpy 3.0+, Android 10+) and OTG mode (keyboard and mouse over
      USB without ADB - the ADB server is stopped while OTG runs).
    * gnirehtet: PC internet to the phone over USB (tools\gnirehtet\).
    * Wi-Fi -> Find phones on the network (mDNS): phones with Wireless
      debugging on, connect or pair with one click.
* Disconnect Wi-Fi requests USB mode for TCP 5555 sessions. Verify
  on the device that wireless debugging is off.

  Program
    * Modern Windows 10/11 notifications (can be turned off in Settings; no
      registry entries in Portable mode).
    * Event-driven device detection (adb track-devices) - faster reaction and
      less polling.
* Save diagnostics previews versions, language, mode and connection types.
  It omits paths, serials, configuration and raw logs.
* GitHub updates require a matching SHA-256. Signed installations require
  the same certificate. If startup is not confirmed, the updater attempts
  to restore the previous files. Keep the backup if rollback fails.
    * Screenshots go to the clipboard (this already worked before).


7. TROUBLESHOOTING
--------------------------------------------------------------------
  - Tray icon stays RED when phone is plugged in:
    1) Unlock the phone and confirm USB Debugging is enabled.
    2) Change USB mode from "Charging only" to "File Transfer (MTP)".
    3) Right-click tray icon -> "Restart ADB Server".
    4) Try another USB cable (some cables are charge-only).
    5) Install your manufacturer's Windows USB driver (Samsung/LG/Google).

  - On-device charge cutoff does not stop charging (no root):
    Unrooted Android blocks modifying kernel charging files. Uncheck
    "Hardware charge cutoff on phone (root only)" and use "Show popup
    alert at limit" or "PC command at limit" (smart plug / uhubctl).

  - Porter or Shizuku fails to start after an app update:
    Open Shizuku / Porter -> "Set / edit startup command..." and paste
    the updated command from the phone app (or leave it empty to let
    ADB Monitor auto-detect the new path).

  - Windows SmartScreen warning when running the installer:
    Click "More info" -> "Run anyway". Both .bat and .ps1 files are
    plain-text scripts you can inspect in Notepad.

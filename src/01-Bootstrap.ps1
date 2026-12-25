# ============================================================
# ADB Monitor v3.0.0 (PL / EN) - Full Edition
# ============================================================
# adb_monitor.ps1 is merged from the src\ folder by build\Merge-Source.ps1.
# Change the files in src\, not the merged script.
param(
    [string]$Language = "",
    [string]$UpdateReady = ""
)

Add-Type -AssemblyName System.Windows.Forms, System.Drawing, System.Net.Http
Add-Type -Namespace AdbMonitor -Name Native -MemberDefinition @'
[System.Runtime.InteropServices.DllImport("user32.dll")]
public static extern bool SetProcessDPIAware();
[System.Runtime.InteropServices.DllImport("user32.dll", SetLastError = true)]
public static extern bool DestroyIcon(System.IntPtr hIcon);
[System.Runtime.InteropServices.DllImport("user32.dll")]
public static extern bool SetForegroundWindow(System.IntPtr hWnd);
[System.Runtime.InteropServices.DllImport("user32.dll")]
public static extern bool ShowWindow(System.IntPtr hWnd, int command);
'@
# Must run before the first window: otherwise Windows stretches (blurs) every window at 125%+.
[void][AdbMonitor.Native]::SetProcessDPIAware()
[Windows.Forms.Application]::EnableVisualStyles()

# Prevent running multiple instances simultaneously
# Local\ = per Windows session (a second logged-on user can run their own copy).
# After a self-update the previous instance may still be shutting down: wait briefly instead of exiting at once.
$createdNew = $false
$mutex = New-Object System.Threading.Mutex($true, "Local\ADBMonitorTrayApp", [ref]$createdNew)
if (-not $createdNew) {
    $gotMutex = $false
    try { $gotMutex = $mutex.WaitOne(5000) } catch [System.Threading.AbandonedMutexException] { $gotMutex = $true }
    if (-not $gotMutex) { $mutex.Dispose(); exit }
}

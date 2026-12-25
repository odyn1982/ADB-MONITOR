# Finds and clicks windows of another process. Used only by Run-Smoke.ps1 and Install-Smoke.ps1.
Add-Type -AssemblyName System.Windows.Forms, System.Drawing
Add-Type -TypeDefinition @'
using System;
using System.Collections.Generic;
using System.Runtime.InteropServices;
using System.Text;
public static class TestWindows {
    private delegate bool Visit(IntPtr h, IntPtr p);
    [StructLayout(LayoutKind.Sequential)] public struct Rect { public int Left, Top, Right, Bottom; }
    [DllImport("user32.dll")] private static extern bool EnumWindows(Visit v, IntPtr p);
    [DllImport("user32.dll")] private static extern bool EnumChildWindows(IntPtr h, Visit v, IntPtr p);
    [DllImport("user32.dll")] private static extern bool IsWindowVisible(IntPtr h);
    [DllImport("user32.dll")] private static extern bool IsWindowEnabled(IntPtr h);
    [DllImport("user32.dll")] private static extern uint GetWindowThreadProcessId(IntPtr h, out uint pid);
    [DllImport("user32.dll", CharSet = CharSet.Unicode)] private static extern int GetClassName(IntPtr h, StringBuilder s, int n);
    [DllImport("user32.dll", CharSet = CharSet.Unicode)] private static extern IntPtr SendMessageTimeout(IntPtr h, uint m, IntPtr w, StringBuilder l, uint f, uint t, out IntPtr r);
    [DllImport("user32.dll")] private static extern IntPtr SendMessageTimeout(IntPtr h, uint m, IntPtr w, IntPtr l, uint f, uint t, out IntPtr r);
    [DllImport("user32.dll")] private static extern bool PostMessage(IntPtr h, uint m, IntPtr w, IntPtr l);
    [DllImport("user32.dll")] private static extern bool SetForegroundWindow(IntPtr h);
    [DllImport("user32.dll")] private static extern bool GetWindowRect(IntPtr h, out Rect r);
    [DllImport("user32.dll")] private static extern IntPtr GetParent(IntPtr h);
    [DllImport("user32.dll")] private static extern int GetDlgCtrlID(IntPtr h);
    public static string Text(IntPtr h) { var s = new StringBuilder(4000); IntPtr r; SendMessageTimeout(h, 0x000D, (IntPtr)s.Capacity, s, 2, 1000, out r); return s.ToString(); }
    public static string Class(IntPtr h) { var s = new StringBuilder(200); GetClassName(h, s, s.Capacity); return s.ToString(); }
    public static bool Visible(IntPtr h) { return IsWindowVisible(h); }
    public static bool Enabled(IntPtr h) { return IsWindowEnabled(h); }
    public static Rect Bounds(IntPtr h) { Rect r; GetWindowRect(h, out r); return r; }
    public static IntPtr[] Top() { var l = new List<IntPtr>(); EnumWindows((h, p) => { if (IsWindowVisible(h)) l.Add(h); return true; }, IntPtr.Zero); return l.ToArray(); }
    public static IntPtr[] Children(IntPtr w) { var l = new List<IntPtr>(); EnumChildWindows(w, (h, p) => { l.Add(h); return true; }, IntPtr.Zero); return l.ToArray(); }
    public static uint Owner(IntPtr h) { uint pid; GetWindowThreadProcessId(h, out pid); return pid; }
    public static void Front(IntPtr h) { SetForegroundWindow(h); }
    public static void Click(IntPtr button) { PostMessage(button, 0x00F5, IntPtr.Zero, IntPtr.Zero); }
    public static void Answer(IntPtr dialog, int id) { PostMessage(dialog, 0x0111, (IntPtr)id, IntPtr.Zero); }
    public static void Close(IntPtr h) { PostMessage(h, 0x0010, IntPtr.Zero, IntPtr.Zero); }
    public static void Select(IntPtr combo, int index) {
        IntPtr r; SendMessageTimeout(combo, 0x014E, (IntPtr)index, IntPtr.Zero, 2, 2000, out r);
        SendMessageTimeout(GetParent(combo), 0x0111, (IntPtr)((1 << 16) | (GetDlgCtrlID(combo) & 0xFFFF)), combo, 2, 2000, out r);
    }
}
'@

function Wait-Until([scriptblock]$condition, [int]$seconds, [string]$what) {
    $watch = [Diagnostics.Stopwatch]::StartNew()
    while ($watch.Elapsed.TotalSeconds -lt $seconds) {
        $value = & $condition
        if ($value) { return $value }
        Start-Sleep -Milliseconds 200
    }
    $open = @([TestWindows]::Top() | ForEach-Object { "[$([TestWindows]::Class($_))] $([TestWindows]::Text($_))" } | Where-Object { $_ -notmatch '\] $' })
    throw "Waited $seconds s for: $what. Open windows: $($open -join '; ')"
}

function Find-TestWindow([string]$title, [bool]$messageBox) {
    foreach ($h in [TestWindows]::Top()) {
        if (([TestWindows]::Class($h) -eq '#32770') -eq $messageBox -and [TestWindows]::Text($h) -eq $title) { return $h }
    }
    return $null
}

function Get-DialogText([IntPtr]$window) {
    return (@([TestWindows]::Children($window) | ForEach-Object { [TestWindows]::Text($_) } | Where-Object { $_ }) -join ' | ')
}

function Find-TestButton([IntPtr]$window, [string]$text) {
    foreach ($h in [TestWindows]::Children($window)) {
        if ([TestWindows]::Visible($h) -and [TestWindows]::Enabled($h) -and [TestWindows]::Text($h).Replace('&', '') -eq $text) { return $h }
    }
    return $null
}

function Save-WindowPicture([IntPtr]$window, [string]$path) {
    [TestWindows]::Front($window)
    Start-Sleep -Milliseconds 400
    $r = [TestWindows]::Bounds($window)
    $bmp = New-Object System.Drawing.Bitmap ([Math]::Max(1, $r.Right - $r.Left)), ([Math]::Max(1, $r.Bottom - $r.Top))
    $g = [System.Drawing.Graphics]::FromImage($bmp)
    try { $g.CopyFromScreen($r.Left, $r.Top, 0, 0, $bmp.Size); $bmp.Save($path, [System.Drawing.Imaging.ImageFormat]::Png) }
    catch { Write-Host "Picture $(Split-Path $path -Leaf): $($_.Exception.Message)" } finally { $g.Dispose(); $bmp.Dispose() }
}

function Get-MonitorProcess([string]$folder) {
    # The program started from this folder, not another PowerShell of the build
    $marker = (Join-Path $folder 'adb_monitor.ps1')
    return (Get-CimInstance Win32_Process -Filter "Name='powershell.exe'" | Where-Object { $_.CommandLine -and $_.CommandLine.Contains($marker) } | Select-Object -First 1)
}

function Stop-LabProcesses([string]$folder) {
    # Only programs of this test: PowerShell with the script from the folder, and adb.exe from the folder.
    $monitor = Get-MonitorProcess $folder
    if ($monitor) { Stop-Process -Id $monitor.ProcessId -Force }
    foreach ($p in Get-Process -Name adb -ErrorAction SilentlyContinue) {
        if ($p.Path -and $p.Path.StartsWith($folder + '\', [StringComparison]::OrdinalIgnoreCase)) { $p.Kill(); [void]$p.WaitForExit(3000) }
    }
}

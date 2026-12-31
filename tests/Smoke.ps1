# Opens every window of the merged program with a fake phone, checks its layout and takes pictures.
# Nothing here touches a real phone: adb.exe is tests\fake-adb (see Build-FakeAdb.ps1).
# Use: powershell -STA -File tests\Smoke.ps1 -App <folder with adb_monitor.ps1 and tools\adb> -Out <folder> [-Lang EN]
param([Parameter(Mandatory)][string]$App, [Parameter(Mandatory)][string]$Out, [string]$Lang = 'PL', [string]$Only = '', [string]$Tag = '')
$ErrorActionPreference = 'Continue'
Add-Type -AssemblyName System.Windows.Forms, System.Drawing
# Before the first window, like the program itself: otherwise Windows shows a stretched 96 DPI picture.
Add-Type -Namespace AdbMonitorTest -Name Dpi -MemberDefinition '[DllImport("user32.dll")] public static extern bool SetProcessDPIAware(); [DllImport("user32.dll")] public static extern bool IsWindowVisible(IntPtr h);'
[void][AdbMonitorTest.Dpi]::SetProcessDPIAware()
[void][IO.Directory]::CreateDirectory($Out)
$smoke = @{
    Problems = New-Object Collections.Generic.List[string]; Notes = New-Object Collections.Generic.List[string]
    Step = -1; Name = ''; Seen = 0; Busy = $false; Started = [Diagnostics.Stopwatch]::StartNew(); Taken = @{}
}

function Wait-Paint([int]$milliseconds) {
    # Menus fade in and windows are drawn later: let them finish before the picture.
    $until = (Get-Date).AddMilliseconds($milliseconds)
    do { [Windows.Forms.Application]::DoEvents(); Start-Sleep -Milliseconds 20 } while ((Get-Date) -lt $until)
}

function Add-PanelPicture([string]$name) {
    # On top of other programs only for the picture: Windows does not let a test take the focus.
    $script:PanelForm.TopMost = $true
    Wait-Paint 300
    Add-SmokePicture $name $script:PanelForm.Bounds
    $script:PanelForm.TopMost = $false
    Test-SmokeLayout $name $script:PanelForm
}

function Add-SmokePicture([string]$name, $bounds) {
    $bmp = New-Object Drawing.Bitmap $bounds.Width, $bounds.Height
    $g = [Drawing.Graphics]::FromImage($bmp)
    try { $g.CopyFromScreen($bounds.Location, [Drawing.Point]::Empty, $bounds.Size); $bmp.Save((Join-Path $Out "$($name)_$Lang.png"), [Drawing.Imaging.ImageFormat]::Png) }
    catch { $smoke.Notes.Add("$name picture: $($_.Exception.Message)") } finally { $g.Dispose(); $bmp.Dispose() }
}

function Test-SmokeLayout([string]$name, $form) {
    # Text that does not fit, controls outside their parent, missing accessible names, single "&" with a space.
    $queue = New-Object Collections.Queue
    $queue.Enqueue($form)
    while ($queue.Count) {
        $parent = $queue.Dequeue()
        foreach ($c in $parent.Controls) {
            if (-not $c.Visible) { continue }
            $queue.Enqueue($c)
            $what = "$name [$($c.GetType().Name)] '$($c.Text)'"
            if ($c -is [Windows.Forms.Button] -or $c -is [Windows.Forms.Label] -or $c -is [Windows.Forms.CheckBox] -or $c -is [Windows.Forms.LinkLabel]) {
                $need = $c.GetPreferredSize([Drawing.Size]::Empty)
                if (-not $c.AutoSize -and -not $c.AutoEllipsis -and $c.Text -and $need.Width -gt $c.Width -and $c.Height -lt 1.6 * $need.Height) { $smoke.Problems.Add("$what cut: needs $($need.Width), has $($c.Width)") }
                if ($c.UseMnemonic -and $c.Text -match '(?<!&)&(\s|$)') { $smoke.Problems.Add("$what has a lost '&'") }
            }
            $scrolls = $parent -is [Windows.Forms.ScrollableControl] -and $parent.AutoScroll
            if (-not $scrolls -and $parent.ClientSize.Width -gt 0 -and ($c.Right -gt $parent.ClientSize.Width + 2 -or $c.Bottom -gt $parent.ClientSize.Height + 2) -and $c.Dock -eq 'None') { $smoke.Problems.Add("$what outside its parent: $($c.Bounds) in $($parent.ClientSize)") }
            if ($c -is [Windows.Forms.ListView] -and $c.Height -lt 80) { $smoke.Problems.Add("$what is only $($c.Height) high") }
            if ($c -is [Windows.Forms.Label] -and -not $c.UseMnemonic -and $c.Text -match '&[^\s&]') { $smoke.Problems.Add("$what shows a raw '&'") }
            if ($c -is [Windows.Forms.TextBox] -or $c -is [Windows.Forms.ComboBox] -or $c -is [Windows.Forms.ListView]) { if (-not $c.AccessibleName) { $smoke.Problems.Add("$what has no accessible name") } }
        }
    }
    if (-not [AdbMonitorTest.Dpi]::IsWindowVisible($form.Handle)) { $smoke.Problems.Add("$name is not visible on the screen") }
    $area = [Windows.Forms.Screen]::FromControl($form).WorkingArea
    if (-not $area.Contains($form.Bounds)) { $smoke.Problems.Add("$name window $($form.Bounds) outside the screen $area") }
}

function Get-TopWindow {
    $all = @([Windows.Forms.Application]::OpenForms | Where-Object { $_.Visible -and (-not $script:PanelForm -or $_ -ne $script:PanelForm) })
    if ($all.Count) { return $all[-1] }
}

function Show-MenuPicture([string]$name, $menu, $at) {
    $menu.Show($at)
    Wait-Paint 400
    foreach ($i in $menu.Items) { if ($i -is [Windows.Forms.ToolStripMenuItem] -and -not $i.Text) { $smoke.Problems.Add("$name has an item without text") } }
    Add-SmokePicture $name $menu.Bounds
    $area = [Windows.Forms.Screen]::PrimaryScreen.WorkingArea
    if ($menu.Height -gt $area.Height) { $smoke.Problems.Add("$name is higher than the screen: $($menu.Height)") }
    $smoke.Notes.Add("$name $($menu.Items.Count) items, height $($menu.Height)")
    $menu.Close()
}

$steps = @(
    @{ Name = 'start'; Wait = 6000; Do = {
        if ($script:ActiveSerial -ne 'LAB0001') { $smoke.Problems.Add("no active phone: '$($script:ActiveSerial)', state $($script:LastState)") }
        if (Get-TopWindow) { $smoke.Problems.Add("a window opened by itself: $((Get-TopWindow).Text)") } } }
    @{ Name = 'traymenu'; Do = { Show-MenuPicture 'traymenu' $notify.ContextMenuStrip (New-Object Drawing.Point 20, 20) } }
    @{ Name = 'panel'; Do = {
        $w = [Diagnostics.Stopwatch]::StartNew(); Show-Panel; [Windows.Forms.Application]::DoEvents()
        $smoke.Notes.Add("panel opened in $($w.ElapsedMilliseconds) ms") } }
    @{ Name = 'panel-shot'; Wait = 1500; Do = { Add-PanelPicture 'panel' } }
    @{ Name = 'panel-menus'; Do = { foreach ($n in 'PanelApps', 'PanelFiles', 'PanelBattery', 'PanelDiagnostics', 'PanelMore') { $m = New-PanelMenu $n; Show-MenuPicture "menu-$n" $m (New-Object Drawing.Point 20, 20); $m.Dispose() } } }
    @{ Name = 'classicmenu'; Do = { $script:ClassicMenu = $true; Show-MenuPicture 'classicmenu' $notify.ContextMenuStrip (New-Object Drawing.Point 20, 20); $script:ClassicMenu = $false } }
    @{ Name = 'apps'; Stay = 8; Do = {
        $appItem = New-CommandItem 'appmanager'
        try { $appItem.PerformClick() } finally { $appItem.Dispose() } } }
    @{ Name = 'settings-general'; Do = { [void](Show-SettingsDialog 0) } }
    @{ Name = 'settings-battery'; Do = { [void](Show-SettingsDialog 1) } }
    @{ Name = 'settings-tools'; Do = { [void](Show-SettingsDialog 2) } }
    @{ Name = 'settings-updates'; Do = { [void](Show-SettingsDialog 3) } }
    @{ Name = 'settings-advanced'; Do = { [void](Show-SettingsDialog 4) } }
    @{ Name = 'diagnostics'; Stay = 6; Do = { Show-DiagnosticsDialog } }
    @{ Name = 'jobs'; Do = { Add-JobResult 'Test 1' 'ok'; Add-JobResult 'Test 2' 'warn'; Show-JobsDialog } }
    @{ Name = 'wifi'; Stay = 6; Do = { Show-WifiDialog } }
    @{ Name = 'pair'; Do = { Pair-AdbWifi11 } }
    @{ Name = 'plug'; Do = { Show-SmartPlugDialog } }
    @{ Name = 'ports'; Do = { Show-PortForwardDialog } }
    @{ Name = 'permissions'; Do = { Show-AppPermissionsDialog 'LAB0001' 'com.example.app' } }
    @{ Name = 'phoneinfo'; Do = { Show-DeviceInfoDialog } }
    @{ Name = 'compat'; Do = { Show-FeatureCompatibilityDialog } }
    @{ Name = 'bathealth'; Do = { Invoke-AppCommand 'bathealth' } }
    @{ Name = 'input'; Do = { [void](Edit-ChargeHook) } }
    @{ Name = 'drop'; Do = { Show-DropWindow } }
    @{ Name = 'apk'; Do = {
        $info = @{ Package = 'com.example.app'; Label = 'Example App'; VersionName = '1.4.2'; VersionCode = '142'; MinSdk = 24; TargetSdk = 34; Abis = 'arm64-v8a'; Icon = ''; Permissions = @('android.permission.CAMERA', 'android.permission.RECORD_AUDIO', 'android.permission.INTERNET', 'android.permission.ACCESS_FINE_LOCATION') }
        $form = New-ApkConfirmForm (Join-Path $App 'adb_monitor.ps1') $info 'example.apk' 1
        Update-ApkVerdict $form.Tag @{ Abis = @('arm64-v8a'); VersionCode = 141L; VersionName = '1.4.1' }
        try { [void](Show-AppDialog $form) } finally { $form.Dispose() } } }
    @{ Name = 'consent'; Do = { $script:UpdateCheckMode = 'ask'; $script:FirstRun = $false; Show-StartNotices; $script:UpdateCheckMode = 'off' } }
    @{ Name = 'update'; Do = { [void](Show-ChoiceDialog (T 'UpdTitle') (T 'UpdNewAvailAuto' @('9.9.9')) @(@{ Id = 'a'; Text = (T 'UpdBtnUpdate'); Kind = 'Primary' }, @{ Id = 'b'; Text = (T 'UpdBtnNotes') }, @{ Id = 'later'; Text = (T 'UpdBtnLater') }) 'later') } }
    @{ Name = 'resume'; Do = { $script:Recovery['LAB0009'] = @{ Serial = 'LAB0009'; Kind = 'root'; Model = 'Pixel 8' }; try { Resume-ChargingByUser } finally { $script:Recovery.Clear() } } }
    @{ Name = 'report'; Do = { Show-ReportDialog (T 'DiagTitle') (Get-ShareableDiagnostics) } }
    @{ Name = 'steps'; Do = { $script:SmokePhone = $script:ActiveSerial; [IO.File]::WriteAllText((Join-Path $App 'tools\adb\devices.txt'), "List of devices attached`n`n") } }
    @{ Name = 'steps-shot'; Wait = 9000; Do = { Update-Panel $script:PanelForm.Tag; Add-PanelPicture 'panel-nophone'; if ($script:ActiveSerial) { $smoke.Problems.Add('the phone did not disappear') } } }
    @{ Name = 'exit'; Do = { $smoke.ExitAsked = $true; Request-AppExit } }
)
if ($Only) { $steps = @($steps | Where-Object { $_.Name -in @('start', 'exit') + $Only.Split(',') }) }

$quiet = 'start', 'traymenu', 'panel', 'panel-shot', 'panel-menus', 'classicmenu', 'steps', 'steps-shot', 'exit'

function Step-Smoke {
    if ($smoke.Busy -or (Get-TopWindow)) { return }
    $next = $steps[$smoke.Step + 1]
    if (-not $next) { return }
    if ($next.Wait) { if (-not $next.Until) { $next.Until = (Get-Date).AddMilliseconds($next.Wait) }; if ((Get-Date) -lt $next.Until) { return } }
    $smoke.Step++; $smoke.Name = $next.Name; $smoke.Seen = 0; $smoke.Busy = $true
    try { . $next.Do } catch { $smoke.Problems.Add("$($next.Name) failed: $($_.Exception.Message) at $($_.InvocationInfo.ScriptName):$($_.InvocationInfo.ScriptLineNumber)") }
    finally { $smoke.Busy = $false }
    if ($next.Name -notin $quiet -and -not $smoke.Taken[$next.Name] -and $next.Name -ne 'drop') { $smoke.Problems.Add("$($next.Name): no window appeared") }
}

function Watch-Smoke {
    $form = Get-TopWindow
    if (-not $form) { $smoke.Seen = 0; return }
    $smoke.Seen++
    $stay = $steps[[Math]::Max(0, $smoke.Step)].Stay
    if ($smoke.Seen -lt $(if ($stay) { $stay } else { 3 })) { return }
    if ($smoke.Name -eq 'apps') {
        if ($form.Tag.Busy -and $smoke.Seen -lt 60) { return }
        if (-not $smoke.RetriedApps -and $form.Tag.Apps.Count) {
            $smoke.RetriedApps = $true
            $form.Tag.Refresh.PerformClick()
            if (-not $form.Tag.Busy) { $smoke.Problems.Add('refresh did not start') }
            Stop-AdbReads
            if ($form.Tag.Busy -or -not $form.Tag.Refresh.Enabled) { $smoke.Problems.Add('cannot retry after interruption') }
            $form.Tag.Refresh.PerformClick()
            $smoke.Seen = 0
            return
        }
        if ($form.Tag.Failed -or -not $form.Tag.Apps.Count -or -not $form.Tag.Refresh.Enabled) { $smoke.Problems.Add('app list missing or refresh disabled') }
    }
    $smoke.Seen = 0
    if (-not $smoke.Taken[$smoke.Name]) {
        $smoke.Taken[$smoke.Name] = $true
        $smoke.Notes.Add("$($smoke.Name) $($form.Width)x$($form.Height) '$($form.Text)'")
        Add-SmokePicture $smoke.Name $form.Bounds
        Test-SmokeLayout $smoke.Name $form
    }
    $form.Close()
}

$walk = New-Object Windows.Forms.Timer; $walk.Interval = 200; $walk.Add_Tick({ Step-Smoke }); $walk.Start()
$watch = New-Object Windows.Forms.Timer; $watch.Interval = 300; $watch.Add_Tick({ Watch-Smoke }); $watch.Start()
$guard = New-Object Windows.Forms.Timer; $guard.Interval = 1000
$guard.Add_Tick({ if ($smoke.Started.Elapsed.TotalSeconds -gt 170) { $smoke.Problems.Add("stopped at step '$($smoke.Name)' after 170 s"); $guard.Stop(); [Windows.Forms.Application]::Exit() } }); $guard.Start()

. (Join-Path $App 'adb_monitor.ps1') -Language $Lang
if (-not $smoke.ExitAsked) { $smoke.Problems.Add('the program ended before the last step') }
foreach ($t in $walk, $watch, $guard) { $t.Stop() }
$log = Join-Path $script:AppDataDir 'adb_monitor_debug.log'
$lines = @("SMOKE $Lang PowerShell $($PSVersionTable.PSVersion), $($smoke.Taken.Count) windows, $([int]$smoke.Started.Elapsed.TotalSeconds) s", 'NOTES:') + @($smoke.Notes)
$lines += 'ERRORS:'; $lines += @($Error | Select-Object -First 40 | ForEach-Object { "$($_.Exception.Message) | $(if ($_.InvocationInfo) { "$($_.InvocationInfo.ScriptLineNumber): $([string]$_.InvocationInfo.Line.Trim())" })" })
if (Test-Path -LiteralPath $log) {
    $entries = [IO.File]::ReadAllLines($log)
    $lines += 'LOG:'; $lines += $entries
    foreach ($e in $entries) { if ($e -match 'Unexpected error|Main loop|Cleanup|Poll|Session end') { $smoke.Problems.Add("log: $e") } }
}
$lines += "PROBLEMS: $($smoke.Problems.Count)"; $lines += @($smoke.Problems)
[IO.File]::WriteAllLines((Join-Path $Out "smoke_$Lang$Tag.txt"), [string[]]$lines)
$lines | Write-Output
if ($smoke.Problems.Count) { exit 1 }
exit 0

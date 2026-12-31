# --- Panel of the active phone: which phone, in what state, what can be done, what is going on ---
function New-ChecklistBox {
    # Shown instead of the phone data when no phone is ready: three steps, the finished ones are ticked.
    $grid = New-AppGrid @('100%') 'Top'
    $ui = @{ Grid = $grid; Steps = @(); Problem = New-AppLabel '' 'Danger' }
    Add-GridRow $grid @((New-AppLabel (T 'StepsTitle') 'Bold'))
    foreach ($i in 1..3) {
        $step = New-AppLabel (T "Step$i")
        $step.MaximumSize = New-Object System.Drawing.Size(380, 0)
        $ui.Steps += $step
        Add-GridRow $grid @($step)
    }
    $ui.Problem.MaximumSize = New-Object System.Drawing.Size(380, 0)
    Add-GridRow $grid @($ui.Problem)
    $ui.Adb = New-AppButton (T 'StepsPickAdb') 'Secondary' { [void](Select-AdbExecutable) }
    $wifi = New-AppButton (T 'MenuWifiWindow') 'Secondary' { Invoke-AppCommand 'wifi' }
    $check = New-AppButton (T 'MenuCheckNow') 'Primary' { Invoke-AppCommand 'check' }
    Add-GridRow $grid @((New-ButtonRow @($check, $wifi, $ui.Adb) -Left))
    return $ui
}

function New-PhoneBox {
    $grid = New-AppGrid @('100%') 'Top'
    $ui = @{
        Grid = $grid; Shown = @()
        Details = New-AppLabel '' 'Muted'
        Battery = New-AppLabel '' 'Bold'
        Power   = New-AppLabel ''
        Limit   = New-AppLabel ''
        Bar     = New-Object System.Windows.Forms.ProgressBar
    }
    $ui.Bar.Dock = 'Fill'
    $ui.Bar.Style = 'Continuous'
    $ui.Bar.AccessibleName = T 'BatPrefix'
    $ui.Bar.Margin = New-Object System.Windows.Forms.Padding(0, 6, 8, 6)
    $bat = New-AppGrid @('auto', '100%', 'auto') 'Top'
    Add-GridRow $bat @($ui.Battery, $ui.Bar, $ui.Power) '28'
    $limit = New-AppGrid @('100%', 'auto') 'Top'
    $change = New-AppButton (T 'PanelChange') 'Secondary' { param($s, $e) Show-LimitMenu $s }
    $ui.Limit.Anchor = 'Left'
    Add-GridRow $limit @($ui.Limit, $change)
    $actions = New-AppGrid @('25%', '25%', '25%', '25%') 'Top'
    $row = foreach ($a in @('screenshot', 'PanelShot'), @('mirror', 'PanelMirror'), @('record', 'PanelRecord'), @('push', 'PanelSend')) {
        $b = New-AppButton (T $a[1]) $(if ($a[0] -eq 'screenshot') { 'Primary' } else { 'Secondary' })
        $b.Tag = $a[0]
        $b.Dock = 'Fill'
        $b.MinimumSize = New-Object System.Drawing.Size(80, 40)
        $b.AccessibleName = (T $script:AppCommands[$a[0]].Key)
        $b.Add_Click({ param($s, $e) Invoke-AppCommand ([string]$s.Tag) })
        if ($a[0] -eq 'record') { $ui.Record = $b }
        $b
    }
    Add-GridRow $actions $row
    foreach ($c in $ui.Details, $bat, $limit, $actions) { Add-GridRow $grid @($c) }
    return $ui
}

function Show-LimitMenu($button) {
    $menu = $button.FindForm().Tag.LimitMenu
    $menu.Show($button, (New-Object System.Drawing.Point(0, $button.Height)))
}

function New-JobsBox {
    $grid = New-AppGrid @('100%', 'auto') 'Bottom'
    $ui = @{ Grid = $grid; JobId = ''; File = ''; Running = New-AppLabel ''; Result = New-AppLabel '' }
    foreach ($l in $ui.Running, $ui.Result) {
        $l.AutoSize = $false
        $l.AutoEllipsis = $true
        $l.Dock = 'Fill'
        $l.TextAlign = 'MiddleLeft'
        $l.MinimumSize = New-Object System.Drawing.Size(0, 36)
    }
    $ui.Stop = New-AppButton (T 'JobCancel') 'Secondary' { param($s, $e) $p = $s.FindForm().Tag; [void](Stop-RunningJob $p.Jobs.JobId); Update-Panel $p }
    $ui.Show = New-AppButton (T 'JobShowFile') 'Secondary' { param($s, $e) $f = $s.FindForm().Tag.Jobs.File; if ($f -and (Test-Path -LiteralPath $f)) { Show-SavedLogInExplorer $f } }
    Add-GridRow $grid @($ui.Running, $ui.Stop)
    Add-GridRow $grid @($ui.Result, $ui.Show)
    return $ui
}

function New-DropBox {
    $drop = New-Object System.Windows.Forms.Label
    $drop.Text = T 'PanelDrop'
    $drop.Dock = 'Fill'
    $drop.TextAlign = 'MiddleCenter'
    $drop.BorderStyle = 'FixedSingle'
    $drop.ForeColor = (Get-AppTheme).Color.Muted
    $drop.Margin = New-Object System.Windows.Forms.Padding(4, 8, 4, 8)
    Register-FileDrop $drop
    return $drop
}

function New-PanelForm {
    $form = New-AppForm 'ADB Monitor' 440 520
    $form.FormBorderStyle = 'FixedSingle'
    $form.MinimizeBox = $true
    $form.StartPosition = 'Manual'
    $ui = @{ Form = $form; Devices = New-AppComboBox (T 'MenuDevices') @(); DeviceKey = '-'; State = New-AppLabel '' 'Bold'; Phone = New-PhoneBox; Steps = New-ChecklistBox; Jobs = New-JobsBox; Drop = New-DropBox; MenuButtons = @() }
    $ui.State.Anchor = 'Right'
    $ui.State.TextAlign = 'MiddleRight'
    $ui.Devices.Add_SelectionChangeCommitted({ param($s, $e) Select-PanelDevice $s.FindForm().Tag })
    $ui.LimitMenu = New-Object System.Windows.Forms.ContextMenuStrip
    $ui.LimitMenu.Add_Opening({ param($s, $e) Update-MenuItems $s $script:LimitLayout $true; $e.Cancel = $false })
    $top = New-AppGrid @('100%', 'auto') 'Top'
    Add-GridRow $top @($ui.Devices, $ui.State)
    $menus = New-Object System.Windows.Forms.FlowLayoutPanel
    $menus.AutoSize = $true
    $menus.Dock = 'Fill'
    foreach ($name in $script:PanelLayouts.Keys) {
        $b = New-AppButton (T $name)
        $b.MinimumSize = New-Object System.Drawing.Size(40, 32)
        $b.Padding = New-Object System.Windows.Forms.Padding(2, 0, 2, 0)
        $b.Margin = New-Object System.Windows.Forms.Padding(2, 4, 2, 4)
        if ($name -eq 'PanelMore') { $b.AccessibleName = T 'PanelMoreName' }
        $b.Tag = New-PanelMenu $name
        $b.Add_Click({ param($s, $e) $s.Tag.Show($s, (New-Object System.Drawing.Point(0, $s.Height))) })
        $ui.MenuButtons += $b
        $menus.Controls.Add($b)
    }
    $grid = New-AppGrid @('100%')
    Add-GridRow $grid @($top)
    Add-GridRow $grid @($ui.Phone.Grid)
    Add-GridRow $grid @($ui.Steps.Grid)
    Add-GridRow $grid @($ui.Drop) '100%'
    Add-GridRow $grid @($menus)
    Add-GridRow $grid @($ui.Jobs.Grid)
    $form.Controls.Add($grid)
    Register-FileDrop $form
    $form.Tag = $ui
    return $form
}

# --- Keeping the panel up to date (only while it is visible) ---
function Set-TextIfChanged($control, [string]$text) { if ($control.Text -cne $text) { $control.Text = $text } }

function Get-StateWord {
    # Word, mark and colour of the connection state; the same words as in the tray menu.
    if ($script:LastState -eq 'device') { return @{ Text = "$([char]0x2713) $(T 'StateConnected' @((Get-AdbTransport $script:ActiveSerial)))"; Kind = 'Success' } }
    if ($script:LastState -in 'unauthorized', 'authorizing', 'recovery', 'sideload') { return @{ Text = "! $(T $(if ($script:LastState -in 'recovery', 'sideload') { 'StateWaiting' } else { 'StateConfirm' }))"; Kind = 'Warning' } }
    if ($script:LastState -in 'adb_hung', 'no_adb') { return @{ Text = "$([char]0x00D7) $(T $(if ($script:LastState -eq 'no_adb') { 'AdbMissingShort' } else { 'StateNoAnswer' }))"; Kind = 'Danger' } }
    if ($script:LastState -in 'usb_no_adb', 'offline', 'no_permission') { return @{ Text = "$([char]0x00D7) $(T 'StateNoAccess')"; Kind = 'Danger' } }
    return @{ Text = (T 'StateNoPhone'); Kind = 'Muted' }
}

function Update-PanelDevices($ui) {
    $devices = @($script:ConnectedDevices)
    $key = (@($devices | ForEach-Object { "$($_.Serial)|$($_.Model)" }) + "$($script:ActiveSerial)>$($script:PreferredSerial)") -join ';'
    if ($ui.DeviceKey -ceq $key -or $ui.Devices.DroppedDown) { return }
    $ui.DeviceKey = $key
    $ui.Serials = @($devices | ForEach-Object { $_.Serial }) + ''
    $ui.Devices.Items.Clear()
    foreach ($d in $devices) { [void]$ui.Devices.Items.Add("$($d.Model) ($($d.Type)) [$($d.Serial)]") }
    [void]$ui.Devices.Items.Add($(if ($devices.Count) { T 'MenuDevicesAuto' } else { T 'StateNoPhone' }))
    $target = if ($script:ActiveSerial) { $script:ActiveSerial } else { $script:PreferredSerial }
    $ui.Devices.SelectedIndex = [array]::IndexOf([string[]]$ui.Serials, [string]$target)
}

function Select-PanelDevice($ui) {
    $i = $ui.Devices.SelectedIndex
    if ($i -lt 0 -or @($script:ConnectedDevices).Count -eq 0) { return }
    Select-PhoneByUser ([string]$ui.Serials[$i]) ([string]$ui.Devices.Items[$i])
    $ui.DeviceKey = '-'
}

function Get-LimitText {
    if ($script:ChargeLimit -eq 0) { return (T 'PanelLimitOff') }
    $how = if ($script:ActiveSerial -and $script:Recovery.ContainsKey($script:ActiveSerial)) { 'LimitHowActive' }
        elseif ($script:AutoChargeCutoff -and $script:DeviceCaps -and $script:DeviceCaps.HasRoot) { 'LimitHowRoot' }
        elseif ($script:PlugType -ne 'None') { 'LimitHowPlug' } else { 'LimitHowNotice' }
    return (T 'PanelLimit' @($script:ChargeLimit, (T $how)))
}

function Update-PhoneBox($box) {
    $caps = $script:DeviceCaps
    $details = if ($caps) { "Android $($caps.Release) $([char]0x00B7) $($script:ActiveSerial)" } else { "$(T 'CapsReading') $([char]0x00B7) $($script:ActiveSerial)" }
    Set-TextIfChanged $box.Details $details
    $info = $script:LastBatInfo
    Set-TextIfChanged $box.Battery $(if ($info) { "$(T 'BatPrefix') $($info.Level)%" } else { T 'BatNoData' })
    $level = if ($info) { [Math]::Max(0, [Math]::Min(100, [int]$info.Level)) } else { 0 }
    if ($box.Bar.Value -ne $level) { $box.Bar.Value = $level }
    $power = @()
    if ($info -and (Get-PowerLabel)) { $power += Get-PowerLabel }
    if ($info -and $null -ne $info.TempC) { $power += "{0:F0}°C" -f $info.TempC }
    Set-TextIfChanged $box.Power ($power -join " $([char]0x00B7) ")
    Set-TextIfChanged $box.Limit (Get-LimitText)
    Set-TextIfChanged $box.Record $(if ($script:ScreenRecProcess) { T 'PanelRecordStop' } else { T 'PanelRecord' })
}

function Update-StepsBox($box) {
    # Step 1: cable or Wi-Fi seen by Windows; step 2: debugging on; step 3: this computer accepted on the phone.
    $state = $script:LastState
    $done = switch ($state) { 'usb_no_adb' { 1 } { $_ -in 'unauthorized', 'authorizing' } { 2 } default { 0 } }
    for ($i = 0; $i -lt 3; $i++) {
        $mark = if ($i -lt $done) { [string][char]0x2713 } else { "$($i + 1)." }
        Set-TextIfChanged $box.Steps[$i] "$mark $(T "Step$($i + 1)")"
        $box.Steps[$i].ForeColor = (Get-AppTheme).Color[$(if ($i -lt $done) { 'Success' } else { 'Text' })]
    }
    $problem = switch ($state) {
        'no_adb'   { T 'AdbMissingBody' @($(if ($script:AdbPath) { Split-Path $script:AdbPath -Parent } else { Join-Path $PSScriptRoot 'tools\adb' })) }
        'adb_hung' { T $(if ($script:AdbProblem -eq 'gave_up') { 'AdbGaveUpBody' } else { 'AdbHungBody' }) }
        { $_ -in 'offline', 'no_permission', 'recovery', 'sideload', 'missing', 'usb_no_adb' } { (Get-StateView $state $null).Body }
        default    { '' }
    }
    Set-TextIfChanged $box.Problem $problem
    $box.Adb.Visible = ($state -eq 'no_adb')
}

function Update-JobsBox($box) {
    $jobs = @(Get-RunningJobs)
    $job = $jobs | Select-Object -First 1
    $box.JobId = if ($job) { $job.Id } else { '' }
    $more = if ($jobs.Count -gt 1) { " (+$($jobs.Count - 1))" } else { '' }
    Set-TextIfChanged $box.Running $(if ($job) { (T 'PanelRunning' @($job.Text)) + $more } else { '' })
    $box.Running.Visible = [bool]$job
    $box.Stop.Visible = [bool]($job -and $job.CanCancel)
    $last = $script:RecentJobs.ToArray() | Select-Object -Last 1
    Set-TextIfChanged $box.Result $(if ($last) { "{0:HH:mm} {1} {2}" -f $last.When, (Get-ResultMark $last.State), $last.Text } else { T 'HistoryEmpty' })
    $box.File = if ($last) { [string]$last.File } else { '' }
    $box.Show.Visible = [bool]$box.File
}

function Update-Panel($ui) {
    if ($ui.Form.IsDisposed) { return }
    $word = Get-StateWord
    Set-TextIfChanged $ui.State $word.Text
    $ui.State.ForeColor = (Get-AppTheme).Color[$word.Kind]
    Update-PanelDevices $ui
    $ready = ($script:LastState -eq 'device' -and [bool]$script:ActiveSerial)
    if ($ui.Phone.Grid.Visible -ne $ready -or $ui.Steps.Grid.Visible -eq $ready) {
        $ui.Phone.Grid.Visible = $ready
        $ui.Steps.Grid.Visible = -not $ready
        $ui.Drop.Visible = $ready
    }
    # Diagnostics and "More" stay available without a phone.
    for ($i = 0; $i -lt 3; $i++) { $ui.MenuButtons[$i].Enabled = $ready }
    $ui.MenuButtons[2].Enabled = $ready -or (Get-CommandState 'resume').Enabled
    if ($ready) { Update-PhoneBox $ui.Phone } else { Update-StepsBox $ui.Steps }
    Update-JobsBox $ui.Jobs
}

function Initialize-Panel {
    # Made once in advance, so a click on the tray icon shows it without waiting.
    if ($script:PanelForm -and -not $script:PanelForm.IsDisposed) { return }
    $form = New-PanelForm
    $tick = New-Object System.Windows.Forms.Timer
    $tick.Interval = 1000
    $tick.Tag = $form.Tag
    $tick.Add_Tick({ param($s, $e) Update-Panel $s.Tag })
    $form.Tag.Timer = $tick
    $form.Add_VisibleChanged({ param($s, $e) if ($s.Visible) { Update-Panel $s.Tag; $s.Tag.Timer.Start() } else { $s.Tag.Timer.Stop() } })
    $form.Add_FormClosing({ param($s, $e) if ($e.CloseReason -eq 'UserClosing') { $e.Cancel = $true; $s.Hide() } })
    $form.Add_KeyDown({ param($s, $e) if ($e.KeyCode -eq 'Escape') { $s.Hide() } })
    $form.Add_Disposed({ param($s, $e) $s.Tag.Timer.Dispose(); $s.Tag.LimitMenu.Dispose(); foreach ($b in $s.Tag.MenuButtons) { $b.Tag.Dispose() } })
    $form.ResumeLayout($true)
    $null = $form.Handle
    Update-Panel $form.Tag
    $script:PanelForm = $form
}

function Set-PanelPosition($form) {
    # Next to the tray: the bottom right corner of the screen with the mouse, clear of the taskbar.
    $area = [System.Windows.Forms.Screen]::FromPoint([System.Windows.Forms.Cursor]::Position).WorkingArea
    $form.Location = New-Object System.Drawing.Point(($area.Right - $form.Width - 12), ([Math]::Max($area.Top, $area.Bottom - $form.Height - 12)))
}

function Show-Panel {
    if ($script:DialogDepth -gt 0) { Show-OpenWindow; return }
    Initialize-Panel
    $form = $script:PanelForm
    if (-not $form.Visible) { Set-PanelPosition $form; $form.Show() }
    if ($form.WindowState -eq 'Minimized') { $form.WindowState = 'Normal' }
    $form.Activate()
    [void][AdbMonitor.Native]::SetForegroundWindow($form.Handle)
}

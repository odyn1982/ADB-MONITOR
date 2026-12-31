# --- Settings: everything that used to be spread over the menu, in five short pages ---
function Add-SettingRow($grid, [string]$caption, $control) {
    $label = New-AppLabel $caption
    $label.Anchor = 'Left'
    Add-GridRow $grid @($label, $control)
}

function New-SettingsPage {
    return (New-AppGrid @('190', '100%') 'Top')
}

function New-GeneralPage($ui) {
    $page = New-SettingsPage
    $ui.Language = New-AppComboBox (T 'MenuLanguage') @('Polski', 'English') $(if ($script:Lang -eq 'PL') { 0 } else { 1 })
    $ui.Autostart = New-AppCheckBox (T 'MenuAutostart') (Test-WindowsAutostart)
    $ui.Toasts = New-AppCheckBox (T 'MenuToasts') $script:UseToasts
    $ui.Advanced = New-AppCheckBox (T 'SetAdvanced') $script:ShowAdvanced
    $ui.RememberUsb = New-AppCheckBox (T 'RememberUsb') $script:RememberUsb
    # The chosen folder is shown even when its drive is not connected now, so that "Save" does not lose it.
    $ui.Results = New-AppTextBox (T 'SetResults') $(if ($script:ResultsDir) { $script:ResultsDir } else { Get-ResultsDirectory })
    $ui.Results.ReadOnly = $true
    $pick = New-AppButton (T 'SetBrowse') 'Secondary' {
        param($s, $e)
        $dlg = New-Object System.Windows.Forms.FolderBrowserDialog
        try {
            $dlg.Description = T 'SetResults'
            $dlg.SelectedPath = $s.FindForm().Tag.Results.Text
            if ($dlg.ShowDialog($s.FindForm()) -eq 'OK') { $s.FindForm().Tag.Results.Text = $dlg.SelectedPath }
        } finally { $dlg.Dispose() }
    }
    $pick.MinimumSize = New-Object System.Drawing.Size(40, 32)
    $pick.AccessibleName = T 'SetResults'
    $folder = New-AppGrid @('100%', 'auto') 'Top'
    $ui.Results.Anchor = 'Left, Right'
    Add-GridRow $folder @($ui.Results, $pick)
    Add-SettingRow $page (T 'MenuLanguage') $ui.Language
    foreach ($c in $ui.Autostart, $ui.Toasts, $ui.Advanced, $ui.RememberUsb) { Add-GridRow $page @($c) -Span 2 }
    Add-SettingRow $page (T 'SetResults') $folder
    return $page
}

function New-BatteryPage($ui) {
    $page = New-SettingsPage
    $ui.LimitValues = @(0, 75, 80, 85, 90, 95)
    $names = foreach ($v in $ui.LimitValues) { if ($v -eq 0) { T 'LimitOff' } elseif ($v -eq 80) { T 'Limit80Rec' } else { "$v%" } }
    $ui.Limit = New-AppComboBox (T 'SetLimit') $names ([array]::IndexOf($ui.LimitValues, [int]$script:ChargeLimit))
    $ui.Popup = New-AppCheckBox (T 'MenuBatPopup') $script:ChargeLimitPopup
    $ui.Cutoff = New-AppCheckBox (T 'MenuBatCutoff') $script:AutoChargeCutoff
    $ui.Hook = New-AppTextBox (T 'SetHook') $script:ChargeCutoffHook
    $plug = New-AppButton (T 'MenuPlug') 'Secondary' { Show-SmartPlugDialog }
    $note = New-AppLabel (T 'SetLimitNote') 'Muted'
    $note.MaximumSize = New-Object System.Drawing.Size(430, 0)
    Add-SettingRow $page (T 'SetLimit') $ui.Limit
    Add-GridRow $page @($note) -Span 2
    Add-GridRow $page @($ui.Popup) -Span 2
    Add-GridRow $page @((New-ButtonRow @($plug) -Left)) -Span 2
    Add-GridRow $page @($ui.Cutoff) -Span 2
    Add-SettingRow $page (T 'SetHook') $ui.Hook
    return $page
}

$script:ToolRows = @(@('Adb', 'adb', $true), @('Scrcpy', 'scrcpy', $false), @('Ffmpeg', 'ffmpeg', $false), @('Aapt2', 'aapt2', $false), @('Bundletool', 'bundletool', $false), @('Gnirehtet', 'gnirehtet', $false))

function Update-ToolRows($ui) {
    # State and version next to each tool. The searches look only at known folders and never ask anything.
    $saved = @{}
    $detected = @{}
    foreach ($row in $script:ToolRows) {
        $saved[$row[0]] = Get-Variable -Name "$($row[0])Path" -Scope Script -ValueOnly
    }
    try {
        $detected.Adb = if ([IO.File]::Exists($script:AdbPath)) { $script:AdbPath } else { Find-AdbPath }
        [void](Find-Scrcpy $false)
        [void](Find-Ffmpeg $false)
        [void](Find-Aapt2)
        [void](Find-Bundletool)
        [void](Find-Gnirehtet)
        foreach ($name in $saved.Keys) {
            if ($name -ne 'Adb') { $detected[$name] = Get-Variable -Name "${name}Path" -Scope Script -ValueOnly }
        }
    } finally {
        foreach ($name in $saved.Keys) { Set-Variable -Name "${name}Path" -Scope Script -Value $saved[$name] }
    }
    foreach ($row in $script:ToolRows) {
        $path = [string]$detected[$row[0]]
        if ($ui.ToolDraft.ContainsKey($row[0])) { $path = $ui.ToolDraft[$row[0]] }
        $version = Get-ToolVersion $path
        $label = $ui.Tools[$row[0]]
        if ($version -eq 'missing') {
            $label.Text = if ($row[2]) { "$([char]0x00D7) $(T 'ToolMissing')" } else { T 'ToolMissing' }
            $label.ForeColor = (Get-AppTheme).Color[$(if ($row[2]) { 'Danger' } else { 'Muted' })]
        } else {
            $label.Text = "$([char]0x2713) $(if ($version -eq 'detected') { T 'ToolFound' } else { $version })"
            $label.ForeColor = (Get-AppTheme).Color.Success
        }
        $ui.Tip.SetToolTip($label, $path)
    }
}

function New-ToolsPage($ui) {
    $page = New-AppGrid @('120', '100%', 'auto') 'Top'
    $ui.Tools = @{}
    $ui.ToolDraft = @{}
    $ui.Tip = New-Object System.Windows.Forms.ToolTip
    foreach ($row in $script:ToolRows) {
        $name = New-AppLabel $row[1]
        $state = New-AppLabel ''
        $name.Anchor = 'Left'
        $state.Anchor = 'Left'
        $ui.Tools[$row[0]] = $state
        $pick = New-AppButton (T 'ToolPick')
        $pick.AccessibleName = "$((T 'ToolPick').Replace('&', '')) $($row[1])"
        $pick.Tag = $row[0]
        $pick.Add_Click({ param($s, $e) $tag = $s.FindForm().Tag; Select-ToolDraft $tag ([string]$s.Tag) })
        Add-GridRow $page @($name, $state, $pick)
    }
    $open = New-AppButton (T 'MenuOpenTools') 'Secondary' { Open-ToolsFolder }
    Add-GridRow $page @((New-ButtonRow @($open) -Left)) -Span 3
    return $page
}

function New-UpdatesPage($ui) {
    $page = New-SettingsPage
    $ui.Weekly = New-AppCheckBox (T 'SetWeekly') ($script:UpdateCheckMode -eq 'weekly')
    $last = if ($script:LastUpdateCheck -gt [DateTime]::MinValue) { $script:LastUpdateCheck.ToString('g') } else { T 'SetNever' }
    $note = New-AppLabel (T 'SetWeeklyNote') 'Muted'
    $note.MaximumSize = New-Object System.Drawing.Size(430, 0)
    $check = New-AppButton (T 'SetCheckNow') 'Secondary' { Check-GitHubUpdates }
    Add-SettingRow $page (T 'SetVersion') (New-AppLabel $script:AppVersion 'Bold')
    Add-SettingRow $page (T 'SetLastCheck') (New-AppLabel $last)
    Add-GridRow $page @($ui.Weekly) -Span 2
    Add-GridRow $page @($note) -Span 2
    Add-GridRow $page @((New-ButtonRow @($check) -Left)) -Span 2
    return $page
}

function New-AdvancedPage($ui) {
    $page = New-SettingsPage
    $ui.Classic = New-AppCheckBox (T 'SetClassic') $script:ClassicMenu
    $ui.Crash = New-AppCheckBox (T 'MenuCrashWatch') $script:CrashWatchEnabled
    $ui.Bridge = New-AppCheckBox (T 'MenuBridgeAuto') $script:AutoReconnectBridge
    foreach ($c in $ui.Classic, $ui.Crash, $ui.Bridge) { Add-GridRow $page @($c) -Span 2 }
    $repo = New-AppButton (T 'MenuSetGitHubRepo') 'Secondary' { [void](Edit-GitHubRepo) }
    $shizuku = New-AppButton (T 'MenuEditShizuku') 'Secondary' { [void](Edit-BridgeCommand 'Shizuku') }
    $porter = New-AppButton (T 'MenuEditPorter') 'Secondary' { [void](Edit-BridgeCommand 'Porter') }
    $diag = New-AppButton (T 'MenuDiag') 'Secondary' { Save-Diagnostics }
    foreach ($b in $shizuku, $porter, $repo, $diag) { Add-GridRow $page @((New-ButtonRow @($b) -Left)) -Span 2 }
    return $page
}

function New-SettingsList {
    $list = New-Object System.Windows.Forms.ListBox
    $list.Dock = 'Fill'
    $list.BorderStyle = 'FixedSingle'
    $list.IntegralHeight = $false
    $list.AccessibleName = T 'MenuSettings'
    # Drawn here only to get rows high enough to click.
    $list.DrawMode = 'OwnerDrawFixed'
    $list.ItemHeight = [int](32 * (Get-UiScale))
    $list.Add_DrawItem({
        param($s, $e)
        if ($e.Index -lt 0) { return }
        $e.DrawBackground()
        $box = New-Object System.Drawing.Rectangle(($e.Bounds.X + 8), $e.Bounds.Y, ($e.Bounds.Width - 8), $e.Bounds.Height)
        [System.Windows.Forms.TextRenderer]::DrawText($e.Graphics, [string]$s.Items[$e.Index], $e.Font, $box, $e.ForeColor, ([System.Windows.Forms.TextFormatFlags]'Left, VerticalCenter, EndEllipsis, NoPrefix'))
        $e.DrawFocusRectangle()
    })
    foreach ($k in 'SetPageGeneral', 'SetPageBattery', 'SetPageTools', 'SetPageUpdates', 'SetPageAdvanced') { [void]$list.Items.Add((T $k)) }
    return $list
}

function New-SettingsForm {
    $form = New-AppForm (T 'MenuSettings') 680 420
    $ui = @{ Form = $form; Pages = @() }
    $list = New-SettingsList
    $pages = @((New-GeneralPage $ui), (New-BatteryPage $ui), (New-ToolsPage $ui), (New-UpdatesPage $ui), (New-AdvancedPage $ui))
    $stack = New-Object System.Windows.Forms.Panel
    $stack.Dock = 'Fill'
    $stack.Margin = New-Object System.Windows.Forms.Padding(16, 0, 0, 0)
    foreach ($p in $pages) {
        # The page keeps the height of its content; the panel around it scrolls when the window is small.
        $holder = New-Object System.Windows.Forms.Panel
        $holder.Dock = 'Fill'
        $holder.AutoScroll = $true
        $holder.Visible = $false
        $holder.Controls.Add($p)
        $stack.Controls.Add($holder)
        $ui.Pages += $holder
    }
    $grid = New-AppGrid @('150', '100%')
    Add-GridRow $grid @($list, $stack) '100%'
    $save = New-AppButton (T 'BtnSave') 'Primary'
    $save.DialogResult = 'OK'
    $cancel = New-AppButton (T 'BtnCancel')
    $cancel.DialogResult = 'Cancel'
    $form.Controls.Add($grid)
    $form.Controls.Add((New-ButtonRow @($save, $cancel)))
    $form.AcceptButton = $save
    $form.CancelButton = $cancel
    $ui.List = $list
    $form.Tag = $ui
    $list.Add_SelectedIndexChanged({ param($s, $e) Show-SettingsPage $s.FindForm().Tag $s.SelectedIndex })
    $list.SelectedIndex = 0
    Show-SettingsPage $ui 0
    return $form
}

function Show-SettingsPage($ui, [int]$index) {
    for ($i = 0; $i -lt $ui.Pages.Count; $i++) { $ui.Pages[$i].Visible = ($i -eq $index) }
    if ($index -eq 2 -and -not $ui.ToolsRead) { $ui.ToolsRead = $true; Update-ToolRows $ui }
}

function Select-ToolDraft($ui, [string]$name) {
    $choice = $script:ToolChoices[$name]
    if ($name -eq 'Adb') { $choice = @{Title='SelectAdbTitle'; Filter='SelectAdbFilter'} }
    $chosen = Select-ExeManual (T $choice.Title) (T $choice.Filter) ''
    if (-not $chosen) { return }
    $ui.ToolDraft[$name] = $chosen
    Update-ToolRows $ui
}

function Save-ToolDraft($ui) {
    foreach ($name in $ui.ToolDraft.Keys) {
        $path = $ui.ToolDraft[$name]
        if (-not [IO.File]::Exists($path)) { Show-SaveWarning; continue }
        Save-ToolPath $path (Get-Variable -Name "${name}ConfigFile" -Scope Script -ValueOnly)
        if (-not $script:PathSaved) { continue }
        if ($name -eq 'Adb') {
            Stop-AdbReads
            Stop-DeviceTracker
            Stop-CrashWatcher
            Clear-ActiveDevice
            Set-AdbPath $path
            $script:LastState = 'retry'
            Request-StatusRefresh $true
        } else { Set-Variable -Name "${name}Path" -Scope Script -Value $path }
    }
}

function Save-SettingsForm($ui) {
    Save-ToolDraft $ui
    $script:RememberUsb = $ui.RememberUsb.Checked
    $script:SavedUsbSerial = Get-PersistentSelection
    $script:ShowAdvanced = $ui.Advanced.Checked
    $script:ClassicMenu = $ui.Classic.Checked
    $script:AutoReconnectBridge = $ui.Bridge.Checked
    $script:ChargeLimitPopup = $ui.Popup.Checked
    $script:ChargeCutoffHook = $ui.Hook.Text.Trim()
    if ($script:UseToasts -ne $ui.Toasts.Checked) { Set-UseToasts $ui.Toasts.Checked }
    if ($script:AutoChargeCutoff -ne $ui.Cutoff.Checked) { $script:AutoChargeCutoff = $ui.Cutoff.Checked; $script:ChargeLimitNotified = $false }
    # The Desktop is the default and is not written down, so the settings also fit another computer.
    $script:ResultsDir = if ($ui.Results.Text -eq [Environment]::GetFolderPath('Desktop')) { '' } else { $ui.Results.Text }
    if ($ui.Weekly.Checked) { $script:UpdateCheckMode = 'weekly' } elseif ($script:UpdateCheckMode -eq 'weekly') { $script:UpdateCheckMode = 'off' }
    $limit = [int]$ui.LimitValues[$ui.Limit.SelectedIndex]
    if ($limit -ne $script:ChargeLimit) { [void](Set-ChargeLimit $limit $false) }
    if ($ui.Crash.Checked -ne $script:CrashWatchEnabled) { Set-CrashWatch $ui.Crash.Checked }
    if ($ui.Autostart.Checked -ne (Test-WindowsAutostart)) { [void](Set-WindowsAutostart $ui.Autostart.Checked) }
    Save-MonitorConfig
    $lang = if ($ui.Language.SelectedIndex -eq 0) { 'PL' } else { 'EN' }
    if ($lang -ne $script:Lang) { Set-AppLanguage $lang }
}

function Show-SettingsDialog([int]$page = 0) {
    $form = New-SettingsForm
    $form.Tag.List.SelectedIndex = $page
    try { if ((Show-AppDialog $form) -eq 'OK') { Save-SettingsForm $form.Tag } }
    finally { $form.Tag.Tip.Dispose(); $form.Dispose() }
}

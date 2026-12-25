# --- One look for every window: colours, fonts, spacing and the factories that apply them ---
# Sizes are given for 100% scaling; AutoScaleMode = Dpi converts them on the user's screen.
function New-AppTheme {
    $hex = { param($h) [System.Drawing.ColorTranslator]::FromHtml($h) }
    if ([System.Windows.Forms.SystemInformation]::HighContrast) {
        $sys = [System.Drawing.SystemColors]
        $c = @{ Back=$sys::Window; Surface=$sys::Window; Text=$sys::WindowText; Muted=$sys::WindowText; Border=$sys::WindowText
                Accent=$sys::Highlight; OnAccent=$sys::HighlightText; Success=$sys::WindowText; Warning=$sys::WindowText; Danger=$sys::WindowText }
    } else {
        $c = @{ Back=(& $hex '#F7F8F7'); Surface=(& $hex '#FFFFFF'); Text=(& $hex '#1B1F1C'); Muted=(& $hex '#5A635D'); Border=(& $hex '#C9D1CB')
                Accent=(& $hex '#185C2E'); OnAccent=(& $hex '#FFFFFF'); Success=(& $hex '#1E7A3C'); Warning=(& $hex '#8A5A00'); Danger=(& $hex '#B3261E') }
    }
    $base = [System.Drawing.SystemFonts]::MessageBoxFont
    return @{
        Color = $c
        Font  = @{
            Body  = New-Object System.Drawing.Font($base.FontFamily, 9)
            Bold  = New-Object System.Drawing.Font($base.FontFamily, 9, [System.Drawing.FontStyle]::Bold)
            Title = New-Object System.Drawing.Font($base.FontFamily, 12, [System.Drawing.FontStyle]::Bold)
            Mono  = New-Object System.Drawing.Font('Consolas', 9.5)
        }
        Space = @{ S = 4; M = 8; L = 12; XL = 16 }
    }
}

function Get-AppTheme {
    if ($null -eq $script:Theme) { $script:Theme = New-AppTheme }
    return $script:Theme
}

function Remove-AppTheme {
    if ($null -eq $script:Theme) { return }
    foreach ($f in $script:Theme.Font.Values) { $f.Dispose() }
    $script:Theme = $null
}

function Get-UiScale {
    $g = [System.Drawing.Graphics]::FromHwnd([IntPtr]::Zero)
    try { return ($g.DpiX / 96.0) } finally { $g.Dispose() }
}

function New-AppForm([string]$title, [int]$width, [int]$height, [switch]$Resizable) {
    # height 0: as high as its content
    $theme = Get-AppTheme
    $f = New-Object System.Windows.Forms.Form
    $f.SuspendLayout()
    $f.AutoScaleDimensions = New-Object System.Drawing.SizeF(96, 96)
    $f.AutoScaleMode = [System.Windows.Forms.AutoScaleMode]::Dpi
    $f.Font = $theme.Font.Body
    $f.Text = $title
    $f.BackColor = $theme.Color.Back
    $f.ForeColor = $theme.Color.Text
    $f.ClientSize = New-Object System.Drawing.Size($width, [Math]::Max(120, $height))
    $f.StartPosition = [System.Windows.Forms.FormStartPosition]::CenterScreen
    $f.Padding = New-Object System.Windows.Forms.Padding($theme.Space.XL)
    $f.MaximizeBox = [bool]$Resizable
    $f.MinimizeBox = $false
    $f.ShowInTaskbar = $true
    $f.KeyPreview = $true
    if ($script:AppWindowIcon) { $f.Icon = $script:AppWindowIcon }
    if (-not $Resizable) { $f.FormBorderStyle = [System.Windows.Forms.FormBorderStyle]::FixedDialog }
    if ($height -le 0) { $f.Add_Load({ param($s, $e) Set-ContentHeight $s }) }
    $f.Add_Load({ param($s, $e) Limit-FormToScreen $s })
    # A program started with "hidden" or "minimized" gets its first window that way: Windows ignores the first request to show it.
    $f.Add_Shown({ param($s, $e) [void][AdbMonitor.Native]::ShowWindow($s.Handle, 1) })
    return $f
}

function Set-ContentHeight($form) {
    # Measured after scaling, so it is right at every DPI setting and in both languages.
    $inner = $form.ClientSize.Width - $form.Padding.Horizontal
    $height = $form.Padding.Vertical
    foreach ($c in $form.Controls) { if ($c.Visible) { $height += $c.GetPreferredSize((New-Object System.Drawing.Size($inner, 0))).Height + $c.Margin.Vertical } }
    $form.ClientSize = New-Object System.Drawing.Size($form.ClientSize.Width, $height)
    $area = [System.Windows.Forms.Screen]::FromControl($form).WorkingArea
    $form.Location = New-Object System.Drawing.Point(($area.Left + ($area.Width - $form.Width) / 2), ($area.Top + [Math]::Max(0, ($area.Height - $form.Height) / 2)))
}

function Limit-FormToScreen($form) {
    # Small screens and large scaling: never let a window grow beyond the visible area.
    $area = [System.Windows.Forms.Screen]::FromControl($form).WorkingArea
    $w = [Math]::Min($form.Width, $area.Width)
    $h = [Math]::Min($form.Height, $area.Height)
    if ($w -ne $form.Width -or $h -ne $form.Height) {
        $form.MinimumSize = New-Object System.Drawing.Size([Math]::Min($form.MinimumSize.Width, $w), [Math]::Min($form.MinimumSize.Height, $h))
        $form.Size = New-Object System.Drawing.Size($w, $h)
        $form.AutoScroll = $true
    }
    $x = [Math]::Max($area.Left, [Math]::Min($form.Left, $area.Right - $form.Width))
    $y = [Math]::Max($area.Top, [Math]::Min($form.Top, $area.Bottom - $form.Height))
    if ($x -ne $form.Left -or $y -ne $form.Top) { $form.Location = New-Object System.Drawing.Point($x, $y) }
}

function New-AppLabel([string]$text, [ValidateSet('Body','Bold','Title','Muted','Success','Warning','Danger','Mono')][string]$Kind = 'Body') {
    $theme = Get-AppTheme
    $l = New-Object System.Windows.Forms.Label
    $l.AutoSize = $true
    $l.UseMnemonic = $false   # phone and app names may contain "&"
    $l.Text = $text
    $l.Margin = New-Object System.Windows.Forms.Padding(0, $theme.Space.S, $theme.Space.M, $theme.Space.S)
    $l.Font = $(if ($theme.Font.ContainsKey($Kind)) { $theme.Font[$Kind] } else { $theme.Font.Body })
    if ($theme.Color.ContainsKey($Kind)) { $l.ForeColor = $theme.Color[$Kind] }
    return $l
}

function New-AppButton([string]$text, [ValidateSet('Primary','Secondary','Danger')][string]$Kind = 'Secondary', [scriptblock]$OnClick = $null) {
    $theme = Get-AppTheme
    $b = New-Object System.Windows.Forms.Button
    $b.Text = $text
    $b.AccessibleName = $text.Replace('&', '')
    $b.AutoSize = $true
    $b.AutoSizeMode = [System.Windows.Forms.AutoSizeMode]::GrowAndShrink
    $b.MinimumSize = New-Object System.Drawing.Size(88, 32)
    $b.Padding = New-Object System.Windows.Forms.Padding($theme.Space.M, 0, $theme.Space.M, 0)
    $b.Margin = New-Object System.Windows.Forms.Padding($theme.Space.S)
    $b.FlatStyle = [System.Windows.Forms.FlatStyle]::Flat
    $b.FlatAppearance.BorderColor = $theme.Color.Border
    $b.BackColor = $theme.Color.Surface
    $b.ForeColor = $theme.Color.Text
    if ($Kind -eq 'Primary') {
        $b.BackColor = $theme.Color.Accent; $b.ForeColor = $theme.Color.OnAccent; $b.FlatAppearance.BorderColor = $theme.Color.Accent
        # A disabled primary button must not look ready to click.
        $b.Add_EnabledChanged({ param($s, $e) $c = (Get-AppTheme).Color; $s.BackColor = $(if ($s.Enabled) { $c.Accent } else { $c.Surface }); $s.FlatAppearance.BorderColor = $(if ($s.Enabled) { $c.Accent } else { $c.Border }) })
    }
    if ($Kind -eq 'Danger') {
        $b.ForeColor = $theme.Color.Danger; $b.FlatAppearance.BorderColor = $theme.Color.Danger
        $b.Add_EnabledChanged({ param($s, $e) $c = (Get-AppTheme).Color; $s.FlatAppearance.BorderColor = $(if ($s.Enabled) { $c.Danger } else { $c.Border }) })
    }
    if ($OnClick) { $b.Add_Click($OnClick) }
    return $b
}

function New-AppGrid([string[]]$columns, [string]$dock = 'Fill') {
    # columns: 'auto', '100%' or a width in pixels. Rows are added in order by Add-GridRow.
    $g = New-Object System.Windows.Forms.TableLayoutPanel
    $g.Dock = $dock
    $g.ColumnCount = $columns.Count
    $g.RowCount = 0
    $g.Margin = New-Object System.Windows.Forms.Padding(0)
    if ($dock -ne 'Fill') { $g.AutoSize = $true; $g.AutoSizeMode = 'GrowAndShrink' }
    foreach ($c in $columns) {
        $style = if ($c -eq 'auto') { New-Object System.Windows.Forms.ColumnStyle([System.Windows.Forms.SizeType]::AutoSize) }
            elseif ($c -match '^(\d+)%$') { New-Object System.Windows.Forms.ColumnStyle([System.Windows.Forms.SizeType]::Percent, [int]$matches[1]) }
            else { New-Object System.Windows.Forms.ColumnStyle([System.Windows.Forms.SizeType]::Absolute, [int]$c) }
        [void]$g.ColumnStyles.Add($style)
    }
    return $g
}

function Add-GridRow($grid, [object[]]$controls, [string]$height = 'auto', [int]$Span = 0) {
    # One row of a grid. $null leaves a cell empty; Span stretches the last control over the next columns.
    $row = $grid.RowCount
    $grid.RowCount = $row + 1
    $style = if ($height -eq 'auto') { New-Object System.Windows.Forms.RowStyle([System.Windows.Forms.SizeType]::AutoSize) }
        elseif ($height -match '^(\d+)%$') { New-Object System.Windows.Forms.RowStyle([System.Windows.Forms.SizeType]::Percent, [int]$matches[1]) }
        else { New-Object System.Windows.Forms.RowStyle([System.Windows.Forms.SizeType]::Absolute, [int]$height) }
    [void]$grid.RowStyles.Add($style)
    $col = 0
    foreach ($c in $controls) {
        if ($c) {
            $grid.Controls.Add($c, $col, $row)
            if ($Span -gt 1 -and $c -eq $controls[-1]) { $grid.SetColumnSpan($c, $Span) }
        }
        $col++
    }
}

function New-ButtonRow([object[]]$buttons, [switch]$Left, [switch]$NoWrap) {
    # Bottom row of a window. Buttons are given in reading order; by default they sit on the right.
    $p = New-Object System.Windows.Forms.FlowLayoutPanel
    $p.AutoSize = $true
    $p.AutoSizeMode = 'GrowAndShrink'
    $p.WrapContents = ($Left -and -not $NoWrap)
    $p.Margin = New-Object System.Windows.Forms.Padding(0)
    $list = @($buttons | Where-Object { $_ })
    if (-not $Left) { $p.Dock = 'Bottom'; $p.FlowDirection = 'RightToLeft'; [array]::Reverse($list) } else { $p.Dock = 'Fill' }
    $n = $list.Count
    foreach ($b in $list) { $n--; $b.TabIndex = $(if ($Left) { $list.Count - $n } else { $n }); $p.Controls.Add($b) }
    return $p
}

function New-AppTextBox([string]$name, [string]$text = '', [switch]$ReadOnlyReport) {
    $tb = New-Object System.Windows.Forms.TextBox
    $tb.Dock = 'Fill'
    $tb.AccessibleName = $name
    if ($ReadOnlyReport) {
        $tb.Multiline = $true
        $tb.ReadOnly = $true
        $tb.WordWrap = $false
        $tb.ScrollBars = 'Both'
        $tb.Font = (Get-AppTheme).Font.Mono
        $tb.BackColor = (Get-AppTheme).Color.Surface
    }
    $tb.Text = $text
    if ($ReadOnlyReport) { $tb.Select(0, 0) }
    return $tb
}

function New-AppCheckBox([string]$text, [bool]$checked) {
    $c = New-Object System.Windows.Forms.CheckBox
    $c.Text = $text
    $c.AccessibleName = $text.Replace('&', '')
    $c.AutoSize = $true
    $c.Checked = $checked
    $c.Margin = New-Object System.Windows.Forms.Padding(0, 4, 8, 4)
    return $c
}

function New-AppComboBox([string]$name, [object[]]$items, [int]$selected = 0) {
    $c = New-Object System.Windows.Forms.ComboBox
    $c.DropDownStyle = 'DropDownList'
    $c.Dock = 'Fill'
    $c.AccessibleName = $name
    foreach ($i in $items) { [void]$c.Items.Add($i) }
    if ($selected -ge 0 -and $selected -lt $c.Items.Count) { $c.SelectedIndex = $selected }
    return $c
}

# --- Showing windows ---
# While a window is open the monitor keeps running; only the switch to another phone is held back.
function Enter-AppDialog {
    if ($script:DialogDepth -eq 0) { $script:DialogSerial = $script:ActiveSerial }
    $script:DialogDepth++
}

function Exit-AppDialog {
    $script:DialogDepth = [Math]::Max(0, $script:DialogDepth - 1)
    if ($script:DialogDepth -eq 0) { $script:DialogSerial = $null }
}

function Invoke-InDialog([scriptblock]$action) {
    Enter-AppDialog
    try { return (& $action) } finally { Exit-AppDialog }
}

function Show-AppDialog($form) {
    $form.ResumeLayout($true)
    Enter-AppDialog
    try { return $form.ShowDialog() } finally { Exit-AppDialog }
}

function Show-AppMessage([string]$message, [string]$title = 'ADB Monitor', [string]$icon = 'Information') {
    [void](Invoke-InDialog { [Windows.Forms.MessageBox]::Show($message, $title, 'OK', $icon) })
}

function Confirm-SafeAction([string]$message, [string]$title = 'ADB Monitor') {
    # The safe answer is the default: Enter never starts a risky action.
    $answer = Invoke-InDialog { [Windows.Forms.MessageBox]::Show($message, $title, 'YesNo', 'Warning', 'Button2') }
    return ($answer -eq [Windows.Forms.DialogResult]::Yes)
}

function Show-ChoiceDialog([string]$title, [string]$body, [object[]]$choices, [string]$cancelId = '') {
    # Buttons named after what they do. choices: @{ Id; Text; Kind }. Returns the chosen Id, or cancelId.
    $form = New-AppForm $title 460 0
    $grid = New-AppGrid @('100%') 'Top'
    $text = New-AppLabel $body
    $text.MaximumSize = New-Object System.Drawing.Size(430, 0)
    Add-GridRow $grid @($text)
    $buttons = @()
    foreach ($c in $choices) {
        $b = New-AppButton $c.Text $(if ($c.Kind) { $c.Kind } else { 'Secondary' })
        $b.Tag = $c.Id
        $b.Add_Click({ param($s, $e) $f = $s.FindForm(); $f.Tag = $s.Tag; $f.DialogResult = 'OK' })
        if ($c.Kind -eq 'Primary') { $form.AcceptButton = $b }
        if ($c.Id -eq $cancelId) { $form.CancelButton = $b }
        $buttons += $b
    }
    $form.Controls.Add($grid)
    $form.Controls.Add((New-ButtonRow $buttons))
    try {
        if ((Show-AppDialog $form) -eq 'OK' -and $form.Tag) { return [string]$form.Tag }
        return $cancelId
    } finally { $form.Dispose() }
}

function Show-CommandInputDialog([string]$title, [string]$promptText, [string]$defaultValue = "", [scriptblock]$Validate = $null) {
    # One text field. Validate gets the text and returns a problem description, or nothing when it is fine.
    $form = New-AppForm $title 560 0
    $grid = New-AppGrid @('100%') 'Top'
    $lbl = New-AppLabel $promptText
    $lbl.MaximumSize = New-Object System.Drawing.Size(528, 0)
    $tb = New-AppTextBox $title $defaultValue
    $err = New-AppLabel '' 'Danger'
    $err.MaximumSize = $lbl.MaximumSize
    # Room for a problem description of up to two lines
    $err.MinimumSize = New-Object System.Drawing.Size(0, 32)
    foreach ($c in $lbl, $tb, $err) { Add-GridRow $grid @($c) }
    $ok = New-AppButton (T "BtnSave") 'Primary'
    $cancel = New-AppButton (T "BtnCancel")
    $cancel.DialogResult = 'Cancel'
    $ok.Add_Click({
        $problem = if ($Validate) { & $Validate $tb.Text.Trim() } else { $null }
        if ($problem) { $err.Text = $problem; [void]$tb.Focus(); return }
        $form.DialogResult = 'OK'
    })
    $form.Controls.Add($grid)
    $form.Controls.Add((New-ButtonRow @($ok, $cancel)))
    $form.AcceptButton = $ok
    $form.CancelButton = $cancel
    try {
        if ((Show-AppDialog $form) -eq 'OK') { return $tb.Text.Trim() }
        return $null
    } finally { $form.Dispose() }
}

function Show-ReportDialog([string]$title, [string]$text, [int]$width = 720, [int]$height = 540) {
    # A longer text to read, copy or print. Opens at the top, without the whole text selected.
    $form = New-AppForm $title $width $height -Resizable
    $form.MinimumSize = New-Object System.Drawing.Size(420, 300)
    $tb = New-AppTextBox $title $text -ReadOnlyReport
    $copy = New-AppButton (T "BtnCopy") 'Secondary' {
        [System.Windows.Forms.Clipboard]::SetText($tb.Text)
        $copy.Text = T "BtnCopied"
    }
    $close = New-AppButton (T "BtnClose") 'Primary'
    $close.DialogResult = 'Cancel'
    $form.Controls.Add($tb)
    $form.Controls.Add((New-ButtonRow @($copy, $close)))
    $form.CancelButton = $close
    $form.ActiveControl = $close
    try { [void](Show-AppDialog $form) } finally { $form.Dispose() }
}

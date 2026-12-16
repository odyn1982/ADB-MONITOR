$ErrorActionPreference='Stop'
Add-Type -AssemblyName System.Windows.Forms,System.Drawing
$theme = @{
    Space = 8
    Accent = [Drawing.ColorTranslator]::FromHtml('#185C2E')
    Error = [Drawing.ColorTranslator]::FromHtml('#A32626')
    Font = [Drawing.Font]::new('Segoe UI',9)
}
function New-UiButton([string]$caption,[int]$index) {
    $b = [Windows.Forms.Button]::new()
    $b.Text = $caption
    $b.AccessibleName = $caption.Replace('&','')
    $b.AutoSize = $true
    $b.MinimumSize = [Drawing.Size]::new(104,32)
    $b.TabIndex = $index
    return $b
}
function New-UiLabel([string]$caption,[bool]$warning) {
    $l = [Windows.Forms.Label]::new()
    $l.AutoSize = $true
    $l.Text = $caption
    if (-not [Windows.Forms.SystemInformation]::HighContrast) {
        $l.ForeColor = if ($warning) { $theme.Error } else { $theme.Accent }
    }
    return $l
}
function New-UiForm([string]$caption) {
    $f = [Windows.Forms.Form]::new()
    $f.Text = $caption
    $f.Font = $theme.Font
    $f.AutoScaleDimensions = [Drawing.SizeF]::new(96,96)
    $f.AutoScaleMode = 'Dpi'
    $f.ClientSize = [Drawing.Size]::new(680,520)
    $f.MinimumSize = [Drawing.Size]::new(400,300)
    $f.Padding = [Windows.Forms.Padding]::new(2*$theme.Space)
    return $f
}
$form = New-UiForm 'Aplikacje'
try {
    $grid = [Windows.Forms.TableLayoutPanel]::new()
    $grid.Dock = 'Fill'
    $grid.ColumnCount = 1
    $grid.RowCount = 4
    [void]$grid.ColumnStyles.Add([Windows.Forms.ColumnStyle]::new('Percent',100))
    foreach ($row in 0..3) {
        $style = [Windows.Forms.RowStyle]::new('AutoSize')
        if ($row -eq 2) { $style.SizeType='Percent'; $style.Height=100 }
        [void]$grid.RowStyles.Add($style)
    }
    $grid.Controls.Add((New-UiLabel 'Urządzenie A  •  USB  •  profil 0' $false),0,0)
    $filter = [Windows.Forms.TextBox]::new()
    $filter.Dock='Fill'; $filter.TabIndex=0; $filter.AccessibleName='Filtr pakietów'
    $list = [Windows.Forms.ListBox]::new()
    $list.Dock='Fill'; $list.IntegralHeight=$false
    $list.TabIndex=1; $list.AccessibleName='Pakiety'
    $actions = [Windows.Forms.FlowLayoutPanel]::new()
    $actions.Dock='Fill'; $actions.AutoSize=$true; $actions.WrapContents=$true
    $actions.TabIndex=2
    $export = New-UiButton '&Eksportuj APK' 0
    $export.Enabled=$false
    $close = New-UiButton '&Zamknij' 1
    $close.DialogResult='Cancel'; $form.CancelButton=$close
    $actions.Controls.AddRange([Windows.Forms.Control[]]@($export,$close))
    $grid.Controls.Add($filter,0,1)
    $grid.Controls.Add($list,0,2)
    $grid.Controls.Add($actions,0,3)
    $form.Controls.Add($grid)
    $form.PerformLayout()
    $form.Opacity=0; $form.ShowInTaskbar=$false; $form.Show()
    foreach ($s in 680,500,400) { $form.Size=[Drawing.Size]::new($s,400);$form.PerformLayout();"$s visible $($close.Bottom -le $actions.ClientSize.Height -and $actions.Bottom -le $grid.ClientSize.Height -and $close.Right -le $actions.ClientSize.Width)"}
} finally {
    $form.Dispose()
    $theme.Font.Dispose()
}

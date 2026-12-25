#Requires -Version 5.1
# CI helper: builds the installer window without showing it and saves PL/EN screenshots (PNG).
param([string]$OutDir = (Join-Path (Split-Path -Parent $PSScriptRoot) 'preview'))
$ErrorActionPreference = 'Stop'
$bat = Join-Path (Split-Path -Parent $PSScriptRoot) 'Install_ADB_Monitor.bat'
$c = [System.IO.File]::ReadAllText($bat, [System.Text.Encoding]::UTF8)
$m = '###PS_START###'
$ps = $c.Substring($c.IndexOf($m) + $m.Length)
$cut = $ps.LastIndexOf('[void]$form.ShowDialog()')
if ($cut -lt 0) { throw 'ShowDialog not found' }
$ps = $ps.Substring(0, $cut)
$env:BAT_FILE = $bat
New-Item -ItemType Directory -Path $OutDir -Force | Out-Null
. ([scriptblock]::Create($ps))
$form.Opacity = 0
$form.ShowInTaskbar = $false
$form.Show()
foreach ($lang in @('PL', 'EN')) {
    $cmbLang.SelectedIndex = if ($lang -eq 'PL') { 0 } else { 1 }
    foreach ($open in $false, $true) {
        Set-ToolsExpanded $open
        [System.Windows.Forms.Application]::DoEvents()
        $bmp = New-Object System.Drawing.Bitmap($form.Width, $form.Height)
        $form.DrawToBitmap($bmp, (New-Object System.Drawing.Rectangle(0, 0, $form.Width, $form.Height)))
        $bmp.Save((Join-Path $OutDir "installer$(if ($open) { '-tools' })_$lang.png"), [System.Drawing.Imaging.ImageFormat]::Png)
        $bmp.Dispose()
        Write-Host "$lang tools=$open $($form.Width)x$($form.Height)"
        # 1366x768 at 125% leaves 574 lines of this window's own pixels.
        if (-not $open -and $form.Height -gt 574) { throw "The basic window is too high: $($form.Height)" }
    }
}
$form.Hide()

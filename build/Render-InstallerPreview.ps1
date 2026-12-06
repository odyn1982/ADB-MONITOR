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
foreach ($lang in @('PL', 'EN')) {
    $cmbLang.SelectedIndex = if ($lang -eq 'PL') { 0 } else { 1 }
    $form.Opacity = 0
    $form.ShowInTaskbar = $false
    if (-not $form.Visible) { $form.Show() }
    [System.Windows.Forms.Application]::DoEvents()
    $bmp = New-Object System.Drawing.Bitmap($form.Width, $form.Height)
    $form.DrawToBitmap($bmp, (New-Object System.Drawing.Rectangle(0, 0, $form.Width, $form.Height)))
    $bmp.Save((Join-Path $OutDir "installer_$lang.png"), [System.Drawing.Imaging.ImageFormat]::Png)
    $bmp.Dispose()
}
$form.Hide()
Write-Host "Form size: $($form.Width)x$($form.Height)"

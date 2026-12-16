$ErrorActionPreference='Stop'
Add-Type -AssemblyName System.Windows.Forms,System.Drawing
$a=[IO.File]::ReadAllLines((Resolve-Path src/adb_monitor.ps1))
$b=[IO.File]::ReadAllLines((Resolve-Path src/Install_ADB_Monitor.bat))
function Get-Block($s,$e,$v=$a){[scriptblock]::Create(($v[($s-1)..($e-1)] -join [Environment]::NewLine))}
. (Get-Block 145 1403)
. (Get-Block 1448 1458)
$script:Lang='PL'
"PL=$($Strings.PL.Count) EN=$($Strings.EN.Count)"
function Test-WindowsAutostart {return $false}
function Get-ApkIconImage {}
function Detect-ExistingAdb {}
function Detect-ExistingScrcpy {}
function Detect-ExistingFfmpeg {}
function Detect-ExistingOptional {}
function Get-SuggestedPortableDir {return 'D:\Portable'}
function Save-View($name) {
 $form.ShowInTaskbar=$false;$form.TopMost=$false
 $form.Opacity=0;$form.StartPosition="Manual";$form.Location=[Drawing.Point]::new(-3000,-3000);$form.Show(); [Windows.Forms.Application]::DoEvents();$form.PerformLayout()
 $bmp=New-Object System.Drawing.Bitmap($form.Width,$form.Height)
 $form.DrawToBitmap($bmp,(New-Object System.Drawing.Rectangle(0,0,$form.Width,$form.Height)))
 $bmp.Save((Join-Path $PWD "$name.png"),[System.Drawing.Imaging.ImageFormat]::Png)
 "$name $($form.ClientSize) dpi=$($bmp.HorizontalResolution) font=$($form.Font.Name) controls=$($form.Controls.Count)"
 $bmp.Dispose()
 foreach($c in $form.Controls){if($c.Bottom -gt $form.ClientSize.Height -or $c.Right -gt $form.ClientSize.Width){"outside: $($c.Text) bottom=$($c.Bottom) right=$($c.Right)"}}
}
$script:ActiveModel="Pixel LAB"
$initialCategory=0
foreach($script:Lang in 'PL','EN'){
. (Get-Block 89 89)
. (Get-Block 3074 3292)
"root=$($menu.Items.Count) separators=$(@($menu.Items | Where-Object {$_ -is [Windows.Forms.ToolStripSeparator]}).Count)"
$menu.Dispose()
. (Get-Block 4280 4403)
. (Get-Block 4408 4428)
$script:AppMgrAllPkgs=1..500|ForEach-Object {"com.example.app$_"}
$sw=[Diagnostics.Stopwatch]::StartNew(); & $applyFilter;$sw.Stop();"500 items=$($listBox.Items.Count), ms=$($sw.ElapsedMilliseconds)"
$listBox.SelectedIndex=0;$lblUad.Text=T 'UadNoList'
Save-View "apps-$Lang"
$form.Size=[Drawing.Size]::new(500,400)
"resize clipped="+@($form.Controls|Where-Object {$_.Right -gt $form.ClientSize.Width -or $_.Bottom -gt $form.ClientSize.Height}).Count
$form.Dispose()
$info=@{Label='Demo';Package='org.example.app';VersionName='1.0';VersionCode='1';MinSdk='35';TargetSdk='35';Abis='arm64-v8a';Permissions=@('android.permission.CAMERA')}; $script:DeviceCaps=@{Sdk=33};$displayName='demo.apk';$partCount=1
. (Get-Block 5890 5960)
Save-View "apk-$Lang"
$form.Dispose()
}
[System.Windows.Forms.Application]::EnableVisualStyles()
. (Get-Block 17 17 $b)
. (Get-Block 23 157 $b)
foreach($script:Lang in 'PL','EN'){
. (Get-Block 573 883 $b)
$tbDir.Text='C:\Lab\ADBMonitor'
Save-View "installer-$Lang"
$form.Dispose()
}

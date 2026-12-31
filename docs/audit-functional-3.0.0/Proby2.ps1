#Requires -Version 5.1
$ErrorActionPreference='Stop'
$TestDrive=$PSScriptRoot
$env:LOCALAPPDATA=$TestDrive
$repo=Join-Path $PSScriptRoot 'snapshot'
. (Join-Path $repo 'tests\Source.ps1')
function Start-Process { throw 'Unexpected process' }
function Send-HttpRequest { throw 'No network' }
function Invoke-AdbUtf8 { throw 'No adb' }
function Start-AdbAsync { throw 'No adb' }
function Update-PanelDevices {}
function Update-StepsBox {}
function Update-JobsBox {}
function Set-TextIfChanged {}
function Get-AppTheme { return @{Color=@{Muted='grey'}} }
$script:LastState='none'
$script:Recovery['AAA']=@{Serial='AAA';Kind='plug'}
$ui=@{Form=@{IsDisposed=$false};State=@{};Phone=@{Grid=@{Visible=$false}};Steps=@{Grid=@{Visible=$true}};MenuButtons=@(@{},@{},@{},@{},@{})}
Update-Panel $ui
"P17 Battery=$($ui.MenuButtons[2].Enabled) resume=$((Get-CommandState 'resume').Enabled)"
$script:LastBatInfo=@{Level=87;IsCharging=$true;TimeRem=''}
$script:Lang='PL'
Add-BatteryTexts $script:LastBatInfo 'AAA'
$script:BatteryDetailText=$script:LastBatInfo.DetailText
$script:Lang='EN'
Update-UiLanguage
"P18 field=$script:BatteryDetailText object=$($script:LastBatInfo.DetailText)"
function Save-AppLogcat { $script:ArgsLogged=$args -join ',' }
Set-TestPhone AAA
foreach ($i in 0,1) {
 Save-ChosenLog @{App=@{SelectedIndex=1;Text='com.lab.app'};Range=@{SelectedIndex=$i}}
 "P19 range=$i args=$script:ArgsLogged"
}
function Get-SettingsAudit {
 $lines=[IO.File]::ReadAllLines((Join-Path $repo 'Install_ADB_Monitor.bat'))
 $src=($lines[383..406] -join "`n")
 if(-not $src.StartsWith('function Save-InstallerSettings')) { throw 'Unexpected revision' }
 . ([scriptblock]::Create($src))
 $script:SettingsFiles=@('charging-recovery.json')
 function Test-Path([string]$LiteralPath){return $LiteralPath.EndsWith('charging-recovery.json')}
 function Remove-Item([string]$LiteralPath,[switch]$Force){$script:removal=Split-Path (Split-Path $LiteralPath -Parent) -Leaf}
 function Copy-Item { $script:copied=$true }
 function Set-Content { }
 $script:copied=$false
 $script:removal='none'
 Save-InstallerSettings (Join-Path $TestDrive 'origin-lab') $TestDrive 'PL'
 "P20 copied=$script:copied deletionRequested=$script:removal"
}
Get-SettingsAudit
"P21 mdnsWithSpace=$(@(ConvertFrom-MdnsServices 'adb-TEST (2) _adb-tls-connect._tcp. 192.0.2.2:40000').Count) simple=$(@(ConvertFrom-MdnsServices 'adb-TEST _adb-tls-connect._tcp. 192.0.2.2:40000').Count)"
Reset-TestState
$rows=1..500 | ForEach-Object {"package:com.lab.app$_"}
$raw=(@('===ALL===')+$rows+'===INST===' +$rows+'===SYS===' +$rows[0..99]+'===DIS===' +$rows[0..9]+'===END===') -join "`n"
foreach($i in 1..6) {
 $sw=[Diagnostics.Stopwatch]::StartNew()
 $apps=ConvertFrom-AppListText $raw
 $a=$sw.ElapsedMilliseconds
 $sw.Restart()
 $found=Select-Apps $apps 3 'app4'
 $b=$sw.ElapsedMilliseconds
 "N=$($apps.Count) M=$($found.Count) ParseMs=$a FilterMs=$b"
}

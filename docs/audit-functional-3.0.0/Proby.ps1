#Requires -Version 5.1
param([string]$Repo = (Join-Path $PSScriptRoot 'snapshot'))
$ErrorActionPreference='Stop'
$TestDrive = $PSScriptRoot
$env:LOCALAPPDATA = $TestDrive
. (Join-Path $Repo 'tests\Source.ps1')
function Invoke-AdbUtf8 { throw 'No device' }
function Start-AdbChain { throw 'No device' }
function Send-HttpRequest { throw 'No network' }
function Start-Process { throw 'No processes' }
function Start-AdbAsync([string]$key,[string]$arguments,[int]$timeoutMs,[scriptblock]$onDone,[hashtable]$ctx=@{}) {
    if (Test-AsyncPending $key) {return $false}
    $script:Calls.Add(@{ Key=$key; Args=$arguments; Ctx=$ctx })
    return $true
}
function Start-ScriptAsync { return $false }
function Stop-DeviceTracker {}
function Stop-CrashWatcher {}
function Start-DelayedCall {}
function Check-BackgroundLogs {}
function Request-RecoveryNotice {}
function Report-Lab($id,$value) { Write-Output ("{0} {1}" -f $id,$value) }
Report-Lab PS $PSVersionTable.PSVersion
$wifi=@{ Serial='192.0.2.1:5555'; Type='Wi-Fi'; Model='Twin' }
$cable=@{ Serial='BBB'; Type='USB'; Model='Twin' }
Set-TestPhone $wifi.Serial Twin Wi-Fi
Report-Lab P01 (Select-MonitorDevice @($wifi,$cable)).Serial
Set-TestPhone AAA
Select-PhoneByUser 'BBB' 'Twin'
Report-Lab P02 "$script:PreferredSerial / $(Get-RequiredSerial 'test') / $($script:Balloons[-1])"
Reset-TestState
Set-TestPhone BBB
$script:LastBatteryCheck=Get-Date
$script:AsyncCalls.Add(@{Key='caps';Kind='adb'})
Update-DeviceReads $false
Stop-AsyncCalls caps
Complete-CapsRead $null @{Serial='AAA'; Generation=-1}
Update-DeviceReads $true
Report-Lab P03 "caps=$script:CapsSerial calls=$($script:Calls.Key -join ',') data=$([bool]$script:DeviceCaps)"
Reset-TestState
Set-TestPhone AAA
$script:BatteryDetailText='88% [OLD]'
$script:BatteryIsCharging=$true
Complete-BatteryRead (New-AdbReply $false '' 'timeout' $true) @{Serial='AAA';Generation=0}
Report-Lab P04 "data=$([bool]$script:LastBatInfo) detail=$script:BatteryDetailText charging=$script:BatteryIsCharging"
$script:ActiveSerial='BBB'
Complete-AdbChain @{Kind='apk';Ctx=@{Serial='AAA';Name='demo.apk'};ArgList=@('install');Results=@(@{Text='Success';ExitCode=0})}
Report-Lab P05 $script:RecentJobs.Peek().Text
Report-Lab P06 (@(Get-ApkVerdict @{MinSdk='23';Abis='arm64-v8a'} 34 $null)[0].Text)
$partial="===ALL===`npackage:com.lab.demo`n===INST===`npackage:com.lab.demo`n===SYS===`nError`n===DIS===`nError`n===END==="
$one=ConvertFrom-AppListText $partial
Report-Lab P07 "count=$($one.Count) system=$($one[0].System) state=$($one[0].State)"
$script:Calls.Clear()
Remove-PartialPush @{Serial='AAA';Leafs=@('lab.txt');Sources=@($PSCommandPath)} 0
Report-Lab P08 "calls=$($script:Calls.Count) targetFinalName=$($script:Calls[0].Args.Contains('/sdcard/Download/lab.txt'))"
Reset-TestState
$ui=@{Busy=$false;Refresh=@{Enabled=$true};Serial='AAA'}
function Set-AppManagerStatus {}
function Update-AppDetails {}
Request-AppList $ui
$script:AsyncCalls.Add(@{Kind='adb';Key='apps'})
Resume-AfterSleep
Report-Lab P09 "busy=$($ui.Busy) refresh=$($ui.Refresh.Enabled) pending=$(Test-AsyncPending 'apps')"
$script:AsyncCalls.Add(@{Kind='adb';Key='battery'})
Close-ForSessionEnd
Report-Lab P10 "sessionEnd=$script:SessionEnding batteryPending=$(Test-AsyncPending 'battery')"
Reset-TestState
$pl=$script:Strings.PL
$en=$script:Strings.EN
$mis=@($pl.Keys | Where-Object { !$en.ContainsKey($_) -or (([regex]::Matches($pl[$_],'\{\d+').Value | Sort-Object) -join ',') -ne (([regex]::Matches($en[$_],'\{\d+').Value | Sort-Object) -join ',') })
Report-Lab P11 "PL=$($pl.Count) EN=$($en.Count) mismatch=$($mis -join ',')"
$ids=@(Get-LayoutCommands $script:TrayLayout; Get-LayoutCommands $script:ClassicLayout; foreach($layout in $script:PanelLayouts.Values){ Get-LayoutCommands $layout })
$bad=@($ids | Where-Object { !(Get-CommandEntry $_).Run })
Report-Lab P12 "cmd=$($script:AppCommands.Count) unique=$(@($ids | Sort-Object -Unique).Count) missing=$($bad -join ',')"
$raw=[IO.File]::ReadAllText((Join-Path $Repo 'tests\fake-adb\packages.txt'))
$timings=@(foreach($i in 1..6){$sw=[Diagnostics.Stopwatch]::StartNew();$apps=ConvertFrom-AppListText $raw;$sw.Stop();$sw.ElapsedMilliseconds})
$filters=@(foreach($i in 1..6){$sw=[Diagnostics.Stopwatch]::StartNew();$found=Select-Apps $apps 3 'app';$sw.Stop();$sw.ElapsedMilliseconds})
Report-Lab P13 "apps=$($apps.Count) parseMs=$($timings -join ',') filterMs=$($filters -join ',') match=$($found.Count)"
$script:UadList=@{'com.lab.bad'=@{Removal='Unsafe'};'com.lab.test'=@{Removal='Expert'}}
Report-Lab P14 "core=$((Get-PackageRisk 'com.android.systemui').Level) Unsafe=$((Get-PackageRisk 'com.lab.bad').Level) Expert=$((Get-PackageRisk 'com.lab.test').Level)"
Report-Lab P15 "stale=$(Test-CallTarget @{Serial='AAA';Generation=2})"
$script:Lang='PL'
Report-Lab P16 (T 'DropSummary' @('AAA',1,1))

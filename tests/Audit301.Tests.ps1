#Requires -Version 5.1
# Independent regressions from the functional audit of 3.0.0. No devices or network.
BeforeAll {
    . (Join-Path $PSScriptRoot 'Source.ps1')
    function Invoke-AdbUtf8 { throw 'Unexpected adb' }
    function Start-AdbChain { throw 'Unexpected chain' }
    function Send-HttpRequest { throw 'Unexpected network' }
    Mock Start-Process { throw 'Unexpected process' }
    function Start-AdbAsync([string]$key,[string]$arguments,[int]$timeoutMs,[scriptblock]$onDone,[hashtable]$ctx=@{}) {
        if (Test-AsyncPending $key) { return $false }
        $script:Calls.Add(@{ Key=$key; Args=$arguments; Ctx=$ctx })
        return $true
    }
    function Check-BackgroundLogs {}
    function Start-ScriptAsync { return $false }
    function Start-DelayedCall {}
    function Stop-DeviceTracker {}
    function Stop-CrashWatcher {}
}
Describe 'ADB Monitor - kontrakty audytu' {
    BeforeEach { Reset-TestState }
    It 'TECH-001 model sam nie dowodzi tozsamosci' {
        $a=@{Serial='192.0.2.1:5555';Type='Wi-Fi';Model='Twin'}
        $b=@{Serial='BBB';Type='USB';Model='Twin'}
        Set-TestPhone $a.Serial Twin Wi-Fi
        (Select-MonitorDevice @($a,$b)).Serial | Should -BeExactly $a.Serial
    }
    It 'UI-FUNC-001 wybranie B nie pozwala uzyc A' {
        Set-TestPhone AAA
        Select-PhoneByUser 'BBB' 'Twin'
        (Get-RequiredSerial 'test') | Should -Not -Be 'AAA'
    }
    It 'TECH-002 brak sprzatania nieposiadanego pliku' {
        $src=Join-Path $TestDrive 'lab.txt'
        [IO.File]::WriteAllText($src,'abc')
        Remove-PartialPush @{Serial='AAA';Leafs=@('lab.txt');Sources=@($src)} 0
        @($script:Calls | Where-Object { $_.Args.Contains('/sdcard/Download/lab.txt') }).Count | Should -Be 0
    }
    It 'TECH-003 powtarza pominiety odczyt caps B' {
        Set-TestPhone BBB
        $script:LastBatteryCheck=Get-Date
        $script:AsyncCalls.Add(@{Key='caps';Kind='adb'})
        Update-DeviceReads $false
        Stop-AsyncCalls caps
        Complete-CapsRead $null @{Serial='AAA';Generation=-1}
        Update-DeviceReads $true
        $script:Calls.Key | Should -Contain 'caps'
    }
    It 'UI-FUNC-002 po wznowieniu lista ma wynik lub aktywna probe' {
        function Set-AppManagerStatus {}
        function Update-AppDetails {}
        $ui=@{Busy=$false;Refresh=@{Enabled=$true};Serial='AAA'}
        Request-AppList $ui
        $script:AsyncCalls.Add(@{Key='apps';Kind='adb'})
        Resume-AfterSleep
        ($ui.Refresh.Enabled -or (Test-AsyncPending 'apps')) | Should -BeTrue
    }
    It 'UI-FUNC-003 blad odczytu uniewaznia stary procent' {
        Set-TestPhone AAA
        $script:BatteryDetailText='88%'
        Complete-BatteryRead (New-AdbReply $false '' 'timeout' $true) @{Serial='AAA';Generation=0}
        $script:BatteryDetailText | Should -Not -Match '88%'
    }
    It 'UI-FUNC-004 brak wyniku ABI nie daje potwierdzenia' {
        $info=@{MinSdk='23';Abis='arm64-v8a'}
        @(Get-ApkVerdict $info 34 $null)[0].Kind | Should -Not -Be 'Success'
    }
    It 'TECH-004 bledne sekcje nie sa pusta lista systemowa' {
        $text="===ALL===`npackage:com.lab.demo`n===INST===`npackage:com.lab.demo`n===SYS===`nError`n===DIS===`nError`n===END==="
        ConvertFrom-AppListText $text | Should -BeNullOrEmpty
    }
    It 'PROD-001 wynik po zmianie telefonu wskazuje pierwotny cel' {
        Set-TestPhone BBB
        Complete-AdbChain @{Kind='apk';Ctx=@{Serial='AAA';Name='demo.apk'};ArgList=@('install');Results=@(@{Text='Success';ExitCode=0})}
        $script:RecentJobs.Peek().Text | Should -Match 'AAA'
    }
    It 'Kontrola - odrzuca ten sam serial ze starej generacji' {
        Set-TestPhone AAA
        $script:Generation=5
        Test-CallTarget @{Serial='AAA';Generation=4} | Should -BeFalse
    }
    It 'Kontrola - nie rozpoczyna akcji na pakiecie krytycznym' {
        function Show-AppMessage {}
        Invoke-AppAction AAA com.android.systemui clear | Should -BeFalse
        $script:Calls.Count | Should -Be 0
    }
}

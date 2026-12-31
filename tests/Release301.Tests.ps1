#Requires -Version 5.1
BeforeAll {
    . (Join-Path $PSScriptRoot 'Source.ps1')
}

Describe 'Background work under Windows PowerShell' {
    BeforeEach { Reset-TestState }
    It 'parses the complete fake-device list in a separate runspace' {
        function Complete-AppList($reply,$ui) { $ui.Result = $reply }
        $ui = @{ Form = @{ IsDisposed = $false } }
        $raw = [IO.File]::ReadAllText((Join-Path $PSScriptRoot 'fake-adb\packages.txt'))
        Start-AppListParse (New-AdbReply $true $raw '') $ui
        $clock = [Diagnostics.Stopwatch]::StartNew()
        while (-not $ui.Result -and $clock.ElapsedMilliseconds -lt 25000) { Invoke-AsyncPump; Start-Sleep -Milliseconds 20 }
        $ui.Result.Success | Should -BeTrue
        $ui.Result.Parsed | Should -BeTrue
        $ui.Result.Apps.Count | Should -BeGreaterThan 200
        ($ui.Result.Apps | Where-Object Pkg -eq 'com.samsung.android.bixby.agent').State | Should -Be 'disabled'
    }
    It 'cancels a worker without delivering its late completion' {
        $result = @{ Called = $false }
        $started = [Threading.ManualResetEventSlim]::new()
        try {
            Start-ScriptAsync 'test-cancel' 'param($gate) $gate.Set(); Start-Sleep -Seconds 60' 65000 {
                param($r,$ctx) $ctx.Called = $true
            } $result $started | Should -BeTrue
            $started.Wait(20000) | Should -BeTrue
        } finally {
            Stop-AsyncCalls 'test-cancel'
            $started.Dispose()
        }
        $clock = [Diagnostics.Stopwatch]::StartNew()
        while ($script:StoppingShells.Count -and $clock.ElapsedMilliseconds -lt 15000) { Invoke-AsyncPump; Start-Sleep -Milliseconds 20 }
        $script:StoppingShells.Count | Should -Be 0
        $script:AsyncCalls.Count | Should -Be 0
        $result.Called | Should -BeFalse
    }
    It 'drains long output and keeps the last 32K characters' {
        Initialize-ToolRuntime
        $reader = [IO.StreamReader]::new([IO.MemoryStream]::new([Text.Encoding]::UTF8.GetBytes(('x' * 100000) + 'END')))
        try { $tail = [AdbMonitor.ToolRuntime]::Drain($reader).GetAwaiter().GetResult() } finally { $reader.Dispose() }
        $tail.Length | Should -Be 32768
        $tail.EndsWith('END') | Should -BeTrue
    }
}

Describe 'State confirmation for network switches' {
    BeforeAll { . $script:FakeCalls }
    BeforeEach { Reset-TestState }
    It 'requires the expected device state for <type>' -ForEach @(
        @{ Type='Shelly1'; State='{"ison":false}' }
        @{ Type='Shelly2'; State='{"output":false}' }
        @{ Type='Tasmota'; State='{"POWER":"OFF"}' }
        @{ Type='HomeAssistant'; State='{"state":"off","entity_id":"switch.phone"}' }
    ) {
        $call = @{ Type=$Type; On=$false; Entity='switch.phone' }
        Test-PlugState $call @{ Success=$true; Text=$State } | Should -BeTrue
        foreach ($bad in '', '{}', 'false', '{"ison":"false"}', '{"state":"off","entity_id":"switch.other"}') {
            Test-PlugState $call @{ Success=$true; Text=$bad } | Should -BeFalse
        }
        $call.On = $true
        Test-PlugState $call @{ Success=$true; Text=$State } | Should -BeFalse
    }
    It 'does not discard a recovery record on failed verification after HTTP success' {
        $call = New-SmartPlugCall 'Shelly1' '192.0.2.1' '' '' $false
        $ctx = @{}
        Start-PlugOperation 'plug-test' $call { param($reply,$data) $data.Result=$reply } $ctx
        $first = $script:Calls[0]
        & $first.OnDone @{ Success=$true } $first.Ctx
        $second = $script:Calls[1]
        $second.Args | Should -Be $call.Verify.Uri
        & $second.OnDone @{ Success=$false; NotSent=$true } $second.Ctx
        $ctx.Result.Success | Should -BeFalse
        $ctx.Result.NotSent | Should -BeNullOrEmpty
    }
}

Describe 'Delayed responses and device identity' {
    BeforeAll {
        . $script:FakeCalls
        function Check-BackgroundLogs {}
    }
    BeforeEach { Reset-TestState }
    It 'revokes the previous serial on 100 consecutive switches while devices is pending' {
        $devices = @(@{ Serial='AAA'; Type='USB'; Model='Twin' }, @{ Serial='BBB'; Type='USB'; Model='Twin' })
        $script:ConnectedDevices = $devices
        Set-ActiveDevice $devices[0]
        for ($i=1; $i -le 100; $i++) {
            $old = @{ Serial=$script:ActiveSerial; Generation=$script:Generation }
            $next = $devices[$i % 2]
            Select-PhoneByUser $next.Serial $next.Model
            if ($script:ActiveSerial -or (Test-CallTarget $old)) { throw "Stale target at $i" }
            $script:Calls[-1].Key | Should -Be 'devices'
            Set-ActiveDevice (Select-MonitorDevice $devices)
            if ($script:ActiveSerial -cne $next.Serial) { throw "Wrong selection at $i" }
        }
        $script:Calls.Count | Should -Be 100
    }
    It 'ignores stale confirmations after switching A to B and back' {
        Set-TestPhone 'AAA'
        $script:Generation = 3
        $old = @{ Serial='AAA'; Generation=1 }
        Complete-PlugCut @{ Success=$true } $old
        Complete-RootCut @{ Success=$true } $old
        $script:ChargeCutoffActive | Should -BeFalse
        $script:SessionEnding = $true
        Test-BatteryChargeLimit @{ Level=100; Charging=$true } 'AAA'
        $script:Calls.Count | Should -Be 0
    }
    It 'never persists a network address or a non-opted-in USB selection' {
        Set-TestPhone 'AAA'
        $script:PreferredSerial = 'AAA'
        Get-PersistentSelection | Should -BeNullOrEmpty
        $script:RememberUsb = $true
        Get-PersistentSelection | Should -Be 'AAA'
        foreach ($id in '192.0.2.1:5555','emulator-5554','unknown','0000') {
            $script:PreferredSerial = $id
            Get-PersistentSelection | Should -BeNullOrEmpty
        }
    }
    It 'only counts an upload as delivered after the publication marker' {
        $part = '/sdcard/Download/.adb-monitor-' + ('a' * 32) + '.part'
        $ctx = @{ Serial='AAA'; Leafs=@('mine.txt'); Parts=@($part); Directories=@($false) }
        $upload = @{ ExitCode=0; Text='1 file pushed' }
        $ok = @{ ExitCode=0; Text='ADB_MONITOR_PUBLISHED' }
        (Get-PushResults $ctx @($upload,$ok)).ExitCode | Should -Be 0
        (Get-PushResults $ctx @($upload)).ExitCode | Should -Be -1
        $script:Calls.Count | Should -Be 1
        $script:Calls[0].Args.Contains($part) | Should -BeTrue
        $script:Calls[0].Args.Contains('mine.txt') | Should -BeFalse
    }
}

Describe 'Transport and confirmation' {
    BeforeEach { Reset-TestState; Set-TestPhone 'AAA' }
    It 'keeps mDNS instance names with spaces and rejects invalid ports' {
        foreach ($kind in 'connect', 'pairing') {
            $name = "adb-TEST (2)`t_adb-tls-$kind._tcp.`t"
            $rows = @(ConvertFrom-MdnsServices ("${name}192.0.2.1:1234`n${name}192.0.2.1:0`n${name}192.0.2.1:65536"))
            $rows.Count | Should -Be 1
            $rows[0].Name | Should -Be 'adb-TEST (2)'
        }
    }
    It 'does not report port removal if the verification read fails' {
        function Invoke-AdbUtf8($command) {
            if ($command -match '--remove') { return (New-AdbReply $true '' '') }
            return (New-AdbReply $false '' 'timeout' $true)
        }
        $ui = @{ Serial='AAA'; List=@{ SelectedIndex=0 }; Error=@{}; Remove=@{}
                 Entries=@(@{ Type='reverse'; Remote='tcp:1234'; Local='tcp:5678' }) }
        Remove-PortForward $ui
        $ui.Verified | Should -BeFalse
        $ui.Error.Text | Should -Be (T 'NotVerified')
    }
    It 'does not clear caches after rejection or a switch during confirmation' {
        function Confirm-SafeAction { return $false }
        function Invoke-NamedOperation { throw 'Unexpected cache operation' }
        Clear-PhoneAppCaches
        function Confirm-SafeAction { $script:ActiveSerial = 'BBB'; return $true }
        Clear-PhoneAppCaches
        $script:ActiveSerial | Should -Be 'BBB'
    }
    It 'keeps the previous TCP owner when no Wi-Fi transport remains' {
        function Invoke-AdbUtf8($command) {
            if ($command -notin 'disconnect','devices') { throw 'Unexpected USB switch' }
            return (New-AdbReply $true '' '')
        }
        $script:TcpOwner = 'BBB'
        $script:TcpEndpoint = '192.0.2.1:5555'
        Disconnect-AdbWifiSecure | Should -BeFalse
        $script:TcpOwner | Should -Be 'BBB'
    }
    It 'fails closed when the selected results directory is offline' {
        $script:ResultsDir = Join-Path $TestDrive 'offline'
        { Get-ResultsDirectory } | Should -Throw
        [void][IO.Directory]::CreateDirectory($script:ResultsDir)
        Get-ResultsDirectory | Should -Be $script:ResultsDir
    }
}

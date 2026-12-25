#Requires -Version 5.1
# Connection, battery, charging, settings and closing. Every test names the audit finding it guards.
BeforeAll { . (Join-Path $PSScriptRoot 'Source.ps1') }

Describe 'Device list (TECH-003)' {
    BeforeEach { Reset-TestState }
    It 'recognises <Serial> as <Type>' -TestCases @(
        @{ Serial = 'LAB0001'; Type = 'USB' }
        @{ Serial = '192.168.1.20:5555'; Type = 'Wi-Fi' }
        @{ Serial = 'adb-LAB0001-x1y2z3._adb-tls-connect._tcp'; Type = 'Wi-Fi' }
        @{ Serial = 'adb-LAB0001-x1y2z3 (2)._adb-tls-connect._tcp'; Type = 'Wi-Fi' }
    ) {
        param($Serial, $Type)
        Get-AdbTransport $Serial | Should -Be $Type
        $list = Read-DeviceSnapshot "List of devices attached`n$Serial   device product:lab model:Lab_Phone device:lab transport_id:3`n"
        $list.Devices.Count | Should -Be 1
        $list.Devices[0].Serial | Should -BeExactly $Serial
        $list.Devices[0].Model | Should -Be 'Lab Phone'
        $list.Devices[0].Type | Should -Be $Type
    }
    It 'the same phone on a cable is preferred to its Wi-Fi entry' {
        $list = Read-DeviceSnapshot "adb-LAB0001-x1y2z3._adb-tls-connect._tcp device model:Lab_Phone`nLAB0001 device model:Lab_Phone"
        (Select-MonitorDevice $list.Devices).Serial | Should -Be 'LAB0001'
    }
    It '"<Text>" is the state <State>, not "no phone"' -TestCases @(
        @{ Text = 'recovery'; State = 'recovery' }, @{ Text = 'sideload'; State = 'sideload' }
        @{ Text = 'authorizing'; State = 'authorizing' }, @{ Text = 'connecting'; State = 'authorizing' }
        @{ Text = 'unauthorized'; State = 'unauthorized' }, @{ Text = 'offline'; State = 'offline' }
        @{ Text = 'no permissions; see [http://example.org]'; State = 'no_permission' }
    ) {
        param($Text, $State)
        (Read-DeviceSnapshot "List of devices attached`nLAB0001`t$Text").State | Should -Be $State
        $view = Get-StateView $State (Read-DeviceSnapshot "LAB0001`t$Text")
        $view.Text | Should -Not -Be (T 'NoPhoneStatus')
        $view.Text.Length | Should -BeLessThan 64
    }
}

Describe 'ADB problems (TECH-004)' {
    BeforeAll { . $script:FakeCalls }
    BeforeEach { Reset-TestState; Set-TestPhone 'LAB0001' }
    It 'one failed read changes nothing on screen and restarts nothing' {
        Complete-DeviceProbe (New-AdbReply $false '' 'timeout' $true)
        $script:LastState | Should -Be 'device'
        $script:ActiveSerial | Should -Be 'LAB0001'
        $script:Calls.Count | Should -Be 0
        $script:Balloons.Count | Should -Be 0
        $timer.Interval | Should -Be 3000
    }
    It 'three failures in a row restart the server once' {
        1..3 | ForEach-Object { Complete-DeviceProbe (New-AdbReply $false '' 'timeout' $true) }
        $script:LastState | Should -Be 'adb_hung'
        (Get-CallKeys) | Should -Be @('restart')
        $script:Calls[0].Args | Should -Be 'kill-server'
        Complete-DeviceProbe (New-AdbReply $false '' 'timeout' $true)
        $script:Calls.Count | Should -Be 1
    }
    It 'restarts at most three times, further and further apart' {
        $script:LastState = 'adb_hung'
        $gaps = foreach ($i in 1..3) {
            $script:AdbNextRestart = [DateTime]::MinValue
            Request-AdbRestart 'reason'
            [int][Math]::Round(($script:AdbNextRestart - (Get-Date)).TotalSeconds)
        }
        $gaps | Should -Be @(30, 120, 600)
        $script:AdbNextRestart = [DateTime]::MinValue
        Request-AdbRestart 'reason'
        $script:Calls.Count | Should -Be 3
        $script:AdbProblem | Should -Be 'gave_up'
        $before = $script:Balloons.Count
        Request-AdbRestart 'reason'
        $script:Balloons.Count | Should -Be $before
    }
    It 'a missing adb.exe is named with its folder and never restarted' {
        $script:AdbPath = 'C:\nowhere\adb.exe'
        function Find-AdbPath { }
        1..4 | ForEach-Object { Invoke-DeviceProbe }
        $script:LastState | Should -Be 'no_adb'
        $script:Calls.Count | Should -Be 0
        $script:Balloons.Count | Should -Be 1
        $script:Balloons[0] | Should -Match 'C:\\nowhere'
    }
    It 'never restarts the server while a job is running' {
        $script:LastState = 'adb_hung'
        $script:PendingDrops.Enqueue(@{ Files = @('a') })
        Request-AdbRestart 'reason'
        $script:Calls.Count | Should -Be 0
    }
    It 'a Wi-Fi phone that left is removed alone; the server shared with other programs keeps running' {
        1..2 | ForEach-Object { Update-AdbStatus $false "List of devices attached`n192.168.1.20:5555 offline model:Lab" }
        (Get-CallKeys) | Should -Contain 'disconnect:192.168.1.20:5555'
        @($script:Calls | Where-Object { $_.Args -match 'kill-server' }).Count | Should -Be 0
    }
    It 'a USB phone that is offline gets a restart of the server' {
        1..2 | ForEach-Object { Update-AdbStatus $false "List of devices attached`nLAB0001 offline" }
        (Get-CallKeys) | Should -Contain 'restart'
    }
}

Describe 'Background reads (TECH-001, TECH-006)' {
    BeforeEach { Reset-TestState; Set-TestPhone 'LAB0001' }
    It 'nothing started by the timers can open a waiting window' {
        # Walks through all functions reachable from the timer handlers.
        $bodies = @{}
        foreach ($file in [IO.Directory]::GetFiles((Join-Path $script:RepoRoot 'src'), '*.ps1')) {
            $ast = [Management.Automation.Language.Parser]::ParseFile($file, [ref]$null, [ref]$null)
            foreach ($f in $ast.FindAll({ param($n) $n -is [Management.Automation.Language.FunctionDefinitionAst] }, $false)) { $bodies[$f.Name] = $f }
        }
        $seen = @{}
        $queue = New-Object Collections.Queue
        foreach ($start in 'Invoke-DeviceProbe', 'Complete-DeviceProbe', 'Request-BatteryRead', 'Complete-BatteryRead', 'Request-DeviceCapabilities', 'Request-BridgeStatus', 'Update-DeviceTracker', 'Update-CrashWatcher', 'Check-BackgroundLogs') {
            $bodies.ContainsKey($start) | Should -BeTrue -Because "$start must exist"
            $queue.Enqueue($start)
        }
        while ($queue.Count) {
            $name = $queue.Dequeue()
            if ($seen[$name]) { continue }
            $seen[$name] = $true
            foreach ($c in $bodies[$name].FindAll({ param($n) $n -is [Management.Automation.Language.CommandAst] }, $true)) {
                $called = $c.GetCommandName()
                if ($called -and $bodies.ContainsKey($called)) { $queue.Enqueue($called) }
            }
        }
        $seen.Count | Should -BeGreaterThan 30
        foreach ($blocking in 'Wait-UiOperation', 'Wait-UiDelay', 'Invoke-AdbUtf8', 'Invoke-Adb', 'Invoke-HttpAndWait', 'Invoke-ToolCapture') {
            $seen.ContainsKey($blocking) | Should -BeFalse -Because "$blocking blocks the window"
        }
    }
    It 'a slow adb does not hold the window thread and its answer arrives later' {
        $script:AdbPath = Join-Path $env:SystemRoot 'System32\cmd.exe'
        $script:answer = $null
        $watch = [Diagnostics.Stopwatch]::StartNew()
        Start-AdbAsync 'slow' '/c ping -n 3 127.0.0.1 >nul & echo ready' 15000 { param($reply, $ctx) $script:answer = "$($ctx.Tag) $($reply.Output.Trim())" } @{ Tag = 'A' } | Should -BeTrue
        $watch.ElapsedMilliseconds | Should -BeLessThan 1500
        Start-AdbAsync 'slow' '/c echo second' 15000 { } | Should -BeFalse -Because 'the same question is not asked twice at once'
        Invoke-AsyncPump
        $script:answer | Should -BeNullOrEmpty
        while ($script:AsyncCalls.Count -and $watch.ElapsedMilliseconds -lt 20000) { Start-Sleep -Milliseconds 100; Invoke-AsyncPump }
        $script:answer | Should -Be 'A ready'
        $script:AsyncCalls.Count | Should -Be 0
    }
    It 'a program that does not answer is stopped after its time limit' {
        $script:AdbPath = Join-Path $env:SystemRoot 'System32\cmd.exe'
        [void](Start-AdbAsync 'hung' '/c ping -n 30 127.0.0.1 >nul' 400 { param($reply, $ctx) $script:hung = $reply })
        $process = $script:AsyncCalls[0].Proc
        $processId = $process.Id
        $watch = [Diagnostics.Stopwatch]::StartNew()
        while ($script:AsyncCalls.Count -and $watch.ElapsedMilliseconds -lt 10000) { Start-Sleep -Milliseconds 100; Invoke-AsyncPump }
        $script:hung.TimedOut | Should -BeTrue
        Start-Sleep -Milliseconds 300
        Get-Process -Id $processId -ErrorAction SilentlyContinue | Should -BeNullOrEmpty
    }
    It 'a battery answer of a phone that is no longer active is dropped' {
        $ctx = @{ Serial = 'LAB0001'; Generation = $script:Generation }
        Set-ActiveDevice @{ Serial = 'LAB0002'; Model = 'Other'; Type = 'USB' }
        Complete-BatteryRead (New-AdbReply $true "level: 91`nstatus: 2" '') $ctx
        $script:LastBatInfo | Should -BeNullOrEmpty
        $script:BatteryText | Should -BeNullOrEmpty
        $script:ActiveSerial | Should -Be 'LAB0002'
    }
    It 'an open window keeps its phone: another one never takes its place' {
        . $script:FakeCalls
        $script:DialogDepth = 1
        $script:DialogSerial = 'LAB0001'
        Update-AdbStatus $false "LAB0002 device model:Other`nLAB0001 device model:Lab_Phone"
        $script:ActiveSerial | Should -Be 'LAB0001'
        Update-AdbStatus $false "LAB0002 device model:Other"
        $script:ActiveSerial | Should -BeNullOrEmpty
    }
    It 'the charge alarm works while the app manager is open' {
        . $script:FakeCalls
        $script:DialogDepth = 1
        $script:DialogSerial = 'LAB0001'
        $script:ChargeLimit = 80
        Complete-BatteryRead (New-AdbReply $true "level: 80`nstatus: 2" '') @{ Serial = 'LAB0001'; Generation = $script:Generation }
        @($script:Balloons | Where-Object { $_ -match '80%' }).Count | Should -BeGreaterThan 0
    }
}

Describe 'Alarm at the charge limit (TECH-002, PRODUCT-001)' {
    BeforeAll {
        . $script:FakeCalls
        function Invoke-InDialog { $script:Popups++ }
        function Invoke-ChargeLimitHook { $script:Hooks++; return $true }
        function Start-SmartPlugAsync($on, $onDone, $ctx) { $script:PlugCalls++; & $onDone $script:PlugReply $ctx }
        $script:charging = { param($level) @{ Level = $level; IsCharging = $true; IsFull = $false } }
    }
    BeforeEach {
        Reset-TestState
        Set-TestPhone 'LAB0001'
        $script:Popups = 0; $script:Hooks = 0; $script:PlugCalls = 0
        $script:ChargeLimit = 80
        $script:AutoChargeCutoff = $true
    }
    It 'root answer "<Out>" ends with an alarm that gives the reason' -TestCases @(
        @{ Out = 'su: not found'; Timeout = $false; Key = 'CutReasonNoRoot' }
        @{ Out = 'NO_NODE'; Timeout = $false; Key = 'CutReasonUnsupported' }
        @{ Out = ''; Timeout = $true; Key = 'CutReasonTimeout' }
        @{ Out = 'something else'; Timeout = $false; Key = 'CutReasonUnknown' }
    ) {
        param($Out, $Timeout, $Key)
        $script:ChargeCutoffHook = 'user command'
        $script:Replies['charge'] = New-AdbReply (-not $Timeout) $Out '' $Timeout
        Test-BatteryChargeLimit (& $script:charging 80) 'LAB0001'
        $script:Popups | Should -Be 1
        $script:Hooks | Should -Be 1 -Because "the user's own command must still run after a failed cut-off"
        $script:Balloons[-1].Contains((T $Key)) | Should -BeTrue
        Test-BatteryChargeLimit (& $script:charging 81) 'LAB0001'
        $script:Popups | Should -Be 1 -Because 'one alarm per charging is enough'
    }
    It 'a confirmed cut-off needs no alarm' {
        $script:Replies['charge'] = New-AdbReply $true 'OK:/sys/class/power_supply/battery/input_suspend' ''
        Test-BatteryChargeLimit (& $script:charging 80) 'LAB0001'
        $script:Popups | Should -Be 0
        $script:Recovery['LAB0001'].Kind | Should -Be 'root'
    }
    It 'a phone without a charging switch goes on to the plug; a failed plug gives its reason' {
        $script:PlugType = 'Shelly1'; $script:PlugHost = 'plug.local'
        $script:PlugReply = @{ Success = $false; Error = 'HTTP 500' }
        $script:Replies['charge'] = New-AdbReply $true 'NO_NODE' ''
        Test-BatteryChargeLimit (& $script:charging 80) 'LAB0001'
        $script:PlugCalls | Should -Be 1
        $script:Popups | Should -Be 1
        $script:Balloons[-1] | Should -Match 'HTTP 500'
    }
    It 'after a timeout the note about the cut-off stays and the plug is not used in addition' {
        $script:PlugType = 'Shelly1'; $script:PlugHost = 'plug.local'
        $script:Replies['charge'] = New-AdbReply $false '' '' $true
        Test-BatteryChargeLimit (& $script:charging 80) 'LAB0001'
        $script:PlugCalls | Should -Be 0
        $script:Recovery.ContainsKey('LAB0001') | Should -BeTrue
    }
    It 'without a saved note nothing is cut off' {
        $script:RecoveryFile = Join-Path ([string]$TestDrive) 'missing\state.json'
        Test-BatteryChargeLimit (& $script:charging 80) 'LAB0001'
        $script:Calls.Count | Should -Be 0
        $script:Popups | Should -Be 1
        $script:Balloons[-1].Contains((T 'CutReasonNotSaved')) | Should -BeTrue
    }
    It 'a recorded cut-off that did not work does not silence the alarm' {
        [void](Set-ChargeRecovery 'LAB0001' 'root')
        $script:Replies['charge'] = New-AdbReply $true 'something else' ''
        Test-BatteryChargeLimit (& $script:charging 85) 'LAB0001'
        $script:Popups | Should -Be 1
    }
    It 'a failed resume is tried after 1, 5 and 15 minutes and reported once in 15 minutes' {
        [void](Set-ChargeRecovery 'LAB0001' 'root')
        $script:Replies['charge'] = New-AdbReply $true 'NO_NODE' ''
        $waits = foreach ($i in 1..4) {
            $script:ResumeNextTry = [DateTime]::MinValue
            Test-BatteryChargeLimit @{ Level = 60; IsCharging = $false; IsFull = $false } 'LAB0001'
            [int][Math]::Round(($script:ResumeNextTry - (Get-Date)).TotalMinutes)
        }
        $waits | Should -Be @(1, 5, 15, 15)
        @($script:Balloons).Count | Should -Be 1
        $before = $script:Calls.Count
        Test-BatteryChargeLimit @{ Level = 60; IsCharging = $false; IsFull = $false } 'LAB0001'
        $script:Calls.Count | Should -Be $before
    }
    It 'a new installation has no limit: one hint, no alarm, no sound' {
        $script:ChargeLimit = 0
        Test-BatteryChargeLimit (& $script:charging 95) 'LAB0001'
        Test-BatteryChargeLimit (& $script:charging 100) 'LAB0001'
        $script:Popups | Should -Be 0
        $script:Calls.Count | Should -Be 0
        $script:Balloons.Count | Should -Be 1
        $script:Balloons[0].Contains((T 'LimitHintBody')) | Should -BeTrue
    }
}

Describe 'Settings (TECH-015, TECH-016, TECH-018, PRODUCT-001)' {
    BeforeEach {
        Reset-TestState
        Get-ChildItem -LiteralPath ([string]$TestDrive) | Remove-Item -Recurse -Force
    }
    It 'defaults of a new installation: limit off, updates not agreed to, advanced commands hidden' {
        Load-MonitorConfig
        $script:FirstRun | Should -BeTrue
        $script:ChargeLimit | Should -Be 0
        $script:AutoChargeCutoff | Should -BeFalse
        $script:UpdateCheckMode | Should -Be 'ask'
        $script:ShowAdvanced | Should -BeFalse
    }
    It 'settings of 2.8.0 keep the limit and all visible commands' {
        [IO.File]::WriteAllText($script:MonitorConfigFile, "Language=PL`r`nAutoChargeCutoff=1`r`n")
        Load-MonitorConfig
        $script:ChargeLimit | Should -Be 80
        $script:ShowAdvanced | Should -BeTrue
        $script:AutoChargeCutoff | Should -BeTrue
        $script:Lang | Should -Be 'PL'
    }
    It 'every setting survives saving and reading' {
        $script:ChargeLimit = 90; $script:UpdateCheckMode = 'weekly'; $script:ClassicMenu = $true; $script:ResultsDir = 'C:\Lab folder'
        $script:PlugType = 'Tasmota'; $script:PlugHost = 'plug.local'; $script:LastUpdateCheck = [datetime]'2026-01-02 03:04'
        Save-MonitorConfig
        $saved = [IO.File]::ReadAllText($script:MonitorConfigFile)
        Reset-TestState
        Load-MonitorConfig
        Get-ConfigText | Should -Be $saved
        $script:ChargeLimit | Should -Be 90
        foreach ($line in ($saved.Trim() -split "`r`n")) { $script:ConfigKeys | Should -Contain ($line.Split('=')[0]) }
    }
    It 'a damaged file is kept aside and reported, not silently replaced' {
        [IO.File]::WriteAllText($script:MonitorConfigFile, 'garbage')
        Load-MonitorConfig
        $script:ConfigDamaged | Should -BeTrue
        [IO.File]::ReadAllText("$($script:MonitorConfigFile).damaged") | Should -Be 'garbage'
    }
    It 'invalid values are ignored' {
        [IO.File]::WriteAllText($script:MonitorConfigFile, "ConfigVersion=3`r`nChargeLimit=12`r`nPlugType=Other`r`nGitHubRepo=a/b/../c`r`nUadListUrl=http://plain.example`r`n")
        Load-MonitorConfig
        $script:ChargeLimit | Should -Be 0
        $script:PlugType | Should -Be 'None'
        $script:GitHubRepo | Should -Be $script:DefaultGitHubRepo
        $script:UadListUrl | Should -Match '^https://'
    }
    It 'a folder that cannot be written is reported once' {
        $script:MonitorConfigFile = Join-Path ([string]$TestDrive) 'missing\config.txt'
        Save-MonitorConfig
        Save-MonitorConfig
        $script:ConfigSaved | Should -BeFalse
        $script:Balloons.Count | Should -Be 1
    }
    It 'portable copy: next to the program; installed copy or read-only folder: user profile' {
        $program = [string](New-Item -ItemType Directory (Join-Path ([string]$TestDrive) 'program'))
        Get-DefaultDataDir $program $true | Should -Be $program
        Get-DefaultDataDir $program $false | Should -Be (Join-Path $env:LOCALAPPDATA 'ADB Monitor')
        Get-DefaultDataDir (Join-Path $program 'missing') $true | Should -Be (Join-Path $env:LOCALAPPDATA 'ADB Monitor')
    }
    It 'old settings are copied once and never overwrite newer ones' {
        $old = [string](New-Item -ItemType Directory (Join-Path ([string]$TestDrive) 'old'))
        $new = [string](New-Item -ItemType Directory (Join-Path ([string]$TestDrive) 'new'))
        Set-Content (Join-Path $old 'adb_monitor_config.txt') 'ChargeLimit=75'
        Set-Content (Join-Path $old 'charging-recovery.json') '[]'
        Set-Content (Join-Path $old 'foreign.txt') 'x'
        Move-LegacySettings $old $new | Should -Be 2
        Test-Path (Join-Path $new 'foreign.txt') | Should -BeFalse
        Set-Content (Join-Path $new 'adb_monitor_config.txt') 'ChargeLimit=90'
        Move-LegacySettings $old $new | Should -Be 0
        Get-Content (Join-Path $new 'adb_monitor_config.txt') | Should -Be 'ChargeLimit=90'
    }
    It 'accepts only owner/name as a repository' {
        foreach ($good in 'odyn1982/ADB-MONITOR', 'a/b', 'my-org/some.repo_1') { Test-GitHubRepoName $good | Should -BeTrue }
        foreach ($bad in '', 'name', 'a/b/c', 'a b/c', '-a/b', 'a/..', 'https://example.org/a', 'a/b?x=1') { Test-GitHubRepoName $bad | Should -BeFalse }
        ConvertTo-RepoName ' https://github.com/odyn1982/ADB-MONITOR.git ' | Should -Be 'odyn1982/ADB-MONITOR'
    }
}

Describe 'Sleep and end of the Windows session (TECH-009)' {
    BeforeAll {
        . $script:FakeCalls
        function Show-AppMessage { throw 'A window must not open while Windows is closing' }
        function Show-ChoiceDialog { throw 'A window must not open while Windows is closing' }
        function Resume-ChargingQuietly($serial, $ms) { $script:quiet += "$serial"; $script:quietMs = $ms; return $script:quietOk }
    }
    BeforeEach { Reset-TestState; Set-TestPhone 'LAB0001'; $script:quiet = @(); $script:quietOk = $true }
    It 'gives charging back within the time Windows allows, without a window' {
        [void](Set-ChargeRecovery 'LAB0001' 'root')
        Close-ForSessionEnd
        $script:quiet | Should -Be @('LAB0001')
        $script:quietMs | Should -BeLessOrEqual 3000
        $script:Recovery.Count | Should -Be 0
        Test-MonitorPaused | Should -BeTrue
        Read-ChargeRecovery
        $script:Recovery.Count | Should -Be 0
    }
    It 'a failed resume stays written for the next start' {
        [void](Set-ChargeRecovery 'LAB0001' 'root')
        $script:quietOk = $false
        Close-ForSessionEnd
        Read-ChargeRecovery
        $script:Recovery.ContainsKey('LAB0001') | Should -BeTrue
    }
    It 'after sleep the phone is read again and old failures do not count' {
        $script:ProbeFailures = 2
        Resume-AfterSleep
        $script:ProbeFailures | Should -Be 0
        (Get-CallKeys) | Should -Contain 'resume'
        $script:LastBatteryCheck | Should -Be ([DateTime]::MinValue)
    }
    It 'the program registers and removes both Windows events' {
        $main = [IO.File]::ReadAllText((Join-Path $script:RepoRoot 'src\90-Main.ps1'))
        foreach ($name in 'SessionEnding', 'PowerModeChanged', 'ThreadException') {
            $main | Should -Match "add_$name\("
            $main | Should -Match "remove_$name\("
        }
    }
}

Describe 'Network without blocking (TECH-013)' {
    BeforeEach { Reset-TestState }
    It 'an unreachable address does not hold the window thread' {
        $watch = [Diagnostics.Stopwatch]::StartNew()
        Start-HttpAsync 'net' @{ Uri = 'http://127.0.0.1:9/' } 3000 { param($reply, $ctx) $script:net = $reply } | Should -BeTrue
        $watch.ElapsedMilliseconds | Should -BeLessThan 1500
        while ($script:AsyncCalls.Count -and $watch.ElapsedMilliseconds -lt 15000) { Start-Sleep -Milliseconds 50; Invoke-AsyncPump }
        $script:net.Success | Should -BeFalse
        $script:net.Error | Should -Not -BeNullOrEmpty
    }
    It 'nothing in the program uses the blocking web cmdlets' {
        foreach ($file in [IO.Directory]::GetFiles((Join-Path $script:RepoRoot 'src'), '*.ps1')) {
            [IO.File]::ReadAllText($file) | Should -Not -Match 'Invoke-WebRequest|Invoke-RestMethod|Net\.WebClient|HttpWebRequest'
        }
    }
}

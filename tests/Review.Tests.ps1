#Requires -Version 5.1
# Findings of the independent code review of 3.0.0. Each test failed before its fix.
BeforeAll { . (Join-Path $PSScriptRoot 'Source.ps1') }

Describe 'Charging given back in every situation' {
    BeforeAll {
        . $script:FakeCalls
        function Invoke-InDialog { $script:Popups++ }
        function Invoke-SmartPlug($on) { $script:PlugSwitches += $on; return @{ Ok = $script:PlugOk; Msg = 'no answer' } }
        function Set-PhoneChargingState { return @{ Success = $true } }
        function Show-ChoiceDialog($title, $body, $choices, $cancelId) { $script:Asked += $body; return $script:Answer }
        function Get-Call([string]$key) { return ($script:Calls | Where-Object { $_.Key -eq $key } | Select-Object -Last 1) }
        function Complete-Call([string]$key) { $c = Get-Call $key; & $c.OnDone (New-AdbReply $true '' '') $c.Ctx }
        $script:charging = { param($level) @{ Level = $level; IsCharging = $true; IsFull = $false } }
        $script:resting = { param($level) @{ Level = $level; IsCharging = $false; IsFull = $false } }
    }
    BeforeEach {
        Reset-TestState
        Set-TestPhone 'LAB0001'
        [IO.File]::Delete($script:RecoveryFile)
        $script:Popups = 0; $script:PlugSwitches = @(); $script:PlugOk = $true; $script:Asked = @(); $script:Answer = ''
        $script:PlugType = 'Shelly1'; $script:PlugHost = 'plug.local'; $script:PlugEntity = ''
        $script:ChargeLimit = 80
        $script:AutoChargeCutoff = $true
    }
    It 'after a cancelled shutdown the program works again' {
        Close-ForSessionEnd
        Test-MonitorPaused | Should -BeTrue
        $script:ExitRequested | Should -BeFalse -Because 'otherwise "Exit" and every command would be dead'
        Complete-Call 'session-end'
        Test-MonitorPaused | Should -BeFalse
    }
    It 'a phone that is gone leaves a reminder with its name; one that is back does not' {
        [void](Set-ChargeRecovery 'LAB0001' 'plug')
        Set-ActiveDevice $null
        Complete-Call 'recovery-notice'
        @($script:Balloons | Where-Object { $_ -match 'Lab Phone' }).Count | Should -Be 1
        Set-ActiveDevice @{ Serial = 'LAB0001'; Model = 'Lab Phone'; Type = 'USB' }
        $script:Balloons.Clear()
        Complete-Call 'recovery-notice'
        $script:Balloons.Count | Should -Be 0
    }
    It 'after a restart without the phone the reminder comes too' {
        $script:UpdateCheckMode = 'off'
        [void](Set-ChargeRecovery 'LAB0001' 'plug')
        Set-ActiveDevice $null
        $script:Calls.Clear()
        Show-StartNotices
        (Get-CallKeys) | Should -Contain 'recovery-notice'
    }
    It 'the plug can be switched on without the phone' {
        [void](Set-ChargeRecovery 'LAB0001' 'plug')
        Set-ActiveDevice $null
        (Get-CommandState 'resume').Enabled | Should -BeTrue
        Resume-ChargingByUser
        $script:PlugSwitches | Should -Be @($true)
        $script:Recovery.Count | Should -Be 0
    }
    It 'a phone that returns as <New> is recognised as <Old>: <Same>' -TestCases @(
        @{ Old = '192.168.1.20:5555'; New = '192.168.1.20:41234'; Model = 'Lab Phone'; Same = $true }
        @{ Old = 'LAB0001'; New = 'adb-LAB0001-x1y2z3._adb-tls-connect._tcp'; Model = 'Lab Phone'; Same = $true }
        @{ Old = '192.168.1.20:5555'; New = '192.168.1.20:41234'; Model = 'Other Phone'; Same = $false }
        @{ Old = '192.168.1.20:5555'; New = '192.168.1.21:5555'; Model = 'Lab Phone'; Same = $false }
    ) {
        param($Old, $New, $Model, $Same)
        [void](Set-ChargeRecovery $Old 'root')
        Set-ActiveDevice @{ Serial = $New; Model = $Model; Type = 'Wi-Fi' }
        $script:Recovery.ContainsKey($New) | Should -Be $Same
        $script:Recovery.Count | Should -Be 1
        Read-ChargeRecovery
        $script:Recovery.ContainsKey($New) | Should -Be $Same
    }
    It 'a confirmed cut-off that changes nothing raises the alarm after a minute, once' {
        $script:Replies['charge'] = New-AdbReply $true 'OK:/sys/class/power_supply/battery/input_suspend' ''
        Test-BatteryChargeLimit (& $script:charging 80) 'LAB0001'
        Test-BatteryChargeLimit (& $script:charging 80) 'LAB0001'
        $script:Popups | Should -Be 0
        $script:ChargeCutTime = (Get-Date).AddSeconds(-61)
        Test-BatteryChargeLimit (& $script:charging 81) 'LAB0001'
        Test-BatteryChargeLimit (& $script:charging 82) 'LAB0001'
        $script:Popups | Should -Be 1
    }
    It 'a cut-off that worked stays quiet; another charger later is noticed' {
        $script:Replies['charge'] = New-AdbReply $true 'OK:/sys/class/power_supply/battery/input_suspend' ''
        Test-BatteryChargeLimit (& $script:charging 80) 'LAB0001'
        Test-BatteryChargeLimit (& $script:resting 80) 'LAB0001'
        $script:ChargeCutTime = if ($script:ChargeCutTime) { (Get-Date).AddSeconds(-61) }
        Test-BatteryChargeLimit (& $script:resting 80) 'LAB0001'
        $script:Popups | Should -Be 0
        $before = $script:Calls.Count
        Test-BatteryChargeLimit (& $script:charging 81) 'LAB0001'
        $script:Calls.Count | Should -BeGreaterThan $before
    }
    It 'a cut-off interrupted by sleep or a restart of ADB is tried again' {
        foreach ($stop in { Resume-AfterSleep }, { Start-AdbRestartAsync }) {
            $script:ChargeLimitNotified = $true
            $script:AsyncCalls.Add(@{ Key = 'charge'; Kind = 'adb' })
            & $stop
            $script:ChargeLimitNotified | Should -BeFalse
        }
    }
    It 'a plug that was never reached leaves no note' {
        $script:AutoChargeCutoff = $false
        $script:Replies['plug'] = @{ Success = $false; Status = 401; Error = 'HTTP 401' }
        Test-BatteryChargeLimit (& $script:charging 80) 'LAB0001'
        $script:Popups | Should -Be 1
        $script:Recovery.Count | Should -Be 0
    }
    It 'a plug that cannot be reached any more: the note can be dropped and the limit turned off' {
        [void](Set-ChargeRecovery 'LAB0001' 'plug')
        $script:PlugOk = $false
        Set-ChargeLimit 0 $false | Should -BeFalse
        $script:Asked[-1] | Should -Match 'no answer'
        $script:Recovery.Count | Should -Be 1
        $script:Answer = 'forget'
        Set-ChargeLimit 0 $false | Should -BeTrue
        $script:Recovery.Count | Should -Be 0
        Read-ChargeRecovery
        $script:Recovery.Count | Should -Be 0
    }
    It 'the plug window opens although the plug is switched off' {
        function New-SmartPlugForm { throw 'opened' }
        [void](Set-ChargeRecovery 'LAB0001' 'plug')
        { Show-SmartPlugDialog } | Should -Throw 'opened'
    }
    It 'a damaged note can be dropped from the menu' {
        [IO.File]::WriteAllText($script:RecoveryFile, '{')
        Read-ChargeRecovery
        (Get-CommandState 'resume').Enabled | Should -BeTrue
        $script:Answer = 'forget'
        Resume-ChargingByUser
        $script:RecoveryBlocked | Should -BeFalse
        [IO.File]::Exists($script:RecoveryFile) | Should -BeFalse
        [IO.File]::ReadAllText("$($script:RecoveryFile).damaged") | Should -Be '{'
        Set-ChargeRecovery 'LAB0001' 'root' | Should -BeTrue
    }
    It 'the last message before closing does not send the user to the closing panel' {
        function Show-AppMessage($text) { $script:Asked += $text }
        [void](Set-ChargeRecovery 'LAB0001' 'plug')
        $script:PlugOk = $false
        Restore-ChargingAtExit
        $script:Asked[-1] | Should -Match 'Lab Phone'
        $script:Asked[-1].Contains((T 'RestorePending')) | Should -BeFalse
    }
}

Describe 'Phone, ADB and running work' {
    BeforeAll { . $script:FakeCalls }
    BeforeEach { Reset-TestState; Set-TestPhone 'LAB0002' }
    It '"Check now" starts again after ADB gave up' {
        $script:LastState = 'adb_hung'; $script:AdbProblem = 'gave_up'; $script:ProbeFailures = 5; $script:AdbRestarts = 3
        Request-StatusRefresh $true
        $script:StatusForce = $true
        Complete-DeviceProbe (New-AdbReply $false '' 'timeout' $true)
        (Get-CallKeys) | Should -Contain 'restart'
    }
    It 'another phone does not take over by itself' {
        Update-AdbStatus $false "LAB0001 device model:Other`nLAB0002 device model:Lab_Phone"
        $script:ActiveSerial | Should -Be 'LAB0002'
    }
    It 'the choice "automatically" picks the phone on the cable again' {
        Set-TestPhone '192.168.1.20:5555' 'Lab Phone' 'Wi-Fi'
        $list = "LAB0001 device model:Other`n192.168.1.20:5555 device model:Lab_Phone"
        Update-AdbStatus $false $list
        $script:ActiveSerial | Should -Be '192.168.1.20:5555'
        Select-PhoneByUser '' ''
        Update-AdbStatus $false $list
        $script:ActiveSerial | Should -Be 'LAB0001'
    }
    It 'the same phone on a cable replaces its Wi-Fi entry, but not during a job' {
        Set-TestPhone 'adb-LAB0001-a1b2._adb-tls-connect._tcp' 'Lab Phone' 'Wi-Fi'
        $list = "LAB0001 device model:Lab_Phone`nadb-LAB0001-a1b2._adb-tls-connect._tcp device model:Lab_Phone"
        $script:PendingDrops.Enqueue(@{ Files = @('a') })
        Update-AdbStatus $false $list
        $script:ActiveSerial | Should -Be 'adb-LAB0001-a1b2._adb-tls-connect._tcp'
        $script:PendingDrops.Clear()
        Update-AdbStatus $false $list
        $script:ActiveSerial | Should -Be 'LAB0001'
    }
    It 'one "offline" reading changes nothing in ADB, the second one does' {
        Update-AdbStatus $false "192.168.1.20:5555 offline model:Lab"
        @($script:Calls | Where-Object { $_.Key -like 'disconnect:*' }).Count | Should -Be 0
        Update-AdbStatus $false "192.168.1.20:5555 offline model:Lab"
        @($script:Calls | Where-Object { $_.Key -like 'disconnect:*' }).Count | Should -Be 1
    }
    It 'copying goes on while its own phone is connected and stops when it is gone' {
        function Start-AdbChainStep($task) { $script:Steps++ }
        foreach ($case in @{ Phones = @('LAB0001', 'LAB0002'); Steps = 1 }, @{ Phones = @('LAB0001'); Steps = 0 }) {
            $script:Steps = 0
            $script:BgTasks.Clear()
            $script:ActiveSerial = 'LAB0001'
            $script:ConnectedDevices = @($case.Phones | ForEach-Object { @{ Serial = $_; Model = 'x'; Type = 'USB' } })
            $done = [pscustomobject]@{ HasExited = $true; ExitCode = 0 } | Add-Member -PassThru ScriptMethod Dispose { }
            $script:BgTasks.Add(@{ Id = '1'; Kind = 'push'; ArgList = @('1', '2', '3'); Index = 0; Results = New-Object Collections.Generic.List[object]; Proc = $done; Cancelled = $false; LastActivity = Get-Date; Bytes = 0L
                Ctx = @{ Serial = 'LAB0002'; Generation = 0; Leafs = @('a', 'b', 'c'); Sources = @('a', 'b', 'c') } })
            $script:Generation = 3
            Update-BackgroundAdbTasks
            $script:Steps | Should -Be $case.Steps
        }
    }
    It 'a file that was copied completely is never removed after a stop' {
        $source = Join-Path ([string]$TestDrive) 'f2.bin'
        Set-Content $source 'x'
        Complete-AdbChain @{ Kind = 'push'; Cancelled = $true; ArgList = @('1', '2', '3'); Index = 2; Results = @(@{ ExitCode = 0; Text = '1 file pushed' }, @{ ExitCode = 0; Text = '1 file pushed' })
            Ctx = @{ Serial = 'LAB0002'; Leafs = @('f1.bin', 'f2.bin', 'f3.bin'); Sources = @($source, $source, $source) } }
        @($script:Calls | Where-Object { $_.Args -match 'rm -f' }).Count | Should -Be 0
        $script:Balloons[-1].Contains((T 'PushDoneBody' @(2, 3))) | Should -BeTrue
    }
    It 'a long copy that works is not stopped after 30 minutes; a silent one is' {
        foreach ($case in @{ Cpu = 5000; Killed = 0 }, @{ Cpu = 0; Killed = 1 }) {
            $script:Killed = 0
            $script:BgTasks.Clear()
            $proc = [pscustomobject]@{ HasExited = $false; TotalProcessorTime = [TimeSpan]::FromMilliseconds($case.Cpu) } | Add-Member -PassThru ScriptMethod Kill { $script:Killed++ }
            $script:BgTasks.Add(@{ Id = '1'; Kind = 'push'; ArgList = @('1'); Index = 0; Results = New-Object Collections.Generic.List[object]; Proc = $proc; Cancelled = $false; LastActivity = (Get-Date).AddMinutes(-31); Bytes = 0L; Ctx = @{ Serial = 'LAB0002' } })
            Update-BackgroundAdbTasks
            $script:Killed | Should -Be $case.Killed
        }
    }
    It '"exit when done" also waits for the pause before a recording is copied' {
        function Get-RecordingToStop { return @{ Proc = $null; Serial = 'LAB0002'; Remote = '/sdcard/Download/r.mp4'; Local = 'r.mp4'; Command = 'x' } }
        $script:ScreenRecProcess = 'running'
        $script:Replies["rec:/sdcard/Download/r.mp4"] = New-AdbReply $true '' ''
        Stop-ScreenRecord $true
        @(Get-CallKeys)[-1] | Should -BeLike 'rec:*:pull'
        @(Get-CallKeys) | Should -Not -Contain 'rec:/sdcard/Download/r.mp4'
    }
    It 'closing the waiting window with the X counts as "stopped", not as a missing answer' {
        function Show-AppDialog { return 'Cancel' }
        $script:notify = @{ ContextMenuStrip = $null }
        Wait-UiOperation ([Threading.Tasks.Task]::Delay(5000)) 60000 'test' | Should -BeFalse
        $script:UiCancelled | Should -BeTrue
    }
}

Describe 'Files, packages and logs' {
    BeforeAll { . $script:FakeCalls }
    BeforeEach { Reset-TestState; Set-TestPhone 'LAB0001' }
    It 'a package name that is not a name never reaches the phone' {
        (ConvertFrom-AaptBadging "package: name='com.example.app' versionCode='1'").Package | Should -Be 'com.example.app'
        foreach ($bad in 'a;echo b', 'a b', 'a|b', 'a$(b)', 'a`b', 'a&b') { (ConvertFrom-AaptBadging "package: name='$bad' versionCode='1'").Package | Should -BeNullOrEmpty }
    }
    It 'an OBB file with an unusual name is not taken from a package' {
        $path = Join-Path ([string]$TestDrive) 'lab.xapk'
        $zip = [IO.Compression.ZipFile]::Open($path, 'Create')
        foreach ($name in 'base.apk', 'Android/obb/com.example.app/main.1.com.example.app.obb', 'Android/obb/com.example.app/a$(b).obb') {
            $stream = $zip.CreateEntry($name).Open(); $stream.WriteByte(1); $stream.Dispose()
        }
        $zip.Dispose()
        $script:Unpacked = 0
        function Wait-UiOperation($operation) { $script:Unpacked++; return $operation.Wait(5000) }
        $content = Expand-ApkContainer $path
        try {
            @($content.Obbs).Count | Should -Be 1
            $content.Obbs[0].Name | Should -Be 'main.1.com.example.app.obb'
            [IO.FileInfo]::new($content.Apks[0]).Length | Should -Be 1
            $script:Unpacked | Should -Be 2 -Because 'a large package must not block the window'
        } finally { Remove-TempDirSafe $content.Dir }
    }
    It 'a kernel log that contains "not found" is saved; a refusal is not' {
        function Invoke-AdbUtf8 { return (New-AdbReply $true $script:Out $script:Err) }
        $script:Err = ''
        $script:Out = "[    0.000000] Booting Linux`n[    1.0] init: Permission denied`n" + ("[    2.0] firmware not found, using the default one`n" * 40)
        Read-DmesgText 'LAB0001' | Should -Be $script:Out
        $script:Out = 'dmesg: klogctl: Operation not permitted'
        Read-DmesgText 'LAB0001' | Should -BeNullOrEmpty
        $script:Out = ''; $script:Err = 'dmesg: klogctl: Operation not permitted'
        Read-DmesgText 'LAB0001' | Should -BeNullOrEmpty
    }
    It 'a screenshot that is not a picture is reported as a failure and removed' {
        $script:ResultsDir = [string](New-Item -ItemType Directory (Join-Path ([string]$TestDrive) ([guid]::NewGuid().ToString('N'))))
        function Save-PhoneScreen($serial, $file) { [IO.File]::WriteAllText($file, '[Warning] Multiple displays were found ' * 20); return $true }
        function Copy-ImageToClipboard { return $false }
        Take-Screenshot
        @($script:RecentJobs)[-1].State | Should -Be 'error'
        [IO.Directory]::GetFiles($script:ResultsDir).Count | Should -Be 0
    }
    It 'a results folder that is not available now stays chosen' {
        $script:ResultsDir = 'Q:\not connected'
        $ui = @{}
        $page = New-GeneralPage $ui
        try { $ui.Results.Text | Should -Be 'Q:\not connected' } finally { $page.Dispose() }
    }
    It 'the name of a file does not decide whether it was copied' {
        Test-AdbTransferOk @{ ExitCode = 0; Text = 'C:\x\404 not found.html: 1 file pushed, 0 skipped. 1.0 MB/s (10 bytes in 0.001s)' } | Should -BeTrue
        Test-AdbTransferOk @{ ExitCode = 0; Text = "x: 1 file pushed`nadb: error: failed to copy 'y'" } | Should -BeFalse
    }
    It 'two files with the same name do not replace each other on the phone, and the question names the risk' {
        function Start-AdbChain($kind, $argList, $ctx) { $script:Leafs = $ctx.Leafs; $script:PushArgs = $argList }
        $files = foreach ($dir in 'a','b','c') {
            $where = New-Item -ItemType Directory -Path (Join-Path $TestDrive $dir)
            $name = switch ($dir) { a {'photo.jpg'} b {'Photo.jpg'} c {'other.txt'} }
            $file = Join-Path $where.FullName $name
            [IO.File]::WriteAllText($file,'test')
            $file
        }
        Push-FilesToPhone $files
        $script:Leafs | Should -Be @('photo.jpg', 'Photo (2).jpg', 'other.txt')
        $script:PushArgs[2] | Should -Match 'Download/\.adb-monitor-[0-9a-f]{32}\.part'
        $script:PushArgs[3] | Should -Match 'Download/Photo \(2\)\.jpg'
        T 'ConfirmCopy' @(1, 'x') | Should -Match 'replaced'
    }
    It 'a recording that had to be cut short is not called fine' {
        $file = Join-Path ([string]$TestDrive) 'rec.mp4'
        [IO.File]::WriteAllBytes($file, (New-Object byte[] 4096))
        Complete-ScrcpyRecording @{ File = $file; Cancelled = $true; Killed = $true; ExitCode = -1; ErrText = ''; OutText = '' }
        @($script:RecentJobs)[-1].State | Should -Be 'warn'
    }
    It 'the note about a cut-off is moved to the new settings folder, not copied' {
        $old = [string](New-Item -ItemType Directory (Join-Path ([string]$TestDrive) 'program28'))
        $new = [string](New-Item -ItemType Directory (Join-Path ([string]$TestDrive) 'settings30'))
        Set-Content (Join-Path $old 'charging-recovery.json') '[{"Serial":"A","Kind":"root"}]'
        [void](Move-LegacySettings $old $new)
        Test-Path (Join-Path $new 'charging-recovery.json') | Should -BeTrue
        Test-Path (Join-Path $old 'charging-recovery.json') | Should -BeFalse -Because 'an old note would block the uninstaller for ever'
    }
}

#Requires -Version 5.1
BeforeAll {
    . (Join-Path $PSScriptRoot 'Source.ps1')
    $main = Join-Path $script:RepoRoot 'adb_monitor.ps1'
    $script:ast = [Management.Automation.Language.Parser]::ParseFile($main,[ref]$null,[ref]$null)
    function T($key) { $key }
    function Set-PhoneChargingState { @{Success=$script:restoreOk} }
    function Invoke-AdbUtf8 { $script:response }
    function Invoke-HttpAndWait { throw 'Unexpected network request' }
    $script:helper = $script:UpdateHelper
}
Describe 'Charging recovery' {
    BeforeEach {
        Reset-TestState
        $script:RecoveryFile = Join-Path $TestDrive 'state.json'
        $script:ActiveSerial = 'A'
        $script:PlugHost = 'plug.local'
        $script:PlugEntity = 'switch.demo'
        $script:PlugType = 'Shelly1'
    }
    It 'survives a restart and does not clear a failed restore' {
        Set-ChargeRecovery 'A' 'root' | Should -BeTrue
        Set-ChargeRecovery 'B' 'root' | Should -BeTrue
        Read-ChargeRecovery
        $script:Recovery.Count | Should -Be 2
        $script:restoreOk = $false
        Resume-TrackedCharging 'A' | Should -BeFalse
        $script:restoreOk = $true
        Resume-TrackedCharging 'B' | Should -BeFalse
        Resume-TrackedCharging 'A' | Should -BeTrue
        Read-ChargeRecovery
        $script:Recovery.Count | Should -Be 1
        $script:Recovery.ContainsKey('B') | Should -BeTrue
    }
    It 'rejects a second plug cutoff and a changed plug' {
        Set-ChargeRecovery 'A' 'plug' | Should -BeTrue
        Set-ChargeRecovery 'B' 'plug' | Should -BeFalse
        $script:PlugHost = 'other.local'
        Resume-TrackedCharging 'A' | Should -BeFalse
    }
    It 'fails closed for missing storage' {
        $script:RecoveryFile = Join-Path $TestDrive 'missing/state.json'
        Set-ChargeRecovery 'A' 'root' | Should -BeFalse
        $script:Recovery.Count | Should -Be 0
    }
    It 'does not overwrite damaged state' {
        [IO.File]::WriteAllText($script:RecoveryFile,'{')
        Read-ChargeRecovery
        Set-ChargeRecovery 'A' 'root' | Should -BeFalse
        [IO.File]::ReadAllText($script:RecoveryFile) | Should -Be '{'
    }
}
Describe 'Boundaries and operator intent' {
    It 'uses the current profile only when it is user 0 and the serial matches' {
        $script:ActiveSerial = 'X'
        $script:response = @{Success=$true;Output='10'}
        Test-ProfileTarget X | Should -BeFalse
        $script:response.Output = '0'
        Test-ProfileTarget Y | Should -BeFalse
        Test-ProfileTarget X | Should -BeTrue
    }
    It 'does not import a permission from the work profile' {
        $text = "User 10:`n  runtime permissions:`n    com.app.MIC: granted=true`nUser 0:`n  runtime permissions:`n    com.app.MIC: granted=false"
        (ConvertFrom-RuntimePermissions $text).Granted | Should -BeFalse
    }
    It 'validates the pairing endpoint' {
        Test-PairAddress '192.168.0.2:35555' | Should -BeTrue
        foreach ($bad in '1.2.3.4:0','1.2.3.4:65536','300.0.0.0:1234','xyz') { Test-PairAddress $bad | Should -BeFalse }
    }
    It 'does not reuse a token for a changed origin' {
        $script:PlugType = 'HomeAssistant'
        $script:PlugHost = 'https://test.local:1234'
        $script:PlugOrigin = 'https://test.local:5678'
        (Invoke-SmartPlug $true).Ok | Should -BeFalse
    }
    It 'exports a diagnostics allowlist' {
        $script:ConnectedDevices=@(@{Serial='private123';Model='Phone';Type='USB'})
        $script:AdbPath='C:\private123\adb.exe'
        $script:PlugTokenEnc='private123'
        $script:ChargeCutoffHook='private123'
        $report=Get-ShareableDiagnostics
        $report | Should -Not -Match 'private123|Phone|\\'
        $report | Should -Match 'Device 1 \(USB\)'
    }
    It 'keeps separate drops with their original generation' {
        $script:PendingDrops=[Collections.Queue]::new()
        $script:ActiveSerial='A'
        $script:Generation=8
        Add-FileBatch @('a.txt','b.apk')
        $script:ActiveSerial='B'
        $script:Generation++
        Add-FileBatch @('c.txt')
        $script:PendingDrops.Count | Should -Be 2
        $first=$script:PendingDrops.Dequeue()
        $first.Serial | Should -Be 'A'
        $first.Generation | Should -Be 8
        $first.Files.Count | Should -Be 2
    }
    It 'rejects missing exit status, timeouts and denials' {
        Test-AdbTransferOk @{Text='1 file pushed'} | Should -BeFalse
        Test-AdbSuccess @{Success=$true;Output='Permission denied'} | Should -BeFalse
        Test-AdbSuccess @{Success=$false;TimedOut=$true} | Should -BeFalse
        Test-AdbSuccess @{Success=$true;Output='OK'} | Should -BeTrue
    }
    It 'records a bounded history without command payloads' {
        $script:RecentJobs = [Collections.Queue]::new()
        1..25 | ForEach-Object {
            Complete-AdbChain @{Kind='test';Results=@(@{ExitCode=0});Ctx=@{Serial="D$_"};ArgList=@('private123')}
        }
        $script:RecentJobs.Count | Should -Be 20
        ($script:RecentJobs | ConvertTo-Json -Depth 4) | Should -Not -Match 'private123'
        @($script:RecentJobs)[0].Text | Should -Match 'test'
    }
    It 'rejects two flattened archive entries with the same destination' {
        $archive=Join-Path $TestDrive 'example.xapk'
        $zip=[IO.Compression.ZipFile]::Open($archive,'Create')
        try {
            [void]$zip.CreateEntry('part/base.apk')
            [void]$zip.CreateEntry('part_base.apk')
        } finally { $zip.Dispose() }
        { Expand-ApkContainer $archive } | Should -Throw '*ArchiveLimit*'
    }
}
Describe 'Update validation' {
    It 'validates version, syntax and the startup handshake' {
        $version=[regex]::Match($ast.Extent.Text,'\$script:AppVersion\s*=\s*"([^"]+)"').Groups[1].Value
        Test-UpdateScript $main $version | Should -BeTrue
        Test-UpdateScript $main '0.0.0' | Should -BeFalse
        $bad=Join-Path $TestDrive 'invalid.ps1'
        Set-Content $bad 'param($UpdateReady) {'
        Test-UpdateScript $bad $version | Should -BeFalse
    }
    It 'requires a named entry in a shared checksum file' {
        Get-Sha256FromChecksumText ('a'*64) 'foo.zip' $false | Should -BeNullOrEmpty
    }
    It 'parses the detached updater independently' {
        $helper | Should -Not -BeNullOrEmpty
        { [scriptblock]::Create($helper) } | Should -Not -Throw
    }
    It 'rolls back all staged files when a new instance exits immediately' {
        $dir=New-Item -ItemType Directory -Path (Join-Path $TestDrive 'update test')
        $staging=New-Item -ItemType Directory -Path (Join-Path $dir 'staging')
        $old=Join-Path $dir 'adb_monitor.ps1'
        Set-Content $old '# original'
        Set-Content (Join-Path $staging 'adb_monitor.ps1') 'param($UpdateReady) exit 1'
        Set-Content (Join-Path $staging 'README_EN.txt') 'new'
        $planFile=Join-Path $dir 'plan.json'
        @{StageDir=$staging.FullName;TargetDir=$dir.FullName;TargetScript=$old;ParentPid=2147483647;
          WaitMs=1000;NewVer='9.9.9';LogFile=(Join-Path $dir 'log.txt');StillRunning='still running';
          CleanupDir=$dir.FullName;FailBody='{0}';FailTitle='test'} | ConvertTo-Json | Set-Content $planFile
        # Run the actual transaction, replacing only the final UI and fallback launch.
        $helper | Should -Match ([regex]::Escape('if ($restored -and -not $oldRunning) { Start-Process'))
        $testHelper=$helper.Replace('if ($restored -and -not $oldRunning) { Start-Process','if ($false) { Start-Process')
        $testHelper=$testHelper -replace '(?m)^ +\[void\]\[Windows.Forms.MessageBox\]::Show.*$','    return $why'
        $why=& ([scriptblock]::Create($testHelper)) $planFile
        $why | Should -Match 'No startup confirmation'
        Get-Content $old | Should -Be '# original'
        Test-Path (Join-Path $dir 'README_EN.txt') | Should -BeFalse
    }
    It 'TECH-017 changes nothing and says why when the old copy is still running' {
        $dir=New-Item -ItemType Directory -Path (Join-Path $TestDrive 'still running')
        $staging=New-Item -ItemType Directory -Path (Join-Path $dir 'staging')
        $old=Join-Path $dir 'adb_monitor.ps1'
        Set-Content $old '# original'
        Set-Content (Join-Path $staging 'adb_monitor.ps1') '# new'
        $planFile=Join-Path $dir 'plan.json'
        $log=Join-Path $dir 'log.txt'
        # The "old copy" is this test process: it cannot end while the helper waits.
        @{StageDir=$staging.FullName;TargetDir=$dir.FullName;TargetScript=$old;ParentPid=$PID;
          WaitMs=500;NewVer='9.9.9';LogFile=$log;StillRunning='The old copy is still running';
          CleanupDir=$dir.FullName;FailBody='{0}';FailTitle='test'} | ConvertTo-Json | Set-Content $planFile
        $testHelper=$helper.Replace('{ Start-Process -FilePath $psExe -ArgumentList $launch','{ throw "A second copy must not start"; Start-Process -FilePath $psExe -ArgumentList $launch')
        $testHelper=$testHelper -replace '(?m)^ +\[void\]\[Windows.Forms.MessageBox\]::Show.*$','    return $why'
        $why=& ([scriptblock]::Create($testHelper)) $planFile
        $why | Should -Match 'The old copy is still running'
        Get-Content $old | Should -Be '# original'
        Get-Content $log | Should -Match '9\.9\.9 not applied'
    }
}

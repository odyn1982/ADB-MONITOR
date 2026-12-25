#Requires -Version 5.1
# Jobs, scrcpy, installing, updates and reports. Every test names the audit finding it guards.
BeforeAll {
    . (Join-Path $PSScriptRoot 'Source.ps1')
    $script:cmd = Join-Path $env:SystemRoot 'System32\cmd.exe'
    function Wait-ToolRuns([int]$seconds = 15) {
        $watch = [Diagnostics.Stopwatch]::StartNew()
        while ($script:ToolRuns.Count -and $watch.Elapsed.TotalSeconds -lt $seconds) { Start-Sleep -Milliseconds 100; Update-ToolRuns }
        $script:ToolRuns.Count | Should -Be 0
    }
}

Describe 'scrcpy that fails says why (PRODUCT-003)' {
    BeforeEach { Reset-TestState; Set-TestPhone 'LAB0001' }
    It 'a mirror window that never opened is reported with the reason' {
        [void](Start-ToolRun 'mirror' $script:cmd '/c echo ERROR: Could not open video encoder 1>&2 & exit 1' @{ HasWindow = $true })
        Wait-ToolRuns
        $script:Balloons.Count | Should -Be 1
        $script:Balloons[0] | Should -Match 'Could not open video encoder'
        $script:Balloons[0].Contains((T 'ScrcpyHintEncoder')) | Should -BeTrue
        $script:RecentJobs.Count | Should -Be 1
    }
    It 'closing the mirror window normally is no error' {
        [void](Start-ToolRun 'mirror' $script:cmd '/c exit 0' @{ HasWindow = $true })
        Wait-ToolRuns
        $script:Balloons.Count | Should -Be 0
    }
    It 'an empty recording is not announced as saved' {
        $file = Join-Path ([string]$TestDrive) 'rec.mp4'
        Set-Content $file 'x'
        [void](Start-ToolRun 'scrcpyrec' $script:cmd '/c exit 1' @{ File = $file; Name = 'rec.mp4' })
        Wait-ToolRuns
        $script:Balloons[-1] | Should -Not -Match ([regex]::Escape((T 'RecSavedTitle')))
        Test-Path $file | Should -BeFalse
    }
    It 'a recording interrupted by unplugging is kept and the reason is added' {
        $run = @{ Cancelled = $false; ExitCode = 2; Started = (Get-Date).AddMinutes(-1); ErrText = ''; OutText = ''; File = (Join-Path ([string]$TestDrive) 'long.mkv') }
        [IO.File]::WriteAllBytes($run.File, (New-Object byte[] 5000))
        Complete-ScrcpyRecording $run
        $script:Balloons[-1].Contains((T 'ScrcpyLost')) | Should -BeTrue
        Test-Path $run.File | Should -BeTrue
    }
}

Describe 'Stopping work and closing the program (PRODUCT-002)' {
    BeforeEach { Reset-TestState; Set-TestPhone 'LAB0001' }
    It 'a stopped conversion ends the program and leaves no half-written file' {
        $file = Join-Path ([string]$TestDrive) 'half.mp4'
        [IO.File]::WriteAllBytes($file, (New-Object byte[] 5000))
        $run = Start-ToolRun 'convert' $script:cmd '/c ping -n 60 127.0.0.1 >nul' @{ File = $file; Name = 'half.mp4' }
        $processId = $run.Proc.Id
        $job = Get-RunningJobs | Where-Object { $_.Kind -eq 'convert' }
        $job.CanCancel | Should -BeTrue
        Stop-RunningJob $job.Id | Should -BeTrue
        Wait-ToolRuns
        Get-Process -Id $processId -ErrorAction SilentlyContinue | Should -BeNullOrEmpty
        Test-Path $file | Should -BeFalse
        @($script:RecentJobs)[-1].State | Should -Be 'stopped'
    }
    It 'closing with running work offers wait, stop and back; an update of the phone cannot be cut off' {
        function Show-ChoiceDialog($title, $body, $choices, $cancelId) { $script:offered = @($choices | ForEach-Object { $_.Id }); return 'back' }
        function Close-AppCleanly { throw 'must not close' }
        $script:BgTasks.Add(@{ Id = '1'; Kind = 'push'; ArgList = @('x'); Index = 0; Ctx = @{ Leafs = @('a.txt') }; Created = Get-Date })
        Request-AppExit
        $script:offered | Should -Be @('wait', 'stop', 'back')
        $script:BgTasks.Clear()
        $script:BgTasks.Add(@{ Id = '2'; Kind = 'sideload'; ArgList = @('x'); Index = 0; Ctx = @{ Name = 'ota.zip' }; Created = Get-Date })
        Request-AppExit
        $script:offered | Should -Be @('wait', 'back')
    }
    It '"wait" closes the program after the last job' {
        function Show-ChoiceDialog { return 'wait' }
        function Close-AppCleanly { $script:closed = $true }
        $script:closed = $false
        $script:BgTasks.Add(@{ Id = '1'; Kind = 'push'; ArgList = @('x'); Index = 0; Ctx = @{ Leafs = @('a.txt') }; Created = Get-Date })
        Request-AppExit
        Test-CloseWhenDone
        $script:closed | Should -BeFalse
        $script:BgTasks.Clear()
        Test-CloseWhenDone
        $script:closed | Should -BeTrue
    }
    It 'without work the program closes at once' {
        function Show-ChoiceDialog { throw 'no question expected' }
        function Close-AppCleanly { $script:closed = $true }
        $script:closed = $false
        Request-AppExit
        $script:closed | Should -BeTrue
    }
    It 'a cancelled copy removes only the unfinished file on the phone' {
        . $script:FakeCalls
        $source = Join-Path ([string]$TestDrive) 'b.bin'
        Set-Content $source 'x'
        Complete-AdbChain @{ Kind = 'push'; Cancelled = $true; ArgList = @('1', '2', '3'); Index = 2; Results = @(@{ ExitCode = 0; Text = '1 file pushed' }, @{ ExitCode = -1; Text = '' })
            Ctx = @{ Serial = 'LAB0001'; Leafs = @('a.bin', 'b.bin', 'c.bin'); Sources = @($source, $source, $source) } }
        $removed = @($script:Calls | Where-Object { $_.Args -match 'rm -f' })
        $removed.Count | Should -Be 1
        $removed[0].Args | Should -Match "Download/b\.bin'"
    }
}

Describe 'Actions on apps tell the truth (PRODUCT-004)' {
    BeforeAll {
        function Confirm-SafeAction { $script:asked++; return $script:agree }
        function Show-AppMessage($message) { $script:message = $message }
        function Test-ProfileTarget { return $true }
        function Get-ForegroundPackage { return $script:foreground }
        function Invoke-AdbUtf8([string]$arguments) { $script:sent += $arguments; return $script:reply }
    }
    BeforeEach { Reset-TestState; Set-TestPhone 'LAB0001'; $script:asked = 0; $script:agree = $true; $script:sent = @(); $script:message = ''; $script:foreground = 'org.example.app' }
    It 'a refused command is reported as refused' {
        $script:reply = New-AdbReply $true 'java.lang.SecurityException: not allowed' ''
        Stop-ForegroundApp | Should -BeFalse
        $script:Balloons[-1].Contains((T 'AppDoneStop' @('org.example.app'))) | Should -BeFalse
        @($script:RecentJobs)[-1].State | Should -Be 'warn'
    }
    It 'a system part is never stopped, not even after "Yes"' {
        $script:foreground = 'com.android.systemui'
        Stop-ForegroundApp | Should -BeFalse
        $script:sent.Count | Should -Be 0
        $script:message | Should -Match 'com.android.systemui'
    }
    It '"No" sends nothing' {
        $script:agree = $false
        Stop-ForegroundApp | Should -BeFalse
        $script:sent.Count | Should -Be 0
        $script:asked | Should -Be 1
    }
    It 'success is announced only after the phone confirmed it' {
        $script:reply = New-AdbReply $true 'Success' ''
        Invoke-AppAction 'LAB0001' 'org.example.app' 'uninstall' | Should -BeTrue
        $script:reply = New-AdbReply $true 'Failure [DELETE_FAILED_INTERNAL_ERROR]' ''
        Invoke-AppAction 'LAB0001' 'org.example.app' 'uninstall' | Should -BeFalse
    }
    It 'the default answer to a risky question is "No"' {
        $text = [IO.File]::ReadAllText((Join-Path $script:RepoRoot 'src\04-Theme.ps1'))
        $text | Should -Match "'YesNo', 'Warning', 'Button2'"
        foreach ($file in [IO.Directory]::GetFiles((Join-Path $script:RepoRoot 'src'), '*.ps1')) {
            if ($file -notlike '*04-Theme.ps1') { [IO.File]::ReadAllText($file) | Should -Not -Match 'YesNo' -Because $file }
        }
    }
}

Describe 'Installing an APK' {
    BeforeEach { Reset-TestState }
    It 'an app for another processor or a newer Android is blocked before sending' {
        $here = ConvertFrom-InstalledApp "ABI=arm64-v8a,armeabi-v7a"
        $kinds = { param($info, $sdk) @(Get-ApkVerdict $info $sdk $here | ForEach-Object { $_.Kind }) }
        (& $kinds @{ MinSdk = '26'; Abis = 'x86_64' } 34) | Should -Contain 'Danger'
        (& $kinds @{ MinSdk = '35'; Abis = '' } 34) | Should -Contain 'Danger'
        (& $kinds @{ MinSdk = '26'; Abis = 'arm64-v8a' } 34) | Should -Not -Contain 'Danger'
    }
    It 'compares with the version on the phone' {
        $here = ConvertFrom-InstalledApp "ABI=arm64-v8a`n    versionCode=50 minSdk=26`n    versionName=5.0"
        (Get-ApkVerdict @{ MinSdk = '26'; VersionCode = '40'; VersionName = '4.0' } 34 $here)[1].Text | Should -Be (T 'ApkOlder' @('5.0', '4.0'))
        (Get-ApkVerdict @{ MinSdk = '26'; VersionCode = '60'; VersionName = '6.0' } 34 $here)[1].Text | Should -Be (T 'ApkUpdate' @('5.0', '6.0'))
    }
}

Describe 'Updates (PRODUCT-008, TECH-018)' {
    BeforeAll {
        . $script:FakeCalls
        function Show-UpdateDialog { $script:dialogs++ }
        function Show-UpdateCheckError { $script:dialogs++ }
        function Show-AppMessage { $script:dialogs++ }
        function Confirm-SafeAction { $script:asked++; return $script:agree }
        $script:json = { param($tag) '{"tag_name":"' + $tag + '","html_url":"https://github.com/a/b/releases/tag/x","body":"notes","assets":[{"name":"ADB_Monitor_x_Installer.zip","browser_download_url":"https://github.com/a/b/x.zip"}]}' }
    }
    BeforeEach { Reset-TestState; $script:dialogs = 0; $script:asked = 0; $script:AppStarted = (Get-Date).AddHours(-1) }
    It 'without consent the program does not contact GitHub (<Mode>)' -TestCases @(@{ Mode = 'ask' }, @{ Mode = 'off' }) {
        param($Mode)
        $script:UpdateCheckMode = $Mode
        Invoke-ScheduledUpdateCheck
        $script:Calls.Count | Should -Be 0
    }
    It 'with consent it asks once a week' {
        $script:UpdateCheckMode = 'weekly'
        Invoke-ScheduledUpdateCheck
        Invoke-ScheduledUpdateCheck
        $script:Calls.Count | Should -Be 1
        $script:LastUpdateCheck = (Get-Date).AddDays(-8)
        Invoke-ScheduledUpdateCheck
        $script:Calls.Count | Should -Be 2
    }
    It 'no network: no message and a new try the next day' {
        $script:UpdateCheckMode = 'weekly'
        $script:Replies['update'] = @{ Success = $false; Status = 0; Text = ''; Error = 'no network' }
        Invoke-ScheduledUpdateCheck
        $script:dialogs | Should -Be 0
        $script:Balloons.Count | Should -Be 0
        ((Get-Date) - $script:LastUpdateCheck).TotalDays | Should -BeGreaterThan 5.9
    }
    It 'a newer version gives one notification and no window; the same version gives nothing' {
        $script:UpdateCheckMode = 'weekly'
        $script:Replies['update'] = @{ Success = $true; Status = 200; Text = (& $script:json 'v99.0.0') }
        Invoke-ScheduledUpdateCheck
        $script:Balloons.Count | Should -Be 1
        $script:Balloons[0] | Should -Match '99\.0\.0'
        $script:Replies['update'].Text = (& $script:json "v$($script:AppVersion)")
        $script:LastUpdateCheck = [DateTime]::MinValue
        Invoke-ScheduledUpdateCheck
        $script:Balloons.Count | Should -Be 1
        $script:dialogs | Should -Be 0
    }
    It 'a check started by the user always answers' {
        $script:Replies['update'] = @{ Success = $false; Status = 404; Text = ''; Error = 'HTTP 404' }
        Check-GitHubUpdates
        $script:dialogs | Should -Be 1
    }
    It 'another repository needs a deliberate "Yes"' {
        function Show-CommandInputDialog { return 'someone/else' }
        $script:agree = $false
        Edit-GitHubRepo | Should -BeFalse
        $script:asked | Should -Be 1
        $script:GitHubRepo | Should -Be $script:DefaultGitHubRepo
        $script:agree = $true
        Edit-GitHubRepo | Should -BeTrue
        $script:GitHubRepo | Should -Be 'someone/else'
    }
    It 'a truncated or wrong safety list is refused' {
        $good = @{}
        1..1200 | ForEach-Object { $good["com.lab.app$_"] = @{ Removal = 'Recommended' } }
        Test-UadList $good | Should -BeTrue
        $good['com.android.systemui'] = @{ Removal = 'Recommended' }
        Test-UadList $good | Should -BeFalse
        Test-UadList @{ 'com.lab.a' = @{ Removal = 'Recommended' } } | Should -BeFalse
    }
}

Describe 'Report for a bug (PRODUCT-007)' {
    BeforeEach { Reset-TestState }
    It 'tells a missing adb.exe from a timeout and carries no private data' {
        $script:ConnectedDevices = @(@{ Serial = '192.168.77.5:5555'; Model = 'Private Name'; Type = 'Wi-Fi' })
        $script:ActiveSerial = '192.168.77.5:5555'
        $script:PlugHost = 'plug.private.local'
        $script:AdbPath = "C:\Users\$env:USERNAME\adb.exe"
        $script:LastProbeResult = 'missing'
        Add-RecentError 'Device list' ([IO.FileNotFoundException]::new("C:\Users\$env:USERNAME\adb.exe")) 12
        Add-RecentError 'C:\Users\someone\file' $null 0
        $report = Get-ShareableDiagnostics
        $report | Should -Match 'LastRead=missing'
        $report | Should -Match 'Device list: FileNotFoundException line 12'
        $report | Should -Match 'AdbState='
        $script:LastProbeResult = 'timeout'
        Get-ShareableDiagnostics | Should -Match 'LastRead=timeout'
        $report | Should -Not -Match '192\.168|Private|plug\.private|C:\\'
        if ($env:USERNAME.Length -gt 4) { $report | Should -Not -Match ([regex]::Escape($env:USERNAME)) }
    }
}

Describe 'Crash watcher' {
    BeforeEach { Reset-TestState }
    It 'reads letters cut between two reads correctly' {
        $script:CrashOut = Join-Path ([string]$TestDrive) 'crash.out'
        $script:CrashErr = $null
        $script:CrashOffset = 0
        $script:CrashBuffer = ''
        $script:CrashDecoder = [Text.Encoding]::UTF8.GetDecoder()
        $bytes = [Text.Encoding]::UTF8.GetBytes("za$([char]0x017C)")
        [IO.File]::WriteAllBytes($script:CrashOut, [byte[]]$bytes[0..2])
        Read-CrashOutput 3
        [IO.File]::WriteAllBytes($script:CrashOut, $bytes)
        Read-CrashOutput 4
        $script:CrashBuffer | Should -Be "za$([char]0x017C)"
    }
    It 'starts the temporary file anew before it grows without end' {
        $script:CrashOffset = 33MB
        Test-CrashFileFull 33MB | Should -BeTrue
        $script:CrashOffset = 0
        Test-CrashFileFull 33MB | Should -BeFalse
        Test-CrashFileFull 65MB | Should -BeTrue
    }
}

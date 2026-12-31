#Requires -Version 5.1
# Installer and uninstaller. Their functions work on temporary folders: nothing on this computer is changed.
BeforeAll {
    $script:RepoRoot = Split-Path -Parent $PSScriptRoot
    function Get-BatPart([string]$name, [string[]]$functions) {
        # The text of the chosen functions and, for the installer, its texts in both languages
        $text = [IO.File]::ReadAllText((Join-Path $script:RepoRoot $name), [Text.Encoding]::UTF8)
        $text = $text.Substring($text.LastIndexOf('###PS_START###') + 14)
        $ast = [Management.Automation.Language.Parser]::ParseInput($text, [ref]$null, [ref]$null)
        $found = @($ast.FindAll({ param($n) $n -is [Management.Automation.Language.FunctionDefinitionAst] -and $functions -contains $n.Name }, $false))
        $found.Count | Should -Be $functions.Count
        $parts = @($found | ForEach-Object { $_.Extent.Text })
        foreach ($name in '$script:S', '$script:SettingsFiles') {
            $assign = $ast.Find({ param($n) $n -is [Management.Automation.Language.AssignmentStatementAst] -and $n.Left.Extent.Text -eq $name }, $true)
            if ($assign) { $parts += $assign.Extent.Text }
        }
        return ($parts -join "`n")
    }
    $script:Lang = 'EN'
    . ([scriptblock]::Create((Get-BatPart 'Install_ADB_Monitor.bat' @('L', 'Assert-ToolsIdle', 'Stop-OwnAdb', 'Get-SettingsDir', 'Merge-RecoveryNotes', 'Backup-InstallFile', 'Undo-InstallFiles', 'Test-InstallPayload', 'Save-InstallerSettings', 'Get-InitialShortcuts', 'Save-ToolPathFile', 'Get-SavedToolPath'))))
    . ([scriptblock]::Create((Get-BatPart 'Uninstall_ADB_Monitor.bat' @('Remove-OwnFiles', 'Remove-EmptyFolder', 'Remove-Shortcuts', 'Select-UninstallDir'))))
    function New-LabFolder { (New-Item -ItemType Directory -Path (Join-Path ([string]$TestDrive) ([guid]::NewGuid().ToString('N')))).FullName }
    function Set-LabFile([string]$path, [string]$text = 'x') { [void][IO.Directory]::CreateDirectory((Split-Path -Parent $path)); [IO.File]::WriteAllText($path, $text) }
}

Describe 'Settings folder and update from 2.8.0 (TECH-016)' {
    It 'an installed copy keeps settings in the user profile, a portable copy next to itself' {
        Get-SettingsDir 'E:\ADB' $true | Should -Be 'E:\ADB'
        Get-SettingsDir 'C:\x\ADBMonitor' $false | Should -Be (Join-Path $env:LOCALAPPDATA 'ADB Monitor')
    }
    It 'an update brings the old settings along and changes only the language' {
        $program = New-LabFolder
        $settings = Join-Path (New-LabFolder) 'ADB Monitor'
        [IO.File]::WriteAllLines((Join-Path $program 'adb_monitor_config.txt'), [string[]]@('Language=PL', 'ChargeLimit=85', 'PlugHost=http://192.168.1.50', 'ShizukuCommand=sh a=b'))
        Set-LabFile (Join-Path $program 'scrcpy_path.txt') 'tools\scrcpy\scrcpy.exe'
        Save-InstallerSettings $program $settings 'EN'
        $lines = [IO.File]::ReadAllLines((Join-Path $settings 'adb_monitor_config.txt'))
        $lines | Should -Contain 'ChargeLimit=85'
        $lines | Should -Contain 'ShizukuCommand=sh a=b'
        $lines | Should -Contain 'Language=EN'
        # Without this entry the program knows the settings come from an older version.
        ($lines -match '^ConfigVersion|^FirstRun') | Should -BeNullOrEmpty
        Get-Content (Join-Path $settings 'scrcpy_path.txt') | Should -Be 'tools\scrcpy\scrcpy.exe'
        [IO.File]::Exists((Join-Path $program 'adb_monitor_config.txt')) | Should -BeTrue
    }
    It 'the note about a cut-off is moved: a copy left behind would block the uninstaller for ever' {
        $program = New-LabFolder
        $settings = New-LabFolder
        Set-LabFile (Join-Path $program 'charging-recovery.json') '[{"Serial":"A","Kind":"root"}]'
        Save-InstallerSettings $program $settings 'PL'
        [IO.File]::Exists((Join-Path $settings 'charging-recovery.json')) | Should -BeTrue
        [IO.File]::Exists((Join-Path $program 'charging-recovery.json')) | Should -BeFalse
    }
    It 'an update keeps the tools chosen by the user' {
        $program = New-LabFolder
        $settings = New-LabFolder
        $own = Join-Path (New-LabFolder) 'my-adb.exe'
        foreach ($f in $own, (Join-Path $program 'tools\scrcpy\scrcpy.exe')) { Set-LabFile $f }
        Set-LabFile (Join-Path $settings 'adb_path.txt') $own
        Set-LabFile (Join-Path $program 'scrcpy_path.txt') 'tools\scrcpy\scrcpy.exe'
        Set-LabFile (Join-Path $settings 'ffmpeg_path.txt') 'C:\gone\ffmpeg.exe'
        Get-SavedToolPath $program $settings 'adb_path.txt' | Should -Be $own
        Get-SavedToolPath $program $settings 'scrcpy_path.txt' | Should -Be (Join-Path $program 'tools\scrcpy\scrcpy.exe')
        Get-SavedToolPath $program $settings 'ffmpeg_path.txt' | Should -BeNullOrEmpty
        Get-SavedToolPath $program $settings 'aapt2_path.txt' | Should -BeNullOrEmpty
    }
    It 'newer settings in the profile win over old ones left in the program folder' {
        $program = New-LabFolder
        $settings = New-LabFolder
        Set-LabFile (Join-Path $program 'adb_monitor_config.txt') "Language=PL`r`nChargeLimit=80"
        Set-LabFile (Join-Path $settings 'adb_monitor_config.txt') "ConfigVersion=3`r`nLanguage=PL`r`nChargeLimit=0"
        Save-InstallerSettings $program $settings 'PL'
        Get-Content (Join-Path $settings 'adb_monitor_config.txt') | Should -Be @('ConfigVersion=3', 'Language=PL', 'ChargeLimit=0')
    }
    It 'a new installation is marked as the first start' {
        $settings = New-LabFolder
        Save-InstallerSettings (New-LabFolder) $settings 'PL'
        Get-Content (Join-Path $settings 'adb_monitor_config.txt') | Should -Be @('ConfigVersion=3', 'FirstRun=1', 'Language=PL')
    }
    It 'the program reads the mark once and does not write it again' {
        . (Join-Path $PSScriptRoot 'Source.ps1')
        Reset-TestState
        [IO.File]::WriteAllText($script:MonitorConfigFile, "ConfigVersion=3`r`nFirstRun=1`r`nLanguage=EN`r`n")
        Load-MonitorConfig
        $script:FirstRun | Should -BeTrue
        $script:Lang | Should -Be 'EN'
        $script:ShowAdvanced | Should -BeFalse
        Get-ConfigText | Should -Not -Match 'FirstRun'
    }
    It 'tool paths inside the program folder are stored without the drive' {
        $program = New-LabFolder
        $settings = New-LabFolder
        Save-ToolPathFile $program $settings 'adb_path.txt' (Join-Path $program 'tools\adb\adb.exe')
        Get-Content (Join-Path $settings 'adb_path.txt') | Should -Be 'tools\adb\adb.exe'
    }
}

Describe 'Shortcuts (UX-010, TECH-014)' {
    BeforeEach {
        $base = New-LabFolder
        $desktop = Join-Path $base 'Desktop'; $startup = Join-Path $base 'Startup'; $programs = Join-Path $base 'Programs'
        foreach ($d in $desktop, $startup, $programs) { [void][IO.Directory]::CreateDirectory($d) }
    }
    It 'an update does not bring back a shortcut the user removed' {
        Set-LabFile (Join-Path $desktop 'ADB Monitor.lnk')
        $paths = @{ Desktop = (Join-Path $desktop 'ADB Monitor.lnk'); Autostart = (Join-Path $startup 'ADB Monitor.lnk'); StartMenu = (Join-Path $programs 'ADB Monitor\ADB Monitor.lnk') }
        $update = Get-InitialShortcuts $true $paths
        $update.Desktop | Should -BeTrue
        $update.Autostart | Should -BeFalse
        $update.StartMenu | Should -BeFalse
        @((Get-InitialShortcuts $false $paths).Values | Where-Object { -not $_ }).Count | Should -Be 0
    }
    It 'the uninstaller removes the shortcuts of both languages and their folder' {
        foreach ($name in 'ADB Monitor', 'Odinstaluj ADB Monitor', 'Uninstall ADB Monitor') { Set-LabFile (Join-Path $programs "ADB Monitor\$name.lnk") }
        Set-LabFile (Join-Path $desktop 'ADB Monitor.lnk')
        Set-LabFile (Join-Path $startup 'ADB Monitor.lnk')
        Remove-Shortcuts $desktop $startup $programs
        [IO.Directory]::Exists((Join-Path $programs 'ADB Monitor')) | Should -BeFalse
        [IO.Directory]::GetFiles($base, '*', 'AllDirectories').Count | Should -Be 0
    }
    It 'a file that is not ours stays' {
        Set-LabFile (Join-Path $programs 'ADB Monitor\ADB Monitor.lnk')
        Set-LabFile (Join-Path $programs 'ADB Monitor\My notes.lnk')
        Remove-Shortcuts $desktop $startup $programs
        [IO.Directory]::GetFiles((Join-Path $programs 'ADB Monitor')) | Should -Be (Join-Path $programs 'ADB Monitor\My notes.lnk')
    }
    It 'the uninstaller names are the ones the installer creates' {
        $removed = (Get-Command Remove-Shortcuts).Definition
        foreach ($l in 'PL', 'EN') { $removed.Contains("$($script:S[$l]['UninstallLabel']).lnk") | Should -BeTrue }
    }
    It 'every file the program keeps in its data folder is known to the uninstaller' {
        $text = [IO.File]::ReadAllText((Join-Path $script:RepoRoot 'Uninstall_ADB_Monitor.bat'))
        $state = [IO.File]::ReadAllText((Join-Path $script:RepoRoot 'src\01-State.ps1'))
        $source = [IO.File]::ReadAllText((Join-Path $script:RepoRoot 'adb_monitor.ps1'))
        $quoted = '[''"]([\w-]+\.[\w.]+)[''"]'
        $names = @([regex]::Matches($state, 'Join-Path \$dir ' + $quoted) + [regex]::Matches($source, 'Join-Path \$script:AppDataDir ' + $quoted) | ForEach-Object { $_.Groups[1].Value } | Sort-Object -Unique)
        $names.Count | Should -BeGreaterThan 8
        foreach ($name in $names) { $text.Contains("""$name""") | Should -BeTrue -Because $name }
    }
}

Describe 'What the uninstaller works on' {
    BeforeEach {
        $installed = New-LabFolder
        $other = New-LabFolder
        foreach ($d in $installed, $other) { Set-LabFile (Join-Path $d 'adb_monitor.ps1') }
    }
    It 'started from the unpacked download it takes the installed copy' {
        Set-LabFile (Join-Path $other 'Install_ADB_Monitor.bat')
        $pick = Select-UninstallDir $other $installed 'C:\nowhere'
        $pick.Dir | Should -Be $installed
        $pick.IsInstalled | Should -BeTrue
    }
    It 'in a portable copy it leaves the shortcuts and settings of the installed copy alone' {
        Set-LabFile (Join-Path $other 'Start_ADB_Monitor.bat')
        $pick = Select-UninstallDir $other $installed 'C:\nowhere'
        $pick.Dir | Should -Be $other
        $pick.IsInstalled | Should -BeFalse
    }
    It 'in the installed copy, or without any entry in Windows, everything is removed' {
        (Select-UninstallDir $installed "$installed\" 'C:\nowhere').IsInstalled | Should -BeTrue
        $pick = Select-UninstallDir $installed '' 'C:\nowhere'
        $pick.Dir | Should -Be $installed
        $pick.IsInstalled | Should -BeTrue
        (Select-UninstallDir (New-LabFolder) '' $installed).Dir | Should -Be $installed
    }
}

Describe 'The program''s own ADB (TECH-007)' {
    BeforeAll {
        function Confirm-StopAdb { $script:asked++; return $script:agree }
        # A long-running program under the name adb.exe, started from a folder of this test
        $script:cmd = Join-Path $env:SystemRoot 'System32\ping.exe'
        function Start-LabAdb([string]$folder) {
            $exe = Join-Path $folder 'tools\adb\adb.exe'
            [void][IO.Directory]::CreateDirectory((Split-Path -Parent $exe))
            Copy-Item -LiteralPath $script:cmd -Destination $exe
            $process = Start-Process -FilePath $exe -ArgumentList '-n 60 127.0.0.1' -WindowStyle Hidden -PassThru
            $script:started += $process
            return @{ Exe = $exe; Process = $process }
        }
    }
    BeforeEach { $script:asked = 0; $script:agree = $true; $script:started = @() }
    AfterEach { foreach ($p in $script:started) { if (-not $p.HasExited) { $p.Kill(); [void]$p.WaitForExit(3000) } } }
    It 'after "Yes" it is stopped and the installation goes on; an ADB from another folder keeps working' {
        $own = Start-LabAdb (New-LabFolder)
        $foreign = Start-LabAdb (New-LabFolder)
        Stop-OwnAdb $own.Exe
        $script:asked | Should -Be 1
        $own.Process.WaitForExit(3000) | Should -BeTrue
        $foreign.Process.HasExited | Should -BeFalse
        { Assert-ToolsIdle (Split-Path -Parent (Split-Path -Parent $own.Exe)) } | Should -Not -Throw
    }
    It 'after "No" nothing is stopped' {
        $script:agree = $false
        $own = Start-LabAdb (New-LabFolder)
        { Stop-OwnAdb $own.Exe } | Should -Throw
        $own.Process.HasExited | Should -BeFalse
    }
    It 'without a running ADB there is no question' {
        Stop-OwnAdb (Join-Path (New-LabFolder) 'tools\adb\adb.exe')
        $script:asked | Should -Be 0
    }
}

Describe 'Transactional installation and migration' {
    It 'merges different phones even when both configurations exist' {
        $old = New-LabFolder
        $new = New-LabFolder
        foreach ($d in $old, $new) { Set-LabFile (Join-Path $d 'adb_monitor_config.txt') 'Language=EN' }
        $from = Join-Path $old 'charging-recovery.json'
        $to = Join-Path $new 'charging-recovery.json'
        Set-LabFile $from '[{"Serial":"A","Kind":"root"}]'
        Set-LabFile $to '[{"Serial":"B","Kind":"plug"}]'
        Save-InstallerSettings $old $new 'PL'
        [IO.File]::Exists($from) | Should -BeFalse
        $entries = ConvertFrom-Json ([IO.File]::ReadAllText($to))
        ($entries.Serial | Sort-Object) -join ',' | Should -Be 'A,B'
    }
    It 'keeps both original records when a device has conflicting recovery instructions' {
        $old = New-LabFolder
        $new = New-LabFolder
        $from = Join-Path $old 'charging-recovery.json'
        $to = Join-Path $new 'charging-recovery.json'
        Set-LabFile $from '[{"Serial":"A","Kind":"root"}]'
        Set-LabFile $to '[{"Serial":"A","Kind":"plug"}]'
        { Merge-RecoveryNotes $old $new } | Should -Throw
        [IO.File]::ReadAllText($from) | Should -Match 'root'
        [IO.File]::ReadAllText($to) | Should -Match 'plug'
    }
    It 'rolls back new and replaced files once per path' {
        $script:InstallJournal = @{}
        $script:InstallWork = New-LabFolder
        $dir = New-LabFolder
        $existing = Join-Path $dir 'app'
        $added = Join-Path $dir 'new'
        Set-LabFile $existing 'before'
        Backup-InstallFile $existing
        Backup-InstallFile $added
        Set-LabFile $existing 'after'
        Backup-InstallFile $existing
        Set-LabFile $added 'added'
        @(Undo-InstallFiles).Count | Should -Be 0
        [IO.File]::ReadAllText($existing) | Should -Be 'before'
        [IO.File]::Exists($added) | Should -BeFalse
    }
    It 'checks the actual script and rejects a different release before copying' {
        $file = Join-Path $script:RepoRoot 'adb_monitor.ps1'
        $version = [regex]::Match([IO.File]::ReadAllText($file), 'AppVersion\s*=\s*"([\d.]+)"').Groups[1].Value
        Test-InstallPayload $file $TestDrive $version | Should -BeTrue
        Test-InstallPayload $file $TestDrive '0.1.0' | Should -BeFalse
    }
}

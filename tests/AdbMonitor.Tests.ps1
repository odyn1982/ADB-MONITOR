#Requires -Version 5.1
# Files, texts, pure helpers, package safety and the installer. The program itself never starts.

BeforeAll {
    . (Join-Path $PSScriptRoot 'Source.ps1')
    $script:MainPath = Join-Path $script:RepoRoot 'adb_monitor.ps1'

    function Get-PsAst([string]$text) {
        $tokens = $null; $errors = $null
        $ast = [System.Management.Automation.Language.Parser]::ParseInput($text, [ref]$tokens, [ref]$errors)
        return @{ Ast = $ast; Errors = @($errors) }
    }
    function Get-BatPsText([string]$path) {
        $c = [System.IO.File]::ReadAllText($path, [System.Text.Encoding]::UTF8)
        $m = '###PS_START###'
        $i = $c.IndexOf($m)
        if ($i -lt 0) { return '' }
        return $c.Substring($i + $m.Length)
    }

    $script:MainText = [System.IO.File]::ReadAllText($script:MainPath, [System.Text.Encoding]::UTF8)
    $script:MainParsed = Get-PsAst $script:MainText
}

Describe 'Script syntax' {
    It 'adb_monitor.ps1 parses without errors' {
        $script:MainParsed.Errors.Count | Should -Be 0
    }
    It '<Name> (embedded PowerShell) parses without errors' -TestCases @(
        @{ Name = 'Install_ADB_Monitor.bat' }
        @{ Name = 'Uninstall_ADB_Monitor.bat' }
    ) {
        param($Name)
        $text = Get-BatPsText (Join-Path $script:RepoRoot $Name)
        $text | Should -Not -BeNullOrEmpty
        (Get-PsAst $text).Errors.Count | Should -Be 0
    }
    It 'adb_monitor.ps1 is the current merge of src\' {
        $check = Join-Path $script:RepoRoot 'build\Merge-Source.ps1'
        { & $check -Check } | Should -Not -Throw
    }
    It 'no function is longer than 80 lines' {
        $long = foreach ($file in [IO.Directory]::GetFiles((Join-Path $script:RepoRoot 'src'), '*.ps1')) {
            foreach ($f in (Get-PsAst ([IO.File]::ReadAllText($file))).Ast.FindAll({ param($n) $n -is [System.Management.Automation.Language.FunctionDefinitionAst] }, $true)) {
                if ($f.Extent.EndLineNumber - $f.Extent.StartLineNumber -ge 80) { $f.Name }
            }
        }
        $long | Should -BeNullOrEmpty
    }
    It 'every function and every state variable is used' {
        $names = @($script:MainParsed.Ast.FindAll({ param($n) $n -is [System.Management.Automation.Language.FunctionDefinitionAst] }, $false) | ForEach-Object { $_.Name })
        $names.Count | Should -BeGreaterThan 300
        ($names | Group-Object | Where-Object Count -gt 1) | Should -BeNullOrEmpty
        @($names | Where-Object { [regex]::Matches($script:MainText, '(?<![\w-])' + [regex]::Escape($_) + '(?![\w-])').Count -lt 2 }) | Should -BeNullOrEmpty
    }
    It 'does not use null-coalescing or null-conditional operators (PowerShell 7 only)' {
        $tokens = $null; $errors = $null
        [void][System.Management.Automation.Language.Parser]::ParseInput($script:MainText, [ref]$tokens, [ref]$errors)
        $bad = @($tokens | Where-Object { $_.Kind -in @('QuestionQuestion', 'QuestionDot', 'QuestionLBracket', 'QuestionQuestionEquals') })
        $bad.Count | Should -Be 0
    }
}

Describe 'Files and encodings' {
    It '<Name> starts with a UTF-8 BOM' -TestCases @(
        @{ Name = 'adb_monitor.ps1' }, @{ Name = 'INSTRUKCJA.txt' }, @{ Name = 'README_EN.txt' }, @{ Name = 'tools\README_TOOLS.txt' }
    ) {
        param($Name)
        $b = [System.IO.File]::ReadAllBytes((Join-Path $script:RepoRoot $Name))
        ($b[0] -eq 0xEF -and $b[1] -eq 0xBB -and $b[2] -eq 0xBF) | Should -BeTrue
    }
    It '<Name> has no BOM (cmd.exe must read the first line)' -TestCases @(
        @{ Name = 'Install_ADB_Monitor.bat' }, @{ Name = 'Uninstall_ADB_Monitor.bat' }
    ) {
        param($Name)
        $b = [System.IO.File]::ReadAllBytes((Join-Path $script:RepoRoot $Name))
        $b[0] | Should -Be ([byte][char]'@')
    }
    It 'installer embeds the current uninstaller and tools README' {
        $inst = [System.IO.File]::ReadAllText((Join-Path $script:RepoRoot 'Install_ADB_Monitor.bat'), [System.Text.Encoding]::UTF8)
        $u = [Convert]::ToBase64String([System.IO.File]::ReadAllBytes((Join-Path $script:RepoRoot 'Uninstall_ADB_Monitor.bat')))
        $r = [Convert]::ToBase64String([System.IO.File]::ReadAllBytes((Join-Path $script:RepoRoot 'tools\README_TOOLS.txt')))
        $inst.Contains('$UninstallBatBase64  = "' + $u + '"') | Should -BeTrue
        $inst.Contains('$ReadmeToolsBase64   = "' + $r + '"') | Should -BeTrue
    }
    It 'installer, uninstaller and script have the same version' {
        $v = if ($script:MainText -match '\$script:AppVersion\s*=\s*"([^"]+)"') { $matches[1] } else { '' }
        $v | Should -Not -BeNullOrEmpty
        $inst = Get-BatPsText (Join-Path $script:RepoRoot 'Install_ADB_Monitor.bat')
        $inst | Should -Match ('\$AppVersion\s*=\s*"' + [regex]::Escape($v) + '"')
        (Get-BatPsText (Join-Path $script:RepoRoot 'Uninstall_ADB_Monitor.bat')) | Should -Match ('v' + [regex]::Escape($v))
    }
}

Describe 'Localization' {
    It 'PL and EN have the same keys' {
        $pl = @($script:Strings['PL'].Keys | Sort-Object)
        $en = @($script:Strings['EN'].Keys | Sort-Object)
        (Compare-Object $pl $en) | Should -BeNullOrEmpty
    }
    It 'PL and EN use the same {n} placeholders' {
        $bad = @()
        foreach ($k in $script:Strings['PL'].Keys) {
            $p = @([regex]::Matches($script:Strings['PL'][$k], '\{\d+\}') | ForEach-Object { $_.Value } | Sort-Object -Unique)
            $e = @([regex]::Matches($script:Strings['EN'][$k], '\{\d+\}') | ForEach-Object { $_.Value } | Sort-Object -Unique)
            if (($p -join ',') -ne ($e -join ',')) { $bad += $k }
        }
        $bad | Should -BeNullOrEmpty
    }
    It 'every key used with T exists in the dictionary' {
        $used = @([regex]::Matches($script:MainText, '\bT\s+["'']([A-Za-z0-9_]+)["'']') | ForEach-Object { $_.Groups[1].Value })
        $used += @($script:AppCommands.Values | ForEach-Object { $_.Key; $_.Tag } | Where-Object { $_ })
        $missing = @($used | Sort-Object -Unique | Where-Object { -not $script:Strings['EN'].ContainsKey($_) })
        $missing | Should -BeNullOrEmpty
    }
}

Describe 'Pure helpers' {
    It 'ConvertTo-Version4 treats 2.6 and 2.6.0 as equal' {
        (ConvertTo-Version4 '2.6') | Should -Be (ConvertTo-Version4 '2.6.0')
        ((ConvertTo-Version4 '2.7.0') -gt (ConvertTo-Version4 '2.6.1')) | Should -BeTrue
    }
    It 'Test-AdbTransferOk accepts a real push and rejects errors' {
        Test-AdbTransferOk @{ ExitCode = 0; Text = 'a.txt: 1 file pushed, 0 skipped.' } | Should -BeTrue
        Test-AdbTransferOk @{ ExitCode = 1; Text = 'adb: error: failed to copy' } | Should -BeFalse
        Test-AdbTransferOk @{ ExitCode = 0; Text = 'error: no devices/emulators found' } | Should -BeFalse
        Test-AdbTransferOk $null | Should -BeFalse
    }
    It 'ConvertFrom-AaptBadging reads package data' {
        $txt = @"
package: name='com.example.app' versionCode='42' versionName='1.2.3' platformBuildVersionName='14'
sdkVersion:'26'
targetSdkVersion:'34'
uses-permission: name='android.permission.INTERNET'
uses-permission: name='android.permission.CAMERA'
application-label:'Example'
application-icon-160:'res/a.png'
application-icon-480:'res/b.png'
native-code: 'arm64-v8a' 'armeabi-v7a'
"@
        $i = ConvertFrom-AaptBadging $txt
        $i.Package | Should -Be 'com.example.app'
        $i.VersionCode | Should -Be '42'
        $i.VersionName | Should -Be '1.2.3'
        $i.MinSdk | Should -Be '26'
        $i.TargetSdk | Should -Be '34'
        $i.Label | Should -Be 'Example'
        $i.Icon | Should -Be 'res/b.png'
        @($i.Permissions).Count | Should -Be 2
        $i.Abis | Should -Be 'arm64-v8a armeabi-v7a'
    }
    It 'Get-CrashEventsFromText finds Java and native crashes once per app' {
        $txt = @"
12-06 20:00:00.000  1234  1234 E AndroidRuntime: FATAL EXCEPTION: main
12-06 20:00:00.000  1234  1234 E AndroidRuntime: Process: com.example.app, PID: 1234
12-06 20:00:00.000  1234  1234 E AndroidRuntime: java.lang.NullPointerException: boom
12-06 20:00:01.000  1234  1234 E AndroidRuntime: FATAL EXCEPTION: main
12-06 20:00:01.000  1234  1234 E AndroidRuntime: Process: com.example.app, PID: 1234
12-06 20:00:02.000  4321  4321 F libc    : Fatal signal 11 (SIGSEGV), code 1, fault addr 0x0 in tid 4321 (RenderThread), pid 4321 (com.game.native)
"@
        $ev = @(Get-CrashEventsFromText $txt)
        $ev.Count | Should -Be 2
        $ev[0].Package | Should -Be 'com.example.app'
        $ev[0].Summary | Should -Match 'NullPointerException'
        $ev[1].Kind | Should -Be 'Native'
        $ev[1].Package | Should -Be 'com.game.native'
        $ev[1].Summary | Should -Be 'SIGSEGV'
    }
    It 'ConvertFrom-RuntimePermissions reads only the runtime section' {
        $txt = @"
    install permissions:
      android.permission.INTERNET: granted=true
    runtime permissions:
      android.permission.CAMERA: granted=false, flags=[ USER_SET ]
      android.permission.ACCESS_FINE_LOCATION: granted=true, flags=[ USER_SET ]
    disabledComponents:
"@
        $p = @(ConvertFrom-RuntimePermissions $txt)
        $p.Count | Should -Be 2
        ($p | Where-Object { $_.Name -eq 'android.permission.CAMERA' }).Granted | Should -BeFalse
        ($p | Where-Object { $_.Name -eq 'android.permission.ACCESS_FINE_LOCATION' }).Granted | Should -BeTrue
    }
    It 'ConvertFrom-BatteryHealth combines dumpsys and sysfs' {
        $txt = @"
  level: 81
  status: 2
  health: 2
  temperature: 312
  voltage: 4100
  technology: Li-ion
  Charge counter: 3500000
SYSFS_battery_cycle_count=412
SYSFS_battery_charge_full=4300000
SYSFS_battery_charge_full_design=5000000
"@
        $h = ConvertFrom-BatteryHealth $txt
        $h.Level | Should -Be '81'
        $h.Status | Should -Be 'Charging'
        $h.Health | Should -Be 'Good'
        $h.Cycles | Should -Be '412'
        $h.FullMah | Should -Be '4300'
        $h.DesignMah | Should -Be '5000'
        $h.HealthPct | Should -Be '86'
    }
    It 'ConvertFrom-MdnsServices separates pairing and connect services' {
        $txt = "List of discovered mdns services`nadb-ABC-x1y2`t_adb-tls-connect._tcp`t192.168.1.20:37123`nadb-ABC-x1y2`t_adb-tls-pairing._tcp`t192.168.1.20:41000`n"
        $s = @(ConvertFrom-MdnsServices $txt)
        $s.Count | Should -Be 2
        ($s | Where-Object { $_.Kind -eq 'pair' }).Address | Should -Be '192.168.1.20:41000'
        ($s | Where-Object { $_.Kind -eq 'connect' }).Address | Should -Be '192.168.1.20:37123'
    }
    It 'Expand-ApkContainer flattens entries and finds OBB data' {
        Add-Type -AssemblyName System.IO.Compression, System.IO.Compression.FileSystem
        $zipPath = Join-Path $env:TEMP ('adbm_test_' + [guid]::NewGuid().ToString('N') + '.xapk')
        $fs = [System.IO.File]::Open($zipPath, [System.IO.FileMode]::CreateNew)
        $zip = New-Object System.IO.Compression.ZipArchive($fs, [System.IO.Compression.ZipArchiveMode]::Create)
        foreach ($n in @('base.apk', 'config.arm64_v8a.apk', '../evil.apk', 'Android/obb/com.game/main.1.com.game.obb', 'manifest.json')) {
            $w = New-Object System.IO.StreamWriter($zip.CreateEntry($n).Open()); $w.Write('x'); $w.Dispose()
        }
        $zip.Dispose(); $fs.Dispose()
        try {
            $r = Expand-ApkContainer $zipPath
            @($r.Apks).Count | Should -Be 3
            @($r.Obbs).Count | Should -Be 1
            @($r.Obbs)[0].Pkg | Should -Be 'com.game'
            foreach ($a in @($r.Apks)) { (Split-Path $a -Parent) | Should -Be $r.Dir }
        } finally {
            Remove-Item -LiteralPath $zipPath -Force -ErrorAction SilentlyContinue
            if ($r -and $r.Dir) { Remove-Item -LiteralPath $r.Dir -Recurse -Force -ErrorAction SilentlyContinue }
        }
    }
    It 'Get-SmartPlugRequest builds safe requests and rejects bad input' {
        (Get-SmartPlugRequest 'Shelly1' '192.168.1.50' '' $false).Uri | Should -Be 'http://192.168.1.50/relay/0?turn=off'
        (Get-SmartPlugRequest 'Shelly2' '192.168.1.50' '' $true).Uri | Should -Be 'http://192.168.1.50/rpc/Switch.Set?id=0&on=true'
        (Get-SmartPlugRequest 'Tasmota' 'plug.local' '' $true).Uri | Should -Be 'http://plug.local/cm?cmnd=Power%20On'
        $ha = Get-SmartPlugRequest 'HomeAssistant' 'https://ha.local:8123' 'switch.charger' $false
        $ha.Uri | Should -Be 'https://ha.local:8123/api/services/homeassistant/turn_off'
        $ha.Token | Should -BeTrue
        Get-SmartPlugRequest 'Shelly1' '192.168.1.50/x?y' '' $true | Should -BeNullOrEmpty
        Get-SmartPlugRequest 'HomeAssistant' 'https://ha.local:8123' 'switch.x"; drop' $true | Should -BeNullOrEmpty
        Get-SmartPlugRequest 'HomeAssistant' 'http://ha.local:8123' 'switch.charger' $true | Should -BeNullOrEmpty
        Get-SmartPlugRequest 'None' 'x' '' $true | Should -BeNullOrEmpty
    }
    It 'Get-Sha256FromChecksumText finds the hash for a file' {
        $h1 = 'a' * 64; $h2 = 'B' * 64
        Get-Sha256FromChecksumText "$h1  other.zip`n$h2 *ADB_Monitor.zip" 'ADB_Monitor.zip' | Should -Be ('b' * 64)
        Get-Sha256FromChecksumText $h1 'x.zip' | Should -Be $h1
        Get-Sha256FromChecksumText "$h1  a.zip`n$h2  b.zip" 'c.zip' | Should -BeNullOrEmpty
    }
}

Describe 'Package safety' {
    BeforeEach { $script:UadList = @{} }
    It 'blocks critical system packages' {
        (Get-PackageRisk 'com.android.systemui').Level | Should -Be 'Blocked'
        (Get-PackageRisk 'android').Level | Should -Be 'Blocked'
    }
    It 'warns for launchers and Google Play Services' {
        (Get-PackageRisk 'com.sec.android.app.launcher').Level | Should -Be 'Warn'
        (Get-PackageRisk 'com.google.android.gms').Level | Should -Be 'Warn'
    }
    It 'uses UAD ratings' {
        $script:UadList = @{
            'com.vendor.unsafe' = @{ Removal = 'Unsafe'; List = 'Oem'; Description = '' }
            'com.vendor.expert' = @{ Removal = 'Expert'; List = 'Oem'; Description = '' }
            'com.vendor.bloat'  = @{ Removal = 'Recommended'; List = 'Oem'; Description = '' }
        }
        (Get-PackageRisk 'com.vendor.unsafe').Level | Should -Be 'Blocked'
        (Get-PackageRisk 'com.vendor.expert').Level | Should -Be 'Warn'
        (Get-PackageRisk 'com.vendor.bloat').Level | Should -Be 'Ok'
    }
    It 'ConvertFrom-UadJson reads the array format' {
        $json = '[{"id":"com.a","list":"Oem","description":"d","removal":"Recommended"},{"id":"com.b","list":"Google","description":"","removal":"Unsafe"}]'
        $m = ConvertFrom-UadJson $json
        $m['com.b'].Removal | Should -Be 'Unsafe'
        $m['com.a'].List | Should -Be 'Oem'
    }
}

Describe 'Workflows (TECH-012)' {
    It 'the weekly cleanup cannot touch releases' {
        $text = [IO.File]::ReadAllText((Join-Path $script:RepoRoot '.github\workflows\weekly-cleanup.yml'))
        $text | Should -Not -Match '(?i)contents:\s*write'
        $text | Should -Not -Match '(?i)releases'
        $text | Should -Match 'KEEP_DAYS = 90'
    }
    It 'tools of the build have fixed versions' {
        foreach ($name in 'ci.yml', 'release.yml') {
            [IO.File]::ReadAllText((Join-Path $script:RepoRoot ".github\workflows\$name")) | Should -Not -Match 'Install-Module (?!.*RequiredVersion)'
        }
    }
}

Describe 'Installer safety' {
    BeforeAll {
        $inst = (Get-PsAst (Get-BatPsText (Join-Path $script:RepoRoot 'Install_ADB_Monitor.bat'))).Ast
        $fn = $inst.FindAll({ param($n) $n -is [System.Management.Automation.Language.FunctionDefinitionAst] -and $n.Name -eq 'Resolve-SafeInstallDir' }, $true) | Select-Object -First 1
        . ([scriptblock]::Create($fn.Extent.Text))
    }
    It 'never installs directly into a drive root' {
        $root = [System.IO.Path]::GetPathRoot($env:TEMP)
        Resolve-SafeInstallDir $root | Should -Be (Join-Path $root 'ADB_Monitor_Portable')
    }
    It 'never installs directly into a user folder' {
        Resolve-SafeInstallDir $env:LOCALAPPDATA | Should -Be (Join-Path ([System.IO.Path]::GetFullPath($env:LOCALAPPDATA).TrimEnd('\')) 'ADBMonitor')
    }
}

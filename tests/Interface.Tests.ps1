#Requires -Version 5.1
# Commands, menus, windows and texts. Every test names the audit finding it guards.
BeforeAll {
    . (Join-Path $PSScriptRoot 'Source.ps1')
    # Opens nothing: gives the window with its content, exactly as the program builds it.
    $script:Windows = [ordered]@{
        Panel       = { New-PanelForm }
        Settings    = { New-SettingsForm }
        Diagnostics = { New-DiagnosticsForm }
        Jobs        = { New-JobsForm }
        Wifi        = { New-WifiForm }
        Pairing     = { New-PairForm '192.168.1.20:41000' }
        Plug        = { New-SmartPlugForm }
        Apps        = { New-AppManagerForm 'LAB0001' 0 }
        Apk         = { New-ApkConfirmForm 'C:\lab\demo.apk' $null 'demo.apk' 1 }
    }
    function Get-ControlTree($control) { foreach ($c in $control.Controls) { $c; Get-ControlTree $c } }
}

Describe 'Commands and menus (UX-001)' {
    BeforeEach { Reset-TestState }
    It 'every entry of every menu is a known command' {
        $layouts = @($script:TrayLayout, $script:ClassicLayout) + @($script:PanelLayouts.Values)
        foreach ($layout in $layouts) { foreach ($id in (Get-LayoutCommands $layout)) { $script:AppCommands.ContainsKey($id) | Should -BeTrue -Because $id } }
    }
    It 'every command can be reached without the classic menu' {
        $reachable = @(Get-LayoutCommands $script:TrayLayout) + @($script:PanelLayouts.Values | ForEach-Object { Get-LayoutCommands $_ })
        # These have their own controls in the settings window or in the Wi-Fi window.
        $inWindows = 'langpl', 'langen', 'autostart', 'toasts', 'repo', 'toolsdir', 'pathadb', 'pathscrcpy', 'pathffmpeg', 'pathgnir', 'pathaapt2', 'pathbundle', 'wificable', 'wifipair'
        $missing = @($script:AppCommands.Keys | Where-Object { $reachable -notcontains $_ -and $inWindows -notcontains $_ -and -not $script:AppCommands[$_].Same })
        $extra = @('screenshot', 'mirror', 'record')   # in the panel as buttons, in the tray under their short names
        ($missing | Where-Object { $extra -notcontains $_ }) | Should -BeNullOrEmpty
    }
    It 'the classic menu still holds every command of 2.8.0' {
        $classic = @(Get-LayoutCommands $script:ClassicLayout)
        foreach ($id in $script:AppCommands.Keys) { if (-not $script:AppCommands[$id].Same) { $classic | Should -Contain $id } }
        ($classic | Group-Object | Where-Object Count -gt 1) | Should -BeNullOrEmpty
    }
    It 'the tray menu is short' {
        Set-TestPhone 'LAB0001'
        $menu = New-Object System.Windows.Forms.ContextMenuStrip
        try {
            Update-MenuItems $menu $script:TrayLayout $false
            @($menu.Items | Where-Object { $_ -is [System.Windows.Forms.ToolStripMenuItem] }).Count | Should -BeLessOrEqual 9
        } finally { $menu.Dispose() }
    }
    It 'a command that needs a newer Android is switched off and says why' {
        $script:DeviceCaps = @{ Sdk = 19; CanScrcpy = $false }
        $state = Get-CommandState 'mirror'
        $state.Enabled | Should -BeFalse
        $state.Text.Contains((T 'CapTagAndroid5')) | Should -BeTrue
    }
    It 'with a window open a menu command brings the window to the front instead of doing something else' {
        function Show-OpenWindow { $script:shown = $true }
        $script:DialogDepth = 1
        $script:shown = $false
        $script:AppCommands['testcmd'] = @{ Label = 'test'; Run = { $script:ran = $true } }
        try {
            $script:ran = $false
            Invoke-AppCommand 'testcmd'
            $script:ran | Should -BeFalse
            $script:shown | Should -BeTrue
            $script:DialogDepth = 0
            Invoke-AppCommand 'testcmd'
            $script:ran | Should -BeTrue
        } finally { $script:AppCommands.Remove('testcmd') }
    }
}

Describe 'Windows (UX-002, UX-004, UX-008)' {
    BeforeEach { Reset-TestState; Set-TestPhone 'LAB0001' }
    It 'only the factory creates windows' {
        foreach ($file in [IO.Directory]::GetFiles((Join-Path $script:RepoRoot 'src'), '*.ps1')) {
            $count = [regex]::Matches([IO.File]::ReadAllText($file), '(?i)New-Object\s+(System\.)?Windows\.Forms\.Form\b|\[(System\.)?Windows\.Forms\.Form\]::new').Count
            $count | Should -Be $(if ($file -like '*04-Theme.ps1') { 1 } else { 0 }) -Because $file
        }
    }
    It 'every window scales with the screen, is not always on top and every field has a name (<Lang>)' -TestCases @(@{ Lang = 'PL' }, @{ Lang = 'EN' }) {
        param($Lang)
        $script:Lang = $Lang
        foreach ($name in $script:Windows.Keys) {
            $form = & $script:Windows[$name]
            try {
                $form.AutoScaleMode | Should -Be 'Dpi' -Because $name
                $form.TopMost | Should -BeFalse -Because $name
                $form.Text | Should -Not -BeNullOrEmpty
                foreach ($c in (Get-ControlTree $form)) {
                    if ($c -isnot [System.Windows.Forms.TextBoxBase] -and $c -isnot [System.Windows.Forms.ListControl] -and $c -isnot [System.Windows.Forms.ListView] -and $c -isnot [System.Windows.Forms.ButtonBase] -and $c -isnot [System.Windows.Forms.ProgressBar]) { continue }
                    "$($c.AccessibleName)$(if ($c -is [System.Windows.Forms.ButtonBase]) { $c.Text })" | Should -Not -BeNullOrEmpty -Because "$name / $($c.GetType().Name)"
                }
            } finally { $form.Dispose() }
        }
    }
    It 'Esc closes every dialog' {
        foreach ($name in $script:Windows.Keys) {
            if ($name -in 'Panel', 'Plug') { continue }   # the panel hides on Esc by itself; the plug window gets its buttons when it opens (Smoke.ps1)
            $form = & $script:Windows[$name]
            try { $form.CancelButton | Should -Not -BeNullOrEmpty -Because $name } finally { $form.Dispose() }
        }
    }
    It 'a report opens at its first line with nothing selected' {
        $box = New-AppTextBox 'Report' "first`r`nsecond" -ReadOnlyReport
        try { $box.SelectionLength | Should -Be 0; $box.SelectionStart | Should -Be 0; $box.ReadOnly | Should -BeTrue } finally { $box.Dispose() }
    }
    It 'the four icon states differ in shape, not only in colour' {
        Initialize-TrayIcons
        $gray = @{}
        foreach ($name in $script:TrayIcons.Keys) {
            $bmp = $script:TrayIcons[$name].ToBitmap()
            try {
                $sum = New-Object Text.StringBuilder
                for ($y = 0; $y -lt $bmp.Height; $y += 2) { for ($x = 0; $x -lt $bmp.Width; $x += 2) { $p = $bmp.GetPixel($x, $y); [void]$sum.Append([char](65 + [int](($p.R * 0.3 + $p.G * 0.59 + $p.B * 0.11) * $p.A / 255 / 32))) } }
                $gray[$name] = $sum.ToString()
            } finally { $bmp.Dispose() }
        }
        $names = @($gray.Keys)
        for ($i = 0; $i -lt $names.Count; $i++) {
            for ($j = $i + 1; $j -lt $names.Count; $j++) {
                $a = $gray[$names[$i]]; $b = $gray[$names[$j]]
                $different = 0
                for ($k = 0; $k -lt [Math]::Min($a.Length, $b.Length); $k++) { if ([Math]::Abs([int]$a[$k] - [int]$b[$k]) -ge 2) { $different++ } }
                ($different / $a.Length) | Should -BeGreaterThan 0.03 -Because "$($names[$i]) and $($names[$j]) must look different in grey"
            }
        }
    }
}

Describe 'Texts (UX-003, UX-005, UX-006, TECH-015)' {
    BeforeEach { Reset-TestState }
    It 'zero and empty text are inserted (<Lang>)' -TestCases @(@{ Lang = 'PL' }, @{ Lang = 'EN' }) {
        param($Lang)
        $script:Lang = $Lang
        T 'AppMgrCount' @(0, 0) | Should -Match '^0 .*\b0\b'
        T 'AppMgrCount' @('', '') | Should -Not -Match '\{\d\}'
        T 'UadDone' 0 | Should -Match '\(0 '
        T 'UadDone' @('') | Should -Not -Match '\{0\}'
    }
    It 'no text shows "&" as an underlined letter by mistake' {
        foreach ($lang in 'PL', 'EN') {
            foreach ($key in $script:Strings[$lang].Keys) {
                if ($key -cmatch '^(Menu|Tray|Panel)|Btn|Lbl') { [string]$script:Strings[$lang][$key] | Should -Not -Match '(?<!&)&(?=\s)' -Because "$lang $key" }
            }
        }
    }
    It 'every kind of work has a name in both languages' {
        foreach ($kind in 'push', 'apk', 'bundle', 'sideload', 'recpull', 'apkpull', 'bridge', 'scrcpyrec', 'convert', 'bugreport', 'screenrec', 'drops', 'logcat', 'gnirehtet') {
            foreach ($lang in 'PL', 'EN') { $script:Lang = $lang; Get-JobName $kind | Should -Not -Be $kind }
        }
    }
    It 'Polish names of app actions contain no English commands' {
        $script:Lang = 'PL'
        foreach ($key in @($script:Strings['PL'].Keys | Where-Object { $_ -match '^(AppAct_|AppMgrBtn|MenuApp)' })) { T $key | Should -Not -Match '(?i)\b(force|stop app|clear|disable|uninstall|restore|debloat|backup|whitelist)\b' -Because $key }
    }
    It 'risky app actions stand apart and look different' {
        $form = New-AppManagerForm 'LAB0001' 0
        try {
            $danger = (Get-AppTheme).Color.Danger
            foreach ($id in 'clear', 'uninstall') { $form.Tag.Buttons[$id].ForeColor | Should -Be $danger -Because $id }
            foreach ($id in 'stop', 'log', 'export') { $form.Tag.Buttons[$id].ForeColor | Should -Not -Be $danger -Because $id }
            $form.Tag.Buttons['uninstall'].Parent | Should -Not -Be $form.CancelButton.Parent
        } finally { $form.Dispose() }
    }
}

Describe 'Tray tooltip (UX-007)' {
    BeforeEach { Reset-TestState }
    It 'shows model, battery, power and connection for <Serial>' -TestCases @(
        @{ Serial = 'LAB0001'; Type = 'USB' }, @{ Serial = '192.168.100.200:55555'; Type = 'Wi-Fi' }
        @{ Serial = 'adb-LAB0001ABCDEF-x1y2z3._adb-tls-connect._tcp'; Type = 'Wi-Fi' }
    ) {
        param($Serial, $Type)
        Set-TestPhone $Serial 'A very long name of a laboratory phone, edition 2026' $Type
        $script:LastBatInfo = @{ Level = 81; IsCharging = $true; Watts = 18.2 }
        $text = Get-TrayTooltip
        $text.Length | Should -BeLessOrEqual 63
        $text | Should -Match "^A very long name.*\| 81% \| 18[.,]2 W \| $Type$"
        $text | Should -Not -Match ([regex]::Escape($Serial))
    }
    It 'says which of several phones is shown' {
        Set-TestPhone 'LAB0002'
        $script:ConnectedDevices = @(@{ Serial = 'LAB0001'; Model = 'A'; Type = 'USB' }, @{ Serial = 'LAB0002'; Model = 'B'; Type = 'USB' })
        Get-TrayTooltip | Should -Match 'USB 2/2$'
    }
}

Describe 'Forms that keep their content (UX-009)' {
    BeforeEach { Reset-TestState }
    It '<Type> "<PlugHost>" "<Entity>" points at <Field>' -TestCases @(
        @{ Type = 'Shelly1'; PlugHost = 'http://x y'; Entity = ''; Token = ''; Field = 'Host' }
        @{ Type = 'Tasmota'; PlugHost = ''; Entity = ''; Token = ''; Field = 'Host' }
        @{ Type = 'HomeAssistant'; PlugHost = 'http://ha.local:8123'; Entity = 'switch.x'; Token = 't'; Field = 'Host' }
        @{ Type = 'HomeAssistant'; PlugHost = 'https://ha.local:8123'; Entity = 'Switch X'; Token = 't'; Field = 'Entity' }
        @{ Type = 'HomeAssistant'; PlugHost = 'https://ha.local:8123'; Entity = 'switch.x'; Token = ''; Field = 'Token' }
    ) {
        param($Type, $PlugHost, $Entity, $Token, $Field)
        $problem = Get-PlugFormProblem $Type $PlugHost $Entity $Token
        $problem.Field | Should -Be $Field
        $problem.Text.Length | Should -BeGreaterThan 20
    }
    It 'correct plug settings have no problem' {
        Get-PlugFormProblem 'None' '' '' '' | Should -BeNullOrEmpty
        Get-PlugFormProblem 'Shelly2' '192.168.1.50' '' '' | Should -BeNullOrEmpty
        Get-PlugFormProblem 'HomeAssistant' 'https://ha.local:8123' 'switch.lab' 'token' | Should -BeNullOrEmpty
    }
    It 'saving wrong plug settings leaves the window and its fields as they were' {
        $form = New-SmartPlugForm
        try {
            $ui = $form.Tag
            $ui.Type.SelectedIndex = 1
            $ui.Host.Text = 'not an address!'
            $ui.Token.Text = 'long token'
            Test-PlugForm $ui | Should -BeNullOrEmpty
            $ui.Error.Text | Should -Be (T 'PlugErrHost')
            $ui.Token.Text | Should -Be 'long token'
            $form.IsDisposed | Should -BeFalse
        } finally { $form.Dispose() }
    }
}

Describe 'App manager (TECH-005, PRODUCT-005)' {
    BeforeAll {
        . $script:FakeCalls
        $script:answer = { param($all, $installed, $system, $disabled) "===ALL===`n$(($all | ForEach-Object { "package:$_" }) -join "`n")`n===INST===`n$(($installed | ForEach-Object { "package:$_" }) -join "`n")`n===SYS===`n$(($system | ForEach-Object { "package:$_" }) -join "`n")`n===DIS===`n$(($disabled | ForEach-Object { "package:$_" }) -join "`n")`n===END===" }
    }
    BeforeEach { Reset-TestState; Set-TestPhone 'LAB0001' }
    It 'sorts apps into the right groups' {
        $apps = ConvertFrom-AppListText (& $script:answer @('org.a', 'org.b', 'org.sys', 'org.gone') @('org.a', 'org.b', 'org.sys') @('org.sys') @('org.b'))
        @((Select-Apps $apps 0 '') | ForEach-Object { $_.Pkg }) | Should -Be @('org.a', 'org.b')
        @((Select-Apps $apps 1 '') | ForEach-Object { $_.Pkg }) | Should -Be @('org.sys')
        @((Select-Apps $apps 2 '') | ForEach-Object { $_.Pkg }) | Should -Be @('org.b')
        @((Select-Apps $apps 4 '') | ForEach-Object { $_.Pkg }) | Should -Be @('org.gone')
    }
    It 'an incomplete answer never shows installed apps as removed' {
        $full = & $script:answer @('org.a', 'org.b') @('org.a', 'org.b') @() @()
        ConvertFrom-AppListText $full.Replace('===END===', '') | Should -BeNullOrEmpty
        ConvertFrom-AppListText (& $script:answer @('org.a') @() @() @()) | Should -BeNullOrEmpty
        ConvertFrom-AppListText (& $script:answer @('org.a') @('org.a', 'org.b') @() @()) | Should -BeNullOrEmpty
        ConvertFrom-AppListText '' | Should -BeNullOrEmpty
    }
    It 'after an error the old list stays visible, the reason is shown and every action is off' {
        $form = New-AppManagerForm 'LAB0001' 0
        try {
            $ui = $form.Tag
            Complete-AppList (New-AdbReply $true (& $script:answer @('org.a', 'org.b') @('org.a', 'org.b') @() @()) '') $ui
            $ui.List.VirtualListSize | Should -Be 2
            Complete-AppList (New-AdbReply $false '' 'device offline') $ui
            $ui.List.VirtualListSize | Should -Be 2
            $ui.Status.Text | Should -Match 'device offline'
            foreach ($id in $ui.Buttons.Keys) { $ui.Buttons[$id].Enabled | Should -BeFalse -Because $id }
        } finally { $form.Dispose() }
    }
    It 'finds apps by the name shown on the phone and by package, in any letter case' {
        $script:AppLabels = @{ 'org.a' = 'Notatnik'; 'org.b' = 'Kalkulator' }
        $apps = ConvertFrom-AppListText (& $script:answer @('org.a', 'org.b') @('org.a', 'org.b') @() @())
        @((Select-Apps $apps 0 'KALK') | ForEach-Object { $_.Pkg }) | Should -Be @('org.b')
        @((Select-Apps $apps 0 'ORG.A') | ForEach-Object { $_.Pkg }) | Should -Be @('org.a')
        (Select-Apps $apps 0 'nothing like this').Count | Should -Be 0
    }
    It 'filters 500 apps in 100 ms or less' {
        $names = 1..500 | ForEach-Object { "com.vendor.laboratory.application$_" }
        $apps = ConvertFrom-AppListText (& $script:answer $names $names @() @())
        $apps.Count | Should -Be 500
        [void](Select-Apps $apps 0 'warm up')
        $watch = [Diagnostics.Stopwatch]::StartNew()
        (Select-Apps $apps 0 'application49').Count | Should -Be 11
        $watch.ElapsedMilliseconds | Should -BeLessOrEqual 100
    }
    It 'an app no list describes is "not rated", never "low risk"' {
        $row = New-AppRow @{ Name = ''; Pkg = 'com.vendor.unknown'; Risk = 'Ok'; System = $true; State = 'enabled' }
        $row.SubItems[2].Text | Should -Be (T 'AppRiskUnknown')
        (New-AppRow @{ Name = ''; Pkg = 'com.vendor.unknown'; Risk = 'Ok'; System = $false; State = 'enabled' }).SubItems[2].Text | Should -Be (T 'AppRiskLow')
    }
}

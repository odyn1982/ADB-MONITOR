# --- App manager: one reading of the phone's app lists, a table and the actions on one app ---
$script:AppListCmd = 'echo ===ALL=== && pm list packages --user 0 -u && echo ===INST=== && pm list packages --user 0 && echo ===SYS=== && pm list packages --user 0 -s && echo ===DIS=== && pm list packages --user 0 -d && echo ===END==='

function ConvertFrom-PackageSection([string]$text) {
    $set = New-Object 'System.Collections.Generic.HashSet[string]'
    foreach ($line in ($text -split "`r?`n")) {
        if (-not $line.Trim()) { continue }
        if ($line.Trim() -notmatch '^package:([a-zA-Z0-9_.]+)$') { return $null }
        [void]$set.Add($matches[1])
    }
    return , $set
}

function ConvertFrom-AppListText([string]$text) {
    # $null when the answer is not complete: a cut-off list would show installed apps as removed.
    if ($text -notmatch '(?s)^\s*===ALL===(.*?)===INST===(.*?)===SYS===(.*?)===DIS===(.*?)===END===\s*$') { return $null }
    $sections = $matches
    $all = ConvertFrom-PackageSection $sections[1]
    $installed = ConvertFrom-PackageSection $sections[2]
    $system = ConvertFrom-PackageSection $sections[3]
    $disabled = ConvertFrom-PackageSection $sections[4]
    if (-not $installed.Count -or $null -eq $system -or $null -eq $disabled -or $null -eq $all) { return $null }
    if (-not $all.IsSupersetOf($installed) -or -not $all.IsSupersetOf($system) -or -not $installed.IsSupersetOf($disabled)) { return $null }
    if ($null -eq $script:UadList) { [void](Import-UadList) }
    $apps = foreach ($pkg in ($all | Sort-Object)) {
        $state = if (-not $installed.Contains($pkg)) { 'removed' } elseif ($disabled.Contains($pkg)) { 'disabled' } else { 'enabled' }
        $entry = $script:UadList[$pkg]
        @{ Pkg = $pkg; State = $state; System = $system.Contains($pkg); Name = [string]$script:AppLabels[$pkg]
           Risk = (Get-PackageRisk $pkg -entry $entry).Level; Info = [string]$entry.Description }
    }
    return , @($apps)
}

function Select-Apps([object[]]$apps, [int]$category, [string]$query) {
    # Searches the visible name, the package and the description from the UAD list.
    $q = $query.Trim()
    $found = New-Object System.Collections.Generic.List[object]
    $cmp = [System.StringComparison]::OrdinalIgnoreCase
    foreach ($a in $apps) {
        if (($category -eq 0 -and ($a.System -or $a.State -eq 'removed')) -or
            ($category -eq 1 -and (-not $a.System -or $a.State -eq 'removed')) -or
            ($category -eq 2 -and $a.State -ne 'disabled') -or
            ($category -eq 3 -and $a.State -eq 'removed') -or
            ($category -eq 4 -and $a.State -ne 'removed') -or $category -notin 0,1,2,3,4) { continue }
        if ($q -and $a.Pkg.IndexOf($q, $cmp) -lt 0 -and $a.Name.IndexOf($q, $cmp) -lt 0 -and $a.Info.IndexOf($q, $cmp) -lt 0) { continue }
        $found.Add($a)
    }
    return , $found.ToArray()
}

# --- App names shown on the phone (read on demand from the APK, remembered between runs) ---
function Get-AppLabelPath { return (Join-Path $script:AppDataDir 'app_names.json') }

function Import-AppLabels {
    $script:AppLabels = @{}
    $path = Get-AppLabelPath
    if (-not [IO.File]::Exists($path)) { return }
    try {
        $data = [IO.File]::ReadAllText($path, [Text.Encoding]::UTF8) | ConvertFrom-Json
        foreach ($p in $data.PSObject.Properties) { $script:AppLabels[$p.Name] = [string]$p.Value }
    } catch { Write-AppLog 'App names' $_ }
}

function Save-AppLabel([string]$pkg, [string]$label) {
    $script:AppLabels[$pkg] = $label
    try { Write-AtomicText (Get-AppLabelPath) ($script:AppLabels | ConvertTo-Json -Compress) } catch { Write-AppLog 'Save app names' $_ }
}

function Read-AppLabel([string]$serial, [string]$pkg) {
    # Downloads only the main APK of one app, reads its name with aapt2 and deletes the file.
    $remote = @(Get-PackageApkPaths $serial $pkg) | Sort-Object { $_ -notmatch '/base\.apk$' } | Select-Object -First 1
    if (-not $remote) { return $null }
    $tmp = Join-Path $env:TEMP ("adb_monitor_name_" + [guid]::NewGuid().ToString('N') + ".apk")
    try {
        if (-not (Invoke-AdbUtf8 "-s `"$serial`" pull `"$remote`" `"$tmp`"" 120000).Success) { return $null }
        $info = Get-ApkInfo $tmp
        if ($info -and $info.Label) { return [string]$info.Label }
        return $null
    } finally { Remove-FileQuiet @($tmp) }
}

# --- Actions on one app ---
# Args: what is sent; Ok: the answer that proves success. Everything except these patterns is reported as a failure.
$script:AppActions = @{
    stop      = @{ Args = 'shell am force-stop --user 0 {0}'; Ok = ''; Ask = 'AppAskStop'; Done = 'AppDoneStop' }
    disable   = @{ Args = 'shell pm disable-user --user 0 {0}'; Ok = 'new state:\s*disabled'; Ask = 'AppMgrConfirmDisable'; Done = 'AppDoneDisable' }
    clear     = @{ Args = 'shell pm clear --user 0 {0}'; Ok = '(?m)^Success\b'; Ask = 'AppMgrConfirmClear'; Done = 'AppDoneClear' }
    uninstall = @{ Args = 'shell pm uninstall -k --user 0 {0}'; Ok = '(?m)^Success\b'; Ask = 'AppMgrConfirmUninstall'; Done = 'AppDoneUninstall' }
}

function Invoke-AppAction([string]$serial, [string]$pkg, [string]$action) {
    # Same order everywhere: blocked system packages, question with "No" as the default, right phone and user, checked answer.
    if ($pkg -notmatch '^[A-Za-z0-9_.]+$') { return $false }
    $spec = $script:AppActions[$action]
    $label = T "AppAct_$action"
    if (-not (Confirm-PackageRisk $pkg $label)) { return $false }
    if (-not (Confirm-SafeAction ("$($script:ActiveModel) [$serial]`r`n`r`n" + (T $spec.Ask @($pkg))) (T "AppMgrTitle")) -or -not (Test-ProfileTarget $serial)) { return $false }
    $r = Invoke-AdbUtf8 "-s `"$serial`" $($spec.Args -f $pkg)" 15000
    $ok = (Test-AdbSuccess $r) -and (-not $spec.Ok -or $r.Output -match $spec.Ok)
    if ($ok) { Complete-Job (T "AppMgrTitle") (T $spec.Done @($pkg)) }
    else { Complete-Job (T "AppMgrTitle") (T "AppMgrActionFail" @($label, (Format-ShortText "$($r.Output) $($r.Error)"))) 'warn' }
    return $ok
}

function Restore-App([string]$serial, $app) {
    if (-not (Test-ProfileTarget $serial)) { return $false }
    if ($app.State -eq 'removed') {
        if ($script:DeviceCaps -and $script:DeviceCaps.Sdk -gt 0 -and -not $script:DeviceCaps.CanRestoreExisting) {
            Show-AppMessage (T "AppMgrRestoreAndroid8") (T "AppMgrTitle")
            return $false
        }
        $r = Invoke-AdbUtf8 "-s `"$serial`" shell cmd package install-existing --user 0 $($app.Pkg)" 15000
        if (-not (Test-AdbSuccess $r) -or "$($r.Output)" -notmatch 'installed for user') {
            Complete-Job (T "AppMgrTitle") (T "AppMgrActionFail" @((T 'AppAct_restore'), (Format-ShortText "$($r.Output) $($r.Error)"))) 'warn'
            return $false
        }
    }
    $r = Invoke-AdbUtf8 "-s `"$serial`" shell pm enable --user 0 $($app.Pkg)" 8000
    $ok = ("$($r.Output)" -match 'new state:\s*enabled')
    if ($ok) { Complete-Job (T "AppMgrTitle") (T "AppDoneRestore" @($app.Pkg)) }
    else { Complete-Job (T "AppMgrTitle") (T "AppMgrActionFail" @((T 'AppAct_restore'), (Format-ShortText "$($r.Output) $($r.Error)"))) 'warn' }
    return $ok
}

# --- Window ---
function New-AppListView {
    $list = New-JobsList (T 'AppMgrTitle') @(@((T 'AppColName'), 190), @((T 'AppColPackage'), 270), @((T 'AppColRisk'), 110), @((T 'AppColState'), 110))
    # Virtual list: rows are created only when visible, so thousands of apps filter at once.
    $list.VirtualMode = $true
    return $list
}

function New-AppRow($app) {
    # A system app that no list describes is "not rated", never "low".
    $rated = (-not $app.System -or $null -ne (Get-UadEntry $app.Pkg))
    $risk = switch ($app.Risk) { 'Blocked' { T 'AppRiskBlocked' } 'Warn' { T 'AppRiskHigh' } default { if ($rated) { T 'AppRiskLow' } else { T 'AppRiskUnknown' } } }
    $name = if ($app.Name) { $app.Name } else { [string][char]0x2014 }
    return (New-Object System.Windows.Forms.ListViewItem(, [string[]]@($name, $app.Pkg, $risk, (T "AppState_$($app.State)"))))
}

function Get-SelectedApp($ui) {
    if ($ui.List.SelectedIndices.Count -eq 0) { return $null }
    $i = $ui.List.SelectedIndices[0]
    if ($i -lt 0 -or $i -ge $ui.Shown.Count) { return $null }
    return $ui.Shown[$i]
}

function Update-AppFilter($ui) {
    $selected = Get-SelectedApp $ui
    $ui.List.VirtualListSize = 0
    $ui.Shown = Select-Apps $ui.Apps $ui.Category.SelectedIndex $ui.Search.Text
    $ui.List.VirtualListSize = $ui.Shown.Count
    $ui.List.SelectedIndices.Clear()
    if ($selected) {
        $i = [array]::IndexOf($ui.Shown, $selected)
        if ($i -ge 0) { [void]$ui.List.SelectedIndices.Add($i); $ui.List.EnsureVisible($i) }
    }
    $ui.List.Invalidate()
    if ($ui.Loaded -and -not $ui.Busy) { Set-AppManagerStatus $ui (T 'AppMgrCount' @($ui.Shown.Count, $ui.Apps.Count)) 'Muted' }
    Update-AppDetails $ui
}

function Set-AppManagerStatus($ui, [string]$text, [string]$kind) {
    $ui.Status.Text = $text
    $ui.Status.ForeColor = (Get-AppTheme).Color[$kind]
}

function Update-AppDetails($ui) {
    $app = Get-SelectedApp $ui
    $usable = ($null -ne $app -and -not $ui.Busy -and -not $ui.Failed)
    $installed = ($usable -and $app.State -ne 'removed')
    foreach ($id in 'perms', 'log', 'export', 'name', 'stop', 'doze', 'clear', 'uninstall') { $ui.Buttons[$id].Enabled = $installed }
    $ui.Buttons.disable.Enabled = ($installed -and $app.State -eq 'enabled')
    $ui.Buttons.restore.Enabled = ($usable -and $app.State -ne 'enabled')
    if (-not $app) {
        $ui.Title.Text = T 'AppPickOne'
        $ui.Info.Text = ''
        return
    }
    $ui.Title.Text = if ($app.Name) { "$($app.Name) $([char]0x00B7) $($app.Pkg)" } else { $app.Pkg }
    $risk = Get-PackageRisk $app.Pkg
    $ui.Info.Text = ((@($risk.Reason, (Get-PackageInfoLine $app.Pkg)) | Where-Object { $_ }) -join ' ')
    if ($usable) { Request-AppVersion $ui $app }
}

function Request-AppVersion($ui, $app) {
    if ($app.State -eq 'removed') { return }
    if ($app.Version) { $ui.Title.Text += " $([char]0x00B7) $($app.Version)"; return }
    Stop-AsyncCalls 'app-version'
    [void](Start-AdbAsync 'app-version' "-s `"$($ui.Serial)`" shell `"dumpsys package $($app.Pkg) | grep -m1 versionName`"" 6000 {
        param($reply, $ctx)
        if ($ctx.Ui.Form.IsDisposed -or $reply.Output -notmatch 'versionName=(\S+)') { return }
        $ctx.App.Version = $matches[1]
        if ([object]::ReferenceEquals((Get-SelectedApp $ctx.Ui), $ctx.App)) { $ctx.Ui.Title.Text += " $([char]0x00B7) $($ctx.App.Version)" }
    } @{ Ui = $ui; App = $app })
}

function Start-AppListParse($reply, $ui) {
    if (-not $reply.Success -or $ui.Form.IsDisposed) { Complete-AppList $reply $ui; return }
    # Bind input as data. The worker only receives the parser and read-only snapshots, never controls.
    $code = 'param($data)' + "`n"
    foreach ($name in 'ConvertFrom-PackageSection','ConvertFrom-AppListText','Get-PackageRisk','T') {
        $code += "function $name {" + (Get-Item "function:$name").Definition + "}`n"
    }
    $code += '$script:UadList=$data.Uad; $script:AppLabels=$data.Labels; $script:CriticalPackages=$data.Critical; $script:WarnPackagePatterns=$data.Warn; $script:Strings=$data.Strings; $script:Lang=$data.Lang; @{ Apps = ConvertFrom-AppListText $data.Text }'
    $data = @{ Text = $reply.Output; Uad = $script:UadList; Labels = $script:AppLabels; Critical = $script:CriticalPackages
               Warn = $script:WarnPackagePatterns; Strings = $script:Strings; Lang = $script:Lang }
    if (-not (Start-ScriptAsync 'apps-parse' $code 20000 {
        param($result, $ctx)
        if ($result.Success) { $result.Parsed = $true; $result.Apps = $result.Items[0].Apps }
        Complete-AppList $result $ctx.Ui
    } @{ Ui = $ui } $data)) { Complete-AppList (New-AdbReply $false '' (T 'ReadInterrupted')) $ui }
}

function Request-AppList($ui) {
    if ($ui.Busy) { return }
    $script:ReadingApps = $ui
    $ui.Busy = $true
    $ui.Refresh.Enabled = $false
    Set-AppManagerStatus $ui (T 'AppMgrLoading') 'Muted'
    Update-AppDetails $ui
    if (-not (Start-AdbAsync 'apps' "-s `"$($ui.Serial)`" shell `"$($script:AppListCmd)`"" 20000 { param($reply, $ctx) Start-AppListParse $reply $ctx.Ui } @{ Ui = $ui })) {
        Complete-AppList (New-AdbReply $false '' (T 'NoAdbConnected')) $ui
    }
}

function Complete-AppList($reply, $ui) {
    if ($script:ReadingApps -eq $ui) { $script:ReadingApps = $null }
    if ($ui.Form.IsDisposed) { return }
    $ui.Busy = $false
    $ui.Refresh.Enabled = $true
    $apps = $null
    if ($reply.Success) {
        if ($reply.Parsed) { $apps = $reply.Apps } else { $apps = ConvertFrom-AppListText $reply.Output }
    }
    if ($null -eq $apps) {
        # The previous list stays visible, but nothing can be done with outdated data.
        $ui.Failed = $true
        $why = if ($reply.Error) { Format-ShortText $reply.Error } elseif ($reply.Success) { T 'AppMgrPartial' } else { T 'NotVerified' }
        Set-AppManagerStatus $ui (T 'AppMgrLoadFail' @($why)) 'Danger'
        Update-AppDetails $ui
        return
    }
    $ui.Failed = $false
    $ui.Loaded = $true
    $ui.Apps = $apps
    Update-AppFilter $ui
}

function Invoke-AppButton($ui, [string]$id) {
    $app = Get-SelectedApp $ui
    if (-not $app) { return }
    $serial = $ui.Serial
    switch ($id) {
        'perms'   { if (Test-ProfileTarget $serial) { Show-AppPermissionsDialog $serial $app.Pkg } }
        'doze'    { if (Test-ProfileTarget $serial) { Switch-DozeWhitelist $serial $app.Pkg } }
        'log'     { Save-AppLogcat $serial $app.Pkg }
        'export'  { [void](Export-PackageApk $serial $app.Pkg) }
        'name'    { Show-AppLabel $ui $app }
        'restore' { if (Restore-App $serial $app) { Request-AppList $ui } }
        default   { if ((Invoke-AppAction $serial $app.Pkg $id) -and $id -in 'disable', 'uninstall') { Request-AppList $ui } }
    }
}

function Show-AppLabel($ui, $app) {
    if (-not (Find-Aapt2)) { Show-AppMessage (T 'AppNameNoTool') (T 'AppMgrTitle'); return }
    $label = Invoke-NamedOperation (T 'AppNameReading' @($app.Pkg)) { Read-AppLabel $ui.Serial $app.Pkg }
    if (-not $label) { Set-AppManagerStatus $ui (T 'AppNameFail' @($app.Pkg)) 'Warning'; return }
    Save-AppLabel $app.Pkg $label
    $app.Name = $label
    $ui.List.Invalidate()
    Update-AppDetails $ui
}

function New-AppActionRow($ui, [string]$caption, [object[]]$buttons) {
    # One group of buttons: caption, then @(id, text key, kind) entries.
    $row = @()
    foreach ($b in $buttons) {
        $button = New-AppButton (T $b[1]) $b[2]
        $button.Tag = $b[0]
        $button.Add_Click({ param($s, $e) Invoke-AppButton $s.FindForm().Tag ([string]$s.Tag) })
        $ui.Buttons[$b[0]] = $button
        $row += $button
    }
    $label = New-AppLabel $caption 'Muted'
    $label.Anchor = 'Left'
    Add-GridRow $ui.Actions @($label, (New-ButtonRow $row -Left -NoWrap))
}

function New-AppManagerForm([string]$serial, [int]$category) {
    $form = New-AppForm "$(T 'AppMgrTitle') $([char]0x2014) $($script:ActiveModel)" 760 600 -Resizable
    $form.MinimumSize = New-Object System.Drawing.Size(600, 480)
    $ui = @{
        Form = $form; Serial = $serial; Apps = @(); Shown = @(); Busy = $false; Failed = $false; Loaded = $false; Buttons = @{}
        Search   = New-AppTextBox (T 'AppMgrFilterLbl')
        Category = New-AppComboBox (T 'AppColState') @((T "AppMgrCatUser"), (T "AppMgrCatSystem"), (T "AppMgrCatDisabled"), (T "AppMgrCatAll"), (T "AppMgrCatUninstalled")) $category
        Refresh  = New-AppButton (T 'BtnRefresh')
        List     = New-AppListView
        Status   = New-AppLabel (T 'AppMgrLoading') 'Muted'
        Title    = New-AppLabel (T 'AppPickOne') 'Bold'
        Info     = New-AppLabel ''
        Actions  = New-AppGrid @('110', '100%') 'Top'
    }
    $top = New-AppGrid @('auto', '100%', '200', 'auto') 'Top'
    $find = New-AppLabel (T 'AppMgrFilterLbl')
    $find.UseMnemonic = $true
    $find.Anchor = 'Left'
    $ui.Search.Anchor = 'Left, Right'
    $ui.Category.Anchor = 'Left, Right'
    Add-GridRow $top @($find, $ui.Search, $ui.Category, $ui.Refresh)
    $ui.Info.AutoSize = $false
    $ui.Info.AutoEllipsis = $true
    $ui.Info.Dock = 'Fill'
    New-AppActionRow $ui (T 'AppGrpInfo') @(@('perms', 'AppMgrBtnPerms', 'Secondary'), @('log', 'AppMgrBtnAppLog', 'Secondary'), @('export', 'AppMgrBtnPull', 'Secondary'), @('name', 'AppBtnName', 'Secondary'))
    New-AppActionRow $ui (T 'AppGrpState') @(@('stop', 'AppMgrBtnForceStop', 'Secondary'), @('doze', 'AppMgrBtnDoze', 'Secondary'), @('restore', 'AppMgrBtnRestore', 'Secondary'))
    New-AppActionRow $ui (T 'AppGrpRisk') @(@('disable', 'AppMgrBtnDisable', 'Danger'), @('clear', 'AppMgrBtnClear', 'Danger'), @('uninstall', 'AppMgrBtnUninstall', 'Danger'))
    $grid = New-AppGrid @('100%')
    Add-GridRow $grid @($top)
    Add-GridRow $grid @($ui.List) '100%'
    Add-GridRow $grid @($ui.Status)
    Add-GridRow $grid @($ui.Title)
    Add-GridRow $grid @($ui.Info) '40'
    Add-GridRow $grid @($ui.Actions)
    $ui.Uad = New-AppButton (T 'AppMgrBtnUad')
    $close = New-AppButton (T 'BtnClose')
    $close.DialogResult = 'Cancel'
    $form.Controls.Add($grid)
    $form.Controls.Add((New-ButtonRow @($ui.Uad, $close)))
    $form.CancelButton = $close
    $form.Tag = $ui
    return $form
}

function Update-AppRisks($ui) {
    # After the UAD list was downloaded: the same apps, new ratings and descriptions.
    foreach ($app in $ui.Apps) {
        $app.Risk = (Get-PackageRisk $app.Pkg).Level
        $u = Get-UadEntry $app.Pkg
        $app.Info = if ($u) { [string]$u.Description } else { '' }
    }
    Update-AppFilter $ui
}

function Show-AppManagerDialog([int]$initialCategory = 0) {
    $serial = Get-RequiredSerial (T "AppMgrTitle")
    if (-not $serial) { return }
    [void](Import-UadList)
    Import-AppLabels
    $form = New-AppManagerForm $serial $initialCategory
    $ui = $form.Tag
    $ui.List.Add_RetrieveVirtualItem({ param($s, $e) $e.Item = New-AppRow $s.FindForm().Tag.Shown[$e.ItemIndex] })
    $ui.List.Add_SelectedIndexChanged({ Update-AppDetails $ui })
    $filterTimer = New-Object Windows.Forms.Timer
    $filterTimer.Interval = 150
    $filterTimer.Add_Tick({ $filterTimer.Stop(); Update-AppFilter $ui })
    $ui.Search.Add_TextChanged({ $filterTimer.Stop(); $filterTimer.Start() })
    $ui.Category.Add_SelectedIndexChanged({ Update-AppFilter $ui })
    $ui.Refresh.Add_Click({ Request-AppList $ui })
    $ui.Uad.Add_Click({ Update-UadList; Update-AppRisks $ui })
    $form.Add_KeyDown({
        param($s, $e)
        if ($e.Control -and $e.KeyCode -eq 'F') { [void]$ui.Search.Focus(); $ui.Search.SelectAll(); $e.SuppressKeyPress = $true }
        if ($e.KeyCode -eq 'F5' -and -not $ui.Busy) { Request-AppList $ui; $e.SuppressKeyPress = $true }
    })
    $form.Add_Shown({ [void]$ui.Search.Focus(); Request-AppList $ui })
    try { [void](Show-AppDialog $form) }
    finally { $filterTimer.Dispose(); $script:ReadingApps = $null; Stop-AsyncCalls 'app*'; $form.Dispose() }
}

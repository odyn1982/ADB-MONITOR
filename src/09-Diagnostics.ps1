# --- Diagnostics: what is wrong with the connection, logs and reports in one window ---
function Get-ConnectionChecks {
    # Ordered from the computer to the phone, so the first problem on the list is the one to fix.
    $found = [bool]($script:AdbPath -and [IO.File]::Exists($script:AdbPath))
    $version = if ($found) { Get-ToolVersion $script:AdbPath } else { '' }
    $checks = @(@{ State = $(if ($found) { 'ok' } else { 'error' }); Text = $(if ($found) { T 'DiagAdbFound' @($(if ($version -eq 'detected') { Split-Path $script:AdbPath -Parent } else { $version })) } else { T 'AdbMissingShort' }) })
    if ($found) {
        $server = switch ($script:LastProbeResult) { 'ok' { 'ok' } '' { 'warn' } default { 'error' } }
        $checks += @{ State = $server; Text = (T $(switch ($server) { 'ok' { 'DiagServerOk' } 'warn' { 'DiagServerWait' } default { 'DiagServerBad' } })) }
    }
    if ($script:LastState -eq 'device') { $checks += @{ State = 'ok'; Text = (T 'DiagPhoneOk' @($script:ActiveModel, (Get-AdbTransport $script:ActiveSerial))) } }
    elseif ($found) { $checks += @{ State = $(if ($script:LastState -in 'none', 'missing', 'init', 'lost', 'retry') { 'warn' } else { 'error' }); Text = $(if ($script:StatusText) { $script:StatusText } else { T 'StateNoPhone' }) } }
    if ($script:LastAdbTimeout) { $checks += @{ State = 'warn'; Text = (T 'DiagTimeout' @($script:LastAdbTimeout.ToString('HH:mm'))) } }
    if ($script:AdbRestarts) { $checks += @{ State = 'warn'; Text = (T 'DiagRestarts' @($script:AdbRestarts)) } }
    return $checks
}

function Update-ConnectionChecks($ui) {
    $checks = @(Get-ConnectionChecks)
    for ($i = 0; $i -lt $ui.Checks.Count; $i++) {
        $has = ($i -lt $checks.Count)
        Set-TextIfChanged $ui.Checks[$i] $(if ($has) { "$(Get-ResultMark $checks[$i].State) $($checks[$i].Text)" } else { '' })
        $ui.Checks[$i].Visible = ($has -or $i -lt 4)
        if ($has) { $ui.Checks[$i].ForeColor = (Get-AppTheme).Color[@{ ok = 'Success'; warn = 'Warning'; error = 'Danger' }[$checks[$i].State]] }
    }
    Set-TextIfChanged $ui.Live $(if ($script:LogcatProcess) { T 'DiagLiveStop' } else { T 'DiagLiveStart' })
}

function Save-ChosenLog($ui) {
    # Whole system, or only the app typed or picked in the list.
    $pkg = $ui.App.Text.Trim()
    if ($ui.App.SelectedIndex -eq 0 -or -not $pkg -or $pkg -eq (T 'DiagAllApps')) { Save-LogcatSnapshot ($ui.Range.SelectedIndex -eq 0); return }
    $serial = Get-RequiredSerial (T 'AppLogTitle')
    if (-not $serial) { return }
    if ($pkg -notmatch '^[A-Za-z0-9_.]+$') { Show-AppMessage (T 'DiagBadPackage') (T 'DiagWindowTitle'); return }
    Save-AppLogcat $serial $pkg ($ui.Range.SelectedIndex -eq 0)
}

function Request-UserPackages($ui) {
    if (-not $script:ActiveSerial) { return }
    [void](Start-AdbAsync 'diag-apps' "-s `"$($script:ActiveSerial)`" shell pm list packages --user 0 -3" 10000 {
        param($reply, $ctx)
        if (-not $reply.Success -or $ctx.Ui.Form.IsDisposed) { return }
        foreach ($p in ((ConvertFrom-PackageSection $reply.Output) | Sort-Object)) { [void]$ctx.Ui.App.Items.Add($p) }
    } @{ Ui = $ui })
}

function New-DiagnosticsForm {
    $form = New-AppForm (T 'DiagWindowTitle') 560 0
    $ui = @{
        Form = $form; Checks = @(1..5 | ForEach-Object { New-AppLabel '' })
        App     = New-AppComboBox (T 'DiagApp') @((T 'DiagAllApps')) 0
        Range   = New-AppComboBox (T 'DiagRange') @((T 'DiagRangeErr'), (T 'DiagRangeAll')) 0
        Crash   = New-AppCheckBox (T 'MenuCrashWatch') $script:CrashWatchEnabled
        Restart = New-AppButton (T 'DiagRestartAdb') 'Secondary' { param($s, $e) Restart-AdbServer; Update-ConnectionChecks $s.FindForm().Tag }
        Save    = New-AppButton (T 'DiagSaveLog') 'Primary' { param($s, $e) Save-ChosenLog $s.FindForm().Tag }
        Live    = New-AppButton (T 'DiagLiveStart') 'Secondary' { param($s, $e) Toggle-LiveLogcat; Update-ConnectionChecks $s.FindForm().Tag }
    }
    $ui.App.DropDownStyle = 'DropDown'
    $grid = New-AppGrid @('100%') 'Top'
    Add-GridRow $grid @((New-AppLabel (T 'DiagSecConnection') 'Bold'))
    foreach ($l in $ui.Checks) { $l.MaximumSize = New-Object System.Drawing.Size(520, 0); $l.Margin = New-Object System.Windows.Forms.Padding(8, 2, 0, 2); Add-GridRow $grid @($l) }
    Add-GridRow $grid @((New-ButtonRow @($ui.Restart) -Left))
    Add-GridRow $grid @((New-AppLabel (T 'DiagSecLogs') 'Bold'))
    $filter = New-AppGrid @('auto', '60%', 'auto', '40%') 'Top'
    $lblApp = New-AppLabel (T 'DiagApp')
    $lblRange = New-AppLabel (T 'DiagRange')
    $lblApp.Anchor = 'Left'
    $lblRange.Anchor = 'Left'
    Add-GridRow $filter @($lblApp, $ui.App, $lblRange, $ui.Range)
    Add-GridRow $grid @($filter)
    $folder = New-AppButton (T 'DiagOpenLogs') 'Secondary' { Open-LogsFolder }
    Add-GridRow $grid @((New-ButtonRow @($ui.Save, $ui.Live, $folder) -Left))
    Add-GridRow $grid @($ui.Crash)
    Add-GridRow $grid @((New-AppLabel (T 'DiagSecReports') 'Bold'))
    $bug = New-AppButton (T 'DiagBugreport') 'Secondary' { Start-Bugreport }
    $own = New-AppButton (T 'DiagOwnReport') 'Secondary' { Save-Diagnostics }
    Add-GridRow $grid @((New-ButtonRow @($bug, $own) -Left))
    $close = New-AppButton (T 'BtnClose')
    $close.DialogResult = 'Cancel'
    $form.Controls.Add($grid)
    $form.Controls.Add((New-ButtonRow @($close)))
    $form.CancelButton = $close
    $form.ActiveControl = $close
    $form.Tag = $ui
    return $form
}

function Show-DiagnosticsDialog {
    $form = New-DiagnosticsForm
    $ui = $form.Tag
    $ui.Crash.Add_CheckedChanged({ Set-CrashWatch $ui.Crash.Checked })
    $tick = New-Object System.Windows.Forms.Timer
    $tick.Interval = 1000
    $tick.Tag = $ui
    $tick.Add_Tick({ param($s, $e) Update-ConnectionChecks $s.Tag })
    $form.Add_Shown({ Request-UserPackages $ui })
    try {
        Update-ConnectionChecks $ui
        $tick.Start()
        [void](Show-AppDialog $form)
    } finally { $tick.Dispose(); Stop-AsyncCalls 'diag-apps'; $form.Dispose() }
}

# --- Running jobs and their results (one list for every kind of work, one place to stop it) ---
function Add-JobResult([string]$text, [string]$state = 'ok', [string]$file = '', [string]$serial = $script:JobSerial) {
    # History of the last 20 results. Only the text the user saw is kept, never the command itself.
    if ($script:RecentJobs -isnot [Collections.Queue]) { return }
    if ($serial) { $text = "[$serial] $text" }
    $script:RecentJobs.Enqueue(@{ Text = $text; State = $state; File = $file; Serial = $serial; When = Get-Date })
    while ($script:RecentJobs.Count -gt 20) { [void]$script:RecentJobs.Dequeue() }
}

function Complete-Job([string]$title, [string]$body, [string]$state = 'ok', [string]$file = '', [string]$serial = $script:JobSerial) {
    # state: ok, warn, error, stopped. The balloon disappears, the history entry stays.
    Add-JobResult "$title $([char]0x2014) $body" $state $file $serial
    $icon = switch ($state) { 'ok' { 'Info' } 'error' { 'Error' } default { 'Warning' } }
    Show-Balloon $title $body ([System.Windows.Forms.ToolTipIcon]$icon)
}

function Get-JobName([string]$kind) {
    if ($script:Strings['EN'].ContainsKey("Job_$kind")) { return (T "Job_$kind") }
    return $kind
}

function New-RunningJob([string]$id, [string]$kind, [string]$detail, $started, [bool]$canCancel, $ref, [bool]$blocks = $true) {
    # Blocks: closing the program would lose the result, so the user is asked first.
    $text = Get-JobName $kind
    $serial = if ($ref.Ctx.Serial) { $ref.Ctx.Serial } elseif ($ref.Serial) { $ref.Serial }
              elseif ($id -eq 'screenrec') { $script:ScreenRecSerial } elseif ($id -eq 'gnirehtet') { $script:GnirehtetSerial }
              elseif ($id -eq 'logcat') { $script:LogcatSerial }
    if ($serial) { $text = "[$serial] $text" }
    if ($detail) { $text += ": $detail" }
    $seconds = if ($started) { [int]((Get-Date) - $started).TotalSeconds } else { 0 }
    return @{ Id = $id; Serial = $serial; Kind = $kind; Text = $text; Seconds = $seconds; CanCancel = $canCancel; Ref = $ref; Blocks = $blocks }
}

function Get-ChainDetail($task) {
    $total = $task.ArgList.Count
    if ($task.Kind -eq 'push') {
        $index = $task.Index
        if ($task.Ctx.Parts) { $total = $task.Ctx.Leafs.Count; $index = [int][Math]::Floor($index / 2) }
        $leaf = [string]$task.Ctx.Leafs[[Math]::Min($index, $total - 1)]
        if ($total -gt 1) { return "$leaf ($(T 'JobProgress' @(($index + 1), $total)))" }
        return $leaf
    }
    if ($task.Ctx.Name) { return [string]$task.Ctx.Name }
    if ($task.Ctx.Pkg) { return [string]$task.Ctx.Pkg }
    if ($task.Ctx.Local) { return (Split-Path ([string]$task.Ctx.Local) -Leaf) }
    return [string]$task.Ctx.Kind
}

function Get-RunningJobs {
    $jobs = @()
    foreach ($task in $script:BgTasks.ToArray()) {
        # An interrupted sideload or installation can leave the phone in a bad state, so it has no "Stop".
        $jobs += New-RunningJob $task.Id $task.Kind (Get-ChainDetail $task) $task.Created ($task.Kind -in 'push', 'apkpull', 'recpull' -and -not ($task.Ctx.Parts -and $task.Index % 2)) $task
    }
    foreach ($run in $script:ToolRuns.ToArray()) {
        if ($run.Kind -eq 'mirror') { continue }
        $jobs += New-RunningJob $run.Id $run.Kind $run.Name $run.Started $true $run
    }
    if ($script:ScreenRecProcess) { $jobs += New-RunningJob 'screenrec' 'screenrec' '' $script:ScreenRecStarted $true $null }
    elseif (Test-AsyncPending 'rec:*') { $jobs += New-RunningJob 'screenrec' 'recpull' '' $null $false $null }
    if ($script:PendingDrops.Count) { $jobs += New-RunningJob 'drops' 'drops' '' $null $true $null }
    if ($script:LogcatProcess) { $jobs += New-RunningJob 'logcat' 'logcat' '' $script:LogcatStarted $true $null $false }
    if ($script:GnirehtetProcess) { $jobs += New-RunningJob 'gnirehtet' 'gnirehtet' '' $script:GnirehtetStarted $true $null $false }
    return $jobs
}

function Test-JobsRunning { return (@(Get-RunningJobs).Count -gt 0) }

function Stop-RunningJob([string]$id) {
    $job = Get-RunningJobs | Where-Object { $_.Id -eq $id } | Select-Object -First 1
    if (-not $job -or -not $job.CanCancel) { return $false }
    switch ($job.Id) {
        'screenrec' { Stop-ScreenRecord $false; return $true }
        'logcat'    { Stop-LiveLogcat $false; return $true }
        'gnirehtet' { Stop-Gnirehtet $true; return $true }
        'drops'     { $script:PendingDrops.Clear(); return $true }
    }
    if ($script:ToolRuns.Contains($job.Ref)) { Stop-ToolRun $job.Ref; return $true }
    try {
        $job.Ref.Cancelled = $true
        if ($job.Ref.Proc -and -not $job.Ref.Proc.HasExited) { $job.Ref.Proc.Kill() }
        return $true
    } catch { Write-AppLog 'Stop job' $_; return $false }
}

function Get-BusyText {
    $names = @(Get-RunningJobs | ForEach-Object { $_.Text })
    if ($names.Count -eq 0) { return (T 'BgBusyUpdate') }
    return (T 'BusyJobs' @($names -join ', '))
}

function Show-BusyMessage {
    Show-Balloon 'ADB Monitor' (Get-BusyText) ([System.Windows.Forms.ToolTipIcon]::Warning)
}

# --- Completion of background adb jobs ---
function Get-ChainError($result, [int]$max = 160) {
    if (-not $result) { return '' }
    return (Format-ShortText ([string]$result.Text) $max)
}

function Test-ChainOk($task, $results) {
    return ($results.Count -eq $task.ArgList.Count -and @($results | Where-Object { $null -eq $_.ExitCode -or $_.ExitCode -ne 0 }).Count -eq 0)
}

function Complete-AdbChain($task) {
    $previous = $script:JobSerial
    $script:JobSerial = $task.Ctx.Serial
    try {
    $ctx = $task.Ctx
    $results = @($task.Results | ForEach-Object { $_ })
    if ($task.Kind -eq 'push' -and $ctx.Parts) {
        $results = @(Get-PushResults $ctx $results)
    }
    if ($ctx.TempDir) { Remove-TempDirSafe $ctx.TempDir }
    if ($task.Cancelled) { Complete-CancelledChain $task $results; return }
    switch ($task.Kind) {
        "push"     { Complete-PushJob $ctx $results }
        "apk"      { Complete-ApkJob $task $results }
        "bundle"   { Complete-BundleJob $task $results }
        "sideload" { Complete-SideloadJob $task $results }
        "recpull"  { Complete-RecordingJob $ctx ($results | Select-Object -First 1) }
        "apkpull"  { Complete-ApkExportJob $ctx $results }
        "bridge"   { Start-DelayedCall 'bridge-check' 800 { param($reply, $ctx) if (Test-CallTarget $ctx) { Request-BridgeStatus $false $ctx.Kind } } $ctx }
        default    {
            if (Test-ChainOk $task $results) { Add-JobResult "$(Get-JobName $task.Kind) $([char]0x2014) $(T 'ProcessDone')" 'ok' }
            else { Add-JobResult "$(Get-JobName $task.Kind) $([char]0x2014) $(T 'NotVerified')" 'warn' }
        }
    }
    } finally { $script:JobSerial = $previous }
}

function Complete-CancelledChain($task, $results) {
    # Nothing half-finished stays behind: neither on the computer nor on the phone.
    $ctx = $task.Ctx
    if ($task.Kind -eq 'recpull') { Remove-FileQuiet @($ctx.Local) }
    if ($task.Kind -eq 'apkpull') { Remove-ApkExport $ctx }
    if ($task.Kind -eq 'push') {
        $done = @($results | Where-Object { Test-AdbTransferOk $_ }).Count
        if ($done) { Request-MediaScan $ctx $results }
        # Only the file that was being copied; one that is complete stays.
        if (-not $ctx.Parts -and $results.Count -and -not (Test-AdbTransferOk $results[-1])) { Remove-PartialPush $ctx ($results.Count - 1) }
    }
    $body = switch ($task.Kind) {
        'recpull' { T 'RecPullKept' @((T 'OperationStopped'), $ctx.Remote) }
        'push'    { T 'PushDoneBody' @($done, $ctx.Leafs.Count) }
        default   { Get-ChainDetail $task }
    }
    Complete-Job (T 'JobStopped' @((Get-JobName $task.Kind))) $body 'stopped'
}

function Get-PushResults($ctx, $steps) {
    for ($i = 0; $i -lt $ctx.Leafs.Count; $i++) {
        $upload = $steps[2 * $i]
        $publish = $steps[2 * $i + 1]
        if ((Test-AdbTransferOk $upload) -and $null -ne $publish.ExitCode -and $publish.ExitCode -eq 0 -and
            $publish.Text -match '(?m)^ADB_MONITOR_PUBLISHED\s*$') { $upload; continue }
        if ($upload) { Remove-PartialPush $ctx $i }
        $reason = if ($publish.Text) { $publish.Text } elseif ($upload.ExitCode -ne 0) { $upload.Text } else { T 'NotVerified' }
        if ($ctx.Directories[$i] -and $upload) { $reason = "$reason $($ctx.Parts[$i])" }
        @{ ExitCode = -1; Text = $reason }
    }
}

function Remove-PartialPush($ctx, [int]$index) {
    if (-not $ctx.Parts -or $index -lt 0 -or $index -ge $ctx.Parts.Count -or $ctx.Directories[$index]) { return }
    $part = $ctx.Parts[$index]
    if ($part -cnotmatch '^/sdcard/Download/\.adb-monitor-[0-9a-f]{32}\.part$') { return }
    [void](Start-AdbAsync "rm:$part" "-s `"$($ctx.Serial)`" shell `"rm -f '$part'`"" 5000 { param($reply, $ctx) })
}

function Complete-PushJob($ctx, $results) {
    $bad = @($results | Where-Object { -not (Test-AdbTransferOk $_) })
    $ok = $results.Count - $bad.Count
    if ($ok) { Request-MediaScan $ctx $results }
    if ($bad.Count -eq 0 -and $ok) { Complete-Job (T "PushDoneTitle") (T "PushDoneBody" @($ok, $results.Count)) }
    elseif ($ok) { Complete-Job (T "PushDoneTitle") ((T "PushDoneBody" @($ok, $results.Count)) + " " + (Get-ChainError $bad[-1])) 'warn' }
    else { Complete-Job (T "PushErrTitle") (T "PushErrBody" @((Get-ChainError ($results | Select-Object -Last 1)))) 'error' }
}

function Request-MediaScan($ctx, $results) {
    # Makes new photos and music visible in the phone's gallery. The result is not needed.
    $commands = @()
    for ($i = 0; $i -lt $results.Count; $i++) {
        if (-not (Test-AdbTransferOk $results[$i])) { continue }
        $uri = [System.Uri]::EscapeDataString([string]$ctx.Leafs[$i]).Replace("'", "%27")
        $commands += "am broadcast -a android.intent.action.MEDIA_SCANNER_SCAN_FILE -d 'file:///sdcard/Download/$uri'"
    }
    for ($i = 0; $i -lt $commands.Count; $i += 20) {
        $part = $commands[$i..([Math]::Min($i + 19, $commands.Count - 1))] -join '; '
        [void](Start-AdbAsync "scan:$($ctx.Serial):$i" "-s `"$($ctx.Serial)`" shell `"$part`"" 20000 { param($reply, $ctx) })
    }
}

function Complete-ApkJob($task, $results) {
    $first = $results | Select-Object -First 1
    if (-not $first -or $first.ExitCode -ne 0 -or [string]$first.Text -cnotmatch '(?m)^Success\s*$') {
        Complete-Job (T "ApkErrTitle") (T "ApkErrBody" @($task.Ctx.Name, (Get-ChainError $first))) 'error'
        return
    }
    # Optional OBB data (XAPK): every push after the install must be verified too
    $expected = @($task.ArgList | Where-Object { $_ -match ' push ' }).Count
    $pushed = @($results | Select-Object -Skip 1 | Where-Object { [string]$_.Args -match ' push ' -and (Test-AdbTransferOk $_) }).Count
    if ($pushed -lt $expected) { Complete-Job (T "ApkDoneTitle") (T "ApkObbFail" @($task.Ctx.Name)) 'warn' }
    else { Complete-Job (T "ApkDoneTitle") (T "ApkDoneBody" @($task.Ctx.Name)) }
}

function Complete-BundleJob($task, $results) {
    if (Test-ChainOk $task $results) { Complete-Job (T "ApkDoneTitle") (T "ApkDoneBody" @($task.Ctx.Name)); return }
    Complete-Job (T "ApkErrTitle") (T "ApkErrBody" @($task.Ctx.Name, (Get-ChainError ($results | Select-Object -Last 1) 200))) 'error'
}

function Complete-SideloadJob($task, $results) {
    if (Test-ChainOk $task $results) { Complete-Job (T "SideloadTitle") (T "SideloadDone" @($task.Ctx.Name)) }
    else { Complete-Job (T "SideloadTitle") (T "SideloadFail" @((Get-ChainError ($results | Select-Object -Last 1)))) 'warn' }
}

function Complete-RecordingJob($ctx, $result) {
    $local = [string]$ctx.Local
    $size = if ($local -and [IO.File]::Exists($local)) { [IO.FileInfo]::new($local).Length } else { 0 }
    if (-not (Test-AdbTransferOk $result) -or $size -le 1024) {
        Remove-FileQuiet @($local)
        Complete-Job (T "RecErrTitle") (T "RecPullKept" @((Get-ChainError $result 120), $ctx.Remote)) 'warn'
        return
    }
    # The copy on the phone is deleted only when both files have the same size.
    $cmd = "[ `$(stat -c %s '$($ctx.Remote)') = $size ] && rm -f '$($ctx.Remote)'"
    [void](Start-AdbAsync "rm:$($ctx.Remote)" "-s `"$($ctx.Serial)`" shell `"$cmd`"" 5000 { param($reply, $ctx) })
    Complete-Job (T "RecSavedTitle") (T "RecSavedBody" @((Split-Path $local -Leaf), (Format-FileSize $size))) 'ok' $local
}

function Remove-ApkExport($ctx) {
    # Never leave truncated APKs that look valid
    Remove-FileQuiet @($ctx.Targets)
    if ($ctx.SubDir -and (Test-Path -LiteralPath $ctx.SubDir)) { Remove-Item -LiteralPath $ctx.SubDir -Recurse -Force -ErrorAction SilentlyContinue }
}

function Complete-ApkExportJob($ctx, $results) {
    $targets = @($ctx.Targets)
    $good = 0
    for ($i = 0; $i -lt $results.Count; $i++) {
        $file = [string]$targets[$i]
        if ((Test-AdbTransferOk $results[$i]) -and [IO.File]::Exists($file) -and [IO.FileInfo]::new($file).Length -gt 1024) { $good++ }
    }
    if ($targets.Count -eq 0 -or $good -ne $targets.Count) {
        Remove-ApkExport $ctx
        Complete-Job (T "AppExportTitle") (T "AppMgrPullFail" @($ctx.Pkg)) 'error'
        return
    }
    $what = if ($ctx.SubDir) { "$($ctx.SafePkg) ($($targets.Count) APK)" } else { Split-Path ([string]$targets[0]) -Leaf }
    Complete-Job (T "AppExportTitle") (T "AppMgrPullDone" @($what, (Split-Path (Split-Path ([string]$targets[0]) -Parent) -Leaf))) 'ok' ([string]$targets[0])
}

# --- Jobs window ---
function Get-JobRow($job) {
    $time = if ($job.Seconds -ge 60) { "$([int][Math]::Floor($job.Seconds / 60)) min $($job.Seconds % 60) s" } else { "$($job.Seconds) s" }
    return @($job.Text, $time)
}

function Get-ResultMark([string]$state) {
    return [string]$(switch ($state) { 'ok' { [char]0x2713 } 'error' { [char]0x00D7 } default { '!' } })
}

function Update-JobsWindow($ui) {
    $jobs = @(Get-RunningJobs)
    $key = ($jobs | ForEach-Object { $_.Id }) -join '|'
    if ($key -ne $ui.Key) {
        $ui.Key = $key
        $ui.Active.Items.Clear()
        foreach ($job in $jobs) {
            $item = New-Object System.Windows.Forms.ListViewItem(, [string[]](Get-JobRow $job))
            $item.Tag = $job.Id
            [void]$ui.Active.Items.Add($item)
        }
        if ($jobs.Count) { $ui.Active.Items[0].Selected = $true }
    } else {
        for ($i = 0; $i -lt $jobs.Count; $i++) {
            $row = Get-JobRow $jobs[$i]
            for ($c = 0; $c -lt 2; $c++) { if ($ui.Active.Items[$i].SubItems[$c].Text -ne $row[$c]) { $ui.Active.Items[$i].SubItems[$c].Text = $row[$c] } }
        }
    }
    $ui.ActiveTitle.Text = if ($jobs.Count) { T 'JobsRunning' @($jobs.Count) } else { T 'JobEmpty' }
    $selected = if ($ui.Active.SelectedIndices.Count) { $jobs[$ui.Active.SelectedIndices[0]] } else { $null }
    $ui.Stop.Enabled = [bool]($selected -and $selected.CanCancel)
    Update-JobsHistory $ui
}

function Update-JobsHistory($ui) {
    $rows = $script:RecentJobs.ToArray()
    $newest = if ($rows.Count) { $rows[-1] } else { $null }
    if ($ui.Loaded -and [object]::ReferenceEquals($ui.Newest, $newest)) { return }
    $ui.Loaded = $true
    $ui.Newest = $newest
    [array]::Reverse($rows)
    $ui.History.Items.Clear()
    foreach ($r in $rows) {
        $item = New-Object System.Windows.Forms.ListViewItem(, [string[]]@(("{0:HH:mm}" -f $r.When), (Get-ResultMark $r.State), $r.Text))
        $item.Tag = $r.File
        $item.ToolTipText = $r.Text
        [void]$ui.History.Items.Add($item)
    }
    if (-not $rows.Count) { [void]$ui.History.Items.Add((New-Object System.Windows.Forms.ListViewItem(, [string[]]@('', '', (T 'HistoryEmpty'))))) }
}

function New-JobsList([string]$name, [object[]]$columns) {
    $list = New-Object System.Windows.Forms.ListView
    $list.Dock = 'Fill'
    $list.View = 'Details'
    $list.FullRowSelect = $true
    $list.MultiSelect = $false
    $list.HideSelection = $false
    $list.ShowItemToolTips = $true
    $list.AccessibleName = $name
    foreach ($c in $columns) { [void]$list.Columns.Add($c[0], [int]$c[1]) }
    return $list
}

function New-JobsForm {
    $title = (T 'MenuJobs').Replace('&', '').TrimEnd([char]0x2026)
    $form = New-AppForm $title 680 430 -Resizable
    $form.MinimumSize = New-Object System.Drawing.Size(480, 360)
    $ui = @{
        Key = '-'; Loaded = $false; Newest = $null
        Active      = New-JobsList (T 'JobEmpty') @(@((T 'JobColName'), 500), @((T 'JobColTime'), 110))
        History     = New-JobsList (T 'JobsHistory') @(@((T 'JobColWhen'), 60), @('', 28), @((T 'JobColResult'), 520))
        ActiveTitle = New-AppLabel (T 'JobEmpty') 'Bold'
        Stop        = New-AppButton (T 'JobCancel')
        Show        = New-AppButton (T 'JobShowFile')
    }
    $grid = New-AppGrid @('100%')
    Add-GridRow $grid @($ui.ActiveTitle)
    Add-GridRow $grid @($ui.Active) '35%'
    Add-GridRow $grid @((New-AppLabel (T 'JobsHistory') 'Bold'))
    Add-GridRow $grid @($ui.History) '65%'
    $close = New-AppButton (T 'BtnClose')
    $close.DialogResult = 'Cancel'
    $ui.Stop.Enabled = $false
    $ui.Show.Enabled = $false
    $form.Controls.Add($grid)
    $form.Controls.Add((New-ButtonRow @($ui.Stop, $ui.Show, $close)))
    $form.CancelButton = $close
    $form.Tag = $ui
    return $form
}

function Show-SelectedResult($ui) {
    if (-not $ui.History.SelectedItems.Count) { return }
    $file = [string]$ui.History.SelectedItems[0].Tag
    if ($file -and (Test-Path -LiteralPath $file)) { Show-SavedLogInExplorer $file }
}

function Show-JobsDialog {
    $form = New-JobsForm
    $ui = $form.Tag
    $ui.Stop.Add_Click({ if ($ui.Active.SelectedItems.Count) { [void](Stop-RunningJob ([string]$ui.Active.SelectedItems[0].Tag)); Update-JobsWindow $ui } })
    $ui.Active.Add_SelectedIndexChanged({ Update-JobsWindow $ui })
    $ui.Show.Add_Click({ Show-SelectedResult $ui })
    $ui.History.Add_DoubleClick({ Show-SelectedResult $ui })
    $ui.History.Add_SelectedIndexChanged({
        $ui.Show.Enabled = ($ui.History.SelectedItems.Count -gt 0 -and $ui.History.SelectedItems[0].Tag -and (Test-Path -LiteralPath ([string]$ui.History.SelectedItems[0].Tag)))
    })
    $tick = New-Object System.Windows.Forms.Timer
    $tick.Interval = 1000
    $tick.Tag = $ui
    $tick.Add_Tick({ param($s, $e) Update-JobsWindow $s.Tag })
    try {
        Update-JobsWindow $ui
        $tick.Start()
        [void](Show-AppDialog $form)
    } finally { $tick.Dispose(); $form.Dispose() }
}

# --- Closing the program ---
function Request-AppExit {
    # Every state can be left in two clicks. Only an update being written to the phone must be waited for.
    if ($script:ExitRequested) { return }
    $jobs = @(Get-RunningJobs | Where-Object { $_.Blocks })
    if ($jobs.Count -eq 0) { Close-AppCleanly; return }
    $list = ($jobs | ForEach-Object { "$([char]0x2022) $((Get-JobRow $_) -join '   ')" }) -join "`r`n"
    $choices = @(@{ Id = 'wait'; Text = (T 'ExitWait'); Kind = 'Primary' })
    $note = ''
    if (@($jobs | Where-Object { $_.Kind -eq 'sideload' }).Count) { $note = "`r`n`r`n" + (T 'ExitSideload') }
    else { $choices += @{ Id = 'stop'; Text = (T 'ExitStop'); Kind = 'Danger' } }
    $choices += @{ Id = 'back'; Text = (T 'ExitBack') }
    switch (Show-ChoiceDialog (T 'ExitTitle') ("$(T 'ExitBody')`r`n`r`n$list$note") $choices 'back') {
        'wait' {
            $script:CloseWhenDone = $true
            Show-Balloon 'ADB Monitor' (T 'ExitWaiting') ([System.Windows.Forms.ToolTipIcon]::Info)
        }
        'stop' { Close-AppCleanly }
        'back' { $script:CloseWhenDone = $false }
    }
}

function Test-CloseWhenDone {
    if (-not $script:CloseWhenDone -or $script:DialogDepth -gt 0) { return }
    if (@(Get-RunningJobs | Where-Object { $_.Blocks }).Count) { return }
    $script:CloseWhenDone = $false
    Close-AppCleanly
}

function Close-AppCleanly {
    # Stops everything started here, gives charging back and ends the message loop.
    if ($script:ExitRequested) { return }
    $script:ExitRequested = $true
    foreach ($t in $timer, $script:BgTimer, $script:AsyncTimer) { if ($t) { $t.Stop() } }
    Stop-AsyncCalls '*'
    Restore-ChargingAtExit
    $steps = @(
        { Stop-DeviceTracker }, { Stop-CrashWatcher }, { Stop-AllToolRuns }, { Stop-Gnirehtet $false },
        { Stop-ToolProcess $script:OtgProcess; $script:OtgProcess = $null }, { Close-AppWindows },
        { if ($script:LogcatProcess) { Stop-LiveLogcat $true } },
        { Close-ScreenRecord },
        { Stop-AllBackgroundAdbTasks }
    )
    # One failing step must not keep the others from running.
    foreach ($step in $steps) { try { & $step } catch { Write-AppLog 'Closing' $_ } }
    [System.Windows.Forms.Application]::Exit()
}

function Close-AppWindows {
    foreach ($f in $script:DropForm, $script:PanelForm) { if ($f) { $f.Dispose() } }
    $script:DropForm = $null
    $script:PanelForm = $null
}

# --- Polling (1.5 s). Runs also while a window is open. ---
function Invoke-BackgroundPoll {
    if ($script:SessionEnding -or $script:UiBusy -or $script:BgPolling -or $script:ExitRequested) { return }
    $script:BgPolling = $true
    try {
        $steps = @{ Jobs = { Update-BackgroundAdbTasks }; Tools = { Update-ExternalTools }; Tracker = { Update-DeviceTracker }; Crashes = { Update-CrashWatcher }; Updates = { Invoke-ScheduledUpdateCheck } }
        foreach ($name in 'Jobs', 'Tools', 'Tracker', 'Crashes', 'Updates') { try { & $steps[$name] } catch { Write-AppLog "Poll $name" $_ } }
    } finally { $script:BgPolling = $false }
    Invoke-PendingDrop
    Test-CloseWhenDone
}

function Invoke-PendingDrop {
    # Files dropped on a window wait here until no dialog is open, and only for the phone they were dropped for.
    if ($script:PendingDrops.Count -eq 0 -or $script:DropBusy -or $script:DialogDepth -gt 0) { return }
    $script:DropBusy = $true
    try {
        $drop = $script:PendingDrops.Dequeue()
        if ($drop.Serial -cne $script:ActiveSerial -or $drop.Generation -ne $script:Generation) {
            Show-Balloon 'ADB Monitor' (T 'PhoneChanged') ([Windows.Forms.ToolTipIcon]::Warning)
        } else { Invoke-DroppedFiles $drop.Files }
    } catch { Write-AppLog 'Dropped files' $_ }
    finally { $script:DropBusy = $false }
}

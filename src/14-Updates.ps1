# --- Update check on GitHub, download, verification and replacement of the program files ---
function Edit-GitHubRepo {
    $val = Show-CommandInputDialog (T "UpdRepoDialogTitle") (T "UpdRepoDialogHint") $script:GitHubRepo {
        param($text)
        $name = ConvertTo-RepoName $text
        if ($name -and -not (Test-GitHubRepoName $name)) { T 'UpdRepoInvalid' }
    }
    if ($null -eq $val) { return $false }
    $name = ConvertTo-RepoName $val
    if (-not $name) { $name = $script:DefaultGitHubRepo }
    # An update runs with the user's rights, so another source needs a deliberate "Yes".
    if ($name -ne $script:DefaultGitHubRepo -and $name -ne $script:GitHubRepo -and -not (Confirm-SafeAction (T 'UpdRepoForeign' @($name)) (T 'UpdTitle'))) { return $false }
    $script:GitHubRepo = $name
    Save-MonitorConfig
    if (-not $script:ConfigSaved) { return $false }
    $msg = if ($name -eq $script:DefaultGitHubRepo) { T "UpdRepoCleared" @($name) } else { T "UpdRepoSaved" @($name) }
    Show-Balloon (T "UpdTitle") $msg ([System.Windows.Forms.ToolTipIcon]::Info)
    return $true
}

function ConvertTo-RepoName([string]$text) {
    return ($text.Trim() -replace '^https?://github\.com/', '' -replace '\.git/?$', '').Trim('/')
}

function ConvertTo-Version4([string]$text) {
    $parts = @(([string]$text).Split('.') | Where-Object { $_ -ne "" })
    if ($parts.Count -eq 0) { throw "empty version" }
    while ($parts.Count -lt 4) { $parts += "0" }
    return [version](($parts[0..3]) -join '.')
}

function Test-NewerVersion([string]$candidate, [string]$current) {
    # Normalized to 4 parts: [version]"2.6.0" must equal [version]"2.6" (Build -1 vs 0)
    try { return ((ConvertTo-Version4 $candidate) -gt (ConvertTo-Version4 $current)) }
    catch { return ($candidate -and $candidate -ne $current) }
}

function Select-UpdateAsset([object[]]$assets) {
    foreach ($pattern in '(?i)adb.?monitor.*\.zip$', '(?i)\.zip$', '(?i)adb.?monitor.*\.ps1$', '(?i)\.ps1$') {
        $found = $assets | Where-Object { $_.name -match $pattern -and $_.browser_download_url } | Select-Object -First 1
        if ($found) { return $found }
    }
    return $null
}

function ConvertFrom-ReleaseReply([string]$json, [string]$repo) {
    $rel = $json | ConvertFrom-Json
    $tag = ([string]$rel.tag_name).Trim()
    $page = "https://github.com/$repo/releases"
    if ([string]$rel.html_url -match '^https://github\.com/') { $page = [string]$rel.html_url }
    return @{
        Release = $rel
        Version = (($tag -replace '^v', '') -replace '[^0-9.].*$', '')
        Page    = $page
        Notes   = [string]$rel.body
        Asset   = (Select-UpdateAsset @($rel.assets))
    }
}

# --- Checking ---
function Start-UpdateCheck([bool]$manual) {
    # manual: the user asked, so every outcome is reported. Otherwise only a newer version is mentioned, once.
    $repo = $script:GitHubRepo
    $request = @{ Uri = "https://api.github.com/repos/$repo/releases/latest"; Headers = @{ Accept = "application/vnd.github+json" } }
    if ($manual) { Show-Balloon (T "UpdTitle") (T "UpdChecking" @($repo)) ([System.Windows.Forms.ToolTipIcon]::Info) }
    [void](Start-HttpAsync 'update' $request 15000 { param($reply, $ctx) Complete-UpdateCheck $reply $ctx } @{ Manual = $manual; Repo = $repo })
}

function Check-GitHubUpdates { Start-UpdateCheck $true }

function Complete-UpdateCheck($reply, $ctx) {
    if (-not $reply.Success) {
        Write-AppLog "Update check: $($reply.Error)"
        if ($ctx.Manual) { Show-UpdateCheckError $reply $ctx.Repo }
        # No network: try again tomorrow instead of in a week.
        else { $script:LastUpdateCheck = (Get-Date).AddDays(-6); Save-MonitorConfig }
        return
    }
    $info = ConvertFrom-ReleaseReply $reply.Text $ctx.Repo
    $newer = Test-NewerVersion $info.Version $script:AppVersion
    $script:UpdateInfo = if ($newer) { $info } else { $null }
    if ($ctx.Manual) {
        if ($newer) { Show-UpdateDialog $info }
        else { Show-AppMessage (T "UpdUpToDate" @($script:AppVersion, $ctx.Repo, $info.Version)) (T "UpdTitle") }
        return
    }
    if ($newer) { Show-Balloon (T "UpdTitle") (T "UpdWeeklyFound" @($info.Version)) ([System.Windows.Forms.ToolTipIcon]::Info) }
}

function Show-UpdateCheckError($reply, [string]$repo) {
    $text = if ($reply.Status -eq 404) { T "UpdNoReleases" @($repo) } else { T "UpdError" @($repo, $reply.Error) }
    $choice = Show-ChoiceDialog (T "UpdTitle") $text @(@{ Id = 'page'; Text = (T 'BtnOpenPage') }, @{ Id = ''; Text = (T 'BtnClose'); Kind = 'Primary' }) ''
    if ($choice -eq 'page') { Start-Process "https://github.com/$repo/releases" }
}

function Invoke-ScheduledUpdateCheck {
    # Only after the user agreed; at most one request a week, never in the first minute after start.
    if ($script:UpdateCheckMode -ne 'weekly' -or $script:DialogDepth -gt 0) { return }
    if (((Get-Date) - $script:AppStarted).TotalSeconds -lt 60 -or ((Get-Date) - $script:LastUpdateCheck).TotalDays -lt 7) { return }
    $script:LastUpdateCheck = Get-Date
    Save-MonitorConfig
    Start-UpdateCheck $false
}

function Set-UpdateConsent([bool]$weekly) {
    $script:UpdateCheckMode = if ($weekly) { 'weekly' } else { 'off' }
    Save-MonitorConfig
}

function Show-UpdateDialog($info) {
    while ($true) {
        $buttons = @()
        if ($info.Asset) { $buttons += @{ Id = 'update'; Text = (T 'UpdBtnUpdate'); Kind = 'Primary' } }
        $buttons += @{ Id = 'notes'; Text = (T 'UpdBtnNotes') }
        if (-not $info.Asset) { $buttons += @{ Id = 'page'; Text = (T 'BtnOpenPage'); Kind = 'Primary' } }
        $buttons += @{ Id = 'later'; Text = (T 'UpdBtnLater') }
        switch (Show-ChoiceDialog (T "UpdTitle") (T "UpdNewAvailAuto" @($info.Version)) $buttons 'later') {
            'notes'  { Show-ReportDialog (T 'UpdNotesTitle' @($info.Version)) $(if ($info.Notes) { $info.Notes -replace "`r?`n", "`r`n" } else { $info.Page }) }
            'update' { Start-ConfirmedUpdate $info; return }
            'page'   { Start-Process $info.Page; return }
            default  { return }
        }
    }
}

function Start-ConfirmedUpdate($info) {
    $sha = Get-ReleaseAssetSha256 $info.Release $info.Asset
    if (-not $sha) {
        Show-AppMessage (T 'UpdNoHash' @($info.Asset.name)) (T 'UpdTitle') 'Warning'
        Start-Process $info.Page
        return
    }
    Invoke-SelfUpdate ([string]$info.Asset.browser_download_url) ([string]$info.Asset.name) $info.Version $info.Page ([string]$sha)
}

# --- Applying ---
function Test-UpdateBusy {
    # Work that would be lost, or charging that still has to be given back.
    return ((Test-JobsRunning) -or $script:Recovery.Count -gt 0 -or [bool]$script:RecoveryBlocked)
}

function Test-UpdateScript([string]$path,[string]$version) {
    $parseErrors = $null
    $ast = [Management.Automation.Language.Parser]::ParseFile($path,[ref]$null,[ref]$parseErrors)
    if ($parseErrors.Count -or -not $ast.ParamBlock.Parameters.Where({ $_.Name.VariablePath.UserPath -eq 'UpdateReady' })) { return $false }
    return ($ast.Extent.Text -match ('(?m)^\s*\$script:AppVersion\s*=\s*"' + [regex]::Escape($version) + '"\s*$'))
}

function Save-UpdatePackage([string]$url, [string]$assetName, [string]$sha256, [string]$dir) {
    if ($sha256 -notmatch '^[0-9a-f]{64}$' -or $assetName -ne [IO.Path]::GetFileName($assetName) -or $url -notmatch '^https://github\.com/') { throw (T 'UpdInvalidFile') }
    $path = Join-Path $dir $assetName
    Save-HttpFile $url $path 600000 (T 'WaitDownload' @($assetName))
    if ((Get-Item -LiteralPath $path).Length -lt 4096) { throw (T "UpdInvalidFile") }
    # Integrity: the downloaded file must match the SHA-256 published with the release
    $actual = (Get-FileHash -LiteralPath $path -Algorithm SHA256).Hash.ToLowerInvariant()
    if ($actual -ne $sha256.ToLowerInvariant()) {
        Write-AppLog "Update hash mismatch: expected $sha256, got $actual"
        throw (T "UpdHashMismatch")
    }
    return $path
}

function Expand-UpdatePackage([string]$package, [string]$dir) {
    # Copies only the known program files to a separate folder. Returns that folder.
    $stage = Join-Path $dir "staged"
    New-Item -ItemType Directory -Path $stage -Force | Out-Null
    $staged = Join-Path $stage "adb_monitor.ps1"
    if ($package -match '(?i)\.ps1$') {
        $head = Get-Content -LiteralPath $package -TotalCount 5 -Encoding UTF8 -ErrorAction SilentlyContinue
        if (($head -join "`n") -notmatch 'ADB Monitor') { throw (T "UpdInvalidFile") }
        Copy-Item -LiteralPath $package -Destination $staged -Force
        return $stage
    }
    if ($package -notmatch '(?i)\.zip$') { throw (T "UpdInvalidFile") }
    $extract = Join-Path $dir "extracted"
    Expand-Archive -LiteralPath $package -DestinationPath $extract -Force
    $main = Get-ChildItem -LiteralPath $extract -Recurse -File -Filter "adb_monitor.ps1" | Select-Object -First 1
    if (-not $main) { throw (T "UpdNoScriptInZip") }
    Copy-Item -LiteralPath $main.FullName -Destination $staged -Force
    foreach ($name in "ADB_Monitor.exe", "CHANGELOG.md", "INSTRUKCJA.txt", "README_EN.txt", "Uninstall_ADB_Monitor.bat", "icons", "tools\README_TOOLS.txt") {
        $source = Join-Path $main.DirectoryName $name
        if (-not (Test-Path -LiteralPath $source)) { continue }
        $target = Join-Path $stage $name
        New-Item -ItemType Directory -Path (Split-Path $target -Parent) -Force | Out-Null
        Copy-Item -LiteralPath $source -Destination $target -Recurse -Force
    }
    return $stage
}

function Get-UpdateHashes([string]$stagedScript) {
    $dir = Split-Path -Parent $stagedScript
    $hashes = @{ 'adb_monitor.ps1' = (Get-FileHash -LiteralPath $stagedScript -Algorithm SHA256).Hash }
    $manifest = @{}
    foreach ($line in [IO.File]::ReadLines($stagedScript)) {
        if ($line -match '^# ADB-Payload ([A-Fa-f0-9]{64}) (.+)$') {
            if ($manifest.ContainsKey($matches[2])) { throw (T 'UpdInvalidFile') }
            $manifest[$matches[2]] = $matches[1]
        }
    }
    foreach ($name in 'INSTRUKCJA.txt','README_EN.txt','CHANGELOG.md','Uninstall_ADB_Monitor.bat','ADB_Monitor.exe',
    'tools\README_TOOLS.txt','icons\connected-error.ico','icons\usb-connected-256.ico',
    'icons\usb-disconnected-256.ico','icons\usb-disconnected-256_2.ico') {
        $path = Join-Path $dir $name
        if (-not [IO.File]::Exists($path)) { throw (T 'UpdInvalidFile') }
        $digest = (Get-FileHash -LiteralPath $path -Algorithm SHA256).Hash
        if ($digest -ne $manifest[$name]) { throw (T 'UpdHashMismatch') }
        $hashes[$name] = $digest
    }
    return $hashes
}

function Test-UpdateSignature([string]$stagedScript) {
    $current = Get-AuthenticodeSignature -LiteralPath $PSCommandPath -ErrorAction Stop
    $new = Get-AuthenticodeSignature -LiteralPath $stagedScript -ErrorAction Stop
    if ($current.Status -eq 'NotSigned') { return ($new.Status -in 'Valid','NotSigned') }
    if ($current.Status -ne 'Valid' -or -not $current.SignerCertificate) { return $false }
    return ($new.Status -eq 'Valid' -and $new.SignerCertificate -and $new.SignerCertificate.Thumbprint -eq $current.SignerCertificate.Thumbprint)
}

# Runs after this program has closed. Only a new copy that signals readiness commits the replaced files.
$script:UpdateHelper = @'
param([string]$PlanFile)
$ErrorActionPreference = 'Stop'
$plan = Get-Content -LiteralPath $PlanFile -Raw -Encoding UTF8 | ConvertFrom-Json
$psExe = "$PSHOME\powershell.exe"
$launch = "-NoProfile -STA -ExecutionPolicy Bypass -WindowStyle Hidden -File `"$($plan.TargetScript)`""
$signal = 'Local\ADBMonitorReady_' + [guid]::NewGuid().ToString('N')
$ready = [Threading.EventWaitHandle]::new($false,'ManualReset',$signal)
$changed = [Collections.Stack]::new()
$child = $null
$oldRunning = $false
$backup = Join-Path $plan.CleanupDir 'backup'
[void][IO.Directory]::CreateDirectory($backup)
try {
    # Nothing is replaced while the previous copy still runs.
    $parent = Get-Process -Id $plan.ParentPid -ErrorAction SilentlyContinue
    if ($parent -and -not $parent.WaitForExit($plan.WaitMs)) { $oldRunning = $true; throw $plan.StillRunning }
    if ($plan.Marker) {
        if ([IO.File]::Exists($plan.Marker)) { throw 'Unfinished update' }
        [IO.File]::WriteAllText($plan.Marker, $backup)
        $ownsMarker = $true
    }
    foreach ($name in 'INSTRUKCJA.txt','README_EN.txt','CHANGELOG.md','Uninstall_ADB_Monitor.bat','ADB_Monitor.exe',
        'tools\README_TOOLS.txt','icons\connected-error.ico','icons\usb-connected-256.ico',
        'icons\usb-disconnected-256.ico','icons\usb-disconnected-256_2.ico','adb_monitor.ps1') {
        $src = Join-Path $plan.StageDir $name
        if (-not [IO.File]::Exists($src)) {
            if ($plan.Hashes) { throw "Missing payload: $name" }
            continue
        }
        $dest = Join-Path $plan.TargetDir $name
        if ($name -eq 'adb_monitor.ps1') { $dest = $plan.TargetScript }
        $folder = [IO.Path]::GetDirectoryName($dest)
        if (-not [IO.Directory]::Exists($folder)) { [void][IO.Directory]::CreateDirectory($folder) }
        if ([IO.File]::GetAttributes($folder) -band [IO.FileAttributes]::ReparsePoint) { throw 'Unexpected target link' }
        $saved = Join-Path $backup ([IO.Path]::GetFileName($name))
        $exists = [IO.File]::Exists($dest)
        if ($exists) { [IO.File]::Copy($dest,$saved) }
        $tmp = "$dest.$([guid]::NewGuid().ToString('N')).tmp"
        try {
            [IO.File]::Copy($src,$tmp)
            if ($plan.Hashes -and (Get-FileHash -LiteralPath $tmp -Algorithm SHA256).Hash -ne $plan.Hashes.$name) { throw "Changed payload: $name" }
            if ($exists) { [IO.File]::Replace($tmp,$dest,"$tmp.old") }
            else { [IO.File]::Move($tmp,$dest) }
            $changed.Push(@{Dest=$dest; Backup=$saved; Existed=$exists})
        } finally {
            [IO.File]::Delete($tmp)
            [IO.File]::Delete("$tmp.old")
        }
    }
    $child = Start-Process -FilePath $psExe -ArgumentList "$launch -UpdateReady $signal" -WindowStyle Hidden -PassThru
    while (-not $ready.WaitOne(250)) {
        if ($child.HasExited -or ((Get-Date)-$child.StartTime).TotalSeconds -gt 60) { throw 'No startup confirmation' }
    }
    if ($ownsMarker) { [IO.File]::Delete($plan.Marker) }
} catch {
    $why = $_.Exception.Message
    if ($child -and -not $child.HasExited) { $child.Kill(); [void]$child.WaitForExit(5000) }
    $restored = $true
    foreach ($entry in $changed) {
        try {
            if ($entry.Existed) { [IO.File]::Copy($entry.Backup,$entry.Dest,$true) }
            else { [IO.File]::Delete($entry.Dest) }
        } catch { $restored = $false; $why += " " + $_.Exception.Message }
    }
    if ($restored -and $ownsMarker) { [IO.File]::Delete($plan.Marker) }
    if ($plan.LogFile) { try { [IO.File]::AppendAllText($plan.LogFile, "$(Get-Date -Format 'yyyy-MM-dd HH:mm:ss') Update $($plan.NewVer) not applied: $why`r`n") } catch { $why += ' (log)' } }
    if ($restored -and -not $oldRunning) { Start-Process -FilePath $psExe -ArgumentList $launch -WindowStyle Hidden }
    Add-Type -AssemblyName System.Windows.Forms
    [void][Windows.Forms.MessageBox]::Show(($plan.FailBody -f "$why ($backup)"),$plan.FailTitle)
    return
} finally {
    $ready.Dispose()
    if ($child) { $child.Dispose() }
}
$regPath = 'HKCU:\Software\Microsoft\Windows\CurrentVersion\Uninstall\ADBMonitor'
if ((Get-ItemProperty $regPath -ErrorAction SilentlyContinue).InstallLocation -eq $plan.TargetDir) {
    Set-ItemProperty $regPath DisplayVersion $plan.NewVer -ErrorAction SilentlyContinue
}
Remove-Item -LiteralPath $plan.CleanupDir -Recurse -Force -ErrorAction SilentlyContinue
'@

function Start-UpdateHelper([string]$stage, [string]$root, [string]$version, [hashtable]$hashes) {
    # The plan is JSON: immune to drive-root trailing backslashes like E:\ and spaces
    $plan = Join-Path $root "update_plan.json"
    @{
        ParentPid = $PID; WaitMs = 30000; StageDir = $stage; TargetDir = $PSScriptRoot; TargetScript = $PSCommandPath
        Hashes = $hashes; Marker = (Join-Path $PSScriptRoot '.adb-monitor-update')
        NewVer = $version; CleanupDir = $root; LogFile = (Get-AppLogPath)
        FailTitle = (T "UpdTitle"); FailBody = (T "UpdCopyFailed"); StillRunning = (T 'UpdStillRunning')
    } | ConvertTo-Json -Depth 2 | Set-Content -LiteralPath $plan -Force -Encoding UTF8
    $helper = Join-Path $root "apply_update.ps1"
    Set-Content -LiteralPath $helper -Value $script:UpdateHelper -Force -Encoding UTF8
    $psExe = "$env:SystemRoot\System32\WindowsPowerShell\v1.0\powershell.exe"
    Start-Process -FilePath $psExe -ArgumentList "-NoProfile -STA -ExecutionPolicy Bypass -WindowStyle Hidden -File `"$helper`" -PlanFile `"$plan`"" -WorkingDirectory $env:TEMP -WindowStyle Hidden
}

function Invoke-SelfUpdate([string]$downloadUrl, [string]$assetName, [string]$newVersion, [string]$fallbackHtmlUrl, [string]$expectedSha256 = "") {
    if ($script:SelfUpdateRunning) { return }
    if (Test-UpdateBusy) { Show-BusyMessage; return }
    $root = Join-Path $env:TEMP ("ADBMonitor_Update_" + [guid]::NewGuid().ToString('N'))
    $script:SelfUpdateRunning = $true
    try {
        New-Item -ItemType Directory -Path $root -Force | Out-Null
        $package = Save-UpdatePackage $downloadUrl $assetName $expectedSha256 $root
        $stage = Expand-UpdatePackage $package $root
        $staged = Join-Path $stage "adb_monitor.ps1"
        $hashes = Get-UpdateHashes $staged
        if (-not (Test-UpdateSignature $staged)) { throw (T "UpdSignatureMismatch") }
        if (-not (Test-UpdateScript $staged $newVersion)) { throw (T 'UpdInvalidFile') }
        if (Test-UpdateBusy) { throw (Get-BusyText) }
        Start-UpdateHelper $stage $root $newVersion $hashes
        Show-Balloon (T "UpdApplyingTitle" @($newVersion)) (T "UpdApplyingBody" @($newVersion)) ([System.Windows.Forms.ToolTipIcon]::Info)
        Close-AppCleanly
    } catch {
        Write-AppLog "Self-update" $_
        if (Test-Path -LiteralPath $root) { Remove-Item -LiteralPath $root -Recurse -Force -ErrorAction SilentlyContinue }
        $choice = Show-ChoiceDialog (T "UpdTitle") (T "UpdAutoFail" @($_.Exception.Message)) @(@{ Id = 'page'; Text = (T 'BtnOpenPage'); Kind = 'Primary' }, @{ Id = ''; Text = (T 'BtnClose') }) ''
        if ($choice -eq 'page' -and $fallbackHtmlUrl) { Start-Process $fallbackHtmlUrl }
    } finally { $script:SelfUpdateRunning = $false }
}

# --- Restarting the phone ---
function Invoke-PhoneReboot([string]$mode, [string]$label) {
    $serial = Get-RequiredSerial (T "RebootTitle")
    if (-not $serial) { return }
    if (-not (Confirm-SafeAction "$($script:ActiveModel) [$serial]`r`n$(T 'RebootConfirmBody' @($label))" (T "RebootTitle"))) { return }
    if ($serial -cne $script:ActiveSerial) { return }
    Show-CommandResult (Test-AdbSuccess (Invoke-AdbUtf8 "-s `"$serial`" reboot $mode" 4000)) (T 'RebootTitle') (T 'RebootSent' @($label))
}

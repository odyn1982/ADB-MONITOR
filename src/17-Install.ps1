# --- APK / split APK / APKS / XAPK / APKM / AAB installation ---
function Get-PackageFileKind([string]$path) {
    $ext = [System.IO.Path]::GetExtension([string]$path).ToLowerInvariant()
    if ($ext -eq ".apk") { return "apk" }
    if ($ext -eq ".apks" -or $ext -eq ".xapk" -or $ext -eq ".apkm") { return "container" }
    if ($ext -eq ".aab") { return "aab" }
    return ""
}

function Test-SplitApkSet([string[]]$apkFiles) {
    # Several .apk files that look like parts of ONE app (base.apk + split_*.apk / config.*.apk)
    if (@($apkFiles).Count -lt 2) { return $false }
    foreach ($f in $apkFiles) {
        if ((Split-Path $f -Leaf) -match '(?i)^(base|split_.+|config\..+|.+\.config\..+)\.apk$') { return $true }
    }
    return $false
}

function Expand-ZipEntry($entry, [string]$target) {
    # Large packages take a while: the window keeps working and shows "Stop".
    $from = $entry.Open()
    $to = $null
    try {
        $to = [IO.File]::Open($target, 'CreateNew')
        $copy = $from.CopyToAsync($to)
        if (-not (Wait-UiOperation $copy 1800000 (T 'WaitUnpack'))) { throw (T 'OperationStopped') }
        if ($copy.IsFaulted) { throw $copy.Exception.GetBaseException().Message }
    } finally {
        if ($to) { $to.Dispose() }
        $from.Dispose()
    }
}

function Expand-ApkContainer([string]$path) {
    Add-Type -AssemblyName System.IO.Compression.FileSystem
    $dir = Join-Path $env:TEMP ("adb_monitor_apks_" + [guid]::NewGuid().ToString("N"))
    New-Item -ItemType Directory -Path $dir -Force | Out-Null
    $apks = New-Object System.Collections.Generic.List[string]
    $obbs = New-Object System.Collections.Generic.List[object]
    $hasToc = $false
    $zip = $null
    $complete = $false
    $names = @{}
    [long]$total = 0
    try {
        $zip = [System.IO.Compression.ZipFile]::OpenRead($path)
        if ($zip.Entries.Count -gt 4096) { throw (T 'ArchiveLimit') }
        foreach ($e in $zip.Entries) {
            if (-not $e.Name) { continue }
            if ($e.FullName -ieq "toc.pb") { $hasToc = $true; continue }
            $isApk = ($e.Name -match '(?i)\.apk$')
            $obbPkg = $null
            if ($e.FullName -match '(?i)(?:^|/)Android/obb/([A-Za-z0-9_.]+)/([A-Za-z0-9_.-]+\.obb)$') { $obbPkg = $matches[1] }
            if (-not $isApk -and -not $obbPkg) { continue }
            # Zip-slip safe: every entry is flattened to one file name inside our own temp folder
            $safe = ($e.FullName -replace '[\\/:*?"<>|]', '_')
            $total += $e.Length
            if ($names.ContainsKey($safe) -or $total -gt 8GB -or $safe.Length -gt 180) { throw (T 'ArchiveLimit') }
            $names[$safe] = $true
            $dst = Join-Path $dir $safe
            Expand-ZipEntry $e $dst
            if ($isApk) { $apks.Add($dst) } else { $obbs.Add(@{ Local = $dst; Pkg = $obbPkg; Name = $e.Name }) }
        }
        $complete = $true
    } finally {
        if ($zip) { $zip.Dispose() }
        if (-not $complete) { Remove-TempDirSafe $dir }
    }
    return @{ Dir = $dir; Apks = $apks.ToArray(); Obbs = $obbs.ToArray(); HasToc = $hasToc }
}

function ConvertFrom-AaptBadging([string]$text) {
    $info = @{ Package = ""; VersionName = ""; VersionCode = ""; Label = ""; MinSdk = ""; TargetSdk = ""; Icon = ""; Permissions = @(); Abis = "" }
    $iconDensity = -1
    $altLabel = ""
    foreach ($raw in ([string]$text -split "`r?`n")) {
        $ln = $raw.Trim()
        if ($ln -match "^package: name='([^']*)'") {
            # The name goes into a command for the phone, so it has to be a real package name.
            $info.Package = if ($matches[1] -match '^[A-Za-z0-9_.]+$') { $matches[0] } else { '' }
            if ($ln -match "versionCode='([^']*)'") { $info.VersionCode = $matches[1] }
            if ($ln -match "versionName='([^']*)'") { $info.VersionName = $matches[1] }
        } elseif ($ln -match "^(?:minSdkVersion|sdkVersion):'([^']*)'") {
            $info.MinSdk = $matches[1]
        } elseif ($ln -match "^targetSdkVersion:'([^']*)'") {
            $info.TargetSdk = $matches[1]
        } elseif ($ln -match "^application-label:'([^']*)'") {
            $info.Label = $matches[1]
        } elseif ($ln -match "^application-label-[A-Za-z_-]+:'([^']*)'") {
            if (-not $altLabel) { $altLabel = $matches[1] }
        } elseif ($ln -match "^application-icon-(\d+):'([^']*)'") {
            $d = [int]$matches[1]
            if ($d -gt $iconDensity) { $iconDensity = $d; $info.Icon = $matches[2] }
        } elseif ($ln -match "^application: label='([^']*)' icon='([^']*)'") {
            if (-not $info.Label) { $info.Label = $matches[1] }
            if (-not $info.Icon) { $info.Icon = $matches[2] }
        } elseif ($ln -match "^uses-permission(?:-sdk-23)?: name='([^']*)'") {
            if ($info.Permissions -notcontains $matches[1]) { $info.Permissions += $matches[1] }
        } elseif ($ln -match "^native-code: (.+)$") {
            $info.Abis = ($matches[1] -replace "'", "").Trim()
        }
    }
    if (-not $info.Label) { $info.Label = $altLabel }
    return $info
}

function Get-ApkInfo([string]$apk) {
    if (-not (Find-Aapt2)) { return $null }
    $r = Invoke-ToolCapture $script:Aapt2Path "dump badging `"$apk`"" 20000
    if ($r.TimedOut -or -not $r.Text) { return $null }
    $info = ConvertFrom-AaptBadging $r.Text
    if (-not $info.Package) { return $null }
    return $info
}

function Get-ApkIconImage([string]$apk, [string]$iconEntry) {
    if (-not $iconEntry -or $iconEntry -notmatch '(?i)\.png$') { return $null }
    try {
        Add-Type -AssemblyName System.IO.Compression.FileSystem
        $zip = [System.IO.Compression.ZipFile]::OpenRead($apk)
        try {
            $entry = $zip.GetEntry($iconEntry)
            if (-not $entry) { return $null }
            $s = $entry.Open()
            $ms = [IO.MemoryStream]::new()
            $img = $null
            try {
                if ($entry.Length -gt 4MB) { return $null }
                $s.CopyTo($ms)
                $ms.Position = 0
                $img = [Drawing.Image]::FromStream($ms)
                if ($img.Width -gt 2048 -or $img.Height -gt 2048) { return $null }
                return [Drawing.Bitmap]::new($img)
            } finally {
                if ($img) { $img.Dispose() }
                $ms.Dispose()
                $s.Dispose()
            }
        } finally {
            $zip.Dispose()
        }
    } catch {
        return $null
    }
}

# --- Question before an installation: first "will it work", then the details ---
$script:SensitivePermissions = @(
    @('CAMERA', 'PermCamera'), @('RECORD_AUDIO', 'PermMic'), @('LOCATION', 'PermLocation'), @('CONTACTS', 'PermContacts'),
    @('SMS|RECEIVE_MMS', 'PermSms'), @('CALL_LOG|CALL_PHONE|READ_PHONE', 'PermCalls'), @('CALENDAR', 'PermCalendar'),
    @('EXTERNAL_STORAGE|READ_MEDIA', 'PermFiles'), @('BIND_ACCESSIBILITY|SYSTEM_ALERT_WINDOW', 'PermOverlay')
)

function Get-SensitivePermissionNames([string[]]$permissions) {
    $names = @()
    foreach ($p in $script:SensitivePermissions) { if (@($permissions | Where-Object { $_ -match "($($p[0]))" }).Count) { $names += T $p[1] } }
    return $names
}

function ConvertFrom-InstalledApp([string]$text) {
    # Reply of: getprop ro.product.cpu.abilist; dumpsys package X | grep -m2 version
    $info = @{ Abis = @(); VersionName = ''; VersionCode = 0L }
    if ($text -match '(?m)^ABI=(\S+)') { $info.Abis = $matches[1].Split(',') }
    if ($text -match 'versionCode=(\d+)') { $info.VersionCode = [long]$matches[1] }
    if ($text -match 'versionName=(\S+)') { $info.VersionName = $matches[1] }
    return $info
}

function Get-ApkVerdict($info, [int]$deviceSdk, $installed) {
    # Lines for the window: Kind Success/Warning/Danger. A Danger line blocks the installation.
    $lines = @()
    $minSdk = 0
    [void][int]::TryParse([string]$info.MinSdk, [ref]$minSdk)
    $apkAbis = @([string]$info.Abis -split '\s+' | Where-Object { $_ })
    $wrongAbi = ($installed -and $installed.Abis.Count -and $apkAbis.Count -and -not @($apkAbis | Where-Object { $installed.Abis -contains $_ }).Count)
    if ($deviceSdk -gt 0 -and $minSdk -gt $deviceSdk) { $lines += @{ Kind = 'Danger'; Text = (T "ApkInfoTooNew" @($minSdk, $deviceSdk)) } }
    elseif ($wrongAbi) { $lines += @{ Kind = 'Danger'; Text = (T 'ApkWrongAbi' @(($apkAbis -join ', '), ($installed.Abis -join ', '))) } }
    elseif ($deviceSdk -gt 0 -and $installed -and $minSdk -gt 0 -and (-not $apkAbis.Count -or $installed.Abis.Count)) { $lines += @{ Kind = 'Success'; Text = (T 'ApkCompatible') } }
    else { $lines += @{ Kind = 'Warning'; Text = (T 'ApkCompatUnknown') } }
    if (-not $installed) { return $lines }
    if ($installed.VersionCode -eq 0) {
        if ($installed.Absent) { $lines += @{ Kind = 'Success'; Text = (T 'ApkNewInstall') } }
        else { $lines += @{ Kind = 'Warning'; Text = (T 'NotVerified') } }
        return $lines
    }
    $code = 0L
    [void][long]::TryParse([string]$info.VersionCode, [ref]$code)
    $versions = @($installed.VersionName, $info.VersionName)
    if ($code -lt $installed.VersionCode) { $lines += @{ Kind = 'Warning'; Text = (T 'ApkOlder' $versions) } }
    elseif ($code -eq $installed.VersionCode) { $lines += @{ Kind = 'Success'; Text = (T 'ApkSame' @($info.VersionName)) } }
    else { $lines += @{ Kind = 'Success'; Text = (T 'ApkUpdate' $versions) } }
    return $lines
}

function Update-ApkVerdict($ui, $installed) {
    $marks = @{ Success = [string][char]0x2713; Warning = '!'; Danger = [string][char]0x00D7 }
    $lines = @(Get-ApkVerdict $ui.Info $ui.DeviceSdk $installed)
    for ($i = 0; $i -lt $ui.Lines.Count; $i++) {
        $has = ($i -lt $lines.Count)
        $ui.Lines[$i].Text = if ($has) { "$($marks[$lines[$i].Kind]) $($lines[$i].Text)" } else { '' }
        if ($has) { $ui.Lines[$i].ForeColor = (Get-AppTheme).Color[$lines[$i].Kind] }
    }
    $ui.Unverified = (-not $installed -or $lines[0].Kind -eq 'Warning' -or ($installed.VersionCode -eq 0 -and -not $installed.Absent))
    $ui.Install.Enabled = -not @($lines | Where-Object { $_.Kind -eq 'Danger' }).Count
}

function New-ApkConfirmForm([string]$apk, $info, [string]$displayName, [int]$partCount) {
    $caps = $script:DeviceCaps
    $android = if ($caps -and $caps.Sdk) { " (Android $($caps.Release))" } else { '' }
    $form = New-AppForm (T "ApkInfoTitle" @("$($script:ActiveModel)$android")) 560 0
    $pic = New-Object System.Windows.Forms.PictureBox
    $pic.Size = New-Object System.Drawing.Size(56, 56)
    $pic.SizeMode = 'Zoom'
    $pic.Image = Get-ApkIconImage $apk $info.Icon
    $name = if ($info.Label) { $info.Label } else { $displayName }
    $kind = [System.IO.Path]::GetExtension($displayName).TrimStart('.').ToUpper()
    $details = @($info.Package, (Format-FileSize ([IO.FileInfo]::new($apk).Length)))
    $details += if ($partCount -gt 1) { T 'ApkInfoParts' @($partCount) } elseif ($kind) { $kind } else { 'APK' }
    $ui = @{
        Form = $form; Info = $info; DeviceSdk = $(if ($caps) { [int]$caps.Sdk } else { 0 }); Icon = $pic
        Lines   = @((New-AppLabel ''), (New-AppLabel (T 'ApkChecking') 'Muted'))
        Install = New-AppButton (T "ApkInfoInstall") 'Primary'
    }
    $head = New-AppGrid @('68', '100%') 'Top'
    $title = New-AppGrid @('100%') 'Top'
    Add-GridRow $title @((New-AppLabel "$name $($info.VersionName)" 'Title'))
    Add-GridRow $title @((New-AppLabel ($details -join " $([char]0x00B7) ") 'Muted'))
    Add-GridRow $head @($pic, $title)
    $body = New-AppGrid @('100%', 'auto') 'Top'
    foreach ($l in $ui.Lines) { $l.MaximumSize = New-Object System.Drawing.Size(520, 0); Add-GridRow $body @($l) -Span 2 }
    $asks = @(Get-SensitivePermissionNames $info.Permissions)
    $permText = if ($asks.Count) { "! $(T 'ApkAsks' @($asks -join ', '))" } else { "$([char]0x2713) $(T 'ApkAsksNone')" }
    $perm = New-AppLabel $permText $(if ($asks.Count) { 'Warning' } else { 'Success' })
    $perm.MaximumSize = New-Object System.Drawing.Size(390, 0)
    $all = New-AppButton (T 'ApkAllPerms' @(@($info.Permissions).Count))
    $all.Add_Click({ param($s, $e) Show-ReportDialog (T 'PermTitle') ((@($s.FindForm().Tag.Info.Permissions) | Sort-Object) -join "`r`n") 560 420 })
    $all.Enabled = (@($info.Permissions).Count -gt 0)
    Add-GridRow $body @($perm, $all)
    $cancel = New-AppButton (T "BtnCancel")
    $cancel.DialogResult = 'Cancel'
    $ui.Install.DialogResult = 'OK'
    $grid = New-AppGrid @('100%') 'Top'
    Add-GridRow $grid @($head)
    Add-GridRow $grid @($body)
    $form.Controls.Add($grid)
    $form.Controls.Add((New-ButtonRow @($ui.Install, $cancel)))
    # Enter must not install anything by accident.
    $form.AcceptButton = $cancel
    $form.CancelButton = $cancel
    $form.ActiveControl = $cancel
    $form.Tag = $ui
    Update-ApkVerdict $ui $null
    $ui.Install.Enabled = $false
    $ui.Lines[1].Text = T 'ApkChecking'
    return $form
}

function Confirm-ApkInstall([string]$apk, [string]$displayName, [int]$partCount = 1) {
    $info = Get-ApkInfo $apk
    if (-not $info) { return (Confirm-SafeAction (T 'ConfirmInstall' @($displayName, "$($script:ActiveModel) [$($script:ActiveSerial)]")) (T 'ApkTitle')) }
    $form = New-ApkConfirmForm $apk $info $displayName $partCount
    $ui = $form.Tag
    $serial = $script:ActiveSerial
    $generation = $script:Generation
    $form.Add_Shown({
        $cmd = "echo ABI=`$(getprop ro.product.cpu.abilist); pm list packages --user 0 $($info.Package) && echo ===LISTED===; dumpsys package $($info.Package) | grep -E 'versionCode=|versionName=' | head -n 2"
        if (-not (Start-AdbAsync 'apk-check' "-s `"$serial`" shell `"$cmd`"" 8000 {
            param($reply, $ctx)
            if ($ctx.Ui.Form.IsDisposed) { return }
            $installed = $null
            if ($reply.Success -and (Test-CallTarget $ctx) -and $reply.Output -match '(?m)^ABI=\S+') {
                $installed = ConvertFrom-InstalledApp $reply.Output
                $installed.Absent = ($reply.Output -match '===LISTED===' -and $reply.Output -notmatch ('(?m)^package:' + [regex]::Escape($ctx.Ui.Info.Package) + '\s*$') -and $reply.Output -notmatch 'Exception|Error')
            }
            Update-ApkVerdict $ctx.Ui $installed
        } @{ Ui = $ui; Serial = $serial; Generation = $generation })) { Update-ApkVerdict $ui $null }
    })
    try {
        if ((Show-AppDialog $form) -ne 'OK' -or -not $ui.Install.Enabled) { return $false }
        if ($ui.Unverified -and -not (Confirm-SafeAction (T 'ApkUnverified' @($displayName, $serial)) (T 'ApkTitle'))) { return $false }
        return (Test-CallTarget @{ Serial = $serial; Generation = $generation })
    }
    finally {
        Stop-AsyncCalls 'apk-check'
        if ($ui.Icon.Image) { $ui.Icon.Image.Dispose() }
        $form.Dispose()
    }
}

function Remove-TempDirSafe([string]$dir) {
    # Only our own temp folders may ever be deleted recursively
    if ($dir -and [IO.Path]::GetDirectoryName([IO.Path]::GetFullPath($dir)).TrimEnd('\') -eq [IO.Path]::GetFullPath($env:TEMP).TrimEnd('\') -and
        [IO.Path]::GetFileName($dir) -match '^adb_monitor_(apks|aab)_[a-f0-9]{32}$' -and [IO.Directory]::Exists($dir)) {
        Remove-Item -LiteralPath $dir -Recurse -Force -ErrorAction SilentlyContinue
    }
}

function Start-ApkInstallJob([string]$serial, [string[]]$apks, $obbs, [string]$tempDir, [string]$displayName) {
    $apks = @($apks)
    $base = $apks | Where-Object { (Split-Path $_ -Leaf) -match '(?i)base' } | Select-Object -First 1
    if (-not $base) { $base = $apks | Sort-Object { (Get-Item -LiteralPath $_).Length } -Descending | Select-Object -First 1 }
    if (-not (Confirm-ApkInstall $base $displayName $apks.Count)) {
        Remove-TempDirSafe $tempDir
        return
    }
    $quoted = ($apks | ForEach-Object { "`"$_`"" }) -join " "
    $verb = if ($apks.Count -gt 1) { "install-multiple --user 0 -r" } else { "install --user 0 -r" }
    $argList = @("-s `"$serial`" $verb $quoted")
    foreach ($o in @($obbs)) {
        if (-not $o) { continue }
        $argList += "-s `"$serial`" shell mkdir -p /sdcard/Android/obb/$($o.Pkg)"
        $argList += "-s `"$serial`" push `"$($o.Local)`" `"/sdcard/Android/obb/$($o.Pkg)/$($o.Name)`""
    }
    if (-not (Test-ProfileTarget $serial)) { Remove-TempDirSafe $tempDir; return }
    try { Start-AdbChain "apk" $argList @{ Name = $displayName; TempDir = $tempDir; Serial = $serial } "" $true | Out-Null }
    catch { Remove-TempDirSafe $tempDir; throw }
    Show-Balloon (T "ApkTitle") (T "ApkInstalling" @($displayName)) ([System.Windows.Forms.ToolTipIcon]::Info)
}

function Start-BundletoolInstall([string]$serial, [string]$file, [bool]$isApks) {
    $name = Split-Path $file -Leaf
    if (-not (Find-Bundletool) -or -not (Find-Java)) {
        Show-AppMessage (T "BundletoolMissing" @($name)) (T "ApkTitle")
        return
    }
    if (-not (Confirm-SafeAction (T 'ConfirmInstall' @($name, "$($script:ActiveModel) [$serial]")) (T 'ApkTitle')) -or -not (Test-ProfileTarget $serial)) { return }
    $jar = $script:BundletoolPath
    $adbArg = "--adb=`"$($script:AdbPath)`" --device-id=`"$serial`""
    $argList = @()
    $tmpDir = ""
    $apksPath = $file
    if (-not $isApks) {
        $tmpDir = Join-Path $env:TEMP ("adb_monitor_aab_" + [guid]::NewGuid().ToString("N"))
        New-Item -ItemType Directory -Path $tmpDir -Force | Out-Null
        $apksPath = Join-Path $tmpDir "app.apks"
        $argList += "-jar `"$jar`" build-apks --bundle=`"$file`" --output=`"$apksPath`" --connected-device $adbArg --overwrite"
    }
    $argList += "-jar `"$jar`" install-apks --apks=`"$apksPath`" $adbArg"
    try { Start-AdbChain "bundle" $argList @{ Name = $name; Serial = $serial; TempDir = $tmpDir } $script:JavaPath $true | Out-Null }
    catch { Remove-TempDirSafe $tmpDir; throw }
    Show-Balloon (T "ApkTitle") (T "ApkInstalling" @($name)) ([System.Windows.Forms.ToolTipIcon]::Info)
}

function Install-PackageFiles([string[]]$files) {
    $serial = Get-RequiredSerial (T "ApkTitle")
    if (-not $serial) { return }
    $files = @($files | Where-Object { $_ -and (Test-Path -LiteralPath $_ -PathType Leaf) })
    $plain = @($files | Where-Object { (Get-PackageFileKind $_) -eq "apk" })
    if (Test-SplitApkSet $plain) { Invoke-InstallStep 'split APK' { Install-SplitSet $serial $plain } }
    else { foreach ($a in $plain) { Invoke-InstallStep (Split-Path $a -Leaf) { Start-ApkInstallJob $serial @($a) @() "" (Split-Path $a -Leaf) } } }
    foreach ($f in $files) {
        switch (Get-PackageFileKind $f) {
            'aab'       { Invoke-InstallStep (Split-Path $f -Leaf) { Start-BundletoolInstall $serial $f $false } }
            'container' { Invoke-InstallStep (Split-Path $f -Leaf) { Install-ApkContainer $serial $f } }
        }
    }
}

function Invoke-InstallStep([string]$name, [scriptblock]$step) {
    # One damaged file must not keep the others from being installed.
    try { & $step } catch {
        Write-AppLog "Install" $_
        Complete-Job (T "ApkErrTitle") (T "ApkErrBody" @($name, $_.Exception.Message)) 'error'
    }
}

function Install-SplitSet([string]$serial, [string[]]$apks) {
    $names = ($apks | ForEach-Object { Split-Path $_ -Leaf }) -join "`r`n"
    if (-not (Confirm-SafeAction ("$(T 'ConfirmSplit')`r`n`r`n$names") (T 'ApkTitle'))) { return }
    Start-ApkInstallJob $serial $apks @() "" ((Split-Path $apks[0] -Leaf) + " (+" + ($apks.Count - 1) + ")")
}

function Install-ApkContainer([string]$serial, [string]$file) {
    $name = Split-Path $file -Leaf
    $c = Expand-ApkContainer $file
    if ($c.HasToc) {
        # bundletool .apks: contains splits for every device -> only bundletool can pick the right ones
        Remove-TempDirSafe $c.Dir
        Start-BundletoolInstall $serial $file $true
        return
    }
    if (@($c.Apks).Count -eq 0) { Remove-TempDirSafe $c.Dir; throw (T "ApkContainerEmpty" @($name)) }
    Start-ApkInstallJob $serial $c.Apks $c.Obbs $c.Dir $name
}

# --- Drag & drop: packages are installed, everything else goes to /sdcard/Download ---
function Register-FileDrop($control) {
    # Used by the panel and the small drop window. Handlers use only their own arguments: the windows are not modal.
    $control.AllowDrop = $true
    $control.Add_DragEnter({
        param($s, $e)
        $e.Effect = if ($e.Data.GetDataPresent([System.Windows.Forms.DataFormats]::FileDrop)) { [System.Windows.Forms.DragDropEffects]::Copy } else { [System.Windows.Forms.DragDropEffects]::None }
    })
    $control.Add_DragDrop({ param($s, $e) Add-FileBatch @($e.Data.GetData([System.Windows.Forms.DataFormats]::FileDrop)) })
}

function Show-DropWindow {
    if ($script:DropForm -and -not $script:DropForm.IsDisposed) { $script:DropForm.Activate(); return }
    $f = New-AppForm (T "DropTitle") 400 220
    # The only window that stays on top: files are dragged onto it from other windows.
    $f.TopMost = $true
    $f.FormBorderStyle = 'FixedToolWindow'
    $hint = New-Object System.Windows.Forms.Label
    $hint.Name = 'DropHint'
    $hint.Dock = 'Fill'
    $hint.TextAlign = 'MiddleCenter'
    $hint.BorderStyle = 'FixedSingle'
    $hint.Text = T "DropHint"
    Register-FileDrop $f
    Register-FileDrop $hint
    $pick = New-AppButton (T 'PickFiles') 'Primary' { Select-AndSendFiles }
    $pick.Name = 'Choose'
    $f.Controls.Add($hint)
    $f.Controls.Add((New-ButtonRow @($pick)))
    $f.Add_FormClosed({ $script:DropForm = $null })
    $script:DropForm = $f
    $f.ResumeLayout($true)
    $f.Show()
}

function Select-AndSendFiles {
    if (-not (Get-RequiredSerial (T 'PushTitle'))) { return }
    $files = @(Select-OpenFiles (T 'PushDialogTitle') (T 'PushDialogFilter'))
    if ($files.Count) { Add-FileBatch $files }
}

function Add-FileBatch([string[]]$paths) {
    if (-not $script:ActiveSerial -or $script:SelfUpdateRunning) {
        Show-Balloon 'ADB Monitor' (T 'NoAdbConnected') ([Windows.Forms.ToolTipIcon]::Warning)
        return
    }
    $script:PendingDrops.Enqueue(@{ Serial = $script:ActiveSerial; Generation = $script:Generation; Files = $paths })
}

function Invoke-DroppedFiles([string[]]$paths) {
    $paths = @($paths | Where-Object { $_ -and (Test-Path -LiteralPath $_) })
    if ($paths.Count -eq 0) { return }
    $pkgs = @($paths | Where-Object { (Test-Path -LiteralPath $_ -PathType Leaf) -and (Get-PackageFileKind $_) })
    $rest = @($paths | Where-Object { $pkgs -notcontains $_ })
    $target = $script:ActiveSerial
    $who = "$($script:ActiveModel) [$target]"
    if ($pkgs.Count) {
        $choices = @(
            @{ Id = 'install'; Text = $(if ($rest.Count) { T 'DropBtnBoth' } else { T 'ApkInfoInstall' }); Kind = 'Primary' },
            @{ Id = 'copy'; Text = (T 'DropBtnCopy') }, @{ Id = ''; Text = (T 'BtnCancel') })
        switch (Show-ChoiceDialog (T 'DropTitle') (T 'DropSummary' @($who, $pkgs.Count, $rest.Count)) $choices '') {
            ''     { return }
            'copy' { $rest = $paths; $pkgs = @() }
        }
    } elseif ((Show-ChoiceDialog (T 'PushTitle') (T 'ConfirmCopy' @($rest.Count, $who)) @(@{ Id = 'copy'; Text = (T 'DropBtnCopy'); Kind = 'Primary' }, @{ Id = ''; Text = (T 'BtnCancel') }) '') -ne 'copy') { return }
    if ($target -cne $script:ActiveSerial) { Show-Balloon 'ADB Monitor' (T 'PhoneChanged') ([Windows.Forms.ToolTipIcon]::Warning); return }
    if ($pkgs.Count) { Install-PackageFiles $pkgs }
    if ($rest.Count -and $target -ceq $script:ActiveSerial) { Push-FilesToPhone $rest }
}

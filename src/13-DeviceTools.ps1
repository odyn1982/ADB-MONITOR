# --- Screenshot, APK selection, video conversion, phone information, APK export ---
function Save-PhoneScreen([string]$serial, [string]$file) {
    # Binary copy straight to a file. Bounded: a phone that hangs must not block the program.
    $psi = New-AdbStartInfo "-s `"$serial`" exec-out `"screencap -p 2>/dev/null`""
    $psi.StandardOutputEncoding = $null
    $psi.RedirectStandardError = $false
    $psi.StandardErrorEncoding = $null
    $p = [System.Diagnostics.Process]::Start($psi)
    $fs = $null
    try {
        $fs = [System.IO.File]::Create($file)
        $copy = $p.StandardOutput.BaseStream.CopyToAsync($fs)
        return ((Wait-UiOperation $copy 20000 (T 'WaitShot')) -and -not $copy.IsFaulted -and (Wait-UiOperation $p 3000 -Process) -and $p.ExitCode -eq 0)
    } finally {
        if (-not $p.HasExited) { try { $p.Kill() } catch { Write-AppLog 'Screenshot' $_ } }
        if ($fs) { $fs.Dispose() }
        $p.Dispose()
    }
}

function Test-PngFile([string]$file) {
    # Some phones answer with a text instead of a picture.
    $head = New-Object byte[] 8
    $fs = [IO.File]::OpenRead($file)
    try { return ($fs.Length -gt 100 -and $fs.Read($head, 0, 8) -eq 8 -and [BitConverter]::ToString($head) -eq '89-50-4E-47-0D-0A-1A-0A') } finally { $fs.Dispose() }
}

function Copy-ImageToClipboard([string]$file) {
    $ms = New-Object System.IO.MemoryStream(, [System.IO.File]::ReadAllBytes($file))
    $img = $null
    try {
        $img = [System.Drawing.Image]::FromStream($ms)
        [System.Windows.Forms.Clipboard]::SetImage($img)
        return $true
    } catch { Write-AppLog 'Screenshot to clipboard' $_; return $false }
    finally {
        if ($img) { $img.Dispose() }
        $ms.Dispose()
    }
}

function Take-Screenshot {
    $serial = Get-RequiredSerial (T "ShotTitle")
    if (-not $serial) { return }
    $file = Join-Path (Get-ResultsDirectory) ("Screenshot_" + (Get-Date).ToString("yyyy-MM-dd_HH-mm-ss_fff") + ".png")
    try {
        if (-not (Save-PhoneScreen $serial $file) -or -not (Test-PngFile $file)) {
            Remove-FileQuiet @($file)
            Complete-Job (T "ShotErrTitle") $(if ($script:UiCancelled) { T 'OperationStopped' } else { T "ShotErrEmpty" }) 'error'
            return
        }
        $copied = Copy-ImageToClipboard $file
        Complete-Job (T "ShotDoneTitle") $(if ($copied) { T "ShotDoneBody" @((Split-Path $file -Leaf)) } else { T "ShotDoneFile" @((Split-Path $file -Leaf)) }) 'ok' $file
    } catch {
        Write-AppLog 'Screenshot' $_
        Complete-Job (T "ShotErrTitle") $_.Exception.Message 'error'
    }
}

function Install-Apk {
    if (-not (Get-RequiredSerial (T "ApkTitle"))) { return }
    $files = @(Select-OpenFiles (T "ApkDialogTitle") (T "ApkDialogFilter"))
    # APK, split APK set, APKS / XAPK / APKM containers and AAB (bundletool) - all in the background
    if ($files.Count) { Install-PackageFiles $files }
}

# --- Video conversion (ffmpeg, background) ---
function Get-FreeFileName([string]$path) {
    # Never overwrites a file: adds _1, _2, ... until the name is free.
    if (-not (Test-Path -LiteralPath $path)) { return $path }
    $dir = Split-Path $path -Parent
    $stem = [System.IO.Path]::GetFileNameWithoutExtension($path)
    $ext = [System.IO.Path]::GetExtension($path)
    $n = 1
    do { $free = Join-Path $dir "${stem}_$n$ext"; $n++ } while (Test-Path -LiteralPath $free)
    return $free
}

function Get-ConversionPlan([string]$source, [string]$mode) {
    $base = Join-Path (Split-Path $source -Parent) ([System.IO.Path]::GetFileNameWithoutExtension($source))
    switch ($mode) {
        'gif'   { $file = "$base.gif"; $options = '-vf "fps=12,scale=480:-1:flags=lanczos,split[s0][s1];[s0]palettegen[p];[s1][p]paletteuse"' }
        'mp3'   { $file = "$base.mp3"; $options = '-vn -c:a libmp3lame -b:a 192k' }
        default {
            $file = "${base}_compact.mp4"
            $options = '-vf "scale=''if(gte(iw,ih),-2,trunc(min(720,iw)/2)*2)'':''if(gte(iw,ih),trunc(min(720,ih)/2)*2,-2)''" -pix_fmt yuv420p -c:v libx264 -crf 26 -preset fast -c:a aac -b:a 128k -movflags +faststart'
        }
    }
    $target = Get-FreeFileName $file
    return @{ Target = $target; Arguments = "-nostdin -y -i `"$source`" $options `"$target`"" }
}

function Select-ConversionMode([string]$name) {
    $form = New-AppForm (T "ConvTitle") 500 0
    $grid = New-AppGrid @('100%') 'Top'
    Add-GridRow $grid @((New-AppLabel (T "ConvPrompt" @($name)) 'Bold'))
    $options = @()
    foreach ($o in @('mp4', 'ConvOptMp4'), @('gif', 'ConvOptGif'), @('mp3', 'ConvOptMp3')) {
        $rb = New-Object System.Windows.Forms.RadioButton
        $rb.Text = T $o[1]
        $rb.Tag = $o[0]
        $rb.AutoSize = $true
        $rb.Checked = ($o[0] -eq 'mp4')
        $options += $rb
        Add-GridRow $grid @($rb)
    }
    $go = New-AppButton (T "ConvBtnStart") 'Primary'
    $go.DialogResult = 'OK'
    $cancel = New-AppButton (T "BtnCancel")
    $cancel.DialogResult = 'Cancel'
    $form.Controls.Add($grid)
    $form.Controls.Add((New-ButtonRow @($go, $cancel)))
    $form.AcceptButton = $go
    $form.CancelButton = $cancel
    try {
        if ((Show-AppDialog $form) -ne 'OK') { return $null }
        return [string]($options | Where-Object { $_.Checked } | Select-Object -First 1).Tag
    } finally { $form.Dispose() }
}

function Convert-VideoWithFfmpeg {
    if (@($script:ToolRuns | Where-Object { $_.Kind -eq 'convert' }).Count) { Show-BusyMessage; return }
    if (-not (Find-Ffmpeg $true)) { return }
    $source = Select-OpenFiles (T "ConvPickTitle") (T "ConvPickFilter") (Get-ResultsDirectory) | Select-Object -First 1
    if (-not $source) { return }
    $name = Split-Path $source -Leaf
    $mode = Select-ConversionMode $name
    if (-not $mode) { return }
    $plan = Get-ConversionPlan $source $mode
    try {
        [void](Start-ToolRun 'convert' $script:FfmpegPath $plan.Arguments @{ Name = $name; Source = $source; File = $plan.Target })
        Show-Balloon (T "ConvTitle") (T "ConvWorking" @($name)) ([System.Windows.Forms.ToolTipIcon]::Info)
    } catch {
        Write-AppLog 'Video conversion' $_
        Show-Balloon (T "ConvErrTitle") (T "ConvErrMsg" @($_.Exception.Message)) ([System.Windows.Forms.ToolTipIcon]::Error)
    }
}

function Complete-Conversion($run) {
    $size = if ([IO.File]::Exists($run.File)) { [IO.FileInfo]::new($run.File).Length } else { 0 }
    if (-not $run.Cancelled -and $run.ExitCode -eq 0 -and $size -gt 512) {
        $before = if ([IO.File]::Exists($run.Source)) { Format-FileSize ([IO.FileInfo]::new($run.Source).Length) } else { '?' }
        Complete-Job (T "ConvDoneTitle") (T "ConvDoneBody" @((Split-Path $run.File -Leaf), $before, (Format-FileSize $size))) 'ok' $run.File
        return
    }
    # A half-written video looks like a finished one, so it is removed.
    Remove-FileQuiet @($run.File)
    if ($run.Cancelled) { Complete-Job (T 'JobStopped' @((Get-JobName 'convert'))) $run.Name 'stopped'; return }
    Complete-Job (T "ConvErrTitle") (T "ConvErrMsg" @((Get-LastLine $run.ErrText))) 'error'
}

function Open-ToolsFolder {
    try {
        $dir = Join-Path $PSScriptRoot "tools"
        if (-not (Test-Path -LiteralPath $dir)) { New-Item -ItemType Directory -Path $dir -Force | Out-Null }
        Start-Process "explorer.exe" -ArgumentList "`"$dir`""
    } catch {
        Write-AppLog 'Open tools folder' $_
        Show-Balloon (T "ToolsDirErrTitle") $_.Exception.Message ([System.Windows.Forms.ToolTipIcon]::Error)
    }
}

# --- Phone information ---
$script:PhoneInfoCmd = 'echo ===IP===; ip route 2>/dev/null; echo ===WLAN===; ip -f inet addr show wlan0 2>/dev/null; echo ===SIZE===; wm size 2>/dev/null; echo ===DENS===; wm density 2>/dev/null; echo ===DF===; df -h /data /storage/emulated /storage/*-* 2>/dev/null'

function Get-MarkedSection([string]$text, [string]$name) {
    # Text between ===NAME=== and the next ===MARK===
    if ($text -match "(?s)===$name===\r?\n?(.*?)(?:===[A-Z]+===|$)") { return $matches[1].Trim() }
    return ''
}

function ConvertFrom-PhoneInfo([string]$raw) {
    $last = { param([string]$text) $l = @(($text -split "`r?`n") | Where-Object { $_.Trim() }) | Select-Object -Last 1; if ($l) { $l.Trim() } else { '-' } }
    $ip = '-'
    if ((Get-MarkedSection $raw 'WLAN') -match 'inet\s+(\d+\.\d+\.\d+\.\d+)/') { $ip = $matches[1] }
    elseif ((Get-MarkedSection $raw 'IP') -match '(?m)dev\s+(?:wlan|swlan|wifi)\S*.*?src\s+(\d+\.\d+\.\d+\.\d+)') { $ip = $matches[1] }
    $storage = @((Get-MarkedSection $raw 'DF') -split "`r?`n" | ForEach-Object { $_.TrimEnd() } | Where-Object { $_ } | Select-Object -Unique) -join "`r`n"
    return @{
        Ip      = $ip
        Size    = (& $last (Get-MarkedSection $raw 'SIZE'))
        Density = (& $last (Get-MarkedSection $raw 'DENS'))
        Storage = $(if ($storage) { $storage } else { '-' })
    }
}

function Show-DeviceInfoDialog {
    $serial = Get-RequiredSerial (T "DevInfoTitle")
    if (-not $serial) { return }
    $text = Invoke-NamedOperation (T "DevInfoFetching") {
        $header = Get-DeviceLogHeader $serial (T "DevInfoTitle")
        $info = ConvertFrom-PhoneInfo (Invoke-AdbUtf8 "-s `"$serial`" shell `"$($script:PhoneInfoCmd)`"" 6000).Output
        if ($null -eq $script:DeviceCaps -or $script:DeviceCaps.Serial -cne $serial) { [void](Get-DeviceCapabilities $serial) }
        $header + (@(
            "$(T 'DevInfoRoot') : $(Get-RootStatusLabel $script:DeviceCaps)",
            "$(T 'DevInfoWifiIp') : $($info.Ip)",
            "$(T 'DevInfoScreen') : $($info.Size) | $($info.Density)",
            "$(T 'DevInfoBattery') : $($script:BatteryDetailText)",
            "$(T 'DevInfoBridge') : $($script:BridgeStatusText)",
            "", "--- $(T 'DevInfoStorage') ---", $info.Storage
        ) -join "`r`n")
    }
    Show-ReportDialog "$(T 'DevInfoTitle') $([char]0x2014) $($script:ActiveModel)" $text 720 520
}

# --- Saving installed apps as APK files ---
function Get-PackageApkPaths([string]$serial, [string]$pkg) {
    if ($pkg -notmatch '^[A-Za-z0-9_.]+$') { return @() }
    $out = Invoke-Adb "-s `"$serial`" shell pm path $pkg" 6000
    return @(($out -split "`r?`n") | ForEach-Object { if ($_.Trim() -match '^package:(.+\.apk)$') { $matches[1].Trim() } })
}

function Export-PackageApk([string]$serial, [string]$pkg) {
    $paths = @(Get-PackageApkPaths $serial $pkg)
    if ($paths.Count -eq 0) { Complete-Job (T "AppExportTitle") (T "AppMgrPullFail" @($pkg)) 'error'; return $false }
    $dir = Join-Path (Get-ResultsDirectory) (T "ApkFolderName")
    $name = "$(Get-SafeFileName $pkg)_" + (Get-Date).ToString("yyyy-MM-dd_HH-mm-ss")
    $subDir = $null
    if ($paths.Count -eq 1) { $targets = @((Join-Path $dir "$name.apk")) }
    else {
        # A split app consists of several APK files, so it gets its own folder.
        $subDir = Join-Path $dir $name
        $targets = @($paths | ForEach-Object { Join-Path $subDir ($_.Substring($_.LastIndexOf('/') + 1)) })
    }
    $commands = @(for ($i = 0; $i -lt $paths.Count; $i++) { "-s `"$serial`" pull `"$($paths[$i])`" `"$($targets[$i])`"" })
    try {
        New-Item -ItemType Directory -Path (Split-Path $targets[0] -Parent) -Force | Out-Null
        [void](Start-AdbChain "apkpull" $commands @{ Serial = $serial; Pkg = $pkg; SafePkg = (Get-SafeFileName $pkg); Targets = $targets; SubDir = $subDir })
        Show-Balloon (T "AppExportTitle") (T "AppMgrPulling" @($pkg)) ([System.Windows.Forms.ToolTipIcon]::Info)
        return $true
    } catch {
        Write-AppLog 'APK export' $_
        Complete-Job (T "AppExportTitle") (T "AppMgrPullFail" @($pkg)) 'error'
        return $false
    }
}

# --- Caches and the app on screen ---
function Clear-PhoneAppCaches {
    $serial = Get-RequiredSerial (T "TrimCacheTitle")
    if (-not $serial) { return }
    if (-not (Confirm-SafeAction (T 'ClearCacheAsk' @($script:ActiveModel, $serial)) (T 'TrimCacheTitle'))) { return }
    if ($serial -cne $script:ActiveSerial) { return }
    $res = Invoke-NamedOperation (T "TrimCacheRunning") { Invoke-AdbUtf8 "-s `"$serial`" shell pm trim-caches 999999999999" 30000 }
    $text = "$($res.Output) $($res.Error)"
    if ($res.Success -and $text -notmatch 'Exception|Error|Permission denied') { Complete-Job (T "TrimCacheTitle") (T "TrimCacheDone") }
    else { Complete-Job (T "TrimCacheTitle") (T "TrimCacheErr" @((Format-ShortText $text))) 'warn' }
}

function Get-ForegroundPackage([string]$serial) {
    $sh = 'dumpsys window 2>/dev/null | grep -E ''mCurrentFocus|mFocusedApp'' | head -n 4; dumpsys activity activities 2>/dev/null | grep -E ''mResumedActivity|topResumedActivity'' | head -n 2'
    if ((Invoke-Adb "-s `"$serial`" shell `"$sh`"" 5000) -match '([a-zA-Z0-9_]+\.[a-zA-Z0-9_.]+)/[a-zA-Z0-9_.$]+') { return $matches[1] }
    return $null
}

function Stop-ForegroundApp {
    $serial = Get-RequiredSerial (T "FgStopTitle")
    if (-not $serial) { return }
    $pkg = Get-ForegroundPackage $serial
    if (-not $pkg) { Show-Balloon (T "FgStopTitle") (T "FgStopNotFound") ([System.Windows.Forms.ToolTipIcon]::Warning); return }
    Invoke-AppAction $serial $pkg 'stop'
}

# --- Phone storage in Windows Explorer (MTP) ---
$script:MtpPhoneNames   = 'Galaxy|Note|Samsung|LG|LGE|LM-|Pixel|Xiaomi|Redmi|POCO|Moto|Huawei|Honor|OnePlus|OPPO|Realme|Xperia|Sony|Nokia|ASUS|HTC|Lenovo|vivo|Nothing|Android|Phone|Telefon'
$script:MtpCardNames    = 'Karta|SD|Card|Zewn[eę]trz|External'
$script:MtpStorageNames = 'Phone|Telefon|Pami[eę][cć]|Internal|Wewn[eę]trz|Shared|Storage'

function Test-MtpDevice([string]$name, [string]$path) {
    # Drives, card readers and optical drives are not phones.
    if ($path -match '^[A-Za-z]:\\?$|usbstor|disk&ven_|cdrom') { return $false }
    return ($path -like '*\\?\*' -or $name -match $script:MtpPhoneNames)
}

function Test-MtpStorage([string]$name, [string]$targetType) {
    $isCard = ($name -match $script:MtpCardNames)
    if ($targetType -eq 'Card') { return $isCard }
    return (-not $isCard -and $name -match $script:MtpStorageNames)
}

function Get-MtpChild($folder, [string]$pattern) {
    if (-not $folder) { return $null }
    foreach ($it in $folder.Items()) {
        if ($it.Name -match $pattern) { return $it }
    }
    return $null
}

function Select-MtpDevice([object[]]$devices) {
    # More than one phone: the user picks, because Windows names do not tell which one is the active phone.
    if ($devices.Count -le 1) { return ($devices | Select-Object -First 1) }
    $choices = @()
    for ($i = 0; $i -lt $devices.Count; $i++) { $choices += @{ Id = [string]$i; Text = [string]$devices[$i].Name } }
    $picked = Show-ChoiceDialog 'ADB Monitor' (T 'MtpChoice') ($choices + @{ Id = ''; Text = (T 'BtnCancel') }) ''
    if ($picked -eq '') { return $null }
    return $devices[[int]$picked]
}

function Open-MtpFolder($storage, [bool]$openCamera) {
    if (-not $openCamera) { $storage.InvokeVerb(); return }
    $dcim = Get-MtpChild $storage.GetFolder '^DCIM$'
    if (-not $dcim) {
        Show-Balloon "ADB Monitor" (T "MtpNoDcim" @($storage.Name)) ([System.Windows.Forms.ToolTipIcon]::Info)
        $storage.InvokeVerb()
        return
    }
    $camera = Get-MtpChild $dcim.GetFolder '^Camera$'
    if ($camera) { $camera.InvokeVerb() } else { $dcim.InvokeVerb() }
}

function Open-PhoneStorage([string]$targetType, [bool]$openCamera = $false) {
    try {
        $shell = New-Object -ComObject Shell.Application
        $devices = @($shell.NameSpace(17).Items() | Where-Object { $_.IsFolder -and (Test-MtpDevice ([string]$_.Name) ([string]$_.Path)) })
        if ($devices.Count -eq 0) {
            Show-Balloon "ADB Monitor" (T "MtpNotFound") ([System.Windows.Forms.ToolTipIcon]::Warning)
            return
        }
        $device = Select-MtpDevice $devices
        if (-not $device) { return }
        foreach ($sub in $device.GetFolder.Items()) {
            if (Test-MtpStorage ([string]$sub.Name) $targetType) { Open-MtpFolder $sub $openCamera; return }
        }
        $what = if ($targetType -eq 'Card') { T 'StorageCard' } else { T 'StoragePhone' }
        Show-Balloon "ADB Monitor" (T "MtpNoStorage" @($device.Name, $what)) ([System.Windows.Forms.ToolTipIcon]::Warning)
    } catch {
        Write-AppLog 'Open phone storage' $_
        Show-Balloon "ADB Monitor" (T "MtpError" @($_.Exception.Message)) ([System.Windows.Forms.ToolTipIcon]::Error)
    }
}

# --- Clipboard -> phone ---
function Get-ClipboardText {
    try { return ([string][System.Windows.Forms.Clipboard]::GetText()).Trim() }
    catch { Write-AppLog 'Clipboard' $_; return '' }
}

function Open-ClipboardUrlOnPhone {
    $serial = Get-RequiredSerial (T "UrlTitle")
    if (-not $serial) { return }
    $clip = Get-ClipboardText
    if ($clip -match '^www\.') { $clip = "https://$clip" }
    if ($clip -notmatch '^(?i)https?://\S+$') {
        Show-Balloon (T "UrlTitle") (T "UrlInvalid") ([System.Windows.Forms.ToolTipIcon]::Warning)
        return
    }
    $safeUrl = ConvertTo-WinCrtDoubleQuoted ($clip.Replace("'", "'\''")) $false
    $res = Invoke-Adb "-s `"$serial`" shell `"am start -a android.intent.action.VIEW -d '$safeUrl'`"" 5000 $true
    if ($res -match '^(ERROR|TIMEOUT)|Error:|Exception') {
        Show-Balloon (T "UrlTitle") (T "UrlErr" @((Format-ShortText $res))) ([System.Windows.Forms.ToolTipIcon]::Error)
    } else {
        Show-Balloon (T "UrlTitle") (T "UrlSent" @(([uri]$clip).Host)) ([System.Windows.Forms.ToolTipIcon]::Info)
    }
}

function Send-ClipboardTextToPhone {
    $serial = Get-RequiredSerial (T "TextTitle")
    if (-not $serial) { return }
    $clean = ((Get-ClipboardText) -replace "`r?`n", " ").Trim()
    $problem = if (-not $clean) { T "TextEmpty" } elseif ($clean.Length -gt 500) { T "TextTooLong" @($clean.Length) } else { '' }
    $asciiText = if ($problem) { '' } else { ConvertTo-AsciiTranslit $clean }
    if (-not $problem -and -not $asciiText) { $problem = T "TextNoAsciiLeft" }
    if ($problem) { Show-Balloon (T "TextTitle") $problem ([System.Windows.Forms.ToolTipIcon]::Warning); return }

    # Escape characters for Android `input text` inside single-quoted shell arg + Windows CRT argument quoting
    $escaped = ConvertTo-WinCrtDoubleQuoted ($asciiText.Replace("'", "'\''").Replace(" ", "%s")) $false
    $ok = Test-AdbSuccess (Invoke-AdbUtf8 "-s `"$serial`" shell `"input text '$escaped'`"" 8000)
    $done = if ($asciiText -cne $clean) { T "TextSentAscii" @($asciiText.Length) } else { T "TextSent" @($asciiText.Length) }
    Show-CommandResult $ok (T "TextTitle") $done
}

# --- Copying files to the phone (background job, see 24-Jobs) ---
function Select-OpenFiles([string]$title, [string]$filter, [string]$folder = '') {
    $dlg = New-Object System.Windows.Forms.OpenFileDialog
    $dlg.Title = $title
    $dlg.Filter = $filter
    $dlg.Multiselect = $true
    if ($folder) { $dlg.InitialDirectory = $folder }
    try {
        if ((Invoke-InDialog { $dlg.ShowDialog() }) -ne [System.Windows.Forms.DialogResult]::OK) { return @() }
        return @($dlg.FileNames)
    } finally { $dlg.Dispose() }
}

function Push-FilesToPhone([string[]]$preselected = @()) {
    $serial = Get-RequiredSerial (T "PushTitle")
    if (-not $serial) { return }
    $files = @($preselected | Where-Object { $_ })
    if ($files.Count -eq 0) { $files = @(Select-OpenFiles (T "PushDialogTitle") (T "PushDialogFilter")) }
    if ($files.Count -eq 0) { return }
    if ($serial -cne $script:ActiveSerial) { Show-Balloon (T "PushTitle") (T "PhoneChanged") ([System.Windows.Forms.ToolTipIcon]::Warning); return }
    $argList = @()
    $leafs = @()
    foreach ($f in $files) {
        $name = Split-Path ($f.TrimEnd('\')) -Leaf
        $leaf = $name
        # Two files with the same name from different folders: the second one gets a number.
        for ($n = 2; $leafs -contains $leaf; $n++) { $leaf = "$([IO.Path]::GetFileNameWithoutExtension($name)) ($n)$([IO.Path]::GetExtension($name))" }
        $leafs += $leaf
        $argList += "-s `"$serial`" push `"$($f.TrimEnd('\'))`" `"/sdcard/Download/$leaf`""
    }
    try {
        Start-AdbChain "push" $argList @{ Serial = $serial; Leafs = $leafs; Sources = $files } | Out-Null
        Show-Balloon (T "PushTitle") (T "PushSending" @($files.Count)) ([System.Windows.Forms.ToolTipIcon]::Info)
    } catch {
        Write-AppLog 'Copy to phone' $_
        Show-Balloon (T "PushErrTitle") (T "PushErrBody" @($_.Exception.Message)) ([System.Windows.Forms.ToolTipIcon]::Error)
    }
}

# --- Screen recording made by the phone itself (up to 3 minutes, no extra tools) ---
function Toggle-ScreenRecord {
    if ($script:ScreenRecProcess) { Stop-ScreenRecord $false; return }
    $serial = Get-RequiredSerial (T "RecTitle")
    if (-not $serial) { return }
    try {
        $stamp  = (Get-Date).ToString("yyyy-MM-dd_HH-mm-ss")
        $remote = "/sdcard/Download/_adb_rec_${stamp}.mp4"
        $local  = Join-Path (Get-ResultsDirectory) "ScreenRecord_$(Get-SafeFileName $script:ActiveModel)_${stamp}.mp4"
        $p = Start-Process -FilePath $script:AdbPath -ArgumentList "-s `"$serial`" shell screenrecord --time-limit 180 `"$remote`"" -WindowStyle Hidden -PassThru
        $script:ScreenRecProcess    = $p
        $script:ScreenRecRemotePath = $remote
        $script:ScreenRecLocalPath  = $local
        $script:ScreenRecSerial     = $serial
        $script:ScreenRecStarted    = Get-Date
        Show-Balloon (T "RecStartedTitle") (T "RecStartedBody") ([System.Windows.Forms.ToolTipIcon]::Info)
    } catch {
        Write-AppLog 'Screen recording' $_
        Show-Balloon (T "RecErrTitle") $_.Exception.Message ([System.Windows.Forms.ToolTipIcon]::Error)
    }
}

function Get-RecordingToStop {
    # Hands over the running recording: from now on the program treats it as stopped.
    # Signal 2 lets Android write the end of the MP4 file; without it the recording cannot be played.
    $ctx = @{
        Proc = $script:ScreenRecProcess; Serial = $script:ScreenRecSerial
        Remote = $script:ScreenRecRemotePath; Local = $script:ScreenRecLocalPath
        Command = "-s `"$($script:ScreenRecSerial)`" shell `"" + 'pkill -2 screenrecord 2>/dev/null || kill -2 $(pidof screenrecord 2>/dev/null) 2>/dev/null' + '"'
    }
    $script:ScreenRecProcess    = $null
    $script:ScreenRecRemotePath = $null
    $script:ScreenRecLocalPath  = $null
    $script:ScreenRecSerial     = $null
    return $ctx
}

function Close-ScreenRecord {
    # When the program closes: copying could take minutes, so the recording stays on the phone.
    if (-not $script:ScreenRecProcess) { return }
    $ctx = Get-RecordingToStop
    [void](Invoke-AdbUtf8 $ctx.Command 3000)
    Stop-ToolProcess $ctx.Proc
    Write-AppLog "Recording kept on phone: $($ctx.Remote)"
}

function Stop-ScreenRecord([bool]$autoStopped = $false) {
    if (-not $script:ScreenRecProcess) { return }
    $ctx = Get-RecordingToStop
    if (-not $autoStopped) { Show-Balloon (T "RecTitle") (T "RecStopping") ([System.Windows.Forms.ToolTipIcon]::Info) }
    $key = "rec:$($ctx.Remote)"
    if (-not (Start-AdbAsync $key $ctx.Command 4000 {
        param($reply, $ctx)
        Start-DelayedCall "rec:$($ctx.Remote):pull" 1500 { param($reply, $ctx) Start-RecordingPull $ctx } $ctx
    } $ctx)) { Start-RecordingPull $ctx }
}

function Start-RecordingPull($ctx) {
    Stop-ToolProcess $ctx.Proc
    try {
        Start-AdbChain "recpull" @("-s `"$($ctx.Serial)`" pull `"$($ctx.Remote)`" `"$($ctx.Local)`"") @{ Serial = $ctx.Serial; Remote = $ctx.Remote; Local = $ctx.Local } | Out-Null
    } catch {
        Write-AppLog 'Recording copy' $_
        Show-Balloon (T "RecErrTitle") (T "RecPullKept" @($_.Exception.Message, $ctx.Remote)) ([System.Windows.Forms.ToolTipIcon]::Error)
    }
}

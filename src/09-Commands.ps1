# --- Every command of the program in one table: menus, the panel and the tests read it from here ---
# Key: text; Run: action (gets the entry itself); Cap/Tag: phone feature it needs and the note shown without it;
# Adv: only with "Show advanced features"; Check: tick; Text: other text in some state; On: extra condition; Any: works while a window is open.
$script:AppCommands = @{
    # Phone and screen
    screenshot   = @{ Key = 'MenuScreenshot'; Any = $true; Run = { Take-Screenshot } }
    mirror       = @{ Key = 'MenuMirror'; Any = $true; Cap = 'CanScrcpy'; Tag = 'CapTagAndroid5'; Run = { Start-ScrcpyProfile '' } }
    record       = @{ Key = 'MenuScreenRec'; Any = $true; Cap = 'CanScreenRecord'; Tag = 'CapTagAndroid44'; Text = { if ($script:ScreenRecProcess) { T 'MenuScreenRecStop' } }; Run = { Toggle-ScreenRecord } }
    mirroroff    = @{ Key = 'MenuScrcpyOff'; Cap = 'CanScrcpy'; Tag = 'CapTagAndroid5'; Run = { Start-ScrcpyProfile 'screenoff' } }
    mirrorwifi   = @{ Key = 'MenuScrcpyWifi'; Cap = 'CanScrcpy'; Tag = 'CapTagAndroid5'; Run = { Start-ScrcpyProfile 'wifi' } }
    mirrorrec    = @{ Key = 'MenuScrcpyRec'; Cap = 'CanScrcpy'; Tag = 'CapTagAndroid5'; Run = { Start-ScrcpyProfile 'record' } }
    audiorec     = @{ Key = 'MenuScrcpyAudioRec'; Cap = 'CanScrcpy'; Tag = 'CapTagAndroid5'; Text = { if (Get-AudioRecording) { T 'MenuScrcpyAudioRecStop' } }; Run = { Start-ScrcpyExtra 'audiorec' } }
    camera       = @{ Key = 'MenuScrcpyCamera'; Cap = 'CanScrcpy'; Tag = 'CapTagAndroid5'; Run = { Start-ScrcpyExtra 'camera' } }
    newdisplay   = @{ Key = 'MenuScrcpyNewDisp'; Cap = 'CanScrcpy'; Tag = 'CapTagAndroid5'; Run = { Start-ScrcpyExtra 'newdisplay' } }
    otg          = @{ Key = 'MenuScrcpyOtg'; Run = { Start-ScrcpyExtra 'otg' } }

    # Files
    push         = @{ Key = 'MenuPushFile'; Run = { Select-AndSendFiles } }
    dropwin      = @{ Key = 'MenuDropWin'; Run = { Show-DropWindow } }
    openphone    = @{ Key = 'MenuOpenPhone'; Run = { Open-PhoneStorage 'Phone' $false } }
    opencard     = @{ Key = 'MenuOpenCard'; Run = { Open-PhoneStorage 'Card' $false } }
    photophone   = @{ Key = 'MenuPhotoPhone'; Run = { Open-PhoneStorage 'Phone' $true } }
    photocard    = @{ Key = 'MenuPhotoCard'; Run = { Open-PhoneStorage 'Card' $true } }
    openurl      = @{ Key = 'MenuOpenUrlClip'; Run = { Open-ClipboardUrlOnPhone } }
    typeclip     = @{ Key = 'MenuTypeClip'; Run = { Send-ClipboardTextToPhone } }
    convert      = @{ Key = 'MenuConvertVideo'; Run = { Convert-VideoWithFfmpeg } }

    # Apps
    appmanager   = @{ Key = 'MenuAppManager'; Cap = 'CanDebloat'; Tag = 'CapTagAndroid5'; Run = { Show-AppManagerDialog 0 } }
    apk          = @{ Key = 'MenuApk'; Run = { Install-Apk } }
    stopapp      = @{ Key = 'MenuForceStopFg'; Cap = 'CanDebloat'; Tag = 'CapTagAndroid5'; Run = { Stop-ForegroundApp } }
    trimcache    = @{ Key = 'MenuTrimCache'; Cap = 'CanDebloat'; Tag = 'CapTagAndroid5'; Run = { Clear-PhoneAppCaches } }
    uadupdate    = @{ Key = 'MenuUadUpdate'; Run = { Update-UadList } }

    # Battery and charging
    batrefresh   = @{ Key = 'MenuBatRefresh'; Run = { Show-BatteryNow } }
    bathealth    = @{ Key = 'MenuBatHealth'; Run = { Show-BatteryHealthDialog } }
    popup        = @{ Key = 'MenuBatPopup'; Check = { $script:ChargeLimitPopup }; Run = { Switch-ChargePopup } }
    plug         = @{ Key = 'MenuPlug'; Run = { Show-SmartPlugDialog } }
    resume       = @{ Key = 'MenuBatResume'; On = { $script:Recovery.Count -gt 0 -or $script:RecoveryBlocked }; Run = { Resume-ChargingByUser } }
    cutoff       = @{ Key = 'MenuBatCutoff'; Adv = $true; Cap = 'HasRoot'; Tag = 'CapTagNoRoot'; Check = { $script:AutoChargeCutoff }; Run = { Switch-RootCutoff } }
    hook         = @{ Key = 'MenuBatHook'; Adv = $true; Run = { Edit-ChargeHook } }

    # Diagnostics
    diagnostics  = @{ Key = 'MenuDiagWindow'; Run = { Show-DiagnosticsDialog } }
    deviceinfo   = @{ Key = 'MenuDeviceInfo'; Run = { Show-DeviceInfoDialog } }
    compat       = @{ Key = 'MenuFeatureCompat'; Run = { Show-FeatureCompatibilityDialog } }
    logcat       = @{ Key = 'MenuLogcatNow'; Run = { Save-LogcatSnapshot $false } }
    logcaterr    = @{ Key = 'MenuLogcatErr'; Run = { Save-LogcatSnapshot $true } }
    logcatlive   = @{ Key = 'MenuLogcatLive'; Text = { if ($script:LogcatProcess) { T 'MenuLogcatStop' } }; Run = { Toggle-LiveLogcat } }
    dmesg        = @{ Key = 'MenuDmesg'; Adv = $true; Cap = 'CanDmesg'; Tag = 'CapTagNoRoot'; Run = { Save-DmesgLog } }
    bugreport    = @{ Key = 'MenuBugreport'; Cap = 'CanBugreportZip'; Tag = 'CapTagAndroid7'; Run = { Start-Bugreport } }
    crashwatch   = @{ Key = 'MenuCrashWatch'; Check = { $script:CrashWatchEnabled }; Run = { Set-CrashWatch (-not $script:CrashWatchEnabled) } }
    openlogs     = @{ Key = 'MenuOpenLogs'; Run = { Open-LogsFolder } }
    diag         = @{ Key = 'MenuDiag'; Run = { Save-Diagnostics } }

    # Phone settings
    anim05       = @{ Key = 'MenuPsAnim05'; Run = { Invoke-PhoneSettingAction 'anim05' } }
    anim1        = @{ Key = 'MenuPsAnim1'; Run = { Invoke-PhoneSettingAction 'anim1' } }
    anim0        = @{ Key = 'MenuPsAnim0'; Run = { Invoke-PhoneSettingAction 'anim0' } }
    darkon       = @{ Key = 'MenuPsDarkOn'; Run = { Invoke-PhoneSettingAction 'darkon' } }
    darkoff      = @{ Key = 'MenuPsDarkOff'; Run = { Invoke-PhoneSettingAction 'darkoff' } }
    stayon       = @{ Key = 'MenuPsStayOn'; Run = { Invoke-PhoneSettingAction 'stayon' } }
    stayoff      = @{ Key = 'MenuPsStayOff'; Run = { Invoke-PhoneSettingAction 'stayoff' } }
    density      = @{ Key = 'MenuPsDpi'; Adv = $true; Run = { Invoke-PhoneSettingAction 'density' } }
    resolution   = @{ Key = 'MenuPsRes'; Adv = $true; Run = { Invoke-PhoneSettingAction 'resolution' } }
    screenreset  = @{ Key = 'MenuPsReset'; Adv = $true; Run = { Invoke-PhoneSettingAction 'reset' } }

    # Restart of the phone
    reboot       = @{ Key = 'MenuRebNormal'; Run = { Invoke-PhoneReboot '' (T 'MenuRebNormal') } }
    recovery     = @{ Key = 'MenuRebRecov'; Run = { Invoke-PhoneReboot 'recovery' (T 'MenuRebRecov') } }
    bootloader   = @{ Key = 'MenuRebBoot'; Adv = $true; Run = { Invoke-PhoneReboot 'bootloader' (T 'MenuRebBoot') } }
    download     = @{ Key = 'MenuRebDown'; Adv = $true; Cap = 'CanDownloadMode'; Tag = 'CapTagSamsung'; Run = { Invoke-PhoneReboot 'download' (T 'MenuRebDown') } }
    sideload     = @{ Key = 'MenuSideload'; Adv = $true; Run = { Start-OtaSideload } }

    # Shizuku / Porter
    bridgecheck  = @{ Key = 'MenuBridgeCheck'; Run = { Invoke-CheckAndReconnectBridge } }
    shizuku      = @{ Key = 'MenuStartShizuku'; Run = { [void](Start-BridgeByUser 'Shizuku') } }
    porter       = @{ Key = 'MenuStartPorter'; Run = { [void](Start-BridgeByUser 'Porter') } }
    sdmaid       = @{ Key = 'MenuRunSdMaid'; Run = { Start-SdMaidSeWithBridge } }
    shizukucmd   = @{ Key = 'MenuEditShizuku'; Adv = $true; Run = { [void](Edit-BridgeCommand 'Shizuku') } }
    portercmd    = @{ Key = 'MenuEditPorter'; Adv = $true; Run = { [void](Edit-BridgeCommand 'Porter') } }
    bridgeauto   = @{ Key = 'MenuBridgeAuto'; Check = { $script:AutoReconnectBridge }; Run = { Switch-BridgeAuto } }

    # Connection and the program itself
    wifi         = @{ Key = 'MenuWifiWindow'; Run = { Show-WifiDialog } }
    wificable    = @{ Key = 'MenuWifiConn'; Run = { Connect-AdbWifi } }
    wifipair     = @{ Key = 'MenuWifiPair11'; Run = { Pair-AdbWifi11 } }
    wifioff      = @{ Key = 'MenuWifiDiscon'; Run = { Disconnect-WifiCommand } }
    portfwd      = @{ Key = 'MenuPortFwd'; Adv = $true; Run = { Show-PortForwardDialog } }
    gnirehtet    = @{ Key = 'MenuGnirehtet'; Adv = $true; Text = { if ($script:GnirehtetProcess) { T 'MenuGnirehtetStop' } }; Run = { Switch-Gnirehtet } }
    cmd          = @{ Key = 'MenuCmd'; Adv = $true; Run = { Open-AdbConsole } }
    jobs         = @{ Key = 'MenuJobs'; Run = { Show-JobsDialog } }
    check        = @{ Key = 'MenuCheckNow'; Any = $true; Run = { Request-StatusRefresh $true } }
    restartadb   = @{ Key = 'MenuRestartAdb'; Run = { Restart-AdbServer } }
    updates      = @{ Key = 'MenuCheckUpdates'; Run = { Check-GitHubUpdates } }
    repo         = @{ Key = 'MenuSetGitHubRepo'; Run = { [void](Edit-GitHubRepo) } }
    panel        = @{ Key = 'TrayPanel'; Any = $true; Run = { Show-Panel } }
    settings     = @{ Key = 'TraySettings'; Run = { Show-SettingsDialog } }
    exit         = @{ Key = 'MenuExit'; Any = $true; Run = { Request-AppExit } }
    langpl       = @{ Label = 'Polski (PL)'; Check = { $script:Lang -eq 'PL' }; Run = { Set-AppLanguage 'PL' } }
    langen       = @{ Label = 'English (EN)'; Check = { $script:Lang -eq 'EN' }; Run = { Set-AppLanguage 'EN' } }
    autostart    = @{ Key = 'MenuAutostart'; Check = { Test-WindowsAutostart }; Run = { [void](Set-WindowsAutostart (-not (Test-WindowsAutostart))) } }
    toasts       = @{ Key = 'MenuToasts'; Check = { $script:UseToasts }; Run = { Set-UseToasts (-not $script:UseToasts); Save-MonitorConfig } }
    pathadb      = @{ Key = 'MenuPathAdb'; Run = { [void](Select-AdbExecutable) } }
    pathscrcpy   = @{ Key = 'MenuPathScrcpy'; Run = { [void](Select-ToolByUser 'Scrcpy') } }
    pathffmpeg   = @{ Key = 'MenuPathFfmpeg'; Run = { [void](Select-ToolByUser 'Ffmpeg') } }
    pathgnir     = @{ Key = 'MenuPathGnir'; Run = { [void](Select-ToolByUser 'Gnirehtet') } }
    pathaapt2    = @{ Key = 'MenuPathAapt2'; Run = { [void](Select-ToolByUser 'Aapt2') } }
    pathbundle   = @{ Key = 'MenuPathBundletool'; Run = { [void](Select-ToolByUser 'Bundletool') } }
    toolsdir     = @{ Key = 'MenuOpenTools'; Run = { Open-ToolsFolder } }

    # Shorter names of the same actions, with an access key, for the tray menu
    traymirror   = @{ Key = 'TrayMirror'; Same = 'mirror' }
    trayshot     = @{ Key = 'TrayShot'; Same = 'screenshot' }
    trayrecord   = @{ Key = 'TrayRecord'; Same = 'record' }
    traysend     = @{ Key = 'TraySend'; Same = 'push' }
}
foreach ($value in 0, 75, 80, 85, 90, 95) {
    $script:AppCommands["limit$value"] = @{ Value = $value; Label = "$value%"; Check = { param($c) $script:ChargeLimit -eq $c.Value }; Run = { param($c) Set-ChargeLimit $c.Value } }
}
$script:AppCommands['limit0'].Key = 'LimitOff'
$script:AppCommands['limit80'].Key = 'Limit80Rec'

function Get-CommandEntry([string]$id) {
    # The entry with everything taken over from the command it is another name for.
    $own = $script:AppCommands[$id]
    if (-not $own -or -not $own.Same) { return $own }
    $entry = $script:AppCommands[$own.Same].Clone()
    if (-not ($entry.Text -and (& $entry.Text $entry))) { $entry.Key = $own.Key }
    return $entry
}

function Get-CommandState([string]$id) {
    # Text, tick and availability of a command right now.
    $c = Get-CommandEntry $id
    $text = if ($c.Text) { [string](& $c.Text $c) } else { '' }
    if (-not $text) { $text = if ($c.Key) { T $c.Key } else { $c.Label } }
    $enabled = (-not $c.On -or [bool](& $c.On $c))
    $caps = $script:DeviceCaps
    if ($c.Cap -and $caps -and $caps.Sdk -gt 0 -and -not $caps[$c.Cap]) { $enabled = $false; $text = "$text [$(T $c.Tag)]" }
    if (-not $c.Any -and ($script:DialogDepth -gt 0 -or $script:UiBusy)) { $enabled = $false }
    return @{ Text = $text; Enabled = $enabled; Checked = [bool]($c.Check -and (& $c.Check $c)) }
}

function Test-CommandVisible([string]$id, [bool]$showAll) {
    return ($showAll -or $script:ShowAdvanced -or -not (Get-CommandEntry $id).Adv)
}

function Invoke-AppCommand([string]$id) {
    if ($script:ExitRequested) { return }
    $c = Get-CommandEntry $id
    if (-not $c) { return }
    # A waiting operation or an open window comes first; two of them at once would mix up their results.
    if ($id -ne 'exit' -and ($script:UiBusy -or ($script:DialogDepth -gt 0 -and -not $c.Any))) { Show-OpenWindow; return }
    try { $null = & $c.Run $c } catch {
        Write-AppLog "Command $id" $_
        Show-Balloon 'ADB Monitor' $_.Exception.Message ([System.Windows.Forms.ToolTipIcon]::Error)
    }
}

function Show-OpenWindow {
    $form = @([System.Windows.Forms.Application]::OpenForms | Where-Object { $_.Visible -and $_ -ne $script:PanelForm -and $_ -ne $script:DropForm }) | Select-Object -Last 1
    if ($form) { $form.Activate(); [void][AdbMonitor.Native]::SetForegroundWindow($form.Handle) }
}

# --- Actions behind single menu entries ---
function Test-PersistentSerial([string]$serial) {
    return ($serial -cmatch '^[A-Za-z0-9_-]{1,128}$' -and $serial -notmatch '^(emulator-|unknown$|0+$)')
}

function Get-PersistentSelection {
    $serial = $script:PreferredSerial
    if (-not $script:RememberUsb -or -not (Test-PersistentSerial $serial)) { return '' }
    if ($serial -ceq $script:SavedUsbSerial) { return $serial }
    $usb = @($script:ConnectedDevices | Where-Object { $_.Type -eq 'USB' -and $_.Serial -ceq $serial })
    if ($usb.Count -eq 1) { return $serial }
    return ''
}

function Select-PhoneByUser([string]$serial, [string]$label) {
    if ($script:DialogDepth -or $script:UiBusy -or $script:SessionEnding) { return }
    # Revoke the old target before any event can issue another phone command.
    $script:PreferredSerial = $serial
    $script:ReselectPhone = $true
    Set-ActiveDevice $null
    $script:LastState = 'retry'
    $pending = T 'VerifyTarget' @($(if ($serial) { "$label [$serial]" } else { T 'MenuDevicesAuto' }))
    Set-TrayState 'waiting' $pending
    if ($script:RememberUsb) {
        $script:SavedUsbSerial = Get-PersistentSelection
        Save-MonitorConfig
    }
    Request-StatusRefresh $false
}

function Set-ChargeLimit([int]$value, [bool]$notifyUser = $true) {
    # Turning the limit off first gives charging back to every phone it was taken from.
    if ($value -eq 0 -and -not (Resolve-ChargeRecovery)) { return $false }
    $script:ChargeLimit = $value
    $script:ChargeLimitNotified = $false
    Save-MonitorConfig
    $msg = if ($value -eq 0) { T "LimitDisabledBody" } else { T "LimitSetBody" @($value) }
    if ($notifyUser) { Show-Balloon (T "LimitTitle") $msg ([System.Windows.Forms.ToolTipIcon]::Info) }
    return $true
}

function Switch-ChargePopup {
    $script:ChargeLimitPopup = -not $script:ChargeLimitPopup
    Save-MonitorConfig
    Show-Balloon (T "PopupTitle") $(if ($script:ChargeLimitPopup) { T "PopupOnBody" } else { T "PopupOffBody" }) ([System.Windows.Forms.ToolTipIcon]::Info)
}

function Switch-RootCutoff {
    $script:AutoChargeCutoff = -not $script:AutoChargeCutoff
    $script:ChargeLimitNotified = $false
    Save-MonitorConfig
    if ($script:AutoChargeCutoff) { Show-Balloon (T "CutoffRootTitle") (T "CutoffOnBody") ([System.Windows.Forms.ToolTipIcon]::Info) }
    else { Show-Balloon (T "CutoffTitle") (T "CutoffOffBody") ([System.Windows.Forms.ToolTipIcon]::Info) }
}

function Edit-ChargeHook {
    $val = Show-CommandInputDialog (T "HookDialogTitle") (T "HookDialogHint") $script:ChargeCutoffHook
    if ($null -eq $val) { return }
    $script:ChargeCutoffHook = $val
    Save-MonitorConfig
    Show-Balloon (T "LimitTitle") $(if ($val) { T "HookSavedBody" } else { T "HookClearedBody" }) ([System.Windows.Forms.ToolTipIcon]::Info)
}

function Resume-ChargingByUser {
    # Works without the phone too: a smart plug can always be switched on.
    [void](Resolve-ChargeRecovery)
}

function Show-BatteryNow {
    if (-not (Get-RequiredSerial (T "BatPrefix"))) { return }
    $script:ConnectNotice = $false
    Stop-AsyncCalls 'battery'
    $ctx = @{ Serial = $script:ActiveSerial; Generation = $script:Generation }
    $reply = Invoke-NamedOperation (T 'WaitBattery') { Invoke-AdbUtf8 "-s `"$($ctx.Serial)`" shell `"$($script:BatteryShellCmd)`"" 8000 }
    if (-not (Test-CallTarget $ctx)) { return }
    Complete-BatteryRead $reply $ctx
    $icon = if ($script:LastBatInfo) { 'Info' } else { 'Warning' }
    Show-Balloon (T "BatPrefix") $script:BatteryDetailText $icon
}

function Set-CrashWatch([bool]$on) {
    $script:CrashWatchEnabled = $on
    if ($on) { $script:CrashLastStart = [DateTime]::MinValue } else { Stop-CrashWatcher }
    Save-MonitorConfig
}

function Set-UseToasts([bool]$on) {
    $script:UseToasts = $on
    $script:ToastFailCount = 0
}

function Start-BridgeByUser([string]$kind) {
    $serial = Get-RequiredSerial 'Shizuku / Porter'
    if ($serial) { return (Start-BridgeService $kind $serial $false) }
    return $false
}

function Switch-BridgeAuto {
    $script:AutoReconnectBridge = -not $script:AutoReconnectBridge
    Save-MonitorConfig
    Show-Balloon "Shizuku / Porter" $(if ($script:AutoReconnectBridge) { T "BridgeAutoOn" } else { T "BridgeAutoOff" }) ([System.Windows.Forms.ToolTipIcon]::Info)
}

function Open-AdbConsole {
    # A command window where adb, scrcpy and ffmpeg can be started by name.
    if (-not (Test-AdbPresent)) { Show-AdbMissing; return }
    $dirs = @(Split-Path $script:AdbPath -Parent)
    if ((Find-Scrcpy $false) -and $script:ScrcpyPath) { $dirs += Split-Path $script:ScrcpyPath -Parent }
    if ((Find-Ffmpeg $false) -and $script:FfmpegPath) { $dirs += Split-Path $script:FfmpegPath -Parent }
    $pathAdd = ($dirs | Select-Object -Unique) -join ";"
    Start-Process "cmd.exe" -WorkingDirectory $dirs[0] -ArgumentList "/k title $(T 'CmdTitle') & set `"ADB=$($script:AdbPath)`" & set `"PATH=$pathAdd;%PATH%`" & adb devices"
}

$script:ToolChoices = @{
    Scrcpy     = @{ Title = 'SelectScrcpyTitle'; Filter = 'SelectScrcpyFilter'; File = 'ScrcpyConfigFile'; Path = 'ScrcpyPath' }
    Ffmpeg     = @{ Title = 'SelectFfmpegTitle'; Filter = 'SelectFfmpegFilter'; File = 'FfmpegConfigFile'; Path = 'FfmpegPath' }
    Gnirehtet  = @{ Title = 'SelectGnirTitle'; Filter = 'SelectGnirFilter'; File = 'GnirehtetConfigFile'; Path = 'GnirehtetPath' }
    Aapt2      = @{ Title = 'SelectAapt2Title'; Filter = 'SelectAapt2Filter'; File = 'Aapt2ConfigFile'; Path = 'Aapt2Path' }
    Bundletool = @{ Title = 'SelectBundletoolTitle'; Filter = 'SelectBundletoolFilter'; File = 'BundletoolConfigFile'; Path = 'BundletoolPath' }
}

function Select-ToolByUser([string]$tool) {
    if ($tool -eq 'Adb') { return (Select-AdbExecutable) }
    $c = $script:ToolChoices[$tool]
    $p = Select-ExeManual (T $c.Title) (T $c.Filter) (Get-Variable -Name $c.File -Scope Script -ValueOnly)
    if (-not $p) { return $false }
    Set-Variable -Name $c.Path -Scope Script -Value $p
    if ($script:PathSaved) { Show-Balloon "ADB Monitor" (T "ToolPathSaved" @($p)) ([System.Windows.Forms.ToolTipIcon]::Info) }
    return $true
}

function Set-AppLanguage([string]$newLang) {
    if ($script:Lang -eq $newLang) { return }
    $script:Lang = $newLang
    Save-MonitorConfig
    Update-UiLanguage
    Show-Balloon (T "LangChangedTitle") (T "LangChangedBody") ([System.Windows.Forms.ToolTipIcon]::Info)
}

function Update-UiLanguage {
    # Menus are built when they open; windows that stay in memory are made again in the new language.
    if ($script:DropForm) { $script:DropForm.Close(); Show-DropWindow }
    if ($script:PanelForm) {
        $wasOpen = $script:PanelForm.Visible
        $script:PanelForm.Dispose()
        $script:PanelForm = $null
        if ($wasOpen) { Show-Panel }
    }
    Update-BridgeStatusText $script:LastBridgeStatus
    if ($script:LastBatInfo) { Add-BatteryTexts $script:LastBatInfo $script:ActiveSerial }
    Set-BatteryDisplay $script:LastBatInfo
    if ($script:LastState -eq 'device') { Show-DeviceStatusText }
    elseif ($script:AdbProblem) { Set-TrayState 'problem' (T @{ missing = 'AdbMissingShort'; hung = 'AdbHungTray'; gave_up = 'AdbGaveUpShort' }[$script:AdbProblem]) }
    else { $view = Get-StateView $script:LastState $null; Set-TrayState $view.Icon $view.Text }
}

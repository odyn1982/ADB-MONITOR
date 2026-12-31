# --- Shizuku, Porter (d4rken-org/porter) and SD Maid SE support ---
function Normalize-AdbCommandArgs([string]$rawCmd) {
    if (-not $rawCmd) { return "" }
    $cmd = $rawCmd.Trim()
    $cmd = $cmd -replace '^&\s*', ''
    $cmd = $cmd -replace '^"[^"]*adb(?:\.exe)?"\s+', ''
    $cmd = $cmd -replace "^'[^']*adb(?:\.exe)?'\s+", ''
    $cmd = $cmd -replace '^(?:\.[\\/])?(?:[^\s]*[\\/])?adb(?:\.exe)?\s+', ''
    $cmd = $cmd -replace '^-s\s+\S+\s+', ''
    $cmd = $cmd.Trim()
    if (-not $cmd) { return "" }
    if ($cmd -notmatch '^(?i)shell\s+') {
        $cmd = "shell $cmd"
    }
    return $cmd
}

# Note: the space after $( in "$( (ps ..." is critical for Android mksh (without it, double-paren is arithmetic!)
$script:BridgeShellCmd = 'echo SHIZUKU_PKG=$(pm path moe.shizuku.privileged.api 2>/dev/null | head -n 1); echo PORTER_PKG=$(pm list packages 2>/dev/null | grep -i eu.darken.porter | head -n 1 | cut -d: -f2); echo SDMSE_PKG=$(pm list packages 2>/dev/null | grep -i eu.darken.sdmse | head -n 1 | cut -d: -f2); echo SHIZUKU_RUN=$( (ps -A -o ARGS 2>/dev/null || ps -A 2>/dev/null || ps 2>/dev/null) | grep -E ''shizuku_server|rikka\.shizuku\.server|app_process.*shizuku'' | grep -v grep | head -n 1); echo PORTER_RUN=$( (ps -A -o ARGS 2>/dev/null || ps -A 2>/dev/null || ps 2>/dev/null) | grep -iE ''porter_server|eu\.darken\.porter.*(server|daemon|starter)|app_process.*porter'' | grep -v grep | head -n 1)'
$script:ShizukuPackage = "moe.shizuku.privileged.api"

function ConvertFrom-BridgeText([string]$out) {
    if ($out -notmatch '(?m)^SHIZUKU_PKG=') { return $null }
    $st = @{
        ShizukuInstalled = ($out -match '(?m)^SHIZUKU_PKG=package:')
        ShizukuRunning   = ($out -match '(?m)^SHIZUKU_RUN=\S+')
        PorterPackage    = $(if ($out -match '(?m)^PORTER_PKG=(\S+)') { $matches[1].Trim() } else { $null })
        PorterRunning    = ($out -match '(?m)^PORTER_RUN=\S+')
        SdMaidPackage    = $(if ($out -match '(?m)^SDMSE_PKG=(\S+)') { $matches[1].Trim() } else { $null })
    }
    # Porter starts the same server as Shizuku: without Shizuku installed the running one belongs to Porter.
    if (-not $st.PorterRunning -and $st.PorterPackage -and -not $st.ShizukuInstalled -and $st.ShizukuRunning) {
        $st.PorterRunning = $true
        $st.ShizukuRunning = $false
    }
    return $st
}

function Get-PrivilegeBridgeStatus([string]$serial) {
    if (-not $serial) { return $null }
    $reply = Invoke-AdbUtf8 "-s `"$serial`" shell `"$($script:BridgeShellCmd)`"" 5000
    return (ConvertFrom-BridgeText $reply.Output)
}

function Request-BridgeStatus([bool]$autoStart, [string]$startedKind = '') {
    # Background version for the monitor: after connecting and after an automatic start.
    if (-not $script:ActiveSerial) { return }
    $ctx = @{ Serial = $script:ActiveSerial; Generation = $script:Generation; AutoStart = $autoStart; StartedKind = $startedKind }
    if (-not (Start-AdbAsync 'bridge' "-s `"$($ctx.Serial)`" shell `"$($script:BridgeShellCmd)`"" 8000 {
        param($reply, $ctx) Complete-BridgeStatus (ConvertFrom-BridgeText $reply.Output) $ctx
    } $ctx)) { $script:BridgeRetry = $ctx }
}

function Complete-BridgeStatus($st, $ctx) {
    if (-not (Test-CallTarget $ctx)) { return }
    Update-BridgeStatusText $st
    if ($ctx.StartedKind) { Show-BridgeStartResult $st $ctx.StartedKind; return }
    if ($st -and $ctx.AutoStart) { Start-BridgeAutomatically $st $ctx }
}

function Show-BridgeStartResult($st, [string]$kind, [string]$reason = '') {
    if (Test-BridgeRunning $st $kind) {
        Show-Balloon (T "BridgeReconnectedTitle") (T "BridgeReconnectedBody" @($kind, $script:BridgeStatusText)) ([System.Windows.Forms.ToolTipIcon]::Info)
        return
    }
    if (-not $reason) { $reason = T 'BridgeNoResponse' }
    Show-Balloon (T "BridgeNotDetectedTitle" @($kind)) (T "BridgeNotDetectedBody" @((Format-ShortText $reason 140))) ([System.Windows.Forms.ToolTipIcon]::Warning)
}

function Test-BridgeRunning($st, [string]$kind) {
    if (-not $st) { return $false }
    return ($st.ShizukuRunning -or ($kind -eq 'Porter' -and $st.PorterRunning))
}

function Update-BridgeStatusText($st) {
    $script:LastBridgeStatus = $st
    if ($null -eq $st) { $script:BridgeStatusText = T "BridgeNoAdb"; return }
    $sStr = if ($st.ShizukuRunning) { T "BridgeRunning" } elseif ($st.ShizukuInstalled) { T "BridgeStopped" } else { T "BridgeNotInstalled" }
    $pStr = if ($st.PorterRunning)  { T "BridgeRunning" } elseif ($st.PorterPackage)    { T "BridgeStopped" } else { T "BridgeNotInstalled" }
    $mStr = if ($st.SdMaidPackage)  { "OK" } else { T "BridgeNotInstalled" }
    $script:BridgeStatusText = T "BridgeStatusFmt" @($sStr, $pStr, $mStr)
}

function Get-BridgeToStart($st) {
    # Porter first: it also covers Shizuku. Nothing is started when one of them already runs.
    if ($st.PorterRunning -or $st.ShizukuRunning) { return $null }
    if ($st.PorterPackage -or $script:PorterCommand) { return "Porter" }
    if ($st.ShizukuInstalled -or $script:ShizukuCommand) { return "Shizuku" }
    return $null
}

function Get-BridgeProfile([string]$kind, $st) {
    if ($kind -eq 'Porter') {
        return @{ Package = $(if ($st) { $st.PorterPackage } else { $null }); Bins = @("libporter.so", "libshizuku.so", "libstarter.so"); Command = $script:PorterCommand }
    }
    return @{ Package = $(if ($st -and $st.ShizukuInstalled) { $script:ShizukuPackage } else { $null }); Bins = @("libshizuku.so", "libstarter.so"); Command = $script:ShizukuCommand }
}

function Set-BridgeCommand([string]$kind, [string]$command) {
    if ($kind -eq 'Porter') { $script:PorterCommand = $command } else { $script:ShizukuCommand = $command }
    Save-MonitorConfig
}

function Start-BridgeAutomatically($st, $ctx) {
    if (Test-BackgroundAdbBusy "bridge") { return }
    $kind = Get-BridgeToStart $st
    if (-not $kind) { return }
    $app = Get-BridgeProfile $kind $st
    $next = @{ Serial = $ctx.Serial; Generation = $ctx.Generation; Kind = $kind; Package = $app.Package; Bins = $app.Bins }
    if ($app.Command) { Start-BridgeChain $app.Command $next; return }
    if (-not $app.Package) { return }
    [void](Start-AdbAsync 'bridge-path' "-s `"$($ctx.Serial)`" shell pm path $($app.Package)" 5000 { param($reply, $ctx) Complete-BridgePath $reply $ctx } $next)
}

function Complete-BridgePath($reply, $ctx) {
    $dir = Get-BridgeAppDir $reply.Output
    if (-not $dir -or -not (Test-CallTarget $ctx)) { return }
    $cmd = Get-BridgeProbeCommand $dir $ctx.Package $ctx.Bins
    [void](Start-AdbAsync 'bridge-probe' "-s `"$($ctx.Serial)`" shell `"$cmd`"" 5000 {
        param($reply, $ctx)
        $found = Read-BridgeProbe $reply.Output
        if ($found -and (Test-CallTarget $ctx)) { Start-BridgeChain $found $ctx }
    } $ctx)
}

function Start-BridgeChain([string]$command, $ctx) {
    try { [void](Start-AdbChain "bridge" @("-s `"$($ctx.Serial)`" $(Normalize-AdbCommandArgs $command)") @{ Kind = $ctx.Kind; Serial = $ctx.Serial }) }
    catch { Write-AppLog 'Automatic Shizuku start' $_ }
}

# --- Finding the start command inside the installed app ---
function Get-BridgeAppDir([string]$pathOut) {
    foreach ($pattern in '(?m)^\s*package:(.+/base\.apk)\s*$', '(?m)^\s*package:(.+\.apk)\s*$') {
        if ($pathOut -match $pattern) {
            $apk = $matches[1].Trim()
            $idx = $apk.LastIndexOf('/')
            if ($idx -gt 0) { return $apk.Substring(0, $idx) }
        }
    }
    return $null
}

function Get-BridgeProbeCommand([string]$appDir, [string]$pkgName, [string[]]$bins) {
    $checks = New-Object System.Collections.Generic.List[string]
    foreach ($abi in "arm64", "arm", "x86_64", "x86") {
        foreach ($bin in $bins) { $checks.Add("if [ -x $appDir/lib/$abi/$bin ]; then echo FOUND:$appDir/lib/$abi/$bin; exit 0; fi") }
    }
    $checks.Add('for d in ' + "$appDir/lib/arm64 $appDir/lib/arm $appDir/lib/x86_64 $appDir/lib/x86" + '; do for f in $d/lib*porter*.so $d/lib*shizuku*.so $d/lib*starter*.so; do if [ -x $f ]; then echo FOUND:$f; exit 0; fi; done; done')
    $checks.Add("for s in /storage/emulated/0/Android/data/$pkgName/start.sh /storage/emulated/0/Android/data/$pkgName/files/start.sh /sdcard/Android/data/$pkgName/start.sh; do if [ -f `$s ]; then echo FOUND_SH:`$s; exit 0; fi; done")
    return ($checks -join "; ")
}

function Read-BridgeProbe([string]$res) {
    if ($res -match '(?m)^FOUND:(\S+)') { return "adb shell $($matches[1].Trim())" }
    if ($res -match '(?m)^FOUND_SH:(\S+)') { return "adb shell sh $($matches[1].Trim())" }
    return $null
}

function Find-BridgeStartCommand([string]$serial, [string]$pkgName, [string[]]$bins) {
    if (-not $serial -or -not $pkgName) { return $null }
    $dir = Get-BridgeAppDir (Invoke-AdbUtf8 "-s `"$serial`" shell pm path $pkgName" 5000).Output
    if (-not $dir) { return $null }
    return (Read-BridgeProbe (Invoke-AdbUtf8 "-s `"$serial`" shell `"$(Get-BridgeProbeCommand $dir $pkgName $bins)`"" 5000).Output)
}

# --- Commands started by the user ---
function Edit-BridgeCommand([string]$kind) {
    $st = if ($script:ActiveSerial) { Get-PrivilegeBridgeStatus $script:ActiveSerial } else { $null }
    $app = Get-BridgeProfile $kind $st
    $current = $app.Command
    if (-not $current -and $app.Package) { $current = Find-BridgeStartCommand $script:ActiveSerial $app.Package $app.Bins }
    $hint = if ($kind -eq 'Porter') { T "CmdHintPorter" } else { T "CmdHintShizuku" }
    $entered = Show-CommandInputDialog (T "CmdDialogTitle" @($kind)) $hint $current
    if ($null -eq $entered) { return $false }
    Set-BridgeCommand $kind $entered
    if (-not $script:ConfigSaved) { return $false }
    if ($entered) { Show-Balloon (T "CmdSavedTitle" @($kind)) (T "CmdSavedBody" @($kind)) ([System.Windows.Forms.ToolTipIcon]::Info) }
    else { Show-Balloon (T "CmdAutoTitle" @($kind)) (T "CmdAutoBody" @($kind)) ([System.Windows.Forms.ToolTipIcon]::Info) }
    return $true
}

function Get-BridgeCommandToRun([string]$kind, [string]$serial, $app, [bool]$silent) {
    if ($app.Command) { return $app.Command }
    $found = Find-BridgeStartCommand $serial $app.Package $app.Bins
    if ($found -or $silent) { return $found }
    if (Edit-BridgeCommand $kind) { return (Get-BridgeProfile $kind $null).Command }
    return $null
}

function Start-BridgeService([string]$kind, [string]$serial, [bool]$silent = $false) {
    if (-not $serial) {
        if (-not $silent) { Show-Balloon $kind (T "NoAdbConnected") ([System.Windows.Forms.ToolTipIcon]::Warning) }
        return $false
    }
    return (Invoke-NamedOperation (T 'WaitBridge' @($kind)) { Invoke-BridgeStart $kind $serial $silent })
}

function Invoke-BridgeStart([string]$kind, [string]$serial, [bool]$silent) {
    $app = Get-BridgeProfile $kind (Get-PrivilegeBridgeStatus $serial)
    if (-not $app.Package -and -not $app.Command) {
        if (-not $silent) { Show-Balloon $kind (T "AppNotInstalled" @($kind)) ([System.Windows.Forms.ToolTipIcon]::Warning) }
        return $false
    }
    $cmd = Get-BridgeCommandToRun $kind $serial $app $silent
    if (-not $cmd) {
        if (-not $silent) { Show-Balloon (T "BridgeNoCmdTitle" @($kind)) (T "BridgeNoCmdBody" @($kind)) ([System.Windows.Forms.ToolTipIcon]::Warning) }
        return $false
    }
    $res = Invoke-Adb "-s `"$serial`" $(Normalize-AdbCommandArgs $cmd)" 12000 $true
    if ($app.Command -and $app.Package -and ($res -match 'No such file|not found|inaccessible')) {
        # The app was updated and its folder has a new name: look the command up again and keep the new one.
        $fresh = Find-BridgeStartCommand $serial $app.Package $app.Bins
        if ($fresh -and $fresh -ne $cmd) {
            Set-BridgeCommand $kind $fresh
            $res = Invoke-Adb "-s `"$serial`" $(Normalize-AdbCommandArgs $fresh)" 12000 $true
        }
    }
    if (-not (Wait-UiDelay 1300 (T 'WaitBridge' @($kind)))) { return $false }
    $st = Get-PrivilegeBridgeStatus $serial
    Update-BridgeStatusText $st
    $ok = Test-BridgeRunning $st $kind
    if (-not $silent) {
        if ($ok) { Show-Balloon (T "BridgeStartedTitle" @($kind)) (T "BridgeStartedBody" @($kind)) ([System.Windows.Forms.ToolTipIcon]::Info) }
        else { Show-BridgeStartResult $st $kind $res }
    }
    return $ok
}

function Invoke-CheckAndReconnectBridge {
    $serial = Get-RequiredSerial "Shizuku / Porter"
    if (-not $serial) { return }
    $st = Get-PrivilegeBridgeStatus $serial
    Update-BridgeStatusText $st
    if ($null -eq $st) { Show-Balloon "Shizuku / Porter" (T 'BridgeNoResponse') ([System.Windows.Forms.ToolTipIcon]::Warning); return }
    $kind = Get-BridgeToStart $st
    if ($kind) { [void](Start-BridgeService $kind $serial $false); return }
    Show-Balloon (T "BridgeStatusBalloon") $script:BridgeStatusText ([System.Windows.Forms.ToolTipIcon]::Info)
}

function Start-SdMaidSeWithBridge {
    $serial = Get-RequiredSerial "SD Maid SE"
    if (-not $serial) { return }
    $st = Get-PrivilegeBridgeStatus $serial
    Update-BridgeStatusText $st
    if (-not ($st -and $st.SdMaidPackage)) {
        Show-Balloon "SD Maid SE" (T "SdMaidNotInstalled") ([System.Windows.Forms.ToolTipIcon]::Warning)
        return
    }
    $pkg = $st.SdMaidPackage
    $bridgeInfo = ""
    $kind = Get-BridgeToStart $st
    if ($kind -and (Start-BridgeService $kind $serial $true)) { $bridgeInfo = T "SdMaidStartedBridge" @($kind) }
    $ops = "appops set $pkg GET_USAGE_STATS allow"
    if ($script:DeviceCaps -and $script:DeviceCaps.CanManageExtStorage) { $ops += "; appops set $pkg MANAGE_EXTERNAL_STORAGE allow" }
    [void](Invoke-Adb "-s `"$serial`" shell `"$ops`"" 4000)
    $run = Invoke-AdbUtf8 "-s `"$serial`" shell monkey -p $pkg -c android.intent.category.LAUNCHER 1" 6000
    Request-BridgeStatus $false
    if ($run.Success) { Show-Balloon (T "SdMaidReadyTitle") (T "SdMaidReadyBody" @($bridgeInfo)) ([System.Windows.Forms.ToolTipIcon]::Info) }
    else { Show-CommandResult $false 'SD Maid SE' '' }
}

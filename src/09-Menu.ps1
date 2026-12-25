# --- Menus, built from the command table each time they open (always current text, language and state) ---
# '-' separator; 'id' command; @{ Sub; Items } submenu; '@...' a part that depends on the phone.
$script:TrayLayout = @('@status', '-', 'trayshot', 'traymirror', 'trayrecord', 'traysend', '-', @{ Sub = 'TrayDevices'; Items = @('@devices', '-', 'wifi') }, 'panel', 'settings', '-', 'exit')

$script:LimitLayout = @('limit0', 'limit75', 'limit80', 'limit85', 'limit90', 'limit95')
$script:MirrorLayout = @('mirroroff', 'mirrorwifi', 'mirrorrec', '-', 'audiorec', 'camera', 'newdisplay', 'otg')
$script:PhoneSetLayout = @('anim05', 'anim1', 'anim0', '-', 'darkon', 'darkoff', 'stayon', 'stayoff', '-', 'density', 'resolution', 'screenreset')
$script:BridgeLayout = @('@bridge', '-', 'bridgecheck', 'shizuku', 'porter', 'sdmaid', '-', 'shizukucmd', 'portercmd', '-', 'bridgeauto')
$script:RebootLayout = @('reboot', 'recovery', 'bootloader', 'download', 'sideload')

$script:PanelLayouts = [ordered]@{
    PanelApps        = @('appmanager', 'apk', '-', 'stopapp', 'trimcache', 'uadupdate')
    PanelFiles       = @('push', 'dropwin', '-', 'openphone', 'opencard', 'photophone', 'photocard', '-', 'openurl', 'typeclip', 'convert')
    PanelBattery     = @('batrefresh', 'bathealth', '-', @{ Sub = 'MenuChargeLimit'; Items = $script:LimitLayout }, 'popup', 'plug', 'resume', '-', 'cutoff', 'hook')
    PanelDiagnostics = @('diagnostics', 'deviceinfo', 'compat', '-', 'logcat', 'logcaterr', 'logcatlive', 'openlogs', 'crashwatch', '-', 'dmesg', 'bugreport', 'diag')
    PanelMore        = @(@{ Sub = 'MenuScrcpy'; Items = $script:MirrorLayout }, @{ Sub = 'MenuPhoneSet'; Items = $script:PhoneSetLayout }, @{ Sub = 'MenuBridge'; Items = $script:BridgeLayout }, @{ Sub = 'MenuReboot'; Items = $script:RebootLayout },
        '-', 'wifi', 'wifioff', 'portfwd', 'gnirehtet', 'cmd', '-', 'jobs', 'check', 'restartadb', 'updates', 'settings')
}

# "Classic menu" from the settings: every command in the tray menu, in the order known from version 2.8.0
$script:ClassicLayout = @(
    '@version', '@status', '@caps', @{ Sub = 'MenuDevices'; Items = @('@devices') }, 'jobs', 'screenshot', 'mirror', '-',
    'openphone', 'opencard', @{ Sub = 'MenuPhotos'; Items = @('photocard', 'photophone') }, '-',
    @{ Sub = 'MenuQuick'; Items = @('openurl', 'typeclip', 'push', 'dropwin', '-', 'record', 'convert', '-', 'gnirehtet') },
    @{ Sub = 'MenuWifi'; Items = @('wificable', 'wifipair', 'wifi', '-', 'wifioff') },
    @{ Sub = 'MenuTools'; Items = @('deviceinfo', 'compat', 'cmd', 'apk', 'portfwd',
        @{ Sub = 'MenuPhoneSet'; Items = $script:PhoneSetLayout }, @{ Sub = 'MenuScrcpy'; Items = $script:MirrorLayout }, '-',
        @{ Sub = 'MenuApps'; Items = @('appmanager', '-', 'trimcache', 'stopapp', '-', 'uadupdate') },
        @{ Sub = 'MenuLogs'; Items = @('logcat', 'logcaterr', 'logcatlive', '-', 'dmesg', 'bugreport', 'crashwatch', '-', 'openlogs') }, '-',
        @{ Sub = 'MenuReboot'; Items = $script:RebootLayout }) },
    @{ Sub = 'MenuBattery'; Items = @('@battery', 'batrefresh', 'bathealth', '-', @{ Sub = 'MenuChargeLimit'; Items = $script:LimitLayout }, 'popup', 'hook', 'plug', '-', 'cutoff', 'resume') },
    @{ Sub = 'MenuBridge'; Items = $script:BridgeLayout }, '-', 'panel', 'diagnostics', 'check', 'restartadb',
    @{ Sub = 'MenuSettings'; Items = @('settings', '-', @{ Sub = 'MenuLanguage'; Items = @('langpl', 'langen') }, 'autostart', 'toasts', '-', 'updates', 'repo', '-',
        'pathadb', 'pathscrcpy', 'pathffmpeg', 'pathgnir', 'pathaapt2', 'pathbundle', 'toolsdir', 'diag') }, '-', 'exit'
)

function Get-LayoutCommands([object[]]$layout) {
    # Ids of all commands in a layout, submenus included.
    foreach ($entry in $layout) {
        if ($entry -is [hashtable]) { Get-LayoutCommands $entry.Items }
        elseif ($entry -notmatch '^[-@]') { $entry }
    }
}

function New-CommandItem([string]$id) {
    $state = Get-CommandState $id
    $item = New-Object System.Windows.Forms.ToolStripMenuItem($state.Text)
    $item.Tag = $id
    $item.Enabled = $state.Enabled
    $item.Checked = $state.Checked
    $item.Add_Click({ param($s, $e) Invoke-AppCommand ([string]$s.Tag) })
    return $item
}

function New-InfoItem([string]$text) {
    $item = New-Object System.Windows.Forms.ToolStripMenuItem($text.Replace('&', '&&'))
    $item.Enabled = $false
    return $item
}

function Add-DeviceItems($items) {
    $auto = New-Object System.Windows.Forms.ToolStripMenuItem((T "MenuDevicesAuto"))
    $auto.Checked = -not $script:PreferredSerial
    $auto.Enabled = ($script:DialogDepth -eq 0)
    $auto.Add_Click({ Select-PhoneByUser '' '' })
    [void]$items.Add($auto)
    if (@($script:ConnectedDevices).Count -eq 0) { [void]$items.Add((New-InfoItem (T "MenuDevicesNone"))); return }
    foreach ($d in $script:ConnectedDevices) {
        $label = "$($d.Model) [$($d.Type)] ($($d.Serial))"
        $item = New-Object System.Windows.Forms.ToolStripMenuItem($label.Replace('&', '&&'))
        $item.Tag = $d.Serial
        $item.Checked = ($script:ActiveSerial -ceq $d.Serial)
        $item.Enabled = ($script:DialogDepth -eq 0)
        $item.Add_Click({ param($s, $e) Select-PhoneByUser ([string]$s.Tag) $s.Text.Replace('&&', '&') })
        [void]$items.Add($item)
    }
}

function Add-SpecialItem($items, [string]$name) {
    switch ($name) {
        '@status' {
            # The first row says how the phone is connected; a click opens the panel with everything else.
            $item = New-Object System.Windows.Forms.ToolStripMenuItem(([string]$script:StatusText).Replace('&', '&&'))
            $item.Font = (Get-AppTheme).Font.Bold
            $item.AccessibleDescription = T 'TrayStatusHint'
            $item.ToolTipText = T 'TrayStatusHint'
            $item.Add_Click({ Invoke-AppCommand 'panel' })
            [void]$items.Add($item)
        }
        '@devices' { Add-DeviceItems $items }
        '@version' { [void]$items.Add((New-InfoItem "ADB Monitor v$($script:AppVersion) ($($script:Lang))")) }
        '@caps'    { $text = Get-CapsSummary; if ($text) { [void]$items.Add((New-InfoItem $text)) } }
        '@battery' { [void]$items.Add((New-InfoItem $script:BatteryDetailText)) }
        '@bridge'  { [void]$items.Add((New-InfoItem $script:BridgeStatusText)) }
    }
}

function Add-MenuItems($items, [object[]]$layout, [bool]$showAll) {
    $separator = $false
    foreach ($entry in $layout) {
        if ($entry -is [string] -and $entry -eq '-') { $separator = ($items.Count -gt 0); continue }
        if ($entry -is [string] -and $entry[0] -ne '@' -and -not (Test-CommandVisible $entry $showAll)) { continue }
        # A separator is added only when something follows it.
        if ($separator) { [void]$items.Add((New-Object System.Windows.Forms.ToolStripSeparator)); $separator = $false }
        if ($entry -is [hashtable]) {
            $sub = New-Object System.Windows.Forms.ToolStripMenuItem((T $entry.Sub))
            Add-MenuItems $sub.DropDownItems $entry.Items $showAll
            [void]$items.Add($sub)
        } elseif ($entry[0] -eq '@') { Add-SpecialItem $items $entry }
        else { [void]$items.Add((New-CommandItem $entry)) }
    }
}

function Update-MenuItems($menu, [object[]]$layout, [bool]$showAll) {
    $old = @($menu.Items)
    $menu.SuspendLayout()
    $menu.Items.Clear()
    Add-MenuItems $menu.Items $layout $showAll
    $menu.ResumeLayout($true)
    foreach ($item in $old) { $item.Dispose() }
}

function New-TrayMenu {
    $menu = New-Object System.Windows.Forms.ContextMenuStrip
    $menu.Add_Opening({
        param($s, $e)
        Update-MenuItems $s $(if ($script:ClassicMenu) { $script:ClassicLayout } else { $script:TrayLayout }) $script:ClassicMenu
        $e.Cancel = $false
    })
    return $menu
}

function New-PanelMenu([string]$name) {
    $menu = New-Object System.Windows.Forms.ContextMenuStrip
    $menu.Tag = $name
    $menu.Add_Opening({ param($s, $e) Update-MenuItems $s $script:PanelLayouts[[string]$s.Tag] $false; $e.Cancel = $false })
    return $menu
}

# --- Smart plug at charge limit (Shelly / Tasmota / Home Assistant) ---
function Get-SmartPlugRequest([string]$type, [string]$plugHost, [string]$entity, [bool]$on) {
    $h = ([string]$plugHost).Trim().TrimEnd('/')
    $plainHost = '^[A-Za-z0-9.\-]+(:\d{1,5})?$'
    switch ($type) {
        "Shelly1" {
            if ($h -notmatch $plainHost) { return $null }
            return @{ Method = "GET"; Uri = "http://$h/relay/0?turn=$(if ($on) { 'on' } else { 'off' })"; Body = $null; Token = $false }
        }
        "Shelly2" {
            if ($h -notmatch $plainHost) { return $null }
            return @{ Method = "GET"; Uri = "http://$h/rpc/Switch.Set?id=0&on=$(if ($on) { 'true' } else { 'false' })"; Body = $null; Token = $false }
        }
        "Tasmota" {
            if ($h -notmatch $plainHost) { return $null }
            return @{ Method = "GET"; Uri = "http://$h/cm?cmnd=Power%20$(if ($on) { 'On' } else { 'Off' })"; Body = $null; Token = $false }
        }
        "HomeAssistant" {
            if ($h -notmatch '^https://[A-Za-z0-9.\-]+(:\d{1,5})?$') { return $null }
            if ($entity -notmatch '^[a-z_]+\.[a-z0-9_]+$') { return $null }
            $svc = if ($on) { "turn_on" } else { "turn_off" }
            return @{ Method = "POST"; Uri = "$h/api/services/homeassistant/$svc"; Body = "{`"entity_id`":`"$entity`"}"; Token = $true }
        }
    }
    return $null
}

function Get-PlugToken {
    if (-not $script:PlugTokenEnc) { return "" }
    try {
        # DPAPI: readable only by this Windows user on this PC
        $sec = ConvertTo-SecureString $script:PlugTokenEnc -ErrorAction Stop
        $bstr = [System.Runtime.InteropServices.Marshal]::SecureStringToBSTR($sec)
        try { return [System.Runtime.InteropServices.Marshal]::PtrToStringBSTR($bstr) } finally { [System.Runtime.InteropServices.Marshal]::ZeroFreeBSTR($bstr) }
    } catch {
        Write-AppLog "Plug token cannot be decrypted (other user or PC?)" $_
        return ""
    }
}

function Set-PlugToken([string]$plain) {
    $script:PlugOrigin = $script:PlugHost.TrimEnd('/')
    if (-not $plain) { $script:PlugTokenEnc = ""; return }
    $ss = New-Object System.Security.SecureString
    foreach ($ch in $plain.ToCharArray()) { $ss.AppendChar($ch) }
    $ss.MakeReadOnly()
    # DPAPI (current Windows user) - the token is never written in plain text
    $script:PlugTokenEnc = ConvertFrom-SecureString $ss
    $ss.Dispose()
}

function New-SmartPlugCall([string]$type, [string]$plugHost, [string]$entity, [string]$token, [bool]$on) {
    # Returns @{ Request } or @{ Error }. Redirects are refused: the token must not follow to another host.
    $req = Get-SmartPlugRequest $type $plugHost $entity $on
    if (-not $req) { return @{ Error = (T "PlugBadConfig") } }
    $headers = @{}
    if ($req.Token) {
        if (-not $token) { return @{ Error = (T "PlugNoToken") } }
        if ($req.Uri -notmatch '^https://') { return @{ Error = (T 'PlugBadConfig') } }
        $headers["Authorization"] = "Bearer $token"
    }
    $base = $plugHost.Trim().TrimEnd('/')
    $stateUri = switch ($type) {
        'Shelly1'       { "http://$base/relay/0" }
        'Shelly2'       { "http://$base/rpc/Switch.GetStatus?id=0" }
        'Tasmota'       { "http://$base/cm?cmnd=Power" }
        'HomeAssistant' { "$base/api/states/$entity" }
    }
    return @{ Request = @{ Uri = $req.Uri; Method = $req.Method; Body = $req.Body; Headers = $headers; NoRedirect = $true }
              Verify = @{ Uri = $stateUri; Method = 'GET'; Headers = $headers; NoRedirect = $true }
              Type = $type; Entity = $entity; On = $on }
}

function Test-PlugState($call, $reply) {
    if (-not $reply.Success -or -not $reply.Text) { return $false }
    try { $state = ConvertFrom-Json -InputObject $reply.Text -ErrorAction Stop } catch { return $false }
    if ($state -is [array] -or $state.error) { return $false }
    $expected = if ($call.On) { 'on' } else { 'off' }
    switch ($call.Type) {
        'Shelly1' { return ($state.ison -is [bool] -and $state.ison -eq $call.On) }
        'Shelly2' { return ($state.output -is [bool] -and $state.output -eq $call.On) }
        'Tasmota' { return ($state.POWER -is [string] -and $state.POWER -eq $expected) }
        'HomeAssistant' { return ($state.entity_id -ceq $call.Entity -and $state.state -eq $expected) }
    }
    return $false
}

function New-ConfiguredPlugCall([bool]$on) {
    if (-not $script:PlugType -or $script:PlugType -eq "None") { return @{ Error = (T 'PlugBadConfig') } }
    if ($script:PlugType -eq 'HomeAssistant' -and $script:PlugHost.TrimEnd('/') -ne $script:PlugOrigin) { return @{ Error = (T 'PlugNoToken') } }
    return (New-SmartPlugCall $script:PlugType $script:PlugHost $script:PlugEntity (Get-PlugToken) $on)
}

function Invoke-SmartPlug([bool]$on) {
    # Waits for the answer: only for user commands and for closing the program.
    $call = New-ConfiguredPlugCall $on
    if ($call.Error) { return @{ Ok = $false; Msg = $call.Error } }
    if (Test-AsyncPending 'plug*') { return @{ Ok = $false; Msg = (T 'PlugBusy') } }
    $r = Invoke-HttpAndWait $call.Request 5000 (T 'WaitPlug')
    if (-not $r.Success) { return @{ Ok = $false; Msg = $r.Error } }
    $ok = Test-PlugState $call (Invoke-HttpAndWait $call.Verify 5000 (T 'WaitPlug'))
    return @{ Ok = $ok; Msg = $(if ($ok) { T 'PlugTestOk' } else { T 'PlugNotVerified' }) }
}

function Start-SmartPlugAsync([bool]$on, [scriptblock]$onDone, [hashtable]$ctx) {
    $call = New-ConfiguredPlugCall $on
    if ($call.Error) { & $onDone @{ Success = $false; Error = $call.Error; NotSent = $true } $ctx; return }
    Start-PlugOperation 'plug' $call $onDone $ctx
}

function Start-PlugOperation([string]$key, $call, [scriptblock]$done, $context) {
    $request = @{ Key = $key; Call = $call; Done = $done; Data = $context }
    if ((Test-AsyncPending 'plug*') -or -not (Start-HttpAsync $key $call.Request 5000 {
        param($reply, $ctx)
        if (-not $reply.Success) { & $ctx.Done $reply $ctx.Data; return }
        # The command was delivered. A failed state query must never be treated as NotSent.
        if (-not (Start-HttpAsync $ctx.Key $ctx.Call.Verify 5000 {
            param($reply, $ctx)
            $verified = Test-PlugState $ctx.Call $reply
            & $ctx.Done @{ Success = $verified; Error = $(if (-not $verified) { T 'PlugNotVerified' }) } $ctx.Data
        } $ctx)) { & $ctx.Done @{ Success = $false; Error = (T 'PlugNotVerified') } $ctx.Data }
    } $request)) { & $done @{ Success = $false; Error = (T 'PlugBusy'); NotSent = $true } $context }
}

$script:PlugTypes = @("None", "Shelly1", "Shelly2", "Tasmota", "HomeAssistant")

function Get-PlugFormProblem([string]$type, [string]$plugHost, [string]$entity, [string]$token) {
    # Which field has to be corrected and what to type there. Nothing when the settings are complete.
    if ($type -eq 'None') { return $null }
    if ($type -ne 'HomeAssistant') {
        if (Get-SmartPlugRequest $type $plugHost '' $false) { return $null }
        return @{ Field = 'Host'; Text = (T 'PlugErrHost') }
    }
    if (-not (Get-SmartPlugRequest $type $plugHost 'switch.test' $false)) { return @{ Field = 'Host'; Text = (T 'PlugErrHaHost') } }
    if (-not (Get-SmartPlugRequest $type $plugHost $entity $false)) { return @{ Field = 'Entity'; Text = (T 'PlugErrEntity') } }
    if (-not $token) { return @{ Field = 'Token'; Text = (T 'PlugNoToken') } }
    return $null
}

function Get-PlugFormValues($ui) {
    $plugHost = $ui.Host.Text.Trim()
    $token = if ($ui.Token.Text) { $ui.Token.Text } elseif ($plugHost.TrimEnd('/') -eq $script:PlugOrigin) { Get-PlugToken } else { '' }
    return @{ Type = $script:PlugTypes[$ui.Type.SelectedIndex]; Host = $plugHost; Entity = $ui.Entity.Text.Trim(); Token = $token }
}

function Test-PlugForm($ui) {
    # Shows the problem under the fields and moves the cursor there; the window stays open.
    $v = Get-PlugFormValues $ui
    $problem = Get-PlugFormProblem $v.Type $v.Host $v.Entity $v.Token
    $ui.Error.ForeColor = (Get-AppTheme).Color.Danger
    if ($problem) { $ui.Error.Text = $problem.Text; [void]$ui[$problem.Field].Focus(); return $null }
    $ui.Error.Text = ''
    return $v
}

function Start-PlugFormTest($ui, [bool]$on) {
    $v = Test-PlugForm $ui
    if (-not $v -or $v.Type -eq 'None') { return }
    $ui.Error.ForeColor = (Get-AppTheme).Color.Muted
    $ui.Error.Text = T 'PlugTesting'
    $call = New-SmartPlugCall $v.Type $v.Host $v.Entity $v.Token $on
    if ($call.Error) { $ui.Error.Text = $call.Error; return }
    Start-PlugOperation 'plugtest' $call {
        param($reply, $ctx)
        if ($ctx.Label.IsDisposed) { return }
        $theme = Get-AppTheme
        $ctx.Label.ForeColor = if ($reply.Success) { $theme.Color.Success } else { $theme.Color.Danger }
        $ctx.Label.Text = T 'PlugTestResult' @($(if ($reply.Success) { T 'PlugTestOk' } else { $reply.Error }))
    } @{ Label = $ui.Error }
}

function New-SmartPlugForm {
    $form = New-AppForm (T "PlugTitle") 520 380 -Resizable
    $form.MinimumSize = New-Object System.Drawing.Size(460, 400)
    $selected = [Math]::Max(0, [Array]::IndexOf($script:PlugTypes, [string]$script:PlugType))
    $ui = @{
        Type   = New-AppComboBox (T "PlugLblType") @((T "PlugTypeNone"), "Shelly (Gen1)", "Shelly Plus / Pro (Gen2+)", "Tasmota", "Home Assistant") $selected
        Host   = New-AppTextBox (T "PlugLblHost") $script:PlugHost
        Entity = New-AppTextBox (T "PlugLblEntity") $script:PlugEntity
        Token  = New-AppTextBox (T "PlugLblToken")
        AutoOn = New-AppCheckBox (T "PlugAutoOn") $script:PlugAutoOn
        Error  = New-AppLabel '' 'Danger'
    }
    $ui.Token.UseSystemPasswordChar = $true
    $grid = New-AppGrid @('auto', '100%')
    $help = New-AppLabel (T "PlugHelp") 'Muted'
    $help.MaximumSize = New-Object System.Drawing.Size(480, 0)
    $ui.Error.MaximumSize = $help.MaximumSize
    $tokenHint = New-AppLabel $(if ($script:PlugTokenEnc) { T "PlugTokenSaved" } else { T "PlugTokenHint" }) 'Muted'
    $tokenHint.MaximumSize = New-Object System.Drawing.Size(330, 0)
    $lblEntity = New-AppLabel (T "PlugLblEntity")
    $lblToken = New-AppLabel (T "PlugLblToken")
    Add-GridRow $grid @((New-AppLabel (T "PlugLblType")), $ui.Type)
    Add-GridRow $grid @((New-AppLabel (T "PlugLblHost")), $ui.Host)
    Add-GridRow $grid @($lblEntity, $ui.Entity)
    Add-GridRow $grid @($lblToken, $ui.Token)
    Add-GridRow $grid @($null, $tokenHint)
    Add-GridRow $grid @($ui.AutoOn) -Span 2
    Add-GridRow $grid @($help) -Span 2
    Add-GridRow $grid @($ui.Error) -Span 2
    Add-GridRow $grid @($null) '100%'
    $ui.HaOnly = @($lblEntity, $ui.Entity, $lblToken, $ui.Token, $tokenHint)
    $form.Controls.Add($grid)
    $form.Tag = $ui
    return $form
}

function Update-PlugFormFields($ui) {
    $isHa = ($script:PlugTypes[$ui.Type.SelectedIndex] -eq 'HomeAssistant')
    foreach ($c in $ui.HaOnly) { $c.Visible = $isHa }
    $ui.Host.Enabled = ($ui.Type.SelectedIndex -gt 0)
    $ui.Error.Text = ''
}

function Test-PlugChange($ui) {
    # A plug that is switched off now must be switched on before its address is replaced, or the user drops it.
    if (-not @($script:Recovery.Values | Where-Object { $_.Kind -eq 'plug' }).Count) { return $true }
    $v = Get-PlugFormValues $ui
    if ($v.Type -eq $script:PlugType -and $v.Host -eq $script:PlugHost -and $v.Entity -ceq [string]$script:PlugEntity) { return $true }
    return (Resolve-ChargeRecovery)
}

function Show-SmartPlugDialog {
    $form = New-SmartPlugForm
    $ui = $form.Tag
    $ui.Type.Add_SelectedIndexChanged({ Update-PlugFormFields $ui })
    $testOff = New-AppButton (T "PlugTestOff") 'Secondary' { Start-PlugFormTest $ui $false }
    $testOn = New-AppButton (T "PlugTestOn") 'Secondary' { Start-PlugFormTest $ui $true }
    $save = New-AppButton (T "BtnSave") 'Primary' { if ((Test-PlugForm $ui) -and (Test-PlugChange $ui)) { $form.DialogResult = 'OK' } }
    $cancel = New-AppButton (T "BtnCancel")
    $cancel.DialogResult = 'Cancel'
    $form.Controls.Add((New-ButtonRow @($testOff, $testOn, $save, $cancel)))
    $form.AcceptButton = $save
    $form.CancelButton = $cancel
    try {
        Update-PlugFormFields $ui
        if ((Show-AppDialog $form) -ne 'OK') { return }
        Save-SmartPlugForm $ui
    } finally {
        Stop-AsyncCalls 'plugtest'
        $form.Dispose()
    }
}

function Save-SmartPlugForm($ui) {
    $v = Get-PlugFormValues $ui
    $script:PlugType   = $v.Type
    $script:PlugHost   = $v.Host
    $script:PlugEntity = $v.Entity
    $script:PlugAutoOn = $ui.AutoOn.Checked
    if ($ui.Token.Text) { Set-PlugToken $ui.Token.Text }
    if ($v.Type -ne "HomeAssistant") { $script:PlugTokenEnc = "" }
    Save-MonitorConfig
    if ($script:ConfigSaved) { Show-Balloon (T "PlugTitle") (T "PlugSaved") ([System.Windows.Forms.ToolTipIcon]::Info) }
}

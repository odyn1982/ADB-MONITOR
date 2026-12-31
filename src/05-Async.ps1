# --- Background calls: adb and HTTP without blocking the window message loop ---
# The monitor's own reads (device list, battery, capabilities, Shizuku) and all network traffic go through
# here: a process or task is started, a short timer collects the result and runs the callback on the UI thread.
function New-AdbReply([bool]$ok, [string]$out, [string]$err, [bool]$timedOut = $false, [bool]$cancelled = $false) {
    return @{ Success = $ok; Output = $out; Error = $err; TimedOut = $timedOut; Cancelled = $cancelled }
}

function Test-AsyncPending([string]$key) {
    foreach ($c in $script:AsyncCalls) { if ($c.Key -like $key) { return $true } }
    return $false
}

function Add-AsyncCall([hashtable]$call) {
    $script:AsyncCalls.Add($call)
    if ($script:AsyncTimer) { $script:AsyncTimer.Start() }
}

function Start-AdbAsync([string]$key, [string]$arguments, [int]$timeoutMs, [scriptblock]$onDone, [hashtable]$ctx = @{}) {
    # One call per key at a time. Returns $false when the same read is already running.
    if ($script:ExitRequested -or (Test-AsyncPending $key)) { return $false }
    $call = @{ Key = $key; Kind = 'adb'; Clock = [Diagnostics.Stopwatch]::StartNew(); TimeoutMs = $timeoutMs; OnDone = $onDone; Ctx = $ctx }
    try {
        $call.Proc = [Diagnostics.Process]::Start((New-AdbStartInfo $arguments))
        $call.Out = $call.Proc.StandardOutput.ReadToEndAsync()
        $call.Err = $call.Proc.StandardError.ReadToEndAsync()
    } catch {
        Write-AppLog "Background adb $key" $_
        $call.Failed = $_.Exception.Message
    }
    Add-AsyncCall $call
    return $true
}

function Start-ScriptAsync([string]$key, [string]$script, [int]$timeoutMs, [scriptblock]$onDone, [hashtable]$ctx = @{}, $arguments = $null) {
    # For slow Windows queries (WMI): the text runs in its own runspace and cannot see this program's variables.
    if ($script:ExitRequested -or (Test-AsyncPending $key)) { return $false }
    $call = @{ Key = $key; Kind = 'ps'; Clock = [Diagnostics.Stopwatch]::StartNew(); TimeoutMs = $timeoutMs; OnDone = $onDone; Ctx = $ctx }
    try {
        $call.Shell = [PowerShell]::Create().AddScript($script)
        if ($null -ne $arguments) { [void]$call.Shell.AddArgument($arguments) }
        $call.Handle = $call.Shell.BeginInvoke()
    } catch {
        Write-AppLog "Background query $key" $_
        $call.Failed = $_.Exception.Message
    }
    Add-AsyncCall $call
    return $true
}

function Start-DelayedCall([string]$key, [int]$delayMs, [scriptblock]$onDone, [hashtable]$ctx = @{}) {
    if ($script:ExitRequested -or (Test-AsyncPending $key)) { return }
    Add-AsyncCall @{ Key = $key; Kind = 'delay'; Clock = [Diagnostics.Stopwatch]::StartNew(); TimeoutMs = $delayMs; OnDone = $onDone; Ctx = $ctx }
}

function Receive-AsyncCall($call) {
    # Returns the reply once the call is finished, otherwise $null.
    if ($call.Failed) { return (New-AdbReply $false '' $call.Failed) }
    $elapsed = $call.Clock.ElapsedMilliseconds
    switch ($call.Kind) {
        'delay' { if ($elapsed -ge $call.TimeoutMs) { return (New-AdbReply $true '' '') } }
        'http'  { if ($call.Task.IsCompleted) { return (Get-HttpReply $call.Task) } }
        'ps' {
            if ($call.Handle.IsCompleted) {
                $r = New-AdbReply $true '' ''
                $r.Items = @($call.Shell.EndInvoke($call.Handle))
                if ($call.Shell.HadErrors) { return (New-AdbReply $false '' (T 'NotVerified')) }
                return $r
            }
            if ($elapsed -ge $call.TimeoutMs) { return (New-AdbReply $false '' (T 'HttpTimeout') $true) }
        }
        'adb' {
            if ($call.Proc.HasExited) {
                if (-not $call.ExitedAt) { $call.ExitedAt = $elapsed }
                $ready = $call.Out.IsCompleted -and $call.Err.IsCompleted
                # A server started by this call may keep the output pipe open: do not wait for it for ever.
                if ($ready -or $elapsed - $call.ExitedAt -gt 1500) {
                    $o = if ($call.Out.IsCompleted) { [string]$call.Out.Result } else { '' }
                    $e = if ($call.Err.IsCompleted) { [string]$call.Err.Result } else { '' }
                    return (New-AdbReply ($call.Proc.ExitCode -eq 0) $o $e)
                }
            } elseif ($elapsed -ge $call.TimeoutMs) {
                return (New-AdbReply $false '' (T 'AdbTimeout') $true)
            }
        }
    }
    return $null
}

function Close-AsyncCall($call) {
    if ($call.Proc) {
        try { if (-not $call.Proc.HasExited) { $call.Proc.Kill() } } catch { Write-AppLog 'Stop background call' $_ }
        $call.Proc.Dispose()
        $call.Proc = $null
    }
    if ($call.Cancel) { $call.Cancel.Dispose(); $call.Cancel = $null }
    if ($call.Shell) {
        # BeginStop, not Stop: a hung query must not block the window thread.
        if (-not $call.Handle -or $call.Handle.IsCompleted) { $call.Shell.Dispose() }
        else {
            # Poll the stop handle without blocking WinForms. Keep one owner until Dispose.
            $stop = $call.Shell.BeginStop($null, $null)
            $script:StoppingShells.Add(@{ Shell = $call.Shell; Stop = $stop })
        }
        $call.Shell = $null
    }
}

function Invoke-AsyncPump {
    foreach ($pending in $script:StoppingShells.ToArray()) {
        if (-not $pending.Stop.IsCompleted) { continue }
        try { $pending.Shell.EndStop($pending.Stop) } catch { Write-AppLog 'Stop worker' $_ }
        finally { $pending.Shell.Dispose(); [void]$script:StoppingShells.Remove($pending) }
    }
    foreach ($call in $script:AsyncCalls.ToArray()) {
        if (-not $script:AsyncCalls.Contains($call)) { continue }
        $reply = $null
        try { $reply = Receive-AsyncCall $call } catch { Write-AppLog "Background call $($call.Key)" $_; $reply = New-AdbReply $false '' $_.Exception.Message }
        if ($null -eq $reply) { continue }
        [void]$script:AsyncCalls.Remove($call)
        Close-AsyncCall $call
        if ($reply.TimedOut -and $call.Kind -eq 'adb') { $script:LastAdbTimeout = Get-Date }
        try { & $call.OnDone $reply $call.Ctx } catch { Write-AppLog "Result of $($call.Key)" $_ }
    }
    if (-not $script:StoppingShells.Count -and $script:AsyncCalls.Count -eq 0 -and $script:AsyncTimer) { $script:AsyncTimer.Stop() }
}

function Stop-AsyncCalls([string]$keyPattern = '*', [string]$kind = '') {
    foreach ($call in $script:AsyncCalls.ToArray()) {
        if ($call.Key -like $keyPattern -and (-not $kind -or $call.Kind -eq $kind)) {
            [void]$script:AsyncCalls.Remove($call)
            if ($call.Cancel) { try { $call.Cancel.Cancel() } catch { Write-AppLog 'Cancel request' $_ } }
            Close-AsyncCall $call
        }
    }
}

function Stop-AdbReads {
    # Before a restart of ADB or after sleep. An interrupted cut-off has no result: it must be tried again.
    if (Test-AsyncPending 'charge') { $script:ChargeLimitNotified = $false }
    $interrupted = @($script:AsyncCalls | Where-Object { $_.Kind -eq 'adb' -and $_.Ctx.Ui -and $_.Key -in 'pair','pair-connect','mdns','mdns-connect','apk-check' })
    Stop-AsyncCalls '*' 'adb'
    Stop-AsyncCalls 'apps-parse'
    $script:CapsSerial = ''
    $script:BridgeRetry = $null
    $failure = New-AdbReply $false '' (T 'ReadInterrupted') $false $true
    if ($script:ReadingApps) { Complete-AppList $failure $script:ReadingApps }
    foreach ($call in $interrupted) {
        if (-not $call.Ctx.Ui.Form.IsDisposed) {
            try { & $call.OnDone $failure $call.Ctx } catch { Write-AppLog 'Interrupted read' $_ }
        }
    }
}

function Test-CallTarget($ctx) {
    # A result that belongs to a phone which is no longer the active one is dropped.
    return (-not $script:SessionEnding -and -not $script:ExitRequested -and $ctx.Serial -and $ctx.Serial -ceq $script:ActiveSerial -and $ctx.Generation -eq $script:Generation)
}

# --- HTTP ---
function Get-AppHttpClient([bool]$followRedirects = $true) {
    if (-not $script:HttpClient) { $script:HttpClient = @{} }
    $key = [string]$followRedirects
    if (-not $script:HttpClient[$key]) {
        [Net.ServicePointManager]::SecurityProtocol = [Net.ServicePointManager]::SecurityProtocol -bor [Net.SecurityProtocolType]::Tls12
        $handler = New-Object System.Net.Http.HttpClientHandler
        $handler.AllowAutoRedirect = $followRedirects
        $client = New-Object System.Net.Http.HttpClient($handler)
        $client.Timeout = [Threading.Timeout]::InfiniteTimeSpan   # each request has its own limit
        $client.MaxResponseContentBufferSize = 32MB
        [void]$client.DefaultRequestHeaders.TryAddWithoutValidation('User-Agent', 'ADB-Monitor')
        $script:HttpClient[$key] = $client
    }
    return $script:HttpClient[$key]
}

function Send-HttpRequest([hashtable]$request, [int]$timeoutMs) {
    # request: @{ Uri; Method; Headers; Body; NoRedirect }. Returns @{ Task; Cancel }.
    $method = if ($request.Method) { $request.Method } else { 'GET' }
    $msg = New-Object System.Net.Http.HttpRequestMessage((New-Object System.Net.Http.HttpMethod($method)), [Uri]$request.Uri)
    if ($request.Headers) { foreach ($h in $request.Headers.Keys) { [void]$msg.Headers.TryAddWithoutValidation($h, [string]$request.Headers[$h]) } }
    if ($request.Body) { $msg.Content = New-Object System.Net.Http.StringContent([string]$request.Body, [Text.Encoding]::UTF8, 'application/json') }
    $cancel = New-Object System.Threading.CancellationTokenSource($timeoutMs)
    return @{ Task = (Get-AppHttpClient (-not $request.NoRedirect)).SendAsync($msg, $cancel.Token); Cancel = $cancel }
}

function Get-HttpReply($task) {
    $reply = @{ Success = $false; Status = 0; Text = ''; Error = ''; TimedOut = $false; NotSent = $false }
    if ($task.IsCanceled) { $reply.TimedOut = $true; $reply.Error = T 'HttpTimeout'; return $reply }
    if ($task.IsFaulted) {
        $ex = $task.Exception.GetBaseException()
        $reply.Error = $ex.Message
        # No connection at all: the other side cannot have carried out the request.
        $reply.NotSent = ($ex -is [Net.Sockets.SocketException] -and [string]$ex.SocketErrorCode -in 'ConnectionRefused', 'HostNotFound', 'HostUnreachable', 'NetworkUnreachable', 'NoData') -or
            ($ex -is [Net.WebException] -and [string]$ex.Status -eq 'NameResolutionFailure')
        return $reply
    }
    $res = $task.Result
    try {
        $reply.Status = [int]$res.StatusCode
        $reply.Success = $res.IsSuccessStatusCode
        $reply.Text = $res.Content.ReadAsStringAsync().Result   # already buffered by SendAsync
        if (-not $reply.Success) { $reply.Error = "HTTP $($reply.Status)" }
    } finally { $res.Dispose() }
    return $reply
}

function Start-HttpAsync([string]$key, [hashtable]$request, [int]$timeoutMs, [scriptblock]$onDone, [hashtable]$ctx = @{}) {
    if ($script:ExitRequested -or (Test-AsyncPending $key)) { return $false }
    $call = @{ Key = $key; Kind = 'http'; Clock = [Diagnostics.Stopwatch]::StartNew(); TimeoutMs = $timeoutMs; OnDone = $onDone; Ctx = $ctx }
    try {
        $sent = Send-HttpRequest $request $timeoutMs
        $call.Task = $sent.Task
        $call.Cancel = $sent.Cancel
    } catch {
        Write-AppLog "Request $key" $_
        $call.Failed = $_.Exception.Message
    }
    Add-AsyncCall $call
    return $true
}

function Invoke-HttpAndWait([hashtable]$request, [int]$timeoutMs, [string]$operation) {
    # For actions started by the user and for closing the program, when the answer is needed at once.
    $sent = $null
    try {
        $sent = Send-HttpRequest $request $timeoutMs
        if (-not (Wait-UiOperation $sent.Task $timeoutMs $operation)) { $sent.Cancel.Cancel(); return @{ Success = $false; Status = 0; Text = ''; Error = (T 'HttpTimeout'); TimedOut = $true } }
        return (Get-HttpReply $sent.Task)
    } catch {
        Write-AppLog 'Request' $_
        return @{ Success = $false; Status = 0; Text = ''; Error = $_.Exception.Message; TimedOut = $false }
    } finally { if ($sent) { $sent.Cancel.Dispose() } }
}

function Save-HttpFile([string]$uri, [string]$path, [int]$timeoutMs, [string]$operation) {
    # Download started by the user; throws a readable reason when it does not end with a complete file.
    $sent = Send-HttpRequest @{ Uri = $uri } $timeoutMs
    try {
        if (-not (Wait-UiOperation $sent.Task $timeoutMs $operation)) {
            $sent.Cancel.Cancel()
            throw $(if ($script:UiCancelled) { T 'OperationStopped' } else { T 'HttpTimeout' })
        }
        if ($sent.Task.IsCanceled) { throw (T 'HttpTimeout') }
        if ($sent.Task.IsFaulted) { throw $sent.Task.Exception.GetBaseException().Message }
        $res = $sent.Task.Result
        try {
            if (-not $res.IsSuccessStatusCode) { throw "HTTP $([int]$res.StatusCode)" }
            [IO.File]::WriteAllBytes($path, $res.Content.ReadAsByteArrayAsync().Result)
        } finally { $res.Dispose() }
    } finally { $sent.Cancel.Dispose() }
}

# --- Texts, log, safe writes and small helpers used everywhere ---
function T([string]$key, [object[]]$fmtArgs = $null) {
    $dict = if ($script:Strings.ContainsKey($script:Lang)) { $script:Strings[$script:Lang] } else { $script:Strings["EN"] }
    $txt = if ($dict.ContainsKey($key)) { $dict[$key] } elseif ($script:Strings["EN"].ContainsKey($key)) { $script:Strings["EN"][$key] } else { $key }
    # Compare with $null: in PowerShell 5.1 a one-element array holding 0 or "" is "false".
    if ($null -ne $fmtArgs -and $fmtArgs.Count -gt 0) {
        try { return ([string]::Format($txt, $fmtArgs)) } catch { return $txt }
    }
    return $txt
}

function Get-AppLogPath {
    return (Join-Path $script:AppDataDir "adb_monitor_debug.log")
}

function Add-RecentError([string]$message, $exception, [int]$line) {
    # Kept for the shareable report: only the error type and place, never paths, names or serial numbers.
    if ($script:RecentErrors -isnot [System.Collections.Queue]) { return }
    $place = if ($message -match '^[A-Za-z][A-Za-z0-9 -]{0,40}$') { $message } else { 'other' }
    $type = if ($exception -is [System.Exception]) { $exception.GetType().Name } else { 'message' }
    $at = if ($line -gt 0) { " line $line" } else { "" }
    $script:RecentErrors.Enqueue(("{0:yyyy-MM-dd HH:mm:ss}  {1}: {2}{3}" -f (Get-Date), $place, $type, $at))
    while ($script:RecentErrors.Count -gt 10) { [void]$script:RecentErrors.Dequeue() }
}

function Write-AppLog([string]$message, $errorRecord = $null) {
    try {
        $path = Get-AppLogPath
        $fi = New-Object System.IO.FileInfo($path)
        if ($fi.Exists -and $fi.Length -gt 1MB) {
            $old = "$path.1"
            if (Test-Path -LiteralPath $old) { Remove-Item -LiteralPath $old -Force -ErrorAction SilentlyContinue }
            Move-Item -LiteralPath $path -Destination $old -Force -ErrorAction SilentlyContinue
        }
        $line = (Get-Date).ToString("yyyy-MM-dd HH:mm:ss") + " " + $message
        if ($null -ne $errorRecord) {
            $isRecord = $errorRecord -is [System.Management.Automation.ErrorRecord]
            $ex = if ($isRecord) { $errorRecord.Exception } else { $errorRecord }
            $lineNo = if ($isRecord -and $errorRecord.InvocationInfo) { $errorRecord.InvocationInfo.ScriptLineNumber } else { 0 }
            if ($ex -is [System.Exception]) { $line += " | " + $ex.GetType().Name + ": " + $ex.Message } else { $line += " | " + [string]$ex }
            if ($lineNo) { $line += " (line $lineNo)" }
            Add-RecentError $message $ex $lineNo
        }
        [System.IO.File]::AppendAllText($path, $line + "`r`n", (New-Object System.Text.UTF8Encoding($false)))
    } catch { return }   # logging must never break the operation it describes
}

function Write-UnexpectedError($exception) {
    # An error that no button or timer expected: kept in the log, shown once per 10 minutes.
    $record = if ($exception -is [System.Management.Automation.RuntimeException]) { $exception.ErrorRecord } else { $null }
    Write-AppLog 'Unexpected error' $(if ($record) { $record } else { $exception })
    if (((Get-Date) - $script:LastErrorShown).TotalMinutes -lt 10) { return }
    $script:LastErrorShown = Get-Date
    Show-Balloon 'ADB Monitor' (T 'UnexpectedErr') ([System.Windows.Forms.ToolTipIcon]::Warning)
}

function Write-AtomicText([string]$path,[string]$value) {
    $tmp = "$path.$([guid]::NewGuid().ToString('N')).tmp"
    try {
        [IO.File]::WriteAllText($tmp,$value,[Text.UTF8Encoding]::new($true))
        if ([IO.File]::Exists($path)) {
            [IO.File]::Replace($tmp,$path,"$tmp.bak")
            try { [IO.File]::Delete("$tmp.bak") } catch { Write-AppLog 'Remove config backup' $_ }
        }
        else { [IO.File]::Move($tmp,$path) }
    } finally { if ([IO.File]::Exists($tmp)) { [IO.File]::Delete($tmp) } }
}

function Remove-FileQuiet([string[]]$paths) {
    foreach ($p in $paths) {
        if ($p -and (Test-Path -LiteralPath $p)) { Remove-Item -LiteralPath $p -Force -ErrorAction SilentlyContinue }
    }
}

function Format-ShortText([string]$text, [int]$max = 160) {
    $one = ($text -replace '\s+', ' ').Trim()
    if ($one.Length -gt $max) { return $one.Substring(0, $max) + "..." }
    return $one
}

function Test-ProfileTarget([string]$serial) {
    if ($serial -and $serial -ceq $script:ActiveSerial) {
        $profileResult = Invoke-AdbUtf8 "-s `"$serial`" shell am get-current-user" 4000
        if ($profileResult.Success -and $profileResult.Output.Trim() -eq '0') { return $true }
    }
    Show-Balloon 'ADB Monitor' (T 'ProfileRequired') ([Windows.Forms.ToolTipIcon]::Warning)
    return $false
}

function Test-PairAddress([string]$address) {
    if ($address -notmatch '^(\d+\.\d+\.\d+\.\d+):(\d{1,5})$') { return $false }
    $ip = $null
    return ([int]$matches[2] -gt 0 -and [int]$matches[2] -le 65535 -and [Net.IPAddress]::TryParse($matches[1],[ref]$ip))
}

function Test-AdbSuccess($result) {
    # Android often prints a refusal and still ends with code 0, e.g. "java.lang.SecurityException: Permission Denial".
    return ($result.Success -and ($result.Output + " " + $result.Error) -notmatch '(?i)exception|\b(error|denied|denial|failure|timeout|failed|unknown)\b')
}

function Show-CommandResult([bool]$ok,[string]$title,[string]$done) {
    if ($ok) { Show-Balloon $title $done ([Windows.Forms.ToolTipIcon]::Info) }
    else { Show-Balloon $title (T 'NotVerified') ([Windows.Forms.ToolTipIcon]::Warning) }
}

# Every command that needs a phone starts with this check. Returns the serial or $null.
function Get-RequiredSerial([string]$title) {
    if ($script:ActiveSerial) { return $script:ActiveSerial }
    Show-Balloon $title (T "NoAdbConnected") ([System.Windows.Forms.ToolTipIcon]::Warning)
    return $null
}

function ConvertTo-WinCrtDoubleQuoted([string]$text, [bool]$followedByDoubleQuote = $true) {
    if ($null -eq $text) { return "" }
    $sb = New-Object System.Text.StringBuilder
    $bs = 0
    foreach ($ch in $text.ToCharArray()) {
        if ($ch -eq '\') {
            $bs++
            [void]$sb.Append('\')
        } elseif ($ch -eq '"') {
            if ($bs -gt 0) { [void]$sb.Append(('\' * $bs)) }
            $bs = 0
            [void]$sb.Append('\"')
        } else {
            $bs = 0
            [void]$sb.Append($ch)
        }
    }
    if ($followedByDoubleQuote -and $bs -gt 0) { [void]$sb.Append(('\' * $bs)) }
    return $sb.ToString()
}

function ConvertTo-AsciiTranslit([string]$text) {
    if (-not $text) { return "" }
    # Explicit Polish/Central-European characters that FormD does not decompose
    $map = @{
        [char]0x0142 = 'l'; [char]0x0141 = 'L'
        [char]0x00DF = 'ss'
        [char]0x2013 = '-'; [char]0x2014 = '-'
        [char]0x201C = '"'; [char]0x201D = '"'; [char]0x201E = '"'
        [char]0x2018 = "'"; [char]0x2019 = "'"
    }
    $pre = New-Object System.Text.StringBuilder
    foreach ($ch in $text.ToCharArray()) {
        if ($map.ContainsKey($ch)) { [void]$pre.Append($map[$ch]) }
        else { [void]$pre.Append($ch) }
    }
    $norm = $pre.ToString().Normalize([System.Text.NormalizationForm]::FormD)
    $out = New-Object System.Text.StringBuilder
    foreach ($ch in $norm.ToCharArray()) {
        $cat = [System.Globalization.CharUnicodeInfo]::GetUnicodeCategory($ch)
        if ($cat -eq [System.Globalization.UnicodeCategory]::NonSpacingMark) { continue }
        $code = [int]$ch
        if ($code -ge 32 -and $code -le 126) { [void]$out.Append($ch) }
    }
    return $out.ToString()
}

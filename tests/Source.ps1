#Requires -Version 5.1
# Dot-source in BeforeAll: loads every part of src\ that only defines things, so the program itself never starts.
# Settings go to the test folder; the log, notifications and adb calls are recorded instead of being real.
Add-Type -AssemblyName System.Windows.Forms, System.Drawing, System.Net.Http, System.IO.Compression, System.IO.Compression.FileSystem
$script:RepoRoot = Split-Path -Parent $PSScriptRoot
$sourceFiles = [IO.Directory]::GetFiles((Join-Path $script:RepoRoot 'src'), '*.ps1')
[Array]::Sort($sourceFiles, [StringComparer]::Ordinal)
foreach ($sourceFile in $sourceFiles) {
    if ([IO.Path]::GetFileName($sourceFile) -notin '01-Bootstrap.ps1', '90-Main.ps1') { . $sourceFile }
}
$script:Lang = 'EN'
Initialize-DataDir ([string]$TestDrive) $true

function Write-AppLog($message, $errorRecord) { $script:AppLog.Add("$message $errorRecord") }
function Show-Balloon($title, $message, $icon) { $script:Balloons.Add("$title | $message") }

function Reset-TestState {
    # The state of a program that has just started, without a phone.
    . (Join-Path $script:RepoRoot 'src\01-State.ps1')
    $script:Lang = 'EN'
    Initialize-DataDir ([string]$TestDrive) $true
    $script:AppLog = New-Object Collections.Generic.List[string]
    $script:Balloons = New-Object Collections.Generic.List[string]
    $script:Calls = New-Object Collections.Generic.List[object]
    $script:Replies = @{}
    $script:TrayIcons = @{ none = 'none'; waiting = 'waiting'; connected = 'connected'; problem = 'problem' }
    $script:timer = @{ Interval = 3000 }
    $script:notify = @{ Text = ''; Icon = ''; ContextMenuStrip = $null }
    $script:AdbPath = (Get-Process -Id $PID).Path   # any file that exists; it is never started
    $script:UadList = @{}
}
Reset-TestState

function Set-TestPhone([string]$serial, [string]$model = 'Lab Phone', [string]$type = 'USB') {
    $script:ActiveSerial = $serial
    $script:ActiveModel = $model
    $script:ConnectedDevices = @(@{ Serial = $serial; Model = $model; Type = $type })
    $script:LastState = 'device'
}

# ". $FakeCalls" in a test block: adb and network calls are written down; a prepared answer is given at once.
$script:FakeCalls = {
    function Start-AdbAsync([string]$key, [string]$arguments, [int]$timeoutMs, [scriptblock]$onDone, [hashtable]$ctx = @{}) {
        if (Test-AsyncPending $key) { return $false }
        $script:Calls.Add(@{ Key = $key; Args = $arguments; Timeout = $timeoutMs; OnDone = $onDone; Ctx = $ctx })
        if ($script:Replies.ContainsKey($key)) { & $onDone $script:Replies[$key] $ctx }
        return $true
    }
    function Start-HttpAsync([string]$key, [hashtable]$request, [int]$timeoutMs, [scriptblock]$onDone, [hashtable]$ctx = @{}) {
        $script:Calls.Add(@{ Key = $key; Args = $request.Uri; Timeout = $timeoutMs; OnDone = $onDone; Ctx = $ctx })
        if ($script:Replies.ContainsKey($key)) { & $onDone $script:Replies[$key] $ctx }
        return $true
    }
    function Start-ScriptAsync([string]$key) { $script:Calls.Add(@{ Key = $key; Args = '' }); return $true }
    function Start-DelayedCall([string]$key, [int]$delayMs, [scriptblock]$onDone, [hashtable]$ctx = @{}) { $script:Calls.Add(@{ Key = $key; Args = "$delayMs"; OnDone = $onDone; Ctx = $ctx }) }
    function Stop-DeviceTracker { }
    function Stop-CrashWatcher { }
}
function Get-CallKeys { return @($script:Calls | ForEach-Object { $_.Key }) }

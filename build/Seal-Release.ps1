#Requires -Version 5.1
# Hash the final payload, including the launcher, before signing its manifest in the main script.
param([Parameter(Mandatory)][string]$Stage)
$ErrorActionPreference = 'Stop'
$main = Join-Path $Stage 'adb_monitor.ps1'
if ([IO.File]::ReadAllText($main) -match '(?m)^# (ADB-Payload |SIG # Begin signature block)') {
    throw 'Seal a fresh staging copy only.'
}
$sign = Join-Path $PSScriptRoot 'Sign-Scripts.ps1'
if ($env:SIGNING_CERT_PFX_BASE64) { & $sign -BaseDirectory $Stage -Files @('ADB_Monitor.exe') }
$rows = foreach ($name in 'INSTRUKCJA.txt','README_EN.txt','CHANGELOG.md','Uninstall_ADB_Monitor.bat','ADB_Monitor.exe',
    'tools\README_TOOLS.txt','icons\connected-error.ico','icons\usb-connected-256.ico',
    'icons\usb-disconnected-256.ico','icons\usb-disconnected-256_2.ico') {
    $file = Join-Path $Stage $name
    $digest = (Get-FileHash -LiteralPath $file -Algorithm SHA256).Hash
    "# ADB-Payload $digest $name"
}
[IO.File]::AppendAllText($main, ("`r`n" + ($rows -join "`r`n") + "`r`n"),[Text.Encoding]::ASCII)
if ($env:SIGNING_CERT_PFX_BASE64) { & $sign -BaseDirectory $Stage }
else { Write-Host 'Unsigned build. Package checksums verify integrity only.' }

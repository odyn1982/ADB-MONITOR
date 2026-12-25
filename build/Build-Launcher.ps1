#Requires -Version 5.1
param([string]$OutputDirectory = (Split-Path -Parent $PSScriptRoot))
$ErrorActionPreference = 'Stop'
$root = Split-Path -Parent $PSScriptRoot
$main = Join-Path $OutputDirectory 'adb_monitor.ps1'
if ((Get-Content $main -Raw -Encoding UTF8) -notmatch '(?m)^\$script:AppVersion\s*=\s*"(\d+\.\d+\.\d+)"') {
    throw 'Missing AppVersion in the staged script'
}
$version = $Matches[1] + '.0'
$csc = Join-Path $env:SystemRoot 'Microsoft.NET\Framework\v4.0.30319\csc.exe'
$exe = Join-Path $OutputDirectory 'ADB_Monitor.exe'
$meta = Join-Path $OutputDirectory ("Version-" + [guid]::NewGuid().ToString('N') + '.cs')
try {
    Set-Content -LiteralPath $meta -Encoding ASCII -Value ('[assembly:System.Reflection.AssemblyFileVersion("' + $version + '")]')
    $icon = Join-Path $root 'icons\usb-connected-256.ico'
    & $csc /nologo /target:winexe /platform:anycpu /optimize+ /codepage:65001 /reference:System.Windows.Forms.dll "/win32icon:$icon" "/out:$exe" $meta (Join-Path $PSScriptRoot 'Launcher.cs')
    if ($LASTEXITCODE -ne 0) { throw 'Launcher compilation failed' }
    if ((Get-Item $exe).VersionInfo.FileVersion -ne $version) { throw 'Incorrect launcher version' }
    $probe = Start-Process -FilePath $exe -ArgumentList '--check' -WindowStyle Hidden -PassThru -Wait
    try {
        if ($probe.ExitCode -ne 0) { throw "Launcher self-test failed ($($probe.ExitCode))" }
    } finally { $probe.Dispose() }
    Write-Host "Verified $exe $version"
} finally { if (Test-Path -LiteralPath $meta) { Remove-Item -LiteralPath $meta } }

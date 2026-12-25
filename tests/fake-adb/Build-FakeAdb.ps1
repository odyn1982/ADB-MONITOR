#Requires -Version 5.1
# Puts the fake adb.exe and its answers into a folder. Only for tests.
param([Parameter(Mandatory)][string]$OutputDirectory)
$ErrorActionPreference = 'Stop'
[void][IO.Directory]::CreateDirectory($OutputDirectory)
$csc = Join-Path $env:SystemRoot 'Microsoft.NET\Framework\v4.0.30319\csc.exe'
& $csc /nologo /target:exe /platform:anycpu /optimize+ "/out:$(Join-Path $OutputDirectory 'adb.exe')" (Join-Path $PSScriptRoot 'FakeAdb.cs')
if ($LASTEXITCODE -ne 0) { throw 'Compilation of the fake adb.exe failed' }
foreach ($file in Get-ChildItem -LiteralPath $PSScriptRoot -File) {
    if ($file.Extension -in '.txt', '.png') { Copy-Item -LiteralPath $file.FullName -Destination $OutputDirectory }
}

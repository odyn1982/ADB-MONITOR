# Static analysis: the merged program, build and test scripts and the PowerShell inside the two .bat files.
$ErrorActionPreference = 'Stop'
$root = Split-Path $PSScriptRoot -Parent
$settings = Join-Path $root 'tests/PSScriptAnalyzerSettings.psd1'
$found = @()
$files = @(Join-Path $root 'adb_monitor.ps1') + @(Get-ChildItem (Join-Path $root 'build'), (Join-Path $root 'tests') -Filter '*.ps1' -Recurse | ForEach-Object { $_.FullName })
foreach ($file in $files) {
    $found += @(Invoke-ScriptAnalyzer -Path $file -Settings $settings | ForEach-Object { "$($_.Severity) $($_.RuleName) $(Split-Path $file -Leaf):$($_.Line) $($_.Message)" })
}
foreach ($name in 'Install_ADB_Monitor.bat', 'Uninstall_ADB_Monitor.bat') {
    $text = [IO.File]::ReadAllText((Join-Path $root $name), [Text.Encoding]::UTF8)
    $start = $text.LastIndexOf('###PS_START###')
    if ($start -lt 0) { throw "$name has no PowerShell part" }
    $found += @(Invoke-ScriptAnalyzer -ScriptDefinition $text.Substring($start + 14) -Settings $settings | ForEach-Object { "$($_.Severity) $($_.RuleName) $($name):+$($_.Line) $($_.Message)" })
}
$found | ForEach-Object { Write-Host $_ }
if ($found.Count) { throw "PSScriptAnalyzer: $($found.Count) message(s)." }
Write-Host "PSScriptAnalyzer: $($files.Count + 2) files, no messages."

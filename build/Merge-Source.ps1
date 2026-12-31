# Builds adb_monitor.ps1 from the parts in src\ (in the order of their file names)
# and puts the current uninstaller and tools\README_TOOLS.txt into the installer.
# Use:   powershell -NoProfile -ExecutionPolicy Bypass -File build\Merge-Source.ps1
#        ... -Check   changes nothing; fails when one of the two files is not up to date
param([switch]$Check)
$ErrorActionPreference = 'Stop'

$root = Split-Path $PSScriptRoot -Parent
$target = Join-Path $root 'adb_monitor.ps1'
$paths = [IO.Directory]::GetFiles((Join-Path $root 'src'), '*.ps1')
[Array]::Sort($paths, [StringComparer]::Ordinal)
if ($paths.Count -eq 0) { throw 'No parts in src\.' }

$parts = foreach ($path in $paths) {
    $text = [IO.File]::ReadAllText($path, [Text.Encoding]::UTF8).TrimStart([char]0xFEFF).Replace("`r`n", "`n").TrimEnd("`n")
    $errors = $null
    [void][Management.Automation.Language.Parser]::ParseInput($text, [ref]$null, [ref]$errors)
    if ($errors) { throw "$(Split-Path $path -Leaf):$($errors[0].Extent.StartLineNumber): $($errors[0].Message)" }
    $text
}
$merged = (($parts -join "`n`n") + "`n").Replace("`n", "`r`n")

$installer = Join-Path $root 'Install_ADB_Monitor.bat'
$embedded = [IO.File]::ReadAllText($installer, [Text.Encoding]::UTF8)
foreach ($item in @{ Name = 'UninstallBatBase64'; File = 'Uninstall_ADB_Monitor.bat' }, @{ Name = 'ReadmeToolsBase64'; File = 'tools/README_TOOLS.txt' }) {
    $data = [Convert]::ToBase64String([IO.File]::ReadAllBytes((Join-Path $root $item.File)))
    $line = [regex]('(?m)^(\$' + $item.Name + ' +)= "[A-Za-z0-9+/=]*"')
    if ($line.Matches($embedded).Count -ne 1) { throw "`$$($item.Name) not found in the installer" }
    $embedded = $line.Replace($embedded, ('$1= "' + $data + '"'))
}

# The installed app and the standalone wizard must agree even after an interrupted migration.
$recovery = [regex]'(?ms)^function Merge-RecoveryNotes\(.*?^\}'
if (-not $recovery.IsMatch($merged) -or $recovery.Match($merged).Value -cne $recovery.Match($embedded).Value) {
    throw 'Keep Merge-RecoveryNotes in 01-State and the installer in sync.'
}

$results = @(
    @{ Path = $target; Text = $merged; Bom = $true; Info = "$($paths.Count) parts from src" }
    @{ Path = $installer; Text = $embedded; Bom = $false; Info = 'uninstaller and README_TOOLS.txt inside' }
)
foreach ($r in $results) {
    $name = Split-Path $r.Path -Leaf
    $current = if (Test-Path -LiteralPath $r.Path) { [IO.File]::ReadAllText($r.Path, [Text.Encoding]::UTF8).TrimStart([char]0xFEFF) } else { '' }
    if ($r.Text -ceq $current) { Write-Output "$name is up to date ($($r.Info))"; continue }
    if ($Check) { throw "$name is not up to date. Run build\Merge-Source.ps1 and commit the result." }
    [IO.File]::WriteAllText($r.Path, $r.Text, (New-Object Text.UTF8Encoding($r.Bom)))
    Write-Output "$name written ($($r.Info))"
}

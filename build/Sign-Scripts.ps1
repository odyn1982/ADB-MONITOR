#Requires -Version 5.1
<#
.SYNOPSIS
    Signs adb_monitor.ps1 with an Authenticode code-signing certificate.

.DESCRIPTION
    Signs PowerShell scripts and Windows executables. The .bat installer and
    uninstaller cannot be signed: Windows does not check signatures on batch files.

    Certificate source (first one found):
      1. -PfxPath / -PfxPassword
      2. environment variables SIGNING_CERT_PFX_BASE64 + SIGNING_CERT_PASSWORD (CI)
      3. -Thumbprint of a certificate in Cert:\CurrentUser\My

    Once a signed version is installed, ADB Monitor's self-update only accepts an
    update signed with the same certificate.

.EXAMPLE
    .\build\Sign-Scripts.ps1 -PfxPath C:\certs\codesign.pfx
.EXAMPLE
    .\build\Sign-Scripts.ps1 -Thumbprint 0123456789ABCDEF0123456789ABCDEF01234567
#>
[CmdletBinding()]
param(
    [string]$BaseDirectory = (Split-Path -Parent $PSScriptRoot),
    [string]$PfxPath,
    [SecureString]$PfxPassword,
    [string]$Thumbprint,
    [string[]]$Files = @('adb_monitor.ps1'),
    [string]$TimestampServer = 'http://timestamp.digicert.com'
)

$ErrorActionPreference = 'Stop'
$repoRoot = $BaseDirectory
$tempPfx = $null

try {
    $cert = $null
    if ($PfxPath) {
        if (-not $PfxPassword) { $PfxPassword = Read-Host -AsSecureString 'PFX password' }
        $cert = New-Object System.Security.Cryptography.X509Certificates.X509Certificate2($PfxPath, $PfxPassword)
    } elseif ($env:SIGNING_CERT_PFX_BASE64) {
        $tempPfx = Join-Path $env:TEMP ("sign_" + [guid]::NewGuid().ToString('N') + '.pfx')
        [System.IO.File]::WriteAllBytes($tempPfx, [Convert]::FromBase64String($env:SIGNING_CERT_PFX_BASE64))
        $cert = New-Object System.Security.Cryptography.X509Certificates.X509Certificate2($tempPfx, [string]$env:SIGNING_CERT_PASSWORD)
    } elseif ($Thumbprint) {
        $cert = Get-ChildItem -LiteralPath 'Cert:\CurrentUser\My' | Where-Object { $_.Thumbprint -eq $Thumbprint } | Select-Object -First 1
    }
    if (-not $cert) { throw 'No code-signing certificate given (use -PfxPath, -Thumbprint or SIGNING_CERT_PFX_BASE64).' }
    if (-not $cert.HasPrivateKey) { throw 'The certificate has no private key.' }

    foreach ($f in $Files) {
        $path = Join-Path $repoRoot $f
        if ($path -match '(?i)\.(bat|cmd)$') { Write-Warning "$f skipped: batch files cannot be Authenticode-signed."; continue }
        $res = Set-AuthenticodeSignature -LiteralPath $path -Certificate $cert -HashAlgorithm SHA256 -TimestampServer $TimestampServer
        if ($res.Status -ne 'Valid') { throw "Signing $f failed: $($res.Status) $($res.StatusMessage)" }
        Write-Host "Signed $f ($($cert.Subject))"
    }
} finally {
    if ($tempPfx -and (Test-Path -LiteralPath $tempPfx)) { Remove-Item -LiteralPath $tempPfx -Force }
}

<#
.SYNOPSIS
  Install the OFFICIAL Claude Desktop app on Windows 10/11 (x64 and ARM64).

.DESCRIPTION
  Unofficial helper from https://github.com/iemafzalhassan/claude-desktop-anywhere
  1. Uses winget (package Anthropic.Claude) when it is available.
  2. Otherwise downloads Anthropic's official MSIX from claude.ai, checks its
     Authenticode signature, and installs it with Add-AppxPackage (which also
     enforces the package signature).
  Nothing is re-hosted: the app always comes from Anthropic.

.EXAMPLE
  irm https://raw.githubusercontent.com/iemafzalhassan/claude-desktop-anywhere/main/install.ps1 | iex

.EXAMPLE
  & ([scriptblock]::Create((irm https://raw.githubusercontent.com/iemafzalhassan/claude-desktop-anywhere/main/install.ps1))) -Action uninstall
#>
[CmdletBinding()]
param(
  [ValidateSet('install', 'update', 'uninstall', 'status')]
  [string]$Action = 'install',
  [switch]$NoWinget
)

$ErrorActionPreference = 'Stop'
$ProgressPreference = 'SilentlyContinue'   # Invoke-WebRequest is far faster without the progress bar on PS 5.1

$WingetId = 'Anthropic.Claude'
$FamilyName = 'Claude_pzs8sxrjxfjjc'      # from Anthropic's published winget manifest

function Write-Step([string]$Message) { Write-Host "==> $Message" -ForegroundColor Cyan }
function Write-Ok([string]$Message) { Write-Host " ok $Message" -ForegroundColor Green }

$build = [Environment]::OSVersion.Version.Build
if ($build -lt 19041) {
  throw "Claude Desktop needs Windows 10 version 2004 (build 19041) or newer; this is build $build."
}
$arch = if ($env:PROCESSOR_ARCHITECTURE -eq 'ARM64' -or $env:PROCESSOR_ARCHITEW6432 -eq 'ARM64') { 'arm64' } else { 'x64' }
$useWinget = (-not $NoWinget) -and [bool](Get-Command winget -ErrorAction SilentlyContinue)

function Get-ClaudePackage {
  Get-AppxPackage -Name 'Claude' -ErrorAction SilentlyContinue |
    Where-Object { $_.PackageFamilyName -eq $FamilyName }
}

function Install-ClaudeDirect {
  $url = "https://claude.ai/api/desktop/win32/$arch/msix/latest/redirect"
  $file = Join-Path ([IO.Path]::GetTempPath()) ("Claude-{0}-{1}.msix" -f $arch, [guid]::NewGuid())
  Write-Step "Downloading the official Claude MSIX ($arch)"
  Invoke-WebRequest -Uri $url -OutFile $file -UseBasicParsing
  try {
    $sig = Get-AuthenticodeSignature -FilePath $file
    switch ($sig.Status) {
      'Valid' {
        if ($sig.SignerCertificate.Subject -notmatch 'Anthropic') {
          throw "Unexpected signer: $($sig.SignerCertificate.Subject)"
        }
        Write-Ok "Authenticode signature valid: $($sig.SignerCertificate.Subject)"
      }
      { $_ -in 'NotSigned', 'HashMismatch', 'NotTrusted' } {
        throw "Signature check FAILED ($($sig.Status)); refusing to install."
      }
      default {
        Write-Host "    Signature status '$($sig.Status)' on this PowerShell; Add-AppxPackage enforces the MSIX signature itself."
      }
    }
    Write-Step 'Installing'
    Add-AppxPackage -Path $file -ForceApplicationShutdown
  }
  finally {
    Remove-Item -LiteralPath $file -ErrorAction SilentlyContinue
  }
}

switch ($Action) {
  'install' {
    if ($useWinget) {
      Write-Step "Installing with winget ($WingetId)"
      winget install --id $WingetId --exact --source winget --accept-package-agreements --accept-source-agreements
      if ($LASTEXITCODE -ne 0 -and -not (Get-ClaudePackage)) {
        Write-Warning "winget failed (exit $LASTEXITCODE); falling back to the direct download"
        Install-ClaudeDirect
      }
    }
    else {
      Install-ClaudeDirect
    }
    $pkg = Get-ClaudePackage
    if ($pkg) { Write-Ok "Claude $($pkg.Version) installed. Open it from the Start menu." }
    else { throw 'Installation did not complete.' }
  }
  'update' {
    if ($useWinget) {
      winget upgrade --id $WingetId --exact --source winget --accept-package-agreements --accept-source-agreements
    }
    else {
      Install-ClaudeDirect   # Add-AppxPackage upgrades in place
    }
    Write-Ok "Claude is up to date ($((Get-ClaudePackage).Version))"
  }
  'uninstall' {
    if ($useWinget) { winget uninstall --id $WingetId --exact --source winget }
    else { Get-ClaudePackage | Remove-AppxPackage }
    Write-Ok 'Claude removed. Settings remain in %APPDATA%\Claude.'
  }
  'status' {
    $pkg = Get-ClaudePackage
    if ($pkg) { "installed : $($pkg.Version) ($arch)" } else { 'installed : no' }
  }
}

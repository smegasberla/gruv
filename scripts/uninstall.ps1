# Gruv uninstaller for Windows (PowerShell 5.1+ / PowerShell 7+).
[CmdletBinding()]
param(
    [string]$Prefix = $env:GRUV_PREFIX,
    [string]$BinDir = $env:GRUV_BIN_DIR,
    [switch]$System,
    [switch]$NoPathUpdate,
    [switch]$Help
)

function Show-Usage {
    @"
usage: uninstall.ps1 [options]

Removes the installed Gruv editor (gruv.exe) and its PATH entry.

options:
  -Prefix DIR        Install prefix (default: %LOCALAPPDATA%\Programs\gruv; env GRUV_PREFIX)
  -BinDir DIR        Directory containing gruv.exe (default: PREFIX\bin; env GRUV_BIN_DIR)
  -System            Uninstall from %ProgramFiles%\Gruv\bin (requires Administrator)
  -NoPathUpdate      Leave PATH unchanged
  -Help              Show this help
"@ | Write-Host
}

if ($Help) {
    Show-Usage
    return
}

$ErrorActionPreference = 'Stop'

function Remove-PathEntry {
    param([string]$Directory, [string]$Scope, [switch]$NoPath)
    if ($NoPath) { return }
    $normDir = $Directory.TrimEnd('\')
    $old = [Environment]::GetEnvironmentVariable('Path', $Scope)
    if ([string]::IsNullOrWhiteSpace($old)) { return }
    $kept = @()
    $removed = $false
    foreach ($part in ($old -split ';')) {
        if ([string]::IsNullOrWhiteSpace($part)) { continue }
        if ($part.TrimEnd('\') -ieq $normDir) {
            $removed = $true
            continue
        }
        $kept += $part
    }
    if ($removed) {
        [Environment]::SetEnvironmentVariable('Path', ($kept -join ';'), $Scope)
        Write-Host "removed $normDir from $Scope PATH"
    }
    $current = @()
    foreach ($part in ($env:PATH -split ';')) {
        if ([string]::IsNullOrWhiteSpace($part)) { continue }
        if ($part.TrimEnd('\') -ieq $normDir) { continue }
        $current += $part
    }
    $env:PATH = ($current -join ';')
}

$runningOnWindows = $true
if ($PSVersionTable.PSEdition -eq 'Core') {
    $runningOnWindows = $IsWindows
} elseif ($env:OS -ne 'Windows_NT') {
    $runningOnWindows = $false
}
if (-not $runningOnWindows) {
    throw "uninstall.ps1 is for Windows. On macOS, Linux, or BSD use uninstall.sh instead."
}

$prefixWasSet = -not [string]::IsNullOrWhiteSpace($Prefix)
if (-not $prefixWasSet) {
    if ($System) {
        $programFiles = $env:ProgramFiles
        if ([string]::IsNullOrWhiteSpace($programFiles)) { $programFiles = 'C:\Program Files' }
        $Prefix = Join-Path $programFiles 'Gruv'
    } else {
        $localAppData = $env:LOCALAPPDATA
        if ([string]::IsNullOrWhiteSpace($localAppData)) {
            $localAppData = Join-Path $env:USERPROFILE 'AppData\Local'
        }
        $Prefix = Join-Path (Join-Path $localAppData 'Programs') 'gruv'
    }
}
if ([string]::IsNullOrWhiteSpace($BinDir)) {
    $BinDir = Join-Path $Prefix 'bin'
}

if ($System) {
    $identity = [Security.Principal.WindowsIdentity]::GetCurrent()
    $principal = New-Object Security.Principal.WindowsPrincipal($identity)
    if (-not $principal.IsInRole([Security.Principal.WindowsBuiltInRole]::Administrator)) {
        throw "uninstalling from $BinDir requires Administrator. Re-run PowerShell as Administrator, or omit -System."
    }
}

$target = Join-Path $BinDir 'gruv.exe'
if (Test-Path -LiteralPath $target) {
    try {
        Remove-Item -LiteralPath $target -Force -ErrorAction Stop
        Write-Host "removed $target"
    } catch {
        throw "cannot remove ${target}: $($_.Exception.Message). Re-run PowerShell as Administrator with -System, or check permissions."
    }
} else {
    Write-Host "gruv is not installed at $target"
}

$pathScope = 'User'
if ($System) { $pathScope = 'Machine' }
Remove-PathEntry -Directory $BinDir -Scope $pathScope -NoPath:$NoPathUpdate

# Gruv installer for Windows (PowerShell 5.1+ / PowerShell 7+).
#
# Downloads a prebuilt release binary for Windows when available. If no
# release asset exists (or -FromSource is given), downloads the source
# archive and builds Gruv with Blood.
[CmdletBinding()]
param(
    [string]$Version = $env:GRUV_VERSION,
    [string]$Repo = $env:GRUV_REPO,
    [string]$Prefix = $env:GRUV_PREFIX,
    [string]$BinDir = $env:GRUV_BIN_DIR,
    [string]$BaseUrl = $env:GRUV_BASE_URL,
    [switch]$System,
    [switch]$FromSource,
    [switch]$Verify,
    [switch]$NoPathUpdate,
    [switch]$Help
)

function Show-Usage {
    @"
usage: install.ps1 [options]

Installs the Gruv editor. By default the latest prebuilt gruv.exe is downloaded
from GitHub Releases; if none is available, Gruv is built from source with Blood.

options:
  -Version VER       Release tag to install (default: latest; env GRUV_VERSION)
  -Repo OWNER/REPO   GitHub repository (default: smegasberla/gruv; env GRUV_REPO)
  -Prefix DIR        Install prefix (default: %LOCALAPPDATA%\Programs\gruv; env GRUV_PREFIX)
  -BinDir DIR        Directory for gruv.exe (default: PREFIX\bin; env GRUV_BIN_DIR)
  -BaseUrl URL       GitHub base URL (default: https://github.com; env GRUV_BASE_URL)
  -System            Install to %ProgramFiles%\Gruv\bin (requires Administrator)
  -FromSource        Build from source instead of downloading a release binary
  -Verify            Run blood check, lint, and test before a source build
  -NoPathUpdate      Do not add the install directory to PATH
  -Help              Show this help

environment:
  GRUV_REPO, GRUV_VERSION, GRUV_BASE_URL, GRUV_PREFIX, GRUV_BIN_DIR,
  BLOOD_BIN, BLOOD_PKG_OFFICIAL_REPO, BLOOD_CC
"@ | Write-Host
}

if ($Help) {
    Show-Usage
    return
}

$ErrorActionPreference = 'Stop'

function Get-RemoteFile {
    param([string]$Url, [string]$OutFile, [switch]$Quiet)
    try {
        $prevProgress = $ProgressPreference
        $ProgressPreference = 'SilentlyContinue'
        try {
            if ($PSVersionTable.PSVersion.Major -lt 6) {
                [Net.ServicePointManager]::SecurityProtocol = [Net.SecurityProtocolType]::Tls12
                Invoke-WebRequest -Uri $Url -OutFile $OutFile -UseBasicParsing -TimeoutSec 60 -ErrorAction Stop
            } else {
                Invoke-WebRequest -Uri $Url -OutFile $OutFile -TimeoutSec 60 -ErrorAction Stop
            }
        } finally {
            $ProgressPreference = $prevProgress
        }
        return $true
    } catch {
        if (-not $Quiet) {
            Write-Verbose ("download failed: " + $_.Exception.Message)
        }
        return $false
    }
}

function Test-ChecksumFile {
    param([string]$File, [string]$SumFile)
    try {
        $line = Get-Content -LiteralPath $SumFile -TotalCount 1 -ErrorAction Stop
    } catch {
        return $false
    }
    if ($null -eq $line) { return $false }
    $expected = (($line.Trim() -split '\s+')[0]).ToLowerInvariant()
    if ($expected -notmatch '^[0-9a-f]{64}$') {
        Write-Host "invalid SHA-256 checksum file"
        return $false
    }
    $actual = (Get-FileHash -LiteralPath $File -Algorithm SHA256).Hash.ToLowerInvariant()
    if ($actual -ne $expected) {
        Write-Host "SHA-256 checksum mismatch"
        return $false
    }
    return $true
}

function Get-AssetArch {
    $arch = $null
    try {
        $arch = [System.Runtime.InteropServices.RuntimeInformation]::OSArchitecture.ToString()
    } catch {
        $arch = $null
    }
    if ([string]::IsNullOrWhiteSpace($arch)) {
        $arch = $env:PROCESSOR_ARCHITECTURE
        if (-not [string]::IsNullOrWhiteSpace($env:PROCESSOR_ARCHITEW6432)) {
            $arch = $env:PROCESSOR_ARCHITEW6432
        }
    }
    if ($arch -match '^(AMD64|x64|x86_64)$') { return 'x86_64' }
    if ($arch -match '^(ARM64|arm64|aarch64)$') { return 'aarch64' }
    if ($arch -match '^(x86|X86|i386|i686)$') { return 'i686' }
    return $arch.ToLowerInvariant()
}

function Get-VersionTags {
    param([string]$Ver)
    if ($Ver.StartsWith('v')) {
        return @($Ver, $Ver.Substring(1))
    }
    return @("v$Ver", $Ver)
}

function Get-ReleaseBinary {
    param([string]$OutFile, [string]$AssetName)
    if ($Version -eq 'latest') {
        $url = "$BaseUrl/$Repo/releases/latest/download/$AssetName"
        if (Get-RemoteFile -Url $url -OutFile $OutFile -Quiet) {
            $sumFile = "$OutFile.sha256"
            if (Get-RemoteFile -Url "$url.sha256" -OutFile $sumFile -Quiet) {
                if (-not (Test-ChecksumFile -File $OutFile -SumFile $sumFile)) {
                    throw "SHA-256 checksum verification failed for downloaded $AssetName (use -FromSource to build locally instead)"
                }
                Write-Host "verified SHA-256 checksum"
            } else {
                Write-Host "note: release checksum not available; skipping SHA-256 verification"
            }
            return $true
        }
        Write-Host "no prebuilt release asset $AssetName in the latest release"
        return $false
    }
    foreach ($tag in (Get-VersionTags $Version)) {
        $url = "$BaseUrl/$Repo/releases/download/$tag/$AssetName"
        if (Get-RemoteFile -Url $url -OutFile $OutFile -Quiet) {
            $sumFile = "$OutFile.sha256"
            if (Get-RemoteFile -Url "$url.sha256" -OutFile $sumFile -Quiet) {
                if (-not (Test-ChecksumFile -File $OutFile -SumFile $sumFile)) {
                    throw "SHA-256 checksum verification failed for downloaded $AssetName (use -FromSource to build locally instead)"
                }
                Write-Host "verified SHA-256 checksum"
            } else {
                Write-Host "note: release checksum not available; skipping SHA-256 verification"
            }
            return $true
        }
    }
    Write-Host "no prebuilt release asset $AssetName for version $Version"
    return $false
}

function Build-FromSource {
    param([string]$OutFile, [string]$WorkDir)

    $srcArchive = Join-Path $WorkDir 'gruv-src.zip'
    $downloaded = $false
    if ($Version -eq 'latest') {
        foreach ($branch in @('main', 'master')) {
            $url = "$BaseUrl/$Repo/archive/refs/heads/$branch.zip"
            if (Get-RemoteFile -Url $url -OutFile $srcArchive -Quiet) {
                $downloaded = $true
                break
            }
        }
    } else {
        foreach ($tag in (Get-VersionTags $Version)) {
            $url = "$BaseUrl/$Repo/archive/refs/tags/$tag.zip"
            if (Get-RemoteFile -Url $url -OutFile $srcArchive -Quiet) {
                $downloaded = $true
                break
            }
        }
    }
    if (-not $downloaded) {
        throw "could not download Gruv source from $BaseUrl/$Repo (check -Repo / GRUV_REPO, or use a prebuilt release binary)"
    }
    $srcRoot = Join-Path $WorkDir 'src'
    New-Item -ItemType Directory -Path $srcRoot -Force | Out-Null
    Expand-Archive -LiteralPath $srcArchive -DestinationPath $srcRoot -Force

    $projDir = $null
    foreach ($d in (Get-ChildItem -LiteralPath $srcRoot -Directory)) {
        if (Test-Path -LiteralPath (Join-Path $d.FullName 'package.blood')) {
            $projDir = $d
            break
        }
    }
    if ($null -eq $projDir) {
        throw "downloaded source archive did not contain package.blood"
    }

    $bloodExe = $null
    if (-not [string]::IsNullOrWhiteSpace($env:BLOOD_BIN)) {
        if (Test-Path -LiteralPath $env:BLOOD_BIN) { $bloodExe = $env:BLOOD_BIN }
    }
    if ($null -eq $bloodExe) {
        foreach ($name in @('blood.exe', 'blood')) {
            $cmd = Get-Command $name -ErrorAction SilentlyContinue | Select-Object -First 1
            if ($cmd) { $bloodExe = $cmd.Source; break }
        }
    }
    if ($null -eq $bloodExe) {
        $candidates = @()
        if (-not [string]::IsNullOrWhiteSpace($env:BLOOD_HOME)) {
            $candidates += (Join-Path $env:BLOOD_HOME 'bin\blood.exe')
        }
        if (-not [string]::IsNullOrWhiteSpace($env:USERPROFILE)) {
            $candidates += (Join-Path $env:USERPROFILE '.blood\bin\blood.exe')
            $candidates += (Join-Path $env:USERPROFILE '.local\bin\blood.exe')
        }
        foreach ($c in $candidates) {
            if (Test-Path -LiteralPath $c) { $bloodExe = $c; break }
        }
    }
    if ($null -eq $bloodExe) {
        throw "source build requires the Blood compiler (0.0.25). Install it from https://github.com/anomalyco/blood, or use a prebuilt release binary."
    }

    $bloodRepo = $env:BLOOD_PKG_OFFICIAL_REPO
    if (-not [string]::IsNullOrWhiteSpace($bloodRepo)) {
        if (-not (Test-Path -LiteralPath $bloodRepo)) {
            throw "BLOOD_PKG_OFFICIAL_REPO is set but is not a directory: $bloodRepo"
        }
    } elseif (-not [string]::IsNullOrWhiteSpace($env:USERPROFILE) -and (Test-Path -LiteralPath (Join-Path $env:USERPROFILE 'blood'))) {
        $bloodRepo = Join-Path $env:USERPROFILE 'blood'
    } else {
        $gitCmd = Get-Command 'git' -ErrorAction SilentlyContinue | Select-Object -First 1
        if (-not $gitCmd) {
            throw 'source build requires the Blood repository with the v0.0.25 tag. Clone it with: git clone --depth 1 --branch v0.0.25 https://github.com/anomalyco/blood.git "$env:USERPROFILE\blood"'
        }
        Write-Host "Blood repository not found at $env:USERPROFILE\blood; cloning Blood v0.0.25 (required to resolve Gruv dependencies)..."
        $bloodRepo = Join-Path $WorkDir 'blood'
        & $gitCmd.Source clone --quiet --depth 1 --branch v0.0.25 https://github.com/anomalyco/blood.git $bloodRepo
        if ($LASTEXITCODE -ne 0) {
            throw "failed to clone Blood v0.0.25 from https://github.com/anomalyco/blood.git"
        }
    }

    if ([string]::IsNullOrWhiteSpace($env:BLOOD_CC)) {
        $ccFound = $false
        foreach ($ccName in @('clang.exe', 'clang', 'gcc.exe', 'gcc', 'cc.exe', 'cc', 'cl.exe', 'cl')) {
            if (Get-Command $ccName -ErrorAction SilentlyContinue) { $ccFound = $true; break }
        }
        if (-not $ccFound) {
            Write-Host "warning: no C compiler found on PATH; set BLOOD_CC if the build fails"
        }
    }

    $bloodDir = Split-Path -Parent $bloodExe
    $oldAllowLocal = $env:BLOOD_PKG_ALLOW_LOCAL
    $oldOfficialRepo = $env:BLOOD_PKG_OFFICIAL_REPO
    $oldPathEnv = $env:PATH
    try {
        $env:BLOOD_PKG_ALLOW_LOCAL = '1'
        $env:BLOOD_PKG_OFFICIAL_REPO = $bloodRepo
        $env:PATH = "$bloodDir;$oldPathEnv"
        Push-Location $projDir.FullName
        try {
            if ($Verify) {
                Write-Host "running verification (blood check, lint, test)..."
                & $bloodExe check --all-errors
                if ($LASTEXITCODE -ne 0) { throw "blood check failed" }
                & $bloodExe lint
                if ($LASTEXITCODE -ne 0) { throw "blood lint failed" }
                & $bloodExe test
                if ($LASTEXITCODE -ne 0) { throw "blood test failed" }
            }
            Write-Host "building Gruv from source with Blood..."
            & $bloodExe build -o $OutFile
            if ($LASTEXITCODE -ne 0) { throw "blood build failed with exit code $LASTEXITCODE" }
        } finally {
            Pop-Location
        }
    } finally {
        $env:BLOOD_PKG_ALLOW_LOCAL = $oldAllowLocal
        $env:BLOOD_PKG_OFFICIAL_REPO = $oldOfficialRepo
        $env:PATH = $oldPathEnv
    }
    if (-not (Test-Path -LiteralPath $OutFile)) {
        throw "blood build did not produce $OutFile"
    }
}

function Test-GruvBinary {
    param([string]$Path)
    try {
        $psi = New-Object System.Diagnostics.ProcessStartInfo
        $psi.FileName = $Path
        $psi.UseShellExecute = $false
        $psi.RedirectStandardInput = $true
        $psi.RedirectStandardOutput = $true
        $psi.RedirectStandardError = $true
        $psi.CreateNoWindow = $true
        $proc = [System.Diagnostics.Process]::Start($psi)
        $proc.StandardInput.Close()
        $errText = $proc.StandardError.ReadToEnd()
        $outText = $proc.StandardOutput.ReadToEnd()
        if (-not $proc.WaitForExit(10000)) {
            try { $proc.Kill() } catch { }
            Write-Host "Gruv startup check timed out"
            return $false
        }
        if ($proc.ExitCode -eq 0 -or $proc.ExitCode -eq 2) { return $true }
        Write-Host "Gruv startup check failed with exit code $($proc.ExitCode)"
        if (-not [string]::IsNullOrWhiteSpace($errText)) { Write-Host $errText.Trim() }
        return $false
    } catch {
        Write-Host ("Gruv startup check could not run: " + $_.Exception.Message)
        return $false
    }
}

function Install-GruvBinary {
    param([string]$Source, [string]$DestinationDirectory)
    if (-not (Test-Path -LiteralPath $DestinationDirectory)) {
        try {
            New-Item -ItemType Directory -Path $DestinationDirectory -Force -ErrorAction Stop | Out-Null
        } catch {
            throw "cannot create install directory ${DestinationDirectory}: $($_.Exception.Message)"
        }
    }
    $target = Join-Path $DestinationDirectory 'gruv.exe'
    $tmpTarget = Join-Path $DestinationDirectory ('.gruv.tmp.' + [guid]::NewGuid().ToString('N') + '.exe')
    try {
        Copy-Item -LiteralPath $Source -Destination $tmpTarget -Force -ErrorAction Stop
        try { Unblock-File -LiteralPath $tmpTarget -ErrorAction SilentlyContinue } catch { }
        Move-Item -LiteralPath $tmpTarget -Destination $target -Force -ErrorAction Stop
    } catch {
        if (Test-Path -LiteralPath $tmpTarget) {
            Remove-Item -LiteralPath $tmpTarget -Force -ErrorAction SilentlyContinue
        }
        throw "cannot install to ${target}: $($_.Exception.Message). Re-run PowerShell as Administrator with -System, or choose a writable -Prefix."
    }
    Write-Host "installed gruv $Version -> $target"
}

function Add-PathEntry {
    param([string]$Directory, [string]$Scope, [switch]$NoPath)
    if ($NoPath) { return }
    $normDir = $Directory.TrimEnd('\')
    $old = [Environment]::GetEnvironmentVariable('Path', $Scope)
    $found = $false
    if (-not [string]::IsNullOrWhiteSpace($old)) {
        foreach ($part in ($old -split ';')) {
            if (-not [string]::IsNullOrWhiteSpace($part) -and ($part.TrimEnd('\') -ieq $normDir)) {
                $found = $true
                break
            }
        }
    }
    if (-not $found) {
        $newValue = $normDir
        if (-not [string]::IsNullOrWhiteSpace($old)) {
            $newValue = $old.TrimEnd(';') + ';' + $normDir
        }
        [Environment]::SetEnvironmentVariable('Path', $newValue, $Scope)
        Write-Host "added $normDir to $Scope PATH"
    }
    $onCurrentPath = $false
    foreach ($part in ($env:PATH -split ';')) {
        if (-not [string]::IsNullOrWhiteSpace($part) -and ($part.TrimEnd('\') -ieq $normDir)) {
            $onCurrentPath = $true
            break
        }
    }
    if (-not $onCurrentPath) {
        $env:PATH = "$normDir;$env:PATH"
    }
    Write-Host "restart your terminal (or open a new PowerShell window) to use gruv from PATH"
}

# --- platform checks and defaults ---

$runningOnWindows = $true
if ($PSVersionTable.PSEdition -eq 'Core') {
    $runningOnWindows = $IsWindows
} elseif ($env:OS -ne 'Windows_NT') {
    $runningOnWindows = $false
}
if (-not $runningOnWindows) {
    throw "install.ps1 is for Windows. On macOS, Linux, or BSD use install.sh instead."
}

if ([string]::IsNullOrWhiteSpace($Repo)) { $Repo = 'smegasberla/gruv' }
if ([string]::IsNullOrWhiteSpace($Version)) { $Version = 'latest' }
if ([string]::IsNullOrWhiteSpace($BaseUrl)) { $BaseUrl = 'https://github.com' }
$BaseUrl = $BaseUrl.TrimEnd('/')

if ($Repo -notmatch '^[A-Za-z0-9_.-]+/[A-Za-z0-9_.-]+$') {
    throw "invalid -Repo '$Repo' (expected OWNER/REPO)"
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
        throw "installing to $BinDir requires Administrator. Re-run PowerShell as Administrator, or omit -System."
    }
}

$arch = Get-AssetArch
$asset = "gruv-windows-$arch.exe"
Write-Host "platform: windows/$arch"

$tmp = Join-Path ([IO.Path]::GetTempPath()) ('gruv-install-' + [guid]::NewGuid().ToString('N'))
New-Item -ItemType Directory -Path $tmp -Force | Out-Null
$pathScope = 'User'
if ($System) { $pathScope = 'Machine' }

try {
    $built = Join-Path $tmp 'gruv.exe'
    if ($FromSource) {
        Write-Host "building Gruv from source..."
        Build-FromSource -OutFile $built -WorkDir $tmp
    } else {
        Write-Host "downloading $asset ($Version)..."
        $fromRelease = Get-ReleaseBinary -OutFile $built -AssetName $asset
        if (-not $fromRelease) {
            Write-Host "no prebuilt release binary available for windows/$arch; falling back to source build with Blood"
            Build-FromSource -OutFile $built -WorkDir $tmp
        }
    }
    if (-not (Test-Path -LiteralPath $built)) {
        throw "Gruv binary is missing: $built"
    }
    if (-not (Test-GruvBinary -Path $built)) {
        throw "Gruv binary failed its startup check"
    }
    Install-GruvBinary -Source $built -DestinationDirectory $BinDir
    Add-PathEntry -Directory $BinDir -Scope $pathScope -NoPath:$NoPathUpdate
    Write-Host "Tip: Gruv renders icons with a Nerd Font; use a terminal configured with one."
} finally {
    if (Test-Path -LiteralPath $tmp) {
        Remove-Item -LiteralPath $tmp -Recurse -Force -ErrorAction SilentlyContinue
    }
}

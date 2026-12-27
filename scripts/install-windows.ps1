#Requires -Version 7.0

<#
.SYNOPSIS
    Installs the reference Rust environment for Windows.
.DESCRIPTION
    Existing installations are retained when their version matches exactly.
    SyncVersions explicitly allows replacement of different versions.
    No changes to ACLs, security policies or Git settings.
#>
[CmdletBinding()]
param(
    [switch]$Plan,
    [switch]$SyncVersions,
    [switch]$SkipExtensions,
    [switch]$SkipFlamegraph,
    [string]$Project = ""
)

Set-StrictMode -Version Latest
$ErrorActionPreference = "Stop"
if (-not $IsWindows) {
    throw "This script is for Windows only."
}
$Root = Split-Path -Parent $PSScriptRoot
$ProfileName = "Rust"
$TemplateNames = @("settings.json", "tasks.json", "launch.json")

# PowerShell may not turn native exit codes into exceptions:
# check every external command that must succeed.
function Invoke-Native {
    param([string]$Executable, [string[]]$Arguments)
    & $Executable @Arguments
    if ($LASTEXITCODE -ne 0) {
        throw "$Executable failed (exit code $LASTEXITCODE)."
    }
}

# Check every destination before writing anything.
function Test-ProjectConfiguration {
    if (-not $Project) {
        return
    }
    if (-not (Test-Path -LiteralPath (Join-Path $Project "Cargo.toml") -PathType Leaf)) {
        throw "Invalid Cargo project: $Project"
    }

    $destination = Join-Path $Project ".vscode"
    if (Test-Path -LiteralPath $destination) {
        $item = Get-Item -LiteralPath $destination -Force
        if (-not $item.PSIsContainer -or ($item.Attributes -band [IO.FileAttributes]::ReparsePoint)) {
            throw "Invalid or linked .vscode directory: $destination"
        }
    }

    foreach ($name in $TemplateNames) {
        $file = Join-Path $destination $name
        if (Test-Path -LiteralPath $file) {
            $item = Get-Item -LiteralPath $file -Force
            if ($item.PSIsContainer -or ($item.Attributes -band [IO.FileAttributes]::ReparsePoint)) {
                throw "Non-regular destination: $file"
            }
            $source = Join-Path $Root "templates/.vscode/$name"
            if ((Get-FileHash -LiteralPath $source).Hash -ne (Get-FileHash -LiteralPath $file).Hash) {
                throw "Conflicting configuration: $file. Manual merge required."
            }
        }
    }
}

if ($Project) {
    $Project = (Resolve-Path -LiteralPath $Project).Path
}
Test-ProjectConfiguration
if ($Plan) {
    Write-Output "PLAN: rustup + stable ; rustfmt, clippy, rust-src, rust-docs, llvm-tools-preview"
    Get-Content -LiteralPath (Join-Path $Root "cargo-tools.txt")
    if ($SkipFlamegraph) {
        Write-Output "Flamegraph skipped as requested."
    }
    if (-not $SkipExtensions) {
        Write-Output "Extensions in the $ProfileName profile:"
        Get-Content -LiteralPath (Join-Path $Root "extensions.txt")
    }
    Write-Output "Synchronize versions: $SyncVersions"
    Write-Output "Project: $Project"
    return
}

# Respect CARGO_HOME, including installations outside the C: drive.
$CargoHome = $env:CARGO_HOME
if (-not $CargoHome) {
    $CargoHome = Join-Path $HOME ".cargo"
}
$env:PATH = "$(Join-Path $CargoHome 'bin');$env:PATH"

if (-not $SkipExtensions -and -not (Get-Command code -ErrorAction SilentlyContinue)) {
    throw "Install VS Code and make code available, or use -SkipExtensions."
}

# MSVC Build Tools and the SDK must be installed by the user.
# Do not install Visual Studio or request elevation.
if (-not (Get-Command rustup -ErrorAction SilentlyContinue)) {
    $architecture = [System.Runtime.InteropServices.RuntimeInformation]::OSArchitecture.ToString()
    switch ($architecture) {
        "X64" { $target = "x86_64-pc-windows-msvc" }
        "Arm64" { $target = "aarch64-pc-windows-msvc" }
        default { throw "Unsupported architecture: $architecture" }
    }
    $temporary = Join-Path ([System.IO.Path]::GetTempPath()) "rustup-$([guid]::NewGuid()).exe"
    try {
        $url = "https://static.rust-lang.org/rustup/dist/$target/rustup-init.exe"
        Invoke-WebRequest -Uri $url -OutFile $temporary
        Invoke-Native -Executable $temporary -Arguments @("-y", "--profile", "minimal", "--default-toolchain", "stable", "--default-host", $target, "--no-modify-path")
    }
    finally {
        Remove-Item -LiteralPath $temporary -Force -ErrorAction SilentlyContinue
    }
}

$toolchains = @(Invoke-Native -Executable "rustup" -Arguments @("toolchain", "list"))
if (-not ($toolchains -match "^stable(-|\s|$)")) {
    Invoke-Native -Executable "rustup" -Arguments @("toolchain", "install", "stable", "--profile", "minimal")
}

$components = @(Invoke-Native -Executable "rustup" -Arguments @("component", "list", "--toolchain", "stable", "--installed"))
foreach ($component in @("rustfmt", "clippy", "rust-src", "rust-docs", "llvm-tools-preview")) {
    $base = $component -replace "-preview$", ""
    if (-not ($components -match "^$([regex]::Escape($base))(-|$)")) {
        Invoke-Native -Executable "rustup" -Arguments @("component", "add", "--toolchain", "stable", $component)
    }
}
Invoke-Native -Executable "rustc" -Arguments @("+stable", "--version")

# The manifest is the actual inventory from cargo install --list.
# Skip indented lines describing the installed executables.
$installed = @(Invoke-Native -Executable "cargo" -Arguments @("+stable", "install", "--list"))
foreach ($line in (Get-Content -LiteralPath (Join-Path $Root "cargo-tools.txt"))) {
    if ($line -notmatch "^([a-zA-Z0-9_-]+)\s+v([0-9]+\.[0-9]+\.[0-9]+):$") {
        continue
    }
    $name = $Matches[1]
    $version = $Matches[2]
    if ($name -eq "flamegraph" -and $SkipFlamegraph) {
        continue
    }
    if ($installed -contains "$name v${version}:") {
        Write-Output "Already installed: $name $version"
        continue
    }
    if (($installed -match "^$([regex]::Escape($name)) v") -and -not $SyncVersions) {
        throw "$name has a different version installed; rerun with -SyncVersions to replace it."
    }
    Invoke-Native -Executable "cargo" -Arguments @("+stable", "install", $name, "--version", $version, "--locked")
    $actual = @(Invoke-Native -Executable "cargo" -Arguments @("+stable", "install", "--list"))
    if ($actual -notcontains "$name v${version}:") {
        throw "Cargo version not confirmed: $name $version"
    }
}

if (-not $SkipExtensions) {
    # Never install extensions in the default profile.
    $installedExtensions = @(Invoke-Native -Executable "code" -Arguments @("--profile", $ProfileName, "--list-extensions", "--show-versions"))
    foreach ($spec in (Get-Content -LiteralPath (Join-Path $Root "extensions.txt"))) {
        if (-not $spec.Trim()) {
            continue
        }
        $name = ($spec -split "@", 2)[0]
        if ($installedExtensions -contains $spec) {
            Write-Output "Already installed: $spec"
            continue
        }
        if (($installedExtensions -match "^$([regex]::Escape($name))@") -and -not $SyncVersions) {
            throw "$name has a different version installed; rerun with -SyncVersions to replace it."
        }
        Invoke-Native -Executable "code" -Arguments @("--profile", $ProfileName, "--install-extension", $spec)
        $actual = @(Invoke-Native -Executable "code" -Arguments @("--profile", $ProfileName, "--list-extensions", "--show-versions"))
        if ($actual -notcontains $spec) {
            throw "Extension version not confirmed: $spec"
        }
    }
}

# File.Copy with overwrite=false prevents replacing an existing file,
# even if the destination changes after the initial check.
Test-ProjectConfiguration
if ($Project) {
    $destination = Join-Path $Project ".vscode"
    New-Item -ItemType Directory -Path $destination -Force | Out-Null
    foreach ($name in $TemplateNames) {
        $source = Join-Path $Root "templates/.vscode/$name"
        $file = Join-Path $destination $name
        if (-not (Test-Path -LiteralPath $file)) {
            [System.IO.File]::Copy($source, $file, $false)
        }
        if ((Get-FileHash -LiteralPath $source).Hash -ne (Get-FileHash -LiteralPath $file).Hash) {
            throw "Copy mismatch: $file"
        }
    }
}
Write-Output "Installation complete. Check PATH in a new session and see docs/VALIDATION.md."

<#
.SYNOPSIS
    Automated Release Export Script for Hammer Simulator (Windows, Linux, Android)
.DESCRIPTION
    Exports production release packages for Windows (.exe with embedded PCK and icon),
    Linux (.x86_64 ELF standalone binary), and Android (.apk signed with release keystore).
    Security: Keystore credentials are loaded from environment variables or untracked
    'keystore.local.env'. No credentials are ever hardcoded in source control.
#>

[CmdletBinding()]
param(
    [ValidateSet("all", "windows", "linux", "android")]
    [string]$Target = "all",
    [string]$OutputDir = "D:\finished projects"
)

$ErrorActionPreference = "Stop"
$ScriptDir = Split-Path -Parent $MyInvocation.MyCommand.Definition
$ProjectDir = Join-Path $ScriptDir "new-game-project"
$BuildsDir = if ($OutputDir) { $OutputDir } else { Join-Path $ScriptDir "builds" }

# Locate Godot Engine executable
$GodotExe = "C:\Program Files\Godot\Godot.exe"
if (-not (Test-Path $GodotExe)) {
    $found = Get-Command godot -ErrorAction SilentlyContinue
    if ($found) {
        $GodotExe = $found.Source
    } else {
        Write-Error "Could not locate Godot executable at '$GodotExe' or in system PATH."
        exit 1
    }
}

Write-Host "==========================================================" -ForegroundColor Cyan
Write-Host "   Hammer Simulator - Production Release Export" -ForegroundColor Cyan
Write-Host "   Godot Engine : $GodotExe" -ForegroundColor Gray
Write-Host "   Project Root : $ProjectDir" -ForegroundColor Gray
Write-Host "==========================================================" -ForegroundColor Cyan

# Load Android Release Keystore credentials securely (if targeting Android or All)
if ($Target -in @("all", "android")) {
    $EnvFile = Join-Path $ScriptDir "keystore.local.env"
    if (Test-Path $EnvFile) {
        Get-Content $EnvFile | ForEach-Object {
            $line = $_.Trim()
            if ($line -and -not $line.StartsWith("#") -and ($line -match "^([^=]+)=(.*)$")) {
                $name = $matches[1].Trim()
                $val = $matches[2].Trim()
                switch ($name) {
                    "KEYSTORE_PATH" {
                        $p = if ([System.IO.Path]::IsPathRooted($val)) { $val } else { Join-Path $ScriptDir $val }
                        $env:GODOT_ANDROID_KEYSTORE_RELEASE_PATH = $p.Replace("\", "/")
                    }
                    "KEYSTORE_USER" { $env:GODOT_ANDROID_KEYSTORE_RELEASE_USER = $val }
                    "KEYSTORE_PASSWORD" { $env:GODOT_ANDROID_KEYSTORE_RELEASE_PASSWORD = $val }
                }
            }
        }
    }

    # Prompt if credentials are still missing
    if (-not $env:GODOT_ANDROID_KEYSTORE_RELEASE_PATH) {
        $defaultKs = Join-Path $ProjectDir "release.keystore"
        if (Test-Path $defaultKs) {
            $env:GODOT_ANDROID_KEYSTORE_RELEASE_PATH = $defaultKs.Replace("\", "/")
        }
    }
    if (-not $env:GODOT_ANDROID_KEYSTORE_RELEASE_USER) {
        $env:GODOT_ANDROID_KEYSTORE_RELEASE_USER = "hammersimulator"
    }
    if (-not $env:GODOT_ANDROID_KEYSTORE_RELEASE_PASSWORD) {
        $secPass = Read-Host -Prompt "Enter Android Release Keystore Password" -AsSecureString
        $BSTR = [System.Runtime.InteropServices.Marshal]::SecureStringToBSTR($secPass)
        $env:GODOT_ANDROID_KEYSTORE_RELEASE_PASSWORD = [System.Runtime.InteropServices.Marshal]::PtrToStringAuto($BSTR)
    }
}

# Ensure build destination directories exist
$WinDir = Join-Path $BuildsDir "windows"
$LinuxDir = Join-Path $BuildsDir "linux"
$AndroidDir = Join-Path $BuildsDir "android"
@($WinDir, $LinuxDir, $AndroidDir) | ForEach-Object {
    if (-not (Test-Path $_)) { New-Item -ItemType Directory -Path $_ -Force | Out-Null }
}

# 1. Windows Export
if ($Target -in @("all", "windows")) {
    Write-Host "`n[1/3] Exporting Windows Desktop Release..." -ForegroundColor Yellow
    $WinOut = Join-Path $WinDir "HammerSimulator.exe"
    & cmd /c "`"$GodotExe`" --headless --path `"$ProjectDir`" --export-release `"Windows Desktop`" `"$WinOut`""
    if (Test-Path $WinOut) {
        $sizeMb = [math]::Round((Get-Item $WinOut).Length / 1MB, 2)
        Write-Host "  -> SUCCESS: $WinOut ($sizeMb MB)" -ForegroundColor Green
        Copy-Item -Path $WinOut -Destination (Join-Path $BuildsDir "HammerSimulator.exe") -Force
    } else {
        Write-Host "  -> FAILED to export Windows binary" -ForegroundColor Red
    }
}

# 2. Linux Export
if ($Target -in @("all", "linux")) {
    Write-Host "`n[2/3] Exporting Linux Desktop Release..." -ForegroundColor Yellow
    $LinuxOut = Join-Path $LinuxDir "HammerSimulator.x86_64"
    & cmd /c "`"$GodotExe`" --headless --path `"$ProjectDir`" --export-release `"Linux`" `"$LinuxOut`""
    if (Test-Path $LinuxOut) {
        $sizeMb = [math]::Round((Get-Item $LinuxOut).Length / 1MB, 2)
        Write-Host "  -> SUCCESS: $LinuxOut ($sizeMb MB)" -ForegroundColor Green
        Copy-Item -Path $LinuxOut -Destination (Join-Path $BuildsDir "HammerSimulator.x86_64") -Force
    } else {
        Write-Host "  -> FAILED to export Linux binary" -ForegroundColor Red
    }
}

# 3. Android Export
if ($Target -in @("all", "android")) {
    Write-Host "`n[3/3] Exporting Android Release APK..." -ForegroundColor Yellow
    $AndroidOut = Join-Path $AndroidDir "HammerSimulator_Release.apk"
    & cmd /c "`"$GodotExe`" --headless --path `"$ProjectDir`" --export-release `"Android`" `"$AndroidOut`""
    if (Test-Path $AndroidOut) {
        $sizeMb = [math]::Round((Get-Item $AndroidOut).Length / 1MB, 2)
        Write-Host "  -> SUCCESS: $AndroidOut ($sizeMb MB)" -ForegroundColor Green
        Copy-Item -Path $AndroidOut -Destination (Join-Path $BuildsDir "HammerSimulator_Release.apk") -Force

        # Verify signature if apksigner is present
        $ApkSigner = "C:\Users\Dell\AppData\Local\Android\Sdk\build-tools\35.0.0\apksigner.bat"
        if (Test-Path $ApkSigner) {
            Write-Host "  -> Verifying APK signature..." -ForegroundColor Gray
            & $ApkSigner verify --verbose $AndroidOut | Out-Host
        }
    } else {
        Write-Host "  -> FAILED to export Android APK" -ForegroundColor Red
    }
}

Write-Host "`n==========================================================" -ForegroundColor Cyan
Write-Host "   Export Complete! Check '$BuildsDir'." -ForegroundColor Cyan
Write-Host "==========================================================" -ForegroundColor Cyan

# install.ps1 - set up this Windows PC: link configs, install tools.
#
#   powershell -ExecutionPolicy Bypass -File install.ps1             shared tools only
#   powershell -ExecutionPolicy Bypass -File install.ps1 -Personal   also Tailscale and herdr
#
# Re-runnable and safe: backs up any existing real file before linking, and
# leaves tools that are already installed as they are.
#
# Keep this file plain ASCII and Windows PowerShell 5.1 compatible: a new PC has
# no PowerShell 7 yet.

param([switch]$Personal)

$ErrorActionPreference = 'Stop'
$Dotfiles = $PSScriptRoot
$BackupDir = Join-Path $HOME ('.dotfiles-backup\' + (Get-Date -Format 'yyyyMMdd-HHmmss'))
$Failed = @()

# mklink, unlike New-Item in Windows PowerShell 5.1, works without admin rights
# once Developer Mode is on.
function New-Symlink($Path, $Target) {
    cmd /c mklink $Path $Target | Out-Null
    return ($LASTEXITCODE -eq 0)
}

# Set-Link <file-in-repo> <target>
function Set-Link($Source, $Path) {
    $target = Join-Path $Dotfiles $Source
    New-Item -ItemType Directory -Force (Split-Path $Path) | Out-Null

    $existing = Get-Item -LiteralPath $Path -Force -ErrorAction SilentlyContinue
    if ($existing -and $existing.LinkType -eq 'SymbolicLink') {
        Remove-Item -LiteralPath $Path -Force
    } elseif ($existing) {
        New-Item -ItemType Directory -Force $BackupDir | Out-Null
        Move-Item -LiteralPath $Path $BackupDir
        Write-Host "  backup $Path -> $BackupDir"
    }

    if (-not (New-Symlink $Path $target)) { throw "Could not link $Path" }
    Write-Host "  link   $Source -> $Path"
}

function Install-WingetPackage($Id) {
    winget list --exact --id $Id --accept-source-agreements | Out-Null
    if ($LASTEXITCODE -eq 0) {
        Write-Host "  have   $Id"
        return
    }
    Write-Host "  install $Id"
    winget install --exact --id $Id --source winget --accept-source-agreements --accept-package-agreements | Out-Host
    if ($LASTEXITCODE -ne 0) { $script:Failed += $Id }
}

# Run an official install script in its own process, so that it can't end this one.
function Install-FromWeb($Name, $Url) {
    Write-Host "  install $Name"
    powershell -NoProfile -ExecutionPolicy Bypass -Command "irm $Url | iex" | Out-Host
    if ($LASTEXITCODE -ne 0) { $script:Failed += $Name }
}

# Hack Nerd Font has no winget package, so take the official release and install
# it for this user only.
function Install-HackNerdFont {
    $version = 'v3.5.1'
    $sha256 = 'fa24da7de7cefe7766614d27762570b20453c852fc1d5b657111666df9a5e449'
    $userFonts = Join-Path $env:LOCALAPPDATA 'Microsoft\Windows\Fonts'
    $registry = 'HKCU:\Software\Microsoft\Windows NT\CurrentVersion\Fonts'

    foreach ($dir in $userFonts, (Join-Path $env:WINDIR 'Fonts')) {
        if (Test-Path (Join-Path $dir 'Hack*Nerd*')) {
            Write-Host '  have   Hack Nerd Font'
            return
        }
    }

    Write-Host '  install Hack Nerd Font'
    $temp = Join-Path ([IO.Path]::GetTempPath()) ('hack-' + [guid]::NewGuid())
    New-Item -ItemType Directory $temp | Out-Null
    try {
        $zip = Join-Path $temp 'Hack.zip'
        [Net.ServicePointManager]::SecurityProtocol = [Net.SecurityProtocolType]::Tls12
        (New-Object Net.WebClient).DownloadFile("https://github.com/ryanoasis/nerd-fonts/releases/download/$version/Hack.zip", $zip)
        if ((Get-FileHash $zip -Algorithm SHA256).Hash -ne $sha256) { throw 'checksum does not match' }
        Expand-Archive $zip $temp

        New-Item -ItemType Directory -Force $userFonts | Out-Null
        if (-not (Test-Path $registry)) { New-Item -Force $registry | Out-Null }
        foreach ($font in Get-ChildItem $temp -Filter 'HackNerdFont*.ttf') {
            $installed = Join-Path $userFonts $font.Name
            Copy-Item $font.FullName $installed
            New-ItemProperty $registry -Name "$($font.BaseName) (TrueType)" -Value $installed -Force | Out-Null
        }
    } catch {
        Write-Host "  Hack Nerd Font failed: $_"
        $script:Failed += 'Hack Nerd Font'
    } finally {
        Remove-Item $temp -Recurse -Force
    }
}

# --- Check links work before changing anything -------------------------------
$probe = Join-Path ([IO.Path]::GetTempPath()) ('link-' + [guid]::NewGuid())
if (-not (New-Symlink $probe $PSCommandPath)) {
    Write-Host 'Windows would not create a symlink. Turn on Developer Mode and run this again.'
    Write-Host 'To open that setting: start ms-settings:developers'
    exit 1
}
Remove-Item -LiteralPath $probe -Force

# --- Configs -----------------------------------------------------------------
Write-Host "Linking dotfiles from $Dotfiles"
Set-Link 'wezterm\wezterm.lua' "$HOME\.config\wezterm\wezterm.lua"
Set-Link 'git\.gitconfig' "$HOME\.gitconfig"
Set-Link 'git\.gitignore_global' "$HOME\.gitignore_global"
Set-Link 'starship\starship.toml' "$HOME\.config\starship.toml"
# Documents can live in OneDrive, so ask Windows where it is.
Set-Link 'powershell\Microsoft.PowerShell_profile.ps1' `
    (Join-Path ([Environment]::GetFolderPath('MyDocuments')) 'PowerShell\Microsoft.PowerShell_profile.ps1')

# --- Tools -------------------------------------------------------------------
Write-Host 'Checking tools'
$packages = Get-Content (Join-Path $Dotfiles 'windows\packages.txt')
if ($Personal) { $packages += Get-Content (Join-Path $Dotfiles 'windows\packages.personal.txt') }

if (Get-Command winget -ErrorAction SilentlyContinue) {
    foreach ($id in $packages) { Install-WingetPackage $id }
} else {
    Write-Host '  winget is missing. Install "App Installer" from the Microsoft Store.'
    $Failed += 'winget'
}

Install-HackNerdFont

# Claude Code updates itself when installed this way. herdr has `herdr update`.
if ((Get-Command claude -ErrorAction SilentlyContinue) -or (Test-Path "$HOME\.local\bin\claude.exe")) {
    Write-Host '  have   Claude Code'
} else {
    Install-FromWeb 'Claude Code' 'https://claude.ai/install.ps1'
}
if ($Personal) {
    if ((Get-Command herdr -ErrorAction SilentlyContinue) -or (Test-Path "$env:LOCALAPPDATA\Programs\Herdr\bin")) {
        Write-Host '  have   herdr'
    } else {
        Install-FromWeb 'herdr' 'https://herdr.dev/install.ps1'
    }
}

# --- Summary -----------------------------------------------------------------
Write-Host ''
if (Test-Path $BackupDir) { Write-Host "Existing files were backed up to $BackupDir" }
if ($Failed) {
    Write-Host "These did not install: $($Failed -join ', '). Scroll up for the reason, then run this again."
    exit 1
}
Write-Host 'Done. Open a new terminal to pick up the changes.'

# Microsoft.PowerShell_profile.ps1 — starter (Windows)

# Aliases
Set-Alias ll Get-ChildItem
function .. { Set-Location .. }

# Claude Code installs here
$localBin = Join-Path $HOME '.local\bin'
if ((Test-Path $localBin) -and ($env:PATH -split ';') -notcontains $localBin) {
    $env:PATH = "$localBin;$env:PATH"
}

# Starship prompt (if installed)
if (Get-Command starship -ErrorAction SilentlyContinue) {
    Invoke-Expression (&starship init powershell)
}

# Machine-specific, untracked overrides
$local = Join-Path $HOME ".powershell_profile.local.ps1"
if (Test-Path $local) { . $local }

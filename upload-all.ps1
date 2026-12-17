# Uploads every module (and custom scripts/SQL) of the AC-FTA core to GitHub.
# Put this file and upload-all.bat in the AC-FTA folder, then double-click upload-all.bat.
# No token is stored here: the first push opens a GitHub sign-in window (Git Credential Manager).

$ErrorActionPreference = 'Stop'
Set-Location -LiteralPath $PSScriptRoot

# Modules that must NOT go into the core repository (they live in their own repo).
$SkipModules = @('mod-playerbots', 'mod-playerbots-fta')
$MaxFileMB = 95    # GitHub refuses files over 100 MB

function Fail($msg) { Write-Host "`nERROR: $msg" -ForegroundColor Red; exit 1 }

if (-not (Get-Command git -ErrorAction SilentlyContinue)) {
    Fail 'Git is not installed. Get it from https://git-scm.com/download/win and run this again.'
}
if (-not (Test-Path -LiteralPath '.git')) { Fail 'Put this file in the AC-FTA folder (the one with .git, src and modules).' }
if (-not (Test-Path -LiteralPath 'modules')) { Fail 'No modules folder here: this is not the core folder.' }

git config core.longpaths true

$backup = Join-Path (Split-Path $PSScriptRoot -Parent) 'AC-FTA-module-git-backup'
$gitignore = Get-Content -LiteralPath '.gitignore' -Raw
$added = @()

foreach ($dir in Get-ChildItem -LiteralPath 'modules' -Directory) {
    $name = $dir.Name
    if ($SkipModules -contains $name) { Write-Host "Skipping $name (kept in its own repository)"; continue }

    # A module cloned with git has its own .git: the core repo would store an empty link instead of its files.
    # Move that .git out of the way (kept in a backup folder, not deleted).
    $nestedGit = Join-Path $dir.FullName '.git'
    if (Test-Path -LiteralPath $nestedGit) {
        New-Item -ItemType Directory -Force -Path $backup | Out-Null
        $dest = Join-Path $backup "$name.git"
        if (Test-Path -LiteralPath $dest) { Fail "$dest already exists. Move it away and run again." }
        Move-Item -LiteralPath $nestedGit -Destination $dest
        Write-Host "  $name had its own .git: moved to $dest"
    }
    # If an earlier attempt stored the module as an empty link, drop that link.
    $link = git ls-files -s -- "modules/$name" | Where-Object { $_ -match '^160000 ' }
    if ($link) { git rm --cached -q -- "modules/$name" }

    # Stop .gitignore from hiding this module.
    $rule = "!/modules/$name/"
    if ($gitignore -notmatch [regex]::Escape($rule)) {
        Add-Content -LiteralPath '.gitignore' -Value "$rule`n!/modules/$name/**"
        $gitignore += "`n$rule"
        Write-Host "  $name added to .gitignore exceptions"
    }
    $added += "modules/$name"
}

# Custom scripts and NPCbots custom SQL are also hidden by .gitignore.
foreach ($p in @('src/server/scripts/Custom', 'data/sql/custom')) {
    if (Test-Path -LiteralPath $p) { $added += $p }
}

# Refuse files GitHub would reject.
$big = foreach ($p in $added) {
    Get-ChildItem -LiteralPath $p -Recurse -File -Force -ErrorAction SilentlyContinue |
        Where-Object { $_.Length -gt $MaxFileMB * 1MB }
}
if ($big) {
    Write-Host "`nThese files are too big for GitHub (over $MaxFileMB MB). Move them out of the folder and run again:" -ForegroundColor Yellow
    $big | ForEach-Object { Write-Host ("  {0}  ({1:N0} MB)" -f $_.FullName, ($_.Length / 1MB)) }
    exit 1
}

Write-Host "`nAdding files..."
git add -A
foreach ($p in $added) { git add -f -- $p }

git diff --cached --quiet
if ($LASTEXITCODE -eq 0) {
    Write-Host 'Nothing new to commit.'
} else {
    git commit -q -m 'Add all modules and custom files'
    if ($LASTEXITCODE -ne 0) { Fail 'Commit failed (see the message above).' }
    Write-Host 'Committed.'
}

Write-Host "`nUploading to GitHub (a sign-in window may open the first time)..."
git push -u origin HEAD
if ($LASTEXITCODE -ne 0) { Fail 'Upload failed. Copy the message above and send it to Claude.' }

Write-Host "`nDone. Modules now in the repository:" -ForegroundColor Green
git ls-files modules | ForEach-Object { ($_ -split '/')[1] } | Sort-Object -Unique |
    Where-Object { $_ -notmatch '\.' } | ForEach-Object { "  $_" }

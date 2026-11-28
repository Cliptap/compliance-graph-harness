# Build a downloadable product zip for GitHub Releases (no git history, no junk).
# Usage: .\scripts\build_release_zip.ps1 [-OutDir dist]

param(
    [string]$OutDir = "dist",
    [string]$Name = "compliance-graph-harness-0.2.0-exposium"
)

$ErrorActionPreference = "Stop"
$Root = Split-Path -Parent (Split-Path -Parent $MyInvocation.MyCommand.Path)
Set-Location $Root

$stage = Join-Path (Join-Path $Root $OutDir) $Name
if (Test-Path $stage) { Remove-Item -Recurse -Force $stage }
New-Item -ItemType Directory -Force -Path $stage | Out-Null

$include = @(
    "src/harness",
    ".harness/packs",
    ".harness/evidence.example.json",
    ".harness/schema.sql",
    "harness",
    ".agents",
    "tests/harness",
    "scripts/build_release_zip.ps1",
    "scripts/e2e_product_smoke.ps1",
    ".github",
    "AGENTS.md",
    "CHANGELOG.md",
    "CONTRIBUTING.md",
    "LICENSE",
    "README.md",
    "SECURITY.md",
    "install.ps1",
    "install.sh",
    "harness.ps1",
    "pyproject.toml",
    "pytest.ini",
    "requirements-dev.txt",
    ".env.example",
    ".gitignore",
    "vibecoding.json"
)

foreach ($item in $include) {
    $src = Join-Path $Root $item
    if (-not (Test-Path $src)) {
        Write-Host "skip missing: $item" -ForegroundColor Yellow
        continue
    }
    $dest = Join-Path $stage $item
    $destParent = Split-Path -Parent $dest
    if (-not (Test-Path $destParent)) {
        New-Item -ItemType Directory -Force -Path $destParent | Out-Null
    }
    if (Test-Path $src -PathType Container) {
        Copy-Item -Recurse -Force $src $dest
    } else {
        Copy-Item -Force $src $dest
    }
}

# Drop local caches from the staged tree
Get-ChildItem $stage -Recurse -Directory -Filter "__pycache__" -ErrorAction SilentlyContinue |
    Remove-Item -Recurse -Force -ErrorAction SilentlyContinue
Get-ChildItem $stage -Recurse -File -Filter "*.pyc" -ErrorAction SilentlyContinue |
    Remove-Item -Force -ErrorAction SilentlyContinue

$zip = Join-Path (Join-Path $Root $OutDir) ($Name + ".zip")
if (Test-Path $zip) { Remove-Item -Force $zip }
Compress-Archive -Path $stage -DestinationPath $zip -Force

$sizeMb = [math]::Round((Get-Item $zip).Length / 1MB, 2)
Write-Host "Built $zip ($sizeMb MB)" -ForegroundColor Green
Write-Host $zip

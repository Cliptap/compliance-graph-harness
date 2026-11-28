# Compliance Graph Harness Installer - Multi-IDE
# Version: 2.2.0
# Supports: OpenCode, Claude Code, Cursor, Antigravity
# Usage: .\install.ps1 [-Ide 3] [-ProjectType web_app] [-Governance alto]

param(
    [string]$Ide = "",
    [string]$ProjectType = "",
    [string]$Governance = ""
)

$ErrorActionPreference = "Stop"

Write-Host ""
Write-Host "  ==================================================" -ForegroundColor Cyan
Write-Host "       Compliance Graph Harness - Multi-IDE" -ForegroundColor Cyan
Write-Host "  ==================================================" -ForegroundColor Cyan
Write-Host ""

$ScriptDir = Split-Path -Parent $MyInvocation.MyCommand.Path
if (-not $ScriptDir) { $ScriptDir = (Get-Location).Path }
$ProjectDir = Split-Path -Parent $ScriptDir

function Copy-DirContents {
    param($Source, $Dest)
    if (-not (Test-Path $Source)) { return }
    if (-not (Test-Path $Dest)) {
        New-Item -ItemType Directory -Force -Path $Dest | Out-Null
    }
    Get-ChildItem -Path $Source -File | ForEach-Object {
        Copy-Item $_.FullName -Destination $Dest -Force
        Write-Host ("    + " + $_.Name) -ForegroundColor Gray
    }
}

Write-Host "[1/5] Selecting IDE..." -ForegroundColor Yellow

if ($Ide -eq "") {
    Write-Host ""
    Write-Host "  Which IDE / AI harness do you use?" -ForegroundColor White
    Write-Host "  1. OpenCode      - AGENTS.md + opencode.json" -ForegroundColor Gray
    Write-Host "  2. Claude Code   - CLAUDE.md + ~/.claude/" -ForegroundColor Gray
    Write-Host "  3. Cursor        - .cursor/rules/" -ForegroundColor Gray
    Write-Host "  4. Antigravity   - AGENTS.md + .agents/skills/" -ForegroundColor Gray
    Write-Host ""
    $choice = (Read-Host "  Option (1-4)").Trim()
} else {
    $choice = $Ide.Trim()
}

$skillMap = @{
    "prd-generation" = "01_prd.md"
    "architecture-design" = "02_architecture.md"
    "data-modeling" = "03_data_modeling.md"
    "api-design" = "04_api_design.md"
    "backend-implementation" = "05_backend_implementation.md"
    "frontend-implementation" = "06_frontend_implementation.md"
    "auth-security" = "07_auth_security.md"
    "testing-strategy" = "08_testing_strategy.md"
    "ci-cd-pipeline" = "09_ci_cd.md"
    "deployment" = "10_deployment.md"
    "observability" = "11_observability.md"
    "documentation" = "12_documentation.md"
}

$ptSkills = @{
    web_app = "web_app.md"
    api = "api.md"
    data_pipeline = "data_pipeline.md"
}

$IdeName = "OpenCode"
$IdeId = "opencode"
$ConfigBase = Join-Path $ProjectDir ".opencode"
$SkillsDir = Join-Path $ConfigBase "skills"
$AgentsDir = Join-Path $ConfigBase "agents"
$RulesDir = Join-Path $ConfigBase "rules\vibecoding"

if ($choice -eq "2" -or $choice -eq "claude" -or $choice -eq "claude_code") {
    $IdeName = "Claude Code"
    $IdeId = "claude_code"
    $ConfigBase = Join-Path $env:USERPROFILE ".claude"
    $SkillsDir = Join-Path $ConfigBase "skills\vibecoding"
    $AgentsDir = Join-Path $ConfigBase "agents\vibecoding"
    $RulesDir = Join-Path $ConfigBase "rules\vibecoding"
} elseif ($choice -eq "3" -or $choice -eq "cursor") {
    $IdeName = "Cursor"
    $IdeId = "cursor"
    $ConfigBase = Join-Path $ProjectDir ".cursor"
    $SkillsDir = Join-Path $ConfigBase "skills\vibecoding"
    $AgentsDir = Join-Path $ConfigBase "agents\vibecoding"
    $RulesDir = Join-Path $ConfigBase "rules\vibecoding"
} elseif ($choice -eq "4" -or $choice -eq "antigravity") {
    $IdeName = "Antigravity"
    $IdeId = "antigravity"
    $ConfigBase = Join-Path $ProjectDir ".agents"
    $SkillsDir = Join-Path $ConfigBase "skills"
    $AgentsDir = Join-Path $ConfigBase "agents"
    $RulesDir = Join-Path $ConfigBase "rules"
} elseif ($choice -eq "1" -or $choice -eq "opencode") {
    $IdeName = "OpenCode"
    $IdeId = "opencode"
    $ConfigBase = Join-Path $ProjectDir ".opencode"
    $SkillsDir = Join-Path $ConfigBase "skills"
    $AgentsDir = Join-Path $ConfigBase "agents"
    $RulesDir = Join-Path $ConfigBase "rules\vibecoding"
}

Write-Host ("  IDE: " + $IdeName) -ForegroundColor Green
Write-Host ""

Write-Host "[2/5] Project type..." -ForegroundColor Yellow
if ($ProjectType -eq "") {
    Write-Host "  1. web-app"
    Write-Host "  2. api"
    Write-Host "  3. data-pipeline"
    Write-Host "  4. cli-tool"
    Write-Host "  5. mobile"
    Write-Host ""
    $pt = (Read-Host "  Option (1-5)").Trim()
    if ($pt -eq "2") { $ProjectType = "api" }
    elseif ($pt -eq "3") { $ProjectType = "data_pipeline" }
    elseif ($pt -eq "4") { $ProjectType = "cli_tool" }
    elseif ($pt -eq "5") { $ProjectType = "mobile" }
    else { $ProjectType = "web_app" }
}
Write-Host ("  " + $ProjectType) -ForegroundColor Green
Write-Host ""

Write-Host "[3/5] Governance..." -ForegroundColor Yellow
if ($Governance -eq "") {
    Write-Host "  1. bajo"
    Write-Host "  2. medio"
    Write-Host "  3. alto"
    Write-Host ""
    $gv = (Read-Host "  Option (1-3)").Trim()
    if ($gv -eq "2") { $Governance = "medio" }
    elseif ($gv -eq "3") { $Governance = "alto" }
    else { $Governance = "bajo" }
}
Write-Host ("  " + $Governance) -ForegroundColor Green
Write-Host ""

Write-Host ("[4/5] Installing native harness for " + $IdeName + "...") -ForegroundColor Yellow

Write-Host "  [*] Always-on rules" -ForegroundColor Gray
$alwaysOnTemplate = Join-Path $ScriptDir "templates\always_on_rules.md"
if (-not (Test-Path $alwaysOnTemplate)) {
    throw ("Missing always-on template: " + $alwaysOnTemplate)
}
$rulesContent = Get-Content -Path $alwaysOnTemplate -Raw -Encoding UTF8

if ($IdeId -eq "opencode") {
    Set-Content -Path (Join-Path $ProjectDir "AGENTS.md") -Value $rulesContent -Encoding UTF8
    Write-Host "    + AGENTS.md" -ForegroundColor Green
    $ocConfig = [ordered]@{
        schema = "https://opencode.ai/config.json"
        instructions = @(
            ".opencode/rules/vibecoding/01_ask_dont_assume.md"
            ".opencode/rules/vibecoding/02_mvp_scope.md"
            ".opencode/rules/vibecoding/03_no_hallucinations.md"
            ".opencode/rules/vibecoding/04_best_practices.md"
        )
    }
    $ocConfig | ConvertTo-Json -Depth 3 | Set-Content -Path (Join-Path $ProjectDir "opencode.json") -Encoding UTF8
    Write-Host "    + opencode.json" -ForegroundColor Green
} elseif ($IdeId -eq "claude_code") {
    $claudePath = Join-Path $ProjectDir "CLAUDE.md"
    Set-Content -Path $claudePath -Value $rulesContent -Encoding UTF8
    Write-Host "    + CLAUDE.md" -ForegroundColor Green
    $globalClaude = Join-Path $env:USERPROFILE ".claude"
    if (-not (Test-Path $globalClaude)) {
        New-Item -ItemType Directory -Force -Path $globalClaude | Out-Null
    }
    Copy-Item $claudePath (Join-Path $globalClaude "CLAUDE.md") -Force
} elseif ($IdeId -eq "cursor") {
    $cursorRules = Join-Path $ConfigBase "rules"
    if (-not (Test-Path $cursorRules)) {
        New-Item -ItemType Directory -Force -Path $cursorRules | Out-Null
    }
    Set-Content -Path (Join-Path $cursorRules "vibecoding.md") -Value $rulesContent -Encoding UTF8
    Write-Host "    + .cursor/rules/vibecoding.md" -ForegroundColor Green
} elseif ($IdeId -eq "antigravity") {
    Set-Content -Path (Join-Path $ProjectDir "AGENTS.md") -Value $rulesContent -Encoding UTF8
    Write-Host "    + AGENTS.md" -ForegroundColor Green
}

Write-Host "  [*] Detailed rules" -ForegroundColor Gray
if ($RulesDir) {
    Copy-DirContents -Source (Join-Path $ScriptDir "rules\common") -Dest $RulesDir
    $srcStacks = Join-Path $ScriptDir "rules\stacks"
    if (Test-Path $srcStacks) {
        Copy-DirContents -Source $srcStacks -Dest (Join-Path $RulesDir "stacks")
    }
}

Write-Host "  [*] Skills" -ForegroundColor Gray
if ($SkillsDir) {
    foreach ($name in $skillMap.Keys) {
        $src = Join-Path $ScriptDir ("skills\" + $skillMap[$name])
        if (Test-Path $src) {
            $skillDir = Join-Path $SkillsDir $name
            New-Item -ItemType Directory -Force -Path $skillDir | Out-Null
            Copy-Item $src (Join-Path $skillDir "SKILL.md") -Force
            Write-Host ("    + skills/" + $name + "/SKILL.md") -ForegroundColor Gray
        }
    }
    if ($ptSkills.ContainsKey($ProjectType)) {
        $ptSrc = Join-Path $ScriptDir ("skills\project_types\" + $ptSkills[$ProjectType])
        if (Test-Path $ptSrc) {
            $ptSkillDir = Join-Path $SkillsDir $ProjectType
            New-Item -ItemType Directory -Force -Path $ptSkillDir | Out-Null
            Copy-Item $ptSrc (Join-Path $ptSkillDir "SKILL.md") -Force
            Write-Host ("    + skills/" + $ProjectType + "/SKILL.md") -ForegroundColor Gray
        }
    }
}

Write-Host "  [*] Agents" -ForegroundColor Gray
if ($AgentsDir) {
    $srcAgents = Join-Path $ScriptDir "agents"
    if (Test-Path $srcAgents) {
        Copy-DirContents -Source $srcAgents -Dest $AgentsDir
    }
}

Write-Host "  [*] Hooks" -ForegroundColor Gray
if ($ConfigBase) {
    $hooksDir = Join-Path $ConfigBase "hooks"
    New-Item -ItemType Directory -Force -Path $hooksDir | Out-Null
    $hooksJson = Join-Path $ScriptDir "hooks\hooks.json"
    if (Test-Path $hooksJson) {
        Copy-Item $hooksJson -Destination $hooksDir -Force
    }
    Copy-DirContents -Source (Join-Path $ScriptDir "hooks\scripts") -Dest (Join-Path $hooksDir "scripts")
    Write-Host "    + hooks/" -ForegroundColor Gray
}

Write-Host ""
Write-Host "[5/5] Creating vibecoding.json..." -ForegroundColor Yellow
$now = Get-Date -Format "yyyy-MM-dd"
$config = @{
    version = "2.2.0"
    ide = $IdeId
    project = @{ type = $ProjectType; governance = $Governance; created_at = $now }
    skills = @{ count = $skillMap.Count; names = [string[]]($skillMap.Keys) }
}
$config | ConvertTo-Json -Depth 4 | Set-Content -Path (Join-Path $ProjectDir "vibecoding.json") -Encoding UTF8
Write-Host "  + vibecoding.json" -ForegroundColor Green
Write-Host ""

Write-Host "==================================================" -ForegroundColor Cyan
Write-Host ("  INSTALL COMPLETE - " + $IdeName) -ForegroundColor Green
Write-Host "==================================================" -ForegroundColor Cyan
Write-Host ""
Write-Host ("  IDE:        " + $IdeName) -ForegroundColor White
Write-Host ("  Project:    " + $ProjectType + "   Governance: " + $Governance) -ForegroundColor White
Write-Host ""
Write-Host "  Useful commands:" -ForegroundColor Yellow
Write-Host "  .\harness.ps1 status" -ForegroundColor Gray
Write-Host "  .\harness.ps1 disable" -ForegroundColor Gray
Write-Host "  .\harness.ps1 enable" -ForegroundColor Gray
Write-Host "  .\harness\uninstall.ps1" -ForegroundColor Gray
Write-Host ""
Write-Host ("  Open " + $IdeName + ". Rules load automatically.") -ForegroundColor Cyan
Write-Host ""
exit 0

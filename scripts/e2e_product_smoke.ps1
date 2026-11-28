# End-to-end product smoke for the ExpoSmart minimal release.
# Simulates a new user: fresh copy -> install -> doctor -> gate -> antecedentes
# -> evidence -> multi-IDE installs -> pytest.
#
# Usage:
#   .\scripts\e2e_product_smoke.ps1
#   .\scripts\e2e_product_smoke.ps1 -SourceRoot "C:\path\to\checkout"

param(
    [string]$SourceRoot = ""
)

$ErrorActionPreference = "Continue"
$failed = New-Object System.Collections.Generic.List[string]
$passed = New-Object System.Collections.Generic.List[string]

function Write-Utf8NoBom($Path, $Content) {
    $utf8 = New-Object System.Text.UTF8Encoding $false
    [System.IO.File]::WriteAllText($Path, $Content, $utf8)
}

function Ok($name) {
    $script:passed.Add($name) | Out-Null
    Write-Host "[PASS] $name" -ForegroundColor Green
}
function Fail($name, $detail) {
    $script:failed.Add("$name :: $detail") | Out-Null
    Write-Host "[FAIL] $name :: $detail" -ForegroundColor Red
}
function Assert-True($cond, $name, $detail) {
    if ($cond) { Ok $name } else { Fail $name $detail }
}

if (-not $SourceRoot) {
    $SourceRoot = Split-Path -Parent (Split-Path -Parent $MyInvocation.MyCommand.Path)
}
$SourceRoot = (Resolve-Path $SourceRoot).Path
Write-Host "Source: $SourceRoot" -ForegroundColor Cyan

$work = Join-Path $env:TEMP ("cgh-e2e-" + [guid]::NewGuid().ToString("N").Substring(0, 8))
New-Item -ItemType Directory -Force -Path $work | Out-Null
Write-Host "Workdir: $work" -ForegroundColor Cyan

# 1) Fresh product tree (same includes as the release zip)
$include = @(
    "src/harness",
    ".harness/packs",
    ".harness/evidence.example.json",
    ".harness/schema.sql",
    "harness",
    ".agents",
    "tests/harness",
    "AGENTS.md",
    "CHANGELOG.md",
    "CONTRIBUTING.md",
    "LICENSE",
    "README.md",
    "SECURITY.md",
    "RELEASE_NOTES.md",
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
    $src = Join-Path $SourceRoot $item
    if (-not (Test-Path $src)) { continue }
    $dest = Join-Path $work $item
    $parent = Split-Path -Parent $dest
    if (-not (Test-Path $parent)) { New-Item -ItemType Directory -Force -Path $parent | Out-Null }
    if (Test-Path $src -PathType Container) {
        Copy-Item -Recurse -Force $src $dest
    } else {
        Copy-Item -Force $src $dest
    }
}
Get-ChildItem $work -Recurse -Directory -Filter "__pycache__" -ErrorAction SilentlyContinue |
    Remove-Item -Recurse -Force -ErrorAction SilentlyContinue

Push-Location $work
try {
    # 2) Python install
    Write-Host "`n== Python install ==" -ForegroundColor Cyan
    & .\install.ps1
    if ($LASTEXITCODE -ne 0) { Fail "install.ps1" "exit $LASTEXITCODE" } else { Ok "install.ps1" }

    $Py = Join-Path $work ".venv\Scripts\python.exe"
    Assert-True (Test-Path $Py) "venv python" $Py

    # 3) Console scripts via venv
    Write-Host "`n== Console scripts ==" -ForegroundColor Cyan
    $Scripts = Join-Path $work ".venv\Scripts"
    foreach ($cmd in @("harness-doctor.exe", "compliance-check.exe", "harness-antecedentes.exe", "harness-evidence.exe")) {
        Assert-True (Test-Path (Join-Path $Scripts $cmd)) "console $cmd" "missing in .venv\Scripts"
    }

    & "$Scripts\harness-doctor.exe"
    if ($LASTEXITCODE -ne 0) { Fail "harness-doctor" "exit $LASTEXITCODE" } else { Ok "harness-doctor" }

    # 4) Gate: clean file vs leaking file
    Write-Host "`n== Compliance gate ==" -ForegroundColor Cyan
    & $Py -m src.harness.precommit --files src/harness/doctor.py
    if ($LASTEXITCODE -ne 0) { Fail "gate clean doctor.py" "exit $LASTEXITCODE" } else { Ok "gate clean doctor.py" }

    $leak = Join-Path $work "scratch_leak.py"
    Write-Utf8NoBom $leak "def f(customer):`n    logger.info('rut=%s', customer['rut'])`n"
    & $Py -m src.harness.precommit --files scratch_leak.py 2>$null
    if ($LASTEXITCODE -eq 1) { Ok "gate blocks PII leak" } else { Fail "gate blocks PII leak" "expected exit 1, got $LASTEXITCODE" }

    # 5) Pre-commit hook install + quoted python path
    Write-Host "`n== Pre-commit hook ==" -ForegroundColor Cyan
    if (-not (Test-Path (Join-Path $work ".git"))) {
        git init | Out-Null
        git config user.email "e2e@example.com"
        git config user.name "E2E"
    }
    & $Py -m src.harness.precommit --install --force --root $work
    $hook = Join-Path $work ".git\hooks\pre-commit"
    Assert-True (Test-Path $hook) "hook installed" $hook
    $hookText = Get-Content $hook -Raw
    Assert-True ($hookText -match 'PY=\"\$\{HARNESS_PYTHON') "hook quotes HARNESS_PYTHON" "body missing quoted PY"

    New-Item -ItemType Directory -Force -Path (Join-Path $work "src\demo") | Out-Null
    $staged = Join-Path $work "src\demo\leak.py"
    Write-Utf8NoBom $staged "def f(customer):`n    logger.info('rut=%s', customer['rut'])`n"
    git -C $work add src/demo/leak.py | Out-Null
    $env:PYTHONPATH = $work
    $env:HARNESS_PYTHON = $Py
    $commit = & git -C $work commit -m "should-block" 2>&1 | Out-String
    $commitCode = $LASTEXITCODE
    if ($commitCode -ne 0 -and ($commit -match "CORE-CHECK-002|privacy|blocked|VIOLATION|rut|Commit blocked")) {
        Ok "hook blocks real commit"
    } else {
        Fail "hook blocks real commit" "exit=$commitCode output=$commit"
    }

    # 6) Antecedentes
    Write-Host "`n== Antecedentes ==" -ForegroundColor Cyan
    $regOut = cmd /c "`"$Scripts\harness-antecedentes.exe`" register --root `"$work`" --scan src 2>&1"
    $regCode = $LASTEXITCODE
    if ($regCode -eq 0) { Ok "antecedentes register" } else { Fail "antecedentes register" "exit=$regCode $regOut" }

    $subjOut = cmd /c "`"$Scripts\harness-antecedentes.exe`" subject --root `"$work`" --scan src --field email 2>&1"
    $subjCode = $LASTEXITCODE
    if ($subjCode -eq 0) { Ok "antecedentes subject" } else { Fail "antecedentes subject" "exit=$subjCode $subjOut" }

    $incOut = cmd /c "`"$Scripts\harness-antecedentes.exe`" incident --list 2>&1"
    $incCode = $LASTEXITCODE
    if ($incCode -eq 0) { Ok "antecedentes incident --list" } else { Fail "antecedentes incident --list" "exit=$incCode $incOut" }

    # Also exercise incident add roundtrip
    $addOut = cmd /c "`"$Scripts\harness-antecedentes.exe`" incident --add `"e2e probe`" --scope email --severity LOW 2>&1"
    $addCode = $LASTEXITCODE
    if ($addCode -eq 0) { Ok "antecedentes incident --add" } else { Fail "antecedentes incident --add" "exit=$addCode $addOut" }

    # 7) Evidence gate (documentary controls)
    Write-Host "`n== Evidence ==" -ForegroundColor Cyan
    $ev = cmd /c "`"$Scripts\harness-evidence.exe`" --root `"$work`" 2>&1"
    $evCode = $LASTEXITCODE
    # Missing evidence should block (exit 1) OR report gaps; either proves the command works.
    if ($evCode -eq 1 -or ("$ev" -match "evidence|gap|missing|blocked|artifact")) {
        Ok "harness-evidence runs"
    } else {
        Fail "harness-evidence runs" "exit=$evCode output=$ev"
    }

    # 8) Multi-IDE installs into isolated project copies
    Write-Host "`n== Multi-IDE installs ==" -ForegroundColor Cyan
    $ides = @(
        @{ Ide = "1"; Name = "opencode"; Checks = @("AGENTS.md", "opencode.json", ".opencode\skills", ".opencode\agents", ".opencode\hooks") },
        @{ Ide = "3"; Name = "cursor"; Checks = @(".cursor\rules\vibecoding.md", ".cursor\skills\vibecoding", ".cursor\agents\vibecoding", ".cursor\hooks") },
        @{ Ide = "4"; Name = "antigravity"; Checks = @("AGENTS.md", ".agents\skills", ".agents\agents", ".agents\hooks") }
    )
    # Claude Code writes to USERPROFILE\.claude - use a fake HOME sandbox via env if possible.
    # On Windows the installer uses $env:USERPROFILE. We verify opencode/cursor/antigravity fully
    # and Claude Code into a redirected profile if we can isolate; otherwise mark as sandbox-limited.
    foreach ($ide in $ides) {
        $ideRoot = Join-Path $work ("ide-" + $ide.Name)
        New-Item -ItemType Directory -Force -Path $ideRoot | Out-Null
        Copy-Item -Recurse (Join-Path $work "harness") (Join-Path $ideRoot "harness")
        Push-Location $ideRoot
        try {
            & (Join-Path $ideRoot "harness\install.ps1") -Ide $ide.Ide -ProjectType web_app -Governance alto | Out-Null
            # Judge success by artifacts (PowerShell can leave stale LASTEXITCODE from prior native cmds).
            $missing = @()
            foreach ($c in $ide.Checks) {
                if (-not (Test-Path (Join-Path $ideRoot $c))) { $missing += $c }
            }
            if (-not (Test-Path (Join-Path $ideRoot "vibecoding.json"))) { $missing += "vibecoding.json" }
            if ($missing.Count -eq 0) {
                Ok ("ide " + $ide.Name + " install")
            } else {
                Fail ("ide " + $ide.Name + " install") ("missing: " + ($missing -join ", "))
            }
            foreach ($c in $ide.Checks) {
                Assert-True (Test-Path (Join-Path $ideRoot $c)) ("ide " + $ide.Name + " artifact " + $c) "missing"
            }
            Assert-True (Test-Path (Join-Path $ideRoot "vibecoding.json")) ("ide " + $ide.Name + " vibecoding.json") "missing"
            $skillsGlob = switch ($ide.Name) {
                "cursor" { Join-Path $ideRoot ".cursor\skills\vibecoding\*\SKILL.md" }
                "opencode" { Join-Path $ideRoot ".opencode\skills\*\SKILL.md" }
                "antigravity" { Join-Path $ideRoot ".agents\skills\*\SKILL.md" }
            }
            $skillCount = @(Get-ChildItem $skillsGlob -ErrorAction SilentlyContinue).Count
            Assert-True ($skillCount -ge 12) ("ide " + $ide.Name + " skill count>=12") ("got $skillCount")
        } finally {
            Pop-Location
        }
    }

    # Claude Code: install with a temporary USERPROFILE
    $claudeHome = Join-Path $work "fake-home"
    New-Item -ItemType Directory -Force -Path $claudeHome | Out-Null
    $claudeProj = Join-Path $work "ide-claude"
    New-Item -ItemType Directory -Force -Path $claudeProj | Out-Null
    Copy-Item -Recurse (Join-Path $work "harness") (Join-Path $claudeProj "harness")
    $oldProfile = $env:USERPROFILE
    $env:USERPROFILE = $claudeHome
    Push-Location $claudeProj
    try {
        & (Join-Path $claudeProj "harness\install.ps1") -Ide 2 -ProjectType api -Governance medio | Out-Null
        $claudeOk = (Test-Path (Join-Path $claudeProj "CLAUDE.md")) -and
                    (Test-Path (Join-Path $claudeHome ".claude\CLAUDE.md")) -and
                    (Test-Path (Join-Path $claudeHome ".claude\skills\vibecoding")) -and
                    (Test-Path (Join-Path $claudeHome ".claude\agents\vibecoding"))
        if ($claudeOk) { Ok "ide claude install" } else { Fail "ide claude install" "missing Claude artifacts" }
        Assert-True (Test-Path (Join-Path $claudeProj "CLAUDE.md")) "ide claude CLAUDE.md project" "missing"
        Assert-True (Test-Path (Join-Path $claudeHome ".claude\CLAUDE.md")) "ide claude CLAUDE.md global" "missing"
        Assert-True (Test-Path (Join-Path $claudeHome ".claude\skills\vibecoding")) "ide claude skills" "missing"
        Assert-True (Test-Path (Join-Path $claudeHome ".claude\agents\vibecoding")) "ide claude agents" "missing"
    } finally {
        Pop-Location
        $env:USERPROFILE = $oldProfile
    }

    # 9) Pytest product suite
    Write-Host "`n== Pytest ==" -ForegroundColor Cyan
    & $Py -m pytest tests/harness -q --tb=line
    if ($LASTEXITCODE -eq 0) { Ok "pytest tests/harness" } else { Fail "pytest tests/harness" "exit $LASTEXITCODE" }

} finally {
    Pop-Location
}

Write-Host "`n==============================" -ForegroundColor Cyan
Write-Host ("PASSED: " + $passed.Count) -ForegroundColor Green
Write-Host ("FAILED: " + $failed.Count) -ForegroundColor $(if ($failed.Count -gt 0) { "Red" } else { "Green" })
if ($failed.Count -gt 0) {
    $failed | ForEach-Object { Write-Host ("  - " + $_) -ForegroundColor Red }
}
Write-Host ("Workdir kept at: " + $work) -ForegroundColor Yellow

# Machine-readable summary for the agent
$summary = [ordered]@{
    source = $SourceRoot
    workdir = $work
    passed = @($passed)
    failed = @($failed)
    pass_count = $passed.Count
    fail_count = $failed.Count
}
$summaryPath = Join-Path $work "e2e-summary.json"
$summary | ConvertTo-Json -Depth 4 | Set-Content -Path $summaryPath -Encoding UTF8
Write-Host ("Summary: " + $summaryPath)

if ($failed.Count -gt 0) { exit 1 } else { exit 0 }

# v0.2.0-exposium

Product slice of Compliance Graph Harness for ExpoSmart.

## Who this is for

A developer who wants the harness value in minutes: multi-IDE rules/skills, a
Ley 21.719 compliance gate, and an evidence register — without cloning the
research monorepo.

## Install

```bash
git clone -b release/exposium-minimal --single-branch \
  https://github.com/Cliptap/compliance-graph-harness.git
cd compliance-graph-harness
```

Windows: `.\install.ps1`  
Linux/macOS: `./install.sh`

Then wire your IDE:

```powershell
.\harness\install.ps1 -Ide 3 -ProjectType web_app -Governance alto
```

```bash
HARNESS_IDE=cursor PROJECT_TYPE=web_app GOVERNANCE=alto ./harness/install.sh
```

IDEs: `1` OpenCode · `2` Claude Code · `3` Cursor · `4` Antigravity

## Verify

```text
harness-doctor
compliance-check --files src/harness/doctor.py
python -m pytest tests/harness -q
.\scripts\e2e_product_smoke.ps1   # full product E2E (fresh copy, 4 IDEs, gate, antecedentes)
```

E2E observed on the release branch (Windows): **45/45 PASS**, including install,
doctor, console scripts, gate block, pre-commit hook, antecedentes register/subject/incident,
evidence gate, OpenCode/Cursor/Antigravity/Claude installs, and 417 pytest cases.

## What changed vs main

- Removed clinical demo, Docker, experiments, QA corpora, eval benches, research docs.
- Kept gate + catalog + antecedentes + multi-IDE installer + product tests.
- Fixed Windows PowerShell installer (LF here-string breakage).
- Quoted `HARNESS_PYTHON` in the pre-commit hook for paths with spaces.

## Disclaimer

Not legal advice. A clean gate is not a compliance certificate.

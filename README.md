# Compliance Graph Harness

Product build for ExpoSmart: a **deterministic harness** for AI-assisted development under
Chile's **Ley 21.719**. Install once, get always-on rules in your IDE, a static compliance gate,
and an evidence register.

> **Not legal advice.** A clean gate does not certify compliance. Documentary and contractual
> controls still need human ownership.

## Why this exists

AI coding agents invent stack choices, skip privacy checks, and ship PII into logs. This harness
forces the agent to **ask instead of assume**, blocks common privacy defects at commit time, and
keeps a draft RoPA / subject package from the code itself.

## What you get

| Piece | Command / path | Value |
|---|---|---|
| Multi-IDE rules & skills | `harness/install.ps1` / `harness/install.sh` | OpenCode, Claude Code, Cursor, Antigravity |
| 37-control catalog | `.harness/packs/` | Ley 21.719 ↔ ISO ↔ CWE mapping |
| Compliance gate | `compliance-check` | Blocks raw PII logs, credential leaks, exposure sinks |
| Evidence register | `harness-antecedentes` | RoPA draft, subject package, incidents |
| Doctor | `harness-doctor` | Verifies Python, packs, and a gate smoke test |

**Not included in this release:** research experiments, QA corpora, the clinical demo app, or
course reports. Those stay on `main` for the research track.

## Requirements

- Python **3.12+**
- Git
- One of: **OpenCode**, **Claude Code**, **Cursor**, or **Antigravity** (for IDE rules)

No Docker. No Node. One dependency at runtime: `pydantic`.

## Install (about one minute)

### Clone this product branch

```bash
git clone -b release/exposium-minimal --single-branch \
  https://github.com/Cliptap/compliance-graph-harness.git
cd compliance-graph-harness
```

Or download the GitHub Release zip for tag `v0.2.0-exposium` (same tree, no git history).

### Windows

```powershell
.\install.ps1
```

### Linux / macOS

```bash
chmod +x install.sh harness/install.sh
./install.sh
```

This creates `.venv`, installs the package editable, and runs `harness-doctor`.

## Use in 3 steps

### 1. Wire your IDE (multi-IDE)

```powershell
# Interactive
.\harness\install.ps1

# Non-interactive examples
.\harness\install.ps1 -Ide 3 -ProjectType web_app -Governance alto   # Cursor
.\harness\install.ps1 -Ide 1 -ProjectType api -Governance medio      # OpenCode
.\harness\install.ps1 -Ide 2 -ProjectType web_app -Governance alto   # Claude Code
.\harness\install.ps1 -Ide 4 -ProjectType web_app -Governance alto   # Antigravity
```

```bash
# Non-interactive (Unix)
HARNESS_IDE=cursor PROJECT_TYPE=web_app GOVERNANCE=alto ./harness/install.sh
HARNESS_IDE=opencode PROJECT_TYPE=api GOVERNANCE=medio ./harness/install.sh
HARNESS_IDE=claude PROJECT_TYPE=web_app GOVERNANCE=alto ./harness/install.sh
HARNESS_IDE=antigravity PROJECT_TYPE=web_app GOVERNANCE=alto ./harness/install.sh
```

Open the project in your IDE and say: _"I want to start a new project"_. The PRD skill should
ask before generating anything.

### 2. Run the compliance gate

```powershell
compliance-check --files path\to\file.py
compliance-check --install   # optional git pre-commit hook
```

### 3. Draft evidence from the code

```powershell
harness-antecedentes register --root . --scan src
harness-antecedentes subject --root . --scan src --field email
```

## Layout

```text
src/harness/     Gate, catalog, evidence, graph, lineage
.harness/packs/  Normative catalog (37 controls)
harness/         Multi-IDE installer (rules, skills, agents, hooks)
.agents/         Antigravity projection of the product skills
tests/harness/   Product test suite
install.ps1/.sh  One-command Python setup
```

## Verify

```powershell
harness-doctor
python -m pytest tests/harness -q
```

## Research track

The full research repository (experiments, corpora, reports) lives on `main`. This branch is the
**product slice** for ExpoSmart attendees.

## License

MIT. See `LICENSE`.

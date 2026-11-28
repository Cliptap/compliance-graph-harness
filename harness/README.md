# Multi-IDE installer

Portable installer for Compliance Graph Harness rules, skills, agents, and hooks.

Supports: **OpenCode**, **Claude Code**, **Cursor**, **Antigravity**.

Zero runtime dependencies. Markdown + scripts only.

## Install into this repo

```powershell
.\harness\install.ps1 -Ide 3 -ProjectType web_app -Governance alto
```

```bash
HARNESS_IDE=cursor PROJECT_TYPE=web_app GOVERNANCE=alto ./harness/install.sh
```

## Install into any other project

Copy the `harness/` folder to the other project root, then run the installer from there
(or set `PROJECT_DIR` for the Unix script).

## IDE layout generated

| IDE | Always-on | Skills | Agents | Hooks |
|-----|-----------|--------|--------|-------|
| OpenCode | `AGENTS.md` + `opencode.json` | `.opencode/skills/` | `.opencode/agents/` | `.opencode/hooks/` |
| Claude Code | `CLAUDE.md` | `~/.claude/skills/vibecoding/` | `~/.claude/agents/vibecoding/` | `~/.claude/hooks/` |
| Cursor | `.cursor/rules/vibecoding.md` | `.cursor/skills/vibecoding/` | `.cursor/agents/vibecoding/` | `.cursor/hooks/` |
| Antigravity | `AGENTS.md` | `.agents/skills/` | `.agents/agents/` | `.agents/hooks/` |

## Enable / disable / status

```powershell
.\harness.ps1 status
.\harness.ps1 disable
.\harness.ps1 enable
```

## Uninstall

```powershell
.\harness\uninstall.ps1
```

## Source of truth

Edit files under `harness/` (rules, skills, agents, hooks, templates). The Antigravity
projection in `.agents/rules` and `AGENTS.md` is regenerated with:

```powershell
python -m harness.render
python -m harness.render --check
```

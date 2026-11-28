# Contributing

Thanks for improving the Compliance Graph Harness.

## Environment

```powershell
.\install.ps1
```

```bash
./install.sh
```

Then verify:

```powershell
harness-doctor
python -m pytest tests/harness -q
```

## Tests

- Before a PR: `python -m pytest tests/harness -q`.
- For a focused change: `python -m pytest tests/harness/test_<area>.py -q`.
- Behavior changes need a failing test first, then a green fix.
- Normative detector changes need a test tied to the control id.

## Style

- Python 3.12+, type hints on public APIs.
- Short functions, descriptive names, no magic numbers.
- No secrets or personal data in code, tests, issues, or commits.
- Detectors must be deterministic and explainable per control.

## Commits and pull requests

- Conventional commits (`feat:`, `fix:`, `docs:`, `test:`, `chore:`).
- No AI attribution / `Co-Authored-By`.
- One reviewable unit per PR: code and tests together.

## Branches

- `main` — research track (experiments, corpora, reports).
- `release/exposium-minimal` — product slice for ExpoSmart / new users.

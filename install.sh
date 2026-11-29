#!/usr/bin/env bash
# Compliance Graph Harness - one-command setup (Linux/macOS)
set -euo pipefail

ROOT="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
cd "$ROOT"

PYTHON="${PYTHON:-python3}"
if [ ! -d .venv ]; then
    echo "Creando .venv..."
    "$PYTHON" -m venv .venv
fi
PY=".venv/bin/python"

"$PY" -m pip install --upgrade pip
"$PY" -m pip install -e ".[dev]"

if [ ! -f .env ] && [ -f .env.example ]; then
    cp .env.example .env
    echo "Creado .env desde .env.example."
fi

if [ "${INSTALL_HOOK:-}" = "1" ]; then
    "$PY" -m src.harness.precommit --install --root "$ROOT"
fi

"$PY" -m src.harness.doctor

cat <<'EOF'

Listo. Proximos pasos:
  source .venv/bin/activate
  compliance-check --files src/harness/doctor.py
  harness-antecedentes register --root . --scan src
  HARNESS_IDE=cursor PROJECT_TYPE=web_app GOVERNANCE=alto ./harness/install.sh
  python -m pytest tests/harness -q
EOF

#!/usr/bin/env bash
set -euo pipefail
cd "$(dirname "$0")/.."
if compgen -G 'tests/test_*.py' >/dev/null || compgen -G 'test_*.py' >/dev/null; then
    python3 -m pytest -q
else
    echo 'no tests yet'
fi

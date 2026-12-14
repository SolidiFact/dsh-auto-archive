#!/usr/bin/env bash
set -euo pipefail
cd "$(dirname "$0")/.."
ran=no
if compgen -G 'tests/test_*.py' >/dev/null || compgen -G 'test_*.py' >/dev/null; then
    python3 -m pytest -q
    ran=yes
else
    mapfile -d '' -t suites < <(python3 -c 'import os
from pathlib import Path

skip = {".git", "node_modules", ".venv", "venv"}
suites = []
for root, dirs, _ in os.walk("."):
    path = Path(root)
    depth = len(path.parts)
    dirs[:] = [name for name in dirs if name not in skip and (depth < 2 or (depth == 2 and name == "tests"))]
    if depth >= 2 and path.name == "tests" and any(p.is_file() for p in path.glob("test_*.py")):
        suites.append(str(path))
for suite in sorted(suites):
    os.write(1, os.fsencode(suite) + b"\0")')
    wait "$!"  # Propagate discovery failures from the process substitution.
    for suite in "${suites[@]}"; do
        printf 'check: %s\n' "$suite"
        (cd "./${suite%/tests}" && PYTHONDONTWRITEBYTECODE=1 python3 -m unittest discover -s tests -p 'test_*.py')
        ran=yes
    done
fi

if [[ -f package.json ]]; then
    npm_test=$(python3 -c 'import json
from pathlib import Path
package = json.loads(Path("package.json").read_text(encoding="utf-8"))
test = (package.get("scripts") or {}).get("test")
print(bool(isinstance(test, str) and test.strip() and "no test specified" not in test))')
    if [[ $npm_test == True ]]; then
        if ! command -v npm >/dev/null; then
            echo 'check: package.json has a test script but npm is not installed' >&2
            exit 1
        fi
        echo 'check: npm test'
        npm test
        ran=yes
    fi
fi

if [[ -f scripts/check.local.sh ]]; then
    echo 'check: scripts/check.local.sh'
    bash scripts/check.local.sh
    ran=yes
fi
[[ $ran == yes ]] || echo 'no tests yet'

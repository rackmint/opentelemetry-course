#!/usr/bin/env bash
# Maintainer check (no Docker needed): YAML syntax and shell syntax. For Collector-level validation use validate-collector-configs.sh.
set -euo pipefail
cd "$(dirname "$0")/.."
python3 - <<'PY'
import glob, sys
try:
    import yaml
except ImportError:
    sys.exit("PyYAML not installed (pip install pyyaml)")
n = 0
for f in sorted(glob.glob("**/*.yaml", recursive=True) + glob.glob("**/*.yml", recursive=True)):
    if "node_modules" in f: continue
    list(yaml.safe_load_all(open(f))); n += 1
print(f"{n} YAML files OK")
PY
for f in scripts/*.sh 0*/*.sh 1*/*.sh; do [[ -f "$f" ]] && bash -n "$f"; done
echo "shell syntax OK"

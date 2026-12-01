#!/usr/bin/env bash
# Show the Collector's log (the debug exporter prints here). Optional grep pattern; add -f to follow.
#   ./scripts/collector-logs.sh [pattern] [-f]
cd "$(dirname "$0")/.."
PATTERN=""; FOLLOW=""
for a in "$@"; do [[ "$a" == "-f" ]] && FOLLOW="-f" || PATTERN="$a"; done
if [[ -n "$PATTERN" ]]; then docker compose logs --no-log-prefix $FOLLOW collector 2>&1 | grep -E --line-buffered "$PATTERN"
else docker compose logs --no-log-prefix --tail 60 $FOLLOW collector; fi

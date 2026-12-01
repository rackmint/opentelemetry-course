"""Reads the sampler replicas' debug output (docker compose logs) and reports, per replica, which trace IDs it kept and which
services' spans each trace contained. A trace ID on MORE than one replica means spans were split (a load-balancing problem)."""
import re
import sys
from collections import defaultdict

traces = defaultdict(lambda: defaultdict(set))   # replica -> trace id -> services
current = {}                                     # replica -> service.name of the ResourceSpans being printed

for line in sys.stdin:
    m = re.match(r"^(\S+)\s+\|\s+(.*)$", line.rstrip("\n"))
    if not m:
        continue
    replica, text = m.groups()
    svc = re.search(r"service\.name: Str\(([^)]+)\)", text)
    if svc:
        current[replica] = svc.group(1)
    tid = re.search(r"Trace ID\s*:\s*([0-9a-f]{32})", text)
    if tid:
        traces[replica][tid.group(1)].add(current.get(replica, "?"))

seen = defaultdict(set)
for replica in sorted(traces):
    print(f"== {replica}: {len(traces[replica])} sampled trace(s)")
    for tid, svcs in list(traces[replica].items())[:5]:
        print(f"   {tid[:12]}...  services: {', '.join(sorted(svcs))}")
    for tid in traces[replica]:
        seen[tid].add(replica)

split = [t for t, r in seen.items() if len(r) > 1]
print()
print(f"traces split across replicas: {len(split)} (want 0)")

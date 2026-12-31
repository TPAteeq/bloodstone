#!/usr/bin/env bash
# Times the search in 6,000 made-up notes, without a window and in well under a minute. With a second program both take turns.
#   tools/search-speed.sh [OTHER_PROGRAM]
set -euo pipefail
root=$(cd "$(dirname "${BASH_SOURCE[0]}")/.." && pwd)
tmp=${KEEP_VAULT:-$(mktemp -d)}; [ -n "${KEEP_VAULT:-}" ] || trap 'rm -r "$tmp"' EXIT
python3 -I - "$tmp/vault" <<'PY'
import os, random, sys
r = random.Random(7)
words = "the plan bean water garden kiln shelf paper river stone quiet morning letter idea project meeting work call email draft in a to of and with from under over".split()
for n in range(6000):
    folder = f"{sys.argv[1]}/{n % 40}"
    os.makedirs(folder, exist_ok=True)
    out = ["---", f"status: {r.choice(['draft', 'done', 'open'])}", f"tags: [t{n % 9}]", "---"] if n % 3 == 0 else []
    for p in range(r.randrange(5, 40)):
        k = p % 6
        line = " ".join(r.choice(words) for _ in range(r.randrange(8, 40)))
        if n % 10 == 0 and k == 1: line += " é Ünder"
        out += [f"## {line[:30]}" if k == 0 else f"- [{r.choice(' x')}] {line}" if k == 3 else line, ""]
    if n % 50 == 0: out.append("On 2026-12-31 the needle was found.")
    with open(f"{folder}/note {n}.md", "w") as f: f.write("\n".join(out))
PY
for i in 1 2 3; do
    [ -z "${1:-}" ] || { printf 'other  '; "$1" "$tmp/vault" --bench 2>&1 | grep '^search all notes'; }
    printf 'this   '; "$root/bin/bloodstone" "$tmp/vault" --bench 2>&1 | grep '^search'
done

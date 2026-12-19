#!/usr/bin/env bash
# Copies the canonical shared files into every skill.
#   shared/global-rules.md -> inlined into each skills/*/SKILL.md between the
#                             GLOBAL-RULES markers (inlined, not linked, so the
#                             rules are always in context when a skill runs)
#   shared/frameworks.md   -> copied as skills/<skill>/frameworks.md for the
#                             skills that use it
# Run after editing anything in shared/. dev/check-plugin.sh fails if a copy is stale.
set -euo pipefail
cd "$(dirname "$0")/.."

RULES=shared/global-rules.md
FRAMEWORK_SKILLS=(analyze refactor cleanup)

for skill in skills/*/SKILL.md; do
  python3 - "$skill" "$RULES" <<'PY'
import sys, re, pathlib
skill, rules = map(pathlib.Path, sys.argv[1:3])
text = skill.read_text()
begin, end = "<!-- BEGIN GLOBAL-RULES (generated from shared/global-rules.md; edit there, then run dev/sync-shared.sh) -->", "<!-- END GLOBAL-RULES -->"
pattern = re.compile(re.escape(begin) + r".*?" + re.escape(end), re.S)
if not pattern.search(text):
    sys.exit(f"{skill}: GLOBAL-RULES markers not found")
block = f"{begin}\n{rules.read_text().rstrip()}\n{end}"
skill.write_text(pattern.sub(lambda _: block, text))
PY
  echo "synced rules -> $skill"
done

for s in "${FRAMEWORK_SKILLS[@]}"; do
  cp shared/frameworks.md "skills/$s/frameworks.md"
  echo "synced frameworks -> skills/$s/frameworks.md"
done

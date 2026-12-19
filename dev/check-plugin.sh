#!/usr/bin/env bash
# Static checks for the plugin: manifest JSON, required layout, frontmatter,
# and that shared content copied into skills is in sync. Then runs the
# official validator if the claude CLI is available.
set -uo pipefail
cd "$(dirname "$0")/.."
fail=0
err() { echo "FAIL: $*"; fail=1; }
ok()  { echo "ok:   $*"; }

python3 -m json.tool .claude-plugin/plugin.json >/dev/null && ok "plugin.json is valid JSON" || err "plugin.json invalid"

for f in README.md LICENSE CHANGELOG.md agents/architecture-reviewer.md agents/refactoring-planner.md; do
  [[ -f $f ]] && ok "$f exists" || err "$f missing"
done

for s in analyze refactor cleanup dependency-audit; do
  f=skills/$s/SKILL.md
  [[ -f $f ]] || { err "$f missing"; continue; }
  head -1 "$f" | grep -qx -- '---' || err "$f: no frontmatter"
  grep -q '^description:' "$f" || err "$f: no description"
  python3 - "$f" shared/global-rules.md <<'PY' && ok "$f global rules in sync" || err "$f global rules out of sync (run dev/sync-shared.sh)"
import sys, re, pathlib
t = pathlib.Path(sys.argv[1]).read_text(); r = pathlib.Path(sys.argv[2]).read_text().rstrip()
m = re.search(r"<!-- BEGIN GLOBAL-RULES[^>]*-->\n(.*?)\n<!-- END GLOBAL-RULES -->", t, re.S)
sys.exit(0 if m and m.group(1) == r else 1)
PY
done

for s in analyze refactor cleanup; do
  cmp -s shared/frameworks.md "skills/$s/frameworks.md" && ok "skills/$s/frameworks.md in sync" || err "skills/$s/frameworks.md out of sync (run dev/sync-shared.sh)"
done

# Read-only skills must block file-editing tools.
for s in analyze dependency-audit; do
  grep -q '^disallowed-tools:.*Write.*Edit' "skills/$s/SKILL.md" && ok "$s blocks Write/Edit" || err "$s does not block Write/Edit"
done

# Skills that change files must be user-invoked only.
for s in refactor cleanup; do
  grep -q '^disable-model-invocation: true' "skills/$s/SKILL.md" && ok "$s is user-invoked only" || err "$s can be auto-invoked"
done

if command -v claude >/dev/null; then
  claude plugin validate --strict . && ok "claude plugin validate --strict" || err "claude plugin validate failed"
else
  echo "skip: claude CLI not found, official validation not run"
fi

exit $fail

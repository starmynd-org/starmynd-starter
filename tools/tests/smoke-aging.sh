#!/usr/bin/env bash
# SM-054 Wave 1B smoke test for starmynd-andrew-aging.sh
# Run from any directory. Cleans up /tmp/sm054-aging-test on exit.
set -euo pipefail

SCRIPT="/mnt/c/Users/warne/Documents/life-os/Repos/zz-starmynd-workspaces/starmynd-andrew/tools/starmynd-andrew-aging.sh"
FIXTURE="/tmp/sm054-aging-test"

cleanup() { rm -rf "$FIXTURE"; }
trap cleanup EXIT

echo "=== SM-054 SMOKE TEST: starmynd-andrew-aging.sh ==="
echo ""

# -----------------------------------------------------------------------
# Setup fixture
# -----------------------------------------------------------------------
rm -rf "$FIXTURE"
mkdir -p "${FIXTURE}/inbox/gmail"

# File 1: stale by mtime (100h ago = 360000s)
STALE_EPOCH=$(( $(date +%s) - 360000 ))
printf '# Stale mtime file\n\nNo frontmatter.\n' \
  > "${FIXTURE}/inbox/gmail/stale-mtime-file.md"
touch -d "@${STALE_EPOCH}" "${FIXTURE}/inbox/gmail/stale-mtime-file.md"

# File 2: fresh by mtime (10h ago = 36000s)
FRESH_EPOCH=$(( $(date +%s) - 36000 ))
printf '# Fresh mtime file\n\nShould NOT be aged.\n' \
  > "${FIXTURE}/inbox/gmail/fresh-mtime-file.md"
touch -d "@${FRESH_EPOCH}" "${FIXTURE}/inbox/gmail/fresh-mtime-file.md"

# File 3: stale by captured_at frontmatter
cat > "${FIXTURE}/inbox/gmail/stale-frontmatter-file.md" <<'MDEOF'
---
captured_at: 2026-04-20T00:00:00Z
title: "Stale frontmatter file"
status: raw
---

Body content preserved.
MDEOF

echo "Fixture created: 3 files in inbox/gmail/"
echo ""

# -----------------------------------------------------------------------
# Run 1: real sweep
# -----------------------------------------------------------------------
echo "--- Run 1: real sweep ---"
ANDREW_ROOT="$FIXTURE" bash "$SCRIPT" --verbose
echo ""

echo "-- inbox/gmail/ after run 1:"
ls "${FIXTURE}/inbox/gmail/" 2>/dev/null || echo "(empty)"
GMAIL_COUNT=$(find "${FIXTURE}/inbox/gmail" -name "*.md" | wc -l)
echo "  Files remaining: ${GMAIL_COUNT} (expect 1 = fresh-mtime-file.md)"
echo ""

echo "-- inbox/aged/ after run 1:"
find "${FIXTURE}/inbox/aged" -name "*.md" | sort
AGED_COUNT=$(find "${FIXTURE}/inbox/aged" -name "*.md" ! -name "aging-log.md" | wc -l)
echo "  Aged files: ${AGED_COUNT} (expect 2)"
echo ""

echo "-- aging-log.md:"
cat "${FIXTURE}/inbox/aged/aging-log.md"
echo ""

echo "-- Frontmatter status check on aged files:"
PASS=true
while IFS= read -r f; do
  STATUS=$(grep -m1 "^status:" "$f" 2>/dev/null || echo "MISSING")
  if [[ "$STATUS" == "status: aged" ]]; then
    echo "  PASS: $f => status: aged"
  else
    echo "  FAIL: $f => ${STATUS}"
    PASS=false
  fi
done < <(find "${FIXTURE}/inbox/aged" -name "*.md" ! -name "aging-log.md" | sort)

if [[ "$AGED_COUNT" -eq 2 ]] && [[ "$GMAIL_COUNT" -eq 1 ]]; then
  echo "Run 1 PASS: 2 aged, 1 fresh"
else
  echo "Run 1 FAIL: expected aged=2 fresh=1, got aged=${AGED_COUNT} fresh=${GMAIL_COUNT}"
fi
echo ""

# -----------------------------------------------------------------------
# Run 2: idempotency (second real sweep; expect 0 new aged)
# -----------------------------------------------------------------------
echo "--- Run 2: idempotency ---"
ANDREW_ROOT="$FIXTURE" bash "$SCRIPT"
echo ""

AGED_COUNT_2=$(find "${FIXTURE}/inbox/aged" -name "*.md" ! -name "aging-log.md" | grep -v "conflict" | wc -l)
echo "-- inbox/aged/ count after run 2: ${AGED_COUNT_2} (expect still 2, no new moves)"

LAST_AGED=$(grep "^Aged:" "${FIXTURE}/inbox/aged/aging-log.md" | tail -1)
if [[ "$LAST_AGED" == "Aged: 0 files" ]]; then
  echo "Idempotency PASS: second run logged 0 files aged"
else
  echo "Idempotency FAIL: expected 'Aged: 0 files', got '${LAST_AGED}'"
fi
echo ""

# -----------------------------------------------------------------------
# Run 3: dry-run on empty gmail folder
# -----------------------------------------------------------------------
echo "--- Run 3: dry-run with fresh-only inbox ---"
ANDREW_ROOT="$FIXTURE" bash "$SCRIPT" --dry-run
echo ""

# -----------------------------------------------------------------------
# Em/en dash check
# -----------------------------------------------------------------------
echo "--- Em/en dash check ---"
if grep -P "\xe2\x80\x94|\xe2\x80\x93" "$SCRIPT" 2>/dev/null; then
  echo "FAIL: em/en dash found in script"
else
  echo "PASS: no em/en dashes in script"
fi
echo ""

echo "=== SMOKE TEST DONE ==="

#!/usr/bin/env bash
# Fixtures for scripts/bout_number_summary.sh, the block the refresh run writes
# to its job summary and to the review issue or pull request comment: a build
# where two bundles carry NEON's boutNumber, one where none does, and one whose
# log holds no boutNumber line. It also pins the builder's wording so the
# summary keeps finding its lines. Given the log of a real build
# (ci/test.sh passes one), it also requires a boutNumber line in its summary.
#
# Usage: bash scripts/test_bout_number_summary.sh [annual-signals build log]
set -euo pipefail
cd "$(dirname "${BASH_SOURCE[0]}")/.."

tmp=$(mktemp -d)
trap 'rm -rf "$tmp"' EXIT
fail() { echo "bout-number summary check failed: $*" >&2; exit 1; }
same() {
  local name=$1 expected=$2 got=$3
  if [[ "$got" != "$expected" ]]; then
    diff <(printf '%s\n' "$expected") <(printf '%s\n' "$got") >&2 || true
    fail "$name"
  fi
}

cat >"$tmp/two-sites.log" <<'LOG'
Bout seasons, date rule: ARIK CRAM SYCA
NEON boutNumber at ARIK: 0 of 12 numbered bouts differ from the date rule (12 bouts in all); seasons still come from the dates.
NEON boutNumber at SYCA: 2 of 14 numbered bouts differ from the date rule (16 bouts in all); seasons still come from the dates.
Wrote data/annual_signals.rds: 52 rows, 3 sites, years 2014 to 2024; 40 usable site-years (28 collection density, 12 EPT share), 9 thin, 3 with no value; data through 2024-11-05.
LOG
same "two sites carry boutNumber" "### NEON boutNumber and the date rule

Bout seasons come from the collection dates. Per site, the numbered bouts that differ from that rule:

- NEON boutNumber at ARIK: 0 of 12 numbered bouts differ from the date rule (12 bouts in all); seasons still come from the dates.
- NEON boutNumber at SYCA: 2 of 14 numbered bouts differ from the date rule (16 bouts in all); seasons still come from the dates." \
  "$(bash scripts/bout_number_summary.sh "$tmp/two-sites.log")"

cat >"$tmp/none.log" <<'LOG'
Bout seasons, date rule: ARIK CRAM SYCA
NEON boutNumber: no bundle carries a number, so there is nothing to compare.
Wrote data/annual_signals.rds: 52 rows, 3 sites, years 2014 to 2024; 40 usable site-years (28 collection density, 12 EPT share), 9 thin, 3 with no value; data through 2024-11-05.
LOG
same "no bundle carries boutNumber" "### NEON boutNumber and the date rule

- NEON boutNumber: no bundle carries a number, so there is nothing to compare." \
  "$(bash scripts/bout_number_summary.sh "$tmp/none.log")"

printf 'Bout seasons, date rule: ARIK\nWrote data/annual_signals.rds: 4 rows\n' >"$tmp/silent.log"
same "a log with no boutNumber line" "### NEON boutNumber and the date rule

- The annual-signals build printed no NEON boutNumber line. Read the validator log before merging." \
  "$(bash scripts/bout_number_summary.sh "$tmp/silent.log")"

if bash scripts/bout_number_summary.sh "$tmp/missing.log" >/dev/null 2>&1; then
  fail "a missing log must exit non-zero"
fi

# The builder still prints the lines the summary looks for.
grep -Fq '"NEON boutNumber at %s: %d of %d numbered bouts differ from the date rule "' \
  scripts/build_annual_signals.R || fail "scripts/build_annual_signals.R no longer prints 'NEON boutNumber at <SITE>: ...'"
grep -Fq 'cat("NEON boutNumber: no bundle carries a number, so there is nothing to compare.\n")' \
  scripts/build_annual_signals.R || fail "scripts/build_annual_signals.R no longer prints 'NEON boutNumber: no bundle carries a number ...'"

if [[ $# -ge 1 ]]; then
  real=$(bash scripts/bout_number_summary.sh "$1")
  grep -q '^- NEON boutNumber' <<<"$real" || fail "the build log $1 gives no NEON boutNumber line"
fi
echo "bout-number summary ok: 3 fixtures and the builder's wording"

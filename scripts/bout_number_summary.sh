#!/usr/bin/env bash
# The NEON boutNumber lines that scripts/build_annual_signals.R prints, as a
# short Markdown block for the refresh run's job summary and for the review
# issue or pull request comment. Bout seasons always come from the collection
# dates; where a bundle carries NEON's boutNumber, the builder says per site how
# many numbered bouts differ from that date rule, and a person should read that
# before merging. This only reports: it never fails a run over the numbers.
#
# Usage: bash scripts/bout_number_summary.sh <annual-signals build log>
# Prints the block on stdout. Exit 2 when the log cannot be read.
# Fixtures: scripts/test_bout_number_summary.sh.
set -euo pipefail

log="${1:-}"
if [[ -z "$log" || ! -r "$log" ]]; then
  echo "usage: bash scripts/bout_number_summary.sh <annual-signals build log>" >&2
  exit 2
fi

lines=$(grep -E '^NEON boutNumber( at [A-Z0-9]{4})?: ' "$log" || true)
echo "### NEON boutNumber and the date rule"
echo
if [[ -z "$lines" ]]; then
  echo "- The annual-signals build printed no NEON boutNumber line. Read the validator log before merging."
  exit 0
fi
if grep -q '^NEON boutNumber at ' <<<"$lines"; then
  echo "Bout seasons come from the collection dates. Per site, the numbered bouts that differ from that rule:"
  echo
fi
while IFS= read -r line; do
  echo "- $line"
done <<<"$lines"

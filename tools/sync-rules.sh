#!/bin/sh
# SPDX-License-Identifier: Apache-2.0
# Put teacher/session-rules.md at the top of every labs/*/teacher.md, between markers.
# With --check, change nothing and fail on drift.
set -eu
rules=teacher/session-rules.md
begin='<!-- session-rules:begin -->'
end='<!-- session-rules:end -->'
check=${1:-}
tmp="$(mktemp)"
trap 'rm -f "$tmp"' EXIT
rc=0
for f in labs/*/teacher.md; do
  { printf '%s\n' "$begin"; cat "$rules"; printf '%s\n\n' "$end"
    awk -v b="$begin" -v e="$end" '
      $0 == b {skip = 1; next}
      skip {if ($0 == e) {skip = 0; blank = 1}; next}
      blank {blank = 0; if ($0 == "") next}
      {print}
      END {if (skip) exit 1}' "$f"
  } > "$tmp" || { echo "FAIL: $f has no end marker"; exit 1; }
  if cmp -s "$tmp" "$f"; then continue; fi
  if [ "$check" = --check ]; then echo "FAIL: $f drifted from $rules: make sync-rules"; rc=1
  else cat "$tmp" > "$f"; echo "$rules -> $f"; fi
done
exit $rc

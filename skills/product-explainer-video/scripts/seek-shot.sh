#!/usr/bin/env bash
# seek-shot.sh — Tier 1 (standalone HTML): freeze the animation at given times and screenshot each.
#
# Drives the skill's `?t=N` seek harness (the page calls `tl.pause(); tl.seek(t)` on load), so
# every shot lands on a deterministic still.
#
# Usage:
#   scripts/seek-shot.sh [--viewport WxH] <file.html> [t1 t2 ...]
#   scripts/seek-shot.sh anim.html 0 1.5 3
#   VIEWPORT=1080x1920 scripts/seek-shot.sh anim.html 0 3 12
#
# Output: zero-padded frame-01-0s.png, frame-02-1.5s.png, ... in the current directory
# so `frame-*.png` sorts chronologically for contact-sheet.sh.
# Needs: npx + playwright + Chromium (`npx playwright install chromium` once before first run).
set -euo pipefail

viewport="${VIEWPORT:-1920x1080}"
if [ "${1:-}" = "--viewport" ]; then
  [ "$#" -ge 2 ] || { echo "error: --viewport requires WxH" >&2; exit 1; }
  viewport="$2"
  shift 2
fi

html="${1:?usage: seek-shot.sh [--viewport WxH] <file.html> [t1 t2 ...]}"
shift || true

[ -f "$html" ] || { echo "error: file not found: $html" >&2; exit 1; }
case "$viewport" in
  [0-9]*x[0-9]*) vp_arg="${viewport/x/,}" ;;
  *) echo "error: invalid viewport '$viewport' (expected WxH, e.g. 1920x1080)" >&2; exit 1 ;;
esac

times=("$@")
[ "${#times[@]}" -eq 0 ] && times=(0 1.5 3)

dir="$(cd -- "$(dirname -- "$html")" && pwd)"
abs="${dir}/$(basename -- "$html")"
file_url="$(python3 -c 'import sys, urllib.parse; print("file://" + urllib.parse.quote(sys.argv[1]))' "$abs")"

idx=0
for t in "${times[@]}"; do
  if ! [[ "$t" =~ ^[0-9]+(\.[0-9]+)?$ ]]; then
    echo "error: invalid timestamp '$t' (expected non-negative number)" >&2
    exit 1
  fi
  idx=$((idx + 1))
  out="$(printf 'frame-%02d-%ss.png' "$idx" "$t")"
  npx --no-install playwright screenshot \
    --viewport-size="$vp_arg" \
    --wait-for-timeout=600 \
    "${file_url}?t=${t}" \
    "$out"
  echo "  ✓ t=${t}s → $out"
done
echo "  → tile them: contact-sheet.sh sheet.png frame-*.png"

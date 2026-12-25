#!/usr/bin/env bash
# contact-sheet.sh — tile frames into a legible image for one-glance inspection.
# Uses a single horizontal strip for 1–4 frames, or a 2-row grid for 5+ frames.
#
# Usage:
#   scripts/contact-sheet.sh sheet.png frame-01.png frame-02.png frame-03.png
# Needs: ffmpeg.
set -euo pipefail

out="${1:?usage: contact-sheet.sh <out.png> <frame.png> [frame.png ...]}"
shift
[ "$#" -ge 1 ] || { echo "error: need at least one frame" >&2; exit 1; }
command -v ffmpeg >/dev/null 2>&1 || { echo "error: ffmpeg not found" >&2; exit 1; }

safe_path() {
  case "$1" in
    /*|./*|../*) printf '%s' "$1" ;;
    *) printf './%s' "$1" ;;
  esac
}

out_real="$(python3 -c 'import os, sys; print(os.path.realpath(sys.argv[1]))' "$out")"
inputs=()
for f in "$@"; do
  [ -f "$f" ] || { echo "error: input frame not found: $f" >&2; exit 1; }
  f_real="$(python3 -c 'import os, sys; print(os.path.realpath(sys.argv[1]))' "$f")"
  if [ "$f_real" = "$out_real" ]; then
    echo "error: output path matches input frame: $f" >&2
    exit 1
  fi
  inputs+=(-i "$(safe_path "$f")")
done

out_safe="$(safe_path "$out")"
count="$#"

if [ "$count" -eq 1 ]; then
  ffmpeg -y -loglevel error "${inputs[@]}" "$out_safe"
elif [ "$count" -le 4 ]; then
  ffmpeg -y -loglevel error "${inputs[@]}" -filter_complex "hstack=inputs=${count}" "$out_safe"
else
  cols="$(( (count + 1) / 2 ))"
  layout=""
  for i in $(seq 0 $((count - 1))); do
    row="$(( i / cols ))"
    col="$(( i % cols ))"
    if [ "$row" -eq 0 ]; then
      y="0"
    else
      y="h0"
    fi
    if [ "$col" -eq 0 ]; then
      x="0"
    else
      prev=""
      for c in $(seq 0 $((col - 1))); do
        [ -n "$prev" ] && prev="${prev}+"
        prev="${prev}w${c}"
      done
      x="$prev"
    fi
    [ -n "$layout" ] && layout="${layout}|"
    layout="${layout}${x}_${y}"
  done
  filter=""
  for i in $(seq 0 $((count - 1))); do
    filter="${filter}[${i}:v]"
  done
  filter="${filter}xstack=inputs=${count}:layout=${layout}:fill=black"
  ffmpeg -y -loglevel error "${inputs[@]}" -filter_complex "$filter" "$out_safe"
fi
echo "  ✓ contact sheet (${count} frame(s)) → $out"

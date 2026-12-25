#!/usr/bin/env bash
# probe-mp4.sh — print + assert an MP4's real spec (the deliverable contract).
#
# Usage:
#   scripts/probe-mp4.sh out.mp4                 # print spec and verify playable video stream
#   scripts/probe-mp4.sh out.mp4 1080x1920 30    # assert resolution and ~fps
# Needs: ffprobe (ships with ffmpeg).
set -euo pipefail
export LC_ALL=C

mp4="${1:?usage: probe-mp4.sh <file.mp4> [WxH] [fps]}"
exp_res="${2:-}"
exp_fps="${3:-}"

[ -f "$mp4" ] || { echo "error: file not found: $mp4" >&2; exit 1; }
command -v ffprobe >/dev/null 2>&1 || { echo "error: ffprobe not found" >&2; exit 1; }

if [ -n "$exp_fps" ] && ! [[ "$exp_fps" =~ ^[0-9]+(\.[0-9]+)?$ ]]; then
  echo "error: invalid expected fps '$exp_fps' (expected number)" >&2
  exit 1
fi

q() {
  ffprobe -v error -select_streams v:0 -show_entries "$1" -of csv=p=0 "$mp4" | awk 'NR==1 { print; exit }'
}

w="$(q stream=width)"
h="$(q stream=height)"
codec="$(q stream=codec_name)"
pix_fmt="$(q stream=pix_fmt)"
rate="$(q stream=avg_frame_rate)"
if [ -z "$rate" ] || [ "$rate" = "0/0" ]; then
  rate="$(q stream=r_frame_rate)"
fi
dur="$(ffprobe -v error -show_entries format=duration -of csv=p=0 "$mp4" | awk 'NR==1 { print; exit }')"

if [ -z "$w" ] || [ -z "$h" ] || [ -z "$codec" ]; then
  echo "  ✗ no video stream found in $mp4" >&2
  exit 1
fi

if ! [[ "$dur" =~ ^[0-9]+(\.[0-9]+)?$ ]]; then
  dur=0
fi

fps="$(awk -v r="$rate" 'BEGIN { split(r, a, "/"); denom = a[2] + 0; printf "%.4g", denom > 0 ? a[1] / denom : a[1] + 0 }')"
printf '  %s: %sx%s  %s (%s)  %s fps  %.2fs\n' "$(basename -- "$mp4")" "$w" "$h" "$codec" "${pix_fmt:-unknown}" "$fps" "$dur"

fail=0
if ! awk -v d="$dur" 'BEGIN { exit !(d > 0) }'; then
  echo "  ✗ duration ${dur}s must be > 0" >&2
  fail=1
fi
if [ -n "$exp_res" ] && [ "${w}x${h}" != "$exp_res" ]; then
  echo "  ✗ resolution ${w}x${h} ≠ $exp_res" >&2
  fail=1
fi
if [ -n "$exp_fps" ] && ! awk -v a="$fps" -v b="$exp_fps" 'BEGIN { d = a - b; exit !(d < 0.5 && d > -0.5) }'; then
  echo "  ✗ fps $fps ≠ $exp_fps" >&2
  fail=1
fi
[ "$codec" = "h264" ] || echo "  ⚠ codec $codec (not h264 — confirm player/platform compatibility)" >&2
[ "${pix_fmt:-}" = "yuv420p" ] || echo "  ⚠ pix_fmt ${pix_fmt:-unknown} (not yuv420p — may fail in Safari/QuickTime/social apps)" >&2

if [ "$fail" -eq 0 ]; then
  echo "  ✓ spec OK"
else
  exit 1
fi

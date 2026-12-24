#!/usr/bin/env bash
# Render mockups to PNG with headless Chrome.
# Usage: mockups/render.sh [path/to/page.html ...]   (default: every page)
# Output mirrors the source path: components/01-bar.html -> png/components/01-bar.png
set -euo pipefail
cd "$(dirname "$0")"
chrome=$(command -v google-chrome-stable || command -v chromium || command -v google-chrome)
files=("$@"); [ ${#files[@]} -eq 0 ] && files=(components/*.html screens/*.html settings/*.html v3/*.html type-specimen.html)
profile=$(mktemp -d); trap 'rm -rf "$profile"' EXIT
render() {
  local f=$1 out="png/${1%.html}.png"
  mkdir -p "$(dirname "$out")"
  # headless Chrome often lingers after writing the file, so cap each run
  timeout 25 "$chrome" --headless=new --user-data-dir="$profile/$(basename "$f")" --no-first-run --disable-gpu \
    --hide-scrollbars --force-device-scale-factor=1 --virtual-time-budget=6000 --window-size=1920,1080 \
    --screenshot="$out" "file://$PWD/$f" >/dev/null 2>&1 || true
  [ -s "$out" ] && echo "rendered $out" || echo "FAILED $f"
}
for f in "${files[@]}"; do render "$f" & done; wait

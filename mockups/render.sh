#!/usr/bin/env bash
# Render every mockups/*.html to mockups/png/*.png with headless Chrome.
# Usage: mockups/render.sh [file.html ...]
set -euo pipefail
cd "$(dirname "$0")"
mkdir -p png
chrome=$(command -v google-chrome-stable || command -v chromium || command -v google-chrome)
files=("$@"); [ ${#files[@]} -eq 0 ] && files=(*.html)
profile=$(mktemp -d)
trap 'rm -rf "$profile"' EXIT
for f in "${files[@]}"; do
  h=1080
  timeout 20 "$chrome" --headless=new --user-data-dir="$profile" --no-first-run --disable-gpu --hide-scrollbars --force-device-scale-factor=1 \
    --virtual-time-budget=8000 --window-size=1920,$h \
    --screenshot="png/${f%.html}.png" "file://$PWD/$f" 2>/dev/null || true  # headless Chrome often lingers after writing the screenshot
  echo "rendered png/${f%.html}.png"
done

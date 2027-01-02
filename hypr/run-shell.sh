#!/bin/sh
# Keeps the DATUM shell running: if Quickshell exits or crashes, start it
# again after 1 s (the lock screen re-locks itself from its flag file).
#
# Qt Quick's software renderer halves memory use (about 120 MB less RSS than
# the GPU path, which loads Mesa and LLVM). DATUM redraws little and only in
# small regions, so CPU stays low. Set DATUM_RENDERER=gpu to use the GPU.
if [ "${DATUM_RENDERER:-software}" = software ]; then
  export QT_QUICK_BACKEND=software
fi
# The derived look file Hyprland and datum-theme read (docs/architecture.md).
command -v datumctl >/dev/null 2>&1 && datumctl look emit >/dev/null 2>&1 || true
# Build datum-ctm (night filter and software brightness) when its source changes.
repo=$(dirname "$(dirname "$(readlink -f "$0")")")
make -s -C "$repo/ctm" OUT="${XDG_CACHE_HOME:-$HOME/.cache}/datum/datum-ctm" >/dev/null 2>&1 || true
# Apps follow the light or dark mode (docs/app-colors.md).
setsid -f "$repo/apps/run.sh" >/dev/null 2>&1
while :; do
  qs -c datum
  sleep 1
done

#!/bin/sh
# Build datum-theme when its source changed, then run it. The Hyprland autostart
# and D-Bus (install.sh writes the service file) both use this. A second copy
# stops by itself.
here=$(dirname "$(readlink -f "$0")")
bin="${XDG_CACHE_HOME:-$HOME/.cache}/datum/datum-theme"
make -s -C "$here" OUT="$bin" >/dev/null 2>&1 || true
exec "$bin" "$here/apply.sh"

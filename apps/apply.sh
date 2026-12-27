#!/bin/sh
# Colors for Qt and KDE apps: apply.sh light|dark|off. datum-theme runs this.
# hypr/env.lua puts $dir first in XDG_CONFIG_DIRS, for the Hyprland session only.
# The groups in qt-*.colors are marked [$i], so KDE's config reader takes them
# over the user's own kdeglobals. That file stays as Plasma wrote it.
here=$(dirname "$(readlink -f "$0")")
dir="${XDG_STATE_HOME:-$HOME/.local/state}/datum/xdg"
mkdir -p "$dir"

case $1 in
  light|dark)
    cp "$here/qt-$1.colors" "$dir/kdeglobals.tmp"
    # Icon themes often come in pairs, X-Dark and X-Light (or X). Use the one
    # for this mode when it is installed.
    icons=$(sed -n '/^\[Icons\]/,/^\[/s/^Theme=//p' "${XDG_CONFIG_HOME:-$HOME/.config}/kdeglobals" 2>/dev/null | head -1)
    base=$(printf '%s' "$icons" | sed -E 's/-([Dd]ark|[Ll]ight)$//')
    if [ "$1" = dark ]; then try="$base-Dark $base-dark"; else try="$base-Light $base-light $base"; fi
    for t in $try; do
      for d in "${XDG_DATA_HOME:-$HOME/.local/share}/icons" "$HOME/.icons" /usr/share/icons; do
        if [ -n "$base" ] && [ -f "$d/$t/index.theme" ]; then
          printf '\n[Icons][$i]\nTheme=%s\n' "$t" >>"$dir/kdeglobals.tmp"
          break 2
        fi
      done
    done
    mv "$dir/kdeglobals.tmp" "$dir/kdeglobals"
    # The Darkly style can make Dolphin's file list see-through. The desktop
    # behind it then hides the names, so the list is solid in this session.
    printf '[Style]\nTransparentDolphinView[$i]=false\nDolphinViewOpacity[$i]=100\n' >"$dir/darklyrc" ;;
  off) rm -f "$dir/kdeglobals" "$dir/darklyrc" ;;
  *) echo "usage: apply.sh light|dark|off" >&2; exit 2 ;;
esac

# Tell running KDE and Qt apps: 0 = colors, 4 = icons.
for what in 0 4; do
  busctl --user emit /KGlobalSettings org.kde.KGlobalSettings notifyChange ii "$what" 0 2>/dev/null || true
done

#!/usr/bin/env bash
# installer tests in a throwaway HOME: install, install again, remove.
# Run by `make test`. Needs the repo's Rust tools built (make rust).
set -euo pipefail
root=$(cd "$(dirname "$0")/.." && pwd)
T=$(mktemp -d)
trap 'rm -rf "$T"' EXIT
export HOME="$T/home" XDG_CONFIG_HOME="$T/cfg" XDG_DATA_HOME="$T/data" XDG_STATE_HOME="$T/state"
export XDG_CACHE_HOME="$T/cache"
unset HYPRLAND_INSTANCE_SIGNATURE WAYLAND_DISPLAY
mkdir -p "$HOME" "$XDG_CONFIG_HOME/hypr" "$XDG_DATA_HOME" "$XDG_CACHE_HOME"
printf 'hl.config({})\n' > "$XDG_CONFIG_HOME/hypr/hyprland.lua"
cp "$XDG_CONFIG_HOME/hypr/hyprland.lua" "$T/orig.lua"
fail=0
ok() { printf 'ok %s\n' "$1"; }
bad() { printf 'FAIL %s\n' "$1"; fail=$((fail + 1)); }

if ! "$root/install.sh" >"$T/one.log" 2>&1; then
  cat "$T/one.log"; bad "install runs"; exit 1
fi
ok "install runs"
manifest="$XDG_STATE_HOME/datum/install.json"
cp "$manifest" "$T/manifest-one" 2>/dev/null || true
[ -s "$manifest" ] && jq -e '.repo and .links and .files and .edits' "$manifest" >/dev/null 2>&1 \
  && ok "install writes a manifest" || bad "no usable manifest"
[ -L "$XDG_CONFIG_HOME/hypr/datum" ] && ok "hypr module linked" || bad "hypr module link missing"
[ -L "$HOME/.local/bin/datumctl" ] && ok "datumctl linked" || bad "datumctl link missing"
grep -q ">>> datum >>>" "$XDG_CONFIG_HOME/hypr/hyprland.lua" && ok "hyprland.lua has the block" \
  || bad "hyprland.lua block missing"
grep -q "^# >>> datum >>>" "$HOME/.zprofile" && ok "profile hook added" || bad "profile hook missing"
bak="$XDG_CONFIG_HOME/hypr/hyprland.lua.bak-datum"
[ -f "$bak" ] && cmp -s "$bak" "$T/orig.lua" && ok "one backup of the original" || bad "backup missing or wrong"

before=$(sha1sum "$XDG_CONFIG_HOME/hypr/hyprland.lua" "$HOME/.zprofile")
if ! "$root/install.sh" >"$T/two.log" 2>&1; then cat "$T/two.log"; bad "second install runs"; fi
after=$(sha1sum "$XDG_CONFIG_HOME/hypr/hyprland.lua" "$HOME/.zprofile")
[ "$before" = "$after" ] && ok "second install changes nothing" || bad "second install changed files"
[ "$(jq -S 'del(.at)' "$manifest")" = "$(jq -S 'del(.at)' "$T/manifest-one")" ] && ok "manifest stays the same" || bad "manifest changed"
[ "$(find "$XDG_CONFIG_HOME/hypr" -maxdepth 1 -name '*.bak-datum*' | wc -l)" = 1 ] \
  && ok "backups do not pile up" || bad "more than one backup"

if ! "$root/install.sh" --remove >"$T/rm.log" 2>&1; then cat "$T/rm.log"; bad "remove runs"; fi
cmp -s "$T/orig.lua" "$XDG_CONFIG_HOME/hypr/hyprland.lua" && ok "remove restores hyprland.lua" \
  || bad "hyprland.lua not restored"
# fontconfig rewrites its own cache links in XDG_CACHE_HOME; ignore those.
left=$(find "$T" -path "$XDG_CACHE_HOME" -prune -o -type l -print)
[ -z "$left" ] && ok "remove leaves no links" || { bad "links left after remove"; printf '%s\n' "$left"; }
[ ! -e "$manifest" ] && ok "remove drops the manifest" || bad "manifest left after remove"
[ -f "$HOME/.zprofile" ] && ! grep -q ">>> datum >>>" "$HOME/.zprofile" && ok "remove strips the profile" \
  || bad "profile hook left"

exit $(( fail > 0 ))

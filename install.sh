#!/usr/bin/env bash
# Install or remove DATUM for Hyprland. Safe to run more than once.
#   ./install.sh            link modules, add one require line to hyprland.lua
#   ./install.sh --remove   undo all of that
# hyprland.lua is backed up before every change and restored if the result
# does not pass `Hyprland --verify-config`. Plasma files are never touched.
set -euo pipefail

repo="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
cfg="${XDG_CONFIG_HOME:-$HOME/.config}"
hypr="$cfg/hypr/hyprland.lua"
begin="-- >>> datum >>>"
end="-- <<< datum <<<"
zbegin="# >>> datum >>>"   # shell comment markers for ~/.zprofile
zend="# <<< datum <<<"

say() { printf '%s\n' "$*"; }
die() { say "error: $*" >&2; exit 1; }

link() { # link <target> <path>
  local target=$1 path=$2
  if [[ -e $path && ! -L $path ]]; then die "$path exists and is not a symlink; move it away first"; fi
  mkdir -p "$(dirname "$path")"
  ln -sfn "$target" "$path"
  say "linked $path -> $target"
}

unlink_if_ours() { # unlink_if_ours <path>
  local path=$1
  if [[ -L $path && $(readlink -f "$path") == "$repo"/* ]]; then rm "$path"; say "removed $path"; fi
}

strip_block() { sed -i "/^$begin\$/,/^$end\$/d" "$hypr"; }

verify_or_restore() { # verify_or_restore <backup>
  command -v Hyprland >/dev/null || { say "Hyprland not found, skipped config check"; return; }
  local out
  out=$(Hyprland --verify-config -c "$hypr" 2>&1 | grep -v "DEBUG" || true)
  if grep -q "^config ok" <<<"$out"; then
    say "config check passed"
  else
    cp "$1" "$hypr"
    say "$out" | tail -20
    die "config check failed; restored $hypr from $1"
  fi
}

[[ -f $hypr ]] || die "$hypr not found; start Hyprland once to create it"
backup="$hypr.bak-datum-$(date +%Y%m%d-%H%M%S)"
cp "$hypr" "$backup"
say "backup $backup"

if [[ ${1:-} == --remove ]]; then
  strip_block
  zprofile="${ZDOTDIR:-$HOME}/.zprofile"
  [ -f "$zprofile" ] && sed -i "/^$zbegin\$/,/^$zend\$/d" "$zprofile"
  unlink_if_ours "$cfg/hypr/datum"
  unlink_if_ours "$cfg/quickshell/datum"
  unlink_if_ours "$HOME/.local/bin/datum"
  unlink_if_ours "${XDG_DATA_HOME:-$HOME/.local/share}/fonts/datum"
  entry="${XDG_DATA_HOME:-$HOME/.local/share}/applications/datum-settings.desktop"
  grep -q "install.sh" "$entry" 2>/dev/null && rm -f "$entry"
  verify_or_restore "$backup"
  say "DATUM removed. Log out of Hyprland to apply."
  exit 0
fi

link "$repo/hypr" "$cfg/hypr/datum"
link "$repo/shell" "$cfg/quickshell/datum"
mkdir -p "$HOME/.local/bin"
link "$repo/bin/datum" "$HOME/.local/bin/datum"
# Display face for big numerals (OFL). A user font dir, so Plasma is untouched.
link "$repo/fonts" "${XDG_DATA_HOME:-$HOME/.local/share}/fonts/datum"
fc-cache -f "${XDG_DATA_HOME:-$HOME/.local/share}/fonts/datum" >/dev/null 2>&1 || true
# Launcher entry for DATUM Settings. OnlyShowIn keeps it out of Plasma's menus.
entry="${XDG_DATA_HOME:-$HOME/.local/share}/applications/datum-settings.desktop"
mkdir -p "$(dirname "$entry")"
cat >"$entry" <<DESKTOP
[Desktop Entry]
# Written by $repo/install.sh. Remove with: install.sh --remove
Type=Application
Name=DATUM Settings
Comment=Settings for the DATUM Hyprland shell
Exec=$HOME/.local/bin/datum settings
Icon=preferences-system
Terminal=false
Categories=Settings;
Keywords=settings;preferences;appearance;display;datum;
OnlyShowIn=Hyprland;
DESKTOP
say "wrote $entry"

# Login-shell hook for variables Hyprland needs before its config (GPU order).
zprofile="${ZDOTDIR:-$HOME}/.zprofile"
touch "$zprofile"
sed -i "/^$zbegin\$/,/^$zend\$/d" "$zprofile"
cat >>"$zprofile" <<SH
$zbegin
# Added by $repo/install.sh. Remove with: install.sh --remove
[ -r "$cfg/hypr/datum/session-env.sh" ] && . "$cfg/hypr/datum/session-env.sh"
$zend
SH
say "added session-env hook to $zprofile"

strip_block
cat >>"$hypr" <<LUA
$begin
-- Added by $repo/install.sh. Remove with: install.sh --remove
-- pcall keeps the rest of this file working if the module is missing.
local ok, err = pcall(require, "datum")
if not ok then hl.notification.create({ text = "DATUM failed to load: " .. tostring(err), timeout = 10000 }) end
$end
LUA
say "added require block to $hypr"

verify_or_restore "$backup"
say "Done. Pick Hyprland at the login screen. Super+Ctrl+Shift+Escape logs out (with a confirm)."

#!/usr/bin/env bash
# DATUM doctor: checks that DATUM has what it needs, and, when Plasma is
# installed, that the Plasma and Hyprland sessions do not break each other. Safe to run in either session. Read-only.
#   scripts/doctor.sh          the running session
#   scripts/doctor.sh --repo   the checkout only: scripts, Lua, make check, drift
# Exit code: 0 if no FAIL, 1 otherwise.

set -u
fails=0
pass() { printf '  PASS  %s\n' "$1"; }
warn() { printf '  WARN  %s\n' "$1"; }
fail() { printf '  FAIL  %s\n' "$1"; fails=$((fails + 1)); }
section() { printf '\n%s\n' "$1"; }

# Repo mode: static checks on the checkout, no display or session needed.
repo_mode() {
  local repo; repo=$(cd "$(dirname "${BASH_SOURCE[0]}")/.." && pwd)
  printf 'DATUM DOCTOR / REPO %s\n' "$repo"
  section 'SCRIPTS'
  local bad=0 f
  while IFS= read -r f; do
    bash -n "$f" 2>/dev/null || { fail "${f#$repo/} does not parse"; bad=1; }
  done < <(find "$repo" \( -path "$repo/.git" -o -path "$repo/rust/target" \) -prune -o -name '*.sh' -print)
  [ $bad = 0 ] && pass "every shell script parses"
  section 'LUA'
  if command -v luac >/dev/null; then
    bad=0
    for f in "$repo"/hypr/*.lua; do
      luac -p "$f" 2>/dev/null || { fail "$(basename "$f") does not parse"; bad=1; }
    done
    [ $bad = 0 ] && pass "every Hyprland Lua file parses"
  else warn "no luac; skipped Lua syntax"; fi
  section 'CHECKS'
  if command -v make >/dev/null && command -v cargo >/dev/null; then
    local out
    if out=$(make -C "$repo" check 2>&1); then pass "make check passes (lint, schema, drift, tests)"
    else fail "make check failed"; printf '%s\n' "$out" | tail -15; fi
  else fail "make or cargo missing; cannot run make check"; fi
  if [ -s "$repo/site/wasm/datum_core.wasm" ]; then pass "browser checker build present"
  else warn "site/wasm/datum_core.wasm missing (run make wasm)"; fi
  printf '\n%s\n' "$( [ $fails -eq 0 ] && echo 'RESULT: OK' || echo "RESULT: $fails FAIL" )"
  return $(( fails > 0 ))
}

case "${1:-}" in
  --repo) repo_mode; exit $? ;;
  -h|--help) sed -n '2,6s/^# \{0,1\}//p' "$0"; exit 0 ;;
  '') ;;
  *) printf 'usage: doctor.sh [--repo]\n' >&2; exit 2 ;;
esac

cfg=${XDG_CONFIG_HOME:-$HOME/.config}
data=${XDG_DATA_HOME:-$HOME/.local/share}
desktop=${XDG_CURRENT_DESKTOP:-unknown}

case "$desktop" in
  *Hyprland*) session=hyprland ;;
  KDE*) session=plasma ;;
  *) session=other ;;
esac
printf 'DATUM DOCTOR / SESSION %s / XDG_CURRENT_DESKTOP=%s\n' "$session" "$desktop"

bus_owner() { busctl --user status "$1" 2>/dev/null | sed -n 's/^Comm=//p'; }

section 'NEEDS'
need() { # need <command> <what stops without it>
  command -v "$1" >/dev/null && pass "$1" || fail "$1 missing: $2"
}
need Hyprland "the compositor"
need qs "the DATUM shell (quickshell)"
need nmcli "network panel"
need wl-copy "clipboard"
need cliphist "clipboard history"
need fd "file search"
need grim "screenshots"
need jq "window screenshots"
need datumctl "settings writer, look emitter and generators (run make rust)"
need notify-send "notices from DATUM"
need brightnessctl "laptop brightness"
need make "night filter build"
need cc "night filter build"
need pkg-config "night filter build"
for c in ddcutil:'external screen brightness' ghostty:'commands from the launcher' powerprofilesctl:'power profiles' fcitx5:'input method' spectacle:'annotate a screenshot'; do
  command -v "${c%%:*}" >/dev/null && pass "${c%%:*}" || warn "${c%%:*} not installed (optional: ${c#*:})"
done
for f in Geist 'Geist Mono' Doto; do
  fc-list -q ":family=$f" && pass "font $f" || fail "font $f missing"
done

# The checks for sharing one account with Plasma.
if command -v plasmashell >/dev/null; then
section 'SECRETS'
# Display manager PAM stack: pam_kwallet5 must capture the login password.
dm=$(loginctl show-session "${XDG_SESSION_ID:-auto}" -p Service --value 2>/dev/null)
dm=${dm:-$(systemctl list-unit-files --state=enabled --no-legend 'ly@*' sddm.service greetd.service gdm.service 2>/dev/null | awk '{sub(/@?\..*/,"",$1); print $1; exit}')}
if [ -n "$dm" ] && [ -f "/etc/pam.d/$dm" ]; then
  if grep -qE '^-?auth.*pam_kwallet5' "/etc/pam.d/$dm" && grep -qE '^-?session.*pam_kwallet5.*auto_start' "/etc/pam.d/$dm"; then
    pass "/etc/pam.d/$dm unlocks KWallet (pam_kwallet5 auth + session)"
  else fail "/etc/pam.d/$dm lacks pam_kwallet5 auth or session lines (wallet stays locked)"; fi
  grep -qE '^-?[a-z]+.*pam_gnome_keyring' "/etc/pam.d/$dm" && warn "/etc/pam.d/$dm also starts gnome-keyring (can steal org.freedesktop.secrets)"
else warn "could not find the display manager PAM file"; fi

owner=$(bus_owner org.freedesktop.secrets)
if [ "$owner" = ksecretd ]; then pass "org.freedesktop.secrets owned by ksecretd"
elif [ -z "$owner" ]; then warn "org.freedesktop.secrets not running yet (activates on demand)"
else fail "org.freedesktop.secrets owned by '$owner', expected ksecretd"; fi

if grep -qs '^Exec=/usr/bin/ksecretd' "$data/dbus-1/services/org.freedesktop.secrets.service"; then
  pass "D-Bus activation for secrets points to ksecretd"
else fail "missing $data/dbus-1/services/org.freedesktop.secrets.service (gnome-keyring would win)"; fi

# Ask ksecretd through the Secret Service API. Querying org.kde.kwalletd6
# would D-Bus-activate a separate, empty kwalletd6 and always say "closed".
locked=$(busctl --user get-property org.freedesktop.secrets /org/freedesktop/secrets/collection/kdewallet \
  org.freedesktop.Secret.Collection Locked 2>/dev/null)
if [ "$locked" = "b false" ]; then pass "kdewallet is unlocked"
elif [ "$locked" = "b true" ]; then warn "kdewallet is locked (apps will prompt or log out)"
else warn "kdewallet collection not found"; fi

if grep -qs -- '--password-store=kwallet6' "$cfg/chrome-flags.conf"; then pass "Chrome forced to kwallet6"
else warn "chrome-flags.conf has no --password-store=kwallet6"; fi

section 'PORTALS'
hpc="$cfg/xdg-desktop-portal/hyprland-portals.conf"
if grep -qs '^org.freedesktop.impl.portal.Secret=kwallet' "$hpc"; then pass "Hyprland Secret portal uses kwallet"
else fail "$hpc does not route Secret to kwallet"; fi

fi

section 'ENVIRONMENT'
leak=$(grep -hsE '^(HYPR|AQ_|QT_QPA_PLATFORMTHEME|GTK_THEME|XDG_CURRENT_DESKTOP|GTK_IM_MODULE|QT_IM_MODULE|XMODIFIERS)' \
  "$cfg"/environment.d/*.conf 2>/dev/null)
if [ -z "$leak" ]; then pass "environment.d holds no session-specific variables"
else fail "environment.d leaks into both sessions: $(echo "$leak" | tr '\n' ' ')"; fi

if grep -qsE '^[^#]*GITHUB_TOKEN|^[^#]*_TOKEN=|^[^#]*API_KEY=' "$cfg"/environment.d/*.conf; then
  warn "environment.d exports a secret token to every process; move it to a secret store"
fi

hl="$cfg/hypr/hyprland.lua"
if [ ! -e /usr/bin/ksecretd ]; then pass "no KWallet, XDG_CURRENT_DESKTOP stays Hyprland"
elif grep -qs 'XDG_CURRENT_DESKTOP", "Hyprland:KDE"' "$hl" "$cfg/hypr/datum/env.lua"; then pass "Hyprland advertises Hyprland:KDE (Chromium uses kwallet6)"
else fail "$hl does not set XDG_CURRENT_DESKTOP=Hyprland:KDE"; fi

section 'AUTOSTART'
for f in "$cfg"/autostart/*.desktop; do
  [ -e "$f" ] || { [ -L "$f" ] && fail "dangling autostart symlink: $f"; continue; }
done

if [ "$session" = hyprland ]; then
  for unit in plasma-fallback-session-restore kup-daemon org.kde.discover.notifier plasmashell powerdevil; do
    if systemctl --user list-units --state=active --no-legend 'app-*@autostart.service' 2>/dev/null | grep -q "$unit"; then
      fail "Plasma-only autostart running in Hyprland: $unit"
    fi
  done
  pgrep -x plasmashell >/dev/null && fail "plasmashell is running inside Hyprland"
  pass "Plasma-only autostart audit done"
fi

if [ "$session" = plasma ]; then
  for p in hypridle hyprsunset quickshell qs; do
    pgrep -x "$p" >/dev/null && fail "$p is running inside Plasma"
  done
  pass "Hyprland-only process audit done"
fi

section 'SESSION SERVICES'
notif=$(bus_owner org.freedesktop.Notifications)
case "$session:$notif" in
  plasma:plasmashell) pass "notifications owned by plasmashell" ;;
  hyprland:quickshell|hyprland:qs) pass "notifications owned by the DATUM shell" ;;
  *:"") warn "no notification daemon running" ;;
  *) warn "notifications owned by '$notif'" ;;
esac

watcher=$(bus_owner org.kde.StatusNotifierWatcher)
[ -n "$watcher" ] && pass "tray watcher owned by $watcher" || warn "no StatusNotifierWatcher (tray icons will not show)"

if pgrep -f 'polkit-kde-authentication-agent-1|hyprpolkitagent|polkit-gnome' >/dev/null; then pass "polkit agent running"
else fail "no polkit agent (admin prompts will fail)"; fi

if [ "$session" = hyprland ]; then
  [ -n "$(bus_owner org.freedesktop.impl.portal.desktop.datum)" ] && pass "apps follow the mode (datum-theme running)" || warn "datum-theme not running (apps do not follow the mode; log in again)"
  # The portal backend is D-Bus activated, so it may not run yet right after login.
  if pgrep -f xdg-desktop-portal-hyprland >/dev/null; then pass "xdg-desktop-portal-hyprland running"
  elif [ -f /usr/share/dbus-1/services/org.freedesktop.impl.portal.desktop.hyprland.service ]; then
    pass "xdg-desktop-portal-hyprland installed (starts on first use)"
  else fail "xdg-desktop-portal-hyprland not installed (screen sharing breaks)"; fi
  # A package built for another library version: the list of windows never opens.
  # A script (a local replacement) has no libraries to check.
  picker=$(command -v hyprland-share-picker)
  if [ -n "$picker" ]; then
    lib=$(ldd "$picker" 2>/dev/null | sed -n 's/^[[:space:]]*\(.*\) => not found/\1/p' | head -1)
    if [ -z "$lib" ]; then pass "screen share picker starts"
    else fail "screen share picker cannot start: $lib is missing (use portal and Hyprland packages that are both -git or both not)"; fi
  fi
  if command -v fcitx5 >/dev/null; then pgrep -x fcitx5 >/dev/null && pass "fcitx5 running" || warn "fcitx5 not running"; fi
fi

section 'DATUM'
cfg="${XDG_CONFIG_HOME:-$HOME/.config}"
if [ -L "$cfg/hypr/datum" ] && [ -L "$cfg/quickshell/datum" ]; then pass "modules linked into hypr/ and quickshell/"
else warn "not installed (run install.sh)"; fi
manifest="${XDG_STATE_HOME:-$HOME/.local/state}/datum/install.json"
if [ -s "$manifest" ] && command -v jq >/dev/null; then
  pass "installed from $(jq -r '.repo // "?"' "$manifest") at $(jq -r '.commit // "?"' "$manifest") (DATUM $(jq -r '.datum // "?"' "$manifest"))"
  stale=0
  while IFS= read -r p; do
    [ -n "$p" ] && [ ! -e "$p" ] && { warn "manifest path is gone: $p"; stale=1; }
  done < <(jq -r '(.links[]?, .files[]?) // empty' "$manifest" 2>/dev/null)
  [ $stale = 0 ] && pass "every path in the install manifest exists"
fi
if command -v Hyprland >/dev/null && [ -f "$cfg/hypr/hyprland.lua" ]; then
  Hyprland --verify-config -c "$cfg/hypr/hyprland.lua" 2>&1 | grep -q '^config ok' \
    && pass "hyprland.lua passes --verify-config" || fail "hyprland.lua has errors (Hyprland --verify-config)"
fi
if [ "$session" = hyprland ]; then
  pgrep -f 'quickshell|qs -c datum' >/dev/null && pass "DATUM shell running" || fail "DATUM shell not running (qs -c datum)"
  want=${AQ_DRM_DEVICES:-}; want=${want%%:*}   # set in ~/.config/datum/session-env.sh, if at all
  log="$XDG_RUNTIME_DIR/hypr/$HYPRLAND_INSTANCE_SIGNATURE/hyprland.log"
  prim=$(sed -n 's/.*gpu \(\/dev\/dri\/card[0-9]*\) becomes primary.*/\1/p' "$log" 2>/dev/null | head -1)
  if [ -n "$prim" ] && [ "$prim" = "${want:-$prim}" ]; then pass "Hyprland renders on $prim"
  elif [ -n "$prim" ]; then warn "Hyprland renders on $prim, but AQ_DRM_DEVICES asks for $want"
  fi
  systemd-inhibit --list --no-pager 2>/dev/null | grep -q '^DATUM' && pass "lock-before-sleep inhibitor held" \
    || fail "no DATUM sleep inhibitor (the screen may show unlocked after resume)"
fi

printf '\n%s\n' "$( [ $fails -eq 0 ] && echo 'RESULT: OK' || echo "RESULT: $fails FAIL" )"
exit $(( fails > 0 ))

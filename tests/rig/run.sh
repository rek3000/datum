#!/usr/bin/env bash
# Nested headless Hyprland with this checkout's shell. Renders surfaces and
# asserts the shell came up clean. Needs a Wayland session (Hyprland), qs,
# grim and jq. Prints "skipping" and exits 0 where they are missing, so CI
# without a display can still call it.
#   OUT=/path MODE=dark SHAPE=bar WALL=/path/pic tests/rig/run.sh [surface ...]
# Surfaces: desktop launcher session osd overview notifications panel-audio
#   panel-battery panel-calendar panel-brightness panel-display panel-network
#   settings-appearance settings-about settings-sound
# Exit: 0 when the shell started with no QML errors and every shot was written.
set -uo pipefail
root=$(cd "$(dirname "$0")/../.." && pwd)
out=${OUT:-$root/../rig-out}
mkdir -p "$out"
surfaces=("$@"); [ ${#surfaces[@]} -eq 0 ] && surfaces=(desktop settings-appearance)
fail=0
say() { printf '%s\n' "$*"; }
bad() { say "FAIL $*"; fail=$((fail + 1)); }

[ -n "${HYPRLAND_INSTANCE_SIGNATURE:-}" ] || { say "rig: no Hyprland session, skipping"; exit 0; }
for c in Hyprland qs grim jq; do command -v "$c" >/dev/null || { say "rig: no $c, skipping"; exit 0; }; done
ctl="$root/rust/target/release/datumctl"
[ -x "$ctl" ] || { say "rig: build datumctl first (make rust)"; exit 1; }

T=$(mktemp -d /tmp/datum-rig.XXXXXX)   # short: socket paths are limited
C=$T/cfg; mkdir -p "$C/datum" "$T/run" "$T/state/datum" "$T/bin"
cat > "$C/datum/settings.json" <<JSON
{"version":1,
 "look":{"face":"geist","mono":"","appColors":true,"reduceMotion":false},
 "bar":{"side":"top","shape":"${SHAPE:-bar}"},
 "desktop":{"clock":true,"system":true,"sun":true,"media":true,"wallpaper":"${WALL:-}","scrim":true},
 "power":{"dim":0,"lock":0,"off":0,"suspend":0,"low":15,"critical":5},
 "tour":{"done":true}}
JSON
echo "${MODE:-dark}" > "$T/state/datum/mode"
export XDG_CONFIG_HOME="$C" XDG_STATE_HOME="$T/state" XDG_RUNTIME_DIR="$T/run"
export PATH="$T/bin:$PATH" QT_QUICK_BACKEND=software DATUM_CLIP_DB="$T/state/datum/clipboard.db"
# The shell's own tools find the checkout, not the user's install.
ln -sf "$ctl" "$T/bin/datumctl"
ln -sf "$root/bin/datum" "$T/bin/datum"

ln -sfn "$root/hypr" "$C/datum"
cat > "$T/hyprland.lua" <<LUA
package.path = "$C/?.lua;$C/?/init.lua;" .. package.path
hl.monitor({ output = "", mode = "1920x1080", position = "0x0", scale = 1 })
hl.monitor({ output = "HD", mode = "1920x1080@60", position = "0x0", scale = 1 })
require("datum.look")
hl.config({ misc = { disable_hyprland_logo = true, disable_watchdog_warning = true, background_color = 0xFF0D0F11 },
            ecosystem = { no_update_news = true, no_donation_nag = true } })
LUA
for n in hypr quickshell pipewire-0 pipewire-0-manager pulse "${WAYLAND_DISPLAY:-wayland-0}"; do
  [ -e "/run/user/$(id -u)/$n" ] && ln -sf "/run/user/$(id -u)/$n" "$T/run/$n"
done

before=$(ls /run/user/"$(id -u)"/hypr/ 2>/dev/null)
XDG_CURRENT_DESKTOP=Hyprland XDG_STATE_HOME="$T/state" setsid -f start-hyprland -c "$T/hyprland.lua" >/dev/null 2>&1
S=""
for _ in $(seq 20); do sleep .5; S=$(comm -13 <(echo "$before") <(ls /run/user/"$(id -u)"/hypr/ 2>/dev/null) | tail -1); [ -n "$S" ] && break; done
[ -n "$S" ] || { say "rig: nested Hyprland did not start, skipping"; exit 0; }
export HYPRLAND_INSTANCE_SIGNATURE=$S
WL=$(hyprctl instances -j | jq -r --arg s "$S" '.[]|select(.instance==$s).wl_socket')
export WAYLAND_DISPLAY=$WL
hyprctl output create headless HD >/dev/null
sleep 1
# Rules for an output that did not exist at startup are applied at creation only
# through eval; the file rule alone leaves HD at the compositor default scale.
hyprctl eval 'hl.monitor({output="HD", mode="1920x1080@60", position="0x0", scale=1})' >/dev/null
sleep 1
# The nested compositor also inherits the host display. Drop it when the
# backend lets us, so clients only ever land on HD.
for m in $(hyprctl monitors -j | jq -r '.[]|select(.name!="HD").name'); do
  hyprctl output remove "$m" >/dev/null 2>&1 || true
done
[ -n "${RIG_DEBUG:-}" ] && hyprctl monitors -j | jq -c '.[]|{name,scale,w:.width,h:.height}' >&2
hyprctl dispatch focusmonitor HD >/dev/null 2>&1 || true

setsid -f qs -p "$root/shell/shell.qml" >"$out/shell.log" 2>&1
sleep 6
P=$(pgrep -f "qs -p $root/shell/shell.qml" | tail -1)
if [ -z "$P" ]; then bad "shell did not start"; fi
if [ -n "$P" ]; then
  # One health probe, the same one `datum update` waits for.
  h=$(qs ipc --pid "$P" call shell health 2>/dev/null || true)
  [ "$h" = "ok" ] || bad "shell health did not answer (got '$h')"
  q() { qs ipc --pid "$P" call "$@" >/dev/null 2>&1 || true; }
  for s in "${surfaces[@]}"; do
    case $s in
      desktop) timeout 6 grim -o HD "$out/desktop.png" ;;
      launcher) q launcher query ""; sleep 1.2; timeout 6 grim -o HD "$out/launcher.png"; q launcher close ;;
      session) q session open; sleep 1; timeout 6 grim -o HD "$out/session.png"; q session close ;;
      osd) q osd volume; sleep .5; timeout 6 grim -o HD "$out/osd.png" ;;
      overview) q overview open; sleep 2; timeout 6 grim -o HD "$out/overview.png"; q overview close ;;
      notifications) DBUS_SESSION_BUS_ADDRESS=$(tr '\0' '\n' <"/proc/$P/environ" | sed -n 's/^DBUS_SESSION_BUS_ADDRESS=//p') \
          timeout 5 notify-send -a Example "Backup finished" "All files are copied." >/dev/null 2>&1 || true
        sleep 1; timeout 6 grim -o HD "$out/notifications.png" ;;
      panel-*) q panel close; sleep .3; q panel toggle "${s#panel-}"; sleep 1.2; timeout 6 grim -o HD "$out/$s.png"; q panel close ;;
      settings-*)
        DATUM_SETTINGS_PAGE=${s#settings-} setsid -f qs -p "$root/shell/settings.qml" >"$out/settings.log" 2>&1
        sleep 3.5
        # A regular window lands on the focused monitor. Shoot wherever it went.
        m=$(hyprctl clients -j | jq -r '[.[]|select(.title|test("Settings"))][0].monitor // empty' 2>/dev/null)
        shot=HD
        [ -n "$m" ] && shot=$(hyprctl monitors -j | jq -r --argjson i "$m" '.[]|select(.id==$i).name' 2>/dev/null)
        if [ -n "${RIG_DEBUG:-}" ]; then hyprctl clients -j | jq -c '.[]|select(.title|test("Settings"))' >&2; hyprctl monitors -j | jq -c '.[]|{name,scale,w:.width,h:.height,x:.x,y:.y}' >&2; fi
        timeout 6 grim -o "$shot" "$out/$s.png"; pkill -f "qs -p $root/shell/settings.qml" || true ;;
      *) bad "unknown surface $s" ;;
    esac
    f="$out/$s.png"
    if [ -s "$f" ] && [ "$(stat -c %s "$f")" -gt 8000 ]; then say "ok $s"; else bad "no image for $s"; fi
  done
  sleep 1
  errs=$(grep -hE "ERROR|TypeError|ReferenceError|binding loop|is not a" "$out/shell.log" "$out/settings.log" 2>/dev/null | sort -u | head -5)
  if [ -n "$errs" ]; then say "$errs"; bad "shell log has errors"; else say "ok shell log"; fi
  # The settings app must have accepted every change it made (nothing rejected).
  if grep -q "datum: setting rejected" "$out/settings.log" 2>/dev/null; then bad "a setting was rejected"; fi
fi
hyprctl dispatch exit >/dev/null 2>&1 || true
pkill -f "qs -p $root/shell/" 2>/dev/null || true
pkill -f "Hyprland -c \"$T/hyprland.lua\"" 2>/dev/null || true
exit $fail

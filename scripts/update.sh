#!/usr/bin/env bash
# DATUM versions. `datum update` runs this.
#   update.sh            get the newest version and restart the shell
#   update.sh --check    only look, and save the result for the shell
#   update.sh --source   only change the files (site/install.sh uses this)
# A version is a git tag vX.Y.Z on GitHub, the same as shell/VERSION. A copy
# from the installer is on a tag and moves to the newest one. A copy on a branch
# (development) gets `git pull --ff-only`. If the new version fails its config
# check, or its shell does not start, the old one comes back.
# Result: ~/.local/state/datum/update.json { current, latest, notes, checked, state, message }
set -euo pipefail

main() {
  repo=$(cd "$(dirname "$(readlink -f "${BASH_SOURCE[0]}")")/.." && pwd)
  url=https://github.com/rek3000/datum.git
  state="${XDG_STATE_HOME:-$HOME/.local/state}/datum"
  hypr="${XDG_CONFIG_HOME:-$HOME/.config}/hypr/hyprland.lua"
  mkdir -p "$state"
  current=$(cat "$repo/shell/VERSION" 2>/dev/null || echo 0.0.0) latest="" notes="" branch=""
  branch=$(git -C "$repo" symbolic-ref -q --short HEAD || true)
  export GIT_TERMINAL_PROMPT=0
  # The last good result, so a failed check does not forget a known version.
  checked=0
  if [ -s "$state/update.json" ] && command -v jq >/dev/null; then
    latest=$(jq -r '.latest // ""' "$state/update.json") notes=$(jq -r '.notes // ""' "$state/update.json") checked=$(jq -r '.checked // 0' "$state/update.json")
  fi

  case "${1:-}" in
    --check) check; save idle ""; report ;;
    --source) check; move; current=$(cat "$repo/shell/VERSION"); save idle "" ;;
    "") one_at_a_time; check; update ;;
    *) echo "unknown option: $1 (use --check)" >&2; exit 2 ;;
  esac
}

say() { printf '%s\n' "$*"; }
# save <state> <message>: idle, updating, done or failed
save() {
  if command -v jq >/dev/null; then
    jq -n --argjson checked "${checked:-0}" --arg current "$current" --arg latest "${latest:-$current}" --arg notes "$notes" --arg state "$1" --arg message "$2" \
      '{current: $current, latest: $latest, notes: $notes, checked: $checked, state: $state, message: $message}' >"$state/update.json.tmp"
  else
    # First install: jq is not there yet. The object is fixed, so write it by hand.
    esc() { sed 's/[\\"]/\\&/g; s/[\t]/ /g' <<<"$1" | tr '\n' ' '; }
    printf '{"current":"%s","latest":"%s","notes":"%s","checked":%s,"state":"%s","message":"%s"}\n' \
      "$(esc "$current")" "$(esc "${latest:-$current}")" "$(esc "$notes" | tr '\n' ' ')" "${checked:-0}" "$(esc "$1")" "$(esc "$2")" >"$state/update.json.tmp"
  fi
  mv "$state/update.json.tmp" "$state/update.json"
}
fail() { save failed "$1"; say "error: $1" >&2; exit 1; }
newer() { [ "$1" != "$2" ] && [ "$(printf '%s\n%s\n' "$1" "$2" | sort -V | tail -1)" = "$1" ]; }
report() { if newer "$latest" "$current"; then say "DATUM $latest is available (you have $current). Run: datum update"; else say "DATUM $current is up to date"; fi; }

one_at_a_time() {
  exec 9>"$state/update.lock"
  flock -n 9 || { say "error: an update is already running" >&2; exit 1; }
}

# A clone from the installer has no old history. Keep it small, but never cut
# the history of a full clone.
fetch() { if [ "$(git -C "$repo" rev-parse --is-shallow-repository)" = true ]; then git -C "$repo" fetch -q --depth 1 "$url" "$@"; else git -C "$repo" fetch -q "$url" "$@"; fi; }

check() {
  local list
  list=$(timeout 30 git ls-remote --tags --refs "$url" 2>/dev/null) || fail "Could not reach GitHub"
  latest=$(sed -nE 's#.*refs/tags/v([0-9]+\.[0-9]+\.[0-9]+)$#\1#p' <<<"$list" | sort -V | tail -1)
  latest=${latest:-$current} notes="" checked=$(date +%s)
  if newer "$latest" "$current"; then
    fetch "refs/tags/v$latest:refs/tags/v$latest" 2>/dev/null || true
    # The part of CHANGELOG.md for this version.
    notes=$(git -C "$repo" show "v$latest:CHANGELOG.md" 2>/dev/null | awk -v h="## $latest" 'index($0, h) == 1 { on = 1; next } /^## / { on = 0 } on && NF' || true)
  fi
}

# Change the files to the newest version.
move() {
  [ -z "$(git -C "$repo" status --porcelain --untracked-files=no)" ] || fail "You changed files in $repo. Commit or undo them first"
  if [ -n "$branch" ]; then
    git -C "$repo" pull -q --ff-only "$url" "$branch" || fail "Could not pull $branch in $repo"
  elif newer "$latest" "$current"; then
    git -C "$repo" -c advice.detachedHead=false checkout -q "v$latest" || fail "Could not switch to $latest"
  fi
}

shell_pid() { pgrep -f '^qs -c datum$' | head -1; }
# One health probe, the `shell health` IPC call in shell/shell.qml.
shell_healthy() { [ -n "$1" ] && [ "$(timeout 3 qs ipc --pid "$1" call shell health 2>/dev/null)" = ok ]; }
config_ok() { ! command -v Hyprland >/dev/null || Hyprland --verify-config -c "$hypr" 2>&1 | grep -q '^config ok'; }
# Hyprland's restart loop (hypr/run-shell.sh) starts the shell again.
restart_shell() {
  local p
  [ -n "$(shell_pid)" ] || return 0        # not in a DATUM session
  [ -z "${HYPRLAND_INSTANCE_SIGNATURE:-}" ] || hyprctl reload >/dev/null 2>&1 || true
  pkill -f '^qs -c datum$' || true
  for _ in $(seq 20); do
    sleep 1; p=$(shell_pid)
    if shell_healthy "$p"; then return 0; fi
  done
  return 1
}

# Run this update in a terminal window, where sudo can ask for the password.
# The window stays open until Enter, so the result can be read.
in_terminal() {
  local t
  for t in xdg-terminal-exec ghostty kitty foot alacritty konsole; do
    command -v "$t" >/dev/null || continue
    case $t in xdg-terminal-exec|kitty|foot) set -- "$t" ;; *) set -- "$t" -e ;; esac
    save idle "$latest needs new packages. Finish the update in the terminal"
    say "$latest needs new packages. The update goes on in a terminal"
    exec 9>&-                              # the new run takes the lock
    setsid -f "$@" sh -c '"$1"; printf "\nPress Enter to close. "; read -r _' sh "$repo/scripts/update.sh" >/dev/null 2>&1 </dev/null
    return
  done
  return 1
}

update() {
  local old missing p was=$current
  if ! newer "$latest" "$current" && [ -z "$branch" ]; then save idle ""; report; return; fi
  p=$(shell_pid || true)
  if [ -n "$p" ] && [ "$(timeout 3 qs ipc --pid "$p" call lock isLocked 2>/dev/null)" = true ]; then fail "The screen is locked. Unlock it first"; fi
  old=$(git -C "$repo" rev-parse HEAD)
  save updating "Getting $latest"; say "Getting DATUM $latest"
  move
  if [ "$(git -C "$repo" rev-parse HEAD)" = "$old" ]; then save idle ""; report; return; fi

  undo() { if [ -n "$branch" ]; then git -C "$repo" reset -q --keep "$old"; else git -C "$repo" -c advice.detachedHead=false checkout -q "$old"; fi; }
  back() { # back <why>: return to the old version
    say "$1. Going back to $was"
    undo
    "$repo/install.sh" >/dev/null 2>&1 || true
    restart_shell || true
    fail "$1. DATUM $was is back"
  }
  # sudo needs a terminal. From Settings, put the old files back and run the
  # same update again in a terminal window.
  missing=$("$repo/scripts/deps-arch.sh" --list 2>/dev/null) || missing=""
  if grep -q '^From' <<<"$missing"; then
    if [ -t 0 ]; then "$repo/scripts/deps-arch.sh" || back "Packages are missing"
    else
      undo
      in_terminal || fail "This version needs new packages. Run in a terminal: datum update"
      return
    fi
  fi
  save updating "Installing $latest"
  "$repo/install.sh" >"$state/update.log" 2>&1 || back "The install failed (see $state/update.log)"
  config_ok || back "The new config did not pass the check"
  restart_shell || back "The new shell did not start"
  current=$(cat "$repo/shell/VERSION"); notes=""
  save done "Updated from $was to $current"
  say "Updated from $was to $current"
}

main "$@"; exit   # read in full before it runs: the update replaces this file

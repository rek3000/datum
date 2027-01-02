#!/usr/bin/env bash
# Behaviour tests for the Rust tools that do not need a display: locked writes,
# validation, invariants, the derived look files and the palette rules.
# Run by `make test`.
set -euo pipefail
root=$(cd "$(dirname "$0")/.." && pwd)
ctl="$root/rust/target/release/datumctl"
[ -x "$ctl" ] || { echo "build datumctl first: make rust" >&2; exit 1; }
tmp=$(mktemp -d)
trap 'rm -rf "$tmp"' EXIT
export XDG_CONFIG_HOME="$tmp/config" XDG_STATE_HOME="$tmp/state"
fail=0
ok() { printf 'ok %s\n' "$1"; }
bad() { printf 'FAIL %s\n' "$1"; fail=$((fail + 1)); }
expect_fail() { if "$@" >/dev/null 2>&1; then bad "$*"; else ok "${*: -2}"; fi; }

"$ctl" settings set bar.shape '"floating"' >/dev/null && [ "$("$ctl" settings get bar.shape)" = '"floating"' ] && ok "write" || bad "write"
expect_fail "$ctl" settings set bar.shape '"ruler"'
[ "$("$ctl" settings get bar.shape)" = '"floating"' ] && ok "rejected write left the file alone" || bad "rejected write changed the file"

"$ctl" settings set power.low 3 >/dev/null 2>&1 && bad "power order accepted" || ok "power order refused"
"$ctl" settings set power.critical 2 >/dev/null && "$ctl" settings set power.low 3 >/dev/null && ok "power order accepted when valid" || bad "power order"

for i in $(seq 1 20); do "$ctl" settings set "place.name" "\"n$i\"" >/dev/null & done
wait
for k in bar.shape power.low place.name; do "$ctl" settings get "$k" >/dev/null || bad "key $k lost"; done
ok "parallel writes keep the file valid"
"$ctl" settings validate >/dev/null && ok "settings validate" || bad "settings validate"

"$ctl" look emit >/dev/null && grep -q 'mode = "light"' "$tmp/state/datum/look.lua" && ok "look.lua" || bad "look.lua"
grep -q '"active": "rgb(' "$tmp/state/datum/look.json" && ok "look.json border" || bad "look.json border"

exit $fail

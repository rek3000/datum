#!/bin/sh
# Design-system lint for shell/ (rules in docs/design-system.md).
# Read-only. Exit 1 when a rule is broken.
#   1. No raw colors outside shell/theme/: colors come from Theme tokens.
#   2. No literal font size under 19 px: use the Theme size tokens.
#      (Display sizes 19 px and up are per widget and allowed.)
#   3. No raw focus widths: keyboard focus uses Theme.focusRing.
#   4. Red fills are counted per file; more than one needs a review note.
cd "$(dirname "$0")/../shell" || exit 2
fail=0
report() { printf '%s  %s\n' "$1" "$2"; }

hex=$(grep -rnE '"#[0-9A-Fa-f]{3,8}"' --include='*.qml' . | grep -v '^\./theme/')
[ -n "$hex" ] && { report FAIL "raw colors (use Theme.*):"; echo "$hex"; fail=1; } || report PASS "no raw colors"

small=$(grep -rnE 'pixelSize: ([0-9]|1[0-8])([^0-9.]|$)' --include='*.qml' . | grep -v '^\./theme/')
[ -n "$small" ] && { report FAIL "literal font sizes under 19 px (use Theme.size*):"; echo "$small"; fail=1; } || report PASS "font sizes use tokens"

ring=$(grep -rnE 'activeFocus \? [0-9]' --include='*.qml' .)
[ -n "$ring" ] && { report FAIL "raw focus widths (use Theme.focusRing):"; echo "$ring"; fail=1; } || report PASS "focus widths use Theme.focusRing"

# Red fills: Cell kind "active", Button accent: true, Fader/Level accent: true.
grep -rlE 'kind: "active"|accent: true|color: Theme.signal' --include='*.qml' . | while read -r f; do
  n=$(grep -cE 'kind: "active"|accent: true' "$f")
  [ "$n" -gt 1 ] && report NOTE "$f has $n red fills or accents: check one per surface"
done
exit $fail

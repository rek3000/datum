#!/bin/sh
# Design-system lint for shell/ (rules in docs/design-system.md).
# Read-only. Exit 1 when a rule is broken.
#   1. No raw colors outside shell/theme/: colors come from Theme tokens.
#   2. No literal font size under 19 px: use the Theme size tokens.
#      (Display sizes 19 px and up are per widget and allowed.)
#      This covers pixelSize, and size or textSize of our own parts.
#   3. No raw focus widths: keyboard focus uses Theme.focusRing.
#   4. Text is never drawn in inkFaint (1.3:1): use inkMuted.
#   5. Outlines and lines are Box and Rule: Qt's own border is uneven at 125 %.
#      (Circles may use it.) Corners are square.
#   6. Red fills are counted per file; more than one needs a review note.
#   7. Primitives take plain properties, not Settings.value; only
#      services/Settings.qml opens settings.json.
cd "$(dirname "$0")/../shell" || exit 2
fail=0
report() { printf '%s  %s\n' "$1" "$2"; }

hex=$(grep -rnE '"#[0-9A-Fa-f]{3,8}"' --include='*.qml' . | grep -v '^\./theme/')
[ -n "$hex" ] && { report FAIL "raw colors (use Theme.*):"; echo "$hex"; fail=1; } || report PASS "no raw colors"

# elements RULE: walks the QML braces, so a property is matched with the
# element it belongs to, also when they are on different lines.
elements() {
  find . -name '*.qml' ! -path './theme/*' | sort | xargs awk -v rule="$1" '
    function check(text) {
      if (rule == "size" && type[depth] != "Mark" && text !~ /property/ &&
          text ~ /(^|[^A-Za-z.])(size|textSize): *([0-9]|1[0-8])([^0-9.]|$)/) hit = 1
      if (rule == "faint" && type[depth] ~ /^(Text|TextInput|TextEdit|Label|Digits)$/ &&
          text ~ /(color|tone):.*(inkFaint|"faint")/) hit = 1
    }
    FNR == 1 { depth = 0; split("", type) }
    {
      line = $0; sub(/(^|[ \t])\/\/.*/, "", line); hit = 0; part = ""
      for (i = 1; i <= length(line); i++) {
        c = substr(line, i, 1)
        if (c == "{") {
          name = part; sub(/[ \t]*$/, "", name)
          if (match(name, /[A-Z][A-Za-z]*$/)) name = substr(name, RSTART); else name = ""
          check(part); type[++depth] = name; part = ""
        } else if (c == "}" || c == ";") {
          check(part); part = ""; if (c == "}") depth--
        } else part = part c
      }
      check(part)
      if (hit) print FILENAME ":" FNR ":" $0
    }'
}

small=$(grep -rnE 'pixelSize: ([0-9]|1[0-8])([^0-9.]|$)' --include='*.qml' . | grep -v '^\./theme/'; elements size)
[ -n "$small" ] && { report FAIL "literal font sizes under 19 px (use Theme.size*):"; echo "$small"; fail=1; } || report PASS "font sizes use tokens"

ring=$(grep -rnE 'activeFocus \? [0-9]' --include='*.qml' .)
[ -n "$ring" ] && { report FAIL "raw focus widths (use Theme.focusRing):"; echo "$ring"; fail=1; } || report PASS "focus widths use Theme.focusRing"

faint=$(elements faint)
[ -n "$faint" ] && { report FAIL "text in inkFaint (use inkMuted):"; echo "$faint"; fail=1; } || report PASS "no text in inkFaint"

schema=$(grep -rnE 'Settings\.value' --include='*.qml' ./primitives)
[ -n "$schema" ] && { report FAIL "primitives read Settings directly (pass properties):"; echo "$schema"; fail=1; } || report PASS "primitives take plain properties"

reads=$(grep -rnE '"/settings\.json"' --include='*.qml' . | grep -v '^\./services/Settings\.qml:')
[ -n "$reads" ] && { report FAIL "only services/Settings.qml opens settings.json:"; echo "$reads"; fail=1; } || report PASS "one reader of settings.json"

raw=$(grep -rnE 'border\.(width|color):|[^a-zA-Z]radius: *[0-9]' --include='*.qml' . | grep -vE '^\./(primitives/Toggle|primitives/Cell|drawings/Sun|drawings/SunArc)\.qml|height: ([0-9]+); radius:')
[ -n "$raw" ] && { report FAIL "raw borders or round corners (use Box and Rule):"; echo "$raw"; fail=1; } || report PASS "outlines use Box and Rule"

# Red fills: Cell kind "active", Button accent: true, a signal-coloured fill.
grep -rlE 'kind: "active"|accent: true|color: Theme\.signal' --include='*.qml' . | while read -r f; do
  n=$(grep -cE 'kind: "active"|accent: true|color: Theme\.signal' "$f")
  [ "$n" -gt 1 ] && report NOTE "$f has $n red fills or accents: check one per surface"
done
exit $fail

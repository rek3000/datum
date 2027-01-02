#!/usr/bin/env bash
# DATUM's login screen for greetd: preview, install, remove.
#   scripts/login.sh preview          print one frame at your terminal size
#   scripts/login.sh install          copy the screen and point greetd at it (sudo)
#   scripts/login.sh remove           put the backup back (sudo)
#   scripts/login.sh status           show what greetd runs now
# greetd reads /etc/greetd/config.toml; the old file is kept as config.toml.bak.
set -euo pipefail

repo="$(cd "$(dirname "${BASH_SOURCE[0]}")/.." && pwd)"
src="$repo/greet/datum-greet.py"
bin=/usr/local/bin/datum-greet
conf=/etc/greetd/config.toml

say() { printf '%s\n' "$*"; }
die() { say "error: $*" >&2; exit 1; }

frame() { # print one frame at the terminal size
  local cols rows
  cols=$(tput cols 2>/dev/null || echo 120)
  rows=$(tput lines 2>/dev/null || echo 40)
  python3 "$src" --frame "$cols" "$rows" "${1:-3.5}"
}

# Point the [default_session] command at datum-greet, keeping the greeter and
# its arguments after "--".
rewrite() { # rewrite <config file>
  python3 - "$1" <<'PY'
import re, sys
path = sys.argv[1]
text = open(path).read()
m = re.search(r'^command = "([^"]*)"', text, re.M)
if not m:
    sys.exit("no command line in " + path)
old = m.group(1)
tail = old.split("--", 1)[1].strip() if "--" in old else "tuigreet --time --asterisks"
new = "/usr/local/bin/datum-greet -- " + tail
out = text[:m.start()] + 'command = "%s"' % new + text[m.end():]
if out != text:
    open(path, "w").write(out)
print(("was: " + old) if old != new else "already: " + new)
PY
}

case "${1:-preview}" in
  preview) frame "${2:-3.5}" ;;
  status)
    [ -f $conf ] || die "no $conf"
    grep -n '^command' $conf || true ;;
  install)
    [ -f $src ] || die "missing $src"
    [ -f $conf ] || die "no $conf (greetd is not installed)"
    [ -f $conf.bak ] || sudo cp -p $conf $conf.bak
    sudo install -Dm 755 $src $bin
    tmp=$(mktemp)
    cp $conf $tmp
    rewrite $tmp
    sudo install -Dm 644 $tmp $conf
    rm -f $tmp
    say "installed $bin"
    say "greetd now runs: $(grep '^command' $conf)" ;;
  remove)
    [ -f $conf.bak ] || die "no backup at $conf.bak"
    sudo cp -p $conf.bak $conf
    sudo rm -f $bin
    say "restored $conf" ;;
  *) die "usage: scripts/login.sh preview|install|remove|status" ;;
esac

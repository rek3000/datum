#!/usr/bin/env bash
# Publish a version: ./scripts/release.sh 0.2.0
# First write its section in CHANGELOG.md. This sets shell/VERSION, commits, tags,
# pushes, and makes the GitHub release that `datum update` finds.
set -euo pipefail
cd "$(dirname "$0")/.."
v=${1:-}
die() { echo "error: $*" >&2; exit 1; }
[[ $v =~ ^[0-9]+\.[0-9]+\.[0-9]+$ ]] || die "give a version, for example 0.2.0"
[ "$(git symbolic-ref --short HEAD)" = main ] || die "not on main"
[ -z "$(git status --porcelain)" ] || die "commit your changes first"
git rev-parse -q --verify "refs/tags/v$v" >/dev/null && die "v$v exists"
# The version only goes up; the tag is what `datum update` compares.
old=$(cat shell/VERSION 2>/dev/null || echo 0.0.0)
[ "$(printf '%s\n%s\n' "$old" "$v" | sort -V | tail -1)" = "$v" ] && [ "$old" != "$v" ] || die "$v is not newer than the current $old"
# The release gate: lint, schema, drift and tests must pass before a tag exists.
make check || die "make check failed; no release made"
notes=$(awk -v h="## $v" 'index($0, h) == 1 { on = 1; next } /^## / { on = 0 } on' CHANGELOG.md)
[ -n "${notes//[[:space:]]/}" ] || die "CHANGELOG.md has no section for $v"
echo "$v" >shell/VERSION
git add shell/VERSION
git diff --cached --quiet || git commit -qm "release: $v"
git tag "v$v"   # plain tag: git clone --branch warns about annotated ones
git push -q --atomic origin main "v$v"
gh release create "v$v" --title "DATUM $v" --notes "$notes"

#!/usr/bin/env bash
# Get DATUM and install it on Arch Linux.
#   curl -fsSL https://datum.ratbase.workers.dev/install.sh | bash
#   ... | bash -s -- --yes      do not ask before installing packages
#   ... | bash -s -- --remove   undo the install, keep the packages and folder
# It clones the repo to ~/.local/share/datum (set DATUM_DIR to change that),
# then runs scripts/deps-arch.sh and install.sh from it. Run it again to update.
set -euo pipefail

die() { printf 'error: %s\n' "$*" >&2; exit 1; }

# Everything is in a function, so a download that stops early runs nothing.
main() {
  local url=https://github.com/rek3000/datum.git
  local data="${XDG_DATA_HOME:-$HOME/.local/share}" cfg="${XDG_CONFIG_HOME:-$HOME/.config}"
  local yes=() remove=0 dir a
  for a in "$@"; do
    case $a in
      --yes) yes=(--yes) ;;
      --remove) remove=1 ;;
      *) die "unknown option $a (use --yes or --remove)" ;;
    esac
  done
  [ "$(id -u)" != 0 ] || die "run this as your user, not as root"

  # An installed copy wins, so a second run updates it and does not add another.
  dir="${DATUM_DIR:-$data/datum}"
  if [ -L "$cfg/hypr/datum" ] && [ -f "$cfg/hypr/datum/../install.sh" ]; then
    dir=$(cd -P "$cfg/hypr/datum/.." && pwd)
  fi

  if [ $remove = 1 ]; then
    [ -f "$dir/install.sh" ] || die "no DATUM found in $dir"
    "$dir/install.sh" --remove
    echo "The folder $dir is still there. Delete it if you do not need it."
    return
  fi

  command -v pacman >/dev/null || die "this installer is for Arch Linux. For other systems see https://github.com/rek3000/datum#install"
  # -Syu, not -Sy: Arch does not support installing onto an outdated system.
  command -v git >/dev/null || sudo pacman -Syu --needed ${yes:+--noconfirm} git

  if [ -d "$dir/.git" ]; then
    echo "Updating $dir"
    git -C "$dir" pull -q --ff-only || die "could not update $dir; look at it with: git -C $dir status"
  else
    [ ! -e "$dir" ] || die "$dir exists and is not a git clone; move it away or set DATUM_DIR"
    echo "Cloning DATUM to $dir"
    git clone -q --depth 1 "$url" "$dir"
  fi

  "$dir/scripts/deps-arch.sh" "${yes[@]}"
  "$dir/install.sh"
  echo "DATUM is in $dir. Keep that folder: the installed files are links to it."
}

# With "curl | bash" the script itself is on stdin, so questions from pacman
# and sudo must read from the terminal.
if { : </dev/tty; } 2>/dev/null; then main "$@" </dev/tty; else main "$@" </dev/null; fi

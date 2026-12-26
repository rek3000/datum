#!/usr/bin/env bash
# Get DATUM and install it on Arch Linux.
#   curl -fsSL https://datum.ratbase.workers.dev/install.sh | bash
#   ... | bash -s -- --dir PATH   put DATUM in this folder (or set DATUM_DIR)
#   ... | bash -s -- --yes        ask nothing
#   ... | bash -s -- --remove     undo the install, keep the packages and folder
# It asks for the folder, clones the repo there, then runs scripts/deps-arch.sh
# and install.sh from it. Run it again, or `datum update`, to update.
set -euo pipefail

die() { printf 'error: %s\n' "$*" >&2; exit 1; }

# Everything is in a function, so a download that stops early runs nothing.
main() {
  local url=https://github.com/rek3000/datum.git
  local data="${XDG_DATA_HOME:-$HOME/.local/share}" cfg="${XDG_CONFIG_HOME:-$HOME/.config}"
  local yes=() remove=0 dir="${DATUM_DIR:-}" installed="" suggested answer="" version
  while [ $# -gt 0 ]; do
    case $1 in
      --yes) yes=(--yes) ;;
      --remove) remove=1 ;;
      --dir) [ -n "${2:-}" ] || die "--dir needs a folder"; dir=$2; shift ;;
      --dir=?*) dir=${1#--dir=} ;;
      *) die "unknown option $1 (use --dir PATH, --yes or --remove)" ;;
    esac
    shift
  done
  [ "$(id -u)" != 0 ] || die "run this as your user, not as root"

  if [ -L "$cfg/hypr/datum" ] && [ -f "$cfg/hypr/datum/../install.sh" ]; then
    installed=$(cd -P "$cfg/hypr/datum/.." && pwd)
  fi

  if [ $remove = 1 ]; then
    dir=${installed:-${dir:-$data/datum}}
    [ -f "$dir/install.sh" ] || die "no DATUM found in $dir"
    "$dir/install.sh" --remove
    echo "The folder $dir is still there. Delete it if you do not need it."
    return
  fi

  # A folder that you name always wins. If not, suggest the copy in use, so a
  # second run updates it and does not add another.
  if [ -z "$dir" ]; then
    suggested=${installed:-$data/datum}
    if [ -t 0 ] && [ ${#yes[@]} = 0 ]; then
      [ -z "$installed" ] || echo "DATUM is installed in $installed"
      read -rp "Folder for DATUM [$suggested]: " answer || true
    fi
    dir=${answer:-$suggested}
  fi
  case $dir in "~") dir=$HOME ;; "~/"*) dir=$HOME/${dir#"~/"} ;; esac
  dir=$(realpath -m -- "$dir")

  command -v pacman >/dev/null || die "this installer is for Arch Linux. For other systems see https://github.com/rek3000/datum#install"
  # -Syu, not -Sy: Arch does not support installing onto an outdated system.
  command -v git >/dev/null || sudo pacman -Syu --needed ${yes:+--noconfirm} git

  if [ -d "$dir/.git" ] && [ -f "$dir/hypr/init.lua" ]; then
    echo "Updating $dir"
    if [ -x "$dir/scripts/update.sh" ]; then "$dir/scripts/update.sh" --source || die "could not update $dir"
    else git -C "$dir" pull -q --ff-only || die "could not update $dir; look at it with: git -C $dir status"; fi
  else
    if [ -f "$dir" ] || [ -n "$(ls -A "$dir" 2>/dev/null)" ]; then
      die "$dir is not empty and is not DATUM; use another folder, for example $dir/datum"
    fi
    # The newest version (tag vX.Y.Z), or the main branch when there is none.
    version=$(git ls-remote --tags --refs "$url" | sed -nE 's#.*refs/tags/(v[0-9]+\.[0-9]+\.[0-9]+)$#\1#p' | sort -V | tail -1)
    echo "Cloning DATUM ${version:-main} to $dir"
    git -c advice.detachedHead=false clone -q --depth 1 ${version:+--branch "$version"} "$url" "$dir"
  fi

  "$dir/scripts/deps-arch.sh" "${yes[@]}"
  "$dir/install.sh"
  if [ -n "$installed" ] && [ "$installed" != "$dir" ]; then echo "The old copy in $installed is not used now."; fi
  echo "DATUM is in $dir. Keep that folder: the installed files are links to it."
}

# With "curl | bash" the script itself is on stdin, so questions from pacman
# and sudo must read from the terminal.
if { : </dev/tty; } 2>/dev/null; then main "$@" </dev/tty; else main "$@" </dev/null; fi

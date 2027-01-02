#!/usr/bin/env bash
# Install what DATUM needs on Arch Linux and distributions based on it.
#   ./scripts/deps-arch.sh             install the missing packages
#   ./scripts/deps-arch.sh --optional  also the optional ones
#   ./scripts/deps-arch.sh --list      print what is missing, change nothing
#   ./scripts/deps-arch.sh --yes       do not ask (for scripts)
# Repo packages come from pacman, the two Geist fonts from the AUR (yay, paru,
# or makepkg when neither is there). Run it as your user: it calls sudo.
set -euo pipefail

need=(
  hyprland quickshell hyprland-guiutils xdg-desktop-portal-hyprland xorg-xwayland
  qt6-wayland qt6-svg                             # shell on Wayland, SVG icons
  pipewire pipewire-pulse wireplumber             # audio
  networkmanager upower brightnessctl ddcutil     # network, battery, brightness
  wl-clipboard cliphist fd grim jq libnotify      # launcher, clipboard, screenshots
  xdg-utils pciutils procps-ng
  gcc make pkgconf wayland                        # builds ctm/ and apps/ at first start
  rust                                            # builds datumctl (settings, look, generators)
  fontconfig
)
aur=(otf-geist otf-geist-mono)
aur_base=geist-font     # the AUR repo that builds both
optional=(
  ghostty                     # terminal for shell commands in the launcher
  bluez bluez-utils           # Bluetooth page
  power-profiles-daemon       # power profiles
  fcitx5 fcitx5-configtool    # input method
  spectacle                   # annotate a screenshot
)
agents=(polkit-kde-agent hyprpolkitagent polkit-gnome)   # one is enough

list=0 yes=()
for a in "$@"; do
  case $a in
    --optional) need+=("${optional[@]}") ;;
    --list) list=1 ;;
    --yes) yes=(--noconfirm) ;;
    -h|--help) sed -n '2,8s/^# \{0,1\}//p' "$0"; exit 0 ;;
    *) echo "unknown option: $a" >&2; exit 2 ;;
  esac
done

command -v pacman >/dev/null || { echo "pacman not found: this script is for Arch Linux. README.md lists the packages." >&2; exit 1; }
if [ "$(id -u)" = 0 ]; then echo "run this as your user, not as root (makepkg refuses root)" >&2; exit 1; fi

[ -n "$(pacman -Qq "${agents[@]}" 2>/dev/null || true)" ] || need+=(hyprpolkitagent)

# pacman -T prints what is not satisfied. It accepts packages that provide a
# name, so hyprland-git counts as hyprland.
mapfile -t miss < <(pacman -T "${need[@]}" || true)
mapfile -t miss_aur < <(pacman -T "${aur[@]}" || true)

if [ ${#miss[@]} = 0 ] && [ ${#miss_aur[@]} = 0 ]; then echo "Nothing to install."; exit 0; fi
[ ${#miss[@]} = 0 ] || echo "From the repos: ${miss[*]}"
[ ${#miss_aur[@]} = 0 ] || echo "From the AUR:   ${miss_aur[*]}"
if [ $list = 1 ]; then exit 0; fi

# -Syu, not -Sy: Arch does not support installing onto an outdated system.
[ ${#miss[@]} = 0 ] || sudo pacman -Syu --needed "${yes[@]}" "${miss[@]}"

if [ ${#miss_aur[@]} != 0 ]; then
  helper=$(command -v yay || command -v paru || true)
  if [ -n "$helper" ]; then
    "$helper" -S --needed "${yes[@]}" "${miss_aur[@]}"
  else
    sudo pacman -S --needed "${yes[@]}" base-devel git
    tmp=$(mktemp -d)
    trap 'rm -rf "$tmp"' EXIT
    git clone -q --depth 1 "https://aur.archlinux.org/$aur_base.git" "$tmp/$aur_base"
    cd "$tmp/$aur_base"
    makepkg -s "${yes[@]}"
    # The repo builds more packages than these. Install only what is missing.
    files=()
    for p in "${miss_aur[@]}"; do
      while read -r f; do [[ ${f##*/} =~ ^$p-[0-9] ]] && files+=("$f"); done < <(makepkg --packagelist)
    done
    sudo pacman -U --needed "${yes[@]}" "${files[@]}"
    cd - >/dev/null
  fi
fi

systemctl is-enabled -q NetworkManager 2>/dev/null ||
  echo "Note: NetworkManager is not enabled. The network panel needs it: sudo systemctl enable --now NetworkManager"
echo "Done. Next: ./install.sh"

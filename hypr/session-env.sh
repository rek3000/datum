# Sourced from ~/.zprofile (Ly runs the login shell before starting the session).
# Hyprland reads these before its config, so they cannot live in hyprland.lua.
# Only acts when the session being started is Hyprland; Plasma is untouched.

# One-shot Plasma handoff from the session menu ("Switch to Plasma"). Ly can
# only start the session it saved, and its save file is root-owned, so the
# menu leaves a flag and this login starts Plasma instead of Hyprland. The
# flag is used once and only if it is under 10 minutes old.
_f="${XDG_STATE_HOME:-$HOME/.local/state}/datum/next-session"
# Only before a compositor runs: a login shell opened inside a running
# session (terminal, ssh) must never start Plasma.
if [ "$XDG_SESSION_DESKTOP" = "Hyprland" ] && [ -z "$WAYLAND_DISPLAY" ] \
   && [ -z "$HYPRLAND_INSTANCE_SIGNATURE" ] && [ -f "$_f" ]; then
  _fresh=$(find "$_f" -mmin -10 2>/dev/null)
  _want=$(cat "$_f" 2>/dev/null)
  rm -f "$_f"
  if [ -n "$_fresh" ] && [ "$_want" = plasma ] && [ -x /usr/bin/startplasma-wayland ]; then
    export XDG_SESSION_DESKTOP=KDE XDG_CURRENT_DESKTOP=KDE DESKTOP_SESSION=plasma
    exec /usr/lib/plasma-dbus-run-session-if-needed /usr/bin/startplasma-wayland
  fi
fi
unset _f _fresh _want

if [ "$XDG_SESSION_DESKTOP" = "Hyprland" ] && [ -z "$AQ_DRM_DEVICES" ]; then
  # Render on the RX 5500M (PCI 0000:03:00.0), which drives HDMI-A-1, and keep
  # the Vega iGPU (0000:07:00.0) for eDP-1. Card numbers can change between
  # boots, so resolve them from stable PCI paths. The by-path names contain
  # ':', which is AQ_DRM_DEVICES' separator, hence readlink.
  _d=$(readlink -f /dev/dri/by-path/pci-0000:03:00.0-card 2>/dev/null)
  _i=$(readlink -f /dev/dri/by-path/pci-0000:07:00.0-card 2>/dev/null)
  if [ -c "$_d" ]; then
    if [ -c "$_i" ]; then export AQ_DRM_DEVICES="$_d:$_i"; else export AQ_DRM_DEVICES="$_d"; fi
  fi
  unset _d _i
fi

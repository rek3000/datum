# Sourced from ~/.zprofile (Ly runs the login shell before starting the session).
# Hyprland reads these before its config, so they cannot live in hyprland.lua.
# Only acts when the session being started is Hyprland; Plasma is untouched.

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

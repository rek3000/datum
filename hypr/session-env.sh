# Sourced from the login shell profile (see install.sh), before Hyprland starts.
# Hyprland reads some variables before its config, for example AQ_DRM_DEVICES
# (graphics card order), so they cannot live in hyprland.lua.
# Put them in ~/.config/datum/session-env.sh. Without that file, Hyprland picks
# the graphics card itself. Acts only in a Hyprland session.
if [ "${XDG_SESSION_DESKTOP:-}" = "Hyprland" ] && [ -r "${XDG_CONFIG_HOME:-$HOME/.config}/datum/session-env.sh" ]; then
  . "${XDG_CONFIG_HOME:-$HOME/.config}/datum/session-env.sh"
fi

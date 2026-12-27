-- Processes started once per Hyprland session. Each optional program starts
-- only when it is installed.
hl.on("hyprland.start", function ()
  -- Push the session variables to D-Bus and systemd activated services
  -- (portals, ksecretd) before anything asks for a secret, so no D-Bus service
  -- starts with a stale environment (that crashed the kwallet portal once).
  -- With kwallet-pam: unlock kdewallet with the login password that PAM
  -- captured. Plasma runs this helper itself, other sessions must.
  local envs = "WAYLAND_DISPLAY XDG_CURRENT_DESKTOP KDE_SESSION_VERSION QT_QPA_PLATFORMTHEME QT_QPA_PLATFORM XDG_CONFIG_DIRS HYPRLAND_INSTANCE_SIGNATURE QT_IM_MODULES XMODIFIERS SDL_IM_MODULE"
  hl.exec_cmd("dbus-update-activation-environment --systemd " .. envs .. "; [ -x /usr/lib/pam_kwallet_init ] && /usr/lib/pam_kwallet_init")

  -- Input method daemon (see env.lua).
  hl.exec_cmd("command -v fcitx5 >/dev/null && exec fcitx5 -d --replace")

  -- Authentication dialogs: the first agent found.
  hl.exec_cmd([[for a in /usr/lib/polkit-kde-authentication-agent-1 /usr/lib/hyprpolkitagent/hyprpolkitagent /usr/lib/hyprpolkitagent \
    /usr/lib/polkit-gnome/polkit-gnome-authentication-agent-1; do [ -f "$a" ] && [ -x "$a" ] && exec "$a"; done]])

  -- The DATUM shell (~/.config/quickshell/datum links to shell/).
  -- run-shell.sh restarts it if it exits, so a crash while locked is
  -- recovered: the new instance finds $XDG_RUNTIME_DIR/datum-locked and
  -- locks again. It also picks the renderer (see the script).
  hl.exec_cmd((os.getenv("XDG_CONFIG_HOME") or (os.getenv("HOME") .. "/.config")) .. "/hypr/datum/run-shell.sh")
end)

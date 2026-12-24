-- Processes started once per Hyprland session.
hl.on("hyprland.start", function ()
  -- Push the session variables to D-Bus and systemd activated services
  -- (portals, ksecretd) before anything asks for a secret.
  -- Everything else waits for this, so no D-Bus service starts with a stale
  -- environment (that crashed the kwallet portal on the first login).
  local envs = "WAYLAND_DISPLAY XDG_CURRENT_DESKTOP KDE_SESSION_VERSION QT_QPA_PLATFORMTHEME QT_QPA_PLATFORM HYPRLAND_INSTANCE_SIGNATURE QT_IM_MODULES XMODIFIERS SDL_IM_MODULE"
  -- Unlock kdewallet with the login password. pam_kwallet5 in /etc/pam.d/ly
  -- captured it at login; Plasma runs this helper itself, other sessions must.
  hl.exec_cmd("dbus-update-activation-environment --systemd " .. envs .. " && /usr/lib/pam_kwallet_init")

  -- Input method daemon (see env.lua).
  hl.exec_cmd("fcitx5 -d --replace")

  -- Authentication dialogs (Plasma's agent, shared with the Plasma session).
  hl.exec_cmd("/usr/lib/polkit-kde-authentication-agent-1")

  -- The DATUM shell (~/.config/quickshell/datum links to shell/).
  -- run-shell.sh restarts it if it exits, so a crash while locked is
  -- recovered: the new instance finds $XDG_RUNTIME_DIR/datum-locked and
  -- locks again. It also picks the renderer (see the script).
  hl.exec_cmd(os.getenv("HOME") .. "/.config/hypr/datum/run-shell.sh")
end)

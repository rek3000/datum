-- Processes started once per Hyprland session.
hl.on("hyprland.start", function ()
  -- Push the session variables to D-Bus and systemd activated services
  -- (portals, ksecretd) before anything asks for a secret.
  hl.exec_cmd("dbus-update-activation-environment --systemd WAYLAND_DISPLAY XDG_CURRENT_DESKTOP KDE_SESSION_VERSION QT_QPA_PLATFORMTHEME HYPRLAND_INSTANCE_SIGNATURE")

  -- Unlock kdewallet with the login password. pam_kwallet5 in /etc/pam.d/ly
  -- captured it at login; Plasma runs this helper itself, other sessions must.
  hl.exec_cmd("/usr/lib/pam_kwallet_init")

  -- Authentication dialogs. Replaced by the DATUM polkit agent in M3.
  hl.exec_cmd("/usr/lib/polkit-kde-authentication-agent-1")

  -- The DATUM shell (~/.config/quickshell/datum links to shell/).
  hl.exec_cmd("qs -c datum")
end)

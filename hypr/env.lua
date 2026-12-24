-- Session environment. Session-specific variables live here, never in
-- ~/.config/environment.d, so Plasma sessions are not affected.

-- Chromium and Electron scan XDG_CURRENT_DESKTOP left to right, skip
-- "Hyprland", match "KDE", and use kwallet6: the same secrets as in Plasma.
hl.env("XDG_CURRENT_DESKTOP", "Hyprland:KDE")
hl.env("KDE_SESSION_VERSION", "6")

-- Hyprland warns "XDG_CURRENT_DESKTOP ... seems to be managed externally"
-- whenever the value is not plain "Hyprland". The override above is on
-- purpose (Electron apps without flags need "KDE" to pick kwallet instead of
-- plaintext storage), so turn the check off.
hl.config({ misc = { disable_xdg_env_checks = true } })

-- Qt apps use Plasma's platform theme, so fonts, icons and colors match
-- whatever is set in Plasma System Settings.
hl.env("QT_QPA_PLATFORMTHEME", "kde")

-- Qt services started by D-Bus (ksecretd's portal, kwalletd6) otherwise try
-- xcb first and crash because libxcb-cursor is not installed.
hl.env("QT_QPA_PLATFORM", "wayland;xcb")

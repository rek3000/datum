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

-- Input method (fcitx5 with Bamboo for Vietnamese). Plasma starts fcitx5
-- through KWin's virtual keyboard setting; Hyprland starts it in autostart.lua.
-- Wayland-native GTK and Qt apps talk to fcitx5 over text-input-v3; these
-- variables cover Qt's fallback, XWayland apps and SDL games. GTK_IM_MODULE is
-- left unset on purpose: on Wayland it would bypass text-input-v3.
hl.env("QT_IM_MODULES", "wayland;fcitx")
hl.env("XMODIFIERS", "@im=fcitx")
hl.env("SDL_IM_MODULE", "fcitx")

-- Cursor, as in Plasma (kcminputrc [Mouse]: cursorTheme=Hackneyed,
-- cursorSize=36). Hackneyed is an XCursor theme, so Hyprland and apps load it
-- through the XCURSOR variables.
hl.env("XCURSOR_THEME", "Hackneyed")
hl.env("XCURSOR_SIZE", "36")
hl.env("HYPRCURSOR_SIZE", "36")

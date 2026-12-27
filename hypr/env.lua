-- Session environment. Session-specific variables live here, never in
-- ~/.config/environment.d, so other desktop sessions are not affected.
-- Each group applies only when the software it is for is installed.
local function exists(path)
  local f = io.open(path, "r")
  if f then f:close() end
  return f ~= nil
end

-- Hyprland warns when XDG_CURRENT_DESKTOP is not plain "Hyprland". The change
-- below is on purpose, so the check is off.
hl.config({ misc = { disable_xdg_env_checks = true } })

-- With KWallet: Chromium and Electron scan XDG_CURRENT_DESKTOP left to right,
-- skip "Hyprland", match "KDE", and use kwallet6: the same secrets as in
-- Plasma. Electron apps without flags would use plaintext storage otherwise.
if exists("/usr/bin/ksecretd") then
  hl.env("XDG_CURRENT_DESKTOP", "Hyprland:KDE")
  hl.env("KDE_SESSION_VERSION", "6")
end

-- With Plasma: Qt apps use its platform theme, so fonts, icons and colors
-- match Plasma System Settings.
if exists("/usr/lib/qt6/plugins/platformthemes/KDEPlasmaPlatformTheme6.so") then
  hl.env("QT_QPA_PLATFORMTHEME", "kde")
end

-- Colors for Qt and KDE apps in DATUM's mode (apps/apply.sh). This folder holds
-- a kdeglobals that only this session sees. A config reload runs this again.
local xdg = (os.getenv("XDG_STATE_HOME") or (os.getenv("HOME") .. "/.local/state")) .. "/datum/xdg"
local dirs = os.getenv("XDG_CONFIG_DIRS") or ""
if not (dirs .. ":"):find(xdg .. ":", 1, true) then
  hl.env("XDG_CONFIG_DIRS", xdg .. ":" .. (dirs ~= "" and dirs or "/etc/xdg"))
end

-- Qt services started by D-Bus (ksecretd's portal, kwalletd6) otherwise try
-- xcb first and crash when libxcb-cursor is not installed.
hl.env("QT_QPA_PLATFORM", "wayland;xcb")

-- With fcitx5 (input method, started in autostart.lua): Wayland-native GTK and
-- Qt apps talk to it over text-input-v3. These variables cover Qt's fallback,
-- XWayland apps and SDL games. GTK_IM_MODULE is left unset on purpose: on
-- Wayland it would bypass text-input-v3.
if exists("/usr/bin/fcitx5") then
  hl.env("QT_IM_MODULES", "wayland;fcitx")
  hl.env("XMODIFIERS", "@im=fcitx")
  hl.env("SDL_IM_MODULE", "fcitx")
end

-- Binds with a description can be changed in Settings > Shortcuts
-- (keys.lua applies the overrides).
local keys = require("datum.keys")

-- Logging out takes three modifiers plus Escape, then a confirm dialog, so it
-- cannot happen by accident. (The stock Super+M exit is disabled in hyprland.lua.)
local logout = [[
choice=$(hyprland-dialog --title "Log out" --apptitle "Log out of Hyprland?" \
  --text "Open windows will close. You return to the login screen." \
  --buttons "Cancel;Log out")
[ "$choice" = "Log out" ] && hyprctl dispatch 'hl.dsp.exit()'
]]
keys.bind("SUPER + CTRL + SHIFT + Escape", hl.dsp.exec_cmd(logout), { description = "Log out of Hyprland (asks first)" })

-- Lock now. The shell owns the lock screen (shell/lock/).
-- Session menu: lock, suspend, log out, reboot, shut down.
-- Every item that closes apps needs a second Enter.
keys.bind("SUPER + Escape", hl.dsp.exec_cmd("qs -c datum ipc call session toggle"), { description = "DATUM session menu" })

keys.bind("SUPER + L", hl.dsp.exec_cmd("qs -c datum ipc call lock lock"), { description = "Lock the screen" })

-- Real fullscreen, over the bar. Press again to go back.
keys.bind("SUPER + F", hl.dsp.window.fullscreen({ mode = "fullscreen", action = "toggle" }), { description = "Fullscreen the active window" })

-- Launcher, macOS Spotlight style. Super+R (in hyprland.lua) opens it too.
keys.bind("SUPER + Space", hl.dsp.exec_cmd("qs -c datum ipc call launcher toggle"), { description = "DATUM launcher" })
-- Screenshots (shell/shot/), with Spectacle's keys. After a capture an
-- options card offers save, save as, copy, copy path, annotate and open;
-- the image is already on the clipboard.
local shot = function(mode) return hl.dsp.exec_cmd("qs -c datum ipc call screenshot " .. mode) end
keys.bind("Print", shot("pick"), { description = "Screenshot: choose region, window or screen" })
keys.bind("SUPER + SHIFT + Print", shot("region"), { description = "Screenshot of a region" })
keys.bind("SUPER + Print", shot("window"), { description = "Screenshot of the active window" })
keys.bind("SUPER + CTRL + Print", shot("cursor"), { description = "Screenshot of the window under the pointer" })
keys.bind("ALT + Print", shot("screen"), { description = "Screenshot of the current monitor" })
keys.bind("SHIFT + Print", shot("all"), { description = "Screenshot of all monitors" })

-- Launcher straight into a mode: files (/), settings (:), clipboard (#).
keys.bind("SUPER + slash", hl.dsp.exec_cmd("qs -c datum ipc call launcher query /"), { description = "Launcher: search files" })
keys.bind("SUPER + semicolon", hl.dsp.exec_cmd("qs -c datum ipc call launcher query :"), { description = "Launcher: settings and actions" })
-- Super+V stays the user's float toggle (hyprland.lua), so history is Super+Shift+V.
keys.bind("SUPER + SHIFT + V", hl.dsp.exec_cmd("qs -c datum ipc call launcher query '#'"), { description = "Clipboard history" })

-- Overview is Super+W and Super+Tab is the previous workspace, as in dwm
-- (hypr/workspaces.lua).

-- DATUM Settings app (one window; a second press switches to it).
keys.bind("SUPER + comma", hl.dsp.exec_cmd(os.getenv("HOME") .. "/.local/bin/datum settings"), { description = "DATUM Settings" })

-- Power profile: Saver, Balanced, Performance in turn. The OSD shows which.
keys.bind("SUPER + B", hl.dsp.exec_cmd("qs -c datum ipc call osd profile"), { description = "Next power profile" })

-- Logging out takes three modifiers plus Escape, then a confirm dialog, so it
-- cannot happen by accident. (The stock Super+M exit is disabled in hyprland.lua.)
local logout = [[
choice=$(hyprland-dialog --title "Log out" --apptitle "Log out of Hyprland?" \
  --text "Open windows will close. You return to the Ly login screen." \
  --buttons "Cancel;Log out")
[ "$choice" = "Log out" ] && hyprctl dispatch 'hl.dsp.exit()'
]]
hl.bind("SUPER + CTRL + SHIFT + Escape", hl.dsp.exec_cmd(logout), { description = "Log out of Hyprland (asks first)" })

-- Lock now. The shell owns the lock screen (shell/lock/).
-- Session menu: lock, suspend, log out, reboot, shut down.
-- Every item that closes apps needs a second Enter.
hl.bind("SUPER + Escape", hl.dsp.exec_cmd("qs -c datum ipc call session toggle"), { description = "DATUM session menu" })

hl.bind("SUPER + L", hl.dsp.exec_cmd("qs -c datum ipc call lock lock"), { description = "Lock the screen" })

-- Launcher, macOS Spotlight style. Super+R (in hyprland.lua) opens it too.
hl.bind("SUPER + Space", hl.dsp.exec_cmd("qs -c datum ipc call launcher toggle"), { description = "DATUM launcher" })
-- Screenshots (shell/shot/): Print drags a region, Shift+Print takes the
-- focused monitor. Saved to ~/Pictures/Screenshots and copied.
hl.bind("Print", hl.dsp.exec_cmd("qs -c datum ipc call screenshot region"), { description = "Screenshot of a region" })
hl.bind("SHIFT + Print", hl.dsp.exec_cmd("qs -c datum ipc call screenshot screen"), { description = "Screenshot of the focused screen" })

-- Launcher straight into a mode: files (/), settings (:), clipboard (#).
hl.bind("SUPER + slash", hl.dsp.exec_cmd("qs -c datum ipc call launcher query /"), { description = "Launcher: search files" })
hl.bind("SUPER + semicolon", hl.dsp.exec_cmd("qs -c datum ipc call launcher query :"), { description = "Launcher: settings and actions" })
-- Super+V stays the user's float toggle (hyprland.lua), so history is Super+Shift+V.
hl.bind("SUPER + SHIFT + V", hl.dsp.exec_cmd("qs -c datum ipc call launcher query '#'"), { description = "Clipboard history" })

-- Overview is Super+W and Super+Tab is the previous workspace, as in dwm
-- (hypr/workspaces.lua).

-- DATUM Settings app (one window; a second press switches to it).
hl.bind("SUPER + comma", hl.dsp.exec_cmd(os.getenv("HOME") .. "/.local/bin/datum settings"), { description = "DATUM Settings" })

-- Power profile: Saver, Balanced, Performance in turn. The OSD shows which.
hl.bind("SUPER + B", hl.dsp.exec_cmd("qs -c datum ipc call osd profile"), { description = "Next power profile" })

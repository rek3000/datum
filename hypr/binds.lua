-- Logging out takes three modifiers plus Escape, then a confirm dialog, so it
-- cannot happen by accident. (The stock Super+M exit is disabled in hyprland.lua.)
local logout = [[
choice=$(hyprland-dialog --title "Log out" --apptitle "Log out of Hyprland?" \
  --text "Open windows will close. You return to the Ly login screen." \
  --buttons "Cancel;Log out")
[ "$choice" = "Log out" ] && hyprctl dispatch 'hl.dsp.exit()'
]]
hl.bind("SUPER + CTRL + SHIFT + Escape", hl.dsp.exec_cmd(logout))

-- Lock now. The shell owns the lock screen (shell/lock/).
-- Session menu: lock, suspend, log out, reboot, shut down.
-- Every item that closes apps needs a second Enter.
hl.bind("SUPER + Escape", hl.dsp.exec_cmd("qs -c datum ipc call session toggle"))

hl.bind("SUPER + L", hl.dsp.exec_cmd("qs -c datum ipc call lock lock"))

-- Launcher, macOS Spotlight style. Super+R (in hyprland.lua) opens it too.
hl.bind("SUPER + Space", hl.dsp.exec_cmd("qs -c datum ipc call launcher toggle"))
-- Screenshots (shell/shot/): Print drags a region, Shift+Print takes the
-- focused monitor. Saved to ~/Pictures/Screenshots and copied.
hl.bind("Print", hl.dsp.exec_cmd("qs -c datum ipc call screenshot region"))
hl.bind("SHIFT + Print", hl.dsp.exec_cmd("qs -c datum ipc call screenshot screen"))

-- Launcher straight into a mode: files (/) or settings (:).
hl.bind("SUPER + slash", hl.dsp.exec_cmd("qs -c datum ipc call launcher query /"))
hl.bind("SUPER + semicolon", hl.dsp.exec_cmd("qs -c datum ipc call launcher query :"))

-- DATUM Settings app (one window; a second press switches to it).
hl.bind("SUPER + comma", hl.dsp.exec_cmd(os.getenv("HOME") .. "/.local/bin/datum settings"))

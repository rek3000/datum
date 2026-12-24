-- Logging out takes three modifiers plus Escape, then a confirm dialog, so it
-- cannot happen by accident. (The stock Super+M exit is disabled in hyprland.lua.)
local logout = [[
choice=$(hyprland-dialog --title "Log out" --apptitle "Log out of Hyprland?" \
  --text "Open windows will close. You return to the Ly login screen." \
  --buttons "Cancel;Log out")
[ "$choice" = "Log out" ] && hyprctl dispatch 'hl.dsp.exit()'
]]
hl.bind("SUPER + CTRL + SHIFT + Escape", hl.dsp.exec_cmd(logout))

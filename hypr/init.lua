-- DATUM for Hyprland. Loaded from ~/.config/hypr/hyprland.lua by install.sh:
--   pcall(require, "datum")
-- ~/.config/hypr/datum is a symlink to this directory. Each module is a
-- separate require, so an error in one does not stop the others.
require("datum.env")
require("datum.monitors")
require("datum.quiet")
require("datum.autostart")
require("datum.input")
require("datum.look")
require("datum.binds")
require("datum.lock")

-- Overrides written by DATUM Settings, loaded last so they win:
-- hypr-input.lua (Input page), hypr-startup.lua (Startup page).
local state = (os.getenv("XDG_STATE_HOME") or (os.getenv("HOME") .. "/.local/state")) .. "/datum/"
for _, name in ipairs({ "hypr-input.lua", "hypr-startup.lua" }) do
  local f = io.open(state .. name, "r")
  if f then f:close(); local ok, err = pcall(dofile, state .. name)
    if not ok then hl.notification.create({ text = "DATUM: " .. name .. ": " .. tostring(err), timeout = 10000 }) end
  end
end

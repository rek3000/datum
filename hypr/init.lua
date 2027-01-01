-- DATUM for Hyprland. Loaded from ~/.config/hypr/hyprland.lua by install.sh:
--   pcall(require, "datum")
-- ~/.config/hypr/datum is a symlink to this directory. Each module is a
-- separate require, so an error in one does not stop the others.
require("datum.env")
require("datum.quiet")
require("datum.autostart")
require("datum.input")
require("datum.look")
require("datum.binds")
require("datum.workspaces")
require("datum.focus")
require("datum.lock")
require("datum.idle")

-- Settings for this computer only: ~/.config/datum/local.lua, any Hyprland Lua.
-- After the defaults, so it wins. Before monitors, because the first matching
-- monitor rule wins.
do
  local path = (os.getenv("XDG_CONFIG_HOME") or (os.getenv("HOME") .. "/.config")) .. "/datum/local.lua"
  local f = io.open(path, "r")
  if f then f:close(); local ok, err = pcall(dofile, path)
    if not ok then hl.notification.create({ text = "DATUM: local.lua: " .. tostring(err), timeout = 10000 }) end
  end
end
require("datum.monitors")

-- Window decoration v3, opt-in: `datum decoration tab` writes the state file
-- below, `datum decoration border` removes it. Border only is the default.
do
  local f = io.open(((os.getenv("XDG_STATE_HOME") or (os.getenv("HOME") .. "/.local/state")) .. "/datum/decoration"), "r")
  local style = f and f:read("l"); if f then f:close() end
  if style == "tab" then
    local ok, tab = pcall(require, "datum.tab")
    -- tab.lua returns no table on a Hyprland without hl.decoration.
    if ok and type(tab) == "table" then tab.register("datum_tab", { csd = false }) end
  end
end

-- Overrides written by DATUM Settings, loaded last so they win:
-- hypr-input.lua (Input page), hypr-startup.lua (Startup page).
local state = (os.getenv("XDG_STATE_HOME") or (os.getenv("HOME") .. "/.local/state")) .. "/datum/"
for _, name in ipairs({ "hypr-input.lua", "hypr-startup.lua" }) do
  local f = io.open(state .. name, "r")
  if f then f:close(); local ok, err = pcall(dofile, state .. name)
    if not ok then hl.notification.create({ text = "DATUM: " .. name .. ": " .. tostring(err), timeout = 10000 }) end
  end
end

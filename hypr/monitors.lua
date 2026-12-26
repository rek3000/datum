-- Monitors. Works with any screen: preferred mode, automatic place and scale.
-- To change a screen, use the display panel or Settings > Displays, or put
-- hl.monitor rules in ~/.config/datum/local.lua (init.lua loads it first).
-- Hyprland merges the rules for one output, and the last value wins.

-- Every other screen.
hl.monitor({ output = "", mode = "preferred", position = "auto", scale = "auto" })

-- Layout kept from the DATUM display panel or Settings, if any.
local state = (os.getenv("XDG_STATE_HOME") or (os.getenv("HOME") .. "/.local/state")) .. "/datum/monitors.lua"
local function kept()
  local f = io.open(state, "r")
  if not f then return "" end
  local text = f:read("a"); f:close()
  return text
end
if kept() ~= "" then pcall(dofile, state) end

-- Never leave the computer without a screen. When the last screen goes away
-- (an unplugged cable, a dock), turn on the ones that the kept layout has off
-- or uses as a mirror. When another screen comes back, use the kept layout again.
local started = require("datum.started")
local rescued = {}
local function check()
  local own, on = 0, 0
  for _, m in ipairs(hl.get_monitors()) do
    if m.name ~= "FALLBACK" then
      on = on + 1
      if not rescued[m.name] then own = own + 1 end
    end
  end
  if on == 0 then
    for line in kept():gmatch("[^\n]+") do
      local name = line:match('output = "([^"]+)"')
      if name and (line:find("disabled = true", 1, true) or line:match('mirror = "[^"]')) then
        rescued[name] = true
        hl.monitor({ output = name, disabled = false, mode = "preferred", position = "auto", scale = "auto", mirror = "" })
      end
    end
  elseif own > 0 and next(rescued) then
    rescued = {}
    pcall(dofile, state)
  end
end
-- Wait a moment, because a mode change removes and adds a screen.
local function soon() if started() then hl.timer(check, { timeout = 700, type = "oneshot" }) end end
hl.on("monitor.added", soon)
hl.on("monitor.removed", soon)
hl.on("hyprland.start", function() hl.timer(check, { timeout = 2000, type = "oneshot" }) end)
soon()

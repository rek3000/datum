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

-- Never leave the computer without a screen. When no other screen is there
-- (at login, or after an unplugged cable or dock), turn on the ones that the
-- kept layout has off or uses as a mirror. When another screen comes back, use
-- the kept layout again.
local started = require("datum.started")
local rescued = {}
-- Screens that the kept layout does not show on their own.
local function hidden()
  local out = {}
  for line in kept():gmatch("[^\n]+") do
    local name = line:match('output = "([^"]+)"')
    if name and (line:find("disabled = true", 1, true) or line:match('mirror = "[^"]')) then out[name] = true end
  end
  return out
end
local function rescue()
  for name in pairs(hidden()) do
    rescued[name] = true
    hl.monitor({ output = name, disabled = false, mode = "preferred", position = "auto", scale = "auto", mirror = "" })
  end
end
-- True when the kernel lists connected screens and the layout hides them all.
local function dark()
  local p = io.popen("grep -l '^connected' /sys/class/drm/card*-*/status 2>/dev/null")
  if not p then return false end
  local off, any = hidden(), false
  for path in p:lines() do
    local name = path:match("/card%d+%-([^/]+)/status$")
    if name then
      any = true
      if not off[name] then p:close(); return false end
    end
  end
  p:close()
  return any
end
-- Now, while the config loads: the screen is never turned off at all.
if dark() then rescue() end

local tries = 0
local function check()
  local own, on, lit = 0, 0, 0
  for _, m in ipairs(hl.get_monitors()) do
    if m.name ~= "FALLBACK" then
      on = on + 1
      if rescued[m.name] then lit = lit + 1 else own = own + 1 end
    end
  end
  local alone = dark()                 -- a virtual screen does not count
  if on == 0 or (alone and lit == 0) then
    rescue()
    -- Hyprland cannot turn on a screen while a text console is in front.
    tries = tries + 1
    if tries < 30 then hl.timer(check, { timeout = 2000, type = "oneshot" }) end
    return
  end
  tries = 0
  if own > 0 and not alone and next(rescued) then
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

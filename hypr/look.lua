-- DATUM look. Border colours and motion follow the DATUM mode and settings.
-- `datumctl look emit` (run by Settings, `datum mode` and the shell at start)
-- writes ~/.local/state/datum/look.lua from shell/theme/palettes and
-- settings.json. No settings JSON is parsed here.
local state_dir = (os.getenv("XDG_STATE_HOME") or (os.getenv("HOME") .. "/.local/state")) .. "/datum/"
local look_file = state_dir .. "look.lua"

local function read_look()
  local ok, t = pcall(dofile, look_file)
  if ok and type(t) == "table" then return t end
  return nil
end

local look = read_look() or {
  mode = "light",
  reduceMotion = false,
  border = { active = "rgb(4F5B61)", inactive = "rgba(1016191A)" },
}
local border_mode = look.mode == "dark" and "dark" or "light"

hl.config({
  general = {
    gaps_in     = 4,
    gaps_out    = 8,
    border_size = 1,
    col = {
      active_border   = look.border.active,
      inactive_border = look.border.inactive,
    },
  },

  -- Focus moves to a window or workspace without dragging the pointer.
  cursor = { no_warps = true, warp_on_change_workspace = 0 },

  decoration = {
    rounding = 0,
    shadow   = { enabled = false },
    -- Blur shows only behind windows that ask for it with their own
    -- transparency (for example ghostty background-opacity). DATUM shell
    -- layers have no blur layer rule, so the bar and panels stay flat.
    blur     = { enabled = true, size = 6, passes = 2, vibrancy = 0.17 },
  },
})

-- Reduce motion: windows and workspaces change at once.
local still = look.reduceMotion == true
hl.config({ animations = { enabled = not still } })

-- `datum mode` and DATUM Settings write look.lua. Lua has no file watch, so a
-- timer reads it once a second and applies a change.
require("datum.repeat_every")(1000, function()
  local t = read_look()
  if not t then return end
  local s = t.reduceMotion == true
  if s ~= still then still = s; hl.config({ animations = { enabled = not still } }) end
  local m = t.mode == "dark" and "dark" or "light"
  if m == border_mode then return end
  border_mode = m
  hl.config({ general = { col = { active_border = t.border.active, inactive_border = t.border.inactive } } })
end)

-- One motion token: a near-critically damped spring, matching the shell's
-- Theme.durDefault feel. Damping for critical at k=300, m=1 is about 34.6.
hl.curve("datum", { type = "spring", mass = 1, stiffness = 300, damping = 30 })
hl.curve("datumOut", { type = "bezier", points = { {0.3, 0}, {0.8, 0.15} } })

hl.animation({ leaf = "windows",    enabled = true, speed = 5, spring = "datum" })
hl.animation({ leaf = "windowsIn",  enabled = true, speed = 5, spring = "datum", style = "popin 96%" })
hl.animation({ leaf = "windowsOut", enabled = true, speed = 2, bezier = "datumOut", style = "popin 96%" })
hl.animation({ leaf = "border",     enabled = true, speed = 3, bezier = "default" })
hl.animation({ leaf = "workspaces", enabled = true, speed = 5, spring = "datum", style = "slide" })
hl.animation({ leaf = "layers",     enabled = true, speed = 4, spring = "datum", style = "fade" })

-- DATUM Settings (shell/settings.qml) opens as a centered floating window.
hl.window_rule({
  name  = "datum-settings",
  match = { title = "^DATUM Settings$" },
  float = true,
  size  = "1200 760",
  center = true,
})

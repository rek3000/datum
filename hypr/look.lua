-- DATUM look. Border colours follow the DATUM mode (shell/theme/palettes):
-- active border is ink, inactive is ink at 14% (0x24). Dark ink is light, so
-- borders stay visible on dark windows.
local BORDER = {
  light = { active = "rgb(141414)", inactive = "rgba(14141424)" },
  dark  = { active = "rgb(E9E7E2)", inactive = "rgba(E9E7E224)" },
}
local mode_file = (os.getenv("XDG_STATE_HOME") or (os.getenv("HOME") .. "/.local/state")) .. "/datum/mode"
local function read_mode()
  local f = io.open(mode_file, "r")
  if not f then return "light" end
  local m = f:read("l"); f:close()
  return BORDER[m] and m or "light"
end
local border_mode = read_mode()

hl.config({
  general = {
    gaps_in     = 4,
    gaps_out    = 8,
    border_size = 1,
    col = {
      active_border   = BORDER[border_mode].active,
      inactive_border = BORDER[border_mode].inactive,
    },
  },

  decoration = {
    rounding = 2,
    shadow   = { enabled = false },
    -- Blur shows only behind windows that ask for it with their own
    -- transparency (for example ghostty background-opacity). DATUM shell
    -- layers have no blur layer rule, so the bar and panels stay flat.
    blur     = { enabled = true, size = 6, passes = 2, vibrancy = 0.17 },
  },
})

-- `datum mode` and DATUM Settings write the mode file. Lua has no file watch,
-- so a timer reads it once a second and recolours the borders on change.
hl.timer(function()
  local m = read_mode()
  if m == border_mode then return end
  border_mode = m
  hl.config({ general = { col = { active_border = BORDER[m].active, inactive_border = BORDER[m].inactive } } })
end, { timeout = 1000, type = "repeat" })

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
  size  = "1200 860",
  center = true,
})

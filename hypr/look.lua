-- DATUM look. Colors mirror shell/theme/palettes/light.json:
-- ink #141414, inkFaint is ink at 14% (0x24).
hl.config({
  general = {
    gaps_in     = 4,
    gaps_out    = 8,
    border_size = 1,
    col = {
      active_border   = "rgb(141414)",
      inactive_border = "rgba(14141424)",
    },
  },

  decoration = {
    rounding = 2,
    shadow   = { enabled = false },
    blur     = { enabled = false },
  },
})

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
  size  = "1440 900",
  center = true,
})

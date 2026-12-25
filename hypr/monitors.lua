-- Monitors. Works with any screen: preferred mode, automatic place and scale.
-- To change a screen, use the display panel or Settings > Displays, or put
-- hl.monitor rules in ~/.config/datum/local.lua (init.lua loads it first).

-- Layout kept from the DATUM display panel, if any.
local state = (os.getenv("XDG_STATE_HOME") or (os.getenv("HOME") .. "/.local/state")) .. "/datum/monitors.lua"
local f = io.open(state, "r")
if f then f:close(); pcall(dofile, state) end

-- Everything else. Must come after the specific rules above.
hl.monitor({ output = "", mode = "preferred", position = "auto", scale = "auto" })

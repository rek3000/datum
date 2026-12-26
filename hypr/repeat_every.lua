-- repeat_every(ms, fn): a repeating timer that is safe to ask for while the
-- config loads (see started.lua).
local started = require("datum.started")
return function(ms, fn)
  local function start() hl.timer(fn, { timeout = ms, type = "repeat" }) end
  if started() then start() else hl.on("hyprland.start", start) end
end

-- started(): true once this Hyprland runs its event loop. hl.timer crashes
-- Hyprland before that: at first start and in `Hyprland --verify-config`.
-- hyprland.start does not come again on a reload, so DATUM_STARTED holds the
-- PID of the running Hyprland (not just 1: --verify-config in a terminal
-- inherits it).
local f = io.open("/proc/self/stat", "r")
local pid = f and f:read("a"):match("^%d+"); if f then f:close() end
hl.on("hyprland.start", function() hl.env("DATUM_STARTED", pid or "") end)
return function() return pid ~= nil and os.getenv("DATUM_STARTED") == pid end

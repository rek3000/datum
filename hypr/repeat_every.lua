-- repeat_every(ms, fn): a repeating timer that is safe to ask for while the
-- config loads. hl.timer crashes Hyprland before its event loop exists: at
-- first start and in `Hyprland --verify-config`. So wait for hyprland.start,
-- which does not come again on a reload. DATUM_STARTED holds the PID of the
-- running Hyprland (not just 1: --verify-config in a terminal inherits it).
return function(ms, fn)
  local f = io.open("/proc/self/stat", "r")
  local pid = f and f:read("a"):match("^%d+"); if f then f:close() end
  local function start() hl.timer(fn, { timeout = ms, type = "repeat" }) end
  if pid and os.getenv("DATUM_STARTED") == pid then start(); return end
  hl.on("hyprland.start", function()
    hl.env("DATUM_STARTED", pid or "")
    start()
  end)
end

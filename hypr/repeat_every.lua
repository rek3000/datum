-- repeat_every(ms, fn): a repeating timer that is safe to ask for while the
-- config loads. Hyprland 0.57.2 crashes when hl.timer runs before its event
-- loop exists: at first start and in `Hyprland --verify-config`. No monitor is
-- up at that point, so wait for the first one. On a reload the monitors are
-- there and the timer starts at once.
return function(ms, fn)
  local started = false
  local function start()
    if started then return end
    started = true
    hl.timer(fn, { timeout = ms, type = "repeat" })
  end
  if #hl.get_monitors() > 0 then start(); return end
  hl.on("hyprland.start", start)
  hl.on("monitor.added", start)
end

-- Moving between windows, floating ones included. Hyprland's own direction keys
-- skip a floating window when a tiled one has the focus.
--   Super+arrows         the nearest window that way, tiled or floating
--   Super+Shift+arrows   move the window that way
--   Super+G              between the floating and the tiled windows (niri Mod+Shift+V)
--   Alt+Tab              the next window on this workspace (dwm Mod+J)
local keys = require("datum.keys")

local function area(w)
  local x, y = w.at.x, w.at.y
  return { l = x, t = y, r = x + w.size.x, b = y + w.size.y, x = x + w.size.x / 2, y = y + w.size.y / 2 }
end

-- The windows you can see on this workspace, in reading order.
local function windows(ws)
  local list = {}
  for _, w in ipairs(hl.get_windows()) do
    if w.mapped and not w.hidden and w.workspace and w.workspace.id == ws.id then list[#list + 1] = w end
  end
  table.sort(list, function(a, b)
    local p, q = area(a), area(b)
    if p.x ~= q.x then return p.x < q.x end
    if p.y ~= q.y then return p.y < q.y end
    return a.address < b.address
  end)
  return list
end

local function focus(w)
  local sel = "address:" .. w.address
  hl.dispatch(hl.dsp.focus({ window = sel }))
  if w.floating then hl.dispatch(hl.dsp.window.alter_zorder({ mode = "top", window = sel })) end
end

-- The window used last that passes the test.
local function latest(list, test)
  local best
  for _, w in ipairs(list) do
    if test(w) and (not best or w.focus_history_id < best.focus_history_id) then best = w end
  end
  return best
end

-- Of the windows whose middle is that way, the one with the nearest edge. One
-- that is beside this window wins over one that is off to the side. Equal: the
-- one used last.
local function nearest(list, me, dir)
  local c, best, least = area(me), nil, nil
  for _, w in ipairs(list) do
    if w.address ~= me.address then
      local o, ahead, gap, off = area(w), 0, 0, 0
      if dir == "left" then ahead, gap = c.x - o.x, c.l - o.r
      elseif dir == "right" then ahead, gap = o.x - c.x, o.l - c.r
      elseif dir == "up" then ahead, gap = c.y - o.y, c.t - o.b
      else ahead, gap = o.y - c.y, o.t - c.b end
      if dir == "left" or dir == "right" then off = math.max(o.t - c.b, c.t - o.b) else off = math.max(o.l - c.r, c.l - o.r) end
      -- Windows side by side are not above or below each other.
      local beside = off < 0
      if ahead > 8 and (beside or gap > -8) then
        local cost = math.max(0, gap) + (beside and 0 or 10000 + off)
        if not best or cost < least - 4 or (cost <= least + 4 and w.focus_history_id < best.focus_history_id) then best, least = w, cost end
      end
    end
  end
  return best
end

local function go(dir)
  if keys.overview(dir) then return end
  local me = hl.get_active_window()
  if not me or not me.workspace or (me.fullscreen or 0) > 0 then return hl.dispatch(hl.dsp.focus({ direction = dir })) end
  local list = windows(me.workspace)
  local to = nearest(list, me, dir)
  if to then return focus(to) end
  -- Nothing that way here: another screen, as Hyprland does it.
  local mon = hl.get_monitor(dir:sub(1, 1))
  if mon and me.monitor and mon.name ~= me.monitor.name then return hl.dispatch(hl.dsp.focus({ direction = dir })) end
  -- No screen either: a window right over or under this one.
  local c = area(me)
  to = latest(list, function(w)
    local o = area(w)
    return w.floating ~= me.floating and o.l < c.r and o.r > c.l and o.t < c.b and o.b > c.t
  end)
  if to then focus(to) end
end

for _, dir in ipairs({ "left", "right", "up", "down" }) do
  local key = dir:sub(1, 1):upper() .. dir:sub(2)
  keys.bind("SUPER + " .. key, function() go(dir) end, { description = "Focus the window " .. (dir == "up" and "above" or dir == "down" and "below" or "on the " .. dir), repeating = true })
  keys.bind("SUPER + SHIFT + " .. key, function()
    if not keys.overview(dir) then hl.dispatch(hl.dsp.window.move({ direction = dir })) end
  end, { description = "Move the window " .. dir, repeating = true })
end

keys.bind("SUPER + G", function()
  local me = hl.get_active_window()
  local ws = me and me.workspace or hl.get_active_workspace()
  if not ws then return end
  local to = latest(windows(ws), function(w) return not me or w.floating ~= me.floating end)
  if to then focus(to) end
end, { description = "Switch between floating and tiled windows" })

keys.bind("ALT + Tab", function()
  if keys.overview("next") then return end
  local me = hl.get_active_window()
  local ws = me and me.workspace or hl.get_active_workspace()
  if not ws then return end
  local list, at = windows(ws), 0
  for i, w in ipairs(list) do if me and w.address == me.address then at = i end end
  if #list > 0 then focus(list[at % #list + 1]) end
end, { description = "Next window on this workspace", repeating = true })

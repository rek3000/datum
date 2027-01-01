-- dwm-style workspaces: every monitor has its own 1-9, and Super+N always
-- acts on the monitor you are on, as dwm's tags do.
--   Super+1..9         show workspace N on this monitor
--   Super+Shift+1..9   send the focused window to N on this monitor
--   Super+Tab          back to the previous workspace on this monitor (dwm Mod+Tab)
--   Super+W            Overview, every workspace at once
-- Monitor slots: external screens first (by name), the laptop panel last.
-- Slot 0 owns workspaces 1-9, slot 1 owns 11-19, and so on. The bar shows
-- each monitor's own workspaces as 1-9.
-- shortcut: no multi-tag view or window-on-several-tags (Hyprland has no
-- such model); upgrade to a plugin only if those are ever needed.

local M = {}

-- The monitors that have their own workspaces, in slot order.
local function monitors()
  local list = {}
  for _, m in ipairs(hl.get_monitors()) do
    -- FALLBACK is Hyprland's stand-in when no screen is on.
    if m.enabled and not m.is_mirror and m.name ~= "FALLBACK" then list[#list + 1] = m end
  end
  table.sort(list, function(a, b)
    local ea, eb = a.name:find("^eDP") ~= nil, b.name:find("^eDP") ~= nil
    if ea ~= eb then return eb end
    return a.name < b.name
  end)
  return list
end

function M.slot(mon)
  for i, m in ipairs(monitors()) do
    if m.name == mon.name then return i - 1 end
  end
  return 0
end

-- ---- a screen goes away or comes back ----
-- Hyprland moves the workspaces of a lost screen to another one but keeps
-- their numbers, so that screen would show two workspaces "1", and Super+1
-- would reach only one. Merge them instead: the windows of the lost screen's
-- workspace 2 join workspace 2. Each window remembers where it was, and goes
-- back when the screen returns, unless you moved it in the meantime.
local owner = {}                       -- slot -> monitor name, before the change
local home = {}                        -- window address -> { mon, n, at }
local function run(d) hl.dispatch(d) end
local function send(w, id) run(hl.dsp.window.move({ window = "address:" .. w.address, workspace = id, follow = false })) end

local function settle()
  local list = monitors()
  if #list == 0 then return end        -- no screen now: wait for one
  local slot, focused = {}, hl.get_active_monitor()
  for i, m in ipairs(list) do slot[m.name] = i - 1 end

  -- Where each window belongs.
  local moves, place, first, known = {}, {}, {}, {}
  for _, w in ipairs(hl.get_windows()) do
    local ws = w.workspace
    local id = ws and ws.id or 0
    if id > 0 and id % 10 > 0 and ws.monitor then
      local h = home[w.address]
      if not h or h.at ~= id then h = { mon = owner[id // 10] or ws.monitor.name, n = id % 10 } end
      local on = slot[h.mon] and h.mon or ws.monitor.name
      if slot[on] then
        h.at = slot[on] * 10 + h.n
        place[h.at] = on
        first[on] = math.min(first[on] or h.at, h.at)
        if h.at ~= id then moves[#moves + 1] = { w, h.at } end
        known[w.address] = h
      end
    end
  end
  home = known
  for _, m in ipairs(moves) do send(m[1], m[2]) end
  for id, name in pairs(place) do
    local ws = hl.get_workspace(tostring(id))
    if ws and ws.monitor and ws.monitor.name ~= name then run(hl.dsp.workspace.move({ workspace = id, monitor = name })) end
  end
  -- A screen that shows a number of another screen: show its own, the first
  -- one with windows.
  for _, m in ipairs(monitors()) do
    local a = m.active_workspace
    if a and a.id and a.id > 0 and a.id // 10 ~= slot[m.name] then
      run(hl.dsp.focus({ monitor = m.name }))
      run(hl.dsp.focus({ workspace = first[m.name] or slot[m.name] * 10 + 1, on_current_monitor = true }))
    end
  end
  if focused then run(hl.dsp.focus({ monitor = focused.name })) end
  owner = {}
  for name, s in pairs(slot) do owner[s] = name end
end
M.settle = settle

local started = require("datum.started")
-- After hypr/monitors.lua, which may first turn a screen on (700 ms).
local function soon() if started() then hl.timer(settle, { timeout = 1000, type = "oneshot" }) end end
hl.on("monitor.added", soon)
hl.on("monitor.removed", soon)
hl.on("hyprland.start", function() hl.timer(settle, { timeout = 2500, type = "oneshot" }) end)
soon()

function M.id(n)
  local mon = hl.get_active_monitor()
  return (mon and M.slot(mon) or 0) * 10 + n
end

-- Take workspace n of this monitor away (the Overview calls it). Its windows
-- join the one before, and the later workspaces move up one number.
function M.remove(n)
  local mon = hl.get_active_monitor()
  if not mon then return end
  local base = M.slot(mon) * 10
  local function at(k) return hl.get_workspace(tostring(base + k)) end
  local function empty(from, to)
    for _, w in ipairs(hl.get_windows()) do
      if w.workspace and w.workspace.id == base + from then send(w, base + to) end
    end
    local now = hl.get_active_monitor().active_workspace
    if now and now.id == base + from then run(hl.dsp.focus({ workspace = base + to, on_current_monitor = true })) end
  end
  empty(n, n > 1 and n - 1 or 2)
  -- Move the windows. Hyprland can also renumber a workspace (change_id), which
  -- keeps split sizes, but it tells no one: the bar then shows the old number.
  for k = n + 1, 9 do
    if at(k) then empty(k, k - 1) end
  end
end

-- keys.bind: Settings > Shortcuts can change these (hypr/keys.lua).
local keys = require("datum.keys")
for n = 1, 9 do
  keys.bind("SUPER + " .. n, function()
    if keys.overview("go " .. n) then return end
    hl.dispatch(hl.dsp.focus({ workspace = M.id(n), on_current_monitor = true }))
  end, { description = "Workspace " .. n .. " on this monitor" })
  keys.bind("SUPER + SHIFT + " .. n, function()
    if keys.overview("send " .. n) then return end
    hl.dispatch(hl.dsp.window.move({ workspace = M.id(n), follow = false }))
  end, { description = "Send window to workspace " .. n .. " on this monitor" })
end

keys.bind("SUPER + Tab", function()
  local last = hl.get_last_workspace(hl.get_active_monitor())
  if last and last.id and last.id > 0 then
    hl.dispatch(hl.dsp.focus({ workspace = last.id, on_current_monitor = true }))
  end
end, { description = "Previous workspace on this monitor" })

keys.bind("SUPER + W", hl.dsp.exec_cmd("qs -c datum ipc call overview toggle"), { description = "Overview" })

return M

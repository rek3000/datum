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

function M.slot(mon)
  local list = {}
  for _, m in ipairs(hl.get_monitors()) do
    if m.enabled and not m.is_mirror then list[#list + 1] = m end
  end
  table.sort(list, function(a, b)
    local ea, eb = a.name:find("^eDP") ~= nil, b.name:find("^eDP") ~= nil
    if ea ~= eb then return eb end
    return a.name < b.name
  end)
  for i, m in ipairs(list) do
    if m.name == mon.name then return i - 1 end
  end
  return 0
end

function M.id(n)
  local mon = hl.get_active_monitor()
  return (mon and M.slot(mon) or 0) * 10 + n
end

-- keys.bind: Settings > Shortcuts can change these (hypr/keys.lua).
local keys = require("datum.keys")
for n = 1, 9 do
  keys.bind("SUPER + " .. n, function()
    hl.dispatch(hl.dsp.focus({ workspace = M.id(n), on_current_monitor = true }))
  end, { description = "Workspace " .. n .. " on this monitor" })
  keys.bind("SUPER + SHIFT + " .. n, function()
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

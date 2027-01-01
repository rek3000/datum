-- DATUM key binds that the user can change in Settings > Shortcuts.
-- keys.bind(keys, action, opts) is hl.bind, but an override for the bind's
-- description wins: ~/.local/state/datum/binds.json maps a description to
-- new keys ("SUPER + D"), or to "" to turn the bind off. Settings writes the
-- file and reloads Hyprland.
local M = {}

local path = (os.getenv("XDG_STATE_HOME") or (os.getenv("HOME") .. "/.local/state")) .. "/datum/binds.json"
local overrides = {}
do
  local f = io.open(path, "r")
  if f then
    local text = f:read("a"); f:close()
    -- Flat object of string to string, no quotes inside (descriptions are
    -- plain text), so a pattern is enough.
    for k, v in text:gmatch('"([^"]-)"%s*:%s*"([^"]-)"') do overrides[k] = v end
  end
end

function M.bind(keys, action, opts)
  local d = opts and opts.description
  local o = d and overrides[d]
  if o == "" then return end
  local combo = o or keys
  -- hyprland.lua runs first. Hyprland would run both binds of one key, so drop
  -- the earlier one (the stock file binds Super+1..9, for example).
  pcall(hl.unbind, combo)
  hl.bind(combo, action, opts)
end

-- The Overview covers the windows, so a bind for them would act out of sight.
-- While it is open, tell it about the key instead (Overview.qml, onRawEvent).
function M.overview(msg)
  if #hl.get_layers({ namespace = "datum-overview" }) == 0 then return false end
  hl.dispatch(hl.dsp.event("datum-overview " .. msg))
  return true
end

return M

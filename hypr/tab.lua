-- DATUM window decoration v3: a label tab on top of each window.
-- docs/component-research.md section 04. Drawn natively by Hyprland through
-- hl.decoration.register (hyprtoolkit), so it moves with the window in the
-- same frame. No Quickshell overlay, no IPC round trip.
--
-- The label is "WS / CLASS". It never shows the window title, because
-- titles can hold private content (browser tabs, file names).
-- Focused window: ink fill, paper text. Other windows: paper fill, faint
-- outline, muted text. Pressing the tab and dragging moves the window.
local ok, ht = pcall(require, "hyprtoolkit")
if not ok then return end -- Hyprland without custom decorations: keep border only

local function state_dir()
  return (os.getenv("XDG_STATE_HOME") or (os.getenv("HOME") .. "/.local/state")) .. "/datum/"
end

local M = {}
M.HEIGHT = 18
M.FONT = 7.5 -- hyprtoolkit absolute sizes are points: 7.5 pt = 10 px
M.CHAR = 6.0 -- Geist Mono advance at 10 px
M.PAD = 8
M.mode_file = state_dir() .. "mode" -- tests point this elsewhere

-- Colours mirror shell/theme/palettes/{light,dark}.json.
local PALETTE = {
  light = { ink = 0xFF141414, paper = 0xFFEEEDE9, muted = 0x9E141414, faint = 0x24141414 },
  dark  = { ink = 0xFFE9E7E2, paper = 0xFF111111, muted = 0x9EE9E7E2, faint = 0x24E9E7E2 },
}

local function mode()
  local f = io.open(M.mode_file, "r")
  if not f then return "light" end
  local m = f:read("l"); f:close()
  return PALETTE[m] and m or "light"
end

-- Painters of live tabs, keyed weakly so closed windows drop out.
M.painters = setmetatable({}, { __mode = "k" })

-- The mode file changes from DATUM Settings or `datum mode`. Lua has no file
-- watch, so one shared timer reads it once a second and repaints on change.
local last_mode = mode()
hl.timer(function()
  local m = mode()
  if m == last_mode then return end
  last_mode = m
  for _, paint in pairs(M.painters) do paint() end
end, { timeout = 1000, type = "repeat" })

local function label(w)
  local ws = w.workspace and w.workspace.id or 0
  local cls = (w.class ~= "" and w.class) or w.initial_class or "?"
  cls = cls:gsub("^.*%.", "") -- org.kde.dolphin -> dolphin
  return string.format("%02d / %s", math.max(ws, 0), cls:upper())
end

local function width(text)
  return math.floor(#text * M.CHAR + 2 * M.PAD + 0.5)
end

function M.register(name, match)
  hl.decoration.register(name, {
    edge = "top",
    size = M.HEIGHT,
    reserved = true,
    layer = "over",
    create = function(deco)
      local w = deco.window
      local shown -- "text|active|mode" last painted, to skip no-op repaints

      -- Builds a fresh tab. rebuild() on a live element does not repaint a
      -- decoration, so a change replaces the whole element instead.
      local function build(text, active, c)
        local tab = ht.RectangleBuilder.begin()
          :color(ht.color(active and c.ink or c.paper))
          :border_color(ht.color(active and c.ink or c.faint))
          :border_thickness(1)
          :rounding(2)
          :size(ht.dynamic_size(ht.HT_SIZE_ABSOLUTE, ht.HT_SIZE_PERCENT, width(text), 1))
          :commence()
        local txt = ht.TextBuilder.begin()
          :text(text)
          :color(ht.color(active and c.paper or c.muted))
          :font_family("Geist Mono")
          :font_size(ht.font_size(ht.HT_FONT_ABSOLUTE, M.FONT))
          :no_ellipsize(true)
          :async(false) -- async text never paints inside a decoration
          :commence()
        txt:set_position_mode(ht.HT_POSITION_ABSOLUTE)
        txt:set_position_flag(ht.HT_POSITION_FLAG_CENTER, true)
        tab:add_child(txt)
        tab:set_receives_mouse(true)
        tab:set_mouse_button(function(button, pressed)
          if pressed and button == ht.MOUSE_BUTTON_LEFT then
            hl.dispatch(hl.dsp.focus({ window = w }))
            deco:drag()
          end
        end)
        return tab
      end

      local function paint()
        local m = last_mode
        local focused = hl.get_active_window()
        local text, active = label(w), focused ~= nil and focused == w
        local key = text .. "|" .. tostring(active) .. "|" .. m
        if key == shown then return end
        shown = key
        deco.root:clear_children()
        deco.root:add_child(build(text, active, PALETTE[m]))
      end
      local function safe_paint()
        local ok, err = pcall(paint)
        if not ok and M.log then M.log("paint: " .. tostring(err)) end
      end
      safe_paint()
      M.painters[deco] = safe_paint

      deco:on("window.active", safe_paint)
      deco:on("window.class", function(x) if x == w then safe_paint() end end)
      deco:on("window.move_to_workspace", function(x) if x == w then safe_paint() end end)
    end,
  })
  hl.window_rule({ name = name, match = match, decorations = name })
end

return M

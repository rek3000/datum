-- DATUM window decoration v3: a label tab on top of each window.
-- docs/component-research.md section 04. Drawn natively by Hyprland through
-- hl.decoration.register (hyprtoolkit), so it moves with the window in the
-- same frame. No Quickshell overlay, no IPC round trip.
--
-- The label is the window title, as the app wrote it, cut to M.MAX columns
-- and to the window's width. A window with no title shows its app class.
-- The workspace number is left out: the bar already shows it.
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
M.PAD = 8
M.MAX = 60 -- longest label, in columns
M.mode_file = state_dir() .. "mode" -- tests point this elsewhere
M.settings_file = (os.getenv("XDG_CONFIG_HOME") or (os.getenv("HOME") .. "/.config")) .. "/datum/settings.json"

-- Typeface follows look.face in settings.json, like the shell (Theme.qml).
-- Advance at 10 px, measured: Geist Mono 6.0, Sometype Mono 5.8.
local FACES = {
  geist    = { family = "Geist Mono",    char = 6.0 },
  sometype = { family = "Sometype Mono", char = 5.8 },
}
local function face()
  local f = io.open(M.settings_file, "r")
  if not f then return "geist" end
  local text = f:read("a"); f:close()
  local v = text:match('"look"%s*:%s*{[^}]-"face"%s*:%s*"(%a+)"')
  return FACES[v] and v or "geist"
end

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

-- The mode and face change from DATUM Settings or `datum mode`. Lua has no
-- file watch, so one shared timer reads both once a second. It also repaints
-- a tab whose window changed width (paint() skips tabs that did not change).
local last_mode, last_face = mode(), face()
require("datum.repeat_every")(1000, function()
  local m, fc = mode(), face()
  last_mode, last_face = m, fc
  for _, paint in pairs(M.painters) do paint() end
end)

-- Columns a code point takes: CJK, Hangul and emoji are two wide, combining
-- marks and zero-width characters none.
local function columns(cp)
  if (cp >= 0x300 and cp <= 0x36F) or (cp >= 0x200B and cp <= 0x200F) or (cp >= 0xFE00 and cp <= 0xFE0F) then return 0 end
  if (cp >= 0x1100 and cp <= 0x115F) or (cp >= 0x2E80 and cp <= 0xD7A3) or (cp >= 0xF900 and cp <= 0xFAFF)
    or (cp >= 0xFF00 and cp <= 0xFF60) or cp >= 0x1F300 then return 2 end
  return 1
end

-- Cut text to max columns, with an ellipsis. Returns the text and its columns.
local function fit(text, max)
  if not utf8.len(text) then text = text:gsub("[\128-\255]", "?") end -- not valid UTF-8
  local used, keep = 0, 0 -- keep: bytes that still leave room for the ellipsis
  local keep_used = 0
  for pos, cp in utf8.codes(text) do
    used = used + columns(cp)
    if used <= max - 1 then keep, keep_used = (utf8.offset(text, 2, pos) or #text + 1) - 1, used end
  end
  if used <= max then return text, used end
  return text:sub(1, keep):gsub("%s+$", "") .. "…", keep_used + 1
end

local function label(w)
  local text = (w.title or ""):gsub("%c", " ")
  if not text:find("%S") then
    local cls = (w.class ~= "" and w.class) or w.initial_class or "?"
    text = cls:gsub("^.*%.", "") -- org.kde.dolphin -> dolphin
  end
  local room = w.size and math.floor((w.size.x - 2 * M.PAD) / FACES[last_face].char) or M.MAX
  return fit(text, math.max(4, math.min(M.MAX, room)))
end

local function width(cols)
  return math.floor(cols * FACES[last_face].char + 2 * M.PAD + 0.5)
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
      local function build(text, cols, active, c)
        local box = ht.RectangleBuilder.begin()
          :color(ht.color(active and c.ink or c.paper))
          :size(ht.dynamic_size(ht.HT_SIZE_ABSOLUTE, ht.HT_SIZE_PERCENT, width(cols), 1))
          :commence()
        -- Outline on three sides, drawn as lines. The bottom stays open, so
        -- the tab stands on the window's own border and reads as one shape.
        local function line(w_, h_, ...)
          local l = ht.RectangleBuilder.begin()
            :color(ht.color(active and c.ink or c.faint))
            :size(ht.dynamic_size(ht.HT_SIZE_ABSOLUTE, ht.HT_SIZE_ABSOLUTE, w_, h_))
            :commence()
          l:set_position_mode(ht.HT_POSITION_ABSOLUTE)
          for _, flag in ipairs({ ... }) do l:set_position_flag(flag, true) end
          box:add_child(l)
        end
        line(width(cols), 1, ht.HT_POSITION_FLAG_TOP)
        line(1, M.HEIGHT - 1, ht.HT_POSITION_FLAG_LEFT, ht.HT_POSITION_FLAG_BOTTOM)
        line(1, M.HEIGHT - 1, ht.HT_POSITION_FLAG_RIGHT, ht.HT_POSITION_FLAG_BOTTOM)
        local txt = ht.TextBuilder.begin()
          :text(text)
          :color(ht.color(active and c.paper or c.muted))
          :font_family(FACES[last_face].family)
          :font_size(ht.font_size(ht.HT_FONT_ABSOLUTE, M.FONT))
          :no_ellipsize(true)
          :async(false) -- async text never paints inside a decoration
          :commence()
        txt:set_position_mode(ht.HT_POSITION_ABSOLUTE)
        txt:set_position_flag(ht.HT_POSITION_FLAG_CENTER, true)
        box:add_child(txt)
        box:set_receives_mouse(true)
        box:set_mouse_button(function(button, pressed)
          if pressed and button == ht.MOUSE_BUTTON_LEFT then
            -- Focus moves the pointer to the window's middle. Keep it here.
            local warps = hl.get_config("cursor.no_warps")
            hl.config({ cursor = { no_warps = true } })
            hl.dispatch(hl.dsp.focus({ window = w }))
            hl.config({ cursor = { no_warps = warps } })
            deco:drag()
            -- Hyprland shows the grab cursor when the drag starts, and that needs
            -- a pointer event. Send one now, in place. The window itself waits
            -- for binds.drag_threshold (input.lua), so a click never lifts it.
            if (hl.get_config("binds.drag_threshold") or 0) > 0 then
              hl.timer(function()
                local p = hl.get_cursor_pos()
                if p then hl.dispatch(hl.dsp.cursor.move({ x = p.x, y = p.y })) end
              end, { timeout = 1, type = "oneshot" })
            end
          end
        end)
        return box
      end

      local function paint()
        local m = last_mode
        local focused = hl.get_active_window()
        local text, cols = label(w)
        local active = focused ~= nil and focused == w
        local key = text .. "|" .. tostring(active) .. "|" .. m .. "|" .. last_face
        if key == shown then return end
        shown = key
        deco.root:clear_children()
        deco.root:add_child(build(text, cols, active, PALETTE[m]))
      end
      local function safe_paint()
        local ok, err = pcall(paint)
        if not ok and M.log then M.log("paint: " .. tostring(err)) end
      end
      safe_paint()
      M.painters[deco] = safe_paint

      deco:on("window.active", safe_paint)
      deco:on("window.class", function(x) if x == w then safe_paint() end end)
      deco:on("window.title", function(x) if x == w then safe_paint() end end)
    end,
  })
  -- Square window corners: a rounded one leaves a notch at the tab's foot.
  hl.window_rule({ name = name, match = match, decorations = name, rounding = 0 })
end

return M

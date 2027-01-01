# DATUM design system

This file says what to use and how, so that two people (or two agents) build the
same thing. [design-language.md](design-language.md) says how DATUM should feel,
and why. If the two files disagree, this one wins. Then correct the other one.

Check a change with `scripts/design-lint.sh` (read-only) and the checklist at
the end.

## 1. Sources of truth

| What | Where | Rule |
|---|---|---|
| Colors | `shell/theme/palettes/light.json`, `dark.json` | Only place a color value is written |
| Tokens (color, type, grid, motion) | `shell/theme/Theme.qml` | Components read every value from `Theme` |
| Shell primitives | `shell/primitives/` | Bar, panels, launcher, OSD, desktop |
| Settings primitives | `shell/settings/` | The Settings app only |
| Mockup tokens | `mockups/lib/datum.css` | Mirror of the palettes. Change both together |

A value that is not a token is a bug, unless this file lists it as an exception.

## 2. Color

### Tokens and roles

| Token | Light | Dark | Role. Use it for this only |
|---|---|---|---|
| `paper` | `#EEEDE9` | `#111111` | Background of every surface |
| `paperRaised` | `#F6F5F2` | `#1A1A1A` | Surfaces over the desktop (panels, launcher, tickets, menus) and a highlighted row |
| `ink` | `#141414` | `#E9E7E2` | Text, rules, outlines, the "on" side of a control |
| `inkMuted` | ink at 70% | ink at 70% | Hints, captions, secondary values |
| `inkFaint` | ink at 14% | ink at 14% | Hover tint, row separators, inactive ticks. Never text |
| `signal` | `#F2361D` | `#FF4B2B` | Attention: fills, lines and marks. See the red rules below |
| `signalText` | `#C92812` | `#FF4B2B` | Red words. `Label` uses it for `tone: "signal"` |
| `onSignal` | `#141414` | `#111111` | Text on a `signal` fill |
| `compute` | `#2B4FCC` | `#7C97FF` | Data channel: processor and power (CPU, temperature, watts) |
| `store` | `#0F7A45` | `#4CCF88` | Data channel: things that fill (memory, disk, battery charge) |
| `link` | `#7139C9` | `#B68CFF` | Data channel: things that flow (network, audio, display cables) |

### Data channels

Each of the three channel colors stands for a kind of quantity, like the colored
knobs on an OP-1. A channel color means the same thing on every surface.

- Use them only for live data: a figure's caption, a meter fill, a history
  barcode, the live parts of a drawing (charge cells, cables, packets).
- Do not use them for the bar frame, buttons, body text or attention. Attention
  is red.
- The number itself stays `ink`. The caption and the meter carry the color.
- On `paper`, every channel measures 4.6:1 or more in both modes, so a channel
  caption is readable text.

### Measured contrast

These values use the WCAG formula. Measure again after each palette change.

| Pair | Light | Dark | Needed | Result |
|---|---|---|---|---|
| `ink` on `paper` | 15.7 | 15.3 | 4.5 | Pass |
| `inkMuted` on `paper` | 6.4 | 7.8 | 4.5 (text) | Pass |
| `inkMuted` on a hovered row, lowest | 5.5 | 5.6 | 4.5 (text) | Pass |
| `signalText` on `paper` | 4.7 | 5.7 | 4.5 (text) | Pass |
| `signal` on `paper` (rings, ticks) | 3.4 | 5.7 | 3.0 (UI) | Pass |
| `onSignal` on `signal` (CONFIRM) | 4.7 | 5.7 | 4.5 | Pass |
| `inkFaint` on `paper` | 1.3 | 1.4 | none | Decoration only. Never the only edge of a control |

Muted text must also pass on a hovered row, because the hover tint lowers the
contrast. That is why `inkMuted` is 70% and not less.

### The red rules

Red (`signal`) means "look here". It comes in two kinds.

**Fills.** At most one red fill is visible on a surface at a time:

- CONFIRM, the armed second step of a destructive button. A main action
  (APPLY, KEEP, JOIN) is ink filled, not red.
- A critical state: low-battery OSD, a critical notification, a critical
  figure (battery at the low threshold, CPU temperature at its limit for 10 s), hazard
  `Stripes`.

**Lines and marks.** Several can appear together, because they do not compete
with a fill:

- The keyboard focus ring (`Theme.focusRing`, 2 px).
- A focused text field's border.
- An open dropdown's border and its current-item bar.
- The current page bar in the Settings page list.
- The dot before a fresh status line, and the error and recording
  StateCells.
- A marker on a scale where the position is the value (night warmth).

**Never** use red for decoration, body text, success, a hover state, two peer
buttons, or the current workspace. "You are here" is ink filled: it is always on
the screen, and red that is always there stops meaning "look here".

Color never carries meaning alone. Every red state also has a word, a shape
or a position: `CONFIRM` replaces `FORGET`, the ring is a frame, the tick is
a position.

## 3. Type

DATUM has three default faces, all OFL: Geist (sans), Geist Mono (mono) and Doto
(dot matrix). The user can change the first two, see [Fonts](#fonts).

Sizes are in logical pixels.

| Token | Size | Face and case | Use |
|---|---|---|---|
| `sizeCaption` | 12 | Mono caps | Section names, notes, key legends, units |
| `sizeLabel` | 13 | Mono caps | Bar keys, button text, choice text |
| `sizeHint` | 14 | Sans | Hints under a label, secondary lines |
| `sizeBody` | 15 | Sans | Values, inputs, menu and dropdown items, status line |
| `sizeRow` | 16 | Sans | Settings row labels, page summaries |
| `sizeReadout` | 20 | Doto Black | Meter read-outs in panels and Settings sliders |
| `sizeTitle` | 22 | Sans 500 | Panel and window titles |
| `sizePage` | 32 | Sans 500, -0.6 px | Settings page titles |
| `sizeDisplay` | 160 | Sans 500 | Workspace numeral (the clock is a figure, thin) |
| `sizeFigure` | 56 | Sans ExtraLight | Hero figure in a panel (`Figure`) |
| `sizeFigureL` | 72 | Sans ExtraLight | Hero figure on the desktop |

The hero figure (`primitives/Figure.qml`) is the main number of a surface. It is
thin and large, with a caption in the channel color above it and a muted unit
after it. Use one or two per surface. Thin weights need size, so never set a
figure below 40 px.

Rules:

- **Mono caps is for the machine** (keys, units, section names, button text).
  **Sans sentence case is for reading** (labels, hints, messages). Never set
  a sentence in mono caps.
- Text the user owns keeps its own case: window titles, SSIDs, app names,
  file names.
- Numbers that change are tabular (Geist Mono or Doto), so they do not jitter.
- A unit sits after its number, one size smaller and muted: `64 %`, `2800 K`.
- Only display text (19 px and up: clock, numerals, media title) may use a
  literal size. Everything smaller uses a token. The lint checks this.
- Do not go below 12 px. On a 15.6 inch full HD screen at 125%, capitals at
  12 px are only 1.9 mm high.
- Give text room to grow. Get a width from the text itself, not from the number
  of letters. Elide or wrap text that has a fixed width.

### Fonts

The Appearance page has two font settings. Both take any installed font.

| Setting | Sets | Values |
|---|---|---|
| `look.face` | `Theme.sans`: names, sentences, large figures | `geist` (default), `sometype`, or a font name |
| `look.mono` | `Theme.mono`: labels, numbers, buttons | empty (default) or a fixed-width font name |

When `look.mono` is empty, it follows `look.face`: Sometype Mono for `sometype`,
Geist Mono for all others. Doto always sets the dot-matrix read-outs. Never
write a font name in a component. Use `Theme.sans`, `Theme.mono` or `Theme.dots`.

### Size

DATUM has no size setting of its own. The scale of the screen (Displays page)
sets the size of the shell and of apps.

Check a new surface at a scale of 100 %, 125 % and 150 %.

## 4. Grid, lines and shape

- Base unit 8 px. Gaps 4, 8, 12, 16, 24, 48 (`gapXs`, `gapS`, `gapSm`, `gapM`,
  `gapL`, `gapXl`). Use 16 from a frame to its content, and 12 in small frames
  such as tickets and menus.
- The bar is a 40 px strip along the top (`barHeight`) or a 56 px column on the
  left (`barWidth`, `bar.side: left`).
  - The column has workspace blocks 50 px wide. Read-outs stack the icon over the
    value, and the clock is thin hours over minutes.
  - Panels open under a read-out in the strip, and beside it in the column.
  - Code that places things under the bar reads `barTop` and `barInset`.
- Group with space first. The gap between groups is at least twice the gap
  inside one. Add a rule only where space is not enough.
- Lines: `hairline` 1 px for outlines and separators, `sectionRule` 2 px for
  strong section edges, `focusRing` 2 px for focus.
- Draw every outline with `Box` and every line with `Rule`. Do not use the
  border of a `Rectangle`. At 125 % Qt draws that border 1 pixel thick on one
  side and 2 pixels on another. `Box` and `Rule` always use whole pixels of the
  screen. The lint checks this.
- When content fills a `Box` to its edges, set `over: true`. Do not inset the
  content by 1 px, because that leaves a gap at some scales.
- All corners are square.
- A list or page that can be longer than its space has a `ScrollBar`.
- Do not use shadows, gradients or blur for depth on shell surfaces. A raised
  thing gets an outline. Hyprland blurs only behind app windows that are
  translucent by their own choice.

### Control heights

| Token | Height | Use |
|---|---|---|
| `controlS` | 24 | Dense parts: switches, calendar days, buttons in a panel row. Add a click area up to 32 where there is room |
| `controlM` | 32 | Buttons, choices, dropdowns, text fields, list and menu rows |
| `controlL` | 40 | Launcher rows and footers |

A `KeyCap` is 20 px high and at least 24 px wide. It is part of a hint, not a
control of its own.

### Drawings

A surface about a device shows a drawing of it (`shell/drawings/`): battery cell,
screen layout, uplink path, speaker, sun, turntable, the sun's path.

- 1 px line art in `ink`. Only the live part takes a channel color (charge
  cells, cables, packets, sound arcs, the record label).
- Drawings show real state. The screen layout is to scale and matches Hyprland.
  The battery fills with the charge. The tonearm follows the track position.
  Never add a decorative picture.
- A drawing moves only while the surface is visible and the real thing moves
  (packets with traffic, the record while music plays).
- A `Leader` (callout line with a dot on the thing) ties a drawing to the
  value that names it.

### Texture and the open grid

| Primitive | Means | Use |
|---|---|---|
| `Hatch` | Empty, off, not available | Empty battery cells, an off screen, a missing network hop |
| `Stripes` | Critical | Battery critical, a critical notification edge. Counts as the red fill |
| `Ticks` | A framed area without a full box | Open frames inside a surface |
| Desktop grid | The board everything sits on | Faint crosses every 96 px (`desktop.grid`) |

### Tiles (v3)

The tile (`primitives/Tile.qml`, `docs/design-v3.md`) is the frame for
desktop widgets, the Settings page header and Settings groups.

- The frame is 1 px ink. An optional head row has a rule under
  it. `inverse` fills the head with ink for an LCD-style header.
- The index is the order of the tile on its surface (`001`, `01`), in a notch in
  the top border. It counts as structure. Never use it as a serial number or ID.
- Crop marks are optional, for the hero tile only. The live desktop has none.
- The stub is a torn-off column of live values, with the key over the value. More
  than two pairs make two columns. Never rotate text. Show real values only.
- Keep tiles plain. Do not show a value twice on one surface, and do not add
  decorative glyphs.
- The workspace numeral is a solid tile figure, not an outline.
- Icons are 1-bit 12 by 12 pixel glyphs (`primitives/icons.js`), drawn in
  ink. Tray icons and the app icons on the workspaces are the exception:
  apps own them, so they keep their own colors (ink silhouettes lost detail at 18 px).

### Settings layout

- Content column: 720 px wide, 64 px from the page list.
- A row is a two-column grid: text on the left, the control on the right,
  24 px apart. Minimum row height 48 px.
- The control shows the state. Do not repeat it as text. A read-only fact
  sits where the control would be.
- Page list groups: 01 LOOK, 02 DEVICES, 03 CONNECT, 04 SYSTEM.
- The page header is a ticket: title, summary, and a stub with the page's
  live values.
- Each section heads a framed group with its number in the border. The frame
  stands 16 px out from the rows.
- The bottom status bar is 48 px and always present.

## 5. Components

### Which control

| The setting has | Use | File |
|---|---|---|
| On or off, at once | `Toggle` (a switch) | `primitives/Toggle.qml` |
| 2 to 7 short values | `Choice` | `primitives/Choice.qml` |
| More than 7 values, or long names | `Dropdown`; `inline: true` in bar panels | `primitives/Dropdown.qml` |
| A continuous value | `Level` (Fader plus read-out) | `settings/Level.qml` |
| An action | `Button`; `primary: true` for the one main action of a surface | `primitives/Button.qml` |
| An action that cannot be undone | `ConfirmButton` (two clicks, 3 s) | `primitives/ConfirmButton.qml` |
| A fact | `SettingRow { value: ... }` with no control | `settings/SettingRow.qml` |

Bar panels and Settings use the same five controls. A button says what it does,
never a state: "USE", not "IN USE". A state is a switch or plain text. The switch
has the I and O marks of a power switch, so it does not depend on color.

`Cell` is the base for bar cells, calendar days, arrows and the screenshot bar.
Other parts in `shell/primitives/`: `Fader`,
`TickScale`, `MenuList`, `KeyLegend`, `KeyCap`, `Label`, `Rule`, `MetaBlock`, `Mark`.

### States every control has

| State | Look |
|---|---|
| Rest | Ink outline, ink text |
| Hover | `inkFaint` tint and a hand cursor. Never red |
| Pressed | The cell flips: an outline fills with ink, a filled cell opens |
| Main action | Ink fill, one per surface |
| Selected / on | Ink fill, paper text |
| Keyboard focus | 2 px `signal` ring on the row |
| Open (dropdown) | 2 px `signal` border, list over everything |
| Disabled | Whole row at 45% opacity. Not reachable by Tab |
| Armed (destructive) | `signal` fill, text `CONFIRM` |

### Sliders

DATUM has one slider design: `TickScale` ticks with a 3 px fill for levels, or a
2 px marker for positions. Settings uses `Level` (240 px, Doto read-out). Panels
use `Fader` at the panel width, with the read-out above. The fill is ink, or red
for the current output. During a drag, and until the device confirms, the slider
shows the value under the pointer.

## 6. Interaction

- **Keyboard parity.** The keyboard can do everything that the mouse can do.
  - Settings: Tab or ▲ ▼ move between rows, ← → change the value, and Space or
    Enter presses. ESC closes a list, then leaves the rows, then closes the
    window.
  - Launcher and menus: ▲ ▼, Enter, ESC.
- **Key hints** (`KeyLegend`) sit at the bottom of every surface that uses the
  keyboard, and change with the mode. The key comes first, as a small cap
  (`KeyCap`), then the action in plain case. A hint with a function is also a
  button, and a click does what the key does. Panels always show their two most
  useful keys. `?` or a click on More shows the rest.
- **Hit area.** At least 24 px each way, and 32 px where there is room. A cell
  drawn at 24 px adds `hitPad`. Key hints take 32 px in height. Bar read-outs
  take the full height of the bar, so the screen edge works too.
- **Clickable or not.** Clickable cells have the hand cursor, a hover tint and a
  pressed state. Cells that only show a value set `interactive: false` and have
  none of these.
- **Hover tips.** A tip (`primitives/Tip.qml`) says only what the screen does not:
  the name behind an icon, a text that is cut off, a hidden action. It is one short
  line, plus the shortcut if there is one. It opens after half a second beside the
  item, and the next tip opens at once. A click, a scroll or a key closes it. A
  button with a clear label has no tip, and nothing essential is only in a tip.
- **Feedback.** Every change says what happened. Settings writes show
  "<row> · <value> · saved" with UNDO for 6 s (Ctrl+Z also undoes).
- **Risky changes wait.** Display changes go to a draft with DISCARD and APPLY.
  After APPLY they revert in 15 s unless you keep them. A move or a screen that
  you turn off stays at once. Destructive actions need
  a second click.
- **Live values.** Volume, brightness, warmth and pointer speed apply during the
  drag. They never wait for APPLY.

## 7. Motion

| Kind | Token or value |
|---|---|
| Default transition | `durDefault` 220 ms, `curveEmphasized` |
| Close | `durClose` 140 ms, fade only |
| Hover in, OSD | `durFast` 90 ms |
| Panel open | Fade plus `slideOpen` 8 px from the anchor edge |
| Selection bars, page switch, dropdown | 0 ms. Snap, like a terminal |
| While dragging | No animation. The value follows the pointer |
| Named states (`StateCell`) | Whole steps, no easing: busy, waiting, connecting, syncing, done, error, recording, idle |

All durations scale with `Theme.speed`. Settings > Appearance > Reduce motion
(`look.reduceMotion`) sets it to 0: panels, windows and workspaces change at once,
and the record and the network drawing stand still. The idle dim still fades,
because it is a warning, and `StateCell` still steps, because it says that work
goes on. A new animation must use `Theme.speed` or `Theme.still`. A state change never relies on motion
alone: the end state is always visible without it.

## 8. Writing

- Plain words, short sentences, STE style. No em dashes.
- Labels say what the thing is ("Turn screens off"), not how it works.
- Hints say the consequence or the limit ("Closing the lid still sleeps").
- If a setting is shared with Plasma, say so in the hint: "Shared with Plasma."
- Real data only. No invented serials, codes or coordinates.
- Never show private content. Audio streams show app names only. Published
  screenshots show no private window titles. Passwords never go on a command
  line.

## 9. Checklist for a UI change

1. `scripts/design-lint.sh` passes.
2. Every value comes from `Theme`, or is a display size of 19 px or more.
   Controls use `controlS`, `controlM` or `controlL`.
3. At most one red fill is visible. Red lines follow section 2.
4. The right control from the table in section 5.
5. Keyboard path works, and the focus ring shows.
6. Checked in light and dark, at 100 %, 125 % and 150 % scale, on
   workspace 9, with real data.
7. A change the user makes shows feedback, and a risky one can be undone.
8. Docs updated: this file for a rule, `components.md` for a component.

## 10. Known exceptions and open work

- `SettingsWindow.qml` holds two filled buttons (APPLY and KEEP). They never show
  at the same time.
- The shell's display panel still applies changes at once. Settings Displays
  uses a draft.
- Shell surfaces outside Settings have no Tab path yet. They use their own
  key maps.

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
| `paper` | `#CFD5D7` | `#040506` | The screen: desktop, bar, lock screen |
| `surface` | `#E2E7E8` | `#0D0F11` | What lies on the screen: desktop displays, groups in Settings, windows |
| `paperRaised` | `#EEF2F2` | `#1A1E22` | What floats: panels, launcher, notifications, menus |
| `well` | `#D3DADC` | `#2A3036` | Controls and the selected row |
| `track` | `#C6CED0` | `#24292E` | The unlit part of a meter, a switch that is off, a text field |
| `ink` | `#101619` | `#F1F6F8` | Text, and lit things without a color of their own |
| `inkMuted` | ink at 74% | ink at 66% | Hints, captions, secondary values |
| `inkFaint` | ink at 10% | ink at 12% | Hover tint. Never text |
| `seam` | ink at 7% | ink at 7% | The line between two rows of a list |
| `edge` | ink at 9% | ink at 9% | The quiet edge of a floating thing |
| `focus` | ink | ink | Keyboard focus |
| `signal` | `#D62C15` | `#FF4B2B` | A problem, or the second step of a dangerous action |
| `signalText` | `#B3240F` | `#FF6A4D` | Red words. `Label` uses it for `tone: "signal"` |
| `signalInk` | `#FFFFFF` | `#140300` | Text on a `signal` fill |
| `compute` | `#2347C4` | `#7FA0FF` | Data channel: processor and power (CPU, temperature, watts) |
| `store` | `#0A6F40` | `#4FE39A` | Data channel: things that fill (memory, disk, battery charge) |
| `link` | `#6730C0` | `#BE95FF` | Data channel: things that flow (network, audio, display cables) |

### Data channels

Each of the three channel colors stands for a kind of quantity, like the colored
knobs on an OP-1. A channel color means the same thing on every surface.

- Use them only for live data: a figure's caption, a meter fill, history
  bars, the live parts of a drawing (charge cells, cables, packets).
- Do not use them for the bar frame, buttons, body text or attention. Attention
  is red.
- The number itself stays `ink`. The caption and the meter carry the color.
- On `surface` and `paperRaised`, every channel measures 5.0:1 or more in both
  modes, so a channel caption is readable text.

### Measured contrast

These values use the WCAG formula. Measure again after each palette change.

| Pair | Light | Dark | Needed | Result |
|---|---|---|---|---|
| `ink` on `paper` | 12.3 | 18.7 | 4.5 | Pass |
| `inkMuted` on `paper` | 6.3 | 8.1 | 4.5 (text) | Pass |
| `inkMuted` on `well` | 6.5 | 6.3 | 4.5 (text) | Pass |
| `signalText` on `paper` | 4.5 | 7.2 | 4.5 (text) | Pass |
| `signal` on `track` | 3.1 | 4.4 | 3.0 (UI) | Pass |
| `signalInk` on `signal` | 5.0 | 6.0 | 4.5 | Pass |
| Lowest channel on `track` (a meter) | 3.9 | 5.8 | 3.0 (UI) | Pass |

### The red rules

Red (`signal`) means "there is a problem" or "this cannot be undone". Use it for:

- Confirm, the armed second step of a dangerous button.
- A critical state: battery low, a critical notification, the processor at its
  limit for 10 s, a wrong password, a field with a wrong value.
- A small mark that something needs attention: a tray icon, a page in Settings,
  the dot before a fresh status line.

**Never** use red for decoration, success, hover, keyboard focus, a main action
or the current one of several. Show one red fill at a time.

Color never carries meaning alone. Every red state also has a word, a shape or a
position.

### Lit things

What is on, current or full is lit. What is off or empty is dark (`track`).

- `Lit` is a 3 px bar. It marks the current workspace, tab, choice or row: under
  it, or on its left in a list. A selected row also gets a `well` fill.
- `Meter` is a row of segments, lit up to the value.
- Nothing glows, in both modes.

## 3. Type

DATUM has three default faces, all OFL: Geist (sans), Geist Mono (mono) and Doto
(dot matrix). The user can change the first two, see [Fonts](#fonts).

Sizes are in logical pixels.

| Token | Size | Face and case | Use |
|---|---|---|---|
| `sizeCaption` | 12 | Sans | Notes, units, key caps |
| `sizeLabel` | 13 | Sans | Labels, buttons, choices, bar |
| `sizeHint` | 14 | Sans | Hints under a label, secondary lines |
| `sizeBody` | 15 | Sans | Values, inputs, menu items, names of groups |
| `sizeRow` | 16 | Sans | Settings row labels, page summaries |
| `sizeTitle` | 22 | Sans | Launcher input |
| `sizePage` | 32 | Sans 500 | Settings page titles |
| `sizeFigure` | 56 | Doto Black | The main number of a surface (`Figure`) |

Rules:

- The time and the main number of a surface are in dots. Dots are hard to read
  when they are small, so never set them below 40 px. Use one or two figures for
  each surface.
- All other text is sans, with a capital only at the start. Do not write words in
  capitals.
- The fixed-width font is for keys, commands and code.
- Text the user owns keeps its own case: window titles, SSIDs, app names, files.
- Numbers that change are tabular, so they do not jitter.
- A unit sits after its number, smaller and muted: `64 %`, `2800 K`.
- Only text of 19 px and up may use a literal size. The lint checks this.
- Do not go below 12 px.
- Give text room to grow. Get a width from the text itself, not from the number
  of letters. Elide or wrap text that has a fixed width.

### Fonts

The Appearance page has two font settings. Both take any installed font.

| Setting | Sets | Values |
|---|---|---|
| `look.face` | `Theme.sans`: all text | `geist` (default), `sometype`, or a font name |
| `look.mono` | `Theme.mono`: keys, commands, code | empty (default) or a fixed-width font name |

When `look.mono` is empty, it follows `look.face`: Sometype Mono for `sometype`,
Geist Mono for all others. Doto always sets the time and the figures. Never
write a font name in a component. Use `Theme.sans`, `Theme.mono` or `Theme.dots`.

### Size

DATUM has no size setting of its own. The scale of the screen (Displays page)
sets the size of the shell and of apps.

Check a new surface at a scale of 100 %, 125 % and 150 %.

## 4. Grid, lines and shape

- Base unit 8 px. Gaps 4, 8, 12, 16, 24, 48 (`gapXs`, `gapS`, `gapSm`, `gapM`,
  `gapL`, `gapXl`). Use 16 from the edge of a surface to its content.
- The bar is a 40 px strip along the top (`barHeight`) or a 56 px column on the
  left (`barWidth`, `bar.side: left`). On top, `bar.shape` picks the strip, a 24 px
  ruler (`barRuler`) or two pills on clear screen (`barPills`).
- Round corners exist in wallpaper mode only: the floating tiles (`roundTile`)
  and the two pills. Everywhere else corners are square.
  - The column has workspace blocks 50 px wide. Read-outs stack the icon over the
    value, and the clock is hours over minutes.
  - Panels open under a read-out in the strip, and beside it in the column.
  - Code that places things under the bar reads `barTop` and `barInset`.
- Group with space and fill. Nothing has an outline, except a floating thing: it has
  a 1 px `edge`, because an app of the same color can be under it. A list can have a
  `seam` between its rows.
- Draw every line with `Rule` and every outline with `Box`. At 125 % Qt draws the
  border of a `Rectangle` 1 pixel thick on one side and 2 pixels on another. `Box`
  and `Rule` always use whole pixels of the screen. The lint checks this.
- When content fills a `Box` to its edges, set `over: true`.
- All corners are square.
- A list or page that can be longer than its space has a `ScrollBar`.
- Do not use shadows, gradients or blur for depth. A higher layer is lighter.

### Control heights

| Token | Height | Use |
|---|---|---|
| `controlS` | 24 | Dense parts: switches, calendar days, buttons in a panel row. Add a click area up to 32 where there is room |
| `controlM` | 32 | Buttons, choices, dropdowns, text fields, list and menu rows |
| `controlL` | 40 | Launcher rows and footers |

A `KeyCap` is 20 px high and at least 20 px wide. It is part of a hint, not a
control of its own.

### Drawings

A surface about a device shows a drawing of it (`shell/drawings/`): battery cell,
screen layout, uplink path, speaker, sun.

- Solid blocks or 2 px lines. Only the live part takes a channel color (charge
  cells, cables, packets, sound arcs).
- Drawings show real state. The screen layout is to scale and matches Hyprland.
  The battery fills with the charge.
- `Dots` draws a picture from `art.js`: the land, the cairns, the scenes and the
  speaker. Dots are whole screen pixels. See
  [The station](design-language.md#the-station) for what each picture means.
- A drawing moves only while the surface is visible and the real thing moves
  (packets with traffic).
- Each kind of value has its own drawing: `Levels` for what the processor did, a
  `Meter` for what fills, a `Meter` with a limit line for the temperature.

### Tiles

`primitives/Tile.qml` is a surface on the screen: the desktop displays, the page
header in Settings and the frames in the Overview. It has a fill and no outline.

- The head line is optional and quiet. `on` lights the lower edge.
- `stub` shows live facts on the right, with the key over the value.
- Show real values only, and do not show a value twice on one surface.
- Icons are 1-bit 12 by 12 pixel glyphs (`primitives/icons.js`), drawn in ink.
  Tray and app icons keep their own colors, because apps own them.

### Settings layout

- Content column: 720 px wide, 64 px from the page list.
- A row is a two-column grid: text on the left, the control on the right,
  24 px apart. Minimum row height 48 px.
- The control shows the state. Do not repeat it as text. A read-only fact
  sits where the control would be.
- The page header has the title, a summary and the page's live values.
- Each section has a name over a group of rows. The group is a `surface`, 16 px
  wider than the rows on both sides.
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
never a state: "Use", not "In use". A state is a switch or plain text. The knob of a
switch is on the right when it is on, so it does not depend on color.

`Cell` is the base for bar cells, calendar days, arrows and the screenshot bar.
Other parts in `shell/primitives/`: `Fader`,
`Meter`, `Lit`, `MenuList`, `KeyLegend`, `KeyCap`, `Label`, `Rule`, `MetaBlock`, `Mark`.

### States every control has

| State | Look |
|---|---|
| Rest | `well` fill, ink text |
| Hover | `inkFaint` tint and a hand cursor. Never red |
| Pressed | A lighter fill |
| Main action | Ink fill, one per surface |
| Selected, current | Lit bar and ink text. A row also has a `well` fill |
| On (a switch) | Ink fill, knob on the right |
| Keyboard focus | 2 px `focus` ring on the row |
| Open (dropdown) | 2 px `focus` ring, list over everything |
| Disabled | Whole row at 45% opacity. Not reachable by Tab |
| Armed (destructive) | `signal` fill, text `Confirm` |

### Sliders

DATUM has one slider design: a `Meter` with lit segments for levels, or with one
lit bar for positions. Settings uses `Level` (240 px, number on the right). Panels
use `Fader` at the panel width, with the number above. During a drag, and until the
device confirms, the slider shows the value under the pointer.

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
  "<row> · <value> · saved" with Undo for 6 s (Ctrl+Z also undoes).
- **Risky changes wait.** Display changes go to a draft with Discard and Apply.
  After Apply they revert in 15 s unless you keep them. A move or a screen that
  you turn off stays at once. Destructive actions need
  a second click.
- **Live values.** Volume, brightness, warmth and pointer speed apply during the
  drag. They never wait for Apply.

## 7. Motion

| Kind | Token or value |
|---|---|
| Default transition | `durDefault` 220 ms, `curveEmphasized` |
| Close | `durClose` 140 ms, fade only |
| Hover in, OSD | `durFast` 90 ms |
| Panel open | Fade. Menus in the middle also rise `slideOpen` 8 px |
| Selection bars, page switch, dropdown | 0 ms. Snap, like a terminal |
| While dragging | No animation. The value follows the pointer |
| Named states (`StateCell`) | Whole steps, no easing: busy, waiting, connecting, syncing, done, error, recording, idle |

All durations scale with `Theme.speed`. Settings > Appearance > Reduce motion
(`look.reduceMotion`) sets it to 0: panels, windows and workspaces change at once,
and the network drawing stands still. The idle dim still fades,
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
3. Red follows the rules in section 2.
4. The right control from the table in section 5.
5. Keyboard path works, and the focus ring shows.
6. Checked in light and dark, at 100 %, 125 % and 150 % scale, on
   workspace 9, with real data.
7. A change the user makes shows feedback, and a risky one can be undone.
8. Docs updated: this file for a rule, `components.md` for a component.

## 10. Known exceptions and open work

- `SettingsWindow.qml` holds two filled buttons (Apply and Keep). They never show
  at the same time.
- The shell's display panel still applies changes at once. Settings Displays
  uses a draft.
- Shell surfaces outside Settings have no Tab path yet. They use their own
  key maps.

# DATUM Settings: UX (v2)

Status: built. All 13 pages use the v2 rows. Proposal and boards below;
"As built" at the end lists where the app differs.

Boards: `mockups/png/settings/ux-power-dark.png` and
`mockups/png/settings/ux-network-light.png` (source `mockups/settings/ux-*.html`,
`mockups/lib/settings-ux.js`).

| Power, dark | Network, light |
|---|---|
| ![](../mockups/png/settings/ux-power-dark.png) | ![](../mockups/png/settings/ux-network-light.png) |

## What is wrong now (biggest first)

1. **Controls are far from their labels.** Rows span about 1090 px: the
   label sits on the left, the control on the far right, a muted value in
   between. The eye travels the full width for every row.
2. **The value column repeats the control.** "SHOWN" next to an ON cell,
   "ON BY HAND" next to ON. Two places say one thing.
3. **Everything is 11 px mono caps.** Labels, values, buttons and section
   names look the same, so nothing leads. Caps mono suits keys and short
   tags, not sentences to read.
4. **ON / OFF cells are ambiguous.** One outlined cell that reads "OFF":
   is that the state, or a button that turns it off?
5. **Steppers are slow.** ◀ ▶ through 12 idle times or 25 display modes
   takes many clicks, and you cannot see the other choices.
6. **No feedback after a change.** Most pages save at once and say
   nothing. Only Displays shows a result.
7. **No keyboard path inside a page.** ▲ ▼ moves between pages, but you
   cannot Tab to a row and change it.
8. **Noise:** letter codes on sections (A, B, C), page numbers (02 / 13),
   "WRITES …" file paths in the header.
9. **The page list is a flat list of 13.** Related pages are not grouped.

## Changes

| # | Change | Fixes |
|---|---|---|
| 1 | Content column 720 px, left-aligned with a 64 px gutter. Each row is a two-column grid: text left, control right, 24 px apart | 1 |
| 2 | Drop the value column. The control shows the state. Read-only facts (lid action, tunnels) show as plain text where the control would be | 2 |
| 3 | Labels and hints in Geist sans, sentence case (14 px label, 12.5 px hint). Mono caps stays for section names, key legends and control text | 3 |
| 4 | Switch = a two-cell segmented control `OFF │ ON`, the live side filled with ink | 4 |
| 5 | Choices instead of steppers when there are 3 to 7 common values (idle times, battery levels, history size, profile). Steppers stay only for long ordered lists (display modes), and get a dropdown list on click | 5 |
| 6 | Status line at the bottom of the window: what changed, and UNDO for 6 s ("Lock after 5 min · saved"). Network uses it for progress ("Joining Studio …") | 6 |
| 7 | Tab and Shift+Tab move between rows; the row gets a 2 px ink focus ring; ← → change the value; Space flips a switch; Enter presses the row's button | 7 |
| 8 | Remove section letters, page numbers and file paths from the header. The file a page writes moves to About, under "Where settings live" | 8 |
| 9 | Group the page list: LOOK (Appearance), DEVICES (Displays, Brightness and night, Sound, Input), CONNECT (Network, Bluetooth), SYSTEM (Notifications, Power, Shortcuts, Default apps, Startup, About). Page names in sentence case | 9 |
| 10 | Wi-Fi rows: signal bars instead of a percentage, state in the hint ("Connected · WPA2", "Saved"). Joining opens an inline password row with JOIN and CANCEL; focus goes to the field | clarity |
| 11 | Default window 1200 × 860 instead of 1440 × 900: the 720 px column plus the page list fits with no empty half | 1 |

Kept: the window frame, the page list on the left, search on `/`, one red
element per window (KEEP on Displays, CONFIRM when a destructive action is
armed), the Fader for continuous values, and the 15 s revert for screens.

## Build order

1. Primitives: `Switch`, `Segmented` (choices), new `SettingRow` grid with
   sans labels and focus ring, `StatusLine` with undo.
2. Window: grouped page list, 1200 × 860, header without numbers or paths.
3. Pages, one at a time, in order of use: Power, Network, Appearance,
   Notifications, Brightness and night, Sound, Input, Displays, then the rest.
4. Keyboard path (Tab, arrows, Space, Enter) once all rows use the new row.

## As built

- Primitives in `shell/settings/`: `Segmented` (choices, and `Choice` is an
  alias), `Toggle` (`OFF │ ON` on top of `Segmented`), `Stepper` (◀ value ▶,
  with a full list on click when it has `options`), `Level` (a Fader with a
  dot-matrix value, as in the bar panels), `Bars`, `Status`
  (singleton for the status line). `SettingRow` is the two-column grid; it
  shows `value` as plain text when the row has no control, and adds it to
  the hint otherwise.
- Status line: every `settings.json` write from the app shows
  "<row> · <value> · saved" with UNDO for 6 s (Ctrl+Z also undoes). A drag
  that writes many times undoes to where it started. Pages that write
  elsewhere (theme mode, power profile, default apps, Wi-Fi, DND, night
  filter) post their own line, with UNDO where it can be reversed.
- Input and Startup rewrite their `hypr-*.lua` files on every write to
  their keys, so UNDO applies to Hyprland too.
- Keyboard: Tab, Shift+Tab, ▲ ▼ move between rows once a row has focus;
  ← → (or h l) change; Space or Enter press; ESC closes an open list, then
  leaves the rows, then closes the window.
- Idle times, battery levels, history size and key repeat are choices. Times
  of day (night filter, DND schedule), display modes and default apps are
  dropdowns: a box with ▼ that opens the whole list (over everything, closes
  on a click outside). On a focused row, ← → still pick the next value
  directly; Space opens the list, ▲ ▼ move, Enter picks.
- Accent: red lines mark attention (focus ring, focused text field, open
  dropdown, current page bar, a 16 px tick on each section rule, a dot on a
  fresh status line). Fills stay ink; KEEP and CONFIRM stay the only red
  fills.
- Notifications has a separate section, "Turns on by itself", for the
  automatic rules and the schedule.
- About lists "Where settings live" (the file each page writes).
- Displays edits wait in a draft: the canvas and rows show them, the status
  bar says what changed with DISCARD and SAVE (red). SAVE applies all of
  them at once and starts the 15 s KEEP / REVERT. Leaving the page drops
  the draft. The new primary screen is saved with the rest. The shell's
  display panel still applies at once.
- Sliders keep showing the dragged value after release until the device
  reports it (up to 2.5 s), and Brightness shows a new value at once and
  pauses its 2 s poll, so a slider never jumps back.

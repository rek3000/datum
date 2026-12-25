# DATUM Settings

A settings app for the Hyprland session, in the DATUM style. Panels cover
quick changes; Settings is where everything lives, with room to explain.

## Goals

1. One place for every DATUM and Hyprland setting, so nobody edits Lua by hand
   for daily things.
2. Never break Plasma. Settings shared with Plasma are shown, and changed only
   where both sessions should change together.
3. Every change applies live and can be undone. Display changes
   revert after 15 s unless kept. Input changes apply live with UNDO.
4. Same look as the shell: ruled pages, mono captions, `Cell` toggles,
   `Fader` sliders, key legends. Light and dark.

## Non-goals

- Replacing Plasma System Settings. Plasma-owned things (fonts, icons, Qt and
  GTK themes, accounts, printers, users) link out to it: Plasma's modules run
  fine inside Hyprland (`systemsettings kcm_fonts`).
- Writing Hyprland's main `hyprland.lua`. DATUM keeps writing only its own files.

## Architecture

- **Separate process.** `qs -p shell/settings.qml`, like the screenshot
  helper. A normal app window (tiles, has a title, closes with the usual
  keys), crash-isolated, and costs no memory while closed. A desktop entry
  "DATUM Settings" makes it show in the launcher; `datum settings [page]` and
  `:` actions open it on a page.
- **Shares code with the shell.** Same `theme/`, `primitives/` and `services/`
  (Displays, Night, Brightness, Network, Audio, Notifs). Panels and pages call
  the same functions, so they never disagree.
- **Live state between the two processes.** Settings that the running shell
  must follow (mode, night, DND rules) live in files the shell already
  watches (`FileView` with `watchChanges`), or go through the shell's IPC.

## Where each setting is stored

| Kind | File | Who reads it |
|---|---|---|
| DATUM look and behavior | `~/.config/datum/settings.json` (new; versioned schema, user-editable) | shell, Settings |
| Machine state (mode, night, launcher counts) | `~/.local/state/datum/*.json` (exists) | shell |
| Hyprland overrides (input, startup) | `~/.local/state/datum/hypr-*.lua`, loaded last by `hypr/init.lua`. Monitor layout: `monitors.lua`, loaded by `hypr/monitors.lua` | Hyprland at start; applied live with `hyprctl eval` |
| Shared with Plasma (default apps, keyboard layout) | `mimeapps.list`, `kxkbrc` | both sessions, on purpose |
| Plasma-owned (fonts, icons, themes) | `kdeglobals` and friends | read-only here, "Open in Plasma Settings" |

Rule: a page may write a shared file only when the user would expect the
change in both sessions (default browser: yes; mouse speed: no, that is
per session and goes to `hypr-input.lua`).

## Pages

| Page | Contents | Writes |
|---|---|---|
| Appearance | Light / dark / follow schedule; workspace numeral on/off; widgets on/off and order; bar clock format | settings.json, mode |
| Displays | Drag-to-arrange layout, mode, scale, rotation, VRR, primary screen, mirror. Draft, then SAVE and 15 s KEEP | monitors.lua, settings.json (primary) |
| Brightness and night | Per-screen brightness, night filter schedule (times), warmth | night.json, brightness.json (through shell IPC) |
| Sound | Output and input devices, per-app volume, alert sounds on/off | PipeWire (live) |
| Network | Wi-Fi list with signal, connect with password, forget; Ethernet; VPN status | NetworkManager (nmcli) |
| Bluetooth | Pair, connect, battery, forget | BlueZ |
| Input | Per-device pointer speed and acceleration, natural scroll, tap to click, keyboard repeat. Layouts and input method open Plasma and fcitx5 tools | hypr-input.lua (live, UNDO) |
| Notifications | DND schedule, auto-DND rules (fullscreen, sharing, mirrored), per-app popups on/off, history size | settings.json |
| Power | Idle timers (dim, lock, screen off, suspend, off by default), lid action (read-only), power profile, battery warnings | settings.json, power-profiles-daemon |
| Shortcuts | All binds from `hyprctl binds`, filter, conflict check. Editing is not built | none yet |
| Default apps | Browser, terminal, file manager, mail, image and video viewers | mimeapps.list (shared on purpose) |
| Startup | Apps started with the Hyprland session (DATUM's own list, never Plasma autostart) | settings.json, hypr-startup.lua |
| About | Versions (Hyprland, Quickshell, kernel), GPU in use, memory and CPU of the shell, the files Settings writes | none |

## Layout

A grouped page list on the left with search, the page on the right. Each
page has a header and a one-line summary. Rows have two columns: label and
hint, then the control. Labels and hints are Geist sans in sentence case;
section names, key legends and control text stay mono caps. One red fill
per window: KEEP on Displays, CONFIRM on an armed destructive button.

## How it works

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

## Status

All 13 pages are built. Still open: editing binds from the Shortcuts page.
Keyboard layouts open the system keyboard settings.

## Risks

- **Config drift.** Two writers (Settings and hand edits) on `hypr-*.lua`.
  Settings regenerates these files fully and marks them "written by DATUM
  Settings"; hand edits go in `hyprland.lua`.
- **Shared files.** Writing `kxkbrc` or `mimeapps.list` changes Plasma too.
  Those rows say so ("Also changes Plasma").
- **Wi-Fi passwords.** Use NetworkManager's secret agent flow, never store
  passwords in DATUM files.

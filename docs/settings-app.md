# DATUM Settings

A settings app for the Hyprland session, in the DATUM style. The bar panels are
for quick changes. Settings holds every option and has room to explain it.

## Goals

1. One place for every DATUM and Hyprland setting, so nobody edits Lua by hand
   for daily work.
2. Never break Plasma. Settings shows what it shares with Plasma. It changes a
   shared value only where both sessions should change together.
3. Apply every change live, and let the user undo it. Display changes revert
   after 15 s unless you keep them, except a move or a screen that you turn off.
   Input changes have UNDO.
4. The same look as the shell: ruled pages, mono captions, switches,
   `Fader` sliders and key hints, in light and dark.

## Non-goals

- Settings does not replace Plasma System Settings. Fonts, icons, Qt and GTK
  themes, accounts, printers and users belong to Plasma. Settings links to
  Plasma's modules, which run inside Hyprland (`systemsettings kcm_fonts`).
- Settings does not write `hyprland.lua`. DATUM writes only its own files.

## Architecture

- **Separate process.** Settings runs as `qs -p shell/settings.qml`, like the
  screenshot helper. It is a normal app window: it tiles, has a title and closes
  with the usual keys. If it crashes, the shell keeps running. It uses no memory
  while closed. The desktop entry "DATUM Settings" shows it in the launcher.
  `datum settings [page]` and the `:` actions open it on a page.
- **Shared code.** Settings uses the same `theme/`, `primitives/` and
  `services/` as the shell (Displays, Night, Brightness, Network, Audio,
  Notifs). Panels and pages call the same functions, so they always agree.
- **Live state.** The shell must follow some settings (mode, night, do not
  disturb rules). These are in files that the shell watches (`FileView` with
  `watchChanges`), or Settings sends them over the shell's IPC.

## Where each setting is stored

| Kind | File | Who reads it |
|---|---|---|
| DATUM look and behavior | `~/.config/datum/settings.json` (versioned schema, you can edit it) | shell, Settings |
| Machine state (mode, night, launcher counts) | `~/.local/state/datum/*.json` | shell |
| Hyprland overrides (input, startup) | `~/.local/state/datum/hypr-*.lua`, loaded last by `hypr/init.lua`. Monitor layout: `monitors.lua`, loaded by `hypr/monitors.lua` | Hyprland at start. Settings also applies them live with `hyprctl eval` |
| Shared with Plasma (default apps, keyboard layout) | `mimeapps.list`, `kxkbrc` | both sessions, on purpose |
| Owned by Plasma (fonts, icons, themes) | `kdeglobals` and related files | read-only here, "Open in Plasma Settings" |

A page may write a shared file only when the user would expect the change in both
sessions. The default browser is an example. Mouse speed is per session, so it
goes to `hypr-input.lua`.

## Pages

The list has four groups: This PC (Appearance to Power), Connect (Network,
Bluetooth), Control (Input, Shortcuts) and System (the rest).

| Page | Contents | Writes |
|---|---|---|
| Appearance | Text font, label font. Light or dark, apps follow the mode, bar position and shape, reduce motion. Desktop tiles, wallpaper and shade | settings.json, mode |
| Displays | Layout by drag, mode, scale, rotation, VRR, primary screen, mirror. Draft, then APPLY and 15 s KEEP | monitors.lua, settings.json (primary) |
| Brightness and night | Brightness per screen, night filter schedule and warmth | night.json, brightness.json (through shell IPC) |
| Sound | Output and input devices, volume per app, alert sounds | PipeWire (live) |
| Power | Idle timers (dim, lock, screen off, suspend, which is off by default), lid action (read-only), power profile, charge limit, battery warnings | settings.json, power-profiles-daemon, UPower |
| Network | Wi-Fi list with signal, connect with password, forget. Ethernet, VPN status | NetworkManager (nmcli) |
| Bluetooth | Pair, connect, battery, forget | BlueZ |
| Input | Pointer speed and acceleration per device, natural scroll, tap to click, key repeat. Layouts and input method open the Plasma and fcitx5 tools | hypr-input.lua (live, UNDO) |
| Shortcuts | All binds from `hyprctl binds`, filter, conflict check. You can edit DATUM binds | binds.json |
| Notifications | Do not disturb schedule and automatic rules (fullscreen, sharing, mirrored), popups per app, history size | settings.json |
| Default apps | Browser, file manager, mail, text, images, video, music, PDF | mimeapps.list (shared on purpose) |
| Startup | Apps that start with the Hyprland session. This is DATUM's own list, never Plasma autostart | settings.json, hypr-startup.lua |
| Time and place | Clock, date, week start, week numbers, time zone, place | settings.json |
| About | Versions (Hyprland, Quickshell, kernel), graphics cards, memory and CPU of the shell, the files that Settings writes | none |

## Layout

A grouped page list with search is on the left, and the page is on the right.
Each page has a header and a one-line summary. Rows have two columns: label and
hint, then the control. The header can show the page's main value
(volume, charge), but it does not repeat the other rows.

The window opens at 1200 x 760. The minimum is 800 x 500, so that it fits a
1920 x 1080 screen at a scale of 200 %. Under 1000 px the page list and
the margins get narrower, and a message replaces the key hints. The page list
scrolls.

Labels and hints are Geist sans in sentence case. Section names, key hints and
control text are mono caps. Each window has one red fill: KEEP on Displays, or
CONFIRM on an armed destructive button.

## How it works

- **Controls** are in `shell/settings/`:
  - `Button`, `ConfirmButton`, `Toggle`, `Choice` and `Dropdown` are in
    `shell/primitives/`, because the bar panels use them too.
  - `Level` is a Fader with its value beside it in the label font. The mouse
    wheel over it scrolls the page.
  - `Bars` shows levels, and `Status` is the singleton for the status line.
  - `SettingRow` is the two-column grid. A row without a control shows `value`
    as plain text. Otherwise it adds `value` to the hint. A row with
    `dim` takes no clicks, but its hint stays readable.
- **Status line.** Each write to `settings.json` shows
  "<row> · <value> · saved" with UNDO for 6 s. Ctrl+Z also undoes it. After a
  drag with many writes, UNDO returns to the start of the drag. Pages that write
  elsewhere post their own line, with UNDO where the change can be reversed.
- **Input and Startup** write their `hypr-*.lua` files again on every change to
  their keys, so UNDO applies to Hyprland too.
- **Keyboard:**
  - Tab, Shift+Tab, ▲ and ▼ move between rows once a row has focus.
  - ← and → (or h and l) change the value. Space or Enter presses.
  - ESC closes an open list, then leaves the rows, then closes the window.
- **Dropdowns.** Times of day, display modes and default apps use a box with ▼.
  It opens the whole list over everything, and a click outside closes it. On a
  focused row, ← and → pick the next value. Space opens the list, ▲ and ▼ move,
  and Enter picks. Letters typed within 1 s jump to the first entry that starts
  with them. J and K move only in lists of up to 11 entries, or when no entry
  starts with that letter. Idle times, battery levels, history size and key
  repeat are choices.
- **Marks.** A lit bar marks the current page and the current choice. A light ring
  shows the keyboard focus. Red marks only a problem, a fresh status line and the
  second step of a dangerous button.
- **Notifications** has a section, "Turns on by itself", for the automatic rules
  and the schedule.
- **About** has a list, "Where settings live", with the file that each page
  writes.
- **Displays** keeps edits in a draft. The canvas and the rows show them, and the
  status bar says what changed, with Discard and Apply. Apply applies all
  edits at once and starts the 15 s Keep or Revert. The page list and
  ESC do not leave the page while there is a draft. The new primary
  screen is saved with the rest. The display panel in the shell still applies each change at once.
- **Sliders** show the dragged value after release until the device reports it
  (up to 2.5 s). Brightness shows a new value at once and pauses its 2 s poll.
  A slider never jumps back.

## Status

All 14 pages are built. Keyboard layouts open the system keyboard settings.

## Risks

- **Two writers.** Settings and hand edits can both change `hypr-*.lua`.
  Settings writes these files in full and marks them "Written by DATUM
  Settings". Put hand edits in `~/.config/datum/local.lua`.
- **Shared files.** A change to `kxkbrc` or `mimeapps.list` changes Plasma too.
  Those rows say so ("Also changes Plasma").
- **Wi-Fi passwords.** NetworkManager stores them. DATUM never writes a password
  to its own files.

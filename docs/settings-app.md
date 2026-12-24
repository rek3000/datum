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
| About | Versions (Hyprland, Quickshell, kernel), GPU in use, `doctor.sh` results, memory and CPU of the shell | none |

## Layout

A grouped page list on the left with search, the page on the right. Each
page has a header and a one-line summary. Rows have two columns: label and
hint, then the control. Details in [settings-ux.md](settings-ux.md).

## Status

All pages are built (S0 to S5). Still open: editing binds from the
Shortcuts page, and keyboard layouts (they open Plasma's page, since
`kxkbrc` is shared).

## Phases

| Phase | Scope | Done when |
|---|---|---|
| S0 | Mockups of the shell window, Displays and Input pages in light and dark | Boards reviewed |
| S1 | Window, page list, search, Appearance, About; `datum settings`; desktop entry | Opens from the launcher, mode change shows live in the shell |
| S2 | Displays (drag layout), Brightness and night, Sound | Feature parity with the panels plus layout and schedules |
| S3 | Network (Wi-Fi connect), Bluetooth, Notifications | Can join a new Wi-Fi network and pair a device without a terminal |
| S4 | Input, Power, Shortcuts | Mouse and idle settings survive a re-login; binds editable |
| S5 | Default apps, Startup, polish, performance check | Every page tested in light and dark; Plasma checklist passes |

## S0 mockups

Source: `mockups/settings/*.html` and `mockups/lib/settings.js`. Render with
`mockups/render.sh settings/*.html`. Data is this machine's real setup.

| Page | Light | Dark |
|---|---|---|
| Displays | ![](../mockups/png/settings/displays-light.png) | ![](../mockups/png/settings/displays-dark.png) |
| Input | ![](../mockups/png/settings/input-light.png) | ![](../mockups/png/settings/input-dark.png) |

These v1 boards are superseded by the v2 layout in
[settings-ux.md](settings-ux.md), which is what the app now builds. Kept
from v1:
- One red element per window: KEEP in the Displays revert bar, CONFIRM on
  an armed destructive button.
- Displays: a layout canvas at true logical sizes (eDP-1 at scale 1.5 is
  1280×720), screen tabs, then rows. Screen-level changes use the 15 s revert.
- Input: one row per physical device (USB receivers that expose two nodes
  show once). Pointer changes apply live with no revert. Keyboard layout
  says "Also changes Plasma".

## Risks

- **Config drift.** Two writers (Settings and hand edits) on `hypr-*.lua`.
  Settings regenerates these files fully and marks them "written by DATUM
  Settings"; hand edits go in `hyprland.lua`.
- **Shared files.** Writing `kxkbrc` or `mimeapps.list` changes Plasma too.
  Those rows say so ("Also changes Plasma").
- **Wi-Fi passwords.** Use NetworkManager's secret agent flow, never store
  passwords in DATUM files.

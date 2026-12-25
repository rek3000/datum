# Components

Each section lists purpose, layout, data source, interactions, and open
questions. Data sources are Quickshell modules unless noted.

## 1. Bar

Top edge, 32 px, full width, `paper` background with a 1 px `ink` rule on the
bottom edge. Laid out on a 12-column grid.

```
 ▚ DATUM │ 01 02 [03] 04 ·· │      ghostty - ~/Projects/personal      │ ▣ ▣ ▣ │ NET WLAN  VOL 62  BAT 81 │ 24.12.26  12:30
```

| Zone | Content |
|---|---|
| Left | Mark (opens launcher), workspace cells |
| Center | Active window: `WIN` caption plus the window title in Geist |
| Right | Systray cells, status readouts, date and time |

- Data: `Quickshell.Hyprland` (workspaces, active window), `Quickshell.Services.UPower`,
  `Quickshell.Services.Pipewire`, `Quickshell.Networking`.
- Clicking a readout opens its panel (network, audio, battery) anchored under it.
- Scroll on `VOL` changes volume. Scroll on workspaces switches workspace.
- Per-monitor instance. Only the primary monitor shows the tray.

## 2. Systray

- StatusNotifierItem via `Quickshell.Services.SystemTray`.
- Each item is a 24 px `Cell`. Icons are colorized to `ink`.
- Menus open through `QsMenuOpener` and are rendered as a DATUM `MenuList`, so
  app menus look native.
- Items needing attention get a `signal` dot in the cell corner.
- Overflow: more than 6 items collapse into a `+3` cell.
- `xembedsniproxy` (Plasma's bridge for old XEmbed tray icons) is not started.
  Add it to `hypr/autostart.lua` only if an app still needs XEmbed.

## 3. Workspaces

- Cells `01` to `09`. States: empty (`inkFaint`), occupied (`ink`), active
  (inverse block in `signal`), urgent (blinking `signal` outline, 2 Hz, 3 times).
- Shows only occupied workspaces plus the active one, so the bar stays short.
- dwm style (`hypr/workspaces.lua`): every screen has its own 1-9 and each bar
  shows only its screen's workspaces. Super+1..9 shows N on the screen you are
  on, Super+Shift+1..9 sends the window there without following, Super+Tab
  goes back to the previous workspace on that screen, Super+W opens the
  Overview. External screens own 1-9 (then 11-19, ...); the laptop panel
  comes last. Wheel on the cells cycles this screen's workspaces only.
- Hover a cell to see a tooltip `MetaBlock` listing its windows by class.
- Wallpaper numeral mirrors the active workspace (see Widgets).
- Overview (Super+W, `shell/overview/Overview.qml`), laid out like a
  contact sheet: each workspace in use is a numbered frame (tile index = the
  workspace number, the current one has the inverse head). Windows sit at
  their real place and size as live captures, with the class on a
  tab like the window decoration. Titles are never shown. Click or Enter
  focuses a window, a click on a frame goes to that workspace, dragging a
  window onto another frame moves it there, arrows or Tab select, 1-9 jump,
  Esc closes. The selected window has the red focus ring.
  It runs as its own GPU-rendered process (`shell/overview.qml`, about 0.3 s
  to open) because the shell's software renderer draws captures blank. It
  uses no memory while closed.

## 4. Launcher

Centered, 600 px wide. Design: option A in `mockups/png/v3/15-launcher.png`.

```
 Search apps                              1 / 157
 ================================================
 [Apps] [/] Files  [:] Settings  [#] Clipboard ...
 ------------------------------------------------
 USED MOST
 (icon) Ghostty              Terminal Emulator [↵]
 (icon) Dolphin                       File Manager
 ALL APPS
 (icon) Advanced Network Configuration    Settings
 ------------------------------------------------
 [↵] Open   [▲][▼] Select   [ESC] Close
```

- With nothing typed, the four apps opened most come first, then all apps from
  A to Z. Typing ranks by match, and the typed letters are underlined.
- Mode tabs under the prompt. Each cap is the prefix that switches from the
  keyboard: apps (none), `/` files, `:` settings and actions, `#` clipboard,
  `=` calculator, `>` shell command. A click swaps the prefix and keeps the
  text. Super+Space opens the launcher.
- The mouse wheel scrolls three rows per notch. Hover only tints a row.
- Data: `DesktopEntries` for apps, `fd` for files.
- Ranking: match plus launch count, stored in `~/.local/state/datum/`.
- Built in the shell, not Vicinae.
- Clipboard history: `#` mode, see below.

### Files and settings modes

- `/` searches files and folders under `~` with `fd` (hidden and git-ignored
  files skipped). Words match in order across the path: `/datum shell` finds
  `~/Projects/.../datum/shell`. Enter opens with `xdg-open`, Shift+Enter opens
  the containing folder. Super+/ opens the launcher in this mode.
- `:` lists settings and actions: dark mode, Wi-Fi, mute, mic mute, do not
  disturb, night filter, the five panels, DATUM Settings, clear notification history, lock, suspend, the
  session menu, restart the input method (fcitx5), reload Hyprland, restart
  the shell.
  Toggles show their state (`ON` / `OFF`). Log out, reboot and shut down go
  through the session menu, which asks for a second Enter. Super+; opens it.
  "Clear clipboard history" runs on the second Enter.
- `#` lists clipboard history, newest first, and filters as you type. Enter
  copies the entry back, Shift+Delete removes it. Images show as
  `Image 12 KiB png 100x100`. Super+Shift+V opens it (Super+V stays the float
  toggle). The shell runs `wl-paste --watch cliphist store` with the store in
  `$XDG_RUNTIME_DIR/datum/clipboard.db`: memory only, 200 entries, gone at
  log out. Copies marked sensitive by a password manager are never kept.
  Plasma keeps using Klipper.
- `qs -c datum ipc call launcher query <text>` opens the launcher prefilled.

## 5. Window decoration

Built: v1, Hyprland borders only, colored from the tokens (`inkFaint`
inactive, `ink` active, no shadow). No titlebars. hyprbars is not used (see
component research). Group bars still use the Hyprland default.

Open: v3, a Quickshell overlay tab (`03 / GHOSTTY`) pinned to the active
window's top-left corner via IPC geometry. Needs a lag test while windows move.

## 6. Lock screen

Built with `WlSessionLock` (ext-session-lock) and `Quickshell.Services.Pam`.
Layout follows the editorial poster.

```
 DATUM / SESSION LOCK          HOST datum          REV 0.1
 ────────────────────────────────────────────────────────
 USER                          DATE
 user                           WED 24 DEC 2026

                                    12
                                    30
 ────────────────────────────────────────────────────────
 PASSPHRASE ▶ ■■■■■■■_
 UNLOCK : ↵      SUSPEND : CTRL S      LAYOUT : US
 ────────────────────────────────────────────────────────
 BAT 81   NET WLAN   ▥▥▥▥▥▥   35.0456° N 85.3097° W
```

- Time in display numerals at 360 px or larger, stacked.
- Password feedback: block glyphs, a `TickScale` shake on failure, caps lock
  warning as a `signal` label.
- Shows media controls if something is playing.
- Safety: if the shell crashes, Hyprland keeps the session locked
  (`misc.allow_session_lock_restore`), and the restarted shell locks again. No
  hyprlock fallback. Locking must never fail open.
- Triggered by Super+L, `shell/idle` (dim 4:30, lock 5:00, screens off 5:30,
  no idle suspend by default), `loginctl lock-session` and before sleep. Details in
  `docs/lock.md`.

## 7. Widgets

Live on the background layer. Hidden while any window covers them, so the
resting desktop stays calm.

| Widget | Description |
|---|---|
| Workspace numeral | Huge outlined workspace number, bottom right. Always on |
| Specimen clock | Poster-style time and date block with captions |
| System readout | CPU, memory, temperature, disk as `TickScale` rows with Doto values |
| Now playing | Track metadata as a `MetaBlock`, barcode visualizer from PipeWire peaks (`PwNodePeakMonitor`) |

The calendar lives in the clock panel, not on the desktop. No weather widget.

## 8. Notifications

- `Quickshell.Services.Notifications` owns `org.freedesktop.Notifications`.
  It must start before other autostarted apps (see coexistence doc).
- Cards are tickets, top right, 360 px wide:
  `MSG 014 / FIREFOX / 12:31`, a rule, summary in Geist, body, action cells.
- Critical notifications get a `signal` header bar and stay until dismissed.
- History lives in the clock panel under the calendar: the last 6 of up to 50
  (memory only, gone on restart), with `CLEAR`. Do-not-disturb is a cell in the
  same panel and a `:` action. With it on, only critical notifications pop up,
  the rest go straight to history, and the bar shows `DND`.
- Do not disturb also turns on by itself, like Plasma's defaults, while a
  fullscreen window is focused, while the screen is shared (Hyprland
  `screencast` event), or while screens mirror. The panel shows the reason
  (`DND · AUTO: FULLSCREEN`). `qs -c datum ipc call notifs status` prints the
  state without titles.

## 9. OSD

Volume, brightness, mic mute, keyboard layout. Bottom center, 280 px, 1.2 s.
Shows a `TickScale` and the value in Doto. Never steals focus.

## Screenshots

`shell/shot/`, with Spectacle's shortcuts:

| Key | Takes |
|---|---|
| Print | Frozen screen with a mode bar: drag a region, or W window, U window under the pointer, S screen, A all; D sets a delay (0, 3, 5, 10 s) |
| Meta+Shift+Print | A region |
| Meta+Print | The active window |
| Meta+Ctrl+Print | The window under the pointer |
| Alt+Print | The current monitor |
| Shift+Print | All monitors in one image (grim; without it, the current monitor) |

The image goes to the clipboard at once (like Spectacle's "copy image"
setting), then an options card shows a preview and: Save (Ctrl+S, to
`~/Pictures/Screenshots/Screenshot_YYYYMMDD_HHMMSS.png`), Save as
(Ctrl+Shift+S, kdialog or zenity), Copy image (Ctrl+C), Copy path
(Ctrl+Shift+C), Annotate (Ctrl+E, opens Spectacle's editor), Open (Ctrl+O),
New screenshot (Ctrl+N), Discard (Esc). Runs as a short-lived second
Quickshell process (`shell/screenshot.qml`), because inside the main shell
the capture never starts under the software renderer. Region, window and
screen captures need no extra tools.

## Battery

`BAT` turns `signal` red at 15 % or less while discharging. A notification
warns at 15 %, a critical one at 5 %, once per discharge.

## 10. Power and session menu

Built in `shell/session/SessionMenu.qml`. Open it with Super+Escape, a click on
the DATUM mark, or `datum session`.

Five large buttons in two groups: "Apps stay open" (Lock, Suspend) and
"Closes N windows" (Log out, Reboot, Shut down), where N is the real window
count. Arrows and Enter, a click, or one letter (L S O R P) pick a button.
Every item that closes apps needs a second press within 3 s: the button turns
`signal` red, says "Press again" and shows the time left as a bar. Moving the
selection disarms it, and a held key never confirms. There is no Switch to
Plasma item. Design: option A in `mockups/png/v3/16-session.png`.

## 10b. First-run tour

Built in `shell/tour/Tour.qml`. Five steps in the terminal-menu style:
welcome, mode (light or dark), face (Geist or Sometype Mono, with the clock
as a preview), desktop tiles, and the keys to know. Each choice applies at
once, so the desktop behind is the preview. A track of five cells shows the
step. Enter chooses, arrows or Tab step, Esc skips. It opens once, a few
seconds after the first start, and never over a fullscreen window
(`settings.json` `tour.done`). Replay with `:tour` in the launcher or
`qs -c datum ipc call tour open`.

## 11. Quick settings panels

Built in `shell/panels/`. Each grows out of its bar readout: the readout turns
into an open tab (panel paper, two side rules, the bar's edge cut away) and the
card hangs from the bar edge with a matching gap in its border, so they read as
one shape. No header: the readout is the title. Toggles are two-state `Cell`s
(`ON` / `OFF`), not iOS switches. Click outside or press Esc to close. IPC:
`qs -c datum ipc call panel toggle <name>`.

Every panel answers the keyboard. `?` shows its key legend at the bottom.
`VOL` and `BRI` take a typed number: type `40`, the header reads `SET 40_ ↵`,
Enter sets it, Esc clears it. Letters: `M` mute (VOL), `N` night filter and
`D` display (BRI), `S` `B` `P` power profile (BAT), `W` Wi-Fi (NET), arrows and
`T` (calendar). Scripts can type too: `qs -c datum ipc call panel press battery s`.
The launcher's `:` mode sets numbers directly: `:vol 40`, `:bri 60`.

Hover `NET` or `BAT` for 450 ms to see what the number did recently, drawn as
a barcode with the newest sample on the right (`bar/HistoryTip.qml`,
`services/History.qml`). `NET`: down plus up every 2 s for 2 minutes, read
from `/proc/net/dev`. `BAT`: charge in 15 minute steps over 6 hours, from
UPower's own history file, so it has data from before the shell started.

| Readout | Panel |
|---|---|
| `NET` | Wi-Fi, Ethernet and VPN interfaces from NetworkManager. Wi-Fi toggles the radio, Ethernet connects or disconnects. VPN tunnels are shown only. Wi-Fi signal as a marker. Bridges and veth links are counted, not listed |
| `VOL` | Output device and each playing app with a `Fader` (click, drag or wheel). Click a name to mute. Click another output to make it the default. Wheel on `VOL` changes volume |
| Clock | Month grid with ISO week, today inverse. Wheel or arrows change month. Below it the log and do not disturb. The log is one line per entry, `014  22:41  POWER  On battery`: notifications plus system events (plugged in or on battery, power profile, network up or down, do not disturb). Every entry has a running number for the session, and the same number heads its notification ticket. `qs -c datum ipc call notifs log` prints it |
| `BRI` | Brightness per screen: backlight on the laptop, DDC/CI on monitors, software dimming where DDC/CI writes are ignored (details in `services/Brightness.qml`). Night filter on by hand or on a schedule, 2500 to 6500 K. Wheel on `BRI` changes the primary screen; the key reads `NIGHT` while the filter is on |
| `BAT` / `CHG` | Charge as a number and a 20-step meter (red when low on battery), state in the header. Time left or time to full, power draw, energy now and full, health when UPower knows it. Power profile Saver / Balanced / Performance through power-profiles-daemon, the same setting Plasma uses. A link opens Settings > Power |
| Display (from the brightness panel or `:`) | Each screen: on or off, mode (resolution and refresh) with ◀ ▶ or a full list, scale 1 / 1.25 / 1.5 / 2. Every change applies at once and reverts after 15 s unless you press `KEEP`, like Plasma. Kept layouts go to `~/.local/state/datum/monitors.lua`, which `hypr/monitors.lua` loads |

The night filter and software brightness share one colour matrix (CTM) per
screen. `ctm/datum-ctm` is a small C client for Hyprland's CTM protocol.
`hypr/run-shell.sh` builds it into `~/.cache/datum/` when its source changes,
and `services/Ctm.qml` feeds it one line per screen. The display hardware
applies the matrix, so it costs no GPU time and does not show in screenshots.
If the shell exits, the matrix resets. Settings:
`~/.local/state/datum/night.json`. IPC: `qs -c datum ipc call night on|off|toggle|status`.

There is no Bluetooth panel. Bluetooth is a page in the Settings app.

## Settings app

`datum settings [page]` (Super+comma, the "DATUM Settings" launcher entry, or
`: settings`) opens `shell/settings.qml` as its own Quickshell process. A
second call switches the page of the open window over IPC. Hyprland floats
and centers it at 1200×860 (rule `datum-settings` in `hypr/look.lua`).
The UX is described in [settings-app.md](settings-app.md).

- Left: page list in groups (LOOK, DEVICES, CONNECT, SYSTEM and more). ▲ ▼
  or click to switch. Hover never switches pages. Search (`/`) matches pages
  and single settings and jumps to the row.
- Right: rows in two columns (label and hint, then the control). Controls
  are `Segmented`, `Toggle`, `Stepper` (a dropdown when it has options) and
  `Level` (a Fader with a dot-matrix value). They live in `shell/settings/`.
- Status line: each write shows the row, the value and UNDO for 6 s
  (Ctrl+Z also undoes).
- Keyboard: Tab and ▲ ▼ move between rows, ← → change, Space or Enter
  press, ESC steps back and then closes the window.
- Pages: Appearance, Displays, Brightness and night, Sound, Network,
  Bluetooth, Input, Notifications, Power, Shortcuts, Default apps, Startup,
  About (versions, GPUs and which one renders, shell memory and CPU,
  where settings live).
- Displays: a canvas at true logical sizes. Drag a screen and it snaps to
  the nearest edge of another (edges align when within 1/8 of its size).
  Mode, scale, rotation, VRR, primary, mirror and on/off per screen. Edits
  wait in a draft with DISCARD and SAVE. SAVE applies them at once and
  starts the 15 s KEEP / REVERT. Leaving the page drops the draft. Primary
  is `displays.primary` in settings.json. The shell's display panel still
  applies each change at once.
- Brightness and night talks to the shell over IPC (`brightness set|status`,
  `night set <key> <value>`), because the shell owns the backlight, DDC/CI
  and the colour matrix. A second owner would fight over them. Sliders keep
  the dragged value after release until the device reports it.
- Network: Wi-Fi list with join, disconnect and forget (double confirm).
  Passwords go to `nmcli --ask` on stdin, never on the command line, and
  NetworkManager stores them. Also wired and tunnel devices, and VPNs.
- Bluetooth: Quickshell's BlueZ module. Radio, scan (stops when the page
  closes), pair, connect, forget.
- Notifications: do not disturb over shell IPC. The auto rules, a daily
  schedule, history size and per-app popups live in settings.json.
- Input: per-device speed and profile, touchpad, key repeat. Written to
  `~/.local/state/datum/hypr-input.lua` (loaded last by `hypr/init.lua`) and
  applied live. Layouts and the input method open Plasma's and fcitx5's
  own tools, because those settings are shared.
- Power: idle times (suspend is off by default), battery warnings,
  power profile, lid action (read-only, logind).
- Shortcuts: every bind with a filter and a conflict check. DATUM binds
  carry a description. Lua binds from hyprland.lua show their dispatcher.
  Editing binds is not built.
- Default apps: xdg-mime, shared with Plasma on purpose. Startup: DATUM's
  own list, written to `hypr-startup.lua`, never Plasma's autostart.
- Sound uses PipeWire directly: default output and input, their volume and
  mute, and each playing app by name only (tab titles can be private).
- Look settings live in `~/.config/datum/settings.json` (`services/Settings.qml`).
  Both processes watch the file. It is written in place, because an atomic
  rename drops the other process's file watch.

## Mode

`datum mode light|dark|toggle` writes `~/.local/state/datum/mode`. The shell
watches the file and switches at once. Only the DATUM shell changes: Plasma and
app themes share `kdeglobals` with Plasma, so DATUM does not touch them.

## Privacy

Private browsing never appears on DATUM surfaces (`services/Privacy.qml`):

- The bar shows `Private window` instead of a private window's title.
- Now playing skips private tabs. Firefox-family browsers (Zen, Firefox)
  already hide private metadata and report only the browser name, so those
  players are skipped and a normal tab still shows. Chromium-family browsers
  do not hide it, so their player is skipped while an incognito window is open.

## 12. Wallpaper

Flat `paper` color plus the workspace numeral widget. No grain shader, no
photo wallpapers.

## 13. App theming

Not built. Today apps follow the Plasma theme (`kdeglobals`). The plan, so
apps do not clash with the shell:

- Qt: `qt6ct` palette generated from the theme tokens (Hyprland session only,
  see coexistence doc).
- GTK: a generated `gtk.css` override for libadwaita accent and window colors.
- Terminal: ghostty color files generated from the same tokens.
- Hyprland borders and group bars read the same tokens.

`datum mode light|dark` would then regenerate all of these.

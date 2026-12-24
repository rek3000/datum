# Components

Each section lists purpose, layout, data source, interactions, and open
questions. Data sources are Quickshell modules unless noted.

## 1. Bar

Top edge, 32 px, full width, `paper` background with a 1 px `ink` rule on the
bottom edge. Laid out on a 12-column grid.

```
 ▚ DATUM │ 01 02 [03] 04 ·· │ WIN  ghostty — ~/Projects/personal      │ ▣ ▣ ▣ │ NET WLAN  VOL 62  BAT 81 │ 24.12.26  12:30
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
- Note: `xembedsniproxy` is Plasma's bridge for old XEmbed tray icons. Start it in
  Hyprland too if any app still needs XEmbed.

## 3. Workspaces

- Cells `01` to `09`. States: empty (`inkFaint`), occupied (`ink`), active
  (inverse block in `signal`), urgent (blinking `signal` outline, 2 Hz, 3 times).
- Shows only occupied workspaces plus the active one, so the bar stays short.
- Hover a cell to see a tooltip `MetaBlock` listing its windows by class.
- Wallpaper numeral mirrors the active workspace (see Widgets).
- Later: an overview (Super + Tab) laid out like a contact sheet, each workspace a
  numbered frame.

## 4. Launcher

Styled after the terminal menu reference. Centered, 560 px wide.

```
 -------------- RUN --------------
 ▶ firefox_
 ─────────────────────────────────
 [ FIREFOX                    APP ]
   FIREFOX DEVELOPER EDITION  APP
   FILES: firefox-profile     DIR
 ─────────────────────────────────
 SELECT : ▲ ▼    OPEN : ↵    MODE : TAB
```

- Modes by prefix: apps (default), `>` shell command, `=` calculator, `:`
  clipboard history, `@` open windows, `/` files, `!` power actions.
- Data: `DesktopEntries` for apps, `cliphist` for clipboard, Hyprland IPC for
  windows, `qalc` for math.
- Ranking: fuzzy match plus launch frequency, stored in `~/.local/state/datum/`.
- The selection bar snaps. The header types on when opened.
- Open question: build our own or theme Vicinae. Own first, since the MenuList
  primitive is reused by tray menus and the power menu anyway.

### Files and settings modes

- `/` searches files and folders under `~` with `fd` (hidden and git-ignored
  files skipped). Words match in order across the path: `/datum shell` finds
  `~/Projects/.../datum/shell`. Enter opens with `xdg-open`, Shift+Enter opens
  the containing folder. Super+/ opens the launcher in this mode.
- `:` lists settings and actions: dark mode, Wi-Fi, mute, mic mute, the three
  panels, lock, suspend, the session menu, reload Hyprland, restart the shell.
  Toggles show their state (`ON` / `OFF`). Log out, reboot and shut down go
  through the session menu, which asks for a second Enter. Super+; opens it.
- `qs -c datum ipc call launcher query <text>` opens the launcher prefilled.

## 5. Window decoration

Hyprland draws no titlebars by default, so decoration is mostly border work.
Three options, in order:

| Stage | Approach | Trade-off |
|---|---|---|
| v1 | Hyprland borders only: 1 px, `inkFaint` inactive, `ink` active , radius 0 to 4 px, no shadow | Clean and fast. No title on screen |
| v2 | `hyprbars` plugin: 22 px bar with mono caps class and index, `MetaBlock` style, close button as `×` cell | Real titlebars. Plugin must be rebuilt on every Hyprland update |
| v3 | Quickshell overlay tab: a small label (`03 / GHOSTTY`) pinned to the active window's top-left corner via IPC geometry | Most distinctive. Risk of lag while windows move. Prototype first |

Also style group bars (tabbed windows) as a row of `Cell` tabs.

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
- Safety: if the Quickshell lock crashes, Hyprland keeps the session locked.
  Keep a `hyprlock` config with the same look as the fallback and bind a recovery
  path (`misc:allow_session_lock_restore`). Locking must never fail open.
- Triggered by hypridle (5 min dim, 10 min lock, 20 min suspend) and before sleep.

## 7. Widgets

Live on the background layer. Hidden while any window covers them, so the
resting desktop stays calm.

| Widget | Description |
|---|---|
| Workspace numeral | Huge outlined workspace number, bottom right. Always on |
| Specimen clock | Poster-style time and date block with captions |
| System readout | CPU, memory, temperature, disk as `TickScale` rows with Doto values |
| Calendar | Month grid, today in an inverse cell, events from a local `.ics` later |
| Now playing | Track metadata as a `MetaBlock`, barcode visualizer from `cava` |
| Weather | One line: `TEMP 27°C  HUM 71%  WIND 4 KM/H`, optional |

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

`shell/shot/`. Print freezes the screen and you drag a rectangle (the size
shows in pixels; Enter takes the whole screen, Esc cancels). Shift+Print takes
the focused monitor at once. Files go to `~/Pictures/Screenshots`
(`Screenshot_YYYYMMDD_HHMMSS.png`), are copied to the clipboard, and a
notification shows the path. Runs as a short-lived second Quickshell process
(`shell/screenshot.qml`): inside the main shell the capture never starts under
the software renderer. No grim or slurp needed.

## Battery

`BAT` turns `signal` red at 15 % or less while discharging. A notification
warns at 15 %, a critical one at 5 %, once per discharge.

## 10. Power and session menu

Built in `shell/session/SessionMenu.qml`. Open it with Super+Escape, a click on
the DATUM mark, or `datum session`.

A `MenuList` in the terminal style: `LOCK`, `SUSPEND`, `LOG OUT`,
`REBOOT`, `SHUT DOWN`. Every item that closes apps needs a
second Enter (or click) within 3 s. The armed row turns `signal` red and shows
`↵ AGAIN`. Moving the selection disarms it.

## 11. Quick settings panels

Built in `shell/panels/`. Each is a card anchored under its bar readout, with a
`PANEL / NAME` header and toggles drawn as two-state `Cell`s (`ON` / `OFF`), not
iOS switches. Click outside or press Esc to close. IPC:
`qs -c datum ipc call panel toggle network|audio|calendar`.

| Readout | Panel |
|---|---|
| `NET` | Wi-Fi, Ethernet and VPN interfaces from NetworkManager. Wi-Fi toggles the radio, Ethernet connects or disconnects. VPN tunnels are shown only. Wi-Fi signal as a marker. Bridges and veth links are counted, not listed |
| `VOL` | Output device and each playing app with a `Fader` (click, drag or wheel). Click a name to mute. Click another output to make it the default. Wheel on `VOL` changes volume |
| Clock | Month grid with ISO week, today inverse. Wheel or arrows change month |

| `BRI` | Brightness per screen: laptop backlight (brightnessctl) and external monitors over DDC/CI (ddcutil, VCP 0x10, about 1 s to apply). Night filter: on by hand or on a schedule (19:00 to 07:00), warmth 2500 to 6500 K. Wheel on `BRI` changes the primary screen. The key reads `NIGHT` while the filter is on |
| Display (from the brightness panel or `:`) | Each screen: on or off, mode (resolution and refresh) with ◀ ▶, scale 1 / 1.25 / 1.5 / 2. Every change applies at once and reverts after 15 s unless you press `KEEP`, like Plasma. Kept layouts go to `~/.local/state/datum/monitors.lua`, which `hypr/monitors.lua` loads |

The night filter is a Hyprland screen shader written to
`$XDG_RUNTIME_DIR/datum/night-<K>.frag` and set with `hyprctl eval`. It needs
no extra package and is re-applied after a config reload. Settings:
`~/.local/state/datum/night.json`. IPC: `qs -c datum ipc call night on|off|toggle|status`.

Bluetooth is not built yet.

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

Flat `paper` color with a light grain shader, plus the workspace numeral widget.
Optional poster compositions as alternates. No photo wallpapers by default.

## 13. App theming

So apps do not clash with the shell:

- Qt: `qt6ct` palette generated from the theme tokens (Hyprland session only,
  see coexistence doc).
- GTK: a generated `gtk.css` override for libadwaita accent and window colors.
- Terminal: ghostty color files generated from the same tokens.
- Hyprland borders and group bars read the same tokens.

A single `datum mode light|dark` command regenerates all of these.

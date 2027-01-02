# Components

What each part does, how it looks and where its data comes from. Data sources
are Quickshell modules unless the text says otherwise. Sizes and colors are in
[design-system.md](design-system.md).

## 1. Bar

The bar is a 40 px strip along the top, or a 56 px column on the left (Settings >
Appearance). In the solid shape it has the color of the screen and a 1 px seam
on its inner edge.

The top bar has two shapes (`bar.shape`):

| Shape | Look |
|---|---|
| Bar | 40 px, the color of the screen. Workspace cells with app icons, the window title in the middle. |
| Floating | 40 px of clear screen. Two rounded pills, 32 px high with a 1 px edge: mark and workspaces at the left, tray, status and time at the right. No title. Made for a wallpaper. |

| Zone | Content |
|---|---|
| Left | Mark (opens the session menu), workspace cells |
| Center | Title of the active window, if the windows have no title tabs |
| Right | Tray icons, status read-outs, date and time |

- Data: `Quickshell.Hyprland` (workspaces, active window),
  `Quickshell.Services.UPower`, `Quickshell.Services.Pipewire` and `nmcli`.
- A click on a read-out opens its panel next to it.
- Network, volume, brightness and battery are icons. Hover shows the value. The
  battery icon shows how full it is, and its number shows while it discharges.
- While music plays, and for 10 minutes after, there is a pause or play button.
  Hover shows the song.
- The wheel on the volume icon changes the volume. The wheel on the workspaces changes the
  workspace.
- Each screen has its own bar. Only the primary screen shows the tray.

### Wallpaper mode

`desktop.wallpaper` is a picture file, or empty for the dark glass of DATUM. With a
picture, the desktop layer draws it over the whole screen, and the widgets (time,
system, now playing) float on rounded tiles at the bottom right. The land picture
and the sun line hide. `desktop.scrim` adds a dark band at the top and the bottom,
so the bar and the widgets read on any picture.

## 2. Tray

- The tray uses StatusNotifierItem through `Quickshell.Services.SystemTray`.
- Each item is a `Cell` with an 18 px icon box. Icons keep their own colors,
  because apps own them.
- `QsMenuOpener` opens the menus, and DATUM draws them as a `MenuList`. App menus
  look like the rest of the shell.
- An item that needs attention gets a `signal` dot in the corner of its cell.
- When there are more than 6 items, the rest go into one cell such as `+3`.
- DATUM does not start `xembedsniproxy`, Plasma's bridge for old XEmbed icons. If
  an app still needs XEmbed, add it to `~/.config/datum/local.lua`.

## 3. Workspaces

The workspaces work as in dwm (`hypr/workspaces.lua`). Every screen has its own 1
to 9, and its bar shows only those.

| Key | Action |
|---|---|
| Super+1..9 | Show workspace N on the current screen |
| Super+Shift+1..9 | Send the window to workspace N on this screen, without following it |
| Super+Tab | Go back to the previous workspace on this screen |
| Super+W | Open the Overview |
| Super+arrows | Focus the nearest window that way, tiled or floating, then the next screen |
| Super+Shift+arrows | Move the window that way |
| Super+G | Switch between the floating and the tiled windows, as in niri |
| Alt+Tab | Focus the next window on this workspace, also a floating one, as in dwm |

- Focus changes never move the pointer (`cursor.no_warps`): clicking a
  workspace or a window leaves the mouse where it is.
- Each screen has nine workspaces.
- The bar shows all the workspaces, also the empty ones. Beside a number are the icons of the apps
  on that workspace, one for each app. An app without an icon shows its first
  letter.
- The top bar has room for four icons on a workspace, and for fewer when many
  apps are open. The left bar has room for two. `+2` means two more apps.
- Cells have four states: empty (`inkMuted`), occupied (`ink`), active (a lit
  bar) and urgent (a red fill).
- External screens come first and own 1 to 9, then 11 to 19, and so on. The
  laptop panel comes last.
- When a screen turns off or is unplugged, its workspaces merge into the same
  numbers on the screen that stays: its workspace 2 joins workspace 2. When the
  screen returns, its windows go back, except the ones you moved in the meantime.
- A click on an icon focuses that app, and the next click its next window. Drag an
  icon to another number to send all windows of the app there.
- The wheel on the cells moves through the workspaces of this screen only.
- Hover on a cell shows the names of the apps there.

### Overview

The Overview (Super+W, `shell/overview/Overview.qml`) shows all windows.
Each workspace in use is a numbered frame, and the current one has a lit lower
edge. Windows are live captures at their real place and size, with the app icon
and name on a tab. The Overview never shows window titles. When a window covers another
one (fullscreen, floating or in a group), that workspace spreads its windows side
by side, so every window shows.

- A click or Enter focuses a window. A click on a frame goes to that workspace.
- Empty workspaces are small numbers below the frames. Click one to go there.
- Drag a window to another frame or number to move it there.
- Q or a middle click closes the selected window.
- Arrows or Tab select a window or an empty workspace. Left and right go on to the
  next row at the end of a row. The selection has the focus ring.
- 1 to 9 jump, Shift+1 to 9 sends the selected window, and Esc closes.
- The arrows and numbers also work while you hold Super. Hyprland gets those keys
  and passes them on (`keys.overview` in `hypr/keys.lua`).

The Overview is its own process on the GPU (`shell/overview.qml`), because the
software renderer of the shell draws captures blank. It opens in about 0.3 s and
uses no memory while closed.

## 4. Launcher

The launcher is centered and 640 px wide, with 40 px rows. It shows up to 8 rows,
or fewer on a small screen.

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

- Super+Space opens the launcher. Before you type, it shows the four apps that
  you open most, then all apps from A to Z.
- When you type, it ranks apps by match and launch count, and underlines the
  letters that match. The counts are in `~/.local/state/datum/`.
- The mode tabs are under the prompt. Each key cap is the prefix for that mode:
  none for apps, `/` files, `:` settings and actions, `#` clipboard,
  `=` calculator, `>` shell command. A click changes the prefix and keeps the
  text.
- The mouse wheel scrolls three rows per notch. Hover only tints a row.
- App data comes from `DesktopEntries`, and file data comes from `fd`.
- `qs -c datum ipc call launcher query <text>` opens the launcher with text in
  it.

### Files

`/` (or Super+/) searches files and folders under `~` with `fd`. It skips hidden
files and files that git ignores. Words match in order across the path, so
`/datum shell` finds `~/Projects/.../datum/shell`. Enter opens the result with
`xdg-open`. Shift+Enter opens its folder.

### Settings and actions

`:` (or Super+;) lists settings and actions:

- Dark mode, Wi-Fi, mute, microphone mute, do not disturb, night filter
- The panels, DATUM Settings and the session menu
- Clear notification history, clear clipboard history
- Lock, suspend
- Restart the input method (fcitx5), reload Hyprland, restart the shell

Toggles show their state (On or Off). `:vol 40` and `:bri 60` set a number.
Log out, reboot and shut down go through the session menu, which asks for a
second press. "Clear clipboard history" runs on the second Enter. Its row turns
red and says "Press again" for 3 s.

### Clipboard

`#` (or Super+Shift+V) lists the clipboard history with the newest entry first.
It filters as you type. Enter copies an entry back, and Shift+Delete removes it.
Images show as `Image 12 KiB png 100x100`.

The shell runs `wl-paste --watch cliphist store`. The store is
`$XDG_RUNTIME_DIR/datum/clipboard.db`. It is in memory only, holds 200 entries
and is gone after log out. DATUM never keeps a copy that a password manager marks
as sensitive. Plasma keeps its own history in Klipper.

## 5. Window decoration

By default a window has only a Hyprland border, clear gray when
active and almost none when not, with no shadow. `datum decoration tab` adds a
title bar across the top of the window. See
[architecture.md](architecture.md#window-decoration-v3-title-tab).

DATUM does not use hyprbars. Group bars still have the Hyprland default look.

## 6. Lock screen

The lock screen uses `WlSessionLock` (ext-session-lock) and
`Quickshell.Services.Pam`. It has:

- The host, the user, the uptime and the battery at the top.
- The date and the time in large lit dots, at the lower left as on the desktop.
- The password row shows one block per character. The key hints are below it.

If the shell crashes, Hyprland keeps the session locked, and the restarted shell
locks again. The lock must never fail open. Super+L, the idle timer,
`loginctl lock-session` and sleep all lock the screen. See [lock.md](lock.md).

## 7. Desktop

The desktop is on the background layer of the primary screen. It hides while tiled
windows cover it.

| Part | Content |
|---|---|
| Display, along the bottom | Date, time and daylight on the left. Processor, memory, disk and temperature on the right. On a narrow screen they go under the time |
| Now playing, above it | Title, artist, the output level as lit bars (`PwNodePeakMonitor`), position and controls. It shows only while a player exists |

- The processor shows its last samples as columns of blocks. Memory and disk show
  how full they are.
- The temperature scale goes from 20 to 120 °C. A line marks the limit: the CPU
  sensor's own, or else where the firmware turns the computer off. The number turns
  red after 10 s within 2 °C of the limit. A computer without a CPU sensor does not
  show a temperature.
- A click on the time opens the calendar.
- Settings > Appearance turns each part on or off. DATUM has no weather.

## 8. Notifications

- `Quickshell.Services.Notifications` owns `org.freedesktop.Notifications`. It
  must start before other apps. See [coexistence.md](coexistence.md).
- A notification is a card at the top right, 352 px wide. It has the app's picture
  or an icon, a summary, the body, the app and the time, and buttons for its
  actions. The line along the bottom is the time left.
- A critical notification has a red icon and stays until you close it.
- The history is in the clock panel under the calendar. It keeps up to 50
  entries in memory only, and Clear empties it.
- Do not disturb is a cell in the same panel and a `:` action. While it is on,
  only critical notifications pop up. The rest go to the history, and the bar
  shows `Silent`.
- Do not disturb also turns on by itself, like the defaults in Plasma. This
  happens while a fullscreen window has focus, an app shares the screen
  (Hyprland `screencast` event), or screens mirror each other. The panel shows
  the reason (`Silent · Fullscreen`).
- `qs -c datum ipc call notifs status` prints the state without titles.

## 9. Volume and brightness pop-up

The pop-up shows volume (with mute), brightness and power profile. It shows for
1.4 s and never takes focus. It sits at the bottom center, and above the desktop
display while that display can be seen, so it never covers the time.

## 10. Screenshots

The code is in `shell/shot/`. The keys are the same as in Spectacle:

| Key | Takes |
|---|---|
| Print | A frozen screen with a mode bar. Drag a region, or press W for a window, U for the window under the pointer, S for the screen, A for all. A click on Under pointer asks you to click the window. D sets a delay (0, 3, 5, 10 s), and a countdown shows at the bottom right |
| Super+Shift+Print | A region |
| Super+Print | The active window |
| Super+Ctrl+Print | The window under the pointer |
| Alt+Print | The current screen |
| Shift+Print | All screens in one image. This needs `grim`. Without it, you get the current screen |

The image goes to the clipboard at once. Then a card shows a preview and these
options:

| Option | Key |
|---|---|
| Save to `~/Pictures/Screenshots/Screenshot_YYYYMMDD_HHMMSS.png` | Ctrl+S |
| Save as (kdialog or zenity). The card closes while the dialog is open | Ctrl+Shift+S |
| Copy image | Ctrl+C |
| Copy path | Ctrl+Shift+C |
| Annotate (opens the editor of Spectacle) | Ctrl+E |
| Open | Ctrl+O |
| New screenshot | Ctrl+N |
| Discard | Esc |

Screenshots run in a second, short-lived Quickshell process
(`shell/screenshot.qml`). In the main shell, a capture never starts under the
software renderer.

## 11. Session menu

The code is in `shell/session/SessionMenu.qml`. Open the menu with Super+Escape, a
click on the DATUM mark, or `datum session`.

It has five large buttons in two groups. "Apps stay open" holds Lock and Suspend.
"Closes N windows" holds Log out, Reboot and Shut down, where N is the real number
of windows. Use the arrows and Enter, a click, or one letter (L, S, O, R, P).

A button that closes apps needs a second press within 3 s. It turns `signal` red,
says "Press again" and shows the time left as a bar. If you move the selection,
the button disarms. A held key never confirms.

The header has two buttons. Settings (`,`) opens the Settings app. Help (`?`)
shows the Help page (`Help.qml`): the main keys, and links to all shortcuts, the
tour, the online docs and the issue page. The page reads the keys from Hyprland,
so it shows the keys that you changed. Esc goes back to the buttons. The keys for
Lock, Reboot and the others do nothing on this page.
`qs -c datum ipc call session help` opens it from a script.

## 12. First-run tour

The code is in `shell/tour/Tour.qml`. The tour has five steps: welcome, mode
(light or dark), typeface, desktop tiles and the keys to know. Each choice
applies at once, so the desktop behind the tour is the preview.

Enter chooses, arrows or Tab change the step, and Esc skips the tour. It opens
once, a few seconds after the first start, and never over a fullscreen window
(`tour.done` in `settings.json`). To see it again, use `:tour` in the launcher or
`qs -c datum ipc call tour open`.

## 13. Panels

The code is in `shell/panels/`. A panel opens under its bar read-out, and
the read-out keeps a fill while it is open. A panel has no header, because the
read-out is the title. On and off is a `Toggle` switch.

A click outside or Esc closes a panel. Scripts can use
`qs -c datum ipc call panel toggle <name>` and
`qs -c datum ipc call panel press battery s`.

Every panel shows its two most useful keys at the bottom. `?` or a click on More
shows the rest.

| Panel | Keys |
|---|---|
| Volume | ◀ and ▶ change the volume, `M` mute, `O` next output |
| Brightness | ◀ and ▶ change the brightness, `N` night filter, `D` display panel |
| Battery | `S`, `B`, `P` power profile |
| Network | `W` Wi-Fi, `E` Ethernet when a cable is in |
| Clock | ◀ and ▶ change the day, ▲ and ▼ the week, PgUp and PgDn the month. `T` goes to today |
| Display | `S` opens Settings > Displays. After a change, `K` keeps it and `R` reverts it |

| Read-out | Panel |
|---|---|
| `NET` | Wi-Fi, Ethernet and VPN from NetworkManager. The Wi-Fi switch turns the radio on or off. Ethernet connects or disconnects. VPN tunnels are shown only. The panel counts bridges and veth links but does not list them |
| `VOL` | The output device and each app that plays, with a `Fader` (click, drag or wheel). Click the icon before a name to mute it. Use makes another output the default |
| Clock | A month grid with ISO weeks and today filled. The wheel, PgUp and PgDn change the month. The notifications and do not disturb are below it |
| `BRI` | Brightness per screen, and the night filter. The laptop uses its backlight and external screens use DDC/CI. DATUM dims in software where a screen ignores DDC/CI (`services/Brightness.qml`). The night filter runs by hand or on a schedule, 2500 to 6500 K. The wheel on `BRI` changes the primary screen. The key reads `NIGHT` while the filter is on |
| `BAT` or `CHG` | Charge as a number and ten cells, which is red when the battery is low. Time left or time to full, power draw, energy now and full, and health when UPower knows it. Power profile (Saver, Balanced, Performance) through power-profiles-daemon, the same setting that Plasma uses. A link opens Settings > Power |
| Display (from the brightness panel or `:`) | For each screen: on or off, mode (resolution and refresh rate) and scale 1, 1.25, 1.5 or 2. A change applies at once and reverts after 15 s unless you press Keep. Moving a screen or turning one off needs no Keep, because another screen still works. Kept layouts go to `~/.local/state/datum/monitors.lua`, which `hypr/monitors.lua` loads |

**Notifications.** The clock panel lists notifications and system events: power
source, power profile, network and do not disturb. Click a notification to read its
full text and open its app. Older and Newer turn the pages, five entries each.
`qs -c datum ipc call notifs log` prints the list.

**Hover history.** Hold the pointer on `NET` or `BAT` for half a second to see its recent
values as bars, with the newest on the right (`bar/HistoryTip.qml`,
`services/History.qml`). `NET` shows down plus up from `/proc/net/dev`, every 2 s
for 2 minutes. `BAT` shows the charge in steps of 15 minutes over 6 hours. It
reads UPower's history file, so it has data from before the shell started. The
highest value is written above its bar, and for `BAT` the lowest below its bar.

**Low battery.** `BAT` turns red at 15 % or less while the battery discharges. A
notification warns at 15 % and a critical one at 5 %, once per discharge.

**Color matrix.** The night filter and software brightness share one color matrix
(CTM) per screen. `ctm/datum-ctm` is a small C client for Hyprland's CTM protocol.
`hypr/run-shell.sh` builds it when its source changes, and `services/Ctm.qml`
sends it one line per screen. The display hardware applies the matrix, so it costs
no GPU time and does not show in screenshots. If the shell exits, the matrix
resets. The settings are in `~/.local/state/datum/night.json`. Scripts can use
`qs -c datum ipc call night on|off|toggle|status`.

Bluetooth has no panel. It is a page in the Settings app.

## 14. Settings app

Open it with `datum settings [page]`, Super+comma, the "DATUM Settings" entry in
the launcher, or `: settings`. It runs as its own Quickshell process
(`shell/settings.qml`). A second call changes the page of the open window.
Hyprland floats and centers the window at 1200×760 (rule `datum-settings` in
`hypr/look.lua`). [settings-app.md](settings-app.md) describes the layout, the
keyboard and the files.

- **Page list.** Pages are in groups on the left. Hover never changes the page.
  Search (`/`) finds pages and single settings, and jumps to the row.
- **Displays.** The canvas shows screens at their true logical size. Drag a
  screen and it snaps to the nearest edge of another one. Edges align when they
  are within 1/8 of its size. The primary screen is `displays.primary` in
  `settings.json`.
- **Brightness and night.** This page talks to the shell over IPC, because the
  shell owns the backlight, DDC/CI and the color matrix. A second owner would
  conflict with it.
- **Network.** Join, disconnect and forget Wi-Fi networks. Forget asks twice.
  Passwords go to `nmcli --ask` on stdin and never on the command line.
  NetworkManager stores them.
- **Bluetooth.** Uses Quickshell's BlueZ module. The scan stops when the page
  closes.
- **Input.** Writes `~/.local/state/datum/hypr-input.lua` and applies it live.
- **Power.** The lid action comes from logind and is read-only. The charge limit
  is UPower's: UPower applies it to the battery and keeps it after a restart. On
  and off need no password. A new percentage does: `scripts/charge-limit.sh`
  writes `/etc/udev/hwdb.d/62-datum-battery.hwdb` as root and restarts UPower. The
  row is dim when the battery does not support a limit.
- **Shortcuts.** Shows every bind, with a filter and a conflict check. You can
  change DATUM binds, which carry a description. Other Lua binds show their
  dispatcher.
- **Default apps.** Uses xdg-mime, shared with Plasma on purpose.
- **Startup.** DATUM's own list in `hypr-startup.lua`, never Plasma's autostart.
- **Sound.** Uses PipeWire directly. Apps show by name only, because tab titles
  can be private.

The shell and Settings both watch `~/.config/datum/settings.json`
(`services/Settings.qml`). DATUM writes the file in place, because an atomic
rename would end the file watch of the other process.

## Mode

`datum mode light|dark|toggle` writes `~/.local/state/datum/mode`. The shell
watches the file and changes at once. App themes do not change, because apps share
`kdeglobals` with Plasma.

## Privacy

Private browsing never shows on DATUM surfaces (`services/Privacy.qml`):

- The bar shows `Private window` in place of the title of a private window.
- Now playing skips private tabs. Firefox-family browsers (Zen, Firefox) hide
  private metadata and report only the browser name, so DATUM skips that player
  and a normal tab still shows. Chromium-family browsers do not hide it, so DATUM
  skips their player while an incognito window is open.

## Wallpaper

The wallpaper is the flat `paper` color. DATUM has no photo wallpapers.

# Component research

Each component was tested as a mock in light and dark mode. The boards are in
`mockups/components/` and render to `mockups/png/components/`. This file records
what we looked at, what the platform allows, and why each variant won or lost.

## Rules applied to every component

These came out of the review of the reference boards (micrographics, pattern
cards, wireframe terrain, System 7 Finder).

1. **Every label is real data.** Host, user, kernel, uptime, battery, interface
   names, track. No decorative serial numbers, fake coordinates or invented codes
   like `K-07` or `SERIES 0.1 / 17`. The first mockups had those. They are gone.
2. **Line art must encode a value.** Tick rulers show a level. The barcode shows
   audio levels. The terrain may show CPU history later. A pattern that encodes
   nothing is decoration and gets cut.
3. **One red thing per surface.** The active workspace, the selection, a critical
   header, a value fill. Never two competing reds.
4. **Two modes only: light and dark.** Same tokens, same layouts. A component that
   needs different art per mode is a warning sign (see the terrain lock screen).

## Platform facts that shaped decisions

| Fact | Source | Consequence |
|---|---|---|
| Quickshell v0.3 ships modules for Hyprland, SystemTray, DBusMenu, Notifications, Pam, Polkit, Pipewire, Mpris, UPower, Bluetooth, Networking, IdleMonitor, IdleInhibitor, WlSessionLock, ScreencopyView, DesktopEntries, GlobalShortcut | quickshell.org/docs/v0.3.2 | One process can be the bar, tray host, notification server, polkit agent, lock screen and idle manager. Fewer daemons to coordinate with Plasma |
| `SystemTrayItem` menus open through `QsMenuOpener` or `QsMenuAnchor` | Quickshell docs | Tray menus can be redrawn in DATUM style instead of using the app's toolkit menu |
| hyprbars options are a solid `bar_color`, `col.text`, font, size, alignment and buttons | hyprland-plugins/hyprbars README | No patterned title bars from the plugin. Pinstripes and label tabs need a Quickshell overlay |
| hyprbars must be rebuilt for each Hyprland release | Plugin model | A plugin dependency is a maintenance cost on a rolling distro |
| ext-session-lock keeps the session locked if the locker dies | Wayland protocol | A Quickshell lock screen is safe to use as the primary locker |

## 01. Bar

| Variant | Verdict | Reason |
|---|---|---|
| Ruled full width | **Pick** | macOS menu bar model: fixed place, predictable. The 1 px rule makes it read as a document header |
| Islands | Alt | Feels lighter but costs 44 px and breaks the grid. Option for large monitors |
| Quiet | **Pick for fullscreen** | Swaps in when a window is fullscreen. Keeps workspaces, battery and time |
| Side rail (Pond) | Reject | Works with niri's sideways scrolling. In Hyprland it leaves no room for the window title |

## 02. Workspaces and tray

| Variant | Verdict | Reason |
|---|---|---|
| Numbered cells | **Pick** | Clear, large targets. Active cell is the bar's only red |
| Ruler of nine slots | Alt | Shows empty slots, but the ticks are small click targets |
| Window count dots | Reject | Real data nobody needs in the bar. Micrographic noise |
| Monochrome tray, attention dot | **Pick** | Third-party icons forced to ink so they fit |
| Tray menu as menu list | **Pick** | Same component as the launcher and session menu |
| Overflow counter | **Pick** | Tray width is capped so it never pushes the clock |

## 03. Launcher

| Variant | Verdict | Reason |
|---|---|---|
| Menu with key legend | **Pick** | The phosphor menu idea in DATUM colors. The legend teaches the prefixes |
| Spotlight | Alt | Simplest, most macOS, but hides the modes |
| Finder list | **Pick for `/` files** | The System 7 list view groups mixed results well. Too dense for apps |

## 04. Window decoration

| Variant | Verdict | Reason |
|---|---|---|
| Border only | **Pick (v1)** | Native, free, ships first |
| Label tab on the focused window | **Pick (v3), built, opt-in** | Distinctive and small. Built as a native Hyprland decoration (`hypr/tab.lua`), not an overlay, so it moves in the same frame as the window. Turn on with `datum decoration tab` |
| System 7 pinstripe title bar | Alt | Charming. A title bar on every tiled window wastes space. Maybe floating windows only |
| hyprbars solid bar | Reject (not used) | Heavy, and a plugin to rebuild on every Hyprland update |

## 05. Notifications and OSD

| Variant | Verdict | Reason |
|---|---|---|
| Ticket card | **Pick** | Normal urgency |
| One-line strip | **Pick for low urgency** | No actions, short timeout |
| Critical with red header | **Pick** | The one place red fills a header |
| Grouped stack with count | **Pick** | Same app, one card |
| OSD tick ruler | **Pick** | Shows position in the range plus the value |
| OSD tick dial | Alt | From the "Scale" pattern card. Bigger, option for brightness |
| OSD numeral only | Reject | No sense of range |

## 06. Lock screen

| Variant | Verdict | Reason |
|---|---|---|
| Poster | **Pick** | Same layout in both modes. Shows only real data |
| Terrain | Alt | Strong in dark, weak in light, so it fails rule 4. Revisit if it can plot real data |
| Centered clock | Reject | Indistinguishable from every other lock screen |

## 07. Widgets and wallpaper

| Variant | Verdict | Reason |
|---|---|---|
| Clock | **Pick** | Desktop anchor |
| System readout | **Pick** | CPU, memory, temperature as rulers |
| Now playing with barcode visualizer | **Pick** | The barcode is driven by audio levels |
| Calendar | Moved to the clock panel (built) | Needed on demand, not all day |
| Day progress lines | Alt | From the "Change over time" card. Real data, low value |
| Workspace numeral wallpaper | **Pick** | Changes with the workspace, so it carries information |

Widgets show only on an empty workspace. Tiled windows cover them, as in the real
shell (`mockups/screens/rest-*` vs `work-*`).

## 08. Panels and session menu

All picked: network (real interfaces), audio (per-app PipeWire streams), session
menu (double Enter for log out, reboot and shut down, `SWITCH TO PLASMA` dropped), calendar. Built later: brightness with night filter, and display.

## Replaced during the build

| Planned | Replaced by | Why |
|---|---|---|
| hypridle | `shell/idle` (Quickshell IdleMonitor) | One process fewer, same timers |
| hyprlock fallback | ext-session-lock restore plus respawn loop | Hyprland keeps the session locked if the shell dies |
| hyprsunset | Own CTM client `ctm/datum-ctm` (first a screen shader via `hyprctl eval`) | hyprsunset sets one matrix for every screen. DATUM needs one per screen for software brightness. The shader cost a GPU pass and showed in screenshots |
| cava for the barcode | `PwNodePeakMonitor` | No pipe, no extra process |
| grim and slurp | `shell/shot` helper process | Same look as the shell, no extra tools |
| Grain shader wallpaper | Flat paper | Calmer, no shader cost |
| uwsm session | Plain Hyprland session | No XDG autostart, so no Plasma entry starts |

## Open questions

- Label tab: answered. Native decoration, 0 frames of lag (see docs/architecture.md). Still to check: a real mouse drag on the 100 Hz monitor.
- Terrain: worth keeping only if it can plot a real series.

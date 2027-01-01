# Roadmap

Each milestone ends with something usable and a check that proves it.

## M0. Coexistence baseline

- [x] KWallet secrets shared with Hyprland (env, Secret portal, D-Bus activation)
- [x] `scripts/doctor.sh` with the first invariants
- [ ] Run the switching checklist (`docs/coexistence.md`) both ways. The user runs it
- [x] Choice of graphics card through `AQ_DRM_DEVICES` (`~/.config/datum/session-env.sh`)
- [x] Monitor rules (`hypr/monitors.lua` for any screen, `~/.config/datum/local.lua` for one computer)
- [x] fcitx5 and polkit agent started by `hypr/autostart.lua`
- [x] Remove dangling `mullvad-vpn.desktop` (Mullvad uninstalled)

Done when: the switching checklist passes both ways.

## M1. Foundations

- [x] Install Quickshell, Geist Mono, Geist, Doto
- [x] Palettes in `shell/theme/palettes/`, `Theme.qml` reading them
- [x] Primitives: Rule, Label, Cell, MenuList, KeyLegend, MetaBlock, TickScale
- [x] A primitives gallery window to review every state in both themes
- [x] Hyprland Lua modules in `hypr/`, `install.sh` with backup and `--remove`
- [x] No settings for one computer in the repo, package script for Arch (`scripts/deps-arch.sh`)
- [ ] Test on a second real computer

Done when: the gallery renders all primitives in both themes with no hardcoded colors.

## M2. Daily driver shell

- [x] Bar with workspaces, active window, clock
- [x] Systray with DATUM-styled menus (submenus in place, check and radio states)
- [x] Notifications (owner of `org.freedesktop.Notifications`), ticket popups
- [x] OSD for volume and brightness (tick ruler, Doto value, muted state)
- [x] Launcher: apps (ranked by match and launch count), `=` calculator, `>` command (Super+Space)
- [x] Launcher: `/` files, `:` settings and actions
- [x] Overview (Super+W): workspaces as numbered frames, window captures, drag to move
- [x] Window borders follow DATUM light/dark (were ink on dark windows in dark mode)
- [x] Clipboard history: launcher `#` mode, Super+Shift+V, cliphist in memory only, sensitive copies skipped

Done when: a full workday in Hyprland without opening any Plasma component.

## M3. Lock and idle

- [x] Lock screen (WlSessionLock plus PAM `login`) in the poster layout, Super+L
- [x] Idle in the shell (Quickshell IdleMonitor, no hypridle): dim 4:30, lock 5:00,
      screens off 5:30, no idle suspend. A logind delay inhibitor locks before any sleep
- [x] Games keep the screen on while focused (`hypr/idle.lua`: idle inhibit rule for Steam, gamescope, Minecraft, RetroArch). A controller does not count as activity
- [x] Crash safety: `allow_session_lock_restore`, a respawn loop and a lock flag
      file re-lock automatically (no hyprlock)
- [x] Keyboard input on the lock surface (self-test: lock, ydotool typing, wrong password, auto unlock)

## M4. Decoration and widgets

- [x] Window borders from tokens (decoration v1). Group bars still default
- [x] Flat paper wallpaper with the workspace numeral
- [x] Specimen clock, system readout, now playing with barcode visualizer (PipeWire peaks)
- [x] Prototype decoration v3 (title tab), measure lag. Native `hl.decoration` in `hypr/tab.lua`, opt-in with `datum decoration tab`. 0 frames of lag in 60 captured frames of an animated move
- [ ] Decoration v3: test a real mouse drag on a 100 Hz screen, then decide if the tab becomes the default
- [x] Design v3 in the shell: tiled desktop (layout A), 1-bit bar icons, StateCell, Settings on tiles, display face choice (`docs/design-v3.md`)

## M5. Panels and app theming

- [x] Network, audio, calendar panels (calendar with notification history, DND, auto DND)
- [x] Brightness panel with night filter, display panel
- [x] Screenshots (`shell/shot`): Spectacle's keys, window and all-monitor modes, delay, options card after capture
- [x] Bluetooth: a Settings page, not a shell panel (dropped as a panel)
- [x] Session menu (lock, suspend, log out, reboot, shut down)
- [x] App colors: Qt, KDE, libadwaita, browsers and Ghostty follow the mode (`docs/app-colors.md`)
- [ ] App colors for GTK 3 apps
- [x] `datum mode light|dark` switches the shell and the apps live
- [x] GTK dark/light preference per session: a Settings portal backend for Hyprland only

## M6. Polish

- [x] Motion pass: every transition uses Motion tokens
- [x] Multi-monitor behavior: one primary screen (`services/Screens.qml`), laptop-alone fallback
- [x] Performance budget: idle under 1% CPU, private memory under 100 MB (see `docs/performance.md`)
- [x] Live screenshots in the README
- [ ] Short design reel

## M7. Signature experience

- [x] Visual soul: line drawings of the real hardware (battery cell, screen layout, uplink, speaker, sun, turntable, sun path), three data channel colors, thin hero figures, hatch and stripes textures, desktop grid
- [x] Battery panel: charge meter, time left, draw, energy, power profile
- [x] One motion language: `Ease` for every animation, settle tick on changed numbers, notification rise, staggered Overview frames
- [x] Keyboard panels: `?` legend, letter keys (typed values removed), `:vol` and `:bri` in the launcher
- [x] Hover history on `NET` (2 min) and `BAT` (6 h, from UPower)
- [x] Numbered log in the calendar panel: notifications plus power, network, profile and DND events
- [x] Optional interface sounds (tick, confirm, error), off by default
- [x] Quiet state after 1 min idle or in focus mode (`:focus`)
- [x] Sun line and Monday week number in the Today tile
- [x] First-run tour (`:tour` replays it)
- [ ] Check on the real machine: hover history with a mouse, sounds on speakers, quiet fade, tour keys
- [x] Re-measure: CPU 0.50 %, private memory 104 MB (4 MB over budget, see `docs/performance.md`)
- [x] Bring private memory back under 100 MB (95 MB fresh after the grid fix). Watch growth over a day

## S. Settings app

Plan and acceptance criteria in [settings-app.md](settings-app.md).

- [x] S0. Mockups of the window and of the Displays and Input pages
- [x] S1. Window, page list, search, Appearance, About, `datum settings`, Super+comma, launcher entry
- [x] S2. Displays, Brightness and night, Sound
- [x] S3. Network, Bluetooth, Notifications
- [x] S4. Input, Power, Shortcuts (view, filter, conflicts)
- [x] Settings UX v2 ([settings-app.md](settings-app.md)): grouped page list, two-column rows,
      status line with UNDO, keyboard path, Displays draft with SAVE then 15 s KEEP
- [x] Night filter and software brightness through one color matrix per screen (`ctm/datum-ctm`)
- [x] DDC/CI brightness streams while dragging
- [x] Idle suspend off by default (`power.suspend` = 0)
- [x] Launcher `:` action to restart fcitx5
- [x] Edit DATUM binds from the Shortcuts page (`binds.json`, `hypr/keys.lua`)
- [x] Hero figures and drawings in page headers (Appearance preview, Power, Sound, Brightness, Network, About)
- [x] Time and place page: clock, date, week start, week numbers, time zone, place. Night filter at sunset
- [x] Notifications page: send a test, app icons
- [x] Launcher and session v4: app icons, most used first, mode tabs. Session buttons in two groups
- [x] Lit design (0.1.22, `docs/design-language.md`): dark glass, lit means on, one desktop display with dot pictures, left bar option, softer sounds
- [x] Buttons and key hints: pressed state, filled main action, 28 px targets, clickable key caps everywhere
- [x] Red dot on pages that need attention (battery, network, key conflicts, display KEEP)
- [x] S5. Default apps, Startup, performance check (about 135 MB RSS while open, 0 when closed)

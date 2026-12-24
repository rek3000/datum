# Roadmap

Each milestone ends with something usable and a check that proves it.

## M0. Coexistence baseline

- [x] KWallet secrets shared with Hyprland (env, Secret portal, D-Bus activation)
- [x] `scripts/doctor.sh` with the first invariants
- [ ] Run the switching checklist in a real Hyprland session and fix what fails
- [ ] Hyprland on the dGPU via `AQ_DRM_DEVICES`, resolved by PCI path
- [ ] Monitor rules matching Plasma (HDMI-A-1 1920x1080@100, eDP-1 off)
- [ ] fcitx5, polkit agent, xembedsniproxy, cliphist started in Hyprland
- [x] Remove dangling `mullvad-vpn.desktop` (Mullvad uninstalled)
- [ ] Decide on `nm-applet` in Hyprland

Done when: the switching checklist passes both ways.

## M1. Foundations

- [x] Install Quickshell, Geist Mono, Geist, Doto
- [x] Palettes in `shell/theme/palettes/`, `Theme.qml` reading them
- [x] Primitives: Rule, Label, Cell, MenuList, KeyLegend, MetaBlock, TickScale
- [x] A primitives gallery window to review every state in both themes
- [x] Hyprland Lua modules in `hypr/`, `install.sh` with backup and `--remove`

Done when: the gallery renders all primitives in both themes with no hardcoded colors.

## M2. Daily driver shell

- [x] Bar with workspaces, active window, clock
- [x] Systray with DATUM-styled menus (submenus in place, check and radio states)
- [x] Notifications (owner of `org.freedesktop.Notifications`), ticket popups
- [x] OSD for volume and brightness (tick ruler, Doto value, muted state)
- [x] Launcher: apps (ranked by match and launch count), `=` calculator, `>` command (Super+R, Super+Space)
- [ ] Launcher: `/` files, `:` settings, app actions

Done when: a full workday in Hyprland without opening any Plasma component.

## M3. Lock and idle

- [x] Lock screen (WlSessionLock plus PAM `login`) in the poster layout, Super+L
- [x] Idle in the shell (Quickshell IdleMonitor, no hypridle): dim 4:30, lock 5:00,
      screens off 5:30, suspend 20:00; logind delay inhibitor locks before any sleep
- [x] ~~hyprlock fallback~~ dropped: Hyprland keeps the session locked if the shell
      dies, `allow_session_lock_restore` plus a respawn loop and a lock flag file
      re-lock automatically
- [x] Keyboard input on the lock surface (self-test: lock, ydotool typing, wrong password, auto unlock)
- [ ] Crash test in a real session: lock, kill the shell, confirm it re-locks

Done when: the crash test passes and unlock works with the wallet still open.

## M4. Decoration and widgets

- [ ] Window borders and group bars from tokens (decoration v1)
- [ ] Workspace numeral wallpaper widget
- [ ] Specimen clock, system readout, now playing with barcode visualizer
- [ ] Prototype decoration v3 (overlay title tab), measure lag
- [ ] Decide on hyprbars (v2)

## M5. Panels and app theming

- [ ] Network, Bluetooth, audio, display, night light panels
- [x] Session menu (lock, suspend, log out, reboot, shut down)
- [ ] Generators: qt6ct, gtk.css, ghostty, Hyprland colors
- [ ] `datum mode light|dark` switches everything live
- [ ] Decide how GTK dark/light preference is handled per session

## M6. Polish

- [ ] Motion pass: every transition uses Motion tokens
- [ ] Multi-monitor behavior
- [ ] Performance budget: shell idle under 1% CPU, under 150 MB RSS
- [ ] Screenshots and a short design reel for the README

# Architecture

## Stack

| Layer | Choice | Why |
|---|---|---|
| Compositor | Hyprland 0.57, Lua config | Already installed, fast, strong IPC, springs for motion |
| Session | Plain `Hyprland` session, picked in Ly | No uwsm. Plain Hyprland runs no XDG autostart, so no Plasma entry starts by accident (see coexistence doc) |
| Shell | Quickshell (QML) | One process for bar, launcher, lock, idle, notifications, widgets, panels. Native Hyprland, PipeWire, UPower, tray, PAM modules |
| Idle | `shell/idle` (Quickshell IdleMonitor) | Dim 4:30, lock 5:00, screens off 5:30, no idle suspend (Settings > Power). No hypridle |
| Lock | `shell/lock` (ext-session-lock, PAM `login`) | No hyprlock. Hyprland keeps the session locked if the shell dies. See `docs/lock.md` |
| Night filter | Per-screen colour matrix (CTM) through `ctm/datum-ctm`, a small Wayland client for `hyprland_ctm_control_manager_v1` (`services/Ctm.qml`) | Applied by the display hardware: no GPU pass, not in screenshots. No hyprsunset |
| Brightness | brightnessctl (eDP), ddcutil (external) | The IP2407SG ignores DDC writes, so it is dimmed by the same colour matrix, like Plasma software brightness |
| Screenshots | `shell/shot` run by `shell/screenshot.qml` as a helper process | Spectacle's Print keys, then an options card |
| Secrets | KWallet, shared with Plasma | See coexistence doc |

## Process model

```mermaid
flowchart LR
  LY[Ly on tty2] -->|PAM: pam_kwallet5| H[Hyprland]
  H -->|on start| ENV[dbus-update-activation-environment, pam_kwallet_init]
  H -->|on start| AUX[fcitx5, polkit-kde agent]
  H -->|on start| RS[run-shell.sh respawn loop]
  RS --> QS[Quickshell: datum shell]
  QS -->|IPC socket| H
  QS --> DBUS[(session D-Bus)]
  DBUS --- N[Notifications owner]
  DBUS --- T[StatusNotifierWatcher]
  DBUS --- KW[ksecretd / kwalletd6]
```

`hypr/autostart.lua` starts everything above. The shell is one Quickshell
config. `hypr/run-shell.sh` restarts it if it exits, sets
`QT_QUICK_BACKEND=software`, and builds `ctm/datum-ctm` into
`~/.cache/datum/` when its source changes. DATUM Settings
(`shell/settings.qml`) runs as a separate Quickshell process only while open. The lock screen lives in the same process, but
Hyprland keeps the session locked if it dies (`misc.allow_session_lock_restore`).

`AQ_DRM_DEVICES` is resolved by PCI path in `hypr/session-env.sh`, sourced from
`~/.zprofile`, so Hyprland renders on the RX 5500M.

## Repo layout

```
datum/
  README.md
  install.sh            symlink install, idempotent, with backup and --remove
  bin/datum             CLI: mode, settings, session, lock
  ctm/                  datum-ctm, Wayland client for per-screen colour matrices
  docs/                 design, components, architecture, coexistence, roadmap
  scripts/doctor.sh     coexistence checks
  hypr/                 Hyprland Lua modules (env, monitors, input, look,
                        binds, lock, quiet, autostart), run-shell.sh,
                        session-env.sh
  shell/                Quickshell config (linked to ~/.config/quickshell/datum)
    shell.qml           entry point
    screenshot.qml      helper process for screenshots
    settings.qml        DATUM Settings app (separate process)
    settings/           Settings window, row controls, pages/
    theme/              tokens and palettes (light, dark)
    primitives/         Rule, Label, Cell, Fader, Mark, MenuList, KeyLegend,
                        MetaBlock, TickScale, Tile, PixelIcon, StateCell,
                        Ease, Settle (icons.js: 1-bit glyphs)
    services/           Audio, Brightness, Ctm, Displays, Network, Night,
                        Notifs, Power, Settings, ...
    bar/ launcher/ lock/ idle/ notify/ osd/ panels/ session/ desktop/
    shot/ gallery/
  fonts/                Sometype Mono (OFL), linked to ~/.local/share/fonts/datum
  mockups/              HTML boards, render.sh, PNG renders
```

## Configuration and install

- `install.sh` symlinks `shell/` to `~/.config/quickshell/datum` and `hypr/` to
  `~/.config/hypr/datum`, and adds one `require` line to `hyprland.lua`. It
  backs up `hyprland.lua` first and is safe to run twice.
- Color tokens live in `shell/theme/palettes/*.json`. QML reads them through
  `Theme.qml`.
- User settings (look, idle, notifications, primary screen) live in
  `~/.config/datum/settings.json`. Both the shell and Settings watch it.
- Runtime state (mode, launcher frequency, night filter, brightness, kept
  monitor layout, `hypr-*.lua` overrides) lives in `~/.local/state/datum/`.

## Open technical questions

| Question | How to decide |
|---|---|
| Window title overlay (decoration v3) latency | Answered: built with `hl.decoration.register` (Hyprland git, hyprtoolkit), not a Quickshell overlay. The compositor draws the tab in the same pass as the window, so it cannot trail it. Nested test: 60 frames of an animated move, tab and window edge matched in all 60 (31 distinct positions) |

## Window decoration v3 (label tab)

- `hypr/tab.lua` registers a hyprtoolkit decoration on the top edge, 18 px,
  `reserved = true`, so tiled windows leave room for it.
- The label is the window title, cut to 60 columns and to the window's width.
  A window with no title shows its app class. No workspace number: the bar
  shows it already. Screenshots can therefore hold private titles.
- Focused window: ink fill, paper text. Others: paper fill, faint outline,
  muted text. Colours follow `~/.local/state/datum/mode`, read once a second.
- The tab has no bottom line, and windows with a tab have square corners, so
  tab and window border read as one shape.
- Pressing the tab focuses the window and starts `deco:drag()`.
- Toolkit facts found while building it:
  - Text must use `:async(false)`. Async text never paints in a decoration.
  - Elements have no `set_color`. The tab is rebuilt as a new element on change.
  - `font_size(HT_FONT_ABSOLUTE, n)` is in points: 7.5 pt = 10 px.
- Off by default. `datum decoration tab` turns it on, `datum decoration border`
  turns it off. Both reload Hyprland.

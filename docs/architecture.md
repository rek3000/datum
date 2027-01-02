# Architecture

## Stack

| Layer | Choice | Why |
|---|---|---|
| Compositor | Hyprland 0.57, Lua config | Fast, strong IPC, springs for motion |
| Session | Plain `Hyprland` session, not uwsm | Plain Hyprland runs no XDG autostart, so no Plasma entry starts by accident. See [coexistence.md](coexistence.md) |
| Shell | Quickshell (QML) | One process runs the bar, launcher, lock, idle rules, notifications, widgets and panels. It has modules for Hyprland, PipeWire, UPower, the tray and PAM |
| Idle | `shell/idle` (Quickshell IdleMonitor) | Dims at 4:30, locks at 5:00, turns screens off at 5:30. It does not suspend by default (Settings > Power). DATUM does not use hypridle |
| Lock | `shell/lock` (ext-session-lock, PAM `login`) | Hyprland keeps the session locked if the shell dies. DATUM does not use hyprlock. See [lock.md](lock.md) |
| Night filter | A color matrix (CTM) per screen, through `ctm/datum-ctm`, a small Wayland client for `hyprland_ctm_control_manager_v1` (`services/Ctm.qml`) | The display hardware applies it. It needs no GPU pass and does not show in screenshots. DATUM does not use hyprsunset |
| Brightness | brightnessctl for the laptop panel, ddcutil for external screens | Some screens ignore DDC writes. DATUM dims those with the same color matrix |
| Screenshots | `shell/shot`, run by `shell/screenshot.qml` as a helper process | Spectacle's Print keys, then an options card |
| Secrets | KWallet, shared with Plasma, when it is installed | See [coexistence.md](coexistence.md) |

## Process model

```mermaid
flowchart LR
  LY[Login manager] -->|PAM: pam_kwallet5| H[Hyprland]
  H -->|on start| ENV[dbus-update-activation-environment, pam_kwallet_init]
  H -->|on start| AUX[fcitx5, polkit agent]
  H -->|on start| RS[run-shell.sh respawn loop]
  RS --> QS[Quickshell: datum shell]
  QS -->|IPC socket| H
  QS --> DBUS[(session D-Bus)]
  DBUS --- N[Notifications owner]
  DBUS --- T[StatusNotifierWatcher]
  DBUS --- KW[ksecretd / kwalletd6]
```

`hypr/autostart.lua` starts all of these. It skips the KWallet helper, fcitx5
and the polkit agent when they are not installed.

The shell is one Quickshell config. `hypr/run-shell.sh` does three things:

- It restarts the shell if the shell exits.
- It sets `QT_QUICK_BACKEND=software`.
- It builds `ctm/datum-ctm` into `~/.cache/datum/` when the source changes.

DATUM Settings (`shell/settings.qml`) is a separate Quickshell process that
runs only while its window is open. The lock screen is part of the shell
process. If that process dies, Hyprland keeps the session locked
(`misc.allow_session_lock_restore`).

## Settings for one computer

The repo holds no settings for one computer. Two optional files hold them:

| File | Use it for | Read by |
|---|---|---|
| `~/.config/datum/local.lua` | Any Hyprland Lua: monitor rules, cursor, extra binds | `hypr/init.lua`, after the DATUM defaults |
| `~/.config/datum/session-env.sh` | Variables that Hyprland reads before its config, such as `AQ_DRM_DEVICES` (graphics card order) | `hypr/session-env.sh`, from your login shell profile |

Without these files, screens use their preferred mode and Hyprland picks the
graphics card.

## Versions and updates

A version is a git tag `vX.Y.Z`, the same number as `shell/VERSION`.
`site/install.sh` clones the newest tag.

| Part | What it does |
|---|---|
| `scripts/update.sh` | Finds the newest tag and installs it (`datum update`). `--check` only looks. It writes `~/.local/state/datum/update.json` |
| `shell/services/Updates.qml` | Reads that file, looks once a day, and shows one notice for each version |
| Settings > About | Shows the version and what is new. **UPDATE** runs the script |
| `scripts/release.sh X.Y.Z` | Publishes a version. Write its section in `CHANGELOG.md` first |

The update stops if you changed files in the DATUM folder, or if the screen is
locked. It goes back to the old version if the install, the config check or the
start of the new shell fails. New packages need a password, so then the update
asks you to run `datum update` in a terminal. A clone on a branch gets
`git pull --ff-only` and not a tag.

## Repo layout

```
datum/
  README.md
  install.sh            symlink install, idempotent, with backup and --remove
  bin/datum             CLI: mode, settings, session, lock
  ctm/                  datum-ctm, Wayland client for per-screen color matrices
  docs/                 design, components, architecture, coexistence, roadmap
  scripts/deps-arch.sh  installs the packages on Arch
  scripts/doctor.sh     checks tools, fonts and coexistence with Plasma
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
                        MetaBlock, Meter, Lit, Tile, PixelIcon, StateCell,
                        Ease, Digits (icons.js: 1-bit glyphs)
    services/           Audio, Brightness, Ctm, Displays, Network, Night,
                        Notifs, Power, Settings, ...
    bar/ launcher/ lock/ idle/ notify/ osd/ panels/ session/ desktop/
    shot/ gallery/
  fonts/                Sometype Mono and Doto (OFL), linked to
                        ~/.local/share/fonts/datum
  mockups/              HTML boards, render.sh, screenshots of the shell
```

## Configuration and install

- `install.sh` links `shell/` to `~/.config/quickshell/datum` and `hypr/` to
  `~/.config/hypr/datum`. It adds one `require` block to `hyprland.lua`. It
  backs up that file first, and you can run it twice.
- The catch-all monitor rule in Hyprland's example config beats every later
  rule. `install.sh` comments it out, and `--remove` restores it.
- A DATUM key replaces a bind for the same key in `hyprland.lua`
  (`hypr/keys.lua`).
- Color tokens are in `shell/theme/palettes/*.json`. QML reads them through
  `Theme.qml`.
- User settings (look, idle, notifications, primary screen) are in
  `~/.config/datum/settings.json`. The shell and Settings both watch it.
- Runtime state is in `~/.local/state/datum/`: mode, launcher counts, night
  filter, brightness, the kept monitor layout and the `hypr-*.lua` overrides.

## Window decoration v3 (title tab)

The tab is off by default. `datum decoration tab` turns it on and
`datum decoration border` turns it off. Both reload Hyprland. The tab needs a
Hyprland build with `hl.decoration` and hyprtoolkit. Version 0.57.2 does not
have them, and there the windows keep the plain border.

- `hypr/tab.lua` registers a hyprtoolkit decoration on the top edge. It is
  24 px high with `reserved = true`, so tiled windows leave room for it.
- The label is the window title, cut to 60 columns and to the window's width.
  A window with no title shows its app class. The bar already shows the
  workspace number, so the tab does not. Screenshots can hold private titles.
- The focused window has a lighter tab with a 1 px lit line on top. Other windows
  have a `surface` tab and muted text. A 1 px outline on the top, left and right
  uses the window border's own colour (`borderActive` when focused,
  `borderInactive` otherwise), so tab and window read as one shape. Colors follow
  `~/.local/state/datum/mode`, which the tab reads once a second.
- The tab has no bottom line: its foot stands on the window's top border. Windows
  with a tab have square corners.
- A press on the tab focuses the window and starts `deco:drag()`.
- The compositor draws the tab in the same pass as the window, so the tab
  cannot trail it. In a nested test, tab and window edge matched in all 60
  frames of an animated move (31 distinct positions).

Facts about the toolkit:

- Text must use `:async(false)`. Async text never paints in a decoration.
- Elements have no `set_color`. DATUM rebuilds the tab as a new element on each
  change.
- `font_size(HT_FONT_ABSOLUTE, n)` is in points: 7.5 pt = 10 px.
- Hyprland crashes when `hl.timer` runs before its event loop exists.
  `hypr/repeat_every.lua` waits for `hyprland.start`.

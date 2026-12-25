# DATUM

A desktop environment for Hyprland, built with Quickshell.

> **Datum** (n.) a fixed reference point from which measurements are taken.

DATUM is simple the way macOS is simple: few surfaces, calm defaults, nothing
competing for attention. It is distinctive through typography and structure
rather than decoration. The visual language borrows from three places:

| Reference | What we take |
|---|---|
| Terminal menus | Inverse selection bars, `▶` cursors, key hints, monospaced caps |
| Industrial labels and spec sheets | Hairline rules, metadata blocks, barcodes, checker patterns, dot-matrix numerals, one signal color |
| Swiss editorial posters | A strict grid, huge numerals next to tiny captions, tick scales, generous whitespace |

DATUM runs next to KDE Plasma on the same user account. Switching between the
two sessions at the login screen must never break logins, secrets, themes, or
autostarted apps. That requirement is as important as the visuals and has its
own document.

## Documents

| Doc | Contents |
|---|---|
| [docs/design-system.md](docs/design-system.md) | The rules: tokens, measured contrast, red rules, which control to use, checklist. Lint: `scripts/design-lint.sh` |
| [docs/design-v3.md](docs/design-v3.md) | Tile primitive, tiled desktop, 1-bit icons, named states, display face, Settings on tiles. Built; boards in `mockups/v3/` |
| [docs/design-language.md](docs/design-language.md) | The feel and the reasons: principles, type, motion, signature details |
| [docs/components.md](docs/components.md) | Bar, systray, workspaces, launcher, window decoration, lock screen, widgets, notifications, OSD, panels, session menu |
| [docs/lock.md](docs/lock.md) | Lock screen, idle triggers, crash safety |
| [docs/settings-app.md](docs/settings-app.md) | DATUM Settings: architecture, storage, pages, phases |
| [docs/performance.md](docs/performance.md) | CPU and memory budget, how to measure |
| [docs/architecture.md](docs/architecture.md) | Stack, process model, repo layout, how config is installed |
| [docs/coexistence.md](docs/coexistence.md) | Rules that keep Plasma and Hyprland from breaking each other, with checks |
| [docs/roadmap.md](docs/roadmap.md) | Milestones and acceptance criteria |

## Screenshots

Captured on 2026-12-25 from the real shell in a clean nested Hyprland session.
The music track, notifications and window contents are samples, and the lock
screen uses a stand-in user and host name.

| Light | Dark |
|---|---|
| **Desktop** | |
| ![](mockups/png/live/desktop-light.png) | ![](mockups/png/live/desktop-dark.png) |
| **Windows with title tabs** | |
| ![](mockups/png/live/windows-light.png) | ![](mockups/png/live/windows-dark.png) |
| **Launcher** | |
| ![](mockups/png/live/launcher-light.png) | ![](mockups/png/live/launcher-dark.png) |
| **Launcher, typing** | |
| ![](mockups/png/live/launcher-search-light.png) | ![](mockups/png/live/launcher-search-dark.png) |
| **Session menu, second press** | |
| ![](mockups/png/live/session-light.png) | ![](mockups/png/live/session-dark.png) |
| **Overview** | |
| ![](mockups/png/live/overview-light.png) | ![](mockups/png/live/overview-dark.png) |
| **Notifications** | |
| ![](mockups/png/live/notifications-light.png) | ![](mockups/png/live/notifications-dark.png) |
| **Screenshot card** | |
| ![](mockups/png/live/screenshot-light.png) | ![](mockups/png/live/screenshot-dark.png) |
| **Lock screen** | |
| ![](mockups/png/shell/lock-light.png) | ![](mockups/png/shell/lock-dark.png) |

### Panels

| Light | Dark |
|---|---|
| **Audio** | |
| ![](mockups/png/live/panel-audio-light.png) | ![](mockups/png/live/panel-audio-dark.png) |
| **Calendar and log** | |
| ![](mockups/png/live/panel-calendar-light.png) | ![](mockups/png/live/panel-calendar-dark.png) |
| **Battery** | |
| ![](mockups/png/live/panel-battery-light.png) | ![](mockups/png/live/panel-battery-dark.png) |
| **Brightness and night filter** | |
| ![](mockups/png/live/panel-brightness-light.png) | ![](mockups/png/live/panel-brightness-dark.png) |
| **Display** | |
| ![](mockups/png/live/panel-display-light.png) | ![](mockups/png/live/panel-display-dark.png) |
| **Volume and brightness pop-up** | |
| ![](mockups/png/shell/osd-light.png) | ![](mockups/png/shell/osd-dark.png) |

### Settings

| Light | Dark |
|---|---|
| **Appearance** | |
| ![](mockups/png/live/settings-appearance-light.png) | ![](mockups/png/live/settings-appearance-dark.png) |
| **Sound** | |
| ![](mockups/png/live/settings-sound-light.png) | ![](mockups/png/live/settings-sound-dark.png) |
| **Shortcuts** | |
| ![](mockups/png/live/settings-shortcuts-light.png) | ![](mockups/png/live/settings-shortcuts-dark.png) |

### Primitives

Rendered with `DATUM_SNAPSHOT=mockups/png/shell qs -p shell`, which also
renders the lock screen, the launcher and the volume pop-up.

| Light | Dark |
|---|---|
| **Gallery** | |
| ![](mockups/png/shell/gallery-light.png) | ![](mockups/png/shell/gallery-dark.png) |

## Mockups

HTML design studies, made before the shell was built. They show the options
that were compared, not how DATUM looks today: `mockups/png/components/`,
`mockups/png/screens/` and `mockups/png/v3/`. Run `mockups/render.sh` to
render all pages to PNG (about 30 seconds).

## Install

```sh
./install.sh           # links hypr/ and shell/, adds one require line to hyprland.lua
./install.sh --remove  # undoes it
./scripts/doctor.sh    # checks Plasma and Hyprland can share the machine
```

`install.sh` backs up `hyprland.lua` first and restores it if the result fails
`Hyprland --verify-config`. It never touches Plasma files.

## Status

In daily use on Hyprland. Done: bar, tray, notifications (history, do not
disturb), OSD, launcher, lock, idle, screenshots, desktop widgets, panels
(network, audio, calendar, brightness and night filter, display), session menu,
the `datum` CLI and the Settings app (all 13 pages). Also done:
clipboard history, overview, editing binds in Settings. Next: app theming. See [docs/roadmap.md](docs/roadmap.md).

## Stack

Hyprland 0.57 (Lua config) · Quickshell (QML) · Ly, plain Hyprland session ·
PipeWire · NetworkManager · brightnessctl and ddcutil · fcitx5 · KWallet
(shared with Plasma).

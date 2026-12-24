# DATUM

A desktop environment for Hyprland, built with Quickshell.

> **Datum** (n.) a fixed reference point from which measurements are taken.

DATUM is simple the way macOS is simple: few surfaces, calm defaults, nothing
competing for attention. It is distinctive through typography and structure
rather than decoration. The visual language borrows from three places:

| Reference | What we take |
|---|---|
| Terminal menus | Inverse selection bars, `▶` cursors, key legends (`SELECT : ▲ ▼`), monospaced caps |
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
| [docs/design-v3.md](docs/design-v3.md) | Proposal: tile primitive, tiled desktop, 1-bit icons, named states, display face, Settings on tiles. Boards in `mockups/v3/` |
| [docs/design-language.md](docs/design-language.md) | The feel and the reasons: principles, type, motion, signature details |
| [docs/components.md](docs/components.md) | Bar, systray, workspaces, launcher, window decoration, lock screen, widgets, notifications, OSD, panels, session menu |
| [docs/lock.md](docs/lock.md) | Lock screen, idle triggers, crash safety |
| [docs/settings-app.md](docs/settings-app.md) | DATUM Settings: architecture, storage, pages, phases |
| [docs/settings-ux.md](docs/settings-ux.md) | Settings UX v2: layout, controls, keyboard, as built |
| [docs/performance.md](docs/performance.md) | CPU and memory budget, how to measure |
| [docs/architecture.md](docs/architecture.md) | Stack, process model, repo layout, how config is installed |
| [docs/coexistence.md](docs/coexistence.md) | Rules that keep Plasma and Hyprland from breaking each other, with checks |
| [docs/roadmap.md](docs/roadmap.md) | Milestones and acceptance criteria |
| [docs/component-research.md](docs/component-research.md) | Variants tested per component, platform limits, verdicts |
| [docs/type-research.md](docs/type-research.md) | Geist and its relatives: free alternatives and the final font stack |

## Mockups

HTML mockups built from one component library (`mockups/lib/components.js`) and
the real tokens. Every component was tested in light and dark with 2 to 4
variants. Verdicts and reasons: [docs/component-research.md](docs/component-research.md).
Run `mockups/render.sh` to render all pages to PNG (about 30 seconds).

### Full views (picked variants only)

| Rest, light | Work, dark, launcher |
|---|---|
| ![](mockups/png/screens/rest-light.png) | ![](mockups/png/screens/work-dark.png) |
| **Work, light, notification** | **Work, dark, audio panel and OSD** |
| ![](mockups/png/screens/work-light.png) | ![](mockups/png/screens/panel-dark.png) |
| **Lock, light** | **Lock, dark** |
| ![](mockups/png/screens/lock-light.png) | ![](mockups/png/screens/lock-dark.png) |

### Component boards

| | |
|---|---|
| ![](mockups/png/components/01-bar.png) | ![](mockups/png/components/02-workspaces.png) |
| ![](mockups/png/components/03-launcher.png) | ![](mockups/png/components/04-decoration.png) |
| ![](mockups/png/components/05-notify.png) | ![](mockups/png/components/06-lock.png) |
| ![](mockups/png/components/07-widgets.png) | ![](mockups/png/components/08-panels.png) |

### Shell (live Quickshell renders)

Rendered by the real shell with `DATUM_SNAPSHOT=mockups/png/shell quickshell -p shell`.
Values (time, battery, workspaces) are live.

| Light | Dark |
|---|---|
| ![](mockups/png/shell/gallery-light.png) | ![](mockups/png/shell/gallery-dark.png) |

### Live desktop

Captured from the running session on an empty workspace.

| Light | Dark |
|---|---|
| ![](mockups/png/live/desktop-light.png) | ![](mockups/png/live/desktop-dark.png) |
| ![](mockups/png/live/session-light.png) | ![](mockups/png/live/session-dark.png) |
| ![](mockups/png/live/panel-calendar-light.png) | ![](mockups/png/live/panel-audio-dark.png) |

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
(network, audio, calendar, brightness and night filter, display), session menu
the `datum` CLI and the Settings app (all 13 pages). Next: clipboard history,
app theming, editing binds in Settings. See [docs/roadmap.md](docs/roadmap.md).

## Stack

Hyprland 0.57 (Lua config) · Quickshell (QML) · Ly, plain Hyprland session ·
PipeWire · NetworkManager · brightnessctl and ddcutil · fcitx5 · KWallet
(shared with Plasma).

# DATUM

A calm, keyboard-friendly desktop shell for [Hyprland](https://hyprland.org),
built with [Quickshell](https://quickshell.org). One accent color, real data,
light and dark modes.

![DATUM desktop, dark mode](mockups/png/live/desktop-dark.png)

> **Datum** (n.) a fixed reference point from which measurements are taken.

> [!WARNING]
> DATUM is a personal project, built for one laptop with two screens. It needs
> a git build of Hyprland, and some files hold settings for that laptop. Read
> [Before you install](#before-you-install) first.

## What you get

- **Bar and tray**: workspaces per screen, window title, status, clock.
- **Launcher**: apps, files, settings, clipboard history, calculator and shell
  commands in one box.
- **Panels**: network, audio, calendar, brightness and night filter, displays,
  battery. Each one opens from its bar readout and answers the keyboard.
- **Notifications**: actions, history and do not disturb.
- **Window tabs**: a title tab on each window, drawn by Hyprland itself
  (optional).
- **Overview**: every workspace at once. Drag a window to move it.
- **Session menu**: shows how many windows will close, and asks for a second
  press before it closes them.
- **Lock screen, idle rules, volume pop-up and screenshot tool.**
- **Settings app**: pages for look, devices, network, shortcuts and more.
  You can edit DATUM key binds there.

## Screenshots

Captured on 2026-12-25 from the real shell in a clean nested Hyprland session.
The music track, notifications and window contents are samples, and the lock
screen uses a stand-in user and host name.

| Light | Dark |
|---|---|
| **Windows with title tabs** | |
| ![Windows with title tabs, light mode](mockups/png/live/windows-light.png) | ![Windows with title tabs, dark mode](mockups/png/live/windows-dark.png) |
| **Launcher** | |
| ![Launcher, light mode](mockups/png/live/launcher-light.png) | ![Launcher, dark mode](mockups/png/live/launcher-dark.png) |
| **Session menu, second press** | |
| ![Session menu, second press, light mode](mockups/png/live/session-light.png) | ![Session menu, second press, dark mode](mockups/png/live/session-dark.png) |
| **Overview** | |
| ![Overview, light mode](mockups/png/live/overview-light.png) | ![Overview, dark mode](mockups/png/live/overview-dark.png) |
| **Notifications** | |
| ![Notifications, light mode](mockups/png/live/notifications-light.png) | ![Notifications, dark mode](mockups/png/live/notifications-dark.png) |
| **Lock screen** | |
| ![Lock screen, light mode](mockups/png/shell/lock-light.png) | ![Lock screen, dark mode](mockups/png/shell/lock-dark.png) |

<details>
<summary>More: panels, Settings, screenshot card, primitives</summary>

| Light | Dark |
|---|---|
| **Launcher, typing** | |
| ![Launcher, typing, light mode](mockups/png/live/launcher-search-light.png) | ![Launcher, typing, dark mode](mockups/png/live/launcher-search-dark.png) |
| **Screenshot card** | |
| ![Screenshot card, light mode](mockups/png/live/screenshot-light.png) | ![Screenshot card, dark mode](mockups/png/live/screenshot-dark.png) |
| **Audio** | |
| ![Audio, light mode](mockups/png/live/panel-audio-light.png) | ![Audio, dark mode](mockups/png/live/panel-audio-dark.png) |
| **Calendar and log** | |
| ![Calendar and log, light mode](mockups/png/live/panel-calendar-light.png) | ![Calendar and log, dark mode](mockups/png/live/panel-calendar-dark.png) |
| **Battery** | |
| ![Battery, light mode](mockups/png/live/panel-battery-light.png) | ![Battery, dark mode](mockups/png/live/panel-battery-dark.png) |
| **Brightness and night filter** | |
| ![Brightness and night filter, light mode](mockups/png/live/panel-brightness-light.png) | ![Brightness and night filter, dark mode](mockups/png/live/panel-brightness-dark.png) |
| **Display** | |
| ![Display, light mode](mockups/png/live/panel-display-light.png) | ![Display, dark mode](mockups/png/live/panel-display-dark.png) |
| **Volume and brightness pop-up** | |
| ![Volume and brightness pop-up, light mode](mockups/png/shell/osd-light.png) | ![Volume and brightness pop-up, dark mode](mockups/png/shell/osd-dark.png) |
| **Appearance** | |
| ![Appearance, light mode](mockups/png/live/settings-appearance-light.png) | ![Appearance, dark mode](mockups/png/live/settings-appearance-dark.png) |
| **Sound** | |
| ![Sound, light mode](mockups/png/live/settings-sound-light.png) | ![Sound, dark mode](mockups/png/live/settings-sound-dark.png) |
| **Shortcuts** | |
| ![Shortcuts, light mode](mockups/png/live/settings-shortcuts-light.png) | ![Shortcuts, dark mode](mockups/png/live/settings-shortcuts-dark.png) |
| **Gallery** | |
| ![Gallery, light mode](mockups/png/shell/gallery-light.png) | ![Gallery, dark mode](mockups/png/shell/gallery-dark.png) |

</details>

## Install

### Before you install

- **Hyprland:** 0.57 git with Lua config. The window tabs use its
  `hl.decoration` API. **Quickshell:** 0.3.2.
- **Tools the shell calls:** PipeWire, NetworkManager (`nmcli`), `fd`,
  `cliphist`, `wl-clipboard`, `brightnessctl`, `ddcutil`, `libnotify`.
  `ghostty` and `fcitx5` are used by a few actions.
  `make`, a C compiler and `pkg-config` build the small night filter tool at the
  first start.
- **Fonts:** Geist, Geist Mono and Doto. Sometype Mono is included.
- **Change these two files for your computer:** `hypr/monitors.lua` (screen
  names, modes, positions) and `hypr/session-env.sh` (graphics card order).

There is no package. DATUM has been tested on one computer only (Arch-based
CachyOS, AMD graphics).

### Run it

```sh
git clone https://github.com/rek3000/datum.git
cd datum
./install.sh           # link the files and add one block to hyprland.lua
./install.sh --remove  # undo it
./scripts/doctor.sh    # check that Plasma and Hyprland can share the computer
```

`install.sh` backs up `hyprland.lua` first, and restores it if the result fails
`Hyprland --verify-config`. It also adds a small block to `~/.zprofile`. It
never touches Plasma files. Keep the cloned folder: the installed files are
links to it.

## First keys

| Key | Action |
|---|---|
| `Super+Space` | Launcher |
| `Super+/` | Find files |
| `Super+;` | Settings and actions in the launcher |
| `Super+Shift+V` | Clipboard history |
| `Super+W` | Overview |
| `Super+,` | Settings app |
| `Super+L` | Lock |
| `Super+Escape` | Session menu |
| `Print` | Screenshot |

The `datum` command does the same from a terminal, for example
`datum mode dark`, `datum decoration tab` or `datum settings sound`.

## Design

DATUM is distinctive through type and structure, not decoration.

| Reference | What DATUM takes from it |
|---|---|
| Terminal menus | Solid selection bars, key hints, monospaced labels |
| Industrial labels and spec sheets | Thin rules, data blocks, dot-matrix numbers, one signal color |
| Swiss posters | A strict grid, very large numbers next to small captions, empty space |

Red means "look here" and nothing else. The other colors only mark data. The
full rules are in [docs/design-system.md](docs/design-system.md), and
`scripts/design-lint.sh` checks some of them.

DATUM shares one user account with KDE Plasma. Switching between the two must
not break logins, secrets, themes or autostarted apps. See
[docs/coexistence.md](docs/coexistence.md).

## Documents

| Document | Contents |
|---|---|
| [Components](docs/components.md) | What each part does |
| [Architecture](docs/architecture.md) | Stack, processes, folders, how files are installed |
| [Design system](docs/design-system.md) | Colors, type, controls, checklist |
| [Design language](docs/design-language.md) | The feel, and the reasons |
| [Design v3](docs/design-v3.md) | Tiles, icons and named states |
| [Settings app](docs/settings-app.md) | Pages, storage and structure |
| [Lock and idle](docs/lock.md) | Lock screen, idle rules, crash safety |
| [Performance](docs/performance.md) | CPU and memory budget, how to measure |
| [Coexistence](docs/coexistence.md) | Sharing one account with Plasma |
| [Roadmap](docs/roadmap.md) | Done and open work |

`mockups/` holds the HTML design studies made before the shell. They show the
options that were compared, not how DATUM looks today.

## Status

In daily use. Next: matching themes for apps. Screen recording is not included.

## License

DATUM has no license yet, so normal copyright applies. The included Sometype
Mono font uses the [SIL Open Font License](fonts/OFL-SometypeMono.txt).

# DATUM

A desktop shell for [Hyprland](https://hyprland.org), built with
[Quickshell](https://quickshell.org).

Website: <https://datum.ratbase.workers.dev>

![DATUM desktop, dark mode](mockups/png/live/desktop-dark.png)

> **Datum** (n.) a fixed reference point from which measurements are taken.

> [!NOTE]
> DATUM runs on Arch Linux and distributions based on it. It is young, so read
> [what is not tested](#not-tested) first.

## What you get

- **Bar and tray**: workspaces per screen, window title, status, clock.
- **Launcher**: apps, files, settings, clipboard history, calculator and shell
  commands in one box.
- **Panels**: network, audio, calendar, brightness and night filter, displays,
  battery. Each one opens from the bar and works with the keyboard.
- **Notifications**: actions, history and do not disturb.
- **Window tabs** (optional): a title tab on each window, drawn by Hyprland.
- **Overview**: every workspace at once. Drag a window to move it.
- **Session menu**: shows how many windows will close, and asks for a second
  press before it closes them.
- **Settings app**: look, devices, network, power, shortcuts and more.
- Lock screen, idle rules, volume pop-up and screenshot tool.
- **App colors**: Qt and KDE apps, browsers, libadwaita apps and Ghostty follow
  the light or dark mode. See [App colors](docs/app-colors.md).

## Screenshots

These images show the real shell in a clean nested Hyprland session on
2026-12-26. The music track, the notifications and the window contents are
samples. The lock screen shows a stand-in user and host name.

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
| **Displays** | |
| ![Displays, light mode](mockups/png/live/settings-displays-light.png) | ![Displays, dark mode](mockups/png/live/settings-displays-dark.png) |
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

DATUM needs Hyprland 0.57.2 or later with the Lua config, and Quickshell 0.3.2.
Both are in the Arch repos.

```sh
curl -fsSL https://datum.ratbase.workers.dev/install.sh | bash
```

[The script](site/install.sh) asks for a folder, clones DATUM there, then runs the
two scripts below. Press Enter to use `~/.local/share/datum`, or name the folder
in the command: `| bash -s -- --dir ~/src/datum`. Run it again to update. Or do
the same steps yourself:

```sh
git clone https://github.com/rek3000/datum.git
cd datum
./scripts/deps-arch.sh   # install the packages that are missing (includes rust)
./install.sh             # link the files, build datumctl, add one block to hyprland.lua
./scripts/doctor.sh      # check tools, fonts and config
```

Then log out and pick **Hyprland** at the login screen. Do not pick
**Hyprland (uwsm)**. A short tour opens at the first start.

Keep the cloned folder, because the installed files are links to it. To remove
DATUM, run `./install.sh --remove`.

### Updates

DATUM looks for a new version once a day and shows one notice. It never installs
by itself. To install, open Settings > About and press **UPDATE**, or run
`datum update`. The notice also has an **UPDATE** button. If the version needs
new packages, a terminal opens and asks for your password. The shell restarts
and your apps stay open. If the new version does not start, the old one comes
back. You can turn the daily check off on the same page.
[CHANGELOG.md](CHANGELOG.md) lists the versions.

### What the scripts change

`deps-arch.sh` uses pacman, and the AUR for the two Geist fonts. It shows the
packages first, and it also updates the system, because Arch does not support
partial updates.

| Option | Effect |
|---|---|
| `--list` | Shows what is missing and changes nothing |
| `--optional` | Adds ghostty, Bluetooth, power profiles, fcitx5 and Spectacle |
| `--yes` | Does not ask |

`install.sh` changes these files in your home folder:

- `hyprland.lua`: it checks the new version with `Hyprland --verify-config`,
  makes a backup, then adds one block. If the check fails, your file does not
  change. If DATUM is already installed, it keeps your file and your settings in
  `~/.config/datum`. It also comments out the
  catch-all monitor rule of Hyprland's example config. If you have no
  `hyprland.lua`, it starts from that example.
- Your login shell profile (`.zprofile`, `.bash_profile` or `.profile`): it adds
  one block.
- It adds links in `~/.config`, `~/.local/bin` and `~/.local/share/fonts`, and a
  launcher entry for DATUM Settings.
- It builds the Rust tools (`cargo build --release`) and links `~/.local/bin/datumctl`.
- It writes `~/.local/state/datum/install.json` with every link and generated
  file it made, so `install.sh --remove` and `scripts/doctor.sh` work from a
  manifest instead of guessing. `scripts/doctor.sh --repo` checks a checkout
  without a display.

If DATUM and `hyprland.lua` bind the same key, the DATUM bind replaces the other
one. You can change DATUM keys in Settings > Shortcuts.

### Settings for your computer

Most settings are in the Settings app (`Super+,`), and you need no files. Two
optional files hold the rest. DATUM never overwrites them.

| File | Example |
|---|---|
| `~/.config/datum/local.lua` | `hl.monitor({ output = "DP-1", mode = "2560x1440@144", position = "0x0", scale = 1 })` |
| `~/.config/datum/session-env.sh` | `export AQ_DRM_DEVICES=/dev/dri/card1` to choose the graphics card |

If small text looks thin in GTK apps or Firefox-based browsers, add this line to
`local.lua` and log in again. It turns on stem darkening, which FreeType has but
keeps off. Chrome does not use it, and DATUM's own text does not change.

```lua
hl.env("FREETYPE_PROPERTIES", "cff:no-stem-darkening=0 autofitter:no-stem-darkening=0")
```

### Not tested

- Intel and NVIDIA graphics.
- A full session on Hyprland 0.57.2. The packages install and the config passes
  `Hyprland --verify-config`, but one nested start crashed, and nobody has tried
  it again since a later fix.

The window tabs need a newer Hyprland than 0.57.2, with `hl.decoration`. Without
it, windows keep a plain border.

On other distributions, install the packages listed in
[scripts/deps-arch.sh](scripts/deps-arch.sh) yourself, then run `install.sh`.

## First keys

| Key | Action |
|---|---|
| `Super+Space` | Launcher |
| `Super+/` | Find files |
| `Super+;` | Settings and actions in the launcher |
| `Super+Shift+V` | Clipboard history |
| `Super+W` | Overview |
| `Super+arrows` | Focus the window that way, floating ones too |
| `Super+Shift+arrows` | Move the window that way |
| `Super+G` | Switch between floating and tiled windows |
| `Alt+Tab` | Next window |
| `Super+F` | Fullscreen on or off |
| `Super+,` | Settings app |
| `Super+L` | Lock |
| `Super+Escape` | Session menu |
| `Print` | Screenshot |

The `datum` command works from a terminal. Examples: `datum mode dark`,
`datum decoration tab` and `datum settings sound`.

## Design

Type and structure give DATUM its look. It uses no decoration.

| Reference | What DATUM takes from it |
|---|---|
| Terminal menus | Solid selection bars, key hints, monospaced labels |
| Industrial labels and spec sheets | Thin rules, data blocks, dot-matrix numbers, one signal color |
| Swiss posters | A strict grid, very large numbers next to small captions, empty space |

Red means "look here" and nothing else. The other colors only mark data. The full
rules are in [docs/design-system.md](docs/design-system.md), and
`scripts/design-lint.sh` checks some of them.

DATUM can share one user account with KDE Plasma. A change of session must not
break logins, secrets, themes or autostart. See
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
| [App colors](docs/app-colors.md) | Which apps follow the mode, and how |
| [Coexistence](docs/coexistence.md) | Sharing one account with Plasma |
| [Roadmap](docs/roadmap.md) | Done and open work |
| [Website](docs/website.md) | How to change and deploy the website |

`mockups/` holds the HTML design studies from before the shell. They show the
options that we compared. DATUM does not look like that today.

## Status

GTK 3 apps do not follow the mode yet. DATUM has no screen recorder.

## License

DATUM uses the [MIT license](LICENSE). The fonts use the SIL Open Font License:
[Sometype Mono](fonts/OFL-SometypeMono.txt), [Doto](fonts/OFL-Doto.txt) and, on
the website, [Geist](site/fonts/OFL-Geist.txt).

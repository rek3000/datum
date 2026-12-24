# Architecture

## Stack

| Layer | Choice | Why |
|---|---|---|
| Compositor | Hyprland 0.57, Lua config | Already installed, fast, strong IPC, springs for motion |
| Session | `hyprland-uwsm.desktop` | Systemd-managed session: clean env, `graphical-session.target`, proper xdg autostart filtering (`X-systemd-skip`) |
| Shell | Quickshell (QML) | One process for bar, launcher, lock, notifications, widgets. Native Hyprland, PipeWire, UPower, tray, PAM modules |
| Idle | hypridle | Calls the DATUM lock over IPC |
| Lock fallback | hyprlock | Used only if the Quickshell lock is unavailable |
| Night light | hyprsunset | |
| Clipboard | wl-clipboard plus cliphist | Feeds the launcher `:` mode |
| Screenshots | grim, slurp, satty | Bound to Print |
| Secrets | KWallet, shared with Plasma | See coexistence doc |

## Process model

```mermaid
flowchart LR
  LY[Ly on tty2] -->|PAM: pam_kwallet5| H[Hyprland via start-hyprland]
  H -->|on start| QS[Quickshell: datum shell]
  H -->|on start| AUX[polkit agent, fcitx5, hypridle, hyprsunset, cliphist]
  QS -->|IPC socket| H
  QS --> DBUS[(session D-Bus)]
  DBUS --- N[Notifications owner]
  DBUS --- T[StatusNotifierWatcher]
  DBUS --- KW[ksecretd / kwalletd6]
  hypridle -->|qs ipc call lock| QS
```

The shell is one Quickshell config. If it crashes, uwsm or a small watchdog
restarts it. The lock screen lives in the same process but Hyprland keeps the
session locked if it dies.

## Repo layout (target)

```
datum/
  README.md
  docs/                 design, components, architecture, coexistence, roadmap
  shell/                Quickshell config (installed to ~/.config/quickshell/datum)
    shell.qml           entry point, one instance per screen
    theme/              Theme.qml (tokens), Motion.qml
      palettes/         light.json, dark.json (source of truth for colors)
    primitives/         Rule, Label, Cell, MenuList, KeyLegend, MetaBlock,
                        TickScale, Barcode, Checker, Numeral
    services/           Hypr, Audio, Network, Power, Media, Notifs, Clock
    modules/
      bar/  tray/  workspaces/  launcher/  lock/  widgets/
      notifications/  osd/  power/  panels/  wallpaper/
  hypr/                 Hyprland Lua modules (env, monitors, input, look,
                        animations, binds, rules, autostart)
  generators/           Token to qt6ct, gtk.css, kitty, ghostty, hyprland colors
  scripts/
    doctor.sh           coexistence checks
    install.sh          symlink install, idempotent, with backup
    datum               CLI: theme, reload, lock, doctor
```

## Configuration and install

- `install.sh` symlinks `shell/` to `~/.config/quickshell/datum` and the `hypr/`
  modules into `~/.config/hypr/`. It backs up anything it replaces and is safe to
  run twice.
- The Hyprland entry file stays small and loads the repo modules, so personal
  overrides can live in an untracked `local.lua`.
- Color tokens live in `shell/theme/palettes/*.json` (inside the shell root so
  Quickshell can always resolve them). QML reads them through `Theme.qml`.
  Generators write app theme files from the same JSON, so there is one source of
  truth.
- Runtime state (launcher frequency, notification history, last theme) lives in
  `~/.local/state/datum/`.

## Open technical questions

| Question | How to decide |
|---|---|
| Does Hyprland's Lua config support `require` or `dofile` for repo modules? | Test in M1. Fallback: generate one `hyprland.lua` from modules |
| Quickshell packaging on CachyOS: `quickshell` vs `quickshell-git` | Pick whichever ships Qt 6.10+ support and `Quickshell.Networking` |
| Window title overlay (decoration v3) latency | Prototype in M4, measure while dragging windows at 100 Hz |
| Hyprland on the dGPU: `AQ_DRM_DEVICES` needs card paths that change across boots | Resolve by PCI path in a uwsm env pre-start script (same approach as the KWin generator) |

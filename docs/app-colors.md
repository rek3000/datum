# App colors

Apps follow DATUM's light or dark mode, most of them while they run. This works in the
Hyprland session only. Plasma keeps its own colors, and DATUM never writes
`kdeglobals`, dconf or the GTK settings files.

To turn it off, open Settings > Appearance and use **Apps follow the mode**.
Apps that are open can need a restart after that.

## What follows

| Apps | What they get | How |
|---|---|---|
| Qt and KDE apps with the KDE platform theme | DATUM's palette, and the light or dark twin of your icon theme | A `kdeglobals` for this session in `~/.local/state/datum/xdg` |
| libadwaita apps, Zen and other Firefox-based browsers | Their own light or dark look | The Settings portal |
| Chrome | Its own light or dark look, after a restart of Chrome | The Settings portal |
| Ghostty | DATUM's palette, when you choose the theme (see below) | The Settings portal |
| GTK 3 apps, and GTK 4 apps without libadwaita | Nothing yet | They read files that Plasma shares |

## Ghostty

`install.sh` adds two themes. Put this line in `~/.config/ghostty/config`, and
remove other `theme` and `background` lines:

```
theme = light:datum-light,dark:datum-dark
```

Ghostty uses this file in every session.

## How it works

`apps/datum-theme.c` is a small program that starts with the shell. It watches
the mode and the setting, and does two things:

- It is a backend of the Settings portal and answers for `color-scheme` only.
  Other settings still come from the GTK backend. `install.sh` adds the line
  `org.freedesktop.impl.portal.Settings=datum;gtk` to `hyprland-portals.conf`.
- It runs `apps/apply.sh`, which writes the session's `kdeglobals` and tells the
  open apps. `hypr/env.lua` puts that folder first in `XDG_CONFIG_DIRS`. The
  color groups are marked `[$i]`, so they win over the user's own file. A small
  `darklyrc` beside it keeps Dolphin's file list solid with the Darkly style.

The colors come from `shell/theme/palettes`. After a palette change, run
`python3 apps/generate.py`.

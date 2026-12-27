# Coexistence with KDE Plasma

DATUM (Hyprland) and Plasma can share one user account, one home directory, one
KWallet and one set of apps. When you change the session at the login screen,
three things must hold:

- You stay logged in to everything.
- The other session looks the same as before.
- No wrong daemon starts.

Without Plasma you can ignore this document. The Plasma parts of DATUM turn on
only when Plasma or KWallet is installed.

## The rule

**Shared state lives in shared places. Session state lives only in the session
that owns it.**

| Layer | Shared by both | Plasma only | Hyprland only |
|---|---|---|---|
| Environment | `~/.config/environment.d/` (keep it neutral) | KWin variables (`KWIN_*`) are harmless elsewhere | `hl.env(...)` in the Hyprland config |
| Secrets | KWallet (`kwalletd6`, `ksecretd`), unlocked by `pam_kwallet5` in the PAM file of the login manager | | |
| Portals | | `kde-portals.conf` | `~/.config/xdg-desktop-portal/hyprland-portals.conf` |
| Autostart | `~/.config/autostart/` (Plasma runs these) | `OnlyShowIn=KDE` entries | Only what `hypr/autostart.lua` starts. Plain Hyprland does not run XDG autostart |
| Qt theme | `kdeglobals` through the KDE platform theme (`plasma-integration`) | | `QT_QPA_PLATFORMTHEME=kde`, set in `hypr/env.lua` |
| GTK theme | `gtk-3.0`, `gtk-4.0`, dconf (written by Plasma) | | Overrides through the environment only. DATUM never writes the shared files |
| GTK dark or light preference | dconf | The KDE Settings portal | DATUM's Settings portal backend (`apps/`, see [app-colors.md](app-colors.md)) |
| Notifications | | plasmashell | DATUM shell |
| Polkit agent | | Plasma unit | The first agent that `hypr/autostart.lua` finds |
| Monitors | | kscreen | `monitor` rules in the Hyprland config |
| Night light | | KWin Night Light | DATUM night filter (color matrix, `ctm/datum-ctm`) |
| Idle and lock | | kscreenlocker, powerdevil | DATUM shell (`shell/idle`, `shell/lock`) |
| Input method | fcitx5 config | | `hypr/autostart.lua` starts `fcitx5 -d`. Its variables are set in Hyprland only |

## Applied on 2026-12-24

### Secrets and logins

In Hyprland, Chrome, Electron apps and Surfshark could not read their saved
keys, so they logged you out. There were three causes:

1. Chrome keeps its cookie key behind the Secret portal (the `portal` key in
   `Local State`). The Hyprland portal config had no Secret backend.
2. Chromium and Electron choose their keyring from `XDG_CURRENT_DESKTOP`. In
   Plasma the value is `KDE`, so they use kwallet6. In Hyprland they used
   libsecret, which does not hold the keys.
3. The system D-Bus activation file for `org.freedesktop.secrets` points to
   gnome-keyring. An app that asked for secrets before KWallet claimed the name
   would get an empty keyring.

| File | Change |
|---|---|
| `hypr/env.lua` | Sets `XDG_CURRENT_DESKTOP=Hyprland:KDE` and `KDE_SESSION_VERSION=6`. `hypr/autostart.lua` pushes them to systemd and D-Bus at start. Chromium skips unknown names and stops at `KDE` |
| `~/.config/xdg-desktop-portal/hyprland-portals.conf` | `org.freedesktop.impl.portal.Secret=kwallet` |
| `~/.local/share/dbus-1/services/org.freedesktop.secrets.service` | Starts `/usr/bin/ksecretd`, not gnome-keyring. It has no effect in Plasma, where ksecretd already owns the name |

`install.sh` does not create the last two files. `scripts/doctor.sh` tells you
when they are missing.

### Login manager

The computer that DATUM was built on uses **Ly** (`ly@tty2`). SDDM is installed
but disabled. `/etc/pam.d/ly` has `pam_kwallet5` in `auth` and `session`, and it
has no gnome-keyring. PAM captures the login password for each session. This
works only when the wallet password is the same as the login password.

Plasma then opens the wallet itself. Hyprland must run
`/usr/lib/pam_kwallet_init`, and `hypr/autostart.lua` does that.
`scripts/doctor.sh` checks the PAM file of the active login manager.

Ly remembers the last session of each user (`/etc/ly/save.txt`). After one
Hyprland login, the next boot selects Hyprland. To go back, use the arrow keys
on the session field.

Pick **Hyprland**, not **Hyprland (uwsm)**. Plain Hyprland does not run XDG
autostart, so no Plasma entry can start by accident. Under uwsm, the systemd
autostart generator would accept `OnlyShowIn=KDE`, because
`XDG_CURRENT_DESKTOP` contains `KDE`. It could then start Plasma helpers.

With `KDE` in `XDG_CURRENT_DESKTOP`, some KDE apps behave as if they run in
Plasma. `scripts/doctor.sh` fails if a Plasma helper runs in Hyprland.

### Graphics card

On a computer with two graphics cards, each session needs its own setting:

- KWin reads `KWIN_DRM_DEVICES`. Set it in
  `~/.config/systemd/user-environment-generators/`.
- Hyprland reads `AQ_DRM_DEVICES`. Set it in `~/.config/datum/session-env.sh`.
  Use PCI paths, because card numbers can change between boots.
  `hypr/session-env.sh` reads the file only when
  `XDG_SESSION_DESKTOP=Hyprland`, so Plasma does not change.

## Rules for future changes

1. Never put Hyprland variables in `environment.d`, because they leak into
   Plasma. These are `HYPR*`, `AQ_*`, `QT_QPA_PLATFORMTHEME`, `GTK_THEME`,
   `XDG_CURRENT_DESKTOP` and the input method variables.
2. Never let DATUM write `kdeglobals`, `kwinrc`, `plasma*rc`, dconf keys or the
   shared GTK `settings.ini`. Generated theme files go in paths that DATUM owns
   (`~/.config/qt6ct/`, `~/.config/datum/`, terminal include files).
3. Put Hyprland autostart in `hypr/autostart.lua`. `~/.config/autostart/`
   belongs to Plasma, and Hyprland ignores it.
4. A D-Bus name must have exactly one owner per session. This applies to
   notifications, the tray watcher, the polkit agent and secrets. Check with
   `busctl --user status <name>`.
5. Add a check to `scripts/doctor.sh` for each new rule.

## Known shared hazards

| Hazard | What to do |
|---|---|
| The `org.freedesktop.Notifications` activation file belongs to Plasma (`plasma_waitforname`). If an app sends a notification before the DATUM shell is up, the call waits and then fails | Start the shell before any app in the Hyprland autostart |
| Dangling autostart symlinks (`mullvad-vpn.desktop` was one, removed 2026-12-24) | `doctor.sh` fails on any dangling entry |
| `mimeapps.list` can differ per desktop (`kde-mimeapps.list`, `hyprland-mimeapps.list`) | Keep defaults in the shared `mimeapps.list` only |
| Both sessions share the GTK dark or light preference through dconf | DATUM answers the Settings portal in Hyprland only. GTK 3 apps read dconf and do not follow DATUM's mode |

## Switching checklist (manual test)

Run it after each change that affects sessions:

1. Log in to Plasma. Run `scripts/doctor.sh`. It must show no FAIL.
2. Make sure that Chrome, Surfshark, Sunbird and KeePassXC are signed in.
3. Log out and pick Hyprland. Run `scripts/doctor.sh`. It must show no FAIL.
4. Make sure that the same apps are still signed in, and that screen sharing
   works in Chrome.
5. Log in to Plasma again. Make sure that theme, panels and fonts did not change.

# Coexistence with KDE Plasma

DATUM (Hyprland) and Plasma share one user account, one home directory, one
KWallet and one set of apps. Switching sessions at SDDM must not log you out of
anything, change how the other session looks, or start the wrong daemons.

## The rule

**Shared state lives in shared places. Session-specific state lives only in the
session that owns it.**

| Layer | Shared by both | Plasma only | Hyprland only |
|---|---|---|---|
| Environment | `~/.config/environment.d/` (keep it neutral) | KWin vars (`KWIN_*`) are harmless elsewhere | `hl.env(...)` in the Hyprland config |
| Secrets | KWallet (`kwalletd6`, `ksecretd`), unlocked by `pam_kwallet5` at SDDM login | | |
| Portals | | `kde-portals.conf` | `~/.config/xdg-desktop-portal/hyprland-portals.conf` |
| Autostart | `~/.config/autostart/` entries without `OnlyShowIn` | `OnlyShowIn=KDE` entries | Started by the Hyprland config or uwsm units |
| Qt theme | | `kdeglobals` via the KDE platform theme | `qt6ct` (`QT_QPA_PLATFORMTHEME=qt6ct` set only in Hyprland) |
| GTK theme | `gtk-3.0`, `gtk-4.0`, dconf (written by Plasma) | | Overrides through env only, never by writing shared files |
| Notifications | | plasmashell | DATUM shell |
| Polkit agent | | Plasma unit | `polkit-kde-authentication-agent-1`, started by DATUM |
| Monitors | | kscreen | `monitor` rules in the Hyprland config |
| Night light | | KWin Night Light | `hyprsunset` |
| Idle and lock | | kscreenlocker, powerdevil | hypridle plus the DATUM lock screen |
| Input method | fcitx5 config | | Start `fcitx5 -d`, set IM env in Hyprland only |

## Already applied (2026-12-24)

### Secrets and logins

Problem: in Hyprland, Chrome, Electron apps and Surfshark could not read their
saved keys and logged you out.

Causes:

1. Chrome keeps its cookie key behind the Secret portal (the `portal` key in
   `Local State`). The Hyprland portal config had no Secret backend.
2. Chromium and Electron choose their keyring from `XDG_CURRENT_DESKTOP`. In
   Plasma it is `KDE`, so they use kwallet6. In Hyprland they fell back to
   libsecret, where the keys do not exist.
3. The system D-Bus activation file for `org.freedesktop.secrets` points to
   gnome-keyring. If anything asked for secrets before KWallet claimed the name,
   apps would get an empty keyring.

Fixes:

| File | Change |
|---|---|
| `~/.config/hypr/hyprland.lua` | `XDG_CURRENT_DESKTOP=Hyprland:KDE`, `KDE_SESSION_VERSION=6`, pushed to systemd and D-Bus at start. Chromium skips unknown names and stops at `KDE` |
| `~/.config/xdg-desktop-portal/hyprland-portals.conf` | `org.freedesktop.impl.portal.Secret=kwallet` |
| `~/.local/share/dbus-1/services/org.freedesktop.secrets.service` | Activates `/usr/bin/ksecretd` instead of gnome-keyring. No effect in Plasma, where ksecretd already owns the name |

SDDM's PAM stack (`pam_kwallet5.so`) already unlocks the wallet for any
graphical session, as long as the wallet password equals the login password.

Side effect to watch: with `KDE` in `XDG_CURRENT_DESKTOP`, some KDE apps behave
as if they run in Plasma. Under uwsm, the dangerous Plasma autostarts
(plasmashell, powerdevil, polkit agent, kaccess) are marked `X-systemd-skip=true`,
so they do not start. Two `OnlyShowIn=KDE` entries are not skipped and must be
verified in a real Hyprland session: `org.kde.plasma-fallback-session-restore`
and `kup-daemon`. `scripts/doctor.sh` flags them if they run.

### Plasma rendering

Not a coexistence rule but recorded here because it touches the shared
environment: `~/.config/systemd/user-environment-generators/60-kwin-primary-gpu`
sets `KWIN_DRM_DEVICES` so KWin renders on the RX 5500M that drives HDMI.
Hyprland needs the equivalent (`AQ_DRM_DEVICES`), see the roadmap.

## Rules for future changes

1. Never put Hyprland variables (`HYPR*`, `AQ_*`, `QT_QPA_PLATFORMTHEME`,
   `GTK_THEME`, `XDG_CURRENT_DESKTOP`, IM vars) in `environment.d`. Those leak
   into Plasma.
2. Never let DATUM write `kdeglobals`, `kwinrc`, `plasma*rc`, dconf keys or the
   shared GTK `settings.ini`. Generated theme files go in DATUM-owned paths
   (`~/.config/qt6ct/`, `~/.config/datum/`, terminal include files).
3. New autostart entries go in the Hyprland config or as uwsm-managed units, not
   in `~/.config/autostart/`, unless both sessions should run them.
4. Daemons that own a D-Bus name (notifications, tray watcher, polkit agent,
   secrets) must have exactly one owner per session. Check with
   `busctl --user status <name>`.
5. Every new rule gets a check in `scripts/doctor.sh`.

## Known shared hazards

| Hazard | Mitigation |
|---|---|
| `org.freedesktop.Notifications` activation file belongs to Plasma (`plasma_waitforname`). An app notifying before the DATUM shell is up just waits, then fails | Start the shell first in the Hyprland autostart, before any app |
| `nm-applet` autostarts in every non-KDE session | Hide it for Hyprland if the DATUM network panel replaces it |
| Dangling autostart symlinks (`mullvad-vpn.desktop` was one, removed 2026-12-24) | `doctor.sh` fails on any dangling entry |
| `mimeapps.list` can diverge per desktop (`kde-mimeapps.list`, `hyprland-mimeapps.list`) | Keep defaults in the shared `mimeapps.list` only |
| GTK dark/light preference is shared through dconf and the Settings portal | Decide in milestone M5: share it, or run a Hyprland-only Settings portal backend |

## Switching checklist (manual acceptance test)

Run after any change that touches sessions:

1. Log into Plasma. Run `scripts/doctor.sh`. All PASS.
2. Confirm Chrome, Surfshark, Sunbird and KeePassXC are signed in.
3. Log out, log into Hyprland (uwsm). Run `scripts/doctor.sh`. All PASS.
4. Confirm the same apps are still signed in, and screen sharing works in Chrome.
5. Log back into Plasma. Confirm theme, panels and fonts are unchanged.

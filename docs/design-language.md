# Design language

How DATUM should feel, and why. The rules, tokens and component choices are in
[design-system.md](design-system.md). If the two files disagree, that one wins.

## Principles

1. **A device, not a page.** The screen is dark glass. Values light up on it. There
   are no outlines, no printed marks and no paper colors.
2. **Lit means on.** What is current, on or full is lit. What is off or empty is
   dark. You can see the state before you read a word.
3. **Every value has a drawing.** The drawing fits the kind of value: history,
   fill, or distance to a limit. All of it is real data.
4. **Color has one job.** Three colors tell the kind of a value. Red tells that
   something is wrong. Nothing else has a color.
5. **Quiet until relevant.** At rest, the desktop shows a bar and one display.
   Panels appear when you ask for them.
6. **Large or readable.** Main numbers are very large and in dots. All other text
   is plain and never below 12 px.

## Modes

DATUM has a light and a dark mode. Both use the same tokens and layouts, so no
component needs separate art for each mode. Token values and measured contrast
are in [design-system.md](design-system.md#2-color).

## Restraint rules

1. Every label is real data. Do not add decorative numbers, codes or marks.
2. A drawing shows a value, a state or a name. See [The station](#the-station).
3. Nothing glows. A lit thing is bright, with a sharp edge.
4. Show one red fill at a time.

## Type

Geist sets all text, and Doto sets the time and the main numbers. Geist Mono is
for keys, commands and code. All three have the OFL license, so the repo can ship
them. The user can choose other fonts, so a layout must not depend on one face.
Sizes are in [design-system.md](design-system.md#3-type).

## Grid and spacing

- The base unit is 8 px. Gaps are 4, 8, 12, 16, 24 and 48.
- The bar is 40 px high at the top, or 56 px wide on the left. Panel and card
  padding is 16 px.
- Groups are kept apart by space and fill, not by lines.
- All corners are square: windows, panels, tiles and controls. The one
  exception is the floating modifier: the floating bar's two pills and the
  wallpaper tiles on a picture (`Tile { floating: true }`) are round. Sharp
  corners are part of the identity everywhere else.

## Icons

- The bar shows a thing once and without words: an icon, and a number only when it
  matters now. Hover and the panel show the rest.
- DATUM's own icons are 1-bit glyphs, 12 by 12 pixels, in ink.
- Tray and app icons keep their own colors, because apps own them.

## Motion

Motion should feel precise and fast, like a machine.

| Kind | Spec |
|---|---|
| Default UI transition | 220 ms, cubic-bezier(0.2, 0, 0, 1) |
| Panel open | 220 ms fade |
| Panel close | 140 ms fade, no slide |
| Selection | Changes at once (0 ms). This is deliberate |
| Hyprland windows | One spring: mass 1, stiffness 300, damping 30 (`hypr/look.lua`) |
| Workspace change | The same spring, horizontal |
| Settle tick | A changed number slides 4 px in from the side it moved toward (up when it rises), 220 ms. Used by bar read-outs, panel and pop-up values, and the clock each minute. `primitives/Digits.qml` |
| Notification | Rises in like a panel (fade plus 8 px slide down from the bar) |
| Overview | Frames rise in one after another, 24 ms apart, at most 8 steps |

All durations come from `Theme` and scale with one speed factor. Reduce motion
sets the factor to 0. In QML every
animation is `Ease {}` (`primitives/Ease.qml`), which has the default duration
and the emphasized curve. Motions that close something pass
`duration: Theme.durClose`.

## Quiet

After a minute without input, or in focus mode, the screen goes quiet:

- The bar keeps only the mark, the current workspace number and
  the time.
- The desktop display fades to 12 %.
- Idle quiet fades in over 4 s. Any input brings everything back in 220 ms.
- Nothing sleeps. Idle inhibitors (games, video) stop the quiet state.

Focus mode also holds notifications, like do not disturb (auto reason
"Focus"), and the bar shows `Focus` before the time. Turn it on with `:focus`
in the launcher or `qs -c datum ipc call ui focus toggle`.

## The station

DATUM has its own pictures. A datum is the fixed mark that a survey measures
from, so all pictures show one place: a survey station on a hill. They are made
of square dots, like the time. `shell/drawings/art.js` draws all of them.

- **The land** is on the desktop and the lock screen. The sun goes from left to
  right between the real sunrise and sunset. At night the windows are lit, and
  the moon shows its real phase. The hills are new every day.
- **A cairn** is a stack of stones made from a name. Each song has its own, and so
  has each app that sends a notification without a picture. The same name
  always gives the same stones.
- **The mark** is DATUM's own sign: a four-point waypoint sparkle, the mark a
  survey map and a game map both use. It is at the left end of the bar, in
  Settings > About and in every scene.
- **Scenes** show the mark in a state: solid for Lock, muted under the moon for
  Suspend, with a person who leaves for Log out, a new sun for Reboot, muted for
  Shut down.

The height of the sun and the way of the moon are simplified. Do not read
exact times from the picture.

### The login screen

`greet/datum-greet.py` is the picture on the login TTY before the greeter: the
mark, the clock in dots, the date, then the hills with the real sun or moon.
Any key stops it and starts tuigreet. `scripts/login.sh install` copies it to
`/usr/local/bin/datum-greet` and points greetd at it (keeping the original as
`/etc/greetd/config.toml.bak`); `scripts/login.sh preview` prints one frame.

## Sound

Interface sounds are off by default (Settings > Sound > Interface sounds). There
are three. Each one is the same small wooden bar, struck with a soft mallet, so
the sounds are low, short and quiet. `datumctl sounds` builds them into `shell/sounds/`.

| Sound | When |
|---|---|
| `tick` | You set a panel value or toggle from the keyboard |
| `confirm` | An action that needed a second Enter runs (session menu, clear clipboard) |
| `error` | A critical notification arrives |

No sound plays while do not disturb is on, and two sounds are never closer than
60 ms. `services/Sounds.qml` plays them with `pw-play`.

## Signature details

These small things make DATUM easy to recognize:

- The display along the bottom of the desktop, with the time in lit dots.
- Segments that light up to the value, on every surface.
- The lit bar at the current workspace, tab, choice or row.
- Square corners everywhere, except the floating bar pills and the tiles on
  a wallpaper.

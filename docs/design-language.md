# Design language

How DATUM should feel, and why. The rules, tokens and component choices are in
[design-system.md](design-system.md). If the two files disagree, that one wins.

## Principles

1. **One reference point.** Every surface aligns to the same 8 px grid and the
   same baseline. Parts line up across components as well as inside them.
2. **Label everything, decorate nothing.** Captions, thin rules, indices and
   units give the structure, as on a spec sheet. DATUM uses no gradients, no
   glass and no shadows for depth.
3. **One signal color.** Ink and paper do most of the work. Red marks what needs
   attention: the focus ring, a second confirm, a critical alert.
4. **Quiet until relevant.** At rest, the desktop shows a bar and its tiles.
   Panels appear when you ask for them.
5. **Scale contrast.** Very large numbers sit next to small captions. Middle
   sizes are rare. This contrast gives the look of a designed poster. Small text
   must still be easy to read: 12 px is the limit.

## Modes

DATUM has a light and a dark mode. Both use the same tokens and layouts, so no
component needs separate art for each mode. Token values and measured contrast
are in [design-system.md](design-system.md#2-color).

## Restraint rules

1. Every label is real data. Do not add decorative serial numbers, fake
   coordinates or invented codes.
2. Line art (rulers, barcodes, dials) appears only when it shows a value.
3. Use one red fill per surface. Red lines and marks show where attention is.
   The full list is in [design-system.md](design-system.md#the-red-rules).
4. If a component needs different art for each mode, redesign it.

## Type

Size tokens and their uses are in [design-system.md](design-system.md#3-type).
All default faces have the OFL license, so the repo can ship them. The user can
choose other fonts and the size of the interface, so a layout must not depend on
one face or one size.

| Role | Face | Notes |
|---|---|---|
| Interface labels | Geist Mono | Caps, tracking +4%. Sizes 12 and 13 |
| Body and titles | Geist | Sentence case |
| Display numerals | Geist | Clock, workspace number on the desktop, lock screen |
| Read-outs | Doto | Dot-matrix digits for meters and pop-up values |

- System labels, keys, units and section titles are mono in all caps.
- Text that the user owns keeps its own case: window titles, file names,
  messages.
- Numbers that change are tabular, so read-outs do not jitter.
- Units and indices sit next to the number in a smaller size: `62` `VOL`,
  `03` `/ 09`.

## Grid and spacing

- The base unit is 8 px. Gaps are 4, 8, 12, 16, 24 and 48.
- The bar is 40 px high at the top, or 56 px wide on the left. Panel and card
  padding is 16 px.
- Thin rules are 1 px. Section rules are 2 px.
- All corners are square: windows, panels, tiles and controls. Sharp corners
  are part of the identity.

## Component grammar

Every component uses these primitives. One shared set keeps the system
consistent.

| Primitive | Description |
|---|---|
| `Rule` | Thin or section line, with an optional centered title: `-------- MENU --------` |
| `Label` | Mono caps caption. Optional key and value pair: `BAT` `81` |
| `Cell` | Fixed-width square or rectangle that holds a glyph or index. States: empty, occupied, active (inverse) |
| `MenuList` | Vertical list with a `▶` cursor and an inverse selection bar that snaps and does not slide |
| `KeyLegend` | Footer row of key hints. Each hint is a key cap, then the action, and you can click it |
| `MetaBlock` | Two-line caption block: small title over value, like `PARAMETER / 394.41` |
| `TickScale` | Ruler with major and minor ticks and a marker. Used for volume, brightness and progress |
| `Barcode` | Not a primitive. The media tile and the hover history draw these vertical bars in place |
| `Numeral` | Not a primitive. The clock and the workspace numeral set it in place |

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
| Panel open | 220 ms fade plus 8 px slide from its anchor edge |
| Panel close | 140 ms fade, no slide |
| Selection bar | Snaps at once (0 ms), like a terminal. This is deliberate |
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
- The desktop tiles fade to 12 %.
- Idle quiet fades in over 4 s. Any input brings everything back in 220 ms.
- Nothing sleeps. Idle inhibitors (games, video) stop the quiet state.

Focus mode also holds notifications, like do not disturb (auto reason
"Focus"), and the bar shows `FOCUS` before the time. Turn it on with `:focus`
in the launcher or `qs -c datum ipc call ui focus toggle`.

## Sound

Interface sounds are off by default (Settings > Sound > Interface sounds). There
are three. Each one is a pure tone with a fast decay, like a switch on a
machine. `scripts/make-sounds.sh` builds them into `shell/sounds/`.

| Sound | When |
|---|---|
| `tick` | You set a panel value or toggle from the keyboard |
| `confirm` | An action that needed a second Enter runs (session menu, clear clipboard) |
| `error` | A critical notification arrives |

No sound plays while do not disturb is on, and two sounds are never closer than
60 ms. `services/Sounds.qml` plays them with `pw-play`.

## Signature details

These small things make DATUM easy to recognize:

- The desktop shows the current workspace number as a very large solid numeral.
  It changes with the workspace.
- Panels grow out of their bar read-out as one shape (tab plus card). They have
  no header.
- The media tile shows the output level as a barcode, next to a record that
  turns while music plays.
- Key hints sit at the bottom of every surface that uses the keyboard.

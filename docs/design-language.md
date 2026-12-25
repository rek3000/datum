# Design language

The feel and the reasons. The rules, tokens and component choices live in
[design-system.md](design-system.md), which wins when the two disagree.

## Principles

1. **One reference point.** Every surface aligns to the same 8 px grid and the
   same baseline. Things line up across components, not just inside them.
2. **Label everything, decorate nothing.** Structure comes from captions,
   hairline rules, indices and units, the way a spec sheet reads. No gradients,
   no glass, no drop shadows used for depth.
3. **One signal color.** Ink and paper do the work. The accent marks exactly one
   thing at a time: the selection, the active workspace, a critical alert.
4. **Quiet until relevant.** Like macOS, the resting desktop shows a bar and the
   wallpaper. Panels, readouts and widgets appear when they have something to say.
5. **Scale contrast.** Pair very large numerals with very small captions. The
   middle sizes are rarely used. This is what makes a poster feel designed.

## Modes

DATUM has two modes, light and dark. Both use the same tokens and the same
layouts, so a component never needs separate art per mode. Token values and
measured contrast: [design-system.md](design-system.md#2-color).

## Restraint rules

1. Every label is real data. No decorative serial numbers, fake coordinates or
   invented codes.
2. Line art (rulers, barcodes, dials, terrain) appears only when it encodes a
   value.
3. One red fill per surface. Red lines and marks show where attention is.
   The full list is in [design-system.md](design-system.md#the-red-rules).
4. If a component needs different art per mode, redesign it.

## Type

Size tokens and where each is used: [design-system.md](design-system.md#3-type).

All faces are OFL licensed so the repo can ship or install them. See
[type-research.md](type-research.md) for the alternatives we compared.

| Role | Face | Notes |
|---|---|---|
| Interface labels | Geist Mono | Caps, tracking +4%. Sizes 10, 11, 13 |
| Body and titles | Geist | Sentence case for content the user wrote (window titles, notification bodies) |
| Display numerals | Geist, weight 500 | Clock, workspace number on the wallpaper, lock screen. Sizes 96 to 480 |
| Readouts | Doto | Dot-matrix digits for meters and OSD values (`E-50` style) |

Rules:

- System chrome (labels, keys, units, section titles) is ALL CAPS mono.
- Content the user owns keeps its own case: window titles, file names, messages.
- Numbers are tabular everywhere so readouts do not jitter.
- Units and indices sit in a smaller size next to the number: `62` `VOL`, `03` `/ 09`.

## Grid and spacing

- Base unit 8 px. Gaps 4 / 8 / 16 / 24 / 48.
- Bar height 32 px. Panel padding 16 px. Card padding 16 px.
- Hairline rules are exactly 1 physical pixel. Section rules are 2 px.
- Corner radius: 0 for chrome, 2 px for interactive cells. Windows get 4 px at
  most. Sharp corners are part of the identity; macOS roundness is not.

## Component grammar

Every component is built from these primitives. Building them once is what keeps
the system consistent.

| Primitive | Description |
|---|---|
| `Rule` | Hairline or section line, optionally with a centered title: `-------- MENU --------` |
| `Label` | Mono caps caption. Optional key/value pair: `BAT` `81` |
| `Cell` | Fixed-width square or rectangle holding a glyph or index. States: empty, occupied, active (inverse) |
| `MenuList` | Vertical list with a `▶` cursor and an inverse selection bar that snaps, not slides |
| `KeyLegend` | Footer row of `ACTION : KEY` pairs, aligned on the colon |
| `MetaBlock` | Two-line caption block: small title over value, like `PARAMETER / 394.41` |
| `TickScale` | Ruler with major and minor ticks and a marker. Used for volume, brightness, progress |
| `Barcode` | Not built yet. Vertical bars of varying width, planned for the audio visualizer |
| `Checker` | Not built yet. Small checker pattern for status or loading |
| `Numeral` | Not a primitive. The clock and workspace numeral set it in place |

## Iconography

- Prefer words over icons in chrome: `NET`, `VOL`, `BAT` beat glyphs at 11 px.
- Where icons are needed (tray, launcher results), render them monochrome in
  `ink` through a colorize effect so third-party icons fit.
- Custom glyphs are drawn on the 8 px grid from strokes and blocks, matching the
  stripe-built `AI` mark in the reference.

## Motion

Motion should feel precise, like a machine, and fast like Pond.

| Kind | Spec |
|---|---|
| Default UI transition | 220 ms, cubic-bezier(0.2, 0, 0, 1) |
| Panel open | 220 ms fade plus 8 px slide from its anchor edge |
| Panel close | 140 ms fade, no slide |
| Selection bar | Snaps instantly (0 ms), like a terminal. This is deliberate |
| Text reveal | Optional type-on, 12 ms per character, max 240 ms total. Launcher header and lock screen only |
| Hyprland windows | Springs, damping 1.0, stiffness 800 to 1000 (no overshoot) |
| Workspace switch | Horizontal spring, wallpaper numeral cross-fades |
| Settle tick | A changed number slides 4 px in from the side it moved toward (up when it rises) and lands, 220 ms. Bar readouts, panel and OSD values, the clock each minute. `primitives/Settle.qml` |
| Notification | Rises in like a panel (fade plus 8 px slide down from the bar) |
| Overview | Frames rise in one after another, 24 ms apart, at most 8 steps |

All durations come from one `Motion` token set and scale with a single global
speed factor. In QML every animation is `Ease {}` (`primitives/Ease.qml`): the
default duration on the emphasized curve. Closing motions pass
`duration: Theme.durClose`.

## Quiet

After a minute without input, or while focus mode is on, the screen goes
quiet. The bar keeps only the mark, the current workspace number (the one red)
and the time. The desktop tiles fade to 12 %. Idle quiet fades in over 4 s;
focus mode and any input bring everything back in 220 ms. Nothing sleeps.
Focus mode also holds notifications, like do not disturb (auto reason
"Focus"), and the bar shows `FOCUS` before the time. Turn it on with `:focus`
in the launcher or `qs -c datum ipc call ui focus toggle`. Idle inhibitors
(games, video) keep the screen from going quiet.

## Sound

Off by default (Settings > Sound > Interface sounds). Three sounds only, pure
tones with a fast decay like a switch on a machine, built by
`scripts/make-sounds.sh` into `shell/sounds/`:

| Sound | When |
|---|---|
| `tick` | A panel value or toggle set from the keyboard |
| `confirm` | An action that needed a second Enter runs (session menu, clear clipboard) |
| `error` | A critical notification arrives |

Never while do not disturb is on, and never two within 60 ms.
`services/Sounds.qml` plays them with `pw-play`.

## Signature details

Small things that make DATUM recognizable:

- The wallpaper shows the current workspace number as a huge outlined numeral in
  the bottom right, like the `48` poster. It changes on workspace switch.
- Panels carry a metadata header: `PANEL / NETWORK`, `REV 0.1`, a timestamp.
- The media widget's visualizer is a barcode.
- The lock screen footer shows coordinates and a session ID like a label.
- Key legends appear at the bottom of every keyboard-driven surface.

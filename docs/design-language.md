# Design language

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

## Themes

Two themes ship. Both use the same tokens, so components never hardcode color.

### PAPER (default, light)

From the industrial label and the editorial poster.

| Token | Value | Use |
|---|---|---|
| `paper` | `#EEEDE9` | Backgrounds |
| `paperRaised` | `#F6F5F2` | Panels, cards |
| `ink` | `#141414` | Text, rules, icons |
| `inkMuted` | `#141414` at 55% | Captions, metadata |
| `inkFaint` | `#141414` at 14% | Hairlines inside panels, empty cells |
| `signal` | `#F2361D` | Selection, active state, critical |
| `onSignal` | `#F6F5F2` | Text on signal |

### PHOSPHOR (dark)

From the terminal menu.

| Token | Value | Use |
|---|---|---|
| `paper` | `#0A0D0A` | Backgrounds |
| `paperRaised` | `#111611` | Panels, cards |
| `ink` | `#7DF05A` | Text, rules, icons |
| `inkMuted` | `#7DF05A` at 55% | Captions |
| `inkFaint` | `#7DF05A` at 14% | Hairlines, empty cells |
| `signal` | `#7DF05A` | Selection is an inverse block of ink |
| `onSignal` | `#0A0D0A` | Text on selection |

PHOSPHOR adds a subtle scanline and bloom shader on large surfaces only (lock
screen, launcher backdrop). Never on text the user reads continuously.

## Type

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
| `Barcode` | Vertical bars of varying width. Used as a texture and as an audio visualizer |
| `Checker` | Small checker pattern, used as a status or loading texture |
| `Numeral` | Display number with an attached caption |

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

All durations come from one `Motion` token set and scale with a single global
speed factor.

## Signature details

Small things that make DATUM recognizable:

- The wallpaper shows the current workspace number as a huge outlined numeral in
  the bottom right, like the `48` poster. It changes on workspace switch.
- Panels carry a metadata header: `PANEL / NETWORK`, `REV 0.1`, a timestamp.
- The media widget's visualizer is a barcode.
- The lock screen footer shows coordinates and a session ID like a label.
- Key legends appear at the bottom of every keyboard-driven surface.

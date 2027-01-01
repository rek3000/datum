# Design v3: frames and tiles

Status: replaced in 0.1.22 by the lit design, see
[design-language.md](design-language.md). The pixel icons and named states stay. This file records the review of 2026-12-24 and its result. The
review used six references: a stamp sheet, a sheet of state animations, a flight
instrument panel, the Monorama ticket set, LCD pedal screens and specimen cards.

## Finding

Every reference is built from framed cells. DATUM had the right ingredients at
that time (ink and paper, one red, scale contrast, Doto, tick scales) but it had
no frame:

- Widgets floated on the wallpaper, and about 70 % of the desktop was empty.
- The outline numeral was the biggest and weakest element.
- Tray icons were in color.
- Geist had no voice at poster size.
- States had no names.

DATUM takes the composition from the references. It does not take the stamp
colors, because they break the one-red rule and the token system. It does not
take fake ticket data (barcodes, seat codes).

## Boards

| Board | Source | Proposal |
|---|---|---|
| 09 Tile | `mockups/v3/09-tile.html` | Tile primitive: 1 px ink frame. Options: index in the top border, crop marks (hero tile only), ticket stub with rotated values, LCD inverse header, stamp |
| 10 Desktop | `mockups/v3/10-desktop.html`, `desktop-*.html` | A tile grid (pick), B instrument panel (alternative), C stamp sheet (alternative) |
| 11 Icons | `mockups/v3/11-icons.html` | 1-bit 12 × 12 pixel set (pick) or 1.5 stroke set (alternative). App tray icons masked to ink |
| 12 States | `mockups/v3/12-states.html` | Eight named states: busy, waiting, connecting, syncing, done, error, idle, recording. Stepped motion |
| 13 Display face | `mockups/v3/13-faces.html` | Test Sometype Mono for big numerals, with Space Grotesk as the alternative. Geist Mono and Doto stay |
| 14 Settings | `mockups/v3/14-settings.html`, `settings-power-*.html` | Page header as a ticket with live values on the stub. Sections as framed groups with an index |

The repo holds no PNGs of the boards. Render them with
`mockups/render.sh v3/*.html`.

## Rule changes

These rules are built, and `design-system.md` now holds them.

1. Crop marks and the border index count as structure, not decoration. The
   index is the order of the tile on the surface. It is never a serial number.
2. The workspace numeral is a solid tile, not an outline.
3. Gauge needles are ink. On the desktop, the single red fill is today's date.
4. Motion for states uses `steps()`, not easing. Window motion keeps springs.

## Build order (done)

1. `Tile.qml` primitive: frame, index, crop marks, stub, inverse header.
2. Desktop with three tiles: Today (time, date, one system line), now playing
   (only while a player runs) and the workspace numeral.
   - The review cut these as clutter: gauges, system grid, month strip, crop
     marks, uptime and the rotated workspace list.
   - Later the Today tile got a sun line and, on Mondays, the week number in its
     header. The sun line shows sunrise, sunset and the daylight left for the
     city of the time zone (`zone1970.tab`, `services/Sun.qml`). Both are real
     data. The palette never changes with the time of day.
3. Pixel icon set in `primitives/icons.js` (`PixelIcon.qml`). Tray icons were
   ink at first. They now keep their own colors, because ink silhouettes lost
   detail at 18 px.
4. `StateCell.qml` with the eight states. The Settings status line uses it.
5. Settings header ticket, framed numbered groups and numbered page groups. The
   stub reads across, because rotated text was hard to read.
6. Choice of display face in Settings > Appearance (`look.face`).

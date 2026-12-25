# Design v3 proposal: frames and tiles

Status: proposal, not built. Review of 2026-12-24 against six references:
a stamp sheet, a sheet of state animations, a flight instrument panel, the
Monorama ticket set, LCD pedal screens and specimen cards.

## Finding

Every reference is built from framed cells. DATUM today has the right
ingredients (ink and paper, one red, scale contrast, Doto, tick scales) but
no frame. Widgets float on the wallpaper, about 70 % of the desktop is empty,
the outline numeral is the biggest and weakest element, tray icons are in
colour, Geist has no voice at poster size, and there are no named states.

What we do not take: the stamp colours (they break one red and the token
system) and fake ticket data (barcodes, seat codes). We take the composition.

## Boards

| Board | Source | Proposal |
|---|---|---|
| 09 Tile | `mockups/v3/09-tile.html` | Tile primitive: 1 px ink frame, 4 px corners. Options: index in the top border, crop marks (hero tile only), ticket stub with rotated values, LCD inverse header, stamp |
| 10 Desktop | `mockups/v3/10-desktop.html`, `desktop-*.html` | A tile grid (pick), B instrument panel (alt), C stamp sheet (alt) |
| 11 Icons | `mockups/v3/11-icons.html` | 1-bit 12 × 12 pixel set (pick) or 1.5 stroke set (alt). App tray icons masked to ink |
| 12 States | `mockups/v3/12-states.html` | Eight named states: busy, waiting, connecting, syncing, done, error, idle, recording. Stepped motion |
| 13 Display face | `mockups/v3/13-faces.html` | Test Sometype Mono for big numerals. Space Grotesk as alt. Geist Mono and Doto stay |
| 14 Settings | `mockups/v3/14-settings.html`, `settings-power-*.html` | Page header as a ticket with live values on the stub. Sections as framed groups with an index |

PNGs are in `mockups/png/v3/`. Render with `mockups/render.sh mockups/v3/*.html`.

## Rule changes v3 needs

Accepted and built. `design-system.md` now carries them.

1. Crop marks and the border index count as structure, not decoration. The
   index is the tile's order on the surface, never a serial number.
2. The workspace numeral becomes a solid tile, not an outline.
3. Gauge needles are ink. On the desktop the single red fill is today's date.
4. Motion for states uses `steps()`, not easing. Window motion keeps springs.

## Build order (done)

1. `Tile.qml` primitive (frame, index, crop, stub, inverse header).
2. Desktop: three tiles. Today (time, date, one system line), now playing
   (only while a player runs) and the workspace numeral. After review the
   gauges, the system grid, the month strip, crop marks, uptime and the
   rotated workspace list were cut as clutter.
   Later the Today tile gained a sun line (sunrise, sunset, daylight left,
   for the time zone's city from `zone1970.tab`, `services/Sun.qml`) and the
   week number in its header on Mondays. Both are real data; the palette
   never changes with the time of day.
3. Pixel icon set in `primitives/icons.js` (`PixelIcon.qml`) and tray icons
   mapped to ink in `bar/Tray.qml`.
4. `StateCell.qml` with the eight states, used by the Settings status line.
5. Settings header ticket, framed numbered groups, numbered page groups.
   The stub reads across, not sideways: rotated text was hard to read.
6. Display face choice in Settings, Appearance (`look.face`).

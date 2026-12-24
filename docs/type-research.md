# Type research: Geist and its relatives

All fonts below are on Google Fonts under the SIL Open Font License, so DATUM can
install them freely. `mockups/png/04-type-specimen.png` shows each one with the
same sample text.

## Where Geist comes from

Vercel made Geist with Basement Studio. It has two families: Geist (sans) and
Geist Mono. Google Fonts describes them as drawing inspiration from the Swiss
design movement. They are clean grotesks with tight, even spacing. That makes
them a good base for the spec-sheet look.

## A. Grotesk (interface text and large numerals)

| Font | Closeness to Geist | Character | Use in DATUM |
|---|---|---|---|
| **Geist** | Reference | Neutral, compact, square-ish curves | **Pick.** Titles, window titles, display numerals |
| Inter Tight | Very close | Inter with tighter spacing. Slightly softer | Fallback for Geist |
| Instrument Sans | Close | Narrower, more editorial | Option for a more poster-like feel |
| Hanken Grotesk | Close | Warmer, rounder | Too soft for this system |
| Schibsted Grotesk | Medium | Newspaper grotesk, sturdy | Option for dense body text |
| Host Grotesk | Medium | Wide, friendly | Too friendly |
| Onest | Medium | Geometric, open | Too round |
| Space Grotesk | Distant | Quirky details (the `y`, the `G`) | Too much personality for chrome |

fontpair.co lists Inter, Instrument Sans and Hanken Grotesk as the closest free
matches to Geist.

## B. Technical display (the "Polymer 48" poster feel)

The poster reference uses a squared, wide technical face. These free faces get
close:

| Font | Character | Use |
|---|---|---|
| Michroma | Wide, squared, Eurostile-like | Logo mark, lock screen title. Strong, use sparingly |
| Chakra Petch | Squared corners, cut terminals | Alternative display face |
| Oxanium | Squared, more sci-fi | Too game-like |
| Sora | Wide geometric | Softer, less technical |

Decision: keep Geist for numerals (it already looks like the poster at 500
weight and large sizes). Keep Michroma in reserve for the wordmark.

## C. Mono (labels, key legends, terminal)

| Font | Character | Use |
|---|---|---|
| **Geist Mono** | Matches Geist exactly | **Pick.** All caps labels and the terminal |
| JetBrains Mono | Taller x-height, coding-focused | Terminal fallback |
| IBM Plex Mono | Corporate, slightly serifed | Good for a "manual" feel |
| Martian Mono | Wide, very technical | Option for PHOSPHOR labels, closest to the CRT menu |
| Fragment Mono | Helvetica-like mono | Very Swiss, option for PAPER |
| Spline Sans Mono | Soft | Too soft |
| Azeret Mono | Wide, geometric | Option for readouts |
| Space Mono | Retro, quirky | Too retro |
| Iosevka (installed) | Narrow | Not for chrome. Fine in the terminal |

## D. Dot and pixel (readouts)

| Font | Character | Use |
|---|---|---|
| **Doto** | Dot matrix, like `E-50` in the reference | **Pick.** Meter values, OSD |
| Bitcount Grid Single | Variable pixel font, crisp | Alternative for PHOSPHOR, reads better at small sizes |
| Silkscreen | Classic pixel | Too game-like |
| Sixtyfour | CRT-style with scanline axis | Fun for PHOSPHOR boot or lock screens only |

## Final stack

| Role | Font | Install |
|---|---|---|
| Labels, terminal | Geist Mono | `ttf-geist-mono` (AUR) or Google Fonts |
| Titles, numerals | Geist | Already installed |
| Readouts | Doto | Already installed |
| Wordmark (optional) | Michroma | Google Fonts |
| PHOSPHOR alt labels (optional) | Martian Mono | Google Fonts |

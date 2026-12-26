# Performance budget

All values come from one computer with a Ryzen 5 5600H and two screens, on
Hyprland 0.57, Quickshell 0.3.2, Qt 6.12. CPU is a share of one core, read from
`/proc/<pid>/stat` over 30 s at 100 ticks per second.

| Metric | Budget | GPU renderer | Software renderer (default) |
|---|---|---|---|
| CPU, windows cover the desktop | under 1% | 0.85% | 0.43% |
| CPU, desktop widgets visible | under 1% | 1.0% | 0.80% |
| RSS | under 200 MB | 329 MB | 174 MB |
| Private (anonymous) memory | under 100 MB | 186 MB | 71 MB |

### Checks on 2026-12-25

After the M7 features (battery panel, motion, history, log, quiet, tour), CPU was
0.50 % on the desktop and RSS was 195 MB. Private memory was 104 MB, 4 MB over
budget. An A/B test on one nested screen showed that M7 adds about 5 MB (70 to
76 MB before, 75 to 82 MB after). The rest came from the second screen and from
growth since the start.

Later that day, private memory had grown to about 160 MB. These RSS values come
from the nested test session, with one screen and a fresh start:

| Change | RSS |
|---|---|
| Bare Quickshell bar, no DATUM code | 105 MB |
| DATUM, all of it | 198 MB |
| Without the desktop layer | 144 MB |
| Desktop without the grid Canvas | 161 MB |

The full-screen grid Canvas held about 38 MB of image memory on the software
renderer. The grid now uses plain rectangles, and a desktop tile exists only
while it shows. Use Canvas for small drawings (pixel icons, hatching). Never use
it full screen.

### Checks on 2026-12-26

With music playing, the desktop tile kept drawing behind tiled windows, because
a see-through window can show it. The shell used 6 to 7.4 % CPU on two screens.
A tiled window now stops the record and the bars, and the shell used 1.6 %.

One nested screen, fresh start, no music:

| Moment | Private memory |
|---|---|
| 18 s after the start | 79 MB |
| 78 s | 102 MB |
| After 180 panel opens | 108 MB |
| After 40 launcher opens and 45 s of rest | 105 MB |

Opening panels does not leak. Idle CPU was 1.18 % over 60 s with the desktop
visible. Both values are a little over budget. On two screens, after several hot
reloads, private memory was 142 MB after 15 minutes.

## Why the software renderer

A bare Quickshell bar on the GPU path uses 205 MB RSS, because Qt loads Mesa and
LLVM. DATUM redraws rarely and in small regions (a clock digit, a fader, the
barcode). For that, Qt Quick's software renderer needs less memory and no more
CPU. `hypr/run-shell.sh` sets `QT_QUICK_BACKEND=software`. To go back, set
`DATUM_RENDERER=gpu` in the Hyprland environment.

The first budget was 150 MB RSS, and it counted shared libraries. About 100 MB
of RSS is Qt and system libraries that other Qt apps share. The budget now
counts private memory.

## What keeps idle CPU low

- Stats (CPU, memory, temperature) poll every 2 s, and only while the desktop
  is visible on the primary screen.
- The media tile has one clock with 12 ticks a second. It runs only while a
  shown player plays and no tiled window covers the desktop. The barcode and the record move
  on the same tick, so each tick is one redraw.
- The desktop pauses behind the lock screen.
- Network state comes from `nmcli monitor` events. Wi-Fi signal polls every
  5 s only while the network panel is open.
- Hyprland events report private windows. DATUM does not poll `hyprctl` for them.
- The clock ticks once per minute.

### Media tile, before and after 2026-12-25

Before this date the record redrew on every screen frame, and the bars redrew at
20 Hz even when paused. The desktop also kept running behind the lock screen.
These are 12 s samples of the shell in the nested test session, with a silent
track:

| State | Before | After |
|---|---|---|
| Playing | 5.3% | 3.6% and 4.2% (two runs) |
| Paused | 1.1% | 0.5% and 0.9% (two runs) |
| Playing, screen locked | 4.9% | 0.3% |

The PipeWire level monitor is the largest part of what is left. A test tile with
no record and no bars used 2.8%. The same tile without the monitor used 0.9%.

## How to measure

```sh
pid=$(pgrep -f "^qs -c datum$")
t() { awk '{print $14+$15}' /proc/$pid/stat; }
a=$(t); sleep 30; b=$(t); echo "scale=2; ($b - $a) / 30" | bc   # percent of one core
grep -E "VmRSS|RssAnon" /proc/$pid/status
```

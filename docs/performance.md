# Performance budget

Measured on the MSI Bravo 15 (Ryzen 5 5600H), two screens, Hyprland 0.57,
Quickshell 0.3.2, Qt 6.12. CPU is from `/proc/<pid>/stat` over 30 s at 100
ticks per second.

| Metric | Budget | GPU renderer | Software renderer (default) |
|---|---|---|---|
| CPU, windows cover the desktop | under 1% | 0.85% | 0.43% |
| CPU, desktop widgets visible | under 1% | 1.0% | 0.80% |
| RSS | under 200 MB | 329 MB | 174 MB |
| Private (anonymous) memory | under 100 MB | 186 MB | 71 MB |

Re-check on 2026-12-25, after the M7 features (battery panel, motion,
history, log, quiet, tour): CPU 0.50 % on the desktop, RSS 195 MB, private
memory 104 MB, so private memory is now 4 MB over budget. In an A/B on one
nested screen the M7 work adds about 5 MB (70 to 76 MB before, 75 to 82 MB
after); the rest is the second screen and growth since start.

Re-check on 2026-12-25, later: private memory had grown to about 160 MB.
Bisecting in the nested rig (one screen, fresh start, RSS):

| Change | RSS |
|---|---|
| Bare Quickshell bar, no DATUM code | 105 MB |
| DATUM, all of it | 198 MB |
| Without the desktop layer | 144 MB |
| Desktop without the grid Canvas | 161 MB |

The full-screen grid Canvas held about 38 MB of image memory on the software
renderer. The grid is now plain rectangles, and desktop tiles are created
only while they are shown. Canvas is fine for small drawings (pixel icons,
hatching); never use it full screen.

## Why the software renderer

A bare Quickshell bar on the GPU path already uses 205 MB RSS, because Qt
loads Mesa and LLVM. DATUM redraws rarely and in small regions (a clock digit,
a fader, the barcode), so Qt Quick's software renderer is cheaper in memory
and not worse in CPU. `hypr/run-shell.sh` sets `QT_QUICK_BACKEND=software`.
Set `DATUM_RENDERER=gpu` in the Hyprland environment to go back.

The original budget of 150 MB RSS counted shared libraries. About 100 MB of
RSS is Qt and system libraries mapped from disk and shared with other Qt apps,
so the budget now tracks private memory.

## What keeps idle CPU low

- Stats (CPU, memory, temperature) poll every 2 s, and only while the desktop
  is visible on the primary screen.
- The media tile has one clock: 12 ticks a second, only while a shown player is
  playing and the desktop is visible. The barcode and the record move on that
  tick, so each tick is one redraw. Before 2026-12-25 the record redrew on
  every screen frame and the bars at 20 Hz, even when paused. On the real
  desktop with music playing, the shell went from 7.8% to 3.8% CPU of one core.
  About half of the rest is reading the PipeWire level.
- Network state comes from `nmcli monitor` events. Wi-Fi signal polls every
  5 s only while the network panel is open.
- Private windows are tracked from Hyprland events, not by polling `hyprctl`.
- The clock ticks once per minute.

## How to measure

```sh
pid=$(pgrep -f "^qs -c datum$")
t() { awk '{print $14+$15}' /proc/$pid/stat; }
a=$(t); sleep 30; b=$(t); echo "scale=2; ($b - $a) / 30" | bc   # percent of one core
grep -E "VmRSS|RssAnon" /proc/$pid/status
```

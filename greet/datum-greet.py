#!/usr/bin/python3
"""DATUM's login screen for greetd.

Plays on the TTY until a key is pressed, then execs the real greeter
(everything after "--" on the command line, tuigreet by default).

  datum-greet -- tuigreet --time ...     normal use from greetd
  datum-greet --frame 120 40 3.5         print one plain-text frame (for testing)

The screen is DATUM's own picture in text: dot paper, the mark, the clock in
dots, the date, and the real sun or moon over the hills at the bottom. It is
the same place the desktop shows, at the same time of day.
"""
import math
import os
import random
import re
import select
import shutil
import signal
import socket
import sys
import termios
import time
import tty

FPS = 15
INTRO = 1.2                  # seconds for the screen to settle in

# 16-colour SGR codes of the console: DATUM dark, in text.
DIM, BLUE, CYAN, SNOW, WHITE = 90, 34, 36, 37, 97
BLOCK = "\u2588"
DOT = "."

# The mark (shell/drawings/art.js): a four-point waypoint sparkle, 12 x 12.
MARK = [
    ".....##.....",
    ".....##.....",
    "....####....",
    "...#.##.#...",
    "..#..##..#..",
    "####.##.####",
    "####.##.####",
    "..#..##..#..",
    "...#.##.#...",
    "....####....",
    ".....##.....",
    ".....##.....",
]

# Dot-matrix digits, 3 x 5, doubled when drawn.
FONT = {
    "0": ["###", "# #", "# #", "# #", "###"],
    "1": [" # ", "## ", " # ", " # ", "###"],
    "2": ["###", "  #", "###", "#  ", "###"],
    "3": ["###", "  #", " ##", "  #", "###"],
    "4": ["# #", "# #", "###", "  #", "  #"],
    "5": ["###", "#  ", "###", "  #", "###"],
    "6": ["###", "#  ", "###", "# #", "###"],
    "7": ["###", "  #", "  #", "  #", "  #"],
    "8": ["###", "# #", "###", "# #", "###"],
    "9": ["###", "# #", "###", "  #", "###"],
    ":": [" ", "#", " ", "#", " "],
}


def ease_out(x):
    x = min(max(x, 0.0), 1.0)
    return 1 - (1 - x) ** 3


# ---- the sun, same simple NOAA formula as shell/services/sun-core.js --------

def parse_zone():
    """The reference city of the system time zone: (lat, lon)."""
    try:
        zone = os.path.realpath("/etc/localtime").split("zoneinfo/")[-1]
    except OSError:
        return None
    try:
        with open("/usr/share/zoneinfo/zone1970.tab") as f:
            for line in f:
                p = line.split()
                if len(p) < 3 or p[2] != zone:
                    continue
                m = re.match(r"^([+-]\d{2})(\d{2})(\d{2})?([+-]\d{3})(\d{2})(\d{2})?$", p[1])
                if not m:
                    return None

                def dms(d, mi, s):
                    sign = -1 if d.startswith("-") else 1
                    return sign * (abs(int(d)) + int(mi) / 60 + int(s or 0) / 3600)

                return dms(m[1], m[2], m[3]), dms(m[4], m[5], m[6])
    except OSError:
        pass
    return None


def solar(now):
    start = time.mktime((now.tm_year, 1, 1, 0, 0, 0, 0, 0, -1))
    n = int((time.mktime(now) - start) / 86400)
    g = 2 * math.pi / 365 * (n - 1 + 0.5)
    eqt = 229.18 * (0.000075 + 0.001868 * math.cos(g) - 0.032077 * math.sin(g)
                    - 0.014615 * math.cos(2 * g) - 0.040849 * math.sin(2 * g))
    decl = (0.006918 - 0.399912 * math.cos(g) + 0.070257 * math.sin(g)
            - 0.006758 * math.cos(2 * g) + 0.000907 * math.sin(2 * g)
            - 0.002697 * math.cos(3 * g) + 0.00148 * math.sin(3 * g))
    return decl, eqt


def day_span(now, lat, lon):
    """(rise, set) in minutes after local midnight, or None in polar time."""
    decl, eqt = solar(now)
    rad = math.pi / 180
    cos_h = (math.cos(90.833 * rad) / (math.cos(lat * rad) * math.cos(decl))
             - math.tan(lat * rad) * math.tan(decl))
    if cos_h < -1 or cos_h > 1:
        return None
    ha = math.degrees(math.acos(cos_h))
    rise = (720 - 4 * (lon - ha) - eqt - time.localtime().tm_gmtoff / 60) % 1440
    set_ = (720 - 4 * (lon + ha) - eqt - time.localtime().tm_gmtoff / 60) % 1440
    return rise, set_


def moon_phase(now):
    d = (time.time() - 947182440000 / 1000) / 86400 / 29.530588
    return d - math.floor(d)


# ---- the picture -------------------------------------------------------------

class Screen:
    def __init__(self, cols, rows):
        self.cols, self.rows = cols, rows
        self.zone = parse_zone()
        rng = random.Random(socket.gethostname())
        self.stars = [
            (rng.randrange(cols), rng.randrange(max(1, rows - 8)), rng.uniform(0.4, 1.2), rng.uniform(0, math.tau))
            for _ in range(cols * rows // 260)
        ]
        # Hills: three slow sines, new on another machine.
        self.seed = rng.uniform(0, math.tau)

    def put(self, grid, x, y, ch, c):
        if 0 <= y < len(grid) and 0 <= x < self.cols:
            grid[y][x] = (ch, c)

    def centre(self, grid, y, text, c):
        x = (self.cols - len(text)) // 2
        for i, ch in enumerate(text):
            if ch != " ":
                self.put(grid, x + i, y, ch, c)

    def mark(self, grid, top):
        x0 = (self.cols - len(MARK[0]) * 2) // 2
        for j, line in enumerate(MARK):
            for i, ch in enumerate(line):
                if ch == "#":
                    for k in (0, 1):
                        self.put(grid, x0 + i * 2 + k, top + j, BLOCK, SNOW)
        return len(MARK)

    def clock(self, grid, top, text, scale=2):
        glyphs = [FONT[c] for c in text]
        cell_w = 3 * scale
        width = sum(cell_w for _ in glyphs) + 2 * (len(glyphs) - 1)
        x = (self.cols - width) // 2
        colour = WHITE
        for g in glyphs:
            for gy, line in enumerate(g):
                for gx, ch in enumerate(line):
                    if ch == "#":
                        for dy in range(scale):
                            for dx in range(scale):
                                self.put(grid, x + gx * scale + dx, top + gy * scale + dy, BLOCK, colour)
            x += cell_w + 2
        return 5 * scale

    def land(self, grid, now, height):
        """Hills, a horizon of dots, and the sun or the moon over it."""
        hz = self.rows - height
        if hz < 4:
            return
        span = day_span(now, *self.zone) if self.zone else None
        minutes = now.tm_hour * 60 + now.tm_min
        day = span is not None and span[0] <= minutes < span[1]
        # The day's arc: 0 at sunrise, 1 at sunset.
        if span is None:
            arc = (minutes / 1440)
        else:
            arc = ((minutes - span[0]) % 1440) / max(1, ((span[1] - span[0]) % 1440))
        body_x = int(self.cols * 0.1 + self.cols * 0.8 * arc)
        r = max(2, min(4, height // 3))
        arc_y = hz - r - int(math.sin(math.pi * arc) * max(2, height * 0.55))
        for dy in range(-r, r + 1):
            for dx in range(-2 * r, 2 * r + 1):
                if (dx / 2) ** 2 + dy ** 2 <= r * r:
                    if day:
                        self.put(grid, body_x + dx, arc_y + dy, BLOCK, WHITE)
                    else:
                        # Moon: the dark side stays out, like the desktop.
                        edge = math.cos(2 * math.pi * moon_phase(now)) * math.sqrt(max(0, r * r - dy * dy))
                        lit = (dx / 2) > edge if moon_phase(now) < 0.5 else (dx / 2) < -edge
                        if lit:
                            self.put(grid, body_x + dx, arc_y + dy, BLOCK, SNOW)
        # Hills: a ridge of dots, and a faint dotted body under it.
        for x in range(self.cols):
            t = x / self.cols
            h = (math.sin(t * 3.2 + self.seed) * 0.55
                 + math.sin(t * 8.0 + self.seed * 2) * 0.3
                 + math.sin(t * 15.0 + self.seed * 3) * 0.15)
            ridge = hz + int((h + 0.9) * height * 0.45)
            ridge = max(hz, min(self.rows - 1, ridge))
            self.put(grid, x, ridge, DOT, SNOW)
            for y in range(ridge + 2, self.rows, 2):
                self.put(grid, x, y, DOT, DIM)

    def frame(self, t, now=None):
        now = now or time.localtime()
        cols, rows = self.cols, self.rows
        grid = [[(" ", DIM)] * cols for _ in range(rows)]
        settle = ease_out(t / INTRO)
        horizon = max(4, rows - max(6, rows // 5))

        hint_alpha = ease_out((t - 0.9) / 0.6)
        big = cols >= 72 and rows >= 26
        block = (len(MARK) + 2 if big else 0) + 10 + 2 + 1 + 2 + 1
        top = max(1, (horizon - block) // 2)

        # Quiet stars above the land, kept clear of the mark, clock and date.
        for sx, sy, speed, phase in self.stars:
            if sy >= horizon - 1 or (top - 1 <= sy <= top + block and abs(sx - cols // 2) < 34):
                continue
            b = 0.5 + 0.5 * math.sin(t * speed + phase)
            b *= settle
            if b > 0.8:
                self.put(grid, sx, sy, "+", SNOW)
            elif b > 0.35:
                self.put(grid, sx, sy, DOT, DIM)

        if big:
            top += self.mark(grid, top) + 2
        self.clock(grid, top, time.strftime("%H:%M", now))
        top += 10 + 2
        self.centre(grid, top, time.strftime("%A, %d %B", now).lower(), SNOW)
        if hint_alpha > 0.05:
            pulse = 0.5 + 0.5 * math.sin(t * 2.1)
            colour = BLUE if hint_alpha < 0.5 else (CYAN if pulse < 0.5 else SNOW)
            self.centre(grid, top + 2, "press any key", colour)
        self.land(grid, now, max(6, rows // 5))
        return grid


def encode(grid):
    out = ["\x1b[H\x1b[40m"]
    last = None
    for y, row in enumerate(grid):
        if y:
            out.append("\r\n")
        for ch, colour in row:
            if ch != " " and colour != last:
                out.append(f"\x1b[{colour}m")
                last = colour
            out.append(ch)
    return "".join(out).encode()


def frame_text(grid):
    return "\n".join("".join(ch for ch, _ in row).rstrip() for row in grid)


def play():
    fd = sys.stdin.fileno()
    out = sys.stdout.fileno()
    saved = termios.tcgetattr(fd)
    signal.signal(signal.SIGTERM, lambda *_: sys.exit(0))
    os.write(out, b"\x1b[?25l\x1b[40m\x1b[2J")
    tty.setcbreak(fd)
    try:
        start = time.monotonic()
        screen = None
        while True:
            cols, rows = shutil.get_terminal_size((80, 25))
            if screen is None or (screen.cols, screen.rows) != (cols, rows):
                screen = Screen(cols, rows)
                os.write(out, b"\x1b[2J")
            t = time.monotonic() - start
            os.write(out, encode(screen.frame(t)))
            ready, _, _ = select.select([fd], [], [], 1 / FPS)
            if ready:
                os.read(fd, 32)
                break
    finally:
        termios.tcsetattr(fd, termios.TCSADRAIN, saved)
        os.write(out, b"\x1b[?25h\x1b[0m\x1b[2J")


def main(argv):
    if "--frame" in argv:
        i = argv.index("--frame")
        cols = int(argv[i + 1]) if len(argv) > i + 1 else 100
        rows = int(argv[i + 2]) if len(argv) > i + 2 else 35
        t = float(argv[i + 3]) if len(argv) > i + 3 else 3.0
        print(frame_text(Screen(cols, rows).frame(t)))
        return 0
    if "--" in argv:
        cmd = argv[argv.index("--") + 1:]
    else:
        cmd = argv[1:] or ["tuigreet"]
    play()
    if cmd:
        os.execvp(cmd[0], cmd)
    return 0


if __name__ == "__main__":
    sys.exit(main(sys.argv))

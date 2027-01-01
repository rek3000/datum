#!/usr/bin/env python3
"""Rebuild the interface sounds in shell/sounds (mono, 48 kHz, 16 bit).

One small wooden bar, struck with a soft mallet. A bar like that has a low
tone, a short overtone two octaves up, and no sharp attack. All three sounds
are this bar, so they belong together and stay quiet behind other sound.
"""
import math, pathlib, struct, wave

RATE = 48000
OUT = pathlib.Path(__file__).resolve().parent.parent / "shell/sounds"


def bar(pitch, start, level, ring):
    """A strike: pitch in Hz, start and ring (time to fade to 1/3) in s."""
    def at(t):
        t -= start
        if t < 0:
            return 0
        rise = 1 - math.exp(-t / 0.0025)
        tone = math.sin(2 * math.pi * pitch * t) * math.exp(-t / ring)
        over = 0.16 * math.sin(2 * math.pi * pitch * 3.93 * t) * math.exp(-t / (ring * 0.22))
        return level * rise * (tone + over)
    return at


def save(name, length, *strikes):
    n = int(RATE * length)
    fade = int(RATE * 0.02)
    dry = [sum(s(i / RATE) for s in strikes) for i in range(n)]
    # A little room: three quiet echoes, close together.
    wet = [dry[i] + sum(g * dry[i - d] for d, g in ((1103, 0.16), (1759, 0.1), (2683, 0.06)) if i >= d) for i in range(n)]
    data = [int(32767 * max(-1, min(1, v * min(1, (n - i) / fade)))) for i, v in enumerate(wet)]
    with wave.open(str(OUT / f"{name}.wav"), "wb") as f:
        f.setnchannels(1); f.setsampwidth(2); f.setframerate(RATE)
        f.writeframes(struct.pack(f"<{n}h", *data))


save("tick", 0.16, bar(392.0, 0, 0.13, 0.022))
save("confirm", 0.55, bar(392.0, 0, 0.17, 0.07), bar(587.3, 0.1, 0.17, 0.11))
save("error", 0.6, bar(293.7, 0, 0.24, 0.08), bar(233.1, 0.14, 0.24, 0.12))

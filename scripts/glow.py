#!/usr/bin/env python3
"""Draw the glow images in shell/primitives/glow from the dark palette.

The shell draws without the GPU, so a real blur is not available. These small
images stand in for it. Run after a change of the dark palette or of Doto:
  uv run --no-project --with pillow python scripts/glow.py
"""
import json
import pathlib

from PIL import Image, ImageDraw, ImageFilter, ImageFont

root = pathlib.Path(__file__).resolve().parent.parent
out = root / "shell/primitives/glow"
out.mkdir(exist_ok=True)
palette = json.loads((root / "shell/theme/palettes/dark.json").read_text())


def save(mask, color, strength, name):
    rgb = tuple(int(color[i:i + 2], 16) for i in (1, 3, 5))
    im = Image.new("RGBA", mask.size, rgb + (0,))
    im.putalpha(mask.point(lambda a: round(a * strength)))
    im.save(out / f"{name}.png", optimize=True)


# A lit bar: 20 px of glow around a middle that stretches (Glow.qml).
for name in ("ink", "compute", "store", "link", "signal"):
    m = Image.new("L", (56, 56))
    ImageDraw.Draw(m).rectangle((20, 20, 35, 35), fill=255)
    save(m.filter(ImageFilter.GaussianBlur(5)), palette[name], 0.55, name)

# The dot digits: one character with 0.3 em of glow around it (Digits.qml).
EM = 80
pad = round(EM * 0.3)
font = ImageFont.truetype(str(root / "fonts/Doto.ttf"), EM)
font.set_variation_by_axes([0, 900] if font.get_variation_axes()[0]["name"] != b"Weight" else [900, 0])
up, down = font.getmetrics()
for c in "0123456789:":
    w = round(font.getlength(c))
    m = Image.new("L", (w + 2 * pad, up + down + 2 * pad))
    ImageDraw.Draw(m).text((pad, pad), c, font=font, fill=255)
    save(m.filter(ImageFilter.GaussianBlur(7)), palette["ink"], 0.6, "dot" + ("colon" if c == ":" else c))

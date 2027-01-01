#!/usr/bin/env python3
"""Write qt-*.colors and the Ghostty themes from shell/theme/palettes.

Run it after a palette change: python3 apps/generate.py
The output is in the repo, so computers with DATUM do not need Python.
"""
import json
import pathlib

here = pathlib.Path(__file__).resolve().parent
palettes = here.parent / "shell/theme/palettes"

# Terminal colors 1-6 and 9-14, readable on each paper. The other ones come
# from the palette.
ANSI = {
    "light": ["#AE220E", "#0A6239", "#6F4800", "#2347C4", "#6730C0", "#085A69",
              "#951B0A", "#08522F", "#5C3B00", "#1C3AA3", "#54269E", "#064A57"],
    "dark": ["#FF6A4D", "#4FE39A", "#E6B655", "#7FA0FF", "#BE95FF", "#5CC4D6",
             "#FF8F78", "#7ADFA8", "#EBC67E", "#A0B4FF", "#CBADFF", "#8AD7E4"],
}

# The signal red is for marks. As small text on light paper it is too faint.
NEGATIVE = {"light": ANSI["light"][0], "dark": ANSI["dark"][0]}


def rgb(h):
    return tuple(int(h[i:i + 2], 16) for i in (1, 3, 5))


def mix(top, under, alpha):
    return tuple(round(a * alpha + b * (1 - alpha)) for a, b in zip(top, under))


def csv(c):
    return ",".join(map(str, c))


def hexa(c):
    return "#%02X%02X%02X" % c


for mode in ("light", "dark"):
    p = json.loads((palettes / f"{mode}.json").read_text())
    # Windows stand on the surface layer, a step over the screen.
    p["paper"] = p["surface"]
    paper, raised, ink = rgb(p["paper"]), rgb(p["paperRaised"]), rgb(p["ink"])
    muted = mix(ink, paper, p["inkMutedAlpha"])

    def group(name, bg, alt, fg=ink, soft=muted, plain=False):
        """One color group. plain: text roles stay readable on the ink fill."""
        role = (lambda key: fg) if plain else (lambda key: rgb(p[key]))
        rows = {
            "BackgroundAlternate": alt, "BackgroundNormal": bg,
            "DecorationFocus": ink, "DecorationHover": muted,
            "ForegroundActive": role("compute"), "ForegroundInactive": soft,
            "ForegroundLink": role("compute"), "ForegroundNegative": fg if plain else rgb(NEGATIVE[mode]),
            "ForegroundNeutral": fg if plain else rgb(ANSI[mode][2]), "ForegroundNormal": fg,
            "ForegroundPositive": role("store"), "ForegroundVisited": role("link"),
        }
        return f"[Colors:{name}][$i]\n" + "".join(f"{k}={csv(v)}\n" for k, v in rows.items())

    parts = [
        f"# DATUM {mode}, for Qt and KDE apps. Written by apps/generate.py.\n",
        group("Window", paper, raised),
        group("View", raised, paper),
        group("Button", raised, paper),
        group("Header", paper, raised),
        group("Tooltip", raised, paper),
        group("Complementary", paper, raised),
        group("Selection", ink, mix(ink, paper, 0.85), paper, mix(paper, ink, 0.7), plain=True),
        "[ColorEffects:Inactive][$i]\n" + "".join(f"{k}={v}\n" for k, v in {
            # A selection without focus gets a soft fill. KDE apps write its text in
            # the normal ink, which cannot be read on the full ink fill.
            "Enable": "true", "ChangeSelectionColor": "true",
            "ColorEffect": 0, "ContrastEffect": 0, "IntensityEffect": 0}.items()),
        "[WM][$i]\n" + "".join(f"{k}={csv(v)}\n" for k, v in {
            "activeBackground": paper, "activeBlend": ink, "activeForeground": ink,
            "inactiveBackground": paper, "inactiveBlend": muted, "inactiveForeground": muted}.items()),
    ]
    (here / f"qt-{mode}.colors").write_text("\n".join(parts))

    a = ANSI[mode]
    ansi0, ansi8 = (ink, muted) if mode == "light" else (mix(ink, paper, 0.14), muted)
    ansi7, ansi15 = (mix(ink, paper, 0.61), ink) if mode == "light" else (mix(ink, paper, 0.8), ink)
    table = [hexa(ansi0), *a[:6], hexa(ansi7), hexa(ansi8), *a[6:], hexa(ansi15)]
    (here / "ghostty" / f"datum-{mode}").write_text(
        "".join(f"palette = {i}={c}\n" for i, c in enumerate(table))
        + f"background = {p['paper']}\nforeground = {p['ink']}\n"
        + f"cursor-color = {p['ink']}\ncursor-text = {p['paper']}\n"
        + f"selection-background = {p['ink']}\nselection-foreground = {p['paper']}\n")

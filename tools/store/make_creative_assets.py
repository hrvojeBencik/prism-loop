#!/usr/bin/env python3
"""Renders the App Store creative assets shown on iOS 27 and later.

  store/appstore/header-3840x1646.png          Product page header, 21:9. Mood art, no text: the
                                               back and share buttons sit over its top edge.
  store/appstore/search-results-3840x2560.png  Search results card, 3:2. Headline plus the real
                                               game screen, since search shows it about 365 pt wide.

Key art stays inside Apple's template safe areas (header x 1097-2743, y 493-1154; search
x 836-3004, y 765-1795); the rest only bleeds. No alpha, as Apple requires.
Usage: python3 tools/store/make_creative_assets.py <captures dir>   (captures from capture.sh)
"""
import math
import os
import sys
from PIL import Image, ImageDraw, ImageFilter, ImageFont

from compose_screens import BLACK, BOLD, BRAND, WHITE, phone
from make_icon import BELT, BLUE, GREEN, RED, YELLOW, art

ROOT = os.path.abspath(os.path.join(os.path.dirname(__file__), "..", ".."))
OUT = os.path.join(ROOT, "store", "appstore")
HEADER_SAFE = (1097, 493, 2743, 1154)
SEARCH_SAFE = (836, 765, 3004, 1795)


def shape(draw, kind, cx, cy, r, color):
    """The game's colour-blind shapes: red circle, yellow triangle, green square, blue hexagon."""
    if kind == "circle":
        draw.ellipse([cx - r, cy - r, cx + r, cy + r], fill=color)
    elif kind == "square":
        s = r * 0.88
        draw.rectangle([cx - s, cy - s, cx + s, cy + s], fill=color)
    else:
        n, turn = (3, -90) if kind == "triangle" else (6, 0)
        rr = r * (1.2 if n == 3 else 1.05)
        pts = [(cx + rr * math.cos(math.radians(turn + i * 360 / n)), cy + rr * math.sin(math.radians(turn + i * 360 / n)) + (rr * 0.2 if n == 3 else 0)) for i in range(n)]
        draw.polygon(pts, fill=color)


BALLS = [("circle", RED), ("triangle", YELLOW), ("hexagon", BLUE), ("square", GREEN)]


def header():
    w, h = 3840, 1646
    canvas = Image.new("RGBA", (w, h), BRAND + (255,))
    cx, cy = (HEADER_SAFE[0] + HEADER_SAFE[2]) / 2, (HEADER_SAFE[1] + HEADER_SAFE[3]) / 2
    # A dark belt crosses the whole width and loops through the prism in the middle.
    band = int(h * 0.20)
    layer = Image.new("RGBA", (w, h), (0, 0, 0, 0))
    d = ImageDraw.Draw(layer)
    d.rectangle([-10, cy - band / 2, w + 10, cy + band / 2], fill=BELT + (255,))
    for x in range(40, w, 150):
        d.rectangle([x, cy - 4, x + 60, cy + 4], fill=(60, 60, 68, 255))
    shadow = Image.new("RGBA", (w, h), (0, 0, 0, 0))
    ImageDraw.Draw(shadow).rectangle([0, cy - band / 2 + 30, w, cy + band / 2 + 30], fill=(25, 8, 70, 140))
    canvas = Image.alpha_composite(canvas, shadow.filter(ImageFilter.GaussianBlur(40)))
    canvas = Image.alpha_composite(canvas, layer)
    # Balls ride the belt towards the prism, glowing like in game.
    balls = Image.new("RGBA", (w, h), (0, 0, 0, 0))
    bd = ImageDraw.Draw(balls)
    r = band * 0.27
    xs = [180, 520, 860, 1240, 2600, 2960, 3300, 3660]
    for i, x in enumerate(xs):
        kind, color = BALLS[i % 4]
        shape(bd, kind, x, cy, r, color + (255,))
    glow = balls.filter(ImageFilter.GaussianBlur(45))
    canvas = Image.alpha_composite(canvas, glow)
    canvas = Image.alpha_composite(canvas, balls)
    # The prism: a dark disc with the four-colour ring, filling the safe area's height.
    size = int((HEADER_SAFE[3] - HEADER_SAFE[1]) * 1.0)
    disc = Image.new("RGBA", (w, h), (0, 0, 0, 0))
    ImageDraw.Draw(disc).ellipse([cx - size * 0.42, cy - size * 0.42, cx + size * 0.42, cy + size * 0.42], fill=(11, 11, 13, 255))
    canvas = Image.alpha_composite(canvas, disc)
    ring = art(int(size * 1.15), belt=False)
    canvas.alpha_composite(ring, (int(cx - ring.width / 2), int(cy - ring.height / 2)))
    return canvas.convert("RGB")


def search(capture):
    w, h = 3840, 2560
    canvas = Image.new("RGBA", (w, h), BRAND + (255,))
    draw = ImageDraw.Draw(canvas)
    x0, y0, x1, y1 = SEARCH_SAFE
    # Headline in the left part of the safe area, centred on it vertically.
    verb = ImageFont.truetype(BLACK, 330)
    desc = ImageFont.truetype(BLACK, 150)
    y = (y0 + y1) / 2 - 360
    draw.text((x0, y), "SORT", font=verb, fill=WHITE, anchor="lt")
    y += 380
    for line in ["THE LIGHT", "WITH ONE TAP"]:
        draw.text((x0 + 10, y), line, font=desc, fill=WHITE, anchor="lt")
        y += 185
    # The game screen in a phone on the right, bleeding off the bottom edge. Sized and placed so
    # the prism (capture y 1700) and nearly all of the belt above it fall inside the safe area.
    device = phone(capture, 1000, True)
    scale = (device.width - 2 * int(device.width * 0.028)) / capture.width
    px, py = x1 - device.width, int(y0 - 420 * scale) - 110
    shadow = Image.new("RGBA", (w, h), (0, 0, 0, 0))
    ImageDraw.Draw(shadow).rounded_rectangle([px + 10, py + 40, px + device.width - 10, py + device.height + 40],
        radius=int(device.width * 0.13), fill=(20, 6, 60, 160))
    canvas = Image.alpha_composite(canvas, shadow.filter(ImageFilter.GaussianBlur(90)))
    canvas.alpha_composite(device, (px, py))
    return canvas.convert("RGB")


def main():
    captures = sys.argv[1]
    os.makedirs(OUT, exist_ok=True)
    header().save(os.path.join(OUT, "header-3840x1646.png"))
    capture = Image.open(os.path.join(captures, "play30.png")).convert("RGB")
    search(capture).save(os.path.join(OUT, "search-results-3840x2560.png"))
    print("creative assets written")


if __name__ == "__main__":
    main()

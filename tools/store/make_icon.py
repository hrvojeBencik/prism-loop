#!/usr/bin/env python3
"""Renders the Prism Loop icon: a four-colour prism ring with a ball, on matte black, with glow.

Outputs (store/ and the Godot project):
  store/icon-1024.png         App Store (no alpha) and the Godot project icon
  store/icon-512.png          Google Play (32-bit PNG)
  assets/icon/adaptive_fg.png Android adaptive foreground, 432 px, art inside the 66% safe zone
  assets/icon/adaptive_bg.png Android adaptive background, 432 px
  assets/icon/icon_192.png    Android legacy launcher icon
Usage: python3 tools/store/make_icon.py
"""
import os
from PIL import Image, ImageDraw, ImageFilter

ROOT = os.path.abspath(os.path.join(os.path.dirname(__file__), "..", ".."))
BG = (11, 11, 13)
BELT = (29, 29, 33)
RED, YELLOW, GREEN, BLUE = (255, 55, 95), (255, 214, 10), (48, 209, 88), (10, 132, 255)
SS = 4  # supersampling


def art(size, scale=1.0, belt=True):
    """The icon art on a transparent canvas of `size`; `scale` shrinks it for the adaptive safe zone."""
    s = size * SS
    layer = Image.new("RGBA", (s, s), (0, 0, 0, 0))
    glow = Image.new("RGBA", (s, s), (0, 0, 0, 0))
    d = ImageDraw.Draw(layer)
    g = ImageDraw.Draw(glow)
    c = s / 2
    k = scale * s / 1024
    if belt:
        r = 380 * k
        d.rounded_rectangle([c - r, c - r, c + r, c + r], radius=150 * k, outline=BELT, width=int(64 * k))
    ring_r, ring_w = 250 * k, 92 * k
    box = [c - ring_r, c - ring_r, c + ring_r, c + ring_r]
    # Four exits, top-right red clockwise; small gaps between them.
    for start, color in [(-90, RED), (0, YELLOW), (90, GREEN), (180, BLUE)]:
        for canvas in (d, g):
            canvas.arc(box, start + 5, start + 85, fill=color, width=int(ring_w))
    # Balls ride the belt: red heading for the prism, yellow behind it.
    for bx, by, color in ([(c + 170 * k, c - 348 * k, RED), (c - 348 * k, c + 120 * k, YELLOW)] if belt else []):
        ball_r = 62 * k
        for canvas in (d, g):
            canvas.ellipse([bx - ball_r, by - ball_r, bx + ball_r, by + ball_r], fill=color)
    glow = glow.filter(ImageFilter.GaussianBlur(70 * k))
    out = Image.alpha_composite(glow, layer)
    return out.resize((size, size), Image.LANCZOS)


def flat(size):
    bg = Image.new("RGBA", (size, size), BG + (255,))
    return Image.alpha_composite(bg, art(size))


def main():
    store = os.path.join(ROOT, "store")
    icons = os.path.join(ROOT, "assets", "icon")
    os.makedirs(store, exist_ok=True)
    os.makedirs(icons, exist_ok=True)
    big = flat(1024)
    big.convert("RGB").save(os.path.join(store, "icon-1024.png"))
    big.convert("RGB").save(os.path.join(ROOT, "icon.png"))
    flat(512).save(os.path.join(store, "icon-512.png"))
    flat(192).save(os.path.join(icons, "icon_192.png"))
    # Adaptive: launchers mask to a circle or squircle inside 72/108 of the canvas; keep art in 66%.
    art(432, scale=1.0, belt=False).save(os.path.join(icons, "adaptive_fg.png"))
    Image.new("RGBA", (432, 432), BG + (255,)).save(os.path.join(icons, "adaptive_bg.png"))
    print("icons written")


if __name__ == "__main__":
    main()

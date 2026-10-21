#!/usr/bin/env python3
"""Renders the remove_ads product icon for Google Play: the app icon as a tile on the promo purple,
with a crossed-out "AD" badge. Shown small in the purchase sheet, so it carries no words beyond "AD".

Output: store/play/iap-remove-ads-512.png (512x512, no alpha)
Usage: python3 tools/store/make_iap_icon.py
"""
import os
from PIL import Image, ImageDraw, ImageFont

from make_icon import RED, flat

ROOT = os.path.abspath(os.path.join(os.path.dirname(__file__), "..", ".."))
PURPLE = (90, 46, 230)
INK = (11, 11, 13)
SIZE = 512
SS = 4


def badge(s):
    """A white disc with a bold "AD" struck through in red, on a transparent canvas of `s`."""
    layer = Image.new("RGBA", (s, s), (0, 0, 0, 0))
    d = ImageDraw.Draw(layer)
    d.ellipse([0, 0, s - 1, s - 1], fill=(255, 255, 255, 255))
    font = ImageFont.truetype(os.path.join(os.path.dirname(__file__), "fonts", "Inter-Black.ttf"), int(s * 0.42))
    d.text((s / 2, s / 2), "AD", font=font, fill=INK, anchor="mm")
    ring = int(s * 0.09)
    inset = ring / 2 + s * 0.06
    d.ellipse([inset, inset, s - inset, s - inset], outline=RED, width=ring)
    off = (s / 2 - inset) * 0.7071
    c = s / 2
    d.line([c - off, c + off, c + off, c - off], fill=RED, width=ring)
    return layer


def main():
    s = SIZE * SS
    canvas = Image.new("RGBA", (s, s), PURPLE + (255,))
    # The app icon as a rounded tile, up and left so the badge can overlap its lower right.
    t = int(s * 0.70)
    tile = flat(t)
    mask = Image.new("L", (t, t), 0)
    ImageDraw.Draw(mask).rounded_rectangle([0, 0, t - 1, t - 1], radius=int(t * 0.22), fill=255)
    tile.putalpha(mask)
    canvas.alpha_composite(tile, (int(s * 0.09), int(s * 0.09)))
    shadow = Image.new("RGBA", (s, s), (0, 0, 0, 0))
    b = int(s * 0.38)
    pos = (int(s * 0.54), int(s * 0.54))
    ImageDraw.Draw(shadow).ellipse([pos[0], pos[1] + s * 0.012, pos[0] + b, pos[1] + b + s * 0.012], fill=(30, 10, 90, 110))
    canvas.alpha_composite(shadow)
    canvas.alpha_composite(badge(b), pos)
    out = canvas.resize((SIZE, SIZE), Image.LANCZOS).convert("RGB")
    path = os.path.join(ROOT, "store", "play", "iap-remove-ads-512.png")
    out.save(path)
    print(path)


if __name__ == "__main__":
    main()

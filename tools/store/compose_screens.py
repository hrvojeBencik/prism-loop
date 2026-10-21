#!/usr/bin/env python3
"""Composes the store screenshots and the Google Play feature graphic from in-game captures.

Each screenshot: solid brand violet, an action-verb headline in Inter Black with a benefit line
under it, and the real game screen in a phone frame that bleeds off the bottom edge. Google Play
gets a neutral phone (punch-hole camera), the App Store an iPhone-style frame (Dynamic Island).

Usage: python3 tools/store/compose_screens.py <captures dir>
Captures come from tools/store/capture.sh (1080x2340 PNGs).
Writes store/play/*.png (1080x1920), store/appstore/*.png (1320x2868, 1290x2796 and 1206x2622) and
store/play/feature-graphic.png (1024x500).
"""
import os
import sys
from PIL import Image, ImageDraw, ImageFilter, ImageFont

ROOT = os.path.abspath(os.path.join(os.path.dirname(__file__), "..", ".."))
FONTS = os.path.join(ROOT, "tools", "store", "fonts")
BLACK = os.path.join(FONTS, "Inter-Black.ttf")
BOLD = os.path.join(FONTS, "Inter-Bold.ttf")
BRAND = (90, 46, 230)
WHITE = (255, 255, 255)
BODY = (16, 16, 19)
EDGE = (58, 58, 64)

# Order matters: the first three are what most store placements show.
SHOTS = [
    ("play12", "SORT", "THE LIGHT WITH ONE TAP"),
    ("play30", "MASTER", "BOMBS, CHAINS & MYSTERIES"),
    ("win8_50", "EARN", "3 STARS ON 60 LEVELS"),
    ("streak", "KEEP", "YOUR DAILY STREAK ALIVE"),
    ("map", "PLAY", "A NEW CHALLENGE DAILY"),
    ("play40", "UNLOCK", "GLOWING PRISM SKINS"),
]


def fit(text, path, max_w, start, minimum):
    size = start
    while size > minimum:
        font = ImageFont.truetype(path, size)
        if font.getbbox(text)[2] <= max_w:
            return font
        size -= 4
    return ImageFont.truetype(path, minimum)


def wrap(text, font, max_w):
    lines, line = [], ""
    for word in text.split():
        test = (line + " " + word).strip()
        if font.getbbox(test)[2] <= max_w or not line:
            line = test
        else:
            lines.append(line)
            line = word
    lines.append(line)
    return lines


def headline(draw, w, top, verb, desc):
    verb_font = fit(verb, BLACK, int(w * 0.78), int(w * 0.17), int(w * 0.08))
    desc_font = ImageFont.truetype(BOLD, int(w * 0.052))
    y = top
    box = verb_font.getbbox(verb)
    draw.text((w / 2, y - box[1]), verb, font=verb_font, fill=WHITE, anchor="mt")
    y += box[3] - box[1] + int(w * 0.03)
    for line in wrap(desc, desc_font, int(w * 0.82)):
        b = desc_font.getbbox(line)
        draw.text((w / 2, y - b[1]), line, font=desc_font, fill=WHITE, anchor="mt")
        y += int((b[3] - b[1]) * 1.35)
    return y


def phone(screen, width, ios):
    """The capture inside a phone body; returns an RGBA image `width` wide."""
    bezel = int(width * 0.028)
    radius = int(width * 0.13)
    inner_w = width - 2 * bezel
    shot = screen.resize((inner_w, round(screen.height * inner_w / screen.width)), Image.LANCZOS)
    height = shot.height + 2 * bezel
    body = Image.new("RGBA", (width, height), (0, 0, 0, 0))
    d = ImageDraw.Draw(body)
    d.rounded_rectangle([0, 0, width - 1, height - 1], radius=radius, fill=BODY, outline=EDGE, width=max(3, width // 260))
    mask = Image.new("L", shot.size, 0)
    ImageDraw.Draw(mask).rounded_rectangle([0, 0, shot.width - 1, shot.height - 1], radius=radius - bezel, fill=255)
    body.paste(shot, (bezel, bezel), mask)
    cx, cy = width / 2, bezel + inner_w * 0.045
    if ios:
        pill_w, pill_h = inner_w * 0.3, inner_w * 0.085
        d.rounded_rectangle([cx - pill_w / 2, cy - pill_h / 2, cx + pill_w / 2, cy + pill_h / 2], radius=pill_h / 2, fill=(0, 0, 0))
    else:
        r = inner_w * 0.022
        d.ellipse([cx - r, cy - r, cx + r, cy + r], fill=(0, 0, 0))
    return body


def screenshot(capture, verb, desc, size, ios):
    w, h = size
    canvas = Image.new("RGBA", (w, h), BRAND + (255,))
    draw = ImageDraw.Draw(canvas)
    headline(draw, w, int(h * 0.055), verb, desc)
    # Same phone size and position on every screenshot, so the set lines up when swiped.
    device = phone(capture, int(w * (0.82 if ios else 0.72)), ios)
    top = int(h * (0.165 if ios else 0.178))
    # A soft shadow lifts the phone off the background.
    shadow = Image.new("RGBA", (w, h), (0, 0, 0, 0))
    x = (w - device.width) // 2
    ImageDraw.Draw(shadow).rounded_rectangle([x + 10, top + 30, x + device.width - 10, top + device.height + 30],
        radius=int(device.width * 0.13), fill=(20, 6, 60, 150))
    canvas = Image.alpha_composite(canvas, shadow.filter(ImageFilter.GaussianBlur(w * 0.03)))
    canvas.alpha_composite(device, (x, top))
    return canvas.convert("RGB")


def feature_graphic(capture, icon_path):
    w, h = 1024, 500
    canvas = Image.new("RGBA", (w, h), BRAND + (255,))
    draw = ImageDraw.Draw(canvas)
    icon = Image.open(icon_path).convert("RGBA").resize((112, 112), Image.LANCZOS)
    mask = Image.new("L", icon.size, 0)
    ImageDraw.Draw(mask).rounded_rectangle([0, 0, 111, 111], radius=26, fill=255)
    canvas.paste(icon, (64, 70), mask)
    title = ImageFont.truetype(BLACK, 84)
    draw.text((60, 286), "Prism Loop", font=title, fill=WHITE, anchor="ls")
    tag = ImageFont.truetype(BOLD, 34)
    draw.text((64, 344), "Tap. Turn. Sort the light.", font=tag, fill=WHITE, anchor="ls")
    small = ImageFont.truetype(BOLD, 26)
    draw.text((64, 400), "60 levels · Daily challenge · Streaks", font=small, fill=(220, 210, 255), anchor="ls")
    device = phone(capture, 330, False)
    canvas.alpha_composite(device.crop((0, 0, device.width, min(device.height, 470))), (w - 330 - 70, 60))
    return canvas.convert("RGB")


def main():
    captures = sys.argv[1]
    play = os.path.join(ROOT, "store", "play")
    apple = os.path.join(ROOT, "store", "appstore")
    for d in (play, apple):
        os.makedirs(d, exist_ok=True)
    for i, (name, verb, desc) in enumerate(SHOTS, start=1):
        capture = Image.open(os.path.join(captures, name + ".png")).convert("RGB")
        slug = "%02d-%s" % (i, verb.lower())
        screenshot(capture, verb, desc, (1080, 1920), False).save(os.path.join(play, slug + ".png"))
        big = screenshot(capture, verb, desc, (1320, 2868), True)
        big.save(os.path.join(apple, slug + "-6.9in.png"))
        # 6.3" slot (1206x2622): same aspect as 6.9" within 0.1%, so a downscale of the 6.9" art.
        big.resize((1206, 2622), Image.LANCZOS).save(os.path.join(apple, slug + "-6.3in.png"))
        screenshot(capture, verb, desc, (1290, 2796), True).save(os.path.join(apple, slug + "-6.7in.png"))
    feature = feature_graphic(Image.open(os.path.join(captures, "play30.png")).convert("RGB"),
        os.path.join(ROOT, "store", "icon-1024.png"))
    feature.save(os.path.join(play, "feature-graphic.png"))
    print("store art written")


if __name__ == "__main__":
    main()

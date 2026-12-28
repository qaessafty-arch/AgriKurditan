#!/usr/bin/env python3
"""Draws the three grass tufts of growth_painted.png (tiles 0, 1 and 2) as
single thin blades, from numbers alone: the project's own work, no picture of
anyone's. Blades stand along the whole foot of a tuft, apart enough that the
ground shows between them, each its own height, bend and shade, and some are
broken over. Run after build_painted_growth.py.

Run: python3 build_blades.py GROWTH_PAINTED.png   (pillow; it is changed in place)
"""
import math, random, sys
from PIL import Image, ImageDraw, ImageFilter

SIZE, OVER = 512, 3                      # a tile, and how much larger it is drawn
#        blades  height     half width at the foot  how far they bend
KINDS = [(92, (.26, .96), 3.3, .22), (80, (.20, .80), 3.5, .32), (70, (.50, .97), 3.9, .15)]


def shade(k, up, tone):
    """A blade's colour: dark and brown at its foot, lighter to the tip."""
    foot, tip = (52, 58, 26), (150, 158, 78)
    straw = (176, 158, 98)
    c = [foot[i] + (tip[i] - foot[i]) * up ** .8 for i in range(3)]
    dry = max(0.0, k - .72) / .28
    return tuple(int(max(0, min(255, (c[i] * (1 - dry) + straw[i] * dry * (.55 + .45 * up)) * tone))) for i in range(3))


def tuft(seed, blades, high, half, bend):
    rng = random.Random(seed)
    w = SIZE * OVER
    im = Image.new("RGBA", (w, w))
    d = ImageDraw.Draw(im)
    todo = []
    for i in range(blades):
        # thicker towards the middle of the tuft, a few strays at its sides
        x = .5 + max(-.40, min(.40, rng.gauss(0, .24)))
        h = rng.uniform(*high) * (1 - .55 * abs(x - .5))
        lean = (x - .5) * .55 + rng.gauss(0, bend)
        todo.append((h, x, lean, rng.random(), rng.uniform(.72, 1.12), rng.random() < .10))
    todo.sort(reverse=True)              # the tall ones behind
    for h, x, lean, dry, tone, broken in todo:
        wide = half * OVER * rng.uniform(.7, 1.15)
        root = rng.uniform(0, .17) ** 1.3 - .02     # no two from the same line: a card's foot must not show
        h = min(h, .985 - root)
        pts = []
        for s in range(15):
            f = s / 14
            y = root + h * (f - .10 * abs(lean) * f * f * 2)
            px = x + lean * h * f ** 1.9
            if broken and f > .62:       # bent over at the knee
                y -= (f - .62) * h * 1.5
                px += (f - .62) * h * (1.0 if lean > 0 else -1.0) * .9
            pts.append((px * w, (1 - y) * w, wide * (1 - f) ** .75 * (.30 + .70 * min(1, f * 4)), f))
        for (ax, ay, aw, f), (bx, by, bw, g) in zip(pts, pts[1:]):
            if not .01 * w < bx < .99 * w:
                break                    # it would be cut straight by the tile's side
            n = math.hypot(bx - ax, by - ay) or 1
            nx, ny = -(by - ay) / n, (bx - ax) / n
            left, right = shade(dry, (f + g) / 2, tone), shade(dry, (f + g) / 2, tone * .80)
            d.polygon([(ax + nx * aw, ay + ny * aw), (bx + nx * bw, by + ny * bw), (bx, by), (ax, ay)], fill=left + (255,))
            d.polygon([(ax - nx * aw, ay - ny * aw), (bx - nx * bw, by - ny * bw), (bx, by), (ax, ay)], fill=right + (255,))
    im = im.resize((SIZE, SIZE), Image.LANCZOS)
    # the colour runs on under the cut-out, or the small mips take on black
    a = im.getchannel("A")
    under = Image.new("RGB", im.size, (96, 102, 48))
    for r in (24, 8, 3):
        soft = im.filter(ImageFilter.GaussianBlur(r))
        under = Image.composite(soft.convert("RGB"), under, soft.getchannel("A").point(lambda v: 255 if v > 24 else 0))
    under.paste(im.convert("RGB"), (0, 0), a.point(lambda v: 255 if v > 128 else 0))
    under.putalpha(a)
    return under


path = sys.argv[1]
sheet = Image.open(path).convert("RGBA")
for i, k in enumerate(KINDS):
    sheet.paste(tuft(41 + i, *k), (i * SIZE, 0))
sheet.save(path, optimize=True)

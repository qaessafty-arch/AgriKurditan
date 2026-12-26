#!/usr/bin/env python3
"""Draws the two turf tufts of Rojan's grass atlas (tiles 0 and 1 of
growth_painted.png) as feathery fans: a few hundred thin blades spreading from
one root, the way a low cushion of grass grows. Drawn from nothing but numbers;
no picture is read but the atlas itself, whose other ten tiles stay.

Run: python3 build_fans.py ATLAS.png   (numpy, pillow)
"""
import math, random, sys
from PIL import Image, ImageDraw

T = 512        # a tile
K = 4          # drawn this many times larger
atlas = Image.open(sys.argv[1]).convert("RGBA")
assert atlas.size == (T * 4, T * 3)


def fan(seed, blades, droop):
    rng = random.Random(seed)
    n = T * K
    img = Image.new("RGBA", (n, n), (58, 66, 28, 0))
    d = ImageDraw.Draw(img)
    order = sorted(range(blades), key=lambda i: rng.random() + 0.7 * i / blades)
    for k, i in enumerate(order):
        a = math.radians(rng.gauss(0, 1) * 6 + (i / (blades - 1) - 0.5) * 168)   # 0 is straight up
        side = abs(math.sin(a))
        long = n * (0.93 - 0.44 * side * side) * rng.uniform(0.62, 1.0)
        long = min(long, 0.485 * n / max(side, 0.05))
        w = n * rng.uniform(0.0042, 0.0085)
        bend = math.copysign(droop * rng.uniform(0.3, 1.0), a)
        x, y = n * 0.5 + rng.gauss(0, 1) * n * 0.022, n * 0.995
        pts = []
        steps = 14
        for s in range(steps + 1):
            t = s / steps
            b = a + bend * t * t
            pts.append((x, y, w * (1.0 - t) ** 0.6 * (0.75 + 0.5 * math.sin(math.pi * min(t * 1.6, 1.0)))))
            x += math.sin(b) * long / steps
            y -= math.cos(b) * long / steps
        # behind darker, in front paler; every blade its own green
        depth = k / blades
        lum = (0.62 + 0.5 * depth) * rng.uniform(0.82, 1.16)
        for s in range(steps):
            t = s / steps
            up = lum * (0.5 + 0.75 * t)
            c = tuple(min(255, int(v * up)) for v in (103, 114, 53)) + (255,)
            (x0, y0, w0), (x1, y1, w1) = pts[s], pts[s + 1]
            dx, dy = x1 - x0, y1 - y0
            m = math.hypot(dx, dy) or 1.0
            px, py = -dy / m, dx / m
            d.polygon([(x0 + px * w0, y0 + py * w0), (x0 - px * w0, y0 - py * w0), (x1 - px * w1, y1 - py * w1), (x1 + px * w1, y1 + py * w1)], fill=c)
    return img


def shrink(img):
    # colour bleeds past the cut-out, so no dark rim shows on the thin blades
    small = img.convert("RGBa").resize((T, T), Image.LANCZOS).convert("RGBA")
    base = Image.new("RGB", (T, T), (66, 74, 33))
    base.paste(small.convert("RGB"), mask=small.getchannel("A").point(lambda v: 255 if v > 24 else 0))
    base.putalpha(small.getchannel("A"))
    return base


atlas.paste(shrink(fan(11, 230, 0.55)), (0, 0))
atlas.paste(shrink(fan(23, 190, 0.8)), (T, 0))
atlas.save(sys.argv[1], optimize=True)

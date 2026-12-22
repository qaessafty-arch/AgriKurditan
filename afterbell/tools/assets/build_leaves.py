#!/usr/bin/env python3
"""Draws the leaf card of Rojan's trees (game/assets/rojan/leaves).

The project's own drawing, no outside source. A spray of small lobed leaves on
thin twigs. Channels: R shading, G a number of each leaf's own (the season
drops leaves by it), B twig, A cut-out.
Run: python3 build_leaves.py OUT.png
"""
import math, random, sys
from PIL import Image, ImageDraw, ImageFilter

N, SS = 512, 2
W = N * SS
rng = random.Random(41)
shade = Image.new("L", (W, W), 110)
ident = Image.new("L", (W, W), 128)
twig = Image.new("L", (W, W), 0)
alpha = Image.new("L", (W, W), 0)
ds, di, dt, da = (ImageDraw.Draw(i) for i in (shade, ident, twig, alpha))


def leaf(x, y, a, length):
    """One shallow-lobed oval leaf with a paler midrib."""
    half = length * 0.27
    pts = []
    for side in (1, -1):
        row = []
        for k in range(11):
            t = k / 10
            w = half * math.sin(math.pi * min(1, t * 0.92 + 0.06)) ** 0.8 * (1 + 0.16 * math.sin(t * 19))
            row.append((t * length, side * w))
        pts += row if side == 1 else row[::-1]
    ca, sa = math.cos(a), math.sin(a)
    poly = [(x + u * ca - v * sa, y + u * sa + v * ca) for u, v in pts]
    tone = rng.randint(70, 215)
    ds.polygon(poly, fill=tone)
    lit = poly[:11] + [(x, y)]
    ds.polygon(lit, fill=min(255, tone + 22))
    ds.line([(x, y), (x + ca * length * 0.9, y + sa * length * 0.9)], fill=min(255, tone + 45), width=SS)
    di.polygon(poly, fill=rng.randint(40, 255))
    dt.polygon(poly, fill=0)
    da.polygon(poly, fill=255)


def spray(x, y, a, length, depth):
    steps = max(4, int(length / (15 * SS)))
    px, py = x, y
    for i in range(steps):
        a += rng.uniform(-0.16, 0.16)
        nx, ny = px + math.cos(a) * length / steps, py + math.sin(a) * length / steps
        if math.hypot(nx - W / 2, ny - W / 2) > W * rng.uniform(0.33, 0.49):
            return
        for d, c in ((dt, 255), (da, 255), (ds, 90)):
            d.line([(px, py), (nx, ny)], fill=c, width=max(SS, (3 - depth) * SS))
        if depth < 2 and i > 0 and rng.random() < 0.55:
            spray(nx, ny, a + rng.choice((-1, 1)) * rng.uniform(0.5, 1.1), length * rng.uniform(0.4, 0.62), depth + 1)
        for s in (-1, 1):
            if rng.random() < 0.8:
                leaves.append((nx, ny, a + s * rng.uniform(0.5, 1.3), rng.uniform(18, 27) * SS))
        px, py = nx, ny
    leaves.append((px, py, a, 26 * SS))


leaves = []
for k in range(6):
    spray(W / 2, W / 2, math.tau * k / 6 + rng.uniform(-0.3, 0.3), W * 0.5, 0)
rng.shuffle(leaves)
for l in leaves:
    leaf(*l)
out = Image.merge("RGBA", (shade, ident, twig, alpha)).resize((N, N), Image.LANCZOS)
out.save(sys.argv[1])
a = out.getchannel("A")
print(len(leaves), "leaves, coverage %.2f" % (a.histogram()[255] / N / N))

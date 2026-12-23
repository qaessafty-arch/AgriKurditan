#!/usr/bin/env python3
"""Superseded by build_growth.py (2026-12-23), which now writes leaf_spray.png
from photographed leaves. Kept for the record; running it brings back the
drawn leaves.

Draws the leaf cards of Rojan's trees (game/assets/rojan/leaves).

The project's own drawing, no outside source. Four sprays in a 2 x 2 atlas,
each growing up from the middle of its bottom edge the way a twig grows from
a branch: a bent stem, side twigs, small lobed leaves with gaps between them.
Channels: R shading (leaves behind are darker), G a number of each leaf's own
(the season drops leaves by it), B twig, A cut-out.
Run: python3 build_leaves.py OUT.png
"""
import math, random, sys
from PIL import Image, ImageDraw

N, SS = 512, 2
W = N * SS


def leaf(d, rng, x, y, a, length, back):
    """One shallow-lobed oval leaf, lit on one half, with a paler midrib."""
    ds, di, dt, da = d
    half = length * rng.uniform(0.2, 0.31)      # some are seen at a slant
    rows = []
    for side in (1, -1):
        row = []
        for k in range(11):
            t = k / 10
            w = half * math.sin(math.pi * min(1, t * 0.92 + 0.06)) ** 0.8 * (1 + 0.16 * math.sin(t * 19))
            row.append((t * length, side * w))
        rows.append(row)
    ca, sa = math.cos(a), math.sin(a)
    put = lambda pts: [(x + u * ca - v * sa, y + u * sa + v * ca) for u, v in pts]
    whole = put(rows[0] + rows[1][::-1])
    tone = rng.uniform(0.32, 1.0) * (0.45 + 0.55 * back)
    ds.polygon(whole, fill=int(205 * tone))
    ds.polygon(put(rows[0]) + [(x, y)], fill=int(min(255, 250 * tone)))
    ds.line([(x, y), (x + ca * length * 0.9, y + sa * length * 0.9)], fill=int(min(255, 255 * tone + 20)), width=SS)
    di.polygon(whole, fill=rng.randint(40, 255))
    dt.polygon(whole, fill=0)
    da.polygon(whole, fill=255)


def spray(seed):
    rng = random.Random(seed)
    img = [Image.new("L", (W, W), c) for c in (90, 128, 0, 0)]
    d = [ImageDraw.Draw(i) for i in img]
    leaves = []

    def inside(x, y):
        return W * 0.05 < x < W * 0.95 and W * 0.05 < y

    def twig(x, y, a, length, depth):
        steps = max(4, int(length / (12 * SS)))
        turn = rng.uniform(-0.05, 0.05)
        for i in range(steps):
            a += turn + rng.uniform(-0.13, 0.13)
            nx, ny = x + math.cos(a) * length / steps, y + math.sin(a) * length / steps
            if not inside(nx, ny):
                return
            for dr, c in ((d[2], 255), (d[3], 255), (d[0], 90)):
                dr.line([(x, y), (nx, ny)], fill=c, width=max(SS, int((3.4 - depth * 1.2) * SS)))
            if depth < 2 and i > 0 and rng.random() < (0.62 if depth == 0 else 0.3):
                side = 1 if i % 2 else -1
                twig(nx, ny, a + side * rng.uniform(0.5, 1.0), length * rng.uniform(0.34, 0.56) * (1.0 - 0.45 * i / steps), depth + 1)
            if depth > 0 or i > steps * 0.35:
                for s in (-1, 1):
                    if rng.random() < 0.82:
                        leaves.append((nx, ny, a + s * rng.uniform(0.4, 1.35), rng.uniform(13, 21) * SS))
            x, y = nx, ny
        leaves.append((x, y, a, 19 * SS))

    twig(W / 2, W - 1, -math.pi / 2 + rng.uniform(-0.12, 0.12), W * 0.93, 0)
    rng.shuffle(leaves)
    leaves = [l for l in leaves if inside(l[0] + math.cos(l[2]) * l[3], l[1] + math.sin(l[2]) * l[3])]
    for i, l in enumerate(leaves):
        leaf(d, rng, *l, i / len(leaves))
    return Image.merge("RGBA", img).resize((N, N), Image.LANCZOS), len(leaves)


out = Image.new("RGBA", (N * 2, N * 2))
for k, seed in enumerate((7, 12, 23, 31)):
    s, n = spray(seed)
    out.paste(s, (N * (k % 2), N * (k // 2)))
    print(n, "leaves")
out.save(sys.argv[1])
a = out.getchannel("A")
print("coverage %.2f" % (sum(a.histogram()[128:]) / out.width / out.height))

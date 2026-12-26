#!/usr/bin/env python3
"""Draws turf.png: short grass seen from above, thousands of small bent blades
lying over one another, as light and dark only (the ground's shader gives the
colour). It repeats without a seam. Drawn from numbers; no picture is read.

Run: python3 build_turf.py OUT.png   (numpy, pillow)
"""
import math, random, sys
import numpy as np
from PIL import Image, ImageDraw

T, K = 512, 3
n = T * K
rng = random.Random(7)
img = Image.new("L", (n, n), 52)
d = ImageDraw.Draw(img)
BLADES = 15000
for i in range(BLADES):
    x, y = rng.random() * n, rng.random() * n
    # neighbours lie the same way: a slow swirl, itself without a seam
    a = 1.7 * math.sin(x / n * math.tau + 0.6) + 1.5 * math.cos(y / n * math.tau) + rng.gauss(0, 0.55)
    long = n * rng.uniform(0.035, 0.085)
    w = n * rng.uniform(0.0011, 0.0023)
    bend = rng.gauss(0, 0.9)
    lum = (0.45 + 0.75 * i / BLADES) * rng.uniform(0.75, 1.25)
    pts = [(x, y)]
    for s in range(6):
        b = a + bend * (s / 6) ** 2
        x += math.cos(b) * long / 6
        y += math.sin(b) * long / 6
        pts.append((x, y))
    for ox in (-n, 0, n):
        for oy in (-n, 0, n):
            if not (-long < pts[0][0] + ox < n + long and -long < pts[0][1] + oy < n + long):
                continue
            for s in range(6):
                c = int(min(255, 118 * lum * (0.55 + 0.75 * s / 5)))
                d.line([(pts[s][0] + ox, pts[s][1] + oy), (pts[s + 1][0] + ox, pts[s + 1][1] + oy)], fill=c, width=max(1, int(w * 2 * (1 - s / 7))))
a = np.asarray(img.resize((T, T), Image.LANCZOS)).astype(float)
a = np.clip(a * 128.0 / a.mean(), 0, 255)      # its middle is 0.5: x2 leaves the ground as light as it was
Image.fromarray(a.astype(np.uint8)).save(sys.argv[1], optimize=True)

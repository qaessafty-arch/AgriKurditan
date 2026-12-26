#!/usr/bin/env python3
"""Draws the short hair of a horse's coat: a tile of 0.25 m of strands lying
one way, in small locks. R, G: the slope across and along (0.5 is flat);
B: light and dark. Our own work, seeded; no photographs.
Usage: python3 tools/assets/build_coat_strands.py   (then import in Godot)
"""
import os
import numpy as np
from PIL import Image

N = 512
rng = np.random.default_rng(77)
h = np.zeros((N, N)); tone = np.zeros((N, N)); w = np.zeros((N, N))
fx = np.fft.fftfreq(N)[None, :]; fy = np.fft.fftfreq(N)[:, None]


def soft(sigma):
    """Tiling noise, 0 mean and 1 deviation, with features of `sigma` px."""
    f = np.fft.fft2(rng.normal(size=(N, N))) * np.exp(-2 * (np.pi * sigma) ** 2 * (fx ** 2 + fy ** 2))
    x = np.fft.ifft2(f).real
    return (x - x.mean()) / x.std()


lean = soft(46) * 0.3                     # which way each lock lies
for _ in range(26000):
    x, y = rng.uniform(0, N, 2)
    a = lean[int(y), int(x)] + rng.normal(0, 0.08)
    ln = int(rng.uniform(26, 60)); t = np.arange(ln) / ln
    bend = rng.normal(0, 2.0)
    px = x + np.sin(a) * t * ln + bend * t * t; py = y + np.cos(a) * t * ln
    v = np.sin(np.pi * np.clip(t * 0.9 + 0.1, 0, 1)) ** 0.6; c = rng.normal(0, 1)
    for d, k in ((-1, 0.45), (0, 1.0), (1, 0.45)):
        ix = (px + d).astype(int) % N; iy = py.astype(int) % N
        h[iy, ix] = np.maximum(h[iy, ix] * 0.7, v * k)
        tone[iy, ix] = tone[iy, ix] * (1 - k * 0.7) + c * k * 0.7
gx = (np.roll(h, -1, 1) - np.roll(h, 1, 1)); gy = (np.roll(h, -1, 0) - np.roll(h, 1, 0))
light = 0.5 + 0.10 * tone + 0.20 * (h - h.mean()) + 0.05 * soft(22)
out = np.stack([0.5 - gx * 0.42, 0.5 - gy * 0.42, light], -1)
p = os.path.join(os.path.dirname(__file__), '../../game/assets/mounts/horse/T_Horse_Strands.png')
Image.fromarray((np.clip(out, 0, 1) * 255).astype(np.uint8)).save(p, optimize=True)
print('wrote', p, [round(float(out[..., i].mean()), 3) for i in range(3)])

#!/usr/bin/env python3
"""Step 2 of the relief bake: what the distant ground's coarse mesh and the
short shadow range leave out, in one 1024 x 1024 texture (4 m a pixel).

  R, G  the ground's slope east and south (normal.x, normal.z), 0.5 = level
  B     the sun: 1 lit, 0 in a mountain's shadow (soft edge)
  A     the open sky above: 1 a peak or a plain, less in a gully

The sun stands still in Rojan (it is in the sky photo), so this is right all
day; its direction repeats Rojan.sun_direction(). Bake again whenever
RojanTerrain's shape or the sky changes (test_zz_rojan_relief.gd says so).

  python3 build_relief.py FOLDER_WITH_HEIGHTS OUT.png
"""
import sys
import numpy as np
from PIL import Image

N, M = 1024, 4.0
ELEVATION, U = np.radians(38.0), 0.6


def shifted(h, dx, dz):
    """h read dx, dz pixels away (bilinear, the edge held)."""
    x = np.clip(np.arange(N) + dx, 0, N - 1.001)
    z = np.clip(np.arange(N) + dz, 0, N - 1.001)
    xi, zi = x.astype(int), z.astype(int)
    fx, fz = (x - xi)[None, :], (z - zi)[:, None]
    a = h[np.ix_(zi, xi)] * (1 - fx) + h[np.ix_(zi, xi + 1)] * fx
    b = h[np.ix_(zi + 1, xi)] * (1 - fx) + h[np.ix_(zi + 1, xi + 1)] * fx
    return a * (1 - fz) + b * fz


def main(folder, out):
    h = np.fromfile(folder + "/heights.f32", dtype=np.float32).reshape(N, N)
    gz, gx = np.gradient(h, M)
    inv = 1.0 / np.sqrt(gx * gx + gz * gz + 1.0)
    nx, nz = -gx * inv, -gz * inv

    # the sun: how far the highest thing on the way to it stands above the ray
    a = U * 2 * np.pi - np.pi
    dx, dz = np.sin(a), np.cos(a)
    over = np.full_like(h, -9.0)
    d = 3.0
    while d < 420.0:                       # pixels: 1.7 km of shadow at most
        over = np.maximum(over, np.arctan((shifted(h, dx * d, dz * d) - h) / (d * M)) - ELEVATION)
        d *= 1.045
    sun = 1.0 - np.clip((over + 0.035) / 0.07, 0, 1)

    # the sky: the mean height of the horizon round about, near and far
    sky = np.zeros_like(h)
    dirs = 24
    for k in range(dirs):
        t = 2 * np.pi * k / dirs
        hor = np.zeros_like(h)
        d = 1.5
        while d < 130.0:
            hor = np.maximum(hor, np.arctan((shifted(h, np.sin(t) * d, np.cos(t) * d) - h) / (d * M)))
            d *= 1.3
        sky += 1.0 - np.sin(hor) ** 1.0
    sky /= dirs

    img = np.stack([nx * 0.5 + 0.5, nz * 0.5 + 0.5, sun, sky], axis=-1)
    Image.fromarray((np.clip(img, 0, 1) * 255 + 0.5).astype(np.uint8), "RGBA").save(out, optimize=True)
    print("lit %.2f  sky %.2f .. %.2f" % (sun.mean(), sky.min(), sky.max()))


if __name__ == "__main__":
    main(sys.argv[1], sys.argv[2])

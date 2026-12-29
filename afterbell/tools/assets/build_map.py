#!/usr/bin/env python3
"""Step 2 of the map picture's bake: Rojan seen from straight above, painted
from the land itself (dump_heights.gd and dump_map.gd), so nothing is on the
picture that is not on the ground.

  map_land.webp     3072 x 3072, 2 m a pixel: grass, rock, snow, woods crown
                    by crown, water by its depth, roads and trodden ground,
                    lit from the north-west as maps are
  map_heights.png   257 x 257 heights for the relief under it, red the high
                    and green the low byte of (metres + 100) * 32

Own work, CC0. Bake again whenever RojanTerrain changes (test_rojan_map_land
says so).

  python3 build_map.py FOLDER_WITH_DUMPS OUT_FOLDER
"""
import sys
import numpy as np
from PIL import Image

N, M = 1536, 4.0
BIG = 3072


def up(a, n=BIG):
    return np.asarray(Image.fromarray(a.astype(np.float32), "F").resize((n, n), Image.BICUBIC))


def noise(rng, cells, n=BIG):
    return np.asarray(Image.fromarray(rng.random((cells, cells)).astype(np.float32), "F").resize((n, n), Image.BICUBIC))


def ss(a, b, x):
    t = np.clip((x - a) / (b - a), 0, 1)
    return t * t * (3 - 2 * t)


def mix(a, b, k):
    return a + (np.asarray(b, np.float32) - a) * k[..., None]


def crowns(rng, wood):
    """Round tree crowns, thick where the wood is thick: how much crown is on
    a pixel, its own light, and the shadow it throws to the south-east."""
    cell = 5
    n = BIG // cell
    jx, jy, rad, tone = (rng.random((n + 2, n + 2)).astype(np.float32) for _ in range(4))
    w = np.asarray(Image.fromarray(wood.astype(np.float32), "F").resize((n + 2, n + 2), Image.BILINEAR))
    there = rng.random((n + 2, n + 2)) < np.clip(w * 1.15, 0, 0.96)
    yy, xx = np.mgrid[0:BIG, 0:BIG].astype(np.float32)
    top = np.full((BIG, BIG), -1.0, np.float32)
    lit = np.zeros((BIG, BIG), np.float32)
    own = np.zeros((BIG, BIG), np.float32)
    shade = np.zeros((BIG, BIG), np.float32)
    ci, cj = (xx // cell).astype(int), (yy // cell).astype(int)
    for oy in (-1, 0, 1):
        for ox in (-1, 0, 1):
            i, j = np.clip(ci + ox, 0, n + 1), np.clip(cj + oy, 0, n + 1)
            cx = (i + jx[j, i]) * cell
            cy = (j + jy[j, i]) * cell
            r = 2.0 + 1.7 * rad[j, i]
            dx, dy = xx - cx, yy - cy
            h = np.where(there[j, i], 1.0 - (dx * dx + dy * dy) / (r * r), -1.0)
            better = h > top
            lit = np.where(better, (-dx - dy) / r, lit)
            own = np.where(better, tone[j, i], own)
            top = np.maximum(top, h)
            s = np.where(there[j, i], 1.0 - ((dx - 2.2) ** 2 + (dy - 2.2) ** 2) / (r * r * 1.2), -1.0)
            shade = np.maximum(shade, s)
    return np.clip(top * 3.0, 0, 1), lit, own, np.clip(shade * 2.0, 0, 1)


def main(folder, out):
    d = {k: np.fromfile(f"{folder}/{k}.f32", np.float32).reshape(N, N) for k in ("heights", "wood", "road", "water", "trod")}
    rng = np.random.default_rng(4096)
    h = up(d["heights"])
    m = M / 2.0
    gz, gx = np.gradient(h, m)
    inv = 1.0 / np.sqrt(gx * gx + gz * gz + 1.0)
    steep = 1.0 - inv
    n1 = noise(rng, 14) * 0.5 + noise(rng, 46) * 0.3 + noise(rng, 150) * 0.2
    n2 = noise(rng, 60) * 0.5 + noise(rng, 220) * 0.5
    fine = noise(rng, 900) * 0.6 + rng.random((BIG, BIG)) * 0.4

    img = np.zeros((BIG, BIG, 3), np.float32) + np.array([0.335, 0.385, 0.19], np.float32)
    img = mix(img, (0.50, 0.46, 0.265), ss(0.48, 0.62, n1) * 0.75)               # dry grass
    img = mix(img, (0.245, 0.335, 0.165), ss(0.5, 0.68, n2) * 0.55 * ss(230, 60, h))
    img = mix(img, (0.47, 0.44, 0.32), ss(230, 470, h + (n1 - 0.5) * 160) * 0.85)   # high pasture
    rock = np.array([0.515, 0.475, 0.42], np.float32) * (0.82 + 0.3 * noise(rng, 330))[..., None]
    beds = 0.5 + 0.5 * np.sin((h + noise(rng, 30) * 60) / 7.5)
    rock *= (0.88 + 0.2 * beds)[..., None]
    img = mix(img, rock, ss(0.1, 0.3, steep + (n2 - 0.5) * 0.16))
    snow = ss(560, 700, h + (n1 - 0.5) * 190) * ss(0.62, 0.36, steep)
    img = mix(img, (0.90, 0.92, 0.95), snow)
    img *= (0.90 + 0.2 * fine)[..., None]

    wood = up(d["wood"]) * (1 - ss(8, 3, up(d["road"]))) * (1 - ss(8, 2, up(d["water"]))) * ss(-6, 14, up(d["trod"]))
    wood = np.clip(wood + 0.05 * ss(0.55, 0.7, n2) * ss(420, 260, h) * ss(0, 25, up(d["trod"])), 0, 1) * (1 - snow)
    c, lit, own, sh = crowns(rng, wood)
    img = mix(img, (0.10, 0.125, 0.08), sh * 0.55)
    leaf = np.stack([0.17 + 0.09 * own, 0.26 + 0.08 * own, 0.12 + 0.03 * own], -1) * (1.0 + 0.55 * lit)[..., None]
    img = mix(img, leaf, c * 0.95)

    # the light of maps: from the north-west, with the hollows darker
    az = np.array([-0.55, 0.62, -0.55])
    az /= np.linalg.norm(az)
    lam = (-gx * inv) * az[0] + inv * az[1] + (-gz * inv) * az[2]
    small = np.asarray(Image.fromarray(h, "F").resize((192, 192), Image.BOX).resize((BIG, BIG), Image.BICUBIC))
    hollow = np.clip((h - small) / 45.0, -1, 1)
    shade = np.clip(0.42 + 0.92 * lam, 0.3, 1.45) * (1.0 + 0.13 * hollow)
    shade = shade + (0.62 + 0.36 * shade - shade) * snow      # snow throws light into its own shadows
    img *= shade[..., None] * np.where(shade[..., None] < 0.9, np.array([0.93, 0.98, 1.09]), np.array([1.04, 1.0, 0.95]))

    trod = ss(3, -10, up(d["trod"]) + (n2 - 0.5) * 16)
    img = mix(img, np.array([0.56, 0.475, 0.35]) * (0.9 + 0.2 * fine)[..., None], trod * 0.75)
    road = up(d["road"])
    img = mix(img, (0.20, 0.16, 0.11), ss(9.0, 5.5, road) * 0.55)
    img = mix(img, (0.80, 0.70, 0.53), ss(5.2, 3.2, road))

    water = up(d["water"])
    inside = ss(9.0, 6.0, water)            # a river is told from its middle, a lake from its bank
    img = mix(img, (0.60, 0.54, 0.43), ss(24, 9, water) * 0.55)
    # how far from the bank: a few rounds of blurring tell it
    wet = Image.fromarray((inside * 255).astype(np.uint8))
    deep = np.asarray(wet.resize((192, 192), Image.BOX).resize((BIG, BIG), Image.BICUBIC), np.float32) / 255.0
    blue = mix(np.zeros_like(img) + np.array([0.24, 0.42, 0.47]), (0.075, 0.20, 0.31), ss(0.25, 1.0, deep))
    img = mix(img, blue * (0.96 + 0.08 * fine)[..., None], inside * 0.97)

    Image.fromarray((np.clip(img, 0, 1) * 255 + 0.5).astype(np.uint8), "RGB").save(f"{out}/map_land.webp", quality=90, method=6)
    # heights at the corners of 256 squares, edge to edge
    at = np.clip(np.linspace(0, N, 257) - 0.5, 0, N - 1)
    i0 = np.minimum(at.astype(int), N - 2)
    f = (at - i0).astype(np.float32)
    H = d["heights"]
    a = H[np.ix_(i0, i0)] * (1 - f)[None] + H[np.ix_(i0, i0 + 1)] * f[None]
    b = H[np.ix_(i0 + 1, i0)] * (1 - f)[None] + H[np.ix_(i0 + 1, i0 + 1)] * f[None]
    hs = a * (1 - f)[:, None] + b * f[:, None]
    v = np.clip((hs + 100) * 32 + 0.5, 0, 65535).astype(np.uint16)
    Image.fromarray(np.stack([v >> 8, v & 255, np.zeros_like(v)], -1).astype(np.uint8), "RGB").save(f"{out}/map_heights.png", optimize=True)
    print("heights %.1f .. %.1f, wood %.2f, water %.3f" % (H.min(), H.max(), wood.mean(), inside.mean()))


if __name__ == "__main__":
    main(sys.argv[1], sys.argv[2])

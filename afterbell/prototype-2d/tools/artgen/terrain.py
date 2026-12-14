"""Ground terrain atlases.

The ground is rendered in two parts:

* a base grass layer: a seamless 4x4-tile texture sliced into 16 tiles, chosen
  by world position so it never shows seams;
* one "dual-grid" overlay layer per terrain (path, asphalt, dirt, track, ...).
  Overlay tiles sit half a tile off the data grid. Each one looks at the four
  data cells around its corners and picks one of 16 shapes, so a terrain area
  painted cell by cell gets rounded, curbed edges without hand-placed
  transition tiles. The game computes the same 4-bit index (see
  game/core/map/map_data.gd: corner_mask()).

Atlas layout for an overlay terrain: column = texture phase (world position
modulo the texture period), row = corner mask 0..15 (bit 0 TL, 1 TR, 2 BL,
3 BR). All of it is written to terrain_layout.json for the game to read.
"""
from __future__ import annotations

import json
import math
import os

import numpy as np
from PIL import Image, ImageDraw

from common import PAL, seeded

T = 64  # tile size


def _noise(size: int, cell: int, rng, octaves: int = 1) -> np.ndarray:
    """Tileable smooth value noise in [0,1], shape (size, size)."""
    total = np.zeros((size, size))
    amp, norm = 1.0, 0.0
    for o in range(octaves):
        c = max(2, cell >> o)
        g = max(1, size // c)
        grid = np.array([[rng.random() for _ in range(g)] for _ in range(g)])
        coords = np.arange(size) / c
        i0 = np.floor(coords).astype(int) % g
        i1 = (i0 + 1) % g
        t = coords - np.floor(coords)
        t = t * t * (3 - 2 * t)
        a = grid[np.ix_(i0, i0)] * (1 - t)[None, :] + grid[np.ix_(i0, i1)] * t[None, :]
        b = grid[np.ix_(i1, i0)] * (1 - t)[None, :] + grid[np.ix_(i1, i1)] * t[None, :]
        layer = a * (1 - t)[:, None] + b * t[:, None]
        total += layer * amp
        norm += amp
        amp *= 0.5
    return total / norm


def _col(name):
    return np.array(PAL[name][:3], dtype=float)


def _lerp_col(a, b, t):
    return a[None, None, :] * (1 - t[..., None]) + b[None, None, :] * t[..., None]


def _wrap_draw(size, strokes_fn):
    """Draw details with wrap-around so the texture stays seamless."""
    big = Image.new("RGBA", (size * 3, size * 3), (0, 0, 0, 0))
    d = ImageDraw.Draw(big)
    for ox in (0, size, 2 * size):
        for oy in (0, size, 2 * size):
            strokes_fn(d, ox, oy)
    return big.crop((size, size, size * 2, size * 2))


# ---------------------------------------------------------------------------
# Textures
# ---------------------------------------------------------------------------
def tex_grass(size=256) -> Image.Image:
    rng = seeded("grass")
    n1 = _noise(size, 64, rng, 2)
    n2 = _noise(size, 16, rng, 2)
    base = _lerp_col(_col("grass_b"), _col("grass_c"), n1)
    base *= (0.92 + 0.16 * n2)[..., None]
    img = Image.fromarray(np.clip(base, 0, 255).astype(np.uint8), "RGB").convert("RGBA")
    blades = [(rng.random() * size, rng.random() * size, rng.random()) for _ in range(900)]

    def strokes(d, ox, oy):
        for x, y, r in blades:
            c = PAL["grass_dark"] if r < 0.55 else PAL["grass_light"]
            c = (c[0], c[1], c[2], 150 if r < 0.55 else 120)
            h = 3 + r * 4
            d.line([(ox + x, oy + y), (ox + x + (r - 0.5) * 3, oy + y - h)], fill=c, width=1)
    img.alpha_composite(_wrap_draw(size, strokes))
    return img


def tex_paver(size=64) -> Image.Image:
    rng = seeded("paver")
    img = Image.new("RGBA", (size, size), PAL["paver_dark"])
    d = ImageDraw.Draw(img)
    rows, h = 4, size // 4
    for r in range(rows):
        off = 0 if r % 2 == 0 else 16
        for k in range(-1, 3):
            x0 = k * 32 + off
            tone = 0.92 + rng.random() * 0.14
            c = tuple(int(v * tone) for v in PAL["paver"][:3]) + (255,)
            for wx in (-size, 0, size):
                d.rectangle((x0 + wx + 1, r * h + 1, x0 + wx + 30, r * h + h - 2), fill=c)
                d.line([(x0 + wx + 1, r * h + 1), (x0 + wx + 30, r * h + 1)], fill=PAL["paver_light"])
    arr = np.array(img).astype(float)
    n = _noise(size, 8, rng)
    arr[..., :3] *= (0.95 + 0.08 * n)[..., None]
    return Image.fromarray(np.clip(arr, 0, 255).astype(np.uint8), "RGBA")


def tex_asphalt(size=128) -> Image.Image:
    rng = seeded("asphalt")
    n1 = _noise(size, 32, rng, 2)
    n2 = np.array([[rng.random() for _ in range(size)] for _ in range(size)])
    base = _lerp_col(_col("asphalt_dark"), _col("asphalt_light"), n1 * 0.7)
    base += ((n2 > 0.93) * 18 - (n2 < 0.05) * 12)[..., None]
    return Image.fromarray(np.clip(base, 0, 255).astype(np.uint8), "RGB").convert("RGBA")


def tex_dirt(size=128) -> Image.Image:
    rng = seeded("dirt")
    n1 = _noise(size, 32, rng, 3)
    base = _lerp_col(_col("dirt_dark"), _col("dirt_light"), n1)
    img = Image.fromarray(np.clip(base, 0, 255).astype(np.uint8), "RGB").convert("RGBA")
    pebbles = [(rng.random() * size, rng.random() * size, 1 + rng.random() * 2) for _ in range(60)]

    def strokes(d, ox, oy):
        for x, y, r in pebbles:
            d.ellipse((ox + x - r, oy + y - r * 0.7, ox + x + r, oy + y + r * 0.7), fill=PAL["dirt_dark"])
            d.point((ox + x - r * 0.3, oy + y - r * 0.3), fill=PAL["dirt_light"])
    img.alpha_composite(_wrap_draw(size, strokes))
    return img


def tex_track(size=64) -> Image.Image:
    rng = seeded("track")
    n = np.array([[rng.random() for _ in range(size)] for _ in range(size)])
    base = _lerp_col(_col("track"), _col("track_light"), n * 0.5)
    return Image.fromarray(np.clip(base, 0, 255).astype(np.uint8), "RGB").convert("RGBA")


def tex_floor_wood(size=64) -> Image.Image:
    rng = seeded("floor_wood")
    img = Image.new("RGBA", (size, size), PAL["wood_dark"])
    d = ImageDraw.Draw(img)
    for r in range(4):
        off = (r * 23) % 64
        tone = 0.95 + rng.random() * 0.12
        c = tuple(int(v * tone) for v in PAL["wood_light"][:3]) + (255,)
        y0 = r * 16
        d.rectangle((0, y0 + 1, size, y0 + 14), fill=c)
        for wx in (-size, 0):
            d.line([(off + wx + size, y0 + 1), (off + wx + size, y0 + 14)], fill=PAL["wood_dark"])
        d.line([(0, y0 + 1), (size, y0 + 1)], fill=tuple(min(255, int(v * 1.08)) for v in c[:3]) + (255,))
    return img


TERRAINS = {
    # name: (texture fn, period in tiles, edge style, edge colour, blocks movement)
    "dirt": (tex_dirt, 2, "soft", "dirt_dark", False),
    "path": (tex_paver, 1, "curb", "curb", False),
    "asphalt": (tex_asphalt, 2, "curb", "plaster_dark", False),
    "track": (tex_track, 1, "line", "white", False),
    "floor_wood": (tex_floor_wood, 1, "hard", "wood_dark", False),
}
# Draw order of the overlay layers (later = on top).
TERRAIN_ORDER = ["dirt", "track", "asphalt", "path", "floor_wood"]


def _overlay_tile(tex: np.ndarray, period: int, phase_x: int, phase_y: int, mask: int,
                  style: str, edge_rgb, noise: np.ndarray) -> np.ndarray:
    size = period * T
    ys, xs = np.mgrid[0:T, 0:T]
    # world texture coordinates of this display tile (dual grid: -half tile)
    tx = (phase_x * T - T // 2 + xs) % size
    ty = (phase_y * T - T // 2 + ys) % size
    rgb = tex[ty, tx, :3].astype(float)

    tl, tr, bl, br = (mask >> 0) & 1, (mask >> 1) & 1, (mask >> 2) & 1, (mask >> 3) & 1
    u = (xs + 0.5) / T
    v = (ys + 0.5) / T
    val = tl * (1 - u) * (1 - v) + tr * u * (1 - v) + bl * (1 - u) * v + br * u * v
    du = (tr - tl) * (1 - v) + (br - bl) * v
    dv = (bl - tl) * (1 - u) + (br - tr) * u
    grad = np.sqrt(du * du + dv * dv) / T + 1e-6
    if style == "soft":
        val = val + (noise[ty, tx] - 0.5) * 0.28
    dist = (val - 0.5) / grad  # signed distance in pixels, + inside

    alpha = np.clip(dist + 0.5, 0, 1)
    edge = np.array(edge_rgb, dtype=float)
    if style == "curb":
        band = (dist >= 0) & (dist < 4)
        rgb[band] = edge * 1.0
        rgb[(dist >= 0) & (dist < 1.2)] = edge * 0.72
        rgb[(dist >= 2.6) & (dist < 4)] = edge * 1.12
        # drop shadow onto the grass just outside the curb
        out = (dist < 0) & (dist > -3)
        shadow_a = np.where(out, 0.28 * (1 + dist / 3), 0)
        a = np.maximum(alpha, shadow_a)
        rgb = np.where(out[..., None], np.array([30, 40, 28.0]), rgb)
        alpha = a
    elif style == "line":
        band = (dist >= 0) & (dist < 2.5)
        rgb[band] = edge
    elif style == "soft":
        alpha = np.clip((dist + 2.5) / 5.0, 0, 1)
        rim = (dist > -1) & (dist < 2.5)
        rgb[rim] *= 0.82
    elif style == "hard":
        band = (dist >= 0) & (dist < 2)
        rgb[band] = edge
    if mask == 15:
        alpha = np.ones_like(alpha)
    out = np.dstack([np.clip(rgb, 0, 255), np.clip(alpha * 255, 0, 255)]).astype(np.uint8)
    return out


def build(out_dir: str) -> None:
    os.makedirs(out_dir, exist_ok=True)
    layout = {"tile_size": T, "base": {}, "overlays": {}, "overlay_order": TERRAIN_ORDER, "decals": {}}

    # Base grass: 4x4 tiles.
    grass = tex_grass(256)
    grass.save(os.path.join(out_dir, "grass.png"), optimize=True)
    layout["base"] = {"texture": "grass.png", "period": 4}
    print("  terrain/grass.png")

    for name in TERRAIN_ORDER:
        fn, period, style, edge, blocks = TERRAINS[name]
        tex = np.array(fn(period * T))
        noise = _noise(period * T, 16, seeded(name + "_edge"), 2)
        atlas = np.zeros((16 * T, period * period * T, 4), dtype=np.uint8)
        for mask in range(16):
            for py in range(period):
                for px in range(period):
                    col = py * period + px
                    tile = _overlay_tile(tex, period, px, py, mask, style, PAL[edge][:3], noise)
                    atlas[mask * T:(mask + 1) * T, col * T:(col + 1) * T] = tile
        Image.fromarray(atlas, "RGBA").save(os.path.join(out_dir, f"{name}.png"), optimize=True)
        layout["overlays"][name] = {"texture": f"{name}.png", "period": period, "blocks": blocks}
        print(f"  terrain/{name}.png")

    # Grass decals: tufts and flowers, scattered on plain grass cells.
    rng = seeded("decals")
    n_decals = 8
    dec = Image.new("RGBA", (n_decals * T, T), (0, 0, 0, 0))
    d = ImageDraw.Draw(dec)
    flower_cols = [PAL["flower_a"], PAL["flower_b"], PAL["white"], PAL["flower_c"]]
    for i in range(n_decals):
        ox = i * T
        if i < 4:  # tufts
            for _ in range(3):
                cx, cy = ox + 14 + rng.random() * 36, 18 + rng.random() * 36
                for k in range(6):
                    a = -math.pi / 2 + (k - 2.5) * 0.28
                    d.line([(cx, cy), (cx + math.cos(a) * 7, cy + math.sin(a) * 9)], fill=PAL["grass_dark"], width=2)
        else:  # flowers
            col = flower_cols[i - 4]
            for _ in range(5):
                cx, cy = ox + 10 + rng.random() * 44, 10 + rng.random() * 44
                d.line([(cx, cy + 2), (cx, cy + 7)], fill=PAL["grass_dark"], width=1)
                for k in range(5):
                    a = k * math.tau / 5
                    d.ellipse((cx + math.cos(a) * 2.2 - 1.6, cy + math.sin(a) * 2.2 - 1.6,
                               cx + math.cos(a) * 2.2 + 1.6, cy + math.sin(a) * 2.2 + 1.6), fill=col)
                d.ellipse((cx - 1.1, cy - 1.1, cx + 1.1, cy + 1.1), fill=PAL["mustard"])
    dec.save(os.path.join(out_dir, "decals.png"), optimize=True)
    layout["decals"] = {"texture": "decals.png", "count": n_decals}
    print("  terrain/decals.png")

    with open(os.path.join(out_dir, "terrain_layout.json"), "w") as fh:
        json.dump(layout, fh, indent=2)
    print("  terrain/terrain_layout.json")

"""Shared helpers for the AFTERBELL art generator.

Every image is drawn on a supersampled canvas (SS x the final size) and
downsampled with a Lanczos filter. That gives the soft, anti-aliased,
flat-illustrated look the art direction calls for (see docs/ASSETS.md),
and it keeps every asset reproducible from source: the same seed always
produces the same PNG.
"""
from __future__ import annotations

import math
import os
import random
from typing import Iterable, Tuple

from PIL import Image, ImageDraw, ImageFilter

SS = 4  # supersampling factor

Color = Tuple[int, int, int, int]

# ---------------------------------------------------------------------------
# Palette. One curated palette for the whole game keeps the world coherent:
# warm brick and mustard against cool slate and teal, late-autumn greens.
# ---------------------------------------------------------------------------
PAL = {
    "outline": (38, 34, 44, 255),
    "outline_soft": (58, 52, 64, 255),
    "shadow": (20, 18, 30, 90),
    "grass_a": (104, 148, 74, 255),
    "grass_b": (92, 136, 66, 255),
    "grass_c": (118, 160, 82, 255),
    "grass_dark": (70, 112, 56, 255),
    "grass_light": (150, 186, 98, 255),
    "dirt": (156, 118, 82, 255),
    "dirt_dark": (128, 94, 64, 255),
    "dirt_light": (182, 146, 104, 255),
    "paver": (196, 184, 160, 255),
    "paver_dark": (160, 148, 126, 255),
    "paver_light": (220, 210, 188, 255),
    "curb": (136, 128, 116, 255),
    "asphalt": (78, 82, 92, 255),
    "asphalt_light": (98, 102, 112, 255),
    "asphalt_dark": (62, 64, 74, 255),
    "line_paint": (232, 220, 180, 255),
    "track": (170, 84, 64, 255),
    "track_light": (192, 104, 80, 255),
    "brick": (156, 74, 58, 255),
    "brick_dark": (122, 56, 46, 255),
    "brick_light": (184, 98, 76, 255),
    "mortar": (196, 170, 150, 255),
    "plaster": (226, 214, 190, 255),
    "plaster_dark": (190, 176, 150, 255),
    "slate": (64, 76, 96, 255),
    "slate_dark": (46, 54, 72, 255),
    "slate_light": (88, 102, 124, 255),
    "teal": (47, 127, 122, 255),
    "teal_dark": (32, 94, 92, 255),
    "mustard": (217, 164, 65, 255),
    "mustard_dark": (180, 128, 44, 255),
    "wood": (140, 98, 62, 255),
    "wood_dark": (104, 70, 44, 255),
    "wood_light": (170, 126, 84, 255),
    "iron": (52, 56, 64, 255),
    "iron_light": (90, 96, 108, 255),
    "glass": (150, 192, 206, 255),
    "glass_dark": (96, 136, 156, 255),
    "glass_shine": (222, 240, 244, 255),
    "leaf_a": (86, 132, 62, 255),
    "leaf_b": (110, 154, 70, 255),
    "leaf_dark": (60, 98, 50, 255),
    "leaf_autumn": (208, 128, 52, 255),
    "leaf_autumn_b": (226, 166, 70, 255),
    "leaf_autumn_dark": (160, 86, 40, 255),
    "bark": (102, 74, 54, 255),
    "bark_dark": (74, 52, 40, 255),
    "white": (246, 244, 238, 255),
    "cream": (240, 228, 200, 255),
    "paper": (238, 232, 214, 255),
    "red": (196, 70, 60, 255),
    "flower_a": (232, 110, 120, 255),
    "flower_b": (244, 214, 96, 255),
    "flower_c": (170, 140, 220, 255),
}


def ensure_dir(path: str) -> None:
    os.makedirs(path, exist_ok=True)


def canvas(w: int, h: int, fill: Color = (0, 0, 0, 0)) -> Tuple[Image.Image, ImageDraw.ImageDraw]:
    """Return a supersampled RGBA canvas for a final image of w x h pixels."""
    img = Image.new("RGBA", (w * SS, h * SS), fill)
    return img, ImageDraw.Draw(img)


def finish(img: Image.Image, w: int, h: int) -> Image.Image:
    """Downsample a supersampled canvas to its final size."""
    return img.resize((w, h), Image.LANCZOS)


def s(v: float) -> int:
    """Scale a final-pixel coordinate onto the supersampled canvas."""
    return int(round(v * SS))


def box(x0: float, y0: float, x1: float, y1: float) -> Tuple[int, int, int, int]:
    return (s(x0), s(y0), s(x1), s(y1))


def shade(c: Color, f: float) -> Color:
    """Lighten (f>1) or darken (f<1) a colour, preserving alpha."""
    return (
        max(0, min(255, int(c[0] * f))),
        max(0, min(255, int(c[1] * f))),
        max(0, min(255, int(c[2] * f))),
        c[3],
    )


def mix(a: Color, b: Color, t: float) -> Color:
    return tuple(int(a[i] + (b[i] - a[i]) * t) for i in range(4))  # type: ignore[return-value]


def gray(v: int, a: int = 255) -> Color:
    return (v, v, v, a)


def ellipse(d: ImageDraw.ImageDraw, x0, y0, x1, y1, fill, outline=None, width=1.0):
    d.ellipse(box(x0, y0, x1, y1), fill=fill, outline=outline, width=max(1, s(width)) if outline else 0)


def rrect(d: ImageDraw.ImageDraw, x0, y0, x1, y1, r, fill, outline=None, width=1.0):
    if x1 - x0 <= 0 or y1 - y0 <= 0:
        return
    d.rounded_rectangle(box(x0, y0, x1, y1), radius=s(r), fill=fill, outline=outline,
                        width=max(1, s(width)) if outline else 0)


def poly(d: ImageDraw.ImageDraw, pts: Iterable[Tuple[float, float]], fill, outline=None, width=1.0):
    pts = [(s(x), s(y)) for x, y in pts]
    d.polygon(pts, fill=fill, outline=outline, width=max(1, s(width)) if outline else 0)


def line(d: ImageDraw.ImageDraw, pts, fill, width=1.0):
    d.line([(s(x), s(y)) for x, y in pts], fill=fill, width=max(1, s(width)), joint="curve")


def soft_shadow(w: int, h: int, rx: float, ry: float, alpha: int = 90) -> Image.Image:
    """An elliptical blurred ground shadow, final resolution."""
    img = Image.new("RGBA", (w, h), (0, 0, 0, 0))
    d = ImageDraw.Draw(img)
    cx, cy = w / 2, h / 2
    d.ellipse((cx - rx, cy - ry, cx + rx, cy + ry), fill=(20, 18, 30, alpha))
    return img.filter(ImageFilter.GaussianBlur(radius=max(1.0, ry * 0.35)))


def seeded(name: str) -> random.Random:
    """A deterministic RNG per asset name, so builds are reproducible."""
    h = 0
    for ch in name:
        h = (h * 131 + ord(ch)) & 0xFFFFFFFF
    return random.Random(h)


def value_noise(w: int, h: int, cell: int, rng: random.Random, tile: bool = True):
    """Tileable smooth value noise in [0,1] as a list of rows."""
    gw, gh = max(1, w // cell), max(1, h // cell)
    grid = [[rng.random() for _ in range(gw)] for _ in range(gh)]
    out = []
    for y in range(h):
        row = []
        gy = y / cell
        y0 = int(math.floor(gy)) % gh
        y1 = (y0 + 1) % gh if tile else min(y0 + 1, gh - 1)
        ty = gy - math.floor(gy)
        ty = ty * ty * (3 - 2 * ty)
        for x in range(w):
            gx = x / cell
            x0 = int(math.floor(gx)) % gw
            x1 = (x0 + 1) % gw if tile else min(x0 + 1, gw - 1)
            tx = gx - math.floor(gx)
            tx = tx * tx * (3 - 2 * tx)
            a = grid[y0][x0] + (grid[y0][x1] - grid[y0][x0]) * tx
            b = grid[y1][x0] + (grid[y1][x1] - grid[y1][x0]) * tx
            row.append(a + (b - a) * ty)
        out.append(row)
    return out

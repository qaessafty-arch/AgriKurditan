"""HUD icons: white glyphs on transparent backgrounds, tinted in-game."""
from __future__ import annotations

import os

from common import canvas, ellipse, finish, line, poly, rrect

W = (255, 255, 255, 255)
SZ = 96


def _run(d):
    ellipse(d, 54, 10, 70, 26, W)
    line(d, [(56, 30), (44, 56)], W, 9)
    line(d, [(54, 36), (70, 46), (80, 40)], W, 7)
    line(d, [(52, 36), (36, 40), (26, 52)], W, 7)
    line(d, [(44, 56), (60, 68), (56, 86)], W, 8)
    line(d, [(44, 56), (32, 70), (16, 72)], W, 8)


def _sneak(d):
    ellipse(d, 56, 24, 72, 40, W)
    line(d, [(58, 44), (40, 60)], W, 9)
    line(d, [(54, 48), (70, 60)], W, 7)
    line(d, [(40, 60), (56, 74), (66, 84)], W, 8)
    line(d, [(40, 60), (26, 78), (16, 82)], W, 8)


def _hand(d):
    for i, h in enumerate((30, 22, 24, 32)):
        x = 30 + i * 11
        rrect(d, x, h, x + 9, 62, 4.5, W)
    poly(d, [(28, 56), (14, 42), (10, 48), (28, 76)], W)
    rrect(d, 26, 50, 74, 84, 14, W)


def _pause(d):
    rrect(d, 26, 20, 40, 76, 4, W)
    rrect(d, 56, 20, 70, 76, 4, W)


def _door(d):
    rrect(d, 26, 12, 70, 86, 4, None, W, 6)
    poly(d, [(30, 16), (58, 24), (58, 84), (30, 82)], W)
    ellipse(d, 50, 48, 56, 54, (0, 0, 0, 0))


def _talk(d):
    rrect(d, 12, 16, 84, 64, 16, W)
    poly(d, [(26, 60), (22, 82), (46, 62)], W)
    for x in (32, 48, 64):
        ellipse(d, x - 5, 35, x + 5, 45, (0, 0, 0, 0))


def _read(d):
    poly(d, [(10, 22), (46, 28), (46, 80), (10, 74)], W)
    poly(d, [(86, 22), (50, 28), (50, 80), (86, 74)], W)


def _sit(d):
    rrect(d, 26, 12, 36, 84, 3, W)
    rrect(d, 26, 46, 74, 56, 3, W)
    rrect(d, 64, 50, 74, 84, 3, W)


def _gear(d):
    import math
    cx, cy = 48, 48
    for k in range(8):
        a = k * math.tau / 8
        x, y = cx + math.cos(a) * 32, cy + math.sin(a) * 32
        ellipse(d, x - 9, y - 9, x + 9, y + 9, W)
    ellipse(d, cx - 30, cy - 30, cx + 30, cy + 30, W)
    ellipse(d, cx - 12, cy - 12, cx + 12, cy + 12, (0, 0, 0, 0))


ICONS = {"run": _run, "sneak": _sneak, "hand": _hand, "pause": _pause, "door": _door,
         "talk": _talk, "read": _read, "sit": _sit, "gear": _gear}


def build(out_dir: str) -> None:
    os.makedirs(out_dir, exist_ok=True)
    for name, fn in ICONS.items():
        img, d = canvas(SZ, SZ)
        fn(d)
        finish(img, SZ, SZ).save(os.path.join(out_dir, f"icon_{name}.png"), optimize=True)
        print(f"  ui/icon_{name}.png")

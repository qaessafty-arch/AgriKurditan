"""World props (trees, benches, fences, signs ...) and buildings.

Every prop image is anchored at its ground contact point; the anchor is
written to props_layout.json as `origin` so the game can y-sort props with
characters correctly. Collision footprints and interactions live in the game
data (game/data/props.json), not here: art and gameplay stay decoupled.

Buildings are generated from game/data/buildings.json, the same file the game
reads for footprints and door positions, so the art cannot drift from the
gameplay geometry.
"""
from __future__ import annotations

import json
import math
import os

from PIL import Image, ImageDraw, ImageFont

from common import (PAL, canvas, ellipse, finish, line, mix, poly, rrect, s,
                    seeded, shade)

OUT = PAL["outline"]
W1 = 1.2
T = 64


def _font(size):
    try:
        return ImageFont.load_default(size=size)
    except TypeError:  # very old Pillow
        return ImageFont.load_default()


# ---------------------------------------------------------------------------
# Vegetation
# ---------------------------------------------------------------------------
def tree(kind: str):
    w, h = (176, 216) if kind != "pine" else (128, 216)
    img, d = canvas(w, h)
    rng = seeded("tree_" + kind)
    cx, base = w / 2, h - 10
    # ground shadow
    ellipse(d, cx - 44, base - 12, cx + 44, base + 8, PAL["shadow"])
    # trunk
    poly(d, [(cx - 9, base), (cx - 6, base - 70), (cx + 6, base - 70), (cx + 9, base)], PAL["bark"], OUT, W1)
    poly(d, [(cx + 1, base - 2), (cx + 3, base - 66), (cx + 6, base - 66), (cx + 8, base - 2)], PAL["bark_dark"])
    if kind == "pine":
        tiers = 4
        for i in range(tiers):
            ty = base - 50 - i * 34
            half = 50 - i * 9
            col = mix(PAL["leaf_dark"], PAL["leaf_a"], i / tiers)
            poly(d, [(cx - half, ty), (cx, ty - 62), (cx + half, ty)], col, OUT, W1)
            poly(d, [(cx - half + 8, ty - 4), (cx - 4, ty - 52), (cx - half * 0.3, ty - 6)], shade(col, 1.15))
    else:
        if kind == "oak":
            dark, mid, light = PAL["leaf_dark"], PAL["leaf_a"], PAL["leaf_b"]
        else:
            dark, mid, light = PAL["leaf_autumn_dark"], PAL["leaf_autumn"], PAL["leaf_autumn_b"]
        blobs = []
        for _ in range(11):
            a = rng.random() * math.tau
            r = rng.random() * 34
            blobs.append((cx + math.cos(a) * r * 1.25, base - 118 + math.sin(a) * r * 0.85, 26 + rng.random() * 12))
        for bx, by, r in blobs:  # outline pass
            ellipse(d, bx - r - 1.3, by - r - 1.3, bx + r + 1.3, by + r + 1.3, OUT)
        for bx, by, r in blobs:
            ellipse(d, bx - r, by - r, bx + r, by + r, dark)
        for bx, by, r in blobs:
            ellipse(d, bx - r * 0.85, by - r * 0.95, bx + r * 0.7, by + r * 0.5, mid)
        for bx, by, r in blobs[:6]:
            ellipse(d, bx - r * 0.6, by - r * 0.8, bx + r * 0.1, by - r * 0.1, light)
    return finish(img, w, h), (w // 2, h - 10)


def bush(flowers: bool):
    w, h = 80, 64
    img, d = canvas(w, h)
    rng = seeded("bush" + str(flowers))
    ellipse(d, 6, 44, 74, 62, PAL["shadow"])
    blobs = [(22, 38, 17), (40, 30, 20), (58, 38, 17), (32, 44, 15), (50, 44, 15)]
    for bx, by, r in blobs:
        ellipse(d, bx - r - 1.2, by - r - 1.2, bx + r + 1.2, by + r + 1.2, OUT)
    for bx, by, r in blobs:
        ellipse(d, bx - r, by - r, bx + r, by + r, PAL["leaf_a"])
    for bx, by, r in blobs:
        ellipse(d, bx - r * 0.7, by - r * 0.85, bx + r * 0.2, by - r * 0.1, PAL["leaf_b"])
    if flowers:
        for _ in range(9):
            fx, fy = 16 + rng.random() * 48, 18 + rng.random() * 28
            ellipse(d, fx - 2.4, fy - 2.4, fx + 2.4, fy + 2.4, PAL["flower_a"])
            ellipse(d, fx - 0.8, fy - 0.8, fx + 0.8, fy + 0.8, PAL["flower_b"])
    return finish(img, w, h), (w // 2, 56)


def hedge(direction: str):
    if direction == "h":
        w, h = 64, 72
        img, d = canvas(w, h)
        rrect(d, -2, 22, 66, 66, 6, PAL["leaf_dark"], OUT, W1)
        rrect(d, -2, 22, 66, 44, 6, PAL["leaf_a"])
        for i in range(5):
            ellipse(d, i * 14 - 2, 24, i * 14 + 12, 34, PAL["leaf_b"])
        return finish(img, w, h), (32, 64)
    w, h = 40, 96
    img, d = canvas(w, h)
    rrect(d, 4, -2, 36, 90, 6, PAL["leaf_dark"], OUT, W1)
    rrect(d, 4, -2, 36, 70, 6, PAL["leaf_a"])
    for i in range(6):
        ellipse(d, 8, i * 12, 20, i * 12 + 10, PAL["leaf_b"])
    return finish(img, w, h), (20, 88)


# ---------------------------------------------------------------------------
# Street furniture
# ---------------------------------------------------------------------------
def bench():
    w, h = 136, 80
    img, d = canvas(w, h)
    ellipse(d, 8, 62, 128, 78, PAL["shadow"])
    for lx in (20, 112):
        rrect(d, lx - 4, 44, lx + 4, 72, 2, PAL["iron"], OUT, W1)
    rrect(d, 8, 14, 128, 34, 4, PAL["wood"], OUT, W1)        # backrest
    for i in range(3):
        line(d, [(12, 19 + i * 6), (124, 19 + i * 6)], PAL["wood_dark"], 1.0)
    rrect(d, 6, 38, 130, 54, 4, PAL["wood_light"], OUT, W1)  # seat
    line(d, [(10, 46), (126, 46)], PAL["wood_dark"], 1.0)
    for lx in (20, 112):
        rrect(d, lx - 3, 30, lx + 3, 42, 1.5, PAL["iron"], OUT, W1)
    return finish(img, w, h), (68, 70)


def lamp_post():
    w, h = 48, 168
    img, d = canvas(w, h)
    ellipse(d, 10, 152, 38, 164, PAL["shadow"])
    rrect(d, 18, 150, 30, 160, 2, PAL["iron"], OUT, W1)
    rrect(d, 21, 30, 27, 154, 2, PAL["iron"], OUT, W1)
    poly(d, [(12, 30), (24, 8), (36, 30)], PAL["iron"], OUT, W1)
    rrect(d, 14, 28, 34, 42, 3, PAL["cream"], OUT, W1)
    line(d, [(24, 30), (24, 40)], PAL["iron_light"], 1)
    return finish(img, w, h), (24, 158)


def fence(kind: str):
    """Iron railing. h: runs left-right; v: runs top-bottom."""
    if kind == "h":
        w, h = 64, 72
        img, d = canvas(w, h)
        line(d, [(0, 36), (64, 36)], PAL["iron"], 3)
        line(d, [(0, 58), (64, 58)], PAL["iron"], 3)
        for i in range(8):
            x = 4 + i * 8
            line(d, [(x, 64), (x, 30)], PAL["iron"], 2)
            poly(d, [(x - 2, 31), (x, 25), (x + 2, 31)], PAL["iron"])
        rrect(d, -3, 20, 5, 66, 2, PAL["brick"], OUT, W1)
        rrect(d, -4, 17, 6, 22, 1, PAL["plaster"], OUT, W1)
        return finish(img, w, h), (32, 64)
    w, h = 24, 96
    img, d = canvas(w, h)
    line(d, [(10, -4), (10, 86)], PAL["iron"], 3)
    line(d, [(14, -4), (14, 86)], PAL["iron_light"], 1.4)
    for i in range(6):
        ellipse(d, 8, i * 16 - 1, 16, i * 16 + 4, PAL["iron"])
    return finish(img, w, h), (12, 88)


def gate(opened: bool):
    w, h = 128, 80
    img, d = canvas(w, h)
    for px in (4, 124):
        rrect(d, px - 6, 12, px + 6, 74, 2, PAL["brick"], OUT, W1)
        rrect(d, px - 7, 8, px + 7, 14, 2, PAL["plaster"], OUT, W1)
    if not opened:
        for half in (0, 1):
            x0 = 10 + half * 54
            line(d, [(x0, 34), (x0 + 54, 34)], PAL["iron"], 3)
            line(d, [(x0, 66), (x0 + 54, 66)], PAL["iron"], 3)
            for i in range(7):
                x = x0 + 4 + i * 8
                line(d, [(x, 70), (x, 28 - (6 if 2 <= i <= 4 else 0))], PAL["iron"], 2)
        ellipse(d, 60, 44, 68, 52, PAL["mustard"], OUT, W1)
    else:
        for x0, sign in ((10, 1), (118, -1)):
            for i in range(3):
                x = x0 + sign * (2 + i * 4)
                line(d, [(x, 74), (x, 28)], PAL["iron"], 2)
            line(d, [(x0, 34), (x0 + sign * 12, 40)], PAL["iron"], 3)
    return finish(img, w, h), (64, 72)


def notice_board():
    w, h = 104, 120
    img, d = canvas(w, h)
    ellipse(d, 14, 104, 90, 118, PAL["shadow"])
    for px in (16, 88):
        rrect(d, px - 4, 40, px + 4, 112, 2, PAL["wood_dark"], OUT, W1)
    rrect(d, 6, 12, 98, 82, 5, PAL["wood"], OUT, W1)
    rrect(d, 12, 18, 92, 76, 3, (180, 150, 110, 255))  # cork
    rng = seeded("notices")
    for i, (x, y, ww, hh) in enumerate([(16, 22, 26, 30), (46, 24, 22, 22), (72, 21, 17, 34), (20, 56, 30, 17), (56, 50, 30, 22)]):
        col = [PAL["paper"], PAL["cream"], (210, 230, 240, 255), PAL["paper"], (246, 222, 170, 255)][i]
        rrect(d, x, y, x + ww, y + hh, 1, col, OUT, 0.8)
        for k in range(3):
            line(d, [(x + 3, y + 6 + k * 5), (x + ww - 3 - rng.random() * 6, y + 6 + k * 5)], PAL["outline_soft"], 0.7)
        ellipse(d, x + ww / 2 - 1.6, y - 1, x + ww / 2 + 1.6, y + 2.2, PAL["red"])
    poly(d, [(2, 14), (52, 2), (102, 14)], PAL["slate"], OUT, W1)
    return finish(img, w, h), (52, 110)


def trash_bin():
    w, h = 44, 60
    img, d = canvas(w, h)
    ellipse(d, 4, 48, 40, 58, PAL["shadow"])
    rrect(d, 8, 16, 36, 54, 4, PAL["teal"], OUT, W1)
    for i in range(3):
        line(d, [(14 + i * 8, 22), (14 + i * 8, 50)], PAL["teal_dark"], 1.2)
    rrect(d, 5, 10, 39, 18, 3, PAL["teal_dark"], OUT, W1)
    return finish(img, w, h), (22, 54)


def bike_rack():
    w, h = 136, 64
    img, d = canvas(w, h)
    ellipse(d, 6, 48, 130, 62, PAL["shadow"])
    for i in range(5):
        x = 16 + i * 26
        d.arc((s(x - 9), s(18), s(x + 9), s(56)), 180, 360, fill=PAL["iron"], width=s(3))
        line(d, [(x - 9, 37), (x - 9, 56)], PAL["iron"], 3)
        line(d, [(x + 9, 37), (x + 9, 56)], PAL["iron"], 3)
    line(d, [(4, 56), (132, 56)], PAL["iron_light"], 2)
    return finish(img, w, h), (68, 56)


def picnic_table():
    w, h = 136, 96
    img, d = canvas(w, h)
    ellipse(d, 6, 70, 130, 92, PAL["shadow"])
    rrect(d, 4, 20, 132, 32, 3, PAL["wood"], OUT, W1)          # back bench
    for lx in (26, 110):
        rrect(d, lx - 4, 40, lx + 4, 82, 2, PAL["wood_dark"], OUT, W1)
    rrect(d, 8, 34, 128, 64, 4, PAL["wood_light"], OUT, W1)    # table top
    for i in range(1, 4):
        line(d, [(8, 34 + i * 7.5), (128, 34 + i * 7.5)], PAL["wood"], 1)
    rrect(d, 4, 70, 132, 82, 3, PAL["wood"], OUT, W1)          # front bench
    return finish(img, w, h), (68, 84)


def flag_pole():
    w, h = 72, 232
    img, d = canvas(w, h)
    ellipse(d, 16, 214, 56, 228, PAL["shadow"])
    rrect(d, 20, 212, 52, 224, 3, PAL["plaster_dark"], OUT, W1)
    rrect(d, 34, 12, 38, 216, 1.5, PAL["iron_light"], OUT, 0.9)
    ellipse(d, 32, 6, 40, 14, PAL["mustard"], OUT, W1)
    poly(d, [(38, 18), (70, 24), (66, 40), (38, 46)], PAL["teal"], OUT, W1)
    poly(d, [(38, 30), (68, 33), (67, 37), (38, 38)], PAL["mustard"])
    return finish(img, w, h), (36, 220)


def vending_machine():
    w, h = 72, 120
    img, d = canvas(w, h)
    ellipse(d, 4, 104, 68, 118, PAL["shadow"])
    rrect(d, 6, 8, 66, 112, 5, PAL["red"], OUT, W1)
    rrect(d, 12, 16, 46, 84, 3, PAL["glass_dark"], OUT, 0.9)
    rng = seeded("vend")
    cols = [PAL["mustard"], PAL["teal"], PAL["white"], PAL["flower_c"], PAL["leaf_b"]]
    for r in range(4):
        for c in range(3):
            x, y = 16 + c * 10, 20 + r * 16
            rrect(d, x, y, x + 7, y + 11, 1.5, cols[int(rng.random() * len(cols))])
    poly(d, [(14, 18), (22, 18), (14, 40)], (255, 255, 255, 60))
    rrect(d, 50, 20, 62, 46, 2, PAL["iron"])
    rrect(d, 12, 90, 46, 102, 2, PAL["iron"], OUT, 0.9)
    rrect(d, 52, 52, 60, 58, 1.5, PAL["mustard"])
    return finish(img, w, h), (36, 110)


def basketball_hoop():
    w, h = 96, 200
    img, d = canvas(w, h)
    ellipse(d, 24, 182, 72, 196, PAL["shadow"])
    rrect(d, 44, 40, 52, 190, 2, PAL["iron"], OUT, W1)
    rrect(d, 16, 8, 80, 52, 3, PAL["white"], OUT, W1)
    rrect(d, 36, 22, 60, 44, 1, None, PAL["red"], 1.6)
    d.ellipse((s(37), s(46), s(59), s(54)), outline=PAL["red"], width=s(2.4))
    for i in range(5):
        x = 39 + i * 4.5
        line(d, [(x, 50), (40 + i * 4, 64)], PAL["white"], 0.9)
    return finish(img, w, h), (48, 190)


PROPS = {
    "tree_oak": lambda: tree("oak"),
    "tree_autumn": lambda: tree("autumn"),
    "tree_pine": lambda: tree("pine"),
    "bush": lambda: bush(False),
    "bush_flower": lambda: bush(True),
    "hedge_h": lambda: hedge("h"),
    "hedge_v": lambda: hedge("v"),
    "bench": bench,
    "lamp_post": lamp_post,
    "fence_h": lambda: fence("h"),
    "fence_v": lambda: fence("v"),
    "gate_closed": lambda: gate(False),
    "gate_open": lambda: gate(True),
    "notice_board": notice_board,
    "trash_bin": trash_bin,
    "bike_rack": bike_rack,
    "picnic_table": picnic_table,
    "flag_pole": flag_pole,
    "vending_machine": vending_machine,
    "basketball_hoop": basketball_hoop,
}


# ---------------------------------------------------------------------------
# Buildings
# ---------------------------------------------------------------------------
WALLS = {
    "brick": ("brick", "brick_dark", "brick_light"),
    "plaster": ("plaster", "plaster_dark", "white"),
    "teal": ("teal", "teal_dark", "glass"),
}
ROOFS = {
    "slate": ("slate", "slate_dark", "slate_light"),
    "teal": ("teal", "teal_dark", "glass"),
    "red": ("brick_dark", "outline_soft", "brick"),
}


def building(spec_id: str, spec: dict):
    wt, dt, wall_t = spec["w"], spec["d"], spec["wall_h"]
    roof_vis = spec.get("roof_vis", 0.6)  # roofs are foreshortened in 3/4 view
    w, h = int(wt * T), int((dt * roof_vis + wall_t) * T)
    pad_top = int(spec.get("extra_top", 0) * T)
    H = h + pad_top
    img, d = canvas(w, H)
    rng = seeded("bld_" + spec_id)
    wall, wall_dark, wall_light = (PAL[c] for c in WALLS[spec.get("wall", "brick")])
    roof, roof_dark, roof_light = (PAL[c] for c in ROOFS[spec.get("roof", "slate")])
    roof_h = dt * roof_vis * T
    wall_top = pad_top + roof_h
    bottom = H

    # --- front wall --------------------------------------------------------
    rrect(d, 0, wall_top - 6, w, bottom, 0, wall, OUT, W1)
    if spec.get("wall", "brick") == "brick":
        course = 8
        y = wall_top
        row = 0
        while y < bottom - 10:
            off = (row % 2) * 12
            line(d, [(1, y), (w - 1, y)], shade(wall_dark, 1.05), 0.7)
            x = off
            while x < w:
                line(d, [(x, y), (x, y + course)], shade(wall_dark, 1.05), 0.7)
                x += 24
            y += course
            row += 1
    else:
        for i in range(int(w // 32) + 1):
            line(d, [(i * 32, wall_top), (i * 32, bottom - 10)], shade(wall, 0.96), 0.6)
    # foundation & cornice
    rrect(d, 0, bottom - 12, w, bottom, 0, PAL["plaster_dark"], OUT, W1)
    rrect(d, -1, wall_top - 2, w + 1, wall_top + 7, 0, wall_light if spec.get("wall") != "brick" else PAL["plaster"], OUT, W1)

    floors = spec.get("floors", 1)
    usable = (bottom - 12) - (wall_top + 7)
    floor_h = usable / floors
    doors = spec.get("doors", [])

    def in_door(x0, x1):
        for dr in doors:
            dx0, dx1 = dr["x"] * T, (dr["x"] + dr["w"]) * T
            if x1 > dx0 - 6 and x0 < dx1 + 6:
                return True
        return False

    win_w = spec.get("window_w", 26)
    spacing = spec.get("window_spacing", 64)
    for fl in range(floors):
        fy0 = wall_top + 7 + fl * floor_h
        wy0, wy1 = fy0 + floor_h * 0.2, fy0 + floor_h * 0.78
        if fl > 0:
            line(d, [(0, fy0), (w, fy0)], wall_light if spec.get("wall") != "brick" else PAL["plaster"], 2.5)
        x = spacing / 2
        while x < w - 8:
            x0, x1 = x - win_w / 2, x + win_w / 2
            if not (fl == floors - 1 and in_door(x0, x1)):
                rrect(d, x0 - 2, wy0 - 2, x1 + 2, wy1 + 4, 2, PAL["plaster"], OUT, W1)
                rrect(d, x0, wy0, x1, wy1, 1, PAL["glass_dark"], OUT, 0.8)
                poly(d, [(x0 + 2, wy0 + 2), (x0 + win_w * 0.45, wy0 + 2), (x0 + 2, wy0 + (wy1 - wy0) * 0.6)], PAL["glass"])
                line(d, [(x, wy0), (x, wy1)], PAL["plaster"], 1.4)
                line(d, [(x0, (wy0 + wy1) / 2), (x1, (wy0 + wy1) / 2)], PAL["plaster"], 1.4)
                if rng.random() < 0.25:  # a lit window, a hint of life
                    rrect(d, x0 + 1.5, (wy0 + wy1) / 2 + 1.5, x - 1.5, wy1 - 1.5, 0.5, PAL["mustard"])
            x += spacing

    for dr in doors:
        dx0, dx1 = dr["x"] * T + 6, (dr["x"] + dr["w"]) * T - 6
        dy0 = bottom - 12 - min(floor_h * 0.92, 84)
        rrect(d, dx0 - 6, dy0 - 8, dx1 + 6, bottom - 10, 4, PAL["plaster"], OUT, W1)
        rrect(d, dx0, dy0, dx1, bottom - 10, 2, PAL["teal_dark"] if dr.get("style") != "wood" else PAL["wood"], OUT, W1)
        mid = (dx0 + dx1) / 2
        line(d, [(mid, dy0), (mid, bottom - 10)], OUT, 1.2)
        for px in (mid - 4, mid + 4):
            ellipse(d, px - 1.6, (dy0 + bottom) / 2 - 1.6, px + 1.6, (dy0 + bottom) / 2 + 1.6, PAL["mustard"])
        rrect(d, dx0 + 4, dy0 + 5, mid - 4, dy0 + 26, 1, PAL["glass_dark"])
        rrect(d, mid + 4, dy0 + 5, dx1 - 4, dy0 + 26, 1, PAL["glass_dark"])
        # steps
        rrect(d, dx0 - 10, bottom - 10, dx1 + 10, bottom - 2, 1, PAL["paver_light"], OUT, 0.9)

    # --- roof ---------------------------------------------------------------
    ry0, ry1 = pad_top, pad_top + roof_h
    ridge = ry0 + roof_h * 0.32
    poly(d, [(-2, ridge), (w + 2, ridge), (w + 2, ry0 + 4), (-2, ry0 + 4)], roof_light, OUT, W1)
    poly(d, [(-4, ry1 + 2), (w + 4, ry1 + 2), (w + 2, ridge), (-2, ridge)], roof, OUT, W1)
    for _ in range(int(w * roof_h / 900)):  # weathered tiles break up the roof
        tx, ty = rng.random() * (w - 18), ridge + 4 + rng.random() * (ry1 - ridge - 14)
        tx -= tx % 9
        rrect(d, tx, ty - ty % 10 + (ridge % 10), tx + 9, ty - ty % 10 + (ridge % 10) + 10, 0,
              shade(roof, 0.9 + rng.random() * 0.25))
    rows = int((ry1 - ridge) // 10)
    for i in range(1, rows + 1):
        y = ridge + i * 10
        line(d, [(-2, y), (w + 2, y)], roof_dark, 1.0)
        off = (i % 2) * 9
        for x in range(off, w, 18):
            line(d, [(x, y - 10), (x, y)], shade(roof_dark, 1.1), 0.6)
    line(d, [(-2, ridge), (w + 2, ridge)], roof_light, 2.4)
    rrect(d, -4, ry1 - 2, w + 4, ry1 + 4, 1, roof_dark, OUT, W1)
    # eave shadow on the wall
    rrect(d, 0, ry1 + 4, w, ry1 + 10, 0, (20, 18, 30, 70))

    # chimneys / cupola
    for cx in spec.get("chimneys", []):
        x = cx * T
        rrect(d, x - 10, ry0 - 18, x + 10, ridge + 8, 2, wall, OUT, W1)
        rrect(d, x - 12, ry0 - 22, x + 12, ry0 - 15, 1, PAL["plaster_dark"], OUT, W1)
    if spec.get("cupola"):
        cx = w / 2
        rrect(d, cx - 26, ry0 - 40, cx + 26, ridge + 10, 3, PAL["plaster"], OUT, W1)
        ellipse(d, cx - 15, ry0 - 30, cx + 15, ry0, PAL["cream"], OUT, W1)  # clock face
        line(d, [(cx, ry0 - 15), (cx, ry0 - 26)], OUT, 1.6)
        line(d, [(cx, ry0 - 15), (cx + 8, ry0 - 12)], OUT, 1.6)
        poly(d, [(cx - 32, ry0 - 40), (cx, ry0 - 76), (cx + 32, ry0 - 40)], roof, OUT, W1)
        line(d, [(cx, ry0 - 76), (cx, ry0 - 90)], PAL["iron"], 1.5)
        poly(d, [(cx, ry0 - 90), (cx + 12, ry0 - 86), (cx, ry0 - 82)], PAL["mustard"])

    # sign above the main door
    if spec.get("sign"):
        text = spec["sign"]
        font = _font(s(11))
        tw = d.textlength(text, font=font) / 4
        sx = spec.get("sign_x", wt / 2) * T
        sy = wall_top + 12
        rrect(d, sx - tw / 2 - 8, sy, sx + tw / 2 + 8, sy + 18, 3, PAL["teal_dark"], OUT, W1)
        d.text((s(sx - tw / 2), s(sy + 3)), text, font=font, fill=PAL["cream"])
    return finish(img, w, H), (0, H)


def build(out_dir: str, buildings_json: str) -> None:
    os.makedirs(out_dir, exist_ok=True)
    layout = {}
    for name, fn in PROPS.items():
        img, origin = fn()
        img.save(os.path.join(out_dir, f"{name}.png"), optimize=True)
        layout[name] = {"texture": f"{name}.png", "size": list(img.size), "origin": list(origin)}
        print(f"  props/{name}.png")
    with open(buildings_json) as fh:
        specs = json.load(fh)
    for bid, spec in specs.items():
        if bid.startswith("_"):
            continue
        img, origin = building(bid, spec)
        img.save(os.path.join(out_dir, f"building_{bid}.png"), optimize=True)
        layout["building_" + bid] = {"texture": f"building_{bid}.png", "size": list(img.size), "origin": list(origin)}
        print(f"  props/building_{bid}.png")
    with open(os.path.join(out_dir, "props_layout.json"), "w") as fh:
        json.dump(layout, fh, indent=2)
    print("  props/props_layout.json")

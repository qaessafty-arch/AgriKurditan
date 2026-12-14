"""Paper-doll character sprite sheets.

A character is a stack of layer sheets that share one frame layout:

    shoes, legs, torso, body (skin), face, hair_<style>

Every layer except `face` is drawn in neutral greys so the game can tint it
at runtime (Sprite2D.modulate multiplies). One set of sheets therefore
serves the player's customisation and every NPC's outfit.

The frame layout is written to character_layout.json, which the game reads,
so the generator and the runtime rig can never disagree about rows/frames.
"""
from __future__ import annotations

import json
import math
import os
from typing import Dict, Tuple

from PIL import Image, ImageChops, ImageDraw

from common import SS, box, canvas, ellipse, finish, gray, line, poly, rrect, s

FW, FH = 64, 96          # frame size in final pixels
COLS = 8                 # frames per row
GROUND = 92              # y of the feet in the frame
DIRS = ["down", "up", "side"]
ANIMS = [                 # name, frames, fps, loop
    ("idle", 4, 4, True),
    ("walk", 8, 10, True),
    ("run", 8, 14, True),
    ("sneak", 8, 8, True),
    ("sit", 1, 1, True),
]
HAIR_STYLES = ["short", "long", "spiky", "bun", "buzz", "curly"]

OUT = gray(64)           # outline (tinted by the layer colour at runtime)
OUTW = 1.1


# ---------------------------------------------------------------------------
# Poses
# ---------------------------------------------------------------------------
def pose(anim: str, f: int, n: int) -> Dict[str, float]:
    t = (f / n) * math.tau
    p = dict(bob=0.0, crouch=0.0, lean=0.0, swing=0.0, lift_l=0.0, lift_r=0.0,
             arm=0.0, arm_fwd=0.0, sit=0.0)
    if anim == "idle":
        p["bob"] = 0.6 if f in (1, 2) else 0.0
    elif anim in ("walk", "run", "sneak"):
        amp = {"walk": 1.0, "run": 1.6, "sneak": 0.7}[anim]
        sn = math.sin(t)
        p["swing"] = sn * 6.5 * amp
        p["lift_l"] = max(0.0, sn) * 3.2 * amp
        p["lift_r"] = max(0.0, -sn) * 3.2 * amp
        p["arm"] = -sn * 3.2 * amp
        p["bob"] = abs(math.cos(t)) * (1.2 if anim == "run" else 0.8)
        if anim == "run":
            p["lean"] = 2.5
            p["arm_fwd"] = 2.0
        if anim == "sneak":
            p["crouch"] = 6.0
            p["lean"] = 2.0
            p["arm_fwd"] = 4.0
    elif anim == "sit":
        p["sit"] = 1.0
        p["crouch"] = 10.0
    return p


# ---------------------------------------------------------------------------
# Layer painters. Each receives a supersampled draw context for one frame.
# ---------------------------------------------------------------------------
def _upper_y(p) -> float:
    return p["bob"] + p["crouch"]


def paint_shoes(d: ImageDraw.ImageDraw, direction: str, p) -> None:
    fill, sole = gray(215), gray(245)
    if p["sit"]:
        if direction == "down":
            for cx in (26, 38):
                ellipse(d, cx - 5.5, GROUND - 9, cx + 5.5, GROUND - 1, fill, OUT, OUTW)
        elif direction == "side":
            rrect(d, 40, GROUND - 7, 51, GROUND - 1, 3, fill, OUT, OUTW)
        return
    if direction in ("down", "up"):
        for cx, lift in ((27, p["lift_l"]), (37, p["lift_r"])):
            y = GROUND - lift
            rrect(d, cx - 5.5, y - 6, cx + 5.5, y, 3, fill, OUT, OUTW)
            if direction == "down":
                rrect(d, cx - 5, y - 2.2, cx + 5, y - 0.6, 1, sole)
    else:
        for sign, lift, tone in ((-1, p["lift_r"], 185), (1, p["lift_l"], 215)):
            fx = 32 + sign * p["swing"] + p["lean"] * 0.3
            y = GROUND - lift
            rrect(d, fx - 4, y - 6, fx + 7.5, y, 3, gray(tone), OUT, OUTW)


def paint_legs(d: ImageDraw.ImageDraw, direction: str, p) -> None:
    hip = 70 + p["crouch"] * 0.4
    if p["sit"]:
        if direction == "down":
            rrect(d, 20, hip, 44, hip + 10, 5, gray(225), OUT, OUTW)
            for cx in (26, 38):
                rrect(d, cx - 5, hip + 4, cx + 5, GROUND - 6, 4, gray(225), OUT, OUTW)
        elif direction == "up":
            rrect(d, 21, hip, 43, hip + 8, 4, gray(225), OUT, OUTW)
        else:
            rrect(d, 26, hip, 46, hip + 9, 4, gray(225), OUT, OUTW)
            rrect(d, 39, hip + 3, 47, GROUND - 5, 4, gray(225), OUT, OUTW)
        return
    if direction in ("down", "up"):
        bend = p["crouch"] * 0.5
        for cx, lift in ((27, p["lift_l"]), (37, p["lift_r"])):
            rrect(d, cx - 5, hip, cx + 5, GROUND - lift - 4 - bend * 0.2, 4, gray(225), OUT, OUTW)
        rrect(d, 21, hip - 1, 43, hip + 6, 4, gray(225))  # pelvis bridge, no outline
    else:
        for sign, lift, tone in ((-1, p["lift_r"], 195), (1, p["lift_l"], 225)):
            fx = 32 + sign * p["swing"] + p["lean"] * 0.3
            knee_x = 32 + sign * p["swing"] * 0.4 + p["crouch"] * 0.6
            knee_y = (hip + GROUND) / 2 - lift * 0.5
            line(d, [(32, hip + 2), (knee_x, knee_y), (fx + 1, GROUND - lift - 4)], OUT, 10.5)
            line(d, [(32, hip + 2), (knee_x, knee_y), (fx + 1, GROUND - lift - 4)], gray(tone), 8.3)


def _torso_box(direction: str, p) -> Tuple[float, float, float, float]:
    u = _upper_y(p)
    if direction == "side":
        lx = p["lean"]
        return (24 + lx, 46 + u, 41 + lx, 73 + u * 0.4)
    return (19, 46 + u, 45, 73 + u * 0.4)


def _hand_positions(direction: str, p):
    u = _upper_y(p)
    if direction == "side":
        lx = p["lean"]
        front = (33 + lx + p["arm"] * 1.4 + p["arm_fwd"], 66 + u - abs(p["arm"]) * 0.3 - p["arm_fwd"] * 0.6)
        back = (31 + lx - p["arm"] * 1.4 + p["arm_fwd"] * 0.5, 66 + u - abs(p["arm"]) * 0.3)
        return front, back
    if p["sit"]:
        return (20, 66 + u), (44, 66 + u)
    return (16.5, 65 + u + p["arm"]), (47.5, 65 + u - p["arm"])


def paint_torso(d: ImageDraw.ImageDraw, direction: str, p) -> None:
    x0, y0, x1, y1 = _torso_box(direction, p)
    base, shadow_tone, light = gray(232), gray(200), gray(250)
    if direction == "side":
        front, back = _hand_positions(direction, p)
        sh = (32.5 + p["lean"], y0 + 5)
        line(d, [sh, back], OUT, 8.6)
        line(d, [sh, back], gray(190), 6.4)
        rrect(d, x0, y0, x1, y1, 7, base, OUT, OUTW)
        rrect(d, x0 + 2, y1 - 7, x1 - 2, y1 - 1.5, 3, shadow_tone)
        line(d, [sh, front], OUT, 8.6)
        line(d, [sh, front], base, 6.4)
        poly(d, [(x1 - 6, y0 + 0.5), (x1 - 1.5, y0 + 1), (x1 - 4, y0 + 6)], light)
        return
    rrect(d, x0, y0, x1, y1, 8, base, OUT, OUTW)
    rrect(d, x0 + 2.5, y1 - 8, x1 - 2.5, y1 - 1.5, 4, shadow_tone)
    if direction == "down":
        # collar
        poly(d, [(26, y0 + 0.8), (32, y0 + 7), (38, y0 + 0.8)], light, OUT, 0.8)
        line(d, [(32, y0 + 7), (32, y1 - 4)], gray(205), 0.9)
    else:
        line(d, [(26, y0 + 3), (38, y0 + 3)], gray(210), 1.2)
    l_hand, r_hand = _hand_positions(direction, p)
    for sx, hand in ((x0 + 1.5, l_hand), (x1 - 1.5, r_hand)):
        line(d, [(sx, y0 + 5), (hand[0], hand[1] - 3)], OUT, 8.8)
        line(d, [(sx, y0 + 5), (hand[0], hand[1] - 3)], base, 6.6)


def _head_center(direction: str, p) -> Tuple[float, float]:
    u = _upper_y(p)
    if direction == "side":
        return (33 + p["lean"] * 1.2, 28 + u)
    return (32, 28 + u)


HEAD_RX, HEAD_RY = 17.5, 16.5


def paint_body(d: ImageDraw.ImageDraw, direction: str, p) -> None:
    skin, skin_shadow = gray(238), gray(212)
    cx, cy = _head_center(direction, p)
    # neck
    rrect(d, cx - 5.5, cy + 11, cx + 5.5, cy + 20, 3, skin_shadow, OUT, OUTW)
    # ears
    if direction == "down":
        for ex in (cx - HEAD_RX + 0.5, cx + HEAD_RX - 0.5):
            ellipse(d, ex - 3.5, cy - 1, ex + 3.5, cy + 6, skin, OUT, OUTW)
    elif direction == "side":
        ellipse(d, cx - 5, cy - 1, cx + 1, cy + 6, skin, OUT, OUTW)
    ellipse(d, cx - HEAD_RX, cy - HEAD_RY, cx + HEAD_RX, cy + HEAD_RY, skin, OUT, OUTW)
    # soft jaw shading
    ellipse(d, cx - HEAD_RX + 3, cy + 6, cx + HEAD_RX - 3, cy + HEAD_RY - 1, gray(226))
    if direction == "side":
        ellipse(d, cx + HEAD_RX - 3.5, cy + 1, cx + HEAD_RX + 1.5, cy + 6, skin, OUT, OUTW)  # nose
    # hands
    front, back = _hand_positions(direction, p)
    hands = [front] if direction == "side" else [front, back]
    for hx, hy in hands:
        ellipse(d, hx - 4.2, hy - 4.2, hx + 4.2, hy + 4.2, skin, OUT, OUTW)


def paint_face(d: ImageDraw.ImageDraw, direction: str, p) -> None:
    """Untinted: eyes, brows and mouth. Neutral expression."""
    if direction == "up":
        return
    cx, cy = _head_center(direction, p)
    ink = (40, 34, 46, 255)
    white = (255, 255, 255, 255)
    blush = (232, 120, 120, 70)
    if direction == "down":
        for ex in (cx - 6.5, cx + 6.5):
            ellipse(d, ex - 2.3, cy + 0.5, ex + 2.3, cy + 6, ink)
            ellipse(d, ex - 1.2, cy + 1.2, ex + 0.2, cy + 2.6, white)
            line(d, [(ex - 3, cy - 3.2), (ex + 2.6, cy - 3.6)], ink, 1.0)
        for bx in (cx - 10.5, cx + 10.5):
            ellipse(d, bx - 2.8, cy + 6.5, bx + 2.8, cy + 9, blush)
        line(d, [(cx - 2.4, cy + 10), (cx, cy + 10.8), (cx + 2.4, cy + 10)], ink, 1.0)
    else:
        ex = cx + 8.5
        ellipse(d, ex - 1.8, cy + 0.5, ex + 2.2, cy + 6, ink)
        ellipse(d, ex - 0.6, cy + 1.2, ex + 0.7, cy + 2.6, white)
        line(d, [(ex - 2.6, cy - 3.4), (ex + 2.8, cy - 3.0)], ink, 1.0)
        ellipse(d, ex - 4, cy + 6.5, ex + 1, cy + 9, blush)
        line(d, [(cx + 10, cy + 10.4), (cx + 13, cy + 10)], ink, 1.0)


def _mask_from(draw_fn) -> Image.Image:
    m = Image.new("L", (FW * SS, FH * SS), 0)
    draw_fn(ImageDraw.Draw(m))
    return m


def paint_hair(img: Image.Image, direction: str, p, style: str) -> None:
    """Hair is composed from masks so the face can be cut out cleanly."""
    cx, cy = _head_center(direction, p)
    base, dark, light = gray(228), gray(190), gray(250)
    rx, ry = HEAD_RX + 1.6, HEAD_RY + 1.6
    if style == "buzz":
        rx, ry = HEAD_RX + 0.6, HEAD_RY + 0.6
    d = ImageDraw.Draw(img)

    # Back hair mass for long styles is drawn first (behind the cap shape).
    if style == "long":
        if direction == "down":
            rrect(d, cx - rx, cy - 4, cx - rx + 8, cy + 26, 4, dark, OUT, OUTW)
            rrect(d, cx + rx - 8, cy - 4, cx + rx, cy + 26, 4, dark, OUT, OUTW)
        elif direction == "up":
            rrect(d, cx - rx + 0.5, cy - 2, cx + rx - 0.5, cy + 30, 9, base, OUT, OUTW)
        else:
            rrect(d, cx - rx + 1, cy - 2, cx + 2, cy + 20, 7, dark, OUT, OUTW)

    head = _mask_from(lambda m: m.ellipse(box(cx - rx, cy - ry, cx + rx, cy + ry), fill=255))
    if direction == "down":
        fringe = 1.5 if style != "buzz" else -5
        if style == "spiky":
            fringe = -1

        def cut(m):
            pts = [(cx - rx - 2, cy + 3), (cx - rx + 4, cy - 2 + fringe * 0.2), (cx - 8, cy - 5 + fringe),
                   (cx - 2, cy - 2 + fringe), (cx + 5, cy - 6 + fringe), (cx + rx - 3, cy - 1 + fringe * 0.2),
                   (cx + rx + 2, cy + 3), (cx + rx + 2, cy + ry + 2), (cx - rx - 2, cy + ry + 2)]
            m.polygon([(s(x), s(y)) for x, y in pts], fill=255)
        face_cut = _mask_from(cut)
        mask = ImageChops.subtract(head, face_cut)
    elif direction == "side":
        fringe = 1.5 if style != "buzz" else -4

        def cut(m):
            pts = [(cx + 1, cy + ry + 2), (cx + 1, cy + 2), (cx + 6, cy - 3 + fringe),
                   (cx + rx + 3, cy - 5 + fringe), (cx + rx + 3, cy + ry + 2)]
            m.polygon([(s(x), s(y)) for x, y in pts], fill=255)
        mask = ImageChops.subtract(head, _mask_from(cut))
    else:
        mask = head

    layer = Image.new("RGBA", img.size, base)
    outline_mask = mask.copy()
    # outline: dilate the mask slightly
    from PIL import ImageFilter
    outline_mask = outline_mask.filter(ImageFilter.MaxFilter(size=(2 * int(OUTW * SS)) | 1))
    img.paste(Image.new("RGBA", img.size, OUT), (0, 0), outline_mask)
    img.paste(layer, (0, 0), mask)

    # Style details on top of the cap.
    if style == "spiky":
        for i in range(-2, 3):
            bx = cx + i * 6.5
            poly(d, [(bx - 4, cy - ry + 4), (bx + 1 + i * 0.6, cy - ry - 5), (bx + 4, cy - ry + 4)], base, OUT, OUTW)
    elif style == "bun":
        by = cy - ry - 3 if direction != "side" else cy - ry
        bx = cx if direction != "side" else cx - 7
        ellipse(d, bx - 7, by - 6, bx + 7, by + 6, base, OUT, OUTW)
        ellipse(d, bx - 3, by - 3, bx + 1, by, light)
    elif style == "curly":
        n = 9
        for i in range(n):
            a = math.pi + (i / (n - 1)) * math.pi
            if direction == "side" and math.cos(a) > 0.3:
                continue
            px, py = cx + math.cos(a) * (rx - 2), cy + math.sin(a) * (ry - 2)
            ellipse(d, px - 4.5, py - 4.5, px + 4.5, py + 4.5, base, OUT, OUTW)
    # shine
    if direction != "up" and style != "buzz":
        ellipse(d, cx - 8, cy - ry + 3, cx - 1, cy - ry + 6.5, light)
    elif direction == "up":
        line(d, [(cx - 6, cy - 4), (cx, cy - 8), (cx + 6, cy - 4)], dark, 1.2)


PAINTERS = {
    "shoes": paint_shoes,
    "legs": paint_legs,
    "torso": paint_torso,
    "body": paint_body,
    "face": paint_face,
}


def render_frame(layer: str, direction: str, anim: str, f: int, n: int) -> Image.Image:
    img, d = canvas(FW, FH)
    p = pose(anim, f, n)
    if layer.startswith("hair_"):
        paint_hair(img, direction, p, layer[5:])
    else:
        PAINTERS[layer](d, direction, p)
    return finish(img, FW, FH)


def build(out_dir: str) -> None:
    os.makedirs(out_dir, exist_ok=True)
    layers = list(PAINTERS.keys()) + [f"hair_{h}" for h in HAIR_STYLES]
    rows = len(ANIMS) * len(DIRS)
    for layer in layers:
        sheet = Image.new("RGBA", (FW * COLS, FH * rows), (0, 0, 0, 0))
        row = 0
        for anim, n, _fps, _loop in ANIMS:
            for direction in DIRS:
                for f in range(n):
                    sheet.paste(render_frame(layer, direction, anim, f, n), (f * FW, row * FH))
                row += 1
        sheet.save(os.path.join(out_dir, f"{layer}.png"), optimize=True)
        print(f"  character/{layer}.png")

    layout = {
        "frame_size": [FW, FH],
        "columns": COLS,
        "feet": [FW // 2, GROUND],
        "directions": DIRS,
        "layers_bottom_to_top": ["shoes", "legs", "torso", "body", "face", "hair"],
        "hair_styles": HAIR_STYLES,
        "animations": {},
    }
    row = 0
    for anim, n, fps, loop in ANIMS:
        layout["animations"][anim] = {"frames": n, "fps": fps, "loop": loop,
                                      "rows": {dname: row + i for i, dname in enumerate(DIRS)}}
        row += len(DIRS)
    with open(os.path.join(out_dir, "character_layout.json"), "w") as fh:
        json.dump(layout, fh, indent=2)
    print("  character/character_layout.json")

#!/usr/bin/env python3
"""Give a see-through texture its alpha where the source has none.

Poly Haven's glTF packages (and the GitHub mirrors of them) ship colour maps
as JPEG, which hold no alpha. Where the picture itself shows what is solid,
the alpha is derived from it and saved beside the JPEG as <same name>.png
(RGBA); the bake tool (game/tools/bake_rojan_lods.gd) uses such a PNG in
place of the JPEG and cuts the surface out by its alpha.

Only for maps where the derivation is exact enough to trust:
  modular_chainlink_fence_wire_diff_1k.jpg  bright wire on black: alpha from
  brightness. Leaves (shrubs, grass) cannot be cut out this way; their real
  alpha maps come from Poly Haven itself (fetch_rojan.py --alpha).

Usage: derive_alpha.py
"""
import os
from PIL import Image

ROOT = os.path.join(os.path.dirname(os.path.dirname(os.path.dirname(os.path.abspath(__file__)))), "game", "assets", "rojan")
DERIVED = {
    "structures/modular_chainlink_fence/textures/modular_chainlink_fence_wire_diff_1k.jpg": (0.06, 0.16),
}


def main() -> None:
    for rel, (lo, hi) in DERIVED.items():
        src = os.path.join(ROOT, rel)
        im = Image.open(src).convert("RGB")
        lum = im.convert("L").point(lambda v: int(max(0.0, min(1.0, (v / 255.0 - lo) / (hi - lo))) * 255))
        out = im.copy()
        out.putalpha(lum)
        dst = os.path.splitext(src)[0] + ".png"
        out.save(dst)
        note = os.path.join(os.path.dirname(os.path.dirname(src)), "SOURCE.txt")
        line = f"  {os.path.relpath(dst, os.path.dirname(note))}  alpha derived from the brightness of {os.path.basename(src)} by tools/assets/derive_alpha.py\n"
        text = open(note).read()
        if line not in text:
            open(note, "a").write(line)
        print("ok", os.path.relpath(dst, ROOT))


if __name__ == "__main__":
    main()

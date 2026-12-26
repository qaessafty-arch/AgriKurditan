"""Makes the folds of Rojan's clothes read from where the player stands.
  python3 -I deepen_folds.py PEOPLE_DIR [STRENGTH]
Works on the textures build_people.py baked (assets/characters/people): the
relief is taken back out of T_People_Normal.png, and what lies deeper than the
cloth about it is darkened in T_People_Shade.png, what stands out is a little
paler, as worn cloth is. Run it once after `build_people.py finish`; a mark in
the picture's own text keeps it from being done twice. Needs numpy, Pillow.
"""
import os, sys
import numpy as np
from PIL import Image, PngImagePlugin

HERE = os.path.dirname(os.path.abspath(__file__))
sys.path.insert(0, HERE)
from people_folds import blur, height_of

DONE = "folds"


def main(where, strength):
    path = os.path.join(where, "T_People_Shade.png")
    img = Image.open(path)
    if img.info.get(DONE):
        sys.exit("already deepened")
    shade = np.asarray(img.convert("RGB"), float) / 255
    nor = Image.open(os.path.join(where, "T_People_Normal.png")).convert("RGB").resize(img.size, Image.LANCZOS)
    h = height_of(np.asarray(nor, float) / 255)
    s = img.size[0] / 2048
    k = np.zeros_like(h)
    for near, part in ((5, .45), (16, .55)):      # small creases, then the hanging folds
        d = h - blur(h, near * s)
        k += part * np.tanh(d / (1.6 * np.std(d) + 1e-9))
    k = np.where(k < 0, k * .42, k * .16) * strength
    out = np.clip(shade * (1 + k[..., None]), 0, 1)
    info = PngImagePlugin.PngInfo(); info.add_text(DONE, "deepened")
    Image.fromarray((out * 255 + .5).astype(np.uint8)).convert(img.mode).save(path, pnginfo=info, optimize=True)
    print("mean %.3f to %.3f, contrast %.3f to %.3f" % (shade.mean(), out.mean(), shade.std(), out.std()))


if __name__ == "__main__":
    main(sys.argv[1], float(sys.argv[2]) if len(sys.argv) > 2 else 1.0)

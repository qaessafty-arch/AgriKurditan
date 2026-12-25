"""More coats for Rojan's horse, from its own bay texture (build_horse.py):
grey, black and chestnut. Only the islands of the texture that are hide are
recoloured; saddle, blanket, bridle, hooves and eyes stay as they are.

    python3 tools/assets/build_horse_coats.py
"""
import os
import numpy as np
from PIL import Image
from scipy import ndimage

DIR = os.path.join(os.path.dirname(__file__), "../../game/assets/mounts/horse")
SIZE = 1024
# where the hide lies on the sheet (of 800 a side)
PIECES = [(0, 18, 82, 136), (0, 440, 348, 800), (348, 520, 624, 800), (352, 180, 442, 525), (442, 246, 530, 524), (0, 135, 78, 262), (180, 140, 257, 265),
          (0, 258, 86, 446), (184, 258, 257, 446), (526, 400, 622, 526), (706, 305, 764, 526), (706, 528, 764, 712), (712, 90, 764, 292)]


def hide(a):
    """1 on hide, 0 elsewhere, soft at the edges: the large pieces by their
    place on the sheet, the small ones (ears, lids, lips) by their colour."""
    r, g, b = a[..., 0], a[..., 1], a[..., 2]
    top = a.max(-1)
    sat = (top - a.min(-1)) / np.maximum(top, 1e-3)
    place = np.zeros(r.shape, bool)
    for x0, y0, x1, y1 in PIECES:
        k = SIZE / 800.0
        place[int(y0 * k):int(y1 * k), int(x0 * k):int(x1 * k)] = True
    orange = (r > 0.38) & (sat > 0.62) & (g > r * 0.40) & (g < r * 0.66)
    red = (g < r * 0.40) & (r > 0.2) & (r < 0.6)
    hoof = (sat < 0.16) & (top > 0.30)
    keep = (place & ~ndimage.binary_opening(red, iterations=2) & ~hoof) | ndimage.binary_opening(orange)
    keep = ndimage.binary_dilation(keep, iterations=1)
    return ndimage.gaussian_filter(keep.astype(float), 0.8)[..., None]


def main():
    a = np.asarray(Image.open(f"{DIR}/T_Horse.webp").convert("RGB").resize((SIZE, SIZE), Image.LANCZOS)) / 255.0
    h = np.asarray(Image.open(f"{DIR}/T_Horse_Hair.webp").convert("RGBA")) / 255.0
    m = hide(a)
    lum = (a @ [0.45, 0.4, 0.15])[..., None]
    v = np.clip(lum / 0.36, 0, 1.4)                 # 1 on the flank, less on the legs
    rng = np.random.default_rng(4)
    spots = ndimage.gaussian_filter(rng.standard_normal((SIZE, SIZE)), 7)
    spots = (spots / np.abs(spots).max())[..., None]
    fine = ndimage.gaussian_filter(rng.standard_normal((SIZE, SIZE)), 0.7)[..., None] * 0.02
    leg = np.clip((v - 0.12) / 0.55, 0, 1)
    grey = (np.array([0.17, 0.17, 0.18]) * (1 - leg) + np.array([0.60, 0.59, 0.575]) * leg) * (0.62 + 0.38 * np.clip(v, 0, 1.1)) \
        + np.clip(spots, -0.2, 0.7) * 0.16 * leg + fine
    black = np.array([0.085, 0.075, 0.072]) * (0.45 + 0.75 * v) + fine * 0.4
    chestnut = np.array([0.40, 0.185, 0.085]) * (0.55 + 0.5 * np.maximum(v, 0.62)) + fine * 0.5
    hair = (h[..., :3] @ [0.4, 0.4, 0.2])[..., None]
    hair = hair / max(float(hair[h[..., 3] > 0.5].mean()), 1e-3)
    for name, coat, tint in (("Grey", grey, [0.46, 0.455, 0.45]), ("Black", black, None), ("Chestnut", chestnut, [0.36, 0.18, 0.09])):
        out = np.clip(a * (1 - m) + coat * m, 0, 1)
        Image.fromarray((out * 255).astype(np.uint8)).save(f"{DIR}/T_Horse_{name}.webp", quality=88, method=6)
        if tint is not None:
            rgb = np.clip(np.array(tint) * (0.35 + 0.65 * hair), 0, 1)
            o = np.concatenate([rgb, h[..., 3:]], -1)
            Image.fromarray((o * 255).astype(np.uint8), "RGBA").save(f"{DIR}/T_Horse_Hair_{name}.webp", quality=88, method=6)
    Image.fromarray((m[..., 0] * 255).astype(np.uint8)).save(os.environ.get("MASK", "/dev/null"), "PNG")


main()

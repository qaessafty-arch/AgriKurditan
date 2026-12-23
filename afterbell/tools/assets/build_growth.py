#!/usr/bin/env python3
"""Builds Rojan's grass tufts and leaf sprays from photographed plants.

Every blade, leaf and flower is cut out of a Poly Haven scan's own photo
(CC0); this only arranges them as they grow. Two pictures come out, in
game/assets/rojan/leaves:

growth.png  2048 x 1536, 4 x 3 tufts, colour with a cut-out:
            0 turf  1 turf  2 tall grass  3 seeding grass
            4 leafy herbs  5 herbs in yellow flower  6 in white  7 in red
            8 fern  9 shade plants  10 fallen leaves  11 seedlings
leaf_spray.png  1024 x 1024, 2 x 2 twigs of leaves for the trees:
            R light on the leaf, G each leaf's own number (the season drops
            leaves by it), B twig, A cut-out

Run: python3 build_growth.py OUT_DIR   (needs numpy, scipy, pillow)
Sources are fetched from Poly Haven and checked against its MD5s.
"""
import hashlib, io, json, math, random, subprocess, sys
from multiprocessing import Pool
import numpy as np
from PIL import Image, ImageDraw, ImageFilter
from scipy import ndimage

SOURCES = {"grass_medium_02": "Diffuse", "dandelion_01": "Diffuse", "celandine_01": "Diffuse",
           "nettle_plant": "Diffuse", "weed_plant_02": "Diffuse", "island_tree_02": "leaves_diff",
           "fern_02": "Diffuse", "shrub_03": "Diffuse",
           "dry_branches_medium_01": "Diffuse"}


def get(url):
    return subprocess.run(["curl", "-fsSL", "--retry", "3", url], capture_output=True, check=True).stdout


def fetch(e, asset):
    data = get(e["url"])
    if hashlib.md5(data).hexdigest() != e["md5"]:
        raise RuntimeError(asset + ": MD5 does not match Poly Haven's list")
    return Image.open(io.BytesIO(data))


def photo(asset):
    files = json.loads(get("https://api.polyhaven.com/files/" + asset))
    im = fetch(files[SOURCES[asset]]["1k"]["png"], asset)
    if im.mode == "RGB" and "Alpha" in files:      # the cut-out is kept apart
        cut = np.array(fetch(files["Alpha"]["1k"]["png"], asset)).astype(np.float32)
        im.putalpha(Image.fromarray((cut / cut.max() * 255).astype(np.uint8)))
    return im.convert("RGBA")


def part(img, box):
    """The largest cut-out inside box (fractions of the picture)."""
    w, h = img.size
    im = img.crop([int(box[0] * w), int(box[1] * h), int(box[2] * w), int(box[3] * h)])
    a = np.array(im)
    lab, n = ndimage.label(a[..., 3] > 128)
    if n == 0:
        raise RuntimeError("nothing in %s" % (box,))
    big = 1 + int(np.argmax(ndimage.sum(a[..., 3] > 128, lab, range(1, n + 1))))
    a[lab != big, 3] = 0
    im = Image.fromarray(a)
    return im.crop(im.getchannel("A").getbbox())


def parts(img, box, least=400):
    """Every separate cut-out in box, largest first."""
    w, h = img.size
    im = img.crop([int(box[0] * w), int(box[1] * h), int(box[2] * w), int(box[3] * h)])
    a = np.array(im)
    lab, n = ndimage.label(a[..., 3] > 128)
    out = []
    for i, sl in enumerate(ndimage.find_objects(lab)):
        m = lab[sl] == i + 1
        if m.sum() < least:
            continue
        b = a[sl].copy()
        b[~m, 3] = 0
        out.append((int(m.sum()), Image.fromarray(b)))
    return [p for _, p in sorted(out, key=lambda q: -q[0])]


def put(dst, piece, x, y, length, angle, tone=1.0, wide=1.0):
    """Pastes piece with its foot (bottom middle) at x, y, `length` pixels
    long, leaning `angle` radians from upright. Returns its mask."""
    w = max(2, int(piece.width * length / piece.height * wide))
    p = piece.resize((w, max(2, int(length))), Image.LANCZOS)
    pad = Image.new("RGBA", (int(length) * 2 + w, int(length) * 2 + w))
    pad.paste(p, (pad.width // 2 - w // 2, pad.height // 2 - p.height))
    pad = pad.rotate(-math.degrees(angle), Image.BICUBIC)
    if tone != 1.0:
        a = pad.getchannel("A")
        pad = pad.convert("RGB").point(lambda v: min(255, int(v * tone)))
        pad.putalpha(a)
    at = (int(x - pad.width / 2), int(y - pad.height / 2))
    dst.paste(pad, at, pad)
    return pad, at


def bleed(img):
    """Spreads the colour past the cut-out, so small mips have no dark rim."""
    a = np.array(img)
    solid = a[..., 3] > 100
    idx = ndimage.distance_transform_edt(~solid, return_distances=False, return_indices=True)
    a[..., :3] = a[idx[0], idx[1], :3]
    return Image.fromarray(a)


# --- grass -------------------------------------------------------------------
T, SS = 512, 2
W = T * SS


def tuft(rng, kind, src):
    im = Image.new("RGBA", (W, W))
    blades, seeds, herbs, flowers = src["blades"], src["seeds"], src["herbs"], src["flowers"]
    def sweep(pieces, n, lo, hi, lean, spread, wide=1.0):
        order = sorted(range(n), key=lambda _: rng.random())
        for k in order:
            back = 0.55 + 0.45 * k / n
            x = W * (0.5 + (rng.random() - 0.5) * spread)
            a = (x / W - 0.5) * lean * 1.6 + rng.uniform(-lean, lean) * 0.6
            # the foot is round, seen a little from above: no straight edge
            foot = W + 6 - W * 0.05 * min(1.0, abs(x / W - 0.5) * 2.4) ** 2 - rng.random() * W * 0.012
            put(im, rng.choice(pieces), x, foot, W * rng.uniform(lo, hi), a, back * rng.uniform(0.85, 1.1), wide * rng.uniform(0.8, 1.3))
    if kind in ("turf", "turf2"):
        sweep(blades, 130, 0.3, 0.68, 0.5, 0.8, 0.42)
        sweep(blades, 70, 0.5, 0.93, 0.42, 0.62, 0.36)
    elif kind == "tall":
        sweep(blades, 80, 0.25, 0.6, 0.45, 0.72, 0.38)
        sweep(blades, 60, 0.6, 0.95, 0.26, 0.52, 0.28)
    elif kind == "seed":
        sweep(blades, 90, 0.25, 0.58, 0.42, 0.72, 0.36)
        for i in range(20):
            x, a = W * rng.uniform(0.28, 0.72), rng.uniform(-0.2, 0.2)
            n = W * rng.uniform(0.66, 0.9)
            tone = rng.uniform(0.8, 1.1)
            put(im, rng.choice(seeds), x, W + 4, n, a, tone, 0.28)
            hx, hy = x + math.sin(a) * n * 0.97, W - math.cos(a) * n * 0.97
            # the head: small husks up both sides of the stem's end
            for j in range(18):
                f = j / 18
                q = -f * W * 0.13
                put(im, rng.choice(seeds), hx + math.sin(a) * -q, hy + q * math.cos(a) + W * 0.05,
                    W * 0.032 * (1.15 - f * 0.6), a + (0.55 if j % 2 else -0.55), tone * rng.uniform(0.85, 1.15), 3.2)
    elif kind == "fern":
        for k in range(17):
            a = (k / 16 - 0.5) * 2.5 + rng.uniform(-0.12, 0.12)
            put(im, rng.choice(src["fronds"]), W * 0.5 + a * W * 0.03, W + 4, W * rng.uniform(0.44, 0.62) * (1.45 - abs(a) * 0.42), a, rng.uniform(1.0, 1.7), rng.uniform(0.8, 1.05))
    elif kind == "shade":
        sweep(blades, 20, 0.15, 0.42, 0.5, 0.75, 0.36)
        for k in range(46):
            x, up = W * (0.5 + (rng.random() - 0.5) * 0.74), W * rng.uniform(0.02, 0.36)
            put(im, src["stem"], x, W + 4, up + 10, 0.0, 0.7, 0.3)
            put(im, rng.choice(src["hearts"]), x, W - up + W * 0.04, W * rng.uniform(0.07, 0.13), rng.uniform(-1.3, 1.3), 0.55 + 0.45 * k / 46, rng.uniform(0.6, 1.0))
    elif kind == "litter":
        for k in range(230):
            x = W * min(0.93, max(0.07, 0.5 + rng.gauss(0, 0.2)))
            heap = W * 0.11 * math.exp(-((x / W - 0.5) / 0.28) ** 2)
            put(im, rng.choice(src["dead"]), x, W - rng.random() * heap, W * rng.uniform(0.05, 0.09), rng.uniform(-1.7, 1.7), rng.uniform(0.5, 1.1), rng.uniform(0.5, 1.0))
        sweep(blades, 14, 0.12, 0.34, 0.6, 0.7, 0.36)
    elif kind == "seedling":
        sweep(blades, 26, 0.12, 0.34, 0.5, 0.75, 0.36)
        for k in range(5):
            x, a, n = W * rng.uniform(0.25, 0.75), rng.uniform(-0.18, 0.18), W * rng.uniform(0.45, 0.86)
            put(im, src["bark"], x, W + 4, n, a, 0.8, 0.35)
            for j in range(26):
                f = 0.25 + 0.75 * j / 26
                put(im, rng.choice(src["living"]), x + math.sin(a) * n * f, W - math.cos(a) * n * f, W * rng.uniform(0.06, 0.1), a + (1 if j % 2 else -1) * rng.uniform(0.3, 1.5), rng.uniform(0.6, 1.1), rng.uniform(0.7, 1.0))
    else:
        sweep(blades, 50, 0.25, 0.55, 0.5, 0.78, 0.38)
        # leaves of a rosette, each to be told from the next: a wall of them
        # stood in the meadows as a dark box
        for k in range(17):
            a = (k / 16 - 0.5) * 2.7 + rng.uniform(-0.2, 0.2)
            put(im, rng.choice(herbs), W * (0.5 + a * 0.09), W * 0.995 - abs(a) * W * 0.012, W * rng.uniform(0.13, 0.25), a * 0.95,
                rng.uniform(0.75, 1.9), rng.uniform(0.6, 0.9))
        sweep(blades, 46, 0.2, 0.5, 0.5, 0.75, 0.36)
        if kind != "herb":
            for i in range(15):
                x, a = W * rng.uniform(0.2, 0.8), rng.uniform(-0.3, 0.3)
                n = W * rng.uniform(0.4, 0.86)
                put(im, src["stem"], x, W + 4, n, a, 0.8, 0.2)
                hx, hy = x + math.sin(a) * n * 0.95, W - math.cos(a) * n * 0.95
                f = rng.choice(flowers[kind])
                s = W * rng.uniform(0.05, 0.08)
                put(im, f, hx, hy + s / 2, s, 0.0, rng.uniform(0.85, 1.05), rng.uniform(0.75, 1.0))
    # little light gets down among the stems
    g = np.array(im).astype(np.float32)
    ramp = np.clip((W - np.arange(W)) / (W * 0.5), 0, 1)[:, None, None]
    g[..., :3] *= 0.5 + 0.5 * ramp
    # nothing may touch the tile's sides: it would be cut off straight
    g[:, :6, 3] = 0
    g[:, -6:, 3] = 0
    g[:6, :, 3] = 0
    return Image.fromarray(g.astype(np.uint8)).resize((T, T), Image.LANCZOS)


def recolour(im, rgb):
    """A flower in another colour, keeping its light and its yellow heart."""
    a = np.array(im).astype(np.float32)
    h, w = a.shape[:2]
    yy, xx = np.mgrid[0:h, 0:w]
    r = np.hypot((xx - w / 2) / (w / 2), (yy - h / 2) / (h / 2))[..., None]
    lum = a[..., :3].max(axis=2, keepdims=True) / 255
    k = np.clip((r - 0.2) / 0.1, 0, 1)
    a[..., :3] = a[..., :3] * (1 - k) + lum * np.array(rgb, np.float32) * k
    return Image.fromarray(a.clip(0, 255).astype(np.uint8))


def recolour_leaf(im, rgb):
    a = np.array(im).astype(np.float32)
    m = a[..., 3] > 128
    l = a[..., :3] @ np.array([0.3, 0.59, 0.11], np.float32)
    a[..., :3] = (l / l[m].mean())[..., None] * np.array(rgb, np.float32)
    return Image.fromarray(a.clip(0, 255).astype(np.uint8))


def full(im):
    """A flower with twice the petals: the broad cup of an anemone."""
    s = max(im.size)
    a = Image.new("RGBA", (s, s))
    a.paste(im, ((s - im.width) // 2, (s - im.height) // 2))
    b = a.rotate(23, Image.BICUBIC)
    b.alpha_composite(a)
    return b


def _tile(job):
    i, kind, src = job
    return bleed(tuft(random.Random(40 + i), kind, src))


def _spray(job):
    return spray(*job)


def growth(ph):
    g, da, ce, ne, we = (ph[k] for k in ("grass_medium_02", "dandelion_01", "celandine_01", "nettle_plant", "weed_plant_02"))
    # the blades stand upright in the photo; those lying down are left out
    cut = parts(g, (0, 0, 1, 0.985), 500)
    up = [p for p in cut if p.height > p.width * 1.8]
    def green(p):
        a = np.array(p).astype(int)
        m = a[..., 3] > 128
        return (a[..., 1][m] - a[..., 0][m]).mean() > 0
    fresh = [p for p in up if green(p)]
    pale = [p for p in up if not green(p)]
    fresh += [p.transpose(Image.FLIP_LEFT_RIGHT) for p in fresh]
    blades = fresh * 4 + pale
    herbs = [part(da, (0.02, 0.2, 0.2, 0.98)), part(da, (0.2, 0.17, 0.38, 0.72)),
             part(ce, (0.42, 0.0, 0.62, 0.26)), part(ne, (0.36, 0.6, 0.6, 0.98)), part(ne, (0.34, 0.13, 0.56, 0.42))]
    yellow = [part(ce, (0.27, 0.73, 0.43, 0.88)), part(ce, (0.06, 0.8, 0.21, 0.97)), part(da, (0.56, 0.0, 0.8, 0.27))]
    living = parts(ph["island_tree_02"], (0, 0, 0.62, 1), 3000)[:8]
    fern = [p for p in parts(ph["fern_02"], (0, 0, 1, 1), 3000) if p.height > p.width * 2]
    bark = ph["dry_branches_medium_01"].crop((300, 100, 322, 1000))
    src = {"living": living, "dead": [recolour_leaf(p, c) for p in living for c in ((128, 92, 58), (104, 78, 54), (146, 112, 74))],
           "fronds": fern, "hearts": [p for p in parts(ph["shrub_03"], (0, 0, 0.78, 0.9), 2500)][:6], "bark": bark, "blades": blades, "seeds": pale or fresh, "herbs": herbs, "stem": fresh[0],
           "flowers": {"yellow": yellow, "white": [recolour(f, (240, 236, 224)) for f in yellow[:2]], "red": [full(recolour(f, (196, 24, 20))) for f in yellow[:2]]}}
    out = Image.new("RGBA", (T * 4, T * 3))
    kinds = ("turf", "turf2", "tall", "seed", "herb", "yellow", "white", "red", "fern", "shade", "litter", "seedling")
    with Pool() as pool:
        tiles = pool.map(_tile, [(i, k, src) for i, k in enumerate(kinds)], 1)
    for i, (kind, t) in enumerate(zip(kinds, tiles)):
        out.paste(t, (T * (i % 4), T * (i // 4)))
        print("%-7s cover %.2f" % (kind, (np.array(t)[..., 3] > 128).mean()))
    return out


# --- leaves ------------------------------------------------------------------
def spray(seed, leaves):
    rng = random.Random(seed)
    img = {c: Image.new("L", (W, W), v) for c, v in (("r", 90), ("g", 0), ("b", 0), ("a", 0))}
    d = {c: ImageDraw.Draw(i) for c, i in img.items()}
    at = []
    inside = lambda x, y: W * 0.05 < x < W * 0.95 and W * 0.05 < y

    def twig(x, y, a, length, depth):
        steps = max(4, int(length / (12 * SS)))
        turn = rng.uniform(-0.05, 0.05)
        for i in range(steps):
            a += turn + rng.uniform(-0.13, 0.13)
            nx, ny = x + math.cos(a) * length / steps, y + math.sin(a) * length / steps
            if not inside(nx, ny):
                return
            for c, v in (("b", 255), ("a", 255), ("r", 90)):
                d[c].line([(x, y), (nx, ny)], fill=v, width=max(SS, int((3.4 - depth * 1.2) * SS)))
            if depth < 2 and i > 0 and rng.random() < (0.62 if depth == 0 else 0.3):
                twig(nx, ny, a + (1 if i % 2 else -1) * rng.uniform(0.5, 1.0), length * rng.uniform(0.34, 0.56) * (1.0 - 0.45 * i / steps), depth + 1)
            if depth > 0 or i > steps * 0.35:
                for s in (-1, 1):
                    if rng.random() < 0.7:
                        at.append((nx, ny, a + s * rng.uniform(0.4, 1.35), rng.uniform(19, 31) * SS))
            x, y = nx, ny
        at.append((x, y, a, 27 * SS))

    twig(W / 2, W - 1, -math.pi / 2 + rng.uniform(-0.12, 0.12), W * 0.93, 0)
    rng.shuffle(at)
    at = [l for l in at if inside(l[0] + math.cos(l[2]) * l[3], l[1] + math.sin(l[2]) * l[3])]
    for i, (x, y, a, n) in enumerate(at):
        tmp = Image.new("RGBA", (1, 1))
        p, o = put(tmp, rng.choice(leaves), x, y, n, a + math.pi / 2, 1.0, rng.uniform(0.6, 1.0))
        mask = p.getchannel("A").point(lambda v: 255 if v > 110 else 0)
        tone = rng.uniform(0.55, 1.0) * (0.5 + 0.5 * i / len(at))
        img["r"].paste(p.convert("L").point(lambda v: min(255, int(v * tone))), o, mask)
        img["g"].paste(rng.randint(40, 255), o + (o[0] + p.width, o[1] + p.height), mask)
        img["b"].paste(0, o + (o[0] + p.width, o[1] + p.height), mask)
        img["a"].paste(255, o + (o[0] + p.width, o[1] + p.height), mask)
    return Image.merge("RGBA", [img[c] for c in "rgba"]).resize((T, T), Image.LANCZOS), len(at)


def flat_light(p):
    """The leaf's photo as light only, its mean brought to the same level."""
    a = np.array(p).astype(np.float32)
    m = a[..., 3] > 128
    l = a[..., :3] @ np.array([0.3, 0.59, 0.11], np.float32)
    l = np.clip(170 + (l - l[m].mean()) * 1.7, 0, 255)
    a[..., :3] = l[..., None]
    return Image.fromarray(a.astype(np.uint8))


def sprays(ph):
    leaves = [flat_light(p) for p in parts(ph["island_tree_02"], (0, 0, 0.62, 1), 3000)[:8]]
    out = Image.new("RGBA", (T * 2, T * 2))
    with Pool() as pool:
        made = pool.map(_spray, [(seed, leaves) for seed in (7, 12, 23, 31)], 1)
    for k, (s, n) in enumerate(made):
        out.paste(s, (T * (k % 2), T * (k // 2)))
        print(n, "leaves")
    print("coverage %.2f" % (np.array(out)[..., 3] > 128).mean())
    return out


if __name__ == "__main__":
    ph = {a: photo(a) for a in SOURCES}
    growth(ph).save(sys.argv[1] + "/growth.png")
    sprays(ph).save(sys.argv[1] + "/leaf_spray.png")

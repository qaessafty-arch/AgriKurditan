#!/usr/bin/env python3
"""Draws Rojan's grass atlas from the painted plants of the Stylized Nature
MegaKit (Quaternius, CC0), in the layout RojanGrass.TUFTS reads:

growth_painted.png  2048 x 1536, 4 x 3 tufts, colour with a cut-out:
            0 turf  1 turf  2 tall grass  3 seeding grass
            4 leafy herbs  5 yellow flowers  6 white  7 red
            8 fern  9 shade plants  10 fallen leaves  11 seedlings

Run: python3 build_painted_growth.py KIT_GLTF_DIR OUT_DIR   (numpy, pillow)
KIT_GLTF_DIR holds the kit's .gltf, .bin and .png files side by side.
"""
import json, math, random, sys
import numpy as np
from PIL import Image, ImageFilter

KIT, OUT = sys.argv[1], sys.argv[2]
S = 1024                      # a tile is drawn at twice its size
TYPES = {5126: np.float32, 5123: np.uint16, 5125: np.uint32}
WIDE = {"SCALAR": 1, "VEC2": 2, "VEC3": 3, "VEC4": 4}


def load(name):
    g = json.load(open(f"{KIT}/{name}.gltf"))
    raw = open(f"{KIT}/{name}.bin", "rb").read()

    def acc(i):
        a = g["accessors"][i]
        v = g["bufferViews"][a["bufferView"]]
        n = WIDE[a["type"]]
        r = np.frombuffer(raw, TYPES[a["componentType"]], a["count"] * n, v.get("byteOffset", 0) + a.get("byteOffset", 0))
        return r.reshape(-1, n) if n > 1 else r
    return [(g["materials"][p["material"]]["name"], acc(p["attributes"]["POSITION"]).astype(float),
             acc(p["attributes"]["TEXCOORD_0"]).astype(float), acc(p["indices"]).astype(int).reshape(-1, 3))
            for p in g["meshes"][0]["primitives"]]


TEX = {n: np.asarray(Image.open(f"{KIT}/{n}.png").convert("RGBA").resize((512, 512))).astype(float) / 255 for n in ("Leaves", "Flowers", "Grass", "Leaves_NormalTree_C")}


class Tile:
    def __init__(self):
        self.rgb = np.zeros((S, S, 3))
        self.a = np.zeros((S, S))
        self.z = np.full((S, S), -1e9)

    def tri(self, p, uv, tex, colour, light):
        """p: 3 corners in tile units (x 0..1, y 0..1 up, z towards us)."""
        q = np.stack([p[:, 0] * S, (1 - p[:, 1]) * S], 1)
        lo = np.maximum(np.floor(q.min(0)).astype(int), 0)
        hi = np.minimum(np.ceil(q.max(0)).astype(int) + 1, S)
        if (hi <= lo).any():
            return
        X, Y = np.meshgrid(np.arange(lo[0], hi[0]) + .5, np.arange(lo[1], hi[1]) + .5)
        d = (q[1, 1] - q[2, 1]) * (q[0, 0] - q[2, 0]) + (q[2, 0] - q[1, 0]) * (q[0, 1] - q[2, 1])
        if abs(d) < 1e-9:
            return
        w0 = ((q[1, 1] - q[2, 1]) * (X - q[2, 0]) + (q[2, 0] - q[1, 0]) * (Y - q[2, 1])) / d
        w1 = ((q[2, 1] - q[0, 1]) * (X - q[2, 0]) + (q[0, 0] - q[2, 0]) * (Y - q[2, 1])) / d
        w2 = 1 - w0 - w1
        z = w0 * p[0, 2] + w1 * p[1, 2] + w2 * p[2, 2]
        reg = (slice(lo[1], hi[1]), slice(lo[0], hi[0]))
        ok = (w0 >= -1e-3) & (w1 >= -1e-3) & (w2 >= -1e-3) & (z > self.z[reg])
        y = 1 - Y / S
        if tex is None:
            c = np.broadcast_to(np.asarray(colour, float), X.shape + (3,)).copy()
        else:
            u = ((w0 * uv[0, 0] + w1 * uv[1, 0] + w2 * uv[2, 0]) % 1 * 511).astype(int)
            v = ((w0 * uv[0, 1] + w1 * uv[1, 1] + w2 * uv[2, 1]) % 1 * 511).astype(int)
            t = tex[v, u]
            ok &= t[..., 3] > .5
            c = t[..., :3] * colour
        c = c * (light * (0.5 + 0.62 * np.clip(y / 0.75, 0, 1)))[..., None]
        self.z[reg][ok] = z[ok]
        self.rgb[reg][ok] = c[ok]
        self.a[reg][ok] = 1

    def plant(self, name, x, wide, tall, rng, colour=None, yaw=None, only=None):
        """A kit plant, its foot at x, `wide` x `tall` of the tile."""
        a = rng.uniform(0, math.tau) if yaw is None else yaw
        parts = load(name)
        top = max(p[1][:, 1].max() for p in parts)
        span = max(np.abs(p[1][:, [0, 2]]).max() for p in parts)
        for mat, pos, uv, idx in parts:
            if only and mat not in only:
                continue
            px = pos[:, 0] * math.cos(a) + pos[:, 2] * math.sin(a)
            pz = -pos[:, 0] * math.sin(a) + pos[:, 2] * math.cos(a)
            p = np.stack([x + px / span * wide / 2, np.maximum(pos[:, 1], 0) / top * tall, pz / span], 1)
            # a blade is one tone; blades differ
            for t in idx:
                n = np.cross(pos[t[1]] - pos[t[0]], pos[t[2]] - pos[t[0]])
                n = n / (np.linalg.norm(n) + 1e-9)
                light = 0.84 + 0.2 * abs(n[1]) + 0.1 * p[t, 2].mean()
                if mat == "Grass":
                    self.tri(p[t], uv[t], None, colour or GREEN, light)
                else:
                    self.tri(p[t], uv[t], TEX[mat], np.asarray(colour or (1, 1, 1)), light)

    def sprite(self, box, x, y, r, rng, tint=(1, 1, 1), squash=1.0, z=5.0, tex="Flowers"):
        a = rng.uniform(0, math.tau)
        c = np.array([[-1, -1], [1, -1], [1, 1], [-1, 1]]) @ np.array([[math.cos(a), -math.sin(a)], [math.sin(a), math.cos(a)]])
        p = np.array([[x + k[0] * r, y + k[1] * r * squash, z] for k in c])
        u0, v0, u1, v1 = box
        uv = np.array([[u0, v1], [u1, v1], [u1, v0], [u0, v0]])
        for t in ([0, 1, 2], [0, 2, 3]):
            self.tri(p[t], uv[t], TEX[tex], np.asarray(tint), 1.0)

    def done(self):
        # colour runs on under the cut-out, or the small mips take on black
        rgb = Image.fromarray((np.clip(self.rgb, 0, 1) * 255).astype(np.uint8))
        a = Image.fromarray((self.a * 255).astype(np.uint8))
        base = Image.new("RGB", rgb.size, tuple(int(v) for v in (self.rgb[self.a > 0].mean(0) * 255)))
        for blur in (64, 24, 8, 3):
            w = np.asarray(a.filter(ImageFilter.GaussianBlur(blur))).astype(float)[..., None] / 255
            b = np.asarray(Image.composite(rgb, Image.new("RGB", rgb.size), a).filter(ImageFilter.GaussianBlur(blur))).astype(float)
            near = np.where(w > .02, b / np.maximum(w, .02), np.asarray(base))
            base = Image.fromarray(np.clip(near, 0, 255).astype(np.uint8))
        out = Image.composite(rgb, base, a)
        out.putalpha(a)
        return out.resize((512, 512), Image.LANCZOS)


GREEN = (.40, .44, .22)
STRAW = (.66, .58, .38)
YELLOW, RED, PEACH = (.66, .6, .99, .985), (.01, .575, .425, .985), (.01, .01, .455, .435)


def tiles():
    out = []
    for k in range(12):
        rng = random.Random(100 + k)
        t = Tile()
        if k < 2:
            for i in range(5):
                t.plant("Grass_Common_Short", .16 + .17 * i, .34, rng.uniform(.62, .95), rng)
        elif k == 2:
            for i in range(4):
                t.plant("Grass_Common_Tall", .2 + .2 * i, .36, rng.uniform(.75, .97), rng)
        elif k == 3:
            for i in range(3):
                t.plant("Grass_Wispy_Tall", .25 + .25 * i, .46, rng.uniform(.8, .97), rng, STRAW)
        elif k == 4:
            for i in range(3):
                t.plant("Clover_2", .22 + .28 * i, .4, rng.uniform(.55, .85), rng, (.8, .82, .75))
            t.plant("Grass_Common_Short", .5, .6, .7, rng)
        elif k < 8:
            for i in range(4):
                t.plant("Grass_Common_Short", .17 + .22 * i, .34, rng.uniform(.5, .72), rng)
            box = [YELLOW, PEACH, RED][k - 5]
            tint = [(1, .95, .8), (1.0, 1.12, 1.3), (.9, .8, .8)][k - 5]
            for i in range(6):
                x, y = .13 + .15 * i + rng.uniform(-.03, .03), rng.uniform(.55, .88)
                stem = np.array([[x - .007, .1, 3], [x + .007, .1, 3], [x, y, 3.]])
                t.tri(stem, None, None, GREEN, .9)
                t.sprite(box, x, y, rng.uniform(.055, .08), rng, tint, rng.uniform(.6, .9))
        elif k == 8:
            t.plant("Fern_1", .5, .98, .9, rng, (.72, .74, .62), .3)
        elif k == 9:
            for i in range(3):
                t.plant("Clover_2", .22 + .28 * i, .42, rng.uniform(.5, .8), rng, (.6, .66, .6))
        elif k == 10:
            for i in range(46):
                x, y = rng.uniform(.06, .94), rng.uniform(.03, .2) * rng.uniform(.4, 1.6)
                r = rng.uniform(.05, .08)
                brown = rng.choice([(1.35, .62, .0), (1.1, .5, .0), (1.6, .8, .0)])
                t.sprite((.3, .1, .62, .45), x, y, r, rng, brown, .45, rng.random(), "Leaves_NormalTree_C")
            # dead leaves: earth brown, hardly lighter than the soil
            t.rgb = t.rgb.max(2, keepdims=True) * np.array([.62, .47, .33])
        else:
            for i in range(4):
                t.plant("Clover_1", .16 + .22 * i, .2, rng.uniform(.3, .6), rng, (.7, .74, .62))
        out.append(t.done())
    return out


sheet = Image.new("RGBA", (2048, 1536))
for i, im in enumerate(tiles()):
    sheet.paste(im, ((i % 4) * 512, (i // 4) * 512))
sheet.save(f"{OUT}/growth_painted.png", optimize=True)

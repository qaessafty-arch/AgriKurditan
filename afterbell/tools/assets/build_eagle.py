"""Builds Rojan's giant eagle (assets/mounts/eagle): our own model.
  python3 build_eagle.py OUT        (KEEP=1 also writes eagle_work.blend)
Needs the bpy module, numpy, scipy, scikit-image and Pillow. Frame here:
beak -Y, up Z, ground 0, left +X; wings are made spread. A plain body under
real rows of feathers: ten primaries, fourteen secondaries and six
tertials a wing, three rows of coverts above and below, a tail of twelve,
and a coat of small feathers laid along the body."""
import sys, os, math
import bpy, bmesh
import numpy as np
from mathutils import Vector, Matrix
from mathutils.bvhtree import BVHTree

# --- the frame ------------------------------------------------------------------
SPINE = [(1.30, 1.93, .15), (1.0, 1.92, .30), (.55, 1.90, .45), (.05, 1.88, .54), (-.45, 1.92, .55), (-.85, 2.04, .44), (-1.12, 2.24, .315), (-1.36, 2.46, .245), (-1.56, 2.64, .205)]
S, E, WR, H = (np.array(p) for p in ((.42, -.42, 2.12), (1.35, -.04, 2.12), (2.57, -.56, 2.12), (3.29, -.44, 2.12)))
HIP, KNEE, HEEL, FOOT = (np.array(p) for p in ((.30, .20, 1.70), (.37, -.08, 1.24), (.37, .26, .74), (.37, .06, .085)))
HEAD = np.array((0, -1.70, 2.74)); TAIL = np.array((0, 1.22, 1.95)); SEAT_Y = -.70
SKULL = [(-.09, .195, .20), (-.03, .190, .205), (.015, .178, .190), (.025, .158, .162), (.010, .132, .130), (-.012, .105, .105)]
BONES = [('root', '', (0, .1, 1.9)), ('body', 'root', (0, .3, 1.9)), ('chest', 'body', (0, -.35, 1.92)), ('neck1', 'chest', (0, -.88, 2.06)), ('neck2', 'neck1', (0, -1.14, 2.26)), ('neck3', 'neck2', (0, -1.38, 2.48)),
         ('head', 'neck3', (0, -1.56, 2.66)), ('jaw', 'head', (0, -1.80, 2.66)), ('tail', 'body', (0, 1.15, 1.94)), ('tailL', 'tail', (.05, 1.22, 1.95)), ('tailR', 'tail', (-.05, 1.22, 1.95))]
for s, m in (('L', 1), ('R', -1)):
    f = lambda p: (p[0] * m, p[1], p[2])
    BONES += [('arm' + s, 'chest', f(S)), ('fore' + s, 'arm' + s, f(E)), ('hand' + s, 'fore' + s, f(WR)), ('tert' + s, 'arm' + s, f(S + (E - S) * .5))]
    BONES += [('sec%d%s' % (i + 1, s), 'fore' + s, f(E + (WR - E) * t)) for i, t in enumerate((.1, .5, .9))] + [('prim%d%s' % (i + 1, s), 'hand' + s, f(WR + (H - WR) * t)) for i, t in enumerate((.05, .35, .65, .95))]
    BONES += [('thigh' + s, 'body', f(HIP)), ('shin' + s, 'thigh' + s, f(KNEE)), ('tarsus' + s, 'shin' + s, f(HEEL)), ('foot' + s, 'tarsus' + s, f(FOOT)), ('toes' + s, 'foot' + s, f(FOOT + (0, -.10, -.03))), ('hallux' + s, 'foot' + s, f(FOOT + (0, .06, -.03)))]
JOINT = {n: np.array(p, float) for n, _, p in BONES}; UP = {n: u for n, u, _ in BONES}
DARK, BROWN, GOLD, PALE = np.array((.060, .036, .022)), np.array((.135, .078, .042)), np.array((.42, .235, .085)), np.array((.50, .43, .34))
YELLOW, HORN, LEATHER = (.47, .285, .055, .5), (.035, .036, .042, .28), (.085, .042, .022, .55)
rng = np.random.default_rng(12)


class Parts:
    """Triangles with colour, bone weights and, for feathers, a texture place."""
    def __init__(s): s.v, s.f, s.c, s.w, s.uv = [], [], [], [], []
    def add(s, v, f, col, w, uv=None):
        k = len(s.v); s.v += [tuple(p) for p in v]; s.f += [[i + k for i in q] for q in f]; n = len(v)
        s.c += [tuple(col)] * n if np.ndim(col) == 1 else [tuple(c) for c in col]; s.w += [w] * n if isinstance(w, dict) else w; s.uv += uv or [(0, 0)] * n


def loft(rings, close=(True, True), n=None):
    n = len(rings[0]); v = [p for r in rings for p in r]; f = [[a * n + k, a * n + (k + 1) % n, (a + 1) * n + (k + 1) % n, (a + 1) * n + k] for a in range(len(rings) - 1) for k in range(n)]
    if close[0]: f.append(list(range(n))[::-1])
    if close[1]: f.append([(len(rings) - 1) * n + k for k in range(n)])
    return v, f


def pipe(path, rad, n=12, flat=1.):
    P = [np.array(p, float) for p in path]; rings = []; u = None
    for i, p in enumerate(P):
        t = P[min(i + 1, len(P) - 1)] - P[max(i - 1, 0)]; t /= np.linalg.norm(t)
        if u is None: u = np.cross(t, (0, 0, 1.)) if abs(t[2]) < .9 else np.cross(t, (1., 0, 0))
        u = u - t * (u @ t); u /= np.linalg.norm(u); v = np.cross(t, u); rings.append([p + (u * math.cos(a) + v * math.sin(a) * flat) * rad[i] for a in np.linspace(0, 2 * math.pi, n + 1)[:-1]])
    return loft(rings)


def curve(pts, n):
    """A smooth line through points."""
    from scipy.interpolate import PchipInterpolator
    P = np.array(pts, float); t = np.r_[0, np.cumsum(np.linalg.norm(np.diff(P, axis=0), axis=1))]; q = np.linspace(0, t[-1], n); return np.stack([PchipInterpolator(t, P[:, k])(q) for k in range(3)], 1)


# --- the body ---------------------------------------------------------------------
def body_shape():
    from skimage.measure import marching_cubes
    st = .024; lo = np.array((-.85, -1.95, .55)); hi = np.array((.85, 1.55, 2.95)); ax = [np.arange(a, b, st) for a, b in zip(lo, hi)]; X, Y, Z = np.meshgrid(*ax, indexing='ij'); q = np.stack([X, Y, Z], -1)
    def cap(a, b, ra, rb, wide=1.):
        a, b = np.array(a, float), np.array(b, float); d = b - a; p = q - a; p = p * np.array((1 / wide, 1, 1)); t = np.clip((p @ d) / (d @ d), 0, 1); return np.linalg.norm(p - t[..., None] * d, axis=-1) - (ra + (rb - ra) * t)
    def join(a, b, k): h = np.clip(.5 + .5 * (b - a) / k, 0, 1); return b * (1 - h) + a * h - k * h * (1 - h)
    d = np.full(X.shape, 9.)
    for (y0, z0, r0), (y1, z1, r1) in zip(SPINE, SPINE[1:]): d = join(d, cap((0, y0, z0), (0, y1, z1), r0, r1, 1.04), .07)
    d = join(d, cap((0, -.72, 1.86), (0, .10, 1.70), .34, .36), .20)              # the breast
    for m in (1, -1):
        f = lambda p: (p[0] * m, p[1], p[2])
        d = join(d, cap(f(HIP + (0, .03, .02)), f(KNEE), .27, .175), .12); d = join(d, cap(f(KNEE), f(HEEL), .165, .085), .07); d = join(d, cap((m * .30, -.46, 2.12), (m * .55, -.36, 2.12), .24, .17), .12)
    v, f, _, _ = marching_cubes(d, 0, spacing=(st,) * 3); return v + lo, f[:, ::-1]


def make(name, v, f, tris=0):
    me = bpy.data.meshes.new(name); me.from_pydata([tuple(p) for p in v], [], [list(map(int, q)) for q in f]); o = bpy.data.objects.new(name, me); bpy.context.scene.collection.objects.link(o)
    bm = bmesh.new(); bm.from_mesh(me); bmesh.ops.recalc_face_normals(bm, faces=bm.faces)
    if bm.calc_volume(signed=True) < 0: bmesh.ops.reverse_faces(bm, faces=bm.faces)
    bm.to_mesh(me); bm.free(); me.polygons.foreach_set('use_smooth', [True] * len(me.polygons))
    if tris and len(me.polygons) > tris: m = o.modifiers.new('d', 'DECIMATE'); m.ratio = tris / len(me.polygons); bpy.context.view_layer.objects.active = o; o.select_set(True); bpy.ops.object.modifier_apply(modifier='d')
    return o


CORE = [('body', (0, 1.1, 1.94), (0, -.1, 1.9)), ('chest', (0, -.25, 1.9), (0, -.80, 2.0)), ('neck1', JOINT['neck1'], JOINT['neck2']), ('neck2', JOINT['neck2'], JOINT['neck3']), ('neck3', JOINT['neck3'], JOINT['head']), ('head', JOINT['head'], HEAD + (0, -.1, 0)), ('tail', JOINT['tail'], (0, 1.4, 1.94))] + \
    [(b + s, tuple(np.array(p) * (m, 1, 1)), tuple(np.array(q) * (m, 1, 1))) for s, m in (('L', 1), ('R', -1)) for b, p, q in (('thigh', HIP - (0, 0, .08), KNEE), ('shin', KNEE, HEEL))]


def weigh(p):
    """A body point's bones, by how near each runs."""
    d = []
    for n, a, b in CORE:
        a, b = np.array(a, float), np.array(b, float); t = np.clip((p - a) @ (b - a) / ((b - a) @ (b - a)), 0, 1); k = {'body': .42, 'chest': .42, 'tail': .15}.get(n[:5].rstrip('LR'), .20 if n[:4] == 'neck' or n == 'head' else .16); d.append(np.linalg.norm(p - a - t * (b - a)) / k)
    d = np.array(d); w = 1 / np.maximum(d, .15) ** 5; i = np.argsort(-w)[:4]; w = w[i] / w[i].sum(); return {CORE[k][0]: float(x) for k, x in zip(i, w)}


def coat_colour(p):
    """Dark brown, gold on the nape and crown, paler thighs; no two the same."""
    y, z = p[1], p[2]; nape = np.clip((-y - .80) / .55, 0, 1) * np.clip((z - (2.18 + (-y - .9) * .55)) / .22 + .35, 0, 1); leg = np.clip((1.45 - z) / .5, 0, 1)
    c = DARK * .55 + BROWN * .45; c = c * (1 - .30 * np.clip((1.75 - z) / .3, 0, 1) * (leg < .1)); c = c + (GOLD - c) * nape * .92; c = c + (BROWN * 1.25 - c) * leg * .6; return c


# --- feathers ------------------------------------------------------------------------
def plume(P, root, along, up, length, wide, kind, col, w, bend=.06, seg=4, lift=0., tip=1.):
    """One feather as a curved card. kind: which strip of the texture."""
    along = np.array(along, float); along /= np.linalg.norm(along); up = np.array(up, float); up -= along * (up @ along); up /= np.linalg.norm(up); side = np.cross(along, up); v, uv = [], []
    for i in range(seg + 1):
        t = i / seg; c = np.array(root) + along * length * t + up * (lift * t - bend * length * t * t)
        for k in (-1, 0, 1) if wide > .1 else (-1, 1): v.append(c + side * k * wide * .5 + up * (wide * .07 if k == 0 else 0)); uv.append(((kind + .5 + k * .47) / 4, 1 - t * tip))
    n = 3 if wide > .1 else 2; f = [q for i in range(seg) for j in range(n - 1) for q in [[i * n + j, i * n + j + 1, (i + 1) * n + j + 1, (i + 1) * n + j]]]
    P.add(v, f, (*np.clip(np.array(col) * 2.1, 0, 1), 1.), w, uv)      # the texture is darker by as much


def mix(a, b, t): return {a: 1 - t, b: t} if a != b else {a: 1.}


def group(names, t):
    x = np.clip(t, 0, 1) * (len(names) - 1); i = min(int(x), len(names) - 2); return mix(names[i], names[i + 1], x - i)


def wing(P, s, m):
    M = np.array((m, 1, 1)); d = lambda deg: np.array((math.cos(math.radians(deg)) * m, math.sin(math.radians(deg)), 0.)); up = np.array((0, 0, 1.)); vary = lambda: rng.uniform(.86, 1.14)
    sec = ['sec%d%s' % (i, s) for i in (1, 2, 3)]; pri = ['prim%d%s' % (i, s) for i in (1, 2, 3, 4)]
    for i in range(6):
        t = i / 5; plume(P, (S + (E - S) * (.12 + .80 * t) + (0, .05, -.030 + .003 * i)) * M, d(98), up, 1.02 + .22 * t, .33, 1, BROWN * vary(), {'tert' + s: 1.}, .05, 5)
    for i in range(14):
        t = i / 13; plume(P, (E + (WR - E) * t + (0, .05, -.030 + .003 * i)) * M, d(101 - 7 * t), up, 1.30 + .20 * t, .29, 1, (BROWN * .8 + DARK * .2) * vary(), group(sec, t), .05, 5)
    for i in range(10):
        t = i / 9; plume(P, (WR + (H - WR) * t + (0, .03, -.028 + .004 * i)) * M, d(94 - 84 * t ** 1.15), up, 1.50 + .85 * math.sin(min(1., t * 1.25) * math.pi * .55) - .28 * max(0, t - .8) / .2, .27 - .05 * t, 0, DARK * 1.15 * vary(), group(pri, t), .035 + .03 * t, 6)
    line = np.array([S, E, WR, H]); L = np.r_[0, np.cumsum(np.linalg.norm(np.diff(line, axis=0), axis=1))]
    for top in (1, -1):
        for back, ln, wd, n, kind in ((.10, .70, .24, 34, 2), (.02, .46, .21, 38, 2), (-.07, .30, .17, 44, 2), (-.13, .20, .14, 48, 2)):
            for i in range(n):
                t = (i + rng.uniform(-.2, .2)) / (n - 1) * L[-1] * .985; k = int(np.clip(np.searchsorted(L, t) - 1, 0, 2)); u = (t - L[k]) / (L[k + 1] - L[k]); a = line[k] + (line[k + 1] - line[k]) * u
                ang = [99, 100 - 6 * u, 94 - 72 * u][k]; bone = [('arm' + s, {'tert' + s: 1.}), ('fore' + s, group(sec, u)), ('hand' + s, group(pri, u))][k]; share = .62 if back > .05 else (.38 if back > -.05 else .12); w = {bone[0]: 1 - share}; [w.__setitem__(q, w.get(q, 0) + share * x) for q, x in bone[1].items()]
                r = arm_radius(t / L[-1]); size = 1. - .35 * max(0, t / L[-1] - .75) / .25; at = a + (0, back * size, top * (r * (.95 if back < 0 else .60) * (1 - max(0, back) * 2) + .006))
                col = (BROWN * (1.15 if top > 0 else 1.0) + (PALE * .12 if top < 0 and back > .05 else 0) + (GOLD * .22 if top > 0 and back < 0 else 0)) * vary(); plume(P, at * M, d(ang) + up * top * -.10, up * top, ln * size * (1 if top > 0 else .86), wd * size, kind, col, w, .03, 3, .01)


def arm_radius(t): return float(np.interp(t, [0, .3, .62, .85, 1], [.20, .135, .085, .055, .025]))


def tail(P):
    for i in range(12):
        t = i / 11 * 2 - 1; a = math.radians(90 - 27 * t); w = mix('tail', 'tailL' if t > 0 else 'tailR', abs(t)); plume(P, TAIL + (t * .17, 0, -.02 - .010 * abs(t) + .001 * i), (math.cos(a), math.sin(a), -.03), (0, 0, 1), 1.62 - .10 * abs(t), .30, 3, (BROWN * .9 + PALE * .10) * rng.uniform(.9, 1.1), w, .03, 5)
    for top in (1, -1):
        for r, ln in ((.06, .62), (-.14, .46), (-.34, .40)):
            for i in range(9): t = i / 8 * 2 - 1; a = math.radians(90 - 20 * t); plume(P, TAIL + (t * .19, r, top * (.045 + .10 * max(0, -r))), (math.cos(a), math.sin(a), -.05 * top), (0, 0, top), ln, .22, 2, BROWN * rng.uniform(.95, 1.25) + (PALE * .25 if top < 0 else 0), {'tail': .8, 'body': .2}, .03, 3)


def coat(P, tree, faces, areas):
    """The small feathers: laid along the body, neck to tail and down the legs."""
    want = 3000; pick = rng.choice(len(faces), want * 6, p=areas / areas.sum()); kept = []; cell = {}
    for k in pick:
        a, b, c = faces[k]; u, v = rng.random(2)
        if u + v > 1: u, v = 1 - u, 1 - v
        p = a + (b - a) * u + (c - a) * v; n = np.cross(b - a, c - a); n /= np.linalg.norm(n) + 1e-12; y, z = p[1], p[2]
        neck = np.clip((-y - .75) / .7, 0, 1); leg = z < 1.40 and y > -.4 and abs(p[0]) > .12; size = .30 - .17 * neck; size = .20 - .06 * np.clip((1.2 - z) / .5, 0, 1) if leg else size; gap = size * .31
        if saddle_zone(p) or (leg and z < .70): continue
        g = tuple(np.floor(p / .12).astype(int)); near = [q for i in (-1, 0, 1) for j in (-1, 0, 1) for l in (-1, 0, 1) for q in cell.get((g[0] + i, g[1] + j, g[2] + l), [])]
        if any(np.linalg.norm(p - q) < gap for q in near): continue
        cell.setdefault(g, []).append(p); kept.append((p, n, size, leg, neck))
    kept.sort(key=lambda e: -e[0][1])
    for p, n, size, leg, neck in kept:
        flow = np.array((0, .12, -1.)) if leg else np.array((0, 1., -.75 * neck - .05)); flow = flow - n * (flow @ n)
        if np.linalg.norm(flow) < .15: flow = np.array((0, 0, -1.)) - n * -n[2]
        flow += np.cross(n, flow) * rng.uniform(-.14, .14); plume(P, p + n * .004, flow + n * .10, n, size * 1.25 * rng.uniform(.9, 1.1), size * (.62 if neck < .5 else .42), 2, coat_colour(p) * rng.uniform(.78, 1.22), weigh(p), .10, 2, .012)
    print('coat', len(kept))


def back(P, faces):
    """The feathers where the saddle goes: a wild bird's back is whole."""
    r = np.random.default_rng(31); here = [t for t in faces if saddle_zone(sum(t) / 3)]; ar = np.array([np.linalg.norm(np.cross(b - a, c - a)) for a, b, c in here]); kept = []
    for k in r.choice(len(here), 1500, p=ar / ar.sum()):
        a, b, c = here[k]; u, v = r.random(2)
        if u + v > 1: u, v = 1 - u, 1 - v
        p = a + (b - a) * u + (c - a) * v; n = np.cross(b - a, c - a); n /= np.linalg.norm(n) + 1e-12
        if all(np.linalg.norm(p - q[0]) > .085 for q in kept): kept.append((p, n))
    kept.sort(key=lambda e: -e[0][1])
    for p, n in kept:
        flow = np.array((0, 1., -.12)); flow = flow - n * (flow @ n); flow += np.cross(n, flow) * r.uniform(-.14, .14)
        plume(P, p + n * .004, flow + n * .10, n, .34 * r.uniform(.9, 1.1), .17, 2, coat_colour(p) * r.uniform(.78, 1.22), weigh(p), .10, 2, .012)
    print('back', len(kept))


def saddle_zone(p): return abs(p[1] - SEAT_Y) < .30 and p[2] > 2.12


# --- head, feet, tack -----------------------------------------------------------------
def head(P, plumes):
    h = {'head': 1.}; c = HEAD
    rings = []
    for y, z, rx, rz in ((.20, -.09, .195, .20), (.10, -.03, .190, .205), (.0, .015, .178, .190), (-.10, .025, .158, .162), (-.18, .010, .132, .130), (-.24, -.012, .105, .105), (-.28, -.022, .088, .092)):
        rings.append([c + (rx * math.copysign(abs(math.cos(a)) ** .9, math.cos(a)), y, z + rz * math.copysign(abs(math.sin(a)) ** .85, math.sin(a))) for a in np.linspace(0, 2 * math.pi, 21)[:-1]])
    v, f = loft(rings); P.add(v, f, [(*(GOLD * .75 if p[2] > c[2] - .02 else BROWN), .85) for p in v], h)
    # the bill: a horn hook under a yellow cere
    top = curve([(0, -.24, .012), (0, -.33, .012), (0, -.43, -.010), (0, -.505, -.070), (0, -.522, -.145), (0, -.508, -.185)], 13); half = np.interp(np.linspace(0, 1, 13), [0, .2, .5, .75, .92, 1], [.084, .074, .054, .036, .016, .003]); tall = np.interp(np.linspace(0, 1, 13), [0, .25, .55, .8, 1], [.080, .076, .062, .036, .004]); rings = []
    for i, p in enumerate(top):
        t = top[min(i + 1, 12)] - top[max(i - 1, 0)]; t /= np.linalg.norm(t); up = np.cross(t, (1., 0, 0)); rings.append([c + p + np.array((half[i] * math.cos(a), 0, 0)) + up * tall[i] * (math.sin(a) if math.sin(a) > 0 else math.sin(a) * .62) for a in np.linspace(0, 2 * math.pi, 17)[:-1]])
    v, f = loft(rings); P.add(v, f, [YELLOW if i // 16 < 3 else HORN for i in range(len(v))], h)
    v, f = loft([[c + (rx * math.cos(a), y, z + rz * math.sin(a)) for a in np.linspace(0, 2 * math.pi, 15)[:-1]] for y, z, rx, rz in ((-.18, -.064, .082, .038), (-.28, -.062, .068, .032), (-.38, -.070, .047, .026), (-.44, -.082, .027, .015), (-.465, -.088, .008, .005))]); P.add(v, f, [YELLOW if i // 14 < 2 else HORN for i in range(len(v))], {'jaw': 1.})
    for m in (1, -1):
        v, f = pipe([c + (m * .135, -.06, -.066), c + (m * .110, -.17, -.066), c + (m * .080, -.265, -.060)], [.014, .017, .012], 8); P.add(v, f, YELLOW, h)     # the gape
        v, f = pipe([c + (m * .064, -.292, .030), c + (m * .070, -.300, .028)], [.013, .010], 8); P.add(v, f, (.01, .01, .01, .8), h)                          # the nostril
        e = c + (m * .138, -.118, .038); out = np.array((m * .86, -.48, .06)); out /= np.linalg.norm(out); a1 = np.cross(out, (0, 0, 1)); a1 /= np.linalg.norm(a1); a2 = np.cross(out, a1); vs, cs = [], []
        ang = [0, 14, 24, 27, 46, 50, 90, 140]; tone = [(.004, .004, .004, .05)] * 3 + [(.60, .27, .03, .06)] * 2 + [(.02, .012, .008, .3)] * 3
        for q, k in zip(ang, tone): r = math.radians(q); vs.append([e + (out * math.cos(r) + (a1 * math.cos(b) + a2 * math.sin(b)) * math.sin(r)) * .044 for b in np.linspace(0, 2 * math.pi, 17)[:-1]]); cs += [k] * 16
        vs[0] = [p + (vs[1][i] - p) * .02 for i, p in enumerate(vs[0])]; v, f = loft(vs); P.add(v, f, cs, h)
        v, f = pipe([c + (m * .172, -.015, .070), c + (m * .170, -.075, .092), c + (m * .150, -.140, .088), c + (m * .112, -.205, .064)], [.022, .034, .030, .014], 10, .62); P.add(v, f, (*(BROWN * 1.1), .8), h)   # the brow, which makes the look
    for i in range(620):
        a = rng.uniform(-.65, math.pi + .65); y = rng.uniform(-.225, .20); q = np.interp(-y, [-.2, -.1, 0, .1, .18, .24], np.arange(6)); k = int(min(q, 4)); g = q - k; zz, rx, rz = (SKULL[k][j] * (1 - g) + SKULL[k + 1][j] * g for j in (0, 1, 2)); p = c + (rx * math.copysign(abs(math.cos(a)) ** .9, math.cos(a)), y, zz + rz * math.copysign(abs(math.sin(a)) ** .85, math.sin(a))) + np.array((math.cos(a), 0, math.sin(a))) * .006; n = np.array((math.cos(a), -.35 if y < 0 else 0., math.sin(a)))
        if abs(y + .118) < .055 and -.20 < math.sin(a) < .55: continue
        g = np.clip(math.sin(a) + .35, 0, 1); plume(plumes, p, np.array((0, 1., -.05)) + np.array((n[0], .0, n[2])) * (.32 if y < -.02 else .12), n, .085 + .08 * np.clip((y + .2) / .4, 0, 1), .042, 2, (BROWN * (1 - g) + GOLD * g) * rng.uniform(.75, 1.2), h, .10, 2, .006)


def feet(P, s, m):
    M = np.array((m, 1, 1)); v, f = pipe([HEEL * M + (0, .01, .06), (HEEL * .5 + FOOT * .5) * M, FOOT * M + (0, 0, .02)], [.075, .055, .060], 12); P.add(v, f, YELLOW, {'tarsus' + s: 1.})
    v, f = pipe([FOOT * M + (0, .07, .0), FOOT * M, FOOT * M + (0, -.09, -.005)], [.050, .072, .058], 12, .8); P.add(v, f, YELLOW, {'foot' + s: 1.})
    for ang, ln, b in ((-90, .40, 'toes'), (-52, .34, 'toes'), (-128, .36, 'toes'), (92, .24, 'hallux')):
        a = math.radians(ang); d = np.array((math.cos(a), math.sin(a), 0)); o = FOOT * M + d * .05 + (0, 0, -.015); k = [o, o + d * ln * .3 + (0, 0, .018), o + d * ln * .55 + (0, 0, -.012), o + d * ln * .8 + (0, 0, .004), o + d * ln + (0, 0, -.012)]
        q = curve(k, 11); r = np.interp(np.linspace(0, 1, 11), [0, .15, .3, .45, .55, .7, .8, 1], [.050, .040, .048, .036, .044, .034, .042, .034]); v, f = pipe(q, r, 10, .86); P.add(v, f, YELLOW, {b + s: 1.})
        t = o + d * ln; big = 1.35 if b == 'hallux' else 1.; c = curve([t - d * .01 + (0, 0, .012), t + d * .08 * big + (0, 0, .040 * big), t + d * .155 * big + (0, 0, .012), t + d * .185 * big + (0, 0, -.052)], 9); v, f = pipe(c, np.linspace(.030, .003, 9) * big, 9); P.add(v, f, HORN, {b + s: 1.})


def tack(P, tree):
    """Saddle, pad, girths, stirrups and the grip before the rider."""
    w = {'chest': 1.}; mid = lambda y: float(np.interp(-y, [-.05, .45, .85, 1.12], [1.88, 1.92, 2.04, 2.24]))
    def skin(y, a): o = Vector((0, y, mid(y))); d = Vector((math.sin(a), 0, math.cos(a))); h = tree.ray_cast(o + d * 2, -d); return np.array(h[0]), np.array(d)
    def sheet(ys, an, off, col):
        rows = [[(lambda p, d: p + d * off(y, a))(*skin(y, a)) for a in an] for y in ys]; back = [[(lambda p, d: p - d * .02)(*skin(y, a)) for a in an] for y in ys]; n = len(an); r = [a + b[::-1] for a, b in zip(rows, back)]; v, f = loft(r); P.add(v, f, col, w)
    sheet(np.linspace(-1.02, -.38, 8), np.radians(np.linspace(-82, 82, 23)), lambda y, a: .030, (.16, .030, .026, .95))
    sheet(np.linspace(-.985, -.955, 3), np.radians(np.linspace(-82, 82, 23)), lambda y, a: .036, (.55, .50, .40, .95)); sheet(np.linspace(-.445, -.415, 3), np.radians(np.linspace(-82, 82, 23)), lambda y, a: .036, (.55, .50, .40, .95))
    sheet(np.linspace(-.94, -.46, 13), np.radians(np.linspace(-66, 66, 25)), lambda y, a: .045 + .055 * math.exp(-(a / .42) ** 2) + math.exp(-(a / .50) ** 2) * (.10 * np.clip((-y - .82) / .10, 0, 1) ** 1.5 + .14 * np.clip((y + .60) / .12, 0, 1) ** 1.5), LEATHER)
    for y in (-.90, -.50):
        full = np.linspace(0, 2 * math.pi, 41)[:-1]; ring = []
        for dy, o in ((-.035, .008), (-.035, .036), (.035, .036), (.035, .008)): ring.append([(lambda p, d: p + d * o)(*skin(y + dy, a)) for a in full])
        v, f = loft(ring + [ring[0]], (False, False)); P.add(v, f, (.030, .022, .018, .6), w)
    for m in (1, -1):
        p, d = skin(-.70, m * 1.15); t = np.array((m * .57, -.74, 1.80)); v, f = pipe([p + d * .06, t + (0, 0, .10)], [.016, .014], 6, .4); P.add(v, f, LEATHER, w)
        for a, b in (((0, -.065, 0), (0, -.055, .08)), ((0, -.055, .08), (0, 0, .12)), ((0, 0, .12), (0, .055, .08)), ((0, .055, .08), (0, .065, 0))): v, f = pipe([t + a, t + b], [.009, .009], 6); P.add(v, f, (.10, .10, .105, .35), w)
        v, f = pipe([t + (0, -.066, 0), t + (0, .066, 0)], [.026, .026], 8, .3); P.add(v, f, (.10, .10, .105, .35), w)
        p, d = skin(-1.0, m * .55); q, e = skin(-1.02, m * .20); v, f = pipe([p + d * .02, p + d * .10 + (0, -.03, .06), q + e * .20 + (0, -.05, .02), q + e * .22 * np.array((0, 1, 1)) + (-m * .06, -.05, .02)], [.018] * 4, 9); P.add(v, f, (.030, .022, .018, .5), w)


def arms(P, s, m):
    M = np.array((m, 1, 1)); line = curve([S - (.12, 0, 0), S, E, WR, H], 25); r = [arm_radius(max(0, (i - 1) / 23)) for i in range(25)]; v, f = pipe(line * M, r, 12, .62); w = []
    for i in range(25):
        p = line[i]; x = p[0]; q = {'arm' + s: 1.} if x < E[0] - .12 else ({'fore' + s: 1.} if E[0] + .12 < x < WR[0] - .1 else ({'hand' + s: 1.} if x > WR[0] + .1 else (mix('arm' + s, 'fore' + s, (x - E[0] + .12) / .24) if x < WR[0] - .5 else mix('fore' + s, 'hand' + s, (x - WR[0] + .1) / .2)))); w += [q] * 12
    P.add(v, f, (*(BROWN * .8), .9), w)


def texture(path):
    """Four feathers side by side: a flight feather, a barred one, a small rounded one, a tail feather."""
    from PIL import Image
    from scipy.ndimage import gaussian_filter
    W, L = 256, 1024; out = np.zeros((L, W * 4, 4)); r = np.random.default_rng(5); y, x = np.mgrid[0:L, 0:W]; t = y / L; u = (x - W / 2) / (W * .47)
    for k in range(4):
        shaft = [-.28, -.10, 0, .0][k]; tipat = [.985, .975, .97, .985][k]; e = [2.6, 4., 1.9, 6.][k]; base = [.10, .12, .03, .08][k]
        wide = np.clip(1 - np.clip((t - .55) / (tipat - .55), 0, 1) ** e, 0, 1) ** .55 * np.clip((t - base * .3) / base, 0, 1) ** .6; wide = wide * np.interp(t, [0, .5, .62, .9, 1], [1, 1, .74, .62, .6]) if k == 0 else wide
        rag = gaussian_filter(r.normal(0, 1, (L, 1)), (5, 0)) * .10 + gaussian_filter(r.normal(0, 1, (L, 1)), (1.2, 0)) * .035; left = (shaft + 1) * wide; right = (1 - shaft) * wide; d = u - shaft; inside = (d > -left * (1 + rag)) & (d < right * (1 - rag)); 
        slope = t - np.abs(d) * .16; barb = np.sin(slope * L * .62 + gaussian_filter(r.normal(0, 1, (L, W)), 7) * 9); fine = gaussian_filter(r.normal(0, 1, (L, W)), (1.2, 5)); a = inside.astype(float)
        for _ in range([5, 4, 7, 4][k]):           # where the vane has come apart
            s0 = r.uniform(.35, .93); side = r.choice([-1, 1]); g = np.abs(slope - s0) < .0035 * np.clip(np.abs(d) * 2.2 - .5, 0, 2); a[g & (np.sign(d) == side)] = 0
        c = .78 + .10 * barb + .22 * fine; tone = np.ones((L, W, 3))
        if k == 1: tone *= (1 - .30 * (np.sin(slope * 46) > .35))[..., None]; tone = tone * (1 + .25 * np.clip(.35 - t, 0, 1))[..., None]
        if k == 3: b = np.clip((t - .74) / .05, 0, 1); tone = tone * (1.9 - 1.35 * b)[..., None]; tone *= (1 - .22 * (np.sin(slope * 52) > .5) * (1 - b))[..., None]
        if k == 2: edge = np.clip(1 - np.minimum(right - d, d + left) / .20, 0, 1) * (t > .3); tone = tone * (1 + .75 * edge ** 2)[..., None] * (.70 + .45 * t)[..., None]
        if k == 0: tone *= (1.25 - .45 * t)[..., None]
        sh = np.exp(-(d / (.030 * (1.15 - t))) ** 2) * (t < tipat); c = c[..., None] * tone * (1 - sh[..., None] * .1) + sh[..., None] * np.array((.42, .36, .28)); a = np.maximum(a, (sh > .5) & (t < tipat)); out[:, W * k:W * (k + 1), :3] = np.clip(c * .62 * np.interp(t, [0, .45], [.66, 1])[..., None] ** .5, 0, 1); out[:, W * k:W * (k + 1), 3] = a
    rgb = out[..., :3]; al = out[..., 3]; m = gaussian_filter(al, 6)[..., None] + 1e-4; fill = np.stack([gaussian_filter(rgb[..., i] * al, 6) for i in range(3)], -1) / m; out[..., :3] = np.where(al[..., None] > .5, rgb, np.clip(fill, 0, 1)); out[..., 3] = gaussian_filter(al, .7)
    Image.fromarray((np.clip(out, 0, 1) * 255 + .5).astype('uint8')).save(path, quality=92, method=6)


# --- together ------------------------------------------------------------------------------
def mesh(name, P, arm, mat):
    me = bpy.data.meshes.new(name); me.from_pydata(P.v, [], P.f); o = bpy.data.objects.new(name, me); bpy.context.scene.collection.objects.link(o); me.polygons.foreach_set('use_smooth', [True] * len(me.polygons)); me.materials.append(mat)
    c = me.color_attributes.new('Col', 'FLOAT_COLOR', 'POINT'); c.data.foreach_set('color', np.array(P.c, float).ravel()); me.color_attributes.active_color = c
    u = me.uv_layers.new(name='UVMap'); vi = np.empty(len(me.loops), int); me.loops.foreach_get('vertex_index', vi); u.data.foreach_set('uv', np.array(P.uv, float)[vi].ravel())
    gs = {}
    for i, w in enumerate(P.w):
        for b, x in w.items():
            if x > .004: gs.setdefault(b, {}).setdefault(round(x, 3), []).append(i)
    for b, d in gs.items(): g = o.vertex_groups.new(name=b); [g.add(ix, x, 'REPLACE') for x, ix in d.items()]
    if name in ('Eagle', 'Tack'):
        bm = bmesh.new(); bm.from_mesh(me); bmesh.ops.recalc_face_normals(bm, faces=bm.faces); bm.to_mesh(me); bm.free()
    o.parent = arm; m = o.modifiers.new('a', 'ARMATURE'); m.object = arm; print(name, sum(len(f) - 2 for f in P.f), 'triangles'); return o


def main(out):
    bpy.ops.wm.read_factory_settings(use_empty=True); bv, bf = body_shape(); core = make('core', bv, bf, 6500); me = core.data; V = np.array([v.co[:] for v in me.vertices]); F = [list(p.vertices) for p in me.polygons]
    tree = BVHTree.FromPolygons([Vector(p) for p in V], F); tri = [(V[f[0]], V[f[i]], V[f[i + 1]]) for f in F for i in range(1, len(f) - 1)]; area = np.array([np.linalg.norm(np.cross(b - a, c - a)) / 2 for a, b, c in tri])
    skin, pl, tk, bk = Parts(), Parts(), Parts(), Parts(); skin.add(V, F, [(*(coat_colour(p) * .8), .95) for p in V], [weigh(p) for p in V]); head(skin, pl); tack(tk, tree)
    for s, m in (('L', 1), ('R', -1)): arms(skin, s, m); feet(skin, s, m); wing(pl, s, m)
    tail(pl); coat(pl, tree, tri, area); back(bk, tri); bpy.data.objects.remove(core)
    ad = bpy.data.armatures.new('Rig'); arm = bpy.data.objects.new('Rig', ad); bpy.context.scene.collection.objects.link(arm); bpy.context.view_layer.objects.active = arm; bpy.ops.object.mode_set(mode='EDIT')
    for n, u, p in BONES: b = ad.edit_bones.new(n); b.head = p; b.tail = Vector(p) + Vector((0, 0, .15)); b.parent = ad.edit_bones.get(u)
    bpy.ops.object.mode_set(mode='OBJECT'); mats = [bpy.data.materials.new(n) for n in ('skin', 'plumes')]; mesh('Eagle', skin, arm, mats[0]); mesh('Plumes', pl, arm, mats[1]); mesh('Tack', tk, arm, mats[0]); mesh('Back', bk, arm, mats[1]); texture(out + '/T_Eagle_Plumes.webp')
    if os.environ.get('KEEP'): bpy.ops.wm.save_as_mainfile(filepath=out + '/../eagle_work.blend')
    bpy.ops.object.select_all(action='SELECT'); bpy.ops.export_scene.gltf(filepath=out + '/eagle.glb', export_format='GLB', use_selection=True, export_materials='PLACEHOLDER', export_vertex_color='ACTIVE', export_yup=True, export_animations=False, export_skins=True, export_all_influences=False)


if __name__ == '__main__': main(sys.argv[1])

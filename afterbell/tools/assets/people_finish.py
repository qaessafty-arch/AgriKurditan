"""Second half of build_people.py: seams and pockets on the draped clothes,
boots, belts, chest rig, pack and headwear as lofted pieces, the baked
textures and people.glb. Generic cut: no unit's uniform, badge or flag.
"""
import bpy, json, math, os, struct, sys
import numpy as np
from mathutils import Vector
from mathutils.bvhtree import BVHTree
from PIL import Image, ImageFilter
import people_cloth as pc
import people_folds as pf
from people_body import sm, classic, SHOULDER, HIP

SIZE = int(os.environ.get('PEOPLE_SIZE', 2048))
# where each piece sits in the shared texture: x, y, width, height
RECT = {
    'Jacket': (0, 0, .6, .6), 'TrousersFull': (.6, 0, .4, .4), 'TrousersStraight': (.6, .4, .4, .4),
    'Boot': (0, .6, .2, .2), 'Pouch': (.2, .6, .14, .2), 'Pack': (.34, .6, .26, .2),
    'Sash': (0, .8, .35, .1), 'Wound': (0, .9, .35, .033), 'WoundDark': (0, .933, .35, .033), 'WoundRed': (0, .966, .35, .034), 'Dress': (.35, .8, .15, .2), 'Cap': (.5, .8, .15, .12), 'Crown': (.5, .92, .15, .08),
    'NeckScarf': (.65, .8, .35, .045), 'WoundCheck': (.65, .845, .35, .045), 'Collar': (.65, .89, .2, .11), 'Belt': (.85, .89, .15, .035),
    'Strap': (.85, .925, .15, .035), 'Tail': (.85, .96, .15, .025), 'Shirt': (.85, .985, .15, .015),
}
PAD = 6 / SIZE
CLOTH, LEATHER, CANVAS, METAL, RUBBER = range(5)
ROUGH = [.92, .52, .86, .38, .8]
WEAVE = .16      # metres of cloth one tile of the weave covers
INK, RED = (.16, .15, .15), (.42, .075, .06)      # what a woven pattern leaves of the cloth's own colour
HEAD = np.array([0, 1.69, -.012])


def rect(name):
    x, y, w, h = RECT[name]
    return x + PAD, y + PAD, w - 2 * PAD, h - 2 * PAD


class Piece:
    def __init__(self, name):
        self.name = name; self.low = self.high = None; self.maps = None; self.copies = [np.eye(4)]


def grid_object(name, P, closed, uv_rect):
    """A sheet of points P[rows, columns] as a mesh with texture places."""
    h, w = P.shape[:2]
    p = P.reshape(-1, 3)
    i = np.arange(h * w).reshape(h, w)
    f = np.stack([i[:-1, :-1], i[:-1, 1:], i[1:, 1:], i[1:, :-1]], -1).reshape(-1, 4)
    me = bpy.data.meshes.new(name)
    me.from_pydata(pc.zup(p).tolist(), [], f.tolist())
    x, y, rw, rh = uv_rect
    U = np.stack(np.meshgrid(x + rw * np.linspace(0, 1, w), y + rh * np.linspace(0, 1, h)), -1).reshape(-1, 2)
    ul = me.uv_layers.new(name='UV'); ul.data.foreach_set('uv', U[f.ravel()].ravel())
    me.polygons.foreach_set('use_smooth', [True] * len(me.polygons))
    o = bpy.data.objects.new(name, me); bpy.context.collection.objects.link(o)
    return o


def loft(name, f, low, high, colour, closed=True):
    """f(u, v) on arrays -> positions; colour(u, v) -> shade, second, kind.
    The low sheet samples the same function, so the bake lines up exactly."""
    pc_ = Piece(name); r = rect(name)
    def sheet(n):
        u, v = np.meshgrid(np.linspace(0, 1, n[0]), np.linspace(0, 1, n[1]))
        return u, v
    u, v = sheet(low); pl = f(u, v)
    if closed: pl[:, -1] = pl[:, 0]
    pc_.low = grid_object(name, pl, closed, r)
    pc_.colour = [np.broadcast_to(c, u.shape).ravel().astype(float) for c in colour(u, v)]
    u, v = sheet(high); ph = f(u, v)
    if closed: ph[:, -1] = ph[:, 0]
    pc_.high = grid_object(name + 'H', ph, closed, r); pc_.grid = high
    x, y, rw, rh = RECT[name]
    n = (max(int(rw * SIZE), 2), max(int(rh * SIZE), 2))
    u, v = np.meshgrid(np.clip((np.arange(n[0]) + .5) / n[0], 0, 1), np.clip((np.arange(n[1]) + .5) / n[1], 0, 1))
    pc_.maps = [np.broadcast_to(c, u.shape).astype(float) for c in colour(u, v)]
    # outward faces
    for o in (pc_.low, pc_.high): face_out(o, closed)
    return pc_


def face_out(o, closed):
    p = pc.points(o); n = pc.normals(o)
    c = p.mean(0)
    if ((p - c) * n).sum() < 0: o.data.flip_normals()


def garment(name, blend, work, folds_, body):
    pc_ = Piece(name)
    with bpy.data.libraries.load(os.path.abspath(work + blend + '.blend')) as (src, dst):
        dst.objects = [n for n in src.objects if n in ('jacket', 'trousers')]
    hi = dst.objects[0]; bpy.context.collection.objects.link(hi); hi.name = name + 'H'
    ids = np.load(work + blend + '.npz')['ids']
    # the low mesh: the same faces before they were split, at the draped places
    lo, w, ids2 = pc.part_of(body, ids, name)
    assert len(ids2) == len(ids), (len(ids2), len(ids))
    p = pc.points(hi)
    if name == 'Jacket':      # wool lies calmer on the body than on the sleeves
        k = ((1 - sm(.14, .19, np.abs(pc.read(hi, 'rx')))) * .75)[:, None]
        p = p * (1 - k) + pc.smooth(hi, p, 14) * k; pc.put(hi, p)
    # the widest folds are the mesh's own: they show in its outline
    p = p + pc.normals(hi) * folds_(*(pc.read(hi, 'r' + c).astype(float) for c in 'xyz'), big=True)[:, None]; pc.put(hi, p)
    q = pc.smooth(hi, p, 1)[:len(ids)]
    pc.put(lo, q)
    m = hi.modifiers.new('s', 'SUBSURF'); m.levels = m.render_levels = 1; m.boundary_smooth = 'PRESERVE_CORNERS'
    bpy.context.view_layer.objects.active = hi; bpy.ops.object.modifier_apply(modifier='s')
    # the body's layout, packed to fill its square
    bpy.ops.object.select_all(action='DESELECT'); lo.select_set(True); bpy.context.view_layer.objects.active = lo
    bpy.ops.object.mode_set(mode='EDIT'); bpy.ops.mesh.select_all(action='SELECT'); bpy.ops.uv.select_all(action='SELECT')
    bpy.ops.uv.average_islands_scale(); bpy.ops.uv.pack_islands(margin=.012, rotate=True); bpy.ops.object.mode_set(mode='OBJECT')
    ul = lo.data.uv_layers[0]; a = np.empty(len(ul.data) * 2); ul.data.foreach_get('uv', a); a = a.reshape(-1, 2)
    a = (a - a.min(0)) / (a.max(0) - a.min(0)).max()
    x, y, rw, rh = rect(name); ul.data.foreach_set('uv', (a * [rw, rh] + [x, y]).ravel())
    pc_.low, pc_.high, pc_.weights = lo, hi, w; pc_.ids = ids; pc_.folds = folds_; pc_.rest = classic(body.p[ids])
    n = len(ids); pc_.colour = [np.ones(n), np.zeros(n), np.zeros(n)]
    return pc_


def hang_outside(jacket, trousers, gap=.016):
    """The jacket's skirt lies over the trousers, never through them."""
    me = trousers.low.data
    t = BVHTree.FromPolygons([v.co[:] for v in me.vertices], [list(q.vertices) for q in me.polygons])
    for o in (jacket.high, jacket.low):
        p = pc.points(o); k = np.nonzero((p[:, 1] < 1.05) & (np.abs(p[:, 0]) < .3))[0]
        for i in k:
            d = Vector((p[i, 0], -(p[i, 2] + .03), 0)); r = d.length; d /= max(r, 1e-6)
            hit = t.ray_cast(Vector((0, .03, p[i, 1])) + d * .5, -d)[0]
            if hit is None: continue
            want = (hit.xy - Vector((0, .03))).length + gap
            if r < want: p[i, 0] += d.x * (want - r); p[i, 2] -= d.y * (want - r)
        pc.put(o, p)


def neckline(jacket):
    """The rough edge at the throat drawn in to a clean ring under the collar."""
    for o in (jacket.high, jacket.low):
        p = pc.points(o); e = np.empty(len(o.data.loops), int); o.data.loops.foreach_get('edge_index', e)
        rim = np.unique(pc.edges(o)[np.bincount(e, minlength=len(o.data.edges)) == 1])
        rim = rim[(p[rim, 1] > 1.40) & (np.abs(p[rim, 0]) < .2)]
        a = np.arctan2(p[rim, 2] + .036, p[rim, 0])
        p[rim] = np.stack([np.cos(a) * .062, 1.480 - .014 * np.sin(a), -.036 + np.sin(a) * .063], 1)
        hem = np.unique(pc.edges(o)[np.bincount(e, minlength=len(o.data.edges)) == 1]); hem = hem[(p[hem, 1] < 1.0) & (np.abs(p[hem, 0]) < .3)]
        near = (p[:, 1] < .90) & (np.abs(p[:, 0]) < .3); p[near, 1] = np.maximum(p[near, 1], .862); p[hem, 1] = .858
        pc.put(o, p)


class Surface:
    """Points on a garment by direction and height."""
    def __init__(self, o):
        me = o.data
        self.t = BVHTree.FromPolygons([v.co[:] for v in me.vertices], [list(q.vertices) for q in me.polygons])
    def at(self, ang, y, out=0.0, centre=-.03):
        d = Vector((math.cos(ang), -math.sin(ang), 0))
        o = Vector((0, -centre, y)) + d * .6
        hit, nn, _, _ = self.t.ray_cast(o, -d)
        if hit is None: hit = Vector((0, -centre, y)) + d * .15
        g = np.array([hit.x, hit.z, -hit.y]); u = np.array([d.x, d.z, -d.y])
        return g + u * out
    def ring(self, y, out, n=64, soft=3, tilt=0.0):
        r = np.array([np.linalg.norm((self.at(k / n * 2 * math.pi, y + tilt * math.sin(k / n * 2 * math.pi)) - [0, 0, -.03])[[0, 2]]) for k in range(n)])
        for _ in range(soft): r = np.maximum(r, (np.roll(r, 1) + np.roll(r, -1)) / 2)
        for _ in range(soft): r = (np.roll(r, 1) + r * 2 + np.roll(r, -1)) / 4
        return r + out


def per(r, u):
    """A ring of radii read at u (0..1 round), smoothly."""
    n = len(r); f = np.mod(u, 1) * n; i = np.floor(f).astype(int); t = f - i; t = t * t * (3 - 2 * t)
    return r[i % n] * (1 - t) + r[(i + 1) % n] * t


def folds(u, v, seed, along=9, n=5):
    """Uneven cloth ridges running round a wound piece."""
    g = np.random.default_rng(seed); h = 0
    for _ in range(n):
        k, a, ph, s = g.integers(1, 4), g.uniform(.15, .5), g.uniform(0, 6.3), g.uniform(.7, 1.3)
        h = h + np.abs(np.sin((v * along * s + a * np.sin(u * 2 * math.pi * k + ph)) * math.pi)) ** 1.6
    return h / n


def pieces(b, work):
    out = []
    jk = garment('Jacket', 'jacket', work, pf.jacket, b)
    out.append(jk)
    tf = garment('TrousersFull', 'full', work, pf.trousers, b); out.append(tf)
    ts = garment('TrousersStraight', 'straight', work, pf.trousers, b); out.append(ts)
    # same cloth, same layout, so it shares the straight pair's baked folds
    fi = garment('TrousersStraight', 'fitted', work, pf.trousers, b); fi.name = 'TrousersFitted'; fi.nobake = True; out.append(fi)
    hang_outside(jk, tf); neckline(jk)
    S = Surface(jk.low)
    plain = lambda kind, shade=1.0: (lambda u, v: (np.full_like(u, shade), np.zeros_like(u), np.full_like(u, kind)))
    def ringed(r, y, u, out_, cz=-.03):
        a = u * 2 * math.pi; R = per(r, u) + out_
        return np.stack([np.cos(a) * R, y, cz + np.sin(a) * R], -1)
    # sash: wound several times, tucked, over the jacket's waist
    w0, w1 = S.ring(1.0, .004), S.ring(1.09, .004)
    def sash(u, v):
        f = folds(u, v, 3, 6); edge = np.sin(np.clip(v, 0, 1) * math.pi) ** .35
        a = u * 2 * math.pi
        return ringed(w0, .968 + .118 * v + .006 * np.sin(a + 1), u, (per(w1, u) - per(w0, u)) * v + (.009 + .013 * f) * edge + .003)
    out.append(loft('Sash', sash, (33, 8), (420, 120), lambda u, v: (.62 + .46 * folds(u, v, 3, 6), np.zeros_like(u), np.zeros_like(u))))
    # narrow woven lines along the cloth, plain: no region's pattern
    def lines(u, v):
        w = np.mod((v + .055 * folds(u, v, 3, 6) + .01 * np.sin(u * 4 * math.pi)) * 7, 1)
        return .8 * (np.abs(w - .3) < .07) + .55 * (np.abs(w - .5) < .035)
    out[-1].print = (lines, (.40, .36, .33))
    # belt with a plain buckle
    bl = S.ring(1.03, .003)
    def belt(u, v):
        lip = np.sin(np.clip(v, 0, 1) * math.pi) ** .2
        d = np.abs((u - .25 + .5) % 1 - .5)
        buckle = (d < .021) & ~((d < .013) & (np.abs(v - .5) < .27))
        return ringed(bl, 1.008 + .044 * v, u, .006 * lip + .0045 * buckle - .002)
    def belt_c(u, v):
        d = np.abs((u - .25 + .5) % 1 - .5); buckle = (d < .021) & ~((d < .013) & (np.abs(v - .5) < .27))
        st = (np.abs(np.abs(v - .5) - .38) < .03) * (np.mod(u * 140, 1) < .6)
        return 1 - .25 * st, np.zeros_like(u), np.where(buckle, METAL, LEATHER)
    out.append(loft('Belt', belt, (33, 4), (400, 40), belt_c))
    # collar: stands, then folds over; open at the throat
    nk = S.ring(1.455, 0, soft=4)
    def collar(u, v):
        a = math.pi / 2 + .05 + u * (2 * math.pi - .10)          # from the throat round the back
        fr = np.abs(u - .5) * 2                                     # 1 at the two points
        rise = np.interp(v, [0, .3, .42, .52, 1], [-.012, .026, .031, .026, -.016])
        outw = np.interp(v, [0, .3, .42, .52, 1], [.0, .001, .006, .012, .030])
        rise = np.where(v > .5, rise - .022 * sm(.75, 1, fr) * (v - .5) * 2, rise)
        R = .072 + .006 * np.abs(np.cos(a)) + outw * 1.25 + .004 * sm(.8, 1, fr)
        y = 1.476 + rise - .014 * np.sin(a)
        return np.stack([np.cos(a) * R, y, -.036 + np.sin(a) * R * 1.02], -1)
    out.append(loft('Collar', collar, (25, 8), (300, 90), lambda u, v: (1 - .3 * (np.abs(v - .94) < .012) - .2 * (np.abs(v - .42) < .02), np.zeros_like(u), np.zeros_like(u)), closed=False))
    # a plain undershirt closes the gap between the jacket and the throat
    def shirt(u, v):
        a = u * 2 * math.pi; k = [0, .45, .72, .86, 1]
        r_ = .054 + .006 * np.abs(np.cos(a)) ** 2 + .014 * (1 - sm(.2, .95, np.sin(a))) + np.interp(v, k, [.018, .006, .002, -.001, -.030])
        return np.stack([np.cos(a) * r_, np.interp(v, k, [1.458, 1.478, 1.491, 1.490, 1.472]) - .012 * np.sin(a), -.036 + np.sin(a) * r_], -1)
    out.append(loft('Shirt', shirt, (25, 7), (200, 40), lambda u, v: (.95 - .3 * (np.abs(v - .55) < .03) - .3 * (v < .25) - .5 * (v > .88), np.zeros_like(u), np.zeros_like(u))))
    # boots: rings along the foot, then up the leg
    K = np.array([  # t, centre z, centre y, tilt (0 upright ring facing ahead, 90 flat ring round the leg), half width, half height above and below
        [0, .190, .034, 0, .006, .010, .010], [.05, .186, .038, 0, .036, .030, .028], [.14, .165, .042, 0, .050, .038, .036], [.28, .114, .050, 5, .056, .047, .044],
        [.42, .058, .060, 18, .050, .056, .058], [.54, .008, .074, 32, .043, .064, .083], [.64, -.028, .094, 42, .042, .060, .121], [.72, -.050, .120, 60, .044, .056, .086],
        [.80, -.062, .146, 80, .046, .054, .060], [.90, -.068, .182, 90, .048, .053, .053], [1, -.066, .235, 90, .054, .058, .058]])
    def boot(u, v):
        g = lambda k: np.interp(v, K[:, 0], K[:, k])
        a = u * 2 * math.pi; c, s = np.cos(a), np.sin(a)
        e = .82; cx = np.sign(c) * np.abs(c) ** e; sy = np.sign(s) * np.abs(s) ** e
        t = np.radians(g(3)); tip = np.clip(v / .012, 0, 1); W, H = g(4) * tip, np.where(s > 0, g(5), g(6)) * tip      # closed at the toe
        q = marks(u, v, cx * W)
        lift = q['strand'] * .0034 + q['eye'] * .0016 - q['tongue'] * .0022 + .0032 * q['roll'] - .0016 * q['seam']; lift = lift * tip
        # the leather breaks across the toes where the foot bends, and slumps at the ankle
        flex = sm(.24, .30, v) * (1 - sm(.40, .46, v)) * sm(.1, .5, s)
        wr = .0019 * flex * (np.sin(v * 128 + 1.1 * np.cos(a) + .9 * np.sin(a * 3)) + .5 * np.sin(v * 233 + 3 * np.cos(a * 2))) + .0040 * np.sin(v * 74 + 2.2 * np.sin(a * 2 + .5)) * sm(.50, .60, v) * (1 - sm(.80, .92, v)) * (1 - .8 * q['tongue'])
        X = cx * (W + lift + wr); L = sy * (H + lift + wr)
        y = g(2) + L * np.cos(t); z = g(1) + L * np.sin(t)      # the top leans forward to the shin, the bottom back to the heel
        sole = sm(-.24, -.31, s) * (v > .02) * (v < .67)       # a thick welted sole, its heel a step lower
        y = np.maximum(y - .007 * sole, .007 * ((v > .38) & (v < .50)))
        tread = .0028 * sole * (np.abs(np.mod(v * 34, 1) - .5) < .17) * sm(-.40, -.46, s)      # notches cut in its side
        X = X + np.sign(cx) * (.013 * sole - tread) * np.abs(cx) * tip
        z = z + (.007 * sole - tread) * (1 - sm(.02, .10, v))
        return np.stack([.111 + HIP + X, y, z], -1)
    def marks(u, v, x):
        """Where the laces, eyelets, tongue, padded top and seams of a boot are."""
        s = np.sin(u * 2 * math.pi); ax = np.abs(x); up = s > .3
        on = up * sm(.40, .43, v) * (1 - sm(.93, .95, v)); row = v * 15
        gap = on * (ax < .015)
        k = np.mod(row + x / .015 * .5, 1), np.mod(row - x / .015 * .5, 1)      # two laces crossing at every row
        strand = gap * np.maximum(np.abs(k[0] - .5) < .15, np.abs(k[1] - .5) < .15)
        eye = on * (((ax - .0185) / .0030) ** 2 + ((np.mod(row, 1) - .5) / .13) ** 2 < 1)
        ln = lambda d, w: np.exp(-(d / w) ** 2)
        side = (s < .72) * (s > -.2)
        seam = ln(v - .20 - .015 * s, .0045) * (s > -.2) + ln(v - .212 - .015 * s, .0035) * (s > -.2) * .7 \
            + ln(v - .47 - .10 * s, .004) * side + ln(v - .83, .004) * (~gap.astype(bool)) + ln(ax - .0245, .0011) * on
        return {'strand': strand, 'eye': eye, 'tongue': gap * (1 - strand), 'roll': ln(v - .955, .028) * (1 - gap), 'seam': np.clip(seam, 0, 1)}
    def boot_c(u, v):
        s = np.sin(u * 2 * math.pi); x = np.cos(u * 2 * math.pi) * np.interp(v, K[:, 0], K[:, 4])
        q = marks(u, v, x)
        rub = .10 * np.sin(v * 91 + 7 * s) * np.sin(u * 57 + 3 * v) + .16 * (1 - sm(.04, .17, v)) * (s > 0)      # scuffed toe
        shade = 1 + rub - .50 * q['tongue'] + .34 * q['strand'] - .45 * q['seam'] - .25 * (np.abs(s + .23) < .035) * (v > .02) * (v < .67)
        welt = (np.abs(s + .34) < .030) & (v < .67)
        stitch = welt & (np.mod(v * 120, 1) < .55)
        rubber = (s < -.27) & (v < .67)
        shade = np.where(rubber, 1 + 1.1 * stitch + .35 * welt - .45 * (np.abs(np.mod(v * 34, 1) - .5) < .17) * (s < -.42), shade)
        return shade, np.zeros_like(u), np.where(rubber, RUBBER, np.where(q['eye'], METAL, LEATHER))
    bt = loft('Boot', boot, (21, 19), (420, 420), boot_c); out.append(bt)
    bt.mirror = True
    # a magazine pouch, made once about the origin (front +z)
    def pouch(u, v):
        a = u * 2 * math.pi; c, s = np.cos(a), np.sin(a); e = .32
        cx = np.sign(c) * np.abs(c) ** e; cz = np.sign(s) * np.abs(s) ** e
        cap = np.interp(v, [0, .04, .1, .9, .96, 1], [0, .86, 1, 1, .88, 0])
        y = np.interp(v, [0, .04, .1, .9, .96, 1], [-.076, -.076, -.068, .066, .074, .074])
        flap = sm(-.004, .002, y) * (np.abs(v - .5) < .46)
        W, D = .036 * cap, .021 * cap
        bulge = 1 + .05 * np.sin(np.clip((y + .076) / .15, 0, 1) * math.pi)
        W, D = W * bulge + .0035 * flap, D * bulge + .0035 * flap
        strap = (np.abs(cx * W) < .009) * (cz > .5) * (y > -.035)
        snap = np.sqrt(np.clip(1 - ((cx * W) ** 2 + (y + .024) ** 2) / .005 ** 2, 0, 1)) * (cz > .5)
        crease = .0018 * np.sin(y * 210 + cx * 3) * (y < -.004)
        D = D + .0025 * strap + .003 * snap + crease
        return np.stack([cx * W, y, cz * D], -1)
    def pouch_c(u, v):
        a = u * 2 * math.pi; x = np.sign(np.cos(a)) * np.abs(np.cos(a)) ** .32 * .036; s = np.sin(a)
        y = np.interp(v, [0, .04, .1, .9, .96, 1], [-.076, -.076, -.068, .066, .074, .074])
        snap = (x ** 2 + (y + .024) ** 2 < .0055 ** 2) & (s > 0)
        edge = np.abs(y + .001) < .0022
        return 1 - .45 * edge - .12 * ((np.abs(np.abs(x) - .009) < .001) & (s > 0) & (y > -.035)), np.zeros_like(u), np.where(snap, METAL, CANVAS)
    po = loft('Pouch', pouch, (13, 9), (220, 220), pouch_c); out.append(po)
    po.copies = []
    for i in range(4):
        ang = math.pi / 2 + (i - 1.5) * .50
        at = S.at(ang, 1.14, .028); M = np.eye(4); th = math.pi / 2 - ang
        M[:3, :3] = np.array([[math.cos(th), 0, math.sin(th)], [0, 1, 0], [-math.sin(th), 0, math.cos(th)]])
        M[:3, 3] = at; po.copies.append(M)
    # webbing that carries it: a chest band and two straps over the shoulders
    ch = S.ring(1.165, .002)
    def band_path(v):
        a = v * 2 * math.pi
        return ringed(ch, np.full_like(v, 1.165), v, .009), np.stack([np.cos(a), np.zeros_like(a), np.sin(a)], -1)
    def shoulder(side):
        pts = [S.at(math.pi / 2 - side * .42, 1.20, .014)]
        for y, t in ((1.26, .52), (1.32, .64), (1.37, .76)): pts.append(S.at(math.pi / 2 - side * t, y, .016))
        for z in np.linspace(.03, -.12, 7):
            h = S.t.ray_cast(Vector((side * (.124 + SHOULDER * .5), -z, 1.8)), Vector((0, 0, -1)))[0]
            pts.append(np.array([side * (.124 + SHOULDER * .5), (h.z if h else 1.45) + .017, z]))
        for k, y in enumerate((1.36, 1.30, 1.24, 1.18)): pts.append(S.at(-math.pi / 2 + side * (.7 - .36 * k), y, .016))
        p = np.array(pts); d = np.r_[0, np.cumsum(np.linalg.norm(np.diff(p, axis=0), axis=1))]; d /= d[-1]
        sp = np.linspace(0, 1, 40); q = np.stack([np.interp(sp, d, p[:, k]) for k in range(3)], 1)
        for _ in range(3): q[1:-1] = (q[:-2] + 2 * q[1:-1] + q[2:]) / 4
        return sp, q
    def webbing(path, half):
        def f(u, v):
            P, N = path(v)
            T_ = np.gradient(P, axis=0); T_ /= np.maximum(np.linalg.norm(T_, axis=-1, keepdims=True), 1e-9)
            B_ = np.cross(N, T_); B_ /= np.maximum(np.linalg.norm(B_, axis=-1, keepdims=True), 1e-9)
            a = u * 2 * math.pi; c, s = np.cos(a), np.sin(a)
            x = np.sign(c) * np.abs(c) ** .3 * half; h = np.sign(s) * np.abs(s) ** .3 * .0022
            h = h + .0007 * np.sin(x * 2200) * (s > 0)
            out_ = P + B_ * x[..., None] + N * h[..., None]
            # it lies on the cloth across its whole width
            flat = out_.reshape(-1, 3); hh = h.reshape(-1)
            for i, p in enumerate(flat):
                loc, nn, _, _ = S.t.find_nearest(Vector((p[0], -p[2], p[1])))
                if loc is None: continue
                n_ = np.array([nn.x, nn.z, -nn.y]); d = float((p - [loc.x, loc.z, -loc.y]) @ n_); want = .0095 + float(hh[i])
                if d < want: flat[i] = p + n_ * (want - d)
            return flat.reshape(out_.shape)
        return f
    webc = lambda u, v: (1 - .22 * (np.abs(np.abs(np.cos(u * 2 * math.pi)) - .55) < .05), np.zeros_like(u), np.full_like(u, CANVAS))
    bd = loft('Strap', webbing(band_path, .021), (7, 29), (60, 300), webc); out.append(bd); bd.name = 'Band'
    for side in (1, -1):
        sp, q = shoulder(side)
        nrm = q - np.array([side * .05, 1.27, -.03]); nrm /= np.linalg.norm(nrm, axis=1, keepdims=True)
        path = lambda v, q=q, nrm=nrm: (np.stack([np.interp(v, sp, q[:, k]) for k in range(3)], -1), np.stack([np.interp(v, sp, nrm[:, k]) for k in range(3)], -1))
        st = loft('Strap', webbing(path, .019), (7, 21), (60, 300), webc); st.name = 'Strap%d' % (side > 0); st.nobake = True; out.append(st)
    # field pack
    back = S.at(-math.pi / 2, 1.27, 0)
    def pack(u, v):
        a = u * 2 * math.pi; c, s = np.cos(a), np.sin(a); e = .5
        cx = np.sign(c) * np.abs(c) ** e; cz = np.sign(s) * np.abs(s) ** e
        t = np.interp(v, [0, .05, .14, .86, .95, 1], [0, .8, 1, 1, .8, 0]); y = np.interp(v, [0, .05, .14, .86, .95, 1], [-.17, -.17, -.15, .145, .17, .172])
        flap = sm(.018, .024, y) * (v < .97)
        W = .135 * t * (1 + .05 * np.sin((y + .17) / .34 * math.pi)) + .004 * flap; D = .066 * t * (1 + .1 * np.sin((y + .17) / .3 * math.pi)) + .004 * flap
        pk = (1 - sm(.062, .066, np.abs(cx * W))) * (1 - sm(.045, .049, np.abs(y + .075))) * (s < 0)
        sr = ((np.abs(np.abs(cx * W) - .08) < .011) * (s < -.0) * (y > -.12))
        cr = .003 * np.sin(y * 60 + 2.2 * np.sin(cx * 4)) + .002 * np.sin(cx * W * 130 + y * 40)
        D = D + .016 * pk + .003 * sr + cr
        return np.stack([cx * W, y, -(-cz) * D], -1) + (back + [0, 0, -.068])
    def pack_c(u, v):
        a = u * 2 * math.pi; x = np.sign(np.cos(a)) * np.abs(np.cos(a)) ** .5 * .14; s = np.sin(a)
        y = np.interp(v, [0, .05, .14, .86, .95, 1], [-.17, -.17, -.15, .145, .17, .172])
        sr = (np.abs(np.abs(x) - .08) < .011) & (s < 0) & (y > -.12); bk = sr & (np.abs(y + .01) < .009)
        ed = (np.abs(y - .02) < .003) | ((np.abs(np.abs(x) - .064) < .002) & (np.abs(y + .075) < .05) & (s < 0)) | ((np.abs(np.abs(y + .075) - .047) < .002) & (np.abs(x) < .066) & (s < 0))
        return 1 - .4 * ed - .18 * (sr & ~bk), np.zeros_like(u), np.where(bk, METAL, CANVAS)
    out.append(loft('Pack', pack, (21, 13), (300, 300), pack_c))
    # headwear
    def wound(u, v):
        a = u * 2 * math.pi; f = folds(u, v, 11, 4.2)
        y = HEAD[1] - .012 + .112 * v + .020 * np.sin(a)
        pr = np.sin(np.clip(v * .94 + .03, 0, 1) * math.pi)
        rx = .086 + .024 * pr - .010 * v + .013 * f * pr ** .3; rz = .106 + .023 * pr - .016 * v + .013 * f * pr ** .3
        return np.stack([np.cos(a) * rx, y, HEAD[2] + np.sin(a) * rz], -1)
    def weave(u, v): return ((np.floor(u * 44) % 3 != 0) | (np.floor(v * 11) % 3 != 0))
    out.append(loft('Wound', wound, (45, 11), (440, 140), lambda u, v: (.66 + .42 * folds(u, v, 11, 4.2), np.where(weave(u, v), 0, .75), np.zeros_like(u))))
    # the scarves with a woven pattern: drawn thread by thread in the texture,
    # following the cloth round the head and broken where one turn covers the next
    def turns(u, v): return v + .012 * np.sin(u * 4 * math.pi + 1) + .055 * folds(u, v, 11, 4.2)
    def scattered(u, v):
        w = turns(u, v) * 8; row = np.floor(w); a, c = np.mod(u * 44 + .5 * np.mod(row, 2), 1) - .5, np.mod(w, 1) - .5
        d = np.abs(a) * 1.25 + np.abs(c)
        return np.where(d < .30, 1, .7 * (np.abs(c) < .07) * (np.abs(a) < .42))
    def net(u, v):
        a, c = np.mod(u * 64, 1) - .5, np.mod(turns(u, v) * 10, 1) - .5
        return np.where(np.maximum(np.abs(a), np.abs(c)) > .42, .85, .8 * (np.abs(a) + np.abs(c) < .13))
    wrap = lambda u, v: (.66 + .42 * folds(u, v, 11, 4.2), np.zeros_like(u), np.zeros_like(u))
    for name, draw, ink in ('WoundDark', scattered, INK), ('WoundRed', scattered, RED), ('WoundCheck', net, RED):
        out.append(loft(name, wound, (45, 11), (440, 140), wrap)); out[-1].print = (draw, ink)
    def crown(u, v):
        a = u * 2 * math.pi; s = np.cos(v * math.pi / 2); r_ = 1 + .05 * np.sin(a * 5 + v * 4) * np.sin(v * math.pi)
        return np.stack([np.cos(a) * .088 * s * r_, HEAD[1] + .082 + .034 * np.sin(v * math.pi / 2) + .014 * np.sin(a) * s, HEAD[2] + np.sin(a) * .1 * s * r_], -1)
    out.append(loft('Crown', crown, (21, 5), (160, 60), lambda u, v: (.9 + .1 * np.sin(u * 30), np.zeros_like(u), np.zeros_like(u))))
    def tail(u, v):
        x = (u - .5) * (.05 + .06 * v); pl = .006 * np.sin(u * 19 + v * 3)
        y = HEAD[1] + .025 - .245 * v
        return np.stack([.03 + x, y, -.124 - .03 * np.sin(v * math.pi) - .022 * v + pl], -1)
    out.append(loft('Tail', tail, (7, 8), (90, 160), lambda u, v: (.85 + .15 * np.sin(u * 19 + v * 3), np.zeros_like(u), np.zeros_like(u)), closed=False))
    out[-1].both = True
    def cap(u, v):
        a = u * 2 * math.pi
        # crown from the band up; the peak is drawn out of the band's front
        up = np.clip(v / .62, 0, 1); inn = np.where(v < .62, 1.0, np.cos((v - .62) / .38 * math.pi / 2))
        slump = .006 * np.sin(a * 3 + 1) * sm(.4, .6, v) * (1 - sm(.62, .85, v))
        rx = (.089 + .008 * up) * inn; rz = (.109 + .007 * up) * inn
        seam = -.0016 * (np.abs(v - .16) < .012) - .0018 * (np.abs(v - .62) < .012) - .0012 * (np.abs(np.mod(u * 4, 1) - .5) < .012) * (v > .62)
        y = HEAD[1] + .014 + .062 * up + slump + .010 * np.sin((v - .62) / .38 * math.pi / 2) * (v > .62) - .008 * np.sin(a) * (v < .3)
        return np.stack([np.cos(a) * (rx + seam), y, HEAD[2] + np.sin(a) * (rz + seam)], -1)
    out.append(loft('Cap', cap, (29, 9), (300, 160), lambda u, v: (1 - .3 * (np.abs(v - .16) < .014) - .3 * (np.abs(v - .62) < .014), np.zeros_like(u), np.zeros_like(u))))
    def peak(u, v):
        a = math.pi / 2 + (u - .5) * 1.9; r_ = .104 + .058 * v * np.cos((u - .5) * math.pi) ** .7
        return np.stack([np.cos(a) * r_ * .86, HEAD[1] + .010 - .024 * v * np.cos((u - .5) * math.pi) ** .7 - .008 * np.sin(a) + .008, HEAD[2] + np.sin(a) * r_], -1)
    out.append(loft('Collar', peak, (13, 4), (60, 20), lambda u, v: (np.full_like(u, .85), np.zeros_like(u), np.zeros_like(u)), closed=False)); out[-1].name = 'Peak'; out[-1].nobake = True; out[-1].both = True
    def neck_scarf(u, v):
        a = u * 2 * math.pi; fr = np.maximum(np.sin(a), 0); f = folds(u, v, 21, 5, 3)
        y = 1.440 + .098 * v - .040 * fr * (1 - v)
        R = .076 + .012 * np.sin(v * math.pi) + .024 * fr * (1 - v) + .026 * f * np.sin(np.clip(v * .9 + .05, 0, 1) * math.pi)
        return np.stack([np.cos(a) * R, y, -.030 + np.sin(a) * R], -1)
    out.append(loft('NeckScarf', neck_scarf, (29, 8), (360, 140), lambda u, v: (.62 + .48 * folds(u, v, 21, 5, 3), np.zeros_like(u), np.zeros_like(u))))
    # a long dress: under the jacket to the hips, then full to the ankle
    rings = [(y, S.ring(y, -.007)) for y in (.875, .95, 1.02, 1.07)]
    def dress(u, v):
        a = u * 2 * math.pi; y = np.interp(v, [0, .15, .3, .4, 1], [1.07, .97, .90, .850, .10])
        R = sum(per(r, u) * np.clip(1 - np.abs(y - ry) / .075, 0, 1) for ry, r in rings) / np.maximum(sum(np.clip(1 - np.abs(y - ry) / .075, 0, 1) for ry, _ in rings), 1e-6)
        d = np.clip((.850 - y) / .75, 0, 1)
        fl = per(rings[0][1], u) * (1 - .25 * d) + .25 * d * .17 + .105 * d ** .8
        pl = np.sin(a * 11 + 1.3 * np.sin(a * 2) + .8 * d) + .5 * np.sin(a * 17 + 2 * np.sin(a) - d)
        R = np.where(y > .850, np.minimum(R, per(rings[0][1], u) + .004), fl + .012 * d * pl + .003 * np.sin(a * 41 + 5 * d) * d)
        return np.stack([np.cos(a) * R, y + .004 * np.sin(a * 11) * d, -.03 + np.sin(a) * R], -1)
    out.append(loft('Dress', dress, (57, 11), (300, 200), lambda u, v: (1 - .25 * (np.abs(v - .975) < .004) - .10 * (np.sin(u * 2 * math.pi * 11 + 1.3 * np.sin(u * 4 * math.pi) + .8 * v) < -.4) * v, np.zeros_like(u), np.zeros_like(u))))
    return out


def bake(ps, fabric):
    """Normal and shade maps of every piece into one square."""
    sc = bpy.context.scene; sc.render.engine = 'CYCLES'; sc.cycles.use_denoising = False
    if not sc.world: sc.world = bpy.data.worlds.new('w')
    sc.world.light_settings.distance = .06
    nor = bpy.data.images.new('nor', SIZE, SIZE, float_buffer=True, is_data=True); nor.generated_color = (.5, .5, 1, 1)
    occ = bpy.data.images.new('occ', SIZE, SIZE, float_buffer=True, is_data=True); occ.generated_color = (1, 1, 1, 1)
    mat = bpy.data.materials.new('m'); mat.use_nodes = True; nt = mat.node_tree; tx = nt.nodes.new('ShaderNodeTexImage'); nt.nodes.active = tx
    hm = bpy.data.materials.new('h')
    B = sc.render.bake; B.use_selected_to_active = True; B.use_clear = False; B.margin = 6; B.margin_type = 'EXTEND'
    allo = [o for p in ps for o in (p.low, p.high)]
    for p in ps:
        if getattr(p, 'nobake', False): continue
        for o in allo: o.hide_render = True
        p.low.hide_render = p.high.hide_render = False
        p.low.data.materials.clear(); p.low.data.materials.append(mat); p.high.data.materials.clear(); p.high.data.materials.append(hm)
        bpy.ops.object.select_all(action='DESELECT'); p.high.select_set(True); p.low.select_set(True); bpy.context.view_layer.objects.active = p.low
        B.cage_extrusion = .014; B.max_ray_distance = .034
        for img, kind, n in ((nor, 'NORMAL', 1), (occ, 'AO', 20)):
            tx.image = img; sc.cycles.samples = n
            bpy.ops.object.bake(type=kind)
    def arr(i):
        a = np.empty(SIZE * SIZE * 4, 'f4'); i.pixels.foreach_get(a); return a.reshape(SIZE, SIZE, 4)[..., :3]
    return arr(nor), arr(occ)[..., 0]




def tri_mesh(o):
    """Vertices split where the texture or the smoothing is: arrays."""
    me = o.data; me.calc_loop_triangles()
    nl = len(me.loops); lv = np.empty(nl, int); me.loops.foreach_get('vertex_index', lv)
    uv = np.empty(nl * 2); me.uv_layers[0].data.foreach_get('uv', uv); uv = uv.reshape(-1, 2)
    t = np.empty(len(me.loop_triangles) * 3, int); me.loop_triangles.foreach_get('loops', t)
    key = np.concatenate([lv[:, None], np.round(uv * 65536).astype(int)], 1)
    _, first, inv = np.unique(key, axis=0, return_index=True, return_inverse=True); inv = inv.ravel()
    return lv[first], uv[first], inv[t].reshape(-1, 3)


def finish(b, bw, work, fabric, out, men):
    os.makedirs(out, exist_ok=True)
    bpy.ops.wm.read_factory_settings(use_empty=True)
    ps = pieces(b, work)
    kept = os.environ.get('PEOPLE_BAKE', '')      # a saved bake, for trying out what is painted over it
    if kept and os.path.exists(kept): nor, occ = (lambda z: (z['nor'], z['occ']))(np.load(kept))
    else: nor, occ = bake(ps, fabric)
    if kept: np.savez(kept, nor=nor, occ=occ)
    # shade, roughness and metal, painted from each piece's own functions
    shade = np.ones((SIZE, SIZE)); kind = np.zeros((SIZE, SIZE), int); tint = np.ones((SIZE, SIZE, 3))
    for p in ps:
        if p.maps is None or getattr(p, 'nobake', False): continue
        x, y, w, h = RECT[p.name if p.name in RECT else 'Strap']
        x0, y0 = int(x * SIZE), int(y * SIZE); s, _, k = p.maps
        if hasattr(p, 'print'):      # four samples a texel, so thin threads stay whole
            hh, ww = s.shape; i = PAD * SIZE; f = 0
            for du in (.25, .75):
                for dv in (.25, .75):
                    f = f + p.print[0](*np.meshgrid(np.clip((np.arange(ww) + du - i) / (ww - 2 * i), 0, 1), np.clip((np.arange(hh) + dv - i) / (hh - 2 * i), 0, 1))) / 4
            tint[y0:y0 + hh, x0:x0 + ww] = 1 - f[..., None] * (1 - np.array(p.print[1]))
        shade[y0:y0 + s.shape[0], x0:x0 + s.shape[1]] = s; kind[y0:y0 + s.shape[0], x0:x0 + s.shape[1]] = np.round(k)
    H, seam, thread = fine_folds(ps[:3])      # the clothes that were draped
    n = nor * 2 - 1
    n[..., 0] -= (np.roll(H, -1, 1) - np.roll(H, 1, 1)) / 2; n[..., 1] -= (np.roll(H, -1, 0) - np.roll(H, 1, 0)) / 2
    n[..., 2] = np.maximum(n[..., 2], .2)
    nor = n / np.linalg.norm(n, axis=-1, keepdims=True) * .5 + .5
    relief = pf.height_of(nor)
    # hollows hold shadow and dust, ridges are rubbed and faded by the sun
    low = sum(np.clip(relief - pf.blur(relief, s), -s, s) / s * k for s, k in ((3, .5), (8, .7), (22, .32)))
    fold = np.where(low < 0, 1 - .55 * (1 - np.exp(low * 1.7)), 1 + .16 * (1 - np.exp(-low * 1.7)))
    shade = shade * fold * (1 - .42 * np.clip(seam, 0, 1)) * (1 + .16 * thread)
    g = np.random.default_rng(5)
    def cloud(s, a):
        n = Image.fromarray((g.random((SIZE // s, SIZE // s)) * 255).astype('u1')).resize((SIZE, SIZE), Image.BICUBIC)
        return (np.asarray(n).astype(float) / 255 - .5) * a
    worn = cloud(64, .10) + cloud(12, .06)
    lea = np.asarray(Image.open(fabric + 'brown_leather_Diffuse.jpg').convert('L').resize((SIZE // 2, SIZE // 2))).astype(float)
    lea = np.tile(1 + .55 * (lea / lea.mean() - 1), (2, 2))
    ln = np.asarray(Image.open(fabric + 'brown_leather_nor_gl.jpg').convert('RGB').resize((SIZE // 2, SIZE // 2))).astype(float)[::-1] / 255
    ln = np.tile(ln, (2, 2, 1))
    is_l = kind == LEATHER
    cav = np.clip(occ, 0, 1)
    alb = shade * (.45 + .55 * cav ** 1.4) * (1 + worn) * np.where(is_l, lea, 1)
    alb = np.clip(alb, 0, 1.25) / 1.25
    rough = np.array(ROUGH)[kind] + worn * .5 + np.where(is_l, (1 - lea) * .25, 0)
    orm = np.stack([np.clip(cav * np.minimum(fold, 1), 0, 1), np.clip(rough, 0, 1), (kind == METAL) * .9], -1)
    nn = nor.copy(); nn[..., :2] += np.where(is_l[..., None], (ln[..., :2] - .5) * .8, 0)
    alb = alb * np.where(kind == RUBBER, .45, 1)
    save = lambda a, n: Image.fromarray((np.clip(a[::-1], 0, 1) * 255 + .5).astype('u1')).save(out + n, optimize=True)
    save((alb[..., None] * tint) ** (1 / 2.2), 'T_People_Shade.png'); save(nn, 'T_People_Normal.png'); save(orm, 'T_People_ORM.png')
    # the weave close up: grey about its own mean, tiled
    d = Image.open(fabric + 'rough_linen_Diffuse.jpg').convert('L').resize((512, 512), Image.LANCZOS)
    a = np.asarray(d).astype(float); a = a / np.asarray(d.filter(ImageFilter.GaussianBlur(40))).astype(float)
    Image.fromarray((np.clip(.80 + (a - 1) * .8, 0, 1) * 255).astype('u1')).convert('RGB').save(out + 'T_Weave.png', optimize=True)
    Image.open(fabric + 'rough_linen_nor_gl.jpg').convert('RGB').resize((512, 512), Image.LANCZOS).save(out + 'T_Weave_Normal.png', optimize=True)
    write_glb(b, bw, ps, out, hands(b, men, out))


def fine_folds(ps):
    """Every draped piece's creases, seams and thread, texel by texel."""
    H, seam, thread = np.zeros((SIZE, SIZE)), np.zeros((SIZE, SIZE)), np.zeros((SIZE, SIZE))
    for p in ps:
        lv, uv, tri = tri_mesh(p.low); P = p.rest[lv]; Q = pc.points(p.low)[lv]
        at = np.zeros((SIZE, SIZE, 3)); ok = np.zeros((SIZE, SIZE), bool)
        def put(i, r, c, w): at[r, c] = w @ P[tri[i]]; ok[r, c] = True
        raster(uv[tri] * SIZE, (SIZE, SIZE), put)
        h, s, t = np.zeros((SIZE, SIZE)), np.zeros((SIZE, SIZE)), np.zeros((SIZE, SIZE))
        h[ok], s[ok], t[ok] = p.folds(*at[ok].T)
        d1, d2 = uv[tri[:, 1]] - uv[tri[:, 0]], uv[tri[:, 2]] - uv[tri[:, 0]]
        real = np.linalg.norm(np.cross(Q[tri[:, 1]] - Q[tri[:, 0]], Q[tri[:, 2]] - Q[tri[:, 0]]), axis=1).sum()
        texel = math.sqrt(real / np.abs(d1[:, 0] * d2[:, 1] - d1[:, 1] * d2[:, 0]).sum()) / SIZE
        print('%s: %.2f mm a texel' % (p.name, texel * 1000))
        h = pf.grown(h, ok) / texel; wide = pf.grown(ok.astype(float), ok) > 0
        H[wide] = h[wide]; seam[ok] = s[ok]; thread[ok] = t[ok]
    return H, seam, thread


SKINS = ['middleage_caucasian_male', 'young_caucasian_male2', 'middleage_caucasian_male', 'old_caucasian_male', 'young_caucasian_female2', 'middleage_caucasian_female']
TINTS = [(.93, .84, .74), (.96, .88, .79), (.88, .78, .67), (.90, .80, .70), (.94, .86, .77), (.91, .81, .71)]     # as build_heads.LOOKS
HEADS_H, HANDS_H = 1024, 512


def raster(q, size, fn):
    """fn(rows, columns, weights) for every triangle q (pixel places)."""
    for i, t in enumerate(q):
        x0, y0 = np.maximum(np.floor(t.min(0)).astype(int) - 1, 0); x1, y1 = np.minimum(np.ceil(t.max(0)).astype(int) + 1, size)
        X, Y = np.meshgrid(np.arange(x0, x1) + .5, np.arange(y0, y1) + .5)
        D = (t[1, 0] - t[0, 0]) * (t[2, 1] - t[0, 1]) - (t[2, 0] - t[0, 0]) * (t[1, 1] - t[0, 1])
        if abs(D) < 1e-9 or not X.size: continue
        l1 = ((X - t[0, 0]) * (t[2, 1] - t[0, 1]) - (t[2, 0] - t[0, 0]) * (Y - t[0, 1])) / D
        l2 = ((t[1, 0] - t[0, 0]) * (Y - t[0, 1]) - (X - t[0, 0]) * (t[1, 1] - t[0, 1])) / D
        pad = 1.2 / max(np.sqrt(abs(D)), 1)
        ok = (l1 >= -pad) & (l2 >= -pad) & (l1 + l2 <= 1 + pad)
        r, c = np.nonzero(ok); fn(i, y0 + r, x0 + c, np.stack([1 - l1[ok] - l2[ok], l1[ok], l2[ok]], 1))


def hands(b, men, out):
    """The body's own hands, thinned out, and their skin for each man, laid in
    a strip below the heads. Also the skin's relief, read from its shading."""
    f = b.faces[b.skin]; fu = b.face_uvs[b.skin]
    ok = (np.abs(b.p[f][:, :, 0]) > .560 + SHOULDER).all(1); ids, inv = np.unique(f[ok], return_inverse=True)
    o = pc.make('Hands', b.p[ids], inv.reshape(-1, 4), b.uvs, fu[ok])
    for i, n in enumerate(b.names):
        w = b.w[ids, i]
        if w.max() > 0:
            g = o.vertex_groups.new(name=n)
            for v in np.nonzero(w > .001)[0]: g.add([int(v)], float(w[v]), 'REPLACE')
    m = o.modifiers.new('d', 'DECIMATE'); m.ratio = .58; m.use_symmetry = True; m.symmetry_axis = 'X'
    bpy.context.view_layer.objects.active = o; bpy.ops.object.modifier_apply(modifier='d')
    old = o.data.uv_layers[0]; new = o.data.uv_layers.new(name='N'); o.data.uv_layers.active = new
    bpy.ops.object.select_all(action='DESELECT'); o.select_set(True)
    bpy.ops.object.mode_set(mode='EDIT'); bpy.ops.mesh.select_all(action='SELECT'); bpy.ops.uv.select_all(action='SELECT')
    bpy.ops.uv.average_islands_scale(); bpy.ops.uv.pack_islands(margin=.015, rotate=True); bpy.ops.object.mode_set(mode='OBJECT')
    me = o.data; me.calc_loop_triangles(); nl = len(me.loops)
    a = np.empty(nl * 2); me.uv_layers[0].data.foreach_get('uv', a); a = a.reshape(-1, 2).copy()
    c = np.empty(nl * 2); me.uv_layers[1].data.foreach_get('uv', c); c = c.reshape(-1, 2).copy()
    lv = np.empty(nl, int); me.loops.foreach_get('vertex_index', lv)
    t = np.empty(len(me.loop_triangles) * 3, int); me.loop_triangles.foreach_get('loops', t); t = t.reshape(-1, 3)
    head = Image.open(men).convert('RGB'); cw = head.width // len(SKINS)
    atlas = Image.new('RGB', (head.width, HEADS_H + HANDS_H)); atlas.paste(head.crop((0, 0, head.width, HEADS_H)), (0, 0))
    q = np.stack([c[:, 0] * cw, (1 - c[:, 1]) * HANDS_H], 1)
    for k, (skin, tint) in enumerate(zip(SKINS, TINTS)):
        im = np.asarray(Image.open(sys.argv[2] + '/textures/skin_%s.jpg' % skin).convert('RGB')).astype(float)
        cell = np.zeros((HANDS_H, cw, 3)) + im[int(.5 * im.shape[0]), int(.38 * im.shape[1])]
        def fill(i, r, cc, w):
            s = (w @ np.stack([a[t[i]][:, 0], 1 - a[t[i]][:, 1]], 1)) * [im.shape[1], im.shape[0]]
            s = np.clip(s.astype(int), 0, im.shape[0] - 1); cell[r, cc] = im[s[:, 1], s[:, 0]]
        raster(q[t], (cw, HANDS_H), fill)
        # knuckles, nails and the hollows between the fingers, deeper than the soft photograph has them
        soft = lambda s: np.asarray(Image.fromarray(np.clip(cell, 0, 255).astype('u1')).filter(ImageFilter.GaussianBlur(s))).astype(float)
        cell = cell * (1 + (.75 * (cell - soft(9)) + .25 * (cell - soft(40))).mean(-1, keepdims=True) / 128)
        atlas.paste(Image.fromarray(np.clip(cell * tint, 0, 255).astype('u1')), (k * cw, HEADS_H))
    atlas.save(out + 'T_Men.png', optimize=True)
    g = np.asarray(atlas.convert('L').filter(ImageFilter.GaussianBlur(.8))).astype(float)
    g -= np.asarray(atlas.convert('L').filter(ImageFilter.GaussianBlur(7))).astype(float)
    # pores: fine pits on bare skin, none under hair
    lum = np.asarray(atlas.convert('L')).astype(float) / 255; bare = sm(.30, .48, lum)
    rng = np.random.default_rng(9); q = Image.fromarray((rng.random(lum.shape) * 255).astype('u1'))
    pits = np.asarray(q.filter(ImageFilter.GaussianBlur(.8))).astype(float) - np.asarray(q.filter(ImageFilter.GaussianBlur(2.2))).astype(float)
    pits = np.minimum(pits, 4) / pits.std()
    gy, gx = np.gradient((np.clip(g, -26, 26) + 2.2 * pits * bare) / 255); k = 5.0
    n = np.stack([-gx * k, gy * k, np.ones_like(gx)], -1); n /= np.linalg.norm(n, axis=-1, keepdims=True)
    Image.fromarray(((n * .5 + .5) * 255 + .5).astype('u1')).save(out + 'T_Men_Normal.png', optimize=True)
    # wet eyes, a little shine on the skin, dull hair
    c3 = np.asarray(atlas).astype(float) / 255; lum = c3.mean(-1)
    ro = .56 + .30 * sm(.34, .14, lum) + np.clip(-g, -20, 20) / 255 - .02 * pits * bare
    yy, xx = np.mgrid[0:ro.shape[0], 0:cw]      # brow, nose and upper cheeks are oilier (the face lies on its side)
    oil = np.maximum(np.exp(-(((xx - 270) / 60) ** 2 + ((yy - 512) / 42) ** 2)), .8 * np.exp(-(((xx - 215) / 26) ** 2 + ((yy - 512) / 110) ** 2)))
    for k in range(len(SKINS)): ro[:, k * cw:(k + 1) * cw] -= .13 * oil * bare[:, k * cw:(k + 1) * cw]; ro[4:100, k * cw + 4:k * cw + 100] = .10
    Image.fromarray((np.clip(ro, 0, 1) * 255).astype('u1')).resize((atlas.width // 2, atlas.height // 2), Image.BOX).save(out + 'T_Men_Rough.png', optimize=True)
    W = np.zeros((len(me.vertices), len(b.names)))
    gi = [b.names.index(x.name) for x in o.vertex_groups]
    for v in me.vertices:
        for e in v.groups: W[v.index, gi[e.group]] = e.weight
    key, inv = np.unique(np.concatenate([lv[:, None], np.round(c * 65536).astype(int)], 1), axis=0, return_index=True, return_inverse=True)[1:]
    inv = inv.ravel(); P, N = pc.points(o), pc.normals(o); v = lv[key]
    # texture places inside the first man's cell of T_Men; v from the bottom as in write_glb
    uv = np.stack([c[key, 0] / len(SKINS), 1 - (HEADS_H + (1 - c[key, 1]) * HANDS_H) / (HEADS_H + HANDS_H)], 1)
    return ('Hands', P[v], N[v], uv, np.tile([1., 0, 0], (len(v), 1)), W[v], inv[t], uv)


def skirt_weights(W, Q, ix, where, under=None):
    """Cloth hanging from the hips follows both legs, each on its own side."""
    y = Q[where, 1]; t = 1 - sm(.50, .99, y); c = .55 * (1 - sm(.25, .60, y)); l = sm(-.11, .11, Q[where, 0])
    V = np.zeros((int(where.sum()), W.shape[1])); V[:, ix['pelvis']] = 1 - t
    for s, k in (('_l', l), ('_r', 1 - l)): V[:, ix['thigh' + s]] = t * k * (1 - c); V[:, ix['calf' + s]] = t * k * c
    m = sm(*under, y)[:, None] if under else (1 - sm(.93, .99, y))[:, None] if not where.all() else 1.0
    W[where] = W[where] * (1 - m) + V * m


def write_glb(b, bw, ps, out, hand):
    names = b.names
    jac = ps[0]; ids = b.p
    tree = BVHTree.FromPolygons([v.co[:] for v in jac.low.data.vertices], [list(q.vertices) for q in jac.low.data.polygons])
    jp = pc.points(jac.low)
    HEADED = {'Wound', 'WoundDark', 'WoundRed', 'WoundCheck', 'Crown', 'Cap', 'Peak'}
    ix = {n: i for i, n in enumerate(names)}
    meshes = []
    for p in ps:
        lv, uv, tri = tri_mesh(p.low); P = pc.points(p.low); N = pc.normals(p.low)
        # one normal across a texture seam
        k = np.round(P * 1e5).astype(np.int64); _, inv = np.unique(k, axis=0, return_inverse=True); inv = inv.ravel()
        acc = np.zeros((inv.max() + 1, 3)); np.add.at(acc, inv, N); N = acc[inv]; N /= np.maximum(np.linalg.norm(N, axis=1, keepdims=True), 1e-9)
        col = np.stack(p.colour, 1)
        if p.name != 'Belt': col[:, 2] = np.bincount(col[:, 2].astype(int)).argmax()
        sets = []
        for M in p.copies:
            sets.append((P @ M[:3, :3].T + M[:3, 3], N @ M[:3, :3].T, tri))
        if getattr(p, 'mirror', False): sets.append((P * [-1, 1, 1], N * [-1, 1, 1], tri[:, ::-1]))
        if getattr(p, 'both', False): sets.append((P - N * .0015, -N, tri[:, ::-1]))
        vs, ns, us, cs, ws, ts = [], [], [], [], [], []
        for si, (Q, NN, T_) in enumerate(sets):
            if hasattr(p, 'weights'):
                W = p.weights.copy()
                if p.name == 'Jacket': skirt_weights(W, Q, ix, (Q[:, 1] < .99) & (np.abs(Q[:, 0]) < .3))
                if p.name != 'Jacket': skirt_weights(W, Q, ix, Q[:, 1] > .76, (.76, .84))
                for s in '_l', '_r':      # a cuff stays with the forearm
                    for n in names:
                        if n.endswith(s) and (n.startswith('hand') or n[:-5] in ('thumb', 'index', 'middle', 'ring', 'pinky')):
                            W[:, ix['lowerarm' + s]] += W[:, ix[n]]; W[:, ix[n]] = 0
            else:
                W = np.zeros((len(Q), len(names)))
                if p.name in HEADED: W[:, ix['Head']] = 1
                elif p.name == 'Tail':
                    t = 1 - sm(1.50, 1.60, Q[:, 1]); W[:, ix['Head']] = 1 - t; W[:, ix['neck_01']] = t
                elif p.name in ('NeckScarf', 'Shirt'):
                    t = sm(1.47, 1.52, Q[:, 1]); W[:, ix['neck_01']] = t; W[:, ix['spine_03']] = 1 - t
                elif p.name == 'Dress':
                    skirt_weights(W, Q, ix, np.ones(len(Q), bool))
                elif p.name == 'Boot':
                    s = '_l' if Q[:, 0].mean() > 0 else '_r'
                    up = sm(.09, .17, Q[:, 1]) * (Q[:, 2] < .03); toe = sm(.045, .075, Q[:, 2])
                    W[:, ix['calf' + s]] = up; W[:, ix['ball' + s]] = toe * (1 - up); W[:, ix['foot' + s]] = (1 - up) * (1 - toe)
                else:
                    c0 = Q.mean(0) if p.name in ('Pouch', 'Pack') else None
                    for i, q in enumerate(Q):
                        q = c0 if c0 is not None else q
                        _, _, f, _ = tree.find_nearest(Vector((q[0], -q[2], q[1])))
                        W[i] = jac.weights[list(jac.low.data.polygons[f].vertices)].mean(0)
                    arms = [i for n, i in ix.items() if 'upperarm' in n or 'lowerarm' in n]; W[:, arms] = 0
                    W /= np.maximum(W.sum(1, keepdims=True), 1e-6)
            base = sum(len(x) for x in vs)
            vs.append(Q[lv]); ns.append(NN[lv]); us.append(uv); cs.append(col[lv]); ws.append(W[lv]); ts.append(T_ + base)
        a3 = np.linalg.norm(np.cross(P[lv][tri[:, 1]] - P[lv][tri[:, 0]], P[lv][tri[:, 2]] - P[lv][tri[:, 0]]), axis=1).sum()
        x, y, rw, rh = RECT[p.name if p.name in RECT else 'Strap']
        if p.maps is None:
            d1, d2 = uv[tri[:, 1]] - uv[tri[:, 0]], uv[tri[:, 2]] - uv[tri[:, 0]]
            sx = sy = math.sqrt(a3 / np.abs(d1[:, 0] * d2[:, 1] - d1[:, 1] * d2[:, 0]).sum())
        else:       # a loft: its real width and length
            R = pc.points(p.high); gw = p.grid[0]; R = R.reshape(-1, gw, 3); m = R[len(R) // 2]; sx = np.linalg.norm(np.diff(m, axis=0), axis=1).sum() / rw
            m = R[:, gw // 4]; sy = np.linalg.norm(np.diff(m, axis=0), axis=1).sum() / rh
        weave = [u * [sx, sy] / WEAVE for u in us]
        meshes.append((p.name, *map(np.concatenate, (vs, ns, us, cs, ws, ts, weave))))
    meshes.append(hand)
    # the same pieces on a woman: moved by as much as her body differs there
    from mathutils.kdtree import KDTree
    use = np.unique(b.faces[b.skin]); kd = KDTree(len(use))
    for i in use: kd.insert(b.p[i], int(i))
    kd.balance(); dv = bw.p - b.p
    for m in list(meshes):
        if m[0] not in ('Jacket', 'Collar', 'Shirt', 'Sash', 'TrousersFull', 'Band', 'Strap0', 'Strap1', 'Pouch', 'Pack', 'Hands', 'Dress'): continue
        k = 3 if m[0] == 'Hands' else 24
        def moved(q):
            if m[0] not in ('Hands', 'Jacket', 'TrousersFull') and abs(q[0]) > .15: q = np.array([.15 * np.sign(q[0]), q[1], q[2]])
            near = kd.find_n(q, k); w = np.array([1 / (d + .004) for _, _, d in near])
            return (dv[[i for _, i, _ in near]] * w[:, None]).sum(0) / w.sum()
        v = m[1]; d = np.array([moved(q) for q in v])
        if m[0] == 'Pouch': d = np.concatenate([np.tile(d[i:i + len(v) // 4].mean(0), (len(v) // 4, 1)) for i in range(0, len(v), len(v) // 4)])
        if m[0] == 'Pack': d[:] = d.mean(0)
        if m[0] == 'Dress': d *= sm(.45, .85, v[:, 1])[:, None]
        nv = v + d
        if m[0] == 'Jacket': jt = BVHTree.FromPolygons([(x, -z, y) for x, y, z in nv], m[6].tolist())
        if m[0] in ('Dress', 'TrousersFull'):       # inside the jacket's skirt
            for i in np.nonzero((nv[:, 1] > .845) & (nv[:, 1] < 1.09))[0]:
                o = np.array([nv[i, 0], nv[i, 2] + .03]); r = np.linalg.norm(o); o /= r
                hit = jt.ray_cast(Vector((o[0] * .5, .03 - o[1] * .5, max(nv[i, 1], .866))), Vector((-o[0], o[1], 0)))[0]
                if hit: r = min(r, math.hypot(hit.x, hit.y - .03) - .009); nv[i, 0], nv[i, 2] = o[0] * r, o[1] * r - .03
        meshes.append(('W_' + m[0], nv, *m[2:]))
    meshes[:] = [m for m in meshes if m[0] != 'Dress']
    # boots are stiff: hers are his, under her own hips
    bt = next(m for m in meshes if m[0] == 'Boot'); v = bt[1].copy(); v[:, 0] -= np.sign(v[:, 0]) * HIP
    meshes.append(('W_Boot', v, *bt[2:]))
    save_glb(b, bw, meshes, out + 'people.glb')


def save_glb(b, bw, meshes, path):
    sk = b.sk; names = list(sk)
    g = {'asset': {'version': '2.0', 'generator': 'tools/assets/build_people.py'}, 'scene': 0, 'scenes': [{'nodes': [0]}], 'nodes': [{'name': 'Armature', 'children': []}], 'meshes': [], 'skins': [], 'accessors': [], 'bufferViews': [], 'buffers': []}
    buf = bytearray()
    def acc(a, typ, comp, target=None):
        while len(buf) % 4: buf.append(0)
        d = a.tobytes(); bv = {'buffer': 0, 'byteOffset': len(buf), 'byteLength': len(d)}
        if target: bv['target'] = target
        g['bufferViews'].append(bv); buf.extend(d)
        e = {'bufferView': len(g['bufferViews']) - 1, 'componentType': comp, 'count': len(a), 'type': typ}
        if typ == 'VEC3': e['min'], e['max'] = a.min(0).tolist(), a.max(0).tolist()
        g['accessors'].append(e); return len(g['accessors']) - 1
    G = {}
    for n in names:
        m = np.eye(4); B = np.array(sk[n]['b']).reshape(3, 3).T; m[:3, :3] = B; m[:3, 3] = sk[n]['p']; G[n] = m
    node = {n: i + 1 for i, n in enumerate(names)}
    for n in names:
        par = sk[n]['parent']; L = np.linalg.inv(G[par]) @ G[n] if par else G[n]
        g['nodes'].append({'name': n, 'matrix': L.T.ravel().tolist()})
    for n in names:
        par = sk[n]['parent']
        (g['nodes'][node[par]] if par else g['nodes'][0]).setdefault('children', []).append(node[n])
    # two skins: a man's joints and a woman's
    for jt in (sk, bw.sk):
        inv = []
        for n in names: m = G[n].copy(); m[:3, 3] = jt[n]['p']; inv.append(np.linalg.inv(m).T.ravel())
        g['skins'].append({'joints': [node[n] for n in names], 'inverseBindMatrices': acc(np.stack(inv).astype('<f4'), 'MAT4', 5126), 'skeleton': node[[n for n in names if not sk[n]['parent']][0]]})
    for name, v, n, u, c, w, t, u2 in meshes:
        o = np.argsort(-w, 1)[:, :4]; ww = np.take_along_axis(w, o, 1); ww /= np.maximum(ww.sum(1, keepdims=True), 1e-9)
        cc = np.concatenate([np.stack([np.ones(len(c)), c[:, 1], c[:, 2] / 8], 1), np.ones((len(c), 1))], 1)
        uv = np.stack([u[:, 0], 1 - u[:, 1]], 1)
        at = {'POSITION': acc(v.astype('<f4'), 'VEC3', 5126, 34962), 'NORMAL': acc(n.astype('<f4'), 'VEC3', 5126, 34962), 'TEXCOORD_0': acc(uv.astype('<f4'), 'VEC2', 5126, 34962),
              'TEXCOORD_1': acc(u2.astype('<f4'), 'VEC2', 5126, 34962), 'COLOR_0': acc(cc.astype('<f4'), 'VEC4', 5126, 34962), 'JOINTS_0': acc(o.astype('<u2'), 'VEC4', 5123, 34962), 'WEIGHTS_0': acc(ww.astype('<f4'), 'VEC4', 5126, 34962)}
        g['meshes'].append({'name': name, 'primitives': [{'attributes': at, 'indices': acc(t.reshape(-1).astype('<u4'), 'SCALAR', 5125, 34963)}]})
        g['nodes'].append({'name': name, 'mesh': len(g['meshes']) - 1, 'skin': int(name.startswith('W_'))}); g['nodes'][0]['children'].append(len(g['nodes']) - 1)
        print(name.ljust(18), 'verts', len(v), 'tris', len(t), v.min(0).round(3), v.max(0).round(3))
    while len(buf) % 4: buf.append(0)
    g['buffers'].append({'byteLength': len(buf)}); js = json.dumps(g).encode(); js += b' ' * (-len(js) % 4)
    open(path, 'wb').write(struct.pack('<III', 0x46546C67, 2, 28 + len(js) + len(buf)) + struct.pack('<II', len(js), 0x4E4F534A) + js + struct.pack('<II', len(buf), 0x004E4942) + bytes(buf))

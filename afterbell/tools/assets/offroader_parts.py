"""The off-roader's shapes and joinery (build_offroader.py)."""
import math
import bpy, bmesh
import numpy as np
from mathutils import Vector, Matrix
from mathutils.geometry import tessellate_polygon

W = .90                         # half the body's width at the belt
BELT = 1.16
AXLES = (-1.38, 1.37)
RADIUS, WIDE = .405, .255       # tyre
COLOURS = dict(paint=(.36, .38, .30), plastic=(.045, .046, .047), black=(.022, .022, .023), steel=(.075, .077, .08), chrome=(.62, .63, .64), rubber=(.028, .027, .026),
    amber=(.75, .27, .03), taillamp=(.42, .02, .015), reverse=(.80, .80, .78), headlamp=(.85, .87, .88), spot=(.80, .82, .80), tow=(.40, .045, .03), canvas=(.23, .20, .13), cloth=(.17, .155, .135),
    carpet=(.06, .056, .052), gauge=(.02, .02, .02), glass=(.05, .06, .06), rim=(.30, .30, .29), can=(.13, .16, .09))
# (y, z) outlines, counter-clockwise from the lower front
SIDE_WINDOWS = [[(-.535, 1.215), (.325, 1.215), (.325, 1.745), (-.255, 1.735)], [(.455, 1.215), (1.055, 1.215), (1.055, 1.745), (.455, 1.747)], [(1.185, 1.235), (1.92, 1.235), (1.865, 1.715), (1.185, 1.735)]]
DOORS = [[(-.655, .635), (.385, .635), (.385, 1.795), (-.275, 1.785), (-.655, 1.20)], [(.395, .635), (.845, .635), (.905, .80), (1.115, .955), (1.115, 1.79), (.395, 1.795)]]
CABIN_END = 2.0                 # how far back the roofed room reaches
_mats = {}


def mat(n):
    if n not in _mats or n not in bpy.data.materials:
        m = bpy.data.materials.new(n); m.diffuse_color = (*COLOURS[n], 1); m.use_nodes = True; b = m.node_tree.nodes['Principled BSDF']
        b.inputs['Base Color'].default_value = (*COLOURS[n], 1); b.inputs['Roughness'].default_value = dict(paint=.38, chrome=.15, glass=.05, headlamp=.1).get(n, .7); b.inputs['Metallic'].default_value = 1. if n == 'chrome' else 0.
        if n == 'glass': b.inputs['Alpha'].default_value = .3
        _mats[n] = m
    return _mats[n]


def obj(bm, m, bevel=0., seg=2, angle=32, smooth=True):
    bmesh.ops.recalc_face_normals(bm, faces=bm.faces)
    me = bpy.data.meshes.new('p'); bm.to_mesh(me); bm.free(); me.materials.append(mat(m))
    o = bpy.data.objects.new('p', me); bpy.context.scene.collection.objects.link(o); me.polygons.foreach_set('use_smooth', [smooth] * len(me.polygons)); o['bevel'] = bevel; o['seg'] = seg; o['angle'] = angle
    return o


def use(o):
    bpy.ops.object.select_all(action='DESELECT'); o.select_set(True); bpy.context.view_layer.objects.active = o


def prism(pts, x0, x1, m, bevel=0.):
    bm = bmesh.new(); a = [bm.verts.new((x0, y, z)) for y, z in pts]; b = [bm.verts.new((x1, y, z)) for y, z in pts]; n = len(pts)
    bm.faces.new(a); bm.faces.new(b[::-1])
    for i in range(n): bm.faces.new((a[i], b[i], b[(i + 1) % n], a[(i + 1) % n]))
    return obj(bm, m, bevel)


def box(c, s, m, bevel=0.):
    bm = bmesh.new(); bmesh.ops.create_cube(bm, size=1, matrix=Matrix.Translation(c) @ Matrix.Diagonal((*s, 1)))
    return obj(bm, m, min(bevel, min(s) * .45))


def drum(c, r, w, m, n=32):
    bm = bmesh.new(); bmesh.ops.create_cone(bm, cap_ends=True, segments=n, radius1=r, radius2=r, depth=w, matrix=Matrix.Translation(c) @ Matrix.Rotation(math.pi / 2, 4, 'Y')); return obj(bm, m)


def ball(c, r, m):
    bm = bmesh.new(); bmesh.ops.create_uvsphere(bm, u_segments=14, v_segments=8, radius=r, matrix=Matrix.Translation(c)); return obj(bm, m)


def lathe(c, prof, m, n, axis, tilt=0.):
    """prof: (radius, along) pairs; along points to the nose for 'y'."""
    bm = bmesh.new(); rows = []
    for r, h in prof: rows.append([bm.verts.new((r * math.cos(i * 2 * math.pi / n), r * math.sin(i * 2 * math.pi / n), h)) for i in range(n)] if r > 1e-6 else [bm.verts.new((0, 0, h))])
    for a, b in zip(rows, rows[1:]):
        for i in range(n):
            j = (i + 1) % n; q = [a[i % len(a)], a[j % len(a)], b[j % len(b)], b[i % len(b)]]; q = list(dict.fromkeys(q))
            if len(q) > 2: bm.faces.new(q)
    front = c[1] < -1. if axis == 'y' else False
    R = {'z': Matrix.Identity(4), 'x': Matrix.Rotation(math.pi / 2, 4, 'Y'), 'y': Matrix.Rotation(math.pi / 2 if front else -math.pi / 2, 4, 'X')}[axis]
    bm.transform(Matrix.Translation(c) @ Matrix.Rotation(tilt, 4, 'X') @ R); o = obj(bm, m); o['open'] = 1; return o


def tube(path, r, m, n=10):
    P = [Vector(p) for p in path]
    if len(P) > 2:       # soften the bends
        Q = [P[0]]
        for a, b, c in zip(P, P[1:], P[2:]):
            d = min((b - a).length, (c - b).length) * .35; s, e = b + (a - b).normalized() * d, b + (c - b).normalized() * d
            Q += [(s * (1 - t) ** 2 + b * 2 * t * (1 - t) + e * t * t) for t in (0, .33, .67, 1)]
        P = Q + [P[-1]]
    bm = bmesh.new(); rows = []; t0 = (P[1] - P[0]).normalized(); u = t0.orthogonal().normalized()
    for i, p in enumerate(P):
        t = (P[min(i + 1, len(P) - 1)] - P[max(i - 1, 0)]).normalized(); u = (u - t * u.dot(t)).normalized(); v = t.cross(u)
        rows.append([bm.verts.new(p + (u * math.cos(k * 2 * math.pi / n) + v * math.sin(k * 2 * math.pi / n)) * r) for k in range(n)])
    for a, b in zip(rows, rows[1:]):
        for k in range(n): bm.faces.new((a[k], a[(k + 1) % n], b[(k + 1) % n], b[k]))
    bm.faces.new(rows[0]); bm.faces.new(rows[-1][::-1]); return obj(bm, m)


def rounded(pts, r, n=4):
    out = []; N = len(pts)
    for i in range(N):
        a, b, c = (np.array(pts[(i + k) % N], float) for k in (-1, 0, 1)); d = min(r, np.linalg.norm(a - b) * .45, np.linalg.norm(c - b) * .45)
        s, e = b + (a - b) / np.linalg.norm(a - b) * d, b + (c - b) / np.linalg.norm(c - b) * d
        out += [tuple(s * (1 - t) ** 2 + b * 2 * t * (1 - t) + e * t * t) for t in np.linspace(0, 1, n + 1)]
    return out


def ring(pts, w, x0, x1):
    """A thin closed wall along an outline."""
    P = np.array(pts); N = len(P); t = np.roll(P, -1, 0) - np.roll(P, 1, 0); t /= np.linalg.norm(t, axis=1)[:, None]; nrm = np.c_[t[:, 1], -t[:, 0]] * w / 2
    bm = bmesh.new(); L = [[bm.verts.new((x, *q)) for q in A] for x in (x0, x1) for A in (P + nrm, P - nrm)]
    for a, b in ((0, 1), (1, 3), (3, 2), (2, 0)):
        for i in range(N): j = (i + 1) % N; bm.faces.new((L[a][i], L[a][j], L[b][j], L[b][i]))
    return obj(bm, 'plastic')


def slab(at, deg, w, h, thick, r, m='plastic'):
    """A rounded pane leaning by deg from the level, facing the nose."""
    o = prism(rounded([(-h / 2, -w / 2), (h / 2, -w / 2), (h / 2, w / 2), (-h / 2, w / 2)], r, 5), -thick / 2, thick / 2, m)
    # its (y, z) are (up the pane, across); x is through it
    a = math.radians(deg); up = Vector((0, math.cos(a), math.sin(a))); n = Vector((0, -math.sin(a), math.cos(a)))
    M = Matrix.Identity(4); M.col[0] = (*n, 0); M.col[1] = (*up, 0); M.col[2] = (1, 0, 0, 0); M.col[3] = (0, *at, 1)
    o.data.transform(M); bm = bmesh.new(); bm.from_mesh(o.data); bmesh.ops.recalc_face_normals(bm, faces=bm.faces); bm.to_mesh(o.data); bm.free(); return o


def width(y, z):
    """How the flanks curve: in above the belt, a little below, and at the nose."""
    k = 1. - .012 * ((z - .95) / .4) ** 2 if z < BELT else 1. - .003 - .175 * (z - BELT) ** 1.12
    n = max(0., (-y - 1.35) / .8); t = max(0., (y - 1.3) / .85)
    return k * (1 - .055 * n * n) * (1 - .03 * t * t)


def warp(o):
    for v in o.data.vertices: v.co.x *= width(v.co.y, v.co.z)


def slice_for_warp(o):
    bm = bmesh.new(); bm.from_mesh(o.data)
    for z in (.62, .75, .88, 1.0, 1.10, BELT, 1.25, 1.40, 1.55, 1.70, 1.80): bmesh.ops.bisect_plane(bm, geom=bm.verts[:] + bm.edges[:] + bm.faces[:], plane_co=(0, 0, z), plane_no=(0, 0, 1))
    for y in (-2.0, -1.85, -1.7, -1.55, -1.38, 1.38, 1.6, 1.8, 1.95): bmesh.ops.bisect_plane(bm, geom=bm.verts[:] + bm.edges[:] + bm.faces[:], plane_co=(0, y, 0), plane_no=(0, 1, 0))
    bm.to_mesh(o.data); bm.free()


def round_edges(o, edges, r, seg):
    bm = bmesh.new(); bm.from_mesh(o.data); bm.edges.ensure_lookup_table(); bmesh.ops.bevel(bm, geom=[bm.edges[e.index] for e in edges], offset=r, segments=seg, profile=.5, affect='EDGES', clamp_overlap=True); bm.to_mesh(o.data); bm.free()


def cut(o, c):
    m = o.modifiers.new('b', 'BOOLEAN'); m.object = c; m.operation = 'DIFFERENCE'; m.solver = 'EXACT'; m.material_mode = 'TRANSFER'; use(o); bpy.ops.object.modifier_apply(modifier='b'); bpy.data.objects.remove(c)


def arch(y, s):
    a = np.radians(np.linspace(-14, 194, 26)); r0, r1 = .498, .570; bm = bmesh.new(); rows = []
    for t in a:
        c, q = math.cos(t), math.sin(t); f = lambda r, x: bm.verts.new((s * x * width(y + r * c, .43 + r * q), y + r * c, .43 + r * q))
        rows.append([f(r0, W - .05), f(r0, W + .058), f(r0 + .02, W + .072), f(r1 - .025, W + .055), f(r1, W + .020), f(r1, W - .02)])
    for A, B in zip(rows, rows[1:]):
        for i in range(5): bm.faces.new((A[i], A[i + 1], B[i + 1], B[i]))
    bm.faces.new(rows[0]); bm.faces.new(rows[-1]); o = obj(bm, 'plastic', .0); o['angle'] = 40; return o


def wing(s):
    """The front bumper's end, swept back."""
    bm = bmesh.new(); L = []
    for x, y0, y1, z0, z1 in ((.60, -2.33, -2.12, .54, .75), (.80, -2.29, -2.08, .57, .75), (.95, -2.16, -2.0, .62, .75)): L.append([bm.verts.new((s * x, y0, z0 + .05)), bm.verts.new((s * x, y0, z1 - .03)), bm.verts.new((s * x, y0 + .04, z1)), bm.verts.new((s * x, y1, z1)), bm.verts.new((s * x, y1, z0)), bm.verts.new((s * x, y0 + .03, z0))])
    for a, b in zip(L, L[1:]):
        for i in range(6): bm.faces.new((a[i], a[(i + 1) % 6], b[(i + 1) % 6], b[i]))
    bm.faces.new(L[0]); bm.faces.new(L[-1]); return obj(bm, 'steel', .010)


def pane(o, s):
    q = [(y + (.012 if y > np.mean([a for a, _ in o]) else -.012), z + (.012 if z > 1.4 else -.012)) for y, z in o]; p = prism(rounded(q, .05), s * (W - .026), s * (W - .021), 'glass'); slice_for_warp(p); warp(p); return p


def jerry(c):
    x, y, z = c; o = [prism(rounded([(y - .17, z), (y + .17, z), (y + .17, z + .36), (y + .06, z + .43), (y - .17, z + .43)], .04), x - .07, x + .07, 'can', .012)]
    for a in (-.035, 0, .035): o.append(tube([(x + a, y - .13, z + .42), (x + a, y - .10, z + .465), (x + a, y + .02, z + .465), (x + a, y + .04, z + .42)], .008, 'can', 6))
    o.append(tube([(x, y + .10, z + .38), (x, y + .135, z + .43)], .026, 'can', 10)); return join(o)


def bundle(c):
    x, y, z = c; o = [tube([(x - .34, y, z), (x + .34, y, z)], .115, 'canvas', 18)]
    for a in (-.2, .2): o.append(tube([(x + a - .012, y, z), (x + a + .012, y, z)], .119, 'black', 18))
    return join(o)


def seat(x, y):
    z = .66; o = [prism(rounded([(y - .27, z + .05), (y - .27, z + .17), (y - .20, z + .20), (y + .20, z + .15), (y + .25, z + .05)], .03), x - .235, x + .235, 'cloth', .03)]
    o.append(prism(rounded([(y + .16, z + .12), (y + .24, z + .12), (y + .40, z + .66), (y + .37, z + .72), (y + .31, z + .72)], .025), x - .235, x + .235, 'cloth', .03))
    o.append(prism(rounded([(y + .345, z + .78), (y + .42, z + .78), (y + .44, z + .95), (y + .37, z + .96)], .02), x - .125, x + .125, 'cloth', .025))
    for s in (1, -1):
        o.append(tube([(x + s * .06, y + .36, z + .70), (x + s * .06, y + .385, z + .80)], .007, 'chrome', 6)); o.append(prism(rounded([(y - .24, z + .13), (y - .22, z + .215), (y + .14, z + .19), (y + .17, z + .12)], .02), x + s * .20 - .035, x + s * .20 + .035, 'plastic', .02))
        o.append(prism(rounded([(y + .17, z + .18), (y + .13, z + .20), (y + .26, z + .62), (y + .33, z + .62)], .02), x + s * .205 - .032, x + s * .205 + .032, 'plastic', .018)); o.append(box((x + s * .18, y, z), (.035, .50, .05), 'black', .005))
    return o


def bench(y):
    z = .66; return [prism(rounded([(y - .24, z), (y - .24, z + .16), (y - .18, z + .19), (y + .20, z + .15), (y + .22, z)], .03), -.66, .66, 'cloth', .03), prism(rounded([(y + .14, z + .12), (y + .22, z + .12), (y + .34, z + .62), (y + .26, z + .64)], .025), -.66, .66, 'cloth', .03)]


def steering():
    """About its own middle, facing the driver (+Y), its axis along Y."""
    n = 40; bm = bmesh.new(); rows = []
    for i in range(n):
        a = i * 2 * math.pi / n; d = Vector((math.cos(a), 0, math.sin(a))); rows.append([bm.verts.new(d * (.182 + .0145 * math.cos(t)) + Vector((0, .0145 * math.sin(t), 0))) for t in np.linspace(0, 2 * math.pi, 9)[:-1]])
    for i in range(n):
        for k in range(8): bm.faces.new((rows[i][k], rows[i][(k + 1) % 8], rows[(i + 1) % n][(k + 1) % 8], rows[(i + 1) % n][k]))
    o = [obj(bm, 'rubber'), box((0, -.018, 0), (.13, .05, .11), 'plastic', .02)]
    for a in (0, math.pi, -math.pi / 2): d = Vector((math.cos(a), 0, math.sin(a))); o.append(tube([d * .05 + Vector((0, -.02, 0)), d * .175], .012, 'plastic', 8))
    return o


def wheel():
    """Axle along X, outside +X: a road-worn mud tyre on a steel rim."""
    R, H = RADIUS, WIDE / 2; o = []
    side = [(.215, H - .03), (.235, H - .012), (.30, H), (.352, H - .006), (R - .022, H - .024), (R - .014, H - .05)]; prof = side + [(R - .012, 0)] + [(r, -h) for r, h in side[::-1]]
    t = lathe((0, 0, 0), prof, 'rubber', 48, 'x'); o.append(t)
    n = 24; bm = bmesh.new()
    def block(a, x, w, l, h, tw=0.):      # a tread lug, bent with the wheel
        v = []
        for r in (R - .020, R - .020 + h):
            k = 1. if r < R - .01 else .86
            for sx, sy in ((-1, -1), (1, -1), (1, 1), (-1, 1)): px = x + sx * w / 2 * k; b = a + (sy * l / 2 * k + tw * (px - x)) / R; v.append(bm.verts.new((px, r * math.cos(b), r * math.sin(b))))
        for q in ((4, 5, 6, 7), (0, 1, 5, 4), (1, 2, 6, 5), (2, 3, 7, 6), (3, 0, 4, 7)): bm.faces.new([v[i] for i in q])
    for i in range(n):
        a = i * 2 * math.pi / n
        for s in (1, -1): b = a + (0 if s > 0 else math.pi / n); block(b, s * (H - .036), .056, .062, .020, .1 * s); block(b + .05, s * .036, .052, .058, .020, -.55 * s)
        for s in (1, -1):              # shoulder ribs
            b = a + (0 if s > 0 else math.pi / n); v = []
            for r, x in ((R - .045, H + .001), (R - .008, H - .020)):
                for d in (-.024, .024): v.append(bm.verts.new((s * x, r * math.cos(b + d / R), r * math.sin(b + d / R)))); 
                for d in (.024, -.024): v.append(bm.verts.new((s * (x - .012), (r - .004) * math.cos(b + d / R), (r - .004) * math.sin(b + d / R))))
            for q in ((0, 1, 5, 4), (1, 2, 6, 5), (3, 0, 4, 7), (0, 3, 2, 1), (4, 5, 6, 7)): bm.faces.new([v[i] for i in q])
    o.append(obj(bm, 'rubber', smooth=False))
    rim = lathe((0, 0, 0), [(.222, H - .022), (.228, H - .010), (.220, H - .008), (.205, H - .020), (.198, H - .05), (.195, .035), (.165, .042), (.120, .062), (.095, .060), (.078, .050), (.078, .040), (0, .040)], 'rim', 40, 'x'); o.append(rim)
    o.append(lathe((0, 0, 0), [(.21, -H + .02), (.20, -.05), (.19, .034), (0, .034)], 'black', 28, 'x')); o.append(lathe((0, 0, 0), [(.052, .04), (.050, .085), (.040, .095), (0, .097)], 'plastic', 20, 'x'))
    for i in range(6): a = i * math.pi / 3; o.append(tube([(.045, .070 * 1.0 * math.cos(a) , .070 * math.sin(a)), (.064, .070 * math.cos(a), .070 * math.sin(a))], .0095, 'chrome', 6))
    for i in range(10): a = (i + .5) * math.pi / 5; c = drum((.0525, .143 * math.cos(a), .143 * math.sin(a)), .017, .012, 'black', 12); o.append(c)
    return o


def move(o, at, turn):
    o.data.transform(Matrix.Translation(at) @ Matrix.Rotation(turn, 4, 'Z')); return o


def split_door(body):
    """Takes the driver's door off the body: the loose piece in its outline."""
    use(body); bpy.ops.object.mode_set(mode='EDIT'); bpy.ops.mesh.select_all(action='SELECT'); bpy.ops.mesh.separate(type='LOOSE'); bpy.ops.object.mode_set(mode='OBJECT')
    parts = [o for o in bpy.context.selected_objects]; door = None
    for o in parts:
        b = np.array([v.co[:] for v in o.data.vertices]); lo, hi = b.min(0), b.max(0)
        if lo[0] > .5 and lo[1] > -.70 and hi[1] < .42 and hi[2] - lo[2] > .9: door = o
    assert door, [tuple(np.round(np.array([v.co[:] for v in o.data.vertices]).min(0), 2)) for o in parts]
    rest = [o for o in parts if o is not door and o is not body]
    if body is door: body = rest.pop(0)
    if rest: use(body); [o.select_set(True) for o in rest]; bpy.ops.object.join()
    return body, door


HINGE = (W - .03, -.65, .9)


def on_door(o):
    b = np.array([v.co[:] for v in o.data.vertices]); lo, hi = b.min(0), b.max(0); y = (lo[1] + hi[1]) / 2; z = (lo[2] + hi[2]) / 2
    return lo[0] > .78 and -.66 < y < .386 and .62 < z < 1.8 and hi[2] < 1.85 and hi[1] < .40 and hi[0] - lo[0] < .3 and not (o.data.materials[0].name == 'paint')


def join(o):
    for x in o: _bevel(x)
    use(o[0]); [x.select_set(True) for x in o]; bpy.ops.object.join(); o[0]['bevel'] = 0.; return o[0]


def _bevel(o):
    if o.get('bevel', 0) > 0:
        m = o.modifiers.new('v', 'BEVEL'); m.width = o['bevel']; m.segments = o.get('seg', 2); m.limit_method = 'ANGLE'; m.angle_limit = math.radians(o.get('angle', 32)); m.use_clamp_overlap = True; use(o); bpy.ops.object.modifier_apply(modifier='v'); o['bevel'] = 0.


def finish(name, parts, pivot=(0, 0, 0)):
    for p in parts: _bevel(p)
    use(parts[0]); [p.select_set(True) for p in parts]; bpy.ops.object.join(); o = parts[0]; o.name = o.data.name = name
    o.data.transform(Matrix.Translation(-Vector(pivot))); o.location = pivot
    m = o.modifiers.new('t', 'TRIANGULATE'); m.keep_custom_normals = True; n = o.modifiers.new('n', 'WEIGHTED_NORMAL'); n.keep_sharp = True; use(o); bpy.ops.object.shade_smooth_by_angle(angle=math.radians(38)); 
    for q in ('n', 't'): bpy.ops.object.modifier_apply(modifier=q)
    print(name, len(o.data.polygons), 'triangles')
    return o


def colour_all():
    """Light in corners by casting rays; dirt low down, behind the wheels and in seams; wear on edges."""
    from mathutils.bvhtree import BVHTree
    rnd = np.random.default_rng(4); ray = rnd.normal(size=(20, 3)); ray /= np.linalg.norm(ray, axis=1)[:, None]
    around = [bpy.data.objects[n] for n in ('Body', 'Door', 'Spare')]; V, F = [], []
    for o in around: k = len(V); V += [o.matrix_world @ v.co for v in o.data.vertices]; F += [[i + k for i in f.vertices] for f in o.data.polygons]
    whole = BVHTree.FromPolygons(V, F)
    for n in ('Wheel', 'Axle', 'Steer', 'Spare', 'Body', 'Door', 'Glass', 'DoorGlass'):
        o = bpy.data.objects[n]; me = o.data; c = me.color_attributes.new('Col', 'BYTE_COLOR', 'CORNER'); me.color_attributes.active_color = c
        tree = whole if o in around else BVHTree.FromObject(o, bpy.context.evaluated_depsgraph_get()); off = Vector(o.location) if o in around else Vector()
        ao = np.ones(len(me.loops)); share = {}
        if 'Glass' not in n:
            for f in me.polygons:      # looked at a little inside each face: a seam's own dark stays in the seam
                for l in f.loop_indices:
                    v = me.vertices[me.loops[l].vertex_index].co; d = f.center - v; q = v + d * min(.4, .035 / max(d.length, 1e-6)) + off + f.normal * .004; N = f.normal; hit = 0.
                    for r in ray:
                        r = Vector(r); r = (r + N * 1.05).normalized(); h = tree.ray_cast(q, r, .7)[3]
                        if h is not None: hit += 1 - (h / .7) ** .5 * .6
                    ao[l] = 1 - hit / len(ray); m = me.corner_normals[l].vector; share.setdefault((me.loops[l].vertex_index, round(m.x, 1), round(m.y, 1), round(m.z, 1)), []).append((l, f.area))
            for g in share.values(): w = sum(a for _, a in g) + 1e-12; k = sum(ao[l] * a for l, a in g) / w; ao[[l for l, _ in g]] = k
        vi = np.empty(len(me.loops), int); me.loops.foreach_get('vertex_index', vi); P = np.empty(len(me.vertices) * 3); me.vertices.foreach_get('co', P); P = P.reshape(-1, 3)[vi] + np.array(o.location)
        N = np.array([x.vector[:] for x in me.corner_normals])
        low = np.clip((1.05 - P[:, 2]) / .75, 0, 1) ** 1.5; back = np.maximum.reduce([np.clip(1 - np.hypot(P[:, 1] - a - .25, P[:, 2] - .45) / .85, 0, 1) for a in AXLES]); top = np.clip(N[:, 2], 0, 1) * .35
        dirt = np.clip(low * .75 + back * .5 + top + (1 - ao) * .25, 0, 1) if n in ('Body', 'Door', 'Axle') else np.full(len(ao), .55 if n in ('Wheel', 'Spare') else .15)
        inside = (np.abs(P[:, 0]) < .84) & (P[:, 1] > -.68) & (P[:, 1] < CABIN_END) & (P[:, 2] > .60) & (P[:, 2] < 1.82)
        if n in ('Body', 'Door'): dirt = np.where(inside, .08, dirt)
        out = np.c_[ao, dirt, np.where(inside, 1., 0.), np.ones(len(ao))]; c.data.foreach_set('color_srgb', out.ravel())


def export(path):
    bpy.ops.object.select_all(action='SELECT')
    bpy.ops.export_scene.gltf(filepath=path, export_format='GLB', use_selection=True, export_materials='EXPORT', export_vertex_color='ACTIVE', export_all_vertex_colors=False, export_texcoords=False, export_normals=True, export_tangents=False, export_yup=True, export_apply=False)

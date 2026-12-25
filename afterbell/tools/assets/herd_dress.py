"""Bones, weights and painted textures for the deer, the goat and the sheep
(herd_body.py). One mesh, one material, one draw each. The bones carry the
horse's names, so HorsePose moves them."""
import numpy as np
import bpy
import herd_body as herd
from herd_body import KINDS, L
from horse_body import sm
from horse_dress import mesh, pick, bake, n3

TRIS, SIZE = dict(doe=8500, stag=8500, goat=9500, sheep=8500), 1024
EXTRA = dict(goat=['Brown'], sheep=[])      # further coats: colour only


def bones(k):
    j = k['j']; pk = lambda t: tuple(np.array([np.interp(t, np.linspace(0, 1, len(k['neck'])), [q[0][i] for q in k['neck']]) for i in range(3)]))
    H = lambda *q: tuple(herd.from_head(q, k)); hy = j['hcor'][1]
    n0 = (0, -.40, 1.33); a, b = pk(.40), pk(.72); poll = H(0, .02, -.01)
    ps = [q[0] for q in k['tail']]; t = lambda f: tuple(np.array([0 if i == 0 else np.interp(f, np.linspace(0, 1, len(ps)), [q[i] for q in ps]) for i in range(3)]))
    B = {'root': [(0, 0, 0), (0, 0, .2), None], 'pelvis': [(0, hy - .30, 1.33), (0, hy, 1.32), 'root'], 'spine1': [(0, hy - .30, 1.33), (0, .06, 1.29), 'root'],
         'spine2': [(0, .06, 1.29), (0, -.18, 1.29), 'spine1'], 'chest': [(0, -.18, 1.29), (0, -.44, 1.26), 'spine2'],
         'neck1': [n0, a, 'chest'], 'neck2': [a, b, 'neck1'], 'neck3': [b, poll, 'neck2'], 'head': [poll, H(0, .36, -.03), 'neck3'], 'jaw': [H(0, .07, -.06), H(0, .34, -.075), 'head']}
    for i in range(4): B['tail%d' % (i + 1)] = [t(i / 4), t((i + 1) / 4), 'tail%d' % i if i else 'pelvis']
    ln, _, up = k['ear']
    for s, m in (('L', 1), ('R', -1)):
        q = lambda n: tuple(j[n] * [m, 1, 1]); e = lambda v: tuple(np.array(v) * [m, 1, 1])
        d = np.array([np.cos(up) * .93, -.30, np.sin(up)]) * ln / k['size']; b0 = np.array([.05, .04, .045 if up > 0 else .03])
        sh = np.array(j['shoulder'])
        B.update({'ear' + s: [e(H(*b0)), e(H(*(b0 + d))), 'head'], 'shoulder' + s: [e(sh + [-.03, .20, .27]), q('shoulder'), 'chest'], 'arm' + s: [q('shoulder'), q('elbow'), 'shoulder' + s],
                  'fore' + s: [q('elbow'), q('knee'), 'arm' + s], 'fcannon' + s: [q('knee'), q('ffet'), 'fore' + s], 'fpastern' + s: [q('ffet'), q('fcor'), 'fcannon' + s], 'fhoof' + s: [q('fcor'), q('ftoe'), 'fpastern' + s],
                  'thigh' + s: [q('hip'), q('stifle'), 'pelvis'], 'gaskin' + s: [q('stifle'), q('hock'), 'thigh' + s], 'hcannon' + s: [q('hock'), q('hfet'), 'gaskin' + s], 'hpastern' + s: [q('hfet'), q('hcor'), 'hcannon' + s],
                  'hhoof' + s: [q('hcor'), q('htoe'), 'hpastern' + s]})
    return B


def horn(k):
    """Antlers and horns as tubes: vertices, faces."""
    Vs, Fs = [], []
    for pts, rad in herd.tubes(k):
        from scipy.interpolate import PchipInterpolator
        t = np.r_[0, np.cumsum(np.linalg.norm(np.diff(pts, axis=0), axis=1))]; n = max(4, int(t[-1] / .055)); u = np.linspace(0, t[-1], n); c, r = PchipInterpolator(t, pts)(u), np.array(PchipInterpolator(t, np.array(rad) * k['size'])(u))
        d = np.gradient(c, axis=0); d /= np.linalg.norm(d, axis=1)[:, None]; m = 7
        for sg in (1, -1):
            i0 = sum(len(v) for v in Vs); ring = []
            for q, a, w in zip(c, d, r):
                s = np.cross(a, [0, 1, .2]); s /= np.linalg.norm(s) + 1e-9; o = np.cross(a, s)
                for e in range(m): h = 2 * np.pi * e / m; ring.append((q + (s * np.cos(h) + o * np.sin(h) * (1.35 if k.get('horns') else 1)) * w) * [sg, 1, 1])
            Vs.append(np.array(ring))
            for a in range(n - 1):
                for e in range(m): f = [i0 + a * m + e, i0 + a * m + (e + 1) % m, i0 + (a + 1) * m + (e + 1) % m, i0 + (a + 1) * m + e]; Fs.append(f if sg > 0 else f[::-1])
    return (np.concatenate(Vs), Fs) if Vs else None


def paint(kind, k, pos, ao, hornp, coat=''):
    c = lambda h: (np.array([int(h[i:i + 2], 16) for i in (0, 2, 4)]) / 255); mix = lambda a, b, t: a + (b - a) * np.clip(t, 0, 1)[..., None]
    x, y, z = np.abs(pos[..., 0]), pos[..., 1], pos[..., 2]; q = pos.copy(); q[..., 0] = x; h = herd.to_head(q, k); u, v = h[..., 1], h[..., 2]
    big, mid, fine = n3(pos, 5, 1), n3(pos, 22, 2), n3(pos * [1, .25, 1.4], 420, 3); hy = k['j']['hcor'][1]
    face = sm(-.03, .05, u) * (y < -.6) * sm(-.19, -.13, v); one = np.ones(pos.shape); eye = np.linalg.norm(h - (herd.EYE - [.008, 0, 0]), axis=-1); rough = .82 + .05 * fine
    ring = sm(.050, .030, eye)
    if kind in ('doe', 'stag'):
        col = one * c('5b4837'); col = mix(col, c('5c3c26'), sm(1.36, 1.47, z) * sm(.12, .01, x) * .8 * (y > -.5)); col = mix(col, c('8b7a66'), (sm(1.02, .88, z) * sm(.13, .04, x) + sm(.98, .80, z) * sm(.13, .06, x) * .5) * sm(.50, .70, z))
        col = mix(col, c('6b4b33'), sm(.80, .55, z) * .75)
        if kind == 'stag': col = mix(col, c('4d3422'), sm(-.38, -.52, y) * sm(1.0, 1.15, z) * (1 - face) * .75 * (.8 + .4 * mid))
        rump = np.exp(-(((y - hy - .14) / .085) ** 2 + ((z - 1.24) / .16) ** 2) ** 1.2) * sm(.16, .09, x); col = mix(col, c('d2bd99'), rump); col = mix(col, c('6e4a30'), (y > hy + .19) * .7)
        col = mix(col, c('665443'), face * .5); col = mix(col, c('a8947a'), face * sm(-.05, -.085, v) * .7); col = mix(col, c('5a3d28'), face * sm(.02, .0, x) * sm(.05, .2, u) * sm(-.02, .02, v) * .6)
        col = mix(col, c('a8947a'), face * sm(.052, .036, eye) * .35); col = mix(col, c('c9b597'), face * sm(.355, .37, u) * sm(-.055, -.07, v)); col = mix(col, c('17120f'), face * sm(.366, .384, u) * sm(-.062, -.05, v))
        inner = sm(.075, .10, h[..., 0]) * (np.abs(u) < .2) * (v > .02) * face
        col = mix(col, c('c5ad8d'), inner * sm(.55, .35, ao) * .9)
    elif kind == 'goat':
        a, b_, f_ = ('1f1a17', '342a22', '2a221d') if not coat else ('6b4a30', '8d6a48', '55391f')
        strand = n3(pos * [1, 1, .10], 95, 5); col = one * c(a); col = mix(col, c(b_), .35 + .5 * strand + .2 * big); col = mix(col, c('4a382a') if not coat else c('a5835d'), sm(.80, .60, z) * .5 * (.5 + strand))
        col = mix(col, c(f_), face); col = mix(col, c('8d765c') if not coat else c('cbb08a'), face * (sm(.28, .36, u) * .75 + np.exp(-((h[..., 0] - .048) / .012) ** 2 - ((u - .22) / .10) ** 2) * .5)); col = mix(col, c('15100d'), sm(.375, .392, u) * sm(-.066, -.05, v))
        rough = .72 + .08 * strand
    else:
        lock = np.abs(n3(pos * [1, 1, .8], 17, 31)); col = one * c('9c8f76'); col = mix(col, c('74674f'), sm(.45, .05, lock) * .55 + .25 * big); col = mix(col, c('b3a78d'), sm(.35, .8, ao) * .45); col = mix(col, c('665740'), sm(.95, .70, z) * .55 + sm(1.0, .85, z) * sm(hy, hy + .2, y) * .3)
        dark = np.clip(sm(-1.00, -1.06, y + .35 * (z - 1.55)) + (h[..., 0] > .10) * face, 0, 1); col = mix(col, c('3a2a20'), dark); col = mix(col, c('5a4431'), dark * sm(.1, .6, mid) * .5); col = mix(col, c('4a382b'), sm(.70, .58, z)); col = mix(col, c('1b1411'), sm(.375, .392, u) * sm(-.066, -.05, v))
        rough = .93 + .03 * fine
    col = col * (1 + .10 * big * (kind != 'goat') + .09 * mid + .14 * fine)[..., None]
    col = mix(col, c('17110d'), ring * .40 * (y < -.6))
    ball = sm(.0225, .0205, eye) * (y < -.6) * (h[..., 0] > .062); col = mix(col, c('140c07') if kind != 'goat' else c('6a4a1c'), ball)
    if kind == 'goat': col = mix(col, c('0a0705'), ball * (np.abs(h[..., 2] - herd.EYE[2]) < .0055) * (np.abs(u - herd.EYE[1]) < .013))
    rough = np.where(ball > .5, .12, rough)
    hoof = sm(.080, .070, z); col = mix(col, c('2a2420') * (1 + .15 * mid)[..., None], hoof); rough = np.where(hoof > .5, .5, rough)
    if hornp is not None:
        hn = hornp; tone = c('9b8465') if k.get('antlers') else c('4d4238'); g = one * tone; root = herd.from_head(np.array([.03, .055, .06]), k); far = np.linalg.norm(q - root, axis=-1)
        if k.get('antlers'): g = mix(g, c('5b4632'), sm(.55, .1, far) * .8 + .25 * n3(pos * [1, 1, .2], 120, 6)); g = mix(g, c('cfc0a2'), sm(.50, .85, far) * .6)
        else: g = g * (1 + .30 * np.sin(far * 330))[..., None]
        col = np.where(hn[..., None], g, col); rough = np.where(hn, .55, rough)
    col = mix(col, c('8a7657'), sm(.42, .02, z) * .22 * (.7 + .5 * big))
    return np.clip(col * (.60 + .40 * ao)[..., None], 0, 1), np.stack([ao, np.clip(rough, .05, 1), rough * 0], -1)


def weights(ob, k, B, names, nhorn):
    v = np.array([x.co for x in ob.data.vertices]); A = np.array([B[n][0] for n in names], float); T = np.array([B[n][1] for n in names], float); W = np.zeros((len(v), len(names)))
    fat = 1.25 if k.get('coat') else 1.0
    size = np.array([dict(pelvis=.20, spine1=.23, spine2=.24, chest=.20, neck1=.15, neck2=.12, neck3=.09, head=.12, jaw=.045, root=-1).get(n, .045 if n[:3] == 'ear' else (.10 if k.get('coat') == 'wool' else .045) if n[:4] == 'tail' else
                     {'shoulder': .11, 'arm': .09, 'fore': .06, 'thigh': .13, 'gaskin': .07}.get(n[:-1], .03)) for n in names]) * fat
    for i, n in enumerate(names):
        if size[i] < 0: continue
        ab = T[i] - A[i]; t = np.clip(((v - A[i]) @ ab) / (ab @ ab), 0, 1); r = np.linalg.norm(v - A[i] - t[:, None] * ab, axis=1) / size[i]
        if n[-1] in 'LR': r = r + np.where(v[:, 0] * (1 if n[-1] == 'L' else -1) < -.004, 9, 0) + sm(.05, 0, np.abs(v[:, 0])) * (1.2 if n[:3] != 'ear' else 0)
        W[:, i] = np.exp(-(r * 1.5) ** 2 * 1.4) + 1e-7 / (1 + r)
    W /= W.sum(1, keepdims=True); x, y, z = v.T; j = k['j']; one = names.index
    for s, sg in (('L', 1), ('R', -1)):
        for front, js, kz in ((True, ('fore', 'fcannon', 'fpastern', 'fhoof'), j['knee'][2]), (False, ('gaskin', 'hcannon', 'hpastern', 'hhoof'), j['hock'][2])):
            fz, cz = (.165, .072) if front else (.18, .074); top = kz + .26
            mid = (j['knee'][1] + j['hock'][1]) / 2; core = np.hypot(x * sg - (j['knee'] if front else j['hock'])[0], 0) < .10
            leg = (x * sg > .015) & (z < top) & ((y < mid) if front else (y > mid)) & core
            a1, a2, a3 = sm(kz + .05, kz - .05, z), sm(fz + .024, fz - .024, z), sm(cz + .010, cz - .008, z)
            w = np.stack([1 - a1, a1 * (1 - a2), a1 * a2 * (1 - a3), a1 * a2 * a3], 1); soft = sm(top, top - .13, z)[:, None]; i = np.nonzero(leg)[0]; nw = np.zeros((len(i), len(names))); nw[:, [one(q + s) for q in js]] = w[i]; W[i] = W[i] * (1 - soft[i]) + nw * soft[i]
    if k.get('coat') == 'long':     # the long hair hangs from the barrel, not from the legs
        hang = (z > .55) & (z < 1.0) & (np.abs(y - .10) < .60) & (np.abs(x) > .19); W[hang] = 0; t = sm(-.35, .45, y[hang]); W[np.nonzero(hang)[0], one('spine2')] = 1 - t; W[np.nonzero(hang)[0], one('spine1')] = t
    e = np.array([q.vertices[:] for q in ob.data.edges]); q = v.copy(); q[:, 0] = np.abs(x); u = herd.to_head(q, k)[:, 1]; sl = (z > .78) & (u < .02); W /= W.sum(1, keepdims=True)
    for _ in range(14):
        S_ = np.zeros_like(W); c_ = np.zeros(len(W)); np.add.at(S_, e[:, 0], W[e[:, 1]]); np.add.at(S_, e[:, 1], W[e[:, 0]]); np.add.at(c_, e.ravel(), 1); W[sl] = W[sl] * .4 + .6 * (S_ / np.maximum(c_, 1)[:, None])[sl]
    if nhorn: W[-nhorn:] = 0; W[-nhorn:, one('head')] = 1
    W[W < .02] = 0; o = np.argsort(-W, axis=1)[:, 4:]; np.put_along_axis(W, o, 0, 1); W /= W.sum(1, keepdims=True)
    for i, n in enumerate(names):
        g = ob.vertex_groups.new(name=n)
        for q in np.nonzero(W[:, i])[0]: g.add([int(q)], float(W[q, i]), 'REPLACE')


def build(kind, work, out):
    from PIL import Image, ImageDraw
    k = KINDS[kind]; name = kind.capitalize(); size = SIZE; bpy.ops.wm.read_factory_settings(use_empty=True)
    z = np.load('%s/%s.npz' % (work, kind)); fine = mesh('fine', z['v'], z['f']); low = mesh(name, z['v'], z['f'], TRIS[kind]); highs = [fine]; nh = 0
    h = horn(k); body_faces = len(low.data.polygons)
    if h:
        o = mesh('horn', *h); o2 = mesh('hornhi', *h); highs.append(o2); nh = len(o.data.vertices); pick(low, o); bpy.ops.object.join()
    low.name = name; mat = bpy.data.materials.new(name); mat.use_nodes = True; low.data.materials.clear(); low.data.materials.append(mat)
    pick(low); bpy.ops.object.mode_set(mode='EDIT'); bpy.ops.mesh.select_all(action='SELECT'); bpy.ops.uv.smart_project(angle_limit=1.25, island_margin=.003, area_weight=.3); bpy.ops.object.mode_set(mode='OBJECT')
    me = low.data; me.calc_loop_triangles(); uv = np.empty(len(me.loops) * 2); me.uv_layers[0].data.foreach_get('uv', uv); uv = uv.reshape(-1, 2) * size; hornp = None
    if h:
        im = Image.new('L', (size, size), 0); dr = ImageDraw.Draw(im)
        for t in me.loop_triangles:
            if t.polygon_index >= body_faces: q = [tuple(uv[l]) for l in t.loops]; dr.polygon(q, fill=1); dr.line(q + q[:1], fill=1, width=4)
        hornp = np.asarray(im) > 0
    b = bake(low, highs, work, size, None); ao = np.clip(b['ao'][..., 0], 0, 1)
    n = b['normal'] * 2 - 1; g = n3(b['pos'] * [1, .22, 1.6], 420, 21) * (.12 if k.get('coat') == 'wool' else .28); n[..., 0] -= np.clip(np.gradient(g, axis=1), -.3, .3) * .35; n[..., 1] -= np.clip(np.gradient(g, axis=0), -.3, .3) * .35
    n[(np.linalg.norm(b['normal'], axis=-1) < .1) | (n[..., 2] < .30)] = [0, 0, 1]; n /= np.linalg.norm(n, axis=-1, keepdims=True) + 1e-9
    col, orm = paint(kind, k, b['pos'], ao, hornp); maps = [('T_' + name, col, 1), ('T_%s_Normal' % name, n * .5 + .5, 1), ('T_%s_ORM' % name, orm, 2)]
    for c in EXTRA.get(kind, []): maps.append(('T_%s_%s' % (name, c), paint(kind, k, b['pos'], ao, hornp, c)[0], 1))
    for nm, a, less in maps:
        im = Image.fromarray((np.clip(a[::-1], 0, 1) * 255 + .5).astype('uint8')); im.resize((size // less,) * 2, Image.LANCZOS).save('%s/%s.webp' % (out, nm), quality=93, method=6)
    for o in highs: bpy.data.objects.remove(o)
    B = bones(k); names = list(B); bpy.ops.object.armature_add(); arm = bpy.context.object; arm.name = 'Rig'; bpy.ops.object.mode_set(mode='EDIT'); eb = arm.data.edit_bones; eb.remove(eb[0])
    for nm, (a, t, up) in B.items():
        e = eb.new(nm); e.head = a; e.tail = t
        if up: e.parent = eb[up]
    bpy.ops.object.mode_set(mode='OBJECT'); weights(low, k, B, names, nh); low.parent = arm; low.modifiers.new('a', 'ARMATURE').object = arm
    bpy.ops.export_scene.gltf(filepath='%s/%s.glb' % (out, kind), export_format='GLB', export_animations=False, export_materials='NONE', export_tangents=False, export_yup=True)
    low.data.calc_loop_triangles(); print(kind, len(low.data.loop_triangles), 'triangles')

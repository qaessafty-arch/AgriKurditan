"""Takes the animals of WildMesh_3D (Sketchfab, CC BY-NC 4.0: see
game/assets/rojan/wild/SOURCE.txt) into the game: one mesh, one picture, and
the few bones HorsePose moves, 1.5 high at the withers like the horse.
  python3 import_wild.py IN OUT KIND...      IN holds <uid's first 5>.glb
Needs bpy, numpy and Pillow."""
import sys, io, re
import numpy as np
import bpy
from PIL import Image, ImageFilter

# kind: file, meshes left out, what is done to the coat
KINDS = dict(wolf=('8840b', '', None), fox=('83b1b', 'Object_131', None), bear=('8ba2b', '', 'brown'), boar=('a432f', '', None), ram=('8c3ef', '', None),
             stag=('3997d', '', None), doe=('3997d', 'Antler', None), billy=('2c90b', '', 'billy'), nanny=('2c90b', '', 'nanny'))
SPINE = dict(root='Root', pelvis='Pelvis', spine1='Spine1', spine2='Spine2', chest='Chest', neck1='Neck1', neck2='Neck2', neck3='Neck3', head='Head', jaw='Jaw', tail1='Tail1', tail2='Tail2', tail3='Tail3', tail4='Tail4', earL='EarL1', earR='EarR1')
UP = dict(pelvis='root', spine1='root', spine2='spine1', chest='spine2', neck1='chest', neck2='neck1', neck3='neck2', head='neck3', jaw='head', tail1='pelvis', tail2='tail1', tail3='tail2', tail4='tail3', earL='head', earR='head')
for s in 'LR':
    for a, b in zip(('shoulder', 'arm', 'fore', 'fcannon', 'fpastern', 'fhoof'), ('Collarbone', '1', '2', '3', 'Ankle', 'Digit11')): SPINE[a + s] = 'LegF%s%s' % (s, b)
    for a, b in zip(('thigh', 'gaskin', 'hcannon', 'hpastern', 'hhoof'), ('1', '2', '3', 'Ankle', 'Digit11')): SPINE[a + s] = 'LegB%s%s' % (s, b)
    for c, up in ((('shoulder', 'arm', 'fore', 'fcannon', 'fpastern', 'fhoof'), 'chest'), (('thigh', 'gaskin', 'hcannon', 'hpastern', 'hhoof'), 'pelvis')):
        for n in c: UP[n + s] = up; up = n + s
sm = lambda a, b, x: (lambda t: t * t * (3 - 2 * t))(np.clip((x - a) / (b - a), 0, 1))


def plain(n):
    return re.sub(r'_0\d+$', '', n)


def coat(im, how, pos):
    """A black bear's or a white goat's picture in the colours of ours."""
    a = np.asarray(im).astype(float) / 255; g = a.mean(-1); y, z, x = pos[..., 1], pos[..., 2], np.abs(pos[..., 0]); c = lambda h: np.array([int(h[i:i + 2], 16) for i in (0, 2, 4)]) / 255
    mix = lambda p, q, t: p + (q - p) * np.clip(t, 0, 1)[..., None]
    if how == 'brown':
        t = np.clip(g * 2.6, 0, 1.25)[..., None]; base = mix(np.ones(a.shape) * c('5a4029'), c('8a6a47'), sm(.9, 1.45, z)); return mix(base * (.45 + .75 * t), a, sm(.28, .5, g))
    he = how == 'billy'; fur = np.ones(a.shape) * (c('84694c') if he else c('926f4d')); fur = mix(fur, c('bfae92'), sm(.95, .75, z) * sm(.16, .06, x)); ink = c('241b15')
    fur = mix(fur, ink, (sm(.04, .012, x) * sm(1.25, 1.35, z)) * .85); fur = mix(fur, ink, sm(.70, .45, z) * (.75 if he else .35))
    if he: fur = mix(fur, ink, sm(-.30, -.48, y) * sm(1.25, 1.05, z) * (y > -.85) * .8); fur = mix(fur, c('4a3728'), sm(-.80, -.95, y) * .6)
    dark = sm(.34, .16, g); return mix(fur * np.clip(g / .74, .3, 1.18)[..., None], a, dark)


def place(size, tri, uv):
    """Where each point of the picture lies on the body."""
    w, h = size; out = np.zeros((h, w, 3)); have = np.zeros((h, w), bool)
    for t, u in zip(tri, uv * [w, h]):
        lo = np.maximum(np.floor(u.min(0)).astype(int) - 1, 0); hi = np.minimum(np.ceil(u.max(0)).astype(int) + 2, [w, h])
        if (hi <= lo).any(): continue
        X, Y = np.meshgrid(np.arange(lo[0], hi[0]) + .5, np.arange(lo[1], hi[1]) + .5); d = (u[1, 1] - u[2, 1]) * (u[0, 0] - u[2, 0]) + (u[2, 0] - u[1, 0]) * (u[0, 1] - u[2, 1])
        if abs(d) < 1e-9: continue
        a = ((u[1, 1] - u[2, 1]) * (X - u[2, 0]) + (u[2, 0] - u[1, 0]) * (Y - u[2, 1])) / d; b = ((u[2, 1] - u[0, 1]) * (X - u[2, 0]) + (u[0, 0] - u[2, 0]) * (Y - u[2, 1])) / d; m = (a > -.1) & (b > -.1) & (a + b < 1.1)
        p = a[..., None] * t[0] + b[..., None] * t[1] + (1 - a - b)[..., None] * t[2]; s = (slice(lo[1], hi[1]), slice(lo[0], hi[0])); out[s][m] = p[m]; have[s] |= m
    return out, have


def take(src, out, kind):
    uid, drop, how = KINDS[kind]; bpy.ops.wm.read_factory_settings(use_empty=True); bpy.ops.import_scene.gltf(filepath='%s/s_%s.glb' % (src, uid))
    arm = [o for o in bpy.data.objects if o.type == 'ARMATURE'][0]; bones = {plain(b.name): b.name for b in arm.data.bones}; M = np.array(arm.matrix_world); at = {k: M[:3, :3] @ np.array(b.head_local) + M[:3, 3] for k, b in ((plain(b.name), b) for b in arm.data.bones)}
    turn = np.array([[1, 0, 0], [0, 0, -1], [0, 1, 0.]]); at = {a: turn @ b for a, b in at.items()}      # these files stand Y up, nose +Z
    for i in (2, 3, 4):
        if np.linalg.norm(at.get('Tail%d' % i, np.ones(3) * 9) - at['Tail%d' % (i - 1)]) > .6: at['Tail%d' % i] = at['Tail%d' % (i - 1)] + ((at['Tail%d' % (i - 1)] - at['Tail%d' % (i - 2)]) * .6 if i > 2 else np.array([0, .05, -.05]))
    at.setdefault('Neck3', (at['Neck2'] + at['Head']) / 2); flat = 'LegBL3' not in at; way = dict(SPINE)
    if flat:                    # a bear walks on its heel: the heel is the hock, the toes the fetlock
        for c in 'LR': way.update({'hcannon' + c: 'LegB%sAnkle' % c, 'hpastern' + c: 'LegB%sDigit11' % c, 'hhoof' + c: 'Toe' + c}); at['Toe' + c] = at['LegB%sDigit11' % c] + [0, -.10, -.03]
    mine = {v: k for k, v in way.items()}; names = list(way)
    def owner(b):
        while b and plain(b.name) not in mine: b = b.parent
        return mine[plain(b.name)] if b else 'root'
    own = {b.name: owner(b) for b in arm.data.bones}; V, F, U, W, P = [], [], [], [], []; pics, n0 = [], 0; arm.data.pose_position = 'REST'; bpy.context.view_layer.update()
    for o in [o for o in bpy.data.objects if o.type == 'MESH' and o.name[:4] != 'Icos' and o.data.uv_layers]:
        if drop and drop in o.name: continue
        me = o.data; me.calc_loop_triangles(); X = np.array(o.matrix_world); v = np.array([q.co for q in me.vertices]) @ X[:3, :3].T + X[:3, 3]; v = v @ turn.T; t = np.array([q.vertices[:] for q in me.loop_triangles]); l = np.array([q.loops[:] for q in me.loop_triangles])
        uv = np.empty(len(me.loops) * 2); me.uv_layers[0].data.foreach_get('uv', uv); uv = uv.reshape(-1, 2)[l]; w = np.zeros((len(v), len(names)))
        for q in me.vertices:
            for g in q.groups: w[q.index, names.index(own.get(o.vertex_groups[g.group].name, 'head'))] += g.weight
        none = w.sum(1) < .01; w[none, names.index('head')] = 1
        img = [n.image for n in o.material_slots[0].material.node_tree.nodes if n.type == 'TEX_IMAGE' and n.image][0]; i = pics.index(img) if img in pics else (pics.append(img) or len(pics) - 1)
        V.append(v); F.append(t + n0); U.append(uv); W.append(w); P.append(np.full(len(t), i)); n0 += len(v)
    body = max(range(len(V)), key=lambda i: len(V[i])); v = np.concatenate(V); ground = V[body][:, 2].min(); ch = at['Chest']; near = (np.abs(V[body][:, 1] - at['LegFLCollarbone'][1]) < .08) & (np.abs(V[body][:, 0]) < .06); k = 1.5 / (V[body][near, 2].max() - ground)
    mid = (at['LegFLDigit11'][1] + at['LegBLDigit11'][1]) / 2 - .10 / k; fix = lambda p: (p - [0, mid, ground]) * k; v = fix(v); at = {a: fix(b) for a, b in at.items()}
    f, uv, w, pic = np.concatenate(F), np.concatenate(U), np.concatenate(W), np.concatenate(P); main = np.bincount(pic).argmax(); raw = lambda i: np.asarray(Image.open(io.BytesIO(i.packed_file.data)).convert('RGB')) if i.packed_file else None
    uv = uv % 1.0 if uv.min() < -.01 or uv.max() > 1.01 else uv; uv = uv.copy(); uv[..., 1] = 1 - uv[..., 1]; im = Image.fromarray(raw(pics[main])).resize((1024, 1024), Image.LANCZOS)
    if how:
        m = pic == main; pos, have = place(im.size, v[f[m]], uv[m]); im = Image.fromarray((np.clip(np.where(have[..., None], coat(im, how, pos), np.asarray(im) / 255), 0, 1) * 255).astype('uint8'))
        if how == 'billy':      # a wild goat's long horns, swept back
            h = np.unique(f[pic != main]); q = v[h]; b = q[:, 2].min(); s = np.sign(q[:, 0]); c = np.stack([s * np.abs(q[q[:, 2] < b + .05][:, 0]).mean(), s * 0 + q[q[:, 2] < b + .05][:, 1].mean(), s * 0 + b], 1); d = q - c; r = d[:, 2] / d[:, 2].max(); d[:, 2] *= 2.5 - .9 * r; d[:, 1] = d[:, 1] * 1.3 + .62 * r ** 1.7; d[:, 0] *= 1.25; v[h] = c + d
    if len(pics) > 1:           # horns and tusks on a strip below the coat
        big = Image.new('RGB', (1024, 1280)); big.paste(im, (0, 0)); big.paste(Image.fromarray(raw(pics[1 - main])).resize((1024, 256), Image.LANCZOS), (0, 1024)); im = big; m = pic == main; uv[m] = uv[m] * [1, .8]; uv[~m] = uv[~m] * [1, .2] + [0, .8]
    name = kind.capitalize(); g = np.asarray(im.convert('L')).astype(float) / 255; g = g - np.asarray(Image.fromarray((g * 255).astype('uint8')).filter(ImageFilter.GaussianBlur(5))).astype(float) / 255
    n = np.dstack([-np.gradient(g, axis=1) * 3.2, np.gradient(g, axis=0) * 3.2, np.ones(g.shape)]); n /= np.linalg.norm(n, axis=-1, keepdims=True); im.save('%s/T_%s.webp' % (out, name), quality=93, method=6)
    Image.fromarray(((n * .5 + .5) * 255).astype('uint8')).save('%s/T_%s_Normal.webp' % (out, name), quality=90, method=6); o = np.zeros((16, 16, 3), 'uint8'); o[:] = (255, 218, 0); Image.fromarray(o).save('%s/T_%s_ORM.webp' % (out, name), lossless=True)
    bpy.ops.wm.read_factory_settings(use_empty=True); me = bpy.data.meshes.new(name); me.from_pydata(v.tolist(), [], f.tolist()); uv[..., 1] = 1 - uv[..., 1]; me.uv_layers.new(name='UVMap').data.foreach_set('uv', uv.reshape(-1)); me.polygons.foreach_set('use_smooth', [True] * len(f)); ob = bpy.data.objects.new(name, me); bpy.context.collection.objects.link(ob); me.materials.append(bpy.data.materials.new(name))
    bpy.context.view_layer.objects.active = ob; ob.select_set(True); bpy.ops.object.mode_set(mode='EDIT'); bpy.ops.mesh.select_all(action='SELECT'); bpy.ops.mesh.remove_doubles(threshold=1e-5); bpy.ops.object.mode_set(mode='OBJECT')
    # (weights come after the seams are closed: by place)
    from mathutils.kdtree import KDTree
    kd = KDTree(len(v)); [kd.insert(q, i) for i, q in enumerate(v)]; kd.balance(); w /= w.sum(1, keepdims=True); pick = [kd.find(q.co)[1] for q in me.vertices]; w = w[pick]; z = np.argsort(-w, axis=1)[:, 4:]; np.put_along_axis(w, z, 0, 1); w /= w.sum(1, keepdims=True)
    bpy.ops.object.armature_add(); rig = bpy.context.object; rig.name = 'Rig'; bpy.ops.object.mode_set(mode='EDIT'); eb = rig.data.edit_bones; eb.remove(eb[0]); kid = {UP[n]: n for n in names if n in UP and n not in ('jaw', 'earL', 'earR')}
    for nm in names:
        e = eb.new(nm); h = at[way[nm]] if nm != 'root' else np.zeros(3); t = at[way[kid[nm]]] if nm in kid and nm != 'root' else h + ([0, -.25, -.1] if nm == 'head' else [0, 0, .2] if nm == 'root' else [0, -.08, -.02]); e.head = h; e.tail = t if np.linalg.norm(t - h) > .01 else h + [0, 0, .05]
        if nm in UP and UP[nm] in eb: e.parent = eb[UP[nm]]
    bpy.ops.object.mode_set(mode='OBJECT')
    for i, nm in enumerate(names):
        gr = ob.vertex_groups.new(name=nm)
        for q in np.nonzero(w[:, i] > .004)[0]: gr.add([int(q)], float(w[q, i]), 'REPLACE')
    ob.parent = rig; ob.modifiers.new('a', 'ARMATURE').object = rig; bpy.ops.export_scene.gltf(filepath='%s/%s.glb' % (out, kind), export_format='GLB', export_animations=False, export_materials='NONE', export_yup=True)
    print(kind, len(f), 'triangles, scale', round(float(k), 3), 'toes', [np.round(at[way[t]], 2).tolist() for t in ('fhoofL', 'hhoofL', 'hcannonL', 'head')])


for kind in sys.argv[3:]: take(sys.argv[1], sys.argv[2], kind)

"""Fits "Kurdish Man" by AlaPasta (CC BY 4.0, Sketchfab) to the game.
  python3 build_kurdish_man.py SOURCE.glb OUT_DIR
Needs the bpy module, numpy and Pillow. The source is one closed surface with
the hands joined at the sash and no skeleton, so it cannot walk: it is scaled
to a man's height, cut from 40,000 triangles to 16,000, and given four bones
(Root, Spine, Chest, Head) to breathe, look round and stoop. A blurred,
unreadable patch on the chest is painted over with the cloth beside it.
"""
import sys, io
import bpy, numpy as np
from PIL import Image

SRC, OUT = sys.argv[1], sys.argv[2]
HEIGHT, TRIANGLES = 1.74, 16000
BONES = [("Root", 0.0, None), ("Spine", 1.0, "Root"), ("Chest", 1.24, "Spine"), ("Head", 1.5, "Chest")]
sm = lambda a, b, x: (lambda t: t * t * (3 - 2 * t))(np.clip((x - a) / (b - a), 0, 1))

bpy.ops.wm.read_factory_settings(use_empty=True)
bpy.ops.import_scene.gltf(filepath=SRC)
ob = next(o for o in bpy.data.objects if o.type == "MESH")
bpy.context.view_layer.objects.active = ob
ob.select_set(True)
mw = ob.matrix_world.copy(); ob.parent = None; ob.matrix_world = mw
bpy.ops.object.transform_apply(location=True, rotation=True, scale=True)
me = ob.data
co = np.empty(len(me.vertices) * 3); me.vertices.foreach_get("co", co); co = co.reshape(-1, 3)
lo, hi = co.min(0), co.max(0)
co = (co - [(lo[0] + hi[0]) / 2, 0, lo[2]]) * (HEIGHT / (hi[2] - lo[2]))
feet = co[co[:, 2] < .1]; co[:, 1] -= (feet[:, 1].min() + feet[:, 1].max()) / 2
me.vertices.foreach_set("co", co.ravel()); me.update()

# the patch: texels of the triangles there take the mean of the ring round it
img = bpy.data.images[0]
raw = Image.open(io.BytesIO(img.packed_file.data)).convert("RGB")
px = np.asarray(raw).astype(float).copy(); h, w = px.shape[:2]
me.calc_loop_triangles()
uv = np.empty(len(me.loops) * 2); me.uv_layers[0].data.foreach_get("uv", uv); uv = uv.reshape(-1, 2)
spot, ring = np.zeros((h, w), bool), np.zeros((h, w), bool)
for t in me.loop_triangles:
    p = co[list(t.vertices)]; c = p.mean(0)
    if c[1] > -.02 or not (.0 < c[0] < .14 and 1.2 < c[2] < 1.4):
        continue
    q = uv[list(t.loops)] * [w, h]; q[:, 1] = h - q[:, 1]
    x0, y0 = np.floor(q.min(0)).astype(int) - 1; x1, y1 = np.ceil(q.max(0)).astype(int) + 1
    gx, gy = np.meshgrid(np.arange(x0, x1 + 1), np.arange(y0, y1 + 1))
    d = np.array([q[1] - q[0], q[2] - q[0]]).T
    if abs(np.linalg.det(d)) < 1e-6:
        continue
    b = np.linalg.solve(d, np.stack([gx.ravel() + .5 - q[0, 0], gy.ravel() + .5 - q[0, 1]]))
    ok = (b[0] > -.15) & (b[1] > -.15) & (b.sum(0) < 1.15)
    at = p[0] + np.outer(b[0], p[1] - p[0]) + np.outer(b[1], p[2] - p[0])
    # where it is, read off the front view: the middle of the wearer's left chest
    r = np.hypot((at[:, 0] - .068) / .030, (at[:, 2] - 1.304) / .024)
    for m, sel in ((spot, r < 1), (ring, (r > 1.1) & (r < 1.9))):
        k = ok & sel; yy, xx = gy.ravel()[k] % h, gx.ravel()[k] % w; m[yy, xx] = True
print("patch", spot.sum(), "ring", ring.sum())
if spot.any() and ring.any():
    base = np.median(px[ring], 0)
    grain = px[ring] - base; rng = np.random.default_rng(1)
    px[spot] = base + grain[rng.integers(0, len(grain), spot.sum())] * .4
Image.fromarray(px.clip(0, 255).astype("uint8")).save(OUT + "/T_KurdishMan.png", optimize=True)

d = ob.modifiers.new("d", "DECIMATE"); d.ratio = TRIANGLES / len(me.loop_triangles); d.use_collapse_triangulate = True
bpy.ops.object.modifier_apply(modifier="d")
me = ob.data; me.materials.clear()
for p in me.polygons: p.use_smooth = True
arm = bpy.data.objects.new("Rig", bpy.data.armatures.new("Rig")); bpy.context.scene.collection.objects.link(arm)
bpy.context.view_layer.objects.active = arm; bpy.ops.object.mode_set(mode="EDIT")
for n, z, up in BONES:
    b = arm.data.edit_bones.new(n); b.head = (0, 0.02, z); b.tail = (0, 0.02, z + .1)
    if up: b.parent = arm.data.edit_bones[up]
bpy.ops.object.mode_set(mode="OBJECT")
co = np.array([v.co for v in me.vertices]); z = co[:, 2]
spine, chest, head = sm(.96, 1.08, z), sm(1.12, 1.34, z), sm(1.475, 1.56, z)
# arms and hands go with the chest, or the sleeves would be pulled apart
arms = np.maximum(sm(.17, .21, np.abs(co[:, 0])), sm(.13, .16, -co[:, 1] )) * (z > .9)
spine = np.maximum(spine, arms * sm(.9, .96, z))
for n, k in (("Root", 1 - spine), ("Spine", spine * (1 - chest)), ("Chest", spine * chest * (1 - head)), ("Head", spine * chest * head)):
    g = ob.vertex_groups.new(name=n)
    for i in np.nonzero(k > 1e-3)[0]: g.add([int(i)], float(k[i]), "REPLACE")
ob.name = "KurdishMan"; ob.parent = arm; m = ob.modifiers.new("a", "ARMATURE"); m.object = arm
bpy.ops.export_scene.gltf(filepath=OUT + "/kurdish_man.glb", export_format="GLB", export_animations=False, export_materials="NONE", export_tangents=False)
print("triangles", len(me.polygons), "size", co.min(0), co.max(0))

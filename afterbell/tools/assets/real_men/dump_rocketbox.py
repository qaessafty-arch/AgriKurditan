"""Reads people of the Microsoft Rocketbox library (MIT) for build_real_men.py.
  python3 dump_real.py OUT_DIR FILE.fbx...        (needs Blender's bpy)
Writes one .npz each: corners (place, normal, uv), triangles, weights, joints; y up, facing +z.
"""
import sys, os, bpy, numpy as np
out = sys.argv[1]; C = np.array([[1, 0, 0], [0, 0, 1], [0, -1, 0]], float)
for f in sys.argv[2:]:
    bpy.ops.wm.read_factory_settings(use_empty=True); bpy.ops.import_scene.fbx(filepath=f)
    o = [o for o in bpy.data.objects if o.type == 'MESH'][0]; a = [o for o in bpy.data.objects if o.type == 'ARMATURE'][0]
    me = o.data; M = np.array(o.matrix_world); A = np.array(a.matrix_world)
    co = np.empty(len(me.vertices) * 3); me.vertices.foreach_get('co', co); co = (co.reshape(-1, 3) @ M[:3, :3].T + M[:3, 3]) @ C.T
    nl = np.array([tuple(n.vector) for n in me.corner_normals]); nl = nl @ np.linalg.inv(M[:3, :3]); nl /= np.linalg.norm(nl, axis=1, keepdims=True) + 1e-12; nl = nl @ C.T
    uv = np.empty(len(me.loops) * 2); me.uv_layers[0].data.foreach_get('uv', uv); uv = uv.reshape(-1, 2)
    me.calc_loop_triangles(); tri = np.array([t.loops for t in me.loop_triangles]); mat = np.array([t.material_index for t in me.loop_triangles])
    vi = np.empty(len(me.loops), int); me.loops.foreach_get('vertex_index', vi)
    names = [g.name.replace('Bip01 ', '') for g in o.vertex_groups]; W = np.zeros((len(me.vertices), len(names)), 'f4')
    for v in me.vertices:
        for g in v.groups: W[v.index, g.group] = g.weight
    bones = [b.name.replace('Bip01 ', '') for b in a.data.bones]; head = np.array([tuple((a.matrix_world @ b.head_local)) for b in a.data.bones]) @ C.T
    n = os.path.basename(f)[:-4]
    np.savez_compressed(f'{out}/{n}.npz', co=co[vi], vi=vi, no=nl, uv=uv, tri=tri, mat=mat, mats=np.array([m.name for m in me.materials]), W=W, names=np.array(names), bones=np.array(bones), head=head)
    print('DUMP', n, len(tri))

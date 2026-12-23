"""Cuts and drapes the clothes of Rojan's people on people_body.Body with
Blender's cloth solver (the bpy module). Each garment starts as the body's
own surface moved outwards, so it keeps the body's weights and texture
layout; the solver gives it folds, then seams, pockets and hems are pressed
in. Lengths in metres, y up, as in the game; Blender's axes only inside.
"""
import bpy, numpy as np
from people_body import sm


def zup(p): return np.stack([p[:, 0], -p[:, 2], p[:, 1]], 1)
def yup(p): return np.stack([p[:, 0], p[:, 2], -p[:, 1]], 1)


def make(name, p, faces, uvs=None, face_uvs=None):
    me = bpy.data.meshes.new(name)
    fl = [list(dict.fromkeys(q)) for q in faces.tolist()]
    me.from_pydata(zup(p).tolist(), [], fl)
    if uvs is not None:
        ul = me.uv_layers.new(name='UV')
        co = []
        for q, u in zip(faces.tolist(), face_uvs.tolist()):
            seen = set()
            for a, b in zip(q, u):
                if a not in seen:
                    seen.add(a); co.extend(uvs[b])
        ul.data.foreach_set('uv', co)
    me.polygons.foreach_set('use_smooth', [True] * len(me.polygons))
    o = bpy.data.objects.new(name, me)
    bpy.context.collection.objects.link(o)
    return o


def points(o, evaluated=False):
    me = o.evaluated_get(bpy.context.evaluated_depsgraph_get()).data if evaluated else o.data
    a = np.empty(len(me.vertices) * 3); me.vertices.foreach_get('co', a)
    return yup(a.reshape(-1, 3))


def put(o, p):
    o.data.vertices.foreach_set('co', zup(p).ravel()); o.data.update()


def normals(o):
    a = np.empty(len(o.data.vertices) * 3); o.data.vertices.foreach_get('normal', a)
    return yup(a.reshape(-1, 3))


def edges(o):
    e = np.empty(len(o.data.edges) * 2, int); o.data.edges.foreach_get('vertices', e)
    return e.reshape(-1, 2)


def smooth(o, p, times, amount=.5, hold=None):
    e = edges(o); cnt = np.zeros(len(p))
    np.add.at(cnt, e[:, 0], 1); np.add.at(cnt, e[:, 1], 1)
    for _ in range(times):
        s = np.zeros_like(p); np.add.at(s, e[:, 0], p[e[:, 1]]); np.add.at(s, e[:, 1], p[e[:, 0]])
        q = p + (s / np.maximum(cnt, 1)[:, None] - p) * amount
        p = q if hold is None else np.where(hold[:, None], p, q)
    return p


def subdivide(o, levels):
    """Splits every face; the first vertices stay the low mesh's own."""
    m = o.modifiers.new('s', 'SUBSURF'); m.subdivision_type = 'SIMPLE'
    m.levels = m.render_levels = levels; m.boundary_smooth = 'PRESERVE_CORNERS'
    bpy.context.view_layer.objects.active = o
    bpy.ops.object.modifier_apply(modifier='s')


def part_of(body, keep, name):
    """The body's faces for which keep(vertices) holds, or whose vertices are
    all in the list `keep`, as a new object with
    its own vertex numbering. Returns object, weights."""
    f = body.faces[body.skin]; fu = body.face_uvs[body.skin]
    ok = (keep(body.p) if callable(keep) else np.isin(np.arange(len(body.p)), keep))[f].all(1)
    f, fu = f[ok], fu[ok]
    ids, inv = np.unique(f, return_inverse=True)
    f = inv.reshape(-1, 4)
    return make(name, body.p[ids], f, body.uvs, fu), body.w[ids], ids


def attribute(o, name, values):
    a = o.data.attributes.new(name, 'FLOAT', 'POINT'); a.data.foreach_set('value', values.astype('f4'))


def read(o, name):
    a = np.empty(len(o.data.vertices), 'f4'); o.data.attributes[name].data.foreach_get('value', a); return a


def drape(o, collider, pin, frames=45, gravity=1.0, grow=0.0, stiff=8.0, bend=.4, thick=.005, quality=7, air=1.0):
    """Runs the solver. pin 0..1 per vertex; grow: how much more cloth there
    is than the shape needs, which is what wrinkles are made of."""
    sc = bpy.context.scene; sc.frame_start = 1; sc.frame_end = frames
    g = o.vertex_groups.new(name='pin')
    for q in range(1, 21):
        i = np.nonzero(np.round(pin * 20) == q)[0]
        if len(i): g.add(i.tolist(), q / 20, 'REPLACE')
    if collider and not collider.collision:
        collider.modifiers.new('c', 'COLLISION'); collider.collision.thickness_outer = thick
        collider.collision.cloth_friction = 12
    m = o.modifiers.new('cloth', 'CLOTH'); s = m.settings
    s.quality = quality; s.mass = .25; s.air_damping = air
    s.tension_stiffness = s.compression_stiffness = stiff; s.shear_stiffness = stiff * .4
    s.bending_stiffness = bend; s.tension_damping = s.compression_damping = 5; s.bending_damping = .5
    s.vertex_group_mass = 'pin'; s.pin_stiffness = 1.0
    s.shrink_min = -grow; s.effector_weights.gravity = gravity
    m.collision_settings.collision_quality = 3; m.collision_settings.distance_min = .003
    m.point_cache.frame_start = 1; m.point_cache.frame_end = frames
    for f in range(1, frames + 1):
        sc.frame_set(f)
    p = points(o, True)
    o.modifiers.remove(m)
    sc.frame_set(1)
    return p

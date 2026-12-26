"""Builds the hero's head from Quaternius' Universal Base Characters (CC0): the
face, eyes and brows of the male body and the kit's beard. The rest of that
body is not used.

build_hero_head.py BODIES_DIR HAIR_DIR GAME_DIR

BODIES_DIR holds Superhero_Male_FullBody.gltf with its textures, HAIR_DIR
Hair_Beard.gltf. The kit's face cannot move, so this gives it the three shapes
player/person_face.gd drives (blink, talk, look); it narrows the neck to the
one the collars are cut for, draws the beard in under the chin, and packs face,
eyes, hair and the game's own hands (toned to this skin) into one texture.
Like men_heads.glb: the library skeleton's rest space, UV2 = weights of Head
and neck_01. Needs numpy and Pillow.
"""
import json, os, struct, sys
import numpy as np
from PIL import Image
sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
from fit_men import File, normals

BODIES, HAIR, GAME = [p.rstrip('/') + '/' for p in sys.argv[1:4]]
MEN = GAME + 'assets/characters/men/'
W, H = 1536, 1024
# where each piece of the sources goes: u0 v0 u1 v1 there, x y w h here
FACE = [((0, 0, .375, .35), (0, 0, 768, 717)),              # the face
        ((.235, .28, .49, .52), (768, 0, 522, 491)),        # ears and the sides of the head
        ((.695, 0, 1, .285), (0, 724, 320, 296)),           # nape
        ((.04, .605, .24, .755), (328, 724, 246, 184))]     # throat, and the mouth's inside
EYE = (582, 724, 180, 180)
HAND = (1024, 512, 512, 512)
STRAND = (776, 500, 240, 240)
SHIFT = np.array([0, 1.656 - 1.6986, .0745 - .0806])        # the eyes where the other heads have theirs
SKIN_EYE = np.array([.0338, 1.6986, .0659]); BALL = .0150
LINE = 1.6222                                               # between the lips
HAIR_TONE = np.array([.085, .060, .045])


def sm(a, b, x):
    t = np.clip((x - a) / (b - a), 0, 1); return t * t * (3 - 2 * t)


def part(f, name):
    n = next(n for n in f.g['nodes'] if n.get('name') == name and 'mesh' in n)
    p = f.g['meshes'][n['mesh']]['primitives'][0]; a = p['attributes']; names, _ = f.skin(n['skin'])
    j, w = f.read(a['JOINTS_0']).astype(int), f.read(a['WEIGHTS_0'])
    on = lambda b: (w * (j == names.index(b))).sum(1)
    return f.read(a['POSITION']), f.read(p['indices']).astype(int).reshape(-1, 3), f.read(a['TEXCOORD_0']), np.stack([on('Head'), on('neck_01')], 1)


def finer(v, t, uv, w, near):
    """The triangles `near` marks cut in four, their neighbours to match."""
    e = lambda a, b: (min(a, b), max(a, b))
    # points in one place are cut together, or the texture's seams would open
    _, one = np.unique(np.round(v, 5), axis=0, return_inverse=True); one = one.ravel()
    cut = {e(one[q[i]], one[q[(i + 1) % 3]]) for q in t[near] for i in range(3)}
    V, U, B, new, out = list(v), list(uv), list(w), {}, []
    def mid(a, b):
        if e(one[a], one[b]) not in cut: return None
        k = e(a, b)
        if k not in new:
            new[k] = len(V); V.append((v[a] + v[b]) / 2); U.append((uv[a] + uv[b]) / 2); B.append((w[a] + w[b]) / 2)
        return new[k]
    for a, b, c in t:
        m = [mid(a, b), mid(b, c), mid(c, a)]; n = sum(x is not None for x in m); q = [a, b, c]
        if n == 0: out.append(q)
        elif n == 3: out += [[a, m[0], m[2]], [m[0], b, m[1]], [m[2], m[1], c], m]
        else:
            ring = [x for i in range(3) for x in (q[i], m[i]) if x is not None]
            k = next(i for i, x in enumerate(ring) if x in m); ring = ring[k:] + ring[:k]
            out += [[ring[0], ring[i], ring[i + 1]] for i in range(1, len(ring) - 1)]
    return np.array(V), np.array(out), np.array(U), np.array(B)


def placed(uv, moves, tri=None):
    out = np.full_like(uv, np.nan)
    groups = [np.arange(len(uv))]
    for (u0, v0, u1, v1), (x, y, w, h) in moves:
        k = (uv[:, 0] >= u0) & (uv[:, 0] <= u1) & (uv[:, 1] >= v0) & (uv[:, 1] <= v1) & np.isnan(out[:, 0])
        out[k] = np.stack([(x + (uv[k, 0] - u0) / (u1 - u0) * w) / W, (y + (uv[k, 1] - v0) / (v1 - v0) * h) / H], 1)
    assert not np.isnan(out).any(), 'a point lies on no piece'
    return out


f = File(BODIES + 'Superhero_Male_FullBody.gltf')
v, t, uv, w = part(f, 'SuperHero_Male')
keep = (v[t][:, :, 1].min(1) > 1.452) & (np.abs(v[t][:, :, 0]).max(1) < .17)
used, t = np.unique(t[keep], return_inverse=True); t = t.reshape(-1, 3); v, uv, w = v[used], uv[used], w[used]
c = v[t].mean(1); c[:, 0] = np.abs(c[:, 0])
v, t, uv, w = finer(v, t, uv, w, np.linalg.norm(c - [.034, 1.700, .074], axis=1) < .023)
# the kit's lids and lips follow the neck a little: when the head nods they would leave the eyes
stiff = (sm(1.600, 1.640, v[:, 1]) * sm(-.03, .02, v[:, 2]))[:, None]; w = w * (1 - stiff) + np.array([1., 0]) * stiff
n = normals(v, t)
uv = placed(uv, FACE)


# --- the neck: that of the game's other heads from the collar down
g = File(MEN + 'men_heads.glb'); a = g.g['meshes'][0]['primitives'][0]['attributes']
other, other_w = g.read(a['POSITION']), g.read(a['TEXCOORD_1'])
foot = other[:, 1] < 1.56
other, other_w = other[foot], other_w[foot]
AX = np.array([0, -.036])
polar = lambda p: (np.arctan2(p[:, 0], p[:, 2] - AX[1]), np.hypot(p[:, 0], p[:, 2] - AX[1]))
oa, orad = polar(other)
q = v + SHIFT; ang, rad = polar(q)
low = q[:, 1] < 1.56
for i in np.where(low)[0]:
    d = (ang[i] - oa + np.pi) % (2 * np.pi) - np.pi
    k = np.exp(-(d / .16) ** 2 - ((q[i, 1] - other[:, 1]) / .007) ** 2) + 1e-30
    r = (k * orad).sum() / k.sum(); m = sm(1.558, 1.518, q[i, 1])
    new = rad[i] * (1 - m) + min(rad[i], r) * m if q[i, 1] > 1.50 else r
    q[i, 0] *= new / rad[i]; q[i, 2] = AX[1] + (q[i, 2] - AX[1]) * new / rad[i]
    b = sm(1.545, 1.510, q[i, 1]); w[i] = w[i] * (1 - b) + (k[:, None] * other_w).sum(0) / k.sum() * b
v_file = v.copy(); v = q


# --- what the face can do
def jaw(p, lip):
    """How far a point follows the jaw; `lip`: -1 upper lip, 1 lower, 0 neither."""
    x = np.abs(p[:, 0]); e = .0015 + .020 * sm(.016, .036, x); s = LINE - p[:, 1]
    soft = sm(-e, e, s); r = np.where(lip == 0, soft, np.where(lip > 0, 1.0, 0.0))
    r = r * (1 - sm(.017, .029, x)) + soft * sm(.017, .029, x)
    return r * sm(.0, .045, p[:, 2]) * np.where(p[:, 2] < .075, sm(1.535, 1.585, p[:, 1]), 1)


def opened(p, k, turn=.11):
    hinge = np.array([1.655, .005]); y, z = p[:, 1] - hinge[0], p[:, 2] - hinge[1]
    out = np.zeros_like(p); out[:, 1] = y * np.cos(turn) - z * np.sin(turn) - y; out[:, 2] = y * np.sin(turn) + z * np.cos(turn) - z
    return out * k[:, None]


lips = (np.abs(v_file[:, 1] - LINE) < .0075) & (np.abs(v_file[:, 0]) < .030) & (v_file[:, 2] > .062)
talk = opened(v_file, jaw(v_file, np.where(lips, np.where(n[:, 1] > 0, 1, -1), 0)))

blink = np.zeros_like(v)
for side in (-1, 1):
    at = SKIN_EYE * [side, 1, 1]; d = v_file - at; x = d[:, 0] * side
    close = (np.abs(x) < .021) & (np.abs(d[:, 1]) < .024) & (d[:, 2] > -.009)
    # the lids' edges, read off the opening; both ends meet
    edge = close & (np.abs(d[:, 1]) < .0085) & (d[:, 2] > .006) & (np.linalg.norm(d, axis=1) < .0175)
    top = lambda x_: np.interp(x_, [-.0150, -.0120, -.0060, 0, .0060, .0120, .0175], [-.0032, -.0010, .0022, .0036, .0036, .0032, .0022])
    bot = lambda x_: np.interp(x_, [-.0150, -.0120, -.0060, 0, .0060, .0120, .0175], [-.0036, -.0050, -.0068, -.0068, -.0056, -.0020, .0018])
    shut = bot(x) * .80 + top(x) * .20
    up = d[:, 1] > (top(x) + bot(x)) / 2
    k_up = np.where(d[:, 1] < top(x), 1, 1 - sm(0, .0125, d[:, 1] - top(x))); k_lo = np.where(d[:, 1] > bot(x), 1, 1 - sm(0, .008, bot(x) - d[:, 1]))
    ends = 1 - sm(.0165, .021, np.abs(x))
    go = np.where(up, k_up * (shut - top(x)), k_lo * (shut - bot(x))) * ends * close
    to = v_file.copy(); to[:, 1] += go
    # over the ball, never through it
    r2 = (BALL + .0014) ** 2 - (to[:, 0] - at[0]) ** 2 - (to[:, 1] - at[1]) ** 2
    front = at[2] + np.sqrt(np.maximum(r2, 0)); lid = close & (np.abs(go) > 1e-5) & (d[:, 2] > .004) & (r2 > 0)
    to[lid, 2] = np.maximum(to[lid, 2], front[lid] - .0002 * (np.abs(x[lid]) > .012))
    blink += to - v_file
ZERO = np.zeros_like(v)
parts = [(v, t, uv, w, [blink, talk, ZERO], n)]


# --- eyes, brows, beard
e, et, eu, _ = part(f, 'Eyes')
look = np.zeros_like(e); a_ = np.radians(14)
for s in (-1, 1):
    b = np.sign(e[:, 0]) == s; mid = (e[b].min(0) + e[b].max(0)) / 2; r = e[b] - mid
    look[b] = np.stack([r[:, 0] * np.cos(a_) + r[:, 2] * np.sin(a_), r[:, 1], -r[:, 0] * np.sin(a_) + r[:, 2] * np.cos(a_)], 1) - r
full = lambda uv_, box: np.stack([(box[0] + uv_[:, 0] * box[2]) / W, (box[1] + uv_[:, 1] * box[3]) / H], 1)
HEAD = lambda k: np.tile([1., 0], (k, 1))
parts.append((e + SHIFT, et, full(eu, EYE), HEAD(len(e)), [0 * e, 0 * e, look], normals(e, et)))

b, bt, bu, _ = part(f, 'Eyebrows')      # the lashes are in it too: they go with the lid's edge
lash = np.zeros(len(b), bool); joined = {}
_, one = np.unique(np.round(b, 5), axis=0, return_inverse=True); one = one.ravel(); lead = np.arange(one.max() + 1)
def root(i):
    while lead[i] != i: i = lead[i]
    return i
for q in one[bt]:
    for k in (1, 2): lead[root(q[0])] = root(q[k])
group = np.array([root(i) for i in one]); shut_l = np.zeros_like(b)
near = np.argmin(((b[:, None] - v_file[None]) ** 2).sum(2) + 1e3 * (np.linalg.norm(blink, axis=1) < .004)[None], axis=1)
for k in np.unique(group):
    if b[group == k][:, 1].min() < 1.7045: shut_l[group == k] = blink[near[group == k]]; lash |= group == k
print('lash points', lash.sum(), 'of', len(b))
parts.append((b + SHIFT, bt, full(bu % 1, STRAND), HEAD(len(b)), [shut_l, 0 * b, 0 * b], normals(b, bt)))

h = File(HAIR + 'Hair_Beard.gltf'); m, mt, mu, _ = part(h, 'Hair_Beard')
mv = m.copy()
by = ((m[:, None] - v_file[None]) ** 2).sum(2).argmin(1)
# it is a thick shell: by the ears it lies flat on the cheek, in front it keeps its body
aside = sm(.058, .030, m[:, 2]) * sm(1.575, 1.600, m[:, 1])
off = m - v_file[by]; out_by = (off * n[by]).sum(1)
mv += (v_file[by] - m) * (.42 * sm(1.585, 1.605, m[:, 1]) * (1 - aside))[:, None]
mv += n[by] * ((np.clip(out_by * .30, .0002, .0032) - out_by) * aside)[:, None]
under = np.clip(1.588 - m[:, 1], 0, 1)
mv[:, 1] += under * .62                                      # it ended in a spike 3 cm below the chin
mv[:, 2] -= np.clip(m[:, 2] - .070, 0, 1) * sm(1.615, 1.580, m[:, 1]) * .60
parts.append((mv + SHIFT, mt, full(mu % 1, STRAND), HEAD(len(m)), [0 * m, opened(m, jaw(m, 0 * m[:, 0])), 0 * m], normals(mv, mt)))


# --- one texture, one relief, one roughness
def load(path, mode='RGB'): return Image.open(path).convert(mode)
def lay(to, src, moves):
    for (u0, v0, u1, v1), (x, y, w_, h_) in moves:
        s = src.size; to.paste(src.crop((round(u0 * s[0]), round(v0 * s[1]), round(u1 * s[0]), round(v1 * s[1]))).resize((w_, h_), Image.LANCZOS), (x, y))
def box(b): return [((0, 0, 1, 1), b)]
hand_of = ((0, 2 / 3, 1 / 6, 1), HAND)
people = GAME + 'assets/characters/people/'
colour = Image.new('RGB', (W, H), (176, 122, 84)); relief = Image.new('RGB', (W, H), (128, 128, 255)); rough = Image.new('L', (W, H), 140)
lay(colour, load(BODIES + 'T_Superhero_Male_Dark.png'), FACE); lay(relief, load(BODIES + 'T_Superhero_Male_Normal.png'), FACE)
lay(rough, load(BODIES + 'T_Superhero_Male_Roughness.png').split()[1], FACE)
hand = Image.new('RGB', (W, H)); lay(hand, load(people + 'T_Men.png'), [hand_of])
lay(relief, load(people + 'T_Men_Normal.png'), [hand_of]); lay(rough, load(people + 'T_Men_Rough.png', 'L'), [hand_of])
lay(colour, load(BODIES + 'T_Eye_Brown.png'), box(EYE)); rough.paste(70, (EYE[0], EYE[1], EYE[0] + EYE[2], EYE[1] + EYE[3]))
strand = np.asarray(load(BODIES + 'T_Hair_1_BaseColor.png').resize(STRAND[2:], Image.LANCZOS)).astype(float) / 255
lay(relief, load(BODIES + 'T_Hair_1_Normal_png.png'), box(STRAND)); rough.paste(200, (STRAND[0], STRAND[1], STRAND[0] + STRAND[2], STRAND[1] + STRAND[3]))
C = np.asarray(colour).astype(float) / 255
C[STRAND[1]:STRAND[1] + STRAND[3], STRAND[0]:STRAND[0] + STRAND[2]] = HAIR_TONE * (.35 + 1.3 * strand.mean(-1, keepdims=True) / strand.mean())

def even(mask, amount):
    """One skin tone and a flat relief where the source has a painted seam."""
    global C, relief
    a_ = (mask * amount)[..., None] * hit[..., None]; C = C * (1 - a_) + NECK_TONE * a_
    R = np.asarray(relief).astype(float); relief = Image.fromarray((R * (1 - a_) + np.array([128, 128, 255.]) * a_ + .5).astype('u1'))
NECK_TONE = np.array([.655, .455, .310])

# where each texel of the skin is on the head
pos = np.full((H, W, 3), np.nan); inner = np.zeros((H, W), bool)
for q in t:
    A = uv[q] * [W, H]; lo = np.maximum(np.floor(A.min(0)).astype(int) - 2, 0); hi = np.minimum(np.ceil(A.max(0)).astype(int) + 2, [W, H])
    D = (A[1, 0] - A[0, 0]) * (A[2, 1] - A[0, 1]) - (A[2, 0] - A[0, 0]) * (A[1, 1] - A[0, 1])
    if abs(D) < 1e-9 or (hi - lo).max() > 200: continue
    X, Y = np.meshgrid(np.arange(lo[0], hi[0]) + .5, np.arange(lo[1], hi[1]) + .5)
    l1 = ((X - A[0, 0]) * (A[2, 1] - A[0, 1]) - (A[2, 0] - A[0, 0]) * (Y - A[0, 1])) / D
    l2 = ((A[1, 0] - A[0, 0]) * (Y - A[0, 1]) - (X - A[0, 0]) * (A[1, 1] - A[0, 1])) / D
    ok = (l1 > -.15) & (l2 > -.15) & (l1 + l2 < 1.15); P = v_file[q]
    s_ = pos[lo[1]:hi[1], lo[0]:hi[0]]; s_[ok] = (P[0] + l1[..., None] * (P[1] - P[0]) + l2[..., None] * (P[2] - P[0]))[ok]
hit = ~np.isnan(pos[..., 0]); x, y, z = np.abs(np.nan_to_num(pos[..., 0])), np.nan_to_num(pos[..., 1]), np.nan_to_num(pos[..., 2])
rng = np.random.default_rng(3)
def grain(sx, sy):
    from PIL import ImageFilter
    k = np.asarray(Image.fromarray((rng.random((H, W)) * 255).astype('u1')).filter(ImageFilter.BoxBlur((sx, sy)))).astype(float)
    return np.clip((k - k.mean()) / k.std() * .22 + .5, 0, 1)
hairs = grain(.6, 3)[..., None]
def hair(mask, strong):
    global C
    a_ = (mask * strong)[..., None] * hit[..., None] * (.75 + .5 * hairs); C = C * (1 - np.clip(a_, 0, 1)) + HAIR_TONE * (.6 + 1.2 * hairs) * np.clip(a_, 0, 1)
even(sm(1.682, 1.662, y) * np.maximum(sm(.012, -.004, z), sm(1.585, 1.570, y)) * ~((x > .072) & (y > 1.650)), .90)
# cropped hair under the scarf, as the other men have it, and the beard's roots
ear = (np.abs(z + .010) < .022) & (np.abs(y - 1.688) < .034) & (x > .072)
crop = np.maximum(sm(1.672, 1.700, y) * sm(-.005, -.020, z), np.maximum(sm(1.700, 1.715, y) * sm(.028, .012, z), sm(1.752, 1.766, y)))
hair(crop * ~ear, .88)
cheek = 1.628 + np.clip((.085 - z) / .085, 0, 1) * .050
hair(sm(cheek + .010, cheek - .006, y) * sm(1.572, 1.588, y + np.clip(.06 - z, 0, .06) * -.35) * sm(-.004, .008, z) * ~ear * (1 - sm(.026, .020, x) * sm(.013, .009, np.abs(y - LINE)) * (z > .07)), .72)
# the closer to the beard itself, the thicker: no step where it begins
shell = mv[mt].mean(1); shell = np.vstack([shell, mv]); far = np.full((H, W), 9.)
rows, cols = np.where(hit & (y < 1.70) & (y > 1.54) & (z > -.02))
for i in range(0, len(rows), 4000):
    r_, c_ = rows[i:i + 4000], cols[i:i + 4000]
    far[r_, c_] = np.sqrt(((pos[r_, c_][:, None] - shell[None]) ** 2).sum(2).min(1))
hair(sm(.016, .004, far) * ~ear * (1 - sm(.026, .020, x) * sm(.013, .009, np.abs(y - LINE)) * (z > .07)), .92)
# the mouth's inside lies in shadow
rim = np.abs(v_file[:, 1] - LINE) < .003
seam = np.array([v_file[rim & (np.abs(np.abs(v_file[:, 0]) - k) < .004), 2].max() for k in np.linspace(0, .028, 8)])
mouth = hit & (np.abs(y - LINE) < .010) & (x < .028) & (z < np.interp(x, np.linspace(0, .028, 8), seam) - .004) & (z > .055)
C = np.where(mouth[..., None], C * [.30, .22, .22], C)
# hands of this man's skin: as far from his cheek as the other men's are from theirs
men = np.asarray(load(people + 'T_Men.png')).astype(float) / 255; mh, mw = men.shape[:2]
theirs = men[int(mh * .24):int(mh * .27), int(mw * .072):int(mw * .082)].reshape(-1, 3).mean(0)
his = C[hit & (np.abs(x - .045) < .012) & (np.abs(y - 1.668) < .008) & (z > .04)].mean(0)
print('cheek', his.round(3), 'the other men\'s', theirs.round(3))
hx, hy, hw, hh = HAND; C[hy:hy + hh, hx:hx + hw] = np.asarray(hand).astype(float)[hy:hy + hh, hx:hx + hw] / 255 * his / theirs
Image.fromarray((np.clip(C, 0, 1) * 255 + .5).astype('u1')).save(MEN + 'T_Hero.png', optimize=True)
relief.save(MEN + 'T_Hero_Normal.png', optimize=True)
rough.resize((W // 2, H // 2), Image.BOX).save(MEN + 'T_Hero_Rough.png', optimize=True)

# --- one mesh
at = np.cumsum([0] + [len(p[0]) for p in parts])
V = np.vstack([p[0] for p in parts]); T = np.vstack([p[1] + o for p, o in zip(parts, at)]); U = np.vstack([p[2] for p in parts])
B = np.vstack([p[3] for p in parts]); N = np.vstack([normals(p[0], p[1]) for p in parts]); S = [np.vstack([p[4][i] for p in parts]) for i in range(3)]
g = {'asset': {'version': '2.0', 'generator': 'tools/assets/build_hero_head.py'}, 'scene': 0, 'scenes': [{'nodes': [0]}], 'nodes': [{'name': 'hero', 'mesh': 0}],
     'meshes': [], 'accessors': [], 'bufferViews': [], 'buffers': []}
buf = b''
def acc(a, typ, comp, target):
    global buf
    d = a.tobytes(); g['bufferViews'].append({'buffer': 0, 'byteOffset': len(buf), 'byteLength': len(d), 'target': target}); buf += d
    e_ = {'bufferView': len(g['bufferViews']) - 1, 'componentType': comp, 'count': len(a), 'type': typ}
    if typ == 'VEC3': e_['min'], e_['max'] = a.min(0).tolist(), a.max(0).tolist()
    g['accessors'].append(e_); return len(g['accessors']) - 1
f4 = lambda a, typ: acc(a.astype('<f4'), typ, 5126, 34962)
att = {'POSITION': f4(V, 'VEC3'), 'NORMAL': f4(N, 'VEC3'), 'TEXCOORD_0': f4(U, 'VEC2'), 'TEXCOORD_1': f4(B, 'VEC2')}
g['meshes'].append({'name': 'hero', 'weights': [0, 0, 0], 'extras': {'targetNames': ['blink', 'talk', 'look']}, 'primitives': [
    {'attributes': att, 'indices': acc(T.reshape(-1).astype('<u4'), 'SCALAR', 5125, 34963), 'targets': [{'POSITION': f4(s, 'VEC3')} for s in S]}]})
g['buffers'].append({'byteLength': len(buf)}); js = json.dumps(g).encode(); js += b' ' * (-len(js) % 4)
open(MEN + 'hero_head.glb', 'wb').write(struct.pack('<III', 0x46546C67, 2, 28 + len(js) + len(buf)) + struct.pack('<II', len(js), 0x4E4F534A) + js + struct.pack('<II', len(buf), 0x004E4942) + buf)
print('hero: %d points, %d triangles, %.3f to %.3f m' % (len(V), len(T), V[:, 1].min(), V[:, 1].max()))

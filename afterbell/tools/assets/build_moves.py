"""Recorded human movement for the people of Rojan.
  python3 build_moves.py RAW_DIR UAL1_Standard.glb OUT.glb
RAW_DIR holds one .npz per clip of the Microsoft Rocketbox library (MIT), read
with dump_moves.py: every bone's place and turn, frame by frame, z up, facing -y.
Each clip is laid onto the game's skeleton (UAL, y up, facing +z):
  - turns go over by body axes, not by bind pose (the source has none);
  - legs are solved to the source's ankles, so soles stand on the ground;
  - every gait is one cycle in exactly one second from the same foot, so that
    walk, run and sprint stay in step while the game blends them.
"""
import json, struct, sys
import numpy as np
RAW, UAL, OUT = sys.argv[1:4]
C = np.array([[1, 0, 0], [0, 0, 1], [0, -1, 0]], float)      # z up, -y ahead -> y up, +z ahead
# name in the game: (file, kind, stride stretch, seconds kept or None)
GAITS = {'M_Stroll': ('m_walk_slow_01', 1.0), 'M_Walk': ('m_walk_neutral', 1.0), 'M_WalkFast': ('m_walk_fast_02', 1.0), 'M_Run': ('m_run_neutral', 1.0),
         'M_RunFast': ('m_run_fast_01', 1.0), 'M_Sprint': ('m_run_fast_01', 1.18), 'W_Walk': ('f_walk_neutral', .9), 'W_Run': ('f_run_neutral', 1.0),
         'H_Walk': ('m_run_injured', .6), 'H_Run': ('m_run_injured', 1.0)}
LIFT = {'M_Run': .013, 'W_Run': .013, 'M_RunFast': .007, 'M_Sprint': .007, 'W_Walk': .009}      # the toe rolls over: how far the boot's tip would go in
# name in the game: (files one after the other, seconds kept or None)
STILLS = {'M_Idle': (['m_idle_neutral_01'], None), 'M_Stand': (['m_idle_neutral_01', 'm_idle_look_around_01'], None), 'M_Talk': (['m_gestic_talk_neutral_01'], 14.0)}
SP = ['pelvis', 'spine_01', 'spine_02', 'spine_03', 'neck_01', 'Head']
SRC = dict(zip(SP, ['Pelvis', 'Spine', 'Spine1', 'Spine2', 'Neck', 'Head']))
for s, S in (('l', 'L'), ('r', 'R')):
    SRC.update({'thigh_' + s: S + ' Thigh', 'calf_' + s: S + ' Calf', 'foot_' + s: S + ' Foot', 'ball_' + s: S + ' Toe0', 'clavicle_' + s: S + ' Clavicle',
                'upperarm_' + s: S + ' UpperArm', 'lowerarm_' + s: S + ' Forearm', 'hand_' + s: S + ' Hand'})
unit = lambda v: v / np.maximum(np.linalg.norm(v, axis=-1, keepdims=True), 1e-12)

def frame(x, y):
    """Axes from the way along a bone and a second way, made square."""
    x = unit(np.asarray(x, float)); y = np.asarray(y, float); y = unit(y - (x * y).sum(-1, keepdims=True) * x)
    return np.stack([x, y, np.cross(x, y)], -1)

def q2m(q):
    x, y, z, w = np.moveaxis(np.asarray(q, float), -1, 0)
    return np.stack([np.stack([1 - 2 * (y * y + z * z), 2 * (x * y - z * w), 2 * (x * z + y * w)], -1), np.stack([2 * (x * y + z * w), 1 - 2 * (x * x + z * z), 2 * (y * z - x * w)], -1),
                     np.stack([2 * (x * z - y * w), 2 * (y * z + x * w), 1 - 2 * (x * x + y * y)], -1)], -2)

def m2q(m):
    K = np.zeros(m.shape[:-2] + (4, 4)); a = lambda i, j: m[..., i, j]
    K[..., 0, 0] = a(0, 0) - a(1, 1) - a(2, 2); K[..., 1, 1] = a(1, 1) - a(0, 0) - a(2, 2); K[..., 2, 2] = a(2, 2) - a(0, 0) - a(1, 1); K[..., 3, 3] = a(0, 0) + a(1, 1) + a(2, 2)
    for i, j, v in ((0, 1, a(0, 1) + a(1, 0)), (0, 2, a(0, 2) + a(2, 0)), (1, 2, a(1, 2) + a(2, 1)), (0, 3, a(2, 1) - a(1, 2)), (1, 3, a(0, 2) - a(2, 0)), (2, 3, a(1, 0) - a(0, 1))): K[..., i, j] = K[..., j, i] = v
    q = np.linalg.eigh(K / 3)[1][..., :, 3]
    for i in range(1, len(q)):
        if (q[i] * q[i - 1]).sum() < 0: q[i] = -q[i]
    return q

# --- the game's skeleton
raw = open(UAL, 'rb').read(); jl = struct.unpack('<I', raw[12:16])[0]; G = json.loads(raw[20:20 + jl]); BIN = raw[28 + jl:]
N = G['nodes']; ID = {n['name']: i for i, n in enumerate(N)}; PAR = {c: i for i, n in enumerate(N) for c in n.get('children', [])}
def acc(i):
    a = G['accessors'][i]; v = G['bufferViews'][a['bufferView']]; o = v.get('byteOffset', 0) + a.get('byteOffset', 0)
    n = {'SCALAR': 1, 'VEC3': 3, 'VEC4': 4}[a['type']]; assert a['componentType'] == 5126
    return np.frombuffer(BIN, '<f4', a['count'] * n, o).reshape(a['count'], n).astype(float)
def chain(name):
    out, i = [], ID[name]
    while i is not None: out.append(i); i = PAR.get(i)
    return out[::-1]
def rest(name, pose={}):
    R, t = np.eye(3), np.zeros(3)
    for i in chain(name):
        n = N[i]; t = t + R @ np.array(n.get('translation', [0, 0, 0]), float); R = R @ q2m(pose.get(i, n.get('rotation', [0, 0, 0, 1])))
    return R, t
def clip_pose(name, at=0):
    a = [a for a in G['animations'] if a['name'] == name][0]
    return {c['target']['node']: acc(a['samplers'][c['sampler']]['output'])[at] for c in a['channels'] if c['target']['path'] == 'rotation'}
idle, walk = clip_pose('Idle_Loop'), clip_pose('Walk_Loop')
REST = {b: rest(b) for b in SRC}
Y, Z, X = np.array([0, 1., 0]), np.array([0, 0, 1.]), np.array([1., 0, 0])
TGT = {b: frame(Y, Z) for b in SP}
for s, o in (('l', X), ('r', -X)):
    P = lambda b: REST[b + '_' + s][1]
    TGT.update({'thigh_' + s: frame(P('calf') - P('thigh'), Z), 'calf_' + s: frame(P('foot') - P('calf'), Z), 'foot_' + s: frame(-Y, Z), 'ball_' + s: frame(Z, Y),
                'upperarm_' + s: frame(o, -Z), 'lowerarm_' + s: frame(o, -Z), 'hand_' + s: frame(o, -Y)})

def load(f):
    d = np.load(f'{RAW}/{f}.npz'); names = [str(n) for n in d['names']]; m = d['m'].astype(float)
    R = {b: unit(np.swapaxes(C @ m[:, names.index('Bip01 ' + n), :3, :3], 1, 2)).swapaxes(1, 2) for b, n in SRC.items()}
    p = {b: m[:, names.index('Bip01 ' + n), :3, 3] @ C.T for b, n in SRC.items()}
    return R, p
# standing at ease: how the source holds head and shoulders when nothing is asked of it
R0, p0 = load('m_idle_neutral_01')
mean = lambda b: (lambda u, s, v: u @ v)(*np.linalg.svd(R0[b].mean(0)))
FIX = {b: mean(b).T @ REST[b][0] for b in ('neck_01', 'Head')}
FIX.update({b: mean(b).T @ rest(b, idle)[0] for b in ('clavicle_l', 'clavicle_r')})
for b in SRC:
    if b not in FIX: FIX[b] = TGT[b].T @ REST[b][0]
leg = lambda p, s: np.linalg.norm(p['calf_' + s] - p['thigh_' + s], axis=-1).mean() + np.linalg.norm(p['foot_' + s] - p['calf_' + s], axis=-1).mean()
TL = leg({b: REST[b][1][None] for b in SRC}, 'l'); K = TL / leg(p0, 'l')
ANK = REST['foot_l'][1][1]; FLAT = np.mean([p0['foot_l'][:, 1].mean(), p0['foot_r'][:, 1].mean()])
SOLE = .026                  # our boots are thicker than the skeleton's bare foot; measured by test_boots_stand_on_the_ground
ANK += SOLE
print('legs x%.3f, source ankle %.3f, ours %.3f' % (K, FLAT, ANK))

def solve(R, p, stretch=1.0):
    """Turns of every bone (world) and the hips' place, on the game's skeleton."""
    W = {b: R[b] @ FIX[b] for b in SRC}; n = len(W['pelvis'])
    hips = p['pelvis'].copy(); hips[:, 1] = (p['pelvis'][:, 1] - FLAT) * K + ANK - SOLE * .4; hips[:, [0, 2]] *= K
    hips[:, [0, 2]] += REST['pelvis'][1][[0, 2]]
    for s in 'lr':
        off = REST['pelvis'][0].T @ (REST['thigh_' + s][1] - REST['pelvis'][1])
        hip = hips + W['pelvis'] @ off
        src = p['foot_' + s] - p['thigh_' + s]
        goal = hip + src * K * [1, 1, stretch]; goal[:, 1] = (p['foot_' + s][:, 1] - FLAT) * K + ANK
        l1 = np.linalg.norm(REST['calf_' + s][1] - REST['thigh_' + s][1]); l2 = np.linalg.norm(REST['foot_' + s][1] - REST['calf_' + s][1])
        d = goal - hip; far = np.linalg.norm(d, axis=1); g = np.minimum(far, (l1 + l2) * .9985); u = unit(d)
        pole = (R['thigh_' + s] + R['calf_' + s])[:, :, 1]; pole = unit(pole - (pole * u).sum(1, keepdims=True) * u)      # the way the knee points
        a = (l1 * l1 + g * g - l2 * l2) / (2 * g); h = np.sqrt(np.maximum(l1 * l1 - a * a, 0))
        knee = hip + u * a[:, None] + pole * h[:, None]; foot = hip + u * g[:, None]
        for b, way in (('thigh_', knee - hip), ('calf_', foot - knee)):
            W[b + s] = frame(way, pole) @ TGT[b + s].T @ REST[b + s][0]
    return W, hips

anims, buf, views, accs = [], b'', [], []
def put(a, typ):
    global buf
    a = np.asarray(a, '<f4'); views.append({'buffer': 0, 'byteOffset': len(buf), 'byteLength': a.nbytes}); buf += a.tobytes()
    e = {'bufferView': len(views) - 1, 'componentType': 5126, 'count': len(a), 'type': typ}
    if typ == 'SCALAR': e['min'], e['max'] = [float(a.min())], [float(a.max())]
    accs.append(e); return len(accs) - 1
def write(name, W, hips, times, grip=.4):
    t = put(times, 'SCALAR'); an = {'name': name, 'samplers': [], 'channels': []}
    def track(i, path, v): an['samplers'].append({'input': t, 'output': put(v, 'VEC3' if path == 'translation' else 'VEC4'), 'interpolation': 'LINEAR'}); an['channels'].append({'sampler': len(an['samplers']) - 1, 'target': {'node': i, 'path': path}})
    top = PAR[ID['pelvis']]; root = rest(N[top]['name'])[0]; rt = rest(N[top]['name'])[1]
    for b in SRC:
        pr = W[N[PAR[ID[b]]]['name']] if b != 'pelvis' else root[None]
        track(ID[b], 'rotation', m2q(np.swapaxes(pr, 1, 2) @ W[b]))
    track(ID['pelvis'], 'translation', (hips - rt) @ root)
    for n, i in ID.items():        # fingers at ease
        if i in walk and n.rsplit('_', 1)[0].split('_')[0] in ('index', 'middle', 'ring', 'pinky', 'thumb'): 
            r = np.array(N[i].get('rotation', [0, 0, 0, 1]), float); q = r * (1 - grip) + walk[i] * grip * np.sign((r * walk[i]).sum()); track(i, 'rotation', np.repeat(unit(q)[None], len(times), 0))
    anims.append(an)

def smooth_at(v, x):
    """Values of the looped track v (first frame = last frame + 1) at x frames."""
    n = len(v); i = np.floor(x).astype(int); f = (x - i).reshape((-1,) + (1,) * (v.ndim - 1)); return v[i % n] * (1 - f) + v[(i + 1) % n] * f
def square(m):
    u, _, v = np.linalg.svd(m); return u @ v

info = {}
for name, (f, stretch) in GAITS.items():
    R, p = load(f); n = len(p['pelvis']) - 1; go = p['pelvis'][-1] - p['pelvis'][0]
    for b in p: p[b] = (p[b] - np.arange(n + 1)[:, None] * go / n)[:-1]
    mid = p['pelvis'].mean(0) * [1, 0, 1]
    for b in p: p[b] = p[b] - mid
    x = np.arange(0, 31) * n / 30.0
    apart = smooth_at(p['foot_l'] - p['foot_r'], np.arange(0, n, .1))[:, 2]; x = x + np.argmax(apart) * .1      # the left foot furthest ahead
    R = {b: square(smooth_at(R[b][:-1], x)) for b in R}; p = {b: smooth_at(p[b], x) for b in p}
    W, hips = solve(R, p, stretch); hips[:, 1] += LIFT.get(name, .005); write(name, W, hips, np.arange(31) / 30.0, .75 if 'Run' in name or 'Sprint' in name else .4)
    info[name] = round(float(np.linalg.norm(go) * K * stretch), 3); print(name, 'stride %.2f m, %.2f s as recorded' % (info[name], n / 30))
def join(files, over=24):
    """Clips one after the other, each going over into the next."""
    R, p = load(files[0]); mid = lambda q: q['pelvis'].mean(0) * [1, 0, 1]
    m = mid(p); p = {b: p[b] - m for b in p}
    for f in files[1:]:
        r, q = load(f); m = mid(q); r = {b: square(.5 * r[b] + .5 * r[b][:1]) for b in r}; w = np.linspace(0, 1, over); w = w * w * (3 - 2 * w)
        lap = lambda a, b: np.concatenate([a[:-over], a[-over:] * (1 - w).reshape((-1,) + (1,) * (a.ndim - 1)) + b[:over] * w.reshape((-1,) + (1,) * (a.ndim - 1)), b[over:]])
        R = {b: square(lap(R[b], r[b])) for b in R}; p = {b: lap(p[b], q[b] - m) for b in p}
    return R, p
for name, (files, keep) in STILLS.items():
    R, p = join(files); n = len(p['pelvis']); m = int(min(n, (keep or 1e9) * 30)); fade = 20 if m < n or len(files) > 1 else 0
    mid = p['pelvis'][:m].mean(0) * [1, 0, 1]; ix = np.arange(m)
    w = np.clip((ix - (m - 1 - fade)) / max(fade, 1), 0, 1) if fade else np.zeros(m); w = w * w * (3 - 2 * w)      # its end goes over into its start
    mix = lambda v: v[:m] * (1 - w).reshape((-1,) + (1,) * (v.ndim - 1)) + v[:1] * w.reshape((-1,) + (1,) * (v.ndim - 1))
    R = {b: square(mix(R[b])) for b in R}; p = {b: mix(p[b]) - mid for b in p}; st = np.r_[np.arange(0, m - 1, 2), m - 1]
    W, hips = solve({b: R[b][st] for b in R}, {b: p[b][st] for b in p}); write(name, W, hips, st / 30.0); print(name, '%.1f s' % (st[-1] / 30))
g = {k: G[k] for k in ('asset', 'scene', 'scenes', 'nodes', 'skins', 'meshes')}
g = json.loads(json.dumps(g)); g['asset']['generator'] = 'tools/assets/build_moves.py'
# the skeleton needs a skin to come in as one; its body is a single hidden triangle
sk = g['skins'][0]; nj = len(sk['joints']); a = G['accessors'][sk['inverseBindMatrices']]; v = G['bufferViews'][a['bufferView']]
ibm = BIN[v.get('byteOffset', 0):v.get('byteOffset', 0) + 64 * nj]; views.append({'buffer': 0, 'byteOffset': len(buf), 'byteLength': len(ibm)}); buf += ibm
accs.append({'bufferView': len(views) - 1, 'componentType': 5126, 'count': nj, 'type': 'MAT4'}); sk['inverseBindMatrices'] = len(accs) - 1
po = put(np.array([[0, 0, 0], [.001, 0, 0], [0, .001, 0]]), 'VEC3'); accs[po].update(min=[0, 0, 0], max=[.001, .001, 0]); wt = put(np.array([[1, 0, 0, 0]] * 3), 'VEC4')
views.append({'buffer': 0, 'byteOffset': len(buf), 'byteLength': 24}); buf += np.zeros((3, 4), '<u2').tobytes(); accs.append({'bufferView': len(views) - 1, 'componentType': 5123, 'count': 3, 'type': 'VEC4'})
g['meshes'] = [{'name': 'Mannequin', 'primitives': [{'attributes': {'POSITION': po, 'WEIGHTS_0': wt, 'JOINTS_0': len(accs) - 1}}]}]
g.update(animations=anims, accessors=accs, bufferViews=views, buffers=[{'byteLength': len(buf)}])
js = json.dumps(g, separators=(',', ':')).encode(); js += b' ' * (-len(js) % 4); buf += b'\0' * (-len(buf) % 4)
open(OUT, 'wb').write(struct.pack('<III', 0x46546C67, 2, 28 + len(js) + len(buf)) + struct.pack('<II', len(js), 0x4E4F534A) + js + struct.pack('<II', len(buf), 0x004E4942) + buf)
print('wrote', OUT, 28 + len(js) + len(buf), json.dumps(info))

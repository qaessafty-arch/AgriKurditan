"""A man's body from MakeHuman's CC0 data (npm package ara3d-data) posed on
the game's own skeleton: arms straight out, every joint where the animation
library expects it. Used by build_people.py; numpy only.
"""
import gzip, json, struct
import numpy as np

T = {'Uint32Array': '<u4', 'Float32Array': '<f4', 'Uint8Array': 'u1', 'Uint16Array': '<u2'}


def pack(path):
    b = gzip.decompress(open(path, 'rb').read())
    n = struct.unpack('<I', b[4:8])[0]
    j = json.loads(b[8:8 + n])
    return j['meta'], {a['name']: np.frombuffer(b, T[a['type']], a['length'], 8 + n + a['offset']) for a in j['arrays']}


def sm(a, b, x):
    t = np.clip((x - a) / (b - a), 0, 1)
    return t * t * (3 - 2 * t)


FINGERS = ['thumb', 'index', 'middle', 'ring', 'pinky']


def game_bone(n):
    """The game bone a MakeHuman bone's weight goes to."""
    s = '_l' if n.endswith('.L') else '_r' if n.endswith('.R') else ''
    b = n[:-2] if s else n
    if b.startswith('finger'):
        f, k = b[6:].split('-')
        return '%s_0%s%s' % (FINGERS[int(f) - 1], k, s)
    if b.startswith('metacarpal') or b == 'wrist': return 'hand' + s
    if b.startswith('lowerarm'): return 'lowerarm' + s
    if b.startswith('upperarm'): return 'upperarm' + s
    if b.startswith('clavicle') or b.startswith('shoulder'): return 'clavicle' + s
    if b.startswith('upperleg'): return 'thigh' + s
    if b.startswith('lowerleg'): return 'calf' + s
    if b == 'foot': return 'foot' + s
    if b.startswith('toe'): return 'ball' + s
    if b in ('spine01', 'spine02') or b == 'breast': return 'spine_03'
    if b == 'spine03': return 'spine_02'
    if b == 'spine04': return 'spine_01'
    if b in ('spine05', 'root', 'pelvis'): return 'pelvis'
    if b.startswith('neck'): return 'neck_01'
    return 'Head'


def turn(a, b):
    """The rotation taking direction a to b."""
    a, b = a / np.linalg.norm(a), b / np.linalg.norm(b)
    v, c = np.cross(a, b), a @ b
    K = np.array([[0, -v[2], v[1]], [v[2], 0, -v[0]], [-v[1], v[0], 0]])
    return np.eye(3) + K + K @ K / (1 + c)


# A man is broader at the shoulder and closer at the hip than the skeleton the
# game came with, a woman's: how far each side's joints move out (m). fit_men.py
# then takes the finished clothes to a man's full lengths (player/rojan_men.gd FRAME).
SHOULDER, HIP = .024, -.014


def frame(sk):
    """The skeleton (dump_skeleton.gd) with a man's shoulders and hips."""
    out = json.loads(json.dumps(sk))
    def under(n, top):
        while n:
            if n == top: return True
            n = sk[n]['parent']
        return False
    for s, d in (('_l', 1), ('_r', -1)):
        for n in out:
            if under(n, 'upperarm' + s): out[n]['p'][0] += d * SHOULDER
            if under(n, 'thigh' + s): out[n]['p'][0] += d * HIP
    return out


def classic(p):
    """Places on the man's body as they were before the shoulders were moved
    out: seams, folds and cuts are laid out in these."""
    x, y = np.abs(p[:, 0]), p[:, 1]
    out = SHOULDER * sm(.10, .17, x) * sm(1.12, 1.24, y) + HIP * np.clip(x / .05, 0, 1) * (1 - sm(.80, 1.0, y))
    q = p.copy(); q[:, 0] = np.sign(p[:, 0]) * (x - out)
    return q


class Body:
    def __init__(self, assets, skeleton, morphs):
        M, B = pack(assets + 'base.pack')
        TM, TA = pack(assets + 'targets.pack')
        P = B['positions'].reshape(-1, 3).astype(float).copy()
        for name, w in morphs.items():
            if name not in TM['targets']:
                raise SystemExit('no morph ' + name)
            o, c, s = TM['targets'][name]
            idx = np.cumsum(TA['idx'][o:o + c].astype(int))
            d = np.stack([np.cumsum((TA[k + 'lo'][o:o + c].astype(np.uint16) | (TA[k + 'hi'][o:o + c].astype(np.uint16) << 8)).astype(np.int16), dtype=np.int16) for k in 'xyz'], 1) * s
            if len(idx): P[idx] += d * w
        self.faces = B['faceVerts'].reshape(-1, 4).astype(int)
        self.face_uvs = B['faceUVs'].reshape(-1, 4).astype(int)
        self.uvs = B['uvs'].reshape(-1, 2)
        sk = skeleton if isinstance(skeleton, dict) else json.load(open(skeleton))
        self.sk = sk
        self.names = list(sk)
        G = {n: np.array(v['p']) for n, v in sk.items()}
        self.joints = G
        # weights, by game bone
        ids = {n: i for i, n in enumerate(self.names)}
        to = [ids[game_bone(b['name'])] for b in M['bones']]
        W = np.zeros((len(P), len(self.names)))
        for v in range(len(P)):
            for k in range(B['wOff'][v], B['wOff'][v + 1]):
                W[v, to[B['wBone'][k]]] += B['wVal'][k]
        W /= np.maximum(W.sum(1, keepdims=True), 1e-6)
        J = lambda n: P[M['joints'][n]].mean(0)
        head = lambda b: J(b + '____head')
        tail = lambda b: J(b + '____tail')
        # the torso: one scale, hips and shoulders matched
        hipS = (head('upperleg01.L') + head('upperleg01.R')) / 2
        shoS = (head('upperarm01.L') + head('upperarm01.R')) / 2
        hipT = (G['thigh_l'] + G['thigh_r']) / 2
        shoT = (G['upperarm_l'] + G['upperarm_r']) / 2
        k = 0.1003
        ky = (shoT[1] - hipT[1]) / (shoS[1] - hipS[1])
        self.scale = k
        X = {}     # game bone -> (3x3, translation)
        A = np.diag([k, ky, k])
        t = hipT - A @ hipS
        # the back leans with the skeleton's
        dz = (shoT[2] - (A @ shoS + t)[2]) / (shoT[1] - hipT[1])
        Sh = np.eye(3); Sh[2, 1] = dz
        A2 = Sh @ A
        t2 = hipT - A2 @ hipS
        for b in ('pelvis', 'spine_01', 'spine_02', 'spine_03'): X[b] = (A2, t2)
        for b in ('neck_01', 'Head', 'root'):
            X[b] = (np.eye(3) * k, shoT + A2 @ (head('neck01') - shoS) - k * head('neck01'))
        def limb(b, Hs, Ts, Ht, Tt, pre=None, width=k):
            ds, dt = Ts - Hs, Tt - Ht
            R = turn(ds, dt)
            u = dt / np.linalg.norm(dt)
            stretch = np.eye(3) * width + np.outer(u, u) * (np.linalg.norm(dt) / np.linalg.norm(ds) - width)
            C = stretch @ R
            X[b] = (C, Ht - C @ Hs)
        for s, S in (('_l', '.L'), ('_r', '.R')):
            X['clavicle' + s] = None
            limb('upperarm' + s, head('upperarm01' + S), head('lowerarm01' + S), G['upperarm' + s], G['lowerarm' + s])
            limb('lowerarm' + s, head('lowerarm01' + S), head('wrist' + S), G['lowerarm' + s], G['hand' + s])
            limb('hand' + s, head('wrist' + S), head('finger3-1' + S), G['hand' + s], G['middle_01' + s])
            # palm down: turn about the arm until the knuckles line up with the skeleton's
            C, tr = X['hand' + s]
            u = G['middle_01' + s] - G['hand' + s]; u /= np.linalg.norm(u)
            a = C @ (head('finger2-1' + S) - head('finger5-1' + S)); b = G['index_01' + s] - G['pinky_01' + s]
            a -= u * (a @ u); b = b - u * (b @ u)
            ang = np.arctan2(np.cross(a, b) @ u, a @ b)
            K = np.array([[0, -u[2], u[1]], [u[2], 0, -u[0]], [-u[1], u[0], 0]])
            roll = np.eye(3) + np.sin(ang) * K + (1 - np.cos(ang)) * K @ K
            C = roll @ C
            X['hand' + s] = (C, G['hand' + s] - C @ head('wrist' + S))
            self_roll = ang
            # the forearm twists half way with it, as a real one does
            half = np.eye(3)
            for part, f in (('lowerarm', .55), ('upperarm', .15)):
                h = np.eye(3) + np.sin(ang * f) * K + (1 - np.cos(ang * f)) * K @ K
                Cl, _ = X[part + s]; Cl = h @ Cl
                X[part + s] = (Cl, G[part + s] - Cl @ head(('lowerarm01' if part == 'lowerarm' else 'upperarm01') + S))
            for fi, f in enumerate(FINGERS):
                for j in (1, 2, 3):
                    b = 'finger%d-%d%s' % (fi + 1, j, S)
                    n = '%s_0%d%s' % (f, j, s)
                    nx = '%s_0%d%s' % (f, j + 1, s) if j < 3 else '%s_04_leaf%s' % (f, s)
                    Hs, Ts = head(b), (head('finger%d-%d%s' % (fi + 1, j + 1, S)) if j < 3 else tail(b))
                    ds, dt = C @ (Ts - Hs), G[nx] - G[n]
                    R = turn(ds, dt)
                    CC = R @ C
                    u2 = dt / np.linalg.norm(dt)
                    CC = (np.eye(3) + np.outer(u2, u2) * (np.linalg.norm(dt) / np.linalg.norm(ds) - 1)) @ CC
                    X[n] = (CC, G[n] - CC @ Hs)
            limb('thigh' + s, head('upperleg01' + S), head('lowerleg01' + S), G['thigh' + s], G['calf' + s])
            limb('calf' + s, head('lowerleg01' + S), head('foot' + S), G['calf' + s], G['foot' + s])
            # the foot points straight ahead and stands on the ground
            fs, ts = head('foot' + S), head('toe3-1' + S)
            d = ts - fs; yaw = np.arctan2(d[0], d[2]); c, sn = np.cos(-yaw), np.sin(-yaw)
            R = np.array([[c, 0, sn], [0, 1, 0], [-sn, 0, c]])
            side = P[:13380][P[:13380, 0] * (1 if s == '_l' else -1) > 0]
            ky2 = (G['foot' + s][1]) / (fs[1] - side[:, 1].min())
            C = np.diag([k, ky2, k]) @ R
            X['foot' + s] = X['ball' + s] = (C, G['foot' + s] - C @ fs)
            # the collar bone carries the shoulder from the chest to the arm
            At = A2; pt = A2 @ head('upperarm01' + S) + t2
            X['clavicle' + s] = (At, t2 + (G['upperarm' + s] - pt))
        out = np.zeros_like(P)
        for i, n in enumerate(self.names):
            w = W[:, i]
            if w.max() <= 0: continue
            C, tr = X[n]
            out += (P @ C.T + tr) * w[:, None]
        self.p, self.w, self.xf = out, W, X
        self.skin = self.faces.max(1) < 13380
        self.src, self.eye = P, k


MAN = {'macrodetails/universal-male-young-averagemuscle-averageweight': .35, 'macrodetails/universal-male-young-maxmuscle-averageweight': .65, 'macrodetails/caucasian-male-young': 1.0}
WOMAN = {'macrodetails/universal-female-young-averagemuscle-averageweight': .7, 'macrodetails/universal-female-young-averagemuscle-maxweight': .3, 'macrodetails/caucasian-female-young': 1.0}

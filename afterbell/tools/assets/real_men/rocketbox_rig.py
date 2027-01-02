"""The game's skeleton and how a Rocketbox person hangs on it (build_real_men.py)."""
import json, struct
import numpy as np
X, Y, Z = np.eye(3)
unit = lambda v: v / np.maximum(np.linalg.norm(v, axis=-1, keepdims=True), 1e-12)


def frame(x, y):
    x = unit(np.asarray(x, float)); y = np.asarray(y, float); y = unit(y - (x @ y) * x)
    return np.stack([x, y, np.cross(x, y)], -1)


def q2m(q):
    x, y, z, w = q
    return np.array([[1 - 2 * (y * y + z * z), 2 * (x * y - z * w), 2 * (x * z + y * w)], [2 * (x * y + z * w), 1 - 2 * (x * x + z * z), 2 * (y * z - x * w)], [2 * (x * z - y * w), 2 * (y * z + x * w), 1 - 2 * (x * x + y * y)]])


FING = ['thumb', 'index', 'middle', 'ring', 'pinky']
SRC = {'pelvis': 'Pelvis', 'spine_01': 'Spine', 'spine_02': 'Spine1', 'spine_03': 'Spine2', 'neck_01': 'Neck', 'Head': 'Head'}
for s, S in (('l', 'L'), ('r', 'R')):
    SRC.update({'thigh_' + s: S + ' Thigh', 'calf_' + s: S + ' Calf', 'foot_' + s: S + ' Foot', 'ball_' + s: S + ' Toe0', 'clavicle_' + s: S + ' Clavicle',
                'upperarm_' + s: S + ' UpperArm', 'lowerarm_' + s: S + ' Forearm', 'hand_' + s: S + ' Hand'})
    for i, f in enumerate(FING):
        for k in range(3): SRC['%s_0%d_%s' % (f, k + 1, s)] = '%s Finger%d%s' % (S, i, ['', '1', '2'][k])
BONES = list(SRC); WHERE = {v: k for k, v in SRC.items()}


def game_bone(n):
    return WHERE.get(n, 'Head')      # the bones of the face go with the head


class Rig:
    def __init__(self, ual):
        raw = open(ual, 'rb').read(); jl = struct.unpack('<I', raw[12:16])[0]; N = json.loads(raw[20:20 + jl])['nodes']
        par = {c: i for i, n in enumerate(N) for c in n.get('children', [])}; ids = {n['name']: i for i, n in enumerate(N)}
        self.R, self.p, self.parent = {}, {}, {}
        def rest(i):
            if i is None: return np.eye(3), np.zeros(3)
            R, t = rest(par.get(i)); n = N[i]
            return R @ q2m(n.get('rotation', [0, 0, 0, 1])), t + R @ np.array(n.get('translation', [0, 0, 0]), float)
        for b in list(SRC) + [f + '_04_leaf_' + s for f in FING for s in 'lr'] + ['ball_leaf_l', 'ball_leaf_r']:
            self.R[b], self.p[b] = rest(ids[b])
        for b in BONES: self.parent[b] = N[par[ids[b]]]['name'] if b != 'pelvis' else None

    def measure(self, bones, head):
        """Gives the skeleton a real man's lengths; how each joint is turned stays
        the library's, which every clip was made for. `head`: where his joints are."""
        q = {b: np.asarray(head[list(bones).index(SRC[b])], float) for b in BONES}; L = dict(self.p); p = self.p
        up = L['thigh_l'][1] - q['thigh_l'][1]                      # the clips hold the hips this high
        neck = q['neck_01'] + [0, up, 0] - L['neck_01']
        for b, t in (('spine_01', .2), ('spine_02', .5), ('spine_03', .8), ('neck_01', 1)): p[b] = L[b] + neck * t
        p['Head'] = p['neck_01'] + q['Head'] - q['neck_01']
        for s, o in (('l', 1), ('r', -1)):
            far = lambda a, b: np.linalg.norm(q[b + '_' + s] - q[a + '_' + s]); along = lambda a, b: unit(L[b + '_' + s] - L[a + '_' + s])
            p['upperarm_' + s] = q['upperarm_' + s] + [0, up, 0]
            p['clavicle_' + s] = L['clavicle_' + s] + (neck + p['upperarm_' + s] - L['upperarm_' + s]) / 2
            p['lowerarm_' + s] = p['upperarm_' + s] + along('upperarm', 'lowerarm') * far('upperarm', 'lowerarm')
            p['hand_' + s] = p['lowerarm_' + s] + along('lowerarm', 'hand') * far('lowerarm', 'hand')
            # the hand as his is, laid the way the library's lies
            H = lambda a: frame(a['middle_01_' + s] - a['hand_' + s], a['index_01_' + s] - a['pinky_01_' + s]); T = H(L) @ H(q).T
            for f in FING:
                n = [f'{f}_0{k}_{s}' for k in (1, 2, 3)] + [f'{f}_04_leaf_{s}']; p[n[0]] = p['hand_' + s] + T @ (q[n[0]] - q['hand_' + s])
                for k in (1, 2, 3):
                    long = np.linalg.norm(q[n[k]] - q[n[k - 1]]) if k < 3 else np.linalg.norm(L[n[3]] - L[n[2]]); p[n[k]] = p[n[k - 1]] + unit(L[n[k]] - L[n[k - 1]]) * long
            # hips as wide as his; the legs reach the ground as the library's do, his shares of thigh and shin
            x = q['thigh_' + s][0] - L['thigh_' + s][0]; share = far('thigh', 'calf') / (far('thigh', 'calf') + far('calf', 'foot'))
            for b in ('thigh', 'calf', 'foot', 'ball', 'ball_leaf'): p[b + '_' + s] = L[b + '_' + s] + [x, 0, 0]
            t, k, f = p['thigh_' + s], p['calf_' + s], p['foot_' + s]; whole = np.linalg.norm(k - t) + np.linalg.norm(f - k); d = np.linalg.norm(f - t); a = whole * share
            m = (a * a - (whole - a) ** 2 + d * d) / (2 * d); ax = unit(f - t); out = (k - t) - ((k - t) @ ax) * ax; p['calf_' + s] = t + ax * m + unit(out) * np.sqrt(max(a * a - m * m, 0))

    def hang(self, bones, head, k):
        """Where each game bone is in the pose the person was modelled in: {bone: (turn, place)}."""
        q = {b: head[list(bones).index(SRC[b])] * k for b in BONES}; out = {}
        # the trunk: the game's joints lie elsewhere in the flesh, so it goes over by
        # where hips, shoulders and neck are
        hip = (self.p['thigh_l'] + self.p['thigh_r'] - q['thigh_l'] - q['thigh_r']) / 2; neck = self.p['neck_01'] - q['neck_01']
        for b, t in (('pelvis', 0), ('spine_01', .2), ('spine_02', .5), ('spine_03', .8)): q[b] = self.p[b] - (hip * (1 - t) + neck * t)
        for s in 'lr': q['clavicle_' + s] = self.p['clavicle_' + s] - (neck + self.p['upperarm_' + s] - q['upperarm_' + s]) / 2
        for b in BONES:
            R = self.R[b]; s = b[-1]; part = b[:-2]
            if part in ('upperarm', 'lowerarm', 'thigh', 'calf'):
                nxt = {'upperarm': 'lowerarm_', 'lowerarm': 'hand_', 'thigh': 'calf_', 'calf': 'foot_'}[part] + s
                R = frame(q[nxt] - q[b], Z) @ frame(self.p[nxt] - self.p[b], Z).T @ R
            elif part == 'hand' or part.split('_')[0] in FING:
                across = (q['index_01_' + s] - q['pinky_01_' + s], self.p['index_01_' + s] - self.p['pinky_01_' + s])
                if part == 'hand': d = q['middle_01_' + s] - q[b], self.p['middle_01_' + s] - self.p[b]
                else:
                    f, n = part.split('_'); n = int(n)
                    a = ('%s_0%d_%s' % (f, n + 1, s), b) if n < 3 else (b, '%s_02_%s' % (f, s))
                    d = q[a[0]] - q[a[1]], self.p[a[0]] - self.p[a[1]]
                R = frame(d[0], across[0]) @ frame(d[1], across[1]).T @ R
            out[b] = (R, q[b])
        return out

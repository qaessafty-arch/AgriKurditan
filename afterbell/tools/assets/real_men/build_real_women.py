"""Rojan's women, from the Microsoft Rocketbox Avatar Library (MIT, Copyright (c)
2020 Microsoft), dressed for this game and hung on its skeleton (as build_real_men.py).
  python3 build_real_women.py RAW_DIR TEX_DIR UAL1_Standard.glb OUT_DIR

Theirs: the heads, one woman's hands and blouse, one's boots and plain pouches.
The long gathered dress, the full trousers and the sash are made here
(wound_cloth.py). Cloth is stored without its dye; player/real_men.gd dyes it.
"""
import numpy as np
import kit
from kit import *
import wound_cloth as W
HEADS = {'woman': 'Business_Female_04', 'matron': 'Female_Adult_07', 'widow': 'Female_Adult_09'}
BL, MI = 'Female_Adult_15', 'Military_Female_01'
K = kit.K = .985      # the library's women are 1.73 m and over
start(BL)

BLOUSE = [(.03, .97, .24, .955)]      # one piece; its corners are empty


def to_the_wrist(v, d):
    q = v.copy(); heads = d['head'] * K
    for side in 'LR':
        a, b = heads[list(d['bones']).index(f'{side} Forearm')], heads[list(d['bones']).index(f'{side} Hand')]; L = np.linalg.norm(b - a); ax = (b - a) / L; w = v - a
        k = (w @ ax) / L; out = w - (w @ ax)[:, None] * ax; near = (np.linalg.norm(out, axis=1) < .11) & (np.sign(v[:, 0]) == np.sign(a[0])) & (k > 0)
        q += (near * sm(.2, .9, k) * .13 * L)[:, None] * ax - (near * sm(.8, .98, k) * .16)[:, None] * out      # and closer round it
    return q


def waisted(v, d):
    """Drawn in under the sash."""
    y = v[:, 1] / K; q = to_the_wrist(v, d); q[:, [0, 2]] *= 1 - .12 * sm(1.11, 1.04, y)[:, None]; return q


SKIN = {k: skin(n, 'head_color', (.42, .58, .74, .80)) for k, n in HEADS.items()}
take('W_Blouse', 'cloth', BL, 0, 'body', BLOUSE, 'photo', shape=waisted, y=(.985 * K, 9), shrink=.9,
     but=[(.0, .18, .75, 1.), (.82, 1., .75, 1.), (.0, .31, .29, .49), (.69, 1., .29, .49), (.16, .31, .72, .88), (.69, .84, .72, .88)])      # hands, skirt, boots
take('W_Blouse', 'cloth', BL, 0, 'body', [(.345, .655, .01, .205)], 'photo')
print('blouse', sum(len(t) for t in parts['W_Blouse']['t']), 'of 1700')
HAND = SKIN['woman'] / skin(BL, 'body_color', (.03, .13, .85, .95))
take('W_Hands', 'cloth', BL, 0, 'body', [(.005, .175, .76, .995), (.825, .995, .76, .995)], tint=HAND)
take('W_Boots', 'cloth', MI, 0, 'body', [(.205, .395, .005, .14), (.605, .795, .005, .14), (.243, .30, .142, .27), (.70, .755, .142, .27), (.06, .22, .515, .56), (.78, .94, .515, .56)], tint=np.array([.40, .33, .28]), y=(-1, .3))

for q in (0, 1): take('W_Hose', 'cloth', BL, 0, 'body', [[(.07, .255, .01, .148), (.05, .28, .137, .265)], [(.745, .93, .01, .148), (.72, .95, .137, .265)]][q], 'photo', shrink=.3)


def on_the_chest(v, d):
    q = v.copy(); q[:, 1] += .035 * K; q[:, 2] += .004; return q


take('W_Rig', 'cloth', MI, 3, 'equipment', [(.515, .64, .815, .998), (.805, .95, .015, .145), (.63, .72, .44, .66), (.665, .818, .15, .40), (.81, .94, .145, .33), (.92, 1., .0, .335), (.72, .785, .035, .142), (.75, .90, .69, .86), (.635, .775, .66, .998), (.53, .645, .57, .82)], 'fold',
     shape=on_the_chest, away=[(-1, 1, 0, 2, -1, .0), (-1, 1, 1.29, 2, -1, 1)], shrink=.6)

# --- the sash, narrower than a man's
ys = np.linspace(.965, 1.115, 8) * K; ring = ring_of(['W_Blouse'], np.maximum(ys, 1.02 * K), more=.008); ring = .5 * ring + .5 * W.blur(ring, 12, 3)
H, _, _ = W.wound(2048, 300, .15, [.03, .065, .10, .125], .030, [.010, .014, .012, .008], [4, 5, 3, 5], 23)


def round_at(c, y):
    f = (c / TAU % 1) * ring.shape[1]; a = f.astype(int) % ring.shape[1]; b = (a + 1) % ring.shape[1]; t = f - np.floor(f); g = np.clip((y - ys[0]) / (ys[-1] - ys[0]) * (len(ys) - 1), 0, len(ys) - 1.001); j = g.astype(int); s = g - j
    return (ring[j, a] * (1 - t) + ring[j, b] * t) * (1 - s) + (ring[j + 1, a] * (1 - t) + ring[j + 1, b] * t) * s


def sash_at(u, v, h):
    y = (.968 + .135 * v) * K; c = u * TAU; lip = sm(0, .07, v) * sm(1, .93, v); r = round_at(c, y) - .012 * (1 - lip) + .014 * h * lip; return np.stack([np.sin(c) * r, y + 0 * r, np.cos(c) * r], -1)


def sash_w(v):
    g = np.zeros((len(v), len(BONES)), 'f4'); t = sm(.97 * K, 1.10 * K, v[:, 1]) * .8; g[:, BONES.index('pelvis')] = 1 - t; g[:, BONES.index('spine_01')] = t; return g


made = [wrap_part('W_Sash', sash_at, H, 44, 8, (20, 10), lambda sh: np.clip(.62 * sh, 0, 1), sash_w, (1400, 208))]


# --- the long dress: gathered at the waist, falling in folds that open towards the hem
def dress():
    nu, nv = 2048, 1024; u = np.arange(nu) / nu; v = np.linspace(0, 1, nv)[:, None]; c = u * TAU
    wob = .012 * W.smooth(nu, 6, 51) * sm(.1, 1, v) + .004 * np.sin(v * 7 + 2 * W.smooth(nu, 5, 52))
    def ridge(k, ph, p=1.5): t = (u + wob) * k + ph; return 1 - np.abs((t % 1) * 2 - 1) ** p
    deep = .55 + .45 * W.smooth(nu, 9, 53)
    fine = (.34 * ridge(46, .3) + .20 * ridge(71, .1)) * sm(.42, .0, v)                      # gathers under the sash
    fall = (.62 * ridge(15, .2, 1.8) * deep + .22 * ridge(27, .6)) * sm(.05, .55, v)            # the folds they run into
    H = fine + fall; hem = sm(.962, .972, v) * sm(.990, .980, v)
    H = H - .10 * hem
    y = np.interp(v, [0, 1], [1.00, .075]); wide = np.interp(v, [0, .10, .22, .45, .75, 1], [0, .30, .52, .72, .90, 1])
    hx = .275; hzf = .285; hzb = .265
    top = np.array([round_at(c, np.full(nu, 1.0 * K))]) / K - .006
    def at(U, V, h):
        i = V * (nv - 1); g = lambda q: np.interp(i.ravel(), np.arange(nv), q.ravel()).reshape(i.shape); a = U * TAU; w = g(wide)
        t0 = np.interp(a.ravel() % TAU, np.append(c, TAU), np.append(top[0], top[0][0])).reshape(a.shape); hip = 1 / np.sqrt((np.sin(a) / hx) ** 2 + (np.cos(a) / np.where(np.cos(a) > 0, hzf, hzb)) ** 2)
        r = t0 * (1 - w) + hip * w + (.012 + .030 * g(sm(.1, .9, v))) * (h - .42); return np.stack([np.sin(a) * r, g(y), np.cos(a) * r - .018 * w], -1) * K
    return H, at


def dress_w(p):
    """Hips, then the thigh on each side, the shins from the knee down; before and behind it hangs between both."""
    g = np.zeros((len(p), len(BONES)), 'f4'); y = p[:, 1] / K; q = BONES.index; hip = sm(.60, .97, y); low = sm(.58, .30, y) * .78; left = sm(-.17, .17, p[:, 0] / K)
    hip = np.maximum(hip, .14); g[:, q('pelvis')] = hip
    for s, k in (('l', left), ('r', 1 - left)): g[:, q('thigh_' + s)] = (1 - hip) * k * (1 - low); g[:, q('calf_' + s)] = (1 - hip) * k * low
    return g


H, at = dress(); got = wrap_part('W_Dress', at, H, 60, 16, (8, 4), lambda sh: np.clip(.64 * sh ** .8, 0, 1), dress_w, (1536, 720))
p = parts['W_Dress']; p['t'][0] = p['t'][0][:, ::-1]; p['n'][0] = -p['n'][0]; made.append((got[0], got[1] * [-1, -1, 1], *got[2:]))


# --- a fighter's full trousers
def leg():
    nu, nv = 1024, 1024; u = np.arange(nu) / nu; v = np.linspace(0, 1, nv)[:, None]; c = u * TAU
    wob = .03 * W.smooth(nu, 5, 83) + .014 * np.sin(v * 5 + 2 * W.smooth(nu, 4, 89)) * sm(.08, .5, v)
    def ridge(k, ph): t = (u + wob) * k + ph; return 1 - np.abs((t % 1) * 2 - 1) ** 1.4
    top, low = sm(.45, .0, v), sm(.72, .97, v); H = (.30 * ridge(13, .2) + .22 * ridge(22, .7)) * (.10 + .90 * top) * (1 - .75 * low) + low * (.5 * ridge(17, .4)) + (.42 * ridge(6, .1) * (.5 + .5 * W.smooth(nu, 6, 90)) + .16 * ridge(11, .5)) * sm(.05, .35, v) * sm(.95, .6, v)
    sag = np.sin(v * 34 + 1.9 * np.sin(c) + 1.6 * W.smooth(nu, 6, 91)); H = H + (.34 * (.5 + .5 * W.smooth(nu, 5, 92)) * (1 - np.abs(sag)) ** .7) * sm(.62, .84, v) * sm(1.0, .93, v)
    Y = [.165, .185, .23, .34, .50, .66, .80, .90, 1.02]; y = np.interp(v, [0, .03, .97, 1], [1.02, .99, .175, .165]); ax = np.interp(y, [.15, .5, .75, .92, 1.02], [.116, .108, .098, .072, .062]); az = np.interp(y, [.15, .5, .92], [-.050, -.018, -.022])
    rx = np.interp(y, Y, [.048, .056, .066, .080, .094, .108, .110, .098, .086]); rz = np.interp(y, Y, [.058, .066, .076, .092, .110, .130, .138, .132, .108])
    def at(U, V, h):
        i = V * (nv - 1); g = lambda q: np.interp(i.ravel(), np.arange(nv), q.ravel()).reshape(i.shape); a = U * TAU; amp = .028 * (h - .45) * g(sm(0, .04, v) * sm(1, .985, v)); x = np.sin(a) * (g(rx) + amp); z = np.cos(a) * (g(rz) + amp)
        x = np.where(x < 0, x * g(np.interp(y, [.15, .6, .78, 1.02], [1, .95, .85, .80])), x); return np.stack([g(ax) + x, g(y), g(az) + z], -1) * K
    return H, at


def leg_w(side):
    def f(p):
        g = np.zeros((len(p), len(BONES)), 'f4'); y = p[:, 1] / K; s = 'lr'[side]; q = lambda b: BONES.index(b); hip = sm(.76, 1.0, y); knee = sm(.60, .42, y); inner = sm(.05, .0, np.abs(p[:, 0]) / K) * sm(.60, .80, y); foot = sm(.21, .165, y) * .5
        g[:, q('pelvis')] = np.maximum(hip, inner * .6); left = 1 - g[:, q('pelvis')]; g[:, q('calf_' + s)] = left * knee * (1 - foot); g[:, q('foot_' + s)] = left * knee * foot; g[:, q('thigh_' + s)] = left * (1 - knee); return g
    return f


H, leg_at = leg()
for side in (0, 1):
    name = 'W_Trousers' + 'LR'[side]; got = wrap_part(name, (lambda U, V, h: leg_at(U, V, h) * [-1, 1, 1]) if side else leg_at, H, 42, 34, (8, 5), lambda sh: np.clip(.64 * sh ** .8, 0, 1), leg_w(side), (4, 4) if side else (1024, 720)); p = parts[name]
    if side: p['t'][0] = p['t'][0][:, ::-1]; p['n'][0] = -p['n'][0]
    else: made.append((got[0], got[1] * [-1, -1, 1], *got[2:]))
    p['t'][0] = p['t'][0][:, ::-1]; p['n'][0] = -p['n'][0]

fill()
for name, (i, M, shade, cloth) in zip(['W_Sash', 'W_Dress', 'W_TrousersL'], made):
    a = sheet['cloth']; w, h = a.boxes[i]; x, y = a.at[i]; c = cloth(shade); im = lambda q: np.asarray(Image.fromarray((np.clip(q, 0, 1) * 255).astype('u1')).resize((w, h), Image.LANCZOS), 'f4') / 255
    a.put(i, im(np.repeat(c[..., None], 3, -1)) * (1 + .05 * grain[:h, :w, None]), im(M * .5 + .5), .93)
    for part in ([name] if name != 'W_TrousersL' else ['W_TrousersL', 'W_TrousersR']): uv = parts[part]['uv'][0]; parts[part]['uv'] = [np.stack([(x + 1 + uv[:, 0] * (w - 2)) / SIZE, (y + 1 + uv[:, 1] * (h - 2)) / SIZE], -1)]

# --- heads
DARK = {'woman': 1., 'matron': .62, 'widow': .55}      # how much of the library's light hair is left
brown = pic(HEADS['woman'], 'head_color')
for name, who in HEADS.items():
    d = person(who); t = d['tri'][d['mat'] == [i for i, m in enumerate(d['mats']) if 'head' in str(m)][0]]; use = np.unique(t); at = np.full(len(d['co']), -1); at[use] = np.arange(len(use)); uv = d['uv'][use].copy(); uv[:, 1] = 1 - uv[:, 1]
    v = d['co'][use]; J = lambda n: d['head'][list(d['bones']).index(n)] * K; blink, look = v.copy(), v.copy()
    for s in 'RL':
        blink += (turn(v, J(s + 'Eye'), 0, .52) - v) * share(d, use, s + 'EyeBlinkTop') + (turn(v, J(s + 'Eye'), 0, -.12) - v) * share(d, use, s + 'EyeBlinkBottom'); look += (turn(v, J(s + 'Eye'), 1, .24) - v) * share(d, use, s + 'Eye')
    talk = v + (turn(v, J('MJaw'), 0, .13) - v) * share(d, use, 'MJaw', 'MBottomLip', 'MTongue', 'LMouthBottom', 'RMouthBottom')
    parts['Head_' + name] = dict(v=[v], n=[d['no'][use]], uv=[uv], G=[d['G'][d['vi'][use]]], t=[at[t]], who=who, sheet=None, count=len(use), moves=[blink - v, talk - v, look - v])
    col = pic(who, 'head_color').copy(); yy, xx = np.mgrid[:SIZE, :SIZE] / SIZE
    L = lum(col); red = (col[..., 0] - col[..., 2]) / (L + .05); face = ((xx - .5) / .22) ** 2 + ((yy - .32) / .20) ** 2; hair = sm(.50, .36, L) * sm(.9, 1.4, face) * (yy < .5) + ((yy > .68) & (xx > .45)); hair = W.blur(np.clip(hair, 0, 1)[::4, ::4], 2, 2).repeat(4, 0).repeat(4, 1)[..., None]
    grey = lum(col)[..., None] * np.array([1.05, .98, .93]); col = col * (1 - hair) + (col * .45 + grey * .55) * DARK[name] * hair
    iris = sm(.0190, .0178, np.hypot(xx - .2639, yy - .9325))[..., None]; w = np.array([.30, .19, .11]) / .25; col = col * (1 - iris) + np.clip(lum(col)[..., None] * w * .55, 0, 1) * iris      # brown eyes
    save(halved(col, 1024), f'T_Head_{name}'); save(halved(pic(who, 'head_normal'), 1024), f'T_Head_{name}_Normal', 88)
    sp = pic(who, 'head_specular'); save(halved(np.clip(.80 - .55 * lum(sp), .32, 1), 512), f'T_Head_{name}_Rough', 85)
a = sheet['cloth']; save(a.col, 'T_ClothW', 88); save(a.nor, 'T_ClothW_Normal', 86); save(halved(a.rough, 512), 'T_ClothW_Rough', 85)
lin = lambda c: ((np.asarray(c) + .055) / 1.055) ** 2.4
print('skin, linear', lin(SKIN['woman']).round(4), {k: (lin(v) / lin(SKIN['woman'])).round(3).tolist() for k, v in SKIN.items()})

write('real_women.glb', ('W_Blouse',))

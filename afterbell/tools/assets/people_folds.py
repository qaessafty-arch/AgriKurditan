"""Creases, seams, stitching and pockets of Rojan's draped clothes, as heights
in metres over the cloth's rest shape. Used twice: the widest folds move the
mesh itself (`big`), everything else is drawn at the texture's own resolution
(`fine`), about a millimetre, and becomes normals and shading without a single
triangle more. Generic cut: no unit's uniform, badge or flag.
"""
import numpy as np
from people_body import sm

line = lambda d, w=.0016: np.exp(-(d / w) ** 2)


def wrap(a):
    return (a + np.pi) % (2 * np.pi) - np.pi


def crease(u, t, at, way, long, wide, deep, bend=0.0):
    """One fold: a soft ridge with a sharper valley under it, running `long`
    either side of `at` in the direction `way`, thinning out to its ends."""
    du, dt = u - at[0], t - at[1]
    c, s = np.cos(way), np.sin(way)
    a = (du * c + dt * s) / long; x = (-du * s + dt * c) / wide + bend * a * a * long / wide
    k = np.clip(1 - a * a, 0, 1) ** 1.5
    return deep * k * (np.exp(-x * x) - .75 * np.exp(-((x + 1.35) / .62) ** 2))


def sheaf(rng, n, at, spread, way, turn, long, wide, deep):
    """n folds gathered about a place, each a little different."""
    out = []
    for i in range(n):
        f = lambda r: rng.uniform(*r)
        out.append(((at[0] + rng.uniform(-1, 1) * spread[0], at[1] + rng.uniform(-1, 1) * spread[1]),
                    way + rng.uniform(-1, 1) * turn, f(long), f(wide), f(deep) * (1 if rng.random() > .2 else .6), rng.uniform(-.16, .16)))
    return out


def lay(u, t, folds, round_=None):
    h = np.zeros_like(u)
    for at, way, long, wide, deep, bend in folds:
        d = u - at[0]
        if round_: d = (d + round_ / 2) % round_ - round_ / 2
        k = (np.abs(d) < long * 1.1 + wide * 4) & (np.abs(t - at[1]) < long * 1.1 + wide * 4)
        h[k] += crease(d[k] + at[0], t[k], at, way, long, wide, deep, bend)
    return h


# --- trousers: each leg unrolled round its own middle; a = 0 outside,
# +-pi inside, pi/2 ahead -------------------------------------------------
LEG = .105


def leg(x, y, z):
    return np.arctan2(z + .045, np.abs(x) - .111) * LEG, y


def trouser_folds(side, big):
    r = np.random.default_rng(40 + side + 7 * big); h = np.pi / 2 * LEG; out = []
    if big:
        out += sheaf(r, 3, (-h, .52), (.06, .05), 0, .35, (.09, .13), (.013, .018), (.006, .009))     # behind the knee
        out += sheaf(r, 3, (h, .45), (.10, .06), .5 * side, .5, (.10, .15), (.014, .020), (.005, .008))      # hanging from the knee
        out += sheaf(r, 4, (0, .21), (.33, .05), 0, .30, (.09, .14), (.012, .017), (.006, .009))      # stacked on the boot
        out += sheaf(r, 3, (2 * h, .80), (.08, .05), -.75, .4, (.10, .15), (.013, .019), (.005, .008))   # drawn from the fork
        out += sheaf(r, 3, (0, .66), (.3, .10), 1.45, .2, (.14, .20), (.016, .022), (.004, .007))       # hanging lengthways
        return out
    out += sheaf(r, 11, (-h, .53), (.07, .07), 0, .45, (.04, .09), (.004, .008), (.0022, .0045))
    out += sheaf(r, 8, (h, .50), (.09, .08), .25, .5, (.03, .08), (.004, .008), (.0014, .003))
    out += sheaf(r, 22, (0, .21), (.33, .075), 0, .40, (.04, .10), (.004, .008), (.002, .0045))
    out += sheaf(r, 10, (2 * h, .80), (.09, .09), -.8, .5, (.05, .12), (.004, .009), (.002, .0042))
    out += sheaf(r, 8, (-h, .84), (.10, .05), .3, .5, (.04, .09), (.005, .009), (.0016, .0034))
    out += sheaf(r, 12, (0, .62), (.33, .16), 1.3, .4, (.05, .13), (.005, .010), (.0010, .0024))
    out += sheaf(r, 12, (0, .985), (.33, .02), 1.57, .2, (.03, .06), (.004, .007), (.0014, .0028))      # gathered at the waist
    return out


def trousers(x, y, z, big=False):
    h = np.zeros_like(x)
    for side in (1, -1):
        k = (x * side >= 0); u, t = leg(x[k], y[k], z[k])
        h[k] = lay(u, t, trouser_folds(side, big), 2 * np.pi * LEG)
    if big: return h
    ax = np.abs(x); a = np.arctan2(z + .045, ax - .111)
    side = np.where((np.cos(a) > 0) & (y > .16), wrap(a) * LEG, 9)
    ins = np.where((np.cos(a) < 0) & (y > .16) & (y < .84), wrap(a - np.pi) * LEG, 9)
    slit = (y - .93) + (ax - .12) * 1.4; slit = np.where((z > -.02) & (ax > .09) & (y > .84), slit / 1.72, 9)
    s = np.maximum(line(side), line(ins)); s = np.maximum(s, 1.3 * line(slit))
    st = np.maximum(stitch(side - .006, y), stitch(slit + .006, ax))
    # a cargo pocket on the outer thigh, with its flap
    pu, pt = wrap(a - .10) * LEG, y - .665
    ph, ps, pst = pocket(pu, pt, .070, .085, .034)
    on = np.cos(a) > .0
    return h + ph * on - .0015 * s, np.maximum(s, ps * on), np.maximum(st, pst * on)


def stitch(d, along):
    """A row of thread at distance 0, one stitch every four millimetres."""
    return line(d, .0009) * (np.mod(along / .0045, 1) < .62)


def pocket(u, t, w, hh, flap):
    """A patch pocket half `w` by `hh` about 0, its flap `flap` deep on top."""
    e = lambda q: 1 - sm(-.0012, .0012, q)
    r = .012; q = lambda w_, h_: np.hypot(np.maximum(np.abs(u) - w_ + r, 0), np.maximum(np.abs(t) - h_ + r, 0)) - r + np.minimum(np.maximum(np.abs(u) - w_ + r, np.abs(t) - h_ + r), 0)
    b = q(w, hh); ft = t - (hh - flap / 2) - .004
    f = np.maximum(np.abs(u) - w - .003, np.abs(ft) - flap / 2 - .10 * np.maximum(w - np.abs(u), 0) * (ft < 0) / 2)
    puff = .0030 * np.clip(-b / .03, 0, 1) ** .6
    h = e(b) * (.0016 + puff) + e(f) * .0018
    seam = np.maximum(line(b, .0014), line(f, .0014)); below = np.exp(-np.clip(f, 0, 1) / .004) * (f > 0) * e(b)
    btn = np.hypot(u, ft + flap * .32)
    h = h + .0016 * (btn < .0055) - .0010 * (btn < .0022)
    st = np.maximum(stitch(b + .005, u + t) * (f > 0), stitch(f + .005, u + t))
    return h, np.clip(seam * .8 + below * .7 + .9 * line(btn - .0060, .0010), 0, 1), st


# --- jacket: body unrolled round its middle, sleeves along the arm --------
ARM, BODY = .062, .15


def sleeve_folds(side, big):
    r = np.random.default_rng(80 + side + 7 * big); out = []; f = np.pi / 2 * ARM
    # u runs round the arm (0 above, pi/2 ahead), t along it; 'way' 0 = round
    if big:
        out += sheaf(r, 4, (f, .385), (.05, .035), 0, .45, (.07, .10), (.009, .013), (.004, .0065))
        out += sheaf(r, 3, (0, .25), (.12, .03), .9, .5, (.07, .10), (.010, .014), (.004, .006))
        out += sheaf(r, 3, (0, .525), (.18, .02), 0, .3, (.07, .10), (.008, .012), (.003, .005))
        return out
    out += sheaf(r, 11, (f, .385), (.06, .05), 0, .4, (.03, .07), (.003, .006), (.0018, .0038))
    out += sheaf(r, 8, (-f, .40), (.07, .06), .5, .4, (.03, .06), (.004, .007), (.0010, .0022))
    out += sheaf(r, 12, (0, .235), (.19, .04), .9, .35, (.03, .08), (.004, .007), (.0016, .0034))
    out += sheaf(r, 16, (0, .525), (.19, .03), 0, .4, (.03, .08), (.003, .006), (.0016, .0036))
    out += sheaf(r, 8, (0, .46), (.19, .04), 1.2, .3, (.03, .07), (.004, .007), (.0008, .0018))
    return out


def body_folds(big):
    r = np.random.default_rng(120 + 7 * big); out = []; f = np.pi / 2 * BODY
    if big: return [q for s in (1, -1) for q in sheaf(r, 2, (f - s * .10, 1.18), (.03, .04), 1.57 - s * .35, .25, (.09, .13), (.012, .017), (.003, .005))]
    for s in (1, -1):
        out += sheaf(r, 9, (f - s * .165, 1.30), (.03, .06), 1.57 + s * .85, .45, (.04, .09), (.004, .008), (.0016, .0034))       # from the armpit, ahead
        out += sheaf(r, 9, (-f + s * .165, 1.30), (.03, .06), 1.57 - s * .85, .45, (.04, .09), (.004, .008), (.0016, .0034))      # and behind
    out += sheaf(r, 26, (0, 1.12), (.47, .025), 1.57, .28, (.03, .07), (.004, .007), (.0014, .0032))       # gathered over the sash
    out += sheaf(r, 26, (0, .95), (.47, .03), 1.57, .22, (.03, .07), (.004, .008), (.0014, .0034))         # and let out below it
    out += sheaf(r, 10, (0, 1.24), (.47, .07), 1.4, .4, (.03, .08), (.005, .009), (.0008, .0018))
    return out


def jacket(x, y, z, big=False):
    ax = np.abs(x); arm = ax > .185
    a = np.arctan2(y - 1.418, z + .056); h = np.zeros_like(x)
    for side in (1, -1):
        k = arm & (x * side > 0)
        h[k] = lay(wrap(np.pi / 2 - a[k]) * ARM, ax[k], sleeve_folds(side, big), 2 * np.pi * ARM) * sm(.185, .215, ax[k]) * (1 - sm(.550, .562, ax[k]))
    A = np.arctan2(z + .03, x) * BODY; k = ~arm & (y < 1.44)
    h[k] = lay(A[k], y[k], body_folds(big), 2 * np.pi * BODY) * (1 - sm(1.38, 1.44, y[k])) * (1 - sm(.165, .185, ax[k]))
    if big: return h
    torso = ax < .172; front = (z > .0) & torso; back = (z <= .0) & torso
    out = lambda d, on: np.where(on, d, 9)
    placket = out(ax - .019, front); arms = out(ax - .172, y > 1.2)
    yoke = out(y - 1.372, back); yoke_f = out(y - 1.388, front & (ax > .03)); sides = out(z + .045, torso & (y < 1.3))
    under = out(z + .055, (ax > .2) & (y < 1.418)); cuff = out(ax - .560, ax > .5); hem = out(y - .878, torso)
    s = np.zeros_like(x); st = np.zeros_like(x)
    for d, al, row in ((placket, y, -.004), (arms, y + z, -.005), (yoke, x, -.005), (yoke_f, x, -.005), (sides, y, .005), (under, ax, 0), (cuff, a * ARM, .005), (hem, x, 0)):
        s = np.maximum(s, line(d))
        if row: st = np.maximum(st, stitch(d - row, al))
    h += .0020 * (1 - sm(.0175, .0195, ax)) * front + .0016 * sm(.559, .562, ax)
    btn = np.full_like(x, 9.0)
    for by in (.93, 1.02, 1.11, 1.20, 1.29, 1.38): btn = np.minimum(btn, np.where(front, np.hypot(x, y - by), 9))
    h += .0016 * (btn < .0065) - .0010 * (btn < .0025)
    ph, ps, pst = pocket(ax - .088, y - 1.262, .047, .060, .036)
    # elbow patch
    e = np.hypot(ax - .40, (y - 1.418) * 1.0) - .052; el = (z < -.055) & (ax > .3)
    h += .0012 * (1 - sm(-.001, .001, e)) * el
    s = np.maximum(s, line(e, .0014) * el * .8); st = np.maximum(st, stitch(e + .005, np.arctan2(y - 1.418, ax - .40) * .052) * el)
    s = np.maximum(s, .9 * line(btn - .0072, .0010))
    return h + ph * front - .0015 * s, np.maximum(s, ps * front), np.maximum(st, pst * front)


# --- from heights to pictures ---------------------------------------------
def blur(a, s):
    """Gaussian blur by the Fourier transform (the edges meet; none matter)."""
    f = np.fft.rfft2(a); y = np.fft.fftfreq(a.shape[0])[:, None]; x = np.fft.rfftfreq(a.shape[1])[None]
    return np.fft.irfft2(f * np.exp(-2 * (np.pi * s) ** 2 * (x * x + y * y)), a.shape)


def grown(a, ok, n=6):
    """Values carried a few texels past the edge of each island."""
    a, ok = np.where(ok, a, 0), ok.copy()
    for _ in range(n):
        s = np.zeros_like(a); c = np.zeros_like(a)
        for d in ((0, 1), (0, -1), (1, 0), (-1, 0)): s += np.roll(a * ok, d, (0, 1)); c += np.roll(ok, d, (0, 1))
        new = ~ok & (c > 0); a[new] = s[new] / c[new]; ok |= new
    return a


def height_of(nor):
    """The relief a normal map stands for, in texels (Poisson's equation)."""
    n = nor * 2 - 1; g = n[..., :2] / np.maximum(n[..., 2:], .25)
    gx, gy = np.clip(-g[..., 0], -2, 2), np.clip(-g[..., 1], -2, 2)
    d = gx - np.roll(gx, 1, 1) + gy - np.roll(gy, 1, 0)
    y = np.fft.fftfreq(d.shape[0])[:, None]; x = np.fft.rfftfreq(d.shape[1])[None]
    k = 2 * np.cos(2 * np.pi * x) + 2 * np.cos(2 * np.pi * y) - 4; k[0, 0] = 1
    f = np.fft.rfft2(d) / k; f[0, 0] = 0
    return np.fft.irfft2(f, d.shape)

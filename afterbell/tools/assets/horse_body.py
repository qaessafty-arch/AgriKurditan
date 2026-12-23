"""The horse's shape, as one distance field on a grid (metres; nose towards
-Y, Z up, x mirrored): the head and neck of Poly Haven's "Horse Head" (CC0)
on a body, legs and hooves modelled here from a riding horse's proportions
(1.5 m at the withers). Used by build_horse.py."""
import numpy as np
from scipy.spatial import cKDTree

SCALE, SHIFT = 2.6, np.array([0, -.52, .93])        # the scan's metres to ours
NOD, PIVOT = np.radians(-17), np.array([0, -.42, 1.36])      # the neck is carried lower than the statue's
STEP = .006
LO, HI = np.array([0, -1.40, -.012]), np.array([.342, .92, 2.02])
# joints (x is the left side's)
J = dict(elbow=(.150, -.47, .90), knee=(.150, -.50, .505), ffet=(.150, -.50, .205), fcor=(.150, -.55, .095),
         ftoe=(.150, -.60, 0), shoulder=(.150, -.65, 1.13), withers=(.06, -.36, 1.44),
         hip=(.13, .54, 1.22), stifle=(.185, .42, .96), hock=(.155, .755, .60), hfet=(.155, .72, .215),
         hcor=(.155, .665, .095), htoe=(.155, .61, 0))
J = {k: np.array(v, float) for k, v in J.items()}
sm = lambda a, b, x: (lambda t: t * t * (3 - 2 * t))(np.clip((x - a) / (b - a), 0, 1))


def smin(a, b, k):
    h = np.clip(.5 + .5 * (b - a) / k, 0, 1)
    return b + (a - b) * h - k * h * (1 - h)


def cone(p, a, b, ra, rb, flat=1.0):
    """A limb from a to b; `flat` narrows it across (x)."""
    q = p.copy(); q[..., 0] = a[0] + (q[..., 0] - a[0]) / 1.0
    ab = b - a
    t = np.clip(((q - a) @ ab) / (ab @ ab), 0, 1)
    d = q - (a + t[..., None] * ab)
    d[..., 0] /= flat
    return (np.sqrt((d ** 2).sum(-1)) - (ra + (rb - ra) * t)) * min(1.0, .5 + flat / 2)


def egg(p, c, r, yaw=0.0, pitch=0.0):
    """An ellipsoid at c, turned about x by `pitch` and about z by `yaw` (degrees)."""
    a, b = np.radians(pitch), np.radians(yaw)
    q = p - np.array(c, float)
    q = q @ np.array([[np.cos(b), -np.sin(b), 0], [np.sin(b), np.cos(b), 0], [0, 0, 1]])
    q = q @ np.array([[1, 0, 0], [0, np.cos(a), -np.sin(a)], [0, np.sin(a), np.cos(a)]])
    r = np.array(r, float); k = np.sqrt(((q / r) ** 2).sum(-1))
    g = np.sqrt(((q / r ** 2) ** 2).sum(-1)) + 1e-9
    return k * (k - 1) / g


# y, back, belly, half width, how square the section is, height of the widest place (0..1)
TRUNK = np.array([
    [-.80, 1.17, 1.02, .05, 2.0, .5], [-.74, 1.25, .955, .115, 2.0, .45], [-.62, 1.36, .885, .165, 2.0, .42],
    [-.48, 1.455, .83, .190, 2.0, .42], [-.36, 1.500, .80, .212, 2.0, .42], [-.22, 1.468, .785, .245, 2.05, .44],
    [-.06, 1.432, .778, .275, 2.15, .47], [.10, 1.422, .785, .288, 2.2, .49], [.26, 1.432, .835, .283, 2.2, .50],
    [.40, 1.458, .905, .262, 2.15, .52], [.52, 1.472, .965, .250, 2.1, .54], [.64, 1.455, .99, .225, 2.05, .55],
    [.75, 1.405, 1.04, .180, 2.0, .55], [.83, 1.335, 1.10, .115, 2.0, .55], [.885, 1.27, 1.15, .03, 2.0, .55]])


def trunk(p):
    y = p[..., 1]
    from scipy.interpolate import PchipInterpolator
    t, b, w, e, m = (PchipInterpolator(TRUNK[:, 0], TRUNK[:, i])(np.clip(y, TRUNK[0, 0], TRUNK[-1, 0])) for i in range(1, 6))
    c = b + (t - b) * m
    z = p[..., 2]
    r = np.where(z > c, t - c, c - b)
    u, v = np.abs(p[..., 0]) / w, np.abs(z - c) / r
    # over the withers and the croup the back is a ridge, not a barrel
    ridge = 1 + .28 * sm(-.05, -.34, y) * sm(.45, 1, v) * (z > c) + .10 * sm(.3, .5, y) * sm(.5, 1, v) * (z > c)
    k = ((u * ridge) ** e + v ** e) ** (1 / e)
    d = (k - 1) * np.minimum(w, r)
    out = np.maximum(TRUNK[0, 0] - y, y - TRUNK[-1, 0])
    return np.where(out > 0, np.maximum(d, 0) + out, d)


def limb(p, pts, k=.006):
    """One smooth limb through the points [place, radius, how narrow across]."""
    from scipy.interpolate import PchipInterpolator
    c = np.array([a[0] for a in pts], float); w = np.array([[a[1], a[2]] for a in pts], float)
    t = np.r_[0, np.cumsum(np.linalg.norm(np.diff(c, axis=0), axis=1))]
    u = np.linspace(0, t[-1], max(8, int(t[-1] / .03)))
    c, w = PchipInterpolator(t, c)(u), PchipInterpolator(t, w)(u)
    lo, hi = c.min(0) - .16, c.max(0) + .16
    at = ((p > lo) & (p < hi)).all(-1)
    q = p[at]; d = np.full(len(q), 9.)
    for a, b, (ra, fa), (rb, fb) in zip(c[:-1], c[1:], w[:-1], w[1:]):
        d = np.minimum(d, cone(q, a, b, ra, rb, (fa + fb) / 2))
    out = np.maximum(lo - p, p - hi).max(-1) + .10
    out = np.maximum(out, .04); out[at] = d
    return out


def hoof(p, cor, toe):
    """A slanted, flat-soled hoof under the coronet."""
    z = p[..., 2]
    t = np.clip(z / cor[2], -.2, 1.15)
    cy = toe[1] + .030 + (cor[1] - toe[1] - .024) * t       # the axis leans back as it rises
    r = .062 - .017 * t
    q = np.sqrt(((p[..., 0] - toe[0]) / .93) ** 2 + ((p[..., 1] - cy) / 1.10) ** 2)
    return np.maximum(np.maximum(q - r, -z), z - cor[2]) * .95


# the barrel, shortened between the elbow and the flank
SHORT = .09


def body(p):
    p = p.copy(); p[..., 1] += SHORT * sm(-.28, .30, p[..., 1])
    g = lambda x, *a: smin(x[0], a[0], a[1])
    d = trunk(p)
    add = lambda d, e, k: smin(d, e, k)
    # forequarter: shoulder blade, its muscles, upper arm, breast
    d = add(d, egg(p, (.128, -.50, 1.27), (.066, .110, .25), 8, -28), .032)
    d = add(d, egg(p, (.158, -.485, 1.07), (.074, .122, .165), 6, 28), .030)      # triceps
    d = add(d, egg(p, (.138, -.645, 1.105), (.072, .080, .110), 0, -10), .034)      # point of the shoulder
    d = add(d, egg(p, (.074, -.680, 1.03), (.080, .074, .125), 0, 8), .035)        # breast
    # hindquarter
    d = add(d, egg(p, (.115, .50, 1.315), (.130, .220, .135), 0, 8), .06)          # croup
    d = add(d, egg(p, (.162, .54, 1.12), (.090, .175, .200), -4, -10), .040)        # thigh
    d = add(d, egg(p, (.122, .715, 1.17), (.088, .100, .190), 0, 4), .055)          # hamstring
    d = add(d, limb(p, [((.130, .725, 1.16), .098, .85), ((.150, .675, .98), .080, .80), ((.158, .640, .83), .052, .8), ((.156, .655, .72), .034, .9)]), .05)
    d = add(d, egg(p, (.180, .435, .985), (.066, .085, .115), 0, -18), .05)        # stifle
    d = -smin(-d, egg(p, (.315, .335, 1.245), (.060, .085, .120), 0, 20), .05)     # the hollow of the flank
    # fore leg
    e, kn, f, c = J['elbow'], J['knee'], J['ffet'], J['fcor']
    up = lambda a, b, t, o=(0, 0, 0): a + (b - a) * t + np.array(o, float)
    leg = limb(p, [(up(e, kn, -.28, (0, -.012, 0)), .098, .80), (up(e, kn, .12, (.004, -.008, 0)), .088, .84), (up(e, kn, .45, (0, -.002, 0)), .062, .88),
                   (up(e, kn, .80), .043, .92), (up(kn, f, -.06, (0, -.006, 0)), .046, .95), (up(kn, f, .06, (0, -.003, 0)), .044, .92),
                   (up(kn, f, .20), .032, .86), (up(kn, f, .72), .030, .86), (f + [0, .003, 0], .040, .92), (up(f, c, .55), .032, .95), (c, .043, 1.0)], .018)
    leg = add(leg, egg(p, up(e, kn, .10, (.012, -.045, 0)), (.050, .055, .120), 0, -4), .03)
    leg = add(leg, egg(p, kn + [0, .036, -.022], (.018, .018, .034)), .014)         # the bone behind the knee
    leg = add(leg, limb(p, [(up(kn, f, .12, (0, .030, 0)), .013, 1), (up(kn, f, .85, (0, .028, 0)), .014, 1)]), .012)   # tendons
    leg = add(leg, egg(p, f + [0, .034, -.012], (.022, .020, .026)), .015)          # ergot and fetlock hair
    d = add(d, leg, .045)
    # hind leg
    s, h, f2, c2 = J['stifle'], J['hock'], J['hfet'], J['hcor']
    leg = limb(p, [(up(s, h, -.05, (-.01, .02, 0)), .105, .78), (up(s, h, .25, (-.008, .012, 0)), .094, .74), (up(s, h, .55), .064, .76),
                   (up(s, h, .84, (0, -.006, 0)), .043, .84), (h + [0, -.014, .01], .046, .84), (up(h, f2, .13, (0, -.006, 0)), .042, .82),
                   (up(h, f2, .30), .034, .82), (up(h, f2, .78), .032, .86), (f2 + [0, .003, 0], .042, .92), (up(f2, c2, .55), .034, .95), (c2, .044, 1.0)], .018)
    leg = add(leg, limb(p, [(up(s, h, .62, (0, .038, .012)), .016, 1), (h + [0, .036, .033], .023, .9), (h + [0, .030, -.02], .018, .9)]), .016)   # point of the hock
    leg = add(leg, limb(p, [(up(h, f2, .12, (0, .030, 0)), .014, 1), (up(h, f2, .85, (0, .030, 0)), .014, 1)]), .012)
    leg = add(leg, egg(p, f2 + [0, .036, -.012], (.022, .020, .026)), .015)
    d = add(d, leg, .05)
    # tail root
    d = add(d, limb(p, [((0, .80, 1.345), .042, 1), ((0, .870, 1.315), .034, 1), ((0, .905, 1.24), .026, 1), ((0, .915, 1.12), .014, 1)]), .018)
    # the neck's root, which the scan's neck grows out of
    d = add(d, limb(p, [((0, -.34, 1.30), .200, .62), ((0, -.47, 1.43), .195, .56), ((0, -.62, 1.555), .172, .50), ((0, -.78, 1.67), .135, .50)]), .06)
    d = add(d, limb(p, [((0, -.58, 1.12), .175, .80), ((0, -.635, 1.28), .155, .70), ((0, -.70, 1.46), .125, .62)]), .06)
    for a, b in ((c, J['ftoe']), (c2, J['htoe'])):
        d = add(d, hoof(p, a, b), .006)
    return d


# where the neck's top line runs in the scan (y, z), poll to withers: what is
# above it is the statue's mane, which gives way to our own
CREST = np.array([[-.118, .372], [-.085, .388], [-.055, .3825], [-.028, .3705], [.004, .350], [.030, .325], [.050, .294], [.066, .258], [.079, .222], [.10, .19], [.16, .15]])


def head(p, pts, nrm):
    """Distance to the scan, mirrored from its clean side, mane cut away."""
    q = p - PIVOT
    c, s = np.cos(NOD), np.sin(NOD)
    q = np.stack([q[..., 0], c * q[..., 1] - s * q[..., 2], s * q[..., 1] + c * q[..., 2]], -1) + PIVOT
    q = (q - SHIFT) / SCALE
    q[..., 0] = np.abs(q[..., 0])
    n, i = cKDTree(pts).query(q.reshape(-1, 3), k=4, workers=4)
    v = q.reshape(-1, 1, 3) - pts[i]
    s = (v * nrm[i]).sum(-1); w = 1 / (n + 1e-4) ** 2
    d = np.where((s * w).sum(-1) < 0, -1, 1) * n[:, 0]
    near = n[:, 0] < .004
    d = np.where(near, (s * w).sum(-1) / w.sum(-1), d).reshape(q.shape[:-1])
    a, b = CREST[:-1], CREST[1:]
    yz = q[..., 1:]
    best, sign = np.full(d.shape, 9.), np.ones(d.shape)
    for u, vv in zip(a, b):
        e = vv - u; t = np.clip(((yz - u) @ e) / (e @ e), 0, 1); r = yz - (u + t[..., None] * e)
        l = np.sqrt((r ** 2).sum(-1)); c = -(e[1] * r[..., 0] - e[0] * r[..., 1])
        sign = np.where(l < best, np.sign(c), sign); best = np.minimum(l, best)
    cut = np.where(sign > 0, best, -best)
    # only behind the ears: the forelock stays
    cut = cut + .2 * sm(-.066, -.080, yz[..., 0]) * -1
    k = .016
    return -smin(-d, -cut, k) * SCALE

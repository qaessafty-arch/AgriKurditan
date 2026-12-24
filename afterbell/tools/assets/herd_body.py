"""The shapes of Rojan's hoofed animals (red deer, goat, sheep), each as one
distance field: made here from general proportions, no scan and no outside
model. All stand 1.5 at the withers, like the horse, and have the horse's
bones, so the game moves them with the horse's own step (HorsePose) and only
scales them. Nose towards -Y, Z up, x mirrored. Used by build_herd.py."""
import numpy as np
import horse_body as hb
from horse_body import sm, smin, egg, limb

STEP = .0066
LO = np.array([0, -1.52, -.01])
V = lambda *a: np.array(a, float)

# y, back, belly, half width, squareness, height of the widest place
DEER = [[-.66, 1.14, 1.06, .03, 2, .5], [-.60, 1.25, .97, .100, 2, .45], [-.48, 1.40, .90, .145, 2, .42], [-.34, 1.485, .87, .165, 2, .42],
        [-.18, 1.475, .87, .185, 2, .44], [0, 1.445, .885, .200, 2.05, .47], [.18, 1.44, .915, .200, 2.1, .50], [.34, 1.465, .975, .185, 2.1, .52],
        [.48, 1.485, 1.02, .175, 2.05, .55], [.60, 1.46, 1.05, .155, 2, .55], [.70, 1.39, 1.10, .115, 2, .55], [.765, 1.30, 1.17, .03, 2, .55]]
GOAT = [[-.70, 1.10, 1.00, .03, 2, .5], [-.64, 1.24, .88, .120, 2, .45], [-.50, 1.40, .78, .175, 2, .42], [-.34, 1.485, .73, .205, 2, .42],
        [-.16, 1.47, .70, .240, 2.05, .44], [.04, 1.445, .68, .270, 2.1, .45], [.24, 1.45, .70, .270, 2.15, .47], [.42, 1.475, .80, .235, 2.1, .52],
        [.56, 1.47, .91, .210, 2.05, .55], [.68, 1.42, .98, .180, 2, .55], [.78, 1.33, 1.05, .125, 2, .55], [.845, 1.24, 1.13, .03, 2, .55]]
SHEEP = [[-.70, 1.12, .98, .04, 2, .5], [-.64, 1.25, .86, .155, 2, .45], [-.50, 1.40, .76, .225, 2.1, .44], [-.34, 1.48, .71, .265, 2.15, .44],
         [-.14, 1.49, .68, .300, 2.2, .46], [.08, 1.485, .665, .320, 2.25, .47], [.28, 1.49, .68, .315, 2.25, .48], [.46, 1.49, .76, .285, 2.2, .52],
         [.60, 1.46, .86, .250, 2.1, .55], [.72, 1.40, .93, .210, 2.05, .55], [.82, 1.31, 1.02, .140, 2, .55], [.88, 1.22, 1.10, .04, 2, .55]]


def joints(x, xh, fy, hy, knee, hock):
    f, h = fy, hy
    return dict(shoulder=V(x + .01, f - .14, 1.10), elbow=V(x, f + .02, .90), knee=V(x, f, knee), ffet=V(x, f, .165), fcor=V(x, f - .035, .078), ftoe=V(x, f - .065, 0),
                hip=V(xh - .01, h - .10, 1.24), stifle=V(xh + .03, h - .20, .95), hock=V(xh, h + .045, hock), hfet=V(xh, h + .025, .18), hcor=V(xh, h, .080), htoe=V(xh, h - .035, 0))


# head: [poll, how steep it hangs (radians below level), size]; neck: [place, radius, narrowness]
KINDS = {
    'doe': dict(trunk=DEER, j=joints(.098, .105, -.37, .60, .50, .62), leg=.80, poll=(-.80, 2.02), pitch=.42, size=.98,
                neck=[((0, -.36, 1.27), .175, .62), ((0, -.50, 1.45), .135, .66), ((0, -.62, 1.64), .098, .74), ((0, -.71, 1.82), .078, .82), ((0, -.76, 1.96), .070, .9)],
                ear=(.21, .056, .35), tail=[((0, .73, 1.33), .040, .8), ((0, .80, 1.24), .034, .9), ((0, .82, 1.12), .012, 1)]),
    'stag': dict(trunk=DEER, j=joints(.104, .108, -.37, .60, .50, .62), leg=.88, poll=(-.82, 2.00), pitch=.40, size=1.03, antlers=True,
                 neck=[((0, -.36, 1.27), .200, .62), ((0, -.51, 1.42), .185, .60), ((0, -.64, 1.60), .150, .66), ((0, -.73, 1.78), .112, .76), ((0, -.78, 1.94), .082, .9)],
                 ear=(.19, .054, .30), tail=[((0, .73, 1.33), .040, .8), ((0, .80, 1.24), .034, .9), ((0, .82, 1.12), .012, 1)]),
    'goat': dict(trunk=GOAT, j=joints(.128, .135, -.40, .64, .47, .60), leg=1.10, poll=(-.88, 1.88), pitch=.62, size=1.16, horns=True, beard=True, coat='long',
                 neck=[((0, -.40, 1.25), .205, .66), ((0, -.56, 1.42), .165, .66), ((0, -.70, 1.60), .125, .74), ((0, -.82, 1.80), .092, .86)],
                 ear=(.23, .050, -.55), tail=[((0, .80, 1.32), .044, .8), ((0, .90, 1.37), .040, .9), ((0, .985, 1.45), .014, 1)]),
    'sheep': dict(trunk=SHEEP, j=joints(.140, .150, -.38, .64, .43, .55), leg=1.10, poll=(-.94, 1.66), pitch=.62, size=1.20, coat='wool',
                  neck=[((0, -.42, 1.22), .240, .76), ((0, -.60, 1.36), .200, .78), ((0, -.76, 1.50), .150, .86), ((0, -.88, 1.61), .112, .95)],
                  ear=(.22, .054, -.45), tail=[((.03, .80, 1.24), .110, .9), ((.055, .87, 1.08), .125, .9), ((.045, .88, .95), .098, .9), ((.008, .86, .82), .030, 1)]),
}
L = .43          # a head's length, before its size


def to_head(p, k):
    """Places in the head's own axes: x across, u from poll to nose, v up from its middle."""
    a, s = k['pitch'], k['size']; y, z = p[..., 1] - k['poll'][0], p[..., 2] - k['poll'][1]
    return np.stack([p[..., 0], -y * np.cos(a) - z * np.sin(a), -y * np.sin(a) * 1.0 + z * np.cos(a)], -1) / s


def from_head(q, k):
    a, s = k['pitch'], k['size']; q = np.array(q, float) * s
    return np.stack([q[..., 0], k['poll'][0] - q[..., 1] * np.cos(a) - q[..., 2] * np.sin(a), k['poll'][1] - q[..., 1] * np.sin(a) + q[..., 2] * np.cos(a)], -1)


EYE = V(.066, .165, .022)


def head(p, k):
    q = to_head(p, k); wide = 1.0
    E = lambda c, r, pitch=0: egg(q, c, r, 0, pitch)
    d = E((0, .085, -.004), (.078, .115, .088))                                     # skull
    d = smin(d, limb(q, [((0, .15, -.012), .074, .92), ((0, .24, -.026), .064, .86), ((0, .31, -.036), .055, .88), ((0, .355, -.040), .050, .92)]), .03)
    d = smin(d, E((.030, .13, -.060), (.030, .095, .058), 8), .03)                      # cheeks
    d = smin(d, limb(q, [((0, .13, -.088), .034, 1), ((0, .27, -.082), .029, 1), ((0, .345, -.074), .026, 1.15)]), .028)   # jaw
    d = smin(d, E((.050, .150, .038), (.022, .042, .014), 6), .024)                     # brow
    d = smin(d, E((.013, .372, -.030), (.032, .034, .034)), .018)                       # nose
    d = -smin(-d, E((.084, .165, .018), (.018, .034, .022)), .014)                      # socket
    d = np.minimum(d, np.linalg.norm(q - (EYE - [.008, 0, 0]), axis=-1) - .0195)          # eye
    lid = np.maximum(np.linalg.norm(q - (EYE - [.008, 0, 0]), axis=-1) - .0225, -(np.abs(q[..., 2] - EYE[2] - .001 + .10 * (q[..., 1] - EYE[1])) - .0135 + 9 * (q[..., 1] - EYE[1]) ** 2))
    d = smin(d, lid, .010)
    d = -smin(-d, E((.030, .398, -.022), (.0075, .013, .009), 20), .006)                 # nostril
    d = -smin(-d, np.maximum(np.abs(q[..., 2] + .056 + .06 * (.40 - q[..., 1])) - .0028, .275 - q[..., 1]), .006)          # mouth
    if k.get('beard'):
        d = smin(d, limb(q, [((0, .30, -.085), .020, .8), ((0, .315, -.15), .020, .7), ((0, .30, -.235), .006, .7)]), .012)
    # ear: a leaf, hollow in front
    ln, w, up = k['ear']; s = k['size']; ln, w = ln / s, w / s
    b = V(.046, .040, .050 if up > 0 else .034); a = np.array([np.cos(up) * .93, -.30, np.sin(up)]); a /= np.linalg.norm(a)
    front = np.array([.25, 1, .15 if up > 0 else -.55]); front -= a * (front @ a); front /= np.linalg.norm(front); side = np.cross(a, front)
    r = q - b; t = (r @ a) / ln; u, v = r @ side, r @ front
    prof = w * np.clip(np.sin(np.pi * np.clip(t, 0, 1) ** .62), .02, 1) ** .8
    cup = v + .45 * u ** 2 / w - .018                                                    # curled
    ear = np.maximum(np.maximum(np.abs(u) - prof, np.abs(cup) - .0095), np.maximum(-t, t - 1) * ln) * .8
    ear = smin(ear, limb(q, [(b, .026, 1), (b + a * ln * .16, .017, 1)]), .012)
    d = smin(d, ear, .022)
    return d * s


def cloven(p, cor, toe):
    """Two toes, flat below, and the two small ones behind."""
    z = p[..., 2]; t = np.clip(z / cor[2], -.2, 1.2); cy = toe[1] + .022 + (cor[1] - toe[1] - .018) * t
    dx = np.abs(p[..., 0] - toe[0]) - .0195
    q = np.sqrt((dx / .62) ** 2 + ((p[..., 1] - cy) / 1.55) ** 2)
    d = np.maximum(np.maximum(q - (.0305 - .006 * t), -z), z - cor[2]) * .75
    return smin(d, np.sqrt((((p - [toe[0], cor[1] + .040, cor[2] + .022]) * [.0, 1, 1]) ** 2).sum(-1) + (np.abs(p[..., 0] - toe[0]) - .016) ** 2) - .0115, .008)


def body(p, k):
    j, g = k['j'], k['leg']; add = smin
    hb.TRUNK = np.array(k['trunk'], float)
    d = hb.trunk(p); fy, hy = j['knee'][1], j['hcor'][1]; xf, xh = j['knee'][0], j['hcor'][0]; w = xf / .105
    d = add(d, egg(p, (.098 * w, fy - .03, 1.26), (.055 * w, .095, .215), 6, -24), .035)      # shoulder blade
    d = add(d, egg(p, (.108 * w, fy + .00, 1.05), (.058 * w, .100, .145), 4, 24), .035)
    d = add(d, egg(p, (.090 * w, fy - .12, 1.12), (.055 * w, .066, .100), 0, -10), .050)
    d = add(d, egg(p, (.100 * w, hy - .10, 1.27), (.085 * w, .180, .135), 0, 6), .055)        # rump
    d = add(d, egg(p, (.118 * w, hy - .09, 1.08), (.062 * w, .145, .190), -3, -12), .045)      # thigh
    d = add(d, limb(p, [((.096 * w, hy + .00, 1.22), .088, .8), ((.106 * w, hy + .005, 1.04), .078, .74), ((.110 * w, hy + .010, .90), .055, .72), ((xh, hy + .032, .78), .034, .8), ((xh, hy + .040, .69), .024, .85)]), .060)
    d = add(d, limb(p, k['neck']), .085)
    d = add(d, egg(p, (0, fy - .13, 1.12), (.066 * w, .062, .150), 0, -20), .08)               # breast
    up = lambda a, b, t, o=(0, 0, 0): a + (b - a) * t + np.array(o, float)
    e, kn, f, c = j['elbow'], j['knee'], j['ffet'], j['fcor']
    leg = limb(p, [(up(e, kn, -.28), .082 * g, .74), (up(e, kn, .10), .080 * g, .74), (up(e, kn, .42), .052 * g, .82), (up(e, kn, .82), .0300 * g, .94), (kn + [0, -.004, 0], .0335 * g, .96),
                   (up(kn, f, .14), .0270 * g, .9), (up(kn, f, .35), .0215 * g, .9), (up(kn, f, .80), .0205 * g, .9), (f, .0275 * g, .98), (up(f, c, .55), .0225 * g, 1), (c, .029 * g, 1.1)], .018)
    leg = add(leg, limb(p, [(up(kn, f, .10, (0, .019 * g, 0)), .0095 * g, 1), (up(kn, f, .9, (0, .017 * g, 0)), .010 * g, 1)]), .009)
    d = add(d, leg, .045)
    s, h, f2, c2 = j['stifle'], j['hock'], j['hfet'], j['hcor']
    leg = limb(p, [(up(s, h, -.10, (-.01, .02, 0)), .100 * g, .70), (up(s, h, .22, (-.004, .012, 0)), .086 * g, .70), (up(s, h, .55), .056 * g, .76), (up(s, h, .85), .0290 * g, .88), (h + [0, -.008, 0], .0330 * g, .86),
                   (up(h, f2, .15), .0285 * g, .84), (up(h, f2, .38), .0230 * g, .86), (up(h, f2, .82), .0215 * g, .9), (f2, .0285 * g, .98), (up(f2, c2, .55), .0230 * g, 1), (c2, .029 * g, 1.1)], .018)
    leg = add(leg, limb(p, [(up(s, h, .55, (0, .030, .012)), .0200 * g, .8), (h + [0, .026, .036], .0170 * g, .9), (h + [0, .020, -.03], .0135 * g, .9)]), .022)     # point of the hock
    leg = add(leg, limb(p, [(up(h, f2, .12, (0, .020 * g, 0)), .010 * g, 1), (up(h, f2, .9, (0, .018 * g, 0)), .0105 * g, 1)]), .009)
    d = add(d, leg, .05)
    for a, b in ((c, j['ftoe']), (c2, j['htoe'])): d = add(d, cloven(p, a, b), .006)
    x, y, z = p[..., 0], p[..., 1], p[..., 2]
    if k.get('coat') == 'wool':
        # a fleece: locks a finger thick, none on face, ears and shins
        on = sm(.60, .76, z) * sm(-1.00, -.86, y)
        q = p * [1, 1, .8]; lock = np.abs(N(q, 17, 31)) + .5 * np.abs(N(q, 36, 32))
        d = d - on * (.034 - .030 * lock)
    elif k.get('coat') == 'long':
        # long hair parted along the back, hanging below the belly in points
        on = sm(1.50, 1.30, z) * sm(-.72, -.50, y) * sm(.90, .74, y) * sm(.52, .66, z)
        edge = .60 + .05 * N(np.stack([x * 0, y, x * 0], -1), 20, 33) + .02 * N(np.stack([x, y, x * 0], -1), 60, 34)
        skirt = np.maximum(np.maximum(np.abs(x - (.235 - .055 * sm(.25, .55, y) - .05 * sm(-.25, -.50, y) - .10 * sm(.95, .60, z) - .06 * sm(.92, 1.16, z))) - .030, edge - z), np.maximum(z - 1.16, np.abs(y - .10) - .54))
        d = add(d, skirt, .045)
        d = d - on * (.016 + .012 * N(p * [1, 1, .13], 48, 35) + .010 * N(p * [1, 1, .10], 110, 36))
    d = add(d, limb(p, k['tail']), .03)
    if k.get('coat') == 'wool': d = d - sm(.80, .90, y) * sm(.72, .82, z) * (.012 - .022 * np.abs(N(p, 17, 31)))
    return add(d, head(p, k), .035)


_VOL = {}


def N(p, f, seed):
    from scipy.ndimage import map_coordinates
    v = _VOL.setdefault(seed, np.random.default_rng(seed).uniform(-1, 1, (48, 48, 48)).astype(np.float32))
    return map_coordinates(v, np.moveaxis(p, -1, 0) * f + seed * 3.7, order=1, mode='grid-wrap')


def tubes(k):
    """Antlers or horns: [(middles, radii)] for one side, in the animal's axes."""
    out = []
    H = lambda pts: from_head(np.array(pts, float), k)
    if k.get('antlers'):
        beam = [(.030, .055, .060), (.045, .045, .12), (.105, .000, .21), (.185, -.055, .33), (.225, -.075, .47), (.215, -.055, .61), (.180, -.01, .73)]
        out.append((H(beam), [.024, .021, .018, .0165, .015, .012, .004]))
        for a, b, c, r in (((.042, .047, .105), (.055, .13, .130), (.060, .215, .195), .014), ((.075, .025, .165), (.115, .10, .190), (.135, .175, .255), .012),
                           ((.200, -.065, .375), (.225, .02, .405), (.225, .085, .475), .012), ((.222, -.070, .555), (.265, -.05, .640), (.275, -.02, .725), .010), ((.205, -.045, .640), (.180, -.10, .70), (.150, -.13, .775), .009)):
            out.append((H([a, b, c]), [r, r * .8, .003]))
    if k.get('horns'):
        out.append((H([(.030, .060, .070), (.040, .035, .15), (.060, -.03, .235), (.095, -.125, .290), (.140, -.225, .295), (.185, -.300, .265)]), [.030, .028, .024, .019, .012, .003]))
    return out

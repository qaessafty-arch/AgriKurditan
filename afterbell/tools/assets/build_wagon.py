"""Builds Rojan's family 4x4 (assets/vehicles/wagon): a long, tall, square
station wagon with three rows of seats. Our own design: no make copied, no
badge, no name, no number.
  python3 build_wagon.py OUT      (KEEP=1 also writes a .blend beside it)
Wheels, axles, seats and the dashboard are the off-roader's (offroader_parts,
build_offroader); the body, its glass, its face and its tail are its own.
Frame: nose -Y, up Z, ground 0, left +X. Vertex colours as in build_offroader.py."""
import sys, os, math
sys.argv = sys.argv[:2]
import bpy
import numpy as np
from mathutils import Matrix
import offroader_parts, build_offroader
from offroader_parts import *

FRONT, REAR = -1.38, 1.57       # the axles
NOSE, TAIL, ROOF = -2.17, 2.60, 1.965
BAND = .75                      # the lower flank is in a second colour up to here
COLOURS['band'] = (.20, .19, .17)
DOORS = [[(-.655, .635), (.385, .635), (.385, 1.865), (-.360, 1.845), (-.655, 1.20)],
         [(.395, .635), (1.02, .635), (1.08, .82), (1.24, .97), (1.24, 1.865), (.395, 1.865)]]
WINDOWS = [[(-.525, 1.225), (.325, 1.225), (.325, 1.805), (-.300, 1.795)], [(.455, 1.225), (1.18, 1.225), (1.18, 1.805), (.455, 1.807)],
           [(1.36, 1.225), (2.40, 1.225), (2.365, 1.795), (1.36, 1.805)]]
SCREEN = ((-.600, 1.545), 64.4)
BACK = ((2.535, 1.525), -86.5)


def square(y, z):
    """Flatter flanks than the off-roader's: it leans in little above the belt and hardly narrows at the nose."""
    k = 1. - .010 * ((z - .95) / .4) ** 2 if z < BELT else 1. - .0025 - .105 * (z - BELT) ** 1.15
    return k * (1 - .030 * max(0., (-y - 1.35) / .8) ** 2) * (1 - .018 * max(0., (y - 1.7) / .9) ** 2)


offroader_parts.width = square; offroader_parts.AXLES = (FRONT, REAR)


def shell():
    body = prism([(NOSE + .03, .62), (NOSE, .78), (NOSE + .005, 1.08), (NOSE + .05, 1.150), (-1.40, 1.190), (-.76, 1.205), (-.435, 1.885), (-.33, 1.940),
        (.80, ROOF), (2.30, ROOF - .012), (2.47, 1.905), (2.525, 1.84), (2.585, 1.16), (TAIL, .62), (2.50, .52), (-2.06, .52)], -W, W, 'paint')
    v = body.data.vertices
    big = [e for e in body.data.edges if all(abs(abs(v[i].co.x) - W) < 1e-4 and v[i].co.z > .99 for i in e.vertices) and abs(v[e.vertices[0]].co.x - v[e.vertices[1]].co.x) < .01]
    round_edges(body, big, .045, 5); slice_for_warp(body); warp(body)
    room = prism([(-.70, .60), (-.70, 1.165), (-.405, 1.86), (-.31, 1.905), (.80, 1.928), (2.29, 1.916), (2.43, 1.87), (2.475, 1.80), (2.535, 1.15), (2.54, .60)], -W + .045, W - .045, 'plastic')
    slice_for_warp(room); warp(room); cut(body, room)
    for y in (FRONT, REAR):
        for s in (1, -1): cut(body, drum((s * .75, y, .43), .505, .60, 'plastic', 40)); cut(body, box((s * .75, y, .30), (.60, 1.01, .30), 'plastic', 0))
    for o in WINDOWS: cut(body, prism(rounded(o, .035), -1.4, 1.4, 'plastic'))
    cut(body, slab(*SCREEN, 1.50, .62, .30, .05)); cut(body, slab(*BACK, 1.36, .48, .30, .05))
    # shut lines: doors, bonnet, tailgate in two halves, fuel flap
    for o in DOORS:
        for s in (1, -1): cut(body, ring(rounded(o, .045), .0045, s * .66, s * 1.3))
    for x in (.76, -.76): cut(body, box((x, -1.46, 1.23), (.006, 1.42, .19), 'plastic', 0))
    cut(body, box((0, -.79, 1.23), (1.52, .006, .16), 'plastic', 0))
    for s in (1, -1): cut(body, box((s * .765, TAIL, 1.24), (.009, .28, 1.20), 'plastic', 0))
    for z in (.64, 1.09, 1.845): cut(body, box((0, TAIL, z), (1.53, .30, .009), 'plastic', 0))
    cut(body, ring(rounded([(2.13, .93), (2.31, .93), (2.31, 1.09), (2.13, 1.09)], .03), .004, -.66, -1.3))
    # two pressed lines along the flank, and the grille's opening
    for s in (1, -1):
        for z in (1.125, BAND): cut(body, box((s * (W + .006), .2, z), (.018, 6, .014), 'plastic', 0))
    cut(body, box((0, NOSE, .955), (1.66, .10, .235), 'plastic', 0))
    me = body.data; me.materials.append(mat('band')); n = len(me.materials) - 1; names = [m.name if m else '' for m in me.materials]
    for f in me.polygons:
        if names[f.material_index] == 'paint' and f.center.z < BAND + .002: f.material_index = n
    return body


def face():
    """A level grille of three broad bars between square lamps set in the same opening."""
    y = NOSE; p = [box((0, y + .050, .955), (1.64, .02, .23), 'black', .004)]
    for z in (.880, .955, 1.030): p.append(box((0, y + .012, z), (.98, .045, .038), 'steel', .012))
    for x in (-.50, .50): p.append(box((x, y + .014, .955), (.028, .05, .225), 'paint', .008))
    for s in (1, -1):
        p.append(box((s * .635, y + .024, .955), (.225, .04, .200), 'chrome', .022)); p.append(box((s * .635, y + .004, .955), (.195, .022, .172), 'headlamp', .020))
        p.append(box((s * .635, y - .008, .955), (.195, .006, .010), 'plastic', .002))
        p.append(box((s * .787, y + .022, .955), (.052, .05, .200), 'amber', .012))
        # a lamp on the wing's shoulder, tow hooks
        p.append(box((s * .815, -1.98, 1.170), (.045, .12, .026), 'amber', .010))
        p.append(tube([(s * .46, y - .10, .50), (s * .46, y - .18, .50), (s * .46, y - .20, .54), (s * .46, y - .17, .58), (s * .46, y - .10, .58)], .012, 'tow', 8))
    # bumper: one deep level beam with lamps let in, its ends turned back
    p.append(prism([(y - .15, .53), (y - .17, .57), (y - .17, .73), (y - .14, .765), (y + .05, .765), (y + .05, .53)], -.74, .74, 'steel', .014))
    for s in (1, -1):
        p.append(corner(s, y - .17, y + .02, .53, .765, 1))
        p.append(box((s * .60, y - .172, .65), (.17, .02, .085), 'black', .012)); p.append(box((s * .60, y - .180, .65), (.145, .014, .062), 'spot', .010))
    p.append(box((0, y - .172, .650), (.52, .012, .11), 'plastic', .006)); p.append(box((0, y - .02, .50), (1.30, .22, .03), 'steel', .008))
    # bonnet: two long low ribs, hinges, wipers, aerial
    for s in (1, -1):
        p.append(prism([(-2.02, 1.150), (-1.96, 1.172), (-1.0, 1.214), (-.90, 1.205), (-.90, 1.18)], s * .30, s * .52, 'paint', .012)); p.append(box((s * .62, -.83, 1.208), (.08, .06, .014), 'plastic', .004))
    for x in (.36, -.30): p.append(tube([(x, -.785, 1.218), (x - .05, -.755, 1.245), (x - .30, -.690, 1.375)], .008, 'black', 6)); p.append(tube([(x - .54, -.722, 1.306), (x - .08, -.658, 1.436)], .007, 'rubber', 6))
    p.append(tube([(-.85, -.93, 1.17), (-.86, -.87, 1.92)], .0035, 'black', 6))
    return p


def corner(s, y0, y1, z0, z1, way):
    """A bumper's end, turned back round the wing. way: 1 at the nose, -1 at the tail."""
    bm = bmesh.new(); L = []
    for x, d in ((.74, 0.), (.90, .035), (.955, .16)):
        a, b = y0 + way * d, y1 + way * (d + .10 if d else 0.); L.append([bm.verts.new((s * x, *q)) for q in ((a, z0 + .04), (a, z1 - .035), (a + way * .03, z1), (b, z1), (b, z0), (a + way * .02, z0))])
    for a, b in zip(L, L[1:]):
        for i in range(6): bm.faces.new((a[i], a[(i + 1) % 6], b[(i + 1) % 6], b[i]))
    bm.faces.new(L[0]); bm.faces.new(L[-1]); return obj(bm, 'steel', .010)


def flanks():
    p = []
    for s in (1, -1):
        for y in (FRONT, REAR): p.append(arch(y, s))
        # sill and a flat running board, mud flaps
        p.append(box((s * .885, .095, .53), (.09, 1.80, .10), 'plastic', .012)); p.append(prism([(-.80, .425), (-.77, .455), (.96, .455), (.99, .425), (.96, .405), (-.77, .405)], s * .86, s * 1.03, 'plastic', .008))
        for x in (.90, .945, .99): p.append(box((s * x, .095, .458), (.018, 1.66, .008), 'rubber', .002))
        p.append(box((s * .79, REAR + .585, .40), (.26, .012, .26), 'rubber', .003)); p.append(box((s * .79, FRONT + .58, .38), (.24, .012, .20), 'rubber', .003))
        # mirror, handles, hinges
        p.append(tube([(s * .90, -.58, 1.24), (s * 1.0, -.60, 1.26)], .018, 'plastic', 8)); p.append(box((s * 1.080, -.60, 1.31), (.215, .085, .200), 'paint', .026)); p.append(box((s * 1.080, -.554, 1.31), (.178, .006, .160), 'chrome', .003))
        for y in (.24, 1.12): p.append(box((s * (W + .020), y, 1.035), (.022, .16, .028), 'chrome', .009)); p.append(box((s * (W + .003), y, 1.032), (.012, .18, .058), 'plastic', .004))
        # a rubbing strip, broken at the doors' edges
        for y0, y1 in ((-.63, .37), (.41, 1.00)): p.append(box((s * (W + .004), (y0 + y1) / 2, .855), (.024, y1 - y0, .055), 'plastic', .009))
        # roof rails on three feet, the rain gutter
        p.append(tube([(s * .70, -.10, 1.945), (s * .70, -.02, 2.035), (s * .70, 2.10, 2.035), (s * .70, 2.20, 1.945)], .016, 'steel', 10))
        for y in (.68, 1.42): p.append(tube([(s * .70, y, 1.945), (s * .70, y, 2.035)], .014, 'steel', 8))
        p.append(tube([(s * .815, -.30, 1.880), (s * .822, .80, 1.892), (s * .815, 2.36, 1.880)], .010, 'plastic', 6))
    for y in (.30, 1.05, 1.80): p.append(box((0, y, 2.035), (1.40, .055, .022), 'steel', .008))
    return p


def tail():
    p = []; y = TAIL
    for s in (1, -1):       # tall lamps up the corners
        p.append(box((s * .825, y - .010, .985), (.115, .05, .42), 'plastic', .012))
        for z, h, m in ((1.115, .13, 'taillamp'), (.985, .10, 'amber'), (.870, .10, 'reverse')): p.append(box((s * .825, y + .016, z), (.094, .02, h), m, .009))
        p.append(corner(s, y + .13, y - .06, .53, .74, -1))
        # the wheel's two arms, exhaust side left clear
    p.append(prism([(y - .06, .53), (y - .06, .74), (y + .10, .74), (y + .13, .71), (y + .13, .57), (y + .11, .53)], -.74, .74, 'steel', .012)); p.append(box((0, y + .02, .748), (1.44, .16, .012), 'rubber', .003))
    p.append(box((-.16, y + .045, 1.06), (.16, .12, .16), 'steel', .012)); p.append(tube([(-.70, y - .01, .80), (-.70, y + .035, .84), (-.16, y + .05, .98)], .020, 'steel', 8)); p.append(tube([(-.70, y - .02, 1.20), (-.70, y + .025, 1.17), (-.16, y + .05, 1.11)], .020, 'steel', 8))
    p.append(box((.46, y + .006, .80), (.30, .012, .10), 'plastic', .004)); p.append(box((.46, y + .012, 1.035), (.18, .03, .034), 'plastic', .010))
    # a ladder up the left of the tailgate, a lip over the glass with its lamp, a wiper
    for x in (.44, .68): p.append(tube([(x, y - .02, 1.13), (x, y + .055, 1.17), (x, y - .01, 1.86), (x, 2.42, 2.02), (x, 2.24, 2.02), (x, 2.20, 1.95)], .013, 'steel', 8))
    for z in (1.24, 1.42, 1.60, 1.78): p.append(tube([(.44, y + .055 - (z - 1.17) * .094, z), (.68, y + .055 - (z - 1.17) * .094, z)], .011, 'steel', 8))
    p.append(prism([(2.38, 1.932), (2.40, 1.955), (2.60, 1.925), (2.60, 1.905), (2.47, 1.890)], -.68, .40, 'paint', .008)); p.append(box((-.14, 2.602, 1.915), (.24, .012, .018), 'taillamp', .004))
    p.append(tube([(-.30, 2.580, 1.265), (-.05, 2.572, 1.33), (.26, 2.568, 1.345)], .007, 'rubber', 6))
    return p


def within():
    """The off-roader's fittings forward of the back seat; a third row, floor, lining and cards of its own length."""
    p = []
    for o in build_offroader.inside():
        b = np.array([v.co[:] for v in o.data.vertices]); lo, hi = b.min(0), b.max(0)
        if hi[1] > 1.45 or (lo[2] > .6 and abs(lo[0]) > .75 and lo[1] > .40): bpy.data.objects.remove(o)
        else: p.append(o)
    p.append(box((0, .90, .615), (1.62, 3.20, .03), 'carpet', .0)); p.append(box((0, 1.03, 1.912), (1.40, 2.45, .012), 'cloth', .0))
    p += bench(1.86)
    for x in (.30, -.30): p.append(prism(rounded([(2.185, 1.33), (2.26, 1.33), (2.28, 1.48), (2.21, 1.49)], .02), x - .12, x + .12, 'cloth', .02)); p.append(prism(rounded([(1.345, 1.33), (1.42, 1.33), (1.44, 1.49), (1.37, 1.50)], .02), x - .12, x + .12, 'cloth', .02))
    for s in (1, -1):
        p.append(box((s * .842, .80, .90), (.03, .72, .44), 'plastic', .015)); p.append(box((s * .815, .72, .98), (.05, .42, .045), 'plastic', .014)); p.append(box((s * .826, .80, 1.08), (.012, .60, .12), 'cloth', .006))
        p.append(box((s * .755, 1.90, .80), (.18, 1.18, .36), 'plastic', .03)); p.append(tube([(s * .70, .10, 1.885), (s * .70, .13, 1.855), (s * .70, .31, 1.855), (s * .70, .34, 1.885)], .009, 'plastic', 6))
    p.append(box((-.02, 2.36, .72), (.80, .22, .17), 'canvas', .03))
    return p


def glass():
    p = [pane(o, s) for o in WINDOWS for s in (1, -1)]
    return p + [slab(*SCREEN, 1.52, .66, .006, .05, 'glass'), slab(*BACK, 1.38, .50, .006, .05, 'glass')]


def spare(o):
    """On the tailgate, right of its middle so the ladder stands clear."""
    o.data.transform(Matrix.Translation((-.16, TAIL + .225, 1.075)) @ Matrix.Rotation(math.radians(90), 4, 'Z')); return o


def main(out):
    bpy.ops.wm.read_factory_settings(use_empty=True)
    body, door = split_door(shell())
    build_offroader.TAIL = .42
    solid = [body] + face() + flanks() + tail() + build_offroader.under() + within()
    on = [o for o in solid[1:] if on_door(o)]; solid = [o for o in solid if o not in on]
    panes = glass(); mine = [o for o in panes if on_door(o)]
    finish('Body', solid); finish('Door', [door] + on, pivot=HINGE); finish('Glass', [o for o in panes if o not in mine]); finish('DoorGlass', mine, pivot=HINGE)
    finish('Wheel', wheel()); finish('Axle', build_offroader.axle()); finish('Steer', steering()); finish('Spare', [spare(o) for o in wheel()])
    offroader_parts.CABIN_END = 2.47
    colour_all()
    if os.environ.get('KEEP'): bpy.ops.wm.save_as_mainfile(filepath=out + '/../wagon_work.blend')
    export(out + '/wagon.glb')


if __name__ == '__main__': main(sys.argv[1])

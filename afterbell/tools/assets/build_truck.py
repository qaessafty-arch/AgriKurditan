"""Builds Rojan's cargo truck (assets/vehicles/truck): our own design, no
make copied, no badge. A bonneted two-axle truck with a cab for two and a bed
of planks with benches and hoops.
  python3 build_truck.py OUT      (KEEP=1 also writes a .blend beside it)
The cabin's fittings and the wheel are the pickup's (offroader_parts), so the
upper part is built in the pickup's frame and raised by LIFT at the end.
Frame: nose -Y, up Z, left +X. Vertex colours as in build_offroader.py."""
import sys, os, math
sys.argv = [sys.argv[0], sys.argv[1], 'pickup']
import bpy
import numpy as np
from mathutils import Matrix
import offroader_parts, build_offroader
from offroader_parts import *

LIFT, BIG = .42, 1.2            # the cab's height over the pickup's; the wheels' size over the pickup's
FRONT, REAR = -1.55, 1.95       # the axles
HUB = RADIUS * BIG - LIFT       # their middle in the cab's frame
BED0, BED1, SIDE, FLOOR = .68, 3.20, 1.05, .73
COLOURS['wood'] = (.30, .225, .15)
DOOR = [(-.655, .635), (.385, .635), (.385, 1.80), (-.345, 1.80), (-.655, 1.20)]
WINDOW = [(-.535, 1.215), (.325, 1.215), (.325, 1.755), (-.285, 1.755)]
SCREEN = ((-.555, 1.5175), 65.7)


def cab():
    body = prism([(-.80, .52), (-.80, 1.14), (-.72, 1.185), (-.42, 1.85), (-.34, 1.895), (.40, 1.905), (.505, 1.86), (.52, 1.16), (.52, .52)], -W, W, 'paint')
    big = [e for e in body.data.edges if all(abs(abs(body.data.vertices[i].co.x) - W) < 1e-4 and body.data.vertices[i].co.z > 1.0 for i in e.vertices) and abs(body.data.vertices[e.vertices[0]].co.x - body.data.vertices[e.vertices[1]].co.x) < .01]
    round_edges(body, big, .05, 5); slice_for_warp(body); warp(body)
    room = prism([(-.70, .60), (-.70, 1.155), (-.375, 1.825), (-.31, 1.855), (.38, 1.862), (.455, 1.82), (.465, 1.15), (.465, .60)], -W + .045, W - .045, 'plastic')
    slice_for_warp(room); warp(room); cut(body, room)
    cut(body, prism(rounded(WINDOW, .045), -1.4, 1.4, 'plastic'))
    cut(body, slab(*SCREEN, 1.46, .53, .34, .06)); cut(body, slab((.49, 1.52), -84.5, 1.10, .36, .20, .06))
    for s in (1, -1): cut(body, ring(rounded(DOOR, .05), .0045, s * .66, s * 1.3)); cut(body, box((s * (W + .006), 0, 1.10), (.018, 3, .016), 'plastic', 0))
    return body


def nose():
    p = []
    b = prism([(-2.36, .60), (-2.40, .70), (-2.38, 1.06), (-2.28, 1.15), (-1.6, 1.215), (-.76, 1.235), (-.76, .60)], -.62, .62, 'paint')
    round_edges(b, [e for e in b.data.edges if all(b.data.vertices[i].co.z > 1.0 for i in e.vertices)], .07, 4)
    for s in (1, -1):
        cut(b, box((s * .62, -1.50, 1.045), (.014, 1.52, .010), 'plastic', 0))
        for y in np.linspace(-1.95, -1.25, 8): cut(b, box((s * .62, y, .93), (.05, .045, .15), 'black', 0))
    cut(b, box((0, -2.40, .86), (.92, .14, .30), 'black', 0)); p.append(b)
    for x in np.linspace(-.42, .42, 13): p.append(box((x, -2.355, .86), (.020, .06, .30), 'steel', .006))
    p.append(box((0, -2.352, .86), (.92, .02, .03), 'steel', .006))
    p.append(prism([(-2.10, 1.17), (-2.05, 1.20), (-1.0, 1.265), (-.86, 1.245)], -.24, .24, 'paint', .014))
    for s in (1, -1):
        # wings: flat on top, over the wheel, down to the step
        w = prism([(-2.36, .36), (-2.40, .46), (-2.38, .74), (-2.26, .83), (-.98, .83), (-.76, .62), (-.70, .30), (-.80, .20)], s * .56, s * 1.03, 'paint')
        cut(w, drum((s * .85, FRONT, HUB), .605, .9, 'plastic', 48)); cut(w, box((s * .85, FRONT, HUB - .40), (.9, 1.21, .80), 'plastic', 0)); w['bevel'] = .022; w['seg'] = 3; p.append(w)
        p.append(tube([(s * 1.03, FRONT + .600 * math.cos(a), HUB + .600 * math.sin(a)) for a in np.linspace(.12, math.pi - .12, 15)], .014, 'plastic', 8))
        # lamps in the wing's face, with a guard
        p.append(lathe((s * .80, -2.385, .60), [(.0, -.045), (.098, -.012), (.104, .012), (.118, .012), (.118, .0), (.108, -.02), (.0, -.02)], 'chrome', 36, 'y'))
        p.append(lathe((s * .80, -2.385, .60), [(.0, .022), (.05, .019), (.085, .009), (.100, -.004)], 'headlamp', 28, 'y'))
        for x in (-.05, .05): p.append(tube([(s * .80 + x, -2.39, .48), (s * .80 + x, -2.435, .52), (s * .80 + x, -2.435, .68), (s * .80 + x, -2.39, .72)], .007, 'steel', 6))
        p.append(lathe((s * .90, -2.22, .855), [(0, .055), (.03, .05), (.042, .02), (.044, -.02)], 'amber', 18, 'z'))
        p.append(tube([(s * .16, -2.50, .20), (s * .16, -2.60, .20), (s * .16, -2.62, .26), (s * .16, -2.58, .31), (s * .16, -2.50, .30)], .016, 'tow', 8))
        p.append(box((s * .40, -1.0, 1.225), (.05, .09, .03), 'steel', .008))
    p.append(prism([(-2.50, .14), (-2.55, .19), (-2.55, .33), (-2.50, .38), (-2.42, .38), (-2.42, .14)], -1.02, 1.02, 'steel', .014))
    for s in (1, -1): p.append(box((s * .42, -2.34, .25), (.09, .20, .16), 'black', .01))
    return p


def round_cab():
    p = []
    for s in (1, -1):
        # step, tank, mirror, handle, hinges
        p.append(box((s * .90, -.10, .24), (.26, .86, .035), 'steel', .008)); p.append(box((s * .94, -.10, .02), (.20, .80, .03), 'steel', .008))
        for y in (-.46, .26): p.append(box((s * .88, y, .22), (.03, .05, .46), 'steel', .006))
        p.append(tube([(s * .88, -.60, 1.18), (s * 1.10, -.66, 1.20), (s * 1.12, -.66, 1.66), (s * .84, -.50, 1.70)], .012, 'steel', 8)); p.append(box((s * 1.12, -.64, 1.43), (.17, .035, .34), 'plastic', .014)); p.append(box((s * 1.12, -.620, 1.43), (.145, .006, .31), 'chrome', .002))
        p.append(box((s * (W + .022), .24, 1.035), (.022, .15, .026), 'plastic', .008)); p.append(box((s * (W + .003), .24, 1.028), (.012, .17, .055), 'plastic', .004))
        for z in (.72, 1.08): p.append(box((s * (W + .006), -.655, z), (.026, .06, .07), 'paint', .008))
        p.append(tube([(s * .905, .46, .95), (s * .935, .46, .97), (s * .925, .46, 1.32), (s * .89, .46, 1.34)], .011, 'steel', 8))
        for x in (.22,): p.append(tube([(s * x + .06, -.735, 1.21), (s * x, -.70, 1.255), (s * x - .22, -.60, 1.47)], .008, 'black', 6))
    p.append(prism([(-.52, 1.76), (-.62, 1.74), (-.62, 1.755), (-.42, 1.90), (-.36, 1.90)], -.70, .70, 'plastic', .004))
    # breather up the right of the cab, exhaust up the left behind it, spare on its rack
    p.append(tube([(-.58, -1.05, 1.0), (-.70, -1.0, 1.06), (-.86, -.90, 1.12), (-.965, -.76, 1.24), (-.945, -.56, 1.70), (-.93, -.52, 1.92)], .045, 'plastic', 14)); p.append(lathe((-.93, -.52, 1.98), [(0, .10), (.09, .09), (.11, .05), (.11, -.02), (.06, -.05)], 'plastic', 20, 'z'))
    p.append(tube([(.80, .60, .15), (.84, .60, .40), (.84, .60, 1.98), (.84, .67, 2.06)], .036, 'steel', 12)); p.append(tube([(.84, .60, .85), (.84, .60, 1.65)], .062, 'black', 16))
    return p


def bed():
    p = []; L, M = BED1 - BED0, (BED0 + BED1) / 2
    for x in np.linspace(-SIDE + .10, SIDE - .10, 9): p.append(box((x, M, FLOOR), (.222, L, .04), 'wood', .006))
    for y in np.linspace(BED0 + .10, BED1 - .08, 7): p.append(box((0, y, FLOOR - .065), (2 * SIDE - .04, .07, .09), 'black', .008))
    for s in (1, -1):
        p.append(box((s * SIDE, M, FLOOR - .02), (.05, L + .02, .13), 'paint', .012))
        for z in (.86, 1.06, 1.26, 1.46): p.append(box((s * (SIDE - .01), M, z), (.032, L - .02, .165), 'wood', .008))
        for y in np.linspace(BED0 + .06, BED1 - .06, 5): p.append(box((s * (SIDE + .024), y, 1.11), (.036, .075, .90), 'paint', .008)); p.append(box((s * (SIDE + .03), y, .70), (.05, .10, .06), 'steel', .008))
        # a bench along the side on folding legs
        for x in (.72, .86, 1.0): p.append(box((s * (x - .03), M + .02, 1.15), (.125, L - .20, .034), 'wood', .007))
        for y in (BED0 + .32, M, BED1 - .32): p.append(tube([(s * .72, y, FLOOR), (s * .72, y, 1.12), (s * 1.0, y, 1.12)], .016, 'steel', 8))
        # lamps on the tail, flap, lashing hooks
        p.append(box((s * .86, BED1 + .035, .57), (.30, .05, .13), 'plastic', .012))
        for x, m in ((.96, 'taillamp'), (.86, 'amber'), (.77, 'reverse')): p.append(box((s * x, BED1 + .064, .57), (.082, .018, .088), m, .008))
        p.append(box((s * .85, REAR + .64, .22), (.34, .014, .46), 'rubber', .003)); p.append(box((s * .85, REAR - .62, .30), (.34, .014, .40), 'rubber', .003))
        for y in np.linspace(BED0 + .35, BED1 - .35, 4): p.append(tube([(s * (SIDE + .03), y - .04, .62), (s * (SIDE + .06), y - .04, .58), (s * (SIDE + .06), y + .04, .58), (s * (SIDE + .03), y + .04, .62)], .007, 'steel', 6))
        p.append(box((s * .80, 1.03, .28), (.40, .42, .30), 'can' if s > 0 else 'plastic', .03))
        p.append(tube([(s * .60, BED1 - .02, 1.50), (s * .74, BED1 + .055, 1.50)], .010, 'steel', 6))
    # head board and tailgate
    for z in (.86, 1.06, 1.26, 1.46): p.append(box((0, BED0 + .01, z), (2 * SIDE - .06, .032, .165), 'wood', .008)); p.append(box((0, BED1 - .01, z), (2 * SIDE - .06, .032, .165), 'wood', .008))
    for x in (-.84, 0, .84): p.append(box((x, BED1 + .022, 1.11), (.075, .034, .86), 'paint', .008)); p.append(box((x, BED0 - .024, 1.11), (.075, .034, .86), 'paint', .008))
    p.append(box((0, BED1 + .012, .70), (2 * SIDE, .05, .10), 'paint', .012))
    # hoops, the pole along them, the cover rolled at the front
    for y in (BED0 + .06, BED0 + .86, BED0 + 1.66, BED1 - .06): p.append(tube([(-SIDE + .05, y, 1.50), (-SIDE + .05, y, 2.10), (-.62, y, 2.30), (.62, y, 2.30), (SIDE - .05, y, 2.10), (SIDE - .05, y, 1.50)], .017, 'steel', 8))
    for x in (-.62, 0, .62): p.append(tube([(x, BED0 + .06, 2.30), (x, BED1 - .06, 2.30)], .012, 'steel', 6))
    p.append(tube([(-.93, BED0 + .20, 2.14), (-.60, BED0 + .20, 2.36), (.60, BED0 + .20, 2.36), (.93, BED0 + .20, 2.14)], .095, 'canvas', 16))
    for x in (-.45, 0, .45): p.append(tube([(x - .014, BED0 + .20, 2.36), (x + .014, BED0 + .20, 2.36)], .100, 'black', 16))
    # what it carries: a crate, sacks of canvas, two cans
    p.append(box((-.05, BED0 + .34, FLOOR + .23), (.72, .46, .40), 'wood', .012))
    for z in (.10, .36): p.append(box((-.05, BED0 + .34, FLOOR + z), (.735, .475, .035), 'steel', .004))
    p.append(bundle((-.02, BED0 + .74, FLOOR + .135)))
    for x in (.45, .29): p.append(jerry((x, BED0 + .74, FLOOR + .02)))
    return p


def below():
    p = [box((s * .42, .32, .20), (.10, 5.60, .17), 'black', .01) for s in (1, -1)]
    for y in (-2.2, -.9, .0, .9, 1.6, 2.4, 3.05): p.append(box((0, y, .20), (.84, .08, .12), 'black', .01))
    p.append(box((0, -.10, .56), (1.66, 1.10, .06), 'black', .0)); p.append(box((0, -1.55, .42), (.60, 1.3, .40), 'black', .04)); p.append(box((0, -.55, .16), (.40, .9, .30), 'black', .05))
    p.append(tube([(0, -.2, .12), (0, REAR, .07)], .042, 'steel', 12))
    for y in (FRONT, REAR):      # leaf springs
        for s in (1, -1):
            for k in range(4): p.append(tube([(s * .52, y - .56 + k * .10, .13 - k * .012), (s * .52, y, .055 - k * .016), (s * .52, y + .56 - k * .10, .13 - k * .012)], .011, 'steel', 6))
    p.append(tube([(.30, -1.0, .10), (.36, .1, .06), (.80, .60, .15)], .032, 'steel', 10))
    p.append(box((0, BED1 - .02, .22), (1.5, .08, .12), 'steel', .012)); p.append(box((-.30, BED1 + .03, .22), (.30, .012, .10), 'plastic', .004))
    return p


def scaled(parts, k):
    for o in parts: _apply(o); o.data.transform(Matrix.Scale(k, 4))
    return parts


def _apply(o): offroader_parts._bevel(o)


def main(out):
    bpy.ops.wm.read_factory_settings(use_empty=True)
    body, door = split_door(cab())
    solid = [body] + nose() + round_cab() + bed() + below() + build_offroader.inside()
    on = [o for o in solid[1:] if on_door(o)]; solid = [o for o in solid if o not in on]
    side = []
    build_offroader.SIDE_WINDOWS = [WINDOW]
    for s in (1, -1): side.append(pane(WINDOW, s))
    panes = side + [slab(*SCREEN, 1.48, .55, .006, .06, 'glass'), slab((.49, 1.52), -84.5, 1.12, .38, .006, .06, 'glass')]
    mine = [o for o in panes if on_door(o)]
    finish('Body', solid); finish('Door', [door] + on, pivot=HINGE); finish('Glass', [o for o in panes if o not in mine]); finish('DoorGlass', mine, pivot=HINGE)
    finish('Wheel', scaled(wheel(), BIG)); finish('Axle', scaled(build_offroader.axle(), 1.12)); finish('Steer', steering())
    finish('Spare', [spare(o) for o in scaled(wheel(), BIG)])
    offroader_parts.CABIN_END = .47; offroader_parts.AXLES = (FRONT, REAR)
    colour_all()
    for n in ('Body', 'Door', 'Glass', 'DoorGlass', 'Spare'): bpy.data.objects[n].location.z += LIFT
    if os.environ.get('KEEP'): bpy.ops.wm.save_as_mainfile(filepath=out + '/../truck_work.blend')
    export(out + '/truck.glb')


def spare(o):
    """Lies under the bed's tail, face down."""
    o.data.transform(Matrix.Translation((0, 2.62, .46)) @ Matrix.Rotation(-math.pi / 2, 4, 'Y')); return o


if __name__ == '__main__': main(sys.argv[1])

"""Builds Rojan's off-road vehicle (assets/vehicles/offroader): our own
design, no make copied, no badge.
  python3 build_offroader.py OUT [pickup]   (KEEP=1 also writes offroader_work.blend)
"pickup" makes its sister (assets/vehicles/pickup): the same front, doors and
running gear, a cab for two and an open bed.
Needs the bpy module and numpy. Frame here: nose -Y, up Z, ground 0, left +X.
The body is one closed shape cut with shut lines, windows and arches, so its
gaps and edges are real; parts are joined by material. Vertex colours carry
light in the corners (R), where dirt gathers (G) and where edges wear (B)."""
import sys, os, math
import bpy, bmesh
import numpy as np
from mathutils import Vector, Matrix
from mathutils.geometry import tessellate_polygon
import offroader_parts
from offroader_parts import *

PICK = 'pickup' in sys.argv[2:]
TAIL = .22 if PICK else 0.      # how much farther back the tail stands
CAB = .43                       # the pickup's cab ends here, inside
if PICK: SIDE_WINDOWS, DOORS = SIDE_WINDOWS[:1], DOORS[:1]


def shell():
    """The body, hollow, with its openings."""
    prof = [(-2.10, .62), (-2.13, .80), (-2.12, 1.02), (-2.06, 1.10), (-1.40, 1.15), (-.74, 1.185), (-.33, 1.80), (-.20, 1.845),
            (.80, 1.875), (1.85, 1.855), (2.02, 1.80), (2.10, 1.16), (2.11, .62), (2.02, .52), (-2.0, .52)]
    if PICK: prof = prof[:8] + [(.33, 1.862), (.455, 1.835), (.52, 1.16), (2.10 + TAIL, 1.16), (2.11 + TAIL, .62), (2.02 + TAIL, .52), (-2.0, .52)]
    body = prism(prof, -W, W, 'paint')
    big = [e for e in body.data.edges if abs(abs(body.data.vertices[e.vertices[0]].co.x) - W) < 1e-4 and abs(abs(body.data.vertices[e.vertices[1]].co.x) - W) < 1e-4
           and min(body.data.vertices[i].co.z for i in e.vertices) > .99]
    round_edges(body, big, .055, 5)
    slice_for_warp(body); warp(body)
    room = prism([(-.70, .60), (-.70, 1.155), (-.31, 1.765), (-.18, 1.81), (.80, 1.838), (1.84, 1.82), (1.985, 1.77), (2.065, 1.15), (2.07, .60)], -W + .045, W - .045, 'plastic')
    if PICK:
        bpy.data.objects.remove(room); room = prism([(-.70, .60), (-.70, 1.155), (-.31, 1.765), (-.18, 1.81), (.30, 1.829), (.405, 1.80), (CAB + .035, 1.15), (CAB + .035, .60)], -W + .045, W - .045, 'plastic')
    slice_for_warp(room); warp(room); cut(body, room)
    if PICK:
        cut(body, box((0, (.575 + 2.265) / 2, 1.30), (1.62, 2.265 - .575, .98), 'paint', 0))       # the bed
        for s in (1, -1):
            for y0, y1 in ((.66, 1.30), (1.44, 2.16)): cut(body, box((s * (W + .004), (y0 + y1) / 2, 1.01), (.014, y1 - y0, .012), 'plastic', 0))
    for y in AXLES:
        for s in (1, -1):
            c = drum((s * .75, y, .43), .505, .60, 'plastic', 40); cut(body, c)
            b = box((s * .75, y, .30), (.60, 1.01, .30), 'plastic', 0); cut(body, b)
    for o in SIDE_WINDOWS: cut(body, prism(rounded(o, .045), -1.4, 1.4, 'plastic'))
    cut(body, slab((-.535, 1.4925), 57.0, 1.44, .56, .30, .06)); cut(body, slab((2.06, 1.50), -82.5, 1.26, .44, .30, .06) if not PICK else slab((.475, 1.50), -84.5, 1.20, .40, .16, .06))
    # shut lines: thin walls through the skin
    for o in DOORS:
        for s in (1, -1): cut(body, ring(rounded(o, .05), .0045, s * .66, s * 1.3))
    for x in (.70, -.70): cut(body, box((x, -1.43, 1.2), (.006, 1.36, .19), 'plastic', 0))
    cut(body, box((0, -.768, 1.2), (1.40, .006, .16), 'plastic', 0))
    for s in (1, -1): cut(body, box((s * .80, 2.12 + TAIL, 1.2), (.005, .12, 1.21), 'plastic', 0))
    cut(body, box((0, 2.12 + TAIL, .60 if not PICK else .74), (1.6, .12, .005), 'plastic', 0))
    if not PICK: cut(body, box((0, 2.12, 1.80), (1.6, .10, .005), 'plastic', 0))
    # a pressed line along the flank and the grille's opening
    for s in (1, -1): cut(body, box((s * (W + .006), .1, 1.055), (.018, 5, .016), 'plastic', 0))
    cut(body, box((0, -2.12, .925), (1.60, .11, .21), 'plastic', 0))
    return body


def outside():
    p = []
    for y in AXLES:
        for s in (1, -1):
            p.append(arch(y, s))
    # sills and steps
    for s in (1, -1):
        p.append(box((s * .90, 0, .50), (.10, 1.66, .10), 'plastic', .012)); p.append(tube([(s * 1.0, -.78, .42), (s * 1.02, -.70, .40), (s * 1.02, .70, .40), (s * 1.0, .78, .42)], .026, 'steel'))
        for y in (-.6, 0, .6): p.append(tube([(s * .80, y, .48), (s * 1.02, y, .40)], .016, 'steel', 8))
        # mirror
        p.append(tube([(s * .90, -.60, 1.20), (s * 1.0, -.62, 1.23)], .016, 'plastic', 8)); p.append(box((s * 1.075, -.62, 1.29), (.19, .085, .235), 'plastic', .028)); p.append(box((s * 1.075, -.574, 1.29), (.155, .006, .195), 'chrome', .003))
        # handles, hinges, side lamps
        for y in (.24, .98)[:1 if PICK else 2]: p.append(box((s * (W + .022), y, 1.005), (.022, .15, .026), 'plastic', .008)); p.append(box((s * (W + .003), y, .998), (.012, .17, .055), 'plastic', .004))
        for y in (-.655, .405)[:1 if PICK else 2]:
            for z in (.72, 1.10): p.append(box((s * (W + .004), y, z), (.02, .05, .04), 'paint', .006))
        p.append(box((s * (W - .004), -1.90, 1.0), (.02, .10, .035), 'amber', .005))
        # raised pressing round the headlamp
        p.append(lathe((s * .62, -2.105, .925), [(.0, -.02), (.108, -.02), (.118, .0), (.118, .012), (.104, .012), (.098, -.012), (.0, -.045)][::-1], 'chrome', 40, 'y'))
        p.append(lathe((s * .62, -2.105, .925), [(.0, .022), (.05, .019), (.085, .009), (.100, -.004)], 'headlamp', 32, 'y'))
        p.append(box((s * .795, -2.095, .935), (.07, .05, .15), 'amber', .014))
        # rear lamps
        p.append(box((s * .855, 2.115 + TAIL, .90), (.115, .035, .34), 'plastic', .012))
        for z, m in ((1.0, 'taillamp'), (.90, 'amber'), (.80, 'reverse')): p.append(box((s * .855, 2.135 + TAIL, z), (.09, .02, .088), m, .008))
        # mud flaps, tow hooks
        p.append(box((s * .79, 1.955, .40), (.26, .012, .26), 'rubber', .003)); p.append(box((s * .79, -.80, .38), (.24, .012, .20), 'rubber', .003))
        p.append(tube([(s * .42, -2.26, .56), (s * .42, -2.34, .56), (s * .42, -2.36, .60), (s * .42, -2.33, .64), (s * .42, -2.26, .64)], .012, 'tow', 8))
        if PICK: continue
        # roof rack legs, wing's air grille
        for y in (-.02, .80, 1.62): p.append(tube([(s * .70, y, 1.84), (s * .70, y, 1.945)], .012, 'steel', 8))
        p.append(tube([(s * .70, -.16, 1.95), (s * .70, 1.76, 1.95)], .015, 'steel', 8)); p.append(tube([(s * .70, -.16, 2.03), (s * .70, 1.76, 2.03)], .013, 'steel', 8))
        for y in (-.16, .32, .80, 1.28, 1.76): p.append(tube([(s * .70, y, 1.95), (s * .70, y, 2.03)], .010, 'steel', 6))
    # grille
    p.append(box((0, -2.075, .925), (1.56, .02, .20), 'black', .004))
    for z in np.linspace(.855, .995, 6): p.append(box((0, -2.10, z), (.98, .03, .011), 'plastic', .004))
    for x in np.linspace(-.40, .40, 5): p.append(box((x, -2.095, .925), (.012, .02, .18), 'plastic', .003))
    # bumpers: folded steel in front with a winch, plain behind
    p.append(prism([(-2.30, .54), (-2.33, .60), (-2.33, .72), (-2.29, .75), (-2.12, .75), (-2.12, .54)], -.60, .60, 'steel', .010))
    for s in (1, -1): p.append(wing(s))
    p.append(box((0, -2.335, .655), (.34, .02, .075), 'black', .01)); p.append(tube([(-.15, -2.35, .655), (.15, -2.35, .655)], .018, 'chrome', 12))
    p.append(tube([(-.44, -2.28, .74), (-.44, -2.30, .95), (-.38, -2.30, 1.02), (.38, -2.30, 1.02), (.44, -2.30, .95), (.44, -2.28, .74)], .024, 'steel', 12))
    for x in (.26, -.26):
        p.append(lathe((x, -2.33, .90), [(0, -.05), (.05, -.05), (.078, -.01), (.078, .03), (.068, .03)], 'black', 24, 'y')); p.append(lathe((x, -2.33, .90), [(0, .032), (.04, .030), (.068, .024)], 'spot', 24, 'y'))
    p.append(prism([(y + TAIL, z) for y, z in ((2.12, .50), (2.12, .68), (2.26, .68), (2.27, .64), (2.27, .54), (2.25, .50))], -.93, .93, 'steel', .012))
    # number-plate holder without a number, spare wheel's carrier, tail handle
    if PICK: p += bed()
    else: p.append(box((.52, 2.13, 1.05), (.30, .012, .10), 'plastic', .004)); p.append(box((-.05, 2.15, .98), (.12, .10, .12), 'steel', .01)); p.append(box((.52, 2.135, 1.13), (.16, .03, .03), 'plastic', .01))
    # bonnet: a raised middle, vents, latches, hinges, wipers, aerial, snorkel
    p.append(prism([(-1.92, 1.10), (-1.88, 1.135), (-1.0, 1.185), (-.90, 1.175), (-.90, 1.15)], -.36, .36, 'paint', .016))
    for x in (.22, -.22):
        for y in (-1.12, -1.17, -1.22, -1.27): p.append(box((x, y, 1.178 + (y + 1.12) * .055), (.17, .018, .010), 'plastic', .003))
        p.append(box((x * 2.6, -.80, 1.186), (.07, .07, .014), 'plastic', .004))
    for x in (.32, -.30): p.append(tube([(x, -.765, 1.205), (x - .05, -.735, 1.235), (x - .30, -.655, 1.355)], .008, 'black', 6)); p.append(tube([(x - .52, -.690, 1.292), (x - .08, -.620, 1.402)], .007, 'rubber', 6))
    p.append(tube([(-.86, -1.05, 1.0), (-.975, -1.02, 1.04), (-.985, -.90, 1.12), (-.965, -.72, 1.24), (-.845, -.42, 1.78), (-.835, -.38, 1.90)], .036, 'plastic', 14)); p.append(box((-.835, -.41, 1.955), (.10, .13, .13), 'plastic', .03))
    p.append(tube([(.83, -.86, 1.16), (.84, -.80, 1.95)], .0035, 'black', 6))
    if PICK: return p
    # roof rack floor and what is tied on it
    for y in np.linspace(-.16, 1.76, 9): p.append(tube([(-.70, y, 1.95), (.70, y, 1.95)], .011, 'steel', 8))
    p.append(tube([(-.70, -.16, 2.03), (.70, -.16, 2.03)], .013, 'steel', 8)); p.append(tube([(-.70, 1.76, 2.03), (.70, 1.76, 2.03)], .013, 'steel', 8))
    for x in (.50, .30): p.append(jerry((x, 1.45, 1.975)))
    p.append(bundle((-.28, 1.35, 2.05))); p.append(box((-.20, .55, 2.045), (.62, .44, .16), 'canvas', .03))
    for y in (.40, .70): p.append(box((-.20, y, 2.046), (.635, .03, .17), 'black', .006))
    return p


def bed():
    """The pickup's load bed: ribbed floor, wheel boxes, capped sides, the bar behind the cab, ties, and what lies in it."""
    p = []; y1 = 2.10 + TAIL
    for x in np.linspace(-.70, .70, 11): p.append(box((x, 1.42, .815), (.055, 1.66, .016), 'paint', .005))
    for s in (1, -1):
        p.append(prism(rounded([(.86, .80), (.95, 1.0), (1.79, 1.0), (1.88, .80)], .07), s * .56, s * .82, 'paint', .015))
        p.append(box((s * .853, (.54 + y1) / 2, 1.168), (.098, y1 - .54, .022), 'plastic', .009))
        for y in (.75, 1.40, 2.05): p.append(tube([(s * .80, y - .035, 1.10), (s * .775, y - .03, 1.10), (s * .775, y + .03, 1.10), (s * .80, y + .035, 1.10)], .008, 'steel', 6))
        # the bar behind the cab
        p.append(tube([(s * .74, .66, 1.17), (s * .70, .62, 1.80), (s * .56, .615, 1.93), (0, .615, 1.94)], .030, 'steel', 12)); p.append(tube([(s * .71, .63, 1.62), (s * .77, 1.18, 1.18)], .022, 'steel', 10))
        p.append(lathe((s * .34, .62, 2.03), [(0, .05), (.05, .05), (.075, .01), (.075, -.03), (.066, -.03)], 'black', 20, 'y')); p.append(tube([(s * .34, .615, 1.95), (s * .34, .615, 1.98)], .012, 'steel', 6))
    p.append(tube([(-.70, .63, 1.52), (.70, .63, 1.52)], .018, 'steel', 8))
    for x in (-.45, -.15, .15, .45): p.append(tube([(x, .63, 1.18), (x, .63, 1.52)], .011, 'steel', 6))
    # tailgate: cap, handle, a pressed field, the plate's holder without a number
    p.append(box((0, y1 - .02, 1.168), (1.60, .075, .022), 'plastic', .009)); p.append(box((0, y1 + .012, 1.09), (.20, .025, .045), 'plastic', .010))
    p.append(box((0, y1 + .008, .92), (1.18, .014, .16), 'paint', .006)); p.append(box((0, 2.275 + TAIL, .61), (.30, .012, .10), 'plastic', .004))
    # a rolled canvas, two cans, a crate
    for x in (.42, .25): p.append(jerry((x, .78, .825)))
    p.append(bundle((0, 2.10, .945))); p.append(box((.30, 1.22, .955), (.40, .34, .26), 'canvas', .02))
    for y in (1.13, 1.31): p.append(box((.30, y, .957), (.412, .025, .27), 'black', .005))
    return p


def under():
    p = [box((s * .42, 0, .50), (.09, 4.05 + TAIL, .11), 'black', .01) for s in (1, -1)]
    for y in (-1.95, -.6, .2, .95, 1.95): p.append(box((0, y, .50), (.84, .08, .08), 'black', .01))
    p.append(box((0, -.05, .565), (1.60, 3.2, .03), 'black', .0)); p.append(box((0, -1.30, .62), (.62, .9, .22), 'black', .03)); p.append(box((0, -.35, .47), (.34, .7, .2), 'black', .04))
    p.append(tube([(0, -.1, .45), (0, 1.25, .43)], .032, 'steel', 12)); p.append(box((.55, .55, .46), (.34, .75, .18), 'black', .03))
    p.append(tube([(-.30, -.7, .42), (-.34, .3, .40), (-.34, 1.0, .42), (-.52, 1.75, .44), (-.52, 2.18 + TAIL, .43)], .028, 'steel', 10)); p.append(tube([(-.34, .35, .40), (-.34, .85, .40)], .075, 'steel', 14))
    return p


def axle():
    """One solid axle about its middle, for both ends."""
    p = [tube([(-.62, 0, 0), (.62, 0, 0)], .043, 'black', 14), lathe((.12, 0, 0), [(0, -.13), (.09, -.12), (.145, -.05), (.15, .02), (.12, .10), (0, .13)], 'black', 22, 'y')]
    for s in (1, -1): p.append(box((s * .60, 0, 0), (.06, .16, .16), 'black', .02))
    return p


def inside():
    p = [box((0, .62, .615), (1.62, 2.75, .03), 'carpet', .0) if not PICK else box((0, -.13, .615), (1.62, 1.14, .03), 'carpet', .0)]
    # dashboard
    p.append(prism([(-.70, .98), (-.70, 1.16), (-.52, 1.165), (-.41, 1.12), (-.385, 1.05), (-.42, .96), (-.52, .90)], -.80, .80, 'plastic', .014))
    p.append(prism([(-.56, 1.14), (-.47, 1.225), (-.40, 1.21), (-.385, 1.12)], .20, .60, 'plastic', .014))
    for x, r in ((.475, .052), (.345, .052), (.41, .024)):
        p.append(lathe((x, -.392, 1.155 if r > .03 else 1.11), [(r, .000), (r, .010), (r * .90, .010), (r * .88, .003), (0, .003)], 'gauge', 28, 'y', tilt=-.25))
    p.append(box((0, -.392, 1.06), (.24, .02, .07), 'black', .004)); p.append(box((0, -.40, .975), (.26, .03, .055), 'black', .006))
    for x in (-.08, 0, .08): p.append(lathe((x, -.385, .975), [(.017, 0), (.016, .02), (0, .022)], 'plastic', 14, 'y'))
    for x in (-.68, -.13, .13, .70): p.append(box((x, -.392, 1.115), (.11, .012, .045), 'black', .004))
    p.append(box((-.42, -.395, 1.0), (.42, .015, .12), 'plastic', .008)); p.append(tube([(-.60, -.40, 1.115), (-.60, -.365, 1.115), (-.26, -.365, 1.115), (-.26, -.40, 1.115)], .011, 'plastic', 8))
    # tunnel, levers, pedals
    p.append(prism([(-.50, .62), (-.50, .82), (-.30, .80), (.10, .76), (.62, .80), (.66, .78), (.66, .62)] if not PICK else [(-.50, .62), (-.50, .82), (-.30, .80), (.10, .76), (.42, .78), (.42, .62)], -.13, .13, 'plastic', .02))
    p.append(tube([(0, -.20, .78), (.0, -.165, .90), (.005, -.18, .99)], .009, 'chrome', 8)); p.append(ball((.005, -.182, 1.005), .025, 'black')); p.append(tube([(-.07, -.05, .77), (-.07, -.035, .87)], .008, 'chrome', 8)); p.append(ball((-.07, -.034, .882), .019, 'black'))
    p.append(tube([(.09, .22, .79), (.09, .02, .85)], .014, 'plastic', 10)); p.append(lathe((0, -.19, .78), [(.055, -.02), (.05, .02), (.014, .09)], 'rubber', 16, 'z'))
    for x in (.30, .40, .50): p.append(box((x, -.60, .74), (.055, .02, .08), 'rubber', .006)); p.append(tube([(x, -.60, .76), (x, -.66, .95)], .008, 'black', 6))
    p.append(tube([(.40, -.47, 1.085), (.40, -.26, 1.13)], .028, 'plastic', 12)); p.append(tube([(.46, -.34, 1.115), (.58, -.33, 1.13)], .008, 'black', 6))
    for x in (.41, -.41): p += seat(x, .16 if not PICK else .04)
    if not PICK: p += bench(1.02)
    # door cards, mirror, roof lining, visors, spare gear in the back
    for s in (1, -1):
        for y0, y1 in ((-.58, .36), (.43, .84))[:1 if PICK else 2]:
            p.append(box((s * .842, (y0 + y1) / 2, .88), (.03, y1 - y0, .46), 'plastic', .015)); p.append(box((s * .815, (y0 + y1) / 2, .95), (.05, (y1 - y0) * .55, .045), 'plastic', .014)); p.append(box((s * .826, (y0 + y1) / 2, 1.04), (.012, (y1 - y0) * .8, .12), 'cloth', .006))
        p.append(box((s * .40, -.27, 1.745), (.34, .10, .012), 'cloth', .005)); p.append(box((s * .62, 1.65, .80), (.30, .80, .36), 'plastic', .03)) if not PICK else None
    p.append(box((0, -.30, 1.70), (.22, .02, .06), 'plastic', .01)); p.append(box((0, .85, 1.822), (1.36, 1.85, .012), 'cloth', .0) if not PICK else box((0, .04, 1.808), (1.36, .44, .012), 'cloth', .0))
    if PICK: return p
    p.append(box((0, 1.62, .72), (.66, .50, .20), 'canvas', .03)); p.append(jerry((.16, 1.90, .64)))
    return p


def glass():
    p = []
    for o in SIDE_WINDOWS:
        for s in (1, -1): p.append(pane(o, s))
    p.append(slab((-.535, 1.4925), 57.0, 1.46, .60, .006, .06, 'glass')); p.append(slab((2.058, 1.50), -82.5, 1.28, .46, .006, .06, 'glass') if not PICK else slab((.475, 1.50), -84.5, 1.22, .42, .006, .06, 'glass'))
    return p


def main(out):
    bpy.ops.wm.read_factory_settings(use_empty=True)
    body = shell()
    body, door = split_door(body)
    solid = [body] + outside() + under() + inside()
    # what is fixed to the driver's door opens with it
    on = [o for o in solid[1:] if on_door(o)]; solid = [o for o in solid if o not in on]
    panes = glass(); mine = [o for o in panes if on_door(o)]
    finish('Body', solid); finish('Door', [door] + on, pivot=HINGE)
    finish('Glass', [o for o in panes if o not in mine]); finish('DoorGlass', mine, pivot=HINGE)
    finish('Wheel', wheel()); finish('Axle', axle())
    finish('Steer', steering(), pivot=(0, 0, 0)); finish('Spare', [move(o, (-.05, 2.30, 1.02) if not PICK else (-.36, .80, 1.235), math.radians(90)) for o in wheel()])
    if PICK: offroader_parts.CABIN_END = CAB + .04
    colour_all()
    if os.environ.get('KEEP'): bpy.ops.wm.save_as_mainfile(filepath=out + '/../offroader_work.blend')
    export(out + ('/pickup.glb' if PICK else '/offroader.glb'))


if __name__ == '__main__': main(sys.argv[1])

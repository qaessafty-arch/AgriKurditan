#!/usr/bin/env python3
"""When each spot of the land has the sun, in one 768 x 768 texture (8 m a pixel).

  R  the hour the sun comes over the ridge      (hour - 5) / 14
  G  the hour it goes behind one                (hour - 5) / 14
  B  the moon: 1 lit, 0 in a mountain's shadow

The sun's way through the day repeats RojanLight.where() and
Rojan.sun_direction(); test_zz_sun_hours.gd holds the two together. A spot
that has the sun twice a day keeps the longer of the two. Bake again
whenever RojanTerrain's shape or the sun's way changes.

  python3 build_sun_hours.py FOLDER_WITH_HEIGHTS OUT.png
"""
import sys
import numpy as np
from PIL import Image
from build_relief import N, M, U, shifted

LOWEST, ROUND, HIGH = 9.0, 58.0, 38.0      # RojanLight.LOWEST, .ROUND, Rojan.SKY_SUN_ELEVATION
FROM, SPAN = 5.0, 14.0
SOFT = np.radians(1.2)
STEP = 0.125


def smooth(a, b, x):
    t = np.clip((x - a) / (b - a), 0, 1)
    return t * t * (3 - 2 * t)


def where(hour):
    """Degrees round from the photo's sun, degrees up (RojanLight.where)."""
    e = np.sin((hour - 6.0) / 12.0 * np.pi)
    if e < -0.08:
        return -24.0, HIGH + 6.0
    side = -1.0 if hour < 12.0 else 1.0
    return side * ROUND * (1.0 - smooth(0.2, 0.8, e)), LOWEST + (HIGH - LOWEST) * smooth(0.0, 0.72, e)


def horizon(h, round_):
    """How high the land stands toward that side, radians."""
    a = U * 2 * np.pi - np.pi + np.radians(round_)
    dx, dz = np.sin(a), np.cos(a)
    hor = np.full_like(h, -9.0)
    d = 1.5
    while d < 280.0:                       # pixels of 8 m: 2.2 km
        hor = np.maximum(hor, np.arctan((shifted(h, dx * d, dz * d) - h) / (d * M * 2)))
        d *= 1.06
    return hor


def main(folder, out):
    import build_relief
    h = np.fromfile(folder + "/heights.f32", dtype=np.float32).reshape(N, N)
    h = (h[0::2, 0::2] + h[1::2, 0::2] + h[0::2, 1::2] + h[1::2, 1::2]) / 4.0
    build_relief.N = n = N // 2
    hours = np.arange(5.5, 18.51, STEP)
    seen = {}
    last = np.full((n, n), -1.0)
    best = np.zeros((n, n)); run = np.zeros((n, n))
    rise = np.full((n, n), 12.0); sets = np.full((n, n), 12.0); start = np.zeros((n, n))
    for t in hours:
        r, up = where(t)
        key = round(r, 2)
        if key not in seen:
            seen[key] = horizon(h, r)
        over = np.radians(up) - seen[key] - SOFT * 0.5      # how far the sun stands clear of the ridge
        lit = over > 0
        # between two looks it came up, or went down, where `over` crossed nought
        came = t - STEP * np.clip(over / np.maximum(over - last, 1e-6), 0, 1)
        went = t - STEP * np.clip(-over / np.maximum(last - over, 1e-6), 0, 1)
        sets = np.where(~lit & (run > 0) & (run == best) & (sets == t - STEP), went, sets)
        start = np.where(lit & (run == 0), came, start)
        run = np.where(lit, run + 1, 0)
        longer = run > best
        best = np.where(longer, run, best)
        rise = np.where(longer, start, rise)
        sets = np.where(longer, t, sets)
        last = over
    # a spot lit from the first hour to the last has no ridge to wait for
    rise = np.where(rise <= hours[0], FROM, rise)
    sets = np.where(sets >= hours[-1], FROM + SPAN, sets)
    r, up = where(0.0)
    moon = np.clip((np.radians(up) - horizon(h, r)) / SOFT * 0.5 + 0.5, 0, 1)
    # one look across neighbours takes the steps out of an edge that lies along the light
    rise, sets = [(a + np.roll(a, 1, 0) + np.roll(a, -1, 0) + np.roll(a, 1, 1) + np.roll(a, -1, 1)) / 5.0 for a in (rise, sets)]
    img = np.stack([(rise - FROM) / SPAN, (sets - FROM) / SPAN, moon], axis=-1)
    Image.fromarray((np.clip(img, 0, 1) * 255 + 0.5).astype(np.uint8), "RGB").save(out, optimize=True)
    print("never lit %.3f  lit at noon %.3f  at 7:00 %.3f" % ((best == 0).mean(), ((rise < 12) & (sets > 12)).mean(), ((rise < 7) & (sets > 7)).mean()))


if __name__ == "__main__":
    main(sys.argv[1], sys.argv[2])

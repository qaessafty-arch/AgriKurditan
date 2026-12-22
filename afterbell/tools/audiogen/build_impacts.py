#!/usr/bin/env python3
"""Synthesises what a round does where it lands on the Rojan map (slice
stage 3), and the stage 5 wood ambience: impact_soil, impact_stone,
impact_wood, impact_body, shot_crack (a round passing close) and amb_leaves
(wind in the crowns, a loop).

Seeded and sample-free like the other generators.
Usage: python3 tools/audiogen/build_impacts.py
"""
import numpy as np, wave, os
SR = 22050
OUT = os.path.join(os.path.dirname(__file__), '../../game/assets/audio')
rng = np.random.default_rng(3103)


def t(sec): return np.arange(int(SR * sec)) / SR
def noise(sec): return rng.uniform(-1, 1, int(SR * sec))


def lp(x, cutoff):
    a = np.exp(-2 * np.pi * cutoff / SR)
    y = np.empty_like(x); s = 0.0
    for i, v in enumerate(x):
        s = (1 - a) * v + a * s; y[i] = s
    return y


def hp(x, cutoff): return x - lp(x, cutoff)


def save(name, x, gain):
    x = x / (np.max(np.abs(x)) + 1e-9) * gain
    d = (np.clip(x, -1, 1) * 32767).astype(np.int16)
    with wave.open(os.path.join(OUT, name + '.wav'), 'wb') as w:
        w.setnchannels(1); w.setsampwidth(2); w.setframerate(SR); w.writeframes(d.tobytes())


def grit(L, n, lo, hi, first=0.02):
    """Small bits falling: short bright ticks, thinning out."""
    x = np.zeros(int(SR * L))
    for _ in range(n):
        i = int(SR * (first + rng.exponential(L * 0.25)))
        m = int(SR * rng.uniform(0.002, 0.006))
        if i + m < len(x):
            c = np.arange(m) / SR
            x[i:i + m] += np.sin(2 * np.pi * rng.uniform(lo, hi) * c) * np.exp(-c * 900) * rng.uniform(0.2, 1.0)
    return x


# soil: a dull thud and a spray of earth
L = 0.4; tt = t(L)
save('impact_soil', lp(noise(L), 500) * np.exp(-tt * 38) * 3 + lp(noise(L), 2200) * np.exp(-tt * 16) * 0.5
     + 0.25 * grit(L, 22, 1500, 3000), 0.7)
# stone: a hard crack, a short ring and chips
L = 0.45; tt = t(L)
ring = sum(np.sin(2 * np.pi * f * tt) * np.exp(-tt * k) for f, k in [(2350, 60), (3720, 75), (5180, 90)])
save('impact_stone', hp(noise(L), 1800) * np.exp(-tt * 85) * 1.6 + 0.25 * ring + 0.35 * grit(L, 26, 2500, 6000), 0.7)
# wood: a knock with a short body
L = 0.35; tt = t(L)
save('impact_wood', (np.sin(2 * np.pi * 330 * tt) + 0.6 * np.sin(2 * np.pi * 760 * tt)) * np.exp(-tt * 45)
     + lp(noise(L), 3000) * np.exp(-tt * 60) * 0.9 + 0.15 * grit(L, 10, 1200, 2600), 0.7)
# body: a flat, soft slap; nothing more
L = 0.25; tt = t(L)
save('impact_body', lp(noise(L), 900) * np.exp(-tt * 48) * 2 + np.sin(2 * np.pi * 95 * tt) * np.exp(-tt * 35) * 0.6, 0.6)
# a round passing close: a dry snap, then air closing behind it
L = 0.3; tt = t(L)
save('shot_crack', hp(noise(L), 2500) * np.exp(-tt * 170) * 1.5
     + hp(lp(noise(L), 4500 ), 1200) * np.exp(-tt * 18) * 0.25, 0.7)
# wind in the crowns: broad soft rustle that swells and falls, never still
d = 18.0; tt = t(d)
swell = 0.55 + 0.25 * np.sin(2 * np.pi * tt / 9.0) + 0.2 * np.sin(2 * np.pi * tt / 3.4 + 1.0) * np.sin(2 * np.pi * tt / 6.0)
rustle = hp(lp(noise(d), 4200), 900) * swell
flutter = hp(lp(noise(d), 6500), 2600) * np.clip(lp(noise(d), 6) * 14, 0, 1) * 0.5
x = rustle + flutter * swell + lp(noise(d), 260) * 0.8 * swell
n = SR; head = x[:n].copy(); x = x[n:].copy()
x[-n:] = x[-n:] * np.linspace(1, 0, n) + head * np.linspace(0, 1, n)
save('amb_leaves', x, 0.5)
print('wrote impact_soil, impact_stone, impact_wood, impact_body, shot_crack, amb_leaves')

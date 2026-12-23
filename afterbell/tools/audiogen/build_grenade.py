#!/usr/bin/env python3
"""Synthesises the grenade's sounds: grenade_blast (a hard crack, a low
body, earth coming down), grenade_bounce (steel on soil) and grenade_pin (the
pin and the lever). Seeded and sample-free like the other generators.
Usage: python3 tools/audiogen/build_grenade.py
"""
import os, wave
import numpy as np
from scipy.signal import lfilter
SR = 22050
OUT = os.path.join(os.path.dirname(os.path.abspath(__file__)), '../../game/assets/audio')


def times(s): return np.arange(int(SR * s)) / SR
def noise(r, s): return r.uniform(-1, 1, int(SR * s))


def lp(x, cutoff):
    a = np.exp(-2 * np.pi * cutoff / SR)
    return lfilter([1 - a], [1, -a], x)


def hp(x, cutoff): return x - lp(x, cutoff)


def save(name, x, gain):
    x = x / (np.max(np.abs(x)) + 1e-9) * gain
    with wave.open(os.path.join(OUT, name + '.wav'), 'wb') as w:
        w.setnchannels(1); w.setsampwidth(2); w.setframerate(SR); w.writeframes((x * 32767).astype(np.int16).tobytes())


rng = np.random.default_rng(904)
L = 2.6
t = times(L)
n = lambda s=L: noise(rng, s)
crack = hp(n(), 1500) * np.exp(-t * 95) * 1.5
body = lp(lp(n(), 420), 420) * np.exp(-t * 6.5) * 7.0
boom = np.sin(2 * np.pi * (38 * t + 46 * (1 - np.exp(-t * 14)) / 14)) * np.exp(-t * 5.2) * 1.9
roll = lp(n(), 160) * np.exp(-t * 1.9) * (1 - np.exp(-t * 7)) * 3.0
x = np.tanh((crack + body + boom) * 1.5) + roll * 0.6
fall = np.zeros_like(x)
for _ in range(90):
    i = int(SR * (0.35 + rng.exponential(0.42)))
    m = int(SR * rng.uniform(0.006, 0.02))
    if i + m < len(fall):
        c = np.arange(m) / SR
        fall[i:i + m] += rng.uniform(-1, 1, m) * np.exp(-c * 220) * rng.uniform(0.1, 0.5)
x += lp(fall, 1900) * 0.7
x[:int(SR * 0.001)] *= np.linspace(0, 1, int(SR * 0.001))
x *= np.clip((L - t) / 0.3, 0, 1)
save('grenade_blast', x, 0.97)

L = 0.22
t = times(L)
save('grenade_bounce', lp(n(L), 900) * np.exp(-t * 55) * 2.0
     + (np.sin(2 * np.pi * 1850 * t) * 0.28 + np.sin(2 * np.pi * 2930 * t) * 0.16) * np.exp(-t * 48), 0.6)

L = 0.42
t = times(L)
ping = lambda at, f, d: np.where(t > at, np.sin(2 * np.pi * f * (t - at)) * np.exp(-np.maximum(t - at, 0) * d), 0)
save('grenade_pin', hp(n(L), 3000) * np.exp(-t * 90) * 0.6 + ping(0.01, 4100, 45) * 0.4
     + ping(0.2, 2600, 30) * 0.5 + ping(0.2, 5300, 55) * 0.3, 0.45)
print('wrote grenade_blast, grenade_bounce, grenade_pin')

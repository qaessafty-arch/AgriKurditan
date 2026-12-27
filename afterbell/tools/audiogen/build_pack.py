#!/usr/bin/env python3
"""Synthesises the backpack's sounds: pack_zip (a zip drawn open), pack_cloth
(canvas moved) and pack_click (a small buckle or switch). Seeded and
sample-free like the other generators.
Usage: python3 tools/audiogen/build_pack.py
"""
import os, wave
import numpy as np
SR = 22050
OUT = os.path.join(os.path.dirname(os.path.abspath(__file__)), '../../game/assets/audio')


def lp(x, cutoff):
    a = np.exp(-2 * np.pi * cutoff / SR)
    out, y = np.empty_like(x), 0.0
    for i, v in enumerate(x):
        y = (1 - a) * v + a * y
        out[i] = y
    return out


def hp(x, cutoff): return x - lp(x, cutoff)


def save(name, x, gain):
    x = x / (np.max(np.abs(x)) + 1e-9) * gain
    with wave.open(os.path.join(OUT, name + '.wav'), 'wb') as w:
        w.setnchannels(1); w.setsampwidth(2); w.setframerate(SR); w.writeframes((x * 32767).astype(np.int16).tobytes())


rng = np.random.default_rng(1227)
# a zip: teeth parting faster and faster, each a tiny click
L = 0.3
n = int(SR * L)
t = np.arange(n) / SR
x = np.zeros(n)
at = 0.01
while at < L - 0.03:
    i = int(at * SR)
    m = int(SR * 0.004)
    x[i:i + m] += rng.uniform(-1, 1, m) * np.exp(-np.arange(m) / SR * 900) * rng.uniform(0.6, 1.0)
    at += 1.0 / (70 + 260 * (at / L))
x = hp(lp(x, 6500), 1200) + hp(rng.uniform(-1, 1, n), 3000) * 0.05
x *= np.clip(t / 0.02, 0, 1) * np.clip((L - t) / 0.06, 0, 1)
save('pack_zip', x, 0.5)
# canvas: two soft rubs
L = 0.26
n = int(SR * L)
t = np.arange(n) / SR
rub = np.exp(-((t - 0.06) / 0.035) ** 2) + 0.6 * np.exp(-((t - 0.16) / 0.03) ** 2)
x = lp(hp(rng.uniform(-1, 1, n), 350), 2400) * rub * (1 + 0.5 * np.sin(2 * np.pi * 47 * t))
save('pack_cloth', x, 0.5)
# a buckle
L = 0.07
n = int(SR * L)
t = np.arange(n) / SR
x = (np.sin(2 * np.pi * 2350 * t) * 0.5 + np.sin(2 * np.pi * 3900 * t) * 0.3) * np.exp(-t * 130) + hp(rng.uniform(-1, 1, n), 2000) * np.exp(-t * 400)
save('pack_click', x, 0.5)

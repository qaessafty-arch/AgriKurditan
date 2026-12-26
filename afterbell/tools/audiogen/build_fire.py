#!/usr/bin/env python3
"""Synthesises the crackle of a wood fire for Rojan's fires (RojanFire).

Noise and envelopes only, with a fixed seed (no samples): a low, uneven
breath, dry ticks, and now and then the pop of a knot. Writes a mono 16-bit loop.
Usage: python3 tools/audiogen/build_fire.py
"""
import os, wave
import numpy as np

SR = 22050
OUT = os.path.join(os.path.dirname(__file__), '../../game/assets/audio/amb_fire.wav')
rng = np.random.default_rng(2612)
SEC = 11.0
n = int(SR * SEC)


def band(x, lo, hi):
    f = np.fft.rfft(x); q = np.fft.rfftfreq(len(x), 1 / SR)
    f *= 1 / (1 + (q / hi) ** 4) * (1 - 1 / (1 + (q / lo) ** 4))
    return np.fft.irfft(f, len(x))


t = np.arange(n) / SR
swell = 0.6 + 0.25 * np.interp(t, np.linspace(0, SEC, 34), rng.uniform(-1, 1, 34))
out = band(rng.uniform(-1, 1, n), 60, 420) * swell * 0.9 + band(rng.uniform(-1, 1, n), 900, 4200) * swell * 0.05
for _ in range(260):                      # ticks, in little runs
    i = int(rng.uniform(0, SEC - 0.3) * SR)
    for _ in range(rng.integers(1, 5)):
        k = int(SR * rng.uniform(0.002, 0.009))
        s = rng.uniform(-1, 1, k) * np.exp(-np.linspace(0, 6, k))
        if i + k < n:
            out[i:i + k] += s * rng.uniform(0.04, 0.34) ** 1.4
        i += int(SR * rng.uniform(0.008, 0.07))
for _ in range(9):                        # knots
    i = int(rng.uniform(0, SEC - 0.3) * SR); k = int(SR * 0.05)
    s = band(rng.uniform(-1, 1, k), 250, 2600) * np.exp(-np.linspace(0, 8, k))
    out[i:i + k] += s * rng.uniform(0.5, 0.9)
f = SR                                    # the end runs into the start
head = out[:f].copy(); out = out[f:]
out[-f:] = out[-f:] * np.linspace(1, 0, f) + head * np.linspace(0, 1, f)
out = np.tanh(out / np.percentile(np.abs(out), 99.7) * 0.8) * 0.55
with wave.open(OUT, 'wb') as w:
    w.setnchannels(1); w.setsampwidth(2); w.setframerate(SR)
    w.writeframes((out * 32767).astype(np.int16).tobytes())
print('wrote amb_fire', len(out) / SR, 's')

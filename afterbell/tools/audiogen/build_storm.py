#!/usr/bin/env python3
"""Synthesises the storm sounds for Phase 5: thunder.wav (a crack and a
long rolling rumble) and amb_wind.wav (a gusting wind loop).

Seeded and sample-free like the other generators.
Usage: python3 tools/audiogen/build_storm.py
"""
import numpy as np, wave, os
SR = 22050
OUT = os.path.join(os.path.dirname(__file__), '../../game/assets/audio')
rng = np.random.default_rng(2718)


def noise(sec): return rng.uniform(-1, 1, int(SR * sec))


def _shape(x, gain_fn):
    f = np.fft.rfftfreq(len(x), 1 / SR)
    return np.fft.irfft(np.fft.rfft(x) * gain_fn(f), len(x))


def lp(x, cutoff, order=2): return _shape(x, lambda f: 1 / np.sqrt(1 + (f / cutoff) ** (2 * order)))
def hp(x, cutoff, order=2): return _shape(x, lambda f: 1 / np.sqrt(1 + (cutoff / np.maximum(f, 1e-3)) ** (2 * order)))


# no longer in the game; still worked out, so the others keep their noise
RETIRED = set("""thunder""".split())


def save(name, x, gain=0.7):
    if name in RETIRED:
        return
    x = x / (np.max(np.abs(x)) + 1e-9) * gain
    d = (np.clip(x, -1, 1) * 32767).astype(np.int16)
    with wave.open(os.path.join(OUT, name + '.wav'), 'wb') as w:
        w.setnchannels(1); w.setsampwidth(2); w.setframerate(SR); w.writeframes(d.tobytes())


def smooth_env(n, points, sec):
    """A slow random envelope: `points` knots over n samples."""
    k = rng.uniform(0.2, 1.0, points)
    return np.interp(np.arange(n), np.linspace(0, n, points), k)


# thunder: a short bright crack, then a low rumble that rolls in bursts
L = 6.0
n = int(SR * L)
t = np.arange(n) / SR
crack = hp(noise(L), 900) * np.exp(-t / 0.08)
rumble = lp(noise(L), 120, 3) * smooth_env(n, 14, L) * np.exp(-t / 2.2) * np.minimum(1, t / 0.15)
low = lp(noise(L), 45, 3) * np.exp(-t / 3.0) * np.minimum(1, t / 0.3)
save('thunder', 0.35 * crack / (np.max(np.abs(crack)) + 1e-9) + rumble / (np.max(np.abs(rumble)) + 1e-9) + 0.8 * low / (np.max(np.abs(low)) + 1e-9), 0.85)

# wind: band-passed noise whose loudness and pitch gust slowly; loops
L = 12.0
n = int(SR * L)
base = lp(hp(noise(L), 150), 900, 2)
howl = lp(hp(noise(L), 400), 1400, 3)
gust = smooth_env(n, 9, L)
x = base * (0.5 + 0.5 * gust) + 0.5 * howl * gust ** 2
f = int(SR * 0.8)
head = x[:f].copy(); x = x[f:].copy()
x[-f:] = x[-f:] * np.linspace(1, 0, f) + head * np.linspace(0, 1, f)
save('amb_wind', x, 0.5)
print('thunder.wav, amb_wind.wav written')

#!/usr/bin/env python3
"""Synthesises the rain loop for quality milestone F (amb_rain.wav).

Steady rain hiss in two bands, scattered close drops and a low rumble of
rain on roofs. Seeded and sample-free like the other generators.
Usage: python3 tools/audiogen/build_weather.py
"""
import numpy as np, wave, os
SR = 22050
OUT = os.path.join(os.path.dirname(__file__), '../../game/assets/audio')
rng = np.random.default_rng(3141)
L = 10.0
N = int(SR * L)
tt = np.arange(N) / SR


def noise(sec): return rng.uniform(-1, 1, int(SR * sec))


def _shape(x, gain_fn):
    f = np.fft.rfftfreq(len(x), 1 / SR)
    return np.fft.irfft(np.fft.rfft(x) * gain_fn(f), len(x))


def lp(x, cutoff, order=2): return _shape(x, lambda f: 1 / np.sqrt(1 + (f / cutoff) ** (2 * order)))
def hp(x, cutoff, order=2): return _shape(x, lambda f: 1 / np.sqrt(1 + (cutoff / np.maximum(f, 1e-3)) ** (2 * order)))
def bp(x, lo, hi): return hp(lp(x, hi), lo)


def save(name, x, gain=0.6):
    x = x / (np.max(np.abs(x)) + 1e-9) * gain
    d = (np.clip(x, -1, 1) * 32767).astype(np.int16)
    with wave.open(os.path.join(OUT, name + '.wav'), 'wb') as w:
        w.setnchannels(1); w.setsampwidth(2); w.setframerate(SR); w.writeframes(d.tobytes())


def loopify(x, fade=0.5):
    n = int(SR * fade); head = x[:n].copy(); x = x[n:].copy()
    x[-n:] = x[-n:] * np.linspace(1, 0, n) + head * np.linspace(0, 1, n)
    return x


swell = 0.8 + 0.2 * np.sin(2 * np.pi * 3 / L * tt)
hiss = bp(noise(L), 1200, 7500) * 0.55 * swell + bp(noise(L), 400, 1600) * 0.35
drops = np.zeros(N)
for _ in range(900):
    i = rng.integers(0, N - 400)
    k = np.arange(400)
    f = rng.uniform(1800, 5200)
    drops[i:i + 400] += np.sin(2 * np.pi * f * k / SR) * np.exp(-k / rng.uniform(25, 70)) * rng.uniform(0.1, 0.6)
roof = lp(noise(L), 180) * 0.5
x = hiss + drops * 0.5 + roof
save('amb_rain', loopify(np.concatenate([x, x[:int(SR * 0.5)]]), 0.5), 0.55)
print('amb_rain.wav written')

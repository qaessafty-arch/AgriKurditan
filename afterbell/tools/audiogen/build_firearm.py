#!/usr/bin/env python3
"""Synthesises the sidearm sounds for Phase 4: gun_shot.wav (a sharp
report with a short low thump and a room tail), gun_reload.wav (two
mechanical clicks) and gun_dry.wav (one light click, empty).

Seeded and sample-free like the other generators.
Usage: python3 tools/audiogen/build_firearm.py
"""
import numpy as np, wave, os
SR = 22050
OUT = os.path.join(os.path.dirname(__file__), '../../game/assets/audio')
rng = np.random.default_rng(4242)


def noise(sec): return rng.uniform(-1, 1, int(SR * sec))


def _shape(x, gain_fn):
    f = np.fft.rfftfreq(len(x), 1 / SR)
    return np.fft.irfft(np.fft.rfft(x) * gain_fn(f), len(x))


def lp(x, cutoff, order=2): return _shape(x, lambda f: 1 / np.sqrt(1 + (f / cutoff) ** (2 * order)))
def hp(x, cutoff, order=2): return _shape(x, lambda f: 1 / np.sqrt(1 + (cutoff / np.maximum(f, 1e-3)) ** (2 * order)))


def save(name, x, gain=0.7):
    x = x / (np.max(np.abs(x)) + 1e-9) * gain
    d = (np.clip(x, -1, 1) * 32767).astype(np.int16)
    with wave.open(os.path.join(OUT, name + '.wav'), 'wb') as w:
        w.setnchannels(1); w.setsampwidth(2); w.setframerate(SR); w.writeframes(d.tobytes())


def norm(x): return x / (np.max(np.abs(x)) + 1e-9)


def click(sec, at, bright, decay):
    n = int(SR * sec)
    t = np.arange(n) / SR
    k = hp(noise(sec), bright) * np.exp(-np.maximum(t - at, 0) / decay) * (t >= at)
    return k


# shot: bright crack, a low body thump, and a short reverberant tail
L = 0.9
n = int(SR * L)
t = np.arange(n) / SR
crack = hp(noise(L), 1500) * np.exp(-t / 0.012)
body = lp(noise(L), 600, 2) * np.exp(-t / 0.05)
thump = np.sin(2 * np.pi * 70 * t) * np.exp(-t / 0.06)
tail = lp(noise(L), 1800, 2) * np.exp(-t / 0.25) * np.minimum(1, t / 0.02)
save('gun_shot', norm(crack) + 0.8 * norm(body) + 0.6 * thump + 0.25 * norm(tail), 0.9)

# reload: magazine out, magazine in (two clicks a beat apart)
L = 0.7
save('gun_reload', click(L, 0.05, 1800, 0.015) + 1.3 * click(L, 0.42, 1200, 0.02), 0.6)

# dry fire: one small click
save('gun_dry', click(0.2, 0.01, 2500, 0.01), 0.4)
print('gun_shot.wav, gun_reload.wav, gun_dry.wav written')

#!/usr/bin/env python3
"""Synthesises Rojan's outdoor ambience loops (stage S6): birdsong, a stream
over stones and summer insects.

Like build.py, everything is generated from noise and oscillators (no
samples) with a fixed seed, so the output is reproducible and original.
Writes 16-bit mono WAV loops that Godot imports and compresses itself.
Usage: python3 tools/audiogen/build_rojan.py
"""
import numpy as np, wave, os
SR = 22050
OUT = os.path.join(os.path.dirname(__file__), '../../game/assets/audio')
rng = np.random.default_rng(1919)


def t(sec): return np.arange(int(SR * sec)) / SR
def noise(sec): return rng.uniform(-1, 1, int(SR * sec))


def lp(x, cutoff):
    """One-pole low-pass, vectorised enough for 20 s loops."""
    a = np.exp(-2 * np.pi * cutoff / SR)
    y = np.empty_like(x); s = 0.0
    for i, v in enumerate(x):
        s = (1 - a) * v + a * s; y[i] = s
    return y


def hp(x, cutoff): return x - lp(x, cutoff)


def save(name, x, gain=0.9):
    x = x / (np.max(np.abs(x)) + 1e-9) * gain
    d = (np.clip(x, -1, 1) * 32767).astype(np.int16)
    with wave.open(os.path.join(OUT, name + '.wav'), 'wb') as w:
        w.setnchannels(1); w.setsampwidth(2); w.setframerate(SR); w.writeframes(d.tobytes())


def loopify(x, fade=1.0):
    n = int(SR * fade); head = x[:n].copy(); x = x[n:].copy()
    x[-n:] = x[-n:] * np.linspace(1, 0, n) + head * np.linspace(0, 1, n)
    return x


def place(buf, i0, sig, gain):
    j = min(len(buf), i0 + len(sig))
    if i0 < j:
        buf[i0:j] += sig[:j - i0] * gain


os.makedirs(OUT, exist_ok=True)

# Birdsong: a few kinds of call at different distances (quieter and duller
# far away), over a faint breath of air. No call repeats exactly.
d = 24.0; tt = t(d)
birds = np.zeros_like(tt)
def call_whistle():
    n = int(SR * rng.uniform(0.25, 0.6)); ct = np.arange(n) / SR
    f0 = rng.uniform(1800, 3200); sweep = rng.uniform(-900, 900)
    vib = np.sin(2 * np.pi * rng.uniform(18, 30) * ct) * rng.uniform(40, 140)
    ph = 2 * np.pi * np.cumsum(f0 + sweep * ct / ct[-1] + vib) / SR
    return np.sin(ph) * np.clip(np.sin(np.pi * ct / ct[-1]), 0, 1) ** 1.5
def call_trill():
    n = int(SR * rng.uniform(0.5, 1.1)); ct = np.arange(n) / SR
    f0 = rng.uniform(3200, 5200)
    gate = (np.sin(2 * np.pi * rng.uniform(14, 22) * ct) > 0.2).astype(float)
    return np.sin(2 * np.pi * f0 * ct) * gate * np.sin(np.pi * ct / ct[-1])
def call_chip():
    n = int(SR * 0.06); ct = np.arange(n) / SR
    f0 = rng.uniform(3800, 6000)
    return np.sin(2 * np.pi * (f0 - 2500 * ct / ct[-1]) * ct) * np.sin(np.pi * ct / ct[-1])
for _ in range(38):
    kind = rng.choice([call_whistle, call_trill, call_chip], p=[0.45, 0.25, 0.3])
    i0 = int(rng.uniform(0.2, d - 1.5) * SR)
    far = rng.uniform(0.0, 1.0)
    sig = kind()
    if far > 0.6:
        sig = lp(sig, 2500)
    reps = 1 if kind is not call_chip else int(rng.integers(2, 5))
    for r in range(reps):
        place(birds, i0 + r * int(SR * rng.uniform(0.11, 0.2)), sig, 0.22 * (1.0 - 0.7 * far))
air = lp(noise(d), 350) * (0.5 + 0.5 * np.sin(2 * np.pi * tt / 12.0)) * 0.25
save('amb_birds', loopify(birds + air, 1.0), 0.5)

# Stream over stones: low rush, bright splashes and little bubbles that
# come and go, so it never settles into a hiss.
d = 16.0; tt = t(d)
rush = lp(noise(d), 700) * 0.9 + hp(lp(noise(d), 3200), 900) * 0.35
rush *= 0.8 + 0.2 * np.sin(2 * np.pi * tt / 5.3) * np.sin(2 * np.pi * tt / 3.1)
bubbles = np.zeros_like(tt)
for _ in range(420):
    n = int(SR * rng.uniform(0.012, 0.04)); ct = np.arange(n) / SR
    f0 = rng.uniform(500, 1600)
    sig = np.sin(2 * np.pi * (f0 + f0 * 1.5 * ct / ct[-1]) * ct) * np.exp(-ct * rng.uniform(60, 140))
    place(bubbles, int(rng.uniform(0, d - 0.05) * SR), sig, rng.uniform(0.05, 0.22))
save('amb_stream', loopify(rush + bubbles, 1.0), 0.6)

# Summer insects: crickets chirping in pulses on a few pitches, under a
# dry buzz that swells and falls.
d = 12.0; tt = t(d)
crickets = np.zeros_like(tt)
for k in range(5):
    f = rng.uniform(3900, 5400); rate = rng.uniform(2.2, 3.6); phase = rng.uniform(0, 1)
    pulses = ((tt * rate + phase) % 1.0) < 0.16
    burst = (np.sin(2 * np.pi * 48 * tt) > 0).astype(float)
    crickets += np.sin(2 * np.pi * f * tt) * pulses * burst * rng.uniform(0.15, 0.35)
buzz = hp(lp(noise(d), 7000), 3000) * (0.25 + 0.2 * np.sin(2 * np.pi * tt / 6.0)) * 0.25
save('amb_insects', loopify(crickets + buzz, 1.0), 0.4)
print('wrote amb_birds, amb_stream, amb_insects')

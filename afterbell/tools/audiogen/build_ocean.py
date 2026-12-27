#!/usr/bin/env python3
"""Synthesises the ocean sounds for P1 (ocean and coastline).

splash          a body going into water: a broadband burst, a bubbly tail
amb_underwater  the muffled world under the sea: low rumble, slow swell,
                bubble pops (loops)
amb_shore       surf on a beach: wave washes on a slow swell (loops)
Seeded and sample-free like the other generators.
Usage: python3 tools/audiogen/build_ocean.py
"""
import numpy as np, wave, os
SR = 22050
OUT = os.path.join(os.path.dirname(__file__), '../../game/assets/audio')
rng = np.random.default_rng(2718)


def noise(n): return rng.uniform(-1, 1, n)


def _shape(x, gain_fn):
    f = np.fft.rfftfreq(len(x), 1 / SR)
    return np.fft.irfft(np.fft.rfft(x) * gain_fn(f), len(x))


def lp(x, cutoff, order=2): return _shape(x, lambda f: 1 / np.sqrt(1 + (f / cutoff) ** (2 * order)))
def hp(x, cutoff, order=2): return _shape(x, lambda f: 1 / np.sqrt(1 + (cutoff / np.maximum(f, 1e-3)) ** (2 * order)))


# no longer in the game; still worked out, so the others keep their noise
RETIRED = set("""amb_underwater""".split())


def save(name, x, gain=0.7):
    if name in RETIRED:
        return
    x = x / (np.max(np.abs(x)) + 1e-9) * gain
    d = (np.clip(x, -1, 1) * 32767).astype(np.int16)
    with wave.open(os.path.join(OUT, name + '.wav'), 'wb') as w:
        w.setnchannels(1); w.setsampwidth(2); w.setframerate(SR); w.writeframes(d.tobytes())


def loopify(x, fade=0.5):
    n = int(SR * fade)
    head, tail = x[:n].copy(), x[-n:]
    r = np.linspace(0, 1, n)
    x = x[:-n].copy()
    x[:n] = head * r + tail * (1 - r)
    return x


def bubbles(n_samples, count, lo=300, hi=1400, amp=0.3):
    out = np.zeros(n_samples)
    for _ in range(count):
        d = int(SR * rng.uniform(0.03, 0.09))
        at = rng.integers(0, n_samples - d)
        tt = np.arange(d) / SR
        f0 = rng.uniform(lo, hi)
        f = f0 * (1 + 2.5 * tt / tt[-1])          # a bubble's rising chirp
        out[at:at + d] += amp * rng.uniform(0.4, 1) * np.sin(2 * np.pi * np.cumsum(f) / SR) * np.exp(-tt * 40)
    return out


# splash: 0.9 s
n = int(SR * 0.9)
tt = np.arange(n) / SR
burst = hp(lp(noise(n), 5000), 300) * np.exp(-tt * 9)
body = lp(noise(n), 700) * np.exp(-tt * 5) * 0.8
save('splash', burst + body + bubbles(n, 14, amp=0.35), 0.8)

# underwater: 12 s loop
L = 12.5
n = int(SR * L)
tt = np.arange(n) / SR
rumble = lp(noise(n), 160, 3) * 2.5
swell = 0.6 + 0.4 * np.sin(2 * np.pi * tt / 6.25)
hiss = lp(noise(n), 900) * 0.25
save('amb_underwater', loopify(rumble * swell + hiss + bubbles(n, 40, 200, 900, 0.18)), 0.6)

# shore surf: 12 s loop of washes
surf = np.zeros(n)
for k in range(5):
    at = k * 2.5 + rng.uniform(0, 0.4)
    e = np.clip((tt - at) / 0.9, 0, None)
    shape = np.where(tt >= at, (e ** 1.5) * np.exp(-e * 1.4), 0.0)
    surf += shape
surf = surf / (surf.max() + 1e-9)
wash = (hp(lp(noise(n), 3000), 200) * 0.8 + lp(noise(n), 400) * 0.6) * (0.15 + surf)
save('amb_shore', loopify(wash), 0.55)
print("ocean sounds written")

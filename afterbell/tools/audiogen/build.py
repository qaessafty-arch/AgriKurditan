#!/usr/bin/env python3
"""Synthesises AFTERBELL's original sound effects and ambience loops.

Everything is generated from noise and oscillators (no samples), seeded so
the output is reproducible. Writes 16-bit mono WAV files that Godot imports
(and compresses) on its own.  Usage: python3 tools/audiogen/build.py
"""
import numpy as np, wave, os
SR = 22050
OUT = os.path.join(os.path.dirname(__file__), '../../game/assets/audio')
rng = np.random.default_rng(7)

def t(sec): return np.arange(int(SR * sec)) / SR
def env(n, a=0.005, r=0.2, sustain=0.0):
    x = np.linspace(0, 1, n)
    e = np.minimum(1, x * (n / SR) / max(a, 1e-4))
    rel = np.exp(-np.maximum(0, x * n / SR - a) / max(r, 1e-4))
    return e * (sustain + (1 - sustain) * rel)
def lp(x, cutoff):
    a = np.exp(-2 * np.pi * cutoff / SR); y = np.zeros_like(x); s = 0.0
    for i, v in enumerate(x): s = (1 - a) * v + a * s; y[i] = s
    return y
def hp(x, cutoff): return x - lp(x, cutoff)
def noise(sec): return rng.uniform(-1, 1, int(SR * sec))
# no longer in the game; still worked out, so the others keep their noise
RETIRED = set("""blink portal_open portal_hum dimension_shift shard rumble amb_academy amb_veil hit_light hit_heavy pulse hollow_hurt hollow_die""".split())


def save(name, x, gain=0.9):
    if name in RETIRED:
        return
    x = x / (np.max(np.abs(x)) + 1e-9) * gain
    d = (np.clip(x, -1, 1) * 32767).astype(np.int16)
    with wave.open(os.path.join(OUT, name + '.wav'), 'wb') as w:
        w.setnchannels(1); w.setsampwidth(2); w.setframerate(SR); w.writeframes(d.tobytes())
def loopify(x, fade=0.5):
    n = int(SR * fade); head = x[:n].copy(); x = x[n:].copy()
    x[-n:] = x[-n:] * np.linspace(1, 0, n) + head * np.linspace(0, 1, n)
    return x

os.makedirs(OUT, exist_ok=True)
# footsteps on stone: 4 variations
for i in range(4):
    n = noise(0.16); x = hp(lp(n, 2400 + i * 300), 180) * env(len(n), 0.002, 0.035)
    thump = np.sin(2 * np.pi * (90 + i * 8) * t(0.16)) * env(len(n), 0.001, 0.03) * 0.6
    save(f'step_{i}', x + thump, 0.7)
# blink: reversed swell into a bright snap with a falling shimmer
d = 0.55; tt = t(d)
sweep = np.sin(2 * np.pi * (300 + 2600 * (tt / d) ** 2) * tt) * 0.25
air = lp(noise(d), 4000) * (tt / d) ** 2
snap = hp(noise(d), 3000) * env(len(tt), 0.001, 0.05) * np.where(tt > 0.3, 1, 0)
shimmer = np.sin(2 * np.pi * 1800 * tt) * np.sin(2 * np.pi * 7 * tt) * np.exp(-(tt - 0.3).clip(0) * 6) * (tt > 0.3) * 0.3
save('blink', (sweep + air) * (tt < 0.32) + snap + shimmer)
# portal open: rising choir-like chord with rumble
d = 2.2; tt = t(d)
chord = sum(np.sin(2 * np.pi * f * tt + np.sin(2 * np.pi * 0.3 * tt) * 2) for f in [110, 164.8, 220, 277.2, 329.6]) / 5
rumble = lp(noise(d), 120) * 2.5
save('portal_open', (chord * np.minimum(1, tt / 1.4) + rumble * np.exp(-tt * 0.8)) * np.minimum(1, (d - tt) / 0.4), 0.8)
# portal hum loop
d = 4.5; tt = t(d)
hum = (np.sin(2 * np.pi * 55 * tt) * 0.6 + np.sin(2 * np.pi * 110.5 * tt) * 0.3 + np.sin(2 * np.pi * 165 * tt + np.sin(2 * np.pi * 0.5 * tt)) * 0.2)
hum *= 0.75 + 0.25 * np.sin(2 * np.pi * (2 / d) * tt)
crackle = hp(noise(d), 5000) * (rng.random(len(tt)) > 0.9985) * 3
save('portal_hum', loopify(hum + lp(noise(d), 300) * 0.4 + crackle, 0.4), 0.6)
# dimension shift: deep whoosh + reversed cymbal
d = 1.4; tt = t(d)
w = lp(noise(d), 600) * np.sin(np.pi * tt / d) ** 2
rev = hp(noise(d), 4000) * (tt / d) ** 3 * (tt < 0.8)
boom = np.sin(2 * np.pi * (60 - 30 * tt) * tt) * np.exp(-np.maximum(0, tt - 0.7) * 3) * (tt > 0.7)
save('dimension_shift', w + rev * 0.6 + boom * 0.9)
# shard pickup chime: bell partials
d = 1.6; tt = t(d)
bell = sum(a * np.sin(2 * np.pi * f * tt) * np.exp(-tt * k) for f, a, k in [(880, 1, 2.5), (1318.5, 0.6, 3), (1760, 0.4, 4), (2637, 0.25, 6)])
save('shard', bell * env(len(tt), 0.002, 2.0, 1.0), 0.7)
# ui click and fail buzz
save('ui_click', np.sin(2 * np.pi * 1400 * t(0.05)) * env(int(SR * 0.05), 0.001, 0.012), 0.5)
save('fail', np.sign(np.sin(2 * np.pi * 140 * t(0.18))) * env(int(SR * 0.18), 0.002, 0.06) * 0.5 + lp(noise(0.18), 800) * env(int(SR * 0.18), 0.002, 0.05), 0.45)
# stone rumble (ring awakening)
d = 1.8; tt = t(d)
save('rumble', lp(noise(d), 160) * np.sin(np.pi * tt / d) + lp(noise(d), 900) * 0.15 * np.sin(np.pi * tt / d), 0.8)
# academy ambience: soft wind + distant bird chirps (loop)
d = 16.0; tt = t(d)
wind = lp(noise(d), 500) * (0.6 + 0.4 * np.sin(2 * np.pi * tt / 8.0 + 1))
birds = np.zeros_like(tt)
for _ in range(14):
    s0 = rng.uniform(0.5, d - 1.0); n = int(SR * rng.uniform(0.08, 0.18)); i0 = int(s0 * SR)
    f0 = rng.uniform(2400, 4200); ct = np.arange(n) / SR
    chirp = np.sin(2 * np.pi * (f0 + rng.uniform(-1800, 1800) * ct / ct[-1]) * ct) * np.sin(np.pi * ct / ct[-1])
    for rep in range(rng.integers(1, 4)):
        j = i0 + rep * int(SR * 0.16)
        if j + n < len(birds): birds[j:j + n] += chirp * 0.12
save('amb_academy', loopify(wind * 0.5 + birds, 1.0), 0.55)
# veil ambience: low drone pad with slow beating and airy shimmer (loop)
d = 16.0; tt = t(d)
pad = sum(np.sin(2 * np.pi * f * tt + 0.6 * np.sin(2 * np.pi * 0.07 * tt * (i + 1))) for i, f in enumerate([65.4, 98.0, 130.8, 155.6, 196.0])) / 5
pad *= 0.7 + 0.3 * np.sin(2 * np.pi * tt / 8.0)
shim = hp(noise(d), 6000) * 0.05 * (0.5 + 0.5 * np.sin(2 * np.pi * tt / 4.0))
save('amb_veil', loopify(pad + shim + lp(noise(d), 90) * 0.4, 1.0), 0.6)
print('audio written to', os.path.abspath(OUT))

# ---------------------------------------------------------------- combat
# swing whoosh: band-passed noise with a pitch sweep in the filter
for i in range(2):
    d = 0.22; n = noise(d); tt = t(d)
    sweep = hp(lp(n, 1800 + i * 500), 500) * np.sin(np.pi * np.minimum(1, tt / d)) ** 2
    save(f'whoosh_{i}', sweep, 0.55)
# impacts: low thump + crack; heavy has a longer body
for name, d, f0, crack in [('hit_light', 0.16, 120, 0.5), ('hit_heavy', 0.32, 80, 0.8)]:
    tt = t(d); n = noise(d)
    thump = np.sin(2 * np.pi * f0 * tt * (1 - tt * 1.5)) * env(len(tt), 0.001, d * 0.4)
    cr = hp(n, 1500) * env(len(tt), 0.0005, 0.02) * crack
    save(name, thump + cr + lp(n, 900) * env(len(tt), 0.001, 0.05) * 0.5, 0.9)
# Veil pulse: rising tone into a burst
d = 0.9; tt = t(d)
rise = np.sin(2 * np.pi * (220 + 600 * tt) * tt) * np.minimum(1, tt / 0.15) * np.exp(-tt * 3.0)
burst = lp(noise(d), 1400) * np.exp(-tt * 5.0) * 0.8
save('pulse', rise + burst + np.sin(2 * np.pi * 55 * tt) * np.exp(-tt * 4) * 0.7, 0.85)
# Hollow voices: hurt (short growl) and death (falling, glassy dissolve)
d = 0.35; tt = t(d)
growl = np.sign(np.sin(2 * np.pi * (110 - 60 * tt) * tt)) * lp(noise(d), 600) * env(len(tt), 0.01, 0.12)
save('hollow_hurt', lp(growl, 1200), 0.6)
d = 1.4; tt = t(d)
fall = np.sin(2 * np.pi * (300 * np.exp(-tt * 1.5)) * tt) * np.exp(-tt * 1.8)
glass = sum(np.sin(2 * np.pi * f * tt) * np.exp(-tt * (2 + k)) for k, f in enumerate([1320, 1760, 2210])) * 0.25
save('hollow_die', fall + glass + lp(noise(d), 500) * np.exp(-tt * 2) * 0.5, 0.75)
# Hollow wind-up telegraph: a short rising hiss everyone learns to read
d = 0.45; tt = t(d)
save('growl', hp(noise(d), 2500) * (tt / d) ** 2 + np.sin(2 * np.pi * (180 + 300 * tt) * tt) * (tt / d) * 0.4, 0.55)
# player hurt and the lock-on click
d = 0.25; tt = t(d)
save('player_hurt', lp(noise(d), 700) * env(len(tt), 0.001, 0.06) + np.sin(2 * np.pi * 70 * tt) * env(len(tt), 0.001, 0.1), 0.8)
d = 0.12; tt = t(d)
save('lock_on', np.sin(2 * np.pi * 880 * tt) * env(len(tt), 0.001, 0.03) + np.sin(2 * np.pi * 1320 * tt) * env(len(tt), 0.03, 0.04) * 0.6, 0.45)
# perfect dodge: bright reverse shimmer
d = 0.5; tt = t(d)
save('perfect_dodge', sum(np.sin(2 * np.pi * f * tt) for f in [990, 1485, 1980]) * (tt / d) ** 2 * np.exp(-np.maximum(0, tt - 0.4) * 30), 0.6)

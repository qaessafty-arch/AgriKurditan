#!/usr/bin/env python3
"""Synthesises the sounds of Rojan's rides (F47): hooves on hard and soft
ground, the horse's breath, snort and neigh, a whistle, the off-roader's
engine, starter, tyres and clatter, and the eagle's wings and cry.

Like build.py: noise and oscillators only (no samples), fixed seeds, so the
output is reproducible and original. 16-bit mono WAV.
Usage: python3 tools/audiogen/build_rides.py [name ...]
"""
import os, sys, wave
import numpy as np
from scipy.signal import lfilter, butter
SR = 22050
OUT = os.path.join(os.path.dirname(os.path.abspath(__file__)), '../../game/assets/audio')
tt = lambda s: np.arange(int(SR * s)) / SR
def rnd(seed): return np.random.default_rng(seed)
def lp(x, f, o=2): b, a = butter(o, min(.99, f / (SR / 2))); return lfilter(b, a, x)
def hp(x, f, o=2): b, a = butter(o, f / (SR / 2), 'high'); return lfilter(b, a, x)
def bp(x, lo, hi, o=2): b, a = butter(o, [lo / (SR / 2), min(.99, hi / (SR / 2))], 'band'); return lfilter(b, a, x)
def env(t, a, d): return np.clip(t / a, 0, 1) * np.exp(-np.maximum(0, t - a) / d)
def loop(x, fade):
    n = int(SR * fade); h = x[:n].copy(); x = x[n:].copy(); x[-n:] = x[-n:] * np.linspace(1, 0, n) + h * np.linspace(0, 1, n); return x


def save(name, x, gain=.85):
    x = x / (np.max(np.abs(x)) + 1e-9) * gain; e = min(64, len(x) // 8)
    if not name.endswith('_loop'): x[-e:] *= np.linspace(1, 0, e)
    with wave.open(os.path.join(OUT, name + '.wav'), 'wb') as w:
        w.setnchannels(1); w.setsampwidth(2); w.setframerate(SR); w.writeframes((x * 32767).astype(np.int16).tobytes())


def hoof_hard():
    r = rnd(1); t = tt(.16); n = r.normal(0, 1, len(t))
    x = np.sin(2 * np.pi * 620 * t) * env(t, .001, .014) + .7 * np.sin(2 * np.pi * 1130 * t) * env(t, .001, .009)
    x += .9 * np.sin(2 * np.pi * (150 - 200 * t) * t) * env(t, .002, .030) + .5 * bp(n, 900, 4200) * env(t, .0008, .008)
    late = np.roll(x, int(.017 * SR)) * .35; late[:int(.017 * SR)] = 0
    return x + late
def hoof_soft():
    r = rnd(2); t = tt(.22); n = r.normal(0, 1, len(t))
    return 1.2 * np.sin(2 * np.pi * (96 - 130 * t) * t) * env(t, .004, .045) + .8 * lp(n, 420) * env(t, .003, .040) + .16 * bp(n, 1200, 5000) * env(t, .006, .05)
def horse_breath():
    r = rnd(3); t = tt(.42); n = r.normal(0, 1, len(t))
    return bp(n, 500, 2400) * np.sin(np.pi * np.clip(t / .42, 0, 1)) ** 1.6
def horse_snort():
    r = rnd(4); t = tt(.85); n = r.normal(0, 1, len(t))
    fl = .5 + .5 * np.sign(np.sin(2 * np.pi * np.cumsum(34 - 14 * t / .85) / SR)); fl = lp(fl, 260)
    return bp(n, 180, 2600) * (.35 + fl) * env(t, .05, .24) + .5 * lp(n, 300) * fl * env(t, .05, .22)
def horse_neigh():
    r = rnd(5); d = 1.75; t = tt(d); u = t / d
    f = np.interp(u, [0, .08, .2, .45, .7, 1], [620, 980, 1120, 860, 560, 330]); vib = 1 + .055 * np.sin(2 * np.pi * np.cumsum(np.interp(u, [0, .2, 1], [9, 13, 8])) / SR) * np.clip(u * 4, 0, 1)
    ph = 2 * np.pi * np.cumsum(f * vib) / SR; x = sum(np.sin(ph * k + k) / k ** .8 for k in range(1, 9))
    x = bp(x, 450, 3800) + .35 * bp(r.normal(0, 1, len(t)), 700, 4200)
    trem = 1 - .45 * (0.5 + .5 * np.sin(2 * np.pi * np.cumsum(np.interp(u, [0, 1], [12, 9])) / SR)) * np.clip((u - .2) * 3, 0, 1)
    return np.tanh(x * 1.3) * trem * np.interp(u, [0, .05, .5, .85, 1], [0, 1, .85, .35, 0])
def whistle():
    r = rnd(6); d = .75; t = tt(d); u = t / d
    f = np.interp(u, [0, .15, .45, .55, .8, 1], [1500, 2350, 2300, 1700, 2650, 2600])
    a = np.interp(u, [0, .05, .42, .47, .53, .9, 1], [0, 1, .9, .15, 1, .8, 0])
    return (np.sin(2 * np.pi * np.cumsum(f) / SR) + .10 * bp(r.normal(0, 1, len(t)), 1500, 5000)) * a
def saddle_creak():
    r = rnd(7); t = tt(.35); x = np.zeros(len(t))
    for k in range(14):
        i = int((.02 + .3 * (k / 14) ** .8) * SR); e = np.exp(-np.arange(len(t) - i) / SR / .004); x[i:] += e * np.sin(2 * np.pi * (420 + 40 * k) * np.arange(len(t) - i) / SR) * r.uniform(.4, 1)
    return x


def engine_loop():
    """A four-cylinder at 1500 rpm: fifty firings a second, exactly looped."""
    r = rnd(20); n = SR; t = np.arange(n) / SR; x = np.zeros(n)
    amp = [1., .82, .95, .76]; pulse = tt(.05); shape = (np.sin(2 * np.pi * 72 * pulse) + .6 * np.sin(2 * np.pi * 131 * pulse + .4) + .35 * np.sin(2 * np.pi * 227 * pulse)) * np.exp(-pulse / .011)
    for k in range(50):
        i = int(k * n / 50); idx = (i + np.arange(len(shape))) % n; x[idx] += shape * amp[k % 4] * r.uniform(.94, 1.06)
    wh = r.normal(0, 1, n); F = np.fft.rfft(wh); f = np.fft.rfftfreq(n, 1 / SR); F *= np.exp(-((f - 900) / 700) ** 2); hiss = np.fft.irfft(F, n); hiss /= np.abs(hiss).max()
    x += .16 * hiss * (.6 + .4 * np.sin(2 * np.pi * 50 * t)) + .05 * np.sin(2 * np.pi * 612 * t) + .035 * np.sin(2 * np.pi * 1075 * t)
    return np.tanh(x * .9)
def tyres_loop():
    r = rnd(21); n = SR * 2; F = np.fft.rfft(r.normal(0, 1, n)); f = np.fft.rfftfreq(n, 1 / SR); F *= np.exp(-((f - 220) / 260) ** 2) + .25 * np.exp(-((f - 1500) / 1100) ** 2); x = np.fft.irfft(F, n); x /= np.abs(x).max()
    c = np.zeros(n)
    for _ in range(260):                      # stones under the tread
        i = r.integers(0, n); m = 90; c[(i + np.arange(m)) % n] += r.normal(0, 1, m) * np.exp(-np.arange(m) / 16) * r.uniform(.1, .5)
    return x + .45 * c
def engine_start():
    r = rnd(22); t = tt(1.15); crank = np.where(t < .72, 1., 0.) * (.6 + .4 * np.sin(2 * np.pi * 8.5 * t)) * bp(r.normal(0, 1, len(t)), 300, 1900)
    whine = np.sin(2 * np.pi * np.cumsum(340 + 60 * np.sin(2 * np.pi * 8.5 * t)) / SR) * (t < .72) * .5; k = np.clip((t - .66) / .1, 0, 1)
    f = 26 + 34 * np.exp(-np.maximum(0, t - .72) / .25); ph = np.cumsum(f) / SR; fire = np.exp(-(ph % 1) / .22) * np.sin(2 * np.pi * 82 * t) * 2.2
    return lp((crank + whine) * .8 + fire * k, 3000) * np.interp(t, [0, .03, .95, 1.15], [0, 1, .8, 0])
def engine_stop():
    t = tt(.7); f = 50 * np.exp(-t / .3); ph = np.cumsum(f) / SR; return np.exp(-(ph % 1) / .25) * np.sin(2 * np.pi * 70 * t) * np.exp(-t / .28)
def gear_clunk():
    r = rnd(23); t = tt(.16); return np.sin(2 * np.pi * 118 * t) * env(t, .002, .03) + .5 * bp(r.normal(0, 1, len(t)), 500, 2600) * env(t, .001, .012)
def brake_squeal():
    r = rnd(24); t = tt(.8); v = 1 + .01 * np.sin(2 * np.pi * 23 * t); x = np.sin(2 * np.pi * np.cumsum(1780 * v) / SR) + .5 * np.sin(2 * np.pi * np.cumsum(2690 * v) / SR); return (x * .35 + bp(r.normal(0, 1, len(t)), 900, 4000)) * np.sin(np.pi * np.clip(t / .8, 0, 1)) ** .7
def car_thump():
    r = rnd(25); t = tt(.3); return 1.3 * np.sin(2 * np.pi * (78 - 90 * t) * t) * env(t, .003, .06) + .4 * lp(r.normal(0, 1, len(t)), 700) * env(t, .002, .05) + .2 * np.sin(2 * np.pi * 460 * t) * env(t, .002, .03)
def car_crash():
    r = rnd(26); t = tt(1.0); n = r.normal(0, 1, len(t)); x = 1.2 * lp(n, 500) * env(t, .002, .10) + .8 * bp(n, 700, 5200) * env(t, .002, .07)
    for f in (310, 487, 733, 1190, 1660, 2350): x += .28 * np.sin(2 * np.pi * f * t + r.uniform(0, 6)) * env(t, .002, r.uniform(.05, .16))
    for _ in range(26): i = int(r.uniform(.12, .7) * SR); m = min(500, len(t) - i); x[i:i + m] += .3 * np.sin(2 * np.pi * r.uniform(2500, 6500) * np.arange(m) / SR) * np.exp(-np.arange(m) / 90)
    return np.tanh(x)
def car_door():
    r = rnd(27); t = tt(.28); return np.sin(2 * np.pi * 96 * t) * env(t, .002, .05) + .7 * bp(r.normal(0, 1, len(t)), 250, 1800) * env(t, .001, .025) + .3 * np.roll(np.sin(2 * np.pi * 900 * t) * env(t, .001, .008), int(.03 * SR))
def wing_flap():
    r = rnd(30); t = tt(.62); n = r.normal(0, 1, len(t)); u = t / .62; e = np.sin(np.pi * np.clip(u / .8, 0, 1)) ** 2.2
    return lp(n, 480) * e + .22 * bp(n, 700, 2800) * np.roll(e, int(.05 * SR)) + .5 * np.sin(2 * np.pi * 46 * t) * e
def eagle_cry():
    """Falling, broken whistles, as a large raptor's."""
    r = rnd(31); d = 1.7; t = tt(d); x = np.zeros(len(t))
    for i, (s, l, f0, f1) in enumerate(((.0, .52, 2900, 2050), (.58, .34, 2700, 2100), (.98, .30, 2600, 1980), (1.33, .26, 2450, 1900))):
        m = (t >= s) & (t < s + l); u = (t[m] - s) / l; f = f0 + (f1 - f0) * u + 160 * np.sin(np.pi * np.clip(u * 3, 0, 1)); ph = 2 * np.pi * np.cumsum(f) / SR
        x[m] += (np.sin(ph) + .55 * np.sin(2 * ph + .4) + .25 * np.sin(3 * ph) + .5 * np.sin(ph * .5) * (u > .3) + .25 * r.normal(0, 1, m.sum())) * np.sin(np.pi * np.clip(u, 0, 1)) ** .5 * (1 - .12 * i)
    return bp(np.tanh(x), 700, 7000)


ALL = [hoof_hard, hoof_soft, horse_breath, horse_snort, horse_neigh, whistle, saddle_creak, engine_loop, tyres_loop, engine_start, engine_stop,
       gear_clunk, brake_squeal, car_thump, car_crash, car_door, wing_flap, eagle_cry]
if __name__ == '__main__':
    for f in ALL:
        if len(sys.argv) < 2 or f.__name__ in sys.argv[1:]: save(f.__name__, f())

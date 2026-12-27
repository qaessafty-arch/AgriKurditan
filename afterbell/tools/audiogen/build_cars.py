#!/usr/bin/env python3
"""The sounds of Rojan's vehicles. Engines are reckoned firing by firing:
each cylinder's pulse, never twice the same, goes down an exhaust pipe that
answers; intake breath, valves and, for the truck, diesel knock are laid on.
Ground under the tyres is grains of what is there. The skid is a recording
(CC0, docs/ASSETS.md). Fixed seeds.

Usage: python3 build_cars.py RECORDINGS [name ...]
"""
import sys
import soundfile as sf
from feel_lib import *

def engine(rpm, load, dur, seed, diesel=False, loop=False):
    """rpm, load: numbers or arrays over the time. Four cylinders."""
    n = int(dur * SR); t = np.arange(n) / SR; rpm = np.broadcast_to(np.asarray(rpm, float), n); load = np.broadcast_to(np.asarray(load, float), n); r = rnd(seed)
    ph = np.cumsum(rpm / 60 * 2 / SR); fire = np.flatnonzero(np.diff(np.floor(ph), prepend=-1) > 0)
    if loop: fire = np.round(np.arange(int(round(dur * rpm[0] / 30))) * SR * 30 / rpm[0]).astype(int)
    each = 1 + np.array([0, -.10, .05, -.16]); x = np.zeros(2 * n + SR); tick = np.zeros_like(x); air = np.zeros_like(x); T = tt(.06)
    for lap in range(2 if loop else 1):
        rr = rnd(seed + 1)
        for i, f in enumerate(fire):
            L = load[min(f, n - 1)]; g = each[i % 4] * rr.uniform(1 - .10 - .10 * (1 - L), 1.06); w = .0035 + .0030 * (1 - L); s = f + lap * n
            p = (np.exp(-T / w) - np.exp(-T / (w * .22))) * g * (.45 + .55 * L); x[s:s + len(p)] += p
            q = rr.normal(0, 1, 500) * np.exp(-np.arange(500) / 130); air[s:s + 500] += q * (.05 + .10 * L)
            if diesel:
                k = np.arange(420) / SR; knock = sum(np.sin(2 * np.pi * h * k + rr.uniform(0, 6)) * np.exp(-k / d) for h, d in ((1180, .0030), (1890, .0022), (2950, .0014), (4300, .0009))); tick[s:s + 420] += knock * g * (.16 + .10 * L) * rr.uniform(.7, 1.15)
            for o in (.31, .78):                         # valves
                j = s + int(o * SR * 30 / max(rpm[min(f, n - 1)], 200)); k = np.arange(120) / SR; tick[j:j + 120] += .035 * np.sin(2 * np.pi * 3400 * k) * np.exp(-k / .0009) * rr.uniform(.5, 1)
    # the pipe: pressure runs down it, comes back turned over and duller
    d = int(SR * (.0118 if diesel else .0091)); y = np.zeros_like(x); m = 0.0; back = np.zeros(d); a = .42
    for b in range(0, len(x), d):
        seg = x[b:b + d]; e = back[:len(seg)]; out = seg - .56 * e; y[b:b + len(seg)] = out
        back = np.zeros(d); back[:len(seg)] = np.convolve(out, [.25, .5, .25], 'same')
    y = y - lp(y, 24); y = np.tanh(y * (1.1 + 1.5 * (load.mean()))) + lp(hp(air, 350), 3800) + tick
    # a small speaker carries nothing under 150: the low end down, the growl up
    y = .42 * y + 1.5 * bp(y, 150, 420) + 2.2 * bp(y, 420, 1500) + 2.0 * hp(y, 1500)
    y = lp(y, (3400 if diesel else 2600) if load.max() < .3 else (5200 if diesel else 6200))
    return y[n:2 * n] if loop else y[:n]

def engine_pull_loop(): return engine(1800, 1., 2., 11, loop=True)
def engine_coast_loop(): return engine(1800, .12, 2., 12, loop=True)
def diesel_pull_loop(): return engine(1200, 1., 2.5, 21, True, True)
def diesel_coast_loop(): return engine(1200, .15, 2.5, 22, True, True)
def _start(idle, diesel, crank_s, dur, seed):
    t = tt(dur); r = rnd(seed); c = crank_s
    turn = .55 + .45 * np.sin(2 * np.pi * (7.0 if diesel else 9.0) * t); on = np.clip((c - t) / .04, 0, 1) * np.clip(t / .02, 0, 1)
    f = (290 if diesel else 380) * (1 + .10 * turn); wh = sum(np.sin(2 * np.pi * k * np.cumsum(f) / SR) / k for k in (1, 2, 3, 5)); starter = (wh * .32 + .5 * bp(r.normal(0, 1, len(t)), 500, 3200)) * (.45 + .55 * turn) * on
    rpm = np.interp(t, [0, c - .02, c + .16, c + .55, dur], [200, 220, idle * 2.05, idle * 1.12, idle]); load = np.interp(t, [0, c, c + .2, c + .6, dur], [0, .5, 1, .3, .2])
    run = engine(rpm, load, dur, seed + 3, diesel) * np.clip((t - c + .08) / .1, 0, 1)
    x = .30 * starter + run; at(x, np.sin(2 * np.pi * 150 * tt(.05)) * np.exp(-tt(.05) / .01), .005, .5); return x * np.interp(t, [0, dur - .25, dur], [1, .8, 0])
def engine_start(): return _start(820, False, .62, 1.5, 31)
def diesel_start(): return _start(650, True, .85, 1.7, 41)
def _stop(idle, diesel, dur, seed):
    t = tt(dur); x = engine(np.maximum(60, idle * (1 - (t / (dur * .75)) ** 1.4)), .15, dur, seed, diesel) * np.interp(t, [0, dur * .6, dur], [1, .7, 0]); at(x, bp(rnd(seed).normal(0, 1, int(.2 * SR)), 200, 900) * np.exp(-tt(.2) / .05), dur * .72, .12); return x
def engine_stop(): return _stop(820, False, .8, 51)
def diesel_stop(): return _stop(650, True, 1.1, 61)

def grains(dur, per_s, seed, make):
    n = int(dur * SR); x = np.zeros(n); r = rnd(seed)
    for _ in range(int(per_s * dur)):
        g = make(r); i = r.integers(0, n); idx = (i + np.arange(len(g))) % n; x[idx] += g
    return x
def _bed(dur, seed, shape):
    n = int(dur * SR); F = np.fft.rfft(rnd(seed).normal(0, 1, n)) * shape(np.fft.rfftfreq(n, 1 / SR)); return norm(np.fft.irfft(F, n))
def _stone(lo, hi, d):
    def f(r): m = int(d * 6 * SR); k = np.arange(m) / SR; return (np.sin(2 * np.pi * r.uniform(lo, hi) * k) * .6 + r.normal(0, .5, m)) * np.exp(-k / (d * r.uniform(.5, 1.5))) * r.uniform(.05, 1) ** 2
    return f
def _swell(dur, seed, few):
    """slow uneven loudness that loops"""
    n = int(dur * SR); F = np.zeros(n // 2 + 1, complex); r = rnd(seed); F[1:few] = r.normal(0, 1, few - 1) + 1j * r.normal(0, 1, few - 1); return .5 + .5 * norm(np.fft.irfft(F, n))
def tyres_dirt_loop(): return _bed(3, 71, lambda f: np.exp(-((f - 150) / 170) ** 2) + .30 * np.exp(-((f - 800) / 700) ** 2) + .06 * (f < 5000)) * (.7 + .3 * _swell(3, 72, 24)) + .55 * norm(grains(3, 260, 73, _stone(900, 3800, .0016)))
def tyres_gravel_loop(): return .6 * _bed(3, 74, lambda f: np.exp(-((f - 260) / 260) ** 2) + .35 * np.exp(-((f - 1900) / 1300) ** 2)) + .95 * norm(grains(3, 620, 75, _stone(1100, 5200, .0022)))
def tyres_mud_loop():
    def pop(r): m = int(.09 * SR); k = np.arange(m) / SR; f = r.uniform(160, 420); return np.sin(2 * np.pi * (f * k + f * 5 * k * k)) * np.exp(-k / .02) * np.clip(k / .004, 0, 1) * r.uniform(.2, 1)
    return .8 * _bed(3, 76, lambda f: np.exp(-((f - 200) / 220) ** 2) + .22 * np.exp(-((f - 1300) / 900) ** 2)) * (.35 + .65 * _swell(3, 77, 40)) + .75 * norm(grains(3, 46, 78, pop)) + .3 * norm(grains(3, 120, 79, _stone(700, 2200, .004)))
def tyres_snow_loop(): return .5 * _bed(3, 80, lambda f: np.exp(-((f - 320) / 330) ** 2)) + .9 * norm(bp(grains(3, 900, 81, _stone(1500, 4200, .0011)), 900, 6500)) * (.5 + .5 * _swell(3, 82, 60))
def tyres_water_loop():
    def drop(r): m = int(.05 * SR); k = np.arange(m) / SR; f = r.uniform(500, 1500); return np.sin(2 * np.pi * (f * k + f * 6 * k * k)) * np.exp(-k / .011) * r.uniform(.1, .8)
    return .9 * _bed(3, 83, lambda f: np.exp(-((f - 700) / 900) ** 2) + .45 * np.exp(-((f - 3600) / 2600) ** 2)) * (.45 + .55 * _swell(3, 84, 34)) + .5 * norm(grains(3, 130, 85, drop))
def skid_loop():
    x, r = sf.read(sys.argv[1] + '/freesound/tire_skid-4.mp3'); x = x.mean(1) if x.ndim > 1 else x; x = resample_poly(x, SR, r); x = x[int(2.35 * SR):int(4.45 * SR)]
    e = np.sqrt(np.convolve(x ** 2, np.ones(3200) / 3200, 'same')); return seam(x / (e + .1 * e.max()), .3)

ALL = [engine_pull_loop, engine_coast_loop, diesel_pull_loop, diesel_coast_loop, engine_start, diesel_start, engine_stop, diesel_stop, tyres_dirt_loop, tyres_gravel_loop, tyres_mud_loop, tyres_snow_loop, tyres_water_loop, skid_loop]
if __name__ == '__main__':
    for f in ALL:
        if len(sys.argv) < 3 or f.__name__ in sys.argv[2:]: save(f.__name__, f(), .85)

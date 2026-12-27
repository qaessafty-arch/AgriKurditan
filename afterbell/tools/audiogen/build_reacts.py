#!/usr/bin/env python3
"""Synthesises the sounds of the world answering: a vehicle's horn, a tyre
letting go, a round on sheet steel, a hammer on wood, a chisel on stone, a
spade in earth, a bush pushed through.

Like build.py: noise and oscillators only (no samples), fixed seeds, so the
output is reproducible and original. 16-bit mono WAV.
Usage: python3 tools/audiogen/build_reacts.py [name ...]
"""
import sys
import numpy as np
from build_rides import SR, bp, env, hp, lp, rnd, save, tt


def car_horn():
    """Two reeds a third apart, a little rough, as an old off-roader's."""
    t = tt(.62); x = np.zeros(len(t))
    for f, a in ((405, 1.), (512, .85)):
        wob = f * (1 + .004 * np.sin(2 * np.pi * 31 * t)); ph = 2 * np.pi * np.cumsum(wob) / SR
        x += a * sum(np.sin(ph * k + .3 * k) / k ** .75 for k in range(1, 10))
    x = np.tanh(bp(x, 330, 4200) * .5)
    return x * np.interp(t, [0, .015, .05, .5, .62], [0, .8, 1, .95, 0])
def tyre_burst():
    r = rnd(41); t = tt(1.5); n = r.normal(0, 1, len(t))
    pop = 1.6 * lp(n, 900) * env(t, .001, .022) + .9 * np.sin(2 * np.pi * (120 - 60 * t) * t) * env(t, .001, .05)
    hiss = hp(n, 2400) * np.interp(t, [0, .03, .1, 1.5], [0, .55, .4, 0]) * (1 + .25 * np.sin(2 * np.pi * 27 * t))
    return pop + .5 * hiss
def impact_metal():
    r = rnd(42); t = tt(.42); n = r.normal(0, 1, len(t)); x = .9 * bp(n, 1200, 7000) * env(t, .0006, .006) + .5 * np.sin(2 * np.pi * 210 * t) * env(t, .001, .03)
    for f in (1130, 1870, 2740, 3910, 5230): x += .30 * np.sin(2 * np.pi * f * t + r.uniform(0, 6)) * env(t, .0008, r.uniform(.025, .09))
    return np.tanh(x)
def hammer_wood():
    r = rnd(43); t = tt(.24); n = r.normal(0, 1, len(t))
    x = np.sin(2 * np.pi * 245 * t) * env(t, .001, .03) + .7 * np.sin(2 * np.pi * 530 * t) * env(t, .001, .016) + .5 * np.sin(2 * np.pi * 112 * t) * env(t, .002, .045)
    return x + .55 * bp(n, 700, 4200) * env(t, .0006, .007)
def chisel_stone():
    r = rnd(44); t = tt(.26); n = r.normal(0, 1, len(t)); x = .8 * bp(n, 1500, 8000) * env(t, .0005, .006)
    for f in (2150, 3340, 4680): x += .35 * np.sin(2 * np.pi * f * t) * env(t, .0006, r.uniform(.012, .035))
    for _ in range(9): i = int(r.uniform(.04, .2) * SR); m = min(160, len(t) - i); x[i:i + m] += .16 * r.normal(0, 1, m) * np.exp(-np.arange(m) / 24)
    return x
def spade_earth():
    r = rnd(45); t = tt(.5); n = r.normal(0, 1, len(t))
    cut = bp(n, 500, 3200) * np.interp(t, [0, .02, .13, .2], [0, 1, .5, 0]); fall = lp(r.normal(0, 1, len(t)), 700) * np.interp(t, [0, .24, .3, .5], [0, 0, 1, 0])
    grit = bp(r.normal(0, 1, len(t)), 1800, 6000) * (r.random(len(t)) > .985) * np.interp(t, [0, .05, .5], [0, 2.5, 0])
    return cut + .9 * fall + grit
def bush_push():
    r = rnd(46); t = tt(.7); n = r.normal(0, 1, len(t)); x = hp(n, 1700) * np.sin(np.pi * np.clip(t / .7, 0, 1)) ** 1.3 * .5
    for _ in range(46): i = int(r.uniform(.03, .6) * SR); m = min(300, len(t) - i); x[i:i + m] += r.uniform(.2, .7) * bp(r.normal(0, 1, m), 900, 6500) * np.exp(-np.arange(m) / 50)
    return x


ALL = [car_horn, tyre_burst, impact_metal, hammer_wood, chisel_stone, spade_earth, bush_push]
if __name__ == '__main__':
    for f in ALL:
        if len(sys.argv) < 2 or f.__name__ in sys.argv[1:]: save(f.__name__, f())

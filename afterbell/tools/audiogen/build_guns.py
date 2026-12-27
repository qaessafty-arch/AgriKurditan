#!/usr/bin/env python3
"""The sounds of Rojan's guns, from real recordings (CC0; docs/ASSETS.md):
each gun's report near by (two takes) and far off, the parts of loading it,
and spent brass. The recordings are dry and close; the muzzle blast's low
push, the ground's reflection and the mountains' answer are added here.

Usage: python3 build_guns.py RECORDINGS   (folder with opengameart/,
freesound/ and rpg-audio/ from the npm package game-sound-effects)
"""
import sys
import soundfile as sf
from feel_lib import *

SRC = sys.argv[1]
def rec(name, a=0.0, b=None):
    x, r = sf.read('%s/%s.mp3' % (SRC, name)); x = x.mean(1) if x.ndim > 1 else x
    x = x[int(a * r):int(b * r) if b else None]; return resample_poly(x, SR, r) if r != SR else x
def shots(name):
    """The single shots of a recording, each from just before its crack."""
    x = rec(name); e = np.abs(x); out = []; i = 0; top = e.max()
    while i < len(x):
        k = np.argmax(e[i:] > top * .30)
        if e[i + k] <= top * .30: break
        s = max(0, i + k - int(.002 * SR)); nxt = i + k + int(.18 * SR)
        m = np.argmax(e[nxt:] > top * .30) if nxt < len(x) else 0
        end = nxt + m - int(.004 * SR) if m > 0 else len(x)
        if end - s > .1 * SR: out.append(x[s:end])
        i = nxt
    return out

# recording, its pitch, blast ms, low push Hz and share, crack, tail share
GUNS = {
    'rifle':     ('opengameart/gunshot-1', .86, 3.4, 52, .95, 1.0, .85),
    'automatic': ('opengameart/gunshot-1', 1.04, 2.5, 66, .75, 1.0, .62),
    'carbine':   ('opengameart/gunshot-3', .92, 2.8, 60, .80, 1.0, .70),
    'shotgun':   ('opengameart/gunshot-4', .72, 4.6, 41, 1.15, .55, .90),
    'sidearm':   ('opengameart/gunshot-2', 1.0, 1.7, 92, .55, .8, .42),
    'compact':   ('opengameart/gunshot-2', 1.16, 1.4, 108, .45, .75, .34),
    'revolver':  ('opengameart/gunshot-3', .80, 2.3, 74, .75, .9, .55),
}
WALLS = ((.21, .55), (.38, .42), (.61, .36), (.97, .24), (1.42, .15))   # the valley's answers: seconds, share

def blast(ms, r):
    """The pressure wave of the muzzle: up at once, under zero, back."""
    t = tt(.05); d = ms / 1000; return (1 - t / d) * np.exp(-t / d)
def valley(x, r, dull, long):
    out = np.zeros(int(long * SR)); n = r.normal(0, 1, len(out)); t = tt(long)[:len(out)]
    out += .10 * lp(n, dull * .8) * np.exp(-t / (long * .22)) * np.clip(t / .05, 0, 1)
    for k, (s, g) in enumerate(WALLS):
        y = lp(x, dull / (1 + .5 * k)); smear = np.convolve(y, np.exp(-tt(.05) / .016) * r.normal(0, 1, int(.05 * SR)), 'full'); at(out, norm(smear), s * r.uniform(.94, 1.06), g * .32)
    return out

def report(gun, take):
    name, k, ms, low, push, crack, tail = GUNS[gun]; r = rnd(hash_of(gun) + take); all_ = shots(name)
    one = norm(pitch(all_[(take * 2 + (1 if gun in ('automatic', 'compact') else 0)) % len(all_)], k * (1 + .02 * take)))
    x = np.zeros(int(1.9 * SR)); t = tt(.35)
    at(x, one, 0, 1.0)
    at(x, hp(one, 1400), 0, 1.5 * crack)
    at(x, bp(one, 350, 1400), .001, .9)                  # the body of it, what a small speaker carries
    at(x, bp(r.normal(0, 1, int(.12 * SR)), 500, 4200) * np.exp(-tt(.12) / .022), .001, .30)   # gas
    at(x, norm(blast(ms, r)), .0015, .9)
    at(x, np.sin(2 * np.pi * low * t * (1 + .5 * np.exp(-t / .02))) * np.exp(-t / .038) * np.clip(t / .003, 0, 1), .002, .55 * push)
    at(x, lp(one, 2600), .0075, .38)                      # off the ground
    x = np.tanh(hp(x, 38) * 1.25)
    v = valley(one, r, 1500, 1.9); x += tail * v[:len(x)]
    return x
def far(gun):
    """From some hundreds of metres: no crack, a thud and the hills."""
    name, k, ms, low, push, crack, tail = GUNS[gun]; r = rnd(hash_of(gun) + 50); one = norm(pitch(shots(name)[0], k * .9))
    x = np.zeros(int(2.8 * SR)); t = tt(.5)
    at(x, lp(one, 1100, 3), 0, 1.0); at(x, np.sin(2 * np.pi * low * t) * np.exp(-t / .12) * np.clip(t / .006, 0, 1), 0, .8 * push)
    at(x, lp(one, 700), .055, .5); v = valley(one, r, 760, 2.8); x[:len(v)] += 1.25 * tail * v
    return lp(x, 1900)
def hash_of(s): return sum(ord(c) * 31 ** i for i, c in enumerate(s)) % 100000

R = 'opengameart/reload-'
def parts():
    knock = lambda x, f, g: np.pad(x, (0, int(.05 * SR))) + g * np.sin(2 * np.pi * f * tt(len(x) / SR + .05)[:len(x) + int(.05 * SR)]) * np.exp(-tt(len(x) / SR + .05)[:len(x) + int(.05 * SR)] / .02)
    r2, r4, r1, r3 = rec(R + '2'), rec(R + '4'), rec(R + '1'), rec(R + '3'); cut = lambda x, a, b: norm(x[int(a * SR):int(b * SR)])
    save('mag_out', knock(cut(r2, .895, 1.05), 210, .15), .6)
    save('mag_in', knock(cut(r2, 1.12, 1.33), 150, .35), .75)
    save('bolt_back', knock(cut(r4, .03, .175), 260, .12), .62)
    save('bolt_home', knock(cut(r4, .175, .42), 170, .30), .75)
    save('slide_rack', cut(r1, 0, .47), .6)
    save('cylinder', knock(cut(r3, .02, .15), 330, .10), .55)
    save('round_in', knock(norm(pitch(cut(r3, .06, .15), 1.25)), 420, .08), .42)
    l1, l2 = rec('opengameart/lever-1'), rec('opengameart/lever-2')
    save('break_open', knock(norm(pitch(l1, .72)), 130, .30), .65); save('break_shut', knock(norm(pitch(l2, .62)), 105, .55), .8)
    save('gun_dry', norm(pitch(cut(r3, .066, .15), .92)), .4)
def brass():
    x = rec('freesound/casing-1'); e = np.abs(hp(x, 1500)); hits = []; i = 0
    while i < len(x):
        k = np.argmax(e[i:] > e.max() * .16)
        if e[i + k] <= e.max() * .16: break
        hits.append(i + k); i += k + int(.10 * SR)
    hits = sorted(hits, key=lambda h: -e[h:h + 400].max())[:3]
    for n, h in enumerate(hits):
        y = np.zeros(int(.42 * SR)); s = x[max(0, h - 40):h + int(.16 * SR)] * np.exp(-tt(.17)[:len(x[max(0, h - 40):h + int(.16 * SR)])] / .05); s = norm(s)
        at(y, s, 0, 1); at(y, pitch(s, 1.05), .115, .45); at(y, pitch(s, .97), .185, .22); at(y, pitch(s, 1.1), .228, .1)
        save('casing_%d' % n, hp(y, 900), .5)

if __name__ == '__main__':
    for g in GUNS:
        for n in range(2): save('shot_%s_%d' % (g, n), report(g, n), .95, .25)
    for g in ('rifle', 'automatic', 'shotgun', 'sidearm'): save('shot_%s_far' % g, far(g), .85, .5)
    parts(); brass()

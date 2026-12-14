#!/usr/bin/env python3
"""Synthesises the campaign's sounds: sword and power effects, enemy and
boss cues, UI stingers, one ambience loop per dimension and two music
loops (combat, boss).

Like build.py, everything comes from noise and oscillators (no samples),
seeded so the output is reproducible; numpy only. Filters run in the
frequency domain so the long loops stay fast.
Usage: python3 tools/audiogen/build_campaign.py
"""
import numpy as np, wave, os

SR = 22050
OUT = os.path.join(os.path.dirname(__file__), '../../game/assets/audio')
rng = np.random.default_rng(1207)


def t(sec): return np.arange(int(SR * sec)) / SR
def noise(sec): return rng.uniform(-1, 1, int(SR * sec))


def env(n, a=0.005, r=0.2):
    x = np.arange(n) / SR
    return np.minimum(1, x / max(a, 1e-4)) * np.exp(-np.maximum(0, x - a) / max(r, 1e-4))


def _shape(x, gain_fn):
    n = len(x)
    f = np.fft.rfftfreq(n, 1 / SR)
    return np.fft.irfft(np.fft.rfft(x) * gain_fn(f), n)


def lp(x, cutoff, order=2): return _shape(x, lambda f: 1 / np.sqrt(1 + (f / cutoff) ** (2 * order)))
def hp(x, cutoff, order=2): return _shape(x, lambda f: 1 / np.sqrt(1 + (cutoff / np.maximum(f, 1e-3)) ** (2 * order)))
def bp(x, lo, hi): return hp(lp(x, hi), lo)


def sweep(f0, f1, sec, curve=1.0):
    tt = t(sec)
    f = f0 + (f1 - f0) * (tt / sec) ** curve
    return np.sin(2 * np.pi * np.cumsum(f) / SR)


def tone(freq, sec, harm=(1.0,), phase_mod=0.0):
    tt = t(sec)
    return sum(a * np.sin(2 * np.pi * freq * (i + 1) * tt + phase_mod) for i, a in enumerate(harm))


def bell(freq, sec, decay=1.5):
    """Inharmonic struck-bell partials."""
    tt = t(sec)
    parts = [(0.5, 0.6, 1.2), (1.0, 1.0, 1.0), (1.19, 0.5, 0.8), (1.56, 0.35, 0.6), (2.0, 0.4, 0.5), (2.51, 0.25, 0.4), (3.0, 0.15, 0.3)]
    return sum(a * np.sin(2 * np.pi * freq * r * tt) * np.exp(-tt / (decay * d)) for r, a, d in parts)


def reverb(x, sec=1.2, mix=0.35):
    n = int(SR * sec)
    ir = rng.uniform(-1, 1, n) * np.exp(-np.arange(n) / (n / 5))
    ir = lp(ir, 3500)
    wet = np.fft.irfft(np.fft.rfft(np.pad(x, (0, n))) * np.fft.rfft(np.pad(ir, (0, len(x)))), len(x) + n)
    wet = wet / (np.max(np.abs(wet)) + 1e-9) * np.max(np.abs(x))
    out = np.pad(x, (0, n)) * (1 - mix) + wet * mix
    return out


def save(name, x, gain=0.9):
    x = np.asarray(x, dtype=float)
    x = x / (np.max(np.abs(x)) + 1e-9) * gain
    d = (np.clip(x, -1, 1) * 32767).astype(np.int16)
    with wave.open(os.path.join(OUT, name + '.wav'), 'wb') as w:
        w.setnchannels(1); w.setsampwidth(2); w.setframerate(SR); w.writeframes(d.tobytes())


def loopify(x, fade=0.5):
    n = int(SR * fade); head = x[:n].copy(); x = x[n:].copy()
    x[-n:] = x[-n:] * np.linspace(1, 0, n) + head * np.linspace(0, 1, n)
    return x


def place(buf, clip, at):
    i = int(at * SR) % len(buf)
    end = min(len(buf), i + len(clip))
    buf[i:end] += clip[:end - i]
    rest = len(clip) - (end - i)
    if rest > 0:   # wrap so loops stay seamless
        buf[:rest] += clip[end - i:]


os.makedirs(OUT, exist_ok=True)

# ---------------------------------------------------------------- swords
for i, (lo, hi, d) in enumerate([(900, 4200, 0.28), (700, 3600, 0.3), (500, 3000, 0.42)]):
    tt = t(d)
    shape = np.sin(np.pi * np.clip(tt / d, 0, 1)) ** 1.5
    air = bp(noise(d), lo, hi) * shape
    ring = np.sin(2 * np.pi * (2400 - i * 300) * tt) * env(len(tt), 0.08, 0.12) * 0.12
    save(f'sword_swing_{i}', air + ring, 0.75)

d = 0.45; tt = t(d)
clang = bell(1350, d, 0.12) * 0.6 + bell(2140, d, 0.07) * 0.3
crack = hp(noise(d), 2500) * env(len(tt), 0.001, 0.02)
body = sweep(220, 70, d) * env(len(tt), 0.001, 0.06)
save('sword_hit', crack * 1.2 + clang + body * 0.8, 0.85)

# ---------------------------------------------------------------- enemies
d = 0.35; tt = t(d)
save('bolt_fire', sweep(1400, 380, d, 0.6) * env(len(tt), 0.005, 0.12) + bp(noise(d), 1500, 5000) * env(len(tt), 0.002, 0.05) * 0.5, 0.65)
d = 0.4; tt = t(d)
save('bolt_hit', bp(noise(d), 600, 4000) * env(len(tt), 0.001, 0.07) + sweep(500, 120, d) * env(len(tt), 0.001, 0.1) * 0.6, 0.7)
d = 1.0; tt = t(d)
save('slam', reverb(lp(noise(d), 260) * env(len(tt), 0.002, 0.25) * 3 + sweep(110, 32, d) * env(len(tt), 0.002, 0.35) * 1.4
                    + bp(noise(d), 800, 3000) * env(len(tt), 0.001, 0.05) * 0.5, 0.6, 0.25), 0.9)
d = 2.2; tt = t(d)
growl = sum(np.sin(2 * np.pi * f * tt + 3 * np.sin(2 * np.pi * 31 * tt)) for f in [62, 93, 124]) / 3
roar = (growl + bp(noise(d), 180, 1400) * 0.9) * np.minimum(1, tt / 0.25) * np.exp(-np.maximum(0, tt - 0.8) * 2.2)
save('boss_roar', reverb(roar, 1.0, 0.3), 0.9)
d = 0.6; tt = t(d)
save('spawn', sweep(90, 600, d, 2) * np.minimum(1, tt / 0.4) * np.exp(-np.maximum(0, tt - 0.45) * 20)
     + bp(noise(d), 1200, 6000) * (tt / d) ** 3 * 0.6, 0.6)

# ---------------------------------------------------------------- powers
d = 0.7; tt = t(d)
save('crescent', reverb(bp(noise(d), 700, 5000) * np.sin(np.pi * tt / d) ** 2 + sweep(600, 2200, d) * env(len(tt), 0.05, 0.3) * 0.35, 0.6, 0.3), 0.8)
d = 0.8; tt = t(d)
creak = np.sign(np.sin(2 * np.pi * (40 + 25 * tt) * tt)) * env(len(tt), 0.01, 0.4)
save('root', lp(creak, 900) * 0.6 + lp(noise(d), 300) * env(len(tt), 0.005, 0.3) * 1.5, 0.75)
d = 0.5; tt = t(d)
save('dash', bp(noise(d), 300, 3500) * env(len(tt), 0.01, 0.15) + sweep(300, 90, d) * env(len(tt), 0.002, 0.2) * 0.6, 0.75)
d = 1.0; tt = t(d)
fire = bp(noise(d), 200, 2500) * (0.6 + 0.4 * np.abs(np.sin(2 * np.pi * 9 * tt)))
save('ward', reverb(fire * env(len(tt), 0.05, 0.5) + sweep(150, 420, d) * env(len(tt), 0.05, 0.4) * 0.5, 0.6, 0.3), 0.75)
d = 1.1; tt = t(d)
save('flare', reverb(bell(880, d, 0.6) * 0.5 + bp(noise(d), 2000, 8000) * env(len(tt), 0.002, 0.2), 0.9, 0.35), 0.8)
d = 1.6; tt = t(d)
pad = sum(np.sin(2 * np.pi * f * tt) for f in [196, 233.1, 293.7]) / 3
save('stillness', reverb(sweep(1800, 200, d, 0.5) * env(len(tt), 0.002, 0.3) * 0.5 + pad * np.minimum(1, tt / 0.2) * np.exp(-tt * 1.4), 1.4, 0.45), 0.7)
d = 1.0; tt = t(d)
glass = sum(np.sin(2 * np.pi * f * tt) * np.exp(-tt * k) for f, k in [(1568, 3), (2093, 4), (2637, 5), (3136, 6)]) / 4
save('mirror', reverb(glass * np.minimum(1, tt / 0.02) + sweep(400, 1600, d) * env(len(tt), 0.2, 0.1) * 0.2, 0.8, 0.4), 0.7)
d = 0.9; tt = t(d)
shards = np.zeros(len(tt))
for k in range(14):
    f = rng.uniform(2500, 7000); at = rng.uniform(0, 0.25)
    ding = np.sin(2 * np.pi * f * t(0.4)) * np.exp(-t(0.4) * rng.uniform(10, 25))
    place(shards, ding * rng.uniform(0.3, 1), at)
save('glass_shatter', hp(noise(d), 2500) * env(len(tt), 0.001, 0.08) * 1.5 + shards, 0.85)
d = 2.4; tt = t(d)
crackle = hp(noise(d), 1500) * (rng.random(len(tt)) > 0.6) * env(len(tt), 0.001, 0.12) * 2
boom = lp(noise(d), 160) * np.minimum(1, np.maximum(0, tt - 0.05) / 0.08) * np.exp(-np.maximum(0, tt - 0.13) * 1.6) * 4
save('lightning', reverb(crackle + boom, 1.4, 0.3), 0.95)
d = 4.5; tt = t(d)
toll = bell(98, d, 2.2) * 1.0 + bell(196, d, 1.6) * 0.5 + lp(noise(d), 80) * env(len(tt), 0.01, 0.5) * 2
save('toll', reverb(toll, 2.0, 0.4), 0.95)

# ---------------------------------------------------------------- world and UI
d = 0.5; tt = t(d)
pk = np.zeros(len(tt))
for k, f in enumerate([880, 1108.7, 1318.5]):
    place(pk, np.sin(2 * np.pi * f * t(0.3)) * env(int(SR * 0.3), 0.002, 0.1), k * 0.06)
save('pickup', pk, 0.55)
d = 1.8; tt = t(d)
save('gate', reverb(bell(220, d, 0.8) * 0.6 + lp(noise(d), 200) * env(len(tt), 0.01, 0.4) * 1.5 + sweep(60, 140, d) * env(len(tt), 0.2, 0.6) * 0.4, 1.0, 0.3), 0.8)
d = 1.6; tt = t(d)
lvl = np.zeros(len(tt))
for k, f in enumerate([523.3, 659.3, 784.0, 1046.5]):
    place(lvl, bell(f, 1.0, 0.35) * 0.5, k * 0.09)
save('level_up', reverb(lvl, 1.0, 0.35), 0.75)
d = 0.9; tt = t(d)
save('unlock', reverb(bell(659.3, d, 0.3) * 0.5 + bell(987.8, d, 0.3) * 0.4 + hp(noise(d), 3000) * env(len(tt), 0.001, 0.03) * 0.4, 0.7, 0.3), 0.7)
d = 3.2; tt = t(d)
fan = np.zeros(len(tt))
for k, (f, at) in enumerate([(196, 0), (293.7, 0.25), (392, 0.5), (587.3, 0.85)]):
    place(fan, bell(f, 2.0, 0.9) * (0.6 if k < 3 else 0.9), at)
brass = sum(np.sin(2 * np.pi * f * tt) * (1 / (i + 1)) for i, f in enumerate([98, 196, 294, 392])) * np.minimum(1, tt / 0.6) * np.exp(-tt * 0.7) * 0.4
save('chapter_fanfare', reverb(fan + brass, 1.6, 0.4), 0.85)
d = 0.06; tt = t(d)
save('dialogue_blip', np.sin(2 * np.pi * 640 * tt) * env(len(tt), 0.003, 0.02) + np.sin(2 * np.pi * 1280 * tt) * env(len(tt), 0.002, 0.012) * 0.3, 0.45)

# ---------------------------------------------------------------- ambience (one per dimension)
L = 12.0
N = int(SR * L)
tt = np.arange(N) / SR


def wind(cut=500, amt=1.0, rate=0.12):
    w = lp(noise(L), cut) * (0.6 + 0.4 * np.sin(2 * np.pi * rate * tt + 1.3)) * amt
    return w


def chirps(n, lo, hi, amp=0.25):
    buf = np.zeros(N)
    for _ in range(n):
        f = rng.uniform(lo, hi); d = rng.uniform(0.05, 0.16)
        c = sweep(f, f * rng.uniform(1.1, 1.5), d) * np.sin(np.pi * t(d) / d)
        for r in range(rng.integers(1, 4)):
            place(buf, c * amp, rng.uniform(0, L) + r * 0.12)
    return buf


def drips(n, lo=900, hi=1800, amp=0.3):
    buf = np.zeros(N)
    for _ in range(n):
        d = 0.15; f = rng.uniform(lo, hi)
        place(buf, sweep(f, f * 1.8, d) * np.exp(-t(d) * 40) * amp, rng.uniform(0, L))
    return buf


def drone(freqs, amp=0.3, wobble=0.2):
    # whole-cycle frequencies keep the loop seamless
    return sum(np.sin(2 * np.pi * round(f * L) / L * tt + wobble * np.sin(2 * np.pi * (k + 1) / L * tt)) for k, f in enumerate(freqs)) / len(freqs) * amp


def rain(amt=1.0):
    r = bp(noise(L), 800, 7000) * 0.5 + hp(noise(L), 3000) * (rng.random(N) > 0.97) * 1.5
    return r * amt


def ambience(name, x, gain=0.55):
    save(name, loopify(np.concatenate([x, x[:int(SR * 0.5)]]), 0.5), gain)


def swell(period):
    # 0..1 envelope with whole cycles over the loop
    return 0.5 + 0.5 * np.sin(2 * np.pi * round(L / period) / L * tt)


def waves(amt=1.0):
    return lp(noise(L), 700) * swell(4.0) ** 2 * amt + lp(noise(L), 200) * 0.4 * amt


def cicadas(amt=1.0):
    pulse = (np.sin(2 * np.pi * 48 * tt) > 0.2).astype(float)
    return bp(noise(L), 4200, 6500) * pulse * swell(6.0) * amt


def insects(n=40, amt=0.12):
    buf = np.zeros(N)
    for _ in range(n):
        f = rng.uniform(3500, 6000)
        d = 0.03
        c = np.sin(2 * np.pi * f * t(d)) * np.sin(np.pi * t(d) / d)
        at = rng.uniform(0, L - 1)
        for r in range(rng.integers(3, 7)):
            place(buf, c * amt, at + r * 0.07)
    return buf


def frogs(n=10, amt=0.25):
    buf = np.zeros(N)
    for _ in range(n):
        d = 0.18
        f = rng.uniform(260, 420)
        c = sweep(f, f * 0.8, d) * np.sin(np.pi * t(d) / d) * (1 + 0.6 * np.sin(2 * np.pi * 30 * t(d)))
        at = rng.uniform(0, L - 1)
        for r in range(2):
            place(buf, c * amt, at + r * 0.3)
    return buf


def chimes(freqs, n=6, amt=0.12):
    buf = np.zeros(N)
    for _ in range(n):
        place(buf, bell(freqs[rng.integers(len(freqs))], 2.5, 1.2) * amt, rng.uniform(0, L - 2.5))
    return buf


def stream(amt=1.0):
    return bp(noise(L), 600, 3000) * (0.7 + 0.3 * swell(1.7)) * 0.25 * amt + drips(40, 1200, 2600, 0.12) * amt


def caws(n=3, amt=0.3):
    buf = np.zeros(N)
    for _ in range(n):
        d = 0.32
        c = bp(noise(d), 700, 1600) * np.sin(np.pi * t(d) / d) * (1 + np.sign(np.sin(2 * np.pi * 70 * t(d)))) * 0.5
        at = rng.uniform(0, L - 1.2)
        for r in range(rng.integers(1, 4)):
            place(buf, c * amt, at + r * 0.42)
    return buf


# one loop per mythological world
ambience('amb_mesopotamia', wind(900, 0.6, 0.15) + lp(noise(L), 300) * 0.35 + cicadas(0.12) + drone([110, 165], 0.05))
ambience('amb_greece', waves(1.0) + cicadas(0.22) + wind(1500, 0.2, 0.2))
ambience('amb_egypt', wind(1800, 0.7, 0.1) * swell(6.0) + hp(noise(L), 5000) * 0.05 + drone([73.4, 110], 0.12, 0.4))
howl = sum(bp(noise(L), f * 0.92, f * 1.08) * swell(L / (k + 1)) for k, f in enumerate([320, 540]))
ambience('amb_norse', wind(600, 1.2, 0.25) + howl * 1.1 + drone([55, 82.4], 0.08))
ambience('amb_persia', stream(0.8) + chirps(14, 2600, 4800, 0.15) + drone([146.8, 220, 293.7], 0.06, 0.5))
ambience('amb_celtic', wind(900, 0.6, 0.2) + chirps(16, 2200, 4200, 0.18) + rain(0.25) + drone([98, 147], 0.06))
ambience('amb_japan', stream(0.6) + chimes([1046.5, 1174.7, 1318.5, 1568, 1760], 7, 0.1) + chirps(10, 3000, 5000, 0.12) + wind(800, 0.3))
gong = np.zeros(N)
place(gong, bell(82.4, 7.0, 3.0) * 0.4, 1.0)
ambience('amb_china', wind(500, 0.6, 0.1) + stream(0.4) + reverb(gong, 2.5, 0.5)[:N] + drone([196, 293.7], 0.04))
thunder = np.zeros(N)
for at in [3.0, 9.0]:
    place(thunder, lp(noise(2.5), 110) * env(int(SR * 2.5), 0.2, 1.0) * 1.6, at)
ambience('amb_maya', insects(60, 0.1) + frogs(12, 0.22) + lp(noise(L), 250) * 0.25 + thunder)
ambience('amb_slavic', wind(1100, 0.8, 0.18) * swell(4.0) + caws(3, 0.28) + lp(noise(L), 180) * 0.3 + drone([65.4, 98], 0.06))
arch = drone([55, 82.4, 110], 0.22, 0.3) + lp(noise(L), 400) * 0.18
tick = np.zeros(N)
for k in range(int(L)):   # a slow clock, one tick a second
    place(tick, hp(noise(0.03), 2500) * env(int(SR * 0.03), 0.001, 0.006) * (0.35 if k % 2 else 0.25), k)
rustle = np.zeros(N)
for _ in range(7):         # pages turning somewhere in the stacks
    d = rng.uniform(0.25, 0.5)
    place(rustle, bp(noise(d), 1500, 6000) * np.sin(np.pi * t(d) / d) * (rng.random(int(SR * d)) > 0.5) * 0.35, rng.uniform(0, L))
for at in [0.5, 6.5]:
    place(arch, bell(110, 5.5, 2.0) * 0.3, at)
ambience('amb_gate', arch + tick + reverb(rustle, 1.2, 0.5)[:N])

# ---------------------------------------------------------------- music loops


def kick(d=0.35):
    return sweep(150, 40, d, 0.4) * env(int(SR * d), 0.001, 0.12)


def snare(d=0.25):
    return bp(noise(d), 900, 6000) * env(int(SR * d), 0.001, 0.08) + np.sin(2 * np.pi * 190 * t(d)) * env(int(SR * d), 0.001, 0.05) * 0.5


def hat(d=0.06):
    return hp(noise(d), 7000) * env(int(SR * d), 0.001, 0.015)


def pluck(f, d, bright=3000):
    x = sum(np.sin(2 * np.pi * f * (h + 1) * t(d)) / (h + 1) for h in range(5))
    return lp(x, bright) * env(int(SR * d), 0.003, d * 0.35)


def song(bpm, bars, fn):
    beat = 60 / bpm
    total = beat * 4 * bars
    buf = np.zeros(int(SR * total))
    fn(buf, beat)
    return buf


A = 110.0
def note(semis): return A * 2 ** (semis / 12)


def combat(buf, b):
    prog = [0, 0, -4, -2]          # A minor: i i VI VII
    for bar in range(8):
        root = prog[bar % 4]
        for s in range(16):        # sixteenths
            at = bar * 4 * b + s * b / 4
            if s % 4 == 0 or s in (6, 10):
                place(buf, kick() * 0.9, at)
            if s in (4, 12):
                place(buf, snare() * 0.6, at)
            place(buf, hat() * (0.25 if s % 2 else 0.15), at)
            place(buf, pluck(note(root - 12), b / 4 * 0.9, 900) * 0.5, at)
            if s % 2 == 0:
                arp = [0, 3, 7, 12, 7, 3, 10, 7][(s // 2) % 8]
                place(buf, pluck(note(root + arp + 12), b / 2, 2400) * 0.22, at)
        pad = sum(np.sin(2 * np.pi * note(root + i) * t(4 * b)) for i in (0, 3, 7)) / 3
        place(buf, pad * np.sin(np.pi * t(4 * b) / (4 * b)) * 0.18, bar * 4 * b)


def boss(buf, b):
    prog = [0, 1, -4, -5]          # A phrygian dread
    for bar in range(8):
        root = prog[bar % 4]
        for q in range(8):         # eighths
            at = bar * 4 * b + q * b / 2
            if q in (0, 3, 6):
                place(buf, kick(0.5) * 1.0, at)
                place(buf, lp(noise(0.4), 200) * env(int(SR * 0.4), 0.002, 0.15) * 0.8, at)
            if q in (2, 6):
                place(buf, snare(0.3) * 0.5, at)
            place(buf, hat(0.05) * 0.18, at)
            place(buf, pluck(note(root - 24), b / 2 * 0.95, 500) * 0.7, at)
        choir = sum(np.sin(2 * np.pi * note(root + i) * t(4 * b) + 0.4 * np.sin(2 * np.pi * 5 * t(4 * b))) for i in (0, 3, 7, 12)) / 4
        place(buf, choir * np.sin(np.pi * t(4 * b) / (4 * b)) * 0.28, bar * 4 * b)
        if bar % 2 == 0:
            place(buf, bell(note(root + 12), 4 * b, 1.0) * 0.25, bar * 4 * b)


save('music_combat', song(132, 8, combat), 0.7)
save('music_boss', song(112, 8, boss), 0.75)
print('campaign audio written to', os.path.abspath(OUT))

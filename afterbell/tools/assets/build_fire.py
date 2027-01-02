#!/usr/bin/env python3
"""The wood fire's moving picture: a small simulation of burning gas in three
dimensions (Stam's stable fluids: buoyancy, swirl, cooling, pressure by FFT),
looked at from the side and laid out as 8 x 8 frames that run in a loop.
Original work, seeded, no samples. Needs numpy and Pillow.
Usage: python3 tools/assets/build_fire.py OUT.webp [rough]
Each frame: colour, and in alpha how much of what is behind it is hidden.
"""
import sys
import numpy as np
from PIL import Image

rough = len(sys.argv) > 2
NX, NY, NZ = (48, 88, 32) if rough else (80, 144, 52)
W, H = 128, 192
FRAMES, BLEND = 64, 14
STEPS = 2                                   # of the simulation to a frame
WARM = 90 if rough else 110
r = np.random.default_rng(12)
S = NY / 144.
shape = (NX, NY, NZ)
X, Y, Z = np.meshgrid(np.arange(NX), np.arange(NY), np.arange(NZ), indexing='ij', sparse=True)
x, z = (X - NX / 2 + .5) / (NX / 2), (Z - NZ / 2 + .5) / (NZ / 2) * NZ / NX

kx, ky, kz = [np.fft.fftfreq(n) * 2 * np.pi for n in (NX, 2 * NY)] + [np.fft.rfftfreq(NZ) * 2 * np.pi]
K2 = (2 - 2 * np.cos(kx))[:, None, None] + (2 - 2 * np.cos(ky))[None, :, None] + (2 - 2 * np.cos(kz))[None, None, :]
K2[0, 0, 0] = 1


def project(u, v, w):
    """Takes the part out of the flow that would squeeze it (a floor below, open at the sides)."""
    d = (np.roll(u, -1, 0) - np.roll(u, 1, 0) + np.roll(w, -1, 2) - np.roll(w, 1, 2)) * .5
    e = np.empty_like(v); e[:, 1:-1] = (v[:, 2:] - v[:, :-2]) * .5; e[:, 0] = v[:, 1]; e[:, -1] = 0
    d += e - .012 * heat                                        # what burns swells
    two = np.concatenate([d, d[:, ::-1]], 1)
    p = np.fft.irfftn(-np.fft.rfftn(two) / K2, s=two.shape, axes=(0, 1, 2))[:, :NY].astype('f4')
    u -= (np.roll(p, -1, 0) - np.roll(p, 1, 0)) * .5; w -= (np.roll(p, -1, 2) - np.roll(p, 1, 2)) * .5
    v[:, 1:-1] -= (p[:, 2:] - p[:, :-2]) * .5; v[:, 0] = np.maximum(v[:, 0], 0)


def carry(fields, u, v, w, dt):
    a = np.clip(X - u * dt, 0, NX - 1.001); b = np.clip(Y - v * dt, 0, NY - 1.001); c = np.clip(Z - w * dt, 0, NZ - 1.001)
    i, j, k = a.astype('i4'), b.astype('i4'), c.astype('i4'); a -= i; b -= j; c -= k
    n = ((i * NY + j) * NZ + k).ravel(); a, b, c = a.ravel(), b.ravel(), c.ravel(); out = []
    for f in fields:
        g = f.ravel(); q = lambda o: g[n + o] * (1 - c) + g[n + o + 1] * c
        s = NZ; t = NY * NZ
        out.append(((q(0) * (1 - b) + q(s) * b) * (1 - a) + (q(t) * (1 - b) + q(t + s) * b) * a).reshape(shape).astype('f4'))
    return out


def swirl(u, v, w, much):
    """Gives back the small curls the coarse grid eats."""
    g = lambda f, ax: (np.roll(f, -1, ax) - np.roll(f, 1, ax)) * .5
    a, b, c = g(w, 1) - g(v, 2), g(u, 2) - g(w, 0), g(v, 0) - g(u, 1)
    m = np.sqrt(a * a + b * b + c * c); p, q, s = g(m, 0), g(m, 1), g(m, 2); l = np.sqrt(p * p + q * q + s * s) + 1e-5; p /= l; q /= l; s /= l
    u += much * (q * c - s * b); v += much * (s * a - p * c); w += much * (p * b - q * a)


u, v, w, heat = [np.zeros(shape, 'f4') for _ in range(4)]
beds = [(r.uniform(-.46, .46), r.uniform(-.26, .26), r.uniform(.09, .15), r.uniform(0, 7), r.uniform(.10, .22)) for _ in range(11)]
edge = np.clip((1 - np.abs(x)) * 6, 0, 1) * np.clip((1 - np.abs(z) * NX / NZ) * 6, 0, 1)
low = np.exp(-((Y / S - 4) / 3.5) ** 2)


def step(n):
    global u, v, w, heat
    src = 0
    for bx, bz, br, ph, sp in beds:                             # places on the logs that flare and die down
        on = np.clip(.80 + .42 * np.sin(n * sp + ph) + .2 * np.sin(n * sp * 2.3 + ph * 2), 0, 1.3)
        src = src + on * np.exp(-((x - bx - .03 * np.sin(n * .11 + ph)) ** 2 + (z - bz) ** 2) / br ** 2)
    heat = np.maximum(heat, np.minimum(src, 1.15) * low)
    v += (.34 * heat * S).astype('f4'); u += (.012 * S * np.sin(n * .043) * np.clip(Y / NY, 0, 1)).astype('f4')
    swirl(u, v, w, .42)
    project(u, v, w)
    u, v, w, heat = carry((u, v, w, heat), u, v, w, 1.)
    for f in (u, v, w): f *= .992 * edge
    heat *= edge; heat[:] = np.maximum(heat - .0036 / S - .020 / S * heat ** 2.2, 0)


def seen():
    """Looks through it: every layer glows by its heat and hides a little of those behind."""
    t = heat ** 1.0; glow = np.clip((t - .10) / .55, 0, 1) ** 1.7 * .10 * (52 / NZ)
    thick = np.exp(-np.cumsum(glow, 2) * 1.1); light = glow * thick
    mass = light.sum(2); hot = (light * t).sum(2) / (mass + 1e-5)
    top = int(NY * .74); in_ = int(NX * .07)                   # the flames' own part of the room
    return mass.T[:top, in_:NX - in_][::-1], hot.T[:top, in_:NX - in_][::-1]


def grow(a): return np.asarray(Image.fromarray(a.astype('f4')).resize((W, H), Image.BICUBIC))


got = []
for n in range(WARM + (FRAMES + BLEND) * STEPS):
    step(n)
    if n >= WARM and (n - WARM) % STEPS == 0: got.append([grow(q) for q in seen()])
    if n % 40 == 0: print(n, float(heat.max()), float(np.abs(v).max()), flush=True)
got = np.array(got)
for i in range(BLEND):                                          # the end runs into the beginning
    k = i / BLEND; got[i] = got[i] * k + got[FRAMES + i] * (1 - k)
got = got[:FRAMES]
mass, hot = np.clip(got[:, 0] / np.quantile(got[:, 0], .997), 0, 1.25), got[:, 1]
ramp = np.array([[0, .55, .07, .01], [.25, .86, .20, .025], [.5, 1., .44, .07], [.75, 1., .70, .22], [1., 1., .90, .56], [1.25, 1., .96, .74]])
key = np.clip(mass ** .9 * (.3 + .95 * np.clip(hot / np.quantile(hot[mass > .3], .9), 0, 1)), 0, 1.25)
foot = np.clip((1 - np.linspace(0, 1, H)[None, :, None]) * 5, 0, 1); key = key * (.45 + .55 * foot)   # redder among the logs
rgb = np.stack([np.interp(key, ramp[:, 0], ramp[:, c]) for c in (1, 2, 3)], -1)
alpha = np.clip(mass * 1.9, 0, 1) ** .9
yy = np.linspace(0, 1, H)[:, None]; alpha = alpha * np.clip(yy * 9, 0, 1) * np.clip((1 - yy) * 7, 0, 1) ** 1.5
xx = np.linspace(-1, 1, W)[None]; alpha = alpha * np.clip((1 - np.abs(xx)) * 7, 0, 1)
pic = np.concatenate([rgb, alpha[..., None]], -1); sheet = pic.reshape(8, 8, H, W, 4).swapaxes(1, 2).reshape(8 * H, 8 * W, 4)
Image.fromarray((sheet * 255 + .5).astype('u1'), 'RGBA').save(sys.argv[1], quality=92, method=6, exact=True)

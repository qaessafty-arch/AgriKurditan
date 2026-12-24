"""The wear drawn over Rojan's walls (world/rojan/house_wall.gdshader): one
512 px tile made from noise alone, this project's own work (CC0).
  red    broad patches: where render has come away, how damp a spot is
  green  streaks that run down a wall, for rain stains
  blue   fine cracks
usage: python3 build_wall_wear.py OUT.png"""
import sys
import numpy as np
from PIL import Image

N = 512
g = np.random.default_rng(41)
fy, fx = np.meshgrid(np.fft.fftfreq(N) * N, np.fft.fftfreq(N) * N, indexing='ij')


def noise(shape):
    """Noise that tiles: random phases, weighted by `shape` over frequency."""
    a = np.fft.ifft2(np.fft.fft2(g.standard_normal((N, N))) * shape).real
    r = np.argsort(np.argsort(a, axis=None)).reshape(N, N)      # spread evenly over 0..1
    return r / (N * N - 1.0)


f = np.hypot(fx, fy); f[0, 0] = 1
band = lambda lo, hi, p: f ** -p * (f >= lo) * (f <= hi)
patch = noise(band(2, 90, 1.45))
streak = noise((np.abs(fx) > 5) * (np.abs(fx) < 80) * np.abs(np.where(fx == 0, 1, fx)) ** -.5 * np.exp(-(fy / 2.6) ** 2))
# cracks: the borders between the cells round scattered points, bent by noise
P = g.random((26, 2)) * N
wx, wy = (noise(band(3, 40, 1.6)) - .5) * 70, (noise(band(3, 40, 1.6)) - .5) * 70
Y, X = np.mgrid[0:N, 0:N]
d = np.sort(np.stack([np.hypot((X + wx - x + N / 2) % N - N / 2, (Y + wy - y + N / 2) % N - N / 2) for x, y in P]), 0)
crack = np.clip(1 - (d[1] - d[0]) / 2.6, 0, 1) * np.clip((noise(band(2, 9, 1)) - .52) * 5, 0, 1)
Image.fromarray((np.stack([patch, streak, crack], -1) * 255).astype('u1')).save(sys.argv[1], optimize=True)

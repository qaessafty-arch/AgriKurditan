"""Shared by build_guns.py and build_cars.py: filters, looping, saving."""
import os, wave
import numpy as np
from scipy.signal import butter, sosfilt, resample_poly
SR = 32000
OUT = os.path.join(os.path.dirname(os.path.abspath(__file__)), '../../game/assets/audio')
def rnd(seed): return np.random.default_rng(seed)
def tt(s): return np.arange(int(SR * s)) / SR
def _f(x, f, kind, o): return sosfilt(butter(o, np.array(f) / (SR / 2), kind, output='sos'), x)
def lp(x, f, o=2): return _f(x, min(f, SR * .49), 'low', o)
def hp(x, f, o=2): return _f(x, f, 'high', o)
def bp(x, a, b, o=2): return _f(x, [a, min(b, SR * .49)], 'band', o)
def norm(x): return x / (np.abs(x).max() + 1e-9)
def rms(x): return float(np.sqrt((x ** 2).mean()))
def at(x, y, t, g=1.0):
    """y added into x from t seconds on"""
    i = int(t * SR); n = min(len(y), len(x) - i)
    if n > 0: x[i:i + n] += g * y[:n]
    return x
def pitch(x, k):
    """k above 1: higher and shorter"""
    n = int(len(x) / k); return np.interp(np.arange(n) * k, np.arange(len(x)), x)
def seam(x, s=.25):
    """end faded into the start: loops without a click"""
    n = int(s * SR); h, b = x[:n].copy(), x[n:].copy(); k = np.linspace(0, 1, n); b[-n:] = b[-n:] * np.cos(k * np.pi / 2) + h * np.sin(k * np.pi / 2); return b
def save(name, x, peak=.9, fade=.02):
    x = norm(x) * peak
    if not name.endswith('_loop'):
        n = int(fade * SR); x[-n:] *= np.linspace(1, 0, n)
    with wave.open(os.path.join(OUT, name + '.wav'), 'wb') as w:
        w.setnchannels(1); w.setsampwidth(2); w.setframerate(SR); w.writeframes((np.clip(x, -1, 1) * 32767).astype('<i2').tobytes())
    print('%-24s %.2f s  rms %.3f' % (name, len(x) / SR, rms(x)))

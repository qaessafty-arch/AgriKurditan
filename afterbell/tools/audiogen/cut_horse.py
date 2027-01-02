"""Cuts the horse's sounds from recordings of real horses (owner, 2027-01-02:
"bad sound for horse"). All are CC0, from freesound.org, in the copy that the
FSD50K collection keeps (huggingface.co/datasets/Fhrozen/FSD50k, clips/):
  345656 saeho90, Horse walk with shoes      hooves on hard ground
  237309 nmarciniegasm, Cabalgando           hooves on soft ground: the thud
  159498 davilca, sfx-horse-steps-1          ... and its grit
  347036 Kubuzz, horse's whinny; 385947 felix.blume, Horse neigh
  400702 ohmypro, Horse blows; 397236 black_trillium, Horse Snort
  275388 metaepitome, Horse Breathing
  python3 cut_horse.py DIR_WITH_THE_WAVS OUT_DIR
"""
import sys, wave, numpy as np
src, out = sys.argv[1:3]; RATE = 22050


def read(n):
    w = wave.open(f'{src}/{n}.wav'); a = np.frombuffer(w.readframes(w.getnframes()), '<i2').reshape(-1, w.getnchannels()).mean(1) / 32768
    return a, w.getframerate()


def band(a, r, low=0, high=1e9, lift=None):
    """Keeps low..high Hz with soft edges; `lift` (from Hz, times) makes the top louder."""
    f = np.fft.rfft(a); q = np.fft.rfftfreq(len(a), 1 / r); g = 1 / (1 + (low / np.maximum(q, 1)) ** 6) / (1 + (q / high) ** 6)
    if lift: g *= 1 + (lift[1] - 1) / (1 + (lift[0] / np.maximum(q, 1)) ** 4)
    return np.fft.irfft(f * g, len(a))


def cut(n, at, long, before=.006, **b):
    a, r = read(n); a = a - a.mean(); a = band(a, r, **b); i = int((at - before) * r); s = a[max(i, 0):i + int((long + before) * r)].copy()
    k = int(.003 * r); s[:k] *= np.linspace(0, 1, k); k = int(min(.4 * long, .35) * r); s[-k:] *= np.cos(np.linspace(0, np.pi / 2, k)) ** 2
    s = band(s, r, high=RATE * .45); return np.interp(np.arange(0, len(s), r / RATE), np.arange(len(s)), s)


def still(n, a, b, quiet, **k):
    """A longer sound, with the hiss of `quiet` (a second of the same recording) taken out of it."""
    s = cut(n, a, b - a, before=.02, **k); hiss = cut(n, quiet, .8, **k); N = 512; win = np.hanning(N); g = lambda x: np.array([np.fft.rfft(x[i:i + N] * win) for i in range(0, len(x) - N, N // 4)])
    m = np.sqrt((np.abs(g(hiss)) ** 2).mean(0)) * 2.2; S = g(s); gain = np.clip(1 - (m / (np.abs(S) + 1e-9)) ** 2, .05, 1); gain[1:-1] = (gain[:-2] + gain[1:-1] + gain[2:]) / 3
    o = np.zeros(len(s)); w = np.zeros(len(s)) + 1e-6
    for j, F in enumerate(S * gain): i = j * (N // 4); o[i:i + N] += np.fft.irfft(F, N) * win; w[i:i + N] += win ** 2
    return o / np.maximum(w, .3)


def write(name, s, peak=.85):
    s = s / np.abs(s).max() * peak; w = wave.open(f'{out}/{name}.wav', 'wb'); w.setparams((1, 2, RATE, 0, 'NONE', '')); w.writeframes((s * 32767).astype('<i2').tobytes()); w.close(); print(name, round(len(s) / RATE, 2), 's')


def many(name, sounds, **k):
    for i, s in enumerate(sounds): write(name + ('' if i == 0 else f'_{i + 1}'), s, **k)


unit = lambda s: s / np.abs(s).max()


def both(a, b):
    n = max(len(a), len(b)); return np.pad(unit(a), (0, n - len(a))) + .45 * np.pad(unit(b), (0, n - len(b)))


many('hoof_hard', [cut(345656, t, .19, low=90) for t in (10.16, 9.57, 10.51, 11.14, 9.01)], peak=.7)
many('hoof_soft', [both(cut(237309, t, .24, low=55, high=2600, lift=(170, 7)), cut(159498, u, .16, low=250, high=3200)) for t, u in ((4.76, 3.30), (5.20, 5.10), (5.64, 5.93), (8.85, 6.72), (3.87, 4.27))], peak=.8)
many('horse_neigh', [still(347036, 1.30, 3.95, 9.0, low=250), still(385947, 5.02, 7.10, 8.2, low=350)])
many('horse_snort', [still(400702, 6.12, 6.78, 4.2, low=120), still(397236, 1.90, 2.45, 1.0, low=150)])
many('horse_breath', [still(275388, a, b, 3.7, low=180) for a, b in ((.55, .98), (1.20, 1.66), (1.87, 2.36), (2.58, 3.02))], peak=.6)

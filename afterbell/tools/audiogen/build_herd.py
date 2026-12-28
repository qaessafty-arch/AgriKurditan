#!/usr/bin/env python3
"""Goat bells and bleats, cut from recordings (CC0, docs/ASSETS.md): the npm
package game-sound-effects, opengameart/bell-3, bell-4, sheep-1, sheep-2.

Usage: python3 -I build_herd.py FOLDER_OF_MP3 OUT_FOLDER
"""
import subprocess
import sys
import wave
import numpy as np

SR = 44100
WANT = {"goat_bell_1": ("bell-4", 1.55, 0.55), "goat_bell_2": ("bell-3", 0.9, 0.45), "bleat_1": ("sheep-1", 1.0, 0.95), "bleat_2": ("sheep-2", 1.0, 0.85)}


def main(folder, out):
    for name, (src, pitch, secs) in WANT.items():
        raw = subprocess.run(["ffmpeg", "-v", "error", "-i", f"{folder}/{src}.mp3", "-ac", "1", "-ar", str(SR), "-f", "f32le", "-"], capture_output=True, check=True).stdout
        a = np.frombuffer(raw, np.float32)
        x = np.interp(np.arange(0, len(a) - 1, pitch), np.arange(len(a)), a)[: int(secs * SR)].copy()
        k = int(0.004 * SR)
        x[:k] *= np.linspace(0, 1, k)
        k = min(len(x) // 2, int(0.16 * SR))
        x[-k:] *= np.linspace(1, 0, k) ** 2
        x *= 0.7 / np.abs(x).max()
        with wave.open(f"{out}/{name}.wav", "wb") as w:
            w.setnchannels(1); w.setsampwidth(2); w.setframerate(SR)
            w.writeframes((x * 32767).astype("<i2").tobytes())
        print(name, round(len(x) / SR, 2))


if __name__ == "__main__":
    main(sys.argv[1], sys.argv[2])

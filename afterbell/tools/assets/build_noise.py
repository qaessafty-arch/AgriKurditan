"""Writes the table of random greys the ground's shader reads its patches from
(game/assets/rojan/textures/turf/noise.png): own work, CC0.
One texel is one corner of the shader's old sin() lattice. A sin() a corner was
some 200 a pixel; a real phone's driver could not hold it (B44).
    python3 tools/assets/build_noise.py
"""
import pathlib
import numpy as np
from PIL import Image

HERE = pathlib.Path(__file__).resolve().parents[2]
table = np.random.default_rng(4407).permutation(np.repeat(np.arange(256, dtype=np.uint8), 256)).reshape(256, 256)
Image.fromarray(table, "L").save(HERE / "game/assets/rojan/textures/turf/noise.png")

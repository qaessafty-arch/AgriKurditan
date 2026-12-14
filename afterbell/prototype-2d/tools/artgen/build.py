#!/usr/bin/env python3
"""Regenerate every generated asset of AFTERBELL.

Usage:  python3 tools/artgen/build.py [--only character,terrain,props,ui]

Output goes to game/assets/generated/. The output is deterministic, so a
rebuild with unchanged sources produces identical files.
"""
import argparse
import os
import sys

HERE = os.path.dirname(os.path.abspath(__file__))
sys.path.insert(0, HERE)

import character  # noqa: E402
import props  # noqa: E402
import terrain  # noqa: E402
import ui  # noqa: E402

ROOT = os.path.abspath(os.path.join(HERE, "..", ".."))
OUT = os.path.join(ROOT, "game", "assets", "generated")


def main() -> None:
    ap = argparse.ArgumentParser()
    ap.add_argument("--only", default="character,terrain,props,ui")
    parts = ap.parse_args().only.split(",")
    if "character" in parts:
        character.build(os.path.join(OUT, "character"))
    if "terrain" in parts:
        terrain.build(os.path.join(OUT, "terrain"))
    if "props" in parts:
        props.build(os.path.join(OUT, "props"), os.path.join(ROOT, "game", "data", "buildings.json"))
    if "ui" in parts:
        ui.build(os.path.join(OUT, "ui"))


if __name__ == "__main__":
    main()

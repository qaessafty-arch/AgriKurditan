# null-mythology (formerly AFTERBELL)

Original open-world school-life action-adventure for Android and iOS, built with Godot 4.

This folder is self-contained and independent of the other projects in this repository.

* `game/` – the 3D game (Godot 4.7, Mobile renderer on Android, Forward+ on Windows). Current state: full 12-chapter campaign (story across ten mythological worlds and the First Gate, swords, 10 powers, skill tree, bosses), see `docs/CHAPTERS.md` and `docs/STORY.md`; the original slice is Chapter 1 (`docs/SLICE_3D.md`)
* `prototype-2d/` – the earlier 2D Stage 1 prototype, kept for reference
* `tools/` – test, screenshot and audio-generation scripts
* `docs/` – architecture, roadmap, risks, assets, multiplayer, performance, decisions, testing, bugs

Run tests: `afterbell/tools/run_tests.sh` (requires Godot 4.7 on PATH as `godot`).

---
name: release-preparation
description: Release-readiness checks for afterbell/game on Android and Windows — version, exports, signing ownership, licences and credits, debug features, tests, performance, known bugs. Use for /release. Never builds for publication or publishes.
---
# Release preparation

A checklist that reports readiness. It does not publish, upload, tag or sign.

## Checklist
1. **Version**: `config/version` in `project.godot`; `CHANGELOG.md` entry.
2. **Tests**: full suite and both smoke scripts on the release commit (or NOT RUN).
3. **Open bugs**: `afterbell/docs/BUGS.md` open rows; decide ship/no-ship per row with the owner.
4. **Debug features**: cheats and debug panels hidden in release and in co-op (TD3).
   Take `testing` out of `custom_features` in both export presets (the performance test).
5. **Multiplayer trust**: TD1–TD2 status; PvP should not ship with client-decided health.
6. **Licences**: every asset folder has its licence file; CC-BY credits present in
   `CREDITS.txt` files and the in-game Credits screen (`docs/ASSETS.md`).
7. **Cultural review**: Kurdish/Arabic text reviewed by fluent speakers; sources for
   cultural claims recorded.
8. **Exports**: Android preset (package `com.nulltech.nullmythology`, arm64,
   permissions minimal), Windows preset; export run headless if Godot and templates
   exist, else NOT RUN. Size of each build.
9. **Signing**: release keystore exists **with the owner, outside the repo**
   (D23). Never create, read or commit it.
10. **Performance**: device numbers for Android medium and Windows high
    (`afterbell/docs/PERFORMANCE_REPORT.md`); missing device data is a blocker to flag.
11. **Store/legal**: privacy (does the game collect anything? co-op sends name and IP),
    age rating notes for realistic firearms.
12. **Docs**: README describes the actual game and platforms.

## Output
A table: item, status (READY / NOT READY / NOT RUN / OWNER DECISION), evidence. A
release is READY only if no item is NOT READY. Publishing is the owner's step.

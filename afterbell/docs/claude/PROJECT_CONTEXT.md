# Project context for Claude sessions

The game's name since 2026-12-27 is **Afsanay Chiakan (ئەفسانەی چیاکان)**; older documents call it NULL-METHOLOGY (F99).

Read this first in any session that works on the game. It says what the
project is, what is approved, what exists, and which documents to trust.

## Identity

- Studio / product label used by the owner: **NULL-METHOLOGY**. Godot
  project name: `null-mythology`. Folder: `afterbell/` (the game's first
  name). One owner, working through Claude Code on mobile and GitHub.
- Approved direction (owner brief, 2026-12-20): a cinematic, realistic
  Kurdish-inspired open-world action RPG for **Android and Windows PC**,
  single-player and multiplayer. Kurdish regions, cities, villages,
  mountains, wilderness; Peshmerga-inspired characters and military
  factions; bases, settlements, patrols, enemy forces; classes,
  customisation, clothing, armour; combat, weapons, animation, physical
  interaction; NPCs, enemy AI, wildlife, world simulation; exploration,
  missions, progression.
- Approved is not built. `SYSTEM_INVENTORY.md` says what exists.

## What is in the Godot project

One game: **Rojan**, a 4 x 4 km fictional Kurdish-inspired map with Peshmerga and
the fictional Varn Militia, firearms, wildlife and hunting, villages with rooms,
own land, co-op PvP and PvE, and the story **What Remains** (`docs/ROJAN.md`,
`docs/ROJAN_SLICE.md`, `docs/SAGA.md`).

The first game in this folder, a mythology adventure with superpowers and ten
lands, was deleted on 2026-12-27 at the owner's word (F93). Its last version is
commit 923d593. Older documents that speak of the "story mode", lands, Titans or
creatures describe that game.

## Which documents are current

| Question | Read | Notes |
|---|---|---|
| What is being built now | `docs/ROJAN_SLICE.md` §3–5 | Stages S1–S7 of the Old Village slice; S3 in progress |
| Rojan map as built | `docs/ROJAN.md` | Stage-by-stage, with owner answers |
| Target design | `docs/MASTER_GAME_DESIGN.md` | Marked PROPOSED; the 2026-12-20 brief approves the direction (see `AUDIT_REPORT.md` C1) |
| Open owner questions | `docs/PROJECT_AUDIT.md` §11, `docs/ROJAN_SLICE.md` §4, this folder's `DECISIONS.md` | |
| Decisions already made | `docs/DECISIONS.md` (D1–D39) | Framework decisions are in `docs/claude/DECISIONS.md` |
| Co-op design and trust model | `docs/MULTIPLAYER.md` | |
| Tests: how to run, last results | `docs/TESTING.md`, `docs/TEST_REPORT.md` | |
| Known bugs | `docs/BUGS.md` | |
| Assets and licences | `docs/ASSETS.md`, each asset folder's `SOURCE.txt`/`CREDITS.txt`/`LICENSE*` | |
| Performance | `docs/PERFORMANCE_REPORT.md`, `docs/PERFORMANCE.md` | No device numbers yet |

History only (do not plan from these): `docs/ROADMAP.md`,
`docs/IMPLEMENTATION_ROADMAP.md` phases already done, `docs/ascension/`,
`docs/quality/`, `docs/master/`, `docs/AUDIT_RPG_EXPANSION.md`,
`docs/SLICE_3D.md`, `docs/TRANSFORMATION.md`, `docs/STORY.md`, `docs/CHAPTERS.md`.

## Standing rules the project already uses

- **TESTED** means the automated tests pass. **VERIFIED** only after a
  person played it. Never write VERIFIED for something nobody played.
- No fake interaction: no button or prompt for something that does not
  work (`docs/DECISIONS.md` D30, B6).
- Cultural content: no historical or cultural claim as fact without a
  recorded source; Kurdish and Arabic text checked by a fluent speaker;
  machine translation only as a marked placeholder; Rojan is fictional
  (`docs/MASTER_GAME_DESIGN.md` §4).
- Every third-party asset has a licence file and a row in `docs/ASSETS.md`.
- Each stage is its own PR, tested and merged by the owner before the next
  (`docs/ROJAN_SLICE.md` §3).

## Repository boundaries

Work only inside `afterbell/`. Never touch `backend.py`, `index.html`,
`requirements.txt`, `architecture-3d/` or `afterbell/prototype-2d/` unless
the owner explicitly asks.

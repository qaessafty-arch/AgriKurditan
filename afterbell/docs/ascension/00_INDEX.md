# Project Ascension: Stage 0 package

Stage 0 of the Ascension directive ("The Twelve Myths, 100x transformation"):
a full audit and the plans that every later stage builds on. Written on
2026-12-14 against branch `claude/brave-allen-kji988` (commit 0f6ba38).

| # | Document | What it answers |
|---|---|---|
| 1 | [Technical audit](01_TECHNICAL_AUDIT.md) | What exists today, measured, per directive section |
| 2 | [Game design](02_GAME_DESIGN.md) | The target game: loop, world, combat, RPG, campaign |
| 3 | [Architecture](03_ARCHITECTURE.md) | Client modules, data model, save, backend split |
| 4 | [Content and world production plan](04_CONTENT_PLAN.md) | What each of the twelve regions contains, and the asset pipeline |
| 5 | [Titan transformation design](05_TITANS.md) | Six forms, mechanics, balance, giant-world rules |
| 6 | [Multiplayer architecture](06_MULTIPLAYER.md) | Authoritative server, co-op, PvP, social, anti-cheat |
| 7 | [Owner administration architecture](07_OWNER_ADMIN.md) | Roles, owner bootstrap, dashboard, audit log |
| 8 | [Security threat model](08_THREAT_MODEL.md) | Assets, attackers, threats, mitigations |
| 9 | [Performance budget](09_PERFORMANCE_BUDGET.md) | Frame, memory, draw-call, network and VFX budgets |
| 10 | [Implementation roadmap](10_ROADMAP.md) | Stages 1-12 with acceptance tests and owner decisions |

## Scope decision (2026-12-14)

The owner decided **not** to build the online part: no hosting, no game
server, no accounts or sign-in, no owner/admin roles, no dashboard and no
online multiplayer. AFTERBELL stays an **offline single-player game**.
Documents 6, 7 and 8 are kept as shelved reference only; roadmap stages 7-11
are removed. Nothing in the game needs an internet connection.

## Ground rules carried through every document

- **Status words are strict.** *Built* means it runs in the game and a test
  exercises it. *Partial* means some of it exists. *Missing* means none of
  it exists. *Planned* means only a document exists.
- **There is no online part.** No server, account, database or dashboard
  exists, and none is planned (see the scope decision).
- **Nothing has been measured on a phone.** All performance numbers are
  budgets, not measurements, until device runs are recorded in
  `09_PERFORMANCE_BUDGET.md`.
- **The offline single-player game stays independent of the internet.**

## Decisions only the owner can make

Hosting, sign-in identity and moderation staffing are no longer needed. The
remaining ones:

1. **Art sourcing** for Titans, bosses and NPCs: commission, licensed packs,
   or procedural/placeholder. Blocks the quality bar of Stages 4-5.
2. **Cultural review** of the ten mythological worlds by people from those
   cultures before release. Blocks Stage 12.
3. **Store accounts** (Google Play, App Store) and the app's final package
   name (currently `com.afterbell.slice`). Blocks Stage 12.

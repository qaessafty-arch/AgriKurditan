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

## Ground rules carried through every document

- **Status words are strict.** *Built* means it runs in the game and a test
  exercises it. *Partial* means some of it exists. *Missing* means none of
  it exists. *Planned* means only a document exists.
- **Nothing online exists yet.** There is no server, account, database or
  dashboard in the repository. Every multiplayer and owner feature below is
  *Planned* until a real server runs it and a test proves it.
- **Nothing has been measured on a phone.** All performance numbers are
  budgets, not measurements, until device runs are recorded in
  `09_PERFORMANCE_BUDGET.md`.
- **The offline single-player game stays independent of the internet.**

## Decisions only the owner can make

Collected from the documents; the roadmap lists which stage each one blocks.

1. **Hosting and budget** for the game server and database (managed Nakama
   on Heroic Cloud, or self-hosted on a VPS/Kubernetes). Blocks Stage 7.
2. **Identity provider for the owner account** (Google, Apple or email with
   MFA) and the immutable account ID to bind as OWNER. Blocks Stage 8.
3. **Art sourcing** for Titans, bosses and NPCs: commission, licensed packs,
   or procedural/placeholder. Blocks the quality bar of Stages 4 and 9.
4. **Cultural review** of the ten mythological worlds by people from those
   cultures before release. Blocks Stage 12.
5. **Store accounts** (Google Play, App Store) and the app's final package
   name (currently `com.afterbell.slice`). Blocks Stage 12.
6. **Moderation staffing** for chat and reports once multiplayer is public.
   Blocks the public launch of Stage 7 social features.

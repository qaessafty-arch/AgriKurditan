# Claude framework decisions

Decisions made while building the Claude Code framework (2026-12-20), and
questions that need the owner. Game decisions stay in `docs/DECISIONS.md`
(D1–D39); these are numbered F1… so they never clash with that log.

## Made

| # | Decision | Why |
|---|---|---|
| F1 | Framework docs live in `afterbell/docs/claude/`, not a root `docs/claude/` | The brief asks for both `docs/claude/…` and "all game-specific Claude configuration inside `afterbell/`"; `afterbell/docs/` is the game's docs folder |
| F2 | The seven workflows exist twice: as commands in `afterbell/.claude/commands/` (load when Claude Code starts in `afterbell/`) and the same procedures inside skills in `afterbell/.claude/skills/` (discovered when Claude works on files under `afterbell/`, including sessions started at the repo root) | Commands alone would not load on Claude Code mobile/web, which start at the repo root (`AUDIT_REPORT.md` §5). Each command is a short pointer to its skill, so the procedure is written once |
| F3 | No root-level `.claude/` or root `CLAUDE.md` was created | The brief keeps all config inside `afterbell/`. See question Q1 |
| F4 | Status words: WORKING / PARTIALLY WORKING / BROKEN / MISSING / UNKNOWN for inventories, plus the project's own TESTED / VERIFIED | The brief's statuses, kept compatible with the existing rule in `docs/ROJAN_SLICE.md` |
| F5 | Agents get read-only tools except the engineers that edit code; the Security Auditor, QA Engineer and Game Director never edit game code | Reviewers that can edit tend to "fix" instead of report |
| F6 | `afterbell/.claude/settings.json` denies force-push, branch deletion and edits to the unrelated apps | Enforces the GitHub safety rules where Claude Code reads that file (sessions started in `afterbell/`); `CLAUDE.md` states the same rules for root-started sessions |
| F7 | No new dependencies, addons or plugins were added | None was needed; the project uses its own test runner (D12) |
| F8 | The owner merges, or Claude merges when the owner says so in the session | The owner said "keep merging yourself" on 2026-12-20; `CLAUDE.md` says the owner merges. Claude merges its own stage PRs after the tests and status checks pass, until the owner says otherwise |
| F9 | The hill citadel (S4) is generic: built the way the region's stone forts are built, not a model of a real site, with no history claimed. Marked "awaiting cultural review" | The slice plan's cultural rule (`ROJAN_SLICE.md` §4) |
| F10 | Rojan textures (`assets/rojan/**`) import VRAM-compressed (ETC2 on Android, S3TC/BPTC on PC) with mipmaps; normal maps flagged as normal maps; HDR skies left as they were | `.claude/rules/performance.md` asks for VRAM-compressed textures. S7 measured: video memory 921 to about 280 MB, Android pack 402 to 300 MB, and less shimmer on distant ground. Lossless imports stay possible per file for a hero asset that needs them |
| F11 | Environment slice (owner, 2026-12-20): Zagros species (oak, maple, walnut, wild pear, poplar), not the references' redwoods and ferns; the four quality presets stay (low, medium, high, ultra) | The owner's answer to the audit's questions 1 and 3 (`docs/claude/ENVIRONMENT_AUDIT.md`) |
| F13 | Forest spread: stands are placed by a seeded rule (one try per 360 m square; valley side in the oak belt; clear of the river, the roads' middle and every place), not drawn by hand; about 28% of the map; up to 7 meadows; far forest cells are one batch | The owner asked to spread the forest over the map and gave no amount; a seeded rule keeps every machine's map the same (co-op) and can be tuned in one place (`RojanForest.GRID`, `STAND_R`). My defaults; the owner can ask for more or less forest |
| F12 | Environment slice: trees stay code-built (S5's limbs and leaf cards, new species shapes in `RojanForest`); the stand's cost is scaled by preset, not paid for by cutting other systems first | The owner did not answer the audit's questions 2 and 4 and said "go build"; these were the audit's recommendations. Either can be reversed; the measured cost is in `docs/PERFORMANCE_REPORT.md` |
| F14 | Owner, 2026-12-21: performance adapts to the device; there is no single vegetation budget. A first run picks a preset from the device (`core/device_profile.gd`): entry-level Android low (0.7 render scale, 30 FPS cap), mid-range Android medium, flagship Android such as the S25 Ultra high (0.9), PCs with integrated graphics medium, with a graphics card high or ultra. The player's saved choice always wins | The owner's decision 1. The budgets in `.claude/rules/performance.md` become per profile: the 300 draw calls and 500k triangles hold for the low preset on entry-level phones; flagship phones and PCs get the high and ultra presets' measured cost. Device thresholds (GPU names, memory) are my defaults, not measured on devices |
| F15 | Owner, 2026-12-21: keep the existing trees, no replacements (Rojan's forest trees are code-built, F12; the story lands use the CC0 Quaternius trees); improve the forest's composition (groves, glades, size by position, a shrub belt), not its assets | The owner's decision 2. Poly Haven's CC0 tree scans were tried and rejected: decimated, a fir still had about 15k triangles, too many for a forest |
| F16 | Owner, 2026-12-21: physical Android and Windows tests are the owner's; reports mark them NOT RUN | The owner's decision 3 |
| F17 | Owner, 2026-12-21: prepare online distribution (Windows zip, Android APK, a download page); nothing is published, uploaded or released without the owner's final approval. Recommended host: GitHub Releases on this public repository (`docs/DISTRIBUTION.md`). The APK made here is a test build signed with a throwaway key; the release keystore stays the owner's (D23) | The owner's decision 5, within `afterbell/CLAUDE.md` (no deploying or publishing) |
| F18 | Release builds hide the cheats panel, and co-op never shows it (TD3 closed) | A build shared with friends must not carry developer cheats; the release-preparation checklist lists it |
| F19 | Owner, 2026-12-21 (next milestone): the repo root gets a `CLAUDE.md` that imports `afterbell/CLAUDE.md`, and `.claude/agents`, `.claude/commands`, `.claude/skills` links to `afterbell/.claude/`; the one approved exception to keeping setup inside `afterbell/`. `settings.json` and `rules/` are not linked | Root-started sessions (mobile, web) did not load the game's agents and commands. Loading checked only by inspection here (NOT RUN: no live session started at the root) |
| F21 | Owner, 2026-12-21, chose "Bounded ledger" for TD1: the host keeps each friend's health and is the only judge of being down; the client still resolves dodge, guard and armour; rises are capped by regen (0.025/s) and a heal budget (one full heal, earned back over 60 s); full health after a down only after 1.5 s; a sent hit unpaid after 1.5 s is charged 40% of it against a generous maximum (100 + 12 per level) | Keeps combat feel; a cheater can skip avoidable hits but can no longer be immortal or heal at will |
| F20 | Owner, 2026-12-21: the co-op trust gaps come before more world content. TD2: the host refuses a client's round with no clear line (world layer) from where it last saw the shooter, and hits beyond a magazine between reloads (`ShotGuard`, refilled by a pause as long as a reload or a gun change, as the real gun allows) | The Dec 20 audit's top risks for PvP |
| F22 | Owner, 2026-12-22 (V1): the first Rojan mission is "The Road to the Village": an elder asks for help because the militia hold the outpost above the road; speak with the checkpoint's commander, clear the outpost, return. Fictional militia, no real group or event | Stage 4 of `VERTICAL_SLICE_PLAN.md`; names, words and customs still need review by someone who knows them |
| F23 | Owner, 2026-12-22 (V2): Rojan saves in its own file | The story save cannot be harmed. Stage 4 |
| F24 | Owner, 2026-12-22: stages 2 to 5 of the slice are built together, not one by one | "Merge it and start all other stages together" |
| F25 | Choices made while building them: the mission and the save are for playing alone (co-op is as before); its reward is a vest that takes 20% off damage; its people are named by role only; health returns alone after 9 s without a hurt, 7 a second (`RojanRecover`), because Rojan has nothing that heals | Easy to change: `quests_rojan.gd`, `rojan_mission.gd`, `rojan_recover.gd` |
| F26 | Owner, 2026-12-22: the slow health return when playing alone stays; the mission's text goes to someone who knows the culture, with `docs/CULTURE_REVIEW.md` as the sheet | "Do all", in answer to those questions |
| F27 | A phone at medium has its own values (`Settings.phone_value`): the presets stay four, and medium on a computer is unchanged. Scans over 2,000 triangles are drawn from their own quarter-detail level (`RojanLite.quarter`), light copies start at 34 m, one shadow split to 40 m, small props and the land cast no shadow | Owner, 2026-12-22: "fix the medium graphics setting for phones". The baked detail levels carry a wrong error scale (12, 24, 48 m), so the engine never used them |
| F28 | Owner, 2026-12-22: Rojan represents all four parts of Kurdistan, with regional differences kept, not blended. Built as one tradition per civilian place (`RojanRegions`), sources and gaps in `docs/CULTURE_SOURCES.md`. The Old Village is unchanged | The owner's own words; the choice of which hamlet carries which tradition is mine and easy to change in one table |
| F29 | Real regions are named on screen when entering a hamlet ("Northern Kurdistan  -  Kurmanji"); no real town is named in the game | The owner asked for the regions by name; the older rule keeps real places out of conflict stories, and no fighting happens in the hamlets |
| F30 | "Finish the other stages too" was read as the slice plan's "later" list. Built: reputation and exchange, as hosts who become friends when deer is shared and then give a bed until morning; new regions, as F28. There is no money, so no shop counter. Single-player only | A small whole system rather than a shop with nothing to sell. Not built, with reasons: `VERTICAL_SLICE_PLAN.md` |
| F31 | The owner's production rules (2026-12-22) are kept in `docs/PRODUCTION_RULES.md` and bind later work | Owner's message |
| F32 | The performance test is exported only with the feature `testing`, set in both presets now. **Take it out of `custom_features` for a build for players** | The owner needs it in release packages; players should not have it |
| F33 | Everyday life: work, tea and one market, approved by the owner (2026-12-22). Scenery with people in it: nothing is bought, as Rojan has no money. The goods come from every hamlet, the sellers from the Old Village | Owner's message; rule 2, clothing is not mixed without a reason |
| F34 | The player can sit down to tea with a host; approved by the owner (2026-12-22). No reward beyond being met: hospitality is not a shop | Owner's message; PRODUCTION_RULES |
| F35 | A more realistic look within the Mobile renderer first: mountain shadows, sky openness and fine slopes are baked into one 1024 texture (5.3 MB of video memory, 2 MB in the package), since the sun stands still in Rojan. Trees stay as they are (F15) | Owner asked for a more realistic look, 2026-12-22; same draw calls and triangles on a phone |
| F36 | Rojan builds in slices during a load (`LoadPacer`, static, no autoload) and in one call everywhere else, so tests and tools are unchanged. Exports use the shader baker, so they go through `tools/export.sh` | B19; Android answers leave and return on the game's own thread |

## Questions for the owner

| # | Question | Default until answered |
|---|---|---|
| Q1 | Allow a small root `.claude/` (or a root `CLAUDE.md` of a few lines) that points to `afterbell/`? Without it, `/audit` and the specialist agents do not auto-load on Claude Code mobile | Work as `afterbell/CLAUDE.md` describes: skills load on demand; agents run by hand |
| Q2 | Is `docs/MASTER_GAME_DESIGN.md` now approved (it still says PROPOSED)? | Treat the 2026-12-20 brief as approved direction; do not edit that file |
| Q3 | Future of the mythology mode: keep as its own mode, convert, or retire? | Keep; change nothing in it |
| Q4 | One product name (AFTERBELL / null-mythology / NULL-METHOLOGY)? | Use NULL-METHOLOGY in new framework docs; leave the code's name alone |
| Q5 | iOS: dropped for good? | Android + Windows only |
| Q6 | Forward+ renderer on Windows? (`docs/ROJAN_SLICE.md` §4) | Stay on Mobile everywhere |
| Q7 | Fix the multiplayer trust gaps (TD1–TD3) before more Rojan content? | Recommend yes; see `AUDIT_REPORT.md` §8 |
| Q8 | May a CI workflow be added at the repo root (`.github/workflows`)? | No CI |

## Note on command names

The commands use the names the brief asked for. Some Claude Code versions have
a built-in command with the same name (for example `/plan`); if one runs instead
of the project command, ask for the skill by name ("use the godot-development
skill, plan section"). Not checked here, since no live Claude Code session was
started in `afterbell/`.

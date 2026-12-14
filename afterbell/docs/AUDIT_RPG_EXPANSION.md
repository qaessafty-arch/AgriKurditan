# Audit for the RPG, open-world, multiplayer and iconography expansion

Step 1 of the expansion directive's development order: what exists today,
measured against each section of the directive. Audited on 2026-12-14 on
branch `claude/brave-allen-kji988`, which contains the 12-chapter campaign.

**Totals:** 98 GDScript files, about 13,400 lines, 86 headless tests (all
passing).

Statuses used below:
- **Built:** exists, and the tests exercise it.
- **Partial:** some of it exists.
- **Missing:** none of it exists.

Nothing in this audit has been checked on a real phone.

## A. RPG architecture

| Requirement | Status | What exists |
|---|---|---|
| Character creation | Partial | `CharacterAppearance` holds styles and colours for the one fixed protagonist, Wren. No creation screen, name or build choice |
| Attributes (strength, agility, vitality, intelligence, dimensional energy) | Missing | Stats are fixed maxima in `player_stats.gd`, raised only by skill nodes |
| Levels and XP | Built | `Campaign.add_xp`, level-ups and an XP bar. Levels grant skill points only |
| Flexible builds, no class lock | Partial | Three skill branches (Blade, Veil, Body; 16 nodes), two power slots, six blades. No respec |
| Weapon mastery | Missing | |
| Equipment slots, armour, accessories | Missing | The blade is the only equipment |
| Rarity, loot | Missing | Drops are health and energy pickups only; rewards are fixed per chapter |
| Crafting and upgrading | Missing | |
| Skill trees, ability progression | Partial | One tree. Powers do not level up |
| Relationships, dialogue choices | Missing | Dialogue is linear (`DialogueBox`). There are no choices |
| Factions, reputation | Missing | |
| Main, side, faction and personal quests | Partial | Only the linear main chapters. No quest system |
| Consequences | Missing | |
| Bestiary, discovery records | Partial | A lore journal (two stones per world). No bestiary |

## B. Open world

| Requirement | Status | What exists |
|---|---|---|
| Explorable regions per dimension | Partial | `DimensionBuilder` makes a linear route of 3 arenas and a boss per world. These are levels, not regions |
| Settlements, cities, NPCs, schedules, shops, merchants | Missing | There are no NPCs at all. Marsh, Teo and the Curator exist only as dialogue lines |
| Dungeons, caves, ruins, temples, secrets | Missing | |
| Dynamic encounters, rare creatures, world events | Missing | Encounters are scripted arena waves |
| Collectibles | Partial | Three echo shards and two lore stones per world |
| Hidden bosses, puzzles | Missing | |
| Fast travel, discoverable portals | Partial | Chapter select replays a chapter. No in-world travel network |
| Academy as hub | Partial | The courtyard is Chapter 1's level. It is not yet a hub you return to |
| Persistent dimensional map | Missing | |
| World streaming and memory budgets | Partial | Two dimensions are swapped in the slice. Each chapter is loaded whole. `PERFORMANCE.md` sets budgets, but none are measured on a device |

## C. Multiplayer

| Requirement | Status | What exists |
|---|---|---|
| Any networking | Missing | No networking code anywhere |
| Plan | Exists | `MULTIPLAYER.md` chooses Nakama with authoritative match handlers (inputs only from clients, server snapshots), and Docker Compose for local development |
| Offline single-player | Built | The game never needs a connection |

Nothing in sections C or D can be marked done without a running server.
The Docker CLI is present in the build container (whether its daemon runs
is not checked yet), so a local Nakama and PostgreSQL can be started for
real two-client tests. Production hosting, accounts, moderation staffing and
store policies are owner decisions.

## D. World activity

Missing. Enemies exist only inside arenas, and there is no world simulation
outside the player's current scene.

## E. Iconography

| Requirement | Status | What exists |
|---|---|---|
| Icon family | Missing | The only icon is the app's own (`icon.svg`). Touch buttons and menus use text labels such as STRIKE and BLINK |
| Registry, states, accessible descriptions | Partial | `TouchButton` already draws pressed, dimmed (disabled), cooldown-ring and active states. A shared registry and descriptions are missing |

## F. HUD

| Requirement | Status | What exists |
|---|---|---|
| Health, stamina, energy | Built | |
| XP | Built | |
| Boss health | Built | |
| Objective | Built | |
| Interaction prompt | Built | |
| Ability slots and cooldowns | Built | |
| Active weapon | Missing | |
| Status effects on the player | Missing | Enemies have statuses; the player HUD does not show any |
| Visibility profiles (exploration, combat, dialogue, boss, menu) | Missing | Dialogue hides nothing |
| Portrait and landscape layouts | Built | Tested for both |
| Left-handed mirroring | Built | Tested |

## G. Design system

| Requirement | Status | What exists |
|---|---|---|
| Theme tokens | Built | `UITheme`, `ThemeRegistry`, one accent per dimension |
| Components | Partial | Buttons, panels, sliders and dialogs exist. Inventory slots, equipment panels, map markers and multiplayer panels are missing |
| Accessibility | Built | Text scale, high contrast, reduced motion, button scale, left-handed layout |
| Localisation | Missing | No `tr()` calls; all strings are hard-coded English |

## Conflicts with the directive

1. **Different worlds.** The directive extends a "Twelve Myths"
   specification whose worlds are Mesopotamia, Greece, Egypt, Norse, Persia,
   Celtic, Japan, China, Maya, Slavic, the Echo Realm and the First Gate.
   That specification is not in this repository. The shipped game's worlds
   are the Echo Realm, Lost Garden, Shattered Halls, Forgotten Underground,
   City Without Sun, Crimson Frontier, Silent Archive, Mirror Kingdom, Storm
   Above, First Gate and Curator's Domain, with the story in `STORY.md`.
   "Preserve all existing mythology" cannot hold for both lists. Only two
   names appear in both: the Echo Realm and the First Gate.
2. **Scale.** Each item under A to G is weeks of work. The directive's own
   order (finish one complete region and real online co-op before
   expanding) is the only way to report honest, tested results.

## Proposed next steps (directive order)

| Step | Work | Proof it works |
|---|---|---|
| 2 | RPG data: attributes, an item model (slot, rarity, affixes), inventory, equipment, loot tables, quests as data with conditions and consequences, factions and reputation | Unit tests for every rule; save round-trip |
| 3 | Region architecture: streamed cells, points of interest, NPC schedule clock | Load and unload tests, memory figures from the profiler |
| 4 | One save model for the slice, the campaign and the RPG layer, with versioned migration | Migration tests from today's save files |
| 5 | Multiplayer: Nakama in Docker, then a Godot client | Real two-client headless tests against the local server |
| 6 | Icons: SVG sources and a registry, states, descriptions | Rendered contact sheet; a test that every HUD control has an icon and a description |
| 7 | One complete region | Played end to end, with screenshots |

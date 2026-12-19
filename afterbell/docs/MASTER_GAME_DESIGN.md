# NULL-METHOLOGY: master game design

Status: **PROPOSED**. The owner has not yet approved this direction (see
`PROJECT_AUDIT.md`, section 11). This file sets the directive's target
beside what the game is today, so the gap is plain. It is not a
description of features that exist.

## 1. The game today (as built)

Source: `docs/STORY.md`, `docs/CHAPTERS.md`, `docs/THEMES.md` and the code.

- `null-mythology` 0.14.0: a third-person fantasy action-adventure. A
  student of the Afterbell academy crosses the Veil into ten mythological
  lands, joined into one streamed continent.
- 12 chapters, each with a power (Veil Pulse to Afterbell Toll), sword,
  lance and staff combat, bosses and Titans.
- Open lands with villages, NPC daily routines, quests with branching
  dialogue, gathering and crafting, shrines and clues, weather, fire and
  elements, swimming, diving, marked climbing, and three tameable mounts.
- Co-op for 2 to 4 players over ENet, one player hosting.
- Stylised low-poly look, Android first.

## 2. The directive's target

- A third-person open-world action RPG with a modern, military-inspired
  adventure. Single-player and co-op matter equally.
- Setting: **Rojan**, a fictional contemporary Kurdish-inspired region.
  Its heritage shows through architecture, languages, clothing, crafts,
  music and history, and is not reduced to conflict.
- A realistic look. Android and Windows PC.
- Six design regions, built one at a time, with the first made fully
  detailed:
  1. Zagros Highlands;
  2. Old Settlements;
  3. Modern Rojan City;
  4. Industrial District;
  5. Mountain Frontier;
  6. Ancient Territories.
- 12 chapters: Return, Roots, Unrest, Divided, The Highlands, Hidden
  History, The City, Consequences, The Frontier, Broken Trust, The Turning
  Point, A New Beginning.
- Systems the game does not have yet:
  - firearms with aiming and recoil;
  - wheeled vehicles;
  - factions;
  - Kurdish (Sorani, Kurmanji, with Badini represented), Arabic and
    English text and voice;
  - male and female character customisation;
  - crouch, crawl and vault;
  - a historical discovery system of manuscripts, inscriptions,
    photographs and oral histories.

## 3. How the existing systems map onto the target

| Target | Existing base | Gap |
|---|---|---|
| Regions and streaming | `Continent`, `RegionStreamer`, `RegionBuilder`, `region_*.gd` data | 160 m tiles are small for highlands and a city; needs finer streaming cells and new builders for streets and buildings |
| Villages, markets | `RegionBuilder._house`, `GreekHouse`, NPC schedules (market, work, prayer) | Kurdish architecture models; market stalls; interiors |
| City | none | streets, traffic, multi-storey buildings, interiors |
| Civilians | `NPC` | conversations between NPCs, reactions to events |
| Hostile AI | `Enemy` senses, patrol, search, retreat, guard, `CombatDirector` tokens | human enemies with ranged weapons, cover, surrender |
| Wildlife | `Creature` | regional species (the current ones are mythic) |
| Melee | `PlayerCombat`, `WeaponFamily` | knives and traditional blades fit the existing families |
| Firearms | none | new system |
| Vehicles | `mount_rider` (enter, ride, exit, camera, co-op sync) | wheels, suspension, engine audio |
| Discovery | `discovery.gd` (shrines, clues) | items such as manuscripts and photographs, with their text |
| Missions | `QuestDB`, `QuestLog`, dialogue effects | factions, checkpoints, cooperative missions |
| Weather | `Weather`: clear, cloudy, rain, snow, fog | heavy rain, storm, wind state |
| Save | `Campaign` (atomic, backup, migration) | new data: factions, vehicles, customisation |
| Co-op | `Net`, `NetWorld` | host-validated movement, shared missions, relay for internet play |
| Look | stylised | realistic: new art throughout |

## 4. Cultural content: rules for this project

- No historical or cultural claim enters the game as fact without a
  source, recorded beside the content (for example in
  `docs/CULTURE_SOURCES.md`, to be created).
- Language text is written or checked by a fluent speaker of each variety
  before it ships. Machine translation is only a placeholder, and is
  marked as one.
- Music is original or properly licensed; the licence is recorded in
  `docs/ASSETS.md`.
- Rojan is fictional. Real places and communities are not used in
  conflict storylines.

## 5. First playable target (once approved)

A single detailed region, as the directive asks. **Old Settlements** fits
best, because the village, NPC, quest and discovery systems already exist
for it. It would hold:
- one village with Kurdish-inspired stone houses;
- a market;
- NPC routines;
- three quests;
- a discovery chain;
- walkable hills around it.

Firearms and vehicles would not be in this first region. The order is the
owner's call (`IMPLEMENTATION_ROADMAP.md`).

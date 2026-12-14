# 4. Content and world production plan

## 4.1 Region template

Every region is built to the same checklist so none ships empty. A region is
"content complete" only when every row is in the running game and covered by
a test or a recorded playthrough.

| Element | Count per region | Notes |
|---|---|---|
| Size | 0.5-1 km² playable | Streamed in cells of 64 m |
| Settlement | 1 (hub town) + 1-2 hamlets | Shop, crafter, quest givers, faction lead |
| Named NPCs | 8-12 | Schedules: day work, evening home, festival |
| Main-quest steps | 5-8 | The existing chapter, expanded |
| Side quests | 6-10 | At least two that change world state |
| Faction | 1 regional faction | Reputation ranks 0-5 |
| Dungeon / cave / temple | 2 | One story, one optional |
| Points of interest | 12-20 | Ruins, shrines, viewpoints, lairs |
| Secrets | 5-8 | Gated by blink, Titan strength or puzzles |
| Enemy families | 3-4 + regional variants | |
| Mini-bosses | 2-3 | |
| Warden (major boss) | 1 | Unique model and arena |
| Titan encounter | 1 | Optional giant-scale fight |
| Portals | 2-4 gates | Linked into the Echo Realm network |
| Collectibles | 30-40 | Lore, echo shards, relic fragments |
| Unique weapons | 2-3 | One Mythic |
| World events | 3 | Timed or random |

## 4.2 The twelve regions

The cultural framing rules in [`../STORY.md`](../STORY.md) apply: no deity as
villain, tales not rewritten, original names where a tradition is sacred.

| # | Region | Settlement | Faction | Warden | Titan encounter | Signature traversal |
|---|---|---|---|---|---|---|
| 1 | Mesopotamia | Uruk's river quarter | The Tablet Scribes | Humbaba | A cedar colossus walking the forest edge | Ziggurat terraces |
| 2 | Greece | A Cretan harbour town | The Harbour League | Talos | Talos at full size (Stone Titan duel) | Cliff blink chains |
| 3 | Egypt | An oasis temple town | The Keepers of Noon | The Sphinx | A sand colossus at the frozen sunset | Shifting dunes |
| 4 | Norse | A longhouse village | The Hearth-Holders | Hrimgard | A frost giant march (Infernal vs Frost) | Ice floes |
| 5 | Persia | A garden city of iwans | The Mirror Guild | The Simurgh | A bound roc in the mountains | Mirror portals |
| 6 | Celtic | A crannog lake village | The Oak Circle | The Antlered King | A walking hill of oak | Mist paths between stones |
| 7 | Japan | A shrine town | The Lantern Wardens | Kitsune of Nine Tails | A mountain-sized oni of the Curator's making (original) | Gate-to-gate dashes |
| 8 | China | A cliff monastery | The Ink Brotherhood | The Azure Dragon | A stone river guardian (original) | Floating peaks |
| 9 | Maya | A jungle city plaza | The Ballcourt Keepers | Camazotz | A storm-born jaguar colossus (original) | Canopy routes |
| 10 | Slavic | A birch-wood village | The Firebird Lodge | Koschei the Deathless | A walking hut-fortress (original, not Baba Yaga's) | Seasonal forest |
| 11 | Echo Realm | The Lighthouse of Voices | The Listeners | The Curator's lieutenant (original) | An echo leviathan | Archipelago of portals |
| 12 | First Gate & Curator's Domain | The Archive Antechamber | — | The Curator | The Curator's own Titan form (finale) | The archive's shifting shelves |

Original giants stand in wherever a tradition has no fitting colossus, so no
real figure is turned into a monster.

## 4.3 Production order

1. **Vertical region:** Greece (smallest scope, Talos is a natural Titan
   duel). Built fully to the template in Stage 2 + Stage 4 before any other
   region expands.
2. **Echo Realm** next, because it is the portal network every other region
   plugs into.
3. Remaining regions in story order, two at a time, each reviewed against
   the template.

## 4.4 Asset pipeline

| Asset | Today | Plan |
|---|---|---|
| Architecture | Procedural `MeshKit` | Keep; add region kits (modular pieces) and baked LODs |
| Terrain | Flat floors and islands | Heightmap terrain per cell (Godot Terrain3D plugin or a MeshKit heightfield); evaluate in Stage 2 |
| Vegetation | Quaternius nature pack | Add per-region packs; MultiMesh instancing |
| Characters | 1 body + UAL1 animation library | Modular body parts for creation; licensed or commissioned NPC sets |
| Creatures and bosses | Procedural shapes | **Needs art sourcing (owner decision 3).** Rigged models with attack animations; the biggest content cost in the project |
| Titans | — | Six rigged models; until sourced, a placeholder built from the player rig plus procedural armour, clearly marked as placeholder |
| Icons | Text labels | SVG icon family in-repo (Stage 6) |
| Audio | Numpy synthesis | Keep generator for UI and ambience; source recorded impacts, footsteps and music for release quality |

Licences are tracked in `../ASSETS.md`; only CC0 or explicitly licensed
assets enter the repo.

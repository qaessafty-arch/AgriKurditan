# Graphics roadmap (2026-12-26)

The order of work for the "Cinematic graphics and character overhaul", in the
brief's own phases. One phase at a time, small commits, each with the same
pictures before and after, the tests, and a way back. The slice is the Rojan
valley (base, Old Village, wood and road), as both of the owner's other
documents ask. No new regions meanwhile.

Findings C1 to C10: `CHARACTER_QUALITY_AUDIT.md`. V1 to V10: `VISUAL_QUALITY_AUDIT.md`.

| Phase | What | Files | Gain | Risk, and the way back | State |
|---|---|---|---|---|---|
| A | Audit and baseline | docs, `tools/character_showcase.sh` | - | - | Done |
| B | Art direction and standards | `ART_DIRECTION.md`, `CHARACTER_PIPELINE.md` | One look | Text only | Done |
| C | Hero's proportions, then all men (C1, C2, C4) | `tools/assets/build_people.py`, `people_finish.py`; `player/rojan_men.gd`, `stance.gd` | Highest | Weapon hold, riding hands, footing, first person: their tests and pictures. Back: the old `people.glb` and textures from git | Done for all men; pictures `quality/overhaul/hero_1_after.jpg` |
| D | Cloth, colours, face (C3, C5 to C8) | `field_clothes.gd`, `people_folds.py`, `build_heads.py` | High | Clothing not reviewed. Back: revert | Colours, moustache, lips, strap done. Moving eyes and lips done (`person_face.gd`). Hair: not |
| E | Movement (C9) | `stance.gd`, `player_animator.gd` | Medium | Feel changes: the owner must try it. Damage, speed and network stay | Gaits, idles, talking and stepping feet: TESTED (F62). Reload per gun, wounded walk: not made |
| F | Light and depth (V4, V10) | `rojan_light.gd`, `scenes/rojan/rojan.gd` | High | Too dark or washed out: day, dusk, night, rain, indoors checked | Done (V4, V10) |
| G | Trees in groups, grass in drifts, village ground (V2, V5 to V9) | `rojan_trees.gd`, `rojan_grass.gd`, `rojan_village.gd`, terrain shader | High | Same seed on every device; trees keep out of roads and homes. V3 waits for a phone report | V2, V5 to V9 done; no trodden ground drawn at each door yet; V3 waits |
| H | Phone and PC cost | benchmark, `GRAPHICS_PRESETS.md` | - | Needs the owner's phone | 43 MB of graphics memory saved; speed NOT RUN |
| I | Co-op checks | `tools/rojan_net_smoke.sh`, `net_smoke.sh` | - | Looks send nothing new | After each phase |
| J | The slice polished | all above | - | - | |

## Rules for every phase

- Medium on a phone stays under 300 draws and 500,000 triangles, Windows high under
  1,500 and 3 million; a person under 25,000 triangles and 2 draws.
- A picture proves a look, a test proves a rule, and only a device proves speed.
- Working systems are kept. An asset is replaced, not deleted, unless the owner
  agrees.
- Nothing a preset changes may help in a fight.

## Waiting for the owner

1. The 3-minute performance test on Medium (`DEVICE_TEST.md`). V3 and phase H wait
   for it.
2. A reviewer for clothing.

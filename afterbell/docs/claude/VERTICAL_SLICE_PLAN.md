# Vertical slices: audit and plan (2026-12-22)

For the owner's brief "AAA open-world game transformation". Audited commit:
`main` `8ff48b3`. Phase A (audit) and phase B (plan) only: **no game code was
changed**. Status words as in `SYSTEM_INVENTORY.md`. Nothing is VERIFIED: no
person has played this build.

## 1. How it was checked

- Code and docs read; earlier audits (`SYSTEM_INVENTORY.md`,
  `ENVIRONMENT_AUDIT.md`) used as dated evidence.
- Tests: 664, 0 failed, on the merged branch's code before the merge commit;
  **not re-run** for this audit.
- **Scripted playthrough** of Rojan (headless, medium): the real scene and
  the real movement input, four short runs.
- Four pictures at eye height (high preset, Mobile renderer, 1280 x 720).
- Android device, Windows PC: NOT RUN.

## 2. What the playthrough showed

| Check | Result |
|---|---|
| Walk 169 m of open country into the Old Village | Arrives, 0 s stuck |
| Sprint 157 m into the village from the other side | Arrives, 0 s stuck |
| Sprint 236 m from inside the wood to West Terrace Hamlet | Leaves the wood; the straight line ends at a house's stone wall 17 m short (correct: it is solid) |
| Jump / reach 4 m/s / stop | 1 / 10 / 8 frames at 60 FPS |
| Longest frame while walking (no drawing) | 57 to 125 ms: hitches as the land streams in; cause not traced |
| Things to interact with on the whole map | **2**: hand in game, drive the car |
| Remove 6 militia, hand in 2 hares, save, load | **Everything is lost**: 25 militia again, 0 hares |

**The main finding: Rojan is a sandbox, not yet a game.** It has land,
soldiers, hunting and weather, but no mission, nobody to talk to and no save.
Story mode has all three and they are tested.

## 3. Inventory against the brief

| Area | Status | Evidence and gap |
|---|---|---|
| Terrain, river, lake, roads, 9 villages and hamlets, citadel | WORKING | `world/rojan/`. No bridge, cave or abandoned place; falls are wet rock |
| Forest | PARTIALLY WORKING | 38 stands. **Trunks wear the `weathered_planks` texture** (`rojan_trees.gd:99`); leaves are large flat cards; leaf litter is bright orange |
| Grass and meadow | PARTIALLY WORKING | Grass ends at 30 m in a visible line against smooth ground; 7 meadows |
| Village to countryside | PARTIALLY WORKING | Orchards and walls exist; between them and the woods the land is bare |
| Characters | WORKING, look awaits the owner | Four men's heads, one woman's body and face; four looks a side. No customisation beyond the co-op look |
| Movement | WORKING | Walk, jog, sprint, crouch, jump, vault, climb, swim. **Prone: MISSING.** Climbing holds the jump pose |
| Animation | PARTIALLY WORKING | 43 CC0 clips. No rifle, strafe, prone, turn or climb clips; the rifle pose is computed (`rifle_hold.gd`) |
| Rifle combat | WORKING, feel not played | Aim, recoil, hits, reload, ammunition. One weapon on Rojan; switching exists in story mode only |
| Enemy AI (Rojan) | PARTIALLY WORKING | Idle, patrol, alert, fight, cover, flinch. No retreat, surrender or proper search |
| Villagers | PARTIALLY WORKING | Walk, stand, go in at dusk. No talking, body or reaction to gunfire |
| Missions, dialogue | MISSING on Rojan; WORKING in story | `quests/quest_log.gd`, `quest_db.gd`, `ui/hud/dialogue_box.gd` can be reused |
| Save, checkpoint, rest | MISSING on Rojan; WORKING in story | Nothing in `scenes/rojan/` or `world/rojan/` saves |
| Progression, inventory, shops, reputation | MISSING on Rojan; levels, items and standing WORKING in story | `rpg/`, `campaign/factions.gd` |
| Day, weather, seasons, wildlife | WORKING | No rain sound on Rojan |
| HUD | WORKING | Button size, position, opacity, camera sensitivity can be set. No mission marker on Rojan's map |
| Co-op | WORKING in automated checks | Two-process smokes. No shared missions |
| Quality profiles | WORKING | Low, medium, high, ultra; picked from the device. They cover the brief's Android Performance, Android High and PC Cinematic; four presets stay (F11) |

Draw calls / triangles in the four pictures (high): forest edge 316 / 1.20M,
in the forest 485 / 1.38M, village 584 / 1.44M, valley 466 / 0.91M. Windows
high budget 1500 / 3M: met. Frame time and memory on real devices: NOT RUN.

## 4. The slice

One place, not the whole map: **the Old Village and the hill citadel, the
wood and meadow beside them, and the road to the Valley Checkpoint.** The
rest keeps working as it is. One stage, one branch, one draft PR; the owner
plays each build before the next stage starts.

| Stage | Work | Done when |
|---|---|---|
| 1 Environment | Real bark (Poly Haven, CC0); smaller, denser leaves; natural litter colour; grass that thins into the ground instead of stopping; fields, hedges and shrubs between wood and village; a footpath joining them; trace the streaming hitches | Same four cameras before and after; low stays under 300 draws in the views it meets now; a scripted walk from the wood to the village square |
| 2 Player | Start, stop and turn without foot slide; landing and crouch transitions; rifle walk and strafe if CC0 clips are found, otherwise reported missing | Foot-slide test for each gait; pictures of each transition |
| 3 Combat | One tuned encounter: militia who notice, search, take cover, fall back and give up the chase; clear impacts | Scripted fight through every AI state; host still decides damage |
| 4 Gameplay | People to talk to, one mission from start to reward, map marker, failure and retry, **save and load** | A scripted run does the mission, saves half way, loads and finishes it; bad save files refused |
| 5 Polish | Rain and forest sound, villagers reacting to gunfire, HUD pass, performance on every preset | Full suite, both co-op smokes, before and after table, packages |

The scripted playthrough becomes a project tool in stage 1 and grows with
each stage. A picture never counts as proof that something plays.

Reused, not rebuilt: `QuestLog`, `DialogueBox`, `Interactable`, `SafeFile`,
`RojanFolk`, `RojanSoldier`. No new autoload.

**Later, not in the slice:** prone, shops, reputation, more weapons, caves,
waterfalls, new regions. Where they stand (2026-12-22):

| Item | Status |
|---|---|
| New regions | Built as eight communities on the existing map (`RojanRegions`, F28): TESTED, culture not reviewed |
| Reputation, shops | Built as hosts, friendship and rest (`RojanHosts`, F30): TESTED. No money or shop counter |
| Prone | Not built: the CC0 animation set has no lying, crawling or lying-to-aim clip |
| More weapons | Not built: needs licensed models; the project has the sidearm and the rifle |
| Caves | Not built: the land is one height per point, so a cave needs its own kit of rock pieces and an entrance cut in the ground |
| Waterfalls | Not built: the river runs on a smooth bed; a fall needs a step in the bed and its own water and sound |

## 5. Risks

- Rifle, prone and climbing clips may not exist under a free licence that
  fits this skeleton.
- Denser vegetation costs frame time that only a phone can show.
- The mission's names, words and customs need review by someone who knows them.
- `player.gd` (914 lines), `rojan_settlements.gd` (761), `rojan_soldier.gd`
  (719) and `rojan.gd` (701) are over the 500-line guide: new work goes in
  new files.

## 6. Owner decisions

| # | Question | Recommended |
|---|---|---|
| V1 | The first mission | "The Road to the Village": an elder asks for help because the militia hold the outpost above the road; speak with the checkpoint's commander, clear the outpost, return. Fictional militia, no real group or event |
| V2 | Where Rojan saves | Its own file, so the story save cannot be harmed |

**Answered 2026-12-22:** the owner took both recommendations (F22, F23 in
`DECISIONS.md`) and approved stage 1.

## 7. Status

| Stage | Status |
|---|---|
| 1 Environment | TESTED 2026-12-22 (`docs/TEST_REPORT.md`); waiting for the owner to play it |
| 2 to 5 | Built together at the owner's word (F24). TESTED 2026-12-22 (`docs/TEST_REPORT.md`); waiting for the owner to play them. No CC0 clip exists in the library for walking with a rifle, strafing or turning on the spot: reported missing |

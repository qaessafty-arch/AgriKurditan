# NULL-METHOLOGY: implementation roadmap

The directive's phases, set against the real project. Every phase ends in
a launchable, tested build. Statuses: VERIFIED only after real play;
TESTED when automated tests pass.

| Phase | Work | Depends on | Status |
|---|---|---|---|
| 0 | Audit (`PROJECT_AUDIT.md` and the other docs listed there) | none | DONE (owner: "do everything by yourself") |
| 1 | Stabilisation (below) | approval | TESTED (see `TEST_REPORT.md`) |
| 2 | Character and movement: crouch, vault, ragdolls (the paused Stage 6); male body, customisation slots and crawl wait for assets | 1; body assets | TESTED for crouch, vault and ragdolls (below); the rest BLOCKED on assets |
| 3 | First detailed region (proposed: Old Settlements) | 1, 2; the identity decision; Kurdish architecture assets | TESTED as Rojan (the Old Village, mission, land); not played by a person, culture not reviewed |
| 4 | Gameplay: equipment generalisation, firearms if approved, factions, missions | 3 | TESTED for equipment records, the sidearm, factions and quest standing (below); Rojan's own factions and missions wait on Phase 3; the sidearm is found in Ash |
| 5 | World simulation: heavy rain, storm, wind; regional wildlife | 3 (done first: the weather needs no region) | TESTED for storms and wind (below); regional wildlife BLOCKED on assets |
| 6 | Vehicles and progression | 4 | TESTED for a single-player car and power mastery (below); a car is parked in Ash; co-op vehicles wait on the host owning them |
| 7 | Multiplayer hardening: host-validated movement, shared missions, relay (needs a server) | 4 | TESTED for host-checked movement (below); shared missions wait on Phase 4's missions; relay BLOCKED (needs a server) |
| 8 | More regions on the same architecture | 3 to 7 | in progress: eight hamlets, each after one part of Kurdistan, on Rojan's map, TESTED (`CULTURE_SOURCES.md`); separate maps not started |
| 9 | Polish, device profiling, release preparation | all | in progress: polish and packages made in the cloud; device profiling, signing with the owner's key and publishing NOT RUN (owner's steps) |

## Phase 1: stabilisation

No new gameplay. Goal: a repeatable test gate and the platform base.
Making the tests repeatable turned up six real bugs, which are fixed
(`CHANGELOG.md`). Results are in `TEST_REPORT.md`.

1. Make `test_zz_player_finish:test_planted_foot_holds_the_ground` and
   `test_zz_mount` independent of the random sequence and machine load.
2. Make `tools/net_smoke.sh` wait on conditions rather than fixed frames;
   target three clean runs in a row.
3. Atomic write and backup for `GameState` (as `Campaign` has).
4. Add a Windows Desktop export preset.
5. Localisation groundwork: locale settings, an empty translations list,
   a language setting. No strings moved yet.
6. Write `TEST_REPORT.md`, `ASSET_REQUIREMENTS.md`, `PERFORMANCE_REPORT.md`.

Exit check: full suite green three times in a row; smoke test green
three times in a row; Windows and Android exports build headless.

## Phase 2: character and movement

Built with the clips and rigs the game already has. Results are in
`TEST_REPORT.md`.

1. **Crouch** (Z, gamepad d-pad right, or the new HUD button): a 1.1 m
   capsule instead of 1.72 m, 1.6 m/s, the library's `Crouch_Idle` and
   `Crouch_Fwd` clips. Standing up checks for headroom first. Sprint and
   jump stand you up. Riding, swimming, climbing, the giant form, carrying
   and being down all end or refuse it.
2. **Stealth from crouching**: enemies see a crouching player at 55% of
   their sight range and hear one only within 2.5 m (5 m standing), and
   their line of sight aims at a lower chest, so a chest-high wall hides
   you.
3. **Vault**: JUMP while running at an obstacle 0.45 to 1.25 m high hops
   over it, or up onto it when it is deeper than 1.4 m. The arc is
   scripted (0.42 s) and the path is checked first: a solid top, room
   above it and somewhere to land. Taller walls stay with climbing, lower
   steps with the ordinary jump. It lives in `PlayerTraversal`, beside
   climbing and swimming, not in a new controller.
4. **Ragdolls** (`player/ragdoll.gd`): eleven physical bones built from
   the rig when the body falls, for the hero, every humanoid `Enemy` and
   the Hollow. Both rigs work (library and hero). Medium quality and up;
   at most four at once; the rest play the death clip, as everything does
   on low. The hero gets up where the body came to rest.
5. **Blocked**: the male body, customisation slots and crawl need assets
   that are not in the project (`ASSET_REQUIREMENTS.md`).

Not done in this phase: co-op friends see a crouching player walk upright
(the crouch state is not sent yet), and puppet enemies on a client play the
death clip, not a ragdoll.

## Phase 5: storms and wind

Done ahead of Phase 3, which waits on cultural sources; weather needs
none.

1. **Storms**: a third of the rainy six-hour slots are storms
   (`WorldClock.weather_at`, still deterministic per slot; the first day
   stays clear). A storm has 1.6 times the rain, slanted twice as hard,
   a dark slate sky, dimmer and softer sunlight and thicker valley fog.
2. **Lightning and thunder** (`world/storm.gd`): a strike every 5 to 14 s,
   0.3 to 3 km away. The sky flashes twice; the thunder follows at the
   speed of sound, quieter from further away.
3. **Wind**: storm wind (3.0, against 2.2 in rain) bends the trees and
   slants the rain harder. Walking straight into it costs up to 15% speed,
   walking with it gives 5% back. A wind howl loops through the storm.
4. **Sounds**: `thunder.wav` and `amb_wind.wav`, synthesised by the new
   `tools/audiogen/build_storm.py` (seeded, sample-free).
5. Villagers shelter from storms as they do from rain.
6. **Blocked**: regional wildlife (goats, foxes, birds) needs CC0 animal
   models that are not in the project (`ASSET_REQUIREMENTS.md`).

## Phase 4: equipment, sidearm, factions

Done ahead of Phase 3 as systems; the content that uses them (Rojan's
factions, missions, where the sidearm is found) waits on the region.

1. **Equipment** (`campaign/equipment.gd`): every piece of equipment is
   one kind of record (slot, weight, behaviour: melee or firearm,
   presentation), a view over `Arsenal.WEAPONS` (unchanged) and
   `Firearm.KINDS`. Gear other than blades is owned through a world flag
   (`gear_<id>`), so the save format is unchanged.
2. **Sidearm** (`combat/firearm.gd`, `player/player_firearm.gd`): 8 rounds,
   one every 0.3 s, a 1.6 s reload, full damage to 18 m falling to 45% at
   45 m. Each shot widens the spread (recoil) and it settles back. It aims
   at the locked target, else the nearest enemy in a narrow cone (scaled
   by the aim-assist setting), else straight ahead; walls stop shots. The
   shot is loud: enemies within 30 m learn where you are. Uses the
   library's `Pistol_Shoot` and `Pistol_Reload` clips, a plain box-built
   gun in the left hand, a tracer and synthesised sounds
   (`tools/audiogen/build_firearm.py`).
   Controls: L or B, the gamepad's Back button, and a Shoot button on
   touch (shown once owned; hideable). **Found in the Kingdom of Ash**: a
   crate by the parked car gives it once (see "Gear in Ash" below).
3. **Co-op**: a client's shot goes to the host as `request_shot`; the host
   checks the rate (4 a second), the damage ceiling, the range from where
   it believes the shooter is (MoveGuard) and a clear line of sight.
4. **Factions** (`campaign/factions.gd`): standing -100 to 100 in tiers
   (hostile, wary, neutral, friendly, trusted), kept in world flags. Two
   factions from the game as it is: the villagers, and the Hollow (fixed
   hostile). Rojan's factions are added as data after the cultural review.
5. **Missions**: the existing quest system gains standing. A side quest
   gives its people +5 unless its data says otherwise; main quests give
   none; a quest may require standing (`"min_standing"`). No existing
   quest is gated, so nothing changes for a current save.

## Phase 6: a car, and power mastery

1. **Car** (`vehicles/car.gd`): Godot's `VehicleBody3D` with four wheels;
   mass, engine, brakes, steering, top speed, reverse and suspension
   (travel, stiffness, damping, rest length, grip) are data in
   `Car.KINDS`. Modelled in code in flat colours: a side profile with
   wheel arches swept into the body, a glass cabin with pillars and roof,
   seats, dashboard, steering wheel, lights, bumpers and hub caps. The
   driver sits low in the front seat, head under the roof, seen through
   the glass; the hero's wings tuck in while seated (`player/wing_fold.gd`).
   The player uses the door with the contextual button, drives with the
   move stick (forward/back is throttle and reverse, left/right steers),
   holds jump for the handbrake, and gets out with the same button beside
   a free door (refused when both sides are blocked, except when downed).
   Seated with the library's `Driving` clip (the riding mode).
   **Single-player only**: in co-op the door stays shut until the host owns
   and syncs cars as it does props. **Parked in the Kingdom of Ash** (see
   "Gear in Ash" below). No engine sound yet.
2. **Power mastery** (`campaign/mastery.gd`): each power ranks up with use,
   I to III at 25 and 75 uses; each rank past I takes 10% off its energy
   cost and cooldown. A toast announces the rank. Kept in world flags, so
   the save format is unchanged. This answers the audit's "powers do not
   level up".

## Gear in Ash: the sidearm and car in a land

At the owner's request the sidearm and car are placed in an existing land,
the Kingdom of Ash, ahead of Phase 3 (`scenes/region/region_gear.gd`,
`RegionGear`; switched on by `"gear"` in the land's data).

1. **Where**: a seeded search of 240 points in a ring 6 to 34 m around the
   village picks a spot that is level under the whole car, not sea or
   sand, clear of buildings and props, and has a heading whose next 20 m
   stay level and open. Spots close to a path are preferred. The same
   land always picks the same spot.
2. **Car**: parked there facing the lane. Not saved: it is parked again
   whenever the land loads, and a driver is put out when the land goes.
3. **Sidearm**: a wooden crate beside the car, "Take the sidearm". It
   grants the sidearm, shows the controls, saves, and is gone; once owned
   it is not placed again.
4. Car fixes found while placing it: the body sits 0.45 m above its
   wheels' mounts (it scraped the ground), a parked car is woken by
   input (it slept and ignored the throttle), and getting out during the
   land's teardown no longer reads a transform outside the tree.

## Phase 7: host-checked movement

The host no longer believes every position a client reports
(`net/move_guard.gd`, `MoveGuard`):

1. **Speed limit**: a report may move a player at most 14 m/s on foot or
   40 m/s riding (with 25% allowance for packet timing and 0.5 m of noise
   per report), plus a 9 m budget for a Blink that refills in 1.5 s.
   A report beyond that is cut back to the limit and counted.
2. **Resync**: a player kept out of reach for 3 s (a long lag spike) is
   taken where they are, once, and that is counted too.
3. **Announced warps**: fast travel, respawn and any teleport longer than
   a Blink are announced by the client (`Player.warped`, sent as a counter
   in the state packet). The host takes the next report where it lands.
   A peer holds 3 such warps and earns one back every 6 s; more are
   refused, counted and cut like any other jump.
4. **Bad numbers**: positions that are not finite or lie outside the world
   are dropped on every peer.
5. The host's hit and pickup checks use the believed position, so a forged
   reach no longer lands a blow.

Limits, stated plainly: the client still moves itself; this stops a
speed hack or a forged position from counting at once, not a patient
cheat inside the speed limits. Real anti-cheat needs a server
(`MULTIPLAYER.md`, "Later").

Not done: **shared missions** need Phase 4's mission system first;
the **relay** needs hosted infrastructure and a budget.

## Rojan map, Stage 1: the land

Status: **TESTED**. Plan, comparison with the directive and later
stages: `ROJAN.md`.

- One 4 × 4 km map of highlands, river valley and a ring of mountains,
  streamed in 256 m chunks with collision round the player or the car.
- Photo-scanned ground, rocks, grass, herbs, bushes, a stump and a fallen
  trunk; the leaves cut out by Poly Haven's own alpha maps.
- Peshmerga, Varn Militia, contested and hunting ground, with a message
  on crossing. Nine named places joined by roads.
- The Peshmerga Forward Base with a cut-out fence, covered vehicles and
  the drivable car.
- Entered from the title screen (**Rojan**).

Not in this stage: soldiers, snipers and the scope (Stage 2), animals and
hunting (Stage 3), PvP and PvE (Stage 4), buildings and water (Stage 5).

## Rojan map, Stage 2: soldiers

Status: **TESTED**. Details and decisions: `ROJAN.md`.

- Varn Militia riflemen and snipers in seven squads. Peshmerga allies at
  three places. Four bot levels.
- The player's scoped bolt-action rifle, with head shots.
- Sight over the terrain, gunshots heard, allies called, sleep beyond
  480 m.
- Places cleared, a fighter count in the objective, waking at the base
  when downed.

Not in this stage: bullet drop, soldiers choosing new cover, a soldier
model, rifle sounds.

## Rojan map, Stage 3: animals and hunting

Status: **TESTED**. Details and decisions: `ROJAN.md`.

- Deer herds, hares, wolf packs and eagles, placed away from the
  soldiers, asleep beyond 480 m.
- Sight that crouching halves, gunshots heard, herds that bolt together.
- Wounds that bleed a trail; taking game and handing it in at the
  Hunting Lodge.
- The rifle aims at each target's own centre and size.

Not in this stage: realistic animal models, goats and boar, a lodge
building, hunting in co-op.

## Rojan map, Stage 4: co-op, PvP and PvE

Status: **TESTED** (two game processes on one machine). Details and
decisions: `ROJAN.md`.

- Sides chosen in the co-op menu; the host takes the session onto the
  map.
- Soldiers on the host, puppets on clients; soldiers fight the other
  side's players.
- PvP between sides, no friendly fire; every client round checked per
  gun by the host.

Not in this stage: tests on real devices, a kill feed, shared cars and
animals.

## Rojan map, Stage 5a: buildings and camps

Status: **TESTED**. Details and decisions: `ROJAN.md`.

- Village houses built in code from scanned textures, solid, off the
  roads and the soldiers' posts.
- Base, checkpoint and outpost buildings and props; the stronghold's
  stone fort with snipers on its towers; a house at the lodge.
- Ruined hamlets, shepherd camps and a power line between places.

Not in this stage: house interiors, trees, dense grass, a soldier model.

## Rojan map, Stage 5b: river and minimap

Status: **TESTED**. Details and decisions: `ROJAN.md`.

- Water along the river (a shallow stream, no carved channel).
- A Rojan corner map in the HUD's minimap slot.

## Rojan map, Stage 5b: dense grass

Status: **TESTED**. Details: `ROJAN.md`.

- Grass blades within 30 m of the player (22 m on a phone), meadows
  only.

## Rojan polish pass

Status: **TESTED**. Details: `ROJAN_SLICE.md` (section 2).

Next: the vertical slice (owner's direction, 2026-12-20): one polished
Kurdish mountain region, stages S1 to S7 in `ROJAN_SLICE.md`.

## Decisions taken without the owner

The owner said "do everything by yourself" after the audit. These calls
were made on that basis. Each is reversible, and none deletes anything.

| Decision | Choice | Why |
|---|---|---|
| Identity | Build Rojan alongside the mythology game; nothing is renamed or removed | the directive forbids deleting working features without approval |
| Platforms | Android and Windows Desktop export presets | the directive names both |
| Firearms | In scope, from Phase 4 | the directive asks for them; they come after the first region |
| Pull requests | One PR per phase into `main`, merged once its tests pass | the owner asked for merging ("don't forget merging"); deploying is still theirs |
| Assets | CC0, or original Sculta models | licences stay clean (`ASSET_REQUIREMENTS.md`) |
| Cultural content | Every reference needs a recorded source and a fluent reviewer; unreviewed work is marked as a placeholder | the directive forbids presenting invented history as fact |
| Firearm before the region | The sidearm is built and tested now, given out later | the systems need no region; the setting decides where it is found |
| Phase 4 factions | Villagers and the Hollow, from the current game | Rojan's factions need sources and a reviewer |
| Vehicles in co-op | Refused for now | a client's own car would move it faster than MoveGuard allows on foot, and the other players would not see the car |
| Gear placement | The sidearm and car go in the Kingdom of Ash now | the owner asked for them in an existing land; Ash is the first land; Phase 3's region may add its own |
| Warp budget | 3 announced warps, one earned back every 6 s | one per 6 s refused a respawn right after fast travel in the co-op smoke test |
| Test gate | Fixed frame time (`--fixed-fps 60`) by default, with `REALTIME=1` available | wall-clock runs varied with machine load and hid a real bug |
| Rojan map | One 4 × 4 km map as its own mode (title: Rojan); the story mode untouched | the owner asked for one huge map and chose the size and the separate mode (`ROJAN.md`) |
| Rojan's enemy | The Varn Militia, fictional | the owner chose a fictional militia; Peshmerga were asked for by name and are kept as defenders only |
| Rojan's assets | Poly Haven photo scans via GitHub CC0 mirrors, each LICENSE checked, files hash-checked | the owner asked for realistic CC0 assets from GitHub (`ASSETS.md`, with the gap list) |
| Rojan soldiers | A new `RojanSoldier` beside the story's `Enemy`, run by a node in the Rojan scene | `Enemy` is the Hollow (melee, glowing skin); no autoload is added (`ROJAN.md`, Stage 2 decisions) |
| `Firearm.MAX_RANGE` | 450 m, for the rifle | it is the longest reach of any gun; the co-op checks that use it loosen until Stage 4 checks each gun on its own |
| Rojan animals | A new `RojanAnimal` and a `RojanWildlife` node in the Rojan scene; low-poly CC0 deer and hare as placeholders | `Creature` needs physics ground, which exists only round the player; no realistic CC0 animals exist on GitHub (`ROJAN.md`, Stage 3 decisions) |
| Leaves without alpha | Alpha maps fetched from Poly Haven itself (the owner allowed its hosts); any leaf mesh without one is left out of the scatter | the GitHub mirrors hold JPEGs only; the owner asked never to trade quality for quantity, and leaf squares would be worse than none |

## Open items carried in

- The stacked PRs (#8, #11, #12, #13) reached `main` through PR #14;
  #9 and #10 were closed as already contained in it.
- Stage 6 (ragdolls) of the previous plan is done in Phase 2.

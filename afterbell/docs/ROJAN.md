# Rojan: the one big map

Status of Stage 1: **TESTED** (the automated tests pass; nobody has played
it yet, so nothing here is VERIFIED).

## What the owner asked for

> "One map, huge map, enormous features, animals, hunting, pvp, pve,
> polished, established, 3D models to everything necessary, Peshmerga
> territory, enemies territory, strong levels of bots, enemies, snipers,
> scope, and everything, compare to the file I gave."

Answers given in the session:
- size: **6 × 6 km** (4 × 4 until 0.15.0zzb, F113);
- the enemy is **a fictional militia**: the *Varn Militia*;
- the old mythology game **stays as a separate mode**;
- models: **CC0 packs from GitHub**, realistic over stylised, every
  pack's own LICENSE checked, organised folders, `ASSETS.md` with
  sources, an explicit gap list, placeholders only where needed and
  swappable, optimised for Godot, Android and PC, quality over quantity.

## Compared with the directive (`MASTER_GAME_DESIGN.md`)

| The directive | This map | Notes |
|---|---|---|
| Rojan, a fictional Kurdish-inspired region | Rojan, one 6 × 6 km map | Place names are plain English until a fluent reviewer gives Kurdish ones (section 4 of the directive) |
| Six regions, one fully detailed first | One map holding highlands, a village site, a river valley, a frontier pass and a stronghold site | The owner asked for one huge map rather than separate regions |
| A realistic look | Photo-scanned ground, rocks, grass and bushes (Poly Haven, CC0) | The player model is still the old stylised hero: a gap (below) |
| Firearms, vehicles, factions | A scoped bolt-action rifle for the player; militia riflemen and snipers; Peshmerga allies; the car at the base | Stage 2 (below). Soldiers wear a retinted placeholder body: no realistic CC0 soldier exists on GitHub |
| Wildlife | Deer herds, hares, wolf packs and eagles; hunting, blood trails, the Hunting Lodge | Stage 3 (below). The deer are this project's own models; the hare is too. Sheep and goats graze beside five hamlets (`rojan_flocks.gd`; not game, not saved, not sent in co-op) |
| Co-op | the existing co-op works in the story mode | Stage 4: co-op on this map, Peshmerga and Varn sides, PvP and PvE (two processes tested, not on devices) |
| "Real places and communities are not used in conflict storylines" | The owner asked for **Peshmerga** territory by name | The owner's own choice. To stay within the spirit of the rule: the enemy is fictional, no real place or real event is depicted, and the Peshmerga are shown as defenders, not in atrocities. Since Stage 4 a co-op player may take the fictional Varn side against Peshmerga players and bots: a two-sides match with no story and no harm to civilians. The owner should confirm this, and the Varn side in PvP, before anything story-led is written |

## The map (Stage 1, built)

- **Land** (`world/rojan/rojan_terrain.gd`): a height function for the
  whole square.
  - A limestone range rises across the north-east.
  - Rolling hills and a river valley run through the south-west.
  - A ring of mountains closes every side, so the edge is peaks, not a
    wall or a drop.
  - Places are levelled, and roads are cut level across between them.
- **Beyond the first country** (`world/rojan/rojan_outland.gd`, F113; nothing
  within 1,560 m of the middle moved when it was added):
  - west: the Long Valley, farmed, under a scarp;
  - east: the Dry Gorge and the Cliff Country;
  - south: the Far Hills and the Broken Hills;
  - north: the High Shelf and the Cold Saddle;
  - seven passes lead out through the old ring of mountains, and higher
    ones close the land at its new edge.
  - Built there (`rojan_outposts.gd`): two hamlets, a herders' rest, five
    militia camps, ruins and huts. Eight patrols walk beats of their own
    (`RojanForces.BEATS`).
- **Sides**: Peshmerga ground in the south-west, the Varn Militia in the
  mountains to the north-east, contested ground at the river crossing,
  and hunting grounds in the south-east. A message appears when you
  cross from one to another.
- **Places**:
  - Peshmerga Forward Base;
  - Valley Checkpoint;
  - The Old Village (site only);
  - River Crossing;
  - Militia Outpost;
  - Sniper Ridge;
  - Varn Stronghold (site only);
  - The High Pass;
  - Hunting Lodge (site only).
- **Streaming** (`rojan_chunks.gd`):
  - 256 m chunks, 24 × 24 of them, all drawn at all times;
  - vertex spacing 4 m near the player, then 8, 16 and 32 m;
  - meshes are built on worker threads;
  - collision is one height map over the 3 × 3 chunks round the player
    or the car being driven.
- **Rides** (F47), by the player's base: a horse, a giant eagle (wild
  since F117: it lives round the Hunting Lodge and is won with game)
  (`world/rojan/rides/`) and an off-roader (`vehicles/offroader.gd`).
  | | Keyboard | Touch |
  |---|---|---|
  | Ride, get down or out | E | the hand |
  | Whistle | U | CALL |
  | Horse | WASD; Shift gallop; Space leap; dodge key: hold it to a slower gait | the same buttons, relabelled |
  | Eagle | Space take off, hold to climb; crouch key held: dive; Shift: faster; dodge key: land; no stick: glide | the same |
  | Off-roader | WASD; Space handbrake; dodge key: lamps | stick, or GO and BRAKE |
- **Ground look** (`rojan_terrain.gdshader`):
  - seven Poly Haven photo textures, blended by height, slope and noise;
  - cliffs are projected from the side;
  - far ground is read at a larger scale, so the tiling does not show.
- **Scatter** (`rojan_scatter.gd`):
  - photo-scanned boulders, stones, rock faces, a stump and a fallen
    trunk;
  - grass clumps, low herbs and bushes, their leaves cut out by Poly
    Haven's alpha maps;
  - 64 m cells, seeded, so the same spot always holds the same things;
  - grass density follows the quality setting.
- **Base**: a chain-link fence (scan), two covered vehicles
  (scan), and the drivable car.
- **Entry**: the title screen's **Rojan** button. The mythology game is
  unchanged.

## Soldiers (Stage 2, built)

Status: **TESTED** (12 tests, `test_zz_rojan_soldiers`). Nobody has
played it yet.

| Place | Squad | Level |
|---|---|---|
| Peshmerga Forward Base | 4 riflemen at posts, 2 on patrol | Regular |
| Valley Checkpoint | 3 riflemen | Regular |
| Old Village | 3 riflemen | Recruit |
| Militia Outpost | 4 riflemen at posts, 2 on patrol | Regular |
| Sniper Ridge | 2 snipers, 1 rifleman | Veteran |
| Militia Stronghold | 6 riflemen at posts, 3 on patrol, 2 snipers | Veteran (snipers Elite) |
| High Pass | 4 riflemen, 1 sniper | Elite |

- **Bot levels** (`RojanSoldier.LEVELS`): Recruit, Regular, Veteran and
  Elite. Each step has more health, a quicker reaction, a shorter aim and
  less spread, and sees further (110 m to 230 m; snipers 1.9 times
  that). The game's own difficulty setting scales militia health and
  damage on top.
- **Sight.** A view cone, a physics line of sight (sandbags and walls
  block it), and a line over the terrain itself, because the ground's
  collision only exists round the player. A crouching player is seen from
  60% of the range. Gunshots are heard: the player's rifle carries 260 m,
  a soldier's 200 m, a sniper's 300 m. A soldier who spots someone calls
  allies within 70 m.
- **Riflemen** fire three-round bursts (8 damage a round). Spread grows
  with the target's speed and with each round of a burst. They walk to
  where they last saw you, but never more than 70 m from their post.
  Wounded below half health, they crouch.
- **Snipers** stay put and crouch. They take a long aim (1.3 s to 2.9 s by
  level), and their scope glints while they aim. Their aim settles 0.3 s
  before the shot on where you were then, so a target that keeps moving
  is missed. 48 damage a shot.
- **Cover.** Most posts have a sandbag wall in front (placeholder bags,
  `RojanKit.sandbag_wall`).
- **Sides.** Peshmerga fight the militia on their own; the player's shots
  pass through allies.
- **Sleep.** Soldiers more than 480 m from the player do not think and
  are hidden.
- **Places cleared.** When a place's last militia fighter falls, a toast
  says so, and the objective counts the fighters left.
- **Down.** A downed player is carried back to the Forward Base with full
  health.

**The rifle** (`Firearm.KINDS.rifle`):
- A bolt-action rifle: 5 rounds, 1.25 s between shots, 3.2 s reload.
- Damage: 62 up to 140 m, falling to 75% at 450 m. A head shot does 2.5
  times that.
- Scope: 4×. Spread is 0.04° scoped and 2.2° from the hip.
- The model is Poly Haven's `bolt_action_rifle_7_62`, baked to 10k
  triangles and carried across the chest.
- The lock-on control works the scope while the rifle is in hand: Tab,
  the middle mouse button, the right stick press, or the touch LOCK
  button. Looking through it narrows the view, slows the look speed by
  the zoom, brings the camera to the shoulder, and draws a black
  eyepiece with a crosshair and range ticks.
- The rifle belongs to Rojan. It is handed over by the mode, not through
  the campaign's gear flags, so the story save is untouched.

**Rounds that fly** (`combat/bullets.gd`, 2026-12-23):
- Each gun has a speed (`Firearm.KINDS`, 280 to 560 m/s, an average over its
  reach). A round falls 9.8 m/s² and strikes when it gets there: 0.36 s for
  the rifle at 200 m. Soldiers and snipers fire the same rounds and aim ahead
  of a runner. The story's pistol still strikes at once.
- Over the sights the hold for the fall is made for the player, and the lead
  as far as aim assist is set. Through the scope both are the player's to make:
  the centre is true at 100 m, the ticks under it are 200, 300 and 400 m, and
  the distance to what is looked at is written beside them.
- The scope drifts (0.16° standing, less crouched). Shift holds the breath for
  5 s. On a touch screen there is no key for it, so the drift is a third.
- Guns fall as bodies in the physics engine when their owner does; cases are
  thrown out; the bolt is worked after each rifle shot.
- Hits show their damage, added up beside the crosshair (Settings, "Damage
  numbers"). A struck chest is thrown and turned by the side that was hit; a
  soldier struck in the leg is slowed for 2.5 s.

Not in this stage:
- Soldiers look for cover in a fight (`RojanTactics.find_cover`); outside one they hold their post or walk.
- No vehicles for the militia. They do throw grenades (F48).
- Soldier and rifle sounds reuse the story mode's gunshot.

**Added 2026-12-23 (F48).** Grenade: T, left trigger, or its touch button.
Lie down: hold crouch; press it again to rise. Reload: R, or the reload
button on touch. Aiming while moving sideways steps sideways.

**Added 2026-12-24 (B34).** Gamepad: left shoulder reloads, right shoulder
changes gun, d-pad left calls the ride, d-pad up is first person. The same
buttons keep their story uses in the story.

## Animals and hunting (Stage 3, built)

Code: `world/rojan/rojan_animal.gd` (one animal), `world/rojan/rojan_wildlife.gd`
(placing them, the tally, the lodge). Tests: `test_zz_rojan_animals` (9).

What lives where:
- **Deer**: seven herds, each a stag and three does. Three graze within
  650 m of the Hunting Lodge, the rest anywhere open.
- **Hares**: twenty, eight of them near the lodge.
- **Wolves**: two packs of three.
- **Eagles**: three, circling 55 to 80 m up. Scenery only: they have no
  senses and are not game.
- Nothing grazes within 230 m of a soldiers' place, on the river, or on
  ground steeper than about 27°. Placement is seeded.

How game behaves:
- Deer and hares graze, eat and look round. A hunter in view makes one
  look up; if the hunter stays in view (or is close) it bolts, and its
  whole herd runs with it.
- Sight: a deer sees 95 m, a stag 110 m, a hare 45 m. A crouching hunter
  is seen from half as far, a still one from 80 %. Ridges block sight
  (the same terrain line the soldiers use).
- Hearing: a gunshot sends every animal within 80 % of its reach running
  away from it (the rifle carries 260 m). Soldiers and animals listen
  through one group, `rojan_ears`.
- Wounds: a hit that does not kill leaves the animal bleeding. It runs,
  drops a dark mark on the ground every 2 m, and falls when it has bled
  out (a light rifle graze: under half a minute). Head shots count.
- A dead animal shows **Take**. Taking it adds it to what the hunter
  carries; **Hand in game** at the lodge's table counts it as delivered.
  The HUD's objective line shows both.
- The tally is for the session only. Rojan is a separate mode, and the
  story save is not touched.

Wolves:
- A pack prowls. A wolf that sees a hunter within 60 m, hears a shot
  that close, or is shot, chases and bites (12 damage, scaled by the
  difficulty) every 1.3 s.
- A wolf cut below 30 % health breaks off and runs.
- Wolves do not hunt soldiers or deer.

The rifle against small game:
- `Firearm.pick` now asks a target for its own `aim_point()` and
  `hit_radius`. A hare is a 0.22 m mark 0.3 m off the ground, so a near
  miss is a miss.
- Soldiers use the same call, so the player's rounds now aim at a
  soldier's chest (1.2 m, 0.75 m crouched) instead of a fixed 1.1 m.

The Hunting Lodge:
- A picnic table with a lantern, barrels, two crates and an axe (Poly
  Haven, CC0) on the lodge's levelled ground. The table, barrels and
  crates are solid.
- There is no lodge building yet (Stage 5, `ASSETS.md`).

Not in this stage, honestly:
- Animals are low-poly game models, not scans (asset gap).
- No goats or boar (no CC0 model found).
- No skinning, meat or rewards beyond the count.
- Animals do not avoid steep cliffs once running, and do not swim.
- In co-op, each player hunts their own animals (Stage 4: not shared).

## Co-op, PvP and PvE (Stage 4, built)

Code: `world/rojan/rojan_net.gd` (`RojanNet`, which extends the story's
`NetWorld`), additions to `net/net.gd`, `world/rojan/rojan_soldier.gd`
(puppets) and `ui/menus/coop_panel.gd`. Tests: `test_zz_rojan_coop` (5)
and the two-process `tools/rojan_net_smoke.sh`.

How to play it:
- Title screen, then **Online Co-op**. Pick your side for the Rojan map:
  **Peshmerga** or **Varn Militia**.
- The host presses **Host World**, then **Enter Rojan**. Friends join
  with the code as before, and the host's welcome brings them onto the
  map. Friends already in the session follow the host there.
- Peshmerga start and wake at the Forward Base; Varn players at the
  Varn Stronghold.

Who fights whom:
- **PvE**: each side's soldiers fight the players of the other side.
  Peshmerga players fight the Varn bots beside the Peshmerga bots; Varn
  players fight the Peshmerga bots beside the Varn bots.
- **PvP**: players on different sides can shoot each other. A friend on
  your side cannot be hit (no friendly fire). Names show blue for your
  side and red for the other.

What runs where:
- Soldiers run on the host only. Each client builds the same soldiers
  (placement is seeded) and turns them into puppets that follow the
  host's snapshots, ten a second: position, facing, health, crouching,
  dead, and a sniper's scope glint. A soldier's shot on the host is drawn
  on every client.
- A client's round is checked by the host for that gun (`Net`):
  - the gun must exist;
  - its rate: one more than that gun's rounds a second (rifle 2,
    sidearm 5);
  - its reach: the gun's own range plus 6 m, from where the host last
    saw the shooter (rifle 456 m, sidearm 51 m), both to the point
    claimed and to where the target really is;
  - its damage: at most the gun's damage times its head-shot factor,
    plus half (rifle 232, sidearm 36).
  - Then the host checks sides (`RojanNet.apply_gun_shot`) and applies it:
    on its own soldier, on itself, or by sending the damage to the player
    hit, whose own dodge and guard still count.
- Each player's animals and hunting tally are their own and are not sent
  over the network (as gathering and loot are per player in story co-op).
  Their horse, eagle and off-roader are their own too, and the others see
  the one being ridden (`RemoteRide`).

Not in this stage, honestly:
- Not tested on two real devices or over the internet. The proof is two
  game processes on one machine.
- No kill feed or score board for PvP.
- Animals are not shared, and nobody can ride with, or on, another's mount.
- A modified client can still lie about where it stands (bounded by the
  move guard); there is no dedicated server.

## Buildings and camps (Stage 5a, built)

Code: `world/rojan/rojan_house.gd` (one house, built in code from scanned
textures), `world/rojan/rojan_settlements.gd` (what stands where). Tests:
`test_zz_rojan_settlements` (6).

What stands where:
- **The Old Village**: stone and mud-plaster houses with flat earth roofs,
  a parapet and timber beam ends, round a well and a fire pit. Doors,
  shutters, and benches, pots, buckets, ladders and gas bottles by the
  houses; some houses are ruins.
- **Peshmerga Forward Base**: block buildings, a generator, jerrycans,
  ammunition and military crates, a searchlight, road barriers and an
  iron gate in the existing fence.
- **Valley Checkpoint, Militia Outpost, the High Pass**: block huts with
  barriers, barrels, crates and tyres.
- **Sniper Ridge**: small stone huts round a fire pit.
- **Varn Stronghold**: a stone fort (Poly Haven `modular_fort_01`): four
  round towers, thick walls and a gate. The stronghold's snipers stand
  on the towers; its riflemen hold the yard.
- **The Hunting Lodge**: a stone house beside the table.
- **In the open**: twelve ruined hamlets and ten shepherd camps (a small
  stone shelter, a fire pit, a pot, a jerrycan and a stump), so the land between places is not
  empty.
- **A power line**: poles every 48 m, 8 m off the road from the base to
  the checkpoint.

How it is built:
- A house is one mesh: walls 0.5 m thick on a plinth that fills the slope,
  a door on the front, shutters and a flat roof. Each surface uses a
  scanned material (stacked stone, clay plaster, dry mud, weathered
  planks or concrete block) laid out by world position, so no texture
  stretches.
- Houses are solid: four wall boxes and a roof box.
- Nothing is built on a road, within 3.5 m of a soldier's post, or on
  top of another building. Rocks and bushes keep out of every footprint.
- Placement is seeded, so the map is the same every time.

Not in this stage, honestly:
- House interiors are empty and cannot be entered (the door is shut).
- No trees, dense grass or soldier model yet (gaps in `ASSETS.md`).

## River and minimap (Stage 5b, built)

Code: `world/rojan/rojan_river.gd`, `ui/hud/rojan_minimap.gd`. Tests: two
more in `test_zz_rojan_settlements` (8 in all).

The river:
- Water follows the river's whole course inside the map (about 4.7 km),
  16 m wide, laid as a ribbon a few centimetres over the valley floor in
  pieces of 256 m so far pieces are not drawn.
- The surface is dark green-grey water with slow ripples moving
  downstream and soft banks. No glow and no bright colour.
- It has no collision: the river is waded through, as before.
- Honest limit: the valley has no carved channel, so this is a shallow
  stream lying on the ground, not a deep river. Carving one would change
  the ground under places, roads and tests, so it waits.

The minimap:
- Rojan's own corner map takes the story minimap's slot in the HUD (the
  same layout, no new manager). The story mode's minimap is unchanged.
- It shows 320 m round the player: the land shaded from the terrain
  (grass, rock, snow), the river, the roads, and every place as a disc
  coloured by who holds it (green Peshmerga, red militia, sand
  contested, grey wild). A place off the map shows as a mark on the rim.
- It does not show soldiers or animals.
- A short tap on it, M, or Pause > Map and missions opens the whole map
  (`ui/menus/rojan_map.gd`, `rojan_map_panel.gd`; tests `test_zz_rojan_map`):
  zoom 1 to 8, places, rides, friends on your side, one mark of your own (gone
  once you are within 12 m, not saved), and each mission as it stands. The
  close-up land picture (512 px) is made on a worker the first time.

## Dense grass (Stage 5b, built)

Code: `world/rojan/rojan_grass.gd`. Tests: `test_zz_rojan_grass` (4).

- Grass grows blade by blade within 30 m of the player (22 m on a
  phone). Each clump is 14 thin, tapered blades built in code, five
  triangles each; clumps are drawn as one MultiMesh per 12 m cell.
- Blades lean in a slow wind in the shader, run from a dark root to a
  yellow-green tip, and turn straw-coloured on slopes and higher ground.
  They shrink to nothing towards the edge of the reach, so nothing pops.
  No glow; lit like the ground.
- Meadows only: none on the roads, the places' levelled ground, within
  9 m of the river, inside any building's or camp's clear ring, on slopes
  steeper than about 11 degrees or above 470 m.
- Placement is seeded per cell: the same ground grows the same grass.
- Cost, measured in the meadow view at medium quality: +15 draw calls and
  about 310,000 more triangles drawn (1.23 M with grass, 0.91 M without).
  About 9,400 clumps are held round the player on PC; a phone holds about
  a third of that.
- Not grass cards with a photo texture: no CC0 grass-card atlas was
  found that is both realistic and licence-clear, so the blades are
  geometry and colour only. A scanned texture could be added later.

## Polish pass (2026-12-20)

Details, the audit and the vertical-slice plan: `ROJAN_SLICE.md`.
- Sky: a Poly Haven photo sky (CC0), sun aimed from it, haze with aerial
  perspective (`scenes/rojan/rojan.gd`).
- Terrain shader: far ground in each texture's mean colour; cliffs greyed
  toward limestone; snow above about 820 m on gentler slopes only.
- River: `RojanTerrain` carves the bed (`_carve_bed`, `water_level`,
  `river_line`); `RojanRiver` lays level water and the lake. The bed only
  falls, from each end to the low basin. A place on the river (the River
  Crossing) is levelled at the water's edge as a ford.
- The road mask has three channels now: roads, the places' trodden ground,
  the river's bed.

## The communities (2026-12-22)

Each of the eight hamlets keeps one tradition from one part of Kurdistan;
none is a mixture and none is a copy of a real town. The table is
`game/world/rojan/rojan_regions.gd`; what has a source and what was filled in
is in `CULTURE_SOURCES.md`; what needs a reader is in `CULTURE_REVIEW.md`.

The fifteen places of the settled land and the two towns (F115) each follow one
of those named here (`like` in `rojan_regions.gd`).

| Part | Hamlets |
|---|---|
| Southern | West Terrace (after Badinan), Mill (after the Erbil plain); the Old Village as it was |
| Northern | Spring (after Hakkari), North (after Amed) |
| Eastern | South (after Mukriyan), Lodge (after Hawraman) |
| Western | Pasture (after Afrin), Riverside (after the plain round Kobani) |

A host lives in each hamlet (alone only, not in co-op): meet them, share a deer
and you are a friend, with a bed until morning. After the mission the map
points at the nearest hamlet not yet met.

## Missions

1. *The Road to the Village*: the militia hold the outpost above the road.
2. *The Medicine Box*: past Sniper Ridge to the North Hamlet.
3. *The People in the Fort*: free the teacher and the driver.

Alone, or shared by two Peshmerga players in co-op, where the host decides
every step. All three are fiction; their texts await review.

## Stages still to build

1. ~~The land, streaming, scatter, base, title entry~~ (Stage 1).
2. ~~Soldiers, snipers, the scoped rifle, bot levels~~ (Stage 2, above).
3. ~~Animals and hunting~~ (Stage 3, above). Goats and boar wait for
   models.
4. ~~PvP and PvE on this map in co-op~~ (Stage 4, above).
5. **Buildings and polish.**
   - ~~Kurdish stone houses for the Old Village~~ (Stage 5a).
   - ~~Base buildings, the stronghold and the lodge~~ (Stage 5a).
   - ~~Water in the river~~ (Stage 5b, a shallow stream).
   - ~~Dense grass near the player~~ (Stage 5b, blades in code).
   - ~~A Rojan minimap~~ (Stage 5b).
   - A soldier player model.
6. **Publishing.** Only with the owner's explicit approval (standing
   rule).

## Decisions taken in this stage

| Decision | Choice | Why |
|---|---|---|
| Map size | 6144 m square, 24 × 24 chunks of 256 m | The owner chose 4 × 4 km, and in 2026-12-28 a larger one; a power-of-two chunk fits the height grid |
| Enemy | Varn Militia, fictional | The owner chose it; it keeps real groups out of the conflict (directive, section 4) |
| Mode | Separate, from the title screen | The owner chose it; the story mode is untouched |
| Assets | Poly Haven through the zuujis-cc0 GitHub mirrors | They are realistic photo scans; each mirror's LICENSE is the CC0 1.0 text and every file is checked against the mirror's SHA-256 |
| Rejected scans | `fir_tree_01` (465 MB), `pine_sapling_medium` (256 MB) | Film-quality scans, far beyond a phone; no game-ready realistic tree is on GitHub (gap) |
| Heavy scans | Baked to 4k to 14k triangles with Godot's simplifier, plus automatic LODs (`tools/bake_rojan_lods.gd`) | 12k to 156k triangles each in the scan |
| Leaves and wire | Cut out by Poly Haven's own PNG and Alpha maps (`fetch_rojan.py --alpha`, MD5-checked); a leaf mesh without one is left out, not drawn as squares | The mirrors hold JPEG colour maps only, which have no alpha |
| Collision | One height map over 3 × 3 chunks | A shape per chunk stopped a walker dead on the seam (test `test_walking_over_a_chunk_edge_keeps_the_feet_on_the_ground`) |

## Decisions taken in Stage 2

| Decision | Choice | Why |
|---|---|---|
| Soldier code | A new `RojanSoldier`, not another `Enemy` archetype | `Enemy` is the story mode's Hollow: melee timing, a glowing rim shader and arena tokens. Soldiers share its parts (`Firearm`, `Hit`, `CharacterModel`, `PlayerAnimator`, `Ragdoll`, the combatant group) without changing it |
| Managers | `RojanForces` is a node in the Rojan scene, not an autoload | the standing rule against duplicate managers |
| Footing | Soldiers stand on `RojanTerrain.height()`, not physics ground | the ground's collision exists only round the player; snipers 400 m away would fall through |
| Scope control | The lock-on control, while the rifle is held | lock-on means nothing at 300 m, and the touch HUD already has the button; no new binding to learn |
| The rifle's owner | The mode hands it over (`PlayerFirearm.granted`) | the story save stays exactly as it was |
| `Firearm.MAX_RANGE` | 45 m to 450 m | it is documented as the longest reach of any firearm. The co-op host's range check and damage cap (2 × the strongest gun: 48 to 124) loosen with it. Co-op does not run Rojan until Stage 4, which will check each gun on its own terms |
| Soldier body | The story mode's ranger body, retinted olive (Peshmerga) or dark earth (militia), with the real rifle | no realistic CC0 soldier model exists on GitHub (`ASSETS.md`); the body is one function (`RojanKit.dress`), so a real model drops in without touching the AI |
| Sandbags | Squashed spheres in staggered courses with one box collider | no CC0 sandbag scan was found; one function (`RojanKit.sandbag_wall`) |

## Decisions taken in Stage 3

| Decision | Choice | Why |
|---|---|---|
| Animal code | A new `RojanAnimal`, not the story's `Creature` | `Creature` falls under gravity onto physics ground, which exists only round the player on this map, and carries the story's bonds, mounts and auras. `RojanAnimal` stands on the analytic terrain like the soldiers |
| Managers | `RojanWildlife` is a node in the Rojan scene, not an autoload | the standing rule against duplicate managers |
| Animal models (the deer replaced 2026-12-24 by `assets/rojan/herd`) | Čestmír Dammer's deer and rabbit (OpenGameArt, CC0), via the CC0 collection `oosawak/cc0-monsters` on GitHub; the story's Quaternius wolf and eagle | no realistic CC0 animals were found on GitHub; these are the most natural-looking CC0 animals with walk, run, eat and death clips. Marked as placeholders |
| Sheep | Rejected | the model has stray geometry |
| Colours | The deer texture darkened, the stag's flat colours set to brown, the wolf warmed | under the map's strong sun the raw colours read pink and blue-grey |
| Hunting tally | Held by `RojanWildlife` for the session | the story save is not touched; saving the hunt waits for a Rojan save of its own |
| Hearing | One group, `rojan_ears`, replaces sending shots to `rojan_soldier` | soldiers and animals hear the same shots; no second broadcast |
| Per-target aim | `Firearm.pick` reads `aim_point()` and `hit_radius` when a target has them | a hare cannot be a 0.6 m sphere at 1.1 m; story enemies have neither, so the story mode is unchanged |

## Decisions taken in Stage 5a

| Decision | Choice | Why |
|---|---|---|
| Asset source | Poly Haven's own API (`api.polyhaven.com`, files from `dl.polyhaven.org`), each file MD5-checked against the API | the GitHub mirrors used so far do not hold these assets; Poly Haven publishes everything as CC0 |
| Houses | Built in code (`RojanHouse`) from scanned PBR textures | no CC0 Kurdish or Middle-Eastern village house model was found; flat roofs on stone or plaster walls are the common rural form and need no model |
| Fort | Poly Haven's modular fort, one piece baked per part | the only realistic CC0 fortification found; baking the kit whole made one mesh of every part laid side by side |
| Tower snipers | Raised by `ground_offset` over the analytic terrain, set from a ray onto the tower | soldiers stand on `RojanTerrain.height()` (Stage 2 decision); the towers exist only as collision near the player |
| Stronghold riflemen | Kept inside 34 % of the place's radius | outside it they stood beyond the walls |
| River water | A shaded ribbon over the valley floor, no channel carved | carving a channel moves the ground under places, roads and tested spots; the ribbon changes nothing else |
| Minimap | `RojanMinimap` extends the story's `Minimap` and takes its slot in the HUD | one corner map, one layout; no second HUD system |
| Tower snipers in the soldiers test | The test now allows a soldier's `ground_offset` | the stronghold's snipers stand 10 m up on the towers on purpose |

## Decisions taken in Stage 4

| Decision | Choice | Why |
|---|---|---|
| Sync code | `RojanNet` extends the story's `NetWorld` | the players, party panel, markers and damage already work there; no second network manager |
| Soldier ids | The index in `RojanForces.soldiers` | placement is seeded, so host and clients build the same list in the same order; no ids need sending |
| Snapshot | Six floats per soldier, all soldiers, 10 Hz (about 1.4 KB a packet) | simple and enough on a LAN; trimming to soldiers near each client can come later |
| Sides | Chosen in the co-op menu, saved with the profile, sent at join | "sides chosen at join" (the plan); no extra screen on the map |
| Player team | `Player.team` is now read by the player's own attacks and shots | a Varn player must not hit Varn soldiers; in the story mode the team is always `player`, so nothing there changes |
| Shot checks | Per gun: rate, range and damage cap from `Firearm.KINDS` | the Stage 2 note: co-op had one cap for every gun (2 × the strongest); now a sidearm cannot claim a rifle's reach |
| Animals and cars | Per player, not sent | the same rule as gathering in story co-op; sending them would double the traffic for little play |
| Protocol | `Net.PROTOCOL` 4 to 5 | new messages; an older game is told to update |

## Decisions taken for the grass (Stage 5b)

| Decision | Choice | Why |
|---|---|---|
| How to draw a dense meadow | Blades built in code, one MultiMesh per 12 m cell | the scanned clumps are about 1,000 triangles each; 14 blades of 5 triangles cover more ground for 70 |
| Reach | 30 m on PC, 22 m and 55 % of the clumps on a phone | past that the ground texture reads as grass; the budget stays under 1.2 M triangles |
| No photo texture on the blades | Colour from root to tip, drier on slopes | no realistic CC0 grass-card atlas with a clear licence was found |

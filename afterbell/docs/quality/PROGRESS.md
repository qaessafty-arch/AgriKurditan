# Quality transformation: progress

Each milestone lists what changed, how it was tested and measured, and what
is still open. Screenshots: `before/` is the baseline from the audit,
`after/` is the same view after the milestone. Draw calls and triangles come
from `tools/screenshot.sh ... --perf` at 1280×720 on the CI software Vulkan
device (counts, not timings).

## Milestone A: region vegetation and wind (audit E1, V1)

**Changed**
- `world/foliage.gd` (new): loads kit meshes from `assets/nature/` and swaps
  their materials for the wind shader. It scatters each kind as MultiMeshes in
  cells centred on the origin, with a per-instance tint in custom data so
  tinted variants share one draw. The kit's bush uses the red autumn leaves
  of the twisted tree, so `TEXTURE_SWAP` gives it the green leaves instead.
- `shaders/foliage.gdshader` (new): sway weighted by height squared, so trunks
  stay planted, plus gusts and a fast leaf flutter. Alpha scissor and back
  lighting. The world-space offset is converted to local space so scaled,
  rotated instances bend the same way.
- `world/regions/region_builder.gd`: the primitive cone and diamond olives
  are gone.
  - `_vegetation()` places trees (each with a trunk collider), the olive
    grove, bushes and ferns, rocks (colliders on the large ones), flowers and
    grass. It uses its own random stream, so the rest of the layout does not
    move.
  - It keeps off the village, every named area except the grove, the
    beaches and the sea.
  - Density follows the quality setting.
  - The Echo Realm gets bare dead trees and pale grass, with no flowers or
    green trees.
- `scenes/region/region.gd`: wind follows the weather (clear 0.8, cloudy
  1.3, rain 2.2).

**Tests**: `tests/unit/test_foliage.gd` has 6 tests:
- counts per kind
- grass has no shadows and fades out
- nothing is placed in the village, the areas or the sea
- one trunk collider per tree
- the Echo palette
- the same seed gives the same layout
- `set_wind` reaches the materials, and rocks keep their own material

Full suite: 170 tests, 0 failed.

**Measured**

| View | Before | After | Mid budget |
|---|---|---|---|
| Aegean village, day | 277 draws / 251k tris | 304 / 306k | 300 / 400k |
| Olive grove with camp | 302 / 309k | 297 / 298k | |
| Echo field | 320 / 334k | 314 / 329k | |

- A first version with five tree kinds and 24 m cells cost 392 draws in
  the village. Two changes brought it down: one MultiMesh per kind across
  the island, with grass alone in 40 m cells that fade out at 40 m, and the
  per-instance tint.
- The village is still **4 draws over** the mid budget. Trees cast shadows
  in two splits, which is most of the cost.

**Screenshots**: `after/region_day.jpg`, `after/region_grove.jpg`,
`after/echo_field.jpg`. The Echo shot catches the player mid-fight with the
camp next to that spot, as the baseline did.

**Not done or known limits**
- The kit's leaf vertex colours are not used. With MultiMesh, `COLOR` in
  the shader did not carry them, and the leaves went black, so the
  per-instance tint does the variation instead.
- Wind is a vertex sway only. There is no grass bending around the player.
- Leaves are alpha-scissored, with no alpha-to-coverage, so edges shimmer a
  little at a distance.

## Milestone B: houses, paths and ground (audit E2, E3)

**Changed** (all in `world/regions/region_builder.gd`, plus one new shader)
- `_house_details`: every house gets:
  - a stone plinth and cornice
  - shuttered windows with stone sills and lintels on each wall; the door
    wall gets only the windows that clear the door
  - a stone door step with two terracotta amphorae beside the door

  All of it uses materials the houses already had, and the MeshKit keeps one
  surface per material, so this adds triangles but no draw calls. The test
  checks this.
- `_paths`: a cobbled path from the village edge to every named area.
  - Each path is a gentle quadratic bend whose quads follow the ground,
    with a raised centre line, in the village paving material.
  - Paths stop at the shore.
  - `path_distance()` keeps trees, bushes, rocks and grass off the paths.
- `shaders/terrain.gdshader` (new): grass with its normal map, tinted by the
  vertex colour as before. Rock texture blends in on slopes. Grained sand
  blends in at the shore and darkens where it is wet just above the sea. The
  weights are per vertex in UV2, with a noisy sand line.

**Tests**: `tests/unit/test_region_dressing.gd` has 6 tests:
- paths exist, stay on land and reach the grove
- paths miss every house
- no vegetation within 1.8 m of a path
- house details add no surfaces beyond the material set
- the Echo Realm has paths too
- shore vertices are sand and none inland are

Full suite: 176 tests, 0 failed.

**Measured** (same views as A)

| View | After A | After B |
|---|---|---|
| Aegean village, day | 304 / 306k | 304 / 314k |
| Olive grove | 297 / 298k | 300 / 341k |
| Village from the south slope (new view) | n/a | 331 / 317k |

**Screenshots**:
- `after/region_day.jpg`: windows, plinths and amphorae.
- `after/region_paths.jpg`: paths leaving the village.
- `after/region_grove.jpg`: the cobbled path into the grove.
- `after/region_night.jpg`

**Not done or known limits**
- With this follow camera, the sand band is hard to frame because the
  island's edge falls away below the ridge. It is checked by the terrain
  test, not by a screenshot.
- New finding, for milestone F: the square edge of the terrain mesh shows
  through the translucent sea as a lighter slab.
- New finding, for milestone G: a quest NPC's "!" marker beside the camera
  filled the left edge of a grove shot. This is the same near-camera issue
  as K2.
- Paths end in a straight cut at both ends, with no blending into the
  plaza.
- The houses have no interiors. The doors are painted panels.

## Milestone C: enemy readability and telegraphs (audit C3, F3)

**Changed**
- `shaders/hollow_skin.gdshader` (new): humanoid hollows now draw their own
  outfit textures, darkened and cooled (tint 0.30/0.27/0.40), with the rim,
  veins, hit flash, telegraph and death/cloak dissolve in **one pass**.
  - Previously a whole-body override made them near-black silhouettes, so
    hoods, faces and gear did not read (C3).
  - Constructs keep `hollow.gdshader`.
- Telegraph (F3): `charge` no longer fills the body. It turns the rim to the
  charge colour, thickens it and pulses faster as the strike nears.
- `vfx/telegraph.gd`: `spawn_arc()` draws a ground cone that grows from the
  attacker and turns with its `facing` during the windup.
  - `enemies/enemy.gd` spawns one for melee swings (the arc and reach of
    the real hit test: `reach * sqrt(scale) + 0.35`) and for lunges (a
    narrow 22° lane the length of the dash).
  - Slams keep their ring.
- `enemies/enemy.gd`: `_skin_model()` builds one skin material per
  distinct outfit texture. `_sync_look()` copies the look parameters from
  `mat` (the existing parameter holder, so boss and status code are
  unchanged) only when they change.

**Rejected first attempt**: an additive overlay pass over the textured
outfit. It looked the same but doubled every hollow's draws: the incursion
went to 566 draws and 930k triangles. It was replaced by the single-pass
shader above.

**Tests**: `tests/unit/test_enemy_readability.gd` has 4 tests:
- the outfit is textured in one pass, with no override or overlay
- the look parameters reach the outfit materials
- a melee windup draws one cone whose arc and reach match the hit test,
  turns with the enemy and is gone after the strike
- slams still draw a ring

Full suite: 180 tests, 0 failed.

**Measured**: olive grove incursion, 9 hollows.

| | Draw calls | Triangles |
|---|---|---|
| Baseline (before A) | 434 | 522k |
| After C | 459 | 569k |

The extra cost is the milestone A vegetation, not the hollows. The view is
over the mid budget (300) and inside the high budget (500). Character LODs
(milestone E) are the planned fix.

**Screenshot**: `after/incursion.jpg`. Two hollows mid-windup have orange
pulsing rims and their swing cones on the ground. The idle ones read as
dark, rimmed figures with visible hoods and faces.

**Not done or known limits**
- Cones from several attackers overlap into a busy shape when the player
  is surrounded.
- Casters and volleys have no ground marker, only the rim and sound.
  Their projectiles are the readable part.

## Milestone D: enemy guard and block (audit F2)

**Problem**: hollows had no defence. Every light combo landed in full, so
fights were a matter of mashing strike.

**What changed** (`enemies/enemy.gd`, `shaders/hollow_skin.gdshader`)
- New `GUARD` state. When a light hit lands, a grunt (35%), brute (20%) or
  stalker (25%) may raise its guard. If it is poised, it does so at once.
  If it is staggered, it does so when the stagger ends. The chance can be
  set per enemy with `guard_chance`. Constructs and the other archetypes
  never guard.
- While guarding, the enemy faces its target and backs off slowly. Its
  outfit takes an ice-blue rim (`guard` uniform), and a pale half-disc
  ward shows in front of its chest. Both are on the existing single-pass
  material, so they add no extra draw pass.
- Light hits within 150° of the front are blocked:
  - 12% chip damage, a grey damage number and a ward flare.
  - The attacker is pushed back.
  - The `guarded` signal is emitted, and `take_hit` returns false.
- The guard has a soak of 30% of max health, which blocked hits wear
  down. It breaks on:
  - a heavy hit or pulse
  - a hit larger than the remaining soak
  - a hit from behind, which also lands in full

  A broken guard stuns the enemy for 1.4 s (`guard_broken` signal, camera
  shake, sound). Breaking the guard is the counterplay.
- After 1.6 s the guard drops. The enemy counter-attacks if it can take an
  attack token, and otherwise chases. A 4 s cooldown follows, so the guard
  cannot be chained.

**Tests**: `tests/unit/test_enemy_guard.gd` has 7 tests:
- a light hit raises the guard
- zero chance never guards
- a frontal light hit is blocked (chip damage and the signal)
- a hit from behind lands
- a heavy hit breaks the guard into a stun
- the soak runs out
- the guard times out, and the cooldown then applies

Full suite: 187 tests, 0 failed.

**Measured**

| View | Draw calls | Triangles |
|---|---|---|
| Incursion, before D | 459 | 569k |
| Incursion, after D | 458 | 569k |
| Village, after D | 304 | 314k |

The guard adds no measurable cost.

**Screenshot**: `after/guard.jpg`, taken with the `--guard` shot option.
The grunt to the player's left is guarding: ice-blue body and pale ward
in front.

**Not done or known limits**
- The character kit has no block animation. The guard uses the
  `Spell_Simple_Idle` pose, which reads as a braced stance rather than a
  raised weapon.
- The guard is reactive only. Enemies do not pre-emptively guard against
  a charged heavy.
- There is no tutorial prompt yet. The player learns "heavy breaks guard"
  from the blocked-hit number and the break effect.

## Milestone E: character LOD and performance (audit C4)

**Problem**: each character was 13 separate skinned meshes (body, eyes,
eyebrows, nine outfit pieces and hair), about 31k triangles and 13 draw
calls before shadows. The fight in the olive grove, with 9 hollows, cost
458 draw calls, over the mid budget of 300.

**What changed** (`player/character_model.gd`)
- **One mesh per character.** After the parts are attached and coloured,
  they are merged into one skinned mesh with one surface per material: 5
  for a villager or the player, 4 for a hooded hollow. Every part is
  skinned to the same skeleton by bone name, so binds are merged by bone
  name and bind pose. Hidden parts (a lowered hood) are left out.
- **Cached per look.** The merge is cached by outfit, variant, hood, hair
  and hair colour. The first character of a look costs about 100 ms to
  build; every later one costs about 9 ms and shares the same mesh.
- **Mesh LODs.** The merged mesh gets automatic LODs (meshoptimizer
  through `ImporterMesh.generate_lods`), so far characters draw fewer
  triangles.
- **Distance rules**, checked 4 times a second against the camera:

  | Quality | No shadow beyond | Animation at ⅓ rate beyond |
  |---|---|---|
  | Low | 18 m | 14 m |
  | Mid | 24 m | 18 m |
  | High | 32 m | 26 m |

  The sun's shadow range is 30–60 m, so the far characters still cast
  shadows into it unless dropped here.
- `merge` and `distance_lod` can be turned off per model. The tools that
  need separate parts use this.

**Tests**: `tests/unit/test_character_lod.gd` has 5 tests:
- the parts merge into one mesh with a surface per material, with the
  same visible triangle count as the separate parts
- every bind names a real bone, and every vertex bone index is inside
  the skin
- two models with the same look share the mesh, and LODs were generated
- a far model drops its shadow and switches to manual animation, and
  both come back when it is near again
- a throttled model still animates

Full suite: 192 tests, 0 failed.

**Measured** (software renderer counts, 1280×720, mid quality)

| View | Before E | After E |
|---|---|---|
| Olive grove incursion (9 hollows) | 458 draws / 569k tris | **284** / 480k |
| Village day | 304 / 314k | **238** / 263k |
| Grove | 300 / 341k | **227** / 322k |
| Echo field (9 hollows) | 314 / 329k | **233** / 282k |

Every measured view is now inside the mid budget (300). This was not
measured on an Android device. The draw-call and triangle numbers come
from the engine's own counters, so device frame times may differ.

**Screenshot**: `after/incursion_lod.jpg`, the same fight as
`before/incursion.jpg`. Near hollows cast shadows and the far ones keep
their look.

**Not done or known limits**
- LOD switching uses Godot's default screen-space threshold. It was not
  tuned per quality level.
- No occlusion culling. The open island has few large occluders, so the
  benefit would be small for its cost.

## Milestone F: weather, sea, fog and night (audit V2, V3, V4)

**Problems**
- Rain was particles only, falling straight down.
- The square terrain edge showed through the transparent sea.
- There was no shoreline and no horizon.
- At night the ground away from lamps went black.

**What changed**
- **Wetness** (`world/weather.gd`, `wetness` in `project.godot`
  `[shader_globals]`).
  - It soaks in over 25 s of rain and dries over 70 s. Arriving in rain
    finds the world already wet.
  - The terrain darkens and turns glossier, rock and sand most of all.
  - Puddles form on flat, non-sand ground, with expanding raindrop rings.
  - Foliage darkens and glistens.
  - Plaster, stone, cobble, wood and roof materials darken and gloss,
    and they return exactly to their dry values.
- **Rain**
  - The rain slants with the same wind that bends the trees.
  - The sun's shadows fade to 35% opacity, and the sun dims to 30%.
  - The sky greys over.
  - A synthesized rain loop plays (`tools/audiogen/build_weather.py`
    writes `amb_rain.wav`).
- **Sea** (`shaders/sea.gdshader`).
  - The island's heights are baked into a one-texel-per-metre float
    texture, so the water knows its depth.
  - It is turquoise and clear over the shallows and deep blue and opaque
    further out, which hides the terrain mesh edge.
  - A foam line breathes along the shore.
  - Two scrolling noise normals make the small waves.
  - The sea no longer takes shadows, which removes the long square
    shadows across the water.
  - No depth-buffer reads and no vertex waves, so it stays mobile-safe.
- **Horizon** (`shaders/horizon.gdshader`). Nine distant ridges, 260–380 m
  out and 22–58 m tall, with snow above 38 m. They are hazed toward the
  fog colour, which follows the time of day.
- **Height fog** (`Environment.fog_height_density`). A thin mist sits in
  the low ground. It is thicker at dawn (6:30), lighter at dusk and night,
  and thicker in rain.
- **Night**. Part of the ambient light is now a cool moon colour (sky
  contribution 0.35 at night), so the ground away from lamps reads as
  moonlit instead of black.
- **Light**. The afternoon sun is warmer: the warm-to-white blend runs
  over 70% of the sun's height instead of 45%, as in the owner's
  reference shots.

**Tests**: `tests/unit/test_zz_weather_world.gd` has 5 tests:
- the soak and dry timing
- height fog is thicker at dawn and in rain, and never a wall
- built materials darken and recover exactly, and glowing ones are left
  alone
- the depth map matches the height function and its edge is deep water
- in the running region: the depth-aware sea, at least 6 far mountains,
  and rain that wets, falls and softens the light, then clears

The headless renderer keeps no global shader values, so the published
`wetness` value is only checked under a real renderer.

Full suite: 197 tests, 0 failed.

**Measured** (1280×720, mid quality)

| View | Draws | Triangles |
|---|---|---|
| Village day | 239 | 263k |
| Village in rain | 248 | 263k |
| Shore | 174 | 168k |
| Olive grove incursion | 286 | 479k |

All are inside the mid budget.

**Screenshots**: `after/rain.jpg` (wet ground, puddles, overcast light),
`after/night.jpg` (moonlit ground; compare `before/region_night.jpg`),
`after/shore.jpg` (shallows, foam line, sun glitter, hazed mountains).

**Not done or known limits**
- There are no rain splashes on surfaces. The rings in the puddles stand
  in for them.
- Thunder and lightning are not wired to rain. `lightning.wav` exists but
  storms are not a weather type yet.
- Characters do not get wet.
- The horizon ridges are flat-shaded low-poly shapes. Up close they would
  read as geometry; at 260 m and more, in haze, they read as distant
  peaks.


## Milestone G: living village, HUD plates, near-camera hide

Date: 2026-12-15.

**What changed**

- **Navigation mesh** (`Region._bake_nav`). On load the region bakes a
  `NavigationMesh` from its static collision (terrain heightmap, houses,
  benches) over the settlement and its fields, with
  `NavigationServer3D.parse_source_geometry_data` and
  `bake_from_source_geometry_data`. It takes about 40 ms and gives about
  1,250 polygons in the Greek village. Villagers ask the server for a
  route (`map_get_path`) and follow it, so they walk round houses instead
  of through them. The map syncs a few frames after load; until then a
  villager walks straight and asks again every 10 physics frames.
- **Activities in the schedules** (`region_data.gd`, `world/npc.gd`). Each
  schedule entry now carries what the villager does there:
  - `pray`: kneels at the shrine (`Fixing_Kneeling`).
  - `tend`: crouches in the field (`Crouch_Idle`), now and then kneels.
  - `work`: stands at the forge or the chart table and reaches and lifts
    (`Interact`, `PickUp_Table`) every few seconds.
  - `talk`: pairs up with the nearest villager also at `talk` within 5 m;
    they face each other and play `Idle_Talking`.
  - `sit`: sits on a stone bench the builder now places at that spot,
    facing into the square (`Sitting_Idle`).
  - `patrol`: the watch captain walks a 5 m loop of four points with
    pauses.
  - `torch`: holds a torch at night (`Idle_Torch`); the torch is a stick,
    a flame and a warm light on the right hand bone.
  - `home`: walks to the door of the nearest house and goes in (hidden,
    not talkable). Someone showing a quest marker is never hidden; setting
    a marker brings them back out.
  - `PlayerAnimator.set_idle()` swaps the clip held when standing still.
- **Reactions** (`Region._update_villagers`, four times a second).
  - Greeting: within 3.5 m of a villager standing still, they turn (if
    their activity allows) and a line appears over their head. Once per
    visit; it resets when the player is 8 m away. Day and night lines
    are written per villager.
  - Rain: anyone outdoors walks home, and comes back out when it stops.
  - Hollows: a living enemy within 16 m makes them shout and run (4.2 m/s,
    jog clip) to their door. They stay in until 8 s after the last
    threat.
  - Personal space: walkers sidestep other villagers and the player
    within 0.9 m.
- **Echo Realm villagers** got the same activities and greetings.
- **HUD backing plates** (`HUD.backing_plate`, `HUD.fit_plate`). The
  objective, clock and toast lines sit on a dark, rounded, half-opaque
  plate fitted to the text width (short text, short plate), so they read
  over bright sky and sea glare.
- **Camera inside a character** (`CharacterModel.set_near_fade`). When the
  spring arm is pushed within about 1 m of a body (the player against a
  pillar, a villager walking past), that body is hidden until the camera
  moves away. The materials are opaque, so a partial fade did not render;
  hiding is what is done.

**Tests**: `tests/unit/test_zz_village_life.gd` has 10 tests:
- the navmesh is baked, the shepherd's path home never cuts a house, and
  every villager but the priestess has a door
- activities set the held pose (kneel, crouch, patrol)
- two villagers pair up to talk at noon
- the shepherd sits on the bench, facing out
- the smith walks home through the village without crossing a wall,
  goes in, can't be talked to, and comes out when given a marker
- greetings fire once per visit and again after leaving and returning
- rain sends villagers to their doors
- a hollow nearby makes them run with a shout
- bodies hide and reappear with the camera distance
- HUD plates fit short and long text

Full suite: 207 tests, 0 failed, no script errors.

**Measured** (1280×720, mid quality)

| View | Draws | Triangles |
|---|---|---|
| Village day (was 239) | 261 | 291k |
| Olive grove incursion (was 286) | 282 | 480k |

The village view has more villagers in frame at their activity spots and
the new bench; both stay inside the mid budget of 300.

**Screenshots**: `after/village_noon.jpg` (villagers talking at the shrine,
HUD plates), `after/village_bench.jpg` (the shepherd on his bench at
dusk), `after/camera_inside_before.jpg` and `after/camera_inside_after.jpg`
(the camera pushed against the player by a temple pillar).

**Not done or known limits**
- Avoidance is a simple sidestep, not RVO. `NavigationAgent3D` avoidance
  was not used, to keep movement deterministic for the tests.
- Villagers going inside are hidden at the door; there are no interiors.
- Barks are text only; there is no recorded or synthesized speech.
- Kneeling at the shrine uses the kit's `Fixing_Kneeling` clip; there is
  no dedicated prayer animation.
- The torch flame is a lit sphere, not a particle fire.


## Milestone H: Stone Titan body and heavy gait

Date: 2026-12-15.

**What changed**

- **Body built from the nature kit's rocks** (`TitanController.BODY_ROCKS`,
  `build_body_mesh`). The 13 box plates are gone. 24 rocks from
  `Rock_Medium_1–3` are placed on 17 bones: a chest stone and a back
  boulder (a hump), two shoulder boulders, a helm and brow, rocks along
  each arm and leg, fists and feet. Each rock has its own size, offset and
  turn, so no two read the same.
- **One skinned mesh.** All rocks and the three molten seams (a chest
  crack, eye slit and belt line) are baked into one `ArrayMesh` with
  bone weights and a `Skin`. Every vertex is weighted fully to its bone,
  so the rocks ride the skeleton like attachments, but draw in two calls
  (stone and glow) instead of one per rock.
- **Rock material.** The ambientCG rock set (colour, normal, roughness,
  AO), triplanar, tinted to the form's colour. The body underneath gets
  the same rock as an opaque-looking overlay so cloth and skin between
  the rocks read as stone. The old skin was flat and nearly black.
- **Heavy gait** (`_footfalls`, `footfall`). Both foot bones are watched
  while the Titan walks. When a lifted foot comes down, the ground
  answers: a short camera shake, a ring of dust along the ground
  (`VFX.dust`, new: alpha puffs that roll outwards, rise a little and
  fade) and a low thud (the step sounds pitched down under a quiet
  slam). There are at most about four footfalls a second, and none when
  standing.
- Screenshot option `--face=deg` turns the player for portrait shots.

**Tests**: `tests/unit/test_zz_titan_body.gd` has 2 tests:
- the body is one skinned mesh of 24 kit rocks with bone weights,
  tangents and two surfaces; the fist rock follows the hand bone when
  posed; the normal-mapped skin is applied, and both go on reverting
- walking as a Titan lands footfalls, each one shakes the camera and
  raises a dust ring, and standing still lands none

Full suite: 209 tests, 0 failed, no script errors.

**Measured** (1280×720, mid quality, the Titan on the shore)

| Body | Draws | Triangles |
|---|---|---|
| Old box plates | 282 | 299k |
| Rocks as separate meshes (first try) | 300 | 313k |
| Rocks baked into one skinned mesh | 261 | 313k |

**Screenshots**: `after/titan_body_before.jpg` (box plates, flat dark
skin) and `after/titan_body_after.jpg` (rock body, molten eyes and chest
crack), same place and light.

**Not done or known limits**
- The rocks are rigid on their bones, so they can clip into each other
  at extreme poses (deep crouch, wide punch).
- There is no Titan-specific animation; it uses the player's clips at
  3.2× scale with slower playback.
- Dust is not tinted by the ground it lands on (grass, sand, cobble).

## Milestone I: the finished player

**What changed**
- **Feet hold the ground** (`PlayerAnimator.stride_rate`). Each clip's
  ground speed was measured from the planted ball of the foot: Walk 1.0,
  Jog_Fwd 6.1, Sprint 9.2 m/s. The game moves at 1.8–2.2 (walk), 4.6
  (jog) and 7.2 (sprint) m/s. The locomotion speed scale is now set so
  the planted foot keeps pace with the ground. The old scale was a rough
  ratio that let the jog skate and the sprint moonwalk. A walk is capped
  at 1.6× so it doesn't scurry, so a little slide is left at walking
  pace.
- **Death and recovery.** A "life" transition sits at the top of the
  animation tree. When downed, the player plays the Death01 fall and
  stays down: no movement, no actions, gravity still applies, with a
  camera jolt and a haptic. The region, chapter and Veil scenes now call
  `player.revive()` once they have moved and healed the player. The body
  gets up through a slow crouch, the landing clip played at 0.75. The
  first wait is now 1.8 s (was 1.1 s), so the fall can finish.
- **Landing weight** (`Player._land_weight`). Landings were previously
  a step sound played by each scene. Now any landing faster than 5 m/s
  thuds (louder and lower the harder it is) and puffs dust. Above
  9 m/s the knees take it: a short stop (0.18–0.45 s), a camera jolt
  and a haptic. A hop makes no fuss.
- Screenshot option `--downed` holds the death pose.

**Tests**: `tests/unit/test_zz_player_finish.gd` has 4 tests:
- the stride rate times each clip's ground speed gives the game's speed,
  and stays within its limits
- the planted foot's slide, measured on a flat test floor with the
  fitted rate and with the clip at its own pace (same method, same
  ground), must be lower with the fitted rate and under 0.6, 0.4 and
  0.8 m/s for walk, jog and sprint
- downed: the death clip plays, the player stays down and still, and
  the scene revives them into control
- a 7 m drop jolts the camera, raises dust and stops the player briefly;
  a hop does none of that

Full suite: 213 tests, 0 failed, no script errors.

**Measured**: median slide of the planted foot, m/s, on flat ground

| Gait | Clip at its own pace | Fitted rate |
|---|---|---|
| Walk (2.07 m/s) | 0.95 | 0.51 |
| Jog (4.6 m/s) | 1.53 | 0.19 |
| Sprint (7.2 m/s) | 2.00 | 0.40 |

**Screenshots**: `after/player_downed_before.jpg` (before this
milestone being downed left the body standing; this is that pose) and
`after/player_downed_after.jpg` (the death fall, held).

**Not done or known limits**
- There is no foot IK. On slopes and steps the feet still float or sink
  a little, because the clips are authored for flat ground.
- There is one death clip and no hit-direction reactions. There are no
  stagger or knock-down clips for heavy hits.
- The walk keeps about 0.5 m/s of slide because of the 1.6× cap.

## Milestone J: the chapters brought toward the slice

**What changed**
- **Trees are batched** (`DimensionBuilder._tree`, `_flush_trees`). Each
  kit tree in a chapter used to be its own glTF scene, about two draws a
  tree. They are now gathered per kind and drawn as MultiMeshes with the
  wind shader, so chapter trees sway like the region's. Distant skyline
  trees cast no shadows.
- **Ground cover** (`_build_scatter`, data in `DimensionStyles.SCATTER`).
  Ten dimensions get kit stones, grass, ferns, flowers or bushes:
  - on ground levels, in a band round each arena and the spawn and
    along both sides of every path
  - on island levels, along the rim of each floor
  - kept off the fighting floors and out of the path openings
  - dry dimensions (Mesopotamia, Egypt, the Norse frost) get stones and
    dry or frosted grass; green ones get grass, ferns and flowers
  - the library at the end of time gets none
  - the scatter has its own seeded random stream, so the set pieces stay
    where they were
- **Crystals** (`shaders/crystal.gdshader`, `MeshKit.shard`). A faceted
  shard: a hexagonal prism that narrows to a point, with flat facets, a
  fresnel rim, a darker core and a slow flicker. Each cluster flickers
  out of step with its neighbours. Both the chapters and the Echo
  realm's crystal field use it. The Echo realm's single smooth cones are
  now clusters: one tall shard and two to four smaller ones leaning out
  of the ground.
- **Stone props**:
  - Roofs and tiles use the slate PBR set (tiles tinted by the
    dimension's accent).
  - Marble keeps its bright colour but gains the limestone's relief and
    roughness. A first try with the full limestone texture turned the
    Greek columns grey; I reverted that.
- Screenshot options: chapters `--view=N` (stand at an arena's entrance
  without starting the fight) and `--toast=text`.

**Tests**: `tests/unit/test_zz_chapter_dressing.gd` has 4 tests:
- no chapter adds a tree as its own scene; trees are MultiMeshes on the
  wind shader
- the ten living dimensions have more than 80 pieces of ground cover
  each, and none of it is on a fighting floor or in a path; island
  cover sits only on the floor rims; the library has none
- the chapter crystal material is the flickering crystal shader; a shard
  has six flat-shaded sides and ends in a point at its height
- the Echo realm's crystals use the crystal shader

Full suite: 217 tests, 0 failed, no script errors.

**Measured**: draw calls at 960×540, mid quality

| Chapter | Arena 1 entrance, before | After | First fight, before | After |
|---|---|---|---|---|
| 2 Mesopotamia | 215 | 190 | 246 | 221 |
| 3 Greece | 150 | 156 | 186 | 193 |
| 4 Egypt | 149 | 155 | 189 | 186 |
| 5 Norse | 186 | 193 | 222 | 229 |
| 6 Persia | 179 | 185 | 236 | 241 |
| 7 Celtic | 229 | 204 | 276 | 210 |
| 8 Japan | 198 | 197 | 263 | 256 |
| 9 China | 190 | 195 | 251 | 256 |
| 10 Maya | 259 | 228 | **338** | 293 |
| 11 Slavic | 192 | 199 | 213 | 216 |
| 12 First Gate | 204 | 204 | 214 | 214 |

The first-fight column has live enemies and effects, so it varies by a
few draws between runs. Chapter 10's fight was over the 300 budget and
now fits. Echo crystal field: 193 → 194.

**Screenshots** (same spot, before and after):
`after/chapter3_before.jpg` / `chapter3_after.jpg` (Greece),
`chapter7_*` (Celtic), `chapter10_*` (Maya) and `echo_crystals_*`.

**Bugs looked into and not changed**
- A tall dark band in an earlier baseline shot of several chapters came
  from the screenshot catching the downed swirl mid-transition. The
  software renderer runs many physics steps per frame, so the waves won
  the fight before the capture. It is not a game bug. `--view` avoids it.

**Not done or known limits**
- The First Gate (chapter 12, the library) is still bare: a white floor
  and dark stacks. It needs set dressing of its own: shelves, lecterns,
  floating pages.
- Set pieces are still procedural primitives (stepped boxes, cones,
  cylinders) with tiling textures. There are no sculpted assets for
  ziggurats, pagodas or torii.
- No vines, and no cypress trees in the Greek levels yet: the kit has no
  cypress, and a scaled kit tree reads as the wrong species.
- The tavern-style interior from the reference images is not attempted;
  chapters have no interiors.

## Chapter dimensions: art styles and play rules

Every chapter now has its own art style, drawn as one full-screen pass
(`game/shaders/art_style.gdshader`). Each style also brings play rules
(`game/world/art_style.gd`). The rules are set when a chapter starts and
cleared in regions and menus.

| Ch | World | Style | Rules |
|---|---|---|---|
| 1 | Academy | Editorial | Comic headlines on kills |
| 2 | Mesopotamia | Brutalism | Speed ×0.88, damage ×1.45, knockback ×1.8, attack speed ×0.85 |
| 3 | Greece | Minimalism | HUD at 75%; damage dealt and taken ×1.5 |
| 4 | Egypt | Art Deco | +30% crit chance |
| 5 | Norse | Pixel | Speed ×1.15, jump ×1.3, gravity ×1.35 |
| 6 | Persia | Maximalism | Toll gain ×2, knockback ×1.3 |
| 7 | Celtic | Glassmorphism | Gravity ×0.55, jump ×1.15, dodge ×1.25 |
| 8 | Japan | Ukiyo-e | Attack speed ×1.3 |
| 9 | China | Cyberpunk | Speed ×1.2, power cooldowns ×0.5 |
| 10 | Maya | Noir | Damage taken ×1.3, damage dealt ×1.2 |
| 11 | Slavic | Pop Art | Knockback ×2.2; comic words on kills |
| 12 | First Gate | Matrix | Enemies slow to 30% for 1.4 s after a dodge; dodge ×1.2 |

The chapter card names the dimension and its rule. Wren's outfit takes
the style's tint. Tests: `tests/unit/test_zz_art_style.gd`.

Test cheats are in Pause > Cheats (`game/campaign/cheats.gd`), with
tests in `tests/unit/test_zz_cheats.gd`.

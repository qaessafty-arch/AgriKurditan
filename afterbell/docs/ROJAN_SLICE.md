# Rojan vertical slice: audit and plan

The owner's direction (2026-12-20): one fully polished Kurdish mountain
region comes first: a village, a fortress, the wilderness round them,
explorable interiors, wildlife, working weather and a full turn of the
seasons. Once that slice is stable, the regional system is extended to
the rest of the world. Two directives came with it ("Cinematic Kurdish
environment transformation" and "Master world environment engineering
directive"); both start with an audit, which is below. Statuses follow
the standing rule: **TESTED** means the automated tests pass, **VERIFIED**
only after real play.

## 1. Audit (2026-12-20)

### What runs today

| System | Where | State |
|---|---|---|
| Story mode: regions (Ash, Greece, Echo, Frost), continent, borders, streaming of the next land | `scenes/region/*`, `world/regions/*` | Working, tested |
| Time of day (sun, moon, phases) | `world/sim/world_clock.gd` (pure functions), applied in `scenes/region/region.gd` | Working in the story mode only |
| Weather: clear, cloudy, rain, storm with lightning and thunder; wetness and snow as global shader values | `world/sim/world_clock.gd`, `world/weather.gd`, `world/storm.gd`, `region.gd` | Working in the story mode only |
| Foliage: MultiMesh cells with a wind shader | `world/foliage.gd`, `shaders/foliage.gdshader` | Story mode; Quaternius stylised kit |
| Co-op (host-checked movement, PvP and PvE on Rojan) | `net/*`, `world/rojan/rojan_net.gd` | Working, two-process smoke tests |
| Rojan map, 4 × 4 km: terrain streamed in 256 m chunks with LOD rings, Poly Haven ground textures, scatter (rocks, bushes, grass clumps), dense near grass | `world/rojan/*` | Working, tested |
| Rojan soldiers, snipers, the scoped rifle; deer, hares, wolves, eagles; hunting | `world/rojan/*` | Working, tested |
| Rojan buildings: houses built in code from scanned textures, the modular fort, camps, power line | `world/rojan/rojan_house.gd`, `rojan_settlements.gd` | Working, tested; houses are plain boxes |
| Quality presets low, medium, high, ultra | `autoload/settings.gd` (`quality_value`) | Working |
| Export presets for Android and Windows | `export_presets.cfg` | Present; no build published |

Autoloads: `Events`, `Settings`, `Screen`, `GameState`, `Campaign`,
`SceneLoader`, `Net`, `Reactions`. The project has no world, region,
season or weather manager autoloads. Time and weather are pure classes
that the region scene drives. The slice keeps that pattern and adds no
duplicate managers.

### Rendering

- The renderer is **Mobile** on every platform (`renderer/rendering_method="mobile"`).
  (Windows runs Forward+ since 2026-12-22, F37; this is about Android.)
  The Mobile renderer has no SSAO, SSR, SDFGI or volumetric fog. The
  directives' ambient occlusion and volumetrics need Forward+ on PC.
  Switching the PC build to Forward+ would change the story mode's look
  too, so it is a decision for the owner (section 4).
- Shadows: one directional light, 2 splits on Rojan, 2048 px atlas.
- MSAA 4× on ultra only, 3D scale 0.8.

### Assets and licences

All third-party assets in use are CC0, each with a `SOURCE.txt` or a
manifest row in `docs/ASSETS.md`:
- Poly Haven: ground textures, rocks, plants, structures, props, the rifle
  and (new) the sky.
- Quaternius: the stylised nature kit in the story mode.
- ambientCG: PBR material sets.

The audio comes from the project's own generators. Nothing in use needs
attribution, but `ASSETS.md` credits every author anyway. `assets/rojan`
is 232 MB, which is a risk for the Android package size (section 3).

### Limitations of the Rojan map (what the slice must fix)

1. **Mostly empty land.** 16 km² with nine places; between them, meadow,
   scattered rocks and grass. The owner's point stands: polish beats size.
2. **Houses are textured boxes**, with no doors, windows, roofs with
   beams, steps or interiors.
3. **No trees.** Poly Haven's realistic trees are film scans of 150,000+
   triangles each; no game-ready, realistic, CC0 oak has been found yet.
4. **No time of day, weather or seasons on Rojan**, though the story mode
   has the first two.
5. **The river was wrong.** Its line climbed hills and mountains (a median
   grade of 18 %) with no valley, so the water ran uphill. Fixed in the
   polish pass (section 2).
6. **No soldier player model**, no footprints, dust or ambient sound
   beds on Rojan.
7. Places were painted as solid brown discs of dirt (fixed in the polish pass).

### Performance risks

- `RojanTerrain.height()` is called for every chunk vertex, scatter
  item, grass clump and soldier; with the carved river it costs about
  9.5 µs a call. Chunks are built on threads, so this is not yet a stall.
- Dense grass: about 310,000 triangles drawn in a meadow view (PC).
- `scenes/region/region.gd` is 2,465 lines: weather and time live inside
  it, so reusing them on Rojan means lifting them out, not copying them.
- Package size (see above); textures are 1k jpg, VRAM-compressed on import.

## 2. Done in the polish pass (branch `claude/kind-hamilton-vx3g1w-rojan-polish`)

- A photographed sky (Poly Haven "Kloofendal 38d Partly Cloudy", CC0,
  2k HDR). The sky gives the ambient light and reflections; the sunlight
  shines from the photo's sun (38° up).
- Haze that takes the sky's colour (aerial perspective), light enough
  to keep the ridges' rock and snow readable.
- Terrain: distant ground uses each texture's mean colour instead of
  shimmering grain; the red sandstone cliff photo is greyed toward
  limestone; snow lies only above about 820 m and only on gentler slopes;
  broad scrub-and-scree blotches on far slopes.
- The river is carved: its bed only falls, from the mountains at each end
  to the valley's low basin, where the two streams meet in a lake. Banks
  widen with the cut (a gully in the meadows, a gorge through a ridge),
  the line swings in slow meanders, the bed is wet gravel, the ford at
  the River Crossing is level with the water, and steep falls are shown as
  wet rock (a cascade) rather than tilted water. 4.3 km of level water
  plus the lake.
- Water that reflects the sky at low angles and shows its dark bed from
  above.
- The places' trodden ground breaks into patches of grass toward the edge.

## 3. The slice: where and what

**Where.** The Old Village valley on the existing Rojan map, about
1.5 × 1.5 km: the village, the lake and the two streams, the hunting
lodge, the valley checkpoint, and a historic hill citadel above the
village (new). The rest of the 4 × 4 km map keeps working as it is
(soldiers, PvP and PvE, the stronghold), so nothing is deleted. Building
inside the existing map keeps co-op, hunting and the soldiers working in
the slice from the first day.

**Stages**, each its own PR, tested and merged before the next:

| Stage | Content | Depends on |
|---|---|---|
| S1 Time and weather on Rojan | Lift the time-of-day and weather stepping out of `region.gd` into a shared `WorldSky` (one class, both modes). Rojan gets day and night, clear, cloudy, rain and storm, with the photo sky blended to a night sky. Clock and weather are host-owned and synced in co-op | - |
| S2 Seasons | A `Season` pure class like `WorldClock` (calendar saved in the campaign, length configurable): grass colour and height, snow line and cover, flowers in spring, dry gold in summer, rain or snow by season and altitude. Read by shaders through the existing global values (`wetness`, `snow`), so the terrain is never rebuilt | S1 |
| S3 Architecture kit | Village houses rebuilt as a kit: rubble-stone and mud-plaster walls, flat earth roofs on poplar beams with parapets, small deep-set windows, wooden doors, outside stairs to the roof, stone terraces and paths. Two or three house plans with **interiors** (a hearth, niches, carpets, bedding stacks) | - |
| S4 The citadel | A walled hill citadel above the village: curtain walls, round towers, a gate with a ramp, houses inside. Built from the same kit. It is a generic mountain citadel; no specific historic site is claimed, and it needs a reviewer (cultural rule) | S3 |
| S5 Vegetation | Oak woodland on the valley sides (the Zagros oak belt), thorn and shrub layers, wildflowers by season, lusher growth by the water. Trees: Poly Haven scans baked down with the project's LOD tool if one is small enough, else trees built in code; this is the main asset risk | S2 |
| S6 Life and detail | Footprints in mud and snow, dust kicked up in summer, birdsong and stream sounds near the water, insects on summer days, wildlife ranges in the slice | S1, S2 |
| S7 Quality and performance | Android and PC presets measured in the slice (draw calls, triangles, memory); a smaller texture set for Android; package size; a shorter map load (7–9 s on the main thread here, B9) | all |

## 4. Decisions to confirm with the owner

| Decision | My default | Why |
|---|---|---|
| Slice location | The Old Village valley inside the existing Rojan map | Keeps every working system; nothing is deleted |
| PC renderer | Stay on Mobile for now; propose Forward+ on PC as its own PR with before-and-after screenshots of both modes | Forward+ gives SSAO and volumetric fog but changes the story mode's look |
| Citadel design | Generic mountain citadel, not a named real site | The cultural rule: no invented history presented as fact |
| Publishing | Not done; needs a destination (store, itch.io, a GitHub release) and the owner's go-ahead | Standing rule |

## 5. Progress

- **S7, quality and performance: TESTED, not VERIFIED.** Measured in this
  container only (software renderer), not on a phone or PC; numbers in
  `docs/PERFORMANCE_REPORT.md`. The map load fell from 8.1 s to about
  4 s: `RojanPreload` requests the settlements', scatter's and animals'
  meshes on worker threads at the start, and each step collects them when
  it needs them (B9). Rojan's 212 textures import VRAM-compressed with
  mipmaps (F10): video memory about 921 MB to about 280 MB, the Android
  pack 402 MB to 300 MB. The base fence and the power-line poles draw as
  one MultiMesh each: the start view costs 982 draw calls on medium,
  from 1,398. The village and citadel views did not change (567 and 473
  on medium). Not done: **medium is still over the 300 draw call budget
  in every view**; no frame times, no phone or PC measurement, no APK
  size target (the owner's to set), the lamp cost on a phone (B10).

- **S6, life and detail: TESTED, not VERIFIED.** `RojanGround` says what
  the ground underfoot is: snow above the snow line and in winter storms,
  mud on the river banks and in the rain, dust on dry summer ground, hard
  otherwise. The map answers the shared `Reactions.ground_surface`, so the
  existing footprint layer leaves prints in mud and snow, and every other
  step on dust raises a small puff. `RojanAmbience` plays four quiet loops
  whose volumes follow the listener: birdsong among the trees by day
  (louder at dawn, hushed by rain and snow), the stream within about 70 m
  of the river, insects on summer afternoons in the open, and wind on the
  heights. The loops are generated by `tools/audiogen/build_rojan.py`.
  The animals' home ranges were already there (each keeps within 260 m of
  its home, `RojanAnimal.HOME_LEASH`); this stage did not change where
  they live. Not done: prints from animals and soldiers, rain sound,
  wildlife ranges by habitat.

- **S5, vegetation: TESTED, not VERIFIED.** `RojanTrees` grows open oak
  woodland on the valley sides, in patches from a noise map, up to 520 m
  and on slopes a person can climb, and poplars on the river banks. Both
  are built in code: the tree scans on Poly Haven are 150k to 17M
  triangles each, far too many for a tree placed hundreds of times on a
  phone. An oak is a short trunk forking into three or four limbs under a
  broad crown of leaf cards (under 400 triangles); a poplar is a tall
  narrow crown. The leaf texture is drawn in code. The leaves follow the
  season (`Season` gains "leaves" and "turn"): full and green in summer,
  gold and brown in autumn, gone in winter, and the crowns sway in the
  wind. Trees are streamed in 256 m cells out to 620 m; trunks near the
  player are solid. Shrubs and spring flowers were already there (the
  scatter's shrubs and the S2 grass flowers); no new thorn layer was
  added. Not done: the thorn layer, lusher grass by the water, and trees
  past 620 m (the far slopes stay bare).

- **S4, the hill citadel: TESTED, not VERIFIED; awaiting cultural review.**
  A new place, `hill_citadel`, levels the top of a hill 310 m north-west
  of the Old Village and about 38 m above it (the site was found by a probe
  for a crown of ground above the village). On it `RojanCitadel` builds a
  ring of dry-stone curtain walls (7 m high, 1.6 m thick, battlements on
  the outer edge) between seven round towers, a gate with timber doors
  swung open on the side that looks at the village, and a stone stair up
  the inside of the far wall to the wall-walk. Seven houses from the kit
  stand round a yard with a well (a larger two-room house at the back),
  with paths to the well. Below the gate a stone ramp on an embankment,
  with low side walls, crosses the steep bank of the hill, and a path of
  stones runs on to the village square. It is a generic mountain citadel:
  no real site is modelled and no history is told for it (F9). Not done:
  people or soldiers there, a gatehouse roof, inner buildings beyond
  houses (stores, a mosque, a cistern), and the review.

- **S3, architecture kit: TESTED, not VERIFIED.** Village and hamlet
  houses come in three plans, chosen by each house's place: a single
  room, a two-room house with a partition and its own doorway, and a
  house with a walled yard and gate in front. Every room has a floor, a
  hearth with its soot, a bed of bedding, and a niche. The doorways stand
  open and are walkable (tested with physics rays). Interior colour and
  light are not finished: the rooms are dark, with no lamp.
  Finished later in S3 (same day): stone paths from each door (or yard
  gate) to the square in the village and every hamlet; a stone landing
  with steps down in front of any lived-in door that stands above the
  ground; a woven rug in each house (two colourways, drawn in code: bands,
  a border and lozenges, no one place's pattern copied); and a dim warm
  lamp in each lived-in house on the medium preset and up, which lights
  the house's own walls but not people. Still not done: terrace walls on
  the slopes between houses, a lamp or fire model (the light has no
  visible source), and the lamp's cost on a phone.
- **Houses, authentic look (first pass): TESTED, not VERIFIED.** The front
  windows are cut into the wall and set back in its thickness, with a
  closed wooden shutter, battens, a timber frame and a stone sill. The
  doorway has timber jambs, a door leaf swung open inside, and a stone
  threshold. The parapet is lower, with a rendered coping. Still plain
  boxes in shape; the houses are built in the style of mountain villages,
  not from reference models, so the look needs the owner's review. The
  houses are still in shadow and look dark; that is lighting, not
  geometry. Not done: brushwood roof layer, interior light.
- **Outside stairs to the roof: TESTED, not VERIFIED.** Houses at least
  6 m deep, about half of them, get a flight of stone treads up the
  outside of their left wall to the roof. Each tread is solid and rises
  0.22 m. Tested with physics rays (top tread at roof height, solid, the
  flight solid under its middle). Not walked in play yet.
- **S1, shared time and weather: TESTED, not VERIFIED.** One class,
  `WorldSky` (`game/world/world_sky.gd`), holds the weather choice, the
  sun's strength under each weather, the shadows, the sky colours, the
  wind, the sky cover and the rain particles, for regions and Rojan alike.
  Regions use it with their numbers unchanged. Rojan now has a clock: the
  host advances it, clients take the host's hour and day (sent every 2 s)
  and work the weather out from it, so every machine has the same weather.
  Day and night change the sun's strength and colour, the ambient light,
  the exposure and the fog; cloud, rain and storm dim the sun, soften the
  shadows, grey the photo sky through the fog, and rain falls round the
  camera. Limits: the sun's direction stays the photographed one (the sky
  is a photo); a client's clock moves in 2 s steps; night is very dark and
  may need tuning or a moon light (owner to judge); Rojan has no rain
  sound yet (S6) and no snow (S2).
- **S2, seasons: TESTED, not VERIFIED.** A pure `Season` class
  (`game/world/sim/season.gd`) reads the season from the campaign's day,
  which is saved, so the calendar is saved without a new save field. Day 1
  is spring; each season lasts `Season.DAYS` (7) in-game days, about two
  real hours, and a map can pass its own length. Over the last quarter of a
  season the land blends into the next. On Rojan the season sets shader
  values only, so nothing is rebuilt: the grass on the terrain turns dry
  gold in summer (the valleys more than the high pastures), the grass
  goes dull brown-grey in winter and partly in autumn, the snow line moves (1000 m in summer, 300 m in winter),
  the grass blades dry, shorten in winter and flower in spring (white,
  yellow, red tips), and rain falls as snow in winter or near the snow
  line. Limits: story regions do not use seasons yet; the flowers are blade
  tips, not flower models; roofs and trees do not take snow; the season
  lengths and colours are the owner's to judge.


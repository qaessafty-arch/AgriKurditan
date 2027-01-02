# Art direction and asset requirements

## 3D slice assets (current, 2026-12-14)

Third-party files in `game/assets/` are CC0 1.0 (public domain) unless their row says otherwise. Licence
text is stored next to the files.

| Asset | Source | Licence | In repo |
|---|---|---|---|
| Body | Quaternius, *Universal Base Characters* (Standard) | CC0 1.0 | `assets/characters/body` (+ `LICENSE_Quaternius_UBC.txt`) |
| Walks, runs, idle and talk of the people of Rojan (`moves.glb`, 1 MB) | Microsoft, *Rocketbox Avatar Library* animations; clips and changes in `SOURCE.txt`. Bodies: next row | **MIT**, Copyright (c) 2020 Microsoft (notice kept: `LICENSE.txt`, in-game Credits) | `assets/characters/moves` |
| Rojan's people: ten men's and three women's heads, hands, jacket, shirt, blouse, trousers, boots, pouches, cap (`real_men.glb`, `real_women.glb`, `T_*.webp`; 8 MB) | Microsoft, *Rocketbox Avatar Library*; people used and changes in `SOURCE.txt`. Approved by the owner (F94). Full trousers, sash and straps made for this game. `tools/assets/real_men/` | **MIT**, Copyright (c) 2020 Microsoft (notice kept: `LICENSE.txt`, in-game Credits) | `assets/characters/real` |
| A villager on Rojan's Old Village square: "Kurdish Man" | Sketchfab, AlaPasta, `sketchfab.com/3d-models/kurdish-man-6a5526bdc3c24917a44e9e15ce963f63`; supplied and approved by the owner (2026-12-23). Looks made by an AI image-to-3D tool; the file does not say. Changes in `CREDITS.txt` (`tools/assets/build_kurdish_man.py`) | **CC-BY 4.0** (credit required: in-game Credits screen and `CREDITS.txt`) | `assets/characters/kurdish_man` (1.7 MB) |
| Rojan field clothes (8 looks) | Cut in code (`player/field_clothes.gd`) from the ranger outfit of Quaternius' *Modular Character Outfits* (no longer in the game); sash, pouches, headscarf and cap are this project's own geometry | CC0 1.0 (source) | no new files |
| Heads for Rojan (6: four men, two women) | MakeHuman (Data Collection AB, Joel Palmius, Jonas Hauquier), from the npm package `ara3d-data` 1.4.0; changes in `SOURCE.txt`, made by `tools/assets/build_heads.py` | CC0 1.0 | `assets/characters/men` (+ licence file) |
| The hero's head for Rojan until 0.15.0zr (not used now, left out of the apps) | Quaternius, *Universal Base Characters*: the male face, eyes, brows and beard, sent by the owner; changes in `SOURCE.txt`, made by `tools/assets/build_hero_head.py` | CC0 1.0 | `assets/characters/men` (`hero_head.glb`, `T_Hero*.png`) |
| Faces, skins, hair, brows and beards of the fitting room (20 men, 14 women) | MakeHuman (Data Collection AB, Joel Palmius, Jonas Hauquier), from the npm package `ara3d-data` 1.4.0; brows, beards and marks made in code by `tools/assets/build_faces.py` | CC0 1.0 | `assets/characters/faces` (+ `SOURCE.txt`, licence file) |
| Light copies of the Rojan scans (`*_lite.res`) | Baked from the Poly Haven scans below by `game/tools/bake_rojan_lite.gd` | CC0 1.0 (source) | beside each scan in `assets/rojan` |
| The horse without its saddle and bridle (`bare.res`, 0.4 MB), worn by the history chapters' mules and horse | Baked from this project's own `horse.glb` by `game/tools/bake_bare_horse.gd` | our own work (head after a CC0 scan, see `SOURCE.txt`) | `assets/mounts/horse` |
| Everything else in the history chapters: land, fortress, houses, arms, tents, guns, clothes, hens, sheep, rafts, an aeroplane; the dog is the wolf of `assets/creatures` in another coat | Built in code (`world/history/`, `player/period_dress.gd`), household goods, huts and yards among them, from the scans, sounds and models already here | as their rows | no new files |
| Bodies, hands, clothes, boots and gear of Rojan's people | Made for this game by `tools/assets/build_people.py` from MakeHuman's CC0 body (`ara3d-data` 1.4.0) and Poly Haven's *Rough Linen* and *Brown Leather* | CC0 1.0 | `assets/characters/people` (+ `SOURCE.txt`) |
| Game logo and app icon (flag, Peshmerga figure, mountain and castle, "Afsanay Chiakan ئەفسانەی چیاکان" wordmark) | Supplied by the owner in chat, 2026-12-24, resized to 1024 px (logo), 512 px and 256 px (icon) and a Windows .ico; the wordmark redrawn 2026-12-27 at the owner's request with Russo One (SIL OFL 1.1, Jovanny Lemonad) and Vazirmatn (SIL OFL 1.1); the scarf painted over with plain cloth, 2026-12-27, at the owner's request | **Origin and licence not stated: owner to confirm before any release** | `game/ui/brand/` (logo.png, icon_256.png, app.ico), `game/icon.png` |
| 43 animations (the history chapters' sabre moves are cut from four of them in code, `player/blade_moves.gd`) | Quaternius, *Universal Animation Library* (Standard) | CC0 1.0 | `assets/characters/anim` |
| Clover, grass tufts and rocks that Rojan's painted ground is baked from | Quaternius, *Stylized Nature MegaKit* (free version) | CC0 1.0 | `assets/nature` |
| Rojan's painted ground: clover, grass tufts, straw, boulders, stones (rocks darkened in `rojan_lite.gd`); grass atlas `rojan/leaves/growth_painted.png` | Quaternius, *Stylized Nature MegaKit* (Standard, free version), the owner's own download, baked by `game/tools/bake_kit_nature.gd` and drawn by `tools/assets/build_painted_growth.py` | CC0 1.0 | `assets/rojan/painted`, `assets/rojan/leaves` |
| The ground's table of random greys `rojan/textures/turf/noise.png` | This project's own drawing (`tools/assets/build_noise.py`) | CC0 1.0 (own work) | `assets/rojan/textures/turf` |
| Rojan's short turf `rojan/textures/turf/turf.png` and the three grass tufts in `growth_painted.png` | This project's own drawing (`tools/assets/build_turf.py`, `build_blades.py`) | The project's own | `assets/rojan/textures/turf`, `assets/rojan/leaves` |
| Creatures: wolf (12 clips), eagle | Quaternius, *Ultimate Animated Animals* (wolf) and *Animal Pack Vol.2* (eagle) | CC0 1.0 | `assets/creatures` (+ `SOURCE.txt`) |
| Wild animals: wolf, fox, bear, wild boar, stag and doe, wild goat, mountain sheep (13,000 to 16,000 triangles each, 1024 textures) | WildMesh_3D, Sketchfab, changed by `tools/assets/import_wild.py` | **CC BY-NC 4.0: only while the game earns no money** (F154) | `assets/rojan/wild` (+ `SOURCE.txt`) |
| Sound effects and ambience | Synthesised by `tools/audiogen/build.py` | Original | `assets/audio` |
| Rojan ambience: birdsong, stream, summer insects (S6) | Synthesised by `tools/audiogen/build_rojan.py` (noise and oscillators, seeded; no samples) | Original | `assets/audio/amb_birds.wav`, `amb_stream.wav`, `amb_insects.wav` |
| Horn, bursting tyre, hammer, chisel, spade, rounds on metal, pushing through bushes (F102 to F104) | Synthesised by `tools/audiogen/build_reacts.py` (noise and oscillators, seeded; no samples) | Original | `assets/audio/car_horn.wav`, `tyre_burst.wav`, `hammer_wood.wav`, `chisel_stone.wav`, `spade_earth.wav`, `impact_metal.wav`, `bush_push.wav` |
| Gun reports near and far, loading, spent brass, skidding tyre (F97) | Real recordings from the npm package `game-sound-effects` 0.2.6 (sounds from OpenGameArt and Freesound authors), cut, pitched and layered by `tools/audiogen/build_guns.py` and `build_cars.py` | CC0 1.0 (the sounds; stated in the package's README) | `assets/audio/shot_*.wav`, `mag_*`, `bolt_*`, `slide_rack`, `cylinder`, `round_in`, `break_*`, `gun_dry`, `casing_*`, `skid_loop`; `assets/audio/SOURCE_recordings.txt` |
| Engines, diesel, tyres on each ground | Reckoned by `tools/audiogen/build_cars.py` (firing pulses down a modelled exhaust; no samples) | Original | `assets/audio/engine_*`, `diesel_*`, `tyres_*_loop.wav` |
| Rojan's wood fire, crackling (F73) | Synthesised by `tools/audiogen/build_fire.py` (noise and envelopes, seeded; no samples) | Original | `assets/audio/amb_fire.wav` |
| Horse's short hair (F73) | Drawn by `tools/assets/build_coat_strands.py` (seeded; no photographs) | Original | `assets/mounts/horse/T_Horse_Strands.png` |
| Rojan's giant eagle (F47) | Made for this game by `tools/assets/build_eagle.py`; proportions of a golden eagle, saddle a plain one of our own | Original | `assets/mounts/eagle` (+ `SOURCE.txt`), 36k triangles, one 1024 px texture |
| Rojan's off-road vehicle (F47) | Made for this game by `tools/assets/build_offroader.py`; our own design, no make copied, no badge, no textures | Original | `assets/vehicles/offroader` (+ `SOURCE.txt`), 51k triangles with its wheels |
| Rojan's pickup | Made for this game by the same script (`build_offroader.py OUT pickup`), from the off-roader's parts; our own design, no badge, no textures | Original | `assets/vehicles/pickup` (+ `SOURCE.txt`) |
| Rojan's truck | Made for this game by `tools/assets/build_truck.py`, wheels and cabin fittings from the pickup; our own design, no badge, no textures | Original | `assets/vehicles/truck` (+ `SOURCE.txt`) |
| Rojan's family 4x4 | Made for this game by `tools/assets/build_wagon.py`; wheels, axles, seats and dashboard from the off-roader, body its own; our own design, no make copied, no name or badge, no textures | Original | `assets/vehicles/wagon` (+ `SOURCE.txt`), 55k triangles with its wheels |
| The horse's hooves (hard and soft ground, five of each), neigh, snort and breath (`hoof_*.wav`, `horse_*.wav`; 0.5 MB) | Recordings of real horses from freesound.org by saeho90 (345656), nmarciniegasm (237309), davilca (159498), Kubuzz (347036), felix.blume (385947), ohmypro (400702), black_trillium (397236) and metaepitome (275388), in the FSD50K collection's copy; cut, cleaned of hiss and joined by `tools/audiogen/cut_horse.py` | CC0 1.0, each (FSD50K, `dev_clips_info` and `eval_clips_info`) | `assets/audio` |
| Wolf howls, boar grunts, goat and sheep alarm calls (`wolf_howl*`, `boar_grunt*`, `wild_bleat*.wav`) | Recordings by Freesound and OpenGameArt authors, from the npm package `game-sound-effects` (the grunts are a farm pig's, lowered); only resampled | CC0 1.0 | `assets/audio` |
| The wood fire's moving flames (8 x 8 frames, 1024 x 1536; 0.5 MB) | Simulated by `tools/assets/build_fire.py` (stable fluids in three dimensions, seeded; no samples) | Original | `assets/rojan/fire/flames.webp` |
| Rojan's rides: a whistle, saddle leather, the vehicle's engine, tyres, brakes and knocks, the eagle's wings and cry (F47) | Synthesised by `tools/audiogen/build_rides.py` (noise and oscillators, seeded; no samples) | Original | `assets/audio/whistle.wav`, `saddle_creak.wav`, `engine_*.wav`, `tyres_loop.wav`, `gear_clunk.wav`, `brake_squeal.wav`, `car_*.wav`, `wing_flap.wav`, `eagle_cry.wav` |
| Rojan's horse, its saddle, bridle and hair (F47) | Made for this game by `tools/assets/build_horse.py`; the head follows Poly Haven's *Horse Head* scan by Tina, the body, tack, hair, skeleton and textures are our own | CC0 1.0 (source) | `assets/mounts/horse` (+ `SOURCE.txt`), 24.6k triangles, 2K textures |
| Grey, black and chestnut horse coats | Recoloured from our bay by `tools/assets/build_horse_coats.py` | Original | `assets/mounts/horse` |
| Grenade (shape in code, three sounds) | Made for this game | Original | `world/rojan/grenade.gd`, `assets/audio/grenade_*.wav` |
| Barlow (body, strong), Latin | The Barlow Project Authors, from npm `@fontsource/barlow` 5.3.1 | OFL 1.1, `Barlow-OFL.txt` | `assets/ui/fonts` |
| Noto Kufi Arabic (titles, HUD figures), Arabic script | The Noto Project Authors, from npm `@fontsource/noto-kufi-arabic` 6.0.0 | OFL 1.1, `NotoKufiArabic-OFL.txt` | `assets/ui/fonts` |
| Vazirmatn (body, strong), Arabic script | The Vazirmatn Project Authors, from npm `@fontsource/vazirmatn` 5.3.1 | OFL 1.1, `Vazirmatn-OFL.txt` | `assets/ui/fonts` |
| Pictures of what lies in the backpack | Drawn by `tests/tools/pack_pictures.tscn` from the Poly Haven scans medical_box, medical_tape, plastic_thermos, signal_flashlight, binoculars, binder_notebook and from this project's own models | CC0 1.0 (scans); original | `assets/ui/pack` |
| Backpack sounds (zip, cloth, buckle) | Synthesised by `tools/audiogen/build_pack.py` | original | `assets/audio/pack_*.wav` |
| Goat bells and bleats | npm package `game-sound-effects` 0.2.6: opengameart/bell-3, bell-4, sheep-1, sheep-2; cut by `tools/audiogen/build_herd.py` | CC0 1.0 | `assets/audio/goat_bell_*.wav`, `bleat_*.wav` |
| Motor boat (shape and wake in code) | Made for this game | Original | `vehicles/speedboat_shape.gd`, `boat_wake.gd` |
| Gun shapes for the weapon card | Drawn from the game's own gun models by `tests/tools/gun_pictures.tscn` | as the models | `assets/ui/guns` |
| First screen's valley (208 KB) | Taken in this game's own Rojan map; sky by Poly Haven (CC0) | as the map's assets, `SOURCE.txt` | `assets/ui/title_valley.jpg` |
| Rojan's map picture and heights (1.2 MB), pictures of its places | Baked from this game's own ground and views (`tools/assets/dump_heights.gd`, `dump_map.gd`, `build_map.py`, `game/tests/tools/look_tour.gd`) | own work, CC0; `SOURCE.txt` | `assets/rojan/map` |
| Rojan impacts, a round passing close, wind in leaves | Synthesised by `tools/audiogen/build_impacts.py` (noise and oscillators, seeded; no samples) | Original | `assets/audio/impact_soil.wav`, `impact_stone.wav`, `impact_wood.wav`, `impact_body.wav`, `shot_crack.wav`, `amb_leaves.wav` |
| Architecture, portal, shards, sky, VFX, shaders | Written for this project | Original | code |

Credit is not legally required for CC0, but the game credits screen will list
Quaternius and ambientCG.

Reference images supplied by the owner (hooded rogue, forest ruins, red-brick
gothic courtyard, red-haired ranger, blue portal) were used as mood and colour
references only. No pixels or models from them are in the game.

---

## Rojan map assets (2026-12-19, `game/assets/rojan`)

All from **Poly Haven** (photo-scanned, CC0 1.0), fetched from the
`zuujis-cc0` mirrors on GitHub by `tools/assets/fetch_rojan.py`. For each
mirror the repository's own `LICENSE` was read and is the CC0 1.0 text,
and its `.mirror.json` names Poly Haven and its licence page. Every file
matches the SHA-256 in the mirror's `MANIFEST.tsv`, and each asset's
folder has a `SOURCE.txt` with its page, authors and the original
download address of each file. The list of assets is
`tools/assets/rojan_assets.json`. Heavy scans are baked to game meshes
with LODs by `game/tools/bake_rojan_lods.gd` (counts in each `BAKE.txt`).
The mirrors hold JPEG colour maps, which have no alpha, so for the
see-through surfaces (leaves, fence wire) the PNG colour map and, where
Poly Haven keeps it apart, the Alpha map come from Poly Haven itself
(`fetch_rojan.py --alpha`, each file checked against the MD5 in Poly
Haven's file list, both addresses in `SOURCE.txt`).

| Asset | Authors | Mirror | Used for |
|---|---|---|---|
| Rocky Terrain 02 (texture) | Amal Kumar | polyhaven-textures-ground-and-terrain-4 | ground: green meadow with pebbles |
| Sparse Grass (texture) | Amal Kumar | polyhaven-textures-ground-and-terrain-5 | ground: brown sparse grass in patches |
| Withered Grass (texture) | Charlotte Baglioni | polyhaven-textures-ground-and-terrain-5 | ground: high pastures |
| Dry Decay Leaves (texture) | Amal Kumar | polyhaven-textures-ground-and-terrain-2 | ground: leaf litter on the forest floor (forest slice); colour only |
| Jolcham Oak Bark 01 (texture) | Charlotte Baglioni | none: from dl.polyhaven.org itself | tree trunks and limbs; colour and normals |
| Leaf spray (texture) | this project, drawn by `tools/assets/build_leaves.py` | none: own work | leaves of every Rojan tree (`game/assets/rojan/leaves`) |
| Relief (texture, 1024, 2 MB) | this project, baked from its own terrain by `tools/assets/dump_heights.gd` and `build_relief.py` | none: own work | slopes, mountain shadow and open sky on Rojan's ground and trees (`game/assets/rojan/relief`) |
| Wall wear (texture) | this project, drawn by `tools/assets/build_wall_wear.py` | none: own work | bare patches, cracks and rain streaks on Rojan's houses (`game/assets/rojan/textures/wall_wear`) |
| Red deer (stag, doe), goat, sheep (models) | this project, made by `tools/assets/build_herd.py` | none: own work | the deer to hunt and the hamlets' flocks (`game/assets/rojan/herd`) |
| Dry Ground Rocks (texture) | Rob Tuytel | polyhaven-textures-ground-and-terrain-2 | ground: stony slopes |
| Cliff Side (texture) | Dario Barresi, James Ray Cock, Jenelle van Heerden | polyhaven-textures-stone | ground: cliffs |
| Snow 02 (texture) | Rob Tuytel | polyhaven-textures-ground-and-terrain-5 | ground: snow on the peaks |
| Stony Dirt Path (texture) | eye-candy.xyz | polyhaven-textures-ground-and-terrain-5 | roads and levelled places |
| Boulder 01 | Rico Cilliers | polyhaven-models-nature | scatter: boulders |
| Namaqualand Boulder 02 | Greg Zaal, Rico Cilliers | polyhaven-models-nature-3 | scatter: boulders |
| Namaqualand Boulder 04 | Jenelle van Heerden | polyhaven-models-nature-3 | scatter: boulders |
| Rock 07, Rock 09 | Jenelle van Heerden | polyhaven-models-nature-5 | scatter: stones |
| Rock Face 01 | Dario Barresi | polyhaven-models-nature-5 | scatter: outcrops on steep ground |
| Shrub 01 | Rico Cilliers | polyhaven-models-nature-5 | scatter: low herbs |
| Shrub 02, Shrub 04 | Rico Cilliers | polyhaven-models-nature-5 | scatter: bushes |
| Grass Medium 01 | Rico Cilliers, Rob Tuytel | polyhaven-models-nature-2 | scatter: grass clumps |
| Tree Stump 01 | Rob Tuytel | polyhaven-models-nature-5 | scatter: stumps |
| Dead Tree Trunk | Rob Tuytel | polyhaven-models-nature | scatter: fallen trunks |
| Modular Chainlink Fence | Amal Kumar, James Ray Cock | polyhaven-models-architecture | the base fence |
| Covered Car | MP | polyhaven-models-vehicles-and-transport | set dressing at the base |
| Bolt Action Rifle 7.62 | Mateusz Sadek | polyhaven-models-weapons | the player's rifle (Stage 2) |
| Wooden Picnic Table | Ulan Cabanilla | polyhaven-models-furniture | the Hunting Lodge's table (Stage 3) |
| Wooden Barrels 01 | James Ray Cock | polyhaven-models-containers-and-storage | the Hunting Lodge (Stage 3) |
| Wooden Crate 02 | James Ray Cock, Jurita Burger | polyhaven-models-containers-and-storage | the Hunting Lodge (Stage 3) |
| Wooden Lantern 01 | James Ray Cock | polyhaven-models-lighting | the Hunting Lodge's table (Stage 3) |
| Wooden Axe | Ulan Cabanilla | polyhaven-models-tools-and-equipment | the Hunting Lodge (Stage 3) |
| Service Pistol | Mateusz Sadek | polyhaven-models-weapons | the service pistol in both modes: one pistol of the set, 7.6k triangles (2026-12-22) |

Made for this game (2026-12-22), no outside source:

| Asset | Made with | Triangles, textures | Used for |
|---|---|---|---|
| `automatic_rifle_7_62` | Blender, by script (`tools/gun_models`) | 13,008; 1k | the automatic rifle |
| `wooden_carbine_7_62` | the same | 9,304; 1k | the carbine |
| `double_barrel_shotgun` | the same | 13,908; 1k | the shotgun |
| `field_revolver` | the same | 5,712; 1k | the revolver |
| `compact_pistol_9mm` | the same | 9,536; 1k | the compact pistol |

Cut and put together from Poly Haven photos, all CC0 (2026-12-22; sources in
`leaves/SOURCE.txt`):

| Asset | Made with | Size | Used for |
|---|---|---|---|
| `leaves/leaf_spray.png` | `tools/assets/build_growth.py` | 1024 x 1024 | every tree and bush |
| `leaves/growth.png` | the same | 2048 x 1536 | grass, herbs, flowers, the forest floor |
| `plants/dry_branches_medium_01` | Poly Haven, Rico Cilliers | 8,399 triangles; 1k | fallen branches in the first wood |

`rocks/rock_07/rock_07_stone.res` is Poly Haven's Rock 07 at 114 triangles
(`game/tools/bake_stone.gd`), for the small stones.

Animals (`game/assets/rojan/animals`, Stage 3), the only assets here
not from Poly Haven:

| Asset | Author | Source | Used for |
|---|---|---|---|
| Deer Female | Čestmír Dammer (kelgar.org) | opengameart.org/content/deer-female, via github.com/oosawak/cc0-monsters | does |
| Old Deer Male | Čestmír Dammer | opengameart.org/content/old-deer-male, via the same repo | stags |
| Rabbit | Čestmír Dammer | opengameart.org/content/rabbit-0, via the same repo | hares |

Licence: CC0. The repository's `catalog.json` lists each as CC0 with its
OpenGameArt page; the doe's and rabbit's own archives carry a
`License.txt` saying CC0 (copied beside each model). The stag's archive
has none, so its CC0 rests on the catalogue alone. OpenGameArt itself
cannot be reached from the build machine, so the pages were not opened.
Each folder's `SOURCE.txt` has the SHA-256 of every file. These are
low-poly game models, kept as placeholders; since 2026-12-24 none is
used (the deer and the hare are now this project's own, the old files kept). The sheep from the same
repository was rejected (stray geometry).

Stage 5a (`game/assets/rojan/{textures,structures,props}`), fetched
straight from Poly Haven's API (`tools/assets/fetch_rojan.py`, repo
`polyhaven`), each file MD5-checked against `api.polyhaven.com/files`,
licence CC0 (Poly Haven publishes every asset under CC0 1.0). Each
folder's `SOURCE.txt` has the URL and hash of every file:

| Kind | Assets | Used for |
|---|---|---|
| Textures (1k, PBR) | stacked_stone_wall, clay_plaster, brown_mud_dry, dirt_floor, weathered_planks, concrete_block_wall, stony_dirt_path (CC0, Poly Haven) | house walls, roofs, doors and shutters, and the house floors and yards (`RojanHouse`) |
| Structures | modular_fort_01 (baked per piece), large_iron_gate, concrete_road_barrier_02, modular_electricity_poles (baked per preset), stone_fire_pit | the stronghold, the base gate, barriers, the power line, camps |
| Props | medical_box, medical_tape, plastic_thermos, signal_flashlight, binoculars (Derek Wight), binder_notebook (DaDrood) (the backpack), Barrel_01, Barrel_02, ammo_box, old_military_crate, wooden_military_crate, metal_jerrycan_green, plastic_jerrycan, portable_generator, propane_tank, old_tyre, wooden_ladder, painted_wooden_bench, ceramic_pot, planter_pot_clay, brass_pot_01, wooden_bucket_01, plastic_monobloc_chair_01, portable_searchlight, wooden_crate_01, tree_stump_02 | village life, base and checkpoint dressing, camps |
| Homestead and yard props (0.15.0zk, CC0, Poly Haven, 1k) | brass_pan_01, food_pomegranate_01, handsaw_wood, hatchet, jug_01, rusted_spade_01, spinning_wheel_01, vintage_oil_lamp, watering_can_metal_01, wicker_basket_01, wicker_basket_02, wooden_broom, wooden_bucket_02, wooden_hammer_01, wooden_stool_01, wooden_table_02, yellow_onion | the player's own land (F71): in the houses, at the well, the fields and the stable, and in the hand while working |
| Night lamp and roadside plants (0.15.0zu, CC0, Poly Haven, 1k) | industrial_wall_lamp (Kuutti Siitonen), weed_plant_02 and nettle_plant (Rob Tuytel, Rico Cilliers) | lamps over the doors of military huts and on posts in their yards; weeds along the roads; nettles in the shade of the forest |

Triangle counts after baking: props 600 to 6,400; the barrier 11,910;
the iron gate 9,534; each pole 7k to 9k; fort pieces up to about 4,800.

Rejected: `fir_tree_01` (465 MB of geometry at 1k) and
`pine_sapling_medium` (256 MB). Both are film-quality scans, far beyond
a phone.

### Rojan asset gaps (not done, not pretended)

| Needed | State | Why it is missing |
|---|---|---|
| Game-ready realistic trees (oak, pine, poplar, walnut) | None | Poly Haven's trees are film scans (see Rejected). No game-ready realistic CC0 tree set was found on GitHub |
| Soldiers: Peshmerga and militia, with uniforms and gear | Placeholder: the story mode's ranger body, retinted by side, carrying the real rifle (`RojanKit.dress`) | No realistic CC0 human or soldier models on GitHub. The player is still the stylised hero |
| Realistic wildlife (goat, boar, wolf) | The deer, hare, sheep and goat are this project's own (`build_herd.py`, `build_hare.py`). The wolf is the story's Quaternius one; no wild goat or boar | No realistic CC0 animals found on GitHub |
| The Hunting Lodge building | Done (Stage 5a): a stone house built in code beside the table | - |
| Military vehicles (pickup, Humvee-type) | None | The drivable car is modelled in code. No realistic CC0 military vehicle on GitHub |
| Kurdish stone houses, base buildings, the stronghold | Done (Stage 5a): houses built in code from Poly Haven stone, plaster, mud and block scans; the fort is Poly Haven's modular fort | No CC0 Kurdish house model exists; interiors are empty and doors do not open |
| House interiors, opening doors | None | Stage 5b or later |
| Dense near grass (a meadow seen blade by blade) | Done (Stage 5b): `RojanGrass`, blades built in code (no external asset), within 30 m of the player; the scanned clumps stay as accents | No photo texture on the blades: no realistic, licence-clear CC0 grass-card atlas found |
| River water | Done: the bed is carved (two streams fall to a lake in the valley's low basin), level water reflecting the sky, ripples from a noise texture | Steep stretches are wet rock with no white water yet |
| Sky | Done (polish pass): Poly Haven *Kloofendal 38d Partly Cloudy (Pure Sky)*, CC0, 2k HDR, `assets/rojan/sky/SOURCE.txt` | One fixed sky: no time of day or weather on Rojan yet (slice stage S1) |
| A Rojan minimap | Done (Stage 5b): `RojanMinimap`, the land baked from the terrain | - |
| Rifle and scope | Done: the Poly Haven rifle, baked to 10k triangles (`tools/bake_rojan_lods.gd -- --only=weapons`); the scope's eyepiece is drawn in code | - |
| Rifle and soldier sounds | Placeholder: the story mode's gunshot, pitched lower for snipers | No CC0 rifle recordings fetched yet |
| Sandbags | Placeholder: squashed spheres, flat colour (`RojanKit.sandbag_wall`) | No CC0 sandbag scan found |

---

## 2D prototype (historical, see `prototype-2d/`)

## Direction

* **Setting:** Port Calder, a windswept late-autumn harbour town, and Wexmoor
  Academy, an old red-brick boarding school on its hill.
* **View:** top-down three-quarter. Building fronts face south; roofs are
  foreshortened to 60% of footprint depth so the ground stays readable.
* **Look:** soft flat illustration with coloured outlines (tinted, never pure
  black), drawn supersampled ×4 and downsampled. Not pixel art: mobile screens
  scale by fractional factors, and smooth art survives that.
* **Palette:** one curated palette (`tools/artgen/common.py:PAL`). Warm brick
  and mustard against slate and teal; autumn greens and oranges. New art must
  use it.
* **Characters:** chibi proportions (big head, readable faces at phone size),
  64×96 frames, feet at (32, 92).
* **Originality checklist:** no names, logos, uniforms, characters, map
  layouts, music or dialogue from any existing game. The inspiration informs
  *systems* (schedules, cliques, classes as mini-games), never content.

## Pipeline

`python3 tools/artgen/build.py` regenerates everything in
`game/assets/generated/` deterministically (seeded). Each family writes a JSON
layout the game reads; nothing in game code hard-codes art dimensions.

| Family | Output | Layout file |
|---|---|---|
| Characters | `character/{shoes,legs,torso,body,face,hair_*}.png`, 8 cols × 15 rows of 64×96 | `character_layout.json` (anims, fps, rows per direction, feet) |
| Terrain | `terrain/grass.png` (4×4 seamless), overlays (16 corner masks × phases), `decals.png` | `terrain_layout.json` |
| Props & buildings | `props/*.png`, anchored at ground contact | `props_layout.json` (size, origin) |
| UI icons | `ui/icon_*.png` (white, tinted in game) | none |

**Replacing generated art with hand-made art:** keep the file name, frame
grid and anchor, or update the layout JSON. The game picks it up with no code
change. A hand-painted file should be added to `PROTECTED` in `build.py`
(Stage 7) so regeneration never overwrites it.

## Requirements by stage

| Stage | Asset | Source | Status |
|---|---|---|---|
| 1 | Player paper-doll (6 hair styles, 5 anims × 3 dirs) | generated | Done |
| 1 | Campus terrain (grass, path, asphalt, dirt, track, wood floor) | generated | Done |
| 1 | 20 props, 3 buildings, 9 HUD icons | generated | Done |
| 2 | Interior tiles (lino, carpet, tiles, lockers, desks, blackboards), 12 interior rooms | generated + artist | To do |
| 2 | Town: 15 building types, street furniture, cars (static), water (animated) | generated + artist | To do |
| 2 | Day/night light textures, rain/leaf particles | generated | To do |
| 3 | Clothing variants (uniform blazer, hoodie, sports kit, jacket), accessories (glasses, caps, bags) as new layers | generated + artist | To do |
| 3 | Facial expressions (happy, angry, sad, surprised, smug) as face-sheet rows | artist | To do |
| 3 | Dialogue portraits (bust, 4 expressions) for ~40 named characters | **artist** | To do |
| 4 | Combat animations: light ×3, heavy, block, dodge, grapple, hit, knockdown, get-up | **artist/animator** | To do |
| 4 | Class mini-game art (6 sets), item icons (~150) | generated + artist | To do |
| 5 | Story set pieces, collectible art, achievement badges | artist | To do |
| 7 | Music: 12–15 original tracks (campus day/night, town, classes, combat, menus); ambience loops; ~250 SFX; voice barks | **composer / sound designer** or licensed with proof | To do |
| 7 | Font: an OFL-licensed display + text face (currently Godot default) | licensed (OFL) | To do |

Audio formats: OGG Vorbis for music and ambience, WAV → OGG for SFX. Textures:
PNG source, imported with VRAM compression (ETC2/ASTC) on mobile.

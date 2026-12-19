# Rojan: the one big map

Status of Stage 1: **TESTED** (the automated tests pass; nobody has played
it yet, so nothing here is VERIFIED).

## What the owner asked for

> "One map, huge map, enormous features, animals, hunting, pvp, pve,
> polished, established, 3D models to everything necessary, Peshmerga
> territory, enemies territory, strong levels of bots, enemies, snipers,
> scope, and everything, compare to the file I gave."

Answers given in the session:
- size: **4 × 4 km**;
- the enemy is **a fictional militia**: the *Varn Militia*;
- the old mythology game **stays as a separate mode**;
- models: **CC0 packs from GitHub**, realistic over stylised, every
  pack's own LICENSE checked, organised folders, `ASSETS.md` with
  sources, an explicit gap list, placeholders only where needed and
  swappable, optimised for Godot, Android and PC, quality over quantity.

## Compared with the directive (`MASTER_GAME_DESIGN.md`)

| The directive | This map | Notes |
|---|---|---|
| Rojan, a fictional Kurdish-inspired region | Rojan, one 4 × 4 km map | Place names are plain English until a fluent reviewer gives Kurdish ones (section 4 of the directive) |
| Six regions, one fully detailed first | One map holding highlands, a village site, a river valley, a frontier pass and a stronghold site | The owner asked for one huge map rather than separate regions |
| A realistic look | Photo-scanned ground, rocks, grass and bushes (Poly Haven, CC0) | The player model is still the old stylised hero: a gap (below) |
| Firearms, vehicles, factions | The Phase 4 sidearm and Phase 6 car exist; the car is parked at the base | Rifles, snipers and a scope: Stage 2 |
| Wildlife | none yet | Stage 3 |
| Co-op | the existing co-op works in the story mode | PvP and PvE on this map: Stage 4 |
| "Real places and communities are not used in conflict storylines" | The owner asked for **Peshmerga** territory by name | The owner's own choice. To stay within the spirit of the rule: the enemy is fictional, no real place or real event is depicted, and the Peshmerga are shown as defenders, not in atrocities. The owner should confirm this before anything story-led is written |

## The map (Stage 1, built)

- **Land** (`world/rojan/rojan_terrain.gd`): a height function for the
  whole square.
  - A limestone range rises across the north-east.
  - Rolling hills and a river valley run through the south-west.
  - A ring of mountains closes every side, so the edge is peaks, not a
    wall or a drop.
  - Places are levelled, and roads are cut level across between them.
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
  - 256 m chunks, 16 × 16 of them, all drawn at all times;
  - vertex spacing 4 m near the player, then 8, 16 and 32 m;
  - meshes are built on worker threads;
  - collision is one height map over the 3 × 3 chunks round the player
    or the car being driven.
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

## Stages still to build

1. ~~The land, streaming, scatter, base, title entry~~ (this stage).
2. **Soldiers.**
   - Varn Militia squads at the outpost, the stronghold and the pass,
     with rifles, cover and patrols.
   - Snipers on Sniper Ridge.
   - The player's rifle with a scope (the Poly Haven bolt-action rifle is
     already fetched).
   - Peshmerga allies at the base and checkpoint.
   - Difficulty levels for the bots.
3. **Animals and hunting.**
   - Wild goats, boar, wolves and birds in the hunting grounds.
   - Tracking, hunting and carrying back.
4. **PvP and PvE on this map in co-op.**
   - Sides chosen at join.
   - Host-checked hits (the Phase 7 move guard already exists).
5. **Buildings and polish.**
   - Kurdish stone houses for the Old Village.
   - Base buildings, the stronghold and the lodge.
   - Water in the river.
   - Dense grass near the player (grass cards or shader grass; the
     scanned clumps are too heavy to carpet a meadow).
   - A Rojan minimap.
   - A soldier player model.
6. **Publishing.** Only with the owner's explicit approval (standing
   rule).

## Decisions taken in this stage

| Decision | Choice | Why |
|---|---|---|
| Map size | 4096 m square, 16 × 16 chunks of 256 m | The owner chose 4 × 4 km; a power-of-two chunk fits the height grid |
| Enemy | Varn Militia, fictional | The owner chose it; it keeps real groups out of the conflict (directive, section 4) |
| Mode | Separate, from the title screen | The owner chose it; the story mode is untouched |
| Assets | Poly Haven through the zuujis-cc0 GitHub mirrors | They are realistic photo scans; each mirror's LICENSE is the CC0 1.0 text and every file is checked against the mirror's SHA-256 |
| Rejected scans | `fir_tree_01` (465 MB), `pine_sapling_medium` (256 MB) | Film-quality scans, far beyond a phone; no game-ready realistic tree is on GitHub (gap) |
| Heavy scans | Baked to 4k to 14k triangles with Godot's simplifier, plus automatic LODs (`tools/bake_rojan_lods.gd`) | 12k to 156k triangles each in the scan |
| Leaves and wire | Cut out by Poly Haven's own PNG and Alpha maps (`fetch_rojan.py --alpha`, MD5-checked); a leaf mesh without one is left out, not drawn as squares | The mirrors hold JPEG colour maps only, which have no alpha |
| Collision | One height map over 3 × 3 chunks | A shape per chunk stopped a walker dead on the seam (test `test_walking_over_a_chunk_edge_keeps_the_feet_on_the_ground`) |

# Vertical slice plan: the Aegean Isles

> Outcome: milestones F–J are done. The final state of each piece, with
> measurements and open items, is in [`FINAL_REPORT.md`](FINAL_REPORT.md).

Date: 2026-12-15. This answers the owner's slice standard: one polished
environment, one finished player character, one high-quality enemy, one
complete combat encounter, one giant transformation, and one complete
region with NPCs and quests. That standard is then extended to the 12
chapters. It also maps the two master directives (realistic open-world
RPG; Godot 4 dark-fantasy RPG) onto this project.

The project audit is `01_AUDIT.md`, with the Ascension audit in
`../ascension/01_TECHNICAL_AUDIT.md`. Neither is repeated here.

## Slice pieces and where they stand

| Piece | Done (milestones A–E) | Still missing | Milestone |
|---|---|---|---|
| Environment (Aegean Isles) | Vegetation and wind (A); detailed houses, paths and ground blend (B) | Wet surfaces in rain, height fog, night ambient light, the terrain edge showing through the sea, a shoreline, a distant horizon | F |
| Region with NPCs and quests | Quests, schedules, dialogue (earlier stages) | Villagers walk through houses, never sit, work, talk to each other or react to rain, fights or the player | G |
| Player character | Merged mesh and LOD (E); locomotion blend, roll, hit reactions | Foot sliding at blend speeds, no death clip, HUD text over bright sky, characters filling the near camera | G, I |
| Enemy | Readable skin and telegraphs (C); guard and guard break (D); LOD (E) | — | done |
| Combat encounter (olive grove incursion) | Waves, telegraphs, guard, Titan, rewards | Villagers do not react; no aftermath | G |
| Giant transformation (Stone Titan) | Rise, moves, Stability, cooldown, wall breaking | The body is the player rig with box plates | H |
| 12 chapters | Generated arenas per world | Untextured white columns, black block towers, cone crystals | J |

## Reference look (owner's four reference images)

The owner sent four references: a swamp fight with a giant under low
warm sun and snowy peaks; a candle-lit timber tavern; a ruins and
lighthouse vista; and a Greek village of blue and white plaster, cobbled
lanes, cypress, bougainvillea, stone stairs and snowy mountains behind.
They set the target for the Aegean Isles slice:

- Warm, low afternoon light with soft haze, and mountains with snow on the
  horizon (done in F).
- White plaster, blue shutters, cobbles and stone steps (B, already in
  the houses and paths).
- Dressing still to add in J where the kits allow: tall cypress (scaled
  nature-kit trees), flowers and vines on walls.
- A tavern interior needs interior meshes, candles and props that are not
  in the kits on disk. It is listed as not feasible here rather than faked.
- Photoreal scanned people and buildings are out of reach with the CC0
  kits; the references set palette, light and layout, not fidelity.

## Milestones from here

- **F: environment atmosphere.**
  - Rain darkens and glosses the ground, houses and foliage, ramping in
    and out.
  - Height fog in the low ground, plus a night ambient fill light.
  - A shoreline foam band, and the terrain edge hidden under the sea.
  - Distant island silhouettes for depth.
- **G: living village.**
  - Villagers follow the path network around houses instead of walking
    through them.
  - At schedule stops they do the activity of the spot: sit, kneel and
    work, talk in pairs, or carry a torch at night.
  - They turn to greet the player, go home when it rains, and flee during
    the incursion.
  - HUD text gets a backing plate, and characters that come too close to
    the camera fade out.
- **H: Stone Titan body.**
  - The box plates are replaced with rock pieces from the nature kit,
    attached to the bones, on a stone skin.
  - A heavy gait: footfall shakes and dust.
- **I: player finish.**
  - Locomotion speed matched to the clips, so the feet don't slide.
  - A death and recovery sequence using `Death01`.
  - Landing weight scaled by fall speed.
- **J: chapters.**
  - Textured, varied columns and broken ruins in the arenas.
  - Faceted, flickering Echo crystals.
  - Every slice system (LOD, telegraphs, guard) already runs in chapters,
    because those systems are shared.
- **K: final report.** Tests, measurements, screenshots and limits.

Each milestone ends with tests, before and after screenshots, a
`PROGRESS.md` entry and a pushed commit.

## Out of reach in this environment

None of these can be implemented or verified honestly here. Each is
reported as not done, not simulated.

- **New art.** The network allows package registries and GitHub only.
  The art kits on disk are Quaternius characters, nature and animation,
  and ambientCG materials. There are no realistic scanned characters,
  facial rigs, or facial expressions beyond the base mesh. The Titan stays
  built from the existing kits.
- **Device profiling.** No Android device is attached. Performance is
  measured with the engine's draw-call and triangle counters at
  1280×720. Frame times on a phone are not measured.
- **Multiplayer and admin.** Dropped by the owner (stages 7–11).
- **Global illumination, SSR and volumetric fog.** The Mobile renderer
  doesn't support SDFGI, SSR or volumetric fog. They are left out by
  design, not omitted.

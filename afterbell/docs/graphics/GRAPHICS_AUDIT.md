# Graphics audit (2026-12-26)

For the owner's two graphics briefs of this day. Only Rojan is judged; the story mode has a
look of its own. Judged from pictures taken in a cloud container **through the game's own
camera** (`look_tour.gd`, views `bench_*`), not from wide shots, which flatter.
NOT RUN: Samsung S25 Ultra, any Windows PC, frame rate, heat, a person playing.

Earlier audits still stand for what they cover: `claude/ENVIRONMENT_AUDIT.md`,
`claude/ART_AUDIT.md`, `claude/REALISM_AUDIT.md`, `CHARACTER_QUALITY_AUDIT.md`,
`claude/TRANSPORT_AUDIT.md`, `GRAPHICS_PRESETS.md`.

## Engine

Godot 4.7; Mobile renderer on Android, Forward+ on Windows; Jolt; one project for both.
Terrain 4096 x 4096 m in 256 m chunks, built on worker threads, four detail rings. Plants, trees and
stones are MultiMeshes by cell with visibility ranges.

## What there is

| Area | State | Note |
|---|---|---|
| Terrain shape, mountains, streaming | Complete | No eroded gullies as real geometry |
| Ground material | Working; near ground was weak | Was a smooth blur beside the player: improved in this milestone |
| Grass | Working; was weak | Blades were wide and like paper: improved in this milestone |
| Trees | Working, visually mixed | Trunks and bark good; leaf cards noisy near the camera; crowns lack a clear outline against the haze. The owner prefers these trees to the kit's |
| Woods | Working | Floor was nearly black in shade: improved. Few fallen trunks |
| Haze, light, sky | Complete for the reference look | Four hours of the day and rain; the six named profiles of the brief are one function of hour and weather, `RojanLight.at` |
| Characters | Working, weak near the camera | Cloth folds, bandolier and headscarf are flat from behind, which is how the player sees them all the time |
| Animation | Working | Recorded clips, foot lock, one AnimationTree; stiff arms at rest |
| Camera | Complete | 4.2 m, 60 degrees, collision, combat, ride and scope framing. The reference stands closer and a little higher |
| Horses, vehicles, eagle | Working | Horse coat smooth; vehicles have dust and dirt |
| Houses, villages | Working | Four regional kinds; walls plain in large faces |
| Water, rain, snow | Working | Not judged against the reference: it shows none |
| Fire and smoke | Partial | Camp fires only; the reference's first screen shows large ones |
| Presets | Complete | Four, all change real cost (`GRAPHICS_PRESETS.md`) |
| Seasons | Working | Four, from the calendar; spring was plain green, now olive |
| Phone speed | **Unknown** | Draw calls and triangles are counted; no device has measured a frame |

Expensive: woods (2.1 M triangles at high), people near the camera, clothes.
Unsafe to change without the smokes: anything in `net/`, saves, `RojanTerrain.height()` (every
machine must build the same land).

## Where the briefs disagree

- They ask for realism, blue-grey mountains and little fog. The reference video, which they call the
  source of truth, is **painted, simple and thick with mauve haze**. The video wins, as the briefs say
  themselves. If real blue mountains are wanted instead, it is two numbers in `RojanLight`.
- "No cartoon shading": the owner chose the Stylized Nature look the same day. Kept.

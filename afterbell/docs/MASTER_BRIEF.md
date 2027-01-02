# The owner's master brief (2027-01-02): what was there, what was done

Rendering, hunting, and the three game types. Checked against the code, not
against other documents.

## The twelve techniques

| | Technique | Before | Now |
|---|---|---|---|
| 1 | Procedural noise | terrain, grass, roads, rock | kept |
| 2 | Normal maps | ground, people, vehicles, buildings | kept; the new animals have them |
| 3 | Roughness, wet and snowy | global `wetness` and `snow_cover` | kept |
| 4 | Ambient occlusion | SSAO on Windows from medium; baked AO elsewhere | kept |
| 5 | Sky light and clouds | photo skies, clouds, ambient from the sky | kept |
| 6 | Soft shadows | by quality on Windows | kept |
| 7 | Reflections | sky in puddles and lake, screen-space on Windows high | kept. **No planar mirror**: it draws the whole world twice, too dear for a 7 km map |
| 8 | Particles | rain, snow, wheel spray, smoke, blasts | **new:** falling leaves, powder snow (`rojan_drift.gd`) |
| 9 | Light under the skin | none | **new:** faces, Windows only (`person_skin.gdshader`) |
| 10 | Volumetric light | tried before and left out: too dear | **approximated:** sun rays drawn on the screen when the sun is low (`lens.gdshader`) |
| 11 | Motion blur | none | **new:** driving, riding, quick turns; off when aiming, with reduced motion, and on phones unless asked for |
| 12 | Colour grading | per place and weather | kept |

## Profiles (`core/device_profile.gd`)

| Profile | Quality | Picture size | Frames | Blur, rays | Keep cool |
|---|---|---|---|---|---|
| Ultra | ultra | 100% | 60 | on | off |
| High | high | 100% | 60 | on | off |
| Medium | medium | 90% | 60 | off | on |
| Low | low | 70% | 30 | off | on |
| Mobile optimized | high | 85% | 60 | off | on |

"Keep cool" (`core/frame_pace.gd`) makes the 3D picture smaller in steps of 5%
down to 60% while frames come late, and larger again when they do not. No
effect is switched off. The renderer was not changed.

## Hunting

See `HUNTING.md`. Before: deer, hare, wolf and eagle, tracks, scent, one lodge.

## Game types

On screen: Open World, Story, History. In code, saves and the network they
keep the names they had.

## Not done

- Weapons do not wear out. Deer and foxes have no voice yet (no free recording found).
- Birds other than the eagle have no behaviour of their own.
- In co-op each player sees their own animals, as before.
- No number here comes from a phone or a graphics card: see `TEST_REPORT.md`.

# Lamps, water and wet things

Owner's briefs 3, 4 and 5 of 2026-12-27. Decision F101. Colour and air are in
[GRADING.md](GRADING.md). None of this is sent in co-op or stored in saves:
each machine reckons it from the shared clock and weather.

## Night lamps

`world/rojan/rojan_lamps.gd`. What is **seen to burn** and what **throws light** are apart:

| | Seen to burn (emissive) | Throws light |
|---|---|---|
| Villages: oil lamp on a bracket by two doors in three, warm | every one, one MultiMesh a neighbourhood | the nearest few |
| Military huts: caged electric lamp over the door, near white | every one | the nearest few |
| Military yards: lamp on a timber post (7 in your base, 3 and 7 in the militia's) | every one | the nearest few, far reaching |
| Posts and checkpoints: searchlight, cool | its glass | a spotlight each, fades out 60 m (phone) or 140 m away |
| Windows | the house wall's own shader | no |
| Fires, camps | flames | their own light (`RojanFire`), as before |
| Indoors | the lamp | its own light, as before |
| Vehicles | head, tail, brake, reverse, gauges | headlights only, now faded out far off |

"The nearest few": 2 on a phone; on a PC 0, 3, 5 or 7 by quality. A light goes out
where it was before it comes up at the next lamp, so none is seen to jump. No lamp
casts shadows. The Mobile renderer takes 8 lights on one mesh at most; this keeps under it.

**Glow** (Settings, Graphics, "Glow of lamps at night"): off, soft, strong; automatic
is soft on high quality and off below, so off on a phone unless chosen. It is on only
from dusk, and only what is brighter than white glows (threshold 1.0, no bloom of the
whole picture). On Mobile it costs extra passes; that is why a phone must ask for it.

## Rain on the ground

`world/weather.gd` holds three numbers, the shaders read them as globals:

| Number | Fills | Empties | Read by |
|---|---|---|---|
| `wetness` | 25 s | 70 s | ground, walls, vehicles, guns, clothes, faces, tyres, tracks, footprints |
| `puddles` | 80 s | 260 s | ground |
| `rain_now` | 4 s | 4 s | rings on puddles and rivers, runs on vehicles |

To change how fast things dry, change the constants at the top of that file.

**A fault found on the way:** since the old story was deleted (0.15.0zr) nothing called
`Weather.step`, so in play no wall, road or tyre was ever wet, though the parts had
passing tests. It is called again, with a test on the running map.

| Water setting | The ground | Reflections |
|---|---|---|
| Low (phone low) | goes darker | none |
| Balanced (phone medium, PC medium) | darker, puddles in trodden earth, wet rims | sky and air |
| High (PC high) | also rings from the drops within 22 m | also what stands round it, by screen-space reflections |

Puddles are reckoned in the ground's shader from the map's own road, yard and path
masks and the slope: no extra mesh, draw or texture. They are flat to the eye only:
nothing floats, a foot does not splash (the footprints' own splash stays).

- **Mobile has no screen-space reflections.** There a puddle mirrors the sky and the
  haze, not houses. Reflection probes were weighed and left out: the day turns, so each
  would have to be drawn again, six views at a time.
- Planar reflections: not used, they draw the whole view twice.

## Wet vehicles, guns and clothes

- `shaders/vehicle.gdshader`: rain thins the dust, darkens cloth, wood and mud, and lays
  a clear film on paint, glass and steel, with beads and runs within 14 m. The cabin stays dry.
- `shaders/gun.gdshader`: wood goes dark, steel wears a film.
- `world/wet_things.gd`: the engine materials of clothes and faces. One material is shared
  by everyone, so **nobody is drier under a roof** (approximated).

## Taking it back

Lamps, rain and wet things share one commit, as they share files; materials and the roadside plants have their own.
Without a revert: glow "off" and water "low" in Settings; the lamps are one line in `rojan.gd` (`add_child(RojanLamps…)`).

# Map, navigation and radio: audit before any code (2026-12-26)

For sections 34 to 56 of the owner's brief. Read from the code; the map's tests
(`test_zz_rojan_map.gd` and others) pass. No radio code was written.

## The map: most of milestone 1 is there

| Asked | State | Where |
|---|---|---|
| Map made from the real land | Complete | `RojanMinimap.bake`: height, slope and light of `RojanTerrain`, 512 x 512, on a worker thread, once a run |
| World to map and back | Complete | `RojanMap.to_map`, `to_world` |
| Zoom, pan, pinch, wheel, keys | Complete | `RojanMap` |
| Player, facing, friends of one's own side, rides, mission | Complete | `RojanMapPanel._follow` |
| Waypoint: set, clear, distance, gone on arrival | Complete | one mark; also on the corner map |
| Roads, river, places with names and holder | Complete | names give way to one another |
| Enemy positions kept back | Complete | soldiers never shown; posts only once someone told of them |
| Corner map | Complete | round, north up; no turning, no zoom steps |
| **Compass** | Missing | |
| **Relief that reads as a map**: contour lines, woods, houses, fields | Missing | the picture is a soft shaded blur up close |
| Coordinates or a grid, scale bar, legend, filters | Missing | |
| Mark kept in the save; marker of one's own kinds | Missing | |
| Marks shared in co-op, rally point | Missing | needs a host-checked message |
| Discovery | Partial | communities met are counted; the map hides nothing |
| Route along roads | Missing | seven roads and footpaths are known lines, so a route along them is possible; off them it would be a straight line and must say so |
| Settings for map and compass | Missing | |

**Next, in this order:** 1. compass strip with the mission, the mark and friends; relief with contours, woods and houses; scale
bar and grid. 2. saved mark, legend and filters, settings. 3. shared marks and rally point through the host.

## Voice and radio: nothing exists

| Fact | Meaning |
|---|---|
| Sound has two buses, Music and SFX; no microphone is opened; Android asks for no microphone permission | Everything is new |
| Players connect straight to the host (ENet, 2 to 4, home network, forwarded port or VPN) | Voice would go the same way: it cannot work where the game itself cannot connect |
| Godot can capture and play sound, but has no speech codec ready to use from scripts | Either an added library (Opus, best sound, a new dependency on Android and Windows) or a simple codec of our own (about 32 kbit/s a speaker, telephone quality, no dependency) |
| The host already checks every message for sender, size and rate | The same rules serve voice |
| There are sides and clans, no squads | Channels that can be real today: team, nearby, and clan on a clan server. "Squad" and "Command" would be empty names |

**The owner decides first**, because a player's microphone and a new dependency are involved:
1. Is voice wanted at all before easier online play (a relay)? Without it only players on one network or VPN can speak.
2. Own simple codec, or the Opus library?
3. The radio as a thing in the world for story messages can come first and needs neither.

It can only be called working after two real devices have spoken to each other.

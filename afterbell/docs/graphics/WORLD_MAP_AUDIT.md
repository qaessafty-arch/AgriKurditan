# World and map: audit and plan (2026-12-26)

Asked for by the owner's brief "AAA open-world map system" and a concept picture (a leaning
relief map in navy and electric blue). "Before" is 0.15.0zl; "now" is this branch.
Nothing here has been played by a person or run on a phone.

## 1. What was there

Working and kept: a 4 x 4 km land streamed in 256 m chunks with detail rings, a river, roads,
18 named places, a planned forest, seasons, weather and a clock; a corner map, a compass and a flat
whole map with layers; marks shared with one's own side; clans (their own server, seven roles).

## 2. What was incomplete

| Subject | Before | Now |
|---|---|---|
| Lake for boats, fishing, swimming | none | The Long Lake with an island tower, jetties, rowing boats, fishing |
| South-east of the map | empty plain | Market town (36 houses round a covered market), lake landing |
| Map picture | drawn from raw heights while opening | Baked picture of the game's own ground, roads, woods, fields |
| 3D relief | shading only | A real leaning relief, 3D or flat, or a height map |
| Discovery | none, all shown | Mist, places found by going there or by being told, kept in the save |
| Marks | drawn by hand in each map | One registry (`MapMarks`) for places, services, friends, rides, story |
| Way to the goal | a straight direction | Along the roads, on both maps; a sign in the world with metres |
| Travel | none | To places one has been, alone, out of danger; the hours pass |
| Search, coordinates, card of a place | none | Yes |

## 3. What kept it from looking professional

The whole map was a blurred green picture with marks piled up; every place was given away
from the start; pages of the pause menu had no common head; the plain and its south-east had
nothing to find; the air hid all distance.

## 4. Done first

Lake and town (somewhere to go), then the map's data, then its screen, then one look for the
menus and the HUD.

## 5. Left for later, and why

| Asked for | State |
|---|---|
| Voice radio | Not built. The owner said "not yet" |
| Clan territories | Not built. The map shows which **side** holds each place, in colour and in pattern (plain, slanted lines, dots), so it does not lean on colour alone. Land held by clans needs one server that is always on, which needs a host and the owner's decision |
| Separate story map | The mission has its own layer; the story mode keeps its own map |
| Boats, canyons, waterfalls as at Dokan and Rawanduz | The lake and its boats are in. No waterfall or cave: the ground is a height field, which cannot hold a cave; a waterfall needs its own water work |
| Seasons and fog on the map picture | The picture is of one season |
| A public server, live map of strangers | No: enemies are never shown |

## 6. Rules kept

The land and all names on the map are made up. The concept's real places (Dokan, Rawanduz) are
inspiration only and are named nowhere in the game. The row of diamonds under a page's head is a
plain border and stands for nothing. No outside map, photo or picture is in the baked map.

## How it is built

`world/rojan/map/`: `MapSpace` (world to picture and back, the leaning eye), `MapMarks` (registry),
`MapExplored` (mist and places, checked when loaded), `MapRoute` (roads as a graph), `RojanAtlas`
(what ties them to the game). `ui/menus/map/`: `MapGround` (relief shader on one mesh),
`MapSigns` (every sign drawn), `MapCard`. `RojanMap` is the view, `RojanMapPanel` the page.
Nothing is sent over the network for the map that was not sent before.

# Hunting and the wild (Rojan)

Owner's master brief, part 2 (2027-01-02). Everything here runs in the open
world itself; there is no separate hunting level, and nothing asks for fast travel.

## Who decides what

| File | Holds |
|---|---|
| `world/rojan/wild/wild_kinds.gd` | each species: body, senses, hours, ground it keeps to, speed and wind, what it hunts, how near it lets you |
| `world/rojan/rojan_animal.gd` | one animal and its state |
| `wild/wild_mind.gd`, `wild_life.gd` | hunger, thirst, tiredness; what it does when nothing frightens it; the herd moving together |
| `wild/wild_senses.gd`, `wild_air.gd` | sight, hearing, scent; what hour, rain, fog, snow and wind do to them |
| `wild/wild_hunter.gd` | wolves and foxes hunting; bears and boar standing their ground |
| `world/rojan/rojan_wildlife.gd` | who lives where, the grid of neighbours, the player's noise, the lodge |
| `world/rojan/rojan_tracks.gd`, `track_shapes.gd`, `hunting.gd` | signs on the ground, how they age, how they are read, the rules |
| `wild/hunt_journal.gd`, `ui/hunt/journal_panel.gd` | knowledge, tracking skill, tasks, found places; the page |
| `wild/rojan_glasses.gd` | binoculars, and noticing what is watched |

## Species

Deer (stag, doe, fawn), hare, wild goat (billy, nanny, kid), mountain sheep,
wild boar (with young), fox, wolf, bear (with a cub), and the eagle as before.
Bodies but for the hare and the eagle are WildMesh_3D's (CC BY-NC: F154).

## What they do

Feed, walk, drink at the nearest water, rest by the hour, keep watch, listen to
a noise before believing it, notice, flee with the herd until out of breath,
lie hidden (hare, fox), stalk, chase, feed on prey, warn, charge, guard young.

- **Wind** carries your scent down it; rain washes it thin.
- **Noise** is your speed: crouched steps carry a few metres, running some
  fifty, a horse more, an engine over a hundred. Rain and wind cover it.
- **Night and fog** shorten their sight, a wolf's and a fox's least.
- **Bears and boar** warn for about five seconds. Step back and they let you
  go. Stay, and they charge. With young beside them they warn from further off.

## Signs

Prints for six kinds of foot, droppings, hair, broken twigs, dug ground, beds,
blood. Rock takes no print, snow the best. Rain wears prints four to six times
as fast. A beginner reads "hoofed animal, fresh"; the field book and practice
add the animal, its way, the hours and how it went.

## Equipment

Binoculars (in the first pack), field book, felt cloak (animals see and hear
you from nearer), the backpack sizes, the rifle with its scope and the
ammunition that were there before. Weapons do not wear out: not built.

## Rules

Bears, foxes, nannies, young ones and wolves that did not attack are never
fair game; mountain game only from autumn; does not in spring. Breaking one
costs honour and trust. Killing teaches nothing. The rules are the game's own.

## Co-op

As before, each player's machine has its own animals (they were never sent).
Tracks, journal, binoculars and tasks are for playing alone. Not synced: a
friend does not see the deer you see.

## Saved

`hunt.journal` in Rojan's save, checked field by field; older saves start with
an empty one. New animals come after the old ones in build order, so an old
save's taken animals stay taken.

## Cost

Animals sleep past 480 m. Past 150 m they are moved every third tick. Who is
near whom comes from a 40 m grid, twice a second.

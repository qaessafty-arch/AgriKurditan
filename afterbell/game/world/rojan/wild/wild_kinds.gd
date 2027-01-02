class_name WildKinds
extends RefCounted
## Everything a wild species of the Rojan map is: its body, its senses, when
## it is about, where it likes to be, what frightens it and what it eats.
## Data and small questions only; RojanAnimal lives by it, WildMind decides.
##
## sight, flee, chase and guard in metres; hears: times the distance a sound
## carries to a deer; nose: times the distance a scent does; active: the hours
## it is up and feeding (from, to; a night animal's run past midnight); home:
## the ground it keeps to; wind_secs: how long it can run flat out; hunts:
## what it preys on; guard: within this it stands its ground and warns.
## aim, hit, radius: for a bullet and for a step (Firearm.pick).
const ALL := {
	"doe": {"name": "Doe", "game": true, "body": "doe", "home": "wood", "active": [[4.5, 10.0], [16.0, 21.5]],
		"health": 70.0, "walk": 1.1, "run": 11.0, "sight": 95.0, "flee": 90.0, "bleed": 4.0, "hears": 1.0, "nose": 1.0, "wind_secs": 24.0,
		"aim": 0.8, "hit": 0.38, "radius": 0.45},
	"stag": {"name": "Stag", "game": true, "body": "stag", "home": "wood", "active": [[4.5, 10.0], [16.0, 21.5]],
		"health": 110.0, "walk": 1.1, "run": 10.5, "sight": 110.0, "flee": 100.0, "bleed": 4.0, "hears": 1.0, "nose": 1.0, "wind_secs": 26.0,
		"aim": 0.94, "hit": 0.45, "radius": 0.55},
	"hare": {"name": "Hare", "game": true, "body": "hare", "home": "open", "active": [[17.0, 8.0]],
		"health": 18.0, "walk": 0.6, "run": 12.0, "sight": 45.0, "flee": 50.0, "bleed": 3.0, "hears": 1.3, "nose": 0.6, "wind_secs": 9.0, "hides": true,
		"aim": 0.18, "hit": 0.2, "radius": 0.2},
	"billy": {"name": "Wild goat", "game": true, "body": "billy", "home": "rock", "active": [[5.0, 11.0], [15.0, 20.0]],
		"health": 90.0, "walk": 1.0, "run": 8.5, "sight": 140.0, "flee": 110.0, "bleed": 4.0, "hears": 0.9, "nose": 1.1, "wind_secs": 40.0, "climbs": true,
		"aim": 0.74, "hit": 0.36, "radius": 0.42},
	"nanny": {"name": "Wild goat nanny", "game": true, "body": "nanny", "home": "rock", "active": [[5.0, 11.0], [15.0, 20.0]],
		"health": 60.0, "walk": 1.0, "run": 8.5, "sight": 140.0, "flee": 115.0, "bleed": 4.0, "hears": 1.0, "nose": 1.1, "wind_secs": 40.0, "climbs": true,
		"aim": 0.6, "hit": 0.32, "radius": 0.36},
	"ram": {"name": "Mountain sheep", "game": true, "body": "ram", "home": "rock", "active": [[5.5, 11.0], [15.0, 20.5]],
		"health": 95.0, "walk": 1.0, "run": 9.5, "sight": 150.0, "flee": 120.0, "bleed": 4.0, "hears": 0.8, "nose": 0.9, "wind_secs": 34.0, "climbs": true,
		"aim": 0.7, "hit": 0.36, "radius": 0.42},
	"boar": {"name": "Wild boar", "game": true, "body": "boar", "home": "wood", "active": [[18.0, 7.0]],
		"health": 130.0, "walk": 1.0, "run": 8.5, "sight": 32.0, "flee": 45.0, "bleed": 3.0, "hears": 1.3, "nose": 1.5, "wind_secs": 18.0,
		"guard": 11.0, "damage": 16.0, "reach": 1.7, "bite_every": 1.6, "chase": 22.0, "digs": true,
		"aim": 0.62, "hit": 0.42, "radius": 0.5},
	"fox": {"name": "Fox", "game": false, "body": "fox", "home": "open", "active": [[17.5, 8.5]],
		"health": 30.0, "walk": 1.3, "run": 10.5, "sight": 60.0, "flee": 55.0, "bleed": 3.0, "hears": 1.5, "nose": 1.2, "wind_secs": 20.0, "hunts": ["hare"], "hides": true,
		"aim": 0.3, "hit": 0.22, "radius": 0.24},
	"wolf": {"name": "Wolf", "game": true, "predator": true, "body": "wolf", "home": "wood", "active": [[17.0, 9.0]],
		"health": 90.0, "walk": 1.6, "run": 8.8, "sight": 70.0, "flee": 120.0, "bleed": 3.0, "hears": 1.4, "nose": 1.3, "wind_secs": 30.0, "hunts": ["hare", "doe", "nanny", "ram"],
		"damage": 12.0, "reach": 1.8, "bite_every": 1.3, "chase": 60.0,
		"aim": 0.6, "hit": 0.36, "radius": 0.42},
	"bear": {"name": "Bear", "game": false, "body": "bear", "home": "wood", "active": [[5.0, 11.0], [16.0, 22.0]],
		"health": 260.0, "walk": 1.1, "run": 9.0, "sight": 55.0, "flee": 40.0, "bleed": 2.5, "hears": 1.2, "nose": 1.6, "wind_secs": 22.0,
		"guard": 26.0, "damage": 34.0, "reach": 2.2, "bite_every": 1.9, "chase": 34.0, "digs": true,
		"aim": 0.85, "hit": 0.6, "radius": 0.7},
}
## What lives on the map beside the first herds, hares and packs: kind of
## group -> how many groups, and who is in one. New kinds go to the end, so
## the places in a save ("taken") stay whose they were.
const MORE := [
	["flock", 7, ["billy", "nanny", "nanny", "nanny"], ["nanny"]],
	["rams", 5, ["ram", "ram", "ram"], []],
	["sounder", 5, ["boar", "boar", "boar"], ["boar", "boar"]],
	["fox", 8, ["fox"], []],
	["bear", 3, ["bear"], ["bear"]],
	["fawns", 4, [], ["doe"]],
]
const FEAR := 0.22                 ## a young one flees at this much longer range


static func of(species: String) -> Dictionary:
	return ALL.get(species, ALL.doe)


## Whether a species is up and about at this hour.
static func awake(species: String, hour: float) -> bool:
	for span: Array in of(species).active:
		if (hour >= span[0] and hour < span[1]) if span[0] < span[1] else (hour >= span[0] or hour < span[1]):
			return true
	return false


## Hours until it is next up (0 when it is), for the journal.
static func when(species: String) -> String:
	var spans: Array = of(species).active
	if spans.size() == 2:
		return "About at dawn and in the evening"
	return "About from dusk to morning"


static func files() -> Array:
	var out := []
	for k: String in ALL:
		var f := HerdBody.file_of(str(ALL[k].body))
		if not out.has(f):
			out.append(f)
	return out

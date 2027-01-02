class_name PackItems
extends RefCounted
## What can lie in the backpack (docs/BACKPACK.md): names, weights, how many
## lie in one place, prices, and what each does. Every one of them does
## something in the game; a new thing is a new row here, not new code in the
## page that shows it.

## Weights are the owner's concept's units: the small pack holds 200.
const ALL := {
	"rounds_rifle": {"name": "Rifle rounds", "kind": "ammo", "weight": 0.5, "stack": 60, "lot": 30, "price": 12,
		"text": "For the rifle, the automatic rifle and the carbine."},
	"rounds_pistol": {"name": "Pistol rounds", "kind": "ammo", "weight": 0.3, "stack": 60, "lot": 24, "price": 8,
		"text": "For the pistols and the revolver."},
	"shells": {"name": "Shotgun shells", "kind": "ammo", "weight": 1.0, "stack": 20, "lot": 10, "price": 8,
		"text": "For the double-barrel shotgun."},
	"dressing": {"name": "Dressing", "kind": "heal", "weight": 4.0, "stack": 10, "lot": 1, "price": 10, "time": 3.0, "health": 20.0,
		"text": "Gives back 20 health."},
	"painkillers": {"name": "Painkillers", "kind": "heal", "weight": 3.0, "stack": 6, "lot": 1, "price": 14, "time": 2.0, "slow": 35.0,
		"text": "Gives back 35 health, slowly."},
	"first_aid": {"name": "First-aid kit", "kind": "heal", "weight": 20.0, "stack": 3, "lot": 1, "price": 35, "time": 6.0, "up_to": 0.75,
		"text": "Heals to three quarters of your health."},
	"tea": {"name": "Flask of tea", "kind": "heal", "weight": 10.0, "stack": 3, "lot": 1, "price": 8, "time": 2.5, "tireless": 30.0,
		"text": "You run without tiring for half a minute."},
	"torch": {"name": "Torch", "kind": "tool", "weight": 8.0, "stack": 1, "lot": 1, "price": 20,
		"text": "Light in your hand. Use it to turn it on and off."},
	"binoculars": {"name": "Binoculars", "kind": "tool", "weight": 9.0, "stack": 1, "lot": 1, "price": 60,
		"text": "Watch animals from far off. What you watch goes into your hunting journal."},
	"field_book": {"name": "Field book", "kind": "tool", "weight": 3.0, "stack": 1, "lot": 1, "price": 30,
		"text": "Drawings of tracks and a measure. You read every sign better with it in the pack."},
	"field_cloak": {"name": "Felt hunting cloak", "kind": "tool", "weight": 14.0, "stack": 1, "lot": 1, "price": 90,
		"text": "Dull and quiet. With it in the pack animals see and hear you from nearer only."},
}
const ORDER := ["rounds_rifle", "rounds_pistol", "shells", "dressing", "painkillers", "first_aid", "tea", "torch", "binoculars", "field_book", "field_cloak"]
## gun -> what it is loaded with
const FEEDS := {"rifle": "rounds_rifle", "automatic": "rounds_rifle", "carbine": "rounds_rifle",
	"sidearm": "rounds_pistol", "revolver": "rounds_pistol", "compact": "rounds_pistol", "shotgun": "shells"}
const START := {"rounds_rifle": 60, "rounds_pistol": 24, "shells": 10, "dressing": 3, "first_aid": 1, "tea": 1, "torch": 1, "binoculars": 1}
## The packs, smallest first: [name, how much it holds, price].
const PACKS := [["Small field pack", 200, 0], ["Mountain pack", 350, 160], ["Expedition pack", 500, 340], ["Long-road pack", 650, 600]]


static func has(id: String) -> bool:
	return ALL.has(id)


static func get_name_of(id: String) -> String:
	return str(ALL[id].name)


static func weight(id: String, n := 1) -> float:
	return float(ALL[id].weight) * n


## Seconds it takes to use, 0 for what is used at once or not at all.
static func time_of(id: String) -> float:
	return float(ALL[id].get("time", 0.0))

class_name MapMarks
extends RefCounted
## Everything the map can show, in one list (F78): each mark has an id that
## never changes, a place in world metres, a kind (its sign, its layer) and
## what is known of it. One id is one mark: putting it again moves it. The
## map, its search, its card and travelling all read this; it decides nothing.

signal changed

## kind -> layer, sign (MapSigns), what it is called in the legend, how early
## its name is shown (3 first), and whether it is rare (gold on the map)
const KINDS := {
	"base": {"layer": "places", "sign": "flag", "name": "Base", "rank": 3},
	"town": {"layer": "places", "sign": "town", "name": "Town", "rank": 3},
	"hamlet": {"layer": "places", "sign": "village", "name": "Village", "rank": 2},
	"post": {"layer": "places", "sign": "tower", "name": "Post", "rank": 2},
	"lodge": {"layer": "places", "sign": "house", "name": "Lodge", "rank": 2},
	"citadel": {"layer": "places", "sign": "ruin", "name": "Ancient place", "rank": 3, "rare": true},
	"peak": {"layer": "nature", "sign": "peak", "name": "Mountains", "rank": 3},
	"lake": {"layer": "nature", "sign": "water", "name": "Water", "rank": 3},
	"wood": {"layer": "nature", "sign": "tree", "name": "Forest", "rank": 1},
	"well": {"layer": "nature", "sign": "well", "name": "Well", "rank": 0},
	"camp": {"layer": "nature", "sign": "tent", "name": "Shepherds' camp", "rank": 1},
	"stones": {"layer": "nature", "sign": "stones", "name": "Tall stones", "rank": 1, "rare": true},
	"ruin": {"layer": "nature", "sign": "ruin", "name": "Ruin", "rank": 1, "rare": true},
	"drinking": {"layer": "nature", "sign": "water", "name": "Where animals drink", "rank": 0},
	"bed": {"layer": "nature", "sign": "tree", "name": "Where animals lie", "rank": 0},
	"den": {"layer": "nature", "sign": "stones", "name": "Den", "rank": 1},
	"market": {"layer": "services", "sign": "basket", "name": "Market", "rank": 1},
	"rest": {"layer": "services", "sign": "bed", "name": "A bed for the night", "rank": 0},
	"fishing": {"layer": "services", "sign": "fish", "name": "Fishing", "rank": 1},
	"land": {"layer": "services", "sign": "field", "name": "Your land", "rank": 1},
	"race": {"layer": "services", "sign": "race", "name": "Horse race", "rank": 1},
	"horse": {"layer": "rides", "sign": "horse", "name": "Horse", "rank": 0},
	"car": {"layer": "rides", "sign": "car", "name": "Car", "rank": 0},
	"eagle": {"layer": "rides", "sign": "eagle", "name": "Eagle", "rank": 0},
	"boat": {"layer": "rides", "sign": "boat", "name": "Boat", "rank": 0},
	"mission": {"layer": "story", "sign": "mission", "name": "Mission", "rank": 3},
	"told": {"layer": "story", "sign": "enemy", "name": "Reported post", "rank": 0},
	"friend": {"layer": "people", "sign": "friend", "name": "Friend", "rank": 3},
	"their_mark": {"layer": "people", "sign": "mark", "name": "Friend's mark", "rank": 2},
}
const LAYERS := [["places", "Places"], ["nature", "Nature"], ["services", "Services"], ["story", "Story"], ["people", "Friends"], ["rides", "Rides"]]
const MOST := 400

var all := {}                   ## id -> {id, kind, at, name, about, side, secret, owner}


## Adds a mark, or moves and renames the one with this id. False when it
## makes no sense: no id, no such kind, not on the map, too many.
func put(id: String, kind: String, at: Vector2, called := "", more := {}) -> bool:
	if id == "" or not KINDS.has(kind) or not MapSpace.on_map(at) or (all.size() >= MOST and not all.has(id)):
		return false
	var m := {"id": id, "kind": kind, "at": at, "name": called if called != "" else str(KINDS[kind].name), "about": "", "side": "", "secret": true, "owner": ""}
	m.merge(more, true)
	if all.get(id) != m:
		all[id] = m
		changed.emit()
	return true


func take(id: String) -> bool:
	if not all.erase(id):
		return false
	changed.emit()
	return true


## Takes away those of `kinds` whose id is not in `keep`: rides sold, friends gone.
func only(kinds: Array, keep: Array) -> void:
	for id: String in all.keys():
		if all[id].kind in kinds and not id in keep:
			take(id)


static func layer_of(m: Dictionary) -> String:
	return KINDS[m.kind].layer


static func rank(m: Dictionary) -> int:
	return int(m.get("rank", KINDS[m.kind].rank))


static func rare(m: Dictionary) -> bool:
	return KINDS[m.kind].get("rare", false)


## Those of the layers in `on`, without what is not discovered yet.
func shown(on: Array, seen: MapExplored) -> Array:
	return all.values().filter(func(m: Dictionary) -> bool: return layer_of(m) in on and known(m, seen))


## Whether the player may know of it: rides, friends and missions always,
## a place once it has been found.
static func known(m: Dictionary, seen: MapExplored) -> bool:
	return not m.secret or seen == null or seen.has_found(m.id)


## Known marks whose name or sort holds `text`, those that begin with it
## first. The words are looked for in the player's language and in English.
func search(text: String, seen: MapExplored, most := 8) -> Array:
	var t := text.strip_edges().to_lower()
	if t == "":
		return []
	var first := []
	var then := []
	for m: Dictionary in all.values():
		if not known(m, seen):
			continue
		var words := [str(m.name).to_lower(), Lang.words(str(m.name)).to_lower(), str(KINDS[m.kind].name).to_lower(), Lang.words(str(KINDS[m.kind].name)).to_lower()]
		if words[0].begins_with(t) or words[1].begins_with(t):
			first.append(m)
		elif words.any(func(w: String) -> bool: return w.contains(t)):
			then.append(m)
	return (first + then).slice(0, most)


## The one nearest `at` within `reach` metres; {} when there is none.
func nearest(at: Vector2, reach: float, among: Array) -> Dictionary:
	var best := {}
	var d := reach
	for m: Dictionary in among:
		if at.distance_to(m.at) < d:
			d = at.distance_to(m.at)
			best = m
	return best

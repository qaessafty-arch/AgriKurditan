class_name HomesteadActs
extends RefCounted
## Every deed that changes the land (F71, F74), in one place: whether it may
## be done, and doing it. The player's own hands use it alone; in co-op the
## host puts friends' deeds through the same rules (HomesteadNet).

## deed -> what it takes, each of a known kind (clean).
const TAKES := {
	"claim": [], "place": ["kind", "x", "z", "turn", "id"], "build": ["id"], "down": ["id"], "move": ["id", "x", "z", "turn"],
	"sow": ["id", "crop"], "reap": ["id"], "water": ["id"], "tend": [], "graze": [], "cook": [],
	"gather": ["good", "x", "z"], "animal": ["stock"], "trade": ["trade"], "fish": [],
}
## Those that take the hands a while.
const WORKED := ["build", "sow", "reap", "water", "tend", "cook", "gather", "fish"]
const FOUND := {"wood": {"wood": 6}, "stone": {"stone": 5}}   ## what a tree or a rock gives

var land: Homestead


func _init(p_land: Homestead) -> void:
	land = p_land


## A deed as it came from another machine, its parts checked and of the right
## type; null when any of it makes no sense.
static func clean(deed: Variant, given: Variant) -> Variant:
	if typeof(deed) != TYPE_STRING or not TAKES.has(deed) or typeof(given) != TYPE_ARRAY or (given as Array).size() != (TAKES[deed] as Array).size():
		return null
	var out := []
	for i in (given as Array).size():
		var v: Variant = given[i]
		var words := typeof(v) == TYPE_STRING
		var number: bool = typeof(v) in [TYPE_INT, TYPE_FLOAT] and is_finite(float(v))
		var fine := false
		match str(TAKES[deed][i]):
			"kind": fine = words and HomesteadRules.BUILDS.has(v)
			"crop": fine = words and HomesteadRules.CROPS.has(v)
			"good": fine = words and FOUND.has(v)
			"stock": fine = words and HomesteadRules.STOCK.has(v)
			"trade": fine = typeof(v) == TYPE_INT and int(v) >= 0 and int(v) < HomesteadRules.TRADES.size()
			"id": fine = typeof(v) == TYPE_INT and int(v) >= 0 and int(v) < 1 << 30
			"turn": fine = number and absf(float(v)) <= 7.0
			"x", "z": fine = number and absf(float(v)) <= RojanTerrain.HALF
		if not fine:
			return null
		out.append(v)
	return out


## Why `deed` cannot be done now, or "".
func refusal(deed: String, given: Array) -> String:
	if deed == "claim":
		return "This ground is taken" if land.claimed else ""
	if deed == "fish":
		return ""                  # the lake is everyone's
	if not land.claimed:
		return "Take this land first"
	var t := {}
	if deed != "place" and TAKES[deed].has("id"):
		var i := land.index_of(given[0])
		if i < 0:
			return "It is not there any more"
		t = land.things[i]
	match deed:
		"place":
			if land.index_of(given[4]) >= 0:
				return "It is there already"
			return HomesteadRules.refusal(given[0], Vector2(given[1], given[2]), given[3], land.things, land.height, land.road)
		"build":
			if land.whole(t):
				return "It is finished"
			var cost := HomesteadRules.share(t.kind, t.done)
			if not HomesteadRules.affords(land.goods, cost):
				return "This needs %s. Cut trees, break rocks or barter" % HomesteadRules.words(cost)
		"down":
			if t.kind == "fold" and land.whole(t) and land.stock.sheep + land.stock.goat > (land.count("fold") - 1) * HomesteadRules.FLOCK:
				return "The animals have nowhere else to go"
		"move":
			if t.kind == "field" and t.crop != "":
				return "Something grows here already"
			var others := land.things.filter(func(o: Dictionary) -> bool: return not is_same(o, t))
			return HomesteadRules.refusal(t.kind, Vector2(given[1], given[2]), given[3], others, land.height, land.road)
		"sow", "reap", "water":
			if t.kind != "field" or not land.whole(t):
				return "It is not a field yet"
			return _field_refusal(deed, given, t)
		"tend":
			if land.stock.sheep + land.stock.goat == 0:
				return "The fold is empty. Barter for sheep and goats on your land's page"
			if land.tended == int(Campaign.world.day):
				return "They have been seen to today"
			var feed := {} if land.grazed == int(Campaign.world.day) else HomesteadRules.fodder(land.stock)
			if not HomesteadRules.affords(land.goods, feed):
				return "They need %s" % HomesteadRules.words(feed)
		"graze":
			if land.stock.sheep + land.stock.goat == 0:
				return "The fold is empty. Barter for sheep and goats on your land's page"
			if land.grazed == int(Campaign.world.day):
				return "They have grazed today"
		"cook":
			if not land.things.any(func(o: Dictionary) -> bool: return (o.kind in HomesteadRules.HOUSES or o.kind == "fire") and land.whole(o)):
				return "Build a house or a hearth first"
			if not HomesteadRules.affords(land.goods, HomesteadRules.MEAL):
				return "You need %s" % HomesteadRules.words(HomesteadRules.MEAL)
		"animal":
			if land.stock.sheep + land.stock.goat >= land.count("fold") * HomesteadRules.FLOCK:
				return "Needs room in a fold"
			if not HomesteadRules.affords(land.goods, HomesteadRules.STOCK[given[0]].price):
				return "You need %s" % HomesteadRules.words(HomesteadRules.STOCK[given[0]].price)
		"trade":
			if not HomesteadRules.affords(land.goods, HomesteadRules.TRADES[given[0]][0]):
				return "You need %s" % HomesteadRules.words(HomesteadRules.TRADES[given[0]][0])
	return ""


func _field_refusal(deed: String, given: Array, t: Dictionary) -> String:
	match deed:
		"sow":
			if t.crop != "":
				return "Something grows here already"
			if not HomesteadRules.affords(land.goods, {given[1]: HomesteadRules.SEED}):
				return "You have no seed for that"
		"reap":
			if not HomesteadRules.ripe(t):
				return "It is not ripe yet"
		"water":
			if t.crop == "" or HomesteadRules.ripe(t):
				return "It needs no water"
			if float(t.wet) > 0.0:
				return "The ground is wet. %d hours to go" % ceili(float(HomesteadRules.CROPS[t.crop].hours) - float(t.grown))
			if land.count("well") == 0:
				return "There is no water here. Build a well, or wait for rain"
	return ""


## Does it, if it may be done. {ok, say, sound}: what to tell who did it.
func carry_out(deed: String, given: Array) -> Dictionary:
	var no := refusal(deed, given)
	if no != "":
		return {"ok": false, "say": no, "sound": &""}
	var said := ""
	var sound := &""
	var i := land.index_of(given[0]) if deed != "place" and TAKES[deed].has("id") else -1
	match deed:
		"claim":
			land.claim()
			said = "This ground is yours now. Plan what to build on it"
		"place":
			land.put_down(given[0], Vector2(given[1], given[2]), given[3], given[4])
			said = "Marked out. Now build it, one turn at a time"
		"down":
			land.take_away(i)
		"move":
			land.shift(i, Vector2(given[1], given[2]), given[3])
		"build":
			var t := land.things[i]
			HomesteadRules.pay(land.goods, HomesteadRules.share(t.kind, t.done))
			t.done = int(t.done) + 1
			land.raise(i)
			var b: Dictionary = HomesteadRules.BUILDS[t.kind]
			if land.whole(t):
				sound = &"unlock"
			said = "%s finished" % b.name if land.whole(t) else "%s: %d of %d" % [b.name, t.done, int(b.work)]
		"sow":
			HomesteadRules.pay(land.goods, {given[1]: HomesteadRules.SEED})
			land.things[i].crop = given[1]
			land.things[i].grown = 0.0
			said = "Sown. It grows twice as fast on wet ground"
		"reap":
			var got := {land.things[i].crop: HomesteadRules.CROPS[land.things[i].crop].gives}
			HomesteadRules.gain(land.goods, got)
			land.things[i].crop = ""
			land.things[i].grown = 0.0
			sound = &"pickup"
			said = "+%s" % HomesteadRules.words(got)
		"water":
			land.things[i].wet = HomesteadRules.WATERED
		"tend":
			var out: bool = land.grazed == int(Campaign.world.day)
			if not out:
				HomesteadRules.pay(land.goods, HomesteadRules.fodder(land.stock))
			var got := HomesteadRules.tended(land.stock, out)
			HomesteadRules.gain(land.goods, got)
			land.tended = int(Campaign.world.day)
			said = "+%s" % HomesteadRules.words(got)
		"graze":
			land.grazed = int(Campaign.world.day)
			land.days = mini(land.days + 1, HomesteadRules.RAISE)
			said = "Fed on fresh grass: they need no fodder today, and give twice as much"
			var born := HomesteadRules.young(land.stock, land.days, land.count("fold") * HomesteadRules.FLOCK)
			if born != "":
				land.days = 0
				land.stock[born] = int(land.stock[born]) + 1
				land.herd.refresh()
				sound = &"unlock"
				said = "A kid was born in your fold" if born == "goat" else "A lamb was born in your fold"
		"cook":
			HomesteadRules.pay(land.goods, HomesteadRules.MEAL)
			said = "A hot meal from your own fields"
		"gather":
			HomesteadRules.gain(land.goods, FOUND[given[0]])
			said = "+%s" % HomesteadRules.words(FOUND[given[0]])
		"fish":
			HomesteadRules.gain(land.goods, {"fish": 1})
		"animal":
			HomesteadRules.pay(land.goods, HomesteadRules.STOCK[given[0]].price)
			land.stock[given[0]] = int(land.stock[given[0]]) + 1
			land.herd.refresh()
		"trade":
			HomesteadRules.pay(land.goods, HomesteadRules.TRADES[given[0]][0])
			HomesteadRules.gain(land.goods, HomesteadRules.TRADES[given[0]][1])
	if deed in ["sow", "reap", "water"]:
		land.show_crop(i)
		land.chores.freshen()
	if deed == "gather":
		land.changed.emit()       # too often for the disk; the save's own minute will do
	else:
		land.keep()
	return {"ok": true, "say": said, "sound": sound}

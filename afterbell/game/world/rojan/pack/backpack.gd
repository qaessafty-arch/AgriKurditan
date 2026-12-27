class_name Backpack
extends RefCounted
## The backpack's contents and rules, with nothing of the scene in them:
## places holding a number of one thing, a weight that may not pass what the
## pack holds, and a check of everything read from a save. RojanPack carries
## it in the world; the page (BackpackPanel) only asks.

const PLACES := 30           ## the most places
const HEAVY := 0.8           ## from this share of the room on, running tires more

var level := 0
var places: Array[Dictionary] = []     ## {id, n, keep}


static func fresh() -> Backpack:
	var b := Backpack.new()
	for id: String in PackItems.START:
		b.add(id, PackItems.START[id])
	return b


func room() -> float:
	return float(PackItems.PACKS[level][1])


func weight() -> float:
	var w := 0.0
	for p in places:
		w += PackItems.weight(p.id, p.n)
	return w


func share() -> float:
	return weight() / room()


## 0 while the pack is light, up to 1 when it is full.
func burden() -> float:
	return clampf((share() - HEAVY) / (1.0 - HEAVY), 0.0, 1.0)


func count(id: String) -> int:
	var n := 0
	for p in places:
		if p.id == id:
			n += int(p.n)
	return n


## How many more of `id` could go in.
func fits(id: String) -> int:
	if not PackItems.has(id):
		return 0
	var stack := int(PackItems.ALL[id].stack)
	var space := (PLACES - places.size()) * stack
	for p in places:
		if p.id == id:
			space += stack - int(p.n)
	return clampi(floori((room() - weight()) / PackItems.weight(id) + 0.0001), 0, space)


## Puts in as many as fit; how many did.
func add(id: String, n: int) -> int:
	var put := mini(maxi(n, 0), fits(id))
	var left := put
	if left <= 0:
		return 0
	var stack := int(PackItems.ALL[id].stack)
	for p in places:
		if p.id == id and left > 0:
			var here := mini(left, stack - int(p.n))
			p.n = int(p.n) + here
			left -= here
	while left > 0:
		var here := mini(left, stack)
		places.append({"id": id, "n": here, "keep": false})
		left -= here
	return put


## Takes out up to n, the fullest places last; how many came out.
func take(id: String, n: int) -> int:
	var out := 0
	for i in range(places.size() - 1, -1, -1):
		if places[i].id == id and out < n:
			out += take_from(i, n - out)
	return out


func take_from(i: int, n: int) -> int:
	if i < 0 or i >= places.size() or n <= 0:
		return 0
	var out := mini(n, int(places[i].n))
	places[i].n = int(places[i].n) - out
	if int(places[i].n) <= 0:
		places.remove_at(i)
	return out


## Half of one place into a place of its own.
func split(i: int) -> bool:
	if i < 0 or i >= places.size() or int(places[i].n) < 2 or places.size() >= PLACES:
		return false
	var half := int(places[i].n) / 2
	places[i].n = int(places[i].n) - half
	places.insert(i + 1, {"id": places[i].id, "n": half, "keep": places[i].keep})
	return true


## Drags one place onto another: the same thing is put together, else they
## change places. `to` past the end moves it last.
func move(from: int, to: int) -> bool:
	if from < 0 or from >= places.size() or to < 0 or from == to:
		return false
	var a := places[from]
	if to >= places.size():
		places.remove_at(from)
		places.append(a)
		return true
	var b := places[to]
	var free := int(PackItems.ALL[b.id].stack) - int(b.n)
	if a.id == b.id and free > 0:
		var n := mini(free, int(a.n))
		b.n = int(b.n) + n
		take_from(from, n)
	else:
		places[from] = b
		places[to] = a
	return true


func set_keep(i: int, on: bool) -> void:
	if i >= 0 and i < places.size():
		places[i].keep = on


## The same things together, in the order of PackItems.ORDER.
func sort() -> void:
	var held := {}
	var keep := {}
	for p in places:
		held[p.id] = int(held.get(p.id, 0)) + int(p.n)
		keep[p.id] = bool(keep.get(p.id, false)) or bool(p.keep)
	places.clear()
	for id: String in PackItems.ORDER:
		var n := int(held.get(id, 0))
		while n > 0:
			var here := mini(n, int(PackItems.ALL[id].stack))
			places.append({"id": id, "n": here, "keep": keep[id]})
			n -= here


# --- what the guns ask (Firearm.pouch) ---------------------------------------

func rounds_for(gun: String) -> int:
	return count(str(PackItems.FEEDS.get(gun, "")))


func draw_rounds(gun: String, n: int) -> int:
	return take(str(PackItems.FEEDS.get(gun, "")), n)


# --- the save ----------------------------------------------------------------

func to_dict() -> Dictionary:
	return {"level": level, "places": places.map(func(p: Dictionary) -> Array: return [p.id, p.n, p.keep])}


## A checked raw backpack (untrusted), or null. {} is a save from before there
## was one: that player gets what everyone starts with.
static func parse(v: Variant) -> Variant:
	if typeof(v) != TYPE_DICTIONARY:
		return null
	if v.is_empty():
		return Backpack.fresh().to_dict()
	var l: Variant = v.get("level")
	var raw: Variant = v.get("places")
	if not _whole(l, 0, PackItems.PACKS.size() - 1) or typeof(raw) != TYPE_ARRAY or (raw as Array).size() > PLACES:
		return null
	var b := Backpack.new()
	b.level = int(l)
	for p: Variant in raw:
		if typeof(p) != TYPE_ARRAY or (p as Array).size() != 3 or typeof(p[0]) != TYPE_STRING or not PackItems.has(p[0]) \
				or typeof(p[2]) != TYPE_BOOL or not _whole(p[1], 1, int(PackItems.ALL[p[0]].stack)):
			return null
		b.places.append({"id": p[0], "n": int(p[1]), "keep": p[2]})
	return null if b.weight() > b.room() + 0.01 else b.to_dict()


static func _whole(v: Variant, lo: int, hi: int) -> bool:
	return typeof(v) in [TYPE_INT, TYPE_FLOAT] and is_finite(float(v)) and float(v) == floorf(float(v)) and float(v) >= lo and float(v) <= hi


func from_dict(d: Dictionary) -> void:
	level = int(d.level)
	places.clear()
	for p: Array in d.places:
		places.append({"id": p[0], "n": int(p[1]), "keep": p[2]})

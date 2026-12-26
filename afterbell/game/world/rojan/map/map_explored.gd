class_name MapExplored
extends RefCounted
## What the player has seen of the country (F78): squares of CELL metres,
## and the places found. The map draws mist over the rest, and a place that
## has not been found is not on it. Kept in RojanSave; each player's own.

signal found(id: String)

const HEARD := "?"           ## before the id of a place only heard of, in the save
const N := 64
const CELL := RojanTerrain.SIZE / N
const FOUND_AT := 60.0          ## metres past a place's edge
const IDS := 200

var places := {}                ## id -> true
var _seen := PackedByteArray()
var _count := 0
var _tex: ImageTexture
var _stale := true


func _init() -> void:
	_seen.resize(N * N)


## Lifts the mist within `r` metres of p. True when there was any.
func reveal(p: Vector2, r: float) -> bool:
	var new := false
	var c := (p + Vector2.ONE * RojanTerrain.HALF) / CELL
	var k := r / CELL
	for j in range(maxi(0, floori(c.y - k)), mini(N, ceili(c.y + k) + 1)):
		for i in range(maxi(0, floori(c.x - k)), mini(N, ceili(c.x + k) + 1)):
			if _seen[j * N + i] == 0 and Vector2(i + 0.5, j + 0.5).distance_to(c) <= k + 0.3:
				_seen[j * N + i] = 1
				_count += 1
				new = true
	_stale = _stale or new
	return new


func is_seen(p: Vector2) -> bool:
	if not MapSpace.on_map(p):
		return false
	var c := ((p + Vector2.ONE * RojanTerrain.HALF) / CELL).floor().clamp(Vector2.ZERO, Vector2.ONE * (N - 1))
	return _seen[int(c.y) * N + int(c.x)] == 1


## A place found; true the first time.
func find(id: String) -> bool:
	if has_been(id) or places.size() >= IDS:
		return false
	places[id] = true
	found.emit(id)
	return true


## On the map, whether by going there or by hearing of it.
func has_found(id: String) -> bool:
	return places.has(id)


func has_been(id: String) -> bool:
	return bool(places.get(id, false))


## Told of a place: it is on the map, and still to be gone to.
func hear(id: String) -> void:
	if not places.has(id) and places.size() < IDS:
		places[id] = false


func share() -> float:
	return float(_count) / (N * N)


## The mist as a picture, 1 seen and 0 not; soft at its edge when filtered.
func texture() -> ImageTexture:
	if _stale or _tex == null:
		_stale = false
		var d := _seen.duplicate()
		for i in d.size():
			d[i] *= 255
		var img := Image.create_from_data(N, N, false, Image.FORMAT_L8, d)
		if _tex:
			_tex.update(img)
		else:
			_tex = ImageTexture.create_from_image(img)
	return _tex


func to_dict() -> Dictionary:
	var bits := PackedByteArray()
	bits.resize(N * N / 8)
	for i in _seen.size():
		if _seen[i]:
			bits[i >> 3] |= 1 << (i & 7)
	return {"seen": bits.hex_encode(), "places": places.keys().map(func(id: String) -> String: return id if places[id] else HEARD + id)}


func from_dict(d: Dictionary) -> void:
	places.clear()
	_seen.fill(0)
	_count = 0
	_stale = true
	for id: String in d.get("places", []):
		places[id.trim_prefix(HEARD)] = not id.begins_with(HEARD)
	var bits := str(d.get("seen", "")).hex_decode()
	for i in _seen.size() if bits.size() == N * N / 8 else 0:
		_seen[i] = (bits[i >> 3] >> (i & 7)) & 1
		_count += _seen[i]


## The save's field, checked: {} from before there was one, null when wrong.
static func parse(v: Variant) -> Variant:
	if typeof(v) != TYPE_DICTIONARY:
		return null
	if (v as Dictionary).is_empty():
		return {}
	var s: Variant = v.get("seen")
	var p: Variant = v.get("places")
	if typeof(s) != TYPE_STRING or (s as String).length() != N * N / 4 or not (s as String).is_valid_hex_number() or typeof(p) != TYPE_ARRAY or (p as Array).size() > IDS:
		return null
	for id: Variant in p:
		if typeof(id) != TYPE_STRING or (id as String).length() > 40:
			return null
	return {"seen": s, "places": (p as Array).duplicate()}

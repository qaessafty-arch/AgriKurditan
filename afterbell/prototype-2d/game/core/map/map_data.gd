class_name MapData
extends RefCounted
## A world area loaded from data/maps/<id>.json.
##
## Terrain is an ASCII grid (one character per 64 px cell, mapped through
## `legend`), which keeps maps reviewable in diffs and editable without the
## Godot editor. Objects (buildings, props, spawns) are listed with tile
## coordinates. This class is pure data + queries; WorldBuilder turns it into
## nodes. Nothing here touches the scene tree, so it is fully unit-testable.

const TILE := 64
const BASE_TERRAIN := "grass"

var id: String = ""
var display_name_key: String = ""
var width: int = 0
var height: int = 0
var legend: Dictionary = {}          # char -> terrain name
var terrain_names: PackedStringArray = []  # terrain id -> name (0 = base)
var cells: PackedByteArray = []      # terrain id per cell
var objects: Array = []
var spawns: Dictionary = {}          # name -> Vector2 (tiles)
var errors: PackedStringArray = []


static func load_file(path: String) -> MapData:
	var m := MapData.new()
	var f := FileAccess.open(path, FileAccess.READ)
	if f == null:
		m.errors.append("cannot open " + path)
		return m
	var parsed: Variant = JSON.parse_string(f.get_as_text())
	if typeof(parsed) != TYPE_DICTIONARY:
		m.errors.append("invalid JSON in " + path)
		return m
	m.parse(parsed)
	return m


## Parses a map dictionary; problems are collected in `errors` instead of
## crashing so tools and tests can report every issue at once.
func parse(d: Dictionary) -> void:
	id = str(d.get("id", ""))
	display_name_key = str(d.get("name", id))
	var rows: Array = d.get("terrain", [])
	legend = d.get("legend", {})
	height = rows.size()
	width = 0 if rows.is_empty() else str(rows[0]).length()
	if width == 0 or height == 0:
		errors.append("empty terrain grid")
		return
	terrain_names = PackedStringArray([BASE_TERRAIN])
	for ch: String in legend:
		var tname := str(legend[ch])
		if not terrain_names.has(tname):
			terrain_names.append(tname)
	cells.resize(width * height)
	for y in height:
		var row := str(rows[y])
		if row.length() != width:
			errors.append("row %d has length %d, expected %d" % [y, row.length(), width])
		for x in width:
			var ch := row[x] if x < row.length() else "."
			var tname: String = legend.get(ch, "")
			if tname == "":
				errors.append("unknown terrain char '%s' at %d,%d" % [ch, x, y])
				tname = BASE_TERRAIN
			cells[y * width + x] = terrain_names.find(tname)
	objects = d.get("objects", [])
	for sname: String in d.get("spawns", {}):
		var p: Array = d["spawns"][sname]
		spawns[sname] = Vector2(float(p[0]), float(p[1]))


func is_valid() -> bool:
	return errors.is_empty()


func in_bounds(x: int, y: int) -> bool:
	return x >= 0 and y >= 0 and x < width and y < height


func terrain_at(x: int, y: int) -> String:
	if not in_bounds(x, y):
		return ""
	return terrain_names[cells[y * width + x]]


func terrain_id(tname: String) -> int:
	return terrain_names.find(tname)


## Dual-grid corner mask for the display tile whose top-left corner is the
## centre of cell (dx-1, dy-1). Bit 0 = TL, 1 = TR, 2 = BL, 3 = BR.
## Out-of-bounds cells are treated as their nearest in-bounds neighbour so
## terrain runs cleanly off the map edge.
func corner_mask(terrain: int, dx: int, dy: int) -> int:
	var m := 0
	if _cell_is(terrain, dx - 1, dy - 1):
		m |= 1
	if _cell_is(terrain, dx, dy - 1):
		m |= 2
	if _cell_is(terrain, dx - 1, dy):
		m |= 4
	if _cell_is(terrain, dx, dy):
		m |= 8
	return m


func _cell_is(terrain: int, x: int, y: int) -> bool:
	x = clampi(x, 0, width - 1)
	y = clampi(y, 0, height - 1)
	return cells[y * width + x] == terrain


## Merges blocked cells into as few rectangles as possible (greedy: extend
## right, then down). Returns rects in cell units.
func blocked_rects(blocking: PackedStringArray) -> Array[Rect2i]:
	var ids: Array[int] = []
	for n in blocking:
		var i := terrain_id(n)
		if i >= 0:
			ids.append(i)
	var used := PackedByteArray()
	used.resize(width * height)
	var out: Array[Rect2i] = []
	if ids.is_empty():
		return out
	for y in height:
		for x in width:
			var i := y * width + x
			if used[i] or not ids.has(cells[i]):
				continue
			var w := 1
			while x + w < width and not used[i + w] and ids.has(cells[i + w]):
				w += 1
			var h := 1
			var grow := true
			while grow and y + h < height:
				for k in w:
					var j := (y + h) * width + x + k
					if used[j] or not ids.has(cells[j]):
						grow = false
						break
				if grow:
					h += 1
			for yy in h:
				for xx in w:
					used[(y + yy) * width + x + xx] = 1
			out.append(Rect2i(x, y, w, h))
	return out


func pixel_size() -> Vector2:
	return Vector2(width * TILE, height * TILE)


func spawn_point(spawn_name: String = "default") -> Vector2:
	var t: Vector2 = spawns.get(spawn_name, Vector2(width / 2.0, height / 2.0))
	return t * TILE

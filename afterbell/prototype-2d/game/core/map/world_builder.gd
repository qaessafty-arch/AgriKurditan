class_name WorldBuilder
extends RefCounted
## Turns a MapData into scene nodes:
##
##   Ground (z -10): base grass TileMapLayer, decal layer, one dual-grid
##                   overlay TileMapLayer per terrain present in the map
##   Entities (y-sorted): buildings, props, gates ... characters go here too
##   Bounds: static walls around the map edge and blocking terrain
##
## Everything comes from data; the builder holds no level-specific logic.

const T := MapData.TILE
const DECAL_DENSITY := {"low": 0.0, "medium": 0.07, "high": 0.12}

var map: MapData
var quality: String = "medium"
var tileset: TileSet
var source_ids: Dictionary = {}   # "base" | "decals" | terrain name -> source id
var buildings: Array[Building] = []
var gates: Array[Gate] = []
var interactables: Array[Interactable] = []


func _init(map_data: MapData) -> void:
	map = map_data


## Builds the world under `root`. Returns the y-sorted entity container.
func build(root: Node2D) -> Node2D:
	_build_tileset()
	var ground := Node2D.new()
	ground.name = "Ground"
	ground.z_index = -10
	root.add_child(ground)
	_build_base(ground)
	_build_overlays(ground)

	var entities := Node2D.new()
	entities.name = "Entities"
	entities.y_sort_enabled = true
	root.add_child(entities)
	for obj: Dictionary in map.objects:
		_spawn_object(entities, obj)

	_build_bounds(root)
	return entities


func _build_tileset() -> void:
	tileset = TileSet.new()
	tileset.tile_size = Vector2i(T, T)
	var layout: Dictionary = Assets.terrain_layout
	var base: Dictionary = layout["base"]
	source_ids["base"] = _add_atlas(Assets.terrain_texture(base["texture"]), int(base["period"]), int(base["period"]))
	var dec: Dictionary = layout["decals"]
	source_ids["decals"] = _add_atlas(Assets.terrain_texture(dec["texture"]), int(dec["count"]), 1)
	for tname: String in layout["overlay_order"]:
		var info: Dictionary = layout["overlays"][tname]
		var p := int(info["period"])
		source_ids[tname] = _add_atlas(Assets.terrain_texture(info["texture"]), p * p, 16)


func _add_atlas(tex: Texture2D, cols: int, rows: int) -> int:
	var src := TileSetAtlasSource.new()
	src.texture = tex
	src.texture_region_size = Vector2i(T, T)
	for y in rows:
		for x in cols:
			src.create_tile(Vector2i(x, y))
	return tileset.add_source(src)


func _new_layer(parent: Node, layer_name: String) -> TileMapLayer:
	var l := TileMapLayer.new()
	l.name = layer_name
	l.tile_set = tileset
	parent.add_child(l)
	return l


func _build_base(ground: Node2D) -> void:
	var base := _new_layer(ground, "Grass")
	var period := int(Assets.terrain_layout["base"]["period"])
	var sid: int = source_ids["base"]
	for y in map.height:
		for x in map.width:
			base.set_cell(Vector2i(x, y), sid, Vector2i(posmod(x, period), posmod(y, period)))
	var density: float = DECAL_DENSITY.get(quality, 0.07)
	if density <= 0.0:
		return
	var decals := _new_layer(ground, "Decals")
	var rng := RandomNumberGenerator.new()
	rng.seed = hash(map.id)
	var count := int(Assets.terrain_layout["decals"]["count"])
	for y in map.height:
		for x in map.width:
			if map.terrain_at(x, y) == MapData.BASE_TERRAIN and rng.randf() < density:
				decals.set_cell(Vector2i(x, y), source_ids["decals"], Vector2i(rng.randi() % count, 0))


func _build_overlays(ground: Node2D) -> void:
	var layout: Dictionary = Assets.terrain_layout
	for tname: String in layout["overlay_order"]:
		var tid := map.terrain_id(tname)
		if tid < 0:
			continue
		var p := int(layout["overlays"][tname]["period"])
		var layer := _new_layer(ground, tname.to_pascal_case())
		layer.position = Vector2(-T / 2.0, -T / 2.0)  # dual grid: half a tile off
		var sid: int = source_ids[tname]
		for dy in map.height + 1:
			for dx in map.width + 1:
				var mask := map.corner_mask(tid, dx, dy)
				if mask == 0:
					continue
				var col := posmod(dy, p) * p + posmod(dx, p)
				layer.set_cell(Vector2i(dx, dy), sid, Vector2i(col, mask))


# ---------------------------------------------------------------------------
# Objects
# ---------------------------------------------------------------------------
func _spawn_object(parent: Node2D, obj: Dictionary) -> void:
	var type := str(obj.get("type", ""))
	if type == "building":
		var bid := str(obj["id"])
		if not Assets.buildings.has(bid):
			push_error("Unknown building " + bid)
			return
		var spec: Dictionary = Assets.buildings[bid]
		var b := Building.create(bid, spec)
		var at: Array = obj["at"]
		b.position = Vector2(float(at[0]) * T, (float(at[1]) + float(spec["d"])) * T)
		parent.add_child(b)
		buildings.append(b)
		return
	for pos in _positions(obj):
		var node: Node2D
		if type == "gate":
			var g := Gate.create_gate(bool(obj.get("open", false)))
			gates.append(g)
			interactables.append(g.interactable)
			node = g
		else:
			if not Assets.props_layout.has(type):
				push_error("Unknown prop type " + type)
				return
			node = Prop.create(type)
			_attach_interaction(node, type, obj)
		node.position = pos
		parent.add_child(node)


## Expands an object entry into world positions: `at`, `run` (fences) or
## `line` with a `step` (rows of trees, lamps ...).
func _positions(obj: Dictionary) -> Array[Vector2]:
	var out: Array[Vector2] = []
	if obj.has("at"):
		var a: Array = obj["at"]
		out.append(Vector2(float(a[0]), float(a[1])) * T)
	elif obj.has("run"):
		var r: Array = obj["run"]
		if str(obj["type"]).ends_with("_v"):
			for j in range(int(r[1]), int(r[2]) + 1):
				out.append(Vector2(float(r[0]) * T, (j + 1) * T))
		else:
			for i in range(int(r[0]), int(r[2]) + 1):
				out.append(Vector2((i + 0.5) * T, float(r[1]) * T))
	elif obj.has("line"):
		var l: Array = obj["line"]
		var a := Vector2(l[0], l[1])
		var b := Vector2(l[2], l[3])
		var step := float(obj.get("step", 2.0))
		var n := maxi(1, int(a.distance_to(b) / step))
		for k in n + 1:
			out.append(a.lerp(b, float(k) / n) * T)
	return out


func _attach_interaction(node: Node2D, type: String, obj: Dictionary) -> void:
	var data: Dictionary = Assets.props_data.get(type, {})
	if not data.has("interaction"):
		return
	var info: Dictionary = data["interaction"]
	var it: Interactable
	match str(info["kind"]):
		"seat":
			var seat := SeatInteractable.new()
			for s: Array in info["seats"]:
				seat.seats.append(Vector2(s[0], s[1]))
			seat.facing = Vector2.DOWN if info.get("facing", "down") == "down" else Vector2.UP
			it = seat
		"read":
			var r := ReadInteractable.new()
			r.title_key = str(obj.get("title", ""))
			r.body_key = str(obj.get("text", ""))
			it = r
		_:
			push_warning("Unhandled interaction kind %s" % info["kind"])
			return
	it.name = "Interactable"
	it.prompt_key = info["prompt"]
	it.icon = info.get("icon", "hand")
	it.set_reach_rect(Prop.rect_from(info["reach"]))
	node.add_child(it)
	interactables.append(it)


func _build_bounds(root: Node2D) -> void:
	var body := StaticBody2D.new()
	body.name = "Bounds"
	root.add_child(body)
	var size := map.pixel_size()
	var edges := [
		[Vector2(0, 0), Vector2(size.x, 0)],
		[Vector2(size.x, 0), Vector2(size.x, size.y)],
		[Vector2(size.x, size.y), Vector2(0, size.y)],
		[Vector2(0, size.y), Vector2(0, 0)],
	]
	for e: Array in edges:
		var seg := SegmentShape2D.new()
		seg.a = e[0]
		seg.b = e[1]
		var cs := CollisionShape2D.new()
		cs.shape = seg
		body.add_child(cs)
	var blocking := PackedStringArray()
	for tname: String in Assets.terrain_layout["overlays"]:
		if Assets.terrain_layout["overlays"][tname].get("blocks", false):
			blocking.append(tname)
	for r in map.blocked_rects(blocking):
		Prop.add_shape(body, {"rect": [r.position.x * T, r.position.y * T, r.size.x * T, r.size.y * T]})


## A 1-pixel-per-cell picture of the map for the minimap and world map.
func minimap_image() -> Image:
	var colors := {
		"grass": Color("6f9a4a"), "path": Color("cbbf9f"), "asphalt": Color("575b66"),
		"dirt": Color("9c7652"), "track": Color("b0583f"), "floor_wood": Color("8c623e"),
	}
	var img := Image.create(map.width, map.height, false, Image.FORMAT_RGBA8)
	for y in map.height:
		for x in map.width:
			img.set_pixel(x, y, colors.get(map.terrain_at(x, y), Color("6f9a4a")))
	for b in buildings:
		var roof := Color("404c60")
		match str(b.spec.get("roof", "slate")):
			"teal":
				roof = Color("2f7f7a")
			"red":
				roof = Color("7a382e")
		var r := Rect2i(Vector2i(b.position / T) + Vector2i(0, -int(b.spec["d"])), Vector2i(int(b.spec["w"]), int(b.spec["d"])))
		img.fill_rect(r.intersection(Rect2i(0, 0, map.width, map.height)), roof)
	return img

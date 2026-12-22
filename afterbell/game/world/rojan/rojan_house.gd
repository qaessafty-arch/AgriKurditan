class_name RojanHouse
extends RefCounted
## Builds Rojan's buildings in code from Poly Haven's scanned surfaces
## (docs/ROJAN.md, Stage 5): no CC0 model of a Kurdish village house
## exists, so the houses are made the way the region's mountain villages
## are built.
##
##  stone    dry-stacked stone walls, a flat earth roof on timber beams
##           whose ends stand out under the roof line, a low parapet, a
##           plank door and small shuttered windows;
##  plaster  the same house with its walls rendered in clay;
##  block    a concrete-block building (the bases and checkpoints);
##  ruin     a stone house fallen in: broken walls, no roof.
##
## Plans (see build): hall, two_room, yard. The rooms have a floor, a hearth,
## a bed and a niche; the doorways are open.
##
## Each building is one MeshInstance3D (one surface per material) plus a
## StaticBody3D of boxes, so a village of twenty costs twenty draws. The
## surfaces are mapped in world space (triplanar), so stone courses run on
## from one wall to the next. The walls go down 2 m below the door sill, a
## plinth that meets sloping ground.

const TEX := "res://assets/rojan/textures/%s/%s_%s_1k.jpg"
## material -> texture, metres per tile
const SURFACES := {
	"stone": ["stacked_stone_wall", 2.2],
	"plaster": ["clay_plaster", 2.5],
	"roof": ["brown_mud_dry", 3.0],
	"wood": ["weathered_planks", 1.6],
	"block": ["concrete_block_wall", 2.4],
	"floor": ["stony_dirt_path", 2.0],
	"flag": ["cliff_side", 5.0],
}
const WALL := 0.5           ## wall thickness
const PLINTH := 2.0         ## walls run this far below the sill
const BEAM_EVERY := 0.65
const WIN_W := 0.6          ## a front window's opening
const WIN_H := 0.7

## The woven floor rugs: two colourways, drawn in code (no textile scan is
## in the project). Plain bands, a border and rows of lozenges, the kind of
## flat-woven rug found across the mountain villages; no one tribe's or
## town's pattern is copied.
const CARPETS := {
	"carpet": [Color(0.46, 0.12, 0.09), Color(0.16, 0.14, 0.27), Color(0.78, 0.68, 0.5), Color(0.62, 0.42, 0.15)],
	"carpet2": [Color(0.2, 0.22, 0.32), Color(0.48, 0.14, 0.1), Color(0.76, 0.66, 0.48), Color(0.33, 0.38, 0.22)],
}
const LIGHT_LAYER := 1 << 9  ## render layer the house lamps light (the houses only)

static var _mats := {}


static func material(key: String) -> StandardMaterial3D:
	if _mats.has(key):
		return _mats[key]
	if CARPETS.has(key):
		_mats[key] = _carpet_material(CARPETS[key])
		return _mats[key]
	var s: Array = SURFACES[key]
	var asset: String = s[0]
	var m := StandardMaterial3D.new()
	m.albedo_texture = load(TEX % [asset, asset, "diff"])
	m.normal_enabled = true
	m.normal_texture = load(TEX % [asset, asset, "nor_gl"])
	var arm: Texture2D = load(TEX % [asset, asset, "arm"])
	m.ao_enabled = true
	m.ao_texture = arm
	m.ao_texture_channel = BaseMaterial3D.TEXTURE_CHANNEL_RED
	m.roughness_texture = arm
	m.roughness_texture_channel = BaseMaterial3D.TEXTURE_CHANNEL_GREEN
	m.roughness = 1.0
	m.uv1_triplanar = true
	m.uv1_world_triplanar = true
	m.uv1_scale = Vector3.ONE / float(s[1])
	m.texture_filter = BaseMaterial3D.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS_ANISOTROPIC
	m.vertex_color_use_as_albedo = true   # each house's own tint and its dirt (_Builder)
	# the photographed wall is red-brown; the mountains' stone is grey-tan
	if key == "stone":
		m.albedo_color = Color(0.92, 1.05, 1.2)
	elif key == "flag":
		m.albedo_color = Color(0.62, 0.74, 0.92)
	_mats[key] = m
	return m


## A wall material in a community's own shade. The shade is on the material:
## a vertex colour cannot go above 1, so it could never make clay paler.
static func tinted(key: String, shade: Color) -> StandardMaterial3D:
	if shade == Color.WHITE:
		return material(key)
	var id := key + shade.to_html(false) + str(shade.b)
	if not _mats.has(id):
		var m: StandardMaterial3D = material(key).duplicate()
		m.albedo_color = m.albedo_color * shade
		_mats[id] = m
	return _mats[id]


const RUG_SEEN := 45.0


## A flat-woven rug's texture: field, border, pale lines and lozenges, in
## four colours [field, border, line, accent]. 64 x 96 texels, one rug.
static func carpet_image(cols: Array) -> Image:
	const W := 64
	const H := 96
	var img := Image.create(W, H, false, Image.FORMAT_RGB8)
	var field: Color = cols[0]
	var border: Color = cols[1]
	var line: Color = cols[2]
	var accent: Color = cols[3]
	for y in H:
		for x in W:
			var edge := mini(mini(x, W - 1 - x), mini(y, H - 1 - y))
			var c := field
			if edge < 6:
				c = border
				if edge == 3 and (x + y) % 4 < 2:
					c = line
			elif edge == 6 or edge == 7:
				c = line
			else:
				# rows of lozenges down the field, each outlined
				var cy := 8 + int((y - 8) / 16) * 16 + 8
				var d := absi(x - W / 2) + absi(y - cy)
				if d < 5:
					c = accent
				elif d < 7:
					c = line
				elif d < 9 and (absi(x - W / 2) % 3 == 0):
					c = border
			# a little unevenness in the dye
			var v := 0.94 + 0.06 * float((x * 7 + y * 13) % 5) / 4.0
			img.set_pixel(x, y, Color(c.r * v, c.g * v, c.b * v))
	img.generate_mipmaps()
	return img


## A community's own rug, by place id: the key `material` knows it by.
static func rug(id: String, cols: Array) -> String:
	var key := "rug_" + id
	if not _mats.has(key):
		_mats[key] = _carpet_material(cols)
	return key


static func _carpet_material(cols: Array) -> StandardMaterial3D:
	var m := StandardMaterial3D.new()
	m.albedo_texture = ImageTexture.create_from_image(carpet_image(cols))
	m.roughness = 1.0
	m.texture_filter = BaseMaterial3D.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS
	return m


## A building: kind (stone, plaster, block, ruin), its footprint (w along
## x, d along z), wall height above the sill, a seed for the details, and a
## plan: "hall" (one room), "two_room" (a partition with a doorway, needs
## d >= 5.5) or "yard" (a walled courtyard in front with a gate). The door
## is on the +z face and stands open; the node's origin is the door sill's
## ground level at the centre. Its meta holds the doorway in local space:
## "door" (the front doorway), "partition" (between two rooms, two_room)
## and "gate" (the yard's gate, yard). `style` is a community's way of
## building (RojanRegions.PLACES); left out, the house is as it always was.
static func build(kind: String, w: float, d: float, h: float, seed_value: int, plan := "hall", style := {}) -> Node3D:
	var rng := RandomNumberGenerator.new()
	rng.seed = seed_value
	var b := _Builder.new()
	b.tint = tint_for(seed_value)
	b.tints = {"stone": style.get("wall", Color.WHITE), "plaster": style.get("clay", Color.WHITE)}
	var wall_key := "plaster" if kind == "plaster" else ("block" if kind == "block" else "stone")
	var ruin := kind == "ruin"
	var hw := w * 0.5
	var hd := d * 0.5
	var bottom := -PLINTH
	var two := plan == "two_room" and not ruin and d >= 5.5
	var yard := plan == "yard" and not ruin
	var px := 0.0
	var door_w := 1.0 if kind != "block" else 1.2
	var door_h := minf(2.0, h - 0.4)
	var door_x := rng.randf_range(-hw + 1.2, hw - 1.2 - door_w) if w > 3.6 else -door_w * 0.5
	var ch := h if not ruin else h * 0.55    # collision height
	var solids: Array = []                   # [centre, size] per collision box
	var stair := Vector3.INF                 # the stair's top tread, if the house has one
	# back and sides
	_wall_run(b, wall_key, Vector3(-hw, 0, -hd), Vector3(hw, 0, -hd), bottom, h, ruin, rng)
	_wall_run(b, wall_key, Vector3(-hw + WALL * 0.5, 0, -hd + WALL), Vector3(-hw + WALL * 0.5, 0, hd - WALL), bottom, h, ruin, rng, true)
	_wall_run(b, wall_key, Vector3(hw - WALL * 0.5, 0, -hd + WALL), Vector3(hw - WALL * 0.5, 0, hd - WALL), bottom, h, ruin, rng, true)
	solids.append([Vector3(0, ch * 0.5, -hd + WALL * 0.5), Vector3(w, ch, WALL)])
	solids.append([Vector3(-hw + WALL * 0.5, ch * 0.5, 0), Vector3(WALL, ch, d)])
	solids.append([Vector3(hw - WALL * 0.5, ch * 0.5, 0), Vector3(WALL, ch, d)])
	# the front, cut round its doorway and its windows: the openings are open
	var fz := hd - WALL * 0.5
	var right := door_x + door_w
	var win_y := h * 0.62
	var ws := float(style.get("window", 1.0))
	var win_at: Array = []     # the windows' x, along the front
	var holes: Array = [[door_x, right, 0.0, door_h]]
	if not ruin:
		var wins := 1 + int(w > 5.0) + int(w > 7.5)
		for i in wins:
			var wx := lerpf(-hw + 0.9, hw - 0.9, (i + 0.5) / float(wins))
			if absf(wx - (door_x + door_w * 0.5)) < 1.1:
				continue
			win_at.append(wx)
			holes.append([wx - WIN_W * ws * 0.5, wx + WIN_W * ws * 0.5, win_y - WIN_H * ws * 0.5, win_y + WIN_H * ws * 0.5])
	_wall_with_holes(b, wall_key, -hw, hw, bottom, h, fz, WALL, holes)
	if ruin:
		solids.append([Vector3(0, ch * 0.5, fz), Vector3(w, ch, WALL)])
	else:
		solids.append([Vector3((-hw + door_x) * 0.5, ch * 0.5, fz), Vector3(door_x + hw, ch, WALL)])
		solids.append([Vector3((right + hw) * 0.5, ch * 0.5, fz), Vector3(hw - right, ch, WALL)])
		solids.append([Vector3(door_x + door_w * 0.5, (door_h + ch) * 0.5, fz), Vector3(door_w, ch - door_h, WALL)])
		# a lintel beam over the doorway, the door's timber, a stone threshold
		b.box("wood", Vector3(door_x + door_w * 0.5, door_h + 0.1, hd + 0.02), Vector3(door_w + 0.5, 0.2, 0.22))
		_door(b, door_x, door_w, door_h, hd)
		b.box("stone", Vector3(door_x + door_w * 0.5, 0.07, hd + 0.25), Vector3(door_w + 0.3, 0.14, 0.5))
		solids.append([Vector3(door_x + door_w * 0.5, 0.07, hd + 0.25), Vector3(door_w + 0.3, 0.14, 0.5)])
		# windows set back in the wall, shuttered, each with a stone sill
		for wx: float in win_at:
			_window(b, wx, win_y, hd, ws)
		b.box("wood", Vector3(-hw - 0.01, h * 0.62, rng.randf_range(-hd + 1.0, hd - 1.0)), Vector3(0.06, 0.7, 0.6))
		_roof(b, kind, w, d, h, rng, float(style.get("parapet", 0.24 if kind != "block" else 0.5)))
		# beaten earth, a little proud of the land so no grass comes through
		b.box("roof", Vector3(0, 0.02, 0), Vector3(w - WALL * 2.0, 0.08, d - WALL * 2.0))
		solids.append([Vector3(0, 0.02, 0), Vector3(w - WALL * 2.0, 0.08, d - WALL * 2.0)])
		if two:
			px = rng.randf_range(-hw + 1.2, hw - 1.2)
			_partition(b, wall_key, px, w, d, bottom, h, solids)
		_fittings(b, rng, w, d, h, door_x, door_w, two, solids, str(style.get("rug_key", "")))
		# an outside stair to the roof, on a seed of its own so the rest of the
		# house is the same with or without it
		var srng := RandomNumberGenerator.new()
		srng.seed = seed_value * 31 + 7
		if kind != "block" and srng.randf() < float(style.get("stair", 0.5)):
			stair = _stair(b, hw, hd, h, solids)
		if kind != "block":
			_back_windows(b, w, d, h, srng)
			var room := Vector2(4.6, 4.2) if style.has("upper") else Vector2(5.8, 5.0)
			if w >= room.x and d >= room.y and srng.randf() < float(style.get("upper", 0.45)):
				_upper_room(b, wall_key, w, d, h + 0.35, srng, solids)
	if ruin:
		# fallen stones round a ruin
		for i in rng.randi_range(5, 10):
			var p := Vector3(rng.randf_range(-hw - 1.5, hw + 1.5), 0.15, rng.randf_range(-hd - 1.5, hd + 1.5))
			var sz := rng.randf_range(0.35, 0.75)
			b.box("stone", p, Vector3(sz, sz * 0.6, sz * rng.randf_range(0.8, 1.3)), rng.randf() * TAU)
	var gate := Vector3.ZERO
	if yard:
		gate = _yard(b, wall_key, door_x + door_w * 0.5, w, d, bottom, solids)
	var root := Node3D.new()
	root.name = "House"
	var mi := MeshInstance3D.new()
	mi.name = "Mesh"
	mi.mesh = b.mesh()
	mi.visibility_range_end = 900.0
	root.add_child(mi)
	var woven := b.mesh(true)
	if woven.get_surface_count() > 0:
		# indoors, so seen from the doorway or not at all: apart from the
		# house, or every far house costs one more draw for its rug
		var rugs := MeshInstance3D.new()
		rugs.name = "Rug"
		rugs.mesh = woven
		rugs.visibility_range_end = RUG_SEEN
		rugs.layers = 1 | LIGHT_LAYER   # the lamp stands on it
		rugs.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		root.add_child(rugs)
	root.set_meta("door", Vector3(door_x + door_w * 0.5, 0.0, hd))
	var windows: Array = []
	for wx: float in win_at:
		windows.append(Vector3(wx, win_y, hd - WALL * 0.5))   # the shutter's centre
	root.set_meta("windows", windows)
	if two:
		root.set_meta("partition", Vector3(px, 0.0, 0.0))
	if yard:
		root.set_meta("gate", gate)
	if stair != Vector3.INF:
		root.set_meta("stair", stair)
	if not ruin and kind != "block":
		# a lamp inside: a warm light on the house's own walls and whoever
		# is in it (render layer LIGHT_LAYER, B10), not the land, so a
		# village of lamps does not crowd the per-object light limit. It
		# fades out with distance and is left out on the low preset.
		mi.layers = 1 | LIGHT_LAYER
		if Settings.quality_at_least("medium"):
			var lamp := OmniLight3D.new()
			lamp.name = "Lamp"
			lamp.light_color = Color(1.0, 0.82, 0.62)
			lamp.light_energy = 1.7
			lamp.omni_range = maxf(w, d) * 0.75
			lamp.light_cull_mask = LIGHT_LAYER
			lamp.shadow_enabled = false
			lamp.distance_fade_enabled = true
			lamp.distance_fade_begin = 30.0
			lamp.distance_fade_length = 10.0
			lamp.position = Vector3(0, h * 0.75, -hd * 0.3 if not two else hd * 0.4)
			root.add_child(lamp)
	# collision: the outline of the walls, the doorways open
	var body := StaticBody3D.new()
	body.name = "Body"
	for spec: Array in solids:
		var cs := CollisionShape3D.new()
		var shape := BoxShape3D.new()
		shape.size = spec[1]
		cs.shape = shape
		cs.position = spec[0]
		body.add_child(cs)
	if not ruin:
		var top := CollisionShape3D.new()   # the roof can be walked on
		var ts := BoxShape3D.new()
		ts.size = Vector3(w, 0.3, d)
		top.shape = ts
		top.position = Vector3(0, h + 0.15, 0)
		body.add_child(top)
	root.add_child(body)
	return root


## A wall across the front at depth z, from x0 to x1 and bottom to top, with
## rectangular holes [x0, x1, y0, y1] cut through it. Each band of height
## between the holes' edges is built as boxes between them.
static func _wall_with_holes(b: _Builder, key: String, x0: float, x1: float, bottom: float, top: float,
		z: float, thick: float, holes: Array) -> void:
	var ys: Array = [bottom, top]
	for hole: Array in holes:
		ys.append(clampf(hole[2], bottom, top))
		ys.append(clampf(hole[3], bottom, top))
	ys.sort()
	for i in range(ys.size() - 1):
		var ya: float = ys[i]
		var yb: float = ys[i + 1]
		if yb - ya <= 0.001:
			continue
		var ym := (ya + yb) * 0.5
		var cuts: Array = []
		for hole: Array in holes:
			if ym > hole[2] and ym < hole[3]:
				cuts.append(hole)
		cuts.sort_custom(func(p: Array, q: Array) -> bool: return p[0] < q[0])
		var at := x0
		for hole: Array in cuts:
			_span(b, key, at, hole[0], ya, yb, z, thick)
			at = maxf(at, hole[1])
		_span(b, key, at, x1, ya, yb, z, thick)


static func _span(b: _Builder, key: String, xa: float, xb: float, ya: float, yb: float, z: float, thick: float) -> void:
	if xb - xa <= 0.01:
		return
	b.box(key, Vector3((xa + xb) * 0.5, (ya + yb) * 0.5, z), Vector3(xb - xa, yb - ya, thick))


## A front window set back in the wall's thickness: a closed wooden shutter
## in the middle of the wall, two battens across its face, a timber frame
## round the opening, and a stone sill out on the face.
static func _window(b: _Builder, wx: float, wy: float, hd: float, size := 1.0) -> void:
	var ww := WIN_W * size
	var wh := WIN_H * size
	var mid := hd - WALL * 0.5
	b.box("wood", Vector3(wx, wy, mid), Vector3(ww - 0.06, wh - 0.06, 0.05))
	for by: float in [wy - wh * 0.22, wy + wh * 0.22]:
		b.box("wood", Vector3(wx, by, mid + 0.035), Vector3(ww - 0.06, 0.07, 0.04))
	for fx: float in [wx - ww * 0.5 + 0.03, wx + ww * 0.5 - 0.03]:
		b.box("wood", Vector3(fx, wy, mid), Vector3(0.06, wh, 0.1))
	for fy: float in [wy - wh * 0.5 + 0.03, wy + wh * 0.5 - 0.03]:
		b.box("wood", Vector3(wx, fy, mid), Vector3(ww, 0.06, 0.1))
	b.box("stone", Vector3(wx, wy - wh * 0.5 - 0.04, hd + 0.08), Vector3(ww + 0.2, 0.08, 0.22))


## Small shuttered windows high on the back wall and the right side, set on
## the wall's face: from the lane behind, a house is not a blank block.
static func _back_windows(b: _Builder, w: float, d: float, h: float, rng: RandomNumberGenerator) -> void:
	var y := h * 0.66
	var n := 1 + int(w > 6.0)
	for i in n:
		var x := lerpf(-w * 0.5, w * 0.5, (i + 0.5) / n) + rng.randf_range(-0.3, 0.3)
		var z := -d * 0.5
		b.box("wood", Vector3(x, y, z - 0.02), Vector3(0.5, 0.56, 0.05))
		b.box("wood", Vector3(x, y + 0.34, z - 0.05), Vector3(0.8, 0.12, 0.12))
		b.box("stone", Vector3(x, y - 0.33, z - 0.06), Vector3(0.7, 0.08, 0.16))
	var sz := rng.randf_range(-d * 0.2, d * 0.2)
	b.box("wood", Vector3(w * 0.5 + 0.02, y, sz), Vector3(0.05, 0.56, 0.5))
	b.box("wood", Vector3(w * 0.5 + 0.05, y + 0.34, sz), Vector3(0.12, 0.12, 0.8))


## A room on the roof, set back on the side away from the stair, with a
## timber porch before it: a shut door and a window (it is not entered).
static func _upper_room(b: _Builder, key: String, w: float, d: float, base: float, rng: RandomNumberGenerator, solids: Array) -> void:
	var rw := w * rng.randf_range(0.5, 0.62)
	var rd := d * 0.55
	var rh := 2.35
	var c := Vector3(w * 0.5 - rw * 0.5 - 0.1, base + rh * 0.5, -d * 0.5 + rd * 0.5 + 0.1)
	b.box(key, c, Vector3(rw, rh, rd))
	solids.append([c, Vector3(rw, rh, rd)])
	var front := c.z + rd * 0.5
	var porch := 1.3
	b.box("roof", Vector3(c.x, base + rh + 0.13, c.z + porch * 0.5), Vector3(rw + 0.4, 0.26, rd + porch + 0.3))
	for i in int(rw / 0.7) + 1:
		b.box("wood", Vector3(c.x - rw * 0.5 + 0.1 + i * 0.7, base + rh - 0.06, c.z + porch * 0.5), Vector3(0.12, 0.12, rd + porch + 0.6))
	for px: float in [c.x - rw * 0.5 + 0.1, c.x + rw * 0.5 - 0.1]:
		b.box("wood", Vector3(px, base + rh * 0.5, front + porch - 0.1), Vector3(0.14, rh, 0.14))
	b.box("wood", Vector3(c.x, base + rh - 0.18, front + porch - 0.1), Vector3(rw, 0.14, 0.14))
	b.box("wood", Vector3(c.x - rw * 0.2, base + 0.95, front + 0.03), Vector3(0.85, 1.9, 0.07))
	b.box("wood", Vector3(c.x + rw * 0.26, base + 1.35, front + 0.03), Vector3(0.6, 0.7, 0.07))


## The door's timber: a jamb on each side of the opening, and the door leaf
## swung open inside, hinged on the left jamb and standing against the wall.
static func _door(b: _Builder, door_x: float, door_w: float, door_h: float, hd: float) -> void:
	var zc := hd - WALL * 0.5
	for jx: float in [door_x + 0.05, door_x + door_w - 0.05]:
		b.box("wood", Vector3(jx, door_h * 0.5, zc), Vector3(0.1, door_h, WALL * 0.8))
	var leaf := door_w * 0.85
	b.box("wood", Vector3(door_x + 0.05, (door_h - 0.1) * 0.5, hd - WALL - leaf * 0.5),
		Vector3(0.06, door_h - 0.1, leaf))


const STAIR_RISE := 0.22    ## a tread's rise: low enough for a player to climb
const STAIR_RUN := 0.3
const STAIR_W := 0.9


## An outside stair up the left side of the house to the roof. Each tread is a
## stone block as high as its step, so the flight is solid and climbable. It
## climbs towards the back, from the front, and stands on the outside of the
## wall, so it only goes on a house deep enough for it. Returns the top
## tread's position (height at the roof), or Vector3.INF if there is no stair.
static func _stair(b: _Builder, hw: float, hd: float, h: float, solids: Array) -> Vector3:
	var top_h := h + 0.35                       # the roof's surface
	var n := int(ceil(top_h / STAIR_RISE))
	var length := n * STAIR_RUN
	if length > 2.0 * hd - 1.0:
		return Vector3.INF
	var x := -hw - STAIR_W * 0.5
	var z_top := -hd + 0.6
	for i in n:
		var y := (i + 1) * STAIR_RISE
		var z := z_top + (n - 1 - i) * STAIR_RUN
		b.box("stone", Vector3(x, y * 0.5, z), Vector3(STAIR_W, y, STAIR_RUN))
		solids.append([Vector3(x, y * 0.5, z), Vector3(STAIR_W, y, STAIR_RUN)])
	return Vector3(x, n * STAIR_RISE, z_top)


## The partition between two rooms (two_room): a wall across the house at
## its middle, with a doorway at x = px.
static func _partition(b: _Builder, key: String, px: float, w: float, d: float, bottom: float, h: float, solids: Array) -> void:
	var hw := w * 0.5
	var x0 := -hw + WALL
	var x1 := hw - WALL
	var gap_a := px - 0.5
	var gap_b := px + 0.5
	var door_top := 2.0
	for seg: Array in [[x0, gap_a], [gap_b, x1]]:
		var c: float = (seg[0] + seg[1]) * 0.5
		var sx: float = seg[1] - seg[0]
		b.box(key, Vector3(c, (bottom + h) * 0.5, 0), Vector3(sx, h - bottom, WALL))
		solids.append([Vector3(c, h * 0.5, 0), Vector3(sx, h, WALL)])
	b.box(key, Vector3(px, (door_top + h) * 0.5, 0), Vector3(1.0, h - door_top, WALL))
	solids.append([Vector3(px, (door_top + h) * 0.5, 0), Vector3(1.0, h - door_top, WALL)])


## What a room has: a hearth (a stone ring with soot) on the side away from
## the door, a bed of stacked bedding against a back wall, and a niche in
## the back wall. Two rooms each get a bed; the hearth is in the front room.
static func _fittings(b: _Builder, rng: RandomNumberGenerator, w: float, d: float, h: float,
		door_x: float, door_w: float, two: bool, solids: Array, rug := "") -> void:
	var hw := w * 0.5
	var hd := d * 0.5
	var side := -1.0 if door_x + door_w * 0.5 > 0.0 else 1.0
	var hx := side * (hw - 1.1)
	var hz := hd * 0.5 if two else -hd + 1.3
	b.box("stone", Vector3(hx, 0.21, hz), Vector3(1.0, 0.42, 1.0))
	b.box("roof", Vector3(hx, 0.43, hz), Vector3(0.75, 0.02, 0.75))
	solids.append([Vector3(hx, 0.21, hz), Vector3(1.0, 0.42, 1.0)])
	# bedding: a low stack against the back wall of the back room
	var bx := -side * (hw - 1.3)
	var bz := -hd * 0.5 if two else -hd + 1.0
	b.box("plaster", Vector3(bx, 0.15, bz), Vector3(1.9, 0.3, 0.8))
	solids.append([Vector3(bx, 0.15, bz), Vector3(1.9, 0.3, 0.8)])
	b.box("plaster", Vector3(bx, 0.36, bz), Vector3(1.5, 0.12, 0.6))
	# a niche in the back wall, set into it
	b.box("wood", Vector3(side * (hw - 2.2), h * 0.5, -hd + WALL + 0.12), Vector3(0.7, 0.6, 0.24))
	# a woven rug on the floor of the room the door opens into, clear of
	# the hearth (the bedding may sit on its edge)
	var cw := clampf(w - 3.4, 1.0, 2.4)
	var cz := hd * 0.5 - 0.1 if two else 0.2
	var cd := clampf(hd - 1.2, 0.8, 1.6) if two else clampf(d - 2.4, 1.0, 1.8)
	var key := "carpet" if rng.randf() < 0.6 else "carpet2"
	if rug != "":
		key = rug
	b.plane(key, Vector3(0, 0.072, cz), Vector2(cw, cd))


## The yard in front of a yard house: side walls and a far wall with a gate
## in it, centred on the door. Returns the gate's centre in local space.
static func _yard(b: _Builder, key: String, gate_x: float, w: float, d: float, bottom: float, solids: Array) -> Vector3:
	const YD := 4.0       ## how far the yard reaches out from the front
	const YH := 1.5       ## its wall height above the sill
	const GATE := 2.0     ## the gate's width
	var hw := w * 0.5
	var hd := d * 0.5
	var lx := hw + 1.2
	var far := hd + YD
	var sides: Array = [-lx + WALL * 0.5, lx - WALL * 0.5]
	for x: float in sides:
		b.box(key, Vector3(x, (bottom + YH) * 0.5, hd + YD * 0.5), Vector3(WALL, YH - bottom, YD))
		solids.append([Vector3(x, YH * 0.5, hd + YD * 0.5), Vector3(WALL, YH, YD)])
	for seg: Array in [[-lx, gate_x - GATE * 0.5], [gate_x + GATE * 0.5, lx]]:
		var c: float = (seg[0] + seg[1]) * 0.5
		var sx: float = seg[1] - seg[0]
		b.box(key, Vector3(c, (bottom + YH) * 0.5, far - WALL * 0.5), Vector3(sx, YH - bottom, WALL))
		solids.append([Vector3(c, YH * 0.5, far - WALL * 0.5), Vector3(sx, YH, WALL)])
	b.box("floor", Vector3(0, -0.03, hd + YD * 0.5), Vector3(2.0 * lx - WALL, 0.06, YD))
	solids.append([Vector3(0, -0.03, hd + YD * 0.5), Vector3(2.0 * lx - WALL, 0.06, YD)])
	return Vector3(gate_x, 0.0, far)


static func _wall_run(b: _Builder, key: String, a: Vector3, c: Vector3, bottom: float, h: float,
		ruin: bool, rng: RandomNumberGenerator, along_z := false) -> void:
	var length := a.distance_to(c)
	var mid := (a + c) * 0.5
	if not ruin:
		var size := Vector3(length, h - bottom, WALL) if not along_z else Vector3(WALL, h - bottom, length)
		var off := Vector3(0, 0, WALL * 0.5) if not along_z else Vector3.ZERO
		b.box(key, mid + off + Vector3(0, (bottom + h) * 0.5, 0), size)
		return
	# a ruin: the wall in stretches of uneven height, some missing
	var n := maxi(2, int(length / 1.4))
	var step := length / n
	for i in n:
		var top := h * rng.randf_range(0.15, 0.95) if rng.randf() > 0.15 else 0.2
		var t := (i + 0.5) / float(n)
		var p := a.lerp(c, t)
		var size := Vector3(step, top - bottom, WALL) if not along_z else Vector3(WALL, top - bottom, step)
		var off := Vector3(0, 0, WALL * 0.5) if not along_z else Vector3.ZERO
		b.box(key, p + off + Vector3(0, (bottom + top) * 0.5, 0), size)


## A flat earth roof on beams: the earth slab, a low parapet, and the
## beam ends standing out under the roof line on the front and back.
static func _roof(b: _Builder, kind: String, w: float, d: float, h: float, rng: RandomNumberGenerator, ph: float) -> void:
	var hw := w * 0.5
	var hd := d * 0.5
	var slab := 0.35
	# with no parapet the earth roof stands out over the walls
	var over := 0.2 if ph > 0.0 else 0.5
	b.box("roof", Vector3(0, h + slab * 0.5, 0), Vector3(w + over, slab, d + over))
	if ph > 0.0:
		_parapet(b, kind, hw, hd, h + slab, ph)
	if kind == "block":
		return
	var n := int((w - 0.4) / BEAM_EVERY)
	for i in n:
		var x := -hw + 0.4 + (i + 0.5) * (w - 0.8) / n
		var stick := rng.randf_range(0.25, 0.45)
		# one pole right through: its ends outside, the ceiling's beams inside
		b.box("wood", Vector3(x, h - 0.08, 0), Vector3(0.16, 0.16, d + stick * 2.0))


static func _parapet(b: _Builder, kind: String, hw: float, hd: float, base: float, ph: float) -> void:
	var w := hw * 2.0
	var d := hd * 2.0
	var par_key := "plaster" if kind != "block" else "block"
	for spec: Array in [[Vector3(0, 0, -hd), Vector3(w + 0.2, ph, 0.25)], [Vector3(0, 0, hd), Vector3(w + 0.2, ph, 0.25)],
			[Vector3(-hw, 0, 0), Vector3(0.25, ph, d)], [Vector3(hw, 0, 0), Vector3(0.25, ph, d)]]:
		b.box(par_key, spec[0] + Vector3(0, base + ph * 0.5, 0), spec[1])
	# a rendered coping along the top of the parapet, a little proud of it
	var cy := base + ph + 0.04
	b.box(par_key, Vector3(0, cy, -hd), Vector3(w + 0.3, 0.08, 0.3))
	b.box(par_key, Vector3(0, cy, hd), Vector3(w + 0.3, 0.08, 0.3))
	b.box(par_key, Vector3(-hw, cy, 0), Vector3(0.3, 0.08, d + 0.3))
	b.box(par_key, Vector3(hw, cy, 0), Vector3(0.3, 0.08, d + 0.3))


## A house's own shade: stone and clay differ from one to the next, so a
## village is not one wall repeated.
static func tint_for(seed_value: int) -> Color:
	var r := RandomNumberGenerator.new()
	r.seed = seed_value * 17 + 3
	var v := r.randf_range(0.84, 1.16)
	var warm := r.randf_range(-0.06, 0.06)
	return Color(v * (1.0 + warm), v, v * (1.0 - warm))


## Lets the house lamps light a person too (they light LIGHT_LAYER only).
static func light_people(model: CharacterModel) -> void:
	for m in model.meshes():
		m.layers |= LIGHT_LAYER


## Collects boxes per material into one mesh. Vertex colours carry the
## house's tint, and on walls the splashed earth and damp at their foot.
class _Builder:
	const WALLS := ["stone", "plaster", "block"]
	var tools := {}
	var tint := Color.WHITE
	var tints := {}      ## wall material -> a community's own stone or clay (tinted())

	func box(key: String, at: Vector3, size: Vector3, turn := 0.0) -> void:
		if size.x <= 0.01 or size.y <= 0.01 or size.z <= 0.01:
			return
		if not tools.has(key):
			var st := SurfaceTool.new()
			st.begin(Mesh.PRIMITIVE_TRIANGLES)
			tools[key] = st
		var bm := BoxMesh.new()
		bm.size = size
		# a tall wall is cut across, so its foot can be darker than its top
		var tall := key in WALLS and size.y > 1.2 and at.y - size.y * 0.5 < 0.5
		if tall:
			bm.subdivide_height = ceili(size.y / 0.55) - 1
		var a := bm.get_mesh_arrays()
		var pts: PackedVector3Array = a[Mesh.ARRAY_VERTEX]
		var cols := PackedColorArray()
		cols.resize(pts.size())
		cols.fill(tint if key in WALLS else Color.WHITE)
		if tall:
			for i in pts.size():
				var y := pts[i].y + at.y
				var foot := 1.0 - smoothstep(-0.1, 1.1, y + 0.25 * sin((pts[i].x + at.x) * 3.1 + (pts[i].z + at.z) * 2.3))
				cols[i] = tint * Color(1.0, 1.0, 1.0).lerp(Color(0.5, 0.42, 0.34), foot * 0.8)
		a[Mesh.ARRAY_COLOR] = cols
		var am := ArrayMesh.new()
		am.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, a)
		var xf := Transform3D(Basis(Vector3.UP, turn), at)
		(tools[key] as SurfaceTool).append_from(am, 0, xf)

	## A flat rectangle lying face up (a rug), mapped 0..1 across it.
	func plane(key: String, at: Vector3, size: Vector2, turn := 0.0) -> void:
		if not tools.has(key):
			var st := SurfaceTool.new()
			st.begin(Mesh.PRIMITIVE_TRIANGLES)
			tools[key] = st
		var pm := PlaneMesh.new()
		pm.size = size
		(tools[key] as SurfaceTool).append_from(pm, 0, Transform3D(Basis(Vector3.UP, turn), at))

	## The house, or with `woven` only its rugs.
	func mesh(woven := false) -> ArrayMesh:
		var out := ArrayMesh.new()
		for key: String in tools:
			if (key.begins_with("rug_") or CARPETS.has(key)) != woven:
				continue
			var st: SurfaceTool = tools[key]
			st.generate_tangents()
			st.commit(out)
			out.surface_set_material(out.get_surface_count() - 1, RojanHouse.tinted(key, tints.get(key, Color.WHITE)))
		return out

class_name RojanCamp
extends RefCounted
## What makes a military place read as a camp: canvas tents, earth-filled
## wire baskets for walls, timber watchtowers and shade cloths on poles.
## Made in code (no scans of them are in the project), generic, no unit's
## badge or flag. One cloth mesh, one basket mesh and one timber mesh a
## place. Nothing stands on a soldier's post or across a patrol's way.

const TENT := Vector3(4.2, 2.5, 5.4)       ## wide, high at the ridge, long
const BASKET := Vector3(1.1, 1.35, 1.1)
const CANVAS := {"peshmerga": ["6f6a4d", "7c7355"], "militia": ["57514a", "4c4a45"]}
const SHADE := {"peshmerga": "5d6145", "militia": "4a4640"}

static var _basket: StandardMaterial3D

var s: RojanSettlements
var at: Vector2
var side: String
var tents := 0
var towers := 0
var baskets := 0
var _cloth := SurfaceTool.new()
var _wire := SurfaceTool.new()
var _wood := RojanBuilder.new()
var _body := StaticBody3D.new()
var _rng := RandomNumberGenerator.new()


func _init(settlements: RojanSettlements, id: String) -> void:
	s = settlements
	at = RojanTerrain.PLACES[id].at
	side = "militia" if RojanTerrain.PLACES[id].side == "militia" else "peshmerga"
	_rng.seed = hash([id, "camp"])
	_cloth.begin(Mesh.PRIMITIVE_TRIANGLES)
	_wire.begin(Mesh.PRIMITIVE_TRIANGLES)


## Clear of the posts, of every patrol's way, and of what is built.
func fits(p: Vector2, r: float) -> bool:
	if s.terrain.road_distance(p) < r + 3.6 or s._slope(p) > 0.2:
		return false
	for k: Array in s.clear:
		if p.distance_to(k[0]) < r + float(k[1]) * 0.75:
			return false
	return off_ways(p, r + 1.0)


func off_ways(p: Vector2, r: float) -> bool:
	if s.forces == null:
		return true
	for so: Variant in s.forces.soldiers:
		if not is_instance_valid(so):
			continue     # fallen, and its body gone: a camp set up later (RojanBase)
		if Vector2(so.post.x, so.post.z).distance_to(p) < r:
			return false
		for i in so.patrol.size():
			var a: Vector3 = so.patrol[i]
			var b: Vector3 = so.patrol[(i + 1) % so.patrol.size()]
			var q := Geometry2D.get_closest_point_to_segment(p, Vector2(a.x, a.z), Vector2(b.x, b.z))
			if q.distance_to(p) < r:
				return false
	return true


func _ground(p: Vector2) -> float:
	return s.terrain.height(p.x, p.y)


## A ridge tent at p, its way in facing `face`.
func tent(p: Vector2, face: float) -> bool:
	if not fits(p, TENT.z * 0.5):
		return false
	var xf := Transform3D(Basis(Vector3.UP, face), Vector3(p.x - at.x, _ground(p) - 0.05, p.y - at.y))
	var col := Color(CANVAS[side][tents % 2]) * _rng.randf_range(0.92, 1.08)
	var w := TENT.x * 0.5
	var l := TENT.z * 0.5
	var eave := 1.25
	const N := 5
	# the roof sags between the ridge and the eaves, in strips along it
	for sx: float in [-1.0, 1.0]:
		for i in N:
			var z0 := lerpf(-l - 0.15, l + 0.15, float(i) / N)
			var z1 := lerpf(-l - 0.15, l + 0.15, float(i + 1) / N)
			var d0 := 0.07 * sin(PI * i / N)
			var d1 := 0.07 * sin(PI * (i + 1) / N)
			var r0 := Vector3(0, TENT.y - d0, z0)
			var r1 := Vector3(0, TENT.y - d1, z1)
			var m0 := Vector3(sx * w * 0.55, lerpf(TENT.y, eave, 0.55) - 0.1 - d0, z0)
			var m1 := Vector3(sx * w * 0.55, lerpf(TENT.y, eave, 0.55) - 0.1 - d1, z1)
			var e0 := Vector3(sx * (w + 0.12), eave - 0.05, z0)
			var e1 := Vector3(sx * (w + 0.12), eave - 0.05, z1)
			_quad(_cloth, xf, r0, r1, m1, m0, col * (1.03 if i % 2 == 0 else 0.97))
			_quad(_cloth, xf, m0, m1, e1, e0, col * (0.98 if i % 2 == 0 else 0.93))
			_quad(_cloth, xf, Vector3(sx * w, eave, z0), Vector3(sx * w, eave, z1), Vector3(sx * (w + 0.06), 0, z1), Vector3(sx * (w + 0.06), 0, z0), col * 0.86)
	for sz: float in [-1.0, 1.0]:
		var z := sz * l
		_quad(_cloth, xf, Vector3(-w, eave, z), Vector3(w, eave, z), Vector3(w, 0, z), Vector3(-w, 0, z), col * 0.88)
		_quad(_cloth, xf, Vector3(0, TENT.y - 0.02, z), Vector3(0, TENT.y - 0.02, z), Vector3(w, eave, z), Vector3(-w, eave, z), col * 0.92)
	# the way in: dark, with a flap tied back at each side
	_quad(_cloth, xf, Vector3(-0.55, 1.95, l + 0.02), Vector3(0.55, 1.95, l + 0.02), Vector3(0.7, 0, l + 0.02), Vector3(-0.7, 0, l + 0.02), Color("1d1b17"))
	for sx: float in [-1.0, 1.0]:
		_quad(_cloth, xf, Vector3(sx * 0.5, 1.97, l + 0.04), Vector3(sx * 0.62, 1.97, l + 0.04), Vector3(sx * 1.0, 0.0, l + 0.32), Vector3(sx * 0.66, 0.0, l + 0.1), col * 1.05)
		# guy ropes' pegs and poles
		_wood.box("wood", xf * Vector3(sx * 0.0, TENT.y * 0.5, sx * (l + 0.06)), Vector3(0.08, TENT.y, 0.08))
	_solid(xf * Vector3(0, 1.0, 0), Vector3(TENT.x, 2.0, TENT.z), face)
	s.clear.append([p, 3.4])
	tents += 1
	return true


## Earth-filled baskets from a to b; a gap is left wherever a post, a
## patrol, a road or a building is in the way.
func wall(a: Vector2, b: Vector2) -> void:
	var n := maxi(1, roundi(a.distance_to(b) / BASKET.x))
	var turn := -(b - a).angle()
	var run := 0
	var from := a
	for i in n + 1:
		var p := a.lerp(b, (i + 0.5) / n)
		var free := i < n and s.terrain.road_distance(p) > 5.0 and off_ways(p, 1.7)
		if free:
			for k: Array in s.clear:
				if p.distance_to(k[0]) < float(k[1]) * 0.7:
					free = false
		if free:
			if run == 0:
				from = p
			run += 1
			_one_basket(p, turn)
		elif run > 0:
			_close_run(from, a.lerp(b, (i - 0.5) / n), turn)
			run = 0


func _one_basket(p: Vector2, turn: float) -> void:
	var h := BASKET.y + _rng.randf_range(-0.05, 0.05)
	var xf := Transform3D(Basis(Vector3.UP, turn + _rng.randf_range(-0.05, 0.05)), Vector3(p.x - at.x, _ground(p), p.y - at.y))
	var x := BASKET.x * 0.5
	var bulge := x + 0.04
	var tone := Color.WHITE * _rng.randf_range(0.88, 1.06)
	for k in 4:
		var q := xf * Transform3D(Basis(Vector3.UP, k * PI * 0.5), Vector3.ZERO)
		_quad(_wire, q, Vector3(-x, h, x), Vector3(x, h, x), Vector3(bulge, h * 0.5, bulge), Vector3(-bulge, h * 0.5, bulge), tone, Rect2(0, 0, 1, 0.5))
		_quad(_wire, q, Vector3(-bulge, h * 0.5, bulge), Vector3(bulge, h * 0.5, bulge), Vector3(x, -0.3, x), Vector3(-x, -0.3, x), tone * 0.9, Rect2(0, 0.5, 1, 0.5))
	# heaped earth on top
	var o := xf.origin + Vector3(0, h - 0.07, 0)
	_wood.box("roof", o, Vector3(BASKET.x * 0.94, 0.16, BASKET.z * 0.94), xf.basis.get_euler().y)
	baskets += 1


func _close_run(from: Vector2, to: Vector2, turn: float) -> void:
	var mid := (from + to) * 0.5
	_solid(Vector3(mid.x - at.x, _ground(mid) + BASKET.y * 0.5 - 0.1, mid.y - at.y),
		Vector3(from.distance_to(to) + BASKET.x, BASKET.y + 0.2, BASKET.z), turn)


## A timber watchtower: four legs, a railed deck under a flat roof.
func tower(p: Vector2, face: float) -> bool:
	if not fits(p, 1.8):
		return false
	const DECK := 4.4
	const HALF := 1.3
	var o := Vector3(p.x - at.x, _ground(p), p.y - at.y)
	var basis := Basis(Vector3.UP, face)
	for sx: float in [-1.0, 1.0]:
		for sz: float in [-1.0, 1.0]:
			var leg := o + basis * Vector3(sx * HALF, (DECK + 2.3) * 0.5 - 0.2, sz * HALF)
			_wood.box("wood", leg, Vector3(0.18, DECK + 2.7, 0.18), face)
			_solid(leg, Vector3(0.2, DECK + 2.7, 0.2), face)
	for y: float in [1.4, 2.9]:
		for k in 4:
			var b := Basis(Vector3.UP, face + k * PI * 0.5)
			_wood.box("wood", o + b * Vector3(0, y, HALF), Vector3(HALF * 2.0, 0.12, 0.08), face + k * PI * 0.5)
	_wood.box("wood", o + Vector3(0, DECK, 0), Vector3(3.2, 0.14, 3.2), face)
	_solid(o + Vector3(0, DECK, 0), Vector3(3.2, 0.14, 3.2), face)
	for k in 4:
		var b := Basis(Vector3.UP, face + k * PI * 0.5)
		for y: float in [0.3, 0.62, 0.94]:
			_wood.box("wood", o + b * Vector3(0, DECK + y, HALF + 0.1), Vector3(HALF * 2.0 + 0.2, 0.26, 0.05), face + k * PI * 0.5)
	_wood.box("wood", o + Vector3(0, DECK + 2.35, 0), Vector3(3.5, 0.1, 3.5), face)
	# rungs up the back
	for i in 13:
		_wood.box("wood", o + basis * Vector3(0, 0.35 + i * 0.32, -HALF - 0.1), Vector3(0.62, 0.05, 0.05), face)
	for sx: float in [-0.3, 0.3]:
		_wood.box("wood", o + basis * Vector3(sx, DECK * 0.5, -HALF - 0.1), Vector3(0.07, DECK, 0.07), face)
	s.clear.append([p, 2.2])
	towers += 1
	return true


## A shade cloth on poles over p, sagging in the middle. It stands over
## stores and benches, so it only keeps its poles off the ways.
func shade(p: Vector2, turn: float, size: Vector2) -> void:
	var xf := Transform3D(Basis(Vector3.UP, turn), Vector3(p.x - at.x, _ground(p), p.y - at.y))
	var col := Color(SHADE[side])
	const N := 6
	for i in N:
		for k in N:
			var q: Array[Vector3] = []
			for c: Vector2 in [Vector2(i, k), Vector2(i + 1, k), Vector2(i + 1, k + 1), Vector2(i, k + 1)]:
				var u := c / N
				var sag := 0.38 * sin(u.x * PI) * sin(u.y * PI) + 0.12 * (sin(u.x * PI) + sin(u.y * PI))
				q.append(Vector3((u.x - 0.5) * size.x, 2.75 - sag, (u.y - 0.5) * size.y))
			_quad(_cloth, xf, q[0], q[1], q[2], q[3], col * _rng.randf_range(0.86, 1.1))
	for sx: float in [-0.5, 0.5]:
		for sy: float in [-0.5, 0.5]:
			var w := Vector3(sx * size.x, 1.35, sy * size.y)
			_wood.box("wood", xf * w, Vector3(0.09, 2.85, 0.09), turn)
			_solid(xf * w, Vector3(0.12, 2.7, 0.12), turn)


func _solid(o: Vector3, size: Vector3, turn: float) -> void:
	var shape := BoxShape3D.new()
	shape.size = size
	var own := _body.create_shape_owner(_body)
	_body.shape_owner_add_shape(own, shape)
	_body.shape_owner_set_transform(own, Transform3D(Basis(Vector3.UP, turn), o))


static func _quad(st: SurfaceTool, xf: Transform3D, a: Vector3, b: Vector3, c: Vector3, d: Vector3, col: Color, uv := Rect2(0, 0, 1, 1)) -> void:
	var p := [xf * a, xf * b, xf * c, xf * d]
	var t := [uv.position, uv.position + Vector2(uv.size.x, 0), uv.end, uv.position + Vector2(0, uv.size.y)]
	for k: int in [0, 1, 2, 0, 2, 3]:
		st.set_color(Color(col.r, col.g, col.b))
		st.set_uv(t[k])
		st.add_vertex(p[k])


func finish() -> void:
	var node := Node3D.new()
	node.name = "Camp_%s" % side
	node.position = Vector3(at.x, 0, at.y)
	for part: Array in [[_cloth, RojanVillage.cloth_material()], [_wire, basket_material()]]:
		var st: SurfaceTool = part[0]
		if st == _wire and baskets == 0:
			continue     # a camp without walls
		st.generate_normals()
		st.generate_tangents()
		var mesh := st.commit()
		if mesh.get_surface_count() > 0:
			mesh.surface_set_material(0, part[1])
			_show(node, mesh)
	var wood := _wood.mesh()
	if wood.get_surface_count() > 0:
		_show(node, wood)
	node.add_child(_body)
	node.set_meta("tents", tents)
	node.set_meta("towers", towers)
	node.set_meta("baskets", baskets)
	s.add_child(node)


func _show(node: Node3D, mesh: Mesh) -> void:
	var mi := MeshInstance3D.new()
	mi.mesh = mesh
	mi.visibility_range_end = 700.0
	node.add_child(mi)


## Tan sacking behind a square wire mesh, drawn in code.
static func basket_material() -> StandardMaterial3D:
	if _basket != null:
		return _basket
	const N := 64
	var img := Image.create(N, N, false, Image.FORMAT_RGB8)
	var r := RandomNumberGenerator.new()
	r.seed = 9
	for y in N:
		for x in N:
			var v := r.randf_range(0.9, 1.05) - 0.12 * (float(y) / N)
			var c := Color(0.56, 0.49, 0.38) * v
			if x % 9 == 0 or y % 9 == 0:
				c = Color(0.36, 0.35, 0.33)
			elif x % 9 == 1 or y % 9 == 1:
				c = c.darkened(0.22)
			img.set_pixel(x, y, c)
	img.generate_mipmaps()
	_basket = StandardMaterial3D.new()
	_basket.albedo_texture = ImageTexture.create_from_image(img)
	_basket.vertex_color_use_as_albedo = true
	_basket.cull_mode = BaseMaterial3D.CULL_DISABLED
	_basket.roughness = 1.0
	return _basket


# --- the places ---------------------------------------------------------

## The Peshmerga base: baskets on the open east and west sides between the
## two fences, towers by the gate, tents along the lane ahead of where a
## player starts and by the fences, shade over the chairs and stores.
static func base(st: RojanSettlements) -> void:
	var m := RojanCamp.new(st, "peshmerga_base")
	var c := m.at
	m.tower(c + Vector2(35.0, -13.0), PI * 0.5)
	m.tower(c + Vector2(35.0, 13.0), PI * 0.5)
	# (the lane is wide enough to drive the parked car straight out)
	for i in 3:
		m.tent(c + Vector2(-7.5, -2.5 - i * 6.4), PI * 0.5)
		m.tent(c + Vector2(17.0, -2.5 - i * 6.4), -PI * 0.5)
	for i in 5:
		m.tent(c + Vector2(-12.0 + i * 6.6, -33.0), 0.0)
		m.tent(c + Vector2(-26.0 + i * 6.6, 33.5), PI)
	m.shade(c + Vector2(-18.4, 4.6), 0.0, Vector2(7.0, 5.0))
	m.shade(c + Vector2(-14.0, 22.0), 0.1, Vector2(7.0, 7.0))
	m.shade(c + Vector2(10.0, -26.0), 0.0, Vector2(6.5, 5.0))
	m.wall(c + Vector2(40.0, -40.0), c + Vector2(40.0, -8.5))
	m.wall(c + Vector2(40.0, 8.5), c + Vector2(40.0, 40.0))
	m.wall(c + Vector2(-40.0, -40.0), c + Vector2(-40.0, 40.0))
	# inside: cover in the open yard
	m.wall(c + Vector2(26.0, -9.0), c + Vector2(26.0, -15.0))
	m.wall(c + Vector2(22.0, 10.0), c + Vector2(28.0, 10.0))
	m.finish()


## A smaller post: a tent or two, a tower and an arc of baskets toward
## `front`.
static func post(st: RojanSettlements, id: String, want_tents: int, front: Vector2) -> void:
	var m := RojanCamp.new(st, id)
	var c := m.at
	var r: float = RojanTerrain.PLACES[id].radius
	var f := (front - c).angle()
	for i in 14:
		var a := f - 0.95 + i * 1.9 / 14.0
		m.wall(c + Vector2.from_angle(a) * r * 0.97, c + Vector2.from_angle(a + 1.9 / 14.0) * r * 0.97)
	for i in 16:
		if m.towers == 0:
			m.tower(c + Vector2.from_angle(f + 0.5 + i * 0.35) * r * 0.78, -f + PI * 0.5)
	for i in 40:
		if m.tents < want_tents:
			var p := c + Vector2.from_angle(m._rng.randf() * TAU) * m._rng.randf_range(r * 0.35, r * 0.85)
			m.tent(p, RojanSettlements._face(p, c))
	m.finish()

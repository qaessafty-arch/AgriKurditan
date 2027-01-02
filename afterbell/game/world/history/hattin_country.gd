class_name HattinCountry
extends Node3D
## What grows, lies and burns on the plateau of Hattin: thistle and dry grass,
## black stone everywhere, oaks only on Tur'an's mountain, a green spot at each
## spring; the brush fire and its smoke; and the two hosts seen from afar, who
## are never more than shapes (docs/HISTORY.md).

const OPEN := [[HattinLand.LINE, 46.0], [Vector2(112, -50), 34.0], [HattinLand.HOLLOW, 30.0], [HattinLand.SPRING, 24.0], [HattinLand.CAMP, 66.0], [HattinLand.NIGHT, 36.0], [HattinLand.WATER, 26.0], [HattinLand.FRANKS, 46.0], [HattinLand.WELL, 12.0]]
## Where the brush was set on fire: the west side of the hill, the wind behind it.
const FIRE := [Vector2(70, 8), Vector2(84, -6), Vector2(92, -20), Vector2(98, -84), Vector2(88, -98), Vector2(106, 12), Vector2(122, 18), Vector2(112, -104)]

var land: HattinLand
var green: EraGreen
var burning: Node3D
var hosts := {}                   ## name -> Node3D
var _wear: EraWear
var _near: Array[Vector2] = []


func _init(l: HattinLand) -> void:
	land = l
	name = "Country"


func build(keep: Array) -> void:
	for p: Vector3 in keep:
		_near.append(Vector2(p.x, p.z))
	green = EraGreen.new(land)
	add_child(green)
	_plants()
	_fire()
	# the sultan's three bodies and the king's column, as they stood on the fourth of July
	_host("sultan", [["far_horse", Vector2(-40, -20), 3, 16, 90], ["far_horse", Vector2(-62, 10), 4, 20, 90], ["far_horse", Vector2(-30, -190), 3, 16, 130], ["far_horse", Vector2(20, 190), 3, 16, 45]])
	_host("king", [["far_foot", Vector2(214, -30), 3, 7, -90], ["far_foot", Vector2(186, -104), 3, 7, -90], ["far_horse", Vector2(206, -72), 3, 6, -90]])
	_host("column", [["far_foot", Vector2(-210, 40), 5, 20, 90], ["far_horse", Vector2(-214, 70), 4, 16, 90], ["far_foot", Vector2(-206, 100), 5, 18, 90]])


func at(p: Vector2, up := 0.0) -> Vector3:
	return Vector3(p.x, land.height(p.x, p.y) + up, p.y)


func grow(wear: EraWear) -> void:
	_wear = wear
	await green.grass(_grassy, _walked)


func put(state: Dictionary) -> void:
	land.set_season(state.get("season", {}))
	green.set_season(state.get("season", {}))
	DimdimCountry._show(burning, state.get("burning", false))
	var here: Array = state.get("hosts", [])
	for id: String in hosts:
		DimdimCountry._show(hosts[id], here.has(id))


static func open(p: Vector2) -> float:
	var most := 0.0
	for o: Array in OPEN:
		most = maxf(most, 1.0 - smoothstep(float(o[1]), float(o[1]) + 20.0, p.distance_to(o[0])))
	return most


func _free(p: Vector2, r: float) -> bool:
	if land.near_way(p, 0.9 + r):
		return false
	for w: Array in HattinCamps.RING:
		for i in w.size() - 1:
			if Geometry2D.get_closest_point_to_segment(p, w[i], w[i + 1]).distance_to(p) < 1.4 + r:
				return false
	for q: Vector2 in HattinCamps.BITS:
		if q.distance_to(p) < 2.6 + r:
			return false
	for q in _near:
		if q.distance_to(p) < 1.8 + r:
			return false
	return p.distance_to(HattinLand.CAMP) > 62.0 + r and p.distance_to(HattinLand.NIGHT) > 34.0 + r and p.distance_to(HattinLand.FRANKS) > 44.0 + r and p.distance_to(HattinLand.WATER) > 13.0 + r and p.distance_to(HattinLand.SPRING) > 7.0 + r and p.distance_to(HattinLand.WELL) > 7.0 + r and not _by_a_house(p, r) and p.distance_to(HattinCamps.TENT) > 7.0 + r


func _by_a_house(p: Vector2, r: float) -> bool:
	for h: Array in HattinLife.HOUSES:
		if p.distance_to(HattinLand.WELL + Vector2(h[0], h[1])) < 6.5 + r:
			return true
	return p.distance_to(HattinLand.WELL + Vector2(0, 14)) < 9.0 + r


func _plants() -> void:
	var rng := RandomNumberGenerator.new()
	rng.seed = 1187
	var list: Array = []
	var stones: Array = []
	var share: float = Settings.phone_value(0.55, Settings.quality_value(0.5, 0.8, 1.0, 1.2))
	const ROCKS := ["rock_07", "rock_09", "boulder_01"]
	for i in int(4600 * share):
		var p := Vector2(rng.randf_range(-496, 496), rng.randf_range(-496, 496))
		if not _free(p, 1.2):
			continue
		var s := land.slope(p.x, p.y)
		var bare := open(p)
		var patch := 0.5 + 0.5 * HattinLand._fine.get_noise_2d(p.x * 0.3 + 90.0, p.y * 0.3)
		var wood := (1.0 - smoothstep(0.55, 1.05, Vector2((p.x + 560.0) / 470.0, (p.y + 560.0) / 340.0).length())) * smoothstep(0.34, 0.6, patch)
		var damp := maxf(1.0 - smoothstep(16.0, 60.0, p.distance_to(HattinLand.WELL)), 0.7 * (1.0 - smoothstep(8.0, 22.0, p.distance_to(HattinLand.SPRING))))
		if s < 0.45 and rng.randf() < wood * 0.55 + damp * 0.8 + 0.035 * (1.0 - bare):
			var kind := "oak" if wood > 0.1 and rng.randf() < 0.7 else ("pear" if damp > 0.1 and rng.randf() < 0.6 else "bush")
			list.append([kind, at(p, -0.1), rng.randf_range(0.6, 1.1), rng.randf() * TAU])
		elif s < 0.6 and rng.randf() < 0.16 + 0.30 * (1.0 - bare) + 0.4 * HattinLand.horns(p.x, p.y) / 30.0:
			stones.append([ROCKS[rng.randi() % 3], at(p), rng.randf_range(0.4, 1.5) if bare > 0.5 else rng.randf_range(0.5, 2.4), rng.randf() * TAU])
	# mulberries and figs at the houses
	for q: Array in [[-14.0, 20.0, 1.1], [9.0, 24.0, 1.0], [-28.0, 30.0, 0.9], [33.0, 23.0, 1.0], [-7.0, 33.0, 0.9], [18.0, 8.0, 0.8], [-15.0, 2.0, 1.0], [10.0, -7.0, 1.1], [-44.0, 22.0, 1.0], [34.0, 44.0, 0.9]]:
		list.append(["pear", at(HattinLand.WELL + Vector2(q[0], q[1]), -0.1), q[2], float(q[0])])
	green.plant(list)
	green.rocks(stones)


func _grassy(p: Vector2) -> float:
	var c := land.paint(p.x, p.y)
	var burnt := 0.0
	for q: Vector2 in FIRE:
		burnt = maxf(burnt, 1.0 - smoothstep(3.0, 8.0, q.distance_to(p)))
	return clampf(0.85 - maxf(c.r * 1.6, c.g * 1.1) - _wear.much(p, 0) * 0.9 - burnt * 0.8 - 0.35 * c.b, 0.0, 1.0) * (1.0 - smoothstep(0.24, 0.42, land.slope(p.x, p.y)))


func _walked(p: Vector2) -> bool:
	for o: Array in OPEN:
		if p.distance_to(o[0]) < float(o[1]) + 14.0:
			return true
	return land.near_way(p, 24.0)


## Low flames in thistle, and above all smoke: it leans up the hill with the wind.
func _fire() -> void:
	burning = Node3D.new()
	burning.name = "Burning"
	add_child(burning)
	var mat := StandardMaterial3D.new()
	mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	mat.albedo_color = Color(0.62, 0.59, 0.54, 0.75)
	mat.albedo_texture = EraSmoke.puff()
	mat.billboard_mode = BaseMaterial3D.BILLBOARD_PARTICLES
	mat.vertex_color_use_as_albedo = true
	for i in FIRE.size():
		var p := at(FIRE[i])
		if i < int(Settings.phone_value(3, 6)):
			RojanFire.light_at(burning, p, 0.9)
		var g := GPUParticles3D.new()
		g.amount = maxi(14, int(34 * VFX._q()))
		g.lifetime = 13.0
		g.preprocess = 13.0
		g.position = p + Vector3.UP * 0.6
		g.visibility_aabb = AABB(Vector3(-16, -2, -18), Vector3(90, 50, 36))
		g.visibility_range_end = 620.0
		var pm := ParticleProcessMaterial.new()
		pm.emission_shape = ParticleProcessMaterial.EMISSION_SHAPE_BOX
		pm.emission_box_extents = Vector3(3.4, 0.3, 5.0)
		pm.direction = Vector3(0.8, 0.7, 0.0)
		pm.spread = 16.0
		pm.initial_velocity_min = 0.7
		pm.initial_velocity_max = 1.5
		pm.gravity = Vector3(0.10, 0.05, 0.0)
		pm.scale_min = 2.4
		pm.scale_max = 4.6
		pm.angle_min = 0.0
		pm.angle_max = 360.0
		var curve := Curve.new()
		curve.max_value = 3.0
		curve.add_point(Vector2(0.0, 0.45))
		curve.add_point(Vector2(1.0, 2.6))
		var ct := CurveTexture.new()
		ct.curve = curve
		pm.scale_curve = ct
		var fade := Gradient.new()
		fade.set_color(0, Color(0.55, 0.5, 0.45, 0.0))
		fade.set_color(1, Color(1, 1, 1, 0.0))
		fade.add_point(0.12, Color(0.62, 0.58, 0.52, 0.85))
		fade.add_point(0.65, Color(0.86, 0.84, 0.80, 0.62))
		var ft := GradientTexture1D.new()
		ft.gradient = fade
		pm.color_ramp = ft
		g.process_material = pm
		var q := QuadMesh.new()
		q.size = Vector2.ONE * 3.4
		q.material = mat
		g.draw_pass_1 = q
		burning.add_child(g)


## Ranks of shapes: [kind, middle, ranks, files, which way they look].
func _host(id: String, parts: Array) -> void:
	var root := Node3D.new()
	root.name = id.capitalize()
	add_child(root)
	hosts[id] = root
	var rng := RandomNumberGenerator.new()
	rng.seed = hash(id)
	for part: Array in parts:
		var one := EraThings.make(part[0])
		var xfs: Array[Transform3D] = []
		var yaw := deg_to_rad(float(part[4]))
		var wide := 3.1 if part[0] == "far_foot" else 3.4
		for r in int(part[2]):
			for k in int(part[3]):
				if rng.randf() < 0.14:
					continue
				var o := Vector2((k - float(part[3]) * 0.5) * wide + rng.randf_range(-0.7, 0.7), -r * 3.6 + rng.randf_range(-0.9, 0.9)).rotated(-yaw)
				var p: Vector2 = (part[1] as Vector2) + o
				xfs.append(Transform3D(Basis(Vector3.UP, yaw + rng.randf_range(-0.2, 0.2)).scaled(Vector3.ONE * rng.randf_range(0.94, 1.06)), at(p, -0.02)))
		var mm := MultiMesh.new()
		mm.transform_format = MultiMesh.TRANSFORM_3D
		mm.mesh = one.mesh
		mm.instance_count = xfs.size()
		for i in xfs.size():
			mm.set_instance_transform(i, xfs[i])
		one.free()
		var mi := MultiMeshInstance3D.new()
		mi.multimesh = mm
		mi.visibility_range_begin = 24.0
		mi.visibility_range_end = Settings.phone_value(380.0, 760.0)
		mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		root.add_child(mi)

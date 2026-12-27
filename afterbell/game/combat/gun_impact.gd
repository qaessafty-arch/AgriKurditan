class_name GunImpact
extends RefCounted
## What a round does where it lands, told apart at a glance and by ear:
## soil jumps in a brown spurt, snow in a white one, stone gives pale grit
## and chips that fly off the wall, wood splinters, and a body a small dark
## puff. One soft puff and one little mesh of chips each, flat colours, no
## lights. A picture only: hits and damage are decided elsewhere.

const FAR := 90.0
const HEARD := 40.0
const CHIPS := 9
const LIFE := 0.42
const KINDS := {
	"soil": {"puff": Color(0.76, 0.67, 0.53), "chip": Color(0.33, 0.26, 0.19), "rise": 1.0, "sound": &"impact_soil"},
	"snow": {"puff": Color(0.9, 0.92, 0.95), "chip": Color(0.88, 0.9, 0.93), "rise": 0.9, "sound": &"impact_soil"},
	"stone": {"puff": Color(0.82, 0.8, 0.76), "chip": Color(0.5, 0.48, 0.45), "rise": 0.55, "sound": &"impact_stone"},
	"wood": {"puff": Color(0.7, 0.57, 0.41), "chip": Color(0.62, 0.47, 0.3), "rise": 0.45, "sound": &"impact_wood"},
	"metal": {"puff": Color(0.55, 0.54, 0.52), "chip": Color(1.0, 0.78, 0.42), "rise": 0.25, "sound": &"impact_metal"},
	"leaf": {"puff": Color(0.46, 0.47, 0.33), "chip": Color(0.23, 0.29, 0.12), "rise": 0.5, "sound": &"impact_soil"},
	"water": {"puff": Color(0.86, 0.90, 0.92), "chip": Color(0.80, 0.87, 0.90), "rise": 1.3, "sound": &"splash"},
	"body": {"puff": Color(0.3, 0.07, 0.06), "chip": Color(), "rise": 0.3, "sound": &"impact_body"},
}

static var _chips: ArrayMesh
static var _falling: ArrayMesh
static var _leaf: StandardMaterial3D


## The end of a round's flight from `from` to `to`: finds what it struck
## and shows it.
static func land(parent: Node, from: Vector3, to: Vector3) -> void:
	if parent == null or not parent.is_inside_tree() or not GunFx._seen(parent, to):
		return
	var s := struck(parent, from, to)
	var at: Vector3 = s.get("at", to)
	show(parent, at, s.normal, s.kind)
	leave(parent, at, s)


## What stays after it: a pit, on the wall or on the vehicle it struck;
## a ring on water; a trunk's leaves shaken.
static func leave(parent: Node, at: Vector3, s: Dictionary) -> void:
	match str(s.kind):
		"water":
			WaterFx.ring(parent, at, 0.16, 0.9, 0.4)
			return
		"body", "leaf":
			return
		"wood":
			if s.has("on") and (s.on as Node).has_meta(&"struck"):
				GroundBend.blow(at, 3.5, 0.35)
				_leaves(parent, at)
	var on: Node = s.get("on")
	if on is Car:
		HitMarks.of(on, HitMarks.ON_CAR).pit(at, s.normal, "metal")
	elif not on is RigidBody3D:       # what is thrown about keeps none
		HitMarks.of(parent).pit(at, s.normal, s.kind)


## A few leaves let go of the crown above a trunk that was struck.
static func _leaves(parent: Node, at: Vector3) -> void:
	if _falling == null:
		_falling = _leaf_mesh()
	for i in 2:
		var mi := GunFx._place(parent, _falling)
		mi.material_override = _leaf_mat()
		var from := at + Vector3(randf_range(-1.1, 1.1), randf_range(2.0, 3.2), randf_range(-1.1, 1.1))
		mi.global_transform = Transform3D(Basis(Vector3.UP, randf() * TAU), from)
		var secs := randf_range(2.6, 3.8)
		var tw := mi.create_tween()
		tw.tween_property(mi, "global_position", from + Vector3(Weather.WIND_DIR.x * 1.2, -from.y + at.y - 1.2, Weather.WIND_DIR.y * 1.2), secs)
		tw.parallel().tween_property(mi, "rotation", mi.rotation + Vector3(randf_range(-1, 1), randf_range(2, 5), randf_range(-1, 1)), secs)
		tw.tween_callback(mi.queue_free)


static func _leaf_mat() -> StandardMaterial3D:
	if _leaf == null:
		_leaf = StandardMaterial3D.new()
		_leaf.albedo_color = Color(0.34, 0.37, 0.17)
		_leaf.roughness = 1.0
		_leaf.cull_mode = BaseMaterial3D.CULL_DISABLED
	return _leaf


## Eight small leaves, loose about a middle.
static func _leaf_mesh() -> ArrayMesh:
	var rng := RandomNumberGenerator.new()
	rng.seed = 31
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	for i in 8:
		var c := Vector3(rng.randf_range(-0.7, 0.7), rng.randf_range(-0.8, 0.8), rng.randf_range(-0.7, 0.7))
		var b := Basis.from_euler(Vector3(rng.randf() * TAU, rng.randf() * TAU, 0.0))
		var q := [c + b.x * 0.045, c + b.z * 0.02, c - b.x * 0.045, c - b.z * 0.02]
		st.set_normal(b.y)
		for k: int in [0, 1, 2, 0, 2, 3]:
			st.add_vertex(q[k])
	return st.commit()


## {kind, normal} of whatever is at `to` on the line from `from`; `on` the
## body struck, `at` the water's face where that came first.
static func struck(parent: Node, from: Vector3, to: Vector3) -> Dictionary:
	var dir := (to - from).normalized()
	var q := PhysicsRayQueryParameters3D.create(to - dir * 0.6, to + dir * 0.6, 1)
	var hit := (parent.get_viewport().world_3d.direct_space_state).intersect_ray(q)
	var t := RojanSoldier.terrain
	if t and hit.is_empty() or t and not hit.collider is Car:
		var level := t.water_level(Vector2(to.x, to.z), RojanRiver.WIDTH * 0.5)
		if is_finite(level) and to.y < level + 0.05 and t.height(to.x, to.z) < level - 0.06:
			var back := clampf((level - to.y) / maxf(-dir.y, 0.02), 0.0, 60.0) if dir.y < 0.0 else 0.0
			return {"kind": "water", "normal": Vector3.UP, "at": Vector3(to.x - dir.x * back, level, to.z - dir.z * back)}
	if t and absf(to.y - t.height(to.x, to.z)) < 0.35:
		var surf := Reactions.ground_at(to)
		return {"kind": "snow" if surf == &"snow" else "soil", "normal": t.normal(to.x, to.z, 0.5)}
	if hit.is_empty():
		return {"kind": "body", "normal": -dir}
	return {"kind": str((hit.collider as Node).get_meta(&"struck", "stone")), "normal": hit.normal, "on": hit.collider}


static func show(parent: Node, at: Vector3, normal: Vector3, kind: String) -> void:
	var k: Dictionary = KINDS.get(kind, KINDS.soil)
	var cam := parent.get_viewport().get_camera_3d()
	var far := cam.global_position.distance_to(at) if cam else INF
	if far > FAR:
		return
	var out := normal.normalized() if normal.length() > 0.1 else Vector3.UP
	_puff(parent, at, out, k)
	if kind != "body":
		_throw(parent, at, out, k)
	if far < HEARD:
		Sfx.play_at(k.sound, at, -9.0, randf_range(0.88, 1.12))


static func _puff(parent: Node, at: Vector3, out: Vector3, k: Dictionary) -> void:
	if GunFx._puff == null:
		GunFx._puff = QuadMesh.new()
		GunFx._puff.size = Vector2.ONE
	var mi := GunFx._place(parent, GunFx._puff)
	var m := GunFx._flat(Color(k.puff as Color, 1.0))
	m.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	m.billboard_mode = BaseMaterial3D.BILLBOARD_ENABLED
	m.billboard_keep_scale = true
	m.albedo_texture = VFX.soft_dot()
	mi.material_override = m
	mi.global_position = at + out * 0.08
	mi.scale = Vector3.ONE * 0.3
	var rise: float = k.rise
	var tw := mi.create_tween()
	tw.tween_property(mi, "scale", Vector3.ONE * (0.7 + 0.9 * rise), LIFE).set_ease(Tween.EASE_OUT).set_trans(Tween.TRANS_QUAD)
	tw.parallel().tween_property(mi, "global_position", at + out * (0.25 + 0.45 * rise), LIFE).set_ease(Tween.EASE_OUT)
	tw.parallel().tween_property(m, "albedo_color:a", 0.0, LIFE)
	tw.tween_callback(mi.queue_free)


## Chips fly out of the surface and drop: one mesh of small flakes that
## spreads as it goes.
static func _throw(parent: Node, at: Vector3, out: Vector3, k: Dictionary) -> void:
	if _chips == null:
		_chips = _chip_mesh()
	var mi := GunFx._place(parent, _chips)
	mi.material_override = GunFx._flat(k.chip)
	var up := out
	var side := up.cross(Vector3.RIGHT if absf(up.x) < 0.9 else Vector3.FORWARD).normalized()
	var turned := Basis(side, up, side.cross(up)).rotated(up, randf() * TAU)
	mi.global_transform = Transform3D(turned.scaled_local(Vector3.ONE * 0.25), at + out * 0.03)
	var tw := mi.create_tween()
	tw.tween_property(mi, "scale", Vector3.ONE, LIFE * 0.8).set_ease(Tween.EASE_OUT).set_trans(Tween.TRANS_QUAD)
	tw.parallel().tween_property(mi, "global_position", at + out * 0.3 + Vector3.DOWN * 0.25, LIFE * 0.8).set_ease(Tween.EASE_IN)
	tw.tween_callback(mi.queue_free)


## Flakes scattered in a cone about +Y, seeded so every shot shares it.
static func _chip_mesh() -> ArrayMesh:
	var rng := RandomNumberGenerator.new()
	rng.seed = 77
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	for i in CHIPS:
		var a := TAU * i / CHIPS + rng.randf_range(-0.4, 0.4)
		var c := Vector3(cos(a) * rng.randf_range(0.1, 0.35), rng.randf_range(0.25, 0.75), sin(a) * rng.randf_range(0.1, 0.35))
		for j in 3:
			st.add_vertex(c + Vector3(rng.randf_range(-1, 1), rng.randf_range(-1, 1), rng.randf_range(-1, 1)) * 0.055)
	return st.commit()

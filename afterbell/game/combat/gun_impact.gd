class_name GunImpact
extends RefCounted
## What a round does where it lands, told apart at a glance and by ear:
## soil jumps in a brown spurt, snow in a white one, stone gives pale grit
## and chips that fly off the wall, wood splinters, and a body a small dark
## puff. One soft puff and one little mesh of chips each, flat colours, no
## lights. A picture only: hits and damage are decided elsewhere.

const FAR := 90.0
const HEARD := 40.0
const CHIPS := 6
const LIFE := 0.42
const KINDS := {
	"soil": {"puff": Color(0.5, 0.41, 0.3), "chip": Color(0.33, 0.26, 0.19), "rise": 1.0, "sound": &"impact_soil"},
	"snow": {"puff": Color(0.9, 0.92, 0.95), "chip": Color(0.88, 0.9, 0.93), "rise": 0.9, "sound": &"impact_soil"},
	"stone": {"puff": Color(0.68, 0.65, 0.6), "chip": Color(0.5, 0.48, 0.45), "rise": 0.55, "sound": &"impact_stone"},
	"wood": {"puff": Color(0.55, 0.44, 0.32), "chip": Color(0.62, 0.47, 0.3), "rise": 0.45, "sound": &"impact_wood"},
	"body": {"puff": Color(0.32, 0.12, 0.1), "chip": Color(), "rise": 0.3, "sound": &"impact_body"},
}

static var _chips: ArrayMesh


## The end of a round's flight from `from` to `to`: finds what it struck
## and shows it.
static func land(parent: Node, from: Vector3, to: Vector3) -> void:
	if parent == null or not parent.is_inside_tree() or not GunFx._seen(parent, to):
		return
	var s := struck(parent, from, to)
	show(parent, to, s.normal, s.kind)


## {kind, normal} of whatever is at `to` on the line from `from`.
static func struck(parent: Node, from: Vector3, to: Vector3) -> Dictionary:
	var dir := (to - from).normalized()
	var q := PhysicsRayQueryParameters3D.create(to - dir * 0.6, to + dir * 0.6, 1)
	var hit := (parent.get_viewport().world_3d.direct_space_state).intersect_ray(q)
	var t := RojanSoldier.terrain
	if t and absf(to.y - t.height(to.x, to.z)) < 0.35:
		var surf := Reactions.ground_at(to)
		return {"kind": "snow" if surf == &"snow" else "soil", "normal": Vector3.UP}
	if hit.is_empty():
		return {"kind": "body", "normal": -dir}
	return {"kind": str((hit.collider as Node).get_meta(&"struck", "stone")), "normal": hit.normal}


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
	var m := GunFx._flat(Color(k.puff as Color, 0.75))
	m.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	m.billboard_mode = BaseMaterial3D.BILLBOARD_ENABLED
	m.billboard_keep_scale = true
	m.albedo_texture = VFX.soft_dot()
	mi.material_override = m
	mi.global_position = at + out * 0.08
	mi.scale = Vector3.ONE * 0.18
	var rise: float = k.rise
	var tw := mi.create_tween()
	tw.tween_property(mi, "scale", Vector3.ONE * (0.5 + 0.7 * rise), LIFE).set_ease(Tween.EASE_OUT).set_trans(Tween.TRANS_QUAD)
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
			st.add_vertex(c + Vector3(rng.randf_range(-1, 1), rng.randf_range(-1, 1), rng.randf_range(-1, 1)) * 0.028)
	return st.commit()

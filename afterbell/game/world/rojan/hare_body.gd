class_name HareBody
extends HerdBody
## The hare's body: our own model (tools/assets/build_hare.py), moved by
## HarePose. To its owner it is like any other HerdBody.

const BACK := 0.29                ## metres at the back


func setup(_kind: String, seed_value: int, p_young := false) -> HerdBody:
	kind = "hare"
	young = p_young
	name = "Body"
	_rng.seed = seed_value
	_side = 1.0 if _rng.randf() < 0.5 else -1.0
	size = BACK * _rng.randf_range(0.93, 1.06) * (CHILD if young else 1.0)
	var model := (RojanPreload.fetch(DIR + "/hare.glb") as PackedScene).instantiate() as Node3D
	model.scale = Vector3.ONE * size
	add_child(model)
	skeleton = model.find_children("*", "Skeleton3D", true, false)[0]
	mesh = model.find_children("*", "MeshInstance3D", true, false)[0]
	mesh.material_override = material("hare", "")
	mesh.visibility_range_end = float(Settings.phone_value(70.0, 130.0))
	mesh.extra_cull_margin = 0.3
	pose = HarePose.new()
	pose.setup(skeleton, seed_value)
	pose.step(0.016, 0.0, 0.0, Callable(), 0.0)
	return self


func step(delta: float, speed: float, turning: float, _height: Callable) -> void:
	_owed += delta
	_count += 1
	var cam := get_viewport().get_camera_3d()
	var far := cam.global_position.distance_to(global_position) if cam else 0.0
	if mood != Mood.DEAD and (far > 90.0 or (far > 30.0 and (_count + int(_rng.seed)) % 2 != 0)):
		return
	var dt := minf(_owed, 0.15)
	_owed = 0.0
	if mood == Mood.DEAD:
		_die(dt)
		return
	var still := speed < 0.2
	var ease_in := 1.0 - exp(-5.0 * dt)
	_chew = fmod(_chew + dt, 60.0)
	pose.bow = lerpf(pose.bow, 0.85 if mood == Mood.GRAZE and still else 0.0, ease_in)
	(pose as HarePose).up = lerpf((pose as HarePose).up, 1.0 if mood == Mood.LOOK and still else 0.0, ease_in)
	pose.lie = lerpf(pose.lie, 1.0 if mood == Mood.REST and still else 0.0, ease_in)
	pose.look = pose.look.lerp(Vector2(sin(_chew * 0.5) * 0.3, sin(_chew * 9.0) * 0.03 if mood == Mood.GRAZE else 0.0), ease_in)
	pose.step(dt, speed / size, turning, Callable(), 0.0)


func _head_rest() -> Vector3:
	return skeleton.get_bone_global_rest(skeleton.find_bone("head")).origin + Vector3(0.0, 0.0, 0.14)

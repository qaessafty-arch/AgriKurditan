class_name EagleLook
extends RefCounted
## What is seen and heard of the giant eagle: its model, how its state
## becomes a pose (EaglePose), its beats, the wind about it, and where it
## looks. RojanEagle does the moving.

var _e: RojanEagle
var _wind: AudioStreamPlayer3D
var _look_t := 0.0
var _skipped := 0.0
var tack: MeshInstance3D       ## saddle and girths: nobody has saddled a wild one
var back: MeshInstance3D       ## the feathers that lie where the saddle goes


func build(e: RojanEagle) -> void:
	_e = e
	var ps := load(RojanEagle.files()[0]) as PackedScene
	if ps == null:
		push_error("RojanEagle: no model")
		return
	_e.model = ps.instantiate() as Node3D
	_e.model.name = "Model"
	_e.add_child(_e.model)
	_e.skeleton = _e.model.find_children("*", "Skeleton3D", true, false)[0]
	for mi: MeshInstance3D in _e.model.find_children("*", "MeshInstance3D", true, false):
		# colour and tint are the model's own; the feathers' shape and bars
		# come from one texture
		var m := StandardMaterial3D.new()
		m.vertex_color_use_as_albedo = true
		m.roughness = 0.6
		if mi.name == &"Tack":
			tack = mi
		elif mi.name == &"Back":
			back = mi
		if mi.name in [&"Plumes", &"Back"]:
			m.albedo_texture = load(RojanEagle.files()[1])
			m.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA_SCISSOR
			m.alpha_scissor_threshold = 0.36
			m.alpha_antialiasing_mode = BaseMaterial3D.ALPHA_ANTIALIASING_ALPHA_TO_COVERAGE
			m.cull_mode = BaseMaterial3D.CULL_DISABLED
			m.albedo_color = Color(1.35, 1.3, 1.25)
			m.roughness = 0.74
			m.metallic_specular = 0.3
		mi.material_override = m
		mi.visibility_range_end = 700.0
		mi.extra_cull_margin = 4.0
	_e.pose.setup(_e.skeleton, hash(_e.name))
	_e.pose.beat_down.connect(_on_beat)
	_e.pose.step_down.connect(func(_s: int) -> void:
		if _e.far < 40.0:
			Sfx.play_at(&"hoof_soft", _e.global_position, -20.0, 0.7))
	_wind = AudioStreamPlayer3D.new()
	_wind.stream = Sfx.stream(&"amb_wind")
	_wind.volume_db = -60.0
	_wind.max_distance = 60.0
	_wind.position = Vector3(0, 2.6, 0.6)
	_e.add_child(_wind)


func _on_beat(power: float) -> void:
	_e.beats += 1
	if _e.far < 160.0:
		Sfx.play_at(&"wing_flap", _e.global_position + Vector3.UP * 2.0, lerpf(-14.0, -4.0, power), _e._rng.randf_range(0.9, 1.05))
	if _e.phase == "takeoff" or (_e.phase == "landing" and _e.height < 3.0):
		if _e.is_inside_tree() and _e.far < 60.0:
			VFX.dust(_e.get_parent(), _e.global_position - Vector3.UP * (_e.height - 0.1), 1.6, Color(0.55, 0.49, 0.38))


## Turns the state into the pose.
func show(delta: float) -> void:
	if tack != null and back != null:
		tack.visible = not _e.wild
		back.visible = _e.wild
	var aloft := _e.phase != "ground" and not (_e.phase == "takeoff" and _e._phase_t < RojanEagle.CROUCH_TIME)
	_e.pose.air = 1.0 if aloft else 0.0
	_e.pose.nose = _e.pitch
	_e.pose.bank = _e.bank
	_e.pose.walk = _e.speed if _e.phase == "ground" else 0.0
	_e.pose.brake = 0.0
	_e.pose.sit = 0.0
	_e.pose.rate = 1.05
	match _e.phase:
		"ground":
			_e.pose.beat = 0.0
			_e.pose.fold = 1.0 if _e.speed < 3.0 else 0.72
			var getting := _e.rider != null and _e.rider.saddle.state != "on"
			_e.pose.sit = 1.0 if getting or _e.down_t > 0.0 or _e._still > 25.0 else 0.0
		"takeoff":
			_e.pose.fold = 0.0
			_e.pose.sit = 0.5 if _e._phase_t < RojanEagle.CROUCH_TIME else 0.0
			_e.pose.beat = 0.0 if _e._phase_t < RojanEagle.CROUCH_TIME * 0.7 else 1.0
			_e.pose.rate = 1.75
			if _e._phase_t < RojanEagle.CROUCH_TIME:
				_e.pose.cycle = 0.02          # wings up, ready
				_e.pose.brake = 0.5
		"air":
			_e.pose.fold = clampf((_e.speed - 20.0) / 22.0, 0.0, 0.5) if _e.pose.beat < 0.1 else 0.0
			if _e.down_held:
				_e.pose.fold = 0.52
				_e.pose.beat = 0.0
			_e.pose.rate = 0.95 + _e.pose.beat * 0.55
			if _e.puppet:
				_e.pose.beat = 0.55 if _e.gamma > -0.05 and _e.pitch < 0.05 else 0.0
		"landing":
			_e.pose.fold = 0.0
			var low := 1.0 - clampf((_e.height - 3.0) / 6.0, 0.0, 1.0)
			_e.pose.brake = low
			_e.pose.beat = 0.75 * low
			_e.pose.rate = 1.5
	_mind(delta)
	if _e.far < 50.0 and _e.phase == "ground" and _e.terrain:
		var left := Vector3(cos(_e.yaw), 0.0, -sin(_e.yaw)) * 0.37
		for i in 2:
			var q := _e.global_position + left * (1.0 if i == 0 else -1.0) + _e.forward() * _e.pose.feet[i].z
			_e.pose.foot_y[i] = clampf(_e.ground_at(q.x, q.z, _e.global_position.y) - _e.global_position.y, -0.35, 0.35)
	# far off, every other tick is enough
	_skipped += delta
	if _e.far < 120.0 or Engine.get_physics_frames() % 2 == 0:
		_e.pose.step(_skipped)
		_skipped = 0.0
	_e.pose.wind = clampf(_e.speed / 30.0, 0.0, 1.0) if aloft else 0.0
	var windy := aloft and _e.far < 60.0
	if windy != _wind.playing and _wind.stream:
		_wind.playing = windy
	if windy:
		_wind.volume_db = lerpf(-34.0, -5.0, clampf(_e.speed / 34.0, 0.0, 1.0))
		_wind.pitch_scale = lerpf(0.8, 1.5, clampf(_e.speed / 38.0, 0.0, 1.0))


## Where it looks, and what it does with its bill.
func _mind(delta: float) -> void:
	_e.pose.cry = move_toward(_e.pose.cry, 0.0, delta * 0.9)
	_look_t -= delta
	if _look_t > 0.0:
		return
	_look_t = _e._rng.randf_range(0.7, 2.6)
	_e.pose.preen = 0.0
	if _e.phase == "ground" and _e.speed < 0.5:
		_e.pose.look = Vector2(_e._rng.randf_range(-1.1, 1.1), _e._rng.randf_range(-0.15, 0.25))
		if _e.rider == null and _e._rng.randf() < 0.10:
			_e.pose.preen = 1.0
			_look_t = 3.0
	else:
		_e.pose.look = Vector2(clampf(_e.yaw_rate * 0.6, -0.5, 0.5), 0.0)

extends Node3D
## How smoothly a driven car (or a runner) sits in the picture when the
## screen does not show exactly one frame per physics tick:
##   godot --headless --fixed-fps 90 --path game res://tests/tools/judder.tscn -- [--on=foot]
## Tells how far the car jumps on a 1080p screen from frame to frame beside
## its own smooth way, in pixels. Try --fixed-fps 45, 60, 90, 120, 144.

signal drawn


func _process(_delta: float) -> void:
	drawn.emit()


func _ready() -> void:
	process_priority = 1000      # after everybody has moved
	var foot := "--on=foot" in OS.get_cmdline_user_args()
	var b := StaticBody3D.new()
	var cs := CollisionShape3D.new()
	var box := BoxShape3D.new()
	box.size = Vector3(4000, 2, 4000)
	cs.shape = box
	cs.position.y = -1.0
	b.add_child(cs)
	add_child(b)
	var p := Player.new()
	p.outfit = "peshmerga"
	add_child(p)
	p.global_position = Vector3(0, 0.05, 0)
	var rig := CameraRig.new()
	add_child(rig)
	rig.set_target(p)
	var c: Offroader
	if not foot:
		c = Car.make("offroader") as Offroader
		c.bench_ground = &"road"
		add_child(c)
		c.global_position = Vector3(3, 1.0, 0)
		await _wait(1.0)
		p.enter_vehicle(c)
	p.move_override = Vector2(0, -1)
	await _wait(7.0 if not foot else 2.0)
	var what: Node3D = c if c else p.model
	var at := PackedVector2Array()
	var ground := PackedFloat32Array()
	var last := Vector3.ZERO
	for i in 400:
		await drawn
		var cam := SmoothStep.at(rig.camera)
		var shown := SmoothStep.at(what).origin
		var v := cam.affine_inverse() * shown
		var px := 540.0 / tan(deg_to_rad(rig.camera.fov * 0.5)) / maxf(-v.z, 0.1)
		at.append(Vector2(v.x, v.y) * px)
		ground.append((cam.origin - last).length() if i > 0 else 0.0)
		last = cam.origin
	var worst := 0.0
	var sum := 0.0
	var steps := 0.0
	var mean := 0.0
	for i in range(1, 400):
		mean += ground[i] / 399.0
	for i in range(2, 399):
		var j := (at[i + 1] - 2.0 * at[i] + at[i - 1]).length()
		worst = maxf(worst, j)
		sum += j
		steps += absf(ground[i] - mean) / maxf(mean, 0.0001)
	print("JUDDER %s at %.0f km/h, %d frames/s: %.2f px a frame in the middle, %.1f at worst; the world's own steps are uneven by %.0f%%" % ["on foot" if foot else "driving",
		p.velocity.length() * 3.6, roundi(1.0 / get_process_delta_time()), sum / 397.0, worst, 100.0 * steps / 397.0])
	get_tree().quit()


func _wait(s: float) -> void:
	for i in int(s * Engine.physics_ticks_per_second):
		await get_tree().physics_frame

extends Node3D
## What each vehicle can do, in numbers, on a flat plate and on slopes:
##   godot --headless --fixed-fps 60 --path game res://tests/tools/drive_bench.tscn
## 0-60 km/h, top speed, stopping from 60, turning circle, steepest climb.

const KINDS := ["offroader", "pickup", "wagon", "truck"]
var ground := &"road"
var kinds := KINDS.duplicate()      ## --kind= for one: three can then run side by side


func _ready() -> void:
	for a in OS.get_cmdline_user_args():
		if a.begins_with("--ground="):
			ground = StringName(a.trim_prefix("--ground="))
		elif a.begins_with("--kind="):
			kinds = [a.trim_prefix("--kind=")]
	for k: String in kinds:
		await _bench(k)
	get_tree().quit()


func _plate(tilt: float) -> StaticBody3D:
	var b := StaticBody3D.new()
	var cs := CollisionShape3D.new()
	var box := BoxShape3D.new()
	box.size = Vector3(4000, 2, 4000)
	cs.shape = box
	cs.position.y = -1.0
	b.add_child(cs)
	b.rotation.x = tilt
	add_child(b)
	return b


func _car(kind: String, tilt: float) -> Offroader:
	var c := Car.make(kind) as Offroader
	c.bench_ground = ground
	add_child(c)
	c.global_transform = Transform3D(Basis(Vector3.RIGHT, tilt), Basis(Vector3.RIGHT, tilt) * Vector3(0, c.ride + 0.1, 0))
	c.driver = Player.new()
	await _steps(40)
	c.drive.running = true
	c._starting = 0.0
	return c


func _steps(n: int) -> void:
	for i in n:
		await get_tree().physics_frame


func _bench(kind: String) -> void:
	var b := _plate(0.0)
	var c := await _car(kind, 0.0)
	c.drive_input(1.0, 0.0, false)
	var t60 := -1.0
	for i in 60 * 40:
		await get_tree().physics_frame
		if t60 < 0.0 and c.forward_speed() > 16.67:
			t60 = i / 60.0
	var top := c.forward_speed()
	while c.forward_speed() > 16.67:
		c.drive_input(-1.0, 0.0, false)
		await get_tree().physics_frame
	var from := c.global_position
	var n := 0
	while c.forward_speed() > 0.7 and n < 900:
		n += 1
		c.drive_input(-1.0, 0.0, false)
		await get_tree().physics_frame
	var stop := c.global_position.distance_to(from)
	# a turn at 40 km/h: how hard it corners, how far it leans
	c.drive_input(1.0, 0.0, false)
	n = 0
	while c.forward_speed() < 11.1 and n < 1200:
		n += 1
		await get_tree().physics_frame
	var g := 0.0
	var lean := 0.0
	for i in 240:
		c.drive_input(1.0 if c.forward_speed() < 11.1 else 0.0, 1.0, false)
		await get_tree().physics_frame
		if i > 90:
			g = maxf(g, absf(c.angular_velocity.y) * c.linear_velocity.length() / 9.8)
			lean = maxf(lean, rad_to_deg(asin(clampf(absf(c.global_basis.x.y), 0.0, 1.0))))
	c.driver.free()
	c.queue_free()
	b.queue_free()
	await _steps(3)
	var climb := 0
	for deg: int in [10, 15, 20, 25, 30, 35, 40]:
		var a := deg_to_rad(deg)
		b = _plate(a)
		c = await _car(kind, a)
		var y := c.global_position.y
		c.drive_input(1.0, 0.0, false)
		await _steps(420)
		if c.global_position.y - y > 3.0:
			climb = deg
		c.driver.free()
		c.queue_free()
		b.queue_free()
		await _steps(3)
		if climb < deg:
			break
	print("BENCH %s on %s: 0-60 %.1f s, top %.0f km/h, stops from 60 in %.0f m, corner %.2f g, lean %.1f deg, climbs %d deg" % [kind, ground if ground != &"" else &"firm", t60, top * 3.6, stop, g, lean, climb])

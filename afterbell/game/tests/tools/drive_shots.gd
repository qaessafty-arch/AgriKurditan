extends Node
## Drives a vehicle over real ground in Rojan and takes pictures of what it
## throws up and leaves behind (Rojan is loaded once):
##   xvfb-run godot --fixed-fps 30 --path game res://tests/tools/drive_shots.tscn -- --out=DIR [--on=dust,mud,snow,road] [--ride=pickup] [--views=side,behind] [--at=x,z] [--yaw=deg] [--quality=high]
## [day (a season is 7), weather, where, which way]
const WHEN := {"dust": ["11", "clear", "-930,850", "20"], "road": ["11", "clear", "-1230,882", "-70"],
	"mud": ["4", "rain", "-930,850", "20"], "snow": ["25", "rain", "-930,850", "20"]}
const VIEWS := {"side": [6.5, Vector3(-7.5, 1.5, 4.5), 1.5], "behind": [6.8, Vector3(2.4, 2.2, 13.0), 2.0],
	"wheel": [7.2, Vector3(-3.2, 0.7, 4.6), 1.2], "track": [7.9, Vector3(-2.0, 4.2, 9.0), 4.0]}
var rj: Rojan
var cam: Camera3D
var args := {}


func _ready() -> void:
	for a in OS.get_cmdline_user_args():
		var kv := a.trim_prefix("--").split("=", true, 1)
		args[kv[0]] = kv[1] if kv.size() > 1 else "1"
	Settings.set_value("graphics/quality", str(args.get("quality", "high")), false)
	RojanSave.on = false
	RojanFilm.on = false
	Campaign.world.hour = 10.0
	RenderingServer.render_loop_enabled = false
	rj = (load(Rojan.SCENE_PATH) as PackedScene).instantiate()
	add_child(rj)
	await get_tree().process_frame
	cam = Camera3D.new()
	cam.fov = 48.0
	cam.far = 4000.0
	add_child(cam)
	print("DRIVE map ready after %d s" % (Time.get_ticks_msec() / 1000))
	for on: String in str(args.get("on", "dust,mud,snow")).split(","):
		await _drive(on)
	get_tree().quit()


func _drive(on: String) -> void:
	var w: Array = WHEN[on]
	var yaw := deg_to_rad(float(args.get("yaw", w[3])))
	rj.shot_setup({"at": args.get("at", w[2]), "yaw": str(rad_to_deg(yaw)), "weather": w[1], "day": w[0], "hour": args.get("hour", "10")})
	rj.snow.lying = 1.0 if on == "snow" else 0.0     # settled already
	for i in 10:
		await get_tree().physics_frame
	if w[1] == "rain":
		Weather.set_wetness(1.0)
	yaw = _open_way(yaw)
	var c: Offroader = rj.car
	for o in rj.rides.cars:
		if o.kind == str(args.get("ride", "pickup")):
			c = o
	rj.rides._park(c, rj.player.global_position, yaw)
	await get_tree().physics_frame
	rj.player.global_position = c.global_position
	if not rj.player.enter_vehicle(c):
		push_error("could not get in")
	rj.hud.visible = args.has("hud")
	cam.current = true
	var left := Array(str(args.get("views", "side,behind,wheel,track")).split(","))
	var t := 0.0
	while not left.is_empty():
		rj.player.move_override = Vector2(0.0 if t < 6.9 else 0.35, -1.0)
		var v: Array = VIEWS[left[0]]
		# only the last second before a picture is drawn (the clouds live by it)
		RenderingServer.render_loop_enabled = float(v[0]) - t < 1.7
		await get_tree().process_frame
		var flat := Basis(Vector3.UP, c.global_basis.get_euler().y)
		var p := c.global_position + flat * (v[1] as Vector3)
		p.y = maxf(p.y, rj.terrain.height(p.x, p.z) + 0.6)
		cam.global_position = p
		cam.look_at(c.global_position + flat * Vector3(0, 0.3, v[2]))
		t += 1.0 / 30.0
		if t < float(v[0]):
			continue
		await RenderingServer.frame_post_draw
		get_viewport().get_texture().get_image().save_png("%s/%s_%s.png" % [args.get("out", "."), on, left[0]])
		print("DRIVE %s %s: %.0f km/h on '%s' slip %.2f dust %.2f clods %.2f tracks %d mud %.2f snow %.2f season %s at %d s" % [on, left.pop_front(), c.forward_speed() * 3.6, c.on, c.slip, c.spray.amount, c.spray.flying, TyreTracks.of(c.get_parent()).laid, c.mud, c.snowed, rj.land_now.get("name"), Time.get_ticks_msec() / 1000])
	RenderingServer.render_loop_enabled = false
	c.linear_velocity = Vector3.ZERO
	rj.player.move_override = Vector2.INF
	rj.player.exit_vehicle()
	await get_tree().physics_frame


## The heading with the longest clear run, tried from `yaw` round.
func _open_way(yaw: float) -> float:
	var q := PhysicsShapeQueryParameters3D.new()
	var ball := SphereShape3D.new()
	ball.radius = 1.6
	q.shape = ball
	q.exclude = [rj.player.get_rid()]
	var best := yaw
	var most := 0.0
	for i in 36:
		var a := yaw + TAU * i / 36.0
		var way := Vector3(-sin(a), 0, -cos(a))
		var far := 0.0
		var p := rj.player.global_position
		var h := rj.terrain.height(p.x, p.z)
		while far < 110.0:
			p += way * 2.5
			var g := rj.terrain.height(p.x, p.z)
			q.transform = Transform3D(Basis.IDENTITY, Vector3(p.x, g + 2.2, p.z))
			if absf(g - h) > 0.55 or not rj.get_world_3d().direct_space_state.intersect_shape(q, 1).is_empty():
				break
			h = g
			far += 2.5
		if far > most:
			most = far
			best = a
	print("DRIVE way %d degrees, %d m clear" % [rad_to_deg(best), most])
	return best

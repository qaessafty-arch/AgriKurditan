extends Node
## The game as it is played: the real map, the real camera behind the player
## and the screen's own HUD, one picture after another (Rojan loads once):
##   xvfb-run godot --fixed-fps 30 --path game res://tests/tools/play_shots.tscn -- --out=DIR [--quality=high] [--only=run,drive]
## name: [x,z, yaw, pose, seconds until the picture]
const SHOTS := {
	"village": ["-9,150", "200", "stand", 1.5], "run": ["-930,850", "20", "run", 2.2], "crouch": ["-930,850", "20", "crouch", 1.5],
	"prone": ["-930,850", "20", "prone", 2.0], "drive": ["-1230,882", "-70", "drive", 5.0], "drive_fast": ["-1230,882", "-70", "drive", 8.0],
	"camp": ["-1303,908", "20", "walk", 1.6], "tents": ["-1298,880", "-30", "stand", 1.5],
	"square": ["-1109,-546", "60", "stand", 2.5], "lane": ["-1109,-552", "150", "walk", 1.6], "market": ["-1095,-530", "60", "stand", 1.5], "edge": ["-1060,-500", "50", "run", 1.5],
	"steer": ["-1230,882", "-70", "steer", 5.0]}
var rj: Rojan
var args := {}


func _ready() -> void:
	for a in OS.get_cmdline_user_args():
		var kv := a.trim_prefix("--").split("=", true, 1)
		args[kv[0]] = kv[1] if kv.size() > 1 else "1"
	Settings.as_phone = args.has("phone")          # as a phone draws it
	Settings.set_value("graphics/quality", str(args.get("quality", "high")), false)
	Settings.set_value("graphics/resolution_scale", float(args.get("scale", "0.9")), false)     # a strong phone's
	RojanSave.on = false
	RojanFilm.on = false
	RenderingServer.render_loop_enabled = false
	rj = (load(Rojan.SCENE_PATH) as PackedScene).instantiate()
	add_child(rj)
	await get_tree().process_frame
	for shot: String in str(args.get("only", ",".join(SHOTS.keys()))).split(","):
		await _shoot(shot)
	print("PLAY done")
	get_tree().quit()


func _shoot(shot: String) -> void:
	var w: Array = SHOTS[shot]
	var at := str(args.get("at", w[0]))
	rj.shot_setup({"at": at, "yaw": str(args.get("yaw", w[1])), "weather": str(args.get("weather", "clear")), "day": str(args.get("day", "11")), "hour": str(args.get("hour", "10"))})
	for c in rj.get_children():
		if c is Camera3D:
			(c as Camera3D).current = false
	rj.rig.camera.current = true
	rj.hud.visible = true
	if args.has("snow"):
		rj.snow.lying = float(args.snow)
	var p := rj.player
	var yaw := deg_to_rad(float(args.get("yaw", w[1])))
	p.facing = Vector3(-sin(yaw), 0, -cos(yaw))
	p.model.rotation.y = atan2(p.facing.x, p.facing.z)
	rj.rig.yaw = yaw + (0.5 if w[2] in ["crouch", "prone"] else 0.0)
	rj.rig.pitch = -14.0
	rj.rig.snap()
	match str(w[2]):
		"run": p.move_override = Vector2(0, -1)
		"walk": p.move_override = Vector2(0, -0.4)
		"crouch": p.set_crouch(true)
		"prone": p.low.lie()
		"drive", "steer":
			var c: Offroader = rj.car
			for o in rj.rides.cars:
				if o.kind == str(args.get("ride", "pickup")):
					c = o
			rj.rides._park(c, p.global_position, yaw)
			await get_tree().physics_frame
			p.global_position = c.global_position
			p.enter_vehicle(c)
			p.move_override = Vector2(0, -1)
	var until := float(w[3])
	for i in int(until * 30.0):
		RenderingServer.render_loop_enabled = i > int(until * 30.0) - int(args.get("drawn", "8"))
		await get_tree().process_frame
		if str(w[2]) == "steer" and i == int(until * 30.0) - 25:
			_thumbs(true)
	await RenderingServer.frame_post_draw
	get_viewport().get_texture().get_image().save_png("%s/%s.png" % [args.get("out", "."), shot])
	print("PLAY %s: %s, %d draws, %d k triangles" % [shot, p.global_position.round(), RenderingServer.get_rendering_info(RenderingServer.RENDERING_INFO_TOTAL_DRAW_CALLS_IN_FRAME), RenderingServer.get_rendering_info(RenderingServer.RENDERING_INFO_TOTAL_PRIMITIVES_IN_FRAME) / 1000])
	if args.has("parts"):
		await _parts(rj, 2 if args.parts == "1" else int(args.parts))
	RenderingServer.render_loop_enabled = false
	if str(w[2]) == "steer":
		_thumbs(false)
	p.move_override = Vector2.INF
	if p.vehicle:
		p.vehicle.linear_velocity = Vector3.ZERO
		p.exit_vehicle(true)
	p.set_crouch(false)
	await get_tree().physics_frame


func _cost() -> Vector2i:
	for i in 2:
		await RenderingServer.frame_post_draw
	return Vector2i(RenderingServer.get_rendering_info(RenderingServer.RENDERING_INFO_TOTAL_DRAW_CALLS_IN_FRAME), RenderingServer.get_rendering_info(RenderingServer.RENDERING_INFO_TOTAL_PRIMITIVES_IN_FRAME))


## What each part of the world costs in this view (--parts[=least draws told]).
func _parts(of: Node, least: int) -> void:
	get_tree().paused = true
	var all := await _cost()
	for c in of.get_children():
		if c is Node3D and (c as Node3D).visible:
			(c as Node3D).visible = false
			var less := all - await _cost()
			(c as Node3D).visible = true
			if less.x >= least or less.y > 4000:
				print("PART %s: %d draws, %d k" % [c.name, less.x, less.y / 1000])
	get_tree().paused = false


## A thumb that turns the wheel half round, and one on the gas.
func _thumbs(down: bool) -> void:
	var pad: DrivePad = rj.hud.drive_pad
	rj.player.move_override = Vector2.INF
	var mid := pad.wheel.get_global_rect().get_center()
	var g := pad.gas.get_global_rect()
	for a: Array in [[pad.wheel, mid + Vector2(0, -90), 0], [pad.gas, g.get_center(), 1]]:
		var t := InputEventScreenTouch.new()
		t.index = a[2]
		t.position = a[1]
		t.pressed = down
		(a[0] as TouchControl)._touch_input(t)
	if down and pad.wheel.visible:
		var d := InputEventScreenDrag.new()
		d.position = mid + Vector2(60, -60)
		d.relative = Vector2(60, 30)
		pad.wheel._touch_input(d)

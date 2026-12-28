extends Node
## Pictures of the land beyond the old mountains (F113), and of the herd out
## on the grass:
##   xvfb-run godot --fixed-fps 30 --path game res://tests/tools/outland_shots.tscn -- --out=DIR [--quality=high] [--only=valley,gorge]
## name: where the camera stands, how high over the ground, what it looks at, how high that is
const VIEWS := {
	"valley": [Vector2(-2110, 1200), 12.0, Vector2(-2400, 640), 0.0],
	"hamlet": [Vector2(-2352, 700), 5.0, Vector2(-2415, 758), 2.0],
	"gorge": [Vector2(2290, -330), 10.0, Vector2(2250, 60), -30.0],
	"cliffs": [Vector2(2060, 690), 6.0, Vector2(2330, 980), 30.0],
	"north": [Vector2(300, -2262), 6.0, Vector2(800, -2420), 60.0],
	"hills": [Vector2(-300, 2090), 6.0, Vector2(200, 2300), 10.0],
	"pass": [Vector2(-1700, 1018), 3.0, Vector2(-1990, 975), 4.0],
	"camp": [Vector2(262, 2256), 4.0, Vector2(310, 2294), 1.0],
}
var rj: Rojan
var cam: Camera3D
var out := ""


func _ready() -> void:
	var quality := "high"
	var only := PackedStringArray()
	for a in OS.get_cmdline_user_args():
		if a.begins_with("--out="):
			out = a.trim_prefix("--out=")
		if a.begins_with("--quality="):
			quality = a.trim_prefix("--quality=")
		if a.begins_with("--only="):
			only = a.trim_prefix("--only=").split(",")
	Settings.set_value("graphics/quality", quality, false)
	RojanSave.on = false
	RojanFilm.on = false
	Campaign.new_campaign()
	Campaign.world.hour = 10.0
	RenderingServer.render_loop_enabled = false
	rj = (load(Rojan.SCENE_PATH) as PackedScene).instantiate()
	add_child(rj)
	await get_tree().process_frame
	print("LOADED ", Time.get_ticks_msec())
	rj.hud.visible = false
	cam = Camera3D.new()
	cam.fov = 60.0
	cam.far = 6000.0
	add_child(cam)
	for id: String in VIEWS:
		if only.is_empty() or id in only:
			var v: Array = VIEWS[id]
			await _go(v[0])
			_look(v[0], v[1], v[2], v[3])
			await _save(id)
	if only.is_empty() or "herd" in only:
		await _herd()
	print("SHOTS done")
	get_tree().quit()


func _go(p: Vector2) -> void:
	rj.shot_setup({"at": "%f,%f" % [p.x, p.y], "yaw": "0", "weather": "clear", "day": "11", "hour": "10"})
	rj.hud.visible = false
	await rj.chunks.build_all_now(rj.terrain.ground(p))
	for i in 90:
		await get_tree().physics_frame


func _look(p: Vector2, up: float, to: Vector2, high: float) -> void:
	cam.current = true
	cam.global_position = rj.terrain.ground(p) + Vector3.UP * up
	cam.look_at(rj.terrain.ground(to) + Vector3.UP * high)


func _herd() -> void:
	var land := rj.land
	land.claim()
	await _go(HomesteadRules.AT)
	for i in 160:
		if land.place("fold", HomesteadRules.AT + Vector2.from_angle(i * 2.4) * sqrt(i) * 0.9, 0.0) == "":
			break
	land.things[0].done = int(HomesteadRules.BUILDS.fold.work)
	land.show_thing(0)
	land.stock = {"sheep": 2, "goat": 4}
	land.herd.refresh()
	var g := land.herd.grazing
	g.lead_out(land.things[0])
	var gate := HomesteadGrazing.gate(land.things[0], 2.0)
	var to := gate
	for i in 400:
		var p := gate + Vector2.from_angle(i * 2.4) * (32.0 + i * 0.12)
		if g.grass(p) > 0.8:
			to = p
			break
	var here := gate
	while here.distance_to(to) > 0.5:
		here = here.move_toward(to, 0.05)
		rj.player.global_position = rj.terrain.ground(here) + Vector3.UP * 0.05
		rj.player.facing = Vector3(to.x - here.x, 0, to.y - here.y).normalized()
		await get_tree().physics_frame
	for i in 200:
		await get_tree().physics_frame
	var side := (to - gate).normalized().orthogonal()
	_look(here + side * 7.0, 1.7, here - (to - gate).normalized() * 3.0, 0.6)
	await _save("herd_follow")
	g.turn_out()
	for i in 500:
		await get_tree().physics_frame
	_look(g.at + side * 6.0, 1.3, g.at, 0.5)
	await _save("herd_graze")
	var one: Node3D = land.herd.beasts[0].body
	for a in land.herd.beasts:
		if a.bell:
			one = a.body
	cam.global_position = one.global_transform * Vector3(1.4, 0.9, 1.3)
	cam.look_at(one.global_position + Vector3.UP * 0.55)
	await _save("bell")


func _save(named: String) -> void:
	RenderingServer.render_loop_enabled = true
	for i in 3:
		await get_tree().process_frame
	await RenderingServer.frame_post_draw
	get_viewport().get_texture().get_image().save_png("%s/%s.png" % [out, named])
	print("SHOT ", named, " draws ", RenderingServer.get_rendering_info(RenderingServer.RENDERING_INFO_TOTAL_DRAW_CALLS_IN_FRAME), " tris ", RenderingServer.get_rendering_info(RenderingServer.RENDERING_INFO_TOTAL_PRIMITIVES_IN_FRAME))
	RenderingServer.render_loop_enabled = false

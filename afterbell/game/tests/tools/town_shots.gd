extends Node
## Pictures of the towns and villages (F115), and what each costs to draw:
##   xvfb-run godot --fixed-fps 30 --path game res://tests/tools/town_shots.tscn -- --out=DIR [--quality=high] [--phone=1] [--only=valley_over]
## Only map positions are used, so it runs on an older build for "before".
## name: where the camera stands, how high over the ground, what it looks at, how high that is
const VIEWS := {
	"valley_over": [Vector2(-2184, 330), 62.0, Vector2(-2184, 160), 0.0],
	"valley_square": [Vector2(-2194, 196), 2.3, Vector2(-2178, 176), 1.3],
	"valley_street": [Vector2(-2184, 238), 2.2, Vector2(-2186, 184), 1.5],
	"hills_over": [Vector2(-1130, 2230), 55.0, Vector2(-1240, 2365), 0.0],
	"hills_square": [Vector2(-1236, 2343), 2.4, Vector2(-1243, 2364), 1.4],
	"market_over": [Vector2(250, 700), 58.0, Vector2(390, 765), 0.0],
	"market_street": [Vector2(415, 728), 2.4, Vector2(392, 752), 1.4],
	"village": [Vector2(-2210, 1400), 14.0, Vector2(-2280, 1442), 0.0],
	"hamlet": [Vector2(-45, 585), 6.0, Vector2(-20, 632), 1.0],
	"plain": [Vector2(-2060, 700), 110.0, Vector2(-2250, 1300), 0.0],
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
		if a == "--phone=1":
			Settings.as_phone = true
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
			if id.ends_with("_street"):
				v = _street(RojanTerrain.PLACES[id.replace("_street", "_town")])
			await _go(v[0])
			_look(v[0], v[1], v[2], v[3])
			for i in 130:              # its people come out, one at a time
				await get_tree().physics_frame
			await _save(id)
	print("SHOTS done")
	get_tree().quit()


## Down the widest lane of a town, from its last houses to the square. Nothing
## moves it but the town itself: the same town gives the same view.
func _street(pl: Dictionary) -> Array:
	var c: Vector2 = pl.at
	var from := float(pl.radius) * 0.66
	var best := [0.0, c]
	for i in 72:
		var d := Vector2.from_angle(TAU * i / 72.0)
		var room := 99.0
		for b: Node3D in rj.settlements.buildings:
			var q := Vector2(b.position.x, b.position.z)
			room = minf(room, q.distance_to(Geometry2D.get_closest_point_to_segment(q, c + d * from, c + d * 26.0)))
		room = minf(room, rj.terrain.road_distance(c + d * from) * 0.5 + 4.0)
		if room > float(best[0]):
			best = [room, c + d * from]
	return [best[1], 2.2, c, 1.5]


func _go(p: Vector2) -> void:
	rj.shot_setup({"at": "%f,%f" % [p.x, p.y], "yaw": "0", "weather": "clear", "day": "11", "hour": "10"})
	rj.hud.visible = false
	await rj.chunks.build_all_now(rj.terrain.ground(p))
	for i in 30:
		await get_tree().physics_frame


func _look(p: Vector2, up: float, to: Vector2, high: float) -> void:
	cam.current = true
	cam.global_position = rj.terrain.ground(p) + Vector3.UP * up
	cam.look_at(rj.terrain.ground(to) + Vector3.UP * high)


func _out() -> int:
	var n := 0
	for f: RojanFolk in rj.settlements.find_children("*", "RojanFolk", true, false):
		n += f.people.size() if f.visible else 0
	return n


func _save(named: String) -> void:
	RenderingServer.render_loop_enabled = true
	for i in 3:
		await get_tree().process_frame
	await RenderingServer.frame_post_draw
	get_viewport().get_texture().get_image().save_png("%s/%s.png" % [out, named])
	print("SHOT ", named, " draws ", RenderingServer.get_rendering_info(RenderingServer.RENDERING_INFO_TOTAL_DRAW_CALLS_IN_FRAME), " tris ", RenderingServer.get_rendering_info(RenderingServer.RENDERING_INFO_TOTAL_PRIMITIVES_IN_FRAME), " people ", _out())
	if "--parts" in OS.get_cmdline_user_args():
		await _parts()
	RenderingServer.render_loop_enabled = false


## What each part of this view costs, by hiding it alone.
func _parts() -> void:
	var s := rj.settlements
	var all := func(n: Node) -> bool: return n is GeometryInstance3D and (n as Node3D).is_visible_in_tree()
	var kinds := {
		"people": s.find_children("*", "RojanFolk", true, false),
		"houses": s.buildings.map(func(b: Node3D) -> Node: return b.get_node_or_null("Mesh")).filter(func(n: Node) -> bool: return n != null),
		"things in and by the houses": s.buildings.reduce(func(sum: Array, b: Node3D) -> Array: return sum + b.get_children().filter(func(n: Node) -> bool: return n.name != "Mesh" and n is GeometryInstance3D), []),
		"props": s.props,
		"the rest of the settlements": s.get_children().filter(func(n: Node) -> bool: return all.call(n) and not n in s.props and not n in s.buildings),
	}
	var was := _count()
	for k: String in kinds:
		var hid: Array = (kinds[k] as Array).filter(func(n: Node) -> bool: return n is Node3D and (n as Node3D).visible)
		for n: Node3D in hid:
			n.visible = false
		var now := await _drawn()
		for n: Node3D in hid:
			n.visible = true
		print("  %s: draws %d tris %d" % [k, was.x - now.x, was.y - now.y])
	for l: Light3D in rj.find_children("*", "DirectionalLight3D", true, false):
		l.shadow_enabled = false
	var bare := await _drawn()
	print("  shadows: draws %d tris %d" % [was.x - bare.x, was.y - bare.y])
	for l: Light3D in rj.find_children("*", "DirectionalLight3D", true, false):
		l.shadow_enabled = true


func _count() -> Vector2i:
	return Vector2i(RenderingServer.get_rendering_info(RenderingServer.RENDERING_INFO_TOTAL_DRAW_CALLS_IN_FRAME), RenderingServer.get_rendering_info(RenderingServer.RENDERING_INFO_TOTAL_PRIMITIVES_IN_FRAME))


func _drawn() -> Vector2i:
	for i in 2:
		await get_tree().process_frame
	await RenderingServer.frame_post_draw
	return _count()

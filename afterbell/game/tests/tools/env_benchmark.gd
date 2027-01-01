extends Node
## The environment benchmark (docs/claude/REALISM_AUDIT.md): the same six
## views of the Rojan map every time, each with a picture and what it costs,
## and a short walk that looks for spikes. Run by tools/env_benchmark.sh.
##   --out=DIR --quality=low|medium|high|ultra [--phone=1] [--day=3]
##   [--only=meadow,forest] [--walk=12]

## name: [where the camera stands, what it looks at, hour, metres up, extra height looked at]
const VIEWS := {
	"forest": [Vector2(-1418, -580), Vector2(-1460, -560), 9.0, 1.7, 0.0],
	"meadow": [Vector2(-1290, -420), Vector2(-1360, -480), 9.0, 1.7, 0.0],
	"edge": [Vector2(-1345, -478), Vector2(-1420, -520), 16.0, 1.7, 0.0],
	"valley": [Vector2(-1240, -420), Vector2(-1000, 300), 9.0, 4.0, 0.0],
	# the market town from its road, in its hall, and the lake from the landing
	"town": [Vector2(300, 790), Vector2(385, 762), 12.0, 1.7, 0.0],
	"town_hall": [Vector2(372, 768), Vector2(400, 755), 11.0, 1.7, 0.0],
	"lake": [Vector2(70, 846), Vector2(-90, 880), 10.0, 1.7, 0.0],
	"village": [Vector2(-1180, -470), Vector2(-1110, -560), 16.0, 1.7, 0.0],
	# the Cliff Country (F117): the range from the film's spot, a cliff's foot,
	# the post on its shelf, and down into the dry gorge
	"cliffs": [Vector2(2060, 690), Vector2(2330, 980), 16.6, 14.0, 12.0],
	"cliff_foot": [Vector2(2236, 40), Vector2(2262, -60), 12.0, 1.7, 14.0],
	"cliff_post": [Vector2(2226, 790), Vector2(2330, 900), 10.0, 2.5, 6.0],
	"gorge": [Vector2(2290, -330), Vector2(2250, 60), 10.0, 14.0, -50.0],
	"scree": [Vector2(2336, 1080), Vector2(2352, 1030), 11.0, 6.0, 0.0],
	# the other mountains (F119): the high north, the pass, the ranges over the
	# Varn hills, the scarp of the western valley, the terraced southern hills
	"north": [Vector2(-60, -2060), Vector2(-240, -1800), 14.0, 4.0, 30.0],
	"pass": [Vector2(-110, -1380), Vector2(-60, -1700), 10.0, 3.0, 30.0],
	"high_shelf": [Vector2(1180, -2200), Vector2(1330, -2480), 15.0, 5.0, 30.0],
	"varn": [Vector2(1180, -960), Vector2(1500, -900), 15.0, 4.0, 40.0],
	"scarp": [Vector2(-2290, -600), Vector2(-2600, -760), 9.0, 3.0, 40.0],
	"south": [Vector2(300, 2180), Vector2(60, 2480), 15.0, 4.0, 25.0],
	"west": [Vector2(-2380, -100), Vector2(-1900, -300), 16.0, 6.0, 60.0],
	"floor": [Vector2(-1436, -596), Vector2(-1440, -600), 12.0, 1.6, -1.3],
}

var rj: Rojan


func _ready() -> void:
	var a := {"out": "user://", "quality": "high", "day": "3", "walk": "0", "only": ""}
	for s in OS.get_cmdline_user_args():
		var kv := s.trim_prefix("--").split("=", true, 1)
		a[kv[0]] = kv[1] if kv.size() > 1 else "1"
	Settings.set_value("graphics/quality", a.quality, false)
	Settings.set_value("graphics/resolution_scale", 1.0, false)
	Settings.as_phone = a.has("phone")
	Campaign.world.day = int(a.day)
	var t0 := Time.get_ticks_msec()
	rj = (load(Rojan.SCENE_PATH) as PackedScene).instantiate()
	add_child(rj)
	await get_tree().process_frame
	print("BENCH load ms=%d renderer=%s quality=%s phone=%s day=%s" % [Time.get_ticks_msec() - t0, RenderingServer.get_current_rendering_method(), a.quality, a.has("phone"), a.day])
	for id: String in VIEWS:
		if a.only != "" and not id in str(a.only).split(","):
			continue
		await _view(id, str(a.out))
	if int(a.walk) > 0:
		await _walk(int(a.walk))
	get_tree().quit()


func _view(id: String, out: String) -> void:
	var v: Array = VIEWS[id]
	var g := rj.terrain.ground(v[0])
	var t := rj.terrain.ground(v[1])
	# the target is level with the camera, plus the view's own extra
	await rj.shot_setup({"weather": "clear", "hour": str(v[2]), "cam": "%f,%f,%f" % [g.x, v[3], g.z],
			"look": "%f,%f,%f" % [t.x, t.z, g.y + v[3] - t.y + v[4]], "at": "%f,%f" % [g.x, g.z], "lift": "-30"})
	rj.near_trees.gather(g)
	for i in 6:
		await get_tree().process_frame
	var ms := await _frames(5)
	print("BENCH %s draws=%d tris=%dk ms_median=%.0f ms_worst=%.0f video_mb=%d nodes=%d" % [id, _info(RenderingServer.RENDERING_INFO_TOTAL_DRAW_CALLS_IN_FRAME), _info(RenderingServer.RENDERING_INFO_TOTAL_PRIMITIVES_IN_FRAME) / 1000, ms[ms.size() / 2], ms[-1], _info(RenderingServer.RENDERING_INFO_VIDEO_MEM_USED) / 1048576, get_tree().get_node_count()])
	get_viewport().get_texture().get_image().save_png("%s/%s.png" % [out, id])


## A walk of n metres from the meadow into the wood, the streaming running:
## its worst frame against its usual one.
func _walk(n: int) -> void:
	var from: Vector2 = VIEWS.edge[0]
	var to: Vector2 = VIEWS.edge[1]
	var cam := get_viewport().get_camera_3d()
	var ms: Array[float] = []
	for i in n:
		var p := from.move_toward(to, i)
		var g := rj.terrain.ground(p)
		rj.player.global_position = g + Vector3.DOWN * 30.0
		cam.global_position = g + Vector3.UP * 1.7
		ms.append_array(await _frames(1))
	ms.sort()
	print("BENCH walk metres=%d ms_median=%.0f ms_worst=%.0f" % [n, ms[ms.size() / 2], ms[-1]])


## The times of the next n frames, sorted, in milliseconds.
func _frames(n: int) -> Array[float]:
	var ms: Array[float] = []
	for i in n:
		var t0 := Time.get_ticks_usec()
		await RenderingServer.frame_post_draw
		await get_tree().process_frame
		ms.append((Time.get_ticks_usec() - t0) / 1000.0)
	ms.sort()
	return ms


func _info(what: RenderingServer.RenderingInfo) -> int:
	return RenderingServer.get_rendering_info(what)

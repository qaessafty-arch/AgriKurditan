extends Node3D
## Pictures of a history chapter as it is played, many from one visit:
##   --scene=res://tests/tools/history_views.gd --chapter=dimdim --dir=/path
##   --views=name,state,spot,east,south,turn[,pitch[,hud]];...
##     name,state,cam,x,y,z,look x,look y,look z,fov: from anywhere, as a film sees it
##     (a spot "@" takes east and south from the middle of the place)
## Prints the draw calls and triangles of each.
var building := true
var args := {}


func shot_setup(p_args: Dictionary) -> void:
	args = p_args


func _ready() -> void:
	await get_tree().process_frame
	if args.has("phone"):
		Settings.as_phone = true
	HistorySave.enter = str(args.get("chapter", "dimdim"))
	var era: EraScene = (load(EraScene.SCENE_PATH) as PackedScene).instantiate()
	era._args = {"state": HistoryBook.chapter(HistorySave.enter).opens}
	add_child(era)
	while era.building:
		await get_tree().process_frame
	print("LOAD ", era.load_ms)
	var state := ""
	for w: String in str(args.views).split(";", false):
		var p := w.split(",")
		if p[1] != state:
			state = p[1]
			era.stage.put(state)
			era.weather(state)
			era.wear(state)
			for i in 3:
				await get_tree().physics_frame
		if p[2] == "cam":
			era.hud.visible = false
			var at := Vector3(float(p[3]), float(p[4]), float(p[5]))
			era.film.glance(at, Vector3(float(p[6]), float(p[7]), float(p[8])), 99.0)
			var cam := get_viewport().get_camera_3d()
			if p.size() > 9 and cam:
				cam.fov = float(p[9])
			for i in 40:
				await get_tree().process_frame
			await RenderingServer.frame_post_draw
			get_viewport().get_texture().get_image().save_jpg("%s/%s.jpg" % [args.get("dir", "/tmp"), p[0]], 0.9)
			print("VIEW %s draws=%d prims=%d" % [p[0], Performance.get_monitor(Performance.RENDER_TOTAL_DRAW_CALLS_IN_FRAME), Performance.get_monitor(Performance.RENDER_TOTAL_PRIMITIVES_IN_FRAME)])
			continue
		era.put_player(era.stage.settled(era.place.spot(Vector2(float(p[3]), float(p[4])) if p[2] == "@" else [p[2], float(p[3]), float(p[4])])), deg_to_rad(float(p[5])))
		era.rig.pitch = float(p[6]) if p.size() > 6 else -8.0
		era.hud.visible = p.size() > 7
		if p.size() > 7 and p[7] == "drop":
			var at := era.place.spot(Vector2(97, 74))
			for m in era.stage.diggers(at):
				m.flee(at + Vector3(20, 0, 30))
			era.stage.roll_stone(era.place.spot("wall_top") + Vector3(0, 1.2, 1.6), at)
			era.film.glance(era.place.spot(Vector2(84, 87)) + Vector3.UP * 3.0, at + Vector3(0, 3, 0), 9.0)
			await get_tree().create_timer(1.4).timeout
		for i in (int(p[8]) if p.size() > 8 else 6):
			await get_tree().process_frame
		await RenderingServer.frame_post_draw
		get_viewport().get_texture().get_image().save_jpg("%s/%s.jpg" % [args.get("dir", "/tmp"), p[0]], 0.9)
		print("VIEW %s draws=%d prims=%d video=%.0fMB" % [p[0], Performance.get_monitor(Performance.RENDER_TOTAL_DRAW_CALLS_IN_FRAME), Performance.get_monitor(Performance.RENDER_TOTAL_PRIMITIVES_IN_FRAME), Performance.get_monitor(Performance.RENDER_VIDEO_MEM_USED) / 1048576.0])
	building = false

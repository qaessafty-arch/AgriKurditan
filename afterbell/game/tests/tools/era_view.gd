extends Node3D
## A history chapter's place with a free camera, for pictures and counts:
##   --scene=res://tests/tools/era_view.gd --at=x,y,z --look=x,y,z [--hour=9]
##   [--weather=clear] [--snow=0] [--dry=0.4] [--fov=60] [--parts=land,fort]
var building := true
var args := {}
var light: EraLight
var cam: Camera3D


func shot_setup(p_args: Dictionary) -> void:
	args = p_args


func _ready() -> void:
	var t := Time.get_ticks_msec()
	light = EraLight.new()
	add_child(light)
	cam = Camera3D.new()
	cam.far = EraLight.FAR
	add_child(cam)
	cam.make_current()
	await get_tree().process_frame
	var land := DimdimLand.new()
	add_child(land)
	land.survey()
	print("survey ms ", Time.get_ticks_msec() - t)
	await land.build()
	land.water()
	print("land ms ", Time.get_ticks_msec() - t)
	if str(args.get("parts", "fort,country")).contains("fort"):
		var fort := DimdimFort.new(land)
		add_child(fort)
		await fort.build()
		fort.fallen(args.has("fallen"))
		print("fort ms ", Time.get_ticks_msec() - t)
	var season := {"dryness": float(args.get("dry", "0.4")), "snow": float(args.get("snow", "0")), "dormant": float(args.get("dormant", "0")), "leaves": float(args.get("leaves", "1")), "turn": float(args.get("turn", "0")), "scorch": float(args.get("scorch", "0"))}
	if str(args.get("parts", "fort,country")).contains("country"):
		var c := DimdimCountry.new(land)
		add_child(c)
		await c.build()
		c.army(args.has("army"))
		c.ruined(args.has("ruined"))
		c.set_season(season)
		print("country ms ", Time.get_ticks_msec() - t)
	else:
		land.set_season(season)
	light.put(float(args.get("hour", "9")), str(args.get("weather", "clear")), float(args.get("snow", "0")))
	cam.fov = float(args.get("fov", "60"))
	cam.look_at_from_position(v(str(args.get("at", "300,60,420"))), v(str(args.get("look", "0,80,0"))))
	if args.has("views"):
		await _views()
	building = false


## Several pictures of one visit: --views=name:x,y,z:x,y,z[:fov];name:... --dir=/path
func _views() -> void:
	for w: String in str(args.views).split(";"):
		var p := w.split(":")
		cam.fov = float(p[3]) if p.size() > 3 else 60.0
		cam.look_at_from_position(v(p[1]), v(p[2]), Vector3.FORWARD if absf(v(p[1]).x - v(p[2]).x) + absf(v(p[1]).z - v(p[2]).z) < 0.1 else Vector3.UP)
		for i in 4:
			await get_tree().process_frame
		await RenderingServer.frame_post_draw
		get_viewport().get_texture().get_image().save_jpg("%s/%s.jpg" % [args.get("dir", "/tmp"), p[0]], 0.9)
		print("VIEW %s draws=%d prims=%d" % [p[0], Performance.get_monitor(Performance.RENDER_TOTAL_DRAW_CALLS_IN_FRAME), Performance.get_monitor(Performance.RENDER_TOTAL_PRIMITIVES_IN_FRAME)])


static func v(s: String) -> Vector3:
	var p := s.split_floats(",")
	return Vector3(p[0], p[1], p[2])

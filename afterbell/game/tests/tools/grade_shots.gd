extends Node
## The look of every kind of land under every light and weather, always from
## the same cameras (docs/GRADING.md): a picture each, and numbers read from
## the picture, so that a change of grading is judged by more than one screen.
## Run by tools/grade_shots.sh.
##   --out=DIR [--quality=high] [--phone=1] [--only=forest,village]
##   [--moods=day,night] [--chart]   the same six materials in every view

## name: [where the camera stands, what it looks at, metres up, extra height looked at]
const VIEWS := {
	"forest": [Vector2(-1345, -478), Vector2(-1420, -520), 1.7, 0.0],
	"mountain": [Vector2(-60, -1440), Vector2(260, -1180), 3.0, -14.0],
	"overlook": [Vector2(-1420, -300), Vector2(-1000, 300), 16.0, -40.0],
	"village": [Vector2(-1180, -470), Vector2(-1110, -560), 1.7, 0.0],
	"city": [Vector2(300, 790), Vector2(385, 762), 1.7, 0.0],
	"valley": [Vector2(-1240, -420), Vector2(-1000, 300), 4.0, 0.0],
	"base": [Vector2(-1262, 962), Vector2(-1300, 900), 1.7, 0.0],
	"square": [Vector2(-1104, -551), Vector2(-1140, -572), 1.8, 0.3],
	"huts": [Vector2(-1288, 922), Vector2(-1312, 886), 1.8, 0.4],
	"wetroad": [Vector2(-1236, 862), Vector2(-1262, 874), 1.7, 0.0],     # a road of trodden earth, with a car and a man (--ride)
	"lake": [Vector2(70, 846), Vector2(-90, 880), 1.7, 0.0],
}
## name: [hour, weather, day of the year (Season)]
const MOODS := {
	"day": [12.0, "clear", 3],
	"morning": [6.6, "clear", 3],
	"sunset": [17.6, "clear", 3],
	"night": [23.0, "clear", 3],
	"rain": [14.0, "rain", 3],
	"snow": [12.0, "rain", 24],
	"dry": [15.0, "clear", 3],
	"drizzle": [15.0, "rain", 3],
	"downpour": [15.0, "rain", 3],
	"after": [16.5, "clear", 3],
}
## moods that say themselves how wet it is: the ground, its puddles, the rain
const WET := {"dry": [0.0, 0.0, 0.0], "drizzle": [0.45, 0.35, 0.4], "downpour": [1.0, 1.0, 1.0], "after": [0.55, 0.9, 0.0]}

var rj: Rojan
var _stands := ""        ## the view the land is built round


func _ready() -> void:
	var a := {"out": "user://", "quality": "high", "only": "", "moods": ""}
	for s in OS.get_cmdline_user_args():
		var kv := s.trim_prefix("--").split("=", true, 1)
		a[kv[0]] = kv[1] if kv.size() > 1 else "1"
	Settings.set_value("graphics/quality", a.quality, false)
	Settings.set_value("graphics/resolution_scale", 1.0, false)
	Settings.as_phone = a.has("phone")
	rj = (load(Rojan.SCENE_PATH) as PackedScene).instantiate()
	add_child(rj)
	await get_tree().process_frame
	for id: String in VIEWS:
		if a.only != "" and not id in str(a.only).split(","):
			continue
		for mood: String in MOODS:
			if a.moods == "" or mood in str(a.moods).split(","):
				await _shot(id, mood, str(a.out), a.has("chart"), a.has("ride"))
	print("GRADE_DONE")
	get_tree().quit()


func _shot(id: String, mood: String, out: String, with_chart: bool, with_ride := false) -> void:
	var v: Array = VIEWS[id]
	var m: Array = MOODS[mood]
	var g := rj.terrain.ground(v[0])
	var t := rj.terrain.ground(v[1])
	Weather.set_wetness(1.0 if WorldSky.is_rainy(m[1]) and mood != "snow" else 0.0)
	if WET.has(mood):
		Weather.wetness = WET[mood][0]
		Weather.puddles = WET[mood][1]
		Weather.falling = WET[mood][2]
		Weather.publish()
	rj.set_process(true)
	# the land round the camera is built once for a view; a mood is only light and shader values
	var fresh := id != _stands
	if fresh:
		_stands = id
		await rj.shot_setup({"weather": m[1], "hour": str(m[0]), "day": str(m[2]), "cam": "%f,%f,%f" % [g.x, v[2], g.z],
				"look": "%f,%f,%f" % [t.x, t.z, g.y + v[2] - t.y + v[3]], "at": "%f,%f" % [g.x, g.z], "lift": "-30"})
		rj.near_trees.gather(g)
	Campaign.world.hour = float(m[0])
	Campaign.world.day = int(m[2])
	rj.weather_override = str(m[1])
	rj.snow.lying = 1.0 if mood == "snow" else 0.0      # all of the fall lies
	rj._applied_h = -1.0
	if with_ride:
		_park(g, t)
	var chart := _chart() if with_chart else null
	# the lamps come up one after another; and a material just come into sight is
	# drawn without the sun until its own shader is ready
	for i in (16 if mood == "night" or fresh else 5):
		await get_tree().process_frame
	await RenderingServer.frame_post_draw
	var img := get_viewport().get_texture().get_image()
	img.save_jpg("%s/%s_%s.jpg" % [out, id, mood], 0.92)
	print("GRADE %s %s %s" % [id, mood, read(img)])
	if chart:
		chart.queue_free()


## The off-roader across the way, the player's fighter beside it.
func _park(g: Vector3, t: Vector3) -> void:
	var way := Vector3(t.x - g.x, 0, t.z - g.z).normalized()
	var side := Vector3(-way.z, 0, way.x)
	var c := rj.car
	c.freeze = true
	var p := g + way * 8.0 + side * 1.0
	p.y = rj.terrain.height(p.x, p.z) + c.ride + 0.02
	c.global_transform = Transform3D(Basis(Vector3.UP, atan2(way.x, way.z) + 0.7), p)
	var h := g + way * 4.6 - side * 1.25
	h.y = rj.terrain.height(h.x, h.z)
	rj.player.global_position = h
	rj.player.velocity = Vector3.ZERO
	rj.player.visible = true
	rj.player.model.rotation.y = atan2(-way.x, -way.z) + 0.5


## What the numbers of a picture say: how light it is, how much of it is
## crushed to black or clipped to white, how strong its colour, which way it leans.
static func read(img: Image) -> String:
	var lum: PackedFloat32Array = []
	var sat := 0.0
	var sum := Color(0, 0, 0)
	for y in range(0, img.get_height(), 3):
		for x in range(0, img.get_width(), 3):
			var c := img.get_pixel(x, y)
			lum.append(c.r * 0.2126 + c.g * 0.7152 + c.b * 0.0722)
			sat += maxf(c.r, maxf(c.g, c.b)) - minf(c.r, minf(c.g, c.b))
			sum += c
	lum.sort()
	var n := lum.size()
	return "p1=%.3f p50=%.3f p99=%.3f crushed=%.1f%% clipped=%.1f%% colour=%.3f warm=%.3f" % [lum[n / 100], lum[n / 2], lum[n * 99 / 100],
			lum.bsearch(0.012) * 100.0 / n, (n - lum.bsearch(0.985)) * 100.0 / n, sat / n, (sum.r - sum.b) / n]


## Six balls of plain material before the camera: grey card, white cloth, dark
## cloth, grass, brick, bare metal.
func _chart() -> Node3D:
	var row := Node3D.new()
	var kinds := [["808080", 0.9, 0.0], ["e8e6e0", 0.9, 0.0], ["1c1c1e", 0.9, 0.0], ["5c6e38", 0.9, 0.0], ["8c5a42", 0.8, 0.0], ["9a9a9c", 0.35, 1.0]]
	for i in kinds.size():
		var mi := MeshInstance3D.new()
		var ball := SphereMesh.new()
		ball.radius = 0.11
		ball.height = 0.22
		var mat := StandardMaterial3D.new()
		mat.albedo_color = Color(str(kinds[i][0]))
		mat.roughness = kinds[i][1]
		mat.metallic = kinds[i][2]
		ball.material = mat
		mi.mesh = ball
		mi.position = Vector3((i - 2.5) * 0.27, -0.62, -2.0)
		row.add_child(mi)
	get_viewport().get_camera_3d().add_child(row)
	return row

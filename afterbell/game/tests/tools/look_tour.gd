extends Node
## Loads Rojan once and saves a picture of every fixed view, so a change to
## the look can be compared before and after with the same cameras
## (tools/look_tour.sh). Prints the scene cost of each view.
##   -- --out=/dir --quality=high [--only=village,interior]

const VIEWS := ["village", "street", "interior", "room", "base", "vista", "dusk", "night", "rain", "soldiers", "hero",
	"face", "villagers", "combat", "weapon", "forest", "fields", "horse", "car", "eagle", "ploughed", "greens", "wheat",
	"title_a", "title_b", "title_c",
	"house", "house_back", "house_night", "hamlet", "square_night", "flock", "flock_near", "deer", "pickup", "pickup_back",
	"yard_stack", "yard_trough", "yard_sacks", "yard_tools", "doorstep", "well", "fire", "fire_night", "camp", "wild_well", "stones",
	"bench_meadow", "bench_wood", "bench_dusk", "bench_far", "bench_back", "horse_near", "wall_near", "tree_near",
	"lake", "lake_jetty", "lake_boat", "lake_island", "lake_dusk", "town", "town_square", "town_hall", "town_far", "town_house"]
const MARKS := {"long_lake": [Vector2(-40, 890), 130.0], "island_ruin": [Vector2(-78, 872), 16.0], "wood_middle": [Vector2(-300, -650), 60.0], "peak_north": [Vector2(500, -1700), 150.0]}
const PLAIN := {
	"lake": {"cam": "120,14,935", "look": "-150,880,0"},
	"lake_jetty": {"cam": "78,1.9,850", "look": "30,872,1.4"},
	"lake_boat": {"cam": "38,1.7,866", "look": "28,874,0.8"},
	"lake_island": {"cam": "-60,1.7,878", "look": "-78,872,2.5"},
	"lake_dusk": {"cam": "95,5,900", "look": "-150,860,6", "hour": "17.6"},
	"town": {"cam": "455,12,690", "look": "385,762,3"},
	"town_square": {"cam": "404,1.8,752", "look": "378,766,2.4"},
	"town_hall": {"cam": "395,1.9,765", "look": "375,759,1.6"},
	"town_house": {"cam": "430,2.2,722", "look": "418,742,4"},
	"town_far": {"cam": "300,24,690", "look": "400,775,4"},
}
## The graphics benchmark (docs/graphics/): the player through the game's own
## camera. [where they stand, which way they look in degrees, camera pitch, hour]
const BENCH := {
	"bench_meadow": ["-1100,-300", 5.0, -0.12, "11"],
	"bench_wood": ["-1540,440", 45.0, -0.12, "11"],
	"bench_dusk": ["-1100,-300", 5.0, -0.12, "17.2"],
	"bench_far": ["-1180,-250", -20.0, -0.32, "11"],
	"bench_back": ["-1100,-300", 60.0, -8.0, "11"],
}


func _ready() -> void:
	var args := {}
	for a in OS.get_cmdline_user_args():
		var kv := a.trim_prefix("--").split("=", true, 1)
		args[kv[0]] = kv[1] if kv.size() > 1 else "1"
	Settings.set_value("graphics/quality", str(args.get("quality", "medium")), false)
	Settings.set_value("graphics/clear_air", args.has("clear"), false)
	var out := str(args.get("out", "/tmp"))
	var only: PackedStringArray = str(args.get("only", ",".join(VIEWS))).split(",")
	# the benchmark is seen as a new player sees it: on the first day of spring
	Campaign.world.day = int(args.get("day", "1" if only[0].begins_with("bench") else "40"))
	Campaign.world.hour = 11.0
	var rj: Rojan = (load(Rojan.SCENE_PATH) as PackedScene).instantiate()
	add_child(rj)
	await get_tree().process_frame
	for v in only:
		await _view(rj, v)
		# a view may stop the player's physics the moment they are moved, and
		# they would hold the falling pose for the picture
		if not rj.player.is_physics_processing():
			rj.player.animator.update_locomotion(0.0, true, 0.0)
		for i in 16:
			await get_tree().process_frame
		await RenderingServer.frame_post_draw
		print("TOUR %s draws=%d prims=%d" % [v,
			Performance.get_monitor(Performance.RENDER_TOTAL_DRAW_CALLS_IN_FRAME),
			Performance.get_monitor(Performance.RENDER_TOTAL_PRIMITIVES_IN_FRAME)])
		if BENCH.has(v):
			print("TOUR rig distance %.2f height %.2f arm %.2f afoot %s combat %.2f" % [rj.rig._distance, rj.rig._height, rj.rig.arm.get_hit_length(), rj.rig.afoot(), rj.rig.combat])
		get_viewport().get_texture().get_image().save_png("%s/%s.png" % [out, v])
	print("TOUR done")
	get_tree().quit()


func _view(rj: Rojan, v: String) -> void:
	var a := {"weather": "clear", "hour": "11"}
	match v:
		"village":
			a.merge({"cam": "-1120,9,-430", "look": "-1120,-560,2"})
		"street":
			a.merge({"cam": "-1105,1.7,-520", "look": "-1130,-575,2"})
		"house":
			a.merge({"cam": "-1106,1.8,-527", "look": "-1115,-541,1.5"})
		"house_back":
			a.merge({"cam": "-1118,2.2,-585", "look": "-1126,-572,2"})
		"house_night":
			a.merge({"cam": "-1106,1.8,-527", "look": "-1115,-541,1.5", "hour": "20.5"}, true)
		"square_night":
			a.merge({"cam": "-1118,2.2,-585", "look": "-1126,-572,2", "hour": "21"}, true)
		"doorstep", "well":       # what stands by a door of the hamlet, and its well
			var hs: Node3D = null
			for b: Node3D in rj.settlements.buildings:
				if b.position.distance_to(Vector3(-850, b.position.y, 850)) < 60.0 and b.get_children().any(func(n: Node) -> bool: return str(n.name).begins_with("spinning_wheel") or str(n.name).begins_with("wooden_broom")):
					hs = b
			var door: Vector3 = hs.transform * ((hs.get_meta("door") as Vector3) + Vector3(-0.4, 0, 0)) if v == "doorstep" else rj.terrain.ground(Vector2(-852, 852))
			var from := door + (hs.basis.z * 3.6 + hs.basis.x * 0.6 if v == "doorstep" else Vector3(2.6, 0, 3.0))
			a.merge({"cam": "%f,1.6,%f" % [from.x, from.z], "look": "%f,%f,0.7" % [door.x, door.z]})
		"fire", "fire_night", "camp", "wild_well", "stones":   # in the open land (RojanLandmarks), "n=" picks one
			var kind: String = {"wild_well": "well", "stones": "stones"}.get(v, "camp")
			var all: Array = rj.settlements.landmarks.spots.filter(func(o: Array) -> bool: return o[0] == kind)
			print("TOUR spots ", rj.settlements.landmarks.spots)
			var at: Vector2 = all[int(a.get("n", "1")) % all.size()][1]
			var back := Vector2(8.0, 5.0)
			if v.begins_with("fire"):
				at = rj.settlements.camps[int(a.get("n", "1"))][1]
				back = (at - (rj.settlements.camps[int(a.get("n", "1"))][0] as Vector2)).normalized().rotated(0.5) * 2.9
			elif kind == "camp":
				back = Vector2(17.0, 15.0)
			a.merge({"cam": "%f,1.9,%f" % [at.x + back.x, at.y + back.y], "look": "%f,%f,1.1" % [at.x, at.y], "hour": "21.5" if v == "fire_night" else "11"}, true)
		"horse_near":             # a horse's side from two steps away
			var h: Node3D = get_tree().get_nodes_in_group(&"rojan_ride").filter(func(r: Node) -> bool: return r is RojanHorse)[int(a.get("n", "0"))]
			var side := h.global_position + h.global_basis.x * 1.5 + h.global_basis.z * 0.3
			a.merge({"cam": "%f,1.55,%f" % [side.x, side.z], "look": "%f,%f,1.15" % [h.global_position.x, h.global_position.z]}, true)
		"wall_near":              # a house of the Old Village from two steps away
			var hs: Node3D = rj.settlements.buildings.filter(func(b: Node3D) -> bool: return b.get_meta("kind", "") == "stone" and b.has_meta("door"))[3]
			var out: Vector3 = hs.transform * ((hs.get_meta("door") as Vector3) + Vector3(-0.9, 0, 3.4))
			var on: Vector3 = hs.transform * ((hs.get_meta("door") as Vector3) + Vector3(0.5, 0, 0))
			a.merge({"cam": "%f,1.6,%f" % [out.x, out.z], "look": "%f,%f,1.5" % [on.x, on.z]}, true)
		"tree_near":
			a.merge({"cam": "-1522,1.7,458", "look": "-1530,447,2.4"}, true)
		"hamlet":
			a.merge({"cam": "-829,1.7,869", "look": "-850,850,2"})
		"base":
			a.merge({"cam": "-1235,3,960", "look": "-1300,900,2"})
		"vista":
			a.merge({"cam": "-1120,30,-330", "look": "-300,-1500,60"})
		"dusk":
			a.merge({"cam": "-1105,1.7,-520", "look": "-1130,-575,2", "hour": "18"}, true)
		"night":
			a.merge({"cam": "-1105,1.7,-520", "look": "-1130,-575,2", "hour": "22"}, true)
		"rain":
			a.merge({"cam": "-1120,9,-430", "look": "-1120,-560,2", "weather": "rain"}, true)
		"forest":
			a.merge({"cam": "-1522,1.7,458", "look": "-1612,368,2.5"})
		"fields":
			a.merge({"cam": "-1035,2.2,-470", "look": "-1010,-420,0"})
		# behind the first screen (assets/ui/title_valley.jpg is one of these)
		"title_a":
			a.merge({"cam": "-1060,14,-270", "look": "-1130,-600,16", "hour": "17.2"}, true)
		"title_b":
			a.merge({"cam": "-1180,16,-250", "look": "-1080,-700,22", "hour": "17.2"}, true)
		"title_c":
			a.merge({"cam": "-960,16,-420", "look": "-1200,-640,20", "hour": "17.2"}, true)
		"horse", "car", "pickup", "pickup_back", "eagle", "weapon", "combat":
			a.merge({"cam": "-1235,1.7,960", "look": "-1260,930,2"})
		_ when v.begins_with("card_"):      # a place's picture for its card on the map
			var id := v.trim_prefix("card_")
			var c: Vector2 = MARKS[id][0] if MARKS.has(id) else RojanTerrain.PLACES[id].at
			var r: float = MARKS[id][1] if MARKS.has(id) else float(RojanTerrain.PLACES[id].radius)
			# with the sun at one side, from wherever the ground is not in the way
			var best := Vector2.ZERO
			var low := INF
			for k in 12:
				var way := Vector2.from_angle(TAU * k / 12.0)
				var worst := absf(way.angle_to(Vector2(0.5, 0.85))) * 2.0
				for i in range(1, 5):
					worst += maxf(0.0, rj.terrain.height(c.x + way.x * r * i * 0.4, c.y + way.y * r * i * 0.4) - rj.terrain.height(c.x, c.y))
				if worst < low:
					low = worst
					best = way
			var eye := c + best * (r * 0.8 + 9.0)
			if v == "card_long_lake" or v == "card_peak_north":
				eye = c + best * r * 1.6
			a.merge({"cam": "%f,%f,%f" % [eye.x, maxf(4.0, r * 0.22), eye.y], "look": "%f,%f,2" % [c.x, c.y], "hour": "10"}, true)
		_ when PLAIN.has(v):
			a.merge(PLAIN[v], true)
		_:
			a.merge({"cam": "-1105,1.7,-520", "look": "-1130,-575,2"})
	if BENCH.has(v):
		var b: Array = BENCH[v]
		await rj.shot_setup({"weather": "clear", "hour": b[3], "at": b[0], "yaw": str(b[1]), "pitch": str(b[2])})
		rj.hud.visible = false
		rj.rig.walk_near = 0.72
		if v == "bench_back":      # the clothes, close
			rj.rig.walk_near = 0.36
			rj.rig._distance = 1.5
		return
	await rj.shot_setup(a)
	if v.begins_with("title"):
		for c in rj.find_children("*", "CanvasLayer", true, false):
			(c as CanvasLayer).visible = false
	var cam := get_viewport().get_camera_3d()
	match v:
		"interior", "room":
			var h := _house(rj, "partition" if v == "room" else "door")
			var mi := h.get_node("Mesh") as MeshInstance3D
			var door: Vector3 = h.get_meta("door")
			var box := mi.mesh.get_aabb()
			cam.fov = 80.0
			# from the back corner across the room to the open door
			cam.global_position = h.global_transform * Vector3(-signf(door.x + 0.01) * (box.size.x * 0.5 - 1.6), 1.6, -door.z + 0.9)
			cam.look_at(h.global_transform * Vector3(door.x * 0.6, 0.9, door.z - 0.6))
			rj.player.set_physics_process(false)
			rj.player.global_position = h.global_transform * Vector3(door.x * 0.4, 0.02, door.z * 0.1)
		"soldiers":
			var at := cam.global_position - cam.global_basis.z * 4.5
			for i in 5:
				var s := rj.forces.soldiers.filter(func(x: RojanSoldier) -> bool: return x.side == ("peshmerga" if i < 3 else "militia"))[i * 3] as RojanSoldier
				s.set_physics_process(false)
				var p := at + cam.global_basis.x * (i - 2) * 1.1
				p.y = rj.terrain.height(p.x, p.z)
				s.global_position = p
				var f := cam.global_position - p
				s.model.rotation.y = atan2(f.x, f.z)
		"fields":
			var fs := rj.settlements.find_children("Fields", "", true, false).filter(func(n: Node) -> bool: return not (n.get_meta("fields") as Array).is_empty())
			var near: Array = fs[0].get_meta("fields")
			var c: Vector2 = near[0][0]
			cam.global_position = rj.terrain.ground(c + Vector2(20, 14)) + Vector3.UP * 3.0
			cam.look_at(rj.terrain.ground(c) + Vector3.UP * 0.3)
			rj.chunks.build_all_now(cam.global_position)
		"flock", "flock_near":
			var fl: Dictionary = rj.flocks.flocks[0]
			var c2 := rj.terrain.ground(fl.at)
			var off := Vector3(5, 0, 5) if v == "flock_near" else Vector3(10, 0, 12)
			cam.global_position = rj.terrain.ground(Vector2(c2.x + off.x, c2.z + off.z)) + Vector3.UP * 1.7
			cam.look_at(c2 + Vector3.UP * 0.4)
			rj.flocks.focus = cam
			rj.chunks.build_all_now(cam.global_position)
		"deer":
			var st: RojanAnimal = rj.wildlife.animals.filter(func(x: RojanAnimal) -> bool: return x.species == "stag")[0]
			cam.global_position = rj.terrain.ground(Vector2(st.global_position.x + 3, st.global_position.z + 4.5)) + Vector3.UP * 1.6
			cam.look_at(st.global_position + Vector3.UP * 0.9)
			for an: RojanAnimal in rj.wildlife.animals:
				an.visible = an.global_position.distance_to(cam.global_position) < 200.0
				an.process_mode = Node.PROCESS_MODE_INHERIT if an.visible else Node.PROCESS_MODE_DISABLED
				an.def = an.def.duplicate()
				an.def.sight = 0.0
			rj.wildlife.focus = cam
			rj.chunks.build_all_now(cam.global_position)
		"ploughed", "greens", "wheat":
			for n: Node in rj.settlements.find_children("Fields", "", true, false):
				for f: Array in n.get_meta("fields"):
					if f[2] == v:
						var side := Vector2.from_angle(f[1]).orthogonal()
						cam.global_position = rj.terrain.ground(f[0] + side * 9.0) + Vector3.UP * 1.7
						cam.look_at(rj.terrain.ground(f[0] - side * 4.0))
						rj.chunks.build_all_now(cam.global_position)
						return
		"face":
			_people(rj, cam, 1, 0.75, 0.0)
			cam.fov = 32.0
			cam.global_position.y = rj.terrain.height(cam.global_position.x, cam.global_position.z) + 1.62
			cam.look_at(rj.forces.soldiers[0].global_position + Vector3.UP * 1.6)
		"villagers":
			var who := rj.settlements.find_children("Folk_*", "", true, false)
			var n := 0
			for f: Node in who:
				for v2 in (f as RojanFolk).people:
					if n >= 5:
						break
					(f as RojanFolk).set_physics_process(false)
					var g := cam.global_position - cam.global_basis.z * 4.0 + cam.global_basis.x * (n - 2) * 1.0
					g.y = rj.terrain.height(g.x, g.z)
					v2.global_position = g
					v2.visible = true
					var t := cam.global_position - g
					v2.rotation.y = atan2(t.x, t.z)
					n += 1
		"combat":
			_people(rj, cam, 3, 5.0, PI)
			_beside(rj, cam, 2.6)
			rj.player.model.rotation.y = cam.global_rotation.y + PI
		"weapon":
			_beside(rj, cam, 1.3)
			rj.player.model.rotation.y = cam.global_rotation.y + PI * 0.5
			cam.fov = 45.0
		"horse", "eagle", "car", "pickup", "pickup_back":
			var m: Node3D = rj.car if v == "car" else rj.rides.cars[0] if v.begins_with("pickup") else (rj.rides.horse if v == "horse" else rj.rides.eagle)
			var away := 5.2 if m is Car else 3.6
			cam.fov = 50.0
			cam.global_position = m.global_transform * Vector3(-away * 0.8, 1.6, away * (0.85 if v == "pickup_back" else -0.75))
			cam.look_at(m.global_position + Vector3.UP * (0.5 if m is Car else 1.1))
			rj.chunks.build_all_now(cam.global_position)
		"yard_stack", "yard_trough", "yard_sacks", "yard_tools":
			for n: Node3D in rj.settlements.find_children("Yards_*", "", true, false):
				for t: Array in n.get_meta("things"):
					if t[0] == v.trim_prefix("yard_"):
						var at := rj.terrain.ground(t[1])
						var from := Vector2(sin(float(t[3]) + 0.5), cos(float(t[3]) + 0.5)) * 2.6
						cam.global_position = rj.terrain.ground(t[1] + from) + Vector3.UP * 1.5
						cam.look_at(at + Vector3.UP * 0.5)
						rj.chunks.build_all_now(cam.global_position)
						return
		"hero":
			var p2 := cam.global_position - cam.global_basis.z * 3.0
			p2.y = rj.terrain.height(p2.x, p2.z)
			rj.player.set_physics_process(false)
			rj.player.global_position = p2
			var f2 := cam.global_position - p2
			rj.player.model.rotation.y = atan2(f2.x, f2.z) + 0.5


## Soldiers of the player's side in a row before the camera, facing it.
func _people(rj: Rojan, cam: Camera3D, count: int, away: float, turn: float) -> void:
	for i in count:
		var s := rj.forces.soldiers[i] as RojanSoldier
		s.set_physics_process(false)
		var p := cam.global_position - cam.global_basis.z * away + cam.global_basis.x * (i - (count - 1) * 0.5) * 1.6
		p.y = rj.terrain.height(p.x, p.z)
		s.global_position = p
		var f := cam.global_position - p
		s.model.rotation.y = atan2(f.x, f.z) + turn


func _beside(rj: Rojan, cam: Camera3D, away: float) -> void:
	var p := cam.global_position - cam.global_basis.z * away
	p.y = rj.terrain.height(p.x, p.z)
	rj.player.set_physics_process(false)
	rj.player.global_position = p


func _house(rj: Rojan, meta: String) -> Node3D:
	var c: Vector2 = RojanTerrain.PLACES.old_village.at
	for b in rj.settlements.buildings:
		if b.has_meta(meta) and b.has_meta("windows") and not (b.get_meta("windows") as Array).is_empty() \
				and Vector2(b.global_position.x, b.global_position.z).distance_to(c) < 95.0:
			return b
	return rj.settlements.buildings[0]

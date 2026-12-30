extends Node
## What stands inside the mountains' ledges (F119): opens the map and tells
## every thing, person and place of a story that the rock now covers.
##   godot --headless --path game res://tests/tools/crag_clear.tscn

const NOT := ["Chunks", "Crags", "Scatter", "Grass", "Trees", "NearTrees", "Terrain", "FarHouses"]


var _beside := RegEx.create_from_string("\\[\"([a-z_0-9]+)\", *(-?[0-9.]+), *(-?[0-9.]+)")
var _point := RegEx.create_from_string("Vector2\\((-?[0-9.]{3,}), *(-?[0-9.]{3,})\\)")


func _ready() -> void:
	RojanSave.on = false
	var rj: Rojan = (load(Rojan.SCENE_PATH) as PackedScene).instantiate()
	add_child(rj)
	for i in 60:
		await get_tree().process_frame
	var spots := {}
	for kid in rj.get_children():
		if str(kid.name) in NOT:
			continue
		for n: Node in [kid] + kid.find_children("*", "Node3D", true, false):
			if n is Node3D and (n as Node3D).is_inside_tree():
				var p := (n as Node3D).global_position
				var k := Vector3i(p.round())
				if not spots.has(k):
					spots[k] = [p, str(rj.get_path_to(n))]
	# the places the stories name in their data: [place, x, z] beside it, or a point
	for path: String in ["quests/saga", "world/rojan", "world/rojan/saga", "scenes/rojan"]:
		for file in DirAccess.get_files_at("res://" + path):
			if not file.ends_with(".gd"):
				continue
			var code := FileAccess.get_file_as_string("res://%s/%s" % [path, file])
			for m in _beside.search_all(code):
				if RojanTerrain.PLACES.has(m.get_string(1)):
					var q: Vector2 = RojanTerrain.PLACES[m.get_string(1)].at + Vector2(float(m.get_string(2)), float(m.get_string(3)))
					spots["%s %s" % [file, m.get_string()]] = [rj.terrain.ground(q), "%s %s" % [file, m.get_string()]]
			if path != "world/rojan" or file in ["rojan_mission.gd", "rojan_fishing.gd", "rojan_tracks.gd", "rojan_wildlife.gd", "rojan_forces.gd"]:
				for m in _point.search_all(code):
					var q := Vector2(float(m.get_string(1)), float(m.get_string(2)))
					if rj.terrain.inside(q):
						spots["%s %s" % [file, m.get_string()]] = [rj.terrain.ground(q), "%s %s" % [file, m.get_string()]]
	var squares := {}
	# the tool itself: on a wall it must find something
	var wall := 0
	for i in 400:
		var q := Vector2(2150 + (i % 20) * 12, 300 + (i / 20) * 12)
		wall += int(rock_over(rj.terrain, rj.terrain.ground(q), squares) > 0.3)
	print("CLEAR %d spots; of 400 in the Cliff Country %d lie under rock" % [spots.size(), wall])
	var found := 0
	for k: Variant in spots:
		var p: Vector3 = spots[k][0]
		var up := rock_over(rj.terrain, p, squares)
		if up > 0.3 and p.y > rj.terrain.height(p.x, p.z) - 3.0:
			found += 1
			if found < 80:
				print("CLEAR covered by %.1f m at (%.0f, %.0f, %.0f): %s" % [up, p.x, p.y, p.z, spots[k][1]])
	print("CLEAR %d covered" % found)
	get_tree().quit()


## How far the rock's top at p is above it (0: none, or below).
static func rock_over(t: RojanTerrain, p: Vector3, squares: Dictionary) -> float:
	var c := Vector2i(((Vector2(p.x, p.z) + Vector2.ONE * RojanTerrain.HALF) / RojanCrags.CELL).floor())
	if not squares.has(c):
		var mid := RojanCrags._middle(c)
		squares[c] = RojanCragMesh.build(t, Vector2(mid.x, mid.z) - Vector2.ONE * RojanCrags.CELL * 0.5, RojanCrags.CELL, mid, false).verts
	var v: PackedVector3Array = squares[c]
	var q := p - RojanCrags._middle(c)
	var most := 0.0
	for i in range(0, v.size(), 3):
		if minf(minf(v[i].x, v[i + 1].x), v[i + 2].x) > q.x or maxf(maxf(v[i].x, v[i + 1].x), v[i + 2].x) < q.x \
				or minf(minf(v[i].z, v[i + 1].z), v[i + 2].z) > q.z or maxf(maxf(v[i].z, v[i + 1].z), v[i + 2].z) < q.z:
			continue
		var hit: Variant = Geometry3D.segment_intersects_triangle(Vector3(q.x, q.y + 40.0, q.z), Vector3(q.x, q.y, q.z), v[i], v[i + 1], v[i + 2])
		if hit != null:
			most = maxf(most, (hit as Vector3).y - q.y)
	return most

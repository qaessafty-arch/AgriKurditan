extends SceneTree
## Step 1 of the map picture's bake (build_map.py): what lies on Rojan's
## ground, one value every 4 m, each to its own file in the folder given.
##   godot --headless --path afterbell/game --script ../tools/assets/dump_map.gd -- OUT
## Run dump_heights.gd with the same folder as well.


func _init() -> void:
	var out := OS.get_cmdline_user_args()[0]
	var t: RefCounted = load("res://world/rojan/rojan_terrain.gd").new()
	var forest: GDScript = load("res://world/rojan/rojan_forest.gd")
	forest.plan(t)
	var n := 1536
	var wood := PackedFloat32Array()
	var road := PackedFloat32Array()
	var water := PackedFloat32Array()
	var trod := PackedFloat32Array()
	for a: PackedFloat32Array in [wood, road, water, trod]:
		a.resize(n * n)
	wood.resize(n * n)
	road.resize(n * n)
	water.resize(n * n)
	trod.resize(n * n)
	var places: Dictionary = t.PLACES
	for z in n:
		for x in n:
			var p := Vector2((x + 0.5) * 4.0 - 3072.0, (z + 0.5) * 4.0 - 3072.0)
			var i := z * n + x
			wood[i] = forest.weight(p)
			road[i] = minf(t.road_distance(p), 99.0)
			water[i] = minf(t.river_distance(p), 99.0)
			var near := 99.0
			for id: String in places:
				near = minf(near, p.distance_to(places[id].at) - float(places[id].radius))
			trod[i] = near
	for e: Array in [["wood", wood], ["road", road], ["water", water], ["trod", trod]]:
		var f := FileAccess.open("%s/%s.f32" % [out, e[0]], FileAccess.WRITE)
		f.store_buffer((e[1] as PackedFloat32Array).to_byte_array())
		f.close()
	quit()

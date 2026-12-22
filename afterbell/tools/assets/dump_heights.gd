extends SceneTree
## Step 1 of the relief bake (build_relief.py): writes Rojan's heights, one
## every 4 m, to the folder given.
##   godot --headless --path afterbell/game --script ../tools/assets/dump_heights.gd -- OUT


func _init() -> void:
	var out := OS.get_cmdline_user_args()[0]
	var t: RefCounted = load("res://world/rojan/rojan_terrain.gd").new()
	var n := 1024
	var h := PackedFloat32Array()
	h.resize(n * n)
	for z in n:
		for x in n:
			h[z * n + x] = t.height((x + 0.5) * 4.0 - 2048.0, (z + 0.5) * 4.0 - 2048.0)
	var f := FileAccess.open(out + "/heights.f32", FileAccess.WRITE)
	f.store_buffer(h.to_byte_array())
	f.close()
	quit()

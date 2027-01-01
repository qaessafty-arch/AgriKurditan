extends Node3D
## The things of a yard close to, in rows: --from=0 --count=12 [--phone].
## or --kinds=a,b --step=4 --far=9 --high=3. With --huts: a street of houses instead.
func shot_setup(args: Dictionary) -> void:
	var light := EraLight.new()
	add_child(light)
	light.put(9.5, "clear")
	var ground := MeshInstance3D.new()
	var pm := PlaneMesh.new()
	pm.size = Vector2(120, 120)
	var mat := StandardMaterial3D.new()
	mat.albedo_color = Color(0.30, 0.27, 0.22)
	pm.material = mat
	ground.mesh = pm
	add_child(ground)
	var cam := Camera3D.new()
	add_child(cam)
	cam.fov = 45.0
	var m := EraMason.new(self, "Row")
	if args.has("huts"):
		for i in 8:
			EraHut.build(m, Vector3(-15 + (i % 4) * 10.0, 0, -11.0 * (i / 4)), Vector3(5.8 + 0.5 * (i % 3), 5.0 if i % 4 == 3 else 2.8, 5.0), 0.08 * sin(i * 3.0), "plaster" if i % 3 == 1 else "stone", int(args.get("from", "0")) + i)
		cam.look_at_from_position(Vector3(-2, 4.2, 16), Vector3(0, 1.4, -4))
	else:
		var kinds: Array = []
		for d: Dictionary in (load(EraThings.MORE[1]) as GDScript).get_script_method_list():
			var n := String(d.name).trim_prefix("_")
			if EraThings.kinds().has(n) and not n in ["bit", "hung", "sheet"] and not kinds.has(n):
				kinds.append(n)
		if args.has("kinds"):          # --kinds=army_car,wireless --step=4 --far=9 --high=3
			kinds = Array(str(args.kinds).split(","))
		var from := int(args.get("from", "0"))
		var some := kinds.slice(from, from + int(args.get("count", "12")))
		print("THINGS ", some)
		for i in some.size():
			var step := float(args.get("step", "2.4"))
			m.thing(some[i], Vector3(1.0 + (i % 6 - (mini(some.size(), 6) - 1) * 0.5) * step, 0, -step * 1.1 * (i / 6)), 0.3)
		cam.look_at_from_position(Vector3(1, float(args.get("high", "3.0")), float(args.get("far", "7.5"))), Vector3(1, 0.5, -1))
	m.done()
	cam.make_current()

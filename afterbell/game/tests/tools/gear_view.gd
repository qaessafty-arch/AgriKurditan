extends Node3D
## The history chapters' animals, arms and small things close to:
## --row=beasts|gear|men|folk [--far=6] [--up=0.6]
func shot_setup(args: Dictionary) -> void:
	var light := EraLight.new()
	add_child(light)
	light.put(10.0, "clear")
	var x := 0.0
	match str(args.get("row", "beasts")):
		"beasts":
			var h := RojanHorse.new()
			h.position = Vector3(-0.6, 0.1, -1.0)
			h.rotation.y = 0.9
			add_child(h)
			EraBeast.harness(h)
			for b: Array in [["mule", true, 1.1], ["mule", false, 1.9], ["dog", false, 1.7], ["hen", false, 1.0], ["hen", false, 0.5], ["hen", false, 0.5]]:
				x += b[2]
				add_child(EraBeast.new().setup(b[0], Vector3(x, 0, 0.6 if b[0] == "hen" else 0.0), 0.9, get_child_count(), b[1]))
		"gear":
			for g: Array in [["hay", 0.0], ["grain_sack", 1.6], ["grain_pit", 1.3], ["arms_rack", 2.2], ["water_jar", 1.8], ["straw_bundle", 0.6]]:
				x += g[1]
				var t := EraThings.make(g[0])
				t.position.x = x
				add_child(t)
			var l := EraThings.make("ladle")
			l.position = Vector3(x - 0.62, 0.5, 0.3)
			add_child(l)
		"men":
			for m: Array in [["lords", 0, ""], ["lords", 1, ""], ["dimdim_guard", 1, "slung_matchlock"], ["dimdim_guard", 2, "slung_bow"], ["safavid", 3, "slung_shield"], ["dimdim_guard", 0, "spear"]]:
				var p := EraPerson.new()
				p.dress("folk", Vector3(x, 0, 0), (PI + 0.5) if str(m[2]).begins_with("slung") else 0.2, [m[0], str(m[1]), ""])
				p.silent = true
				add_child(p)
				p.hold(m[2])
				x += 0.95
		"folk":
			for m: Array in [["dimdim", 0], ["dimdim", 1], ["dimdim", 2], ["dimdim_more", 0], ["dimdim_more", 1], ["dimdim_more", 2], ["dimdim_more", 3]]:
				var p := EraPerson.new()
				p.dress("folk", Vector3(x, 0, 0), 0.35 if m[1] % 2 == 0 else -0.3, [m[0], str(m[1]), ""])
				p.silent = true
				add_child(p)
				x += 0.85
	var ground := MeshInstance3D.new()
	var pm := PlaneMesh.new()
	pm.size = Vector2(60, 60)
	var mat := StandardMaterial3D.new()
	mat.albedo_color = Color(0.32, 0.29, 0.24)
	pm.material = mat
	ground.mesh = pm
	add_child(ground)
	var cam := Camera3D.new()
	add_child(cam)
	cam.fov = 40.0
	var mid := x * 0.5 + float(args.get("side", "0"))
	cam.look_at_from_position(Vector3(mid, float(args.get("eye", "1.6")), float(args.get("far", "6"))), Vector3(mid, float(args.get("up", "0.7")), 0))
	cam.make_current()

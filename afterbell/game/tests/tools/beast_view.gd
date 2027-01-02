extends Node3D
## The animals of the map side by side in the game's own light:
## --kinds=wolf,fox --mood=graze|look|rest|stand|dead --pace=0..12 --turn=70
## --step=2.4 --far=6 --high=1.4 --at=0.7 [--young] [--phone]
var beasts: Array[HerdBody] = []
var pace := 0.0


func shot_setup(args: Dictionary) -> void:
	var light := EraLight.new()
	add_child(light)
	light.put(float(args.get("hour", "9.5")), "clear")
	var ground := MeshInstance3D.new()
	var pm := PlaneMesh.new()
	pm.size = Vector2(120, 120)
	var mat := StandardMaterial3D.new()
	mat.albedo_color = Color(0.36, 0.34, 0.24)
	pm.material = mat
	ground.mesh = pm
	add_child(ground)
	var cam := Camera3D.new()
	add_child(cam)
	cam.fov = 40.0
	pace = float(args.get("pace", "0"))
	var kinds := str(args.get("kinds", "wolf,fox,bear,boar")).split(",")
	for i in kinds.size():
		var b: HerdBody = (HareBody.new() if kinds[i] == "hare" else HerdBody.new()).setup(kinds[i], 7 + i, args.has("young"))
		b.position.x = (i - (kinds.size() - 1) * 0.5) * float(args.get("step", "2.4"))
		b.rotation.y = deg_to_rad(float(args.get("turn", "70")))
		b.mood = HerdBody.Mood[str(args.get("mood", "stand")).to_upper()]
		add_child(b)
		beasts.append(b)
	cam.look_at_from_position(Vector3(0, float(args.get("high", "1.4")), float(args.get("far", "6"))), Vector3(0, float(args.get("at", "0.6")), 0))
	cam.make_current()


func _process(delta: float) -> void:
	for b in beasts:
		b.step(delta, pace, 0.0, Callable())

extends Node3D
## People in the history chapters' clothes, in a row: --set=dimdim,safavid [--clip=Walk]
func shot_setup(args: Dictionary) -> void:
	var light := EraLight.new()
	add_child(light)
	light.put(10.0, "clear")
	var x := 0.0
	var sets: PackedStringArray = str(args.get("set", "dimdim,dimdim_guard,safavid")).split(",")
	for s: String in sets:
		for i in 4:
			var m := CharacterModel.new()
			m.outfit = s
			m.outfit_variant = str(i)
			add_child(m)
			m.position = Vector3(x, 0, 0)
			m.rotation.y = -0.25 + 0.5 * float(i % 2) + (PI if args.has("back") else 0.0)
			var an := PlayerAnimator.new()
			add_child(an)
			an.setup(m)
			an.set_idle(StringName(args.get("clip", "Idle")))
			an.update_locomotion(float(args.get("speed", "0")), true, 0.0)
			x += 0.95
	var floor_ := MeshInstance3D.new()
	var pm := PlaneMesh.new()
	pm.size = Vector2(60, 60)
	floor_.mesh = pm
	add_child(floor_)
	var cam := Camera3D.new()
	add_child(cam)
	cam.fov = 26.0
	cam.look_at_from_position(Vector3(x * 0.5 - 0.5 + float(args.get("side", "0")), 1.35, float(args.get("far", "11.5"))), Vector3(x * 0.5 - 0.5 + float(args.get("side", "0")), float(args.get("up", "1.0")), 0))
	cam.make_current()

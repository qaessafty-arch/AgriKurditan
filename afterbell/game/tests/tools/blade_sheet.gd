extends Node3D
## A clip of the library in steps, with a blade and a shield in hand:
##   --scene=res://tests/tools/blade_sheet.gd --clip=Sword_Attack --n=10 [--from=0 --to=1.5] [--side]
func shot_setup(args: Dictionary) -> void:
	var light := EraLight.new()
	add_child(light)
	light.put(10.0, "clear")
	var n := int(args.get("n", "10"))
	var lib := CharacterModel.animation_library()
	if args.has("fight"):
		lib = BladeMoves.library(lib)
	var clip := lib.get_animation(StringName(str(args.get("clip", "Sword_Attack"))))
	var a := float(args.get("from", "0"))
	var b := float(args.get("to", str(clip.length)))
	for i in n:
		var m := CharacterModel.new()
		m.outfit = str(args.get("set", "dimdim_guard"))
		m.outfit_variant = "0"
		add_child(m)
		m.position = Vector3(i * 1.5, 0, 0)
		m.rotation.y = deg_to_rad(float(args.get("turn", "25")))
		BladeGrip.hand(m, str(args.get("arm", "sabre")))
		if not args.has("bare"):
			BladeGrip.forearm(m, "shield")
		var ap := AnimationPlayer.new()
		m.get_node("Rig").add_child(ap)
		ap.add_animation_library(&"", lib)
		ap.play(StringName(str(args.get("clip", "Sword_Attack"))))
		ap.seek(lerpf(a, b, float(i) / maxf(1.0, n - 1)), true)
		ap.pause()
	var cam := Camera3D.new()
	add_child(cam)
	cam.fov = 24.0
	var mid := (n - 1) * 0.75
	cam.look_at_from_position(Vector3(mid, 1.5, float(args.get("far", "7.6"))), Vector3(mid, 1.05, 0))
	cam.make_current()

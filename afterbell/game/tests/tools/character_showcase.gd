extends Node3D
## Pictures of Rojan's fighters for judging how they look, without loading
## the map: tools/character_showcase.sh OUT. Two lights (a neutral studio and
## the game's own open sky) and, per person: the whole body from front, side
## and back, the face, the chest and the hands on the rifle.
## --moves takes pictures through a reload and the clips people use most.
## --neutral stands them straight with the arms hanging and no gun, for
## judging proportions with the front, side and rear views.
##   -- --out=DIR [--who=peshmerga:0,militia:1] [--light=studio|outdoor] [--views=full,face] [--moves=reload,Walk,Sprint] [--pack=0]

const VIEWS := {
	"full": [Vector3(0.0, 1.25, 3.6), Vector3(0.0, 0.93, 0.0), 32.0],
	"back": [Vector3(1.4, 1.45, -3.1), Vector3(0.0, 0.95, 0.0), 32.0],
	# from further off with a long lens: a camera this near fades the body out
	"face": [Vector3(0.75, 1.72, 2.4), Vector3(0.02, 1.62, 0.0), 11.0],
	"chest": [Vector3(1.05, 1.5, 1.9), Vector3(0.0, 1.25, 0.05), 24.0],
	"hands": [Vector3(-1.5, 1.5, 1.35), Vector3(0.02, 1.36, 0.28), 18.0],
	"wrist": [Vector3(-1.9, 1.35, 1.6), Vector3(-0.2, 1.2, 0.2), 9.0],
	"hips": [Vector3(1.6, 1.3, 2.0), Vector3(0.05, 0.92, 0.0), 14.0],
	"boots": [Vector3(0.9, 0.7, 1.9), Vector3(0.0, 0.2, 0.0), 24.0],
	# for measuring: level and far off, so nearer parts do not look larger
	"front": [Vector3(0.0, 0.95, 9.0), Vector3(0.0, 0.95, 0.0), 13.5],
	"side": [Vector3(9.0, 0.95, 0.0), Vector3(0.0, 0.95, 0.0), 13.5],
	"rear": [Vector3(0.0, 0.95, -9.0), Vector3(0.0, 0.95, 0.0), 13.5],
	# as the player sees people: over the shoulder, ten metres off
	"game": [Vector3(2.2, 1.9, 8.5), Vector3(0.0, 1.0, 0.0), 60.0],
}

var _args := {}
var _cam := Camera3D.new()


func _ready() -> void:
	for a in OS.get_cmdline_user_args():
		var kv := a.trim_prefix("--").split("=")
		_args[kv[0]] = kv[1] if kv.size() > 1 else ""
	var out: String = _args.get("out", "user://showcase")
	DirAccess.make_dir_recursive_absolute(out)
	add_child(_cam)
	for light: String in str(_args.get("light", "studio,outdoor")).split(","):
		var stage := _stage(light)
		add_child(stage)
		for who: String in str(_args.get("who", "peshmerga:0,peshmerga:1,militia:0,militia:1")).split(","):
			var side := who.get_slice(":", 0)
			var model := CharacterModel.new()
			model.outfit = side
			model.outfit_variant = who.get_slice(":", 1)
			add_child(model)
			var hold: RifleHold = null
			if not side.begins_with("villager") and not _args.has("neutral"):
				hold = RojanKit.hold_of(model)
				if hold == null:
					hold = RifleHold.give(model, RojanKit.rifle_attachment(model), str(_args.get("gun", "automatic")))
			model.anim_player.play(&"Idle")
			if _args.has("pack"):
				PackModel.wear(model, int(_args.pack))
			if _args.has("neutral"):
				_neutral(model)
			for v: String in str(_args.get("views", "full,back,face,chest,hands,game")).split(","):
				var view: Array = VIEWS[v]
				if hold:
					hold.raised = v == "hands"
					hold.aim_dir = Vector3(0, 0, 1)
				_cam.fov = view[2]
				_cam.look_at_from_position(view[0], view[1])
				for i in (24 if v == "hands" else 8):
					await get_tree().process_frame
				get_viewport().get_texture().get_image().save_png("%s/%s_%s_%s.png" % [out, light, who.replace(":", ""), v])
			for move: String in str(_args.get("moves", "")).split(",", false):
				await _move(model, hold, move, "%s/%s_%s_%s" % [out, light, who.replace(":", ""), move])
			model.queue_free()
			await get_tree().process_frame
		stage.queue_free()
		await get_tree().process_frame
	print("SHOWCASE done")
	get_tree().quit()


## The rest pose with the arms let down to the sides.
func _neutral(model: CharacterModel) -> void:
	model.anim_player.stop()
	var sk := model.skeleton
	sk.reset_bone_poses()
	for s: String in ["_l", "_r"]:
		var i := sk.find_bone("upperarm" + s)
		var at := sk.get_bone_global_pose(i)
		var hand := sk.get_bone_global_pose(sk.find_bone("hand" + s)).origin - at.origin
		var down := Vector3(signf(hand.x) * 0.2, -1.0, 0.0).normalized()
		at.basis = Basis(Quaternion(hand.normalized(), down)) * at.basis
		sk.set_bone_global_pose(i, at)


## Six moments of a clip, or of a reload.
func _move(model: CharacterModel, hold: RifleHold, move: String, file: String) -> void:
	_cam.fov = 30.0
	_cam.look_at_from_position(Vector3(-2.6, 1.3, 2.6), Vector3(0, 0.95, 0))
	if move != "reload":
		model.anim_player.play(StringName(move))
	for k in 6:
		var at := (k + 0.5) / 6.0
		if hold:
			hold.raised = false
			hold.held = not move.begins_with("Death")
			hold.reloading = at if move == "reload" else 0.0
		if move != "reload":
			model.anim_player.seek(at * model.anim_player.current_animation_length, true)
			model.anim_player.speed_scale = 0.0
		for i in 14:
			await get_tree().process_frame
		get_viewport().get_texture().get_image().save_png("%s%d.png" % [file, k])
	model.anim_player.speed_scale = 1.0
	if hold:
		hold.reloading = 0.0
	model.anim_player.play(&"Idle")


func _stage(kind: String) -> Node3D:
	var n := Node3D.new()
	var we := WorldEnvironment.new()
	var e := Environment.new()
	we.environment = e
	n.add_child(we)
	e.tonemap_mode = Environment.TONE_MAPPER_AGX
	var ground := MeshInstance3D.new()
	var plane := PlaneMesh.new()
	plane.size = Vector2(60, 60)
	ground.mesh = plane
	var gm := StandardMaterial3D.new()
	gm.roughness = 1.0
	ground.material_override = gm
	n.add_child(ground)
	var sun := DirectionalLight3D.new()
	sun.shadow_enabled = true
	sun.directional_shadow_max_distance = 20.0
	n.add_child(sun)
	if kind == "studio":
		e.background_mode = Environment.BG_COLOR
		e.background_color = Color(0.42, 0.43, 0.44)
		e.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
		e.ambient_light_color = Color(0.86, 0.9, 1.0)
		e.ambient_light_energy = 0.5
		gm.albedo_color = Color(0.36, 0.36, 0.36)
		sun.rotation_degrees = Vector3(-38, 38, 0)
		sun.light_energy = 1.5
		var rim := DirectionalLight3D.new()
		rim.rotation_degrees = Vector3(-20, -150, 0)
		rim.light_energy = 0.6
		n.add_child(rim)
	else:
		var sky := Sky.new()
		var pm := PanoramaSkyMaterial.new()
		pm.panorama = load("res://assets/rojan/sky/kloofendal_38d_partly_cloudy_puresky_2k.hdr")
		sky.sky_material = pm
		e.background_mode = Environment.BG_SKY
		e.sky = sky
		e.ambient_light_source = Environment.AMBIENT_SOURCE_SKY
		gm.albedo_color = Color(0.3, 0.27, 0.18)
		sun.rotation_degrees = Vector3(-42, 55, 0)
		sun.light_color = Color(1.0, 0.95, 0.86)
		sun.light_energy = 1.4
	return n

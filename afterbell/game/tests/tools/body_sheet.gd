extends Node3D
## The real player in every pose, close up, from the side, the front and
## above, on flat ground: what a pass of the tests does not show.
##   godot --fixed-fps 60 --path game res://tests/tools/body_sheet.tscn -- --out=DIR [--only=prone,crawl] [--gun=0] [--full] [--slope=15] [--fov=26]
## Also tells how far hands, elbows, knees and feet are from the ground.

const POSES := ["stand", "walk", "run", "sprint", "aim", "aim_walk", "crouch", "crouch_walk", "prone", "crawl", "floor", "bed", "drive"]
const BONES := ["hand_l", "hand_r", "middle_03_l", "middle_03_r", "lowerarm_l", "lowerarm_r", "upperarm_l", "calf_l", "calf_r", "foot_l", "foot_r", "ball_l", "ball_r", "pelvis"]
var args := {}
var p: Player
var cam := Camera3D.new()
var at := {}
var raised := false
var low := Vector2(9, -9)       ## over a whole pose: least and most of the lower foot
var each := Vector2(9, 9)


func _ready() -> void:
	for a in OS.get_cmdline_user_args():
		var kv := a.trim_prefix("--").split("=")
		args[kv[0]] = kv[1] if kv.size() > 1 else "1"
	Settings.set_value("graphics/quality", "high", false)
	var we := WorldEnvironment.new()
	we.environment = Environment.new()
	we.environment.background_mode = Environment.BG_COLOR
	we.environment.background_color = Color(0.55, 0.6, 0.66)
	we.environment.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	we.environment.ambient_light_color = Color(0.85, 0.9, 1.0)
	we.environment.ambient_light_energy = 0.6
	add_child(we)
	var sun := DirectionalLight3D.new()
	sun.rotation_degrees = Vector3(-55, 40, 0)
	sun.shadow_enabled = true
	add_child(sun)
	var body := StaticBody3D.new()
	var col := CollisionShape3D.new()
	var box := BoxShape3D.new()
	box.size = Vector3(400, 1, 400)
	col.shape = box
	body.add_child(col)
	var mi := MeshInstance3D.new()
	var pm := BoxMesh.new()
	pm.size = box.size
	mi.mesh = pm
	var mat := StandardMaterial3D.new()
	mat.albedo_color = Color(0.40, 0.43, 0.35)
	mi.material_override = mat
	body.add_child(mi)
	body.basis = Basis(Vector3.RIGHT, deg_to_rad(float(args.get("slope", "0"))))
	body.position = -body.basis.y * 0.5
	add_child(body)
	cam.near = 0.02
	cam.fov = 26.0
	add_child(cam)
	for pose: String in str(args.get("only", ",".join(POSES))).split(","):
		await _pose(pose)
	print("SHEET done")
	get_tree().quit()


func _pose(pose: String) -> void:
	p = Player.new()
	p.outfit = "peshmerga"
	add_child(p)
	p.global_position = Vector3(0, 0.05, 0)
	await _steps(5)
	if str(args.get("gun", "1")) == "1" and pose not in ["floor", "bed", "drive"]:
		RojanKit.rifle_attachment(p.model, "rifle")
		p.firearm.equip("rifle")
		p.firearm.granted = true
	await _steps(30)
	var car: Offroader = null
	raised = pose.begins_with("aim")
	match pose:
		"walk", "aim_walk": p.move_override = Vector2(0, -0.35)
		"run": p.move_override = Vector2(0, -1)
		"sprint":
			p.move_override = Vector2(0, -1)
			p.sprint_toggled = true
		"crouch", "crouch_walk":
			p.set_crouch(true)
			if pose == "crouch_walk":
				p.move_override = Vector2(0, -1)
		"prone", "crawl":
			p.low.lie()
			if pose == "crawl":
				p.move_override = Vector2(0, -1)
		"floor", "bed": p.seat.take(p.global_position, 0.0, p.global_position + Vector3(1, 0, 0), pose)
		"drive":
			car = Car.make(str(args.get("car", "pickup"))) as Offroader
			add_child(car)
			car.global_position = Vector3(3, 0.8, 0)
			await _steps(60)
			p.enter_vehicle(car)
	p.model.skeleton.skeleton_updated.connect(_read)
	if args.has("full"):
		for m in p.model.meshes():
			m.lod_bias = 100.0
	await _steps(50)
	low = Vector2(9, -9)
	each = Vector2(9, 9)
	await _steps(60)
	for k in 4:
		await _steps(9)
		var hips: Vector3 = at.get("pelvis", p.global_position)
		var mid := Vector3(hips.x, hips.y * 0.9 + 0.05, hips.z)
		var f := p.model.global_basis.z
		var s := p.model.global_basis.x
		var from: Vector3 = [mid + s * 4.2 + Vector3.UP * 0.4, mid + f * 4.0 + s * 1.2 + Vector3.UP * 0.7, mid - f * 3.6 - s * 1.6 + Vector3.UP * 0.7, mid + Vector3.UP * 4.0 + f * 1.2][k]
		if car:
			mid = hips + Vector3.UP * 0.2
			from = mid + (from - mid) * 1.7
			if args.has("bare"):         # without the coachwork, to see him sit
				from = mid + (from - mid) / 1.7
				for m in car.find_children("*", "MeshInstance3D", true, false):
					(m as MeshInstance3D).visible = p.model.is_ancestor_of(m)
		cam.current = true
		cam.fov = float(args.get("fov", "28"))
		cam.look_at_from_position(from, mid)
		await RenderingServer.frame_post_draw
		get_viewport().get_texture().get_image().save_jpg("%s/%s_%d.jpg" % [args.get("out", "/tmp"), pose, k], 0.9)
	var line := ""
	for b: String in BONES:
		line += "%s %.2f  " % [b, (at.get(b, Vector3.ZERO) as Vector3).y]
	print("BODY %-12s %s" % [pose, line])
	print("LOW  %-12s the lower ball of the foot is %.3f to %.3f m up, each at its lowest %.3f, %.3f" % [pose, low.x, low.y, each.x, each.y])
	if car:
		print("SEAT in the car: ball of the foot %s, hips %s, ground clearance %.2f" % [car.global_transform.affine_inverse() * (at.ball_l as Vector3), car.global_transform.affine_inverse() * (at.pelvis as Vector3), car.global_position.y])
		p.exit_vehicle(true)
		car.queue_free()
	p.queue_free()
	at.clear()
	await _steps(4)


func _read() -> void:
	var sk := p.model.skeleton
	for b: String in BONES:
		var i := sk.find_bone(b)
		if i >= 0:
			at[b] = sk.global_transform * sk.get_bone_global_pose(i).origin
	var l: float = at.ball_l.y - p.global_position.y
	var r: float = at.ball_r.y - p.global_position.y
	low = Vector2(minf(low.x, minf(l, r)), maxf(low.y, minf(l, r)))
	each = Vector2(minf(each.x, l), minf(each.y, r))


func _steps(n: int) -> void:
	for i in n:
		var hold := RojanKit.hold_of(p.model) if is_instance_valid(p) else null
		if hold and (raised or p.prone):
			hold.raised = true
			hold.aim_dir = p.model.global_basis.z
		await get_tree().physics_frame

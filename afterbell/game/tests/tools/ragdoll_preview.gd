extends Node3D
## Visual check for Ragdoll: both rigs fall side by side on a floor.
##   tools/screenshot.sh out.png 1280x720 --scene=res://tests/tools/ragdoll_preview.gd --after=90

func shot_setup(args: Dictionary) -> void:
	Settings.set_value("graphics/quality", "medium", false)
	var env := WorldEnvironment.new()
	var e := Environment.new()
	e.background_mode = Environment.BG_COLOR
	e.background_color = Color(0.22, 0.22, 0.25)
	e.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	e.ambient_light_color = Color(0.6, 0.6, 0.65)
	e.ambient_light_energy = 0.6
	env.environment = e
	add_child(env)
	var sun := DirectionalLight3D.new()
	sun.rotation_degrees = Vector3(-50, 30, 0)
	sun.shadow_enabled = true
	add_child(sun)
	TestWorld.floor(self)
	var ground := MeshInstance3D.new()
	var pm := PlaneMesh.new()
	pm.size = Vector2(40, 40)
	ground.mesh = pm
	add_child(ground)
	var models: Array[CharacterModel] = []
	for i in 2:
		var m := CharacterModel.new()
		m.outfit = ["peshmerga", "militia"][i]
		add_child(m)
		m.position = Vector3(-0.9 + i * 1.8, 0, 0)
		models.append(m)
	for f in 5:
		await get_tree().physics_frame
	for m in models:
		Ragdoll.fall(m, Vector3(0, 0.5, -1.5))
	for f in int(args.get("after", "90")):
		await get_tree().physics_frame
	var cam := Camera3D.new()
	cam.position = Vector3(0, 2.2, 3.2)
	cam.fov = 45
	add_child(cam)
	cam.look_at(Vector3(0, 0.2, -0.6))
	cam.current = true

extends Node3D
## Visual check for CharacterModel: three views, chosen animation.

func shot_setup(args: Dictionary) -> void:
	var env := WorldEnvironment.new()
	var e := Environment.new()
	e.background_mode = Environment.BG_COLOR
	e.background_color = Color(0.22, 0.22, 0.25)
	e.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	e.ambient_light_color = Color(0.6, 0.6, 0.65)
	e.ambient_light_energy = 0.6
	e.tonemap_mode = Environment.TONE_MAPPER_AGX
	env.environment = e
	add_child(env)
	var sun := DirectionalLight3D.new()
	sun.rotation_degrees = Vector3(-35, 30, 0)
	sun.light_energy = 1.6
	sun.shadow_enabled = true
	add_child(sun)
	var anim: String = args.get("anim", "Idle")
	var t := float(args.get("t", "0.3"))
	for i in 3:
		var c := CharacterModel.new()
		add_child(c)
		c.position = Vector3((i - 1) * 1.1, 0, 0)
		c.rotation_degrees.y = [0.0, 180.0, 50.0][i]
		c.anim_player.play(anim)
		c.anim_player.seek(t, true)
		c.anim_player.speed_scale = 0.0
	var cam := Camera3D.new()
	cam.position = Vector3(0, 1.0, 4.0)
	cam.fov = 40
	add_child(cam)
	cam.look_at(Vector3(0, 0.9, 0))
	cam.current = true

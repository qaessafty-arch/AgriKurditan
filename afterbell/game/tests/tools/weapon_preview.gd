extends Node3D
## Visual check: one character per weapon family, in the sword idle pose.
##   tools/screenshot.sh out.png 1280x720 --scene=res://tests/tools/weapon_preview.gd

const IDS := ["veil_blade", "bronze_lance", "ember_edge", "thornbrand", "sunreed_staff"]


func shot_setup(_args: Dictionary) -> void:
	var env := WorldEnvironment.new()
	var e := Environment.new()
	e.background_mode = Environment.BG_COLOR
	e.background_color = Color(0.2, 0.2, 0.24)
	e.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	e.ambient_light_color = Color(0.6, 0.6, 0.65)
	e.ambient_light_energy = 0.7
	env.environment = e
	add_child(env)
	var sun := DirectionalLight3D.new()
	sun.rotation_degrees = Vector3(-35, 30, 0)
	sun.light_energy = 1.6
	add_child(sun)
	for i in IDS.size():
		var c := CharacterModel.new()
		add_child(c)
		c.position = Vector3((i - 2) * 1.15, 0, 0)
		c.rotation_degrees.y = 25.0
		c.anim_player.play("Sword_Idle")
		c.anim_player.seek(0.3, true)
		c.anim_player.speed_scale = 0.0
		var s := Sword.attach(c)
		await get_tree().process_frame
		s.set_weapon(IDS[i])
	var cam := Camera3D.new()
	cam.position = Vector3(0, 1.1, 5.2)
	cam.fov = 42
	add_child(cam)
	cam.look_at(Vector3(0, 0.95, 0))
	cam.current = true

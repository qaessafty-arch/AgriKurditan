extends Node3D
## Visual check of a world variant from a fixed camera.
##   --variant=academy|veil --cam=x,y,z --look=x,y,z

func shot_setup(args: Dictionary) -> void:
	var variant := StringName(args.get("variant", "academy"))
	var b := AcademyBuilder.new(variant)
	b.build(self)
	var we := WorldEnvironment.new()
	we.environment = Atmosphere.environment(variant)
	add_child(we)
	var sun := DirectionalLight3D.new()
	add_child(sun)
	Atmosphere.configure_sun(sun, variant)
	var cam := Camera3D.new()
	add_child(cam)
	cam.fov = float(args.get("fov", "60"))
	cam.position = _v(args.get("cam", "0,1.7,21"))
	cam.look_at(_v(args.get("look", "0,6,-20")))
	cam.current = true


func _v(s: String) -> Vector3:
	var p := s.split(",")
	return Vector3(float(p[0]), float(p[1]), float(p[2]))

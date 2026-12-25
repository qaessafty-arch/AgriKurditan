extends Node
## Draws each Rojan gun from its own model, side on, as a flat white shape
## for the weapon card: tests/tools/gun_pictures.tscn -- --out=DIR
## Run again when a gun model changes, then import.

const SIZE := Vector2i(384, 128)


func _ready() -> void:
	var out := "res://assets/ui/guns"
	for a in OS.get_cmdline_user_args():
		if a.begins_with("--out="):
			out = a.trim_prefix("--out=")
	var vp := SubViewport.new()
	vp.size = SIZE * 2
	vp.transparent_bg = true
	vp.own_world_3d = true
	vp.render_target_update_mode = SubViewport.UPDATE_ALWAYS
	add_child(vp)
	var white := StandardMaterial3D.new()
	white.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	white.cull_mode = BaseMaterial3D.CULL_DISABLED
	var mi := MeshInstance3D.new()
	mi.material_override = white
	vp.add_child(mi)
	var cam := Camera3D.new()
	cam.projection = Camera3D.PROJECTION_ORTHOGONAL
	vp.add_child(cam)
	for id: String in GunModels.ORDER:
		mi.mesh = GunModels.mesh(id)
		var box := mi.mesh.get_aabb()
		var c := box.get_center()
		# the barrel lies along X; look along Z
		cam.size = maxf(box.size.y, box.size.x * SIZE.y / float(SIZE.x)) * 1.06
		cam.position = c + Vector3(0, 0, 5)
		for i in 4:
			await RenderingServer.frame_post_draw
		var img := vp.get_texture().get_image()
		img.convert(Image.FORMAT_RGBA8)
		for y in img.get_height():
			for x in img.get_width():
				img.set_pixel(x, y, Color(1, 1, 1, img.get_pixel(x, y).a))
		img.resize(SIZE.x, SIZE.y, Image.INTERPOLATE_LANCZOS)
		img.save_png("%s/%s.png" % [out, id])
		print("GUN ", id, " ", box.size)
	get_tree().quit()

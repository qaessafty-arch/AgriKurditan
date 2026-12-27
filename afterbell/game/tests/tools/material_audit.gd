extends Node
## What every surface of the running Rojan map is made of (docs/MATERIALS.md):
## one line a material, with its textures, and the ones that need a look: no
## picture, no normal map, no roughness map, too large, not compressed, no
## mipmaps. Headless:
##   godot --headless --path game res://tests/tools/material_audit.tscn [-- --all]

const MAPS := ["albedo_texture", "normal_texture", "roughness_texture", "ao_texture", "metallic_texture", "emission_texture", "detail_albedo", "detail_normal", "orm_texture"]
const LARGE := 2048

var seen := {}            ## material -> [where, how many surfaces]
var textures := {}        ## texture -> true


func _ready() -> void:
	RojanSave.on = false
	var rj := (load(Rojan.SCENE_PATH) as PackedScene).instantiate() as Rojan
	add_child(rj)
	while rj.building:
		await get_tree().process_frame
	rj.shot_setup({"place": "old_village"})
	await get_tree().process_frame
	_walk(rj)
	_say(OS.get_cmdline_user_args().has("--all"))
	get_tree().quit()


func _walk(n: Node) -> void:
	if n is GeometryInstance3D:
		var g := n as GeometryInstance3D
		var mesh: Mesh = null
		if g is MeshInstance3D:
			mesh = (g as MeshInstance3D).mesh
		elif g is MultiMeshInstance3D and (g as MultiMeshInstance3D).multimesh:
			mesh = (g as MultiMeshInstance3D).multimesh.mesh
		elif g is GPUParticles3D:
			mesh = (g as GPUParticles3D).draw_pass_1
		if mesh:
			for i in mesh.get_surface_count():
				var m := g.material_override
				if m == null and g is MeshInstance3D:
					m = (g as MeshInstance3D).get_surface_override_material(i)
				if m == null:
					m = mesh.surface_get_material(i)
				_add(m, n)
	for c in n.get_children():
		_walk(c)


func _add(m: Material, n: Node) -> void:
	if not seen.has(m):
		var up := n
		var path := str(n.name)
		for i in 3:
			up = up.get_parent()
			if up == null or up is Rojan:
				break
			path = str(up.name) + "/" + path
		seen[m] = [path, 0]
	seen[m][1] += 1


func _maps(m: Material) -> Array:
	var out: Array = []
	if m is BaseMaterial3D:
		for id: String in MAPS:
			var t: Variant = m.get(id)
			if t is Texture2D:
				out.append([id, t])
	elif m is ShaderMaterial and (m as ShaderMaterial).shader:
		for u: Dictionary in (m as ShaderMaterial).shader.get_shader_uniform_list():
			var t: Variant = (m as ShaderMaterial).get_shader_parameter(u.name)
			if t is Texture:
				out.append([u.name, t])
	return out


func _say(all: bool) -> void:
	var n := {"materials": 0, "own shader": 0, "flat": 0, "no normal": 0, "no roughness": 0}
	for m: Material in seen:
		n.materials += 1
		var maps := _maps(m)
		var flags: Array[String] = []
		for e: Array in maps:
			textures[e[1]] = true
		if m == null:
			flags.append("NO MATERIAL")
		elif m is ShaderMaterial:
			n["own shader"] += 1
		elif m is BaseMaterial3D:
			var b := m as BaseMaterial3D
			var ids := maps.map(func(e: Array) -> String: return e[0])
			if b.shading_mode != BaseMaterial3D.SHADING_MODE_UNSHADED and b.billboard_mode == BaseMaterial3D.BILLBOARD_DISABLED:
				if not "albedo_texture" in ids and not b.vertex_color_use_as_albedo:
					flags.append("flat")
					n.flat += 1
				if not "normal_texture" in ids:
					flags.append("no normal")
					n["no normal"] += 1
				if not "roughness_texture" in ids and not "orm_texture" in ids:
					flags.append("rough=%.2f" % b.roughness)
					n["no roughness"] += 1
				if b.metallic > 0.05 and b.metallic < 0.9 and not "metallic_texture" in ids:
					flags.append("half metal %.2f" % b.metallic)
		if all or not flags.is_empty():
			print("MAT %4d x %s | %s | %s" % [seen[m][1], seen[m][0], m.resource_name if m else "", ", ".join(flags)])
	var bytes := 0
	var bad: Array[String] = []
	for t: Texture in textures:
		if not t is Texture2D:
			continue
		var img := (t as Texture2D).get_image()
		if img == null:
			continue
		bytes += img.get_data_size()
		var why: Array[String] = []
		if maxi(img.get_width(), img.get_height()) > LARGE:
			why.append("large")
		if not img.is_compressed() and img.get_width() * img.get_height() > 256 * 256:
			why.append("not compressed")
		if not img.has_mipmaps() and img.get_width() > 128:
			why.append("no mipmaps")
		if not why.is_empty():
			bad.append("TEX %dx%d %s %.1f MB: %s" % [img.get_width(), img.get_height(), t.resource_path, img.get_data_size() / 1048576.0, ", ".join(why)])
	for b in bad:
		print(b)
	print("AUDIT %s; %d textures, %.0f MB" % [n, textures.size(), bytes / 1048576.0])

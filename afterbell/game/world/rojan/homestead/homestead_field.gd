class_name HomesteadField
extends Node3D
## One of the player's own fields (F71): turned earth in real furrows, and
## plants on the ridges that come up, stand and turn ripe as it grows
## (HomesteadRules.grow). The plants wear the village fields' materials.

const ROW := 0.7
const RIDGE := 0.13

var size := Vector2.ZERO
var crop := ""
var _spots: Array[Transform3D] = []
var _plants: MultiMeshInstance3D
var _shown := -1               ## the step of growth now drawn


func lay(p_size: Vector2, g: Callable, rng: RandomNumberGenerator) -> HomesteadField:
	size = p_size
	var h := size * 0.5
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	st.set_custom_format(0, SurfaceTool.CUSTOM_RGBA_FLOAT)
	var look: Array = RojanFields.LOOK.ploughed
	var col := (look[1] as Color).srgb_to_linear()
	col.a = 0.0                      # all soil
	var ripe := (look[2] as Color).srgb_to_linear()
	ripe.a = 0.16
	st.set_color(col)
	st.set_custom(0, ripe)
	# furrow, slope, ridge, slope; its rim goes under the grass
	var rows := int(size.y / ROW) * 4
	var cols := 16
	var pts := PackedVector3Array()
	for j in rows + 1:
		var z := -h.y + size.y * j / rows
		for i in cols + 1:
			var x := -h.x + size.x * i / cols
			var rim := i == 0 or j == 0 or i == cols or j == rows
			var up: float = -0.2 if rim else [0.03, 0.08, RIDGE, 0.08][j % 4] + rng.randf_range(-0.018, 0.022)
			pts.append(Vector3(x, float(g.call(x, z)) + up, z + (0.0 if rim else 0.05 * sin(x * 1.7))))
	for j in rows:
		for i in cols:
			var a := j * (cols + 1) + i
			for k: int in [a, a + 1, a + cols + 2, a, a + cols + 2, a + cols + 1]:
				st.set_uv(Vector2(pts[k].x + h.x, pts[k].z + h.y))
				st.add_vertex(pts[k])
	st.generate_normals()
	var soil := MeshInstance3D.new()
	soil.name = "Soil"
	soil.mesh = st.commit()
	soil.material_override = RojanFields.canopy_material()
	soil.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	soil.visibility_range_end = 400.0
	add_child(soil)
	var gap: float = Settings.phone_value(0.34, 0.22)
	for r in int(size.y / ROW) - 1:
		var z := -h.y + (r + 0.5) * ROW + 0.35 - ROW * 0.5 + ROW * 0.5
		for i in int((size.x - 0.8) / gap):
			var x := -h.x + 0.4 + (i + rng.randf()) * gap
			var b := Basis(Vector3.UP, rng.randf() * TAU).scaled(Vector3.ONE * rng.randf_range(0.82, 1.15))
			_spots.append(Transform3D(b, Vector3(x, float(g.call(x, z)) + RIDGE - 0.03, z + 0.05 * sin(x * 1.7) + rng.randf_range(-0.05, 0.05))))
	var ty: float = g.call(h.x + 0.35, h.y - 0.6)
	HomesteadThings.scan(self, "rusted_spade_01", Vector3(h.x + 0.3, ty - 0.12, h.y - 0.6), 0.5, Vector2(0.06, 0.1))
	HomesteadThings.scan(self, "wicker_basket_02", Vector3(h.x + 0.55, g.call(h.x + 0.55, h.y - 1.5), h.y - 1.5), 1.0)
	set_meta("use", Vector3(0.0, g.call(0.0, h.y + 0.4), h.y + 0.4))
	return self


## Draws `p_crop` at `ripeness` 0..1; "" clears the field.
func grow(p_crop: String, ripeness: float) -> void:
	var step := -1 if p_crop == "" else int(ripeness * 12.0)
	if p_crop == crop and step == _shown:
		return
	if p_crop != crop:
		if _plants:
			_plants.queue_free()
			_plants = null
		crop = p_crop
		if crop != "":
			_plants = MultiMeshInstance3D.new()
			_plants.name = "Plants"
			_plants.multimesh = MultiMesh.new()
			_plants.multimesh.transform_format = MultiMesh.TRANSFORM_3D
			_plants.multimesh.use_custom_data = true
			_plants.multimesh.mesh = RojanFields.stalk_mesh(crop)
			_plants.multimesh.instance_count = _spots.size()
			for i in _spots.size():
				_plants.multimesh.set_instance_custom_data(i, Color(fmod(i * 0.618, 1.0), 0.05, fmod(i * 0.381, 1.0), 0.0))
			# its own copy: this field ripens on its own days
			_plants.material_override = RojanFields.stalk_material(crop).duplicate()
			if crop == "greens":      # up close, the village's far fields' green is too fresh for this country
				var mat := _plants.material_override as ShaderMaterial
				mat.set_shader_parameter("base_color", Color(0.09, 0.12, 0.045))
				mat.set_shader_parameter("tip_color", Color(0.21, 0.26, 0.115))
			_plants.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
			_plants.visibility_range_end = RojanFields.STALKS + 12.0
			add_child(_plants)
	_shown = step
	if _plants == null:
		return
	var up := lerpf(0.16, 1.0, smoothstep(0.0, 0.85, ripeness))
	for i in _spots.size():
		var x := _spots[i]
		_plants.multimesh.set_instance_transform(i, Transform3D(x.basis.scaled(Vector3(lerpf(0.5, 1.0, up), up, lerpf(0.5, 1.0, up))), x.origin))
	(_plants.material_override as ShaderMaterial).set_shader_parameter("season_dry", smoothstep(0.7, 1.0, ripeness))
	(_plants.material_override as ShaderMaterial).set_shader_parameter("dormant", 0.0)


## A heap of hay: an uneven mound, every handful its own shade, with straws
## standing off it.
static func hay(w: RojanWares, at: Vector3, r: Vector3, rng: RandomNumberGenerator) -> void:
	const SIDES := 16
	const RINGS := 6
	var pts: Array = []
	for k in RINGS + 1:
		var t := float(k) / RINGS
		var ring: Array[Vector3] = []
		for i in SIDES:
			var a := TAU * (i + 0.5 * (k % 2)) / SIDES
			var out := sqrt(1.0 - t * t) * rng.randf_range(0.86, 1.1) * (1.0 + 0.1 * sin(a * 3.0 + at.x))
			ring.append(at + Vector3(cos(a) * r.x * out, r.y * t * rng.randf_range(0.93, 1.05), sin(a) * r.z * out))
		pts.append(ring)
	for k in RINGS:
		for i in SIDES:
			var j := (i + 1) % SIDES
			w._tri(pts[k][i], pts[k][j], pts[k + 1][i], HomesteadThings.HAY[rng.randi() % 3] * rng.randf_range(0.6, 1.05))
			w._tri(pts[k][j], pts[k + 1][j], pts[k + 1][i], HomesteadThings.HAY[rng.randi() % 3] * rng.randf_range(0.6, 1.05))
	for i in int(float(Settings.phone_value(110, 260)) * maxf(r.x, r.y)):
		var a := rng.randf() * TAU
		var t := rng.randf()
		var n := Vector3(cos(a) * sqrt(1.0 - t * t), t, sin(a) * sqrt(1.0 - t * t))
		var d := (n * 0.5 + Vector3(rng.randf_range(-1, 1), rng.randf_range(-0.7, 0.5), rng.randf_range(-1, 1))).normalized()
		w._bar(at + n * r - d * 0.05, at + n * r + d * rng.randf_range(0.06, 0.17), 0.005, HomesteadThings.HAY[rng.randi() % 3] * rng.randf_range(0.8, 1.2))

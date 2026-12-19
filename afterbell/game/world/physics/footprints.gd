class_name Footprints
extends MultiMeshInstance3D
## Footprints on soft ground: one MultiMesh (one draw call) holding a ring
## of the last MAX prints. Each print is a flat boot-shaped quad laid on the
## ground's normal, tinted by the surface, and fades out over its lifetime;
## rain washes prints away faster. Works on every renderer (no decals).

const MAX := 96
const SIZE := Vector2(0.2, 0.36)        # metres, one boot
const STRIDE_SIDE := 0.13                # half the gap between the feet
## Per surface: [tint (alpha = darkness), lifetime in s]
const SURFACES := {
	&"sand": [Color(0.34, 0.25, 0.14, 0.78), 30.0],
	&"ash": [Color(0.04, 0.03, 0.03, 0.75), 40.0],
	&"mud": [Color(0.12, 0.08, 0.05, 0.8), 25.0],
	&"snow": [Color(0.55, 0.62, 0.75, 0.55), 60.0],
}

var _next := 0
var _born := PackedFloat32Array()
var _life := PackedFloat32Array()
var _tint: Array[Color] = []
var _time := 0.0
var count := 0                           # prints stamped since made (tests)


func _init() -> void:
	var mm := MultiMesh.new()
	mm.transform_format = MultiMesh.TRANSFORM_3D
	mm.use_colors = true
	var q := QuadMesh.new()
	q.size = SIZE
	q.orientation = PlaneMesh.FACE_Y
	q.material = _material()
	mm.mesh = q
	mm.instance_count = MAX
	mm.visible_instance_count = 0
	multimesh = mm
	cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	_born.resize(MAX)
	_life.resize(MAX)
	_tint.resize(MAX)
	top_level = true


func _process(delta: float) -> void:
	_time += delta
	var n := multimesh.visible_instance_count
	if n == 0:
		return
	# Rain washes prints away three times faster.
	var wash := 1.0 + 2.0 * clampf(Weather.wetness, 0.0, 1.0)
	for i in n:
		var age := (_time - _born[i]) * wash
		var a := 1.0 - smoothstep(_life[i] * 0.6, _life[i], age)
		var c := _tint[i]
		multimesh.set_instance_color(i, Color(c.r, c.g, c.b, c.a * a))


## Lays one print. `facing` is the walking direction; `side` -1 or 1 puts
## it under the left or right foot.
func stamp(pos: Vector3, facing: Vector3, side: int, normal: Vector3, surface: StringName, size := 1.0) -> void:
	var def: Array = SURFACES.get(surface, SURFACES[&"sand"])
	var fwd := Vector3(facing.x, 0.0, facing.z)
	fwd = fwd.normalized() if fwd.length_squared() > 0.0001 else Vector3.FORWARD
	var up := normal.normalized() if normal.length_squared() > 0.0001 else Vector3.UP
	var right := fwd.cross(up).normalized()
	fwd = up.cross(right).normalized()
	# The quad's long side (SIZE.y) runs along its local z.
	var basis := Basis(right, up, -fwd).scaled(Vector3.ONE * size)
	var at := pos + right * STRIDE_SIDE * float(side) * size + up * 0.02
	var i := _next
	_next = (_next + 1) % MAX
	multimesh.set_instance_transform(i, Transform3D(basis, at))
	_born[i] = _time
	_life[i] = float(def[1])
	_tint[i] = def[0]
	multimesh.set_instance_color(i, def[0])
	multimesh.visible_instance_count = maxi(multimesh.visible_instance_count, i + 1)
	count += 1


static var _mat: StandardMaterial3D


static func _material() -> StandardMaterial3D:
	if _mat:
		return _mat
	_mat = StandardMaterial3D.new()
	_mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	_mat.vertex_color_use_as_albedo = true
	_mat.albedo_texture = _boot_texture()
	_mat.roughness = 1.0
	_mat.cull_mode = BaseMaterial3D.CULL_DISABLED
	_mat.render_priority = -1
	return _mat


## A soft boot sole: a wide toe pad and a smaller heel, drawn in code.
static func _boot_texture() -> ImageTexture:
	var w := 32
	var h := 64
	var img := Image.create(w, h, false, Image.FORMAT_RGBA8)
	for y in h:
		for x in w:
			var u := (x + 0.5) / w * 2.0 - 1.0
			var v := (y + 0.5) / h
			# toe pad (v 0..0.62) and heel (v 0.7..1), each an ellipse
			var toe := 1.0 - (pow(u / 0.92, 2.0) + pow((v - 0.33) / 0.31, 2.0))
			var heel := 1.0 - (pow(u / 0.78, 2.0) + pow((v - 0.84) / 0.15, 2.0))
			var a := clampf(maxf(toe, heel) * 4.0, 0.0, 1.0)
			# a darker rim where the sole pressed deepest
			var rim := 1.0 - clampf(maxf(toe, heel) * 2.5, 0.0, 1.0) * 0.35
			img.set_pixel(x, y, Color(rim, rim, rim, a))
	img.generate_mipmaps()
	return ImageTexture.create_from_image(img)

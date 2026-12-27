class_name HitMarks
extends MultiMeshInstance3D
## What stays after a hit (F102): a pit where each round struck wall, wood,
## metal or ground, the last MOST of them in one draw, and a scorched ring
## where a grenade went off, the last SCORCHES. Marks on a vehicle ride along
## on it. A picture only, on each machine for itself.

const MOST := 160
const ON_CAR := 40
const SCORCHES := 6
const LASTS := 150.0            ## seconds a pit stays
const SCORCH_LASTS := 180.0
const LIFT := 0.012
## kind -> [the bruised ring's colour (alpha: how plain), size in metres]
const LOOK := {
	"stone": [Color(0.80, 0.77, 0.70, 0.75), 0.15],
	"wood": [Color(0.74, 0.58, 0.38, 0.85), 0.10],
	"metal": [Color(0.66, 0.67, 0.68, 0.95), 0.065],
	"soil": [Color(0.20, 0.15, 0.10, 0.65), 0.17],
	"snow": [Color(0.60, 0.65, 0.72, 0.6), 0.20],
}
static var _burn_tex: Texture2D
static var _burns: Array[Decal] = []

var laid := 0
var last := Vector3.ZERO        ## where the last one is, in the parent's own space
var _next := 0
var _now := 0.0
var _mat: ShaderMaterial


## The marks kept under `parent`: a world, or one vehicle.
static func of(parent: Node, most := MOST) -> HitMarks:
	var m := parent.get_node_or_null(^"HitMarks") as HitMarks
	if m == null:
		m = HitMarks.new()
		m.name = "HitMarks"
		m.multimesh.instance_count = most
		m.multimesh.visible_instance_count = 0
		parent.add_child(m)
	return m


func _init() -> void:
	_mat = ShaderMaterial.new()
	_mat.shader = preload("res://shaders/hit_mark.gdshader")
	var q := QuadMesh.new()
	q.size = Vector2.ONE
	q.orientation = PlaneMesh.FACE_Y
	q.material = _mat
	var mm := MultiMesh.new()
	mm.transform_format = MultiMesh.TRANSFORM_3D
	mm.use_colors = true
	mm.use_custom_data = true
	mm.mesh = q
	multimesh = mm
	cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	extra_cull_margin = 4.0


func _process(delta: float) -> void:
	_now += delta
	if multimesh.visible_instance_count > 0:
		_mat.set_shader_parameter("now", _now)


## A pit at `at` (in the world) on a face looking along `out`.
func pit(at: Vector3, out: Vector3, kind: String, size := 1.0) -> bool:
	if not LOOK.has(kind) or not is_inside_tree():
		return false
	var look: Array = LOOK[kind]
	var up := out.normalized() if out.length() > 0.1 else Vector3.UP
	var side := up.cross(Vector3.RIGHT if absf(up.x) < 0.9 else Vector3.FORWARD).normalized()
	var wide := float(look[1]) * size * randf_range(0.8, 1.25)
	var b := Basis(side, up, side.cross(up)).rotated(up, randf() * TAU)
	var xf := Transform3D(Basis(b.x * wide, b.y, b.z * wide), at + up * LIFT)
	var i := _next
	_next = (_next + 1) % multimesh.instance_count
	xf = global_transform.affine_inverse() * xf
	last = xf.origin
	multimesh.set_instance_transform(i, xf)
	multimesh.set_instance_color(i, look[0])
	multimesh.set_instance_custom_data(i, Color(_now, LASTS, randf(), 1.0))
	multimesh.visible_instance_count = maxi(multimesh.visible_instance_count, i + 1)
	laid += 1
	return true


## The black ring a blast leaves, laid over whatever is there.
static func scorch(parent: Node, at: Vector3, size := 1.0) -> Decal:
	if parent == null or not parent.is_inside_tree():
		return null
	_burns = _burns.filter(func(d: Variant) -> bool: return is_instance_valid(d) and not (d as Decal).is_queued_for_deletion())
	while _burns.size() >= SCORCHES:
		(_burns.pop_front() as Decal).queue_free()
	var d := Decal.new()
	d.name = "Scorch"
	d.texture_albedo = _burnt()
	d.size = Vector3(4.6, 3.0, 4.6) * size
	d.modulate = Color(0.055, 0.045, 0.036)
	d.albedo_mix = 0.92
	d.normal_fade = 0.25
	d.distance_fade_enabled = true
	d.distance_fade_begin = 70.0
	d.distance_fade_length = 25.0
	d.rotation.y = randf() * TAU
	parent.add_child(d)
	d.global_position = at
	_burns.append(d)
	var tw := d.create_tween()
	tw.tween_interval(SCORCH_LASTS * 0.7)
	tw.tween_property(d, "albedo_mix", 0.0, SCORCH_LASTS * 0.3)
	tw.tween_callback(d.queue_free)
	return d


## Soot: thick in the middle, thrown out in tongues at the rim. Drawn once.
static func _burnt() -> Texture2D:
	if _burn_tex:
		return _burn_tex
	const S := 128
	var n := FastNoiseLite.new()
	n.seed = 23
	n.frequency = 0.05
	var img := Image.create(S, S, true, Image.FORMAT_RGBA8)
	for y in S:
		for x in S:
			var p := Vector2(x - S * 0.5 + 0.5, y - S * 0.5 + 0.5) / (S * 0.5)
			var a := p.angle()
			var tongue := 0.17 * n.get_noise_2d(cos(a) * 60.0 + 90.0, sin(a) * 60.0) + 0.10 * n.get_noise_2d(x, y)
			var r := p.length() * (1.0 - tongue * 1.6)
			var v := (1.0 - smoothstep(0.28, 0.92, r)) * (0.86 + 0.3 * n.get_noise_2d(x * 3.0, y * 3.0))
			img.set_pixel(x, y, Color(1, 1, 1, clampf(v, 0.0, 1.0) if p.length() < 0.98 else 0.0))
	img.generate_mipmaps()
	_burn_tex = ImageTexture.create_from_image(img)
	return _burn_tex

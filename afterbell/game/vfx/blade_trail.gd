class_name BladeTrail
extends MeshInstance3D
## A swing trail tied to the blade: every frame of a swing it records where
## the blade's base and tip are, and draws the ribbon between those samples,
## fading along its length. It follows the real arc the animation takes
## (combo, air or charged strike alike) instead of a fixed arc.
##
## Flat look: an unshaded, alpha-blended pale ribbon in the weapon's colour
## mixed toward white, no glow or additive light.

const LIFE := 0.16          # seconds a sample stays on the ribbon
const MIN_STEP := 0.015     # metres the tip must move before a new sample
const MAX_SAMPLES := 48
const ALPHA := 0.42         # opacity at the blade, fading to 0 at the tail

## Callables returning the blade's base and tip in world space.
var base_at: Callable
var tip_at: Callable
var active := false

var _samples: Array = []    # [base: Vector3, tip: Vector3, born: float]
var _clock := 0.0
var _mat: StandardMaterial3D
var _mesh: ImmediateMesh


func _init() -> void:
	top_level = true
	cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	_mesh = ImmediateMesh.new()
	mesh = _mesh
	_mat = StandardMaterial3D.new()
	_mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	_mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	_mat.cull_mode = BaseMaterial3D.CULL_DISABLED
	_mat.vertex_color_use_as_albedo = true
	_mat.no_depth_test = false
	material_override = _mat


## Starts recording. `color` is the weapon's colour; the ribbon is a pale
## version of it.
func start(color: Color) -> void:
	_mat.albedo_color = Color(color.lerp(Color.WHITE, 0.55), 1.0)
	_samples.clear()
	active = true
	visible = true
	_sample()


## Stops recording; what is drawn fades out over LIFE.
func stop() -> void:
	active = false


func sample_count() -> int:
	return _samples.size()


## Length of the ribbon's tip edge, metres (tests: the trail follows the blade).
func tip_length() -> float:
	var d := 0.0
	for i in range(1, _samples.size()):
		d += (_samples[i][1] as Vector3).distance_to(_samples[i - 1][1])
	return d


func _process(delta: float) -> void:
	_clock += delta
	if active:
		_sample()
	while not _samples.is_empty() and _clock - float(_samples[0][2]) > LIFE:
		_samples.pop_front()
	_rebuild()
	if not active and _samples.is_empty():
		visible = false


func _sample() -> void:
	if not base_at.is_valid() or not tip_at.is_valid():
		return
	var b: Vector3 = base_at.call()
	var t: Vector3 = tip_at.call()
	if not _samples.is_empty() and (_samples[-1][1] as Vector3).distance_to(t) < MIN_STEP:
		_samples[-1][2] = _clock   # still: keep the newest sample fresh
		return
	_samples.append([b, t, _clock])
	if _samples.size() > MAX_SAMPLES:
		_samples.pop_front()


func _rebuild() -> void:
	_mesh.clear_surfaces()
	if _samples.size() < 2:
		return
	_mesh.surface_begin(Mesh.PRIMITIVE_TRIANGLE_STRIP)
	for s: Array in _samples:
		var age := clampf((_clock - float(s[2])) / LIFE, 0.0, 1.0)
		var a := ALPHA * (1.0 - age) * (1.0 - age)
		# the inner edge is fainter than the edge the tip cuts
		_mesh.surface_set_color(Color(1, 1, 1, a * 0.35))
		_mesh.surface_add_vertex(s[0])
		_mesh.surface_set_color(Color(1, 1, 1, a))
		_mesh.surface_add_vertex(s[1])
	_mesh.surface_end()

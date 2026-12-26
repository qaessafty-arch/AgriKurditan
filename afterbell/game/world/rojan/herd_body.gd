class_name HerdBody
extends Node3D
## A deer's, goat's or sheep's body: its model, its coat and how it moves
## (assets/rojan/herd, made by tools/assets/build_herd.py). The models stand
## as high as the horse and have its bones, so HorsePose moves them and this
## only scales them. What the animal does is the owner's business; it says so
## through `mood` and calls `step` each frame.

const DIR := "res://assets/rojan/herd"
const TALL := 1.5                 ## the models' height at the withers
## How high each kind stands (m), and the coats it comes in ("" is the first).
const KINDS := {
	"doe": {"height": 1.02, "coats": [""], "bow": 1.05, "low": 0.87},
	"stag": {"height": 1.18, "coats": [""], "bow": 1.0, "low": 0.87},
	"goat": {"height": 0.74, "coats": ["", "", "", "Brown"], "bow": 0.85, "low": 0.69},
	"sheep": {"height": 0.76, "coats": [""], "bow": 0.8, "low": 0.66},
}
const NEAR := 45.0                ## every frame within this of the camera
const FAR := 170.0                ## past this the legs are not worth moving
const FALL := 0.7                 ## seconds to fall over dead

enum Mood { STAND, GRAZE, LOOK, REST, DEAD }

var kind := "doe"
var mood := Mood.STAND
var pose := HorsePose.new()
var skeleton: Skeleton3D
var mesh: MeshInstance3D
var size := 1.0

var _rng := RandomNumberGenerator.new()
var _fallen := 0.0
var _owed := 0.0
var _count := 0
var _chew := 0.0
var _side := 1.0

static var _mats := {}


static func files() -> Array:
	var out := []
	for k: String in KINDS:
		out.append("%s/%s.glb" % [DIR, k])
	return out


## One material for all of a kind and coat.
static func material(p_kind: String, coat: String) -> ORMMaterial3D:
	var key := p_kind + coat
	if not _mats.has(key):
		var m := RideMount.solid_material(DIR, p_kind.capitalize())
		if coat != "":
			m.albedo_texture = load("%s/T_%s_%s.webp" % [DIR, p_kind.capitalize(), coat])
		_mats[key] = m
	return _mats[key]


func setup(p_kind: String, seed_value: int) -> HerdBody:
	kind = p_kind
	name = "Body"
	_rng.seed = seed_value
	_side = 1.0 if _rng.randf() < 0.5 else -1.0
	var def: Dictionary = KINDS[kind]
	size = float(def.height) / TALL * _rng.randf_range(0.93, 1.05)
	var model := (RojanPreload.fetch("%s/%s.glb" % [DIR, kind]) as PackedScene).instantiate() as Node3D
	model.scale = Vector3.ONE * size
	add_child(model)
	skeleton = model.find_children("*", "Skeleton3D", true, false)[0]
	mesh = model.find_children("*", "MeshInstance3D", true, false)[0]
	mesh.material_override = material(kind, def.coats[_rng.randi() % (def.coats as Array).size()])
	mesh.visibility_range_end = float(Settings.phone_value(170.0, 280.0))
	mesh.lod_bias = float(Settings.phone_value(0.12, 1.0))   # a flock is ten of these
	mesh.extra_cull_margin = 0.6
	pose.setup(skeleton, seed_value)
	pose.low = def.low
	pose.step(0.016, 0.0, 0.0, Callable(), 0.0)
	return self


## One frame: `speed` along its nose (m/s), `turning` radians a second,
## `height` gives the ground's height in the world at (x, z).
func step(delta: float, speed: float, turning: float, height: Callable) -> void:
	_owed += delta
	_count += 1
	var cam := get_viewport().get_camera_3d()
	var far := cam.global_position.distance_to(global_position) if cam else 0.0
	if (far > FAR and mood != Mood.DEAD) or (far > NEAR and (_count + int(_rng.seed)) % (2 if far < 90.0 else 4) != 0):
		return
	var dt := minf(_owed, 0.15)
	_owed = 0.0
	if mood == Mood.DEAD:
		_die(dt)
		return
	var ease_in := 1.0 - exp(-2.2 * dt)
	var graze := mood == Mood.GRAZE and speed < 0.4
	_chew = fmod(_chew + dt, 60.0)
	pose.neck = lerpf(pose.neck, 1.25 + sin(_chew * 1.3) * 0.05 if graze else (-0.12 if mood == Mood.LOOK else 0.05), ease_in)
	pose.bow = lerpf(pose.bow, float(KINDS[kind].bow) if graze else 0.0, ease_in)
	pose.look = pose.look.lerp(Vector2(sin(_chew * 0.45) * 0.35 if graze else sin(_chew * 0.3) * 0.25, sin(_chew * 6.0) * 0.03 if graze else 0.0), ease_in)
	pose.ears = move_toward(pose.ears, 1.0 if speed > 5.0 else 0.0, dt * 3.0)
	pose.lie = move_toward(pose.lie, 1.0 if mood == Mood.REST and speed < 0.1 else 0.0, dt * (0.7 if speed < 0.1 else 3.0))
	var ground := Callable()
	if height.is_valid() and far < NEAR:
		var xf := global_transform
		var own := xf.origin.y
		ground = func(p: Vector3) -> float:
			var w := xf * (p * size)
			return (float(height.call(w.x, w.z)) - own) / size
	pose.step(dt, speed / size, turning, ground, 0.0)


## Falls on its side and lies there.
func _die(dt: float) -> void:
	if _fallen >= 1.0:
		return
	_fallen = minf(1.0, _fallen + dt / FALL)
	pose.neck = lerpf(pose.neck, 0.35, _fallen)
	pose.bow = lerpf(pose.bow, 0.0, _fallen)
	pose.lie = 0.0
	pose.stumble = sin(_fallen * PI) * 0.6
	pose.step(dt, 0.0, 0.0, Callable(), 0.0)
	var over := smoothstep(0.0, 1.0, _fallen)
	rotation.z = _side * over * 1.5
	position.y = over * 0.12 * size


## The head's middle, in the world.
func head() -> Vector3:
	return skeleton.global_transform * pose.carried("head", _head_rest())


func _head_rest() -> Vector3:
	return skeleton.get_bone_global_rest(skeleton.find_bone("head")).origin + Vector3(0.0, -0.06, 0.13)

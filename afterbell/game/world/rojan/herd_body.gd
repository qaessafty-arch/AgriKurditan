class_name HerdBody
extends Node3D
## A deer's, goat's or sheep's body: its model, its coat and how it moves
## (assets/rojan/herd, made by tools/assets/build_herd.py). The models stand
## as high as the horse and have its bones, so HorsePose moves them and this
## only scales them. What the animal does is the owner's business; it says so
## through `mood` and calls `step` each frame.

const DIR := "res://assets/rojan/herd"
## The wild ones are imported (WildMesh_3D, CC BY-NC 4.0: assets/rojan/wild/SOURCE.txt).
const WILD := "res://assets/rojan/wild"
const TALL := 1.5                 ## the models' height at the withers
## How high each kind stands (m), and the coats it comes in ("" is the first).
const KINDS := {
	"goat": {"height": 0.74, "coats": ["", "", "", "Brown"], "bow": 0.85, "low": 0.69},
	"sheep": {"height": 0.76, "coats": [""], "bow": 0.8, "low": 0.66},
	"doe": {"height": 1.0, "coats": [""], "bow": 0.78, "low": 0.80, "hold": -0.62, "wild": true},
	"stag": {"height": 1.16, "coats": [""], "bow": 0.72, "low": 0.80, "hold": -0.55, "wild": true},
	"billy": {"height": 0.92, "coats": [""], "bow": 0.77, "low": 0.74, "hold": -0.6, "wild": true},
	"nanny": {"height": 0.74, "coats": [""], "bow": 0.72, "low": 0.74, "hold": -0.55, "wild": true},
	"ram": {"height": 0.88, "coats": [""], "bow": 0.66, "low": 0.74, "hold": -0.4, "wild": true},
	"boar": {"height": 0.86, "coats": [""], "bow": 0.42, "low": 0.56, "hold": 0.0, "wild": true},
	"wolf": {"height": 0.76, "coats": [""], "bow": 0.66, "low": 0.68, "hold": -0.22, "wild": true},
	"fox": {"height": 0.40, "coats": [""], "bow": 0.6, "low": 0.68, "hold": -0.35, "wild": true},
	"bear": {"height": 1.04, "coats": [""], "bow": 0.55, "low": 0.58, "hold": 0.0, "wild": true},
}
const CHILD := 0.56               ## a young one's height to its mother's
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
var young := false
var strike := 0.0                 ## 1 as it bites or charges home, falling to 0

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
		out.append(file_of(k))
	return out


static func file_of(p_kind: String) -> String:
	return "%s/%s.glb" % [WILD if KINDS.get(p_kind, {}).get("wild", false) else DIR, p_kind]


## One material for all of a kind and coat.
static func material(p_kind: String, coat: String) -> ORMMaterial3D:
	var key := p_kind + coat
	if not _mats.has(key):
		var m := RideMount.solid_material(file_of(p_kind).get_base_dir(), p_kind.capitalize())
		if coat != "":
			m.albedo_texture = load("%s/T_%s_%s.webp" % [DIR, p_kind.capitalize(), coat])
		_mats[key] = m
	return _mats[key]


func setup(p_kind: String, seed_value: int, p_young := false) -> HerdBody:
	kind = p_kind
	young = p_young
	name = "Body"
	_rng.seed = seed_value
	_side = 1.0 if _rng.randf() < 0.5 else -1.0
	var def: Dictionary = KINDS[kind]
	size = float(def.height) / TALL * _rng.randf_range(0.93, 1.05) * (CHILD if young else 1.0)
	var model := (RojanPreload.fetch(file_of(kind)) as PackedScene).instantiate() as Node3D
	model.scale = Vector3.ONE * size
	add_child(model)
	skeleton = model.find_children("*", "Skeleton3D", true, false)[0]
	mesh = model.find_children("*", "MeshInstance3D", true, false)[0]
	mesh.material_override = material(kind, str(def.coats[_rng.randi() % (def.coats as Array).size()]))
	if young:                    # a big head, for its years
		skeleton.set_bone_pose_scale(skeleton.find_bone("head"), Vector3.ONE * 1.22)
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
	pose.bow = lerpf(pose.bow, float(KINDS[kind].bow) if graze else float(KINDS[kind].get("hold", 0.0)) * (1.0 - smoothstep(3.0, 9.0, speed) * 0.7) * (1.0 - pose.lie * 0.4), ease_in)
	pose.look = pose.look.lerp(Vector2(sin(_chew * 0.45) * 0.35 if graze else sin(_chew * 0.3) * 0.25, sin(_chew * 6.0) * 0.03 if graze else 0.0), ease_in)
	if strike > 0.0:             # the head goes down and out, and back
		strike = maxf(0.0, strike - dt * 1.9)
		var hit := sin(PI * clampf(strike * 1.15, 0.0, 1.0))
		pose.neck = lerpf(pose.neck, 0.55, hit * 0.7)
		pose.look.y = lerpf(pose.look.y, 0.35, hit)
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

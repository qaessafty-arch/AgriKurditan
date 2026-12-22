class_name TeaGlass
extends RifleHold
## A glass of tea in front of someone seated. It stands on the table until
## sip(), when the right hand reaches for it, raises it to the mouth and
## puts it back (RifleHold's two-bone arm, one hand of it).

const TIME := 4.4             ## seconds for one sip
const SIPS := 3               ## a glass is this many
const REACH := 0.16           ## share of TIME by which the hand is there
const LIFT := 0.40            ## at the mouth
const LOWER := 0.60           ## leaves the mouth
const DOWN := 0.84            ## back on the table
const FINGERS := ["index_01_r", "index_02_r", "middle_01_r", "middle_02_r", "ring_01_r", "ring_02_r", "pinky_01_r", "pinky_02_r"]
const LEAN := 0.5            ## the back bends this far to a low table, radians

static var _full: Mesh
static var _empty: Mesh
static var _dish: Mesh

var level := 0                ## sips left
var _t := 1.0                 ## 0..1 through a sip
var _spot := Vector3.ZERO     ## the glass's foot on the table
var _glass: MeshInstance3D


## For whoever `model` is, with the glass at `spot` on the table, empty.
static func lay(model: CharacterModel, spot: Vector3) -> TeaGlass:
	if _full == null:
		var w := RojanWares.new(3)
		w.tumbler(Vector3.ZERO, true)
		_full = w.small_mesh()
		w = RojanWares.new(3)
		w.tumbler(Vector3.ZERO, false)
		_empty = w.small_mesh()
		w = RojanWares.new(3)
		w.saucer(Vector3.ZERO)
		_dish = w.small_mesh()
	var g := TeaGlass.new()
	g.name = "TeaGlass"
	g.learn(model)
	g._spot = spot
	g._glass = MeshInstance3D.new()
	g._glass.mesh = _empty
	g._glass.top_level = true
	g._glass.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	g.add_child(g._glass)
	g.influence = 0.0
	model.skeleton.add_child(g)
	g._glass.global_position = spot
	var dish := g._glass.duplicate() as MeshInstance3D
	dish.mesh = _dish
	g.add_child(dish)
	dish.global_position = spot
	for n: String in ["spine_01"] + FINGERS:
		g._b[n] = model.skeleton.find_bone(model.bone(n))
	return g


func pour() -> void:
	level = SIPS
	_glass.mesh = _full


func ready_to_sip() -> bool:
	return level > 0 and _t >= 1.0


func sip() -> bool:
	if not ready_to_sip():
		return false
	_t = 0.0
	return true


## At the mouth now.
func drinking() -> bool:
	return _t > LIFT and _t < LOWER


func _process(delta: float) -> void:
	if _t >= 1.0:
		return
	var was := _t
	_t = minf(1.0, _t + delta / TIME)
	if was < LOWER and _t >= LOWER:
		level -= 1
		if level <= 0:
			_glass.mesh = _empty
	influence = smoothstep(0.0, REACH, _t) * (1.0 - smoothstep(DOWN, 1.0, _t))


func _process_modification_with_delta(_delta: float) -> void:
	if influence <= 0.001 or _t >= 1.0:
		_glass.global_transform = Transform3D(Basis.IDENTITY, _spot)
		return
	var sk := get_skeleton()
	var raised := smoothstep(REACH, LIFT, _t) * (1.0 - smoothstep(LOWER, DOWN, _t))
	if int(_b["spine_01"]) >= 0:
		_turn(sk, _b["spine_01"], Basis(Vector3.RIGHT, LEAN * (1.0 - raised)))
	_turn(sk, _b["spine_02"], Basis(Vector3.RIGHT, LEAN * (1.0 - raised)))
	_turn(sk, _b["Head"], Basis(Vector3.RIGHT, -LEAN * 1.3 * (1.0 - raised) - 0.12 * raised))
	var head := sk.get_bone_global_pose(_b["Head"])
	var table := sk.global_transform.affine_inverse() * _spot
	# the rim comes to the lips: before the face and a little under the head bone's middle
	var lips := head.origin + Vector3(-0.012, 0.035, 0.145)
	var tilt := 0.75 * smoothstep(LIFT - 0.05, LIFT + 0.08, _t) * (1.0 - smoothstep(LOWER - 0.05, LOWER + 0.05, _t))
	var stand := Basis(Vector3.RIGHT, -tilt)
	var foot := table.lerp(lips - stand * Vector3(0, 0.084, 0), raised) + Vector3.UP * 0.05 * sin(PI * raised)
	var fingers := Vector3(0.45, -0.1, 0.88).lerp(Vector3(0.42, 0.85, -0.05), raised).normalized()
	var side := Vector3(-0.85, 0.15, 0.45).lerp(Vector3(-0.8, 0.35, 0.45), raised).normalized()
	var middle := foot + stand * Vector3(0, 0.045, 0)
	_arm(sk, "r", middle - fingers * 0.105 + side * 0.035, fingers, side, Vector3(-0.6, -1.0, -0.15))
	# the fingers close round it
	var close := smoothstep(REACH * 0.6, REACH * 1.2, _t) * (1.0 - smoothstep(DOWN, DOWN + 0.06, _t))
	for n: String in FINGERS:
		if int(_b[n]) >= 0:
			sk.set_bone_pose_rotation(_b[n], sk.get_bone_pose_rotation(_b[n]) * Quaternion(Vector3.BACK, 0.6 * close))
	# until the fingers close on it, and once they let go, it stands on the table
	var held := _t > REACH and _t < DOWN
	_glass.global_transform = Transform3D((sk.global_basis.orthonormalized() * stand), sk.global_transform * foot) if held else Transform3D(Basis.IDENTITY, _spot)

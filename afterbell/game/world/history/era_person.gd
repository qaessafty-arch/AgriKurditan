class_name EraPerson
extends SagaPerson
## Someone of a history chapter: talks, follows and keeps rounds as the
## story's people do, may have something in hand or on their back, and keeps
## their feet on the land when they walk across it. Far off they are not drawn.

const SEEN := 130.0
## load -> [bone, where from the bone's rest in the model's metres, turn, size]
const HOLDS := {
	"spear": ["hand_r", Vector3.ZERO, Vector3.ZERO, 1.0],
	"water_skin": ["spine_03", Vector3(0.0, -0.36, -0.27), Vector3(0.0, 0.0, 0.0), 1.0],
	"straw_bundle": ["spine_03", Vector3(0.0, -0.32, -0.36), Vector3(0.0, 0.0, PI * 0.5), 0.8],
	"bundle": ["spine_03", Vector3(0.0, -0.36, -0.30), Vector3.ZERO, 0.9],
	"bread_bundle": ["spine_03", Vector3(0.0, -0.30, -0.30), Vector3.ZERO, 0.9],
	"firewood": ["spine_03", Vector3(0.0, -0.30, -0.34), Vector3.ZERO, 0.6],
	"slung_matchlock": ["spine_03", Vector3(0.0, 0.0, -0.245), Vector3.ZERO, 1.0],
	"slung_flintlock": ["spine_03", Vector3(0.0, 0.0, -0.225), Vector3.ZERO, 1.0],
	"slung_musket": ["spine_03", Vector3(0.0, 0.0, -0.235), Vector3.ZERO, 1.0],
	"slung_rifle": ["spine_03", Vector3(0.0, 0.0, -0.225), Vector3.ZERO, 1.0],
	"slung_automatic": ["spine_03", Vector3(0.0, 0.0, -0.215), Vector3.ZERO, 1.0],
	"slung_bow": ["spine_03", Vector3(0.0, 0.0, -0.225), Vector3.ZERO, 1.0],
	"slung_shield": ["spine_03", Vector3(0.0, 0.0, -0.205), Vector3.ZERO, 1.0],
	"cassette_radio": ["spine_03", Vector3(0.0, -0.20, 0.30), Vector3.ZERO, 1.0],
	"amplifier": ["spine_03", Vector3(0.0, -0.20, 0.33), Vector3.ZERO, 1.0],
	"grain_sack": ["spine_03", Vector3(0.0, -0.28, -0.32), Vector3.ZERO, 0.75],
	"snow_block": ["spine_03", Vector3(0.0, -0.30, -0.30), Vector3.ZERO, 0.8],
	"water_jar": ["spine_03", Vector3(0.27, -0.10, 0.06), Vector3(0.0, 0.0, -0.12), 0.8],
}

var seen := SEEN
var _corner := 1                  ## of a way with corners: the one walked to
var _out := true
var _feet: Array[PackedFloat32Array] = []   ## the height every metre, one row from corner to corner
var floor_at := Callable()        ## (x, z) -> the height to walk at, while on a round
var _held: Node3D
var _flees := Vector3.INF
var _look_again := 0.0


## What is carried: "" for nothing.
func hold(kind: String) -> void:
	if _held:
		_held.queue_free()
		_held = null
	if kind != "" and model and model.skeleton:
		_held = give(model, kind)


## Hangs `kind` on a body. The bone's own turn is taken out, so that a skin
## hangs down the back whichever way the bone's axes lie.
static func give(body: CharacterModel, kind: String) -> Node3D:
	var how: Array = HOLDS[kind]
	var sk := body.skeleton
	if kind == "spear":
		# stood on its butt beside the right hand
		var shaft := EraThings.make(kind, 120.0)
		shaft.position = Vector3(-0.33, 0.96, 0.10)
		shaft.rotation = Vector3(0.03, 0.0, 0.035)
		body.add_child(shaft)
		return shaft
	var at := BoneAttachment3D.new()
	at.name = "Load"
	at.bone_name = how[0]
	sk.add_child(at)
	var rest := sk.get_bone_global_rest(sk.find_bone(how[0]))
	var mi := EraThings.make(kind, 90.0)
	var up := Transform3D(Basis.from_euler(how[2]).scaled(Vector3.ONE * float(how[3])), rest.origin + (how[1] as Vector3))
	mi.transform = rest.affine_inverse() * up
	at.add_child(mi)
	return at


## Up and down a way, round each of its corners. `settled`: a point -> the same
## on what one sees there (EraStage.settled): a yard or a step stands higher
## than the land under it, and whoever crosses it does too.
func walk_along(way: Array[Vector3], settled: Callable) -> void:
	keep_round(way[0], way[-1])
	round_of = way
	_feet.clear()
	var y := way[0].y
	for k in way.size() - 1:
		var n := maxi(1, ceili(way[k].distance_to(way[k + 1])))
		var row := PackedFloat32Array()
		for i in n + 1:
			var q := way[k].lerp(way[k + 1], float(i) / n)
			if floor_at.is_valid():
				q.y = floor_at.call(q.x, q.z)
			y = (settled.call(q) as Vector3).y
			row.append(y)
		_feet.append(row)


## The height on the part of the way from corner `k` to the next, `p` being on it.
func feet_at(k: int, p: Vector3) -> float:
	var row: PackedFloat32Array = _feet[k]
	var a: Vector3 = round_of[k]
	var b: Vector3 = round_of[k + 1]
	var t := Vector2(p.x - a.x, p.z - a.z).length() / maxf(Vector2(b.x - a.x, b.z - a.z).length(), 0.01)
	var at := clampf(t, 0.0, 1.0) * (row.size() - 1)
	var i := mini(int(at), row.size() - 2)
	return lerpf(row[i], row[i + 1], at - i)


func _process(delta: float) -> void:
	_look_again -= delta
	if _look_again <= 0.0:
		_look_again = 0.4 + 0.02 * (get_instance_id() % 10)
		var cam := get_viewport().get_camera_3d()
		var near := cam != null and cam.global_position.distance_to(global_position) < seen
		if follows == null and visible != near:
			visible = near
			process_mode = Node.PROCESS_MODE_INHERIT
	if not visible and follows == null:
		talk.enabled = false
		return
	super(delta)


## Runs to `to` and is gone.
func flee(to: Vector3) -> void:
	silent = true
	_flees = to
	round_of = [to, to]


func _go_round(delta: float) -> void:
	if _flees == Vector3.INF:
		if not _feet.is_empty():
			_go_on(delta)
		else:
			super(delta)
		return
	_step_to(_flees, 5.2, delta)
	if Vector2(global_position.x - _flees.x, global_position.z - _flees.z).length() < 0.8:
		queue_free()


## On a way with corners: on to the next of them, and back from either end.
func _go_on(delta: float) -> void:
	visible = true
	talk.enabled = false
	var to: Vector3 = round_of[_corner]
	if Vector2(global_position.x - to.x, global_position.z - to.z).length() > 0.4:
		_step_to(to, WALK, delta)
		global_position.y = feet_at(clampi(_corner - 1 if _out else _corner, 0, _feet.size() - 1), global_position)
		return
	if _corner != (round_of.size() - 1 if _out else 0):
		_corner += 1 if _out else -1
		return
	# at an end: wait, look about, and go back the way they came
	animator.update_locomotion(0.0, true, 0.0)
	_wait += delta
	model.rotation.y += sin(_wait * 1.6) * delta * 0.7
	if _wait > PAUSE:
		_wait = 0.0
		_out = not _out


func _step_to(to: Vector3, speed: float, delta: float) -> void:
	super(to, speed, delta)
	if follows == null and floor_at.is_valid():
		global_position.y = floor_at.call(global_position.x, global_position.z)


## `visible` is ours: the older rule draws people to 150 m.
func near_view() -> bool:
	return visible

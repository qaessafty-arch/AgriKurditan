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
	"slung_bow": ["spine_03", Vector3(0.0, 0.0, -0.225), Vector3.ZERO, 1.0],
	"slung_shield": ["spine_03", Vector3(0.0, 0.0, -0.205), Vector3.ZERO, 1.0],
	"snow_block": ["spine_03", Vector3(0.0, -0.30, -0.30), Vector3.ZERO, 0.8],
	"water_jar": ["spine_03", Vector3(0.27, -0.10, 0.06), Vector3(0.0, 0.0, -0.12), 0.8],
}

var seen := SEEN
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


func walk_between(a: Vector3, b: Vector3) -> void:
	keep_round(a, b)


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
		super(delta)
		return
	_step_to(_flees, 5.2, delta)
	if Vector2(global_position.x - _flees.x, global_position.z - _flees.z).length() < 0.8:
		queue_free()


func _step_to(to: Vector3, speed: float, delta: float) -> void:
	super(to, speed, delta)
	if follows == null and floor_at.is_valid():
		global_position.y = floor_at.call(global_position.x, global_position.z)


## `visible` is ours: the older rule draws people to 150 m.
func near_view() -> bool:
	return visible

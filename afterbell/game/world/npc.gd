class_name NPC
extends Node3D
## A villager: lives a daily schedule of activities (work, prayer, talk,
## sitting, patrols, going home), walks between them on the region's
## navigation mesh, greets the player, shelters from rain and flees from
## hollows. Dialogue comes from the region scene (it knows the quests);
## this node only moves, animates and raises `talked`.

signal talked(npc: NPC)

const WALK_SPEED := 1.6
const RUN_SPEED := 4.2
const ARRIVE := 0.4
const GREET_RANGE := 3.5
const GREET_RESET := 8.0
const THREAT_RANGE := 16.0
const PERSONAL := 0.9           # separation radius from other people
## Activity -> idle clip held at the spot.
const IDLE_CLIP := {
	"idle": &"Idle", "work": &"Idle", "talk": &"Idle", "patrol": &"Idle",
	"pray": &"Fixing_Kneeling", "tend": &"Crouch_Idle", "sit": &"Sitting_Idle",
	"torch": &"Idle_Torch", "home": &"Idle",
}
## Activity -> one-shot clips played now and then while there.
const FIDGET := {"work": [&"Interact", &"PickUp_Table"], "tend": [&"Fixing_Kneeling"], "patrol": [&"Sword_Idle"]}
const DEFAULT_GREET := ["Well met.", "Late to be walking about."]

var id := ""
var display_name := ""
var title := ""
var schedule: Array = []
var greet_lines: Array = DEFAULT_GREET
## Ground height at an X/Z position (set by the region).
var ground: Callable
var model: CharacterModel
var animator: PlayerAnimator
var talk: Interactable
var busy := false               # held still while talking
## Where this villager shelters: a point just outside their house door
## (set by the region; ZERO = no house, they shelter where they stand).
var home_door := Vector3.ZERO
var has_home := false
## Seat facing for "sit" spots (the bench the builder placed).
var seat_facing := Vector3.ZERO
var activity := "idle"
var mode := "schedule"          # schedule | shelter | flee
var indoors := false
var _goal := Vector3.ZERO
var _path := PackedVector3Array()
var _straight := false          # path is a straight-line stand-in (no navmesh yet)
var _pi := 0
var _speed := WALK_SPEED
var _facing := Vector3.BACK
var _marker: Label3D
var _bark: Label3D
var _bark_left := 0.0
var _greeted := false
var _spot := Vector3.ZERO       # the current activity's spot
var _patrol_i := 0
var _wait := 0.0
var _fidget := 0.0
var _rng := RandomNumberGenerator.new()
var _idle_clip: StringName = &"Idle"
var _calm := 0.0                # seconds without a threat while fleeing
var _torch: Node3D
## People to keep a little distance from (other villagers, the player).
var neighbours: Array[Vector3] = []
var partner: NPC                # the villager this one is talking with


## The spot an NPC heads for at `hour`: the entry with the latest start at
## or before it, wrapping past midnight to the last entry of the day.
static func schedule_spot(p_schedule: Array, hour: float) -> Vector2:
	var e := _entry(p_schedule, hour)
	return e[1] if not e.is_empty() else Vector2.ZERO


## The activity at `hour` (third element of the entry; "idle" when absent).
static func schedule_activity(p_schedule: Array, hour: float) -> String:
	var e := _entry(p_schedule, hour)
	return str(e[2]) if e.size() > 2 else "idle"


static func _entry(p_schedule: Array, hour: float) -> Array:
	if p_schedule.is_empty():
		return []
	var best: Array = p_schedule[p_schedule.size() - 1]
	for e: Array in p_schedule:
		if float(e[0]) <= hour:
			best = e
	return best


## The spot of the schedule's "home" entry, if it has one.
static func home_spot(p_schedule: Array) -> Variant:
	for e: Array in p_schedule:
		if e.size() > 2 and str(e[2]) == "home":
			return e[1]
	return null


static func create(p_id: String, def: Dictionary, p_ground: Callable) -> NPC:
	var n := NPC.new()
	n.id = p_id
	n.name = "NPC_" + p_id
	n.display_name = def.name
	n.title = def.title
	n.schedule = def.schedule
	n.greet_lines = def.get("greet", DEFAULT_GREET)
	n.ground = p_ground
	var look: Array = def.look
	n.model = CharacterModel.new()
	n.model.outfit = "ranger"
	n.model.outfit_variant = look[0]
	n.model.hair = look[1]
	n.model.hair_color = Color(look[2])
	n.add_child(n.model)
	n._rng.seed = hash(p_id)
	return n


func _ready() -> void:
	add_to_group(&"npc")
	animator = PlayerAnimator.new()
	animator.name = "Animator"
	add_child(animator)
	animator.setup(model)
	talk = Interactable.create("Talk", 1.8)
	talk.interact_priority = 2
	add_child(talk)
	talk.interacted.connect(func(_p: Player) -> void: talked.emit(self))
	_marker = _label(96, Color(1.0, 0.82, 0.3), 2.35)
	# fade the marker out when the camera is right behind its owner, so a
	# villager between the camera and the hero never blocks the view with it
	_marker.visibility_range_begin = 4.0
	_marker.visibility_range_begin_margin = 1.5
	_marker.visibility_range_fade_mode = GeometryInstance3D.VISIBILITY_RANGE_FADE_SELF
	_bark = _label(40, Color(1, 0.97, 0.9), 2.05)
	_bark.no_depth_test = false
	_bark.outline_modulate = Color(0, 0, 0, 0.85)


func _label(size: int, color: Color, y: float) -> Label3D:
	var l := Label3D.new()
	l.billboard = BaseMaterial3D.BILLBOARD_ENABLED
	l.font_size = size
	l.pixel_size = 0.008 if size > 60 else 0.006
	l.outline_size = 18 if size > 60 else 10
	l.modulate = color
	l.position.y = y
	l.no_depth_test = true
	l.visible = false
	add_child(l)
	return l


## Places the NPC where the schedule says, without walking (region load).
func settle(hour: float) -> void:
	activity = schedule_activity(schedule, hour)
	mode = "schedule"
	_spot = _activity_point(hour)
	global_position = _spot
	_goal = _spot
	_path = PackedVector3Array()
	_arrive()


func set_hour(hour: float) -> void:
	var was := activity
	activity = schedule_activity(schedule, hour)
	_spot = _activity_point(hour)
	if activity != was:
		_patrol_i = 0
	if mode == "schedule":
		if activity != "home":
			_leave_home()
		if not indoors:
			_go(_spot, WALK_SPEED)


func _activity_point(hour: float) -> Vector3:
	var s := schedule_spot(schedule, hour)
	if schedule_activity(schedule, hour) == "home" and has_home:
		return home_door
	return _ground_point(s)


## "!" for a quest to give, "?" for one to hand in, "" for none.
func set_marker(text: String) -> void:
	_marker.text = text
	_marker.visible = text != "" and visible
	if text != "" and indoors:
		_leave_home()   # never hide someone the player needs to find
		_marker.visible = true


func has_marker() -> bool:
	return _marker.text != ""


func face(pos: Vector3) -> void:
	var d := pos - global_position
	d.y = 0.0
	if d.length() > 0.05:
		_facing = d.normalized()
		rotation.y = atan2(_facing.x, _facing.z)


func is_walking() -> bool:
	return not busy and not indoors and Vector2(_goal.x - global_position.x, _goal.z - global_position.z).length() > ARRIVE


## Shows a short line over the villager's head for a few seconds.
func bark(text: String, seconds := 3.0) -> void:
	_bark.text = text
	_bark.visible = visible
	_bark_left = seconds


## Called a few times a second by the region with what the villager can
## see: the player, the nearest hollow (or null) and the weather.
func sense(player_pos: Vector3, threat: Variant, raining: bool, night: bool) -> void:
	if busy:
		return
	# Danger first: run for the door.
	if threat != null and global_position.distance_to(threat) < THREAT_RANGE:
		_calm = 0.0
		if mode != "flee":
			mode = "flee"
			if not indoors:
				bark("Hollows! Get inside!", 2.5)
			_go(_shelter_point(), RUN_SPEED)
		return
	if mode == "flee":
		_calm += 0.25
		if _calm < 8.0:
			return
		mode = "schedule"
	# Rain: anyone not already home goes in.
	var outdoors := activity != "home"
	if raining and outdoors and mode != "shelter":
		mode = "shelter"
		_go(_shelter_point(), WALK_SPEED)
	elif not raining and mode == "shelter":
		mode = "schedule"
		_leave_home()
		_go(_spot, WALK_SPEED)
	elif mode == "schedule" and not indoors and _goal.distance_to(_spot) > 0.3 and activity != "patrol":
		_go(_spot, WALK_SPEED)
	# Greeting.
	if indoors or not visible:
		return
	var d := global_position.distance_to(player_pos)
	if d > GREET_RESET:
		_greeted = false
	elif d < GREET_RANGE and not _greeted and not is_walking():
		_greeted = true
		if _faces_freely():
			face(player_pos)
		bark(str(greet_lines[1 if night and greet_lines.size() > 1 else 0]))


func _faces_freely() -> bool:
	return activity in ["idle", "work", "talk", "patrol", "torch", "home"]


func _shelter_point() -> Vector3:
	return home_door if has_home else global_position


func _go(goal: Vector3, speed: float) -> void:
	_speed = speed
	if goal.distance_to(_goal) < 0.05 and not _path.is_empty():
		return
	_goal = goal
	_path = PackedVector3Array()
	_pi = 0
	if not is_inside_tree():
		return
	_plan()
	if not is_walking():
		_arrive()


## Asks the navigation server for a route to `_goal`. Until the region's
## mesh has synced (a few frames after load) it walks straight and asks again.
func _plan() -> void:
	_path = PackedVector3Array()
	_pi = 0
	var map := get_world_3d().navigation_map
	if NavigationServer3D.map_get_iteration_id(map) > 0:
		_path = NavigationServer3D.map_get_path(map, global_position, _goal, true)
	_straight = _path.is_empty()
	if _path.size() > 0 and Vector2(_path[-1].x - _goal.x, _path[-1].z - _goal.z).length() > 0.05:
		_path.append(_goal)   # the exact spot, past the mesh edge (a bench, a door)
	if _path.is_empty():
		_path.append(_goal)


func _leave_home() -> void:
	if not indoors:
		return
	indoors = false
	visible = true
	talk.enabled = true
	_marker.visible = _marker.text != ""


func _go_inside() -> void:
	if has_marker() or not has_home:
		return
	indoors = true
	visible = false
	talk.enabled = false
	_bark.visible = false


func _arrive() -> void:
	_path = PackedVector3Array()
	var go_in := (mode != "schedule" or activity == "home")
	if go_in and has_home and global_position.distance_to(home_door) < 1.0:
		_go_inside()
	if activity == "sit" and seat_facing != Vector3.ZERO and mode == "schedule":
		face(global_position + seat_facing)
	_wait = 2.0 + _rng.randf() * 2.0
	_fidget = 3.0 + _rng.randf() * 4.0


func _ground_point(p: Vector2) -> Vector3:
	var y: float = ground.call(p.x, p.y) if ground.is_valid() else 0.0
	return Vector3(p.x, y, p.y)


func _physics_process(delta: float) -> void:
	if _bark_left > 0.0:
		_bark_left -= delta
		if _bark_left <= 0.0:
			_bark.visible = false
	if indoors:
		return
	var speed := 0.0
	if is_walking():
		speed = _step(delta)
	elif mode == "schedule" and not busy:
		_idle_at_spot(delta)
	if animator:
		var clip: StringName = IDLE_CLIP.get(activity, &"Idle") if mode == "schedule" and speed == 0.0 else &"Idle"
		if activity == "talk" and (partner == null or not is_instance_valid(partner) or partner.activity != "talk"):
			clip = &"Idle"
		elif activity == "talk":
			clip = &"Idle_Talking"
		if busy:
			clip = &"Idle_Talking"
		if clip != _idle_clip:
			_idle_clip = clip
			animator.set_idle(clip)
		animator.update_locomotion(speed, true, 0.0)
	if _torch:
		_torch.visible = activity == "torch" and speed == 0.0 and mode == "schedule"


## Moves along the path; returns the ground speed used.
func _step(delta: float) -> float:
	if _path.is_empty() or (_straight and Engine.get_physics_frames() % 10 == 0):
		_plan()
	while _pi < _path.size() - 1 and Vector2(_path[_pi].x - global_position.x, _path[_pi].z - global_position.z).length() < 0.25:
		_pi += 1
	var target := _path[_pi] if _pi < _path.size() else _goal
	var d := target - global_position
	d.y = 0.0
	var dist := d.length()
	if dist < 0.02:
		if _pi >= _path.size() - 1:
			global_position = _ground_point(Vector2(_goal.x, _goal.z))
			_arrive()
		return 0.0
	var dir := d / dist
	# Keep out of each other's way: a sideways push away from anyone close.
	var push := Vector3.ZERO
	for o: Vector3 in neighbours:
		var a := global_position - o
		a.y = 0.0
		var l := a.length()
		if l > 0.01 and l < PERSONAL:
			push += a / l * (PERSONAL - l) / PERSONAL
	if push != Vector3.ZERO:
		dir = (dir + push * 0.8).normalized()
	var step := minf(_speed * delta, dist)
	var p := global_position + dir * step
	global_position = _ground_point(Vector2(p.x, p.z))
	_facing = _facing.slerp(dir, minf(1.0, delta * 8.0)).normalized()
	rotation.y = atan2(_facing.x, _facing.z)
	if _pi >= _path.size() - 1 and Vector2(_goal.x - global_position.x, _goal.z - global_position.z).length() <= ARRIVE:
		_arrive()
	return _speed


func _idle_at_spot(delta: float) -> void:
	if activity == "patrol":
		_wait -= delta
		if _wait <= 0.0:
			_patrol_i = (_patrol_i + 1) % 4
			var a := TAU * float(_patrol_i) / 4.0 + 0.4
			var c := Vector2(_spot.x, _spot.z) + Vector2(cos(a), sin(a)) * 5.0
			_go(_ground_point(c), WALK_SPEED)
			_wait = 3.0
		return
	if activity == "talk" and partner and is_instance_valid(partner) and partner.activity == "talk":
		var pd := partner.global_position - global_position
		pd.y = 0.0
		if pd.length() > 0.2:
			_facing = _facing.slerp(pd.normalized(), minf(1.0, delta * 3.0)).normalized()
			rotation.y = atan2(_facing.x, _facing.z)
	if FIDGET.has(activity):
		_fidget -= delta
		if _fidget <= 0.0 and animator and not animator.is_action_playing():
			var opts: Array = FIDGET[activity]
			animator.play_action(opts[_rng.randi() % opts.size()], 0.9)
			_fidget = 5.0 + _rng.randf() * 5.0


## A hand-held torch (a stick, a flame and a warm light) for night vigils.
func add_torch(flame: Material) -> void:
	if _torch or model.skeleton == null:
		return
	var bone := model.skeleton.find_bone("hand_r")
	if bone < 0:
		return
	var att := BoneAttachment3D.new()
	att.bone_name = "hand_r"
	model.skeleton.add_child(att)
	_torch = Node3D.new()
	att.add_child(_torch)
	var stick := MeshInstance3D.new()
	var cm := CylinderMesh.new()
	cm.top_radius = 0.025
	cm.bottom_radius = 0.02
	cm.height = 0.5
	stick.mesh = cm
	var wood := StandardMaterial3D.new()
	wood.albedo_color = Color(0.25, 0.16, 0.09)
	stick.material_override = wood
	stick.position = Vector3(0, 0.12, 0)
	_torch.add_child(stick)
	var fl := MeshInstance3D.new()
	var sm := SphereMesh.new()
	sm.radius = 0.07
	sm.height = 0.2
	fl.mesh = sm
	fl.material_override = flame
	fl.position = Vector3(0, 0.42, 0)
	fl.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	_torch.add_child(fl)
	var light := OmniLight3D.new()
	light.light_color = Color(1.0, 0.62, 0.3)
	light.light_energy = 1.6
	light.omni_range = 6.0
	light.position = Vector3(0, 0.5, 0)
	_torch.add_child(light)
	_torch.visible = false

class_name HomesteadPlanner
extends CanvasLayer
## Where a new thing goes (F71): its shape stands on the ground the player
## looks at (F109), near or far, its door towards them; pale where it fits, red
## where it does not, with the reason. Where it nearly fits it steps aside. The action button sets it down; R or the
## buttons on the screen turn it or put it away. Walls, fences and paths join
## the end of the last and go on piece after piece; a building stands square
## with its neighbour, unless the player wants it free (F104). A thing that
## stands already is moved the same way.

const STEP := PI / 12.0
const FAR := 12.0               ## m past its own front it can be held
const HOST_REACH := 16.0        ## and never further from the player's feet
const GRID := 0.1               ## it moves by this much, so it does not tremble
const FITS := Color(0.86, 0.83, 0.72, 0.5)
const NOT := Color(0.62, 0.16, 0.12, 0.5)

signal over

var land: Homestead
var kind := ""
var turn := 0.0
var at := Vector2.INF
var why := ""
var _ghost: Node3D
var _mat: StandardMaterial3D
var _put: Interactable
var _bar: PanelContainer
var _word: Label
var free := false               ## nothing pulls it into line
var moving := -1                ## the id of what is being moved, or -1
var joined := false
var _row: Array[UIButton] = []


func setup(p_land: Homestead) -> HomesteadPlanner:
	land = p_land
	name = "Planner"
	layer = 12
	return self


func _ready() -> void:
	_mat = StandardMaterial3D.new()
	_mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	_mat.roughness = 1.0
	_mat.metallic_specular = 0.0
	_put = Interactable.create("Place here", 0.6)
	_put.interact_priority = 5
	_put.enabled = false
	_put.interacted.connect(func(_p: Node) -> void: put.call_deferred())
	land.chores.add_child(_put)
	var root := Control.new()
	root.set_anchors_preset(Control.PRESET_FULL_RECT)
	root.mouse_filter = Control.MOUSE_FILTER_IGNORE
	root.theme = UITheme.build(Settings.get_value("ui/text_scale"))
	add_child(root)
	_bar = PanelContainer.new()
	_bar.add_theme_stylebox_override("panel", UITheme.panel_box(Color(UITheme.SURFACE, 0.9)))
	root.add_child(_bar)
	var row := HBoxContainer.new()
	row.add_theme_constant_override("separation", 10)
	_bar.add_child(row)
	_word = UITheme.label("", UITheme.FONT_SMALL)
	_word.custom_minimum_size.x = 230
	_word.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_word.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	row.add_child(_word)
	for b: Array in [["Turn left", func() -> void: turn -= STEP], ["Turn right", func() -> void: turn += STEP], ["Join", _free], ["Cancel", stop]]:
		var button := UIButton.new(b[0])
		button.custom_minimum_size = Vector2(116, 56)
		button.focus_mode = Control.FOCUS_NONE     # Enter is the action button's
		button.pressed.connect(b[1])
		row.add_child(button)
		_row.append(button)
	visible = false


func active() -> bool:
	return kind != ""


func start(p_kind: String) -> void:
	stop()
	kind = p_kind
	turn = 0.0
	_asked = []
	_fresh = true
	_facing = snappedf(land.rojan.rig.yaw, STEP)
	var p := land.rojan.player.global_position
	_ghost = HomesteadThings.make({"kind": kind, "at": Vector2(p.x, p.z), "turn": 0.0, "done": int(HomesteadRules.BUILDS[kind].work), "seed": 1}, func(_x: float, _z: float) -> float: return p.y)
	for n in _ghost.find_children("*", "", true, false):
		if n is CollisionObject3D or n is Light3D:
			n.queue_free()
		elif n is GeometryInstance3D:
			(n as GeometryInstance3D).material_override = _mat
			(n as GeometryInstance3D).cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	land.add_child(_ghost)
	_row[2].text = "Free" if free else "Join"
	_row[3].text = "Cancel"
	visible = true
	_put.enabled = true
	_follow()


## Thing `id` in the hand, to be set down elsewhere.
func move(id: int) -> void:
	var i := land.index_of(id)
	if i < 0:
		return
	start(land.things[i].kind)
	moving = id
	if land.nodes[i]:
		land.nodes[i].visible = false


func _free() -> void:
	free = not free
	_row[2].text = "Free" if free else "Join"


func stop() -> void:
	if not active():
		return
	kind = ""
	var i := land.index_of(moving) if moving >= 0 else -1
	if i >= 0 and land.nodes[i]:
		land.nodes[i].visible = true
	moving = -1
	visible = false
	_put.enabled = false
	_ghost.queue_free()
	_ghost = null
	over.emit()


## Sets it down if it fits.
func put() -> void:
	if not active() or land.busy():
		return
	if why != "":
		land.rojan.hud.toast(why, 2.0)
		return
	var k := kind
	var a := at
	var t := _yaw
	var was := moving
	stop()
	if was >= 0:
		land.act("move", [was, a.x, a.y, t])
	elif land.act("place", [k, a.x, a.y, t, land.fresh_id()]) and k in HomesteadRules.LAID:
		start(k)               # and the next piece
		_row[3].text = "Done"


var _yaw := 0.0
var _facing := 0.0              ## the way it looks, by whole steps
var _asked := []                ## what _found answers
var _found := {}
var _fresh := true

## The ground the camera looks at, between `least` and `most` m from the player.
func _aim(least: float, most: float) -> Vector2:
	var p := land.rojan.player
	var me := Vector2(p.global_position.x, p.global_position.z)
	var rig := land.rojan.rig
	var ahead := Vector2(-sin(rig.yaw), -cos(rig.yaw))
	var eye := rig.camera.global_position
	var slope := tan(deg_to_rad(rig.pitch))
	var back := maxf(0.0, (me - Vector2(eye.x, eye.z)).dot(ahead))
	var d := least
	while d < most:
		var q := me + ahead * d
		if eye.y + slope * (back + d) <= land.height(q.x, q.y):
			break
		d += 0.25
	return me + ahead * minf(d, most)


func _follow() -> void:
	var size: Vector2 = HomesteadRules.BUILDS[kind].size
	var front := size.y * 0.5 + (4.6 if kind == "yard_house" else 0.0)
	var least := maxf(front, size.x * 0.35) + 1.6
	at = _aim(least, minf(least + FAR, HOST_REACH)).snappedf(GRID)
	var held := land.rojan.rig.yaw
	if absf(wrapf(held - _facing, -PI, PI)) > STEP * 0.7:
		_facing = snappedf(held, STEP)
	_yaw = wrapf(_facing + turn, -PI, PI)
	var others := land.things
	if moving >= 0:
		others = land.things.filter(func(o: Dictionary) -> bool: return int(o.seed) != moving)
	joined = false
	if not free:
		var to := HomesteadRules.snap(kind, at, _yaw, others)
		at = to.at
		_yaw = to.turn
		joined = to.joined
	var asked := [kind, at, _yaw, others.size()]
	if asked != _asked:
		_asked = asked
		_found = HomesteadRules.settle(kind, at, _yaw, others, land.height, land.road)
	at = _found.at
	_yaw = _found.turn
	why = _found.why
	var y := land.height(at.x, at.y)
	for c in HomesteadRules.corners(kind, at, _yaw):
		y = maxf(y, land.height(c.x, c.y))
	var to_stand := Transform3D(Basis(Vector3.UP, _yaw), Vector3(at.x, y + 0.03, at.y))
	_ghost.transform = to_stand if _fresh else _ghost.transform.interpolate_with(to_stand, 0.35)
	_fresh = false
	_mat.albedo_color = FITS if why == "" else NOT
	_put.global_position = land.rojan.player.global_position
	_word.text = why if why != "" else str(HomesteadRules.BUILDS[kind].name)
	var sr := Screen.safe_rect()
	_bar.position = Vector2(sr.get_center().x - _bar.size.x * 0.5, sr.position.y + (sr.size.y * 0.16 if Screen.is_portrait() else 168.0))


func _physics_process(_delta: float) -> void:
	if not active():
		return
	if not land.here() or land.rojan.is_down() or land.rojan.player.saddle.on or land.rojan.player.vehicle:
		stop()
		return
	_follow()


func _input(event: InputEvent) -> void:
	if not active() or land.rojan.pause_menu:
		return
	if event.is_action_pressed(InputActions.RELOAD):
		turn += STEP
		get_viewport().set_input_as_handled()
	elif event.is_action_pressed(InputActions.SWAP_GUN):
		turn -= STEP
		get_viewport().set_input_as_handled()
	elif event.is_action_pressed(InputActions.VIEW):
		_free()
		get_viewport().set_input_as_handled()
	elif event.is_action_pressed(InputActions.PAUSE):
		stop()
		get_viewport().set_input_as_handled()

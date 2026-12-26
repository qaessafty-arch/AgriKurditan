class_name HomesteadPlanner
extends CanvasLayer
## Where a new thing goes (F71): its shape stands ahead of the player, its
## door towards them, and turns with them; pale where it fits, red where it
## does not, with the reason. The action button sets it down; R or the
## buttons on the screen turn it or put it away.

const STEP := PI / 12.0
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
	for b: Array in [["Turn", func() -> void: turn += STEP], ["Cancel", stop]]:
		var button := UIButton.new(b[0])
		button.custom_minimum_size = Vector2(116, 56)
		button.focus_mode = Control.FOCUS_NONE     # Enter is the action button's
		button.pressed.connect(b[1])
		row.add_child(button)
	visible = false


func active() -> bool:
	return kind != ""


func start(p_kind: String) -> void:
	stop()
	kind = p_kind
	turn = 0.0
	var p := land.rojan.player.global_position
	_ghost = HomesteadThings.make({"kind": kind, "at": Vector2(p.x, p.z), "turn": 0.0, "done": int(HomesteadRules.BUILDS[kind].work), "seed": 1}, func(_x: float, _z: float) -> float: return p.y)
	for n in _ghost.find_children("*", "", true, false):
		if n is CollisionObject3D or n is Light3D:
			n.queue_free()
		elif n is GeometryInstance3D:
			(n as GeometryInstance3D).material_override = _mat
			(n as GeometryInstance3D).cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	land.add_child(_ghost)
	visible = true
	_put.enabled = true
	_follow()


func stop() -> void:
	if not active():
		return
	kind = ""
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
	stop()
	var no := land.place(k, a, t)
	land.rojan.hud.toast(no if no != "" else "Marked out. Now build it, one turn at a time", 3.0)


var _yaw := 0.0

func _follow() -> void:
	var p := land.rojan.player
	var f := Vector2(p.facing.x, p.facing.z).normalized()
	var size: Vector2 = HomesteadRules.BUILDS[kind].size
	var front := size.y * 0.5 + (4.6 if kind == "yard_house" else 0.0)
	at = Vector2(p.global_position.x, p.global_position.z) + f * (maxf(front, size.x * 0.35) + 2.6)
	_yaw = wrapf(snappedf(atan2(-f.x, -f.y), STEP * 0.5) + turn, -PI, PI)
	why = HomesteadRules.refusal(kind, at, _yaw, land.things, land.height)
	var y := land.height(at.x, at.y)
	for c in HomesteadRules.corners(kind, at, _yaw):
		y = maxf(y, land.height(c.x, c.y))
	_ghost.transform = Transform3D(Basis(Vector3.UP, _yaw), Vector3(at.x, y + 0.03, at.y))
	_mat.albedo_color = FITS if why == "" else NOT
	_put.global_position = p.global_position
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
	elif event.is_action_pressed(InputActions.PAUSE):
		stop()
		get_viewport().set_input_as_handled()

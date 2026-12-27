class_name RojanOwnerPanel
extends Control
## The owner's panel: big picture buttons instead of typed codes. A button
## that needs a choice opens it beside the others: a list, or the map to tap.
## What each does is RojanOwner's business.

signal closed

## id -> [name, icon]
const BUTTONS := {
	"summon": ["Summon", "spark"], "call": ["Call", "talk"], "bring": ["Bring", "swap"],
	"go": ["Go to", "map"], "remove": ["Remove", "strike"], "collect": ["Collect all", "open"],
	"give": ["Give me", "potion"], "take": ["Take away", "open"], "kill": ["Kill", "strike"], "reveal": ["Show all places", "map"],
	"heal": ["Heal", "potion"], "ammo": ["Full ammo", "reload"], "god": ["No damage", "guard"],
	"weather": ["Weather", "blink"], "time": ["Time", "lamp"],
}
const LISTED := 12

var owner_tools: RojanOwner
var said: Label
var choices: VBoxContainer
var map: RojanMap
var _grid: GridContainer
var _cols: BoxContainer
var _buttons := {}


func setup(rj: Rojan) -> RojanOwnerPanel:
	owner_tools = RojanOwner.new(rj)
	return self


func _ready() -> void:
	var panel := PanelContainer.new()
	panel.add_theme_stylebox_override("panel", UITheme.panel_box(UITheme.SURFACE))
	panel.set_anchors_preset(Control.PRESET_FULL_RECT)
	add_child(panel)
	var all := VBoxContainer.new()
	all.add_theme_constant_override("separation", 12)
	panel.add_child(all)
	var head := PanelHeader.new("Owner", func() -> void: closed.emit())
	head.note().text = "Alone only. Every use is logged on this device"
	all.add_child(head)
	said = UITheme.label("Tap a button", UITheme.FONT_SMALL, UITheme.INFO)
	all.add_child(said)
	_cols = BoxContainer.new()
	_cols.size_flags_vertical = Control.SIZE_EXPAND_FILL
	_cols.add_theme_constant_override("separation", 16)
	all.add_child(_cols)
	var scroll := _scroll(1.4)
	_grid = GridContainer.new()
	_grid.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_grid.add_theme_constant_override("h_separation", 10)
	_grid.add_theme_constant_override("v_separation", 10)
	scroll.add_child(_grid)
	for id: String in BUTTONS:
		var b := Button.new()
		b.name = id
		b.text = BUTTONS[id][0]
		b.icon = Icons.tex(BUTTONS[id][1], 40)
		b.icon_alignment = HORIZONTAL_ALIGNMENT_CENTER
		b.vertical_icon_alignment = VERTICAL_ALIGNMENT_TOP
		b.custom_minimum_size = Vector2(120, 104)
		b.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		b.pressed.connect(_press.bind(id))
		_grid.add_child(b)
		_buttons[id] = b
	choices = VBoxContainer.new()
	choices.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	choices.add_theme_constant_override("separation", 8)
	_scroll(1.0).add_child(choices)
	resized.connect(_turn)
	_turn()
	_mark()
	head.back.grab_focus.call_deferred()


func _scroll(share: float) -> ScrollContainer:
	var s := ScrollContainer.new()
	s.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	s.follow_focus = true
	s.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	s.size_flags_vertical = Control.SIZE_EXPAND_FILL
	s.size_flags_stretch_ratio = share
	_cols.add_child(s)
	return s


func _turn() -> void:
	_cols.vertical = size.y > size.x
	_grid.columns = 3 if _cols.vertical or size.x < 1000.0 else 4


func _mark() -> void:
	(_buttons.god as Button).text = "No damage: on" if Cheats.get_toggle("god") else "No damage"


func _press(id: String) -> void:
	for c in choices.get_children():
		c.queue_free()
	map = null
	match id:
		"summon": _offer(id, RojanOwner.SUMMON)
		"call": _offer(id, RojanOwner.CALL)
		"give", "take": _offer(id, RojanOwnerGifts.offers(owner_tools.rojan, id))
		"kill": _offer(id, RojanOwner.KILL)
		"weather": _offer(id, RojanOwner.WEATHER)
		"time":
			var hours := {}
			for h: String in RojanOwner.HOURS:
				hours[h] = h
			_offer(id, hours)
		"bring", "remove":
			var there := {}
			var me := owner_tools.rojan.player.global_position
			for n in owner_tools.near():
				if there.size() < LISTED and not (id == "remove" and n is RojanFollower):
					there[n] = "%s, %d m" % [RojanOwner.word(n), roundi(n.global_position.distance_to(me))]
			_offer(id, there)
			if there.is_empty():
				said.text = "Nobody within %d m" % RojanOwner.FAR
		"go": _open_map()
		_: _do(id, null)


func _offer(id: String, of: Dictionary) -> void:
	said.text = "%s: choose one" % BUTTONS[id][0]
	for k: Variant in of:
		var b := UIButton.new(str(of[k]), UIButton.Variant.SECONDARY)
		b.custom_minimum_size.y = 52
		b.pressed.connect(func() -> void: _do(id, k))
		choices.add_child(b)


func _open_map() -> void:
	said.text = "Go to: tap the map"
	var rj := owner_tools.rojan
	map = RojanMap.new()
	map.atlas = rj.atlas
	map.layers = ["places"]
	map.me = Vector2(rj.player.global_position.x, rj.player.global_position.z)
	map.custom_minimum_size.y = maxf(320.0, size.y * 0.55)
	map.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	map.marked.connect(func(at: Vector2) -> void:
		if at != Vector2.INF:
			_do("go", at))
	map.picked.connect(func(mark_id: String) -> void: _do("go", rj.atlas.marks.all[mark_id].at))
	choices.add_child(map)


func _do(id: String, with: Variant) -> void:
	if typeof(with) == TYPE_OBJECT and not is_instance_valid(with):
		said.text = "Gone already"
		return
	var done := owner_tools.use(id, with)
	said.text = done if done != "" else "That could not be done here"
	_mark()
	if id in ["bring", "remove"] and done != "":
		_press(id)
		said.text = done

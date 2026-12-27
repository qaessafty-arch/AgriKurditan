class_name SquadList
extends PanelContainer
## The people who walk with the player (RojanSquad), under the objective card:
## name, what each does now and how they hold up. A tap on it, or the order
## key, tells them to come along or to hold.

const WIDE := 210.0

var squad: RojanSquad
var _rows: VBoxContainer
var _head: Label
var _lines := {}              ## id -> [Label, ProgressBar]
var _t := 0.0


func setup(p_squad: RojanSquad) -> SquadList:
	squad = p_squad
	name = "SquadList"
	return self


func _ready() -> void:
	mouse_filter = Control.MOUSE_FILTER_IGNORE     # touches: _input, like the minimap
	add_theme_stylebox_override("panel", HudStyle.card())
	_rows = VBoxContainer.new()
	_rows.add_theme_constant_override("separation", 2)
	_rows.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(_rows)
	_head = UITheme.label("", UITheme.FONT_SMALL - 2, HudStyle.MUTED)
	_rows.add_child(_head)
	squad.changed.connect(_fill)
	_fill()


func _fill() -> void:
	for id: String in _lines:
		(_lines[id][0] as Control).get_parent().queue_free()
	_lines.clear()
	for id: String in squad.people:
		var row := HBoxContainer.new()
		row.add_theme_constant_override("separation", 6)
		row.mouse_filter = Control.MOUSE_FILTER_IGNORE
		var who := UITheme.label("", UITheme.FONT_SMALL - 2)
		who.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		who.clip_text = true
		row.add_child(who)
		var bar := ProgressBar.new()
		bar.show_percentage = false
		bar.max_value = 1.0
		bar.custom_minimum_size = Vector2(44, 8)
		bar.size_flags_vertical = Control.SIZE_SHRINK_CENTER
		var full := StyleBoxFlat.new()
		full.bg_color = HudStyle.SOFT
		full.set_corner_radius_all(3)
		bar.add_theme_stylebox_override("fill", full)
		bar.mouse_filter = Control.MOUSE_FILTER_IGNORE
		row.add_child(bar)
		_rows.add_child(row)
		_lines[id] = [who, bar]
	_t = 0.0


func _process(delta: float) -> void:
	var hud := squad.rojan.hud
	visible = not squad.people.is_empty() and hud.objective_label.is_visible_in_tree() and not hud.dialogue.visible
	if not visible:
		return
	var o := hud.objective_label
	size = Vector2(WIDE, 0.0)
	position = o.position + Vector2(0.0, (o.size.y * o.scale.y + 8.0) if o.text != "" else 0.0)
	position.y = maxf(position.y, CompassStrip.under())
	var gun := hud.weapon_card.get_rect()
	if gun.intersects(get_rect()):     # upright, the gun's card stands there
		position.y = gun.end.y + 8.0
	_t -= delta
	if _t > 0.0:
		return
	_t = 0.25
	_head.text = "Your people hold" if squad.holding else "Your people"
	for id: String in _lines:
		var f: RojanFollower = squad.people.get(id)
		if f == null or not is_instance_valid(f):
			continue
		(_lines[id][0] as Label).text = "%s  %s" % [RecruitsRojan.PEOPLE[id].name, squad.word(id).to_lower()]
		(_lines[id][1] as ProgressBar).value = f.health_fraction()


func _input(event: InputEvent) -> void:
	var t := event as InputEventScreenTouch
	if t == null or not t.pressed or not is_visible_in_tree() or not squad.rojan.player.input_enabled:
		return
	if get_global_rect().has_point(get_canvas_transform().affine_inverse() * t.position):
		squad.order()
		get_viewport().set_input_as_handled()

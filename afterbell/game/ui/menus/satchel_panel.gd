class_name SatchelPanel
extends Control
## Pause > Satchel: potions and food to use, materials held, and recipes to
## craft from them. Rebuilds after every action.

signal closed

var player: Player
var _list: VBoxContainer
var _status: Label


func _ready() -> void:
	set_anchors_preset(Control.PRESET_FULL_RECT)
	var bg := PanelContainer.new()
	bg.set_anchors_preset(Control.PRESET_FULL_RECT)
	bg.add_theme_stylebox_override("panel", UITheme.panel_box(Color(0.08, 0.075, 0.11, 0.97), 20))
	add_child(bg)
	var col := VBoxContainer.new()
	col.add_theme_constant_override("separation", 10)
	bg.add_child(col)
	var head := HBoxContainer.new()
	col.add_child(head)
	var title := UITheme.label("Satchel", UITheme.FONT_TITLE, UITheme.MUSTARD)
	title.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	head.add_child(title)
	var back := UIButton.new("Back", UIButton.Variant.SECONDARY)
	back.pressed.connect(func() -> void: closed.emit())
	head.add_child(back)
	_status = UITheme.label(_buff_text(), UITheme.FONT_SMALL, UITheme.MUTED)
	col.add_child(_status)
	var scroll := ScrollContainer.new()
	scroll.size_flags_vertical = Control.SIZE_EXPAND_FILL
	scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	col.add_child(scroll)
	_list = VBoxContainer.new()
	_list.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_list.add_theme_constant_override("separation", 6)
	scroll.add_child(_list)
	rebuild()
	back.grab_focus.call_deferred()


func _buff_text() -> String:
	if player and player.stats.buff != "":
		return "%s: %d s left" % [Satchel.BUFFS[player.stats.buff].name, int(player.stats.buff_left)]
	return "No food buff active."


func rebuild() -> void:
	for c in _list.get_children():
		c.queue_free()
	var s := Campaign.satchel
	_section("Potions and food")
	var any := false
	for kind in ["potion", "food"]:
		for id in s.held(kind):
			any = true
			var b := UIButton.new("Use", UIButton.Variant.PRIMARY)
			b.pressed.connect(use_item.bind(id))
			_row(id, "×%d · %s" % [s.count(id), Satchel.item(id).desc], b)
	if not any:
		_note("Nothing to use. Craft below, or find ingredients in the world.")
	_section("Craft")
	for id: String in Satchel.RECIPES:
		var need: Dictionary = Satchel.RECIPES[id]
		var parts: Array[String] = []
		for m: String in need:
			parts.append("%d %s (%d)" % [int(need[m]), Satchel.item(m).name, s.count(m)])
		var b := UIButton.new("Craft", UIButton.Variant.SECONDARY)
		b.disabled = not s.can_craft(id)
		b.pressed.connect(craft.bind(id))
		_row(id, ", ".join(parts), b)
	_section("Materials")
	var mats := s.held("material")
	if mats.is_empty():
		_note("No materials yet.")
	for id in mats:
		_row(id, "×%d · %s" % [s.count(id), Satchel.item(id).desc], null)
	_status.text = _buff_text()


func use_item(id: String) -> void:
	var msg := Campaign.satchel.use(id, player.stats) if player else ""
	_status.text = msg if msg != "" else "No need for that now."
	Events.satchel_changed.emit()
	rebuild()
	if msg != "":
		_status.text = msg


func craft(id: String) -> void:
	if Campaign.satchel.craft(id):
		Sfx.play_ui(&"unlock", -8.0)
		Events.satchel_changed.emit()
	rebuild()
	_status.text = "Crafted %s" % Satchel.item(id).name


func _section(t: String) -> void:
	_list.add_child(UITheme.label(t, UITheme.FONT_BODY, UITheme.MUSTARD))


func _note(t: String) -> void:
	var l := UITheme.label(t, UITheme.FONT_SMALL, UITheme.MUTED)
	l.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_list.add_child(l)


func _row(id: String, detail: String, button: Button) -> void:
	var row := HBoxContainer.new()
	row.add_theme_constant_override("separation", 8)
	_list.add_child(row)
	var v := VBoxContainer.new()
	v.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	row.add_child(v)
	v.add_child(UITheme.label(String(Satchel.item(id).name), UITheme.FONT_BODY))
	var d := UITheme.label(detail, UITheme.FONT_SMALL, UITheme.MUTED)
	d.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	v.add_child(d)
	if button:
		button.custom_minimum_size.x = 120
		row.add_child(button)

class_name WornSlot
extends PanelContainer
## What the player wears, on the backpack's page: the three things the
## missions give, and the pack itself. One not earned yet says so.

var rojan: Rojan
var worn: Array = []           ## [mission, name, what it does]; an empty mission is the pack
var _sign: TextureRect
var _name: Label


func setup(rj: Rojan, w: Array) -> WornSlot:
	rojan = rj
	worn = w
	custom_minimum_size = Vector2(116, 84)
	size_flags_vertical = Control.SIZE_EXPAND_FILL
	var v := VBoxContainer.new()
	v.alignment = BoxContainer.ALIGNMENT_CENTER
	v.add_theme_constant_override("separation", 2)
	add_child(v)
	_sign = TextureRect.new()
	_sign.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	_sign.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	_sign.custom_minimum_size = Vector2(0, 38)
	v.add_child(_sign)
	_name = UITheme.label("", 16, UITheme.TEXT)
	_name.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_name.custom_minimum_size = Vector2(108, 0)
	_name.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	v.add_child(_name)
	return self


func refresh() -> void:
	var on := true
	if worn[0] == "":
		var l := rojan.pack.pack.level
		_sign.texture = load(BackpackPanel.PICTURE % ("pack_%d" % l))
		_name.text = PackItems.PACKS[l][0]
	else:
		on = has(rojan, worn[0])
		_sign.texture = Icons.tex({QuestsRojan.ROAD: "guard", QuestsRojan.MEDICINE: "firstaid"}.get(worn[0], "shoot"), 64)
		_name.text = worn[1]
	_sign.modulate = Color(1, 1, 1, 1.0 if on else 0.3)
	_name.add_theme_color_override("font_color", UITheme.TEXT if on else Color(UITheme.MUTED, 0.6))
	var sb := UITheme.panel_box(UITheme.PANEL_LIGHT if on else UITheme.FIELD, UITheme.RADIUS_SMALL, UITheme.ACCENT if worn[0] == "" else UITheme.EDGE)
	sb.set_content_margin_all(5)
	add_theme_stylebox_override("panel", sb)


static func has(rj: Rojan, mission: String) -> bool:
	return rj.mission != null and rj.mission.quests.is_done(mission)

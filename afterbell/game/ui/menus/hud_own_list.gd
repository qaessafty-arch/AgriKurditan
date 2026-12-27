class_name HudOwnList
extends VBoxContainer
## The player's own HUD preset in Settings: every part of the HUD with
## Always, When it matters or Off. The first change chooses "Custom" too, so
## what is set here is what is seen.


func _ready() -> void:
	add_theme_constant_override("separation", 8)
	var how := UITheme.label("Your own preset (Custom):", UITheme.FONT_SMALL, UITheme.HEADING)
	add_child(how)
	for part: String in HudModes.PARTS:
		var row := HBoxContainer.new()
		row.custom_minimum_size = Vector2(0, 60)
		row.add_theme_constant_override("separation", 16)
		var l := UITheme.label(HudModes.PARTS[part])
		l.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		l.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		row.add_child(l)
		var o := OptionButton.new()
		o.name = "Part_" + part
		o.custom_minimum_size = Vector2(260, 56)
		var keys := HudModes.CHOICES.keys()
		for k: String in keys:
			o.add_item(HudModes.CHOICE_NAMES[k])
		o.selected = keys.find(HudModes.choice(Settings.get_value("ui/hud_custom"), part))
		o.item_selected.connect(func(i: int) -> void: choose(part, keys[i]))
		row.add_child(o)
		add_child(row)


static func choose(part: String, what: String) -> void:
	var own := (Settings.get_value("ui/hud_custom") as Dictionary).duplicate()
	own[part] = what
	Settings.set_value("ui/hud_custom", own)
	Settings.set_value("ui/hud_mode", HudModes.CUSTOM)

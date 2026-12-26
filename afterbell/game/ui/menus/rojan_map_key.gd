class_name RojanMapKey
extends PanelContainer
## What the signs on Rojan's map mean, and what of it is shown: a small
## panel laid over the map. The switches are settings, kept for next time.

signal changed

const SWITCHES := [["ui/map_lines", "Height lines"], ["ui/map_grid", "Grid"], ["ui/map_names", "Place names"], ["ui/map_things", "Rides and land"]]
const SIGNS := [["mission", "Mission"], ["mark", "Your mark"], ["friend", "Friend"], ["ride", "Ride or land"], ["post", "Reported post"],
	["ours", "Peshmerga"], ["theirs", "Varn Militia"], ["between", "Contested"], ["wood", "Woodland"], ["field", "Field"],
	["well", "Well"], ["camp", "Shepherds' camp"], ["stones", "Tall stones"]]


func _ready() -> void:
	add_theme_stylebox_override("panel", UITheme.panel_box(UITheme.SURFACE))
	var col := VBoxContainer.new()
	col.add_theme_constant_override("separation", 6)
	add_child(col)
	for s: Array in SWITCHES:
		var b := CheckButton.new()
		b.text = s[1]
		b.custom_minimum_size = Vector2(230, 48)
		b.button_pressed = Settings.get_value(s[0])
		b.toggled.connect(func(on: bool) -> void:
			Settings.set_value(s[0], on)
			changed.emit())
		col.add_child(b)
	col.add_child(HSeparator.new())
	var grid := GridContainer.new()
	grid.columns = 2
	grid.add_theme_constant_override("h_separation", 16)
	col.add_child(grid)
	for s: Array in SIGNS:
		var row := HBoxContainer.new()
		row.add_theme_constant_override("separation", 8)
		var sign_box := Control.new()
		sign_box.custom_minimum_size = Vector2(24, 24)
		sign_box.draw.connect(_sign.bind(sign_box, str(s[0])))
		row.add_child(sign_box)
		row.add_child(UITheme.label(s[1], UITheme.FONT_SMALL))
		grid.add_child(row)


static func _sign(on: Control, kind: String) -> void:
	var c := Vector2(12, 12)
	match kind:
		"mission": RojanMap.diamond(on, c, 7.0)
		"mark": RojanMap.flag(on, c, 8.0)
		"friend": on.draw_circle(c, 6.0, UITheme.INFO)
		"ride": on.draw_rect(Rect2(c - Vector2(5, 5), Vector2(10, 10)), UITheme.TEXT)
		"post": on.draw_circle(c, 5.0, UITheme.RED)
		"ours", "theirs", "between":
			var col: Color = RojanMinimap.SIDE_COLOURS[{"ours": "peshmerga", "theirs": "militia", "between": "contested"}[kind]]
			on.draw_circle(c, 9.0, Color(col, 0.6))
			on.draw_arc(c, 9.0, 0, TAU, 24, col.lightened(0.35), 2.0, true)
		"well", "camp", "stones": RojanMapRelief.sign_of(on, kind, c, 8.0)
		"wood": on.draw_rect(Rect2(c - Vector2(9, 9), Vector2(18, 18)), Color(0.15, 0.25, 0.14))
		"field": on.draw_rect(Rect2(c - Vector2(9, 6), Vector2(18, 12)), Color(0.62, 0.55, 0.27))

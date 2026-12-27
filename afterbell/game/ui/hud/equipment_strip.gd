class_name EquipmentStrip
extends Control
## What is carried besides the gun, with the key or button that uses it:
## grenades (Rojan) and healing drinks (the satchel). For keyboard and
## gamepad, over the gun's card; on a touch screen the buttons themselves
## carry these counts. Values only from what the game tells.

const TILE := Vector2(74, 40)
const GAP := 6.0

var grenades := -1
var drink_sign := "potion"    ## "firstaid" with a backpack (Rojan)
var drinks := 0
var pad := false


func _init() -> void:
	name = "Equipment"
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	size = Vector2(TILE.x * 2.0 + GAP, TILE.y)


func set_counts(p_grenades: int, p_drinks: int) -> void:
	if p_grenades != grenades or p_drinks != drinks:
		grenades = p_grenades
		drinks = p_drinks
		queue_redraw()


func set_pad(on: bool) -> void:
	if on != pad:
		pad = on
		queue_redraw()


## [icon, how many, action] for each thing there is to show.
func tiles() -> Array:
	var out: Array = []
	if drinks > 0:
		out.append([drink_sign, drinks, InputActions.ITEM])
	if grenades >= 0:
		out.append(["grenade", grenades, InputActions.POWER2])
	return out


func _draw() -> void:
	var font := get_theme_default_font()
	var all := tiles()
	for i in all.size():
		var at := Vector2(size.x - (all.size() - i) * (TILE.x + GAP) + GAP, 0.0)     # against the right edge
		var some := int(all[i][1]) > 0
		draw_style_box(HudStyle.plate(), Rect2(at, TILE))
		draw_string(UITheme.STRONG, at + Vector2(6, 15), KeyBinds.word(all[i][2], "pad" if pad else "key"), HORIZONTAL_ALIGNMENT_LEFT, 40, 12, HudStyle.MUTED)
		var tex := Icons.tex(all[i][0], 22)
		if tex:
			draw_texture_rect(tex, Rect2(at + Vector2(22, 10), Vector2(22, 22)), false, HudStyle.SOFT if some else Color(HudStyle.MUTED, 0.6))
		draw_string(font, at + Vector2(48, 28), str(all[i][1]), HORIZONTAL_ALIGNMENT_LEFT, -1, 19, HudStyle.SOFT if some else HudStyle.RED)

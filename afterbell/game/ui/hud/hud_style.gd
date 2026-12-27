class_name HudStyle
## The colours of what lies over the game (owner's HUD brief, 2026-12-27):
## charcoal, soft white, muted olive, and gold held back for the one thing
## that matters now: the goal and what is switched on. Red is danger and
## amber a warning. The menus take their colours from here (UITheme).

const CHARCOAL := Color("141613")
const SOFT := Color("ece9df")
const MUTED := Color("b3b3a6")
const OLIVE := Color("98a26c")
## Olive dark enough for soft white signs on it: the one filled button.
const OLIVE_DEEP := Color("4a5333")
const GOLD := Color("cda75e")
## Friends and their marks: olive lifted towards white, on a round sign.
const FRIEND := Color("c3cc9d")
const WARN := Color("dd9f42")
const RED := Color("d5523f")
const EDGE := Color(0.925, 0.914, 0.875, 0.20)
const RADIUS := 4
## How dark a plate is: enough to read soft white over snow (F105).
const PLATE := 0.68


## The dark plate behind words and values.
static func plate(alpha := PLATE) -> StyleBoxFlat:
	var strong: bool = Settings.get_value("ui/high_contrast")
	var sb := StyleBoxFlat.new()
	sb.bg_color = Color(CHARCOAL, 0.94 if strong else alpha)
	sb.border_color = Color(SOFT, 0.6) if strong else EDGE
	sb.set_border_width_all(2 if strong else 1)
	sb.set_corner_radius_all(RADIUS)
	return sb


## A plate with room for words.
static func card(alpha := PLATE) -> StyleBoxFlat:
	var sb := plate(alpha)
	sb.content_margin_left = 12
	sb.content_margin_right = 12
	sb.content_margin_top = 4
	sb.content_margin_bottom = 5
	return sb

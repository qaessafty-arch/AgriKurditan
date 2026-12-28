class_name WeaponCard
extends Control
## The gun in hand (Rojan): its name, how it fires, its own side view and the
## rounds left of the magazine. While it reloads, a line fills along
## the foot. Values only from the player's firearm; it decides nothing.
## Redrawn only when something it shows has changed.

const SIZE := Vector2(256, 76)
const DIR := "res://assets/ui/guns/%s.png"
## A quarter of the magazine or less counts as low.
const LOW := 0.25

var gun_name := ""
var ammo := 0
var magazine := 0
var reserve := -1           ## rounds left in the backpack; -1 = no end of them
var reload_left := 0.0      ## 1..0 through a reload, 0 = not
var grenades := -1          ## -1 = this mode has none
var picture: Texture2D
var action := ""             ## how it fires (Firearm.action_word)
var _font: Font


func _init() -> void:
	name = "WeaponCard"
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	size = SIZE


func _ready() -> void:
	_font = get_theme_default_font()


func set_gun(id: String) -> void:
	gun_name = str((Firearm.KINDS[id] as Dictionary).name)
	action = Firearm.action_word(id)
	picture = load(DIR % id) as Texture2D if ResourceLoader.exists(DIR % id) else null
	queue_redraw()


func set_rounds(left: int, of: int, reloading: float) -> void:
	if left == ammo and of == magazine and is_equal_approx(reloading, reload_left):
		return
	ammo = left
	magazine = of
	reload_left = reloading
	queue_redraw()


func set_reserve(left: int) -> void:
	if left != reserve:
		reserve = left
		queue_redraw()


func set_grenades(left: int) -> void:
	if left != grenades:
		grenades = left
		queue_redraw()


func is_low() -> bool:
	return magazine > 0 and ammo <= magazine * LOW


## Where the card sits. Touch, sideways: the foot of the screen between the
## thumbs, when nothing is there; otherwise under the objective. Without
## touch: the bottom right corner.
static func spot(portrait: bool, sr: Rect2, touch: bool, taken: Array[Rect2], wide := SIZE) -> Vector2:
	if not touch:
		return sr.end - wide - Vector2(18, 18)
	if not portrait:
		# right of the middle: the player's own feet are left of it (F107)
		for x: float in [sr.get_center().x + 60.0, sr.get_center().x - wide.x * 0.5]:
			var at := Rect2(Vector2(x, sr.end.y - wide.y - 10.0), wide)
			if not taken.any(func(r: Rect2) -> bool: return r.grow(6.0).intersects(at)):
				return at.position
	return sr.position + Vector2(18, 252 if portrait else 166)     # upright: under the compass


func _draw() -> void:
	if _font == null or gun_name == "":
		return
	draw_style_box(HudStyle.plate(), Rect2(Vector2.ZERO, SIZE))
	draw_string(_font, Vector2(12, 21), Lang.words(gun_name), HORIZONTAL_ALIGNMENT_LEFT, 142, 15, HudStyle.MUTED)
	draw_string(_font, Vector2(SIZE.x - 112, 21), Lang.words(action), HORIZONTAL_ALIGNMENT_RIGHT, 100, 13, HudStyle.OLIVE)
	_rounds()
	if picture:
		draw_texture_rect(picture, Rect2(10, 23, 126, 42), false, Color(HudStyle.SOFT, 0.92))
	var ink := HudStyle.SOFT
	if ammo <= 0:
		ink = HudStyle.RED
	elif is_low():
		ink = HudStyle.WARN
	var of := Lang.figures(" / %d" % (magazine if reserve < 0 else reserve))
	var w := _font.get_string_size(of, HORIZONTAL_ALIGNMENT_LEFT, -1, 18).x
	draw_string(_font, Vector2(SIZE.x - 12 - w, 57), of, HORIZONTAL_ALIGNMENT_LEFT, -1, 18, HudStyle.RED if reserve == 0 else HudStyle.MUTED)
	if reload_left > 0.0:
		ink = HudStyle.MUTED
	draw_string(UITheme.DISPLAY, Vector2(136, 57), Lang.figures(str(ammo)), HORIZONTAL_ALIGNMENT_RIGHT, SIZE.x - 148 - w, 34, ink)
	if reload_left > 0.0:
		draw_rect(Rect2(0, SIZE.y - 3, SIZE.x * (1.0 - reload_left), 3), HudStyle.GOLD)


## The magazine along the foot: a stroke a round, spent ones dim.
func _rounds() -> void:
	if magazine <= 0 or reload_left > 0.0:
		return
	var n := mini(magazine, 40)
	var step := (SIZE.x - 24.0) / n
	for i in n:
		var full := i < ceili(float(ammo) * n / magazine)
		draw_rect(Rect2(12.0 + i * step, SIZE.y - 9.0, maxf(1.5, step - 2.0), 4.0), Color(HudStyle.WARN if is_low() else HudStyle.SOFT, 0.95) if full else Color(HudStyle.SOFT, 0.16))

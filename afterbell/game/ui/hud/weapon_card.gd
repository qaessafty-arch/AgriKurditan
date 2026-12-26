class_name WeaponCard
extends Control
## The gun in hand (Rojan): its name, its own side view, rounds left of the
## magazine and the grenades carried. While it reloads, a line fills along
## the foot. Values only from the player's firearm; it decides nothing.
## Redrawn only when something it shows has changed.

const SIZE := Vector2(256, 76)
const DIR := "res://assets/ui/guns/%s.png"
## A quarter of the magazine or less counts as low.
const LOW := 0.25

var gun_name := ""
var ammo := 0
var magazine := 0
var reload_left := 0.0      ## 1..0 through a reload, 0 = not
var grenades := -1          ## -1 = this mode has none
var picture: Texture2D
var _font: Font


func _init() -> void:
	name = "WeaponCard"
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	size = SIZE


func _ready() -> void:
	_font = get_theme_default_font()


func set_gun(id: String) -> void:
	gun_name = str((Firearm.KINDS[id] as Dictionary).name)
	picture = load(DIR % id) as Texture2D if ResourceLoader.exists(DIR % id) else null
	queue_redraw()


func set_rounds(left: int, of: int, reloading: float) -> void:
	if left == ammo and of == magazine and is_equal_approx(reloading, reload_left):
		return
	ammo = left
	magazine = of
	reload_left = reloading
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
		var at := Rect2(Vector2(sr.get_center().x - wide.x * 0.5, sr.end.y - wide.y - 10.0), wide)
		var free := true
		for r: Rect2 in taken:
			free = free and not r.grow(6.0).intersects(at)
		if free:
			return at.position
	return sr.position + Vector2(18, 188 if portrait else 166)


func _draw() -> void:
	if _font == null or gun_name == "":
		return
	draw_style_box(UITheme.plate(), Rect2(Vector2.ZERO, SIZE))
	draw_string(_font, Vector2(12, 21), Lang.words(gun_name), HORIZONTAL_ALIGNMENT_LEFT, 180, 16, UITheme.MUTED)
	draw_rect(Rect2(0, 8, 3, SIZE.y - 16), UITheme.ACCENT)
	_rounds()
	if picture:
		draw_texture_rect(picture, Rect2(10, 23, 126, 42), false, Color(UITheme.TEXT, 0.92))
	var ink := UITheme.TEXT
	if ammo <= 0:
		ink = UITheme.RED
	elif is_low():
		ink = UITheme.WARN
	var of := " / %d" % magazine
	var w := _font.get_string_size(of, HORIZONTAL_ALIGNMENT_LEFT, -1, 18).x
	draw_string(_font, Vector2(SIZE.x - 12 - w, 57), of, HORIZONTAL_ALIGNMENT_LEFT, -1, 18, UITheme.MUTED)
	if reload_left > 0.0:
		ink = UITheme.MUTED
	draw_string(UITheme.STRONG, Vector2(136, 57), str(ammo), HORIZONTAL_ALIGNMENT_RIGHT, SIZE.x - 148 - w, 34, ink)
	if grenades >= 0:
		var tex := Icons.tex("grenade", 18)
		draw_texture_rect(tex, Rect2(SIZE.x - 46, 7, 18, 18), false, UITheme.TEXT if grenades > 0 else UITheme.MUTED)
		draw_string(_font, Vector2(SIZE.x - 24, 22), str(grenades), HORIZONTAL_ALIGNMENT_LEFT, -1, 17, UITheme.TEXT if grenades > 0 else UITheme.MUTED)
	if reload_left > 0.0:
		draw_rect(Rect2(0, SIZE.y - 3, SIZE.x * (1.0 - reload_left), 3), UITheme.ACCENT)


## The magazine along the foot: a stroke a round, spent ones dim.
func _rounds() -> void:
	if magazine <= 0 or reload_left > 0.0:
		return
	var n := mini(magazine, 40)
	var step := (SIZE.x - 24.0) / n
	for i in n:
		var full := i < ceili(float(ammo) * n / magazine)
		draw_rect(Rect2(12.0 + i * step, SIZE.y - 9.0, maxf(1.5, step - 2.0), 4.0), Color(UITheme.WARN if is_low() else UITheme.TEXT, 0.95) if full else Color(UITheme.TEXT, 0.16))

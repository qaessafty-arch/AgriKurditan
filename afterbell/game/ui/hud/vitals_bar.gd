class_name VitalsBar
extends Control
## The player card: the portrait, then health and stamina as rounded bars
## with a trailing "recent loss" segment, so damage and spending read at a
## glance on a phone. Flat colours only.
## Values are fractions 0..1 (as sent by Events.player_vitals_changed).

const MAX := 1.0

var health := MAX
var stamina := MAX
var _trail := [MAX, MAX]
## How much of a wound the vest and gear keep off (0 to 0.6), told by a shield.
var armor := 0.0
var _font: Font
const MEDAL_R := 28.0
## Whose face it is: a CharacterModel outfit and look (set before _ready).
var outfit := "peshmerga"
var look := "0"
var person := ""
## The rendered face (null until built; `portrait.rendered` once it shows).
var portrait: HeroPortrait


func _ready() -> void:
	_font = get_theme_default_font()
	portrait = HeroPortrait.new()
	portrait.outfit = outfit
	portrait.look = look
	portrait.person = person
	add_child(portrait)
	portrait.finished.connect(func(_ok: bool) -> void: queue_redraw())


## The portrait's centre, in the card's own coordinates.
func portrait_center() -> Vector2:
	return Vector2(MEDAL_R + 3.0, size.y * 0.5)


func set_armor(part: float) -> void:
	if not is_equal_approx(part, armor):
		armor = part
		queue_redraw()


func _init() -> void:
	mouse_filter = Control.MOUSE_FILTER_IGNORE


func set_values(h: float, s: float) -> void:
	h = clampf(h, 0.0, MAX)
	s = clampf(s, 0.0, MAX)
	for i in 2:
		var v: float = [h, s][i]
		if v > _trail[i]:
			_trail[i] = v
	health = h
	stamina = s
	set_process(true)
	queue_redraw()


func _process(delta: float) -> void:
	var vals := [health, stamina]
	var changed := false
	for i in 2:
		if _trail[i] > vals[i]:
			_trail[i] = maxf(vals[i], _trail[i] - 0.6 * delta)
			changed = true
	if changed or stamina < 0.18:
		queue_redraw()
	else:
		set_process(false)     # nothing moves: at rest till the next value


func _draw() -> void:
	# the portrait
	var mc := portrait_center()
	var shape := DiscBatch.new()
	shape.disc(mc + Vector2(0, 2), MEDAL_R + 1.0, Color(0, 0, 0, 0.18)).disc(mc, MEDAL_R, Color(HudStyle.CHARCOAL, 0.85)).flush(self)
	var face_r := MEDAL_R - 5.0
	if portrait and portrait.rendered:
		_draw_disc_texture(portrait.get_texture(), mc, face_r)
	else:
		var sil := Icons.tex("character", int(face_r * 1.6))
		if sil:
			var sz := face_r * 1.45
			draw_texture_rect(sil, Rect2(mc - Vector2(sz, sz) * 0.5, Vector2(sz, sz)), false, Color(HudStyle.SOFT, 0.7))
	shape.ring(mc, MEDAL_R - 2.0, 3.0, Color(1, 1, 1, 0.14))
	shape.flush(self)
	# bars on a soft plate to the right of the medallion
	var x0 := MEDAL_R * 2.0 + 12.0
	var w := size.x - x0 - 6.0
	draw_style_box(HudStyle.plate(0.6), Rect2(x0 - 6.0, 6.0, w + 12.0, size.y - 12.0))
	var rows := [[health, HudStyle.SOFT, 13.0], [stamina, HudStyle.OLIVE, 7.0]]
	var y := 18.0
	if armor > 0.0 and _font:
		w -= 58.0
		var at := Vector2(x0 + w + 10.0, size.y * 0.5 - 11.0)
		var tex := Icons.tex("guard", 22)
		if tex:
			draw_texture_rect(tex, Rect2(at, Vector2(20, 20)), false, HudStyle.OLIVE)
		draw_string(_font, at + Vector2(22, 16), Lang.figures("%d%%" % roundi(armor * 100.0)), HORIZONTAL_ALIGNMENT_LEFT, -1, 14, HudStyle.SOFT)
	for i in 2:
		var v: float = rows[i][0]
		var col: Color = rows[i][1]
		var h: float = rows[i][2]
		var c := col
		if i == 0 and v < 0.35:
			c = HudStyle.RED
		if i == 1 and v < 0.18:
			c = col.lerp(HudStyle.RED, 0.5 + 0.5 * sin(Time.get_ticks_msec() * 0.012))
		_bar(Rect2(x0, y, w, h), Color(0, 0, 0, 0.4))
		_bar(Rect2(x0, y, w * _trail[i] / MAX, h), Color(1, 1, 1, 0.4))
		_bar(Rect2(x0, y, w * v / MAX, h), c)
		if i == 0:      # quarters, so a loss can be counted
			for k in range(1, 4):
				draw_rect(Rect2(x0 + w * k * 0.25 - 1.0, y, 2.0, h), Color(HudStyle.CHARCOAL, 0.75))
		y += h + 5.0


func _bar(r: Rect2, c: Color) -> void:
	if r.size.x < 1.0:
		return
	var sb := StyleBoxFlat.new()
	sb.bg_color = c
	sb.set_corner_radius_all(2)
	sb.anti_aliasing = true
	draw_style_box(sb, r)


## Draws a texture clipped to a circle (the portrait's frame).
func _draw_disc_texture(tex: Texture2D, c: Vector2, r: float) -> void:
	var pts := PackedVector2Array()
	var uvs := PackedVector2Array()
	for i in 40:
		var a := TAU * i / 40.0
		var d := Vector2(cos(a), sin(a))
		pts.append(c + d * r)
		uvs.append(Vector2(0.5, 0.5) + d * 0.5)
	draw_colored_polygon(pts, Color.WHITE, uvs, tex)

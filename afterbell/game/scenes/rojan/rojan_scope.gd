class_name RojanScope
extends CanvasLayer
## The rifle scope's view (Rojan): the screen goes black outside a round
## eyepiece with a thin crosshair. The ticks under the centre are where a
## round falls at 200, 300 and 400 m (it is on the centre at ZERO); the
## distance to what the centre looks at stands beside them, and a line at
## the foot shows how much breath is left. Drawn only while the player's
## firearm is scoped. Flat lines, no glow.

var firearm: PlayerFirearm
var _view: Control


func _ready() -> void:
	layer = 5
	_view = Control.new()
	_view.name = "Eyepiece"
	_view.set_anchors_preset(Control.PRESET_FULL_RECT)
	_view.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_view.draw.connect(_draw_view)
	add_child(_view)


func _process(_delta: float) -> void:
	var on := firearm != null and is_instance_valid(firearm) and firearm.scoped
	if _view.visible != on:
		_view.visible = on
	if on:
		_view.queue_redraw()


func _draw_view() -> void:
	var sz := _view.size
	var c := sz * 0.5
	var r := minf(sz.x, sz.y) * 0.46
	var black := Color(0.02, 0.02, 0.02)
	# the mask: four bands round the square that holds the circle, then the
	# corners of that square filled by a ring of thick arcs
	_view.draw_rect(Rect2(0, 0, c.x - r, sz.y), black)
	_view.draw_rect(Rect2(c.x + r, 0, sz.x - c.x - r, sz.y), black)
	_view.draw_rect(Rect2(c.x - r, 0, r * 2.0, c.y - r), black)
	_view.draw_rect(Rect2(c.x - r, c.y + r, r * 2.0, sz.y - c.y - r), black)
	var ring := r * 0.45
	_view.draw_arc(c, r + ring * 0.5, 0.0, TAU, 96, black, ring, true)
	# crosshair: thin lines with thicker posts toward the rim
	var thin := maxf(1.0, r / 260.0)
	var thick := thin * 4.0
	_view.draw_line(c + Vector2(-r, 0), c + Vector2(r, 0), black, thin, true)
	_view.draw_line(c + Vector2(0, -r), c + Vector2(0, r), black, thin, true)
	for d: Vector2 in [Vector2.LEFT, Vector2.RIGHT, Vector2.DOWN]:
		_view.draw_line(c + d * r * 0.55, c + d * r, black, thick, true)
	var cam := _view.get_viewport().get_camera_3d()
	if cam == null:
		return
	var font := _view.get_theme_default_font()
	var px := maxi(16, roundi(r * 0.052))
	var span := sz.x if cam.keep_aspect == Camera3D.KEEP_WIDTH else sz.y
	var speed := Bullets.speed_of(firearm.gun.id)
	for m: int in [200, 300, 400]:
		var y := c.y + tan(fall_angle(m, speed)) / tan(deg_to_rad(cam.fov * 0.5)) * span * 0.5
		var w := r * 0.03 * (m / 200.0)
		_view.draw_line(Vector2(c.x - w, y), Vector2(c.x + w, y), black, thin * 1.5, true)
	var away := firearm.sight.looking_at_distance()
	var far := "%d m" % roundi(away) if away < float(firearm.gun.def().range) - 1.0 else "-"
	_plain(font, c + Vector2(-r * 0.3, r * 0.1), far, px)   # the hits are added up on the right
	if not Settings.touch_controls_visible():
		var b := firearm.sway.breath
		var half := r * 0.16
		var at := c + Vector2(0.0, r * 0.8)
		_view.draw_line(at - Vector2(half, 0), at + Vector2(half, 0), Color(black, 0.35), thin * 3.0)
		_view.draw_line(at - Vector2(half, 0), at + Vector2(half * (2.0 * b - 1.0), 0), black, thin * 3.0)
		if b >= 1.0:
			_plain(font, at + Vector2(-half, -px * 0.6), "%s: hold breath" % KeyBinds.word(InputActions.SPRINT), px)


## Words on a small dark plate: bare letters are lost over gravel and grass.
func _plain(font: Font, at: Vector2, text: String, px: int) -> void:
	var w := font.get_string_size(text, HORIZONTAL_ALIGNMENT_LEFT, -1, px).x
	_view.draw_rect(Rect2(at.x - 6.0, at.y - px, w + 12.0, px * 1.35), Color(UITheme.SHADE, 0.62))
	_view.draw_string(font, at, text, HORIZONTAL_ALIGNMENT_LEFT, -1, px, UITheme.TEXT)


## How far under the crosshair (radians) a round is after `m` metres.
static func fall_angle(m: float, speed: float) -> float:
	return atan(Bullets.drop(m, speed) / m) - atan(Bullets.drop(GunSight.ZERO, speed) / GunSight.ZERO)

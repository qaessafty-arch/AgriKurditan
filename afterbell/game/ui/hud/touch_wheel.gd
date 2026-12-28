class_name TouchWheel
extends TouchControl
## The steering wheel under the left thumb (F107): it turns with the finger
## wherever on it that lies, and runs back when let go. As "arrows" it is two
## plates instead, left and right. A tap on its middle is the horn. Writes the move actions like the stick, so
## the driving reads one input whatever the hand is on.

const TURN := 1.75             ## radians to full lock, at a sensitivity of 1
const HOME := 9.0              ## how fast it runs back
const HUB := 0.30              ## share of the radius that is the horn
const NEAR := 0.42             ## share of the radius within which a finger turns it no faster

var arrows := false
var turn := 0.0                ## radians, above 0 to the right
var output := 0.0              ## -1 .. 1, above 0 to the right
var _finger := -1
var _drawn := INF
var _on_hub := false


## How much a finger at `from` (from the middle) moving by `by` turns it.
static func turned(from: Vector2, by: Vector2, r: float) -> float:
	return from.cross(by) / maxf(from.length_squared(), (r * NEAR) ** 2)


static func steer(share: float) -> void:
	for a: Array in [[InputActions.MOVE_LEFT, -share], [InputActions.MOVE_RIGHT, share]]:
		if float(a[1]) > 0.004:
			Input.action_press(a[0], minf(1.0, a[1]))
		else:
			Input.action_release(a[0])


func full() -> float:
	return TURN / float(Settings.get_value("controls/steer_sensitivity"))


func hit(p: Vector2) -> bool:
	if arrows:
		return get_global_rect().grow(radius * 0.12).has_point(p)
	return super.hit(p)


func _touch_input(event: InputEvent) -> void:
	if event is InputEventScreenTouch:
		var t := event as InputEventScreenTouch
		if t.pressed and _finger == -1 and hit(t.position):
			_finger = t.index
			Events.haptic_requested.emit("light")
			if arrows:
				_lean(t.position)
			else:
				_on_hub = t.position.distance_to(get_global_rect().get_center()) < radius * HUB
			get_viewport().set_input_as_handled()
		elif not t.pressed and t.index == _finger:
			_finger = -1
			_say(0.0)
			if _on_hub and not arrows:
				_horn()
			_on_hub = false
			get_viewport().set_input_as_handled()
	elif event is InputEventScreenDrag and (event as InputEventScreenDrag).index == _finger and _finger != -1:
		var d := event as InputEventScreenDrag
		if arrows:
			_lean(d.position)
		else:
			if d.position.distance_to(get_global_rect().get_center()) > radius * (HUB + 0.12):
				_on_hub = false        # it was a turn after all
			var was := absf(turn)
			turn = clampf(turn + turned(d.position - d.relative - get_global_rect().get_center(), d.relative, radius), -full(), full())
			if absf(turn) >= full() and was < full():
				Events.haptic_requested.emit("light")      # the stop is felt
			_say(turn / full())
		get_viewport().set_input_as_handled()


func _lean(p: Vector2) -> void:
	_say(signf(p.x - get_global_rect().get_center().x))


func _horn() -> void:
	for down: bool in [true, false]:
		var e := InputEventAction.new()
		e.action = InputActions.RELOAD
		e.pressed = down
		get_viewport().push_input.call_deferred(e)


func _say(share: float) -> void:
	output = share
	steer(share)
	queue_redraw()


func is_held() -> bool:
	return _finger != -1


func release() -> void:
	if _finger != -1 or output != 0.0:
		_finger = -1
		_say(0.0)


func _notification(what: int) -> void:
	if (what == NOTIFICATION_VISIBILITY_CHANGED and not is_visible_in_tree()) or what == NOTIFICATION_APPLICATION_FOCUS_OUT:
		release()
		turn = 0.0


func _process(delta: float) -> void:
	if _finger == -1 and turn != 0.0:
		turn = lerpf(turn, 0.0, 1.0 - exp(-HOME * delta))
		if absf(turn) < 0.004:
			turn = 0.0
	if absf(turn - _drawn) > 0.002:
		queue_redraw()


func _draw() -> void:
	_drawn = turn
	var c := size * 0.5
	if arrows:
		_draw_arrows(c)
		return
	var held := _finger != -1
	var ink := Color(HudStyle.SOFT, 0.85 if held else 0.6)
	var dark := Color(HudStyle.CHARCOAL, 0.82 if held else 0.66)
	var r := radius * 0.94
	var thick := radius * 0.21
	var mid := r - thick * 0.5
	# the spokes first, then the rim over their ends
	for a: float in [PI, 0.0, PI * 0.5]:
		var way := Vector2.from_angle(a + turn)
		var side := way.orthogonal()
		var from := c + way * radius * 0.18
		var to := c + way * (mid - thick * 0.2)
		var w := radius * (0.15 if a != PI * 0.5 else 0.12)
		draw_colored_polygon([from + side * w, to + side * w * 0.62, to - side * w * 0.62, from - side * w], dark)
	var b := DiscBatch.new()
	b.ring(c, mid, thick, dark)
	b.ring(c, r - 1.0, 2.0, ink).ring(c, r - thick, 1.5, Color(ink, ink.a * 0.55))
	# where the hands lie the rim is wrapped
	for a: float in [PI, 0.0]:
		b.ring(c, mid, thick * 0.62, Color(HudStyle.SOFT, 0.20 if held else 0.13), a + turn - 0.42, 0.84)
	b.ring(c, mid, thick * 0.9, HudStyle.GOLD, turn - PI * 0.5 - 0.035, 0.07)
	b.disc(c, radius * 0.27, dark).ring(c, radius * 0.27, 1.5, Color(ink, ink.a * 0.55)).flush(self)
	var i := radius * 0.30
	draw_set_transform(c, turn)
	draw_texture_rect(Icons.tex("horn", int(i * 2.0)), Rect2(-Vector2(i, i) * 0.5, Vector2(i, i)), false, Color(ink, ink.a * 0.8))
	draw_set_transform(Vector2.ZERO)


func _draw_arrows(c: Vector2) -> void:
	for side: float in [-1.0, 1.0]:
		var on := output * side > 0.0
		var box := Rect2(c.x + (4.0 if side > 0.0 else -c.x), c.y - radius * 0.62, c.x - 4.0, radius * 1.24)
		var sb := HudStyle.plate(0.86 if on else 0.55)
		sb.set_corner_radius_all(14)
		sb.border_color = Color(HudStyle.GOLD if on else HudStyle.SOFT, 0.9 if on else 0.35)
		sb.set_border_width_all(2)
		draw_style_box(sb, box)
		var m := box.get_center()
		var k := radius * 0.26
		draw_polyline([m + Vector2(-0.5 * k * side, -k), m + Vector2(0.5 * k * side, 0), m + Vector2(-0.5 * k * side, k)], Color(HudStyle.SOFT, 1.0 if on else 0.8), 6.0, true)

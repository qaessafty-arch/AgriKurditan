class_name RojanMap
extends Control
## The whole Rojan map: the country in relief (MapGround) with its signs,
## names, roads to the goal and mist (F78). It shows what the atlas keeps
## (RojanAtlas) and decides nothing but where the player's mark is.
## Drag, pinch or wheel moves and zooms it; a tap on a sign picks it, a tap
## on open ground sets or clears the mark. Without an atlas (tests) it is
## the bare square. Soldiers and animals are never shown.

signal marked(at: Vector2)      ## INF when the mark was taken away
signal picked(id: String)       ## "" when nothing is
signal moved

const ZOOM_MAX := 9.0
const SQUARE := 500.0           ## metres to a side of the grid's squares
const TAP := 12.0               ## a finger that moved less was a tap
const MARK_HIT := 22.0          ## pixels round the mark that take it away
const PICK := 26.0              ## and round a sign that pick it
const LEAN := 0.93              ## radians from straight above, in relief
const RAISED := 1.35            ## how much the relief raises the heights

var atlas: RojanAtlas
var layers: Array = ["places", "nature", "services", "story", "people", "rides"]
var mark := Vector2.INF
var me := Vector2.ZERO
var facing := Vector2(0, -1)
var chosen := ""                ## the mark picked
var eye := MapSpace.Eye.new()
var ground: MapGround
var relief := 0.0:              ## 0 flat from above, 1 leaning, in relief
	set(v):
		relief = v
		eye.lean = LEAN * v
		eye.tall = RAISED * v
		_changed()
var zoom := 1.0
var centre := Vector2.ZERO:
	set(v):
		centre = v
		eye.centre = v

var _touches := {}
var _moved := 0.0
var _drawn: Array = []          ## [mark, where], as last drawn
var _glide: Tween


func _init() -> void:
	custom_minimum_size = Vector2(300, 300)
	clip_contents = true
	focus_mode = Control.FOCUS_ALL


func _ready() -> void:
	if atlas:
		ground = MapGround.new()
		add_child(ground)
		move_child(ground, 0)
	resized.connect(_changed)
	focus_entered.connect(queue_redraw)
	focus_exited.connect(queue_redraw)
	_changed()


## Pixels a metre in the middle of the view.
func scale_now() -> float:
	var whole := minf(size.x, size.y) if relief < 0.5 else maxf(minf(size.x, size.y * 1.7), minf(size.x, size.y))
	return maxf(whole, 1.0) / RojanTerrain.SIZE * zoom


func to_map(p: Vector2) -> Vector2:
	_set_eye()
	return eye.see(p)


func to_world(at: Vector2) -> Vector2:
	_set_eye()
	return eye.hit(at)


func _set_eye() -> void:
	eye.size = size
	eye.far = maxf(size.y, 1.0) * 0.5 / tan(deg_to_rad(MapSpace.Eye.FOV) * 0.5) / scale_now()


## Zooms by `by` with the point under `at` (pixels) staying where it is.
func zoom_by(by: float, at := Vector2.INF) -> void:
	var a := size * 0.5 if at == Vector2.INF else at
	var held := to_world(a)
	zoom = clampf(zoom * by, 1.0, ZOOM_MAX)
	if held != Vector2.INF:
		var now := to_world(a)
		if now != Vector2.INF:
			centre += held - now
	_changed()


func look_at_point(p: Vector2, z := 3.0) -> void:
	zoom = clampf(z, 1.0, ZOOM_MAX)
	centre = p
	_changed()


## The same, moving there; at once when motion is not wanted.
func glide_to(p: Vector2, z: float) -> void:
	if _glide:
		_glide.kill()
	if Settings.get_value("ui/reduced_motion") or not is_inside_tree():
		look_at_point(p, z)
		return
	_glide = create_tween().set_pause_mode(Tween.TWEEN_PAUSE_PROCESS).set_trans(Tween.TRANS_CUBIC).set_ease(Tween.EASE_OUT)
	var a := centre
	var b := zoom
	_glide.tween_method(func(k: float) -> void: look_at_point(a.lerp(p, k), b * pow(z / b, k)), 0.0, 1.0, 0.45)


func lean_to(v: float) -> void:
	if Settings.get_value("ui/reduced_motion"):
		relief = v
		return
	create_tween().set_pause_mode(Tween.TWEEN_PAUSE_PROCESS).tween_property(self, "relief", v, 0.4)


## The whole country, as it first opens.
func reset() -> void:
	glide_to(Vector2.ZERO, 1.0)


## A tap: the sign under it, the player's mark taken away, or a new mark.
func tap(at: Vector2) -> void:
	if mark != Vector2.INF and to_map(mark).distance_to(at) < MARK_HIT:
		set_mark(Vector2.INF)
		return
	var best := ""
	var d := PICK
	for s: Array in _drawn:
		if (s[1] as Vector2).distance_to(at) < d:
			d = (s[1] as Vector2).distance_to(at)
			best = s[0].id
	if best != "":
		pick(best)
		return
	var p := to_world(at)
	if MapSpace.on_map(p):
		set_mark(p)


func set_mark(p: Vector2) -> void:
	mark = p
	marked.emit(mark)
	queue_redraw()


func pick(id: String) -> void:
	chosen = id
	picked.emit(id)
	queue_redraw()


func _changed() -> void:
	# the country always fills the view as far as it can
	var half := size * 0.5 / maxf(scale_now(), 0.0001)
	half.y /= maxf(cos(eye.lean), 0.2)
	var give := 0.0 if relief < 0.5 else 0.12 * RojanTerrain.HALF
	var room := Vector2(maxf(give, RojanTerrain.HALF - half.x), maxf(give, RojanTerrain.HALF - half.y))
	centre = centre.clamp(-room, room)
	_set_eye()
	if ground:
		ground.look(eye)
	queue_redraw()
	moved.emit()


func _gui_input(event: InputEvent) -> void:
	if event is InputEventScreenTouch:
		if event.pressed:
			if _touches.is_empty():
				_moved = 0.0
			_touches[event.index] = event.position
		else:
			if _touches.size() == 1 and _touches.has(event.index) and _moved < TAP:
				tap(event.position)
			_touches.erase(event.index)
		accept_event()
	elif event is InputEventScreenDrag and _touches.has(event.index):
		var others := _touches.keys().filter(func(i: int) -> bool: return i != event.index)
		if others.is_empty():
			_pan(event.relative)
		else:
			var o: Vector2 = _touches[others[0]]
			_moved = TAP
			zoom_by(maxf(event.position.distance_to(o), 1.0) / maxf((_touches[event.index] as Vector2).distance_to(o), 1.0), (event.position + o) * 0.5)
		_touches[event.index] = event.position
		accept_event()
	elif event is InputEventMouseButton and event.device != InputEvent.DEVICE_ID_EMULATION:
		if event.button_index == MOUSE_BUTTON_WHEEL_UP and event.pressed:
			zoom_by(1.2, event.position)
		elif event.button_index == MOUSE_BUTTON_WHEEL_DOWN and event.pressed:
			zoom_by(1.0 / 1.2, event.position)
		elif event.button_index == MOUSE_BUTTON_LEFT:
			if event.pressed:
				_moved = 0.0
			elif _moved < TAP:
				tap(event.position)
		elif event.button_index == MOUSE_BUTTON_RIGHT and event.pressed:
			set_mark(Vector2.INF)
		else:
			return
		accept_event()
	elif event is InputEventMouseMotion and event.device != InputEvent.DEVICE_ID_EMULATION and event.button_mask & MOUSE_BUTTON_MASK_LEFT:
		_pan(event.relative)
		accept_event()
	elif event.is_action_pressed(&"ui_accept"):
		tap(size * 0.5)       # keys and gamepad mark what the cross points at
		accept_event()
	elif event is InputEventJoypadButton and event.pressed and event.button_index in [JOY_BUTTON_LEFT_SHOULDER, JOY_BUTTON_RIGHT_SHOULDER]:
		zoom_by(1.4 if event.button_index == JOY_BUTTON_RIGHT_SHOULDER else 1.0 / 1.4)
		accept_event()
	else:
		for d: Array in [[&"ui_left", Vector2.LEFT], [&"ui_right", Vector2.RIGHT], [&"ui_up", Vector2.UP], [&"ui_down", Vector2.DOWN]]:
			if event.is_action_pressed(d[0], true):
				var was := centre
				centre += (d[1] as Vector2) * 60.0 / scale_now()
				_changed()
				if not centre.is_equal_approx(was):
					accept_event()     # at the edge the key goes on to the buttons


func _pan(by: Vector2) -> void:
	if _glide:
		_glide.kill()
	_moved += by.length()
	centre -= Vector2(by.x, by.y / cos(eye.lean)) / scale_now()
	_changed()


# --- drawing -----------------------------------------------------------------------

func _draw() -> void:
	if atlas == null:
		return
	_set_eye()
	var font := UITheme.STRONG
	var fs := int(UITheme.FONT_SMALL * float(Settings.get_value("ui/text_scale")) * 0.86)
	_route()
	_drawn = []
	var used: Array[Rect2] = []
	for c in get_children():
		if c != ground and c is Control and (c as Control).visible:
			used.append((c as Control).get_rect())     # what lies over the map
	for p: Vector2 in [me, mark]:
		if p != Vector2.INF:
			used.append(Rect2(to_map(p) - Vector2.ONE * 15.0, Vector2.ONE * 30.0))
	var names: bool = Settings.get_value("ui/map_names")
	var frame := Rect2(Vector2.ZERO, size)
	var all := atlas.marks.shown(layers, atlas.seen)
	# the greatest first; what finds no room waits for a closer look
	all.sort_custom(func(a: Dictionary, b: Dictionary) -> bool:
		return [int(a.id == chosen), MapMarks.rank(a), a.id] > [int(b.id == chosen), MapMarks.rank(b), b.id])
	for m: Dictionary in all:
		var rank := MapMarks.rank(m)
		var loud: bool = m.id == chosen
		if rank == 0 and zoom < 2.4 and not loud and not m.kind in ["horse", "car", "eagle", "told"]:
			continue
		var foot := to_map(m.at)
		if foot == Vector2.INF or not frame.has_point(foot):
			continue
		var great: bool = rank >= 3 and not m.kind in ["mission", "friend"]
		var r := (15.0 if great or loud else 12.0 if rank >= 1 else 9.0) * float(Settings.get_value("ui/text_scale"))
		var col := MapSigns.colour(m)
		var at := foot
		if relief > 0.5 and great:      # raised on a stem, clear of the ground it names
			at.y -= 34.0
		var box := Rect2(at - Vector2.ONE * (r + 2.0), Vector2.ONE * (r + 2.0) * 2.0)
		if not loud and used.any(func(u: Rect2) -> bool: return u.intersects(box)):
			if rank < 3:
				draw_circle(foot, 3.5, MapSigns.DARK)
				draw_circle(foot, 2.2, col)
				continue
		used.append(box)
		if at != foot:
			draw_line(foot, at, Color(col, 0.8), 1.5, true)
			draw_circle(foot, 3.0, col)
		_drawn.append([m, at])
		if names and (rank >= 2 or zoom >= 2.4 or loud):
			_plate(font, fs, str(m.name), at, r, used, col, loud, great)
		if m.kind == "friend":
			draw_circle(at, r + 1.5, UITheme.INFO)
		MapSigns.badge(self, str(MapMarks.KINDS[m.kind].sign), at, r, col, loud)
	if mark != Vector2.INF:
		flag(self, to_map(mark), 10.0)
	_me()
	if has_focus() and not Settings.touch_controls_visible():
		var c := size * 0.5
		for d: Vector2 in [Vector2.LEFT, Vector2.RIGHT, Vector2.UP, Vector2.DOWN]:
			draw_line(c + d * 5.0, c + d * 13.0, UITheme.TEXT, 2.0)
	if Settings.get_value("ui/map_grid") and relief < 0.02:
		_letters(font)


## Where the player stands: an arrow in a clear ring, and what they see.
func _me() -> void:
	var at := to_map(me)
	if at == Vector2.INF:
		return
	var f := facing.normalized() if facing.length() > 0.01 else Vector2(0, -1)
	var ahead := to_map(me + f * 60.0) - at
	f = ahead.normalized() if ahead.length() > 0.5 else f
	draw_circle(at, 17.0, Color(UITheme.ACCENT, 0.22), true, -1.0, true)
	draw_arc(at, 17.0, 0, TAU, 32, UITheme.ACCENT, 2.0, true)
	for s: Array in [[13.0, MapSigns.DARK], [9.5, Color.WHITE]]:
		draw_colored_polygon(PackedVector2Array([at + f * s[0], at + f.rotated(2.45) * s[0], at - f * s[0] * 0.35, at + f.rotated(-2.45) * s[0]]), s[1])


## The way to the goal along the roads.
func _route() -> void:
	if atlas.way.size() < 2:
		return
	var pts := PackedVector2Array()
	for i in range(1, atlas.way.size()):
		var a := atlas.way[i - 1]
		var b := atlas.way[i]
		var n := maxi(1, int(a.distance_to(b) / 60.0))
		for k in n:
			var q := to_map(a.lerp(b, float(k) / n))
			if q != Vector2.INF:
				pts.append(q)
	pts.append(to_map(atlas.way[-1]))
	if pts.size() > 1:
		draw_polyline(pts, Color(MapSigns.DARK, 0.75), 7.0, true)
		draw_polyline(pts, UITheme.ACCENT, 3.5, true)


## A name on a dark plate beside its sign, on whichever side has room.
func _plate(font: Font, fs: int, called: String, at: Vector2, r: float, used: Array[Rect2], col: Color, loud: bool, great: bool) -> bool:
	var text := Lang.words(called)
	var w := font.get_string_size(text, HORIZONTAL_ALIGNMENT_LEFT, -1, fs).x
	var s := Vector2(w + 16.0, fs + 10.0)
	for corner: Vector2 in [Vector2(r + 5.0, -s.y * 0.5), Vector2(-r - 5.0 - s.x, -s.y * 0.5), Vector2(-s.x * 0.5, r + 5.0), Vector2(-s.x * 0.5, -r - 5.0 - s.y)]:
		var box := Rect2(at + corner, s)
		if not Rect2(Vector2.ZERO, size).encloses(box) or used.any(func(u: Rect2) -> bool: return u.intersects(box)):
			continue
		used.append(box)
		draw_rect(box, Color(MapSigns.DARK, 0.88 if great or loud else 0.7))
		draw_rect(box, UITheme.ACCENT if loud else Color(col, 0.35), false, 1.0)
		draw_string(font, box.position + Vector2(8.0, 5.0 + font.get_ascent(fs) * 0.92), text, HORIZONTAL_ALIGNMENT_LEFT, -1, fs, Color.WHITE if great or loud else UITheme.MUTED)
		return true
	return false


## Squares of SQUARE metres, lettered from the west and numbered from the
## north, so two players can tell each other a place: "C 5".
func _letters(font: Font) -> void:
	var n := int(RojanTerrain.SIZE / SQUARE)
	for i in n + 1:
		var m := (i + 0.5) * SQUARE - RojanTerrain.HALF
		if m > RojanTerrain.HALF:
			continue
		var x := to_map(Vector2(m, 0)).x
		var y := to_map(Vector2(0, m)).y
		if x > 10.0 and x < size.x - 10.0:
			_text(font, 13, char(65 + i), Vector2(x, maxf(to_map(Vector2(0, -RojanTerrain.HALF)).y, 0.0) + 15.0), UITheme.MUTED)
		if y > 30.0 and y < size.y - 10.0:
			_text(font, 13, str(i + 1), Vector2(maxf(to_map(Vector2(-RojanTerrain.HALF, 0)).x, 0.0) + 11.0, y), UITheme.MUTED)


## The square p lies in, as the grid names it.
static func square_of(p: Vector2) -> String:
	var last := int(RojanTerrain.SIZE / SQUARE) - 1
	var i := clampi(int((p.x + RojanTerrain.HALF) / SQUARE), 0, last)
	var j := clampi(int((p.y + RojanTerrain.HALF) / SQUARE), 0, last)
	return "%s %d" % [char(65 + i), j + 1]


## The longest of these lengths that fits: what a stretch of the map is on foot.
static func ruler_for(k: float, room: float) -> float:
	for m: float in [2000.0, 1000.0, 500.0, 200.0, 100.0]:
		if m * k <= room:
			return m
	return 50.0


## The mission's mark, as on the corner map.
static func diamond(on: CanvasItem, at: Vector2, s: float, col := UITheme.ACCENT) -> void:
	for d: Array in [[s + 3.0, UITheme.SURFACE], [s, col]]:
		var k: float = d[0]
		on.draw_colored_polygon(PackedVector2Array([at + Vector2(0, -k), at + Vector2(k, 0), at + Vector2(0, k), at + Vector2(-k, 0)]), d[1])


## The player's own mark: a ring with a dot, unlike the mission's diamond.
## A friend's is in the colour friends have.
static func flag(on: CanvasItem, at: Vector2, s: float, col := UITheme.TEXT) -> void:
	on.draw_circle(at, s + 2.0, UITheme.SURFACE)
	on.draw_arc(at, s - 1.0, 0, TAU, 24, col, 2.5, true)
	on.draw_circle(at, s * 0.35, col)


## Words in the middle of `at` on another control over the map.
func _text_on(on: Control, text: String, at: Vector2) -> void:
	var font := UITheme.STRONG
	var p := at - Vector2(font.get_string_size(text, HORIZONTAL_ALIGNMENT_LEFT, -1, 14).x * 0.5, 0)
	on.draw_string_outline(font, p, text, HORIZONTAL_ALIGNMENT_LEFT, -1, 14, 5, Color(0, 0, 0, 0.8))
	on.draw_string(font, p, text, HORIZONTAL_ALIGNMENT_LEFT, -1, 14, UITheme.TEXT)


func _text(font: Font, fs: int, text: String, at: Vector2, col: Color) -> void:
	var p := at - Vector2(font.get_string_size(text, HORIZONTAL_ALIGNMENT_LEFT, -1, fs).x * 0.5, 0)
	draw_string_outline(font, p, text, HORIZONTAL_ALIGNMENT_LEFT, -1, fs, 5, Color(0, 0, 0, 0.8))
	draw_string(font, p, text, HORIZONTAL_ALIGNMENT_LEFT, -1, fs, col)

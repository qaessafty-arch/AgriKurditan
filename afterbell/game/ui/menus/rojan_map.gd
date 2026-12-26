class_name RojanMap
extends Control
## The whole Rojan map, drawn from what is really there: the land's own
## heights (RojanMinimap.bake), its river, roads and places, the mission's
## point, the player, their rides and friends, and one mark of the player's
## own. Soldiers and animals are not shown, as on the corner map.
## Drag, pinch or wheel moves and zooms it; a tap sets or clears the mark.

signal marked(at: Vector2)      ## INF when the mark was taken away

const ZOOM_MAX := 8.0
const SQUARE := 500.0           ## metres to a side of the grid's squares
const TAP := 12.0               ## a finger that moved less was a tap
const MARK_HIT := 22.0          ## pixels round the mark that take it away

var terrain: RojanTerrain
var land: Texture2D
var mission := Vector2.INF
var told: Array[Vector2] = []    ## posts someone told the player of
var mark := Vector2.INF
var theirs: Array = []         ## friends' marks, [[name, where]]
var me := Vector2.ZERO
var facing := Vector2(0, -1)
var friends: Array = []         ## [name, Vector2]
var rides: Array = []           ## [name, Vector2]
var zoom := 1.0
var centre := Vector2.ZERO

var relief := RojanMapRelief.new()   ## the ground, behind everything drawn here

var _touches := {}
var _moved := 0.0


func _init() -> void:
	custom_minimum_size = Vector2(300, 300)
	clip_contents = true
	focus_mode = Control.FOCUS_ALL
	add_child(relief)


func _ready() -> void:
	resized.connect(_changed)
	focus_entered.connect(queue_redraw)
	focus_exited.connect(queue_redraw)
	if RojanMapRelief.fine:
		land = RojanMapRelief.fine
	else:
		RojanMapRelief.want(terrain)


func _process(_delta: float) -> void:
	if RojanMapRelief.ready_now():
		RojanMapRelief.finish()
		land = RojanMapRelief.fine
		queue_redraw()


func _exit_tree() -> void:
	RojanMapRelief.leave()


## Pixels a metre.
func scale_now() -> float:
	return minf(size.x, size.y) / RojanTerrain.SIZE * zoom


func to_map(p: Vector2) -> Vector2:
	return size * 0.5 + (p - centre) * scale_now()


func to_world(at: Vector2) -> Vector2:
	return centre + (at - size * 0.5) / scale_now()


## Zooms by `by` with the point under `at` (pixels) staying where it is.
func zoom_by(by: float, at := Vector2.INF) -> void:
	var a := size * 0.5 if at == Vector2.INF else at
	var held := to_world(a)
	zoom = clampf(zoom * by, 1.0, ZOOM_MAX)
	centre += held - to_world(a)
	_changed()


func look_at_point(p: Vector2, z := 3.0) -> void:
	zoom = clampf(z, 1.0, ZOOM_MAX)
	centre = p
	_changed()


## Sets the player's mark, or takes it away when tapped again.
func tap(at: Vector2) -> void:
	if mark != Vector2.INF and to_map(mark).distance_to(at) < MARK_HIT:
		mark = Vector2.INF
	else:
		var p := to_world(at)
		if absf(p.x) > RojanTerrain.HALF or absf(p.y) > RojanTerrain.HALF:
			return
		mark = p
	marked.emit(mark)
	queue_redraw()


func _changed() -> void:
	# the picture always covers the shorter side
	var half := size * 0.5 / maxf(scale_now(), 0.0001)
	var room := Vector2(maxf(0.0, RojanTerrain.HALF - half.x), maxf(0.0, RojanTerrain.HALF - half.y))
	centre = centre.clamp(-room, room)
	queue_redraw()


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
		else:
			return
		accept_event()
	elif event is InputEventMouseMotion and event.device != InputEvent.DEVICE_ID_EMULATION and event.button_mask & MOUSE_BUTTON_MASK_LEFT:
		_pan(event.relative)
		accept_event()
	elif event.is_action_pressed(&"ui_accept"):
		tap(size * 0.5)       # keys and gamepad mark what the cross points at
		accept_event()
	elif zoom > 1.0:
		for d: Array in [[&"ui_left", Vector2.LEFT], [&"ui_right", Vector2.RIGHT], [&"ui_up", Vector2.UP], [&"ui_down", Vector2.DOWN]]:
			if event.is_action_pressed(d[0], true):
				var was := centre
				centre += (d[1] as Vector2) * 60.0 / scale_now()
				_changed()
				if centre != was:
					accept_event()     # at the edge the key goes on to the buttons


func _pan(by: Vector2) -> void:
	_moved += by.length()
	centre -= by / scale_now()
	_changed()


func _draw() -> void:
	if terrain == null or land == null:
		return
	var k := scale_now()
	if relief.land != land:
		relief.land = land
		relief.queue_redraw()
	relief.lines = Settings.get_value("ui/map_lines")
	relief.transform = Transform2D(0.0, Vector2.ONE * k, 0.0, to_map(Vector2.ZERO))
	if Settings.get_value("ui/map_grid"):
		_grid(k)
	_way(RojanTerrain.river_line(), Color(0.2, 0.36, 0.46), clampf(14.0 * k, 2.0, 12.0))
	for road: Array in RojanTerrain.ROADS:
		_way(road.map(func(q: Variant) -> Vector2: return RojanTerrain.PLACES[q].at if q is String else q), Color(0.78, 0.69, 0.53), clampf(7.0 * k, 1.5, 7.0))
	var font := get_theme_default_font()
	var fs := int(UITheme.FONT_SMALL * float(Settings.get_value("ui/text_scale")) * 0.9)
	var used: Array[Rect2] = []
	for r: Array in [[me, 16.0], [mission, 16.0], [mark, 16.0]]:
		if r[0] != Vector2.INF:
			used.append(Rect2(to_map(r[0]) - Vector2.ONE * r[1], Vector2.ONE * r[1] * 2.0))
	for c in get_children():
		if c is Control and (c as Control).visible:
			used.append((c as Control).get_rect())     # what lies over the map
	# the larger places are named first; a name with no room waits for a closer look
	var ids := RojanTerrain.PLACES.keys()
	ids.sort_custom(func(a: String, b: String) -> bool: return RojanTerrain.PLACES[a].radius > RojanTerrain.PLACES[b].radius)
	var frame := Rect2(Vector2.ZERO, size)
	ids = ids.filter(func(id: String) -> bool: return frame.has_point(to_map(RojanTerrain.PLACES[id].at)))
	for id: String in ids:
		used.append(Rect2(to_map(RojanTerrain.PLACES[id].at) - Vector2.ONE * 6.0, Vector2.ONE * 12.0))
	for id: String in ids:
		var pl: Dictionary = RojanTerrain.PLACES[id]
		var at := to_map(pl.at)
		var col: Color = RojanMinimap.SIDE_COLOURS["peshmerga" if RojanMinimap.ours.has(id) else pl.side]
		var called := str(RojanMinimap.ours.get(id, pl.name))
		var r := maxf(5.0, float(pl.radius) * k)
		draw_circle(at, r, Color(col, 0.5))
		draw_arc(at, r, 0, TAU, 32, col.lightened(0.35), 2.0, true)
		if not Settings.get_value("ui/map_names"):
			continue
		# below it, else above, else clear of a mark standing on it, else beside
		var half := font.get_string_size(called, HORIZONTAL_ALIGNMENT_LEFT, -1, fs).x * 0.5
		for way: Vector2 in [Vector2(0, r + fs + 1.0), Vector2(0, -r - 4.0), Vector2(0, 17.0 + fs), Vector2(0, -20.0), Vector2(r + 20.0 + half, fs * 0.35), Vector2(-r - 20.0 - half, fs * 0.35)]:
			if _name(font, fs, called, at + way, used, UITheme.TEXT):
				break
	for ride: Array in rides if Settings.get_value("ui/map_things") else []:
		var at := to_map(ride[1])
		draw_rect(Rect2(at - Vector2(5, 5), Vector2(10, 10)), UITheme.SURFACE)
		draw_rect(Rect2(at - Vector2(3.5, 3.5), Vector2(7, 7)), UITheme.TEXT)
		if zoom >= 2.0:
			_name(font, fs, str(ride[0]), at + Vector2(0, 7 + fs), used, UITheme.MUTED)
	for f: Array in friends:
		var at := to_map(f[1])
		draw_circle(at, 7.0, UITheme.SURFACE)
		draw_circle(at, 5.0, UITheme.INFO)
		_name(font, fs, str(f[0]), at + Vector2(0, 7 + fs), used, UITheme.INFO)
	for m: Array in theirs:
		flag(self, to_map(m[1]), 9.0, UITheme.INFO)
		_name(font, fs, str(m[0]), to_map(m[1]) + Vector2(0, 11 + fs), used, UITheme.INFO)
	for p in told:
		draw_circle(to_map(p), 6.0, UITheme.INK)
		draw_circle(to_map(p), 4.0, UITheme.RED)
	if mission != Vector2.INF:
		diamond(self, to_map(mission), 8.0)
	if mark != Vector2.INF:
		flag(self, to_map(mark), 9.0)
	var at_me := to_map(me)
	var f := facing.normalized() if facing.length() > 0.01 else Vector2(0, -1)
	for s: Array in [[13.0, UITheme.SURFACE], [9.0, UITheme.TEXT]]:
		draw_colored_polygon(PackedVector2Array([at_me + f * s[0], at_me + f.rotated(2.5) * s[0], at_me + f.rotated(-2.5) * s[0]]), s[1])
	if has_focus() and not Settings.touch_controls_visible():
		var c := size * 0.5
		draw_line(c - Vector2(10, 0), c + Vector2(10, 0), UITheme.TEXT, 2.0)
		draw_line(c - Vector2(0, 10), c + Vector2(0, 10), UITheme.TEXT, 2.0)
		draw_rect(Rect2(Vector2.ONE, size - Vector2.ONE * 2.0), UITheme.TEXT, false, 2.0)
	_north(font, fs)
	_ruler(font, fs, k)


## Squares of SQUARE metres, lettered from the west and numbered from the
## north, so two players can tell each other a place: "C 5".
func _grid(k: float) -> void:
	var n := int(RojanTerrain.SIZE / SQUARE)
	var font := get_theme_default_font()
	var o := to_map(Vector2.ONE * -RojanTerrain.HALF)
	var side := SQUARE * k
	for i in n + 1:
		draw_line(Vector2(o.x + i * side, o.y), Vector2(o.x + i * side, o.y + n * side), Color(1, 1, 1, 0.13), 1.0)
		draw_line(Vector2(o.x, o.y + i * side), Vector2(o.x + n * side, o.y + i * side), Color(1, 1, 1, 0.13), 1.0)
	for i in n:
		# the letters stay at the top and the numbers at the left, whatever part is shown
		var x := o.x + (i + 0.5) * side
		var y := o.y + (i + 0.5) * side
		if x > 40.0 and x < size.x - 10.0:
			_text(font, 13, char(65 + i), Vector2(x, maxf(o.y, 0.0) + 15.0), UITheme.MUTED)
		if y > 30.0 and y < size.y - 60.0:
			_text(font, 13, str(i + 1), Vector2(maxf(o.x, 0.0) + 11.0, y), UITheme.MUTED)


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


func _north(font: Font, fs: int) -> void:
	var c := Vector2(24.0 if is_layout_rtl() else size.x - 24.0, 50.0)
	draw_colored_polygon(PackedVector2Array([c + Vector2(0, -13), c + Vector2(8, 6), c + Vector2(0, 1), c + Vector2(-8, 6)]), UITheme.TEXT)
	_text(font, fs, "N", c + Vector2(0, 8 + fs), UITheme.TEXT)


func _ruler(font: Font, fs: int, k: float) -> void:
	var m := ruler_for(k, minf(180.0, size.x * 0.3))
	# on the side the buttons are not on
	var a := Vector2(size.x - 14.0 - m * k if is_layout_rtl() else 14.0, size.y - 62.0)
	var b := a + Vector2(m * k, 0)
	for w: Array in [[5.0, UITheme.INK], [2.0, UITheme.TEXT]]:
		draw_polyline(PackedVector2Array([a + Vector2(0, -7), a, b, b + Vector2(0, -7)]), w[1], w[0])
	_text(font, fs, Rojan.distance_text(m), (a + b) * 0.5 + Vector2(0, -9), UITheme.TEXT)


func _way(points: Array, col: Color, width: float) -> void:
	var pts := PackedVector2Array()
	for p: Vector2 in points:
		pts.append(to_map(p))
	if pts.size() > 1:
		draw_polyline(pts, col, width, true)


## The mission's mark, as on the corner map.
static func diamond(on: CanvasItem, at: Vector2, s: float) -> void:
	for d: Array in [[s + 3.0, UITheme.SURFACE], [s, UITheme.ACCENT]]:
		var k: float = d[0]
		on.draw_colored_polygon(PackedVector2Array([at + Vector2(0, -k), at + Vector2(k, 0), at + Vector2(0, k), at + Vector2(-k, 0)]), d[1])


## The player's own mark: a ring with a dot, unlike the mission's diamond.
## A friend's is in the colour friends have.
static func flag(on: CanvasItem, at: Vector2, s: float, col := UITheme.TEXT) -> void:
	on.draw_circle(at, s + 2.0, UITheme.SURFACE)
	on.draw_arc(at, s - 1.0, 0, TAU, 24, col, 2.5, true)
	on.draw_circle(at, s * 0.35, col)


func _name(font: Font, fs: int, name_text: String, at: Vector2, used: Array[Rect2], col: Color) -> bool:
	var text := Lang.words(name_text)
	var w := font.get_string_size(text, HORIZONTAL_ALIGNMENT_LEFT, -1, fs).x
	var x := clampf(at.x, w * 0.5 + 3.0, maxf(w * 0.5 + 3.0, size.x - w * 0.5 - 3.0))
	var box := Rect2(x - w * 0.5, at.y - fs, w, fs * 1.25)
	if not Rect2(Vector2.ZERO, size).encloses(box) or used.any(func(r: Rect2) -> bool: return r.intersects(box)):
		return false
	used.append(box)
	_text(font, fs, text, Vector2(x, at.y), col)
	return true


func _text(font: Font, fs: int, text: String, at: Vector2, col: Color) -> void:
	var p := at - Vector2(font.get_string_size(text, HORIZONTAL_ALIGNMENT_LEFT, -1, fs).x * 0.5, 0)
	draw_string_outline(font, p, text, HORIZONTAL_ALIGNMENT_LEFT, -1, fs, 5, Color(0, 0, 0, 0.8))
	draw_string(font, p, text, HORIZONTAL_ALIGNMENT_LEFT, -1, fs, col)

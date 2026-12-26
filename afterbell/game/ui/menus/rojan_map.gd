class_name RojanMap
extends Control
## The whole Rojan map, drawn from what is really there: the land's own
## heights (RojanMinimap.bake), its river, roads and places, the mission's
## point, the player, their rides and friends, and one mark of the player's
## own. Soldiers and animals are not shown, as on the corner map.
## Drag, pinch or wheel moves and zooms it; a tap sets or clears the mark.

signal marked(at: Vector2)      ## INF when the mark was taken away

const ZOOM_MAX := 8.0
const FINE := 512               ## pixels across the close-up land picture
const TAP := 12.0               ## a finger that moved less was a tap
const MARK_HIT := 22.0          ## pixels round the mark that take it away

var terrain: RojanTerrain
var land: Texture2D
var mission := Vector2.INF
var told: Array[Vector2] = []    ## posts someone told the player of
var mark := Vector2.INF
var me := Vector2.ZERO
var facing := Vector2(0, -1)
var friends: Array = []         ## [name, Vector2]
var rides: Array = []           ## [name, Vector2]
var zoom := 1.0
var centre := Vector2.ZERO

static var _fine: ImageTexture  ## the close-up picture, baked once a run
static var _task := -1
static var _baked: Image
static var _stop: Array = []

var _touches := {}
var _moved := 0.0


func _init() -> void:
	custom_minimum_size = Vector2(300, 300)
	clip_contents = true
	focus_mode = Control.FOCUS_ALL


func _ready() -> void:
	resized.connect(_changed)
	focus_entered.connect(queue_redraw)
	focus_exited.connect(queue_redraw)
	if _fine:
		land = _fine
	elif _task < 0 and terrain:
		var t := terrain
		var stop: Array = []
		_stop = stop
		_task = WorkerThreadPool.add_task(func() -> void: _baked = RojanMinimap.bake(t, FINE, stop), false, "Rojan map picture")


func _process(_delta: float) -> void:
	if _task >= 0 and WorkerThreadPool.is_task_completed(_task):
		finish_picture()
		land = _fine
		queue_redraw()


## No worker outlives the map: one still at it stops at its next row.
func _exit_tree() -> void:
	if _task >= 0:
		_stop.append(true)
		finish_picture()


## Takes what the worker made: the picture, or nothing if it was stopped.
static func finish_picture() -> void:
	if _task < 0:
		return
	WorkerThreadPool.wait_for_task_completion(_task)
	_task = -1
	if _baked:
		_fine = ImageTexture.create_from_image(_baked)
	_baked = null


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
	draw_rect(Rect2(Vector2.ZERO, size), UITheme.FIELD)
	if terrain == null or land == null:
		return
	var k := scale_now()
	var o := to_map(Vector2.ONE * -RojanTerrain.HALF)
	draw_texture_rect(land, Rect2(o, Vector2.ONE * RojanTerrain.SIZE * k), false)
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
		# below it, else above, else clear of a mark standing on it, else beside
		var half := font.get_string_size(called, HORIZONTAL_ALIGNMENT_LEFT, -1, fs).x * 0.5
		for way: Vector2 in [Vector2(0, r + fs + 1.0), Vector2(0, -r - 4.0), Vector2(0, 17.0 + fs), Vector2(0, -20.0), Vector2(r + 20.0 + half, fs * 0.35), Vector2(-r - 20.0 - half, fs * 0.35)]:
			if _name(font, fs, called, at + way, used, UITheme.TEXT):
				break
	for ride: Array in rides:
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
	_text(font, fs, "N", Vector2(size.x * 0.5, fs + 4.0), UITheme.TEXT)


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
static func flag(on: CanvasItem, at: Vector2, s: float) -> void:
	on.draw_circle(at, s + 2.0, UITheme.SURFACE)
	on.draw_arc(at, s - 1.0, 0, TAU, 24, UITheme.TEXT, 2.5, true)
	on.draw_circle(at, s * 0.35, UITheme.TEXT)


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

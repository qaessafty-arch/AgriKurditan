class_name RojanMapRelief
extends Node2D
## The ground of the whole map (RojanMap), in world metres: the land's
## picture with its woods, height lines, fields and houses. Drawn once and
## then only moved and scaled by the map above it, so dragging and zooming
## redraw nothing here. Everything is read from the running land.

const FINE := 512               ## pixels across the close-up picture
const LINE_EVERY := 25.0        ## metres of height between two lines
const STRONG_EVERY := 100.0     ## and between two strong ones
const COARSE := 2               ## height samples a step of a line is made from

static var fine: ImageTexture   ## the close-up picture, baked once a run
static var weak := PackedVector2Array()
static var strong := PackedVector2Array()
static var _task := -1
static var _baked: Image
static var _stop: Array = []

var land: Texture2D
var houses: Array = []          ## [Transform2D, Vector2 size]
var fields: Array = []          ## [Transform2D, Vector2 size]
var spots: Array = []           ## [kind, Vector2]: wells, camps, stones
var lines := true:
	set(v):
		if v != lines:
			lines = v
			queue_redraw()


func _init() -> void:
	show_behind_parent = true
	name = "Relief"


## Starts the close-up picture on a worker the first time it is wanted.
static func want(t: RojanTerrain) -> void:
	if fine or _task >= 0 or t == null:
		return
	var stop: Array = []
	_stop = stop
	_task = WorkerThreadPool.add_task(func() -> void: _work(t, stop), false, "Rojan map picture")


static func _work(t: RojanTerrain, stop: Array) -> void:
	var hs: Array = []
	var img := RojanMinimap.bake(t, FINE, stop, hs)
	if img == null:
		return
	woods(img)
	var w := PackedVector2Array()
	var s := PackedVector2Array()
	contours(hs[0], FINE, w, s)
	weak = w
	strong = s
	_baked = img


## Whether the worker is done.
static func ready_now() -> bool:
	return _task >= 0 and WorkerThreadPool.is_task_completed(_task)


## Takes what the worker made: the picture, or nothing if it was stopped.
static func finish() -> void:
	if _task < 0:
		return
	WorkerThreadPool.wait_for_task_completion(_task)
	_task = -1
	if _baked:
		fine = ImageTexture.create_from_image(_baked)
	_baked = null


## No worker outlives the map: one still at it stops at its next row.
static func leave() -> void:
	if _task >= 0:
		_stop.append(true)
		finish()


## Darker, bluer green where a wood stands, with a grain like crowns.
static func woods(img: Image) -> void:
	var n := img.get_width()
	var cell := RojanTerrain.SIZE / float(n)
	for j in n:
		for i in n:
			var w := RojanForest.weight(Vector2((i + 0.5) * cell - RojanTerrain.HALF, (j + 0.5) * cell - RojanTerrain.HALF))
			if w > 0.02:
				var grain := 0.82 + 0.3 * fposmod(sin(i * 12.9898 + j * 78.233) * 43758.5453, 1.0)
				img.set_pixel(i, j, img.get_pixel(i, j).lerp(Color(0.13, 0.22, 0.12) * grain, 0.72 * w))


## Height lines by marching squares over an n x n grid of heights: pairs of
## points in world metres, the weak ones and the strong ones.
static func contours(hs: PackedFloat32Array, n: int, w: PackedVector2Array, s: PackedVector2Array) -> void:
	var cell := RojanTerrain.SIZE / float(n)
	var at := func(i: int, j: int) -> Vector2: return Vector2((i + 0.5) * cell - RojanTerrain.HALF, (j + 0.5) * cell - RojanTerrain.HALF)
	for j in range(0, n - COARSE, COARSE):
		for i in range(0, n - COARSE, COARSE):
			var a := hs[j * n + i]
			var b := hs[j * n + i + COARSE]
			var c := hs[(j + COARSE) * n + i + COARSE]
			var d := hs[(j + COARSE) * n + i]
			var low := minf(minf(a, b), minf(c, d))
			var high := maxf(maxf(a, b), maxf(c, d))
			var level := ceilf(low / LINE_EVERY) * LINE_EVERY
			while level < high:
				var cut: Array[Vector2] = []
				var pa: Vector2 = at.call(i, j)
				var step := cell * COARSE
				if (a < level) != (b < level):
					cut.append(pa + Vector2(step * (level - a) / (b - a), 0))
				if (b < level) != (c < level):
					cut.append(pa + Vector2(step, step * (level - b) / (c - b)))
				if (d < level) != (c < level):
					cut.append(pa + Vector2(step * (level - d) / (c - d), step))
				if (a < level) != (d < level):
					cut.append(pa + Vector2(0, step * (level - a) / (d - a)))
				var into := s if is_zero_approx(fposmod(level, STRONG_EVERY)) else w
				for k in range(0, cut.size() - 1, 2):
					into.append(cut[k])
					into.append(cut[k + 1])
				level += LINE_EVERY


func _draw() -> void:
	if land == null:
		return
	draw_texture_rect(land, Rect2(Vector2.ONE * -RojanTerrain.HALF, Vector2.ONE * RojanTerrain.SIZE), false)
	if lines and not weak.is_empty():
		draw_multiline(weak, Color(0.16, 0.13, 0.09, 0.3))
		draw_multiline(strong, Color(0.13, 0.1, 0.07, 0.62))
	for s: Array in spots:
		sign_of(self, str(s[0]), s[1], 13.0)
	for f: Array in fields:
		_block(f, Color(0.62, 0.55, 0.27, 0.85))
	for h: Array in houses:
		_block([h[0], (h[1] as Vector2) + Vector2.ONE * 3.0], Color(0.12, 0.1, 0.08, 0.9))
		_block(h, Color(0.8, 0.73, 0.61))


## A well is a ring of water, a camp a low roof, the stones three strokes.
static func sign_of(on: CanvasItem, kind: String, c: Vector2, r: float) -> void:
	match kind:
		"well":
			on.draw_circle(c, r, Color(0.12, 0.1, 0.08, 0.9))
			on.draw_circle(c, r * 0.62, Color(0.45, 0.66, 0.78))
		"camp":
			for e: Array in [[1.25, Color(0.12, 0.1, 0.08, 0.9)], [0.85, Color(0.8, 0.73, 0.61)]]:
				on.draw_colored_polygon(PackedVector2Array([c + Vector2(0, -r * e[0]), c + Vector2(r * e[0], r * 0.7 * e[0]), c + Vector2(-r * e[0], r * 0.7 * e[0])]), e[1])
		"stones":
			for k: float in [-0.75, 0.0, 0.75]:
				var high := r * (1.25 if k == 0.0 else 0.8)
				on.draw_line(c + Vector2(k * r, r * 0.8), c + Vector2(k * r, -high), Color(0.12, 0.1, 0.08, 0.9), r * 0.62)
				on.draw_line(c + Vector2(k * r, r * 0.65), c + Vector2(k * r, -high * 0.85), Color(0.82, 0.8, 0.75), r * 0.3)


func _block(b: Array, col: Color) -> void:
	var x: Transform2D = b[0]
	var e := (b[1] as Vector2) * 0.5
	draw_colored_polygon(PackedVector2Array([x * -e, x * Vector2(e.x, -e.y), x * e, x * Vector2(-e.x, e.y)]), col)


## Every house of the settlements and of the player's land, seen from above.
static func houses_of(rj: Rojan) -> Array:
	var out: Array = []
	for b: Node3D in rj.settlements.buildings:
		var mi := b.get_node_or_null("Mesh") as MeshInstance3D
		var s := mi.get_aabb().size if mi else Vector3(6, 3, 5)
		out.append([_flat(b), Vector2(s.x, s.z)])
	return out


static func _flat(n: Node3D) -> Transform2D:
	return Transform2D(-n.global_rotation.y, Vector2(n.global_position.x, n.global_position.z))


## The crops round the villages: a field's own middle, turn and size.
static func fields_of(rj: Rojan) -> Array:
	var out: Array = []
	for n: Node in rj.settlements.find_children("Fields*", "Node3D", true, false):
		for f: Array in n.get_meta("fields", []):
			out.append([Transform2D(float(f[1]) + PI * 0.5, f[0]), RojanFields.SIZE])
	return out

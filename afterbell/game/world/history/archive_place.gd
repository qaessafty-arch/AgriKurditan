class_name ArchivePlace
extends EraPlace
## The archive between the chapters: a long hall of pale stone and concrete on
## a hill terrace, today. One wall holds the twelve chapters in their order,
## each in a niche with its years; the other side stands open to a strip of
## still water and the mountains. No flags, no trophies: what is on show are
## things people used. It is an invented building (docs/HISTORY.md).

const NICHES := 12
const WIDE := 5.2                        ## a niche, from post to post
const HALF := NICHES * WIDE * 0.5
const DEEP := 13.0
const HIGH := 5.2
const GROUND := 60.0
const STONE := Color(1.0, 0.97, 0.92)

var green: EraGreen


class Hill:
	extends EraLand

	var _n := FastNoiseLite.new()

	func _init() -> void:
		half = 192.0
		cells = 96
		_n.seed = 12
		_n.frequency = 0.0021
		_n.fractal_octaves = 5

	func shape(x: float, z: float) -> float:
		var far := Vector2(x * 0.72, z + 6.0).length()
		var wild := GROUND - 10.0 + _n.get_noise_2d(x, z) * 34.0
		# the valley falls away in front, the ridges stand behind it and at the back
		wild -= smoothstep(30.0, 420.0, z) * 46.0 * (1.0 - smoothstep(900.0, 2600.0, z))
		wild += smoothstep(700.0, 3200.0, Vector2(x, z).length()) * (560.0 + 900.0 * maxf(0.0, _n.get_noise_2d(x * 0.31 + 900.0, z * 0.31)))
		wild += smoothstep(40.0, 260.0, -z) * 46.0
		return maxf(0.5, lerpf(GROUND - 0.12, wild, smoothstep(44.0, 92.0, far)))

	func paint(x: float, z: float) -> Color:
		var s := absf(shape(x + 3.0, z) - shape(x - 3.0, z)) + absf(shape(x, z + 3.0) - shape(x, z - 3.0))
		return Color(0.0, 0.0, smoothstep(3.4, 6.5, s))


func build() -> void:
	name = "Place"
	land = Hill.new()
	add_child(land)
	land.survey()
	await land.build()
	progressed.emit(0.4)
	_hall()
	progressed.emit(0.6)
	_show()
	green = EraGreen.new(land)
	add_child(green)
	green.plant(_trees())
	await green.grass(_grassy, func(p: Vector2) -> bool: return p.length() < 110.0)
	var s := {"dryness": 0.35, "leaves": 1.0}
	land.set_season(s)
	green.set_season(s)
	progressed.emit(0.95)


func floor_at(x: float, z: float) -> float:
	return GROUND if absf(x) < HALF + 6.0 and z > -8.0 and z < 24.0 else land.height(x, z)


func start() -> Vector3:
	return Vector3(-HALF - 2.5, GROUND, 2.6)


## Where chapter `i` (from 0) hangs: the foot of its niche.
static func niche(i: int) -> Vector3:
	return Vector3(-HALF + (i + 0.5) * WIDE, GROUND, -DEEP * 0.5)


func _hall() -> void:
	var m := EraMason.new(self, "Hall", Vector3(0, GROUND, 0))
	var long := HALF * 2.0
	# the floor is one slab, a step above the terrace
	m.box("pale_stone", Vector3(0, -0.25, 8.0), Vector3(long + 14.0, 0.5, 33.0), 0.0, true, STONE * 0.86)
	m.box("concrete", Vector3(0, 0.01, -0.4), Vector3(long + 1.6, 0.06, DEEP - 0.6), 0.0, true, STONE * 0.95)
	# joints: of the floor's slabs, and where the wall was cast in lifts
	for i in 25:
		m.box("pale_stone", Vector3(-HALF + i * long / 24.0, 0.042, -0.4), Vector3(0.012, 0.004, DEEP - 0.6), 0.0, false, STONE * 0.62)
	for z: float in [-4.6, -2.0, 3.2]:
		m.box("pale_stone", Vector3(0, 0.042, z), Vector3(long, 0.004, 0.012), 0.0, false, STONE * 0.62)
	for h: float in [1.3, 2.6, 3.9]:
		for s: float in [-1.0, 1.0]:
			m.box("pale_stone", Vector3(s * (HALF + 0.55), h, -DEEP * 0.5 + 2.9), Vector3(0.506, 0.012, 7.006), 0.0, false, STONE * 0.62)
	for i in 6:
		m.box("pale_stone", Vector3(-HALF - 3.0 + i * (long + 6.0) / 5.0, 0.001, 15.5), Vector3(0.014, 0.004, 17.0), 0.0, false, STONE * 0.62)
	# a dark line runs along it, a mark for each chapter
	m.box("dark", Vector3(0, 0.045, 0.6), Vector3(long, 0.006, 0.05), 0.0, false)
	var back := -DEEP * 0.5
	m.box("concrete", Vector3(0, HIGH * 0.5, back - 1.35), Vector3(long + 1.6, HIGH, 0.5), 0.0, true, STONE)
	for i in NICHES + 1:
		m.box("concrete", Vector3(-HALF + i * WIDE, HIGH * 0.5, back - 0.35), Vector3(0.42, HIGH, 1.7), 0.0, true, STONE)
	for i in NICHES:
		var c := niche(i) - Vector3(0, GROUND, 0)
		m.box("dark", c + Vector3(0, 0.045, 7.1), Vector3(0.05, 0.006, 0.7), 0.0, false)
		m.box("pale_stone", c + Vector3(0, 2.45, -1.0), Vector3(2.9, 2.7, 0.2), 0.0, true, Color(0.30, 0.29, 0.28))
		m.box("pale_stone", c + Vector3(0, 0.45, 0.35), Vector3(1.5, 0.9, 0.7), 0.0, true, STONE * 0.9)
	for s: float in [-1.0, 1.0]:
		m.box("concrete", Vector3(s * (HALF + 0.55), HIGH * 0.5, back + 2.9), Vector3(0.5, HIGH, 7.0), 0.0, true, STONE)
	# the roof, with a slot of sky over the wall
	m.box("concrete", Vector3(0, HIGH + 0.22, 1.5), Vector3(long + 1.6, 0.44, DEEP - 3.4), 0.0, true, STONE * 0.97)
	m.box("concrete", Vector3(0, HIGH + 0.22, back - 0.9), Vector3(long + 1.6, 0.44, 1.5), 0.0, true, STONE * 0.97)
	for i in 14:
		var x := -HALF + i * long / 13.0
		m.box("concrete", Vector3(x, HIGH * 0.5, 5.9), Vector3(0.34, HIGH, 0.6), 0.0, true, STONE)
		m.box("concrete", Vector3(x, HIGH + 0.16, -2.2), Vector3(0.22, 0.28, 5.0), 0.0, false, STONE)
	for i in 4:
		m.box("wood", Vector3(-HALF + (i * 3 + 1.5) * WIDE, 0.44, 1.9), Vector3(3.0, 0.09, 0.5), 0.0, true, Color(0.8, 0.72, 0.62))
		for s: float in [-1.0, 1.0]:
			m.box("concrete", Vector3(-HALF + (i * 3 + 1.5) * WIDE + s * 1.2, 0.2, 1.9), Vector3(0.14, 0.42, 0.42), 0.0, false, STONE)
	# the water, level with the terrace, and its rim
	m.box("dark", Vector3(0, -0.02, 14.0), Vector3(long * 0.72, 0.05, 5.4), 0.0, false)
	for s: float in [-1.0, 1.0]:
		m.box("pale_stone", Vector3(0, 0.12, 14.0 + s * 2.9), Vector3(long * 0.72 + 0.8, 0.28, 0.4), 0.0, true, STONE)
		m.box("pale_stone", Vector3(s * (long * 0.36 + 0.2), 0.12, 14.0), Vector3(0.4, 0.28, 5.4), 0.0, true, STONE)
	# a low wall at the terrace's edge
	m.box("pale_stone", Vector3(0, 0.45, 24.2), Vector3(long + 14.0, 0.9, 0.4), 0.0, true, STONE * 0.9)
	for s: float in [-1.0, 1.0]:
		m.box("pale_stone", Vector3(s * (HALF + 6.8), 0.45, 16.0), Vector3(0.4, 0.9, 16.8), 0.0, true, STONE * 0.9)
	m.done()
	var w := DimdimFort.water_sheet(Vector2(long * 0.36, 2.7))
	w.position = Vector3(0, GROUND + 0.16, 14.0)
	add_child(w)


## The words on the wall, and what lies on the plinths.
func _show() -> void:
	for i in NICHES:
		var r: Array = HistoryBook.ORDER[i]
		var c := niche(i)
		var built := HistoryBook.chapter(r[0]) != null
		_words(str(i + 1), c + Vector3(-1.25, 3.55, -0.88), 90, 0.0032, HORIZONTAL_ALIGNMENT_LEFT, 0.95)
		_words(r[1], c + Vector3(-1.25, 2.95, -0.88), 64, 0.0036, HORIZONTAL_ALIGNMENT_LEFT, 0.95, 2.5)
		_words(r[2], c + Vector3(-1.25, 2.02, -0.88), 48, 0.0034, HORIZONTAL_ALIGNMENT_LEFT, 0.75, 2.5)
		_words(r[3], c + Vector3(-1.25, 1.72, -0.88), 36, 0.0034, HORIZONTAL_ALIGNMENT_LEFT, 0.6, 2.5)
		if not built:
			_words(HistoryBook.waits_for(r[0]), c + Vector3(-1.25, 1.36, -0.88), 30, 0.0034, HORIZONTAL_ALIGNMENT_LEFT, 0.45, 2.5)
	_dimdim(niche(1) + Vector3(0, 0.9, 0.35))
	var a := Vector3(-HALF - 0.80, GROUND, -DEEP * 0.5 + 2.9)
	_words("Twelve chapters of Kurdish history", a + Vector3(-0.02, 2.9, -2.2), 60, 0.0036, HORIZONTAL_ALIGNMENT_LEFT, 0.9, 4.4, -PI * 0.5, Color(0.12, 0.12, 0.12))
	_words("What the sources say, what they disagree on and what was made up for this game is told apart in every chapter.", a + Vector3(-0.02, 2.0, -2.2), 40, 0.0036, HORIZONTAL_ALIGNMENT_LEFT, 0.9, 4.4, -PI * 0.5, Color(0.12, 0.12, 0.12))
	var e := Vector3(HALF + 0.30, GROUND, -DEEP * 0.5 + 2.9)
	_words("The names of most of the people who lived these years were never written down.", e + Vector3(-0.02, 2.6, -2.2), 46, 0.0036, HORIZONTAL_ALIGNMENT_LEFT, 0.9, 4.4, -PI * 0.5, Color(0.12, 0.12, 0.12))


func _words(text: String, at: Vector3, size: int, px: float, side: HorizontalAlignment, strength := 1.0, wide := 0.0, yaw := 0.0, ink := Color(0.86, 0.84, 0.79)) -> Label3D:
	var l := Label3D.new()
	l.text = Lang.words(text)
	l.font = UITheme.STRONG
	l.font_size = size
	l.pixel_size = px
	l.outline_size = 0
	l.modulate = Color(ink, strength)
	l.shaded = true
	l.horizontal_alignment = side
	l.vertical_alignment = VERTICAL_ALIGNMENT_TOP
	l.offset = Vector2.ZERO
	if wide > 0.0:
		l.width = wide / px
		l.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	l.position = at
	l.rotation.y = yaw
	l.visibility_range_end = 45.0
	add_child(l)
	return l


## A model of the hill, one to four hundred, with the water skin beside it.
func _dimdim(at: Vector3) -> void:
	var hill := DimdimLand.new()
	var n := 44
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	var k := 1.0 / 400.0
	var o := Vector2(20.0, 0.0)
	var span := Vector2(500.0, 240.0)
	for j in n:
		for i in n:
			var x := (float(i) / (n - 1) - 0.5) * span.x
			var z := (float(j) / (n - 1) - 0.5) * span.y
			st.add_vertex(Vector3(x, hill.shape(x + o.x, z + o.y) - 20.0, z) * k)
	for j in n - 1:
		for i in n - 1:
			var a := j * n + i
			for v: int in [a, a + 1, a + n, a + 1, a + n + 1, a + n]:
				st.add_index(v)
	st.generate_normals()
	var mi := MeshInstance3D.new()
	mi.name = "HillModel"
	mi.mesh = st.commit()
	mi.material_override = EraThings.paint("pale_stone").duplicate()
	(mi.material_override as StandardMaterial3D).vertex_color_use_as_albedo = false
	(mi.material_override as StandardMaterial3D).cull_mode = BaseMaterial3D.CULL_DISABLED
	mi.position = at + Vector3(0, 0.0, 0)
	mi.visibility_range_end = 40.0
	add_child(mi)
	hill.free()
	var walls := MeshInstance3D.new()
	var g := MeshGather.new()
	for ring: Array in [DimdimFort.MAIN_RING, DimdimFort.LOWER_RING]:
		for i in ring.size():
			var p: Vector2 = ring[i] - o
			var q: Vector2 = ring[(i + 1) % ring.size()] - o
			var y: float = (DimdimFort.MAIN if ring == DimdimFort.MAIN_RING else DimdimFort.LOWER) - 18.0
			g.box(Transform3D(Basis(Vector3.UP, atan2(q.x - p.x, q.y - p.y)), Vector3((p.x + q.x) * 0.5, y, (p.y + q.y) * 0.5) * k), Vector3(3.0, 9.0, p.distance_to(q)) * k, Vector3i.ZERO, EraMason._tinted(24, Color.WHITE))
			g.box(Transform3D(Basis.IDENTITY, Vector3(p.x, y + 1.5, p.y) * k), Vector3(8.0, 13.0, 8.0) * k, Vector3i.ZERO, EraMason._tinted(24, Color.WHITE))
	var wm := ArrayMesh.new()
	g.commit(wm)
	walls.mesh = wm
	walls.material_override = EraThings.paint("bronze")
	walls.position = mi.position
	walls.visibility_range_end = 40.0
	add_child(walls)


func _trees() -> Array:
	var out: Array = []
	var rng := RandomNumberGenerator.new()
	rng.seed = 21
	for i in 9:
		out.append(["oak", Vector3(-HALF + 3.0 + i * (HALF * 2.0 - 6.0) / 8.0, 0, 27.5), rng.randf_range(0.7, 0.95), rng.randf() * TAU])
	for i in 150:
		var p := Vector2(rng.randf_range(-170, 170), rng.randf_range(-170, 170))
		if Vector2(p.x * 0.72, p.y - 6.0).length() < 46.0 or land.slope(p.x, p.y) > 0.75:
			continue
		out.append(["oak" if rng.randf() < 0.5 else "bush", Vector3(p.x, 0, p.y), rng.randf_range(0.7, 1.2), rng.randf() * TAU])
	for t: Array in out:
		t[1].y = land.height(t[1].x, t[1].z)
	return out


func _grassy(p: Vector2) -> float:
	if absf(p.x) < HALF + 8.0 and p.y > -10.0 and p.y < 26.0:
		return 0.0
	return 0.8

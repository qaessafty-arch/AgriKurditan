class_name TrackShapes
extends RefCounted
## The look of the signs RojanTracks lays: hoof, hare and wolf prints drawn
## into a small picture, droppings, a broken twig, hair, dug ground, a bed in
## the grass and the ring round a sign that has been noticed. All made here.

static var _made := {}


static func mesh(kind: String, size: Vector2) -> Mesh:
	if not _made.has(kind):
		match kind:
			"dung": _made[kind] = _dung()
			"twig": _made[kind] = _twig()
			"hair": _made[kind] = _flat(_hair(), size, Color(0.45, 0.36, 0.26))
			"bed": _made[kind] = _flat(_patch(3, 0.5), size, Color(0.30, 0.26, 0.15))
			"dug": _made[kind] = _flat(_patch(8, 0.95), size, Color(0.13, 0.085, 0.05))
			"blood": _made[kind] = _flat(_patch(5, 0.95), size, Color(0.3, 0.025, 0.025))
			_: _made[kind] = _flat(_prints(kind), size, Color(0.1, 0.07, 0.045))
	return _made[kind]


static func ring() -> Mesh:
	if not _made.has("ring"):
		var img := Image.create(64, 64, false, Image.FORMAT_RGBA8)
		for y in 64:
			for x in 64:
				var r := Vector2(x - 31.5, y - 31.5).length() / 32.0
				var a := smoothstep(0.1, 0.0, absf(r - 0.82))
				img.set_pixel(x, y, Color(1, 1, 1, a))
		img.generate_mipmaps()
		var m := _flat(img, Vector2(0.24, 0.24), Color.WHITE) as QuadMesh
		m.orientation = PlaneMesh.FACE_Z
		(m.material as StandardMaterial3D).billboard_mode = BaseMaterial3D.BILLBOARD_ENABLED
		(m.material as StandardMaterial3D).billboard_keep_scale = true
		_made["ring"] = m
	return _made["ring"]


static func _flat(img: Image, size: Vector2, col: Color) -> Mesh:
	var q := QuadMesh.new()
	q.size = size
	q.orientation = PlaneMesh.FACE_Y
	var m := StandardMaterial3D.new()
	m.albedo_texture = ImageTexture.create_from_image(img)
	m.albedo_color = col
	m.vertex_color_use_as_albedo = true
	m.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	m.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED if col == Color.WHITE else BaseMaterial3D.SHADING_MODE_PER_PIXEL
	m.roughness = 1.0
	m.distance_fade_mode = BaseMaterial3D.DISTANCE_FADE_PIXEL_ALPHA
	m.distance_fade_max_distance = 26.0 if col != Color.WHITE else 48.0
	m.distance_fade_min_distance = 34.0 if col != Color.WHITE else 60.0
	m.render_priority = 1 if col == Color.WHITE else 0
	q.material = m
	return q


## Four feet of a walking animal; up in the picture is the way it went.
static func _prints(kind: String) -> Image:
	var w := 64
	var h := 144
	var img := Image.create(w, h, false, Image.FORMAT_RGBA8)
	img.fill(Color(1, 1, 1, 0))
	var spots: Array = []     # [centre, radii]
	match kind:
		"hare":
			# two long hind feet side by side ahead, two round fore feet behind
			spots = [[Vector2(20, 40), Vector2(6, 20)], [Vector2(44, 40), Vector2(6, 20)], [Vector2(31, 92), Vector2(5, 8)], [Vector2(33, 122), Vector2(5, 8)]]
		"wolf":
			for f: Vector2 in [Vector2(20, 34), Vector2(44, 70), Vector2(20, 104)]:
				spots.append([f + Vector2(0, 6), Vector2(8, 7)])
				for k: Vector2 in [Vector2(-8, -4), Vector2(-3, -10), Vector2(4, -10), Vector2(9, -4)]:
					spots.append([f + k, Vector2(3, 4.5)])
		"fox":
			# small, one foot before the other in a line
			for f: Vector2 in [Vector2(30, 26), Vector2(34, 62), Vector2(30, 98), Vector2(34, 132)]:
				spots.append([f + Vector2(0, 5), Vector2(8, 5)])
				for k: Vector2 in [Vector2(-9, -3), Vector2(-4, -8), Vector2(4, -8), Vector2(9, -3)]:
					spots.append([f + k, Vector2(3.5, 4)])
		"bear":
			# a broad pad, five toes in a row and the claws ahead of them
			for f: Vector2 in [Vector2(19, 40), Vector2(45, 108)]:
				spots.append([f + Vector2(0, 8), Vector2(13, 12)])
				for k in 5:
					spots.append([f + Vector2(-12 + k * 6, -8 - 3 * (1.0 - absf(k - 2.0) * 0.5)), Vector2(2.8, 3.4)])
					spots.append([f + Vector2(-12 + k * 6, -18 - 3 * (1.0 - absf(k - 2.0) * 0.5)), Vector2(1.0, 2.6)])
		_:
			# cloven: two slim halves, pointed ahead; a goat's are blunt and
			# spread, a boar's wide with the dewclaws behind
			for f: Vector2 in [Vector2(20, 30), Vector2(44, 62), Vector2(20, 94), Vector2(44, 124)]:
				var wide := 7.0 if kind != "deer" else 5.0
				spots.append([f + Vector2(-wide, 0), Vector2(5 if kind == "boar" else 4, 10 if kind != "deer" else 12)])
				spots.append([f + Vector2(wide, 0), Vector2(5 if kind == "boar" else 4, 10 if kind != "deer" else 12)])
				if kind == "boar":
					spots.append([f + Vector2(-11, 14), Vector2(2.5, 3.5)])
					spots.append([f + Vector2(11, 14), Vector2(2.5, 3.5)])
	for y in h:
		for x in w:
			var a := 0.0
			for s: Array in spots:
				var d := (Vector2(x, y) - (s[0] as Vector2)) / (s[1] as Vector2)
				a = maxf(a, 1.0 - smoothstep(0.7, 1.15, d.length()))
			if a > 0.0:
				img.set_pixel(x, y, Color(1, 1, 1, a * 0.85))
	img.generate_mipmaps()
	return img


## A ragged patch: a bed in the grass, turned earth, a drop of blood.
static func _patch(lobes: int, strong: float) -> Image:
	var n := 96
	var img := Image.create(n, n, false, Image.FORMAT_RGBA8)
	var noise := FastNoiseLite.new()
	noise.seed = lobes
	noise.frequency = 0.07
	for y in n:
		for x in n:
			var d := Vector2(x - n * 0.5, y - n * 0.5) / (n * 0.5)
			var edge := 0.72 + 0.12 * sin(d.angle() * lobes + 1.3) + noise.get_noise_2d(x, y) * 0.35
			var a := (1.0 - smoothstep(edge - 0.22, edge, d.length())) * strong * (0.75 + noise.get_noise_2d(x * 3.0, y * 3.0) * 0.5)
			img.set_pixel(x, y, Color(1, 1, 1, clampf(a, 0.0, 1.0)))
	img.generate_mipmaps()
	return img


static func _hair() -> Image:
	var img := Image.create(64, 64, false, Image.FORMAT_RGBA8)
	img.fill(Color(1, 1, 1, 0))
	var r := RandomNumberGenerator.new()
	r.seed = 4
	for i in 46:
		var p := Vector2(r.randf_range(22, 42), r.randf_range(22, 42))
		var d := Vector2.from_angle(r.randf_range(-0.7, 0.7) + (PI if i % 2 else 0.0))
		for k in 22:
			d = d.rotated(0.05)
			p += d
			if p.x > 1 and p.y > 1 and p.x < 62 and p.y < 62:
				img.set_pixel(int(p.x), int(p.y), Color(1, 1, 1, 0.9))
	img.generate_mipmaps()
	return img


static func _solid(col: Color) -> StandardMaterial3D:
	var m := StandardMaterial3D.new()
	m.albedo_color = col
	m.roughness = 0.95
	m.distance_fade_mode = BaseMaterial3D.DISTANCE_FADE_PIXEL_DITHER
	m.distance_fade_max_distance = 26.0
	m.distance_fade_min_distance = 34.0
	return m


static func _dung() -> Mesh:
	var st := SurfaceTool.new()
	var ball := SphereMesh.new()
	ball.radius = 0.022
	ball.height = 0.05
	ball.radial_segments = 6
	ball.rings = 3
	var r := RandomNumberGenerator.new()
	r.seed = 11
	for i in 14:
		var at := Vector3(r.randf_range(-0.13, 0.13), 0.0, r.randf_range(-0.13, 0.13))
		st.append_from(ball, 0, Transform3D(Basis(Vector3.UP, r.randf() * TAU), at))
	st.set_material(_solid(Color(0.11, 0.075, 0.045)))
	return st.commit()


static func _twig() -> Mesh:
	var st := SurfaceTool.new()
	for piece: Array in [[Vector3(-0.16, 0.0, 0.0), 0.34, 0.2], [Vector3(0.12, 0.03, 0.05), 0.26, -0.7], [Vector3(0.03, 0.02, -0.1), 0.16, 1.3]]:
		var rod := CylinderMesh.new()
		rod.top_radius = 0.007
		rod.bottom_radius = 0.012
		rod.height = piece[1]
		rod.radial_segments = 5
		rod.rings = 0
		st.append_from(rod, 0, Transform3D(Basis(Vector3.UP, piece[2]) * Basis(Vector3.BACK, PI * 0.5), piece[0]))
	st.set_material(_solid(Color(0.4, 0.29, 0.17)))
	return st.commit()

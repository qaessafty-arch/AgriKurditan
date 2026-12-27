class_name FaceKit
extends RefCounted
## Makes a person's head from a PersonLook: the shape (FaceShapes mixed by
## FaceRecipes and the sliders), the skin with its brows, beard and marks
## (shaders/person_skin.gdshader), hair, and hands in the same tone. The head
## can blink, talk and look like everybody else's (PersonFace). Everything comes
## from MakeHuman's CC0 data: assets/characters/faces/SOURCE.txt.

const DIR := "res://assets/characters/faces/"
const SHADER := preload("res://shaders/person_skin.gdshader")
const HAIR_SHADER := preload("res://shaders/person_hair.gdshader")
## [name, picture's or painted hair's key, who has it: 0 both, 1 men, 2 women].
const HAIRS := [["Cropped", "", 1], ["Shaved", "", 1], ["Receding", "", 1], ["Short", "short", 1], ["Curly", "curly", 1],
	["Combed back", "swept", 0], ["Bob, fringe", "fringe", 2], ["Short, neat", "short", 2], ["Tied up", "bun", 0], ["Ponytail", "ponytail", 0],
	["Bob", "bob", 2], ["Braid", "braid", 2], ["Long", "long", 2], ["Cropped", "", 2]]
const HAIR_COLORS := ["16110e", "231811", "35231a", "4a3020", "644024", "7d3b20", "8a6640", "a88552", "57504a", "7a7268", "a0988c", "c4bdb0"]
const TONES := ["e3b696", "dbac87", "d19f7a", "c5916c", "b8835d", "a87350", "946243", "7d5137", "654029", "4d3020"]
const IRIS := ["2a1a10", "3d2716", "583a1f", "77562e", "6b6a38", "4c6a4a", "5c7480", "44617d"]
const IRIS_NAMES := ["Black", "Dark brown", "Brown", "Light brown", "Hazel", "Green", "Grey", "Blue"]
const BROWS := ["straight", "arched", "thick", "thin", "bushy", "sharp", "soft"]
const BEARDS := ["", "stubble", "heavy_stubble", "moustache", "thick_moustache", "moustache_stubble", "goatee", "short_beard", "full_beard", "chin_strap"]
const BEARD_NAMES := ["Clean", "Stubble", "Heavy stubble", "Moustache", "Thick moustache", "Moustache, stubble", "Goatee", "Short beard", "Full beard", "Chin strap"]
const MARKS := ["None", "Freckles", "Scar, cheek", "Scar, brow"]
## Sliders whose shape is slight go further than the others' 0.75.
const STRONG := {"eye_apart": 1.2, "eye_tilt": 1.2, "brow_ridge": 1.1, "nose_length": 1.0, "nose_width": 1.1, "nose_hump": 1.1, "mouth_width": 1.1, "lips": 1.1, "ear_size": 1.2}
## How far [beard, moustache] stand off the skin.
const STAND := {"goatee": [0.45, 0.7], "moustache": [0.0, 0.7], "thick_moustache": [0.0, 1.0], "moustache_stubble": [0.0, 0.75],
	"short_beard": [0.45, 0.6], "full_beard": [1.0, 1.0], "chin_strap": [0.25, 0.0]}
## Worn, plain dyes for the clothes; 0 is the clothes' own.
const DYES := ["", "6b6a4c", "5a5e47", "474b38", "7c7052", "8a7a5e", "a08a63", "5d5341", "56463a", "6b4738", "5b3a34", "4f5a63", "33343a"]
## Headscarves, [cloth, check]: 0 is the clothes' own.
const SCARVES := [[], ["cdc4ae", "2b2a28"], ["c9bfa8", "7a2a24"], ["3b3a36", "8d8574"], ["8f8468", "3a3630"], ["4d5a50", "b9b096"], ["54616e", "c4bba4"]]
const SKINS := ["fresh", "young", "grown", "old"]
## The pictures' size and where the layers lie on them (build_faces.py, rects.json).
const PICTURE := Vector2(768, 1472)
const BEARD_AT := Rect2(40, 332, 728, 1036)
const BROW_AT := Rect2(344, 488, 96, 492)
const MARK_AT := Rect2(352, 484, 216, 484)
## A ready woman's hand's own tone in RojanMen.SKIN (linear).
const HAND := Color(0.546, 0.25, 0.147)
## Short hair is this many thin layers of its strands, one over the other.
const LAYERS := 7
const KEPT := 6      ## heads kept made; more are only made in the fitting room

static var _shapes := {}
static var _heads := {}           ## what shapes a head -> [ArrayMesh, its hair's arrays]
static var _order: Array[String] = []


static func shapes(woman: bool) -> FaceShapes:
	var path := DIR + ("woman.res" if woman else "man.res")
	if not _shapes.has(path):
		_shapes[path] = load(path)
	return _shapes[path]


## The files a look needs, for reading in the background.
static func files(p: PersonLook) -> Array:
	if p.face == 0:
		return []
	var out: Array = [DIR + ("woman.res" if p.woman else "man.res"), DIR + "rough.webp", DIR + _scalp(p), DIR + "marks.webp", DIR + "eyes.webp"]
	var s := _skin_of(p)
	out.append_array([DIR + "skin_%s.webp" % s, DIR + "relief_%s.webp" % s, DIR + "brow_%s.webp" % BROWS[p.brow], DIR + "beard_%s.webp" % _beard(p)])
	return out


## The hairstyles a sex can have, as places in HAIRS.
static func hairs(woman: bool) -> Array[int]:
	var out: Array[int] = []
	for i in HAIRS.size():
		if int(HAIRS[i][2]) == 0 or (int(HAIRS[i][2]) == 2) == woman:
			out.append(i)
	return out


static func _skin_of(p: PersonLook) -> String:
	return "%s_%s" % ["woman" if p.woman else "man", SKINS[0 if p.age < 2 else 1 if p.age < 4 else 2 if p.age < 8 else 3]]


## The hair drawn on the skull: all there is of short hair, and the roots of the
## rest, a little beyond its edge.
static func _scalp(p: PersonLook) -> String:
	var worn := str(HAIRS[p.hair][1])
	if p.woman == 1 and (p.bare == 0 or worn == ""):
		return "scalp_scarf.webp"
	if p.woman == 1 and worn in ["short", "swept"]:
		return "scalp_bun.webp"      # a woman's is longer and hangs over a softer hairline
	if p.bare == 1 and worn != "":
		return "scalp_%s.webp" % worn
	return "scalp_receding.webp" if p.woman == 0 and p.hair == 2 else "scalp.webp"


## How much of the hair has gone light among darker strands.
static func _grey(p: PersonLook) -> float:
	return 1.0 if p.hair_color >= 8 else 0.0


static func _beard(p: PersonLook) -> String:
	return BEARDS[p.beard] if p.beard > 0 else "stubble"


## What shapes the head, apart from its colours.
static func _shape_key(p: PersonLook) -> String:
	return "%d|%d|%d|%d|%d|%d|%s" % [p.woman, p.face, p.age, p.beard, p.bare, p.hair if p.bare else 0, p.shaped]


## The face's points, in decimetres, before they are fitted to the skeleton.
static func points(p: PersonLook) -> PackedVector3Array:
	var s := shapes(p.woman == 1)
	var out := s.base.duplicate()
	var r := FaceRecipes.of(p.woman == 1, p.face)
	var mix: Dictionary = r.get("from", {})
	var other := 0.0
	var old := clampf((p.age - 1) / 9.0, 0.0, 1.0)
	for k: String in ["african", "asian"]:
		var a := float(mix.get(k, 0.0))
		other += a
		out = s.add(out, k + "_young", a * (1.0 - old))
		out = s.add(out, k + "_old", a * old)
	out = s.add(out, "caucasian_young", (1.0 - other) * (1.0 - old))
	out = s.add(out, "caucasian_old", (1.0 - other) * old)
	var amount := {}
	for from: Dictionary in [FaceRecipes.BASE[p.woman], r.shape]:
		for k: String in from:
			amount[k] = float(amount.get(k, 0.0)) + float(from[k])
	for i in PersonLook.SLIDERS.size():
		if p.shaped[i] != 0:
			var k: String = PersonLook.SLIDERS[i]
			amount[k] = float(amount.get(k, 0.0)) + p.shaped[i] / float(PersonLook.REACH) * float(STRONG.get(k, 0.75))
	for k: String in amount:
		if s.shape(k) >= 0:
			out = s.add(out, k, amount[k])
		else:
			out = s.add(out, k + ("+" if amount[k] > 0.0 else "-"), clampf(absf(amount[k]), 0.0, 1.35))
	var stand: Array = STAND.get(BEARDS[p.beard], [0.0, 0.0])
	out = s.add(out, "_beard", stand[0])
	return s.add(out, "_moustache", stand[1])


## [the head with its three movements, the hair's arrays or []].
static func head(p: PersonLook) -> Array:
	var key := _shape_key(p)
	if _heads.has(key):
		return _heads[key]
	var made := _make(p)
	_heads[key] = made
	_order.append(key)
	if _order.size() > KEPT:
		_heads.erase(_order.pop_front())
	return made


static func _make(p: PersonLook) -> Array:
	var s := shapes(p.woman == 1)
	var man := p.woman == 0
	var pts := points(p)
	var eye := s.hang(pts, "eyes")
	# into the game skeleton's rest space: the eyes and the crown decide, as for
	# the other heads (tools/assets/build_heads.py), so headwear fits everybody
	var mid := 0.0
	var front := -INF
	for v in eye:
		mid += v.y
		front = maxf(front, v.z)
	mid /= eye.size()
	var top := -INF
	for v in pts:
		top = maxf(top, v.y)
	var k := clampf((1.782 - 1.656) / (top - mid), 0.098, 0.106)
	var off := Vector3(0.0, 1.656 - mid * k, 0.0745 - front * k)
	var blink := s.shape("_blink")
	var talk := s.shape("_talk")
	var lids := _moved(s, blink, pts.size())
	var mouth := _moved(s, talk, pts.size())
	for i in pts.size():
		pts[i] = _collar(pts[i] * k + off, man)
	# one normal a point, so the picture's seams do not show
	var normal := PackedVector3Array()
	normal.resize(pts.size())
	var use := s.index if p.bare == 1 else s.index.slice(0, s.covered)
	for t in range(0, s.index.size(), 3):
		var a := s.v_point[s.index[t]]
		var b := s.v_point[s.index[t + 1]]
		var c := s.v_point[s.index[t + 2]]
		var n := (pts[b] - pts[a]).cross(pts[c] - pts[a])
		normal[a] += n
		normal[b] += n
		normal[c] += n
	var count := s.v_point.size()
	var v := PackedVector3Array()
	var nn := PackedVector3Array()
	var uv := s.v_uv.duplicate()
	var w := PackedVector2Array()
	var open := PackedVector3Array()
	var shut := PackedVector3Array()
	v.resize(count)
	nn.resize(count)
	w.resize(count)
	open.resize(count)
	shut.resize(count)
	for i in count:
		var q := s.v_point[i]
		w[i] = s.weights[q]
		v[i] = pts[q] + (RojanMen._lift(w[i]) if man else Vector3.ZERO)
		nn[i] = normal[q].normalized()
		shut[i] = v[i] + lids[q] * k
		open[i] = v[i] + mouth[q] * k
	var idx := PackedInt32Array()
	for t in range(0, use.size(), 3):      # the engine's front is the other way round
		idx.append_array([use[t], use[t + 2], use[t + 1]])
	# the mouth is closed in the dark a little way in
	var inn := Vector3.ZERO
	var deep := Vector3.ZERO
	for i in s.lip:
		inn += v[i]
		deep += open[i]
	inn = inn / s.lip.size() - Vector3(0.0, 0.0, 0.016)
	deep = deep / s.lip.size() - Vector3(0.0, 0.0, 0.016)
	for i in range(0, s.lip.size(), 2):
		idx.append_array([s.lip[i], v.size(), s.lip[i + 1]])
	v.append(inn)
	open.append(deep)
	shut.append(inn)
	nn.append(Vector3.BACK)
	uv.append(Vector2(4.0, 4.0))
	w.append(Vector2(1.0, 0.0))
	var aside := v.duplicate()
	# the eyes, each turning about its own middle
	var from := v.size()
	var e: Dictionary = s.worn.eyes
	var up := RojanMen._lift(Vector2(1.0, 0.0)) if man else Vector3.ZERO
	var box := [AABB(), AABB()]
	for j in 2:
		var first := true
		for q in eye:
			if (q.x > 0.0) == (j == 1):
				box[j] = AABB(q, Vector3.ZERO) if first else (box[j] as AABB).expand(q)
				first = false
	var turn := Basis(Vector3.UP, deg_to_rad(14.0))
	var eix: PackedInt32Array = e.ix
	for t in range(0, eix.size(), 3):
		idx.append_array([from + eix[t], from + eix[t + 2], from + eix[t + 1]])
	var euv: PackedVector2Array = e.uv
	for i in eye.size():
		var m: Vector3 = (box[int(eye[i].x > 0.0)] as AABB).get_center()
		var at := eye[i] * k + off + up
		v.append(at)
		open.append(at)
		shut.append(at)
		aside.append((m + turn * (eye[i] - m)) * k + off + up)
		nn.append((eye[i] - Vector3(m.x, m.y, m.z - 0.02)).normalized())
		uv.append(euv[i] + Vector2(2.0, 0.0))
		w.append(Vector2(1.0, 0.0))
	var kind := str(HAIRS[p.hair][1]) if p.bare == 1 else ""
	if s.grown.has(kind):
		return [_mesh(v, nn, uv, w, idx, [shut, open, aside]), _grown(s, kind, v, nn, w, k, off + up)]
	return [_mesh(v, nn, uv, w, idx, [shut, open, aside]), _hair(s, p, points(p) if p.bare == 1 else PackedVector3Array(), k, off + up)]


## A shape spread over all points.
static func _moved(s: FaceShapes, i: int, n: int) -> PackedVector3Array:
	var out := PackedVector3Array()
	out.resize(n)
	var idx := s.at[i]
	var d := s.by[i]
	for j in idx.size():
		out[idx[j]] = d[j]
	return out


## The foot of the neck goes in behind the collar.
static func _collar(v: Vector3, man: bool) -> Vector3:
	if man and v.y > 1.49 and v.y < 1.56:
		# a man's shoulders begin where the neck is cut: no corner of them may
		# stand out over the collar
		var side := remap(v.y, 1.49, 1.51, 0.064, 0.068) if v.y < 1.51 else remap(v.y, 1.51, 1.54, 0.068, 0.072) if v.y < 1.54 else remap(v.y, 1.54, 1.56, 0.072, 0.090)
		if absf(v.x) > side:
			var in_ := side / absf(v.x)
			v.x *= in_
			v.z = (v.z + 0.036) * in_ - 0.036
	if v.y > 1.53:
		return v
	var a := Vector2(v.x, v.z + 0.036)
	var most := 0.058
	if v.y > 1.505:
		most = remap(v.y, 1.505, 1.525, 0.070, 0.14)
	elif v.y > 1.49:
		most = remap(v.y, 1.49, 1.505, 0.064, 0.070)
	elif v.y > 1.46:
		most = remap(v.y, 1.46, 1.49, 0.058, 0.064)
	var r := a.length()
	if r > most:
		a *= most / r
	v.x = a.x
	v.z = a.y - 0.036
	if not man:
		v.z -= 0.03 * clampf((1.462 - v.y) / 0.03, 0.0, 1.0) * clampf((v.z + 0.03) / 0.04, 0.0, 1.0)
	return v


static func _mesh(v: PackedVector3Array, n: PackedVector3Array, uv: PackedVector2Array, w: PackedVector2Array, idx: PackedInt32Array, moves: Array) -> ArrayMesh:
	var a := []
	a.resize(Mesh.ARRAY_MAX)
	a[Mesh.ARRAY_VERTEX] = v
	a[Mesh.ARRAY_NORMAL] = n
	a[Mesh.ARRAY_TEX_UV] = uv
	a[Mesh.ARRAY_INDEX] = idx
	var st := SurfaceTool.new()
	st.create_from_arrays(a)
	st.generate_tangents()
	var tangent: PackedFloat32Array = st.commit_to_arrays()[Mesh.ARRAY_TANGENT]
	for i in uv.size():
		if uv[i].x > 1.9:      # nothing to lie along: any direction, but a direction
			tangent[i * 4] = 1.0
			tangent[i * 4 + 1] = 0.0
			tangent[i * 4 + 2] = 0.0
			tangent[i * 4 + 3] = 1.0
	a[Mesh.ARRAY_TANGENT] = tangent
	var bones := PackedInt32Array()
	var weights := PackedFloat32Array()
	for q in w:
		bones.append_array([0, 1, 2, 0])
		weights.append_array([q.x, q.y, maxf(0.0, 1.0 - q.x - q.y), 0.0])
	a[Mesh.ARRAY_BONES] = bones
	a[Mesh.ARRAY_WEIGHTS] = weights
	var m := ArrayMesh.new()
	m.blend_shape_mode = Mesh.BLEND_SHAPE_MODE_NORMALIZED
	var to := []
	for i in 3:
		m.add_blend_shape(["blink", "talk", "look"][i])
		var b := []
		b.resize(Mesh.ARRAY_MAX)
		b[Mesh.ARRAY_VERTEX] = moves[i]
		b[Mesh.ARRAY_NORMAL] = n
		b[Mesh.ARRAY_TANGENT] = tangent
		to.append(b)
	m.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, a, to)
	return m


## Short hair, grown from the skin itself so its edge is the hairline: layers of
## the picture of its strands, of which each keeps only those that reach it.
static func _grown(s: FaceShapes, kind: String, skin_v: PackedVector3Array, skin_n: PackedVector3Array, skin_w: PackedVector2Array, k: float, off: Vector3) -> Array:
	var depth: PackedFloat32Array = s.grown[kind]
	var place := PackedInt32Array()      # a skin vertex's own number in the hair
	place.resize(depth.size())
	place.fill(-1)
	var used := PackedInt32Array()
	var tri := PackedInt32Array()
	for t in range(0, s.index.size(), 3):
		if maxf(depth[s.index[t]], maxf(depth[s.index[t + 1]], depth[s.index[t + 2]])) < 0.004:
			continue
		for q: int in [s.index[t], s.index[t + 2], s.index[t + 1]]:
			if place[q] < 0:
				place[q] = used.size()
				used.append(q)
			tri.append(place[q])
	var crown := off + Vector3(0.005, 0.0, -0.045)
	for i in used:
		crown.y = maxf(crown.y, skin_v[i].y)
	var v := PackedVector3Array()
	var n := PackedVector3Array()
	var uv := PackedVector2Array()
	var level := PackedColorArray()
	var bones := PackedInt32Array()
	var weights := PackedFloat32Array()
	var idx := PackedInt32Array()
	for layer in LAYERS:
		var h := (layer + 1.0) / LAYERS
		var from := v.size()
		for i in used:
			var up := skin_n[i]
			var along := skin_v[i] - crown      # combed from the crown, or back
			if kind == "swept":
				along = Vector3(0.0, 0.15, -1.0)
			along = (along - up * along.dot(up)).limit_length(0.06) / 0.06
			var high := depth[i] * k * h
			v.append(skin_v[i] + up * high + along * high * h * 0.7)
			n.append((up + along * 0.25).normalized())
			uv.append(s.v_uv[i])
			level.append(Color(h, h, h))
			bones.append_array([0, 1, 2, 0])
			weights.append_array([skin_w[i].x, skin_w[i].y, maxf(0.0, 1.0 - skin_w[i].x - skin_w[i].y), 0.0])
		for i in tri:
			idx.append(from + i)
	var a := []
	a.resize(Mesh.ARRAY_MAX)
	a[Mesh.ARRAY_VERTEX] = v
	a[Mesh.ARRAY_NORMAL] = n
	a[Mesh.ARRAY_TEX_UV] = uv
	a[Mesh.ARRAY_COLOR] = level
	a[Mesh.ARRAY_INDEX] = idx
	a[Mesh.ARRAY_BONES] = bones
	a[Mesh.ARRAY_WEIGHTS] = weights
	return a


## The hair on a bare head, hanging from the skull's points.
static func _hair(s: FaceShapes, p: PersonLook, pts: PackedVector3Array, k: float, off: Vector3) -> Array:
	var kind := str(HAIRS[p.hair][1])
	if p.bare == 0 or kind == "" or not s.worn.has(kind):
		return []
	var v := s.hang(pts, kind)
	var e: Dictionary = s.worn[kind]
	var ix: PackedInt32Array = e.ix
	var n := PackedVector3Array()
	n.resize(v.size())
	var idx := PackedInt32Array()
	for i in v.size():
		v[i] = v[i] * k + off
	for t in range(0, ix.size(), 3):
		var f := (v[ix[t + 1]] - v[ix[t]]).cross(v[ix[t + 2]] - v[ix[t]])
		for q in 3:
			n[ix[t + q]] += f
		idx.append_array([ix[t], ix[t + 2], ix[t + 1]])
	var middle := Vector3(0.0, 1.66 + (RojanMen.moved("Head").y if p.woman == 0 else 0.0), -0.02)
	for i in n.size():
		# mostly outwards, so strands beside each other are lit alike
		var out := (v[i] - middle).normalized()
		n[i] = ((n[i].normalized() if n[i].length_squared() > 0.0 else out) + out * 0.8).normalized()
	var bones := PackedInt32Array()
	bones.resize(v.size() * 4)
	var weights := PackedFloat32Array()
	weights.resize(v.size() * 4)
	for i in v.size():
		weights[i * 4] = 1.0
	var a := []
	a.resize(Mesh.ARRAY_MAX)
	a[Mesh.ARRAY_VERTEX] = v
	a[Mesh.ARRAY_NORMAL] = n
	a[Mesh.ARRAY_TEX_UV] = e.uv
	a[Mesh.ARRAY_INDEX] = idx
	a[Mesh.ARRAY_BONES] = bones
	a[Mesh.ARRAY_WEIGHTS] = weights
	return a


static func _at(r: Rect2) -> Vector4:
	return Vector4(r.position.x / PICTURE.x, r.position.y / PICTURE.y, PICTURE.x / r.size.x, PICTURE.y / r.size.y)


## The skin of `p`, new or put into `m`.
static func skin(p: PersonLook, m: ShaderMaterial = null) -> ShaderMaterial:
	if m == null:
		m = ShaderMaterial.new()
		m.shader = SHADER
		for t in ["rough", "marks", "eyes"]:
			m.set_shader_parameter(t, load(DIR + t + ".webp"))
		m.set_shader_parameter("beard_rect", _at(BEARD_AT))
		m.set_shader_parameter("brow_rect", _at(BROW_AT))
		m.set_shader_parameter("mark_rect", _at(MARK_AT))
	var s := _skin_of(p)
	m.set_shader_parameter("skin", load(DIR + "skin_%s.webp" % s))
	m.set_shader_parameter("relief", load(DIR + "relief_%s.webp" % s))
	m.set_shader_parameter("brow", load(DIR + "brow_%s.webp" % BROWS[p.brow]))
	m.set_shader_parameter("beard", load(DIR + "beard_%s.webp" % _beard(p)))
	m.set_shader_parameter("beard_on", 1.0 if p.beard > 0 else 0.0)
	m.set_shader_parameter("tone", Color(str(TONES[p.tone])))
	m.set_shader_parameter("hair", Color(str(HAIR_COLORS[p.hair_color])))
	m.set_shader_parameter("iris", Color(str(IRIS[p.eyes])))
	m.set_shader_parameter("mark_on", Vector3(float(p.mark == 1), float(p.mark == 2), float(p.mark == 3)))
	m.set_shader_parameter("grey", _grey(p))
	m.set_shader_parameter("scalp", load(DIR + _scalp(p)))
	m.set_shader_parameter("scalp_on", 0.45 if p.woman == 0 and p.hair == 1 else 1.0)
	return m


static func hands_skin(p: PersonLook) -> StandardMaterial3D:
	var m := RojanMen.skin_material().duplicate() as StandardMaterial3D
	var t := Color(str(TONES[p.tone])).srgb_to_linear()
	m.albedo_color = Color(t.r / HAND.r, t.g / HAND.g, t.b / HAND.b).linear_to_srgb() * Color(0.97, 0.97, 0.97)
	return m


static func hair_material(p: PersonLook) -> ShaderMaterial:
	var m := ShaderMaterial.new()
	m.shader = HAIR_SHADER
	var kind := str(HAIRS[p.hair][1])
	var is_grown := shapes(p.woman == 1).grown.has(kind)
	m.set_shader_parameter("strands", load(DIR + ("scalp_%s.webp" if is_grown else "hair_%s.webp") % kind))
	m.set_shader_parameter("grown", is_grown)
	m.set_shader_parameter("hair", Color(str(HAIR_COLORS[p.hair_color])))
	m.set_shader_parameter("grey", _grey(p))
	return m


## Swaps the base body for this person's head, hair and hands.
static func wear(sk: Skeleton3D, p: PersonLook) -> void:
	for part in ["Eyes", "Eyebrows", "Superhero_Female"]:
		var own := sk.get_node_or_null(part)
		if own:
			sk.remove_child(own)
			own.free()
	wear_hands(sk, p)
	add_head(sk, p)
	add_hair(sk, p)


## Their hands, in the tone of the face.
static func wear_hands(sk: Skeleton3D, p: PersonLook) -> void:
	var had := sk.get_node_or_null("Hands")
	if had:
		sk.remove_child(had)
		had.free()
	if p.woman == 0:
		var t := Color(str(TONES[p.tone])).srgb_to_linear()
		RealMen.hands(sk, Vector3(t.r, t.g, t.b) / RealMen.SKIN)
	else:
		var cell := 1.0 / RojanMen.NAMES.size()
		var own := Rect2(0.0, RojanMen.HEADS_SHARE, cell, 1.0 - RojanMen.HEADS_SHARE)
		PeopleKit.hands(sk, own, Rect2(4 * cell, own.position.y, cell, own.size.y), true, hands_skin(p))


static func add_head(sk: Skeleton3D, p: PersonLook, with: Material = null) -> MeshInstance3D:
	var mi := MeshInstance3D.new()
	mi.name = "Man"
	mi.mesh = head(p)[0]
	mi.set_surface_override_material(0, with if with else skin(p))
	_bind(sk, mi, RojanMen.BONES)
	return mi


static func add_hair(sk: Skeleton3D, p: PersonLook) -> MeshInstance3D:
	var a: Array = head(p)[1]
	if a.is_empty():
		return null
	var m := ArrayMesh.new()
	m.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, a)
	m.surface_set_material(0, hair_material(p))
	var mi := MeshInstance3D.new()
	mi.name = "Hair"
	mi.mesh = m
	_bind(sk, mi, RojanMen.BONES)
	return mi


static func _bind(sk: Skeleton3D, mi: MeshInstance3D, bones: Array) -> void:
	var s := Skin.new()
	for b: String in bones:
		s.add_named_bind(b, sk.get_bone_global_rest(sk.find_bone(b)).affine_inverse())
	mi.skin = s
	sk.add_child(mi)
	mi.skeleton = NodePath("..")


## The clothes' dyes with this person's own colours over them.
static func dyed(own: Array, p: PersonLook) -> Array:
	var out := own.duplicate()
	for e: Array in [[0, p.jacket], [1, p.trousers], [2, p.sash]]:
		if int(e[1]) > 0:
			out[e[0]] = DYES[e[1]]
	if p.scarf > 0:
		out[3] = SCARVES[p.scarf][0]
		out[4] = SCARVES[p.scarf][1]
	return out

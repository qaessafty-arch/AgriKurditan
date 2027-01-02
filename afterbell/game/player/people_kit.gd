class_name PeopleKit
extends RefCounted
## The bodies and clothes of Rojan's people (assets/characters/people, made
## by tools/assets/build_people.py): a man's and a woman's build on the game
## skeleton,
## draped cloth, boots, belts, chest rig, pack and headwear, as parts that
## share one cloth material. FieldClothes chooses and dyes them.

const DIR := "res://assets/characters/people/"
const SCENE := DIR + "people.glb"
const TEXTURES := ["T_People_Shade.png", "T_People_Normal.png", "T_People_ORM.png", "T_Weave.png", "T_Weave_Normal.png"]
## What a part's own colour channel says about a spot: 0 takes the dye.
const FIXED := {1: Color("3a2c21"), 2: Color("57472f"), 3: Color("8f8a80"), 4: Color("2b2826")}
## A plain spot of the shared texture, for pieces made in code.
const PLAIN := Vector2(0.575, 0.045)

static var _parts := {}         ## name -> [arrays, skin]
static var _cloth: StandardMaterial3D


static func files() -> Array:
	var out: Array = [SCENE]
	for t: String in TEXTURES:
		out.append(DIR + t)
	return out


## Cloth, leather and metal in one material: dyes come from the vertices,
## folds, seams and wear from the baked maps, the weave from a close tile.
static func cloth_material() -> StandardMaterial3D:
	if _cloth:
		return _cloth
	var m := StandardMaterial3D.new()
	m.vertex_color_use_as_albedo = true
	m.vertex_color_is_srgb = true
	m.albedo_texture = load(DIR + TEXTURES[0])
	m.albedo_color = Color(1.25, 1.25, 1.25)      # the shade map keeps room above plain cloth
	m.normal_enabled = true
	m.normal_texture = load(DIR + TEXTURES[1])
	m.normal_scale = 1.6      # folds read at arm's length, not only in close-up
	var orm: Texture2D = load(DIR + TEXTURES[2])
	m.ao_enabled = true
	m.ao_texture = orm
	m.ao_texture_channel = BaseMaterial3D.TEXTURE_CHANNEL_RED
	m.roughness_texture = orm
	m.roughness_texture_channel = BaseMaterial3D.TEXTURE_CHANNEL_GREEN
	m.metallic = 1.0
	m.metallic_texture = orm
	m.metallic_texture_channel = BaseMaterial3D.TEXTURE_CHANNEL_BLUE
	m.metallic_specular = 0.3
	m.detail_enabled = true
	m.detail_uv_layer = BaseMaterial3D.DETAIL_UV_2
	m.detail_blend_mode = BaseMaterial3D.BLEND_MODE_MUL
	m.detail_albedo = load(DIR + TEXTURES[3])
	m.detail_normal = load(DIR + TEXTURES[4])
	_cloth = m
	WetThings.add(m, 0.36, 0.72)
	return m


static func _load() -> void:
	var root := (load(SCENE) as PackedScene).instantiate()
	for m: MeshInstance3D in root.find_children("*", "MeshInstance3D", true, false):
		_parts[String(m.name)] = [m.mesh.surface_get_arrays(0), m.skin]
	root.free()


static func has(part: String) -> bool:
	if _parts.is_empty():
		_load()
	return _parts.has(part)


## The part's arrays, to be changed freely.
static func arrays(part: String) -> Array:
	return (_parts[part][0] as Array).duplicate() if has(part) else []


## Hangs `part` on the skeleton, dyed. `second` colours a check or stripe;
## `sleeve` the arms of a jacket worn as a waistcoat over a shirt; below
## `cut_at` (m) nothing is drawn: a jacket tucked in under the sash.
static func put(sk: Skeleton3D, part: String, dye := Color.WHITE, second := Color.WHITE, sleeve := Color.TRANSPARENT, cut_at := 0.0) -> MeshInstance3D:
	var a := arrays(part)
	if a.is_empty():
		return null
	var v: PackedVector3Array = a[Mesh.ARRAY_VERTEX]
	var c: PackedColorArray = a[Mesh.ARRAY_COLOR]
	var out := PackedColorArray()
	out.resize(c.size())
	for i in c.size():
		var kind := roundi(c[i].b * 8.0)
		var col: Color = FIXED[kind] if FIXED.has(kind) else dye.lerp(second, c[i].g)
		if sleeve.a > 0.0 and absf(v[i].x) > 0.178 + (0.0 if part.begins_with("W_") else RojanMen.moved("upperarm_l").x):
			col = sleeve
		var shade := c[i].r
		col = worn(v[i], col) if kind == 0 else col
		out[i] = Color(col.r * shade, col.g * shade, col.b * shade, 1.0)
	a[Mesh.ARRAY_COLOR] = out
	if cut_at > 0.0:
		var kept := PackedInt32Array()
		var idx: PackedInt32Array = a[Mesh.ARRAY_INDEX]
		for t in range(0, idx.size(), 3):
			if maxf(v[idx[t]].y, maxf(v[idx[t + 1]].y, v[idx[t + 2]].y)) > cut_at:
				kept.append_array([idx[t], idx[t + 1], idx[t + 2]])
		a[Mesh.ARRAY_INDEX] = kept
	var skin: Skin = _parts[part][1]
	if not RojanMen.is_man(sk) and not part.begins_with("W_"):
		_lower(a, skin)      # a scarf or a cap both wear, made for a man's height
		if RojanMen.is_real(sk) and part != "Pack":
			_settle(a)
		skin = _parts["W_Jacket"][1]
	return hang(sk, part, a, skin, cloth_material())


const SCARF_AT := Vector3(0.0, 1.67, -0.03)
const SCARF_BY := Vector3(0.94, 0.86, 0.95)


## A man's part brought to where the library's own joints, a woman's, are.
static func _lower(a: Array, skin: Skin) -> void:
	var v: PackedVector3Array = a[Mesh.ARRAY_VERTEX].duplicate()      # the part itself is shared by everybody
	var b: PackedInt32Array = a[Mesh.ARRAY_BONES]
	var w: PackedFloat32Array = a[Mesh.ARRAY_WEIGHTS]
	var each := b.size() / v.size()
	for i in v.size():
		for k in range(i * each, (i + 1) * each):
			if w[k] > 0.0:
				v[i] -= RojanMen.moved(skin.get_bind_name(b[k])) * w[k]
	a[Mesh.ARRAY_VERTEX] = v


## A scarf drawn down over her hair, and closer to it.
static func _settle(a: Array) -> void:
	var v: PackedVector3Array = a[Mesh.ARRAY_VERTEX]
	for i in v.size():
		var up := smoothstep(1.52, 1.62, v[i].y)      # what hangs down behind stays long
		v[i] = v[i].lerp(SCARF_AT + (v[i] - SCARF_AT) * SCARF_BY, up) + Vector3(0.0, -0.026, 0.004) * up
	a[Mesh.ARRAY_VERTEX] = v


static func hang(sk: Skeleton3D, part: String, a: Array, skin: Skin, mat: Material) -> MeshInstance3D:
	var m := ArrayMesh.new()
	m.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, a)
	m.surface_set_material(0, mat)
	var mi := MeshInstance3D.new()
	mi.name = part
	mi.mesh = m
	mi.skin = skin
	sk.add_child(mi)
	mi.skeleton = NodePath("..")
	return mi


## Dust from the road at the hem, and dye that has faded unevenly.
static func worn(p: Vector3, col: Color, kneels := true) -> Color:
	var c := col * (0.95 + 0.07 * sin(p.x * 17.0 + p.y * 11.0) * sin(p.z * 19.0 - p.y * 9.0))
	# bleached by the sun on the shoulders, darker with sweat down the back
	var up := smoothstep(1.36, 1.5, p.y)
	c = c.lerp(Color(c.r * 1.16 + 0.03, c.g * 1.15 + 0.028, c.b * 1.12 + 0.02), up)
	var back := (1.0 - smoothstep(0.05, 0.13, absf(p.x))) * smoothstep(-0.02, -0.1, p.z) * smoothstep(1.06, 1.2, p.y) * (1.0 - smoothstep(1.3, 1.42, p.y))
	c = c.darkened(0.2 * back)
	# the knees and the seat have knelt and sat on the ground
	var knee := exp(-pow((p.y - 0.5) / 0.07, 2.0)) * smoothstep(-0.02, 0.05, p.z)
	var seat := exp(-pow((p.y - 0.86) / 0.07, 2.0)) * smoothstep(-0.03, -0.11, p.z)
	c = c.lerp(Color("8b7a60"), 0.3 * maxf(knee, seat) if kneels else 0.0)
	return c.lerp(Color("8b7a60"), 0.45 * (1.0 - smoothstep(0.02, 0.42, p.y)))


## A part as it is cut for a woman, where that differs ("W_" in the file).
static func womans(part: String) -> String:
	return "W_" + part if has("W_" + part) else part


## Bare hands. The mesh is made for the piece `from` of the shared skin
## texture; `at` is where this person's hands are in theirs (parts of its size).
static func hands(sk: Skeleton3D, from: Rect2, at: Rect2, woman: bool, skin_material: Material) -> MeshInstance3D:
	var part := womans("Hands") if woman else "Hands"
	var a := arrays(part)
	if a.is_empty():
		return null
	var uv: PackedVector2Array = a[Mesh.ARRAY_TEX_UV].duplicate()
	for i in uv.size():
		uv[i] = at.position + (uv[i] - from.position) / from.size * at.size
	a[Mesh.ARRAY_TEX_UV] = uv
	a[Mesh.ARRAY_TEX_UV2] = null
	a[Mesh.ARRAY_COLOR] = null
	return hang(sk, "Hands", a, _parts[part][1], skin_material)

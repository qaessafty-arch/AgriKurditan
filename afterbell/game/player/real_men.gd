class_name RealMen
extends RefCounted
## Rojan's people. The men: ten photographed heads, hands and work clothes from the
## Microsoft Rocketbox Avatar Library (MIT), on the game's skeleton, with full
## gathered trousers and a sash made for this game
## (assets/characters/real, tools/assets/real_men/build_real_men.py).
## Cloth, leather, pouches and hands share one picture and take their colours
## from the vertices, each head has its own: a man is two draws.
## The women (parts named "W_", build_real_women.py) have three heads, hands and
## a blouse from the same library, and a long gathered dress made for them.
## FieldClothes says who wears what.

const DIR := "res://assets/characters/real/"
const SCENE := DIR + "real_men.glb"
const WOMENS := DIR + "real_women.glb"
## Who there is, and the tone of their hands beside the picture's (linear).
const TONES := {
	"hero": Vector3(1.000, 1.000, 1.000),
	"bearded": Vector3(0.990, 1.027, 1.000),
	"young": Vector3(0.892, 0.933, 1.082),
	"adult": Vector3(0.902, 0.809, 0.721),
	"elder": Vector3(1.094, 0.921, 0.952),
	"herder": Vector3(0.901, 0.950, 0.952),
	"driver": Vector3(0.687, 0.564, 0.383),
	"mason": Vector3(0.980, 0.933, 0.775),
	"smith": Vector3(0.660, 0.564, 0.426),
	"grandfather": Vector3(0.931, 0.809, 0.846),
}
const WOMENS_TONES := {
	"woman": Vector3(1.000, 1.000, 1.000),
	"matron": Vector3(0.990, 0.986, 0.951),
	"widow": Vector3(0.824, 0.739, 0.663),
}
## The skin the hands' picture has (linear).
const SKIN := Vector3(0.7379, 0.3663, 0.2423)
const WOMENS_SKIN := Vector3(0.7011, 0.3663, 0.2307)
## Undyed cloth is stored this grey (sRGB 0.62), so a dye can make it lighter as
## well as darker; parts in their own colours get it as their dye.
const GREY := 0.342
const OWN_COLOR := Color(0.62, 0.62, 0.62)
const WEBBING := Color("5b523c")
const POUCHES := Color("6a5f45")

static var _parts := {}         ## name -> [arrays, skin, mesh]
static var _cloth := {}         ## sheet -> material
static var _faces := {}
static var _heads := {}


static func files() -> Array:
	var out: Array = [SCENE, WOMENS]
	for of: String in ["T_Cloth", "T_ClothW"] + (TONES.keys() + WOMENS_TONES.keys()).map(func(w: String) -> String: return "T_Head_" + w):
		for map in ["", "_Normal", "_Rough"]:
			out.append(DIR + of + map + ".webp")
	return out


static func has(who: String) -> bool:
	return TONES.has(who) or WOMENS_TONES.has(who)


static func is_woman(who: String) -> bool:
	return WOMENS_TONES.has(who)


static func _material(of: String) -> StandardMaterial3D:
	var m := StandardMaterial3D.new()
	m.albedo_texture = load(DIR + of + ".webp")
	m.normal_enabled = true
	m.normal_texture = load(DIR + of + "_Normal.webp")
	m.roughness_texture = load(DIR + of + "_Rough.webp")
	return m


static func cloth_material(womans := false) -> StandardMaterial3D:
	var sheet := "T_ClothW" if womans else "T_Cloth"
	if not _cloth.has(sheet):
		var m := _material(sheet)
		m.vertex_color_use_as_albedo = true
		m.vertex_color_is_srgb = true
		var up := Color(1.0 / GREY, 1.0 / GREY, 1.0 / GREY).linear_to_srgb()
		m.albedo_color = Color(up.r, up.g, up.b)
		m.normal_scale = 1.2
		m.metallic_specular = 0.3
		WetThings.add(m, 0.36, 0.72)
		_cloth[sheet] = m
	return _cloth[sheet]


static func face_material(who: String) -> StandardMaterial3D:
	if not _faces.has(who):
		var m := _material("T_Head_" + who)
		m.metallic_specular = 0.4
		WetThings.add(m, 0.05, 0.62)
		_faces[who] = m
	return _faces[who]


static func _load() -> void:
	for scene: String in [SCENE, WOMENS]:
		var root := (load(scene) as PackedScene).instantiate()
		for m: MeshInstance3D in root.find_children("*", "MeshInstance3D", true, false):
			_parts[String(m.name)] = [ClothShape.shaped(String(m.name).trim_prefix("W_"), m.mesh.surface_get_arrays(0)), m.skin, m.mesh]
		root.free()


static func has_part(part: String) -> bool:
	if _parts.is_empty():
		_load()
	return _parts.has(part)


## A part's arrays, to be changed freely, and the skin it hangs by.
static func arrays(part: String) -> Array:
	return (_parts[part][0] as Array).duplicate() if has_part(part) else []


static func skin_of(part: String) -> Skin:
	return _parts[part][1] if has_part(part) else null


## Hangs `part` on a man's skeleton. `dye` is its colour as seen; `sleeve` the
## arms' under a waistcoat; `clean` keeps road dust off (skin, leather).
static func put(sk: Skeleton3D, part: String, dye := OWN_COLOR, sleeve := Color.TRANSPARENT, clean := false) -> MeshInstance3D:
	var a := arrays(part)
	if a.is_empty():
		return null
	var v: PackedVector3Array = a[Mesh.ARRAY_VERTEX]
	var arm: Variant = a[Mesh.ARRAY_COLOR]
	var out := PackedColorArray()
	out.resize(v.size())
	for i in v.size():
		var col := dye
		if sleeve.a > 0.0 and arm != null and (arm as PackedColorArray)[i].r > 0.5:
			col = sleeve
		out[i] = (col if clean else PeopleKit.worn(v[i], col, part != "W_Dress")) * ClothShape.shade(part.trim_prefix("W_"), v[i])
		out[i].a = 1.0
	a[Mesh.ARRAY_COLOR] = out
	return PeopleKit.hang(sk, part, a, skin_of(part), cloth_material(part.begins_with("W_")))


## Bare hands, `tone` times the picture's skin (linear).
static func hands(sk: Skeleton3D, tone: Vector3, woman := false) -> void:
	var c := (tone * GREY).clamp(Vector3.ZERO, Vector3.ONE)
	put(sk, "W_Hands" if woman else "Hands", Color(c.x, c.y, c.z).linear_to_srgb(), Color.TRANSPARENT, true).name = "Hands"


## A fighter's or villager's clothes. `dye` as FieldClothes.DYES; `cut` as
## RegionalDress.CUTS. The militia (`plain`) wear the jacket loose over straight
## trousers, and a cap; everybody else a sash over full trousers.
static func dress(sk: Skeleton3D, dye: Array, fighter: bool, plain: bool, cut: Dictionary) -> void:
	var c := func(i: int) -> Color: return Color(str(dye[i]))
	put(sk, "Coat" if plain else "Jacket", c.call(0), Color(str(cut.sleeve)) if cut.has("sleeve") else Color.TRANSPARENT)
	put(sk, "Shirt", OWN_COLOR, Color.TRANSPARENT, true)
	put(sk, "Boots")
	if plain:
		put(sk, "Slacks", c.call(1))
		put(sk, "Cap", c.call(3))
	else:
		for side in ["L", "R"]:
			put(sk, ("Fitted" if cut.has("fitted") else "Trousers") + side, c.call(1))
		put(sk, "Sash", c.call(2))
	if fighter:
		put(sk, "Rig", POUCHES)
		put(sk, "Strap", WEBBING)


## A woman's: a blouse, a sash and a long gathered dress; a fighter full
## trousers, boots and pouches.
static func dress_woman(sk: Skeleton3D, dye: Array, fighter: bool) -> void:
	var c := func(i: int) -> Color: return Color(str(dye[i]))
	put(sk, "W_Blouse", c.call(0))
	put(sk, "W_Boots")
	if fighter:
		put(sk, "W_TrousersL", c.call(1))
		put(sk, "W_TrousersR", c.call(1))
		put(sk, "W_Rig", POUCHES)
	else:
		put(sk, "W_Hose", Color("3b332c"))
		put(sk, "W_Dress", c.call(1))      # long, in every region (docs/CULTURE_SOURCES.md)
	put(sk, "W_Sash", c.call(2))


## The head of `who`, with what a face can do (PersonFace): blink, talk, look.
static func head(who: String) -> ArrayMesh:
	if not _heads.has(who):
		has_part("Hands")
		var m := ClothShape.round_head(_parts["Head_" + who][2])
		m.surface_set_material(0, face_material(who))
		_heads[who] = m
	return _heads[who]

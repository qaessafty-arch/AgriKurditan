class_name FieldClothes
extends RefCounted
## What Rojan's fighters and villagers wear, put together from PeopleKit's
## parts (a man's build, draped cloth, boots and gear made for this game):
##
##  - loose trousers gathered at the ankle, a plain field jacket, boots;
##  - Peshmerga: a wide wrapped sash and a wrapped headscarf;
##  - Varn Militia (fictional): straighter trousers, a belt, a field cap
##    and a neck scarf;
##  - fighters: a chest rig of magazine pouches; some carry a pack.
##
## The cut is generic: no unit's uniform, badge or flag is copied, and the
## headscarf's weave is a plain two-colour check. A person who knows the
## dress should review it (docs/CULTURE_REVIEW.md).
##
## Everything is one cloth material coloured by vertex, so a soldier is one
## cloth draw plus skin, eyes and brows. LOOKS per side; CharacterModel
## builds each look once and shares it.

const LOOKS := 4
## Looks there are for everybody but the player: after LOOKS the same clothes
## come again mixed otherwise, on other heads, so that a village is not four
## people over and over.
const MANY := 8
const MORE_HEADS := {
	"peshmerga": ["smith", "driver", "", "herder"],
	"militia": ["mason", "grandfather", "herder", "adult"],
	"villager": ["grandfather", "", "herder", ""],
	"villager_badinan": ["smith", "", "driver", ""],
	"villager_north": ["herder", "", "grandfather", ""],
	"villager_east": ["mason", "", "smith", ""],
	"villager_west": ["driver", "", "grandfather", ""],
}

## jacket, trousers, sash or belt, headwear, headwear's second colour, scarf.
## Written as seen (sRGB); worn, dyed cloth: nothing bright.
const DYES := {
	"peshmerga": [
		["75694f", "75694f", "5a4a3a", "cdc4ae", "2b2a28", ""],
		["7c7052", "655a45", "57463a", "c9bfa8", "7a2a24", ""],
		["5a5e47", "4d4a3a", "94805c", "3b3a36", "8d8574", "8a7c62"],
		["736a58", "564f3d", "6b4738", "cbc1ab", "34322e", "4d4f3d"],
	],
	"militia": [
		["4a443c", "3f3b35", "2e2a26", "3a362f", "3a362f", "5b5346"],
		["564b3e", "45403a", "302c27", "4b4438", "4b4438", ""],
		["3f403c", "4a443a", "2b2926", "363733", "363733", "6a5a45"],
		["5a5042", "3c3a36", "2e2a26", "2f2d2a", "2f2d2a", "3a3632"],
	],
	# civilians: the same cut without pouches, in plain dyed cloth
	"villager": [
		["8a7a5e", "7f7056", "6f3a30", "d3cab4", "2b2a28", ""],
		["56616b", "4b535b", "b3a688", "cfc6b2", "54616e", ""],
		["7a4438", "5a4a3d", "3d3a36", "2f2d2b", "8d8574", "b9a27a"],
		["6f7258", "8a7f68", "8b5a35", "c4b99f", "5d3a30", ""],
	],
}
## Whose head each look wears: a man's (RojanMen), or "" for the women.
const HEADS := {
	"peshmerga": ["hero", "bearded", "", "elder"],
	"militia": ["bearded", "young", "adult", "elder"],
	"villager": ["elder", "", "adult", ""],
}
## The hero's face is the player's: everybody else in that look has this one.
const NOT_HERO := "adult"
## With a sash, the jacket goes into the trousers under it (m above the
## ground); its skirt hangs free over a belt or a dress.
const TUCKED := 1.0
## A plain undershirt, seen only in the open collar.
const SHIRT := Color("968b74")
## Looks that carry a field pack.
const PACKS := {"peshmerga": [3], "militia": [1]}


## The files every fighter and villager is made from, for reading in the
## background (RojanPreload).
static func files() -> Array:
	var out: Array = [CharacterModel.BODY, CharacterModel.ANIM_LIBRARY]
	out.append_array(RojanMen.files())
	out.append_array(PeopleKit.files())
	return out


## Starts every look of `sides` on its way before anyone wears one: cut
## here, simplified for distance on a worker (CharacterModel.prewarm).
static func prewarm(sides: Array) -> void:
	for side: String in sides:
		for look in MANY:
			for head: String in ["", others_head(side, look)] if others_head(side, look) != "" else [""]:
				CharacterModel.prewarm(side, str(look), head)
				await LoadPacer.breathe()


static func is_field(outfit: String) -> bool:
	return DYES.has(outfit) or RegionalDress.DYES.has(outfit) or PeriodDress.DYES.has(outfit)


static func dyes(side: String) -> Array:
	return DYES[side] if DYES.has(side) else (PeriodDress.DYES[side] if PeriodDress.DYES.has(side) else RegionalDress.DYES[side])


## The dyes of one look (0 .. MANY - 1).
static func dye_of(side: String, look: int) -> Array:
	var all := dyes(side)
	var own: Array = all[posmod(look, LOOKS)]
	if posmod(look, MANY) < LOOKS:
		return own
	var other: Array = all[posmod(look + 2, LOOKS)]
	var coat := Color(str(other[0])).lerp(Color(str(own[1])), 0.4)
	return [coat.to_html(false), other[1], own[2], own[3], other[4], ""]


static func cloth_material() -> StandardMaterial3D:
	return PeopleKit.cloth_material()


## Dresses a base body. `look` picks the colours, 0 .. MANY - 1.
## `head`: whose head instead of the look's own (RojanMen).
## `person`: the head, headwear and dyes chosen in the fitting room, if any.
static func wear(sk: Skeleton3D, side: String, look: int, head := "", person: PersonLook = null) -> void:
	if PeriodDress.DYES.has(side):          # the history chapters
		PeriodDress.wear(sk, side, posmod(look, LOOKS), head)
		return
	look = posmod(look, MANY)
	var dye := dye_of(side, look)
	if person and side == "peshmerga":      # the other side keeps its own colours, to be told apart by
		dye = FaceKit.dyed(dye, person)
	var cut := RegionalDress.cut(side)
	var fighter := not side.begins_with("villager")
	var sash := side != "militia"
	var woman := not person.is_man(side, look) if person else man_of(side, look) == ""
	var c := func(i: int) -> Color: return Color(str(dye[i]))
	if woman:
		RealMen.dress_woman(sk, dye, fighter)
	else:
		RealMen.dress(sk, dye, fighter, not sash, cut)
	if fighter and look % LOOKS in (PACKS.get(side, []) as Array):
		PeopleKit.put(sk, "Pack")
	# a man wears his own hair, unless a scarf was picked for him in the fitting room
	var scarf := person.bare == 0 and (woman or person.face > 0) if person else woman
	if scarf and sash:
		var hat := str(cut.get("women", "scarf")) if woman else "scarf"
		if hat == "scarf":
			PeopleKit.put(sk, scarf_part(c.call(3), c.call(4), cut.has("check")), c.call(3), c.call(4))
			PeopleKit.put(sk, "Crown", c.call(3))
			PeopleKit.put(sk, "Tail", c.call(3))
		else:
			var made := _Made.new(sk)
			RegionalDress.hat(made, 0.062 if hat == "hat" else 0.105, c.call(3), c.call(4))
			sk.add_child(made.finish())
	if person and person.face > 0:
		FaceKit.wear(sk, person)
	else:
		RojanMen.wear_head(sk, head if head != "" else head_of(side, look))


## The wound headscarf in these colours: black or red on light cloth is
## woven into the texture; other pairs are dyed into the mesh.
static func scarf_part(cloth: Color, second: Color, check: bool) -> String:
	if second.r > second.g * 2.0 and cloth.get_luminance() > 0.5:
		return "WoundCheck" if check else "WoundRed"
	return "WoundDark" if second.get_luminance() < 0.25 and cloth.get_luminance() > 0.5 else "Wound"


## Whose head a look has.
static func head_of(side: String, look: int) -> String:
	var man := man_of(side, look)
	return man if man != "" else RojanMen.WOMEN[(look >> 1) % RojanMen.WOMEN.size()]


## The head for people who are not the player: "" when the look's own will do.
static func others_head(side: String, look: int) -> String:
	return NOT_HERO if man_of(side, look) == "hero" else ""


static func man_of(side: String, look: int) -> String:
	if MORE_HEADS.has(side) and posmod(look, MANY) >= LOOKS:
		return MORE_HEADS[side][posmod(look, LOOKS)]
	return (HEADS[side] if HEADS.has(side) else (PeriodDress.HEADS[side] if PeriodDress.HEADS.has(side) else RegionalDress.HEADS[side]))[posmod(look, LOOKS)]


const HEAD_C := Vector3(0.0, 1.69, -0.012)

## Collects made pieces, each vertex tied to one bone, into a skinned mesh.
class _Made:
	const BONES := ["Head", "neck_01", "spine_03", "spine_02", "spine_01", "pelvis", "calf_l", "calf_r"]
	var v := PackedVector3Array()
	var n := PackedVector3Array()
	var c := PackedColorArray()
	var b := PackedInt32Array()
	var idx := PackedInt32Array()
	var sk: Skeleton3D

	func _init(s: Skeleton3D) -> void:
		sk = s

	func _add(e: Array) -> void:
		v.append(e[0])
		var col: Color = e[1]
		c.append(Color(col.r, col.g, col.b, 1.0))
		b.append(BONES.find(e[2]))

	## A closed band: f(u 0..1 round, t 0..1 up) -> [position, colour, bone].
	func tube(round_n: int, rows: int, f: Callable) -> void:
		grid(round_n + 1, rows, func(i: int, j: int) -> Array:
			return f.call(fposmod(float(i) / round_n, 1.0), float(j) / (rows - 1)), true)

	## An open strip seen from both sides: f(t 0..1 along, s -1..1 across).
	func strip(rows: int, f: Callable, across := 3) -> void:
		for flip in [false, true]:
			grid(across, rows, func(i: int, j: int) -> Array:
				return f.call(float(j) / (rows - 1), (float(i) / (across - 1) * 2.0 - 1.0) * (-1.0 if flip else 1.0)), false)

	func grid(w: int, h: int, f: Callable, closed: bool) -> void:
		var base := v.size()
		for j in h:
			for i in w:
				_add(f.call(i, j))
		var nn := PackedVector3Array()
		nn.resize(w * h)
		for j in h - 1:
			for i in w - 1:
				var q := [base + j * w + i, base + j * w + i + 1, base + (j + 1) * w + i, base + (j + 1) * w + i + 1]
				for tri: Array in [[q[0], q[1], q[2]], [q[1], q[3], q[2]]]:
					idx.append_array(tri)
					var fn := (v[tri[2]] - v[tri[0]]).cross(v[tri[1]] - v[tri[0]])
					for k: int in tri:
						nn[k - base] += fn
		if closed:      # one normal across the seam
			for j in h:
				var s := nn[j * w] + nn[j * w + w - 1]
				nn[j * w] = s
				nn[j * w + w - 1] = s
		for k in nn.size():
			n.append(nn[k].normalized() if nn[k].length_squared() > 0.0 else Vector3.UP)

	func box(xf: Transform3D, size: Vector3, col: Color, bone: String) -> void:
		var bm := BoxMesh.new()
		bm.size = size
		var a := bm.get_mesh_arrays()
		var base := v.size()
		for i in (a[Mesh.ARRAY_VERTEX] as PackedVector3Array).size():
			_add([xf * (a[Mesh.ARRAY_VERTEX][i] as Vector3), col, bone])
			n.append(xf.basis * (a[Mesh.ARRAY_NORMAL][i] as Vector3))
		for i: int in a[Mesh.ARRAY_INDEX]:
			idx.append(base + i)

	func finish() -> MeshInstance3D:
		if RojanMen.is_man(sk):      # made at the library's height, like the heads
			for i in v.size():
				v[i] += RojanMen.moved(BONES[b[i]])
		var a := []
		a.resize(Mesh.ARRAY_MAX)
		a[Mesh.ARRAY_VERTEX] = v
		a[Mesh.ARRAY_NORMAL] = n
		a[Mesh.ARRAY_COLOR] = c
		# a plain spot of the shared maps: these folds are real geometry
		var uv := PackedVector2Array()
		uv.resize(v.size())
		uv.fill(PeopleKit.PLAIN)
		a[Mesh.ARRAY_TEX_UV] = uv
		var weave := PackedVector2Array()
		for p in v:
			weave.append(Vector2(atan2(p.z, p.x) * 0.11, p.y) / 0.16)
		a[Mesh.ARRAY_TEX_UV2] = weave
		var bones := PackedInt32Array()
		var weights := PackedFloat32Array()
		for i in v.size():
			bones.append_array([b[i], 0, 0, 0])
			weights.append_array([1.0, 0.0, 0.0, 0.0])
		a[Mesh.ARRAY_BONES] = bones
		a[Mesh.ARRAY_WEIGHTS] = weights
		a[Mesh.ARRAY_INDEX] = idx
		var mi := MeshInstance3D.new()
		mi.name = "Headwear"
		var am := ArrayMesh.new()
		am.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, a)
		am.surface_set_material(0, FieldClothes.cloth_material())
		mi.mesh = am
		var skin := Skin.new()
		for bone: String in BONES:
			skin.add_named_bind(bone, RojanMen.cut_rest(sk, bone).affine_inverse())
		mi.skin = skin
		mi.skeleton = NodePath("..")
		return mi

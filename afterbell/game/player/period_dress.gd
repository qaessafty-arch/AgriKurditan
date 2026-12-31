class_name PeriodDress
extends RefCounted
## What people of the history chapters wear, each set for one time and place,
## cut from FieldClothes' parts and a few pieces made here: a robe's skirt, a
## wound turban, the Safavid soldiers' red baton cap.
##
##   dimdim          Kurds of the Baradost country, about 1609: a robe to the
##                   knee over full trousers, a wide sash, a wound turban; the
##                   women a long dress, a sash and a headscarf
##   dimdim_guard    the fortress's own archers and matchlock men: the same,
##                   with a quilted waistcoat's dark colours and a cap under the turban
##   safavid         the Shah's soldiers: a longer robe, a sash, and a turban
##                   wound round the red cap with its upright baton (taj)
##   dimdim_more     more of the same people: a felt cap and no waistcoat, a
##                   plain smock, darker and lighter wool; so that a yard full
##                   of them is not the same four
##   lords           two men seen from afar: the castle's lord (0) in a long
##                   edged robe and a full white turban, the shah's vizier (1)
##                   in a scholar's plain one, without the soldiers' red cap
##   soran           Rawanduz about 1831: a short coat closed over full trousers,
##                   a broad sash, a large wound turban; the women as above
##   soran_more      its poorer people: a felt cap with a cloth round it, drab wool
##   soran_guard     the Mir's riders and gunners: darker, some in a coat to the knee
##   nizam           the sultan's new army after 1826: the red fez, a close dark
##                   blue jacket, crossed white belts, plain trousers
##   nizam_officer   the same with a coat's skirts and no belts
##   mir             three men seen from afar: the Mir (0), the pasha (1) in the
##                   new army's coat, the mufti (2)
##   peshmerga66 ... the 1960s: SixtiesDress says what they are
##   yazidi          neighbours in the hills: pale homespun and a dark sash. Their
##                   dress of then needs somebody who knows; it is kept plain
##
## No picture of the people of Dimdim is known to us. The cut follows Persian
## and Ottoman miniatures and travellers of the time for the region at large,
## and is marked as reconstruction (docs/HISTORY.md, docs/CULTURE_REVIEW.md).

## As FieldClothes.DYES: robe, trousers, sash, headwear, its second colour, "".
const DYES := {
	"dimdim": [
		["6f6550", "7d745f", "6b3a30", "c6bca4", "8f866f", ""],
		["6a3a38", "4b4038", "8d7646", "cbc1ab", "7a5148", ""],
		["4e5a5c", "6a624f", "7a6238", "b3a98f", "5d574a", ""],
		["46505c", "4b433a", "7d3b30", "c4b99f", "46505c", ""],
	],
	"dimdim_more": [
		["84735a", "5d5243", "4a4a46", "7b6a50", "7b6a50", ""],
		["39423c", "5a3a30", "8a6d3c", "b5a88c", "6b2f28", ""],
		["57483a", "877a62", "6b3a30", "5b5040", "5b5040", ""],
		["5a4a52", "3f3a36", "7a6a48", "9c9078", "3c3833", ""],
	],
	"dimdim_guard": [
		["5b4a3a", "6a614f", "7a2f28", "b9ae95", "4a4238", ""],
		["47503f", "5b5342", "8a6d3c", "c1b69d", "6a3a30", ""],
		["5a3a34", "5f5747", "3f4752", "aaa088", "3c3833", ""],
		["4a4a46", "6a6250", "7d5a34", "bdb299", "57483a", ""],
	],
	"safavid": [
		["7a6a3c", "5a5244", "5c2a26", "c9c0ad", "8a2a22", ""],
		["3f5148", "544c3f", "8a6d3c", "cfc6b2", "8a2a22", ""],
		["5a3d4a", "5a5244", "9a8250", "c4bba6", "8a2a22", ""],
		["44546a", "4f4a42", "7a4a30", "c9c0ad", "8a2a22", ""],
	],
	"lords": [
		["5a2723", "4b4038", "a5803f", "d6cebb", "5a2723", ""],
		["3a463c", "4f4a42", "6b5a3a", "d2cab7", "5a5a50", ""],
		["5a2723", "4b4038", "a5803f", "d6cebb", "5a2723", ""],
		["3a463c", "4f4a42", "6b5a3a", "d2cab7", "5a5a50", ""],
	],
	"soran": [
		["5a4a3a", "8a7c62", "7a3a2c", "a99c80", "4a3a30", ""],
		["5c3a3a", "4b4038", "8d7646", "cbc1ab", "4d3440", ""],
		["3f4a4c", "7d7058", "8a6d3c", "8f7a5a", "39332e", ""],
		["48405a", "4b433a", "7d3b30", "c4b99f", "3c3a46", ""],
	],
	"soran_more": [
		["7b6b54", "6a5d49", "4a4a46", "5f5140", "6b5d49", ""],
		["4a463a", "5a3a30", "8a6d3c", "a89b80", "5b3a34", ""],
		["544638", "7f735b", "5c3a2e", "4b4236", "4b4236", ""],
		["57505c", "3f3a36", "7a6a48", "9c9078", "3c3833", ""],
	],
	"soran_guard": [
		["433a34", "6f6450", "7a2f28", "7d2f2a", "2f2a28", ""],
		["39443c", "5b5342", "8a6d3c", "9d8f72", "2f3a34", ""],
		["4a2f2c", "6a604c", "3f4752", "54483a", "3a2624", ""],
		["3c3f46", "6a6250", "7d5a34", "8c7c60", "2f3138", ""],
	],
	"nizam": [
		["2b3344", "b3aa96", "2b3344", "6e2620", "8a2a22", ""],
		["2d3546", "a89f8b", "2d3546", "6e2620", "8a2a22", ""],
		["293142", "b8b09c", "293142", "74291f", "8a2a22", ""],
		["303849", "aea591", "303849", "6a241e", "8a2a22", ""],
	],
	"nizam_officer": [
		["262d3e", "343b4b", "8a6d3c", "6e2620", "a5803f", ""],
		["2b3344", "3a4150", "7a2f28", "6e2620", "a5803f", ""],
		["262d3e", "343b4b", "8a6d3c", "6e2620", "a5803f", ""],
		["2b3344", "3a4150", "7a2f28", "6e2620", "a5803f", ""],
	],
	"mir": [
		["2f3a34", "5b5342", "a5803f", "c9bfa8", "5a2723", ""],
		["1f2636", "2f3646", "a5803f", "6e2620", "a5803f", ""],
		["4a463c", "4f4a42", "6b5a3a", "d6cebb", "5a5a50", ""],
		["2f3a34", "5b5342", "a5803f", "c9bfa8", "5a2723", ""],
	],
	"peshmerga66": [
		["6b6248", "675e48", "6b3a30", "35322e", "5a4632", ""],
		["57503c", "6f664e", "8d7c58", "6d6350", "4f3d2c", ""],
		["6e6a58", "5b523f", "4b4a44", "8c8168", "5a4632", ""],
		["4d4a3c", "625a46", "7a5a3a", "3f3d3a", "503f2e", ""],
	],
	"hills66": [
		["6a5f4a", "746a54", "5a4a3a", "a2967c", "4a4038", ""],
		["7a3f3a", "5a3a44", "a08a5a", "c9bfa8", "5a3a4a", ""],
		["5c5a50", "4f4a3e", "8a7a58", "3a3835", "3a3835", ""],
		["3f5550", "3c4b57", "8a5a3a", "b8ad95", "35463f", ""],
	],
	"town66": [
		["4a4742", "4a4742", "2f2b28", "6b6250", "2f2b28", ""],
		["5a4a5a", "3f3a4a", "8d7646", "3a3634", "4a3c4a", ""],
		["5a5040", "57503f", "6b3a30", "8f866f", "3a3835", ""],
		["6a5a3a", "5a3a30", "4a4a46", "cbc1ab", "5a4a30", ""],
	],
	"iraq66": [
		["7b7050", "766b4c", "5e573e", "565239", "3a3a2c", ""],
		["736949", "6e6446", "5e573e", "565239", "3a3a2c", ""],
		["7e7354", "766b4c", "5e573e", "2a2c30", "8a2a22", ""],
		["776c4d", "736949", "5e573e", "6e6446", "3a3a2c", ""],
	],
	"iraq66_officer": [
		["80765a", "7a7053", "54402c", "7a7053", "7a2f28", ""],
		["7b7050", "766b4c", "54402c", "2a2c30", "8a2a22", ""],
		["80765a", "7a7053", "54402c", "7a7053", "7a2f28", ""],
		["7b7050", "766b4c", "54402c", "2a2c30", "8a2a22", ""],
	],
	"yazidi": [
		["a39a84", "a89f8a", "5a2f2a", "7a2f28", "8f866f", ""],
		["a89f8a", "8f866f", "6b3a30", "c6bca4", "7a5148", ""],
		["9a917b", "a39a84", "4a4038", "6a2c26", "8f866f", ""],
		["b0a792", "7d745f", "5a4038", "c9c0ad", "6a5a4a", ""],
	],
}
## Whose head: a man's, or "" for the women.
const HEADS := {
	"dimdim": ["elder", "", "young", ""],
	"dimdim_more": ["bearded", "", "adult", ""],
	"dimdim_guard": ["bearded", "adult", "elder", "bearded"],
	"safavid": ["bearded", "adult", "bearded", "elder"],
	"lords": ["bearded", "elder", "bearded", "elder"],
	"soran": ["bearded", "", "adult", ""],
	"soran_more": ["elder", "", "bearded", ""],
	"soran_guard": ["bearded", "adult", "bearded", "elder"],
	"nizam": ["adult", "bearded", "adult", "adult"],
	"nizam_officer": ["bearded", "adult", "bearded", "adult"],
	"mir": ["bearded", "bearded", "elder", "bearded"],
	"yazidi": ["bearded", "", "adult", ""],
	"peshmerga66": ["bearded", "adult", "elder", "bearded"],
	"hills66": ["elder", "", "bearded", ""],
	"town66": ["adult", "", "elder", ""],
	"iraq66": ["adult", "bearded", "adult", "young"],
	"iraq66_officer": ["bearded", "adult", "bearded", "adult"],
}
const HEM := {"dimdim": 0.47, "dimdim_more": 0.56, "dimdim_guard": 0.50, "safavid": 0.30, "lords": 0.20, "soran_guard": 0.46, "nizam_officer": 0.50, "mir": 0.24, "yazidi": 0.52}
## The vest's rows: height, half width, half depth, how far forward its middle is.
const VEST := [[1.07, 0.172, 0.158, 0.012], [1.15, 0.180, 0.172, 0.012], [1.25, 0.186, 0.176, 0.006], [1.34, 0.184, 0.168, -0.002],
	[1.41, 0.172, 0.150, -0.012], [1.455, 0.142, 0.124, -0.022], [1.485, 0.104, 0.100, -0.026], [1.525, 0.074, 0.080, -0.026]]
## Without a robe: the coat ends at the sash.
const SHORT := ["soran", "soran_more", "nizam"]
const WAIST := 1.03


static func wear(sk: Skeleton3D, side: String, look: int, head: String) -> void:
	var dye: Array = DYES[side][look]
	var c := func(i: int) -> Color: return Color(str(dye[i]))
	var who := head if head != "" else FieldClothes.head_of(side, look)
	if SixtiesDress.MEN.has(side) and RealMen.has(who):
		SixtiesDress.wear(sk, side, look, c)
	elif not RealMen.has(who):
		FieldClothes._dress_woman(sk, dye, false, {})
		PeopleKit.put(sk, FieldClothes.scarf_part(c.call(3), c.call(4), false), c.call(3), c.call(4))
		PeopleKit.put(sk, "Crown", c.call(3))
		PeopleKit.put(sk, "Tail", c.call(3))
		var w := FieldClothes._Made.new(sk)
		_vest(w, c.call(4), c.call(2), true)
		_drape(w, c.call(3))
		sk.add_child(w.finish())
	else:
		var new_army := side.begins_with("nizam") or (side == "mir" and look == 1)
		RealMen.dress(sk, dye, false, false, {"fitted": true} if new_army else {})
		# of two of the guard one wears the longer coat
		if not SHORT.has(side) and not (side == "soran_guard" and look % 2 == 1):
			_take_in(sk, float(HEM[side]))
			sk.add_child(_skirt(sk, c.call(0), c.call(2), float(HEM[side])))
		var m := FieldClothes._Made.new(sk)
		if new_army:
			_uniform(m, c.call(0), c.call(4), side == "nizam")
			_fez(m, c.call(3))
		else:
			_headgear(m, side, look, c)
		sk.add_child(m.finish())
	RojanMen.wear_head(sk, who)


## Waistcoat, sash end and what is on the head, for all but the new army.
static func _headgear(m: FieldClothes._Made, side: String, look: int, c: Callable) -> void:
	var poor := side in ["dimdim_more", "soran_more"]
	if poor:
		_vest(m, c.call(0), c.call(0) * 0.8, false)
	else:
		_vest(m, c.call(4) if side in ["dimdim_guard", "soran", "soran_guard"] else c.call(0) * 0.86, c.call(2), false)
	_sash_end(m, c.call(2))
	if side == "safavid":
		_taj(m, c.call(4))
	if poor:
		_felt_cap(m, c.call(3))
		if look == 0 or side == "soran_more":
			_turban(m, c.call(1) * 1.1, c.call(3), 0.86)
	else:
		_turban(m, c.call(3), c.call(4), 1.14 if side in ["safavid", "lords", "mir", "soran_guard"] else (0.94 if look == 2 else 1.04 if side == "soran" else 1.0))


## The new army's fez: felt, straight-sided, a tassel of dark silk behind.
static func _fez(m: FieldClothes._Made, red: Color) -> void:
	var h := FieldClothes.HEAD_C
	m.tube(26, 8, func(u: float, t: float) -> Array:
		var a := u * TAU
		var top := t > 0.80
		var r := lerpf(1.0, 0.84, minf(t / 0.80, 1.0)) * (1.0 if not top else lerpf(1.0, 0.02, (t - 0.80) / 0.20))
		return [Vector3(cos(a) * 0.092 * r, h.y + 0.030 + 0.128 * minf(t / 0.80, 1.0) - 0.012 * sin(a), h.z - 0.006 * t + sin(a) * 0.112 * r), red * (0.86 + 0.14 * sin(a * 2.0 + 1.0)) * (0.8 if t < 0.1 else 1.0), "Head"])
	m.tube(8, 5, func(u: float, t: float) -> Array:
		var a := u * TAU
		var r := 0.004 + 0.012 * t
		return [Vector3(0.045 + cos(a) * r, h.y + 0.158 - 0.13 * t, h.z - 0.098 - 0.02 * t + sin(a) * r), Color(0.05, 0.05, 0.08), "Head"])


## A close jacket with a standing collar, buttons down the front, and the two
## white belts crossed over it that carry the cartridges and the bayonet.
static func _uniform(m: FieldClothes._Made, cloth: Color, edge: Color, belts: bool) -> void:
	_vest(m, cloth, cloth * 0.9, false)
	m.tube(24, 3, func(u: float, t: float) -> Array:
		var a := u * TAU
		return [Vector3(cos(a) * 0.078, 1.505 + 0.045 * t - 0.012 * sin(a), -0.024 + sin(a) * 0.084), edge, "neck_01"])
	for i in 7:
		var y := 1.10 + i * 0.056
		m.tube(8, 3, func(u: float, t: float) -> Array:
			var a := u * TAU
			var r := 0.009 * cos(t * PI * 0.5)
			return [Vector3(cos(a) * r, y + sin(a) * r, 0.186 - 0.012 * absf(y - 1.24) * 5.0 + 0.006 * t), Color(0.50, 0.40, 0.20), "spine_03" if y > 1.25 else "spine_02"])
	if belts:
		crossed(m, Color(0.62, 0.59, 0.52), 0.027, 0.010)


## Two belts over the breast, `half` wide and `off` the cloth.
static func crossed(m: FieldClothes._Made, col: Color, half_wide: float, off: float) -> void:
	for side: float in [-1.0, 1.0]:
		# up the breast, over the shoulder, down the back to the same hip: always
		# on the jacket's own rows and bones, or a bent back swallows it
		m.strip(18, func(t: float, across: float) -> Array:
			var at := belt_at(side, t, across * half_wide, off)
			return [at[0], col * (0.90 if absf(across) > 0.9 else 1.0), at[1]], 4)


## [a point of such a belt, its bone, which way is out]
static func belt_at(side: float, t: float, across: float, off: float) -> Array:
	var k := roundi(t * 17.0)
	var row := mini(k, 17 - k) if k < 7 or k > 10 else 6
	var up := row / 6.0
	var x := side * lerpf(-0.125, 0.088, up) + across
	var half: float = VEST[row][1] * 1.035
	var a := acos(clampf(x / half, -1.0, 1.0))
	if k in [7, 8, 9, 10]:
		a = lerpf(a, -a, (k - 6.5) / 4.0)
	elif k > 8:
		a = -a
	var way := Vector3(cos(a), 0.0, sin(a))
	return [_vest_at(row, a, Vector2.ONE, 0.0) + way * off + Vector3.UP * (0.008 if row == 6 else 0.0), _vest_bone(row), way]


## What of the full trousers is under the robe is drawn in to the leg, or a
## long stride and a lunge push it out through the cloth. Below the hem they
## are as wide as before.
static func _take_in(sk: Skeleton3D, hem: float) -> void:
	for part: MeshInstance3D in sk.find_children("Trousers*", "MeshInstance3D", false, false):
		var left := String(part.name).ends_with("L")
		var hip := sk.get_bone_global_rest(sk.find_bone("thigh_l" if left else "thigh_r")).origin
		var knee := sk.get_bone_global_rest(sk.find_bone("calf_l" if left else "calf_r")).origin
		var out := ArrayMesh.new()
		for s in part.mesh.get_surface_count():
			var arr := part.mesh.surface_get_arrays(s)
			var v: PackedVector3Array = arr[Mesh.ARRAY_VERTEX]
			for i in v.size():
				var k := smoothstep(hem - 0.03, hem + 0.14, v[i].y)
				if k <= 0.0:
					continue
				var along := clampf((hip.y - v[i].y) / maxf(0.01, hip.y - knee.y), 0.0, 1.0)
				var mid := hip.lerp(knee, along)
				# round the leg to a third less, but not off the seat
				var by := lerpf(1.0, 0.66, k * smoothstep(0.0, 0.35, along))
				v[i] = Vector3(mid.x + (v[i].x - mid.x) * by, v[i].y, mid.z + (v[i].z - mid.z) * by)
			arr[Mesh.ARRAY_VERTEX] = v
			out.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, arr, [], {}, part.mesh.surface_get_format(s) & Mesh.ARRAY_FLAG_USE_8_BONE_WEIGHTS)
			out.surface_set_material(s, part.mesh.surface_get_material(s))
		part.mesh = out


## A long cloth wound many times round a cap, low on the brow and higher
## behind, its coils crossing each other.
static func _turban(m: FieldClothes._Made, cloth: Color, cap: Color, big: float) -> void:
	var h := FieldClothes.HEAD_C
	for wrap in 4:
		var way := wrap * 2.4 + 0.6
		m.tube(30, 8, func(u: float, t: float) -> Array:
			var a := u * TAU
			var fat := (0.031 - 0.003 * wrap) * big * (1.0 + 0.14 * sin(a + way))
			var ring := t * TAU
			var r := Vector2(0.090, 0.110) * float([1.0, 1.05, 0.96, 0.80][wrap])
			var y := h.y + 0.022 + wrap * 0.024 + 0.022 * sin(a + way) - 0.012 * sin(a)
			var fold := 0.74 + 0.26 * absf(sin(a * 4.0 + ring * 2.0 + way))
			return [Vector3(cos(a) * (r.x + cos(ring) * fat), y + sin(ring) * fat * 1.1, h.z + sin(a) * (r.y + cos(ring) * fat)), cloth * fold, "Head"])
	# the cap that shows in the middle
	m.tube(24, 6, func(u: float, t: float) -> Array:
		var a := u * TAU
		var inn := cos(t * PI * 0.5)
		return [Vector3(cos(a) * 0.086 * inn, h.y + 0.092 + 0.074 * sin(t * PI * 0.5), h.z + sin(a) * 0.102 * inn), cap.lerp(cloth, 0.3) * (0.82 + 0.18 * inn), "Head"])


## A felt cap, pressed on a block, higher than the head.
static func _felt_cap(m: FieldClothes._Made, felt: Color) -> void:
	var h := FieldClothes.HEAD_C
	m.tube(24, 9, func(u: float, t: float) -> Array:
		var a := u * TAU
		var over := cos(clampf((t - 0.55) / 0.45, 0.0, 1.0) * PI * 0.5)
		var y := h.y + 0.028 + 0.078 * minf(t / 0.55, 1.0) + 0.046 * sin(clampf((t - 0.55) / 0.45, 0.0, 1.0) * PI * 0.5)
		var dent := 1.0 + 0.02 * sin(a * 3.0 + t * 5.0)
		return [Vector3(cos(a) * 0.093 * over * dent, y - 0.010 * sin(a), h.z + sin(a) * 0.113 * over * dent), felt * (0.84 + 0.16 * sin(a * 5.0 + t * 7.0)) * (0.8 if t < 0.12 else 1.0), "Head"])


## The sash's fringed end, tucked in and hanging over the left hip.
static func _sash_end(m: FieldClothes._Made, cloth: Color) -> void:
	for side in 2:
		m.grid(5, 7, func(i: int, j: int) -> Array:
			var u := (i / 4.0 - 0.5) * (1.0 if side == 0 else -1.0)
			var t := j / 6.0
			var p := Vector3(0.105 + u * 0.085 * (1.0 + 0.25 * t), 1.01 - 0.27 * t, 0.204 + 0.062 * t + 0.010 * sin(u * 9.0 + t * 4.0) - absf(u) * 0.02)
			return [p, cloth * (0.78 + 0.22 * cos(u * 12.0)) * (0.7 if j == 6 else 1.0), "pelvis"], false)


## A sleeveless overgarment closed across the chest, one side over the other,
## with a plain band about the neck. The jacket underneath has a modern collar
## and pockets, and neither may show.
static func _vest(m: FieldClothes._Made, cloth: Color, edge: Color, woman: bool) -> void:
	var by := Vector2(0.93, 0.98) if woman else Vector2.ONE
	var up := -0.012 if woman else 0.0
	m.tube(60, VEST.size(), func(u: float, t: float) -> Array:
		var row := roundi(t * (VEST.size() - 1))
		var a := u * TAU
		var on_it := _vest_at(row, a, by, up)
		var x := on_it.x
		var z := on_it.z
		var y := on_it.y
		if t > 0.99:
			y -= 0.022 * maxf(sin(a), 0.0)
		# the overlap runs from his left shoulder to his right hip
		var line := lerpf(-0.075, 0.055, t)
		var on := 1.0 - smoothstep(0.008, 0.014, absf(x - line)) if sin(a) > 0.0 else 0.0
		# creases drawn together at the sash and across the shoulder blades
		var crease := cos(a * 9.0 + 2.0 * sin(t * 4.0 + a)) * (1.0 - t * 0.7)
		x += cos(a) * 0.004 * crease
		z += sin(a) * 0.005 * crease
		var col := cloth * (0.84 + 0.16 * crease)
		if t > 0.99:
			on = 1.0
		return [Vector3(x, y, z), col.lerp(edge, on), _vest_bone(row)])


## A point of the vest's cloth on one of its rows, before its creases.
static func _vest_at(k: int, a: float, by: Vector2, up: float) -> Vector3:
	var row: Array = VEST[k]
	# squarer than an ellipse, and fuller behind: the shoulder blades are the
	# corners where a bent back pushes the shirt out
	var square := 0.92 if sin(a) > 0.0 else lerpf(0.82, 0.70, minf(k / 7.0 * 1.6, 1.0))
	return Vector3(signf(cos(a)) * pow(absf(cos(a)), square) * float(row[1]) * by.x * 1.035, float(row[0]) + up,
		float(row[3]) + signf(sin(a)) * pow(absf(sin(a)), square) * float(row[2]) * by.y * (1.02 if sin(a) > 0.0 else 1.19))


static func _vest_bone(k: int) -> String:
	return "spine_03" if k > 3 else ("spine_02" if k > 1 else "spine_01")


## The women's scarf let fall over the ears and the neck to the shoulders, the
## face open.
static func _drape(m: FieldClothes._Made, cloth: Color) -> void:
	var h := FieldClothes.HEAD_C
	var rows: Array = [[h.y + 0.060, 0.092, 0.108, h.z], [h.y + 0.010, 0.100, 0.118, h.z], [h.y - 0.060, 0.098, 0.116, h.z - 0.004], [h.y - 0.130, 0.090, 0.108, h.z - 0.010],
		[h.y - 0.185, 0.104, 0.112, -0.030], [h.y - 0.235, 0.160, 0.128, -0.030], [h.y - 0.330, 0.190, 0.150, -0.026]]
	for inside in 2:
		m.grid(33, rows.size(), func(i: int, j: int) -> Array:
			var row: Array = rows[j]
			# how far round toward the face each edge comes; closed under the chin
			var open: float = [0.62, 0.66, 0.66, 0.50, 0.10, 0.16, 0.42][j]
			var k := float(i) / 32.0
			if inside == 1:
				k = 1.0 - k
			var a := lerpf(PI * 0.5 + open, PI * 2.5 - open, k)
			var fold := 1.0 + 0.030 * sin(a * 8.0 + j) * (j / 6.0)
			var c := cloth * (0.80 + 0.20 * absf(sin(a * 4.0 + j * 0.7))) * (1.0 if inside == 0 else 0.7)
			return [Vector3(cos(a) * float(row[1]) * fold, row[0], float(row[3]) + sin(a) * float(row[2]) * fold), c, "Head" if j < 3 else ("neck_01" if j < 5 else "spine_03")], false)


## The red cap's upright baton, twelve folds.
static func _taj(m: FieldClothes._Made, red: Color) -> void:
	var h := FieldClothes.HEAD_C
	m.tube(24, 7, func(u: float, t: float) -> Array:
		var a := u * TAU
		var r := lerpf(0.030, 0.017, t) * (1.0 + 0.10 * cos(a * 12.0)) * (1.0 if t < 0.95 else 0.2)
		return [Vector3(cos(a) * r, h.y + 0.135 + t * 0.155, h.z + sin(a) * r), red * (0.85 + 0.15 * cos(a * 12.0)), "Head"])


## How far out of its fold the robe's cloth is, -1 .. 1: pleats gathered under
## the sash, some of them running together on the way down.
static func _fold(a: float, t: float) -> float:
	return 0.62 * sin(a * 11.0 + 0.9 * sin(a * 3.0) - 0.8 * t) + 0.38 * sin(a * 7.0 + 1.3 + 1.1 * t)


## Where the robe's cloth hangs: `a` round the body, `t` from sash to hem.
static func _hang(a: float, t: float, hem: float) -> Vector3:
	var down := maxf(t, 0.0)
	var folds := 1.0 + 0.012 * (1.0 - down) * sin(a * 22.0) + 0.092 * pow(down, 0.8) * (_fold(a, t) + 0.75)      # out from the leg, never into it
	var rx := lerpf(0.184, 0.285, pow(down, 0.55)) * folds
	var rz := lerpf(0.156, 0.272, pow(down, 0.45)) * folds
	var low := hem + 0.018 * sin(a * 2.0 + 0.7) + 0.010 * _fold(a, 1.0)
	# squarer than an ellipse: the corners are where a wide trouser pushes out
	return Vector3(signf(cos(a)) * pow(absf(cos(a)), 0.78) * rx, lerpf(WAIST, low, t), signf(sin(a)) * pow(absf(sin(a)), 0.78) * rz + 0.004)


## The robe below the sash: it hangs from the hips and each side goes with its
## own thigh, open a hand's breadth in front.
static func _skirt(sk: Skeleton3D, cloth: Color, edge: Color, hem: float) -> MeshInstance3D:
	const ROUND := 60
	const ROWS := 9
	const BONES := ["pelvis", "thigh_l", "thigh_r"]
	var v := PackedVector3Array()
	var n := PackedVector3Array()
	var col := PackedColorArray()
	var uv2 := PackedVector2Array()
	var bones := PackedInt32Array()
	var weights := PackedFloat32Array()
	var idx := PackedInt32Array()
	for skin_side in 2:                 # cloth is seen from inside too
		var base := v.size()
		for j in ROWS:
			var t := float(j) / (ROWS - 1)
			for i in ROUND + 1:
				# from one front edge right round to the other; +z is forward
				var a := lerpf(0.10, TAU - 0.10, float(i) / ROUND) + PI * 0.5
				var p := _hang(a, t, hem)
				v.append(p)
				var out := (_hang(a, t + 0.02, hem) - _hang(a, t - 0.02, hem)).cross(_hang(a + 0.02, t, hem) - _hang(a - 0.02, t, hem)).normalized()
				if out.dot(Vector3(cos(a), 0.0, sin(a))) < 0.0:
					out = -out
				n.append(out if skin_side == 0 else -out)
				# what lies deep in a fold is dark
				var shade := lerpf(1.0, 0.66 + 0.36 * smoothstep(-0.9, 0.7, _fold(a, t)), 0.35 + 0.65 * t) * lerpf(1.0, 0.88, t)
				var trim := i == 0 or i == ROUND or j == ROWS - 1
				var cc := (edge if trim else cloth) * shade * (1.0 if skin_side == 0 else 0.6)
				cc.a = 1.0
				col.append(cc)
				uv2.append(Vector2(a * 0.2, p.y) / 0.16)
				var left := smoothstep(-0.12, 0.12, p.x)
				var leg := 0.82 * smoothstep(0.0, 0.7, t)
				bones.append_array([0, 1, 2, 0])
				weights.append_array([1.0 - leg, leg * left, leg * (1.0 - left), 0.0])
		for j in ROWS - 1:
			for i in ROUND:
				var p := base + j * (ROUND + 1) + i
				var q := p + ROUND + 1
				if skin_side == 1:
					idx.append_array([p, p + 1, q, p + 1, q + 1, q])
				else:
					idx.append_array([p, q, p + 1, p + 1, q, q + 1])
	var arr := []
	arr.resize(Mesh.ARRAY_MAX)
	arr[Mesh.ARRAY_VERTEX] = v
	arr[Mesh.ARRAY_NORMAL] = n
	arr[Mesh.ARRAY_COLOR] = col
	var uv := PackedVector2Array()
	uv.resize(v.size())
	uv.fill(PeopleKit.PLAIN)
	arr[Mesh.ARRAY_TEX_UV] = uv
	arr[Mesh.ARRAY_TEX_UV2] = uv2
	arr[Mesh.ARRAY_BONES] = bones
	arr[Mesh.ARRAY_WEIGHTS] = weights
	arr[Mesh.ARRAY_INDEX] = idx
	var mesh := ArrayMesh.new()
	mesh.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, arr)
	mesh.surface_set_material(0, FieldClothes.cloth_material())
	var mi := MeshInstance3D.new()
	mi.name = "Skirt"
	mi.mesh = mesh
	var skin := Skin.new()
	for bone: String in BONES:
		skin.add_named_bind(bone, sk.get_bone_global_rest(sk.find_bone(bone)).affine_inverse())
	mi.skin = skin
	mi.skeleton = NodePath("..")
	return mi

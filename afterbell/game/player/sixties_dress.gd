class_name SixtiesDress
extends RefCounted
## Men's clothes of the chapters set in the 1960s, over RealMen's parts; what
## the women wear is PeriodDress's long dress and headscarf in these colours.
##
##   peshmerga66     Kurdish fighters: a plain jacket tucked into full trousers,
##                   a long sash, a small wound turban, cartridges in belts of
##                   leather over the breast
##   hills66         people of the villages: the same without the cartridges
##   town66          a mountain town: jackets of the city over the same trousers
##   iraq66          soldiers: khaki drill, web belt, a steel helmet, a beret or
##                   a soft cap
##   peshmerga91, town91, iraq91, amn91   the same a generation later: no
##                   cartridge belts but pouches, jackets of the city, olive drill
##                   and a beret, and men of the security in plain clothes
##   heval14, peshmerga14, daesh14   2014: jackets and trousers of drill, a
##                   web belt with pouches, a cloth round the head, a cap or a
##                   helmet. The women who fight wear what the men wear
##   iraq66_officer  a peaked cap or a beret, a leather belt
##
## Photographs of the time show all of these mixed. No badge, flag or mark of a
## unit or a party is shown (docs/HISTORY.md, docs/CULTURE_REVIEW.md).

const MEN := ["peshmerga66", "hills66", "town66", "iraq66", "iraq66_officer", "peshmerga91", "town91", "iraq91", "amn91", "heval14", "peshmerga14", "daesh14"]
## Which hat each look has.
const HATS := {
	"iraq66": ["helmet", "helmet", "beret", "cap"],
	"iraq66_officer": ["peaked", "beret", "peaked", "beret"],
	"town66": ["", "turban", "felt", "turban"],
	"iraq91": ["helmet", "helmet", "beret", "beret"],
	"amn91": ["", "", "", ""],
	"heval14": ["", "", "turban", ""],
	"peshmerga14": ["helmet", "beret", "cap", "helmet"],
	"daesh14": ["turban", "turban", "cap", "turban"],
	"town91": ["", "turban", "turban", "turban"],
}


static func wear(sk: Skeleton3D, side: String, look: int, c: Callable) -> void:
	var m := FieldClothes._Made.new(sk)
	# whoever lives in a town in 1991 and is not old wears what one buys there
	if side.begins_with("iraq") or side == "amn91" or side.ends_with("14") or (side == "town91" and look != 2):
		RealMen.put(sk, "Coat", c.call(0))
		RealMen.put(sk, "Shirt", RealMen.OWN_COLOR, Color.TRANSPARENT, true)
		RealMen.put(sk, "Boots")
		if not side.contains("66"):          # trousers down to the boot; those of 1966 end in puttees
			RealMen.put(sk, "FittedL", c.call(1))
			RealMen.put(sk, "FittedR", c.call(1))
		else:
			RealMen.put(sk, "Slacks", c.call(1))
		if side.begins_with("iraq") or side.ends_with("14"):
			_web(m, c.call(2), not side.ends_with("officer"))
	else:
		RealMen.dress(sk, [0, 1, 2, 3, 4, 5].map(func(i: int) -> String: return (c.call(i) as Color).to_html(false) if i < 5 else ""), false, false, {})
		PeriodDress._sash_end(m, c.call(2))
		if side == "peshmerga66":
			_cartridges(m, c.call(4))
		elif side == "peshmerga91":
			_web(m, c.call(4), true)
	match str((HATS.get(side, []) + ["turban", "turban", "turban", "turban"])[look] if HATS.has(side) else "turban"):
		"turban":
			PeriodDress._turban(m, c.call(3), c.call(4), 0.86 if look % 2 else 0.94)
		"felt":
			PeriodDress._felt_cap(m, c.call(3))
		"helmet":
			_helmet(m, c.call(3))
		"beret":
			_beret(m, c.call(3))
		"cap":
			RealMen.put(sk, "Cap", c.call(3))
		"peaked":
			_peaked(m, c.call(3), c.call(4))
	if not m.v.is_empty():                # a cap of the library, and nothing more
		sk.add_child(m.finish())


## Belts of leather with a row of small pouches, each with its clip.
static func _cartridges(m: FieldClothes._Made, leather: Color) -> void:
	PeriodDress.crossed(m, leather, 0.026, 0.014)
	for side: float in [-1.0, 1.0]:
		for k in 6:
			var here := PeriodDress.belt_at(side, k / 17.0, 0.0, 0.026)
			var next := PeriodDress.belt_at(side, (k + 1) / 17.0, 0.0, 0.026)
			var at: Vector3 = ((here[0] as Vector3) + (next[0] as Vector3)) * 0.5
			var up := ((next[0] as Vector3) - (here[0] as Vector3)).normalized()
			var out: Vector3 = here[2]
			out = (out - up * out.dot(up)).normalized()
			m.box(Transform3D(Basis(up.cross(out), up, out), at), Vector3(0.050, 0.044, 0.026), leather * (0.92 + 0.10 * sin(k * 2.0 + side)), here[1])
			m.box(Transform3D(Basis(up.cross(out), up, out), at + out * 0.014 + up * 0.008), Vector3(0.052, 0.022, 0.004), leather * 1.18, here[1])


## A web belt with two pouches in front, and what holds it up.
static func _web(m: FieldClothes._Made, web: Color, soldier: bool) -> void:
	m.tube(36, 3, func(u: float, t: float) -> Array:
		var a := u * TAU
		return [Vector3(cos(a) * 0.186, 1.015 + 0.052 * t, 0.006 + sin(a) * 0.158), web * (1.0 if t < 0.9 else 0.85), "spine_01"])
	m.box(Transform3D(Basis.IDENTITY, Vector3(0, 1.041, 0.168)), Vector3(0.050, 0.044, 0.008), Color(0.34, 0.28, 0.15), "spine_01")
	if not soldier:
		return
	for s: float in [-1.0, 1.0]:
		var out := Vector3(s * 0.55, 0, 0.84).normalized()
		m.box(Transform3D(Basis(Vector3.UP.cross(out), Vector3.UP, out), Vector3(s * 0.105, 1.055, 0.150)), Vector3(0.085, 0.115, 0.045), web * 0.95, "spine_01")
		m.box(Transform3D(Basis(Vector3.UP.cross(out), Vector3.UP, out), Vector3(s * 0.105, 1.095, 0.150) + out * 0.024), Vector3(0.088, 0.045, 0.006), web * 1.12, "spine_01")
		# a water bottle on one hip
	m.box(Transform3D(Basis(Vector3.UP, 0.2), Vector3(-0.185, 0.96, -0.05)), Vector3(0.055, 0.17, 0.12), web * 0.85, "pelvis")


## A steel helmet, painted, with a narrow turned rim.
static func _helmet(m: FieldClothes._Made, paint: Color) -> void:
	var h := FieldClothes.HEAD_C
	m.tube(30, 11, func(u: float, t: float) -> Array:
		var a := u * TAU
		# the rim first, turned out; then the dome
		if t < 0.15:
			var k := t / 0.15
			return [Vector3(cos(a) * lerpf(0.142, 0.126, k), h.y + lerpf(0.004, 0.022, k) - 0.014 * sin(a), h.z + sin(a) * lerpf(0.164, 0.144, k)), paint * 0.75, "Head"]
		var up := (t - 0.15) / 0.85 * PI * 0.5
		return [Vector3(cos(a) * 0.126 * cos(up), h.y + 0.022 + 0.142 * sin(up) - 0.012 * sin(a) * cos(up), h.z + sin(a) * 0.144 * cos(up)), paint * (0.92 + 0.10 * sin(up)), "Head"])
	for s: float in [-1.0, 1.0]:          # the strap under the chin
		m.strip(6, func(t: float, across: float) -> Array:
			var y := lerpf(h.y + 0.02, h.y - 0.118, t)
			return [Vector3(s * lerpf(0.098, 0.018, pow(t, 1.6)), y, h.z + 0.022 + 0.060 * t + across * 0.007), Color(0.13, 0.10, 0.07), "Head"])


## A beret pulled down over the right ear.
static func _beret(m: FieldClothes._Made, wool: Color) -> void:
	var h := FieldClothes.HEAD_C
	m.tube(30, 9, func(u: float, t: float) -> Array:
		var a := u * TAU
		if t < 0.2:
			return [Vector3(cos(a) * 0.094, h.y + 0.032 + 0.018 * t / 0.2 - 0.010 * sin(a), h.z + sin(a) * 0.115), wool * 0.55, "Head"]
		var k := (t - 0.2) / 0.8
		var fat := sin(lerpf(0.30, 1.0, k) * PI) * 0.034 + lerpf(0.094, 0.0, k * k)
		var over := maxf(0.0, -cos(a)) * 0.060 * sin(k * PI * 0.9)
		return [Vector3(cos(a) * fat * 1.02 - over, h.y + 0.050 + 0.062 * sin(k * PI * 0.5) + 0.020 * cos(a) * (1.0 - k) - over * 0.65, h.z + sin(a) * (fat * 1.18)), wool * (0.88 + 0.14 * sin(a * 3.0 + k * 4.0)), "Head"])


## An officer's cap: a stiff band, a wide crown, a dark peak.
static func _peaked(m: FieldClothes._Made, cloth: Color, band: Color) -> void:
	var h := FieldClothes.HEAD_C
	m.tube(30, 10, func(u: float, t: float) -> Array:
		var a := u * TAU
		var rows: Array = [[0.094, 0.026], [0.094, 0.052], [0.095, 0.056], [0.112, 0.074], [0.128, 0.094], [0.131, 0.103], [0.122, 0.110], [0.086, 0.110], [0.040, 0.108], [0.002, 0.108]]
		var r: Array = rows[roundi(t * 9.0)]
		var up := 0.020 * maxf(sin(a), 0.0) * clampf((float(r[1]) - 0.05) / 0.05, 0.0, 1.0)
		return [Vector3(cos(a) * float(r[0]), h.y + float(r[1]) + up - 0.008 * sin(a), h.z + sin(a) * float(r[0]) * 1.17), (band if t < 0.2 else cloth) * (0.95 if t < 0.6 else 1.05), "Head"])
	m.strip(12, func(t: float, across: float) -> Array:
		var a := lerpf(0.22, PI - 0.22, t)
		var o := (across + 1.0) * 0.5
		var r := lerpf(0.094, 0.094 + 0.050 * sin(a), o)
		return [Vector3(cos(a) * 0.094 * lerpf(1.0, 1.02, o), h.y + 0.026 - 0.026 * o * sin(a), h.z + sin(a) * r * 1.17), Color(0.045, 0.042, 0.04), "Head"])

class_name ThirtiesDress
extends RefCounted
## Men's clothes of 1931 and 1932 on the Great Zab, over RealMen's parts; what
## the women wear is PeriodDress's long dress and headscarf in these colours.
##
##   barzan32        people of the village: jacket and full trousers of wool, a
##                   long sash, a turban with red in it
##   barzani32       those who fight: the same, cartridges in leather over it
##   iraq32          soldiers of the new Iraqi army: khaki drill, cloth wound
##                   round the legs, a tall folded cap
##   iraq32_officer  a leather belt with a strap over the shoulder
##   airman32        a leather coat and a leather helmet
##   town32          a town's jacket with the folded cap in black; look 1 a hat
##   turk32          soldiers on the other side of the border: a peaked cap
##
## and of 1925, further north, for the chapter of Sheikh Said:
##
##   zaza25          people of the hill villages: a white felt cap with a dark
##                   cloth wound low round it, a wool jacket
##   rider25         those who ride with the rising: cartridges over it
##   soldier25       the army: field green, legs wound in cloth, a soft cap
##                   drawn up at the sides; look 3 a gendarme, in blue grey
##   officer25       a belt, a strap, a cap of black lambskin
##   city25          the city: a jacket and a fez; look 1 a tall lambskin cap,
##                   as teachers and officials wore it. The hat came by law in
##                   November, and is not here yet
##
## and of 1929 and 1930 between the two Ararats:
##
##   herder30        herding people: the felt cap and wool of their neighbours,
##                   the women in strong reds and blues, as travellers wrote
##   band30          those who fight there, cartridges over it; look 1 a woman
##
## The red and white turban is Barzan's mark today. Whether it was in 1931 no
## source read for this chapter says (docs/CULTURE_REVIEW.md). No badge, flag
## or number of a unit is shown.

const MEN := ["barzan32", "barzani32", "iraq32", "iraq32_officer", "airman32", "town32", "turk32", "zaza25", "rider25", "soldier25", "officer25", "city25", "herder30", "band30"]
const KURDISH := ["barzan32", "barzani32", "zaza25", "rider25", "herder30", "band30"]


static func wear(sk: Skeleton3D, side: String, look: int, c: Callable) -> void:
	var m := FieldClothes._Made.new(sk)
	if KURDISH.has(side):
		RealMen.dress(sk, [0, 1, 2, 3, 4, 5].map(func(i: int) -> String: return (c.call(i) as Color).to_html(false) if i < 5 else ""), false, false, {})
		PeriodDress._sash_end(m, c.call(2))
		if side in ["barzani32", "rider25", "band30"]:
			SixtiesDress._cartridges(m, Color("4f3d2c"))
		if side in ["zaza25", "rider25", "herder30", "band30"]:
			_felt_cap(m, c.call(3), c.call(4))
		else:
			PeriodDress._turban(m, c.call(3), c.call(4), 0.92 if look % 2 else 1.0)
		sk.add_child(m.finish())
		return
	RealMen.put(sk, "Coat", c.call(0))
	RealMen.put(sk, "Shirt", RealMen.OWN_COLOR, Color.TRANSPARENT, true)
	RealMen.put(sk, "Boots")
	RealMen.put(sk, "Slacks", c.call(1))
	match side:
		"iraq32", "turk32":
			_belt(m, c.call(2), true)
			_wound(m, sk, c.call(4))
			if side == "iraq32":
				_folded_cap(m, c.call(3))
			else:
				SixtiesDress._peaked(m, c.call(3), c.call(4))
		"iraq32_officer":
			_belt(m, c.call(2), false)
			_strap(m, c.call(2))
			_wound(m, sk, c.call(4))
			_folded_cap(m, c.call(3))
		"soldier25":
			_belt(m, c.call(2), true)
			_wound(m, sk, c.call(4))
			_soft_cap(m, c.call(3))
		"officer25":
			_belt(m, c.call(2), false)
			_strap(m, c.call(2))
			_lambskin(m, c.call(3), 0.105)
		"city25":
			if look == 1:
				_lambskin(m, c.call(3), 0.125)
			else:
				PeriodDress._fez(m, c.call(3))
		"airman32":
			_belt(m, c.call(2), false)
			_flying_helmet(m, c.call(3))
		"town32":
			if look == 1:
				_hat(m, c.call(3))
			else:
				_folded_cap(m, c.call(3))
	sk.add_child(m.finish())


## A leather belt; a soldier has two pouches on it.
static func _belt(m: FieldClothes._Made, leather: Color, pouches: bool) -> void:
	m.tube(36, 3, func(u: float, t: float) -> Array:
		var a := u * TAU
		return [Vector3(cos(a) * 0.186, 1.015 + 0.050 * t, 0.006 + sin(a) * 0.158), leather * (1.0 if t < 0.9 else 0.85), "spine_01"])
	m.box(Transform3D(Basis.IDENTITY, Vector3(0, 1.040, 0.168)), Vector3(0.050, 0.044, 0.008), Color(0.34, 0.28, 0.15), "spine_01")
	if not pouches:
		return
	for s: float in [-1.0, 1.0]:
		for k in 2:
			var out := Vector3(s * (0.42 + 0.30 * k), 0, 0.88 - 0.20 * k).normalized()
			var at := Vector3(s * (0.075 + 0.066 * k), 1.045, 0.158 - 0.030 * k)
			m.box(Transform3D(Basis(Vector3.UP.cross(out), Vector3.UP, out), at), Vector3(0.060, 0.080, 0.038), leather * 1.05, "spine_01")
			m.box(Transform3D(Basis(Vector3.UP.cross(out), Vector3.UP, out), at + out * 0.020 + Vector3.UP * 0.014), Vector3(0.062, 0.046, 0.005), leather * 1.25, "spine_01")


## The strap over the right shoulder.
static func _strap(m: FieldClothes._Made, leather: Color) -> void:
	m.strip(18, func(t: float, across: float) -> Array:
		var at := PeriodDress.belt_at(1.0, t, across * 0.016, 0.012)
		return [at[0], leather * (0.9 if absf(across) > 0.9 else 1.05), at[1]], 4)


## Strips of cloth wound from the boot to under the knee, each turn over the last.
static func _wound(m: FieldClothes._Made, sk: Skeleton3D, cloth: Color) -> void:
	for side in ["l", "r"]:
		var knee := sk.get_bone_global_rest(sk.find_bone("calf_" + side)).origin
		var foot := sk.get_bone_global_rest(sk.find_bone("foot_" + side)).origin
		m.tube(18, 22, func(u: float, t: float) -> Array:
			var a := u * TAU
			var mid := foot.lerp(knee, lerpf(0.02, 0.90, t))
			var turn := fposmod(t * 7.0 + u, 1.0)
			var r := lerpf(0.058, 0.076, smoothstep(0.1, 0.75, t)) + 0.0055 * turn
			return [mid + Vector3(cos(a) * r, 0.0, sin(a) * r * 1.08 - 0.008), cloth * (0.80 + 0.22 * turn), "calf_" + side])


## A cap folded flat along its top, worn straight: wide seen from the side,
## narrow from the front.
static func _folded_cap(m: FieldClothes._Made, cloth: Color) -> void:
	var h := FieldClothes.HEAD_C
	m.tube(30, 9, func(u: float, t: float) -> Array:
		var a := u * TAU
		if t < 0.12:
			return [Vector3(cos(a) * 0.094, h.y + 0.026 + 0.05 * t - 0.010 * sin(a), h.z + sin(a) * 0.115), cloth * 0.55, "Head"]
		var k := (t - 0.12) / 0.88
		var in_ := 1.0 - pow(k, 1.7)
		var dip := 0.018 * sin(k * PI) * absf(cos(a))
		return [Vector3(cos(a) * (0.101 * in_ + 0.003) - signf(cos(a)) * dip * 0.4, h.y + 0.030 + 0.112 * k + 0.016 * k * sin(a) - 0.010 * sin(a) * (1.0 - k), h.z - 0.004 + sin(a) * lerpf(0.122, 0.104, k)), cloth * (0.86 + 0.16 * absf(sin(a)) + (0.08 if k > 0.45 and k < 0.52 else 0.0)), "Head"])


## Leather close round the head and down over the ears, glasses pushed up.
static func _flying_helmet(m: FieldClothes._Made, leather: Color) -> void:
	var h := FieldClothes.HEAD_C
	m.tube(30, 11, func(u: float, t: float) -> Array:
		var a := u * TAU
		var face := smoothstep(0.35, 0.80, sin(a))          # open before the face
		var low := lerpf(-0.085, 0.048, face)
		var y := lerpf(low, 0.118, t)
		var r := sqrt(maxf(0.0, 1.0 - pow(maxf(0.0, y) / 0.120, 2.0)))
		return [Vector3(cos(a) * 0.101 * r, h.y + y, h.z - 0.002 + sin(a) * 0.121 * r), leather * (0.86 + 0.14 * sin(a * 4.0 + t * 3.0)), "Head"])
	for s: float in [-1.0, 1.0]:
		var out := Vector3(s * 0.42, 0.40, 0.82).normalized()
		var side := Vector3.UP.cross(out).normalized()
		m.box(Transform3D(Basis(side, out.cross(side), out), Vector3(s * 0.036, h.y + 0.078, h.z + 0.102)), Vector3(0.056, 0.040, 0.022), Color(0.10, 0.09, 0.08), "Head")
		m.box(Transform3D(Basis(side, out.cross(side), out), Vector3(s * 0.036, h.y + 0.078, h.z + 0.102) + out * 0.012), Vector3(0.044, 0.030, 0.004), Color(0.40, 0.44, 0.45), "Head")


## A soft hat with a brim.
static func _hat(m: FieldClothes._Made, felt: Color) -> void:
	var h := FieldClothes.HEAD_C
	m.tube(30, 9, func(u: float, t: float) -> Array:
		var a := u * TAU
		var rows: Array = [[0.158, 0.036], [0.150, 0.030], [0.104, 0.030], [0.098, 0.034], [0.097, 0.062], [0.096, 0.064], [0.092, 0.112], [0.070, 0.128], [0.002, 0.112]]
		var r: Array = rows[roundi(t * 8.0)]
		return [Vector3(cos(a) * float(r[0]), h.y + float(r[1]) - 0.010 * sin(a) + (0.012 * absf(cos(a)) if t < 0.2 else 0.0), h.z + sin(a) * float(r[0]) * 1.18), felt * (0.55 if t > 0.36 and t < 0.6 else 0.95), "Head"])


## A cap of white felt, a dark cloth wound twice round its foot.
static func _felt_cap(m: FieldClothes._Made, felt: Color, cloth: Color) -> void:
	var h := FieldClothes.HEAD_C
	m.tube(28, 8, func(u: float, t: float) -> Array:
		var a := u * TAU
		var k := sqrt(maxf(0.0, 1.0 - pow(t, 3.2)))
		return [Vector3(cos(a) * (0.100 * k + 0.002), h.y + 0.012 + 0.132 * t - 0.012 * sin(a) * (1.0 - t), h.z - 0.002 + sin(a) * (0.120 * k + 0.002)), felt * (0.90 + 0.08 * sin(a * 3.0 + t * 5.0)), "Head"])
	for turn in 2:
		m.tube(30, 6, func(u: float, t: float) -> Array:
			var a := u * TAU
			var round_ := t * TAU
			var fold := 1.0 + 0.10 * sin(a * 5.0 + turn * 2.0)
			var out := 0.010 * cos(round_) * fold
			return [Vector3(cos(a) * (0.107 - 0.003 * turn + out), h.y + 0.022 + 0.022 * turn + 0.015 * sin(round_) * fold - 0.014 * sin(a) + 0.005 * sin(a * 2.0 + turn), h.z - 0.002 + sin(a) * (0.127 - 0.003 * turn + out)), cloth * (0.78 + 0.26 * absf(sin(a * 4.0 + round_ + turn))), "Head"])


## The army's cap of those years: cloth drawn up at both sides, higher before
## and behind, with no mark on it.
static func _soft_cap(m: FieldClothes._Made, cloth: Color) -> void:
	var h := FieldClothes.HEAD_C
	m.tube(30, 9, func(u: float, t: float) -> Array:
		var a := u * TAU
		if t < 0.12:
			return [Vector3(cos(a) * 0.095, h.y + 0.024 + 0.05 * t - 0.010 * sin(a), h.z + sin(a) * 0.116), cloth * 0.55, "Head"]
		var k := (t - 0.12) / 0.88
		var r := sqrt(maxf(0.0, 1.0 - pow(k, 3.0)))
		var ends := absf(sin(a))
		return [Vector3(cos(a) * (0.106 * r + 0.002), h.y + 0.030 + (0.088 + 0.018 * ends) * k - 0.010 * sin(a) * (1.0 - k), h.z - 0.002 + sin(a) * (0.126 * r + 0.002)), cloth * (0.84 + 0.14 * ends + (0.10 if k > 0.34 and k < 0.42 else 0.0)), "Head"])


## Curled black lambskin, straight up, flat on top.
static func _lambskin(m: FieldClothes._Made, fleece: Color, high: float) -> void:
	var h := FieldClothes.HEAD_C
	m.tube(30, 10, func(u: float, t: float) -> Array:
		var a := u * TAU
		var up := minf(t / 0.82, 1.0)
		var in_ := clampf((t - 0.82) / 0.18, 0.0, 1.0)
		var curl := 0.0030 * sin(a * 17.0 + up * 23.0) * (1.0 - in_)
		var r := lerpf(1.0, 0.03, in_)
		return [Vector3(cos(a) * (0.101 + 0.006 * up + curl) * r, h.y + 0.026 + high * up - 0.010 * sin(a) * (1.0 - up), h.z - 0.002 + sin(a) * (0.120 + 0.006 * up + curl) * r), fleece * (0.80 + 0.45 * absf(sin(a * 17.0 + up * 23.0))), "Head"])

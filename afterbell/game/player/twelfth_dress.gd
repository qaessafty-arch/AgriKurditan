class_name TwelfthDress
extends RefCounted
## Clothes and armour of 1187, for the history chapter of the Horns of Hattin
## (docs/HISTORY.md). Sides of PeriodDress; the colours are in PeriodDyes.
##
##   camp87      riders, grooms and carriers out of their armour: a coat to the
##               knee, a sash, wide trousers in boots, a turban
##   horse87     the same under arms: a shirt of mail over the coat, an iron
##               cap with the turban wound about it
##   frank87     the Franks' foot: a quilted coat to the knee, a brimmed iron
##               hat or a round one with a bar before the nose
##   knight87    mail from the crown to the knee, and a helmet; one in two has
##               a plain linen shirt over it against the sun
##   lake87      people of the villages and the camel drivers: undyed wool
##
## After manuscripts of the twelfth and thirteenth centuries, which draw both
## sides much alike. No cross, crescent or order's colour is put on anybody,
## and how a Kurd from the mountains dressed in this army is not written.

const MEN := ["camp87", "horse87", "frank87", "knight87", "lake87"]
const HEMS := {"camp87": 0.52, "horse87": 0.50, "frank87": 0.54, "knight87": 0.52, "lake87": 0.44}
const IRON := Color("6a6a68")


static func wear(sk: Skeleton3D, side: String, look: int, c: Callable) -> void:
	RealMen.dress(sk, [0, 1, 2, 3, 4, 5].map(func(i: int) -> String: return (c.call(i) as Color).to_html(false) if i < 5 else ""), false, false, {})
	var hem: float = HEMS[side] + 0.03 * (look % 3 - 1)
	PeriodDress._take_in(sk, hem)
	sk.add_child(PeriodDress._skirt(sk, c.call(4) if side == "knight87" and look % 2 == 1 else c.call(0), c.call(2), hem))
	var m := FieldClothes._Made.new(sk)
	match side:
		"camp87", "lake87":
			PeriodDress._vest(m, (c.call(0) as Color) * 0.95, c.call(2), false)
			PeriodDress._sash_end(m, c.call(2))
			PeriodDress._turban(m, c.call(3), c.call(4), 1.08 if side == "camp87" else 0.9)
		"horse87":
			_mail(m, IRON * 0.95)
			_belt(m, c.call(2))
			_helm(m, IRON * 1.1, false)
			_wound(m, c.call(3))
		"frank87":
			_quilted(m, c.call(0))
			_belt(m, c.call(2))
			if look % 2 == 0:
				_brimmed(m, IRON)
			else:
				_helm(m, IRON, true)
		"knight87":
			if look % 2 == 1:
				PeriodDress._vest(m, c.call(4), (c.call(4) as Color) * 0.8, false)
			else:
				_mail(m, IRON * 0.85)
			_belt(m, c.call(2))
			PeriodDress._drape(m, IRON * 0.62)
			_helm(m, IRON * 1.1, true)
	sk.add_child(m.finish())


## A point of the breast's cloth between its rows, `off` it.
static func _breast(t: float, a: float, off: float) -> Array:
	var rows := PeriodDress.VEST.size() - 1
	var k := clampf(t * rows, 0.0, rows - 0.001)
	var at := PeriodDress._vest_at(int(k), a, Vector2.ONE, 0.0).lerp(PeriodDress._vest_at(int(k) + 1, a, Vector2.ONE, 0.0), fposmod(k, 1.0))
	return [at + Vector3(cos(a), 0.0, sin(a)) * off, PeriodDress._vest_bone(roundi(k))]


## Rings by the thousand are seen as a fine grain that turns with every row.
static func _mail(m: FieldClothes._Made, iron: Color) -> void:
	m.tube(96, 40, func(u: float, t: float) -> Array:
		var a := u * TAU
		var row := roundi(t * 39.0)
		var p := _breast(t, a, 0.005 + 0.002 * sin(a * 7.0 + t * 5.0))
		var ring := 0.80 if (roundi(u * 96.0) + row) % 2 == 0 else 1.12
		return [p[0], iron * ring * (0.92 + 0.08 * sin(a * 3.0 + t * 9.0)), p[1]])


## Linen stuffed with tow and stitched from top to bottom.
static func _quilted(m: FieldClothes._Made, cloth: Color) -> void:
	m.tube(120, 12, func(u: float, t: float) -> Array:
		var a := u * TAU
		var fat := absf(sin(a * 15.0))
		var p := _breast(t, a, 0.004 + 0.009 * sqrt(fat))
		return [p[0], cloth * lerpf(0.62, 1.02, sqrt(fat)), p[1]])


static func _belt(m: FieldClothes._Made, leather: Color) -> void:
	m.tube(36, 3, func(u: float, t: float) -> Array:
		var a := u * TAU
		return [Vector3(cos(a) * 0.197, 1.020 + 0.040 * t, 0.008 + sin(a) * 0.174), leather * (1.0 if t < 0.9 else 0.85), "spine_01"])


## Iron beaten into a cap that comes to a low point; with a bar before the nose.
static func _helm(m: FieldClothes._Made, iron: Color, nose: bool) -> void:
	var h := FieldClothes.HEAD_C
	m.tube(28, 11, func(u: float, t: float) -> Array:
		var a := u * TAU
		var k := maxf(0.0, (t - 0.1) / 0.9)
		var r := sqrt(maxf(0.0, 1.0 - k * k)) * (1.03 if t < 0.12 else 1.0)
		var seam := 1.14 if absf(fposmod(u * 4.0 + 0.5, 1.0) - 0.5) < 0.05 else 1.0
		return [Vector3(cos(a) * 0.101 * r, h.y + 0.022 + 0.020 * minf(t * 10.0, 1.0) + 0.128 * k - 0.008 * sin(a), h.z + sin(a) * 0.121 * r), iron * (0.72 if t < 0.12 else 0.94) * seam, "Head"])
	if nose:
		m.box(Transform3D(Basis(Vector3.RIGHT, 0.10), Vector3(0, h.y + 0.004, h.z + 0.128)), Vector3(0.020, 0.080, 0.007), iron * 0.9, "Head")


## The turban about the iron, so that the sun does not heat it.
static func _wound(m: FieldClothes._Made, cloth: Color) -> void:
	var h := FieldClothes.HEAD_C
	for wrap in 2:
		var way := wrap * 2.2 + 0.4
		m.tube(30, 8, func(u: float, t: float) -> Array:
			var a := u * TAU
			var ring := t * TAU
			var fat := 0.026 * (1.0 + 0.16 * sin(a + way))
			var fold := 0.74 + 0.26 * absf(sin(a * 4.0 + ring * 2.0 + way))
			return [Vector3(cos(a) * (0.099 + cos(ring) * fat), h.y + 0.030 + wrap * 0.024 + 0.014 * sin(a + way) + sin(ring) * fat - 0.010 * sin(a), h.z + sin(a) * (0.119 + cos(ring) * fat)), cloth * fold, "Head"])


## An iron hat with a brim all round, against the sun and what comes from above.
static func _brimmed(m: FieldClothes._Made, iron: Color) -> void:
	var h := FieldClothes.HEAD_C
	const ROWS := [[0.160, 0.012], [0.156, 0.020], [0.106, 0.036], [0.100, 0.046], [0.098, 0.082], [0.082, 0.118], [0.048, 0.138], [0.002, 0.144]]
	m.tube(30, ROWS.size(), func(u: float, t: float) -> Array:
		var a := u * TAU
		var r: Array = ROWS[roundi(t * (ROWS.size() - 1))]
		return [Vector3(cos(a) * float(r[0]), h.y + float(r[1]) - 0.006 * sin(a), h.z + sin(a) * float(r[0]) * 1.17), iron * (0.78 if t > 0.25 and t < 0.45 else 1.0), "Head"])
	m.tube(20, 3, func(u: float, t: float) -> Array:      # the underside, in shade
		var a := u * TAU
		return [Vector3(cos(a) * lerpf(0.100, 0.159, t), h.y + lerpf(0.030, 0.010, t), h.z + sin(a) * lerpf(0.100, 0.159, t) * 1.17), iron * 0.4, "Head"])

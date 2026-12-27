class_name WetThings
extends RefCounted
## Engine materials (clothes, faces, packs) that take the rain, beside the
## shaders that read `wetness` themselves (ground, walls, vehicles, guns).
## Cloth goes dark and loses its dryness; skin only shines. The materials are
## shared by everyone who wears them, so one change does for all: nobody is
## drier for standing under a roof (an approximation, and a cheap one).

static var _all: Array = []      ## [material (weak), its dry colour, how dark, how smooth]
static var _now := 0.0


## `dark`: how much of its light soaked cloth loses; `smooth`: its roughness, of the dry one's.
static func add(m: BaseMaterial3D, dark: float, smooth: float) -> void:
	_all.append([weakref(m), m.albedo_color, dark, smooth, m.roughness])
	_wet(_all[-1], _now)


static func soak(w: float) -> void:
	if absf(w - _now) < 0.02 and w > 0.0 and w < 1.0:
		return                    # too little to see: leave the materials alone
	if w == _now:
		return
	_now = w
	for e: Array in _all:
		_wet(e, w)


static func _wet(e: Array, w: float) -> void:
	var m := (e[0] as WeakRef).get_ref() as BaseMaterial3D
	if m == null:
		return
	var dry: Color = e[1]
	var k := 1.0 - float(e[2]) * w
	m.albedo_color = Color(dry.r * k, dry.g * k, dry.b * k, dry.a)
	m.roughness = float(e[4]) * lerpf(1.0, float(e[3]), w)

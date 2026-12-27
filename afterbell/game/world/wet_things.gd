class_name WetThings
extends RefCounted
## Engine materials (clothes, faces, packs) that take the rain, beside the
## shaders that read `wetness` themselves (ground, walls, vehicles, guns).
## Cloth goes dark and loses its dryness; skin only shines. The materials are
## shared by everyone who wears them, so one change does for all: they follow
## the player, whose clothes dry under a roof (`shelter`); whoever is outside
## meanwhile looks as dry (an approximation, and a cheap one).

const DRIES := 40.0              ## seconds under a roof until clothes are dry
const SOAKS := 14.0              ## and in the rain again until they are wet

static var _all: Array = []      ## [material (weak), its dry colour, how dark, how smooth]
static var _now := 0.0
static var _rain := 0.0          ## what the weather last said
static var _dried := 0.0         ## how far a roof has undone it, 0..1


## `dark`: how much of its light soaked cloth loses; `smooth`: its roughness, of the dry one's.
static func add(m: BaseMaterial3D, dark: float, smooth: float) -> void:
	_all.append([weakref(m), m.albedo_color, dark, smooth, m.roughness])
	_wet(_all[-1], _now)


## `delta` seconds under a roof, or out from under it.
static func shelter(roof: bool, delta: float) -> void:
	var was := _dried
	_dried = move_toward(_dried, 1.0 if roof and _rain > 0.0 else 0.0, delta / (DRIES if roof else SOAKS))
	if _dried != was:
		_show(_rain * (1.0 - _dried))


static func soak(w: float) -> void:
	_rain = w
	_show(w * (1.0 - _dried))


static func _show(w: float) -> void:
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

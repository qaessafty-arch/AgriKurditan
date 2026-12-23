class_name ScopeSway
extends RefCounted
## A scoped rifle is never quite still: the view drifts with the breath and
## the heart, more standing or walking than crouched. Holding the breath
## steadies it for a few seconds; after that it is worse until the breath
## is back.

const DRIFT := 0.16            ## degrees, standing
const CROUCHED := 0.45
const HELD := 0.1
const WINDED := 1.7
const LUNGS := 5.0             ## seconds a breath can be held
const BACK := 3.0              ## seconds to get it all back

var breath := 1.0              ## 1 full, 0 spent
var holding := false
var _spent := false
var _t := 0.0
var _size := 1.0


## The drift now, in degrees (x: right, y: up).
func step(delta: float, crouched: bool, speed: float, hold: bool) -> Vector2:
	_t += delta
	holding = hold and not _spent
	if holding:
		breath = maxf(0.0, breath - delta / LUNGS)
		_spent = breath <= 0.0
	else:
		breath = minf(1.0, breath + delta / BACK)
		if _spent and breath > 0.6:
			_spent = false
	var want := (CROUCHED if crouched else 1.0) * (1.0 + speed * 0.6)
	if holding:
		want *= HELD
	elif _spent:
		want *= WINDED
	_size = lerpf(_size, want, 1.0 - exp(-6.0 * delta))
	return Vector2(sin(_t * 1.1) + 0.4 * sin(_t * 2.7 + 1.0), 0.8 * sin(_t * 1.7 + 0.6) + 0.15 * sin(_t * 7.2)) * DRIFT * _size

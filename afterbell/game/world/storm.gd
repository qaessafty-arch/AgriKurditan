class_name Storm
extends RefCounted
## Phase 5: the storm, heavy rain's harder form. Pure timing and numbers;
## the region scene owns the lights and sounds and applies them.
##
## Lightning strikes every FLASH_MIN to FLASH_MAX seconds, somewhere
## between 0.3 and 3 km away. The sky flashes at once, twice in quick
## succession; the thunder follows at the speed of sound, quieter from
## further off. The storm wind (WIND, against 2.2 in rain) bends the trees
## harder and leans on anyone walking into it.

const WIND := 3.0
const FLASH_MIN := 5.0
const FLASH_MAX := 14.0
const SOUND_SPEED := 343.0
const NEAR := 300.0
const FAR := 3000.0
## Walking straight into the storm wind costs this much speed at most;
## walking with it gives a little back.
const HEADWIND := 0.15
const TAILWIND := 0.05

var flash := 0.0                ## sky brightness from lightning now, 0..1
var strikes := 0                ## lightning strikes so far (tests)
var _rng := RandomNumberGenerator.new()
var _next := 3.0
var _t := 0.0                   ## seconds since the last strike
var _thunder: Array = []        ## [seconds left, volume_db]


func _init(seed_value := 1) -> void:
	_rng.seed = seed_value
	_next = _rng.randf_range(2.0, FLASH_MIN)


## Advances the storm. Returns the thunder volumes (dB) due this frame,
## usually none.
func step(delta: float) -> Array:
	_t += delta
	_next -= delta
	if _next <= 0.0:
		_strike()
	flash = flash_at(_t)
	var due: Array = []
	for i in range(_thunder.size() - 1, -1, -1):
		_thunder[i][0] -= delta
		if _thunder[i][0] <= 0.0:
			due.append(_thunder[i][1])
			_thunder.remove_at(i)
	return due


func _strike() -> void:
	strikes += 1
	_t = 0.0
	_next = _rng.randf_range(FLASH_MIN, FLASH_MAX)
	var dist := _rng.randf_range(NEAR, FAR)
	_thunder.append([dist / SOUND_SPEED, thunder_volume(dist)])


## Brightness `t` seconds after a strike: two short pulses, the second
## dimmer, then dark (about 0.45 s in all).
static func flash_at(t: float) -> float:
	if t < 0.0 or t > 0.45:
		return 0.0
	var a := exp(-pow((t - 0.03) / 0.04, 2.0))
	var b := 0.6 * exp(-pow((t - 0.22) / 0.06, 2.0))
	return clampf(a + b, 0.0, 1.0)


## Thunder is quieter from further away: 0 dB at NEAR, -14 dB at FAR.
static func thunder_volume(dist: float) -> float:
	return lerpf(0.0, -14.0, clampf((dist - NEAR) / (FAR - NEAR), 0.0, 1.0))


## Speed multiplier for walking along `wish` in a wind of `strength`
## blowing toward `dir` (Foliage wind direction). Only a storm-strength
## wind (above 2.2) is felt.
static func wind_factor(wish: Vector3, strength: float, dir: Vector2) -> float:
	var k := clampf((strength - 2.2) / (WIND - 2.2), 0.0, 1.0)
	var w := Vector2(wish.x, wish.z)
	if k <= 0.0 or w.length() < 0.05:
		return 1.0
	var along := w.normalized().dot(dir.normalized())   # +1 with the wind
	return 1.0 + k * (TAILWIND * maxf(along, 0.0) - HEADWIND * maxf(-along, 0.0))

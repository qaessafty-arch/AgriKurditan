class_name Drivetrain
extends RefCounted
## An engine, its gearbox and how fast it turns, for any wheeled vehicle:
## plain numbers in and out, no nodes. The box changes gear by itself, with
## a moment without drive at each change.

const IDLE := 820.0
const REDLINE := 4300.0
const CREEP := 3.2              ## m/s under which the low range may come in
const SHIFT_TIME := 0.32

var ratios: Array = [3.9, 2.25, 1.42, 1.0, 0.79]
var reverse := 3.7
var final := 4.1
var torque := 340.0            ## at its best, N m
var redline := REDLINE
var idle := IDLE
var low := 1.7                 ## the low range, for climbing and for soft ground
var labour := 0.0              ## seconds the pedal is down and it hardly moves
var wheel_radius := 0.405
var gear := 1                  ## -1 reverse, 0 neutral, 1..n
var rpm := 0.0
var running := false
var shifting := 0.0
var shifts := 0


func _init(d := {}) -> void:
	for k: String in d:
		set(k, d[k])


func ratio() -> float:
	if gear == 0:
		return 0.0
	return (reverse if gear < 0 else float(ratios[gear - 1])) * final * (low if in_low() else 1.0)


## The low range is in: it comes in by itself when it labours in first.
func in_low() -> bool:
	return labour >= 0.5 and gear in [-1, 1]


## What the engine gives at a speed of turning, 0..1.
static func curve(at_rpm: float, top := REDLINE) -> float:
	var x := (at_rpm - top * 0.49) / (top * 0.63)
	return clampf(1.0 - x * x, 0.25, 1.0) if at_rpm < top else 0.0


func gear_name() -> String:
	return "R" if gear < 0 else ("N" if gear == 0 else str(gear))


## One step. `throttle` 0..1, `v` metres a second along the drive (negative
## backwards), `want_reverse` when the driver asks to go back. Returns the
## push at the tread in newtons, forwards above 0.
func step(delta: float, throttle: float, v: float, want_reverse: bool) -> float:
	if not running:
		rpm = move_toward(rpm, 0.0, 2600.0 * delta)
		return 0.0
	var turning := absf(v) / wheel_radius * 60.0 / TAU
	shifting = maxf(0.0, shifting - delta)
	if throttle > 0.5 and absf(v) < CREEP * (0.45 if labour < 0.5 else 1.0):
		labour = minf(1.0, labour + delta)
	else:
		labour = maxf(0.0, labour - delta * (0.5 if absf(v) < CREEP else 6.0))
	if in_low() and turning * ratio() > redline * 0.86:
		labour = 0.0           # it has got away: back to the high range
	if want_reverse and v < 0.6:
		_to(-1)
	elif not want_reverse and gear < 0 and v > -0.6:
		_to(1)
	elif gear > 0 and shifting <= 0.0:
		var now := turning * ratio()
		var up := lerpf(redline * 0.53, redline * 0.91, throttle)
		if now > up and gear < ratios.size():
			_to(gear + 1)
		elif gear > 1 and turning * float(ratios[gear - 2]) * final < up * 0.72:
			_to(gear - 1)
	# the clutch slips below the idle: the engine never stalls on a start
	var meshed := turning * ratio()
	var want := maxf(meshed, idle + throttle * redline * 0.35 * clampf(1.0 - meshed / (redline * 0.56), 0.0, 1.0))
	rpm = lerpf(rpm, want, 1.0 - exp(-10.0 * delta))
	if shifting > 0.0 or meshed > redline:
		return 0.0
	var push := throttle * torque * curve(maxf(rpm, idle * 1.2), redline) * ratio() * 0.86 / wheel_radius
	# off the pedal the engine holds it back
	var hold := (1.0 - throttle) * 38.0 * ratio() / wheel_radius * clampf(absf(v) / 3.0, 0.0, 1.0) * signf(v)
	return (-push if gear < 0 else push) - hold


func _to(g: int) -> void:
	if g != gear:
		gear = g
		shifting = SHIFT_TIME
		shifts += 1

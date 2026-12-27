class_name DriveView
extends RefCounted
## How the view rides behind a vehicle (F103): it falls back and opens with
## speed, hangs back a moment when the car pulls away and closes up when it
## brakes, looks into the turn, leans a little with it, and trembles on
## rough ground. CameraRig adds these to its own framing. Nothing of it with
## reduced motion, and the leaning and trembling go by the shake setting.

const FAST := 28.0             ## m/s at which all of it is there
const BACK := 0.20             ## share of the distance added
const WIDE := 9.0              ## degrees of view added
const PULL := 0.012            ## share of the distance for each m/s² of pull
const INTO := 0.10             ## radians looked into a full turn
const LEAN := 0.035            ## radians leant in a hard corner
const SHIVER := 0.020          ## metres on the roughest ground at speed

var back := 0.0
var wide := 0.0
var into := 0.0
var lean := 0.0
var shiver := Vector2.ZERO
var _was := 0.0
var _pull := 0.0
var _t := 0.0


func step(p: Player, delta: float) -> void:
	var car := p.vehicle as Offroader if p else null
	if car == null or Settings.reduced_motion() or delta <= 0.0:
		var k := 1.0 - exp(-5.0 * delta)
		back = lerpf(back, 0.0, k)
		wide = lerpf(wide, 0.0, k)
		into = lerpf(into, 0.0, k)
		lean = lerpf(lean, 0.0, k)
		shiver = Vector2.ZERO
		_was = car.forward_speed() if car else 0.0
		_pull = 0.0
		return
	var v := car.forward_speed()
	var pace := clampf(absf(v) / FAST, 0.0, 1.0)
	_pull = lerpf(_pull, clampf((v - _was) / delta, -9.0, 9.0), 1.0 - exp(-4.0 * delta))
	_was = v
	var amount := float(Settings.get_value("gameplay/camera_shake"))
	back = lerpf(back, BACK * pace + PULL * _pull, 1.0 - exp(-3.0 * delta))
	wide = lerpf(wide, WIDE * pace * pace, 1.0 - exp(-2.5 * delta))
	var turn := car.steering / maxf(Offroader.steer_limit(v), 0.01)
	into = lerpf(into, INTO * turn * smoothstep(1.0, 8.0, absf(v)) * signf(v), 1.0 - exp(-2.2 * delta))
	var push := clampf(car.angular_velocity.y * v / 7.0, -1.0, 1.0)      # how hard it is thrown outward
	lean = lerpf(lean, LEAN * push * amount, 1.0 - exp(-3.5 * delta))
	_t += delta * (9.0 + 16.0 * pace)
	var rough := clampf(float(TyreGrip.of(StringName(car.on)).rough) / 0.06, 0.0, 1.0)
	shiver = Vector2(sin(_t * 1.7) + 0.6 * sin(_t * 3.1 + 1.0), sin(_t * 2.3 + 2.0) + 0.6 * sin(_t * 4.1)) * SHIVER * 0.6 * rough * pace * pace * amount

class_name SteerFeel
extends RefCounted
## How a driver's hands turn the wheels (F107): how far they may go at a
## speed on a ground, how fast they get there and come back, and the hands
## that catch a slide. Plain numbers in and out, no nodes.
##
## The lock is what the front tyres can use: the angle of the tightest bend
## the ground holds at that speed, and a little over. More than that only
## scrubs the tyres and pushes the nose wide.

const LOCK := 0.62             ## radians, standing or at walking pace
const OVER := 0.052            ## radians past the bend's own angle: the tyre's slip
const SWING := 0.20            ## more with the handbrake on: the nose is thrown in
const TURN_IN := 2.7           ## shares of the lock a second, slow
const TURN_IN_FAST := 1.9      ## and at 28 m/s
const COME_BACK := 4.2         ## let go, the wheels run straight again
const FAST := 28.0
const CATCH_FROM := 0.055      ## radians the tail is out before the hands answer
const CATCH := 0.65            ## how much of the slide they steer against
const CATCH_SPEED := 4.0       ## m/s under which there is nothing to catch

var share := 0.0               ## how far over the wheel is, -1 (right) .. 1 (left)
var angle := 0.0               ## of the road wheels, radians
var catching := 0.0            ## radians of it that are the help's


## Steers into a slide and minds the gas for the driver (a setting).
static func helped() -> bool:
	return bool(Settings.get_value("controls/drive_help"))


## The furthest the wheels turn at `v` m/s. `base`: metres between the axles;
## `hold`: the tyre's grip on this ground.
static func lock(v: float, base := 2.75, hold := 1.1, most := LOCK, swing := false) -> float:
	var bend := atan(base * 9.8 * maxf(hold, 0.15) / maxf(v * v, 0.01))
	return minf(most, bend + OVER + (SWING if swing else 0.0))


## A stick's push as a share of the lock: fine in the middle, all of it at
## the end. A key or an arrow, pushed all the way, is not changed.
static func curve(push: float, sharp := 1.0) -> float:
	return signf(push) * absf(clampf(push, -1.0, 1.0)) ** (1.0 + 0.45 * sharp)


## One step; returns the wheels' angle. `out`: how far the tail is out,
## radians, above 0 with the car going to the left of where it points.
func step(delta: float, want: float, v: float, out: float, most: float, help: bool) -> float:
	var pace := clampf(absf(v) / FAST, 0.0, 1.0)
	want = clampf(want, -1.0, 1.0)
	var away := absf(want) > absf(share) and want * share >= 0.0
	share = move_toward(share, want, (lerpf(TURN_IN, TURN_IN_FAST, pace) if away else COME_BACK) * delta)
	var to := 0.0
	if help and v > CATCH_SPEED and absf(out) > CATCH_FROM:
		to = (out - signf(out) * CATCH_FROM) * CATCH
		to *= 1.0 - 0.6 * maxf(0.0, -signf(out) * share)      # a driver who holds it out means it
	catching = lerpf(catching, to, 1.0 - exp(-9.0 * delta))
	angle = clampf(share * most + catching, -LOCK, LOCK)
	return angle

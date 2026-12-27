class_name TyreGrip
extends RefCounted
## What each ground does to a tyre: how well it holds, what it takes off the
## way, how far a wheel sinks, how rough it rides, and what flies up behind.
## Plain numbers, no nodes. First set against real figures: a road tyre
## holds about 0.8 of its load on dirt road, half that in mud, a third in
## snow (tests/tools/drive_bench.gd measures the result).

## hold: share of the tyre's own grip; drag: N a kg; sink: metres a wheel
## goes in when slow; rough: metres the ground is uneven; dust / clods: how
## much of each flies (0..1).
const GROUND := {
	&"road": {"hold": 1.0, "drag": 0.12, "sink": 0.0, "rough": 0.012, "dust": 0.75, "clods": 0.12},
	&"": {"hold": 0.86, "drag": 0.30, "sink": 0.015, "rough": 0.040, "dust": 0.40, "clods": 0.30},
	&"dust": {"hold": 0.76, "drag": 0.32, "sink": 0.02, "rough": 0.035, "dust": 1.0, "clods": 0.22},
	&"mud": {"hold": 0.50, "drag": 0.95, "sink": 0.10, "rough": 0.030, "dust": 0.0, "clods": 1.0},
	&"snow": {"hold": 0.36, "drag": 0.70, "sink": 0.12, "rough": 0.020, "dust": 0.70, "clods": 0.55},
	&"rock": {"hold": 0.94, "drag": 0.42, "sink": 0.0, "rough": 0.060, "dust": 0.25, "clods": 0.10},
	&"water": {"hold": 0.55, "drag": 1.60, "sink": 0.0, "rough": 0.030, "dust": 0.0, "clods": 1.0},
}
## (mud's is the spray of dirty water)
const DUST := {&"mud": Color(0.21, 0.18, 0.15), &"water": Color(0.75, 0.82, 0.86), &"road": Color(0.60, 0.51, 0.39), &"": Color(0.53, 0.47, 0.36), &"dust": Color(0.66, 0.57, 0.43),
	&"snow": Color(0.90, 0.93, 0.97), &"rock": Color(0.58, 0.55, 0.50)}
const CLOD := {&"mud": Color(0.17, 0.12, 0.08), &"snow": Color(0.88, 0.91, 0.96), &"water": Color(0.72, 0.80, 0.84),
	&"": Color(0.27, 0.21, 0.14), &"rock": Color(0.42, 0.40, 0.37)}
const PLOUGH := 7.0            ## m/s from which a wheel rides over soft ground


static func of(s: StringName) -> Dictionary:
	return GROUND.get(s, GROUND[&""])


static func hold(s: StringName) -> float:
	return of(s).hold


static func drag(s: StringName) -> float:
	return of(s).drag


## Rain takes some of the hold off a road and rock, and makes mud of the
## open ground; snow and mud are wet already.
static func wetted(s: StringName, wet: float) -> StringName:
	return &"mud" if wet > 0.6 and s in [&"", &"dust"] else s


static func hold_in(s: StringName, wet: float) -> float:
	return hold(s) * (1.0 - 0.22 * wet if s in [&"road", &"rock", &""] else 1.0)


## How far a wheel is in, metres: slow and spinning it digs in, with way on
## it rides near the top. `slip` 0..1.
static func sink(s: StringName, v: float, slip: float) -> float:
	var deep: float = of(s).sink
	return deep * lerpf(1.0, 0.35, clampf(absf(v) / PLOUGH, 0.0, 1.0)) * (1.0 + 0.5 * slip)


## The ground's unevenness under a point, -1..1: the same bumps every time
## the same place is driven over.
static func bump(at: Vector2) -> float:
	return 0.6 * sin(at.x * 1.9 + 1.3 * sin(at.y * 1.1)) * cos(at.y * 1.7) + 0.4 * sin(at.x * 5.3 + at.y * 4.1)


static func dust_of(s: StringName, wet: float) -> float:
	if s in [&"mud", &"water"]:
		return 0.45
	return float(of(s).dust) * (1.0 if s == &"snow" else clampf(1.0 - wet * 2.5, 0.0, 1.0))


static func clods_of(s: StringName, wet: float) -> float:
	return clampf(float(of(s).clods) * (1.0 + wet), 0.0, 1.0)

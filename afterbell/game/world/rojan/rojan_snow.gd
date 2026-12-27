class_name RojanSnow
extends RefCounted
## How much of the last snowfall lies on the land, 0..1. Winter snow whitens
## the hills first and then the valley, and goes slowly when it stops: the
## snow line comes down and goes up again. Each machine keeps its own from
## the shared season and weather, so nothing is sent in co-op.

const SETTLES := 45.0       # seconds of snowfall until the valley is white
const MELTS := 420.0        # and of clear winter weather until it is gone
const THAWS := 40.0         # once winter is over
const DOWN_TO := -160.0     # the snow line when all of it lies: under the lowest ground

var lying := -1.0           # not known yet: a map opened in snowfall is white already


func step(delta: float, season: String, rainy: bool) -> void:
	var falls := season == "winter" and rainy
	if lying < 0.0:
		lying = 1.0 if falls else 0.0
	elif falls:
		lying = minf(lying + delta / SETTLES, 1.0)
	else:
		lying = maxf(lying - delta / (MELTS if season == "winter" else THAWS), 0.0)


## The season's land (`Season.land`) as the snow leaves it.
func on_land(land: Dictionary) -> Dictionary:
	if lying > 0.0:
		land.snow_line = lerpf(float(land.snow_line), DOWN_TO, sqrt(lying))
		land.grass_height = float(land.grass_height) * (1.0 - 0.45 * lying)
	RenderingServer.global_shader_parameter_set(&"snow_lying", maxf(lying, 0.0))
	return land

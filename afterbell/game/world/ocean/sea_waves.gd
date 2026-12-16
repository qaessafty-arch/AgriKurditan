class_name SeaWaves
extends RefCounted
## The sea swell on the CPU: the same three sine waves shaders/sea.gdshader
## draws, driven by the same global `sea_time`, so a swimmer bobs with the
## surface the player sees. RegionOcean advances the clock.

const SWELL := 0.22

static var time := 0.0


static func advance(delta: float) -> void:
	time += delta
	RenderingServer.global_shader_parameter_set(&"sea_time", time)


## Swell amplitude for water `depth` metres deep (flat in the shallows).
static func amplitude(depth: float, wet: float) -> float:
	return SWELL * (1.0 + 1.3 * wet) * smoothstep(0.4, 4.0, depth)


## Surface offset above sea level at X/Z.
static func height(x: float, z: float, amp: float, t := NAN) -> float:
	if is_nan(t):
		t = time
	var p := Vector2(x, z)
	var d1 := Vector2(0.8, 0.6).normalized()
	var d2 := Vector2(-0.5, 0.85).normalized()
	var d3 := Vector2(0.2, -1.0).normalized()
	var k1 := TAU / 22.0
	var k2 := TAU / 13.0
	var k3 := TAU / 31.0
	var h := sin(k1 * d1.dot(p) + sqrt(9.8 * k1) * t) \
		+ 0.55 * sin(k2 * d2.dot(p) + sqrt(9.8 * k2) * t) \
		+ 0.7 * sin(k3 * d3.dot(p) + sqrt(9.8 * k3) * t)
	return h / 2.25 * amp

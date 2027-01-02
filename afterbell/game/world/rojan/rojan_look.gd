class_name RojanLook
extends RefCounted
## Puts Rojan's light and colour on its sun and environment: RojanLight for
## the hour and the weather, a LookGrade for the place, and both changed
## gradually. Weather turns over TURNS seconds and a place's grade over
## SETTLES, so neither a border nor a shower is seen as a cut. Cosmetic: every
## machine keeps its own from the shared clock and weather; nothing is sent.

## When each spot has the sun (tools/assets/build_sun_hours.py).
const SUN_HOURS := "res://assets/rojan/relief/sun_hours.png"
const TURNS := 14.0             ## seconds from one weather's light to the next
const SETTLES := 5.0            ## and for most of the way to another place's grade
const EVERY := 0.1              ## seconds between touches of the environment while it changes
const CONTRAST := 1.10
const DIR := "res://world/grades/%s.tres"
const PRESETS := ["day", "sunset", "night", "rain", "fog", "snow", "forest", "mountain", "village", "city"]
const TOWNS := ["market_town", "valley_town", "hills_town"]
const VILLAGES := ["old_village", "hill_citadel", "west_terrace", "spring_hamlet", "mill_hamlet", "pasture_hamlet",
		"riverside_hamlet", "south_hamlet", "lodge_hamlet", "north_hamlet", "hunting_lodge", "lake_landing",
		"long_valley_hamlet", "far_hills_hamlet", "herders_rest",
		"gate_hamlet", "lower_hills_hamlet", "reed_hamlet", "poplar_hamlet", "shepherd_hamlet", "threshing_hamlet", "pass_hamlet", "ford_hamlet", "walnut_hamlet", "ridge_hamlet", "bend_hamlet", "wheat_village", "orchard_village", "meadow_village", "scarp_village"]
## Concrete, sheet iron and sandbags: the only modern built ground here.
const CONCRETE := ["peshmerga_base", "militia_stronghold", "militia_outpost", "valley_checkpoint"]

static var _presets := {}

var env: Environment
var sun: DirectionalLight3D
var light := {}                 ## the numbers last used (RojanLight.at)
var grade := LookGrade.new()    ## the grade last used
var place := {}                 ## preset -> weight where the camera is
var _tex := LookGrade.texture()
var _hours: Texture2D
var _ridges: RidgeShade         ## null where the sun casts no shadow (low)
var _hour := -1.0
var _was := ""                  ## the weather before, and now
var _now := ""
var _turn := 1.0                ## 0 at the old weather .. 1 at the new one
var _wait := 0.0
var _snow := 0.0
var terrain: RojanTerrain       ## for the mist: how low the ground goes round the camera
var _floor := INF
var _looked := -1000.0          ## seconds since then

func _init(p_env: Environment, p_sun: DirectionalLight3D) -> void:
	env = p_env
	sun = p_sun
	env.adjustment_enabled = true
	env.adjustment_color_correction = _tex
	_hours = load(SUN_HOURS)
	RenderingServer.global_shader_parameter_set(&"sun_hours", _hours.get_rid())


## Another land has no such bake: everything there is in the sun.
func _notification(what: int) -> void:
	if what == NOTIFICATION_PREDELETE:
		RenderingServer.global_shader_parameter_set(&"sun_now", Vector4(0.5, 0.0, 0.02, 0.0))


## What the shaders ask of the hour (mountain_sun.gdshaderinc).
static func sun_now(hour: float) -> Vector4:
	return Vector4(clampf((hour - 5.0) / 14.0, 0.0, 1.0), 1.0 if RojanLight.height(hour) < RojanLight.MOON_UNDER else 0.0, 0.03, 1.0)


static func preset(id: String) -> LookGrade:
	if not _presets.has(id):
		_presets[id] = load(DIR % id)
	return _presets[id]


## Which places' grades count at p (height y), each 0..1 and together at most 1.
static func places_at(p: Vector2, y: float) -> Dictionary:
	var out := {"forest": RojanForest.weight(p), "mountain": smoothstep(250.0, 430.0, y), "village": _near(p, VILLAGES + TOWNS), "city": _near(p, CONCRETE)}
	var built := maxf(float(out.village), float(out.city))
	out.forest = float(out.forest) * (1.0 - built)
	out.mountain = float(out.mountain) * (1.0 - built) * (1.0 - float(out.forest) * 0.6)
	var all := 0.0
	for w: float in out.values():
		all += w
	if all > 1.0:
		for id: String in out:
			out[id] = float(out[id]) / all
	return out


static func _near(p: Vector2, ids: Array) -> float:
	var best := 0.0
	for id: String in ids:
		var pl: Dictionary = RojanTerrain.PLACES[id]
		var r: float = pl.radius
		best = maxf(best, 1.0 - smoothstep(r * 0.8, r + 60.0, p.distance_to(pl.at)))
	return best


## The grade for a light (RojanLight), the places' weights and the snow lying.
static func grade_for(l: Dictionary, where: Dictionary, snow := 0.0) -> LookGrade:
	var g := preset("day").toward(preset("sunset"), float(l.low)).toward(preset("night"), float(l.night))
	g = g.under(preset("rain"), float(l.rain)).under(preset("fog"), float(l.mist)).under(preset("snow"), snow)
	# by night a place is known by its lamps, not by its colour
	for id: String in where:
		g = g.under(preset(id), float(where[id]) * (1.0 - 0.7 * float(l.night)))
	return g


## Called each frame. `at_once` leaves out the gradual change (a new map, a
## picture, a changed setting). True when the sun and environment were touched.
func step(delta: float, hour: float, weather: String, eye: Vector3, snow: float, at_once := false) -> bool:
	if weather != _now:
		_was = _now if _now != "" and not at_once else weather
		_now = weather
		_turn = 0.0
	if at_once or _was == _now:
		_turn = 1.0
	_wait -= delta
	if _wait > 0.0 and not at_once:
		return false
	_wait = EVERY
	if _ridges == null and terrain and terrain.seed == Rojan.RELIEF_SEED and sun.shadow_enabled and sun.is_inside_tree():
		_ridges = RidgeShade.new(terrain, sun.get_world_3d().scenario)
	if _ridges:
		_ridges.look_from(Vector2(eye.x, eye.z))
	_turn = minf(_turn + EVERY / TURNS, 1.0)
	var going := places_at(Vector2(eye.x, eye.z), eye.y)
	var k := 1.0 if at_once or place.is_empty() else 1.0 - exp(-EVERY * 2.0 / SETTLES)
	var moved := place.is_empty()
	for id: String in going:
		var w := lerpf(float(place.get(id, 0.0)), float(going[id]), k)
		if absf(w - float(going[id])) < 0.004:
			w = going[id]
		moved = moved or absf(w - float(place.get(id, -1.0))) > 0.0005
		place[id] = w
	if not at_once and not moved and _turn >= 1.0 and absf(hour - _hour) < 0.01 and absf(snow - _snow) < 0.01:
		return false
	_hour = hour
	_snow = snow
	if _turn >= 1.0:
		_was = _now
	_lay_mist(eye, k)
	light = RojanLight.between(hour, _was, _now, smoothstep(0.0, 1.0, _turn), Settings.get_value("graphics/clear_air"))
	_apply(hour)
	return true


## Mist and haze lie in the low ground: the height fog's top is a little above
## the valley's floor, and always under the eye. That fog has no distance in
## it, so whoever stood in it would see their own hands through it; down
## there the thick air of RojanLight's haze does the work.
func _lay_mist(eye: Vector3, k: float) -> void:
	if terrain == null:
		env.fog_height = Weather.FOG_HEIGHT
		return
	var now := Time.get_ticks_msec() * 0.001
	if now - _looked > 1.0 or k >= 1.0:
		_looked = now
		_floor = terrain.height(eye.x, eye.z)
		for r: float in [150.0, 320.0, 560.0]:
			for i in 8:
				var q := Vector2(eye.x, eye.z) + Vector2.from_angle(TAU * i / 8.0 + r) * r
				_floor = minf(_floor, terrain.height(q.x, q.y))
	var top := minf(_floor + 9.0 + 16.0 * float(light.get("mist", 0.0)), eye.y - 8.0)
	# never over the eye on its way down: after a jump from high ground to low the picture was all mist (B46)
	env.fog_height = top if k >= 1.0 else minf(lerpf(env.fog_height, top, k), eye.y - 8.0)


func _apply(hour: float) -> void:
	var l := light
	var from := RojanLight.where(hour, Rojan.SKY_SUN_ELEVATION)
	sun.basis = Basis.looking_at(-Rojan.sun_direction(from.x, from.y), Vector3.UP)
	sun.light_color = l.sun_color
	if terrain and terrain.seed == Rojan.RELIEF_SEED:
		RenderingServer.global_shader_parameter_set(&"sun_now", sun_now(hour))
	sun.light_energy = l.sun_energy
	sun.shadow_opacity = l.shadow
	env.ambient_light_energy = l.ambient
	env.ambient_light_color = l.ambient_color
	env.ambient_light_sky_contribution = l.sky_share
	env.background_energy_multiplier = l.sky
	env.fog_light_color = l.haze
	env.fog_density = l.haze_most
	# what still water mirrors where the sky's photo is covered
	var h: Color = (l.haze as Color).srgb_to_linear()
	RenderingServer.global_shader_parameter_set(&"air_colour", Vector4(h.r, h.g, h.b, l.sky_cover))
	env.fog_depth_end = l.haze_end
	env.fog_sky_affect = l.sky_cover
	env.fog_sun_scatter = l.glow_round_sun
	env.fog_height_density = lerpf(Weather.height_fog(hour, _was), Weather.height_fog(hour, _now), smoothstep(0.0, 1.0, _turn))
	var g := grade_for(l, place, _snow) if Settings.get_value("graphics/grading") else LookGrade.new()
	env.tonemap_exposure = float(l.exposure) * g.exposure
	env.adjustment_contrast = CONTRAST * g.contrast
	env.adjustment_saturation = float(l.colour) * g.saturation * float(Settings.get_value("graphics/colour"))
	g.write(_tex, Settings.get_value("graphics/brightness"))
	grade = g
	_glow(float(l.dark))
	_water()


## A soft glow round what truly burns (flames, lamps, headlights), at night
## only. It costs extra passes, so on "auto" a phone has it on high alone.
const GLOW := {"off": 0.0, "soft": 1.0, "strong": 1.8}


static func glow_level() -> float:
	var v := str(Settings.get_value("graphics/glow"))
	if v != "auto":
		return GLOW[v]
	return 1.0 if Settings.quality_at_least("high") else 0.0


func _glow(dark: float) -> void:
	var k := glow_level() * smoothstep(0.25, 0.7, dark)
	env.glow_enabled = k > 0.01
	if not env.glow_enabled:
		return
	env.glow_blend_mode = Environment.GLOW_BLEND_MODE_SCREEN
	env.glow_hdr_threshold = 1.0
	env.glow_hdr_scale = 1.6
	env.glow_bloom = 0.0           # nothing below the threshold: cloth and walls keep their detail
	env.glow_strength = 0.9
	env.glow_intensity = 0.55 * k
	for i in 7:
		env.set_glow_level(i, [0.0, 0.7, 0.6, 0.35, 0.15, 0.0, 0.0][i])


## How much of the rain's water is drawn: 0 the ground only goes dark, 1
## puddles that mirror the sky, 2 also rings from the drops and, on Forward+,
## what stands round a puddle (screen-space reflections; the Mobile renderer
## has none, so a phone's puddles mirror the sky and the air alone).
static func water_level() -> int:
	var v := str(Settings.get_value("graphics/water"))
	if v != "auto":
		return ["low", "balanced", "high"].find(v)
	return int(Settings.quality_value(0, 1, 2, 2))


func _water() -> void:
	var level := water_level()
	RenderingServer.global_shader_parameter_set(&"water_detail", float(level))
	env.ssr_enabled = level >= 2 and AdvancedGraphics.on() and Weather.puddles > 0.12
	if env.ssr_enabled:
		env.ssr_max_steps = 48
		env.ssr_fade_in = 0.1
		env.ssr_fade_out = 1.6
		env.ssr_depth_tolerance = 0.4

class_name RojanLook
extends RefCounted
## Puts Rojan's light and colour on its sun and environment: RojanLight for
## the hour and the weather, a LookGrade for the place, and both changed
## gradually. Weather turns over TURNS seconds and a place's grade over
## SETTLES, so neither a border nor a shower is seen as a cut. Cosmetic: every
## machine keeps its own from the shared clock and weather; nothing is sent.

const TURNS := 14.0             ## seconds from one weather's light to the next
const SETTLES := 5.0            ## and for most of the way to another place's grade
const EVERY := 0.1              ## seconds between touches of the environment while it changes
const CONTRAST := 1.10
const DIR := "res://world/grades/%s.tres"
const PRESETS := ["day", "sunset", "night", "rain", "fog", "snow", "forest", "mountain", "village", "city"]
const TOWNS := ["market_town"]
const VILLAGES := ["old_village", "hill_citadel", "west_terrace", "spring_hamlet", "mill_hamlet", "pasture_hamlet",
		"riverside_hamlet", "south_hamlet", "lodge_hamlet", "north_hamlet", "hunting_lodge", "lake_landing"]
## Concrete, sheet iron and sandbags: the only modern built ground here.
const CONCRETE := ["peshmerga_base", "militia_stronghold", "militia_outpost", "valley_checkpoint"]

static var _presets := {}

var env: Environment
var sun: DirectionalLight3D
var light := {}                 ## the numbers last used (RojanLight.at)
var grade := LookGrade.new()    ## the grade last used
var place := {}                 ## preset -> weight where the camera is
var _tex := LookGrade.texture()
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
	env.fog_height = top if k >= 1.0 else lerpf(env.fog_height, top, k)


func _apply(hour: float) -> void:
	var l := light
	var from := RojanLight.where(hour, Rojan.SKY_SUN_ELEVATION)
	sun.basis = Basis.looking_at(-Rojan.sun_direction(from.x, from.y), Vector3.UP)
	sun.light_color = l.sun_color
	sun.light_energy = l.sun_energy
	sun.shadow_opacity = l.shadow
	env.ambient_light_energy = l.ambient
	env.ambient_light_color = l.ambient_color
	env.ambient_light_sky_contribution = l.sky_share
	env.background_energy_multiplier = l.sky
	env.fog_light_color = l.haze
	env.fog_density = l.haze_most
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

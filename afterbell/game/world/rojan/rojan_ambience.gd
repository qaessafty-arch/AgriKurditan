class_name RojanAmbience
extends Node
## Rojan's outdoor sound (S6, docs/ROJAN_SLICE.md): birdsong among the
## trees by day, the stream near the river, insects on summer days and wind
## on the heights, wind in the crowns of a wood and rain when it falls
## (slice stage 5). Quiet loops whose volumes follow where the listener
## is, the hour, the season and the weather; `mix` is the rule, kept pure so
## it is tested without sound. The loops are generated in code
## (`tools/audiogen/build_rojan.py`, `build_impacts.py`), so nothing here needs a licence.

## Loudest level of each loop in dB, where its mix weight is 1.
const PEAK := {"birds": -14.0, "stream": -10.0, "insects": -20.0, "wind": -16.0,
	"rain": -11.0, "leaves": -17.0, "shore": -15.0}
const SILENT := -60.0
## How often the listener's surroundings are read again (seconds); volumes
## glide between readings, so nothing jumps.
const READ_EVERY := 0.5
const GLIDE := 1.5              ## seconds to reach a new level

var terrain: RojanTerrain
var trees: RojanTrees
var listener: Node3D             ## whose ears (the player, or a car)
## Set by the scene each time it changes: season name, snow line, weather.
var season := "spring"
var snow_line := 700.0
var rainy := false
var hour := 12.0

var players := {}                ## loop name -> AudioStreamPlayer
var target := {}                 ## loop name -> 0..1 weight (tests)
var _wait := 0.0


func setup(t: RojanTerrain, tr: RojanTrees) -> RojanAmbience:
	terrain = t
	trees = tr
	for id: String in PEAK:
		var p := AudioStreamPlayer.new()
		p.name = id.capitalize()
		p.stream = Sfx.stream(StringName("amb_" + id))
		p.bus = &"SFX"
		p.volume_db = SILENT
		add_child(p)
		players[id] = p
		target[id] = 0.0
	return self


func _ready() -> void:
	for p: AudioStreamPlayer in players.values():
		p.play()


## The weight 0..1 of each loop. `river` is metres from the river's
## centre line, `trees` the trees within 40 m, `height` the listener's
## height and `snow_line` where the snow lies.
static func mix(p_hour: float, p_season: String, p_rainy: bool, river: float,
		tree_count: int, height: float, p_snow_line: float, lake := 999.0) -> Dictionary:
	var day := smoothstep(4.5, 6.5, p_hour) * (1.0 - smoothstep(19.0, 21.0, p_hour))
	var dawn := exp(-pow((p_hour - 6.5) / 1.6, 2.0))      # the dawn chorus
	var snowy := p_season == "winter" or height > p_snow_line
	var wood := clampf(float(tree_count) / 12.0, 0.0, 1.0)
	var birds := day * (0.25 + 0.75 * wood) * (1.0 + 0.6 * dawn)
	if p_rainy:
		birds *= 0.2
	if snowy:
		birds *= 0.15
	var warm := {"summer": 1.0, "spring": 0.35, "autumn": 0.2}.get(p_season, 0.0) as float
	var insects := warm * smoothstep(9.0, 11.0, p_hour) * (1.0 - smoothstep(18.5, 20.5, p_hour))
	if p_rainy or snowy:
		insects = 0.0
	insects *= 1.0 - 0.6 * wood   # the meadows hum louder than the shade
	var stream := 1.0 - smoothstep(10.0, 70.0, river)
	var wind := clampf((height - 500.0) / 400.0, 0.0, 1.0) * 0.8 + (0.3 if p_rainy else 0.0)
	# a wood is never silent; in rain and wind it roars, bare in winter it does not
	var leaves := wood * (1.0 if p_rainy else 0.45) * (0.25 if p_season == "winter" else 1.0)
	var rain := 1.0 if p_rainy and not snowy else 0.0     # snow falls without a sound
	return {"shore": 1.0 - smoothstep(5.0, 60.0, lake), "rain": rain, "leaves": leaves, "birds": clampf(birds, 0.0, 1.0), "stream": stream,
		"insects": clampf(insects, 0.0, 1.0), "wind": clampf(wind, 0.0, 1.0)}


## A weight 0..1 as a volume in dB (silent at 0, PEAK at 1).
static func level(id: String, weight: float) -> float:
	if weight <= 0.01:
		return SILENT
	return float(PEAK[id]) + linear_to_db(weight)


func _process(delta: float) -> void:
	_wait -= delta
	if _wait <= 0.0:
		_wait = READ_EVERY
		if listener:
			RojanFire.listen(get_tree(), listener.global_position)
		_read()
	var k := clampf(delta / GLIDE, 0.0, 1.0)
	for id: String in players:
		var p: AudioStreamPlayer = players[id]
		var want := level(id, float(target[id]))
		p.volume_db = lerpf(p.volume_db, want, k * 4.0) if absf(p.volume_db - want) > 0.05 else want
		p.stream_paused = p.volume_db < SILENT + 2.0 and want == SILENT   # nothing to mix


func _read() -> void:
	if listener == null or not is_instance_valid(listener) or terrain == null:
		return
	var at := listener.global_position
	var p := Vector2(at.x, at.z)
	var near := trees.trees_near(p, 40.0).size() if trees else 0
	target = mix(hour, season, rainy, terrain.river_distance(p), near, at.y, snow_line, RojanLake.off(p))

class_name CarVoice
extends Node3D
## What a vehicle sounds like: its engine pulling and coasting (two loops
## recorded at one speed of turning and blended by the pedal), the ground
## under its tyres, a skid, water and gear changes. Everything follows the
## drivetrain and the ground; nothing here moves the car.

const FAR := 220.0
## Loop names, and the speed of turning they were made at.
const ENGINES := {
	"truck": {"pull": &"diesel_pull_loop", "coast": &"diesel_coast_loop", "at": 1200.0, "start": &"diesel_start", "stop": &"diesel_stop", "loud": 2.0},
	"": {"pull": &"engine_pull_loop", "coast": &"engine_coast_loop", "at": 1800.0, "start": &"engine_start", "stop": &"engine_stop", "loud": 0.0},
}
const ROLLS := {&"road": &"tyres_dirt_loop", &"": &"tyres_dirt_loop", &"dust": &"tyres_dirt_loop", &"rock": &"tyres_gravel_loop",
	&"mud": &"tyres_mud_loop", &"snow": &"tyres_snow_loop", &"water": &"tyres_water_loop"}

var _of := {}
var _pull: AudioStreamPlayer3D
var _coast: AudioStreamPlayer3D
var _roll: AudioStreamPlayer3D
var _skid: AudioStreamPlayer3D
var _on := &""
var _shifts := 0
var _duck := 0.0               ## the moment between two gears
var _squeal := 0.0


static func files() -> Array[StringName]:
	var out: Array[StringName] = [&"skid_loop"]
	for e: Dictionary in ENGINES.values():
		for k in ["pull", "coast", "start", "stop"]:
			out.append(e[k])
	for r: StringName in ROLLS.values():
		if r not in out:
			out.append(r)
	return out


func setup(kind: String) -> CarVoice:
	name = "Voice"
	_of = ENGINES.get(kind, ENGINES[""])
	_pull = _player(_of.pull, 9.0)
	_coast = _player(_of.coast, 9.0)
	_roll = _player(ROLLS[&""], 6.0)
	_skid = _player(&"skid_loop", 8.0)
	_on = &""
	return self


func word(which: String) -> StringName:
	return _of[which]


func _player(id: StringName, size: float) -> AudioStreamPlayer3D:
	var a := AudioStreamPlayer3D.new()
	a.stream = Sfx.stream(id)
	a.bus = &"SFX"
	a.max_distance = FAR
	a.unit_size = size
	a.attenuation_filter_cutoff_hz = 7000.0      # the far off is duller
	a.attenuation_filter_db = -18.0
	a.doppler_tracking = AudioStreamPlayer3D.DOPPLER_TRACKING_PHYSICS_STEP
	a.volume_db = -80.0
	add_child(a)
	return a


static func _loop(a: AudioStreamPlayer3D, share: float, db: float, pitch: float) -> void:
	var on := share > 0.012
	if on != a.playing:
		a.playing = on
	if on:
		a.volume_db = db + linear_to_db(share)
		a.pitch_scale = clampf(pitch, 0.25, 4.0)


## `load` 0..1 how hard it pulls, `slip` 0..1, `s` the ground, `held` on it.
func step(delta: float, drive: Drivetrain, v: float, load: float, slip: float, s: StringName, held: bool, braking := false) -> void:
	var cam := get_viewport().get_camera_3d() if is_inside_tree() else null
	var near := cam != null and cam.global_position.distance_to(global_position) < FAR
	if drive.shifts != _shifts:
		_shifts = drive.shifts
		_duck = 0.16
		if near and drive.running:
			Sfx.play_at(&"gear_clunk", global_position, -17.0)
	_duck = maxf(0.0, _duck - delta)
	var turning := near and drive.rpm > 180.0
	var pull := clampf(load, 0.0, 1.0) * (0.35 if _duck > 0.0 else 1.0)
	var pitch := drive.rpm / float(_of.at)
	var loud := -9.0 + float(_of.loud) + 5.0 * clampf(drive.rpm / drive.redline, 0.0, 1.0)
	var fade := 1.0 if drive.running else clampf(drive.rpm / drive.idle, 0.0, 1.0) * 0.4
	_loop(_pull, sqrt(pull) * fade if turning else 0.0, loud + 2.0, pitch)
	_loop(_coast, sqrt(1.0 - 0.8 * pull) * fade if turning else 0.0, loud - 1.5, pitch)
	if s != _on:
		_on = s
		var id: StringName = ROLLS.get(s, ROLLS[&""])
		if _roll.stream != Sfx.stream(id):
			_roll.stop()
			_roll.stream = Sfx.stream(id)
	var pace := clampf(absf(v) / 22.0, 0.0, 1.0)
	_loop(_roll, sqrt(pace) if near and held and absf(v) > 0.6 else 0.0, -7.0, 0.72 + 0.5 * pace)
	# only hard ground lets a tyre cry out; on soft it churns
	var cry := slip if s in [&"road", &"rock"] and Weather.wetness < 0.5 else slip * 0.35
	_squeal = move_toward(_squeal, clampf((cry - 0.25) * 1.4, 0.0, 1.0) if held and absf(v) > 4.0 else 0.0, delta * 5.0)
	_loop(_skid, _squeal if near else 0.0, -12.0, 0.8 + 0.25 * pace)
	if braking and near and absf(v) < 2.2 and absf(v) > 0.8 and randf() < delta * 0.8:
		Sfx.play_at(&"brake_squeal", global_position, -22.0, randf_range(0.85, 1.0))

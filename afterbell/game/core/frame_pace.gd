class_name FramePace
extends Node
## Keeps a phone from running hot: when frames take longer than the chosen
## frame rate allows for a while, the 3D picture is drawn a little smaller,
## and larger again when there is room. Nothing is switched off, the HUD stays
## sharp, and the player can turn it off (Settings, "Keep the phone cool").

const LEAST := 0.6             ## never smaller than this share of the screen
const STEP := 0.05
const SLOW := 1.18             ## times the frame's share of time: too slow
const DOWN_AFTER := 5.0        ## seconds
const UP_AFTER := 25.0

var scale := 1.0
var hold := false              ## measuring: nothing may change (RojanPerfTest)
var _slow := 0.0
var _easy := 0.0


func _ready() -> void:
	name = "Pace"
	scale = float(Settings.get_value("graphics/resolution_scale"))
	Events.settings_changed.connect(func() -> void: scale = float(Settings.get_value("graphics/resolution_scale")))


func _process(delta: float) -> void:
	if hold or not Settings.get_value("graphics/keep_cool"):
		return
	var busy := maxf(Performance.get_monitor(Performance.TIME_PROCESS) + Performance.get_monitor(Performance.TIME_PHYSICS_PROCESS) * 0.5, delta)
	var was := scale
	scale = step(scale, busy, 1.0 / float(Settings.get_value("graphics/fps_cap")), delta, float(Settings.get_value("graphics/resolution_scale")))
	if scale != was:
		get_viewport().scaling_3d_scale = scale


## The next scale for a frame that took `took` seconds of `share`.
func step(now: float, took: float, share: float, delta: float, most: float) -> float:
	# the frame cap makes an easy frame last its whole share: only the time worked says there is room
	_slow = _slow + delta if took > share * SLOW else maxf(0.0, _slow - delta * 2.0)
	_easy = _easy + delta if took <= share * 1.04 else 0.0
	if _slow > DOWN_AFTER:
		_slow = 0.0
		return maxf(minf(LEAST, most), now - STEP)
	if _easy > UP_AFTER and now < most:
		_easy = 0.0
		return minf(most, now + STEP)
	return now

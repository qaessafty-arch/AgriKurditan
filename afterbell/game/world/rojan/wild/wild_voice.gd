class_name WildVoice
extends RefCounted
## What the wild is heard to do, and from how far: wolves howling to one
## another at night, boar grunting over their food, goats and sheep calling an
## alarm. Real recordings (docs/ASSETS.md). Deer and foxes have none yet: no
## free recording was found, and another beast's would be a lie.

## species -> doing -> [sound, metres it carries, how likely, pitch]
const CALLS := {
	"wolf": {"watch": [&"wolf_howl", 480.0, 0.35, 1.0]},
	"boar": {"feed": [&"boar_grunt", 70.0, 0.5, 0.8], "warn": [&"boar_grunt", 90.0, 1.0, 0.7]},
	"billy": {"run": [&"wild_bleat", 140.0, 0.6, 0.85]}, "nanny": {"run": [&"wild_bleat", 140.0, 0.5, 1.05]},
	"ram": {"run": [&"wild_bleat", 150.0, 0.5, 0.72]},
}
const BETWEEN := 9000           ## milliseconds between two calls, whoever makes them
static var _last := -BETWEEN


static func say(a: RojanAnimal, doing: String) -> void:
	var c: Array = CALLS.get(a.species, {}).get(doing, [])
	var now := Time.get_ticks_msec()
	if c.is_empty() or a.young or now - _last < BETWEEN or a.rng.randf() > float(c[2]) or not a.is_visible_in_tree():
		return
	if a.species == "wolf" and not WildKinds.awake("wolf", WildAir.hour):
		return
	_last = now
	var p := AudioStreamPlayer3D.new()
	p.bus = &"SFX"
	p.stream = Sfx.stream(Sfx.take(c[0]))
	p.max_distance = float(c[1])
	p.unit_size = float(c[1]) * 0.09
	p.pitch_scale = float(c[3]) * a.rng.randf_range(0.94, 1.06)
	p.attenuation_filter_cutoff_hz = 3200.0      # the air takes the high notes first
	p.position.y = float(a.def.aim)
	a.add_child(p)
	p.finished.connect(p.queue_free)
	p.play()

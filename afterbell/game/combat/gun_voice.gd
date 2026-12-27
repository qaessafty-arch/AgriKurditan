class_name GunVoice
extends RefCounted
## How a gun is heard: its own report near by, a thud and the mountains'
## answer from far off, the two blended by distance, and late by the time
## sound takes to come (343 m/s), so a far shot is seen before it is heard.
## Its own players, so a firefight cannot cut off footsteps or voices.
## Loading is heard part by part, in step with what the hands do.

const SOUND := 343.0           ## metres a second
const NEAR := 60.0             ## the near report alone up to here
const FAR := 260.0             ## the far one alone from here
const HEARD := 900.0
const VOICES := 14
const TAKES := 2
## the far report of guns that share one
const FAR_AS := {"rifle": "rifle", "automatic": "automatic", "carbine": "automatic", "shotgun": "shotgun", "sidearm": "sidearm", "compact": "sidearm", "revolver": "sidearm"}
## [share of the reload, sound], by the way it is loaded (GunReload.WAYS)
const LOADING := {
	"magazine": [[0.13, &"mag_out"], [0.64, &"mag_in"], [0.80, &"bolt_back"], [0.90, &"bolt_home"]],
	"bolt": [[0.03, &"bolt_back"], [0.56, &"round_in"], [0.62, &"round_in"], [0.68, &"round_in"], [0.84, &"bolt_home"]],
	"clip": [[0.47, &"round_in"], [0.60, &"mag_in"], [0.84, &"bolt_home"]],
	"break": [[0.06, &"break_open"], [0.55, &"round_in"], [0.64, &"round_in"], [0.80, &"break_shut"]],
	"slide": [[0.12, &"mag_out"], [0.57, &"mag_in"], [0.76, &"slide_rack"]],
	"cylinder": [[0.07, &"cylinder"], [0.18, &"casing_0"], [0.64, &"round_in"], [0.70, &"round_in"], [0.86, &"cylinder"]],
}

static var _pool: Array[AudioStreamPlayer3D] = []
static var _next := 0


static func files() -> Array[StringName]:
	var out: Array[StringName] = [&"gun_dry", &"casing_0", &"casing_1", &"casing_2"]
	for g: String in GunModels.ORDER:
		for n in TAKES:
			out.append(StringName("shot_%s_%d" % [g, n]))
		var f := StringName("shot_%s_far" % FAR_AS[g])
		if f not in out:
			out.append(f)
	for w: Array in LOADING.values():
		for p: Array in w:
			if p[1] not in out:
				out.append(p[1])
	return out


## Seconds until a shot `d` metres off is heard.
static func delay(d: float) -> float:
	return 0.0 if d < 12.0 else d / SOUND


## How much of the near and the far report is heard at `d` metres.
static func blend(d: float) -> Vector2:
	var k := smoothstep(NEAR, FAR, d)
	return Vector2(cos(k * PI * 0.5), sin(k * PI * 0.5))


## A shot of `gun` at `at`. `pitch` a hair off each time.
static func shot(gun: String, at: Vector3, db: float) -> void:
	var tree := Engine.get_main_loop() as SceneTree
	var cam := tree.root.get_viewport().get_camera_3d()
	var d := cam.global_position.distance_to(at) if cam else 0.0
	if d > HEARD:
		return
	var wait := delay(d)
	if wait > 0.0:
		tree.create_timer(wait, false, true).timeout.connect(_sound.bind(gun, at, db, d))
	else:
		_sound(gun, at, db, d)


static func _sound(gun: String, at: Vector3, db: float, d: float) -> void:
	var b := blend(d)
	var pitch := randf_range(0.97, 1.03)
	if b.x > 0.03:
		_play(StringName("shot_%s_%d" % [gun, randi() % TAKES]), at, db + linear_to_db(b.x), pitch, 22.0, 6500.0)
	if b.y > 0.03:
		_play(StringName("shot_%s_far" % FAR_AS.get(gun, "rifle")), at, db + linear_to_db(b.y) + 2.0, pitch, 60.0, 3500.0)


static func _play(id: StringName, at: Vector3, db: float, pitch: float, size: float, dull: float) -> void:
	_pool = _pool.filter(func(p: Variant) -> bool: return is_instance_valid(p))
	var p: AudioStreamPlayer3D
	if _pool.size() < VOICES:
		p = AudioStreamPlayer3D.new()
		p.bus = &"SFX"
		p.max_distance = HEARD * 1.1
		p.attenuation_filter_db = -14.0
		(Engine.get_main_loop() as SceneTree).root.add_child.call_deferred(p)
		_pool.append(p)
	else:
		_next = (_next + 1) % _pool.size()
		p = _pool[_next]
	p.stream = Sfx.stream(id)
	p.position = at
	p.unit_size = size
	p.attenuation_filter_cutoff_hz = dull
	p.volume_db = db
	p.pitch_scale = pitch
	if p.is_inside_tree():
		p.play()
	else:
		p.play.call_deferred()


## The parts of loading `gun` that come between two shares of its reload.
static func loading(gun: String, from: float, to: float) -> Array[StringName]:
	var out: Array[StringName] = []
	for p: Array in LOADING[GunReload.OF.get(gun, "bolt")]:
		if float(p[0]) > from and float(p[0]) <= to:
			out.append(p[1])
	return out


## Spent brass strikes the ground: it rings on stone and floors, and hardly
## on earth.
static func brass(at: Vector3, hard: bool) -> void:
	Sfx.play_at(StringName("casing_%d" % (randi() % 3)), at, -13.0 if hard else -26.0, randf_range(0.92, 1.1) * (1.0 if hard else 0.8))

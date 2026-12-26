class_name Sfx
extends RefCounted
## One-shot and looping sounds. Streams are cached; one-shot players are
## pooled per scene tree so rapid effects (footsteps) allocate nothing.
## Loop points are set here because the source files are plain WAV.

const LOOPS := [&"portal_hum", &"amb_rain", &"amb_academy", &"amb_veil", &"amb_mesopotamia", &"amb_greece",
	&"amb_egypt", &"amb_norse", &"amb_persia", &"amb_celtic", &"amb_japan", &"amb_china", &"amb_maya",
	&"amb_slavic", &"amb_gate", &"amb_underwater", &"amb_shore", &"amb_wind", &"amb_birds", &"amb_stream", &"amb_insects", &"amb_leaves", &"amb_fire", &"music_combat", &"music_boss", &"engine_loop", &"tyres_loop"]
const POOL_SIZE := 12

static var _streams: Dictionary = {}
static var _pool: Array[AudioStreamPlayer3D] = []
static var _pool2d: Array[AudioStreamPlayer] = []
static var _next := 0


static func stream(id: StringName) -> AudioStream:
	if _streams.has(id):
		return _streams[id]
	var s: AudioStream = load("res://assets/audio/%s.wav" % id)
	if s is AudioStreamWAV and id in LOOPS:
		var w := (s as AudioStreamWAV).duplicate() as AudioStreamWAV
		w.loop_mode = AudioStreamWAV.LOOP_FORWARD
		w.loop_begin = 0
		w.loop_end = int(round(w.get_length() * w.mix_rate))   # frames; data is compressed
		s = w
	_streams[id] = s
	return s


static func _root() -> Node:
	return (Engine.get_main_loop() as SceneTree).root


static func play_at(id: StringName, pos: Vector3, volume_db := 0.0, pitch := 1.0) -> void:
	_pool = _pool.filter(func(p): return is_instance_valid(p))
	if _pool.size() < POOL_SIZE:
		var np := AudioStreamPlayer3D.new()
		np.bus = &"SFX"
		np.unit_size = 6.0
		np.max_distance = 45.0
		# deferred: may be called while the tree is busy adding children
		_root().add_child.call_deferred(np)
		_pool.append(np)
	var p: AudioStreamPlayer3D = _pool[_next % _pool.size()]
	_next += 1
	p.stream = stream(id)
	p.position = pos   # parented to the root, so local == global
	p.volume_db = volume_db
	p.pitch_scale = pitch
	if p.is_inside_tree():
		p.play()
	else:
		p.play.call_deferred()


static func play_ui(id: StringName, volume_db := 0.0) -> void:
	_pool2d = _pool2d.filter(func(p): return is_instance_valid(p))
	var p: AudioStreamPlayer = null
	for q in _pool2d:
		if not q.playing:
			p = q
			break
	if p == null:
		p = AudioStreamPlayer.new()
		p.bus = &"SFX"
		_root().add_child.call_deferred(p)
		_pool2d.append(p)
	p.stream = stream(id)
	p.volume_db = volume_db
	if p.is_inside_tree():
		p.play()
	else:
		p.play.call_deferred()

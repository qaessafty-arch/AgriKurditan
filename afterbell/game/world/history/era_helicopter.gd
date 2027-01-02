class_name EraHelicopter
extends EraAir
## A helicopter over a history chapter (1991): slower than EraAir's aeroplane,
## lower, and it can be heard from behind the mountain. It fires along the
## ground and lets nothing fall. Whoever lies behind stone is not hit, nor
## whoever gets out of its way. It is never brought down here.

var _blades: MeshInstance3D
var _tail: MeshInstance3D
var _beat := 0.0


func _ready() -> void:
	speed = 27.0
	warning = "A helicopter. Off the road, and behind a rock"
	body = Node3D.new()
	add_child(body)
	body.add_child(EraThings.make("helicopter", 1600.0))
	_blades = EraThings.make("rotor", 900.0)
	_blades.position = Vector3(0, 2.15, -0.2)
	_blades.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	body.add_child(_blades)
	_tail = EraThings.make("tail_rotor", 300.0)
	_tail.position = Vector3(0.16, 2.1, -7.9)
	body.add_child(_tail)
	_engine = AudioStreamPlayer3D.new()
	_engine.stream = Sfx.stream(&"engine_pull_loop")
	_engine.bus = &"SFX"
	_engine.unit_size = 60.0
	_engine.max_distance = 1300.0
	_engine.attenuation_model = AudioStreamPlayer3D.ATTENUATION_INVERSE_DISTANCE
	_engine.volume_db = 4.0
	body.add_child(_engine)
	body.visible = false


func _turn(delta: float) -> void:
	_blades.rotation.y += delta * 23.0
	_tail.rotation.x += delta * 61.0
	# the slap of the blades: the same engine, beaten ten times a second
	_beat += delta
	_engine.volume_db = 4.0 - 7.0 * (0.5 + 0.5 * sin(_beat * TAU * 9.5))


func _let_go(_s_at: float) -> void:
	pass

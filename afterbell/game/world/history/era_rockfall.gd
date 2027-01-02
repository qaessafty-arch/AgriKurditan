class_name EraRockfall
extends Node3D
## Stones levered over the edge of a slope: they bound down it and strike
## whoever comes up (a fight's `burn` with how "roll").

const MANY := 5
const FAR := 74.0
const HURT := 95.0

var fight: EraFight
var _stones: Array = []        ## [node, place, velocity, radius, spun, struck]


func setup(p_fight: EraFight, from: Vector3, way: Vector3) -> EraRockfall:
	fight = p_fight
	name = "Rockfall"
	for i in MANY:
		var a := (i - (MANY - 1) * 0.5) * 0.16
		var r := 0.34 + 0.12 * absf(sin(i * 2.3))
		var out := way.rotated(Vector3.UP, a)
		_stones.append([null, from + out * (0.6 + 0.5 * (i % 2)) + out.cross(Vector3.UP) * (i - 2) * 0.9 + Vector3.UP * r, out * (3.4 + 0.7 * (i % 3)), r, 0.0, {}])
	return self


func _ready() -> void:
	for s: Array in _stones:
		var t := EraThings.make("round_stone", 240.0)
		t.scale = Vector3.ONE * float(s[3]) / 0.40
		add_child(t)
		t.global_position = s[1]
		s[0] = t
	Sfx.play_at(&"impact_stone", _stones[0][1], 2.0, 0.55)


func _physics_process(delta: float) -> void:
	var going := false
	for s: Array in _stones:
		var v: Vector3 = s[2]
		if s[0] == null or v.length() < 0.7:
			continue
		going = true
		var land := fight.scene.place.land
		v.y -= 14.0 * delta
		var p: Vector3 = (s[1] as Vector3) + v * delta
		var ground := land.height(p.x, p.z) + float(s[3])
		if p.y < ground:
			p.y = ground
			var n := land.normal_at(p.x, p.z, 1.5)
			var into := v.dot(n)
			if into < 0.0:
				if into < -4.0:
					Sfx.play_at(&"impact_stone", p, -3.0, randf_range(0.6, 0.85))
					VFX.dust(self, p, 0.7, Color(0.55, 0.50, 0.42))
				v -= n * into * 1.34
			v *= 1.0 - 0.32 * delta
			v += Vector3(n.x, 0.0, n.z) * 9.0 * delta
		s[1] = p
		s[2] = v.limit_length(19.0)
		s[4] = float(s[4]) + v.length() / float(s[3]) * delta
		var t: Node3D = s[0]
		t.global_position = p
		var side := v.cross(Vector3.UP)
		if side.length() > 0.1:
			t.global_basis = Basis(side.normalized(), -float(s[4])).scaled(Vector3.ONE * float(s[3]) / 0.40)
		if v.length() > 4.0:
			_strike(s, v)
		if p.distance_to(global_position) > FAR and v.length() < 3.0:
			s[2] = Vector3.ZERO
	if not going:
		set_physics_process(false)
		get_tree().create_timer(20.0, false).timeout.connect(queue_free)


func _strike(s: Array, v: Vector3) -> void:
	if not is_instance_valid(fight):
		return
	for f: EraFighter in fight.foes.duplicate():
		if (s[5] as Dictionary).has(f) or not f.is_alive():
			continue
		var d := f.global_position + Vector3.UP * 0.7 - (s[1] as Vector3)
		if d.length() < 1.05 + float(s[3]):
			s[5][f] = true
			var hit := Hit.make(HURT, Hit.Kind.HEAVY, fight.scene.player, v * 0.4, 1.0)
			hit.point = f.global_position + Vector3.UP
			f.take_hit(hit)

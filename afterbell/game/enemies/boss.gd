class_name Boss
extends Enemy
## A chapter's guardian. Built from ChapterData's boss entry: a scaled-up
## archetype body with a set of attack patterns:
##   volley  fan of five bolts at the player
##   nova    a ring of bolts in every direction
##   summon  calls three lesser enemies (once every 16 s at most)
##   combo   three fast cuts that step forward
##   slam    leaps onto the marked ground
##   dash    a charge across the arena
## At half health it enters phase two: a roar, faster windups and a nova.
## Bosses are never staggered by ordinary hits; stuns are shortened.

signal summon_requested(boss: Boss, count: int)
signal phase_changed(boss: Boss, phase: int)

const PATTERNS := {
	"volley": {"kind": "volley", "range": 30.0, "windup": 0.8, "hit_t": 0.1, "time": 0.5, "recover": 0.9, "damage": 13.0, "speed": 12.0, "count": 5, "anim": &"Spell_Simple_Shoot"},
	"nova": {"kind": "nova", "range": 30.0, "windup": 1.1, "hit_t": 0.1, "time": 0.6, "recover": 1.1, "damage": 12.0, "speed": 8.0, "count": 14, "anim": &"Spell_Simple_Shoot"},
	"summon": {"kind": "summon", "range": 40.0, "windup": 1.2, "hit_t": 0.1, "time": 0.6, "recover": 1.0, "anim": &"Spell_Simple_Shoot"},
	"combo": {"kind": "combo", "range": 4.0, "windup": 0.55, "hit_t": 0.05, "time": 1.0, "recover": 1.0, "damage": 16.0, "reach": 3.0, "arc": 140.0, "anim": &"Sword_Attack"},
	"slam": {"kind": "slam", "range": 26.0, "windup": 1.0, "hit_t": 0.15, "time": 0.6, "recover": 1.3, "damage": 30.0, "radius": 3.6, "leap": true, "anim": &"Jump_Start"},
	"dash": {"kind": "lunge", "range": 15.0, "windup": 0.7, "hit_t": 0.0, "time": 0.75, "recover": 1.2, "damage": 24.0, "reach": 2.0, "speed": 18.0, "anim": &"Sword_Attack"},
}
const SUMMON_COOLDOWN := 16.0

var boss_name := ""
var title := ""
var phase := 1
var final_boss := false
var _patterns: Array = []
var _last := ""
var _since_summon := 99.0
var _windup_mult := 1.0


func setup_boss(data: Dictionary, difficulty: float) -> Boss:
	var base: String = data.get("base", "grunt")
	setup(base, 1.0, Color(data.get("color", "ff6050")))
	_def = _def.duplicate(true)
	_def.scale = float(data.get("scale", 2.0))
	_def.poise = true
	_def.token = false
	_def.erase("keep_away")
	_def.erase("cloak")
	_def.speed = 3.2
	max_health = float(data.get("health", 800.0)) * (0.85 + difficulty * 0.15) * Difficulty.value("health")
	health = max_health
	damage_mult = (1.0 + (difficulty - 1.0) * 0.6) * Difficulty.value("damage")
	boss_name = data.get("name", "")
	title = data.get("title", "")
	final_boss = data.get("final", false)
	xp = 150 + int(difficulty * 60)
	_patterns = data.get("patterns", ["volley"])
	var atks: Array = []
	for p in _patterns:
		atks.append(PATTERNS.get(p, PATTERNS.volley))
	_def.attacks = atks
	name = "Boss"
	return self


func _ready() -> void:
	super()
	aggro_range = 40.0
	_report()


func _report() -> void:
	Events.boss_changed.emit(boss_name, title, health / max_health, is_alive())


func take_hit(hit: Hit) -> bool:
	if hit.status.has("stun"):
		hit.status = hit.status.duplicate()
		hit.status.stun = minf(float(hit.status.stun), 0.8)
	hit.status.erase("root")
	var ok := super(hit)
	_report()
	if ok and phase == 1 and health > 0.0 and health <= max_health * 0.5:
		_enter_phase_two()
	return ok


func _on_damaged(hit: Hit) -> void:
	Sfx.play_at(&"hollow_hurt", global_position + Vector3.UP * 2.0, -2.0, randf_range(0.6, 0.75))
	if hit.kind == Hit.Kind.PULSE and hit.knockback.length() > 8.0:
		_knock = hit.knockback * 0.15


func _enter_phase_two() -> void:
	phase = 2
	_windup_mult = 0.75
	Sfx.play_at(&"boss_roar", global_position + Vector3.UP * 2.0, 2.0)
	Events.camera_shake_requested.emit(0.6)
	VFX.shockwave(get_parent(), global_position, color, 6.0, 0.7)
	Reactions.blast(global_position, 7.0, 3.0, 1.2)
	VFX.flash(get_parent(), global_position + Vector3.UP * 3.0, color, 10.0, 0.6)
	mat.set_shader_parameter("rim", color.lightened(0.35))
	phase_changed.emit(self, phase)
	if state not in [State.DEAD]:
		_release_token()
		_start_attack(PATTERNS.nova, _target())


func _choose_attack(dist: float) -> Dictionary:
	var ok: Array[String] = []
	for p: String in _patterns:
		var a: Dictionary = PATTERNS.get(p, {})
		if a.is_empty() or dist > float(a.range):
			continue
		if p == "summon" and _since_summon < SUMMON_COOLDOWN:
			continue
		if p == _last and _patterns.size() > 1:
			continue
		ok.append(p)
	if ok.is_empty():
		return {}
	var pick := ok[randi() % ok.size()]
	_last = pick
	var atk: Dictionary = PATTERNS[pick].duplicate()
	atk.windup = float(atk.windup) * _windup_mult
	atk.recover = float(atk.recover) * _windup_mult
	return atk


func _physics_process(delta: float) -> void:
	_since_summon += delta
	super(delta)


func _start_attack(atk: Dictionary, tgt: Node3D) -> void:
	super(atk, tgt)
	if atk.kind in ["nova", "summon"]:
		Telegraph.spawn(get_parent(), global_position, 2.2, float(atk.windup) / time_scale, color)
	elif atk.kind == "lunge" and tgt:
		facing = (tgt.global_position - global_position).normalized()
		facing.y = 0.0
		facing = facing.normalized()


func _execute(atk: Dictionary, tgt: Node3D) -> void:
	match String(atk.kind):
		"nova":
			var n := int(atk.count)
			for i in n:
				var dir := Vector3.FORWARD.rotated(Vector3.UP, TAU * i / n + randf() * 0.1)
				Projectile.fire(get_parent(), global_position + Vector3.UP * 1.3 + dir, dir * float(atk.speed), &"enemy", float(atk.damage) * damage_mult, color.lightened(0.2), self, 0.32)
			VFX.shockwave(get_parent(), global_position, color, 3.0, 0.4)
			Reactions.blast(global_position, 4.0, 0.0, 0.6)
			Sfx.play_at(&"bolt_fire", global_position + Vector3.UP * 2.0, 0.0, 0.7)
		"summon":
			_since_summon = 0.0
			VFX.burst(get_parent(), global_position + Vector3.UP * 2.0, color, 40, 5.0, 0.6)
			Sfx.play_at(&"boss_roar", global_position + Vector3.UP * 2.0, -4.0, 1.3)
			summon_requested.emit(self, 3 if phase == 1 else 4)
		"combo":
			for i in 3:
				get_tree().create_timer(i * 0.32 / maxf(time_scale, 0.25), false).timeout.connect(_combo_cut.bind(i, atk))
		"slam":
			if atk.get("leap", false):
				var from := global_position
				var land := _slam_at - (_slam_at - from).normalized() * 0.5
				land.y = from.y
				VFX.streak(get_parent(), from, land, color, 0.3)
				global_position = land
			_slam(_slam_at, atk)
		_:
			super(atk, tgt)


func _combo_cut(i: int, atk: Dictionary) -> void:
	if state == State.DEAD:
		return
	var tgt := _target()
	if tgt:
		var to := tgt.global_position - global_position
		to.y = 0
		if to.length() > 0.1:
			facing = to.normalized()
	_knock = facing * 5.0
	VFX.slash(get_parent(), global_position + Vector3.UP * 1.6, facing, color, float(atk.reach) + 0.4, 150.0, 0.5 if i % 2 == 0 else -0.5, i % 2 == 1, 0.25)
	Sfx.play_at(&"sword_swing_%d" % (i % 3), global_position + Vector3.UP * 1.5, 0.0, 0.8)
	if tgt:
		_melee(tgt, atk)


func _die(hit: Hit) -> void:
	super(hit)
	Events.boss_changed.emit(boss_name, title, 0.0, false)
	Sfx.play_at(&"boss_roar", global_position + Vector3.UP * 2.0, 0.0, 0.6)
	VFX.flash(get_parent(), global_position + Vector3.UP * 2.0, color, 12.0, 1.0)
	VFX.shockwave(get_parent(), global_position, color, 8.0, 1.0)
	Reactions.blast(global_position, 9.0, 0.0, 1.4)
	Events.camera_shake_requested.emit(0.7)

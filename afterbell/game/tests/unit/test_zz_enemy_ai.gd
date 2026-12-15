extends TestCase
## Master plan M1: enemies patrol, see in a cone with line of sight, hear
## close by, call allies, search the last seen spot, give up and walk home,
## retreat once at low health; difficulty scales them.

var _root: Node3D
var _player: Node3D


func before_each() -> void:
	Settings.set_value("gameplay/difficulty", "normal", false)
	_root = Node3D.new()
	add_child(_root)
	var floor_body := StaticBody3D.new()
	var cs := CollisionShape3D.new()
	var bs := BoxShape3D.new()
	bs.size = Vector3(120, 1, 120)
	cs.shape = bs
	cs.position.y = -0.5
	floor_body.add_child(cs)
	_root.add_child(floor_body)
	# A stand-in target in the "player" group that _target() accepts.
	_player = FakePlayer.new()
	_root.add_child(_player)


func after_each() -> void:
	Settings.set_value("gameplay/difficulty", "normal", false)
	if is_instance_valid(_root):
		_root.queue_free()
	await frames(2)


class FakePlayer extends Node3D:
	func _ready() -> void:
		add_to_group(&"player")

	func is_alive() -> bool:
		return true


func _enemy(kind := "grunt", at := Vector3.ZERO, face := Vector3(0, 0, 1)) -> Enemy:
	var e := Enemy.new()
	e.archetype = kind
	e.guard_chance = 0.0
	_root.add_child(e)
	e.global_position = at
	e.home = at
	e.facing = face
	return e


func _wall(at: Vector3) -> void:
	var body := StaticBody3D.new()
	var cs := CollisionShape3D.new()
	var bs := BoxShape3D.new()
	bs.size = Vector3(6, 4, 0.5)
	cs.shape = bs
	body.add_child(cs)
	_root.add_child(body)
	body.global_position = at + Vector3.UP * 2.0


func test_view_cone_and_hearing() -> void:
	var s := EnemySenses.new()
	assert_true(EnemySenses.in_view(Vector3(0, 0, 1), Vector3(0, 0, 5)), "ahead is seen")
	assert_false(EnemySenses.in_view(Vector3(0, 0, 1), Vector3(0, 0, -5)), "behind is not")
	var e := _enemy()
	await physics_frames(2)
	assert_true(s.perceives(e, Vector3(0, 0, 1), Vector3(0, 0, 9), 12.0), "seen ahead")
	assert_false(s.perceives(e, Vector3(0, 0, 1), Vector3(0, 0, -9), 12.0), "unseen behind")
	assert_true(s.perceives(e, Vector3(0, 0, 1), Vector3(0, 0, -3), 12.0), "heard close behind")
	assert_false(s.perceives(e, Vector3(0, 0, 1), Vector3(0, 0, 20), 12.0), "out of range")


func test_walls_block_sight() -> void:
	var e := _enemy()
	_wall(Vector3(0, 0, 4))
	await physics_frames(3)
	var s := EnemySenses.new()
	assert_false(s.perceives(e, Vector3(0, 0, 1), Vector3(0, 0, 9), 12.0), "wall hides the target")


func test_patrol_then_spot_and_call_allies() -> void:
	_player.global_position = Vector3(0, 0, -30)
	var e := _enemy("grunt", Vector3.ZERO)
	e.patrol.assign([Vector3(6, 0, 0), Vector3(0, 0, 0)])
	var ally := _enemy("grunt", Vector3(4, 0, -2), Vector3(0, 0, -1))
	await physics_frames(60)
	assert_eq(e.state, Enemy.State.PATROL, "walks its beat")
	assert_true(e.global_position.x > 0.3, "moved along the route")
	# step in front of the patroller
	_player.global_position = e.global_position + e.facing * 8.0
	ally.facing = Vector3(0, 0, -1)
	await physics_frames(30)
	assert_true(e.state in [Enemy.State.CHASE, Enemy.State.ORBIT, Enemy.State.WINDUP, Enemy.State.STRIKE, Enemy.State.RECOVER], "spotted and chasing")
	assert_false(ally.is_calm(), "ally answered the call")


func test_loses_target_searches_then_returns_home() -> void:
	var e := _enemy("grunt", Vector3.ZERO)
	_player.global_position = Vector3(0, 0, 8)
	await physics_frames(20)
	assert_false(e.is_calm(), "engaged")
	# vanish behind a wall far away
	_player.global_position = Vector3(0, 0, 40)
	_wall(Vector3(0, 0, 20))
	var saw_alert := false
	for i in 900:
		await physics_frames(1)
		if e.state == Enemy.State.ALERT:
			saw_alert = true
		if saw_alert and e.is_calm():
			break
	assert_true(saw_alert, "went to search")
	assert_true(e.is_calm(), "gave up")
	assert_true(e._home_dist() < 6.0 or e.state == Enemy.State.RETURN, "heading home")


func test_retreats_once_at_low_health() -> void:
	var e := _enemy("caster", Vector3.ZERO)
	_player.global_position = Vector3(0, 0, 4)
	await physics_frames(10)
	e.health = e.max_health * 0.2
	for i in 150:
		await physics_frames(1)
		if e.state == Enemy.State.RETREAT:
			break
	assert_eq(e.state, Enemy.State.RETREAT, "falls back")
	assert_true(e._retreated)
	await get_tree().create_timer(Enemy.RETREAT_TIME + 0.3, false, true).timeout
	assert_true(e.state != Enemy.State.RETREAT, "rejoins the fight")


func test_relentless_arena_enemy_never_gives_up() -> void:
	var e := _enemy("grunt", Vector3.ZERO)
	e.aggro()
	_player.global_position = Vector3(0, 0, -40)
	_wall(Vector3(0, 0, -20))
	await physics_frames(60)
	assert_false(e.state in [Enemy.State.ALERT, Enemy.State.RETURN, Enemy.State.IDLE], "keeps chasing")


func test_difficulty_scales_enemies() -> void:
	Settings.set_value("gameplay/difficulty", "hard", false)
	var hard := Enemy.new().setup("grunt", 1.0, Color.WHITE)
	Settings.set_value("gameplay/difficulty", "easy", false)
	var easy := Enemy.new().setup("grunt", 1.0, Color.WHITE)
	assert_true(hard.max_health > easy.max_health, "hard is tougher")
	assert_true(hard.damage_mult > easy.damage_mult, "hard hits harder")
	assert_true(Difficulty.value("windup") > 1.0, "easy gives more time to react")
	hard.free()
	easy.free()

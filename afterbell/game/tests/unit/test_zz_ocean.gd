extends TestCase
## Test the open sea (P1 ocean): DODGE at the surface dives, the head goes
## under and the breath meter runs, an empty breath drowns, air comes back
## at the surface, JUMP kicks back up to the surface, a current turns a
## swimmer back far out, the swell's CPU height matches its shape, and a
## region builds one sea volume the player swims in off the beach.

var _root: Node3D
var rg: Region


func before_each() -> void:
	Campaign.new_campaign()
	_root = Node3D.new()
	add_child(_root)


func after_each() -> void:
	if is_instance_valid(_root):
		_root.queue_free()
	if is_instance_valid(rg):
		rg.queue_free()
	rg = null
	Region.region_override = ""
	Campaign.new_campaign()
	await frames(2)


func _pool() -> WaterVolume:
	var body := StaticBody3D.new()
	var cs := CollisionShape3D.new()
	var bs := BoxShape3D.new()
	bs.size = Vector3(60, 1, 60)
	cs.shape = bs
	body.add_child(cs)
	body.position = Vector3(0, -8.5, 0)
	_root.add_child(body)
	var w := WaterVolume.make(Vector3(0, -4, 0), Vector3(40, 8, 40), false)
	_root.add_child(w)
	return w


func _player(at: Vector3) -> Player:
	var p := Player.new()
	p.add_to_group("player")
	_root.add_child(p)
	p.global_position = at
	return p


func test_dive_goes_under_and_breath_runs() -> void:
	_pool()
	var p := _player(Vector3(0, -1.3, 0))
	await physics_frames(6)
	assert_true(p.traversal.swimming, "afloat in deep water")
	assert_false(p.traversal.head_under(), "head above water at the surface")
	assert_true(p.request_dodge(), "DODGE while swimming is taken as a dive")
	assert_true(p.traversal.diving)
	await physics_frames(36)
	assert_true(p.traversal.head_under(), "dived under")
	assert_true(p.traversal.breath < PlayerTraversal.BREATH_MAX, "breath runs while under")
	assert_false(p.request_dodge() and not p.traversal.diving, "a second DODGE keeps diving")


func test_no_air_drowns_and_surface_refills() -> void:
	_pool()
	var p := _player(Vector3(0, -6.5, 0))
	await physics_frames(3)
	p.traversal.diving = true
	p.traversal.breath = 0.2
	var h0 := p.stats.health
	await physics_frames(60)
	assert_true(p.stats.health < h0, "out of air: drowning hurts")
	# up at the surface the air comes back fast
	p.traversal.diving = false
	p.global_position = Vector3(0, -1.3, 0)
	await physics_frames(36)
	assert_true(p.traversal.breath > 3.0, "breathing again at the surface")


func test_jump_kicks_back_to_surface() -> void:
	_pool()
	var p := _player(Vector3(0, -5.5, 0))
	await physics_frames(3)
	p.traversal.diving = true
	for i in 12:
		p.request_jump()
		await physics_frames(15)
		if not p.traversal.diving:
			break
	assert_false(p.traversal.diving, "kicked back up to swim at the surface")
	assert_true(p.global_position.y > -2.0)


func test_current_turns_swimmers_back() -> void:
	_pool()
	var p := _player(Vector3(15, -1.3, 0))
	p.traversal.sea_limit = 8.0
	await physics_frames(30)
	assert_true(p.velocity.x < -0.5, "pushed back toward the island")


func test_swell_height_is_bounded_and_flat_in_shallows() -> void:
	var amp := SeaWaves.amplitude(6.0, 0.0)
	assert_near(amp, SeaWaves.SWELL, 0.01)
	var hmax := 0.0
	for i in 50:
		hmax = maxf(hmax, absf(SeaWaves.height(i * 3.1, i * 1.7, amp, i * 0.37)))
	assert_true(hmax > 0.02, "the sea moves")
	assert_true(hmax <= amp + 0.001, "never above its amplitude")
	assert_eq(SeaWaves.amplitude(0.2, 1.0), 0.0, "flat on the beach")
	assert_true(SeaWaves.amplitude(6.0, 1.0) > amp, "higher swell in rain")


func test_region_sea_is_swimmable() -> void:
	Region.region_override = "ash"
	rg = (load(Region.SCENE_PATH) as PackedScene).instantiate()
	add_child(rg)
	await frames(3)
	assert_true(rg.ocean != null, "the region has an ocean")
	assert_near(rg.ocean.sea.surface, RegionBuilder.SEA_LEVEL, 0.01, "sea surface at sea level")
	assert_true(rg.player.traversal.sea_limit > 80.0)
	rg.player.global_position = Vector3(0, -1.2, 76)
	await physics_frames(8)
	assert_true(rg.player.traversal.swimming, "off the beach the player swims")
	assert_eq(rg.hud.swim_mode, "surface", "the HUD offers DIVE")

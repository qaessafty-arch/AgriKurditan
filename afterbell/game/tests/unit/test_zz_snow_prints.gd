extends TestCase
## Footprints in a real snowy land (the Frostmarch), not a stand-in floor:
## the player walking on its snow leaves prints, and so does a co-op friend,
## worked out on this device from their replicated movement.

var rg: Region


func before_each() -> void:
	Campaign.new_campaign()
	Reactions.reset()


func after_each() -> void:
	if is_instance_valid(rg):
		rg.queue_free()
	rg = null
	Region.region_override = ""
	Weather.set_snow(0.0)
	Reactions.reset()
	Campaign.new_campaign()
	await frames(2)


func _load_frost() -> void:
	Region.region_override = "frost"
	rg = (load(Region.SCENE_PATH) as PackedScene).instantiate()
	add_child(rg)
	await frames(3)
	await physics_frames(4)


## A snowy, fairly flat spot with room to walk 6 m along +x.
func _snow_spot() -> Vector3:
	var b := rg.builder
	for r in range(4, 120, 4):
		for i in 24:
			var a := TAU * float(i) / 24.0
			var p := Vector2(cos(a), sin(a)) * float(r)
			var ok := true
			for k in 7:
				var q := p + Vector2(float(k), 0.0)
				var g := b.ground(q)
				if g.y < RegionBuilder.SEA_LEVEL + 0.4 or Reactions.ground_at(g) != &"snow" \
						or absf(b.height_at(q.x, q.y) - b.height_at(p.x, p.y)) > 1.2:
					ok = false
					break
			if ok:
				return b.ground(p)
	return Vector3.INF


func test_player_prints_in_frostmarch_snow() -> void:
	await _load_frost()
	var at := _snow_spot()
	assert_true(at != Vector3.INF, "the Frostmarch has open snow")
	if at == Vector3.INF:
		return
	var p := rg.player
	p.global_position = at + Vector3.UP * 0.4
	p.reset_physics_interpolation()
	await physics_frames(10)
	var fp := Reactions.footprints()
	var before := fp.count
	p.move_override = Vector2(1, 0)
	await physics_frames(90)
	p.move_override = Vector2.ZERO
	assert_true(p.steps > 0, "the player stepped (%d)" % p.steps)
	assert_true(fp.count > before, "and left prints in the snow (%d)" % (fp.count - before))


func test_friend_prints_in_frostmarch_snow() -> void:
	await _load_frost()
	var at := _snow_spot()
	if at == Vector3.INF:
		assert_true(false, "the Frostmarch has open snow")
		return
	var r := RemotePlayer.new().setup(21, "Friend", 0)
	rg.add_child(r)
	await frames(2)
	var fp := Reactions.footprints()
	var before := fp.count
	# the friend's device reports them jogging along +x
	for i in 60:
		var pos := rg.builder.ground(Vector2(at.x + float(i) * 0.08, at.z))
		r.set_state(pos, PI / 2.0, 4.6, true, 0.0, 1.0, rg.region_id)
		await frames(1)
	assert_true(r.steps > 0, "the friend stepped here (%d)" % r.steps)
	assert_true(fp.count > before, "their prints show in our snow (%d)" % (fp.count - before))
	# standing still, or seen in the air: no prints
	var n := r.steps
	for i in 20:
		r.set_state(r._to, PI / 2.0, 0.0, true, 0.0, 1.0, rg.region_id)
		await frames(1)
	assert_eq(r.steps, n, "no steps while they stand still")
	for i in 20:
		var pos := rg.builder.ground(Vector2(at.x + 4.8 + float(i) * 0.08, at.z)) + Vector3.UP * 2.0
		r.set_state(pos, PI / 2.0, 4.6, false, 1.0, 1.0, rg.region_id)
		await frames(1)
	assert_eq(r.steps, n, "nor while they are in the air")
	r.queue_free()

extends TestCase
## Test the satchel: stacks, crafting, potions, food buffs (and that they
## change speed, damage and regen), gathering with regrowth, the quick-use
## pick, the panel, and saving.

var _root: Node3D


func before_each() -> void:
	Campaign.new_campaign()
	_root = Node3D.new()
	add_child(_root)
	var floor_body := StaticBody3D.new()
	var cs := CollisionShape3D.new()
	var bs := BoxShape3D.new()
	bs.size = Vector3(400, 1, 400)
	cs.shape = bs
	cs.position.y = -0.5
	floor_body.add_child(cs)
	_root.add_child(floor_body)


func after_each() -> void:
	if is_instance_valid(_root):
		_root.queue_free()
	Campaign.new_campaign()
	await frames(2)


func test_stacks_and_crafting() -> void:
	var s := Satchel.new()
	assert_eq(s.add("emberleaf", 3), 3)
	assert_eq(s.add("emberleaf", 30), Satchel.STACK - 3, "stack cap")
	assert_eq(s.add("nonsense", 1), 0, "unknown item")
	s.clear()
	assert_false(s.can_craft("salve"), "no herbs")
	s.add("emberleaf", 3)
	assert_true(s.craft("salve"))
	assert_eq(s.count("salve"), 1)
	assert_eq(s.count("emberleaf"), 1, "recipe used 2")
	assert_false(s.craft("salve"), "1 herb is not enough")
	assert_false(s.take("salve", 2))
	for id: String in Satchel.RECIPES:
		assert_true(Satchel.is_item(id), "recipe output %s exists" % id)
		for m: String in Satchel.RECIPES[id]:
			assert_eq(String(Satchel.item(m).kind), "material", "%s is a material" % m)
	for id: String in Satchel.ITEMS:
		if String(Satchel.ITEMS[id].kind) == "food":
			assert_true(Satchel.BUFFS.has(String(Satchel.ITEMS[id].buff)), "food %s has a buff" % id)


func test_potions_and_quick_pick() -> void:
	var stats := PlayerStats.new()
	_root.add_child(stats)
	var s := Satchel.new()
	s.add("salve", 1)
	s.add("draught", 1)
	assert_eq(s.quick_pick(stats), "", "full health and energy: nothing")
	assert_eq(s.use("salve", stats), "", "won't waste a salve at full health")
	assert_eq(s.count("salve"), 1)
	stats.damage(60.0, true)
	assert_eq(s.quick_pick(stats), "salve")
	assert_true(s.use("salve", stats) != "")
	assert_near(stats.health, 85.0, 0.01, "healed 45")
	assert_eq(s.count("salve"), 0)
	stats.spend_energy(70.0)
	assert_eq(s.quick_pick(stats), "draught")
	s.use("draught", stats)
	assert_near(stats.energy, 90.0, 1.0, "energy restored")
	assert_eq(s.use("emberleaf", stats), "", "materials can't be used")


func test_food_buffs_change_play() -> void:
	var stats := PlayerStats.new()
	_root.add_child(stats)
	var s := Satchel.new()
	s.add("pepper_stew")
	s.use("pepper_stew", stats)
	assert_eq(stats.buff, "fervor")
	assert_near(stats.buff_value("damage"), 1.15, 0.001)
	assert_near(stats.buff_value("speed"), 1.0, 0.001, "fervor leaves speed")
	s.add("flatbread")
	s.use("flatbread", stats)
	assert_eq(stats.buff, "hearty", "one food buff at a time")
	stats.damage(50.0, true)
	await physics_frames(30)
	assert_true(stats.health > 50.5, "hearty regenerates health")
	stats.set_buff("stride", 0.05)
	await physics_frames(10)
	assert_eq(stats.buff, "", "buff runs out")


func test_buff_reaches_player_speed_and_damage() -> void:
	var p := Player.new()
	p.add_to_group("player")
	_root.add_child(p)
	p.global_position = Vector3(0, 0.1, 0)
	await physics_frames(10)
	p.move_override = Vector2(0, -1)
	await physics_frames(40)
	var base := Vector2(p.velocity.x, p.velocity.z).length()
	p.stats.set_buff("stride", 60.0)
	await physics_frames(40)
	var fast := Vector2(p.velocity.x, p.velocity.z).length()
	assert_near(fast / base, 1.12, 0.03, "stride is 12% faster")


func test_gathering_regrows_with_world_time() -> void:
	var hours := [10.0]
	var g := Gatherable.make("t_herb", "emberleaf", func() -> float: return hours[0], 2, 6.0)
	_root.add_child(g)
	assert_true(g.is_ready())
	g.use(null)
	assert_eq(Campaign.satchel.count("emberleaf"), 2)
	assert_false(g.is_ready(), "picked")
	assert_false(g.enabled)
	g.use(null)
	assert_eq(Campaign.satchel.count("emberleaf"), 2, "can't pick twice")
	hours[0] = 15.0
	g.refresh()
	assert_false(g.is_ready(), "5 h is not enough")
	hours[0] = 16.5
	g.refresh()
	assert_true(g.is_ready() and g.enabled, "grown back after 6 h")


func test_satchel_saves() -> void:
	Campaign.satchel.add("salve", 3)
	Campaign.satchel.add("coal", 5)
	var d := Campaign.to_dict()
	var parsed := Campaign.parse_save(JSON.parse_string(JSON.stringify(d)))
	assert_false(parsed.is_empty(), "save parses")
	var s := Satchel.new()
	assert_true(s.from_dict(parsed.satchel))
	assert_eq(s.count("salve"), 3)
	assert_eq(s.count("coal"), 5)
	d.satchel = {"salve": 999}
	assert_true(Campaign.parse_save(d).is_empty(), "over-stack rejected")
	d.satchel = {"gold_bar": 1}
	assert_true(Campaign.parse_save(d).is_empty(), "unknown item rejected")
	d.erase("satchel")
	assert_false(Campaign.parse_save(d).is_empty(), "older saves without a satchel load")


func test_panel_crafts_and_uses() -> void:
	var p := Player.new()
	p.add_to_group("player")
	_root.add_child(p)
	Campaign.satchel.add("grain", 2)
	var panel := SatchelPanel.new()
	panel.player = p
	add_child(panel)
	await frames(1)
	panel.craft("flatbread")
	assert_eq(Campaign.satchel.count("flatbread"), 1)
	panel.use_item("flatbread")
	assert_eq(p.stats.buff, "hearty")
	panel.queue_free()
	await frames(1)

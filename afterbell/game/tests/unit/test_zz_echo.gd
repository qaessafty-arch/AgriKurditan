extends TestCase
## End-to-end Stage 5 slice: the Echo Realm region, its quests, the
## waystones to Greece, the Hollow Hound, and the bestiary filling in.

var rg: Region


func before_each() -> void:
	Campaign.new_campaign()
	Campaign.unlocked_chapter = 3


func after_each() -> void:
	get_tree().paused = false
	Engine.time_scale = 1.0
	Enemy.time_scale = 1.0
	if is_instance_valid(rg):
		rg.queue_free()
	Region.region_override = ""
	Region.arrive_from = ""
	Campaign.new_campaign()
	await frames(2)


func _open(id := "echo") -> void:
	Region.region_override = id
	rg = (load(Region.SCENE_PATH) as PackedScene).instantiate()
	add_child(rg)
	await physics_frames(4)
	rg.clock_running = false


func _pump(seconds: float, done: Callable) -> bool:
	var end := Time.get_ticks_msec() + int(seconds * 1000.0)
	while Time.get_ticks_msec() < end:
		var box: DialogueBox = rg.hud.dialogue
		if box.is_open():
			box._next()
		rg.player.stats.heal(10000.0)
		if done.call():
			return true
		await get_tree().physics_frame
	return bool(done.call())


func _talk_to(id: String) -> void:
	var n: NPC = rg.npcs[id]
	n.talk.use(rg.player)
	await _pump(5.0, func() -> bool: return not rg._talking)


func test_echo_region_builds() -> void:
	await _open()
	assert_eq(rg.region_id, "echo")
	assert_eq(rg.npcs.size(), 3)
	assert_eq(rg.urns.size(), 6, "six singing crystals")
	assert_true(rg.urns[0].name.begins_with("Crystal_"), "crystals, not urns")
	assert_true(rg.gate == null, "no sea gate here")
	assert_eq(rg.portals.size(), 1)
	await physics_frames(20)
	assert_true(rg.player.is_on_floor(), "player stands on the terrain")
	assert_eq(rg.camps[0].enemies.size(), 4, "the shard field is occupied")
	var beacon := rg.builder.root.get_node("Beacon") as OmniLight3D
	assert_near(beacon.light_energy, 0.0, 0.001, "the lighthouse is dark until relit")


func test_relighting_the_lighthouse() -> void:
	await _open()
	await _talk_to("maren")
	assert_true(Campaign.quests.is_active("q_echo_light"))
	assert_eq(int(Campaign.quests.states.q_echo_light.step), 1, "on to the crystals")
	for i in 4:
		rg.urns[0].take_hit(Hit.make(10.0, Hit.Kind.LIGHT, rg.player))
		await _pump(3.0, func() -> bool: return not rg.hud.dialogue.is_open())
		await physics_frames(2)
	assert_eq(int(Campaign.quests.states.q_echo_light.step), 2, "four shards collected")
	await _talk_to("maren")
	assert_true(Campaign.quests.is_done("q_echo_light"))
	rg._apply_time(true)
	var beacon := rg.builder.root.get_node("Beacon") as OmniLight3D
	assert_true(beacon.light_energy > 0.5, "the lamp burns again")
	assert_true(Campaign.quests.can_start("q_drowned_choir"), "and Sefa's quest opens")


func test_waystones_link_the_regions() -> void:
	Campaign.unlocked_chapter = 2
	await _open()
	var ring: Portal = rg.portals[0]
	assert_true(ring.standalone, "the waystone is the starter portal's ring")
	ring.awaken_point.interacted.emit(rg.player)
	assert_false(ring.is_open() or ring.state == Portal.State.OPENING, "Greece is still closed at Chapter Two")
	rg.queue_free()
	await frames(2)
	Campaign.unlocked_chapter = 3
	await _open()
	ring = rg.portals[0]
	assert_eq(ring.state, Portal.State.DORMANT, "asleep until touched")
	ring.awaken_point.interacted.emit(rg.player)
	assert_eq(ring.state, Portal.State.OPENING, "touching it wakes the ring")
	assert_true(bool(Campaign.world.flags.get("portal:waystone_echo", false)), "and the touch is remembered")
	assert_true(await _pump(3.0, func() -> bool: return ring.is_open()), "the ring opens")
	# arriving in Greece from the Echo Realm puts the player at its waystone
	rg.queue_free()
	await frames(2)
	Region.arrive_from = "echo"
	await _open("greece")
	var ws: Vector3 = rg.builder.waystones["waystone_aegean"]
	var p := rg.player.global_position
	assert_true(Vector2(p.x - ws.x, p.z - ws.z).length() < 5.0, "arrives by the Aegean waystone")
	assert_eq(Region.arrive_from, "", "the arrival is consumed")


func test_hollow_hound_is_beaten_once() -> void:
	Campaign.quests.start("q_echo_hounds")
	Campaign.quests.states.q_echo_hounds = {"step": 2, "count": 0, "done": true}
	await _open()
	await _talk_to("maren")    # first the lighthouse offer
	Campaign.quests.start("q_hollow_hound")
	# leaving the shore puts it back to sleep
	var far := rg.spawn_miniboss("hollow_hound")
	await physics_frames(3)
	assert_false(is_instance_valid(far) and not far.is_queued_for_deletion(), "it sleeps when the player is far")
	assert_false(rg.minibosses.has("hollow_hound"))
	# walking onto the tide steps wakes it
	rg.player.teleport_to(rg.builder.area_center("tide_steps") + Vector3(4, 1, 0))
	await _pump(2.0, func() -> bool: return rg.minibosses.has("hollow_hound"))
	assert_true(rg.minibosses.has("hollow_hound"), "reaching the steps wakes it")
	var b: Boss = rg.minibosses.hollow_hound
	b.take_hit(Hit.make(1e9, Hit.Kind.HEAVY, rg.player))
	await _pump(4.0, func() -> bool: return Campaign.world.flags.get("hound_defeated", false))
	await physics_frames(5)
	assert_true(Campaign.world.flags.get("hound_defeated", false), "defeat recorded")
	assert_eq(int(Campaign.quests.states.q_hollow_hound.step), 1, "the quest moves on to Maren")
	assert_eq(int(Campaign.bestiary.get("hollow_hound", 0)), 1, "bestiary entry unlocked")
	rg._area = "tide_steps"
	rg._check_minibosses()
	assert_false(rg.minibosses.has("hollow_hound"), "it never returns")


func test_chapter_select_lists_the_echo_realm() -> void:
	Campaign.unlocked_chapter = 2
	var sel := ChapterSelect.new()
	add_child(sel)
	await frames(1)
	var b := sel.find_child("Region_echo", true, false) as Button
	assert_true(b != null and not b.disabled, "open from Chapter Two")
	sel.queue_free()

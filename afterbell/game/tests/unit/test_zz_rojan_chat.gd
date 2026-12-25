extends TestCase
## Anyone in a village can be spoken to (RojanChat): the nearest villager
## answers by their work; friends warn and give, now and then.

var rj: Rojan


func before_each() -> void:
	Campaign.new_campaign()


func after_each() -> void:
	if is_instance_valid(rj):
		rj.queue_free()
	rj = null
	await frames(2)


func test_words_for_every_work() -> void:
	for r: String in HostsRojan.VILLAGER:
		for n in 5:
			var l := HostsRojan.villager(r, n)
			assert_true(l.size() == 1 and str(l[0][1]).length() > 8, "%s %d" % [r, n])
	assert_eq(RojanChat.direction(Vector3(0, 0, -5)), "north")
	assert_eq(RojanChat.direction(Vector3(5, 0, 5)), "south-east")
	assert_eq(RojanChat.direction(Vector3(-5, 0, 0)), "west")


func test_a_villager_answers_and_a_friend_helps() -> void:
	Campaign.world.hour = 10.0
	rj = (load(Rojan.SCENE_PATH) as PackedScene).instantiate()
	add_child(rj)
	await physics_frames(20)
	var id := "mill_hamlet"
	var g := rj.terrain.place_point(id)
	rj.chunks.build_all_now(g)
	rj.player.teleport_to(g + Vector3.UP * 0.3)
	var folk: RojanFolk
	for i in 200:
		await physics_frames(3)
		folk = rj.settlements.get_node_or_null("Folk_" + id) as RojanFolk
		if folk and folk.people.size() >= 3:
			break
	assert_true(folk != null and folk.people.size() >= 3, "people are about")
	if folk == null or folk.people.is_empty():
		return
	var chat := rj.hosts.chat
	var v: Node3D = folk.people[1]
	rj.player.teleport_to(v.global_position + Vector3(0.9, 0.2, 0.0))
	await physics_frames(20)
	assert_true(chat.point.enabled and chat.who != null, "somebody can be spoken to")
	assert_eq(chat.place, id, "and we know where")
	# a stranger gets words, no gifts
	rj.grenades.left = 0
	chat.talk()
	await frames(3)
	assert_true(rj.mission.talking, "they talk")
	rj.hud.dialogue.finished.emit()
	await frames(5)
	assert_eq(chat.gifts, 0, "nothing for a stranger")
	rj.hosts.standing[id] = RojanHosts.FRIEND
	chat.find()
	chat.talk()
	await frames(3)
	assert_eq(rj.grenades.left, RojanGrenades.CARRIED, "a friend's bag is filled")
	assert_eq(chat.gifts, 1)
	rj.hud.dialogue.finished.emit()
	await frames(5)
	rj.grenades.left = 1
	chat.find()
	chat.talk()
	await frames(3)
	assert_eq(rj.grenades.left, 1, "not every time")
	# shots scare them: nobody to talk to
	rj.hud.dialogue.finished.emit()
	await frames(3)
	folk.heard_shot(null, folk.global_position, 200.0)
	chat.find()
	assert_false(chat.point.enabled, "frightened people do not chat")

extends TestCase
## Another player's ride on the Rojan map (F47): drawn as a puppet that
## carries them and cannot be used here; nonsense is refused.

var r: RemotePlayer


func before_each() -> void:
	RideMount.terrain = null
	r = RemotePlayer.new().setup(7, "Friend", 0, "peshmerga")
	add_child(r)
	r.set_state(Vector3.ZERO, 0.0, 0.0, true, 0.0, 1.0, Net.ROJAN)


func after_each() -> void:
	if is_instance_valid(r):
		r.queue_free()
	await frames(3)


func test_only_words_that_make_sense_are_believed() -> void:
	for ok: Array in [["horse", "ground"], ["horse", "leap"], ["eagle", "air"], ["eagle", "landing"], ["offroader", "drive"]]:
		assert_true(RemoteRide.fits(ok[0], ok[1]), str(ok))
	for bad: Array in [["horse", "air"], ["horse", "drive"], ["offroader", "air"], ["offroader", ""], ["eagle", "leap"], ["eagle", "sea"], ["dragon", "ground"], ["", ""], ["res://x.tscn", "ground"]]:
		assert_false(RemoteRide.fits(bad[0], bad[1]), str(bad))
		r.ride.word(bad[0], bad[1], Vector3.ZERO, 0.0, 0.0, 0.0)
		assert_false(r.ride.on(), "nothing is made of %s" % str(bad))


func test_a_friend_is_carried_and_set_down() -> void:
	for k: Array in [["horse", "ground", 0.4, 1.0], ["eagle", "ground", 1.0, 2.2], ["offroader", "drive", -0.6, 0.6]]:
		for i in 25:
			r.set_mount(k[0], k[1], Vector3(i * 0.2, 0.58 if k[0] == "offroader" else 0.0, 0.0), PI * 0.5, 0.0, 0.0, "")
			await frames(2)
		assert_eq(r.ride.kind, k[0])
		assert_true(r.ride.node.global_position.x > 2.0, "%s follows (%.1f)" % [k[0], r.ride.node.global_position.x])
		assert_between(r.global_position.y, k[2], k[3], "%s carries them" % k[0])
		if r.ride.node is RideMount:
			assert_false((r.ride.node as RideMount).can_mount(null), "it is not ours to ride")
		else:
			assert_false((r.ride.node as Offroader).can_enter(), "nor to drive")
		r.set_mount("", "", Vector3.ZERO, 0.0, 0.0, 0.0, "")
		assert_false(r.ride.on(), "and they are down when they say so")
		var left: Node3D = r.ride.parked.get(k[0])
		assert_true(is_instance_valid(left) and left.is_inside_tree(), "the %s stands where they left it" % k[0])
		r.set_mount(k[0], k[1], left.global_position, PI * 0.5, 0.0, 0.0, "")
		assert_eq(r.ride.node, left, "and is the one they ride again")
		r.set_mount("", "", Vector3.ZERO, 0.0, 0.0, 0.0, "")
	assert_eq(r.ride.parked.size(), 3)
	var all := r.ride.parked.values()
	r.queue_free()
	await frames(3)
	for n: Variant in all:
		assert_false(is_instance_valid(n), "when they leave the game, it goes too")


func test_a_friends_horse_has_its_coat() -> void:
	for k: String in ["horse", "horse_grey", "horse_black", "horse_chestnut"]:
		assert_true(RemoteRide.fits(k, "leap"), k)
		r.set_mount(k, "ground", Vector3.ZERO, 0.0, 0.0, 0.0, "")
		assert_eq((r.ride.node as RojanHorse).coat, k.trim_prefix("horse").trim_prefix("_").capitalize(), k)
		r.set_mount("", "", Vector3.ZERO, 0.0, 0.0, 0.0, "")
	assert_false(RemoteRide.fits("horse_zebra", "ground"), "no other coat")


func test_hands_on_the_wheel() -> void:
	r.set_mount("offroader", "drive", Vector3(0, 0.58, 0), 0.0, 0.0, 0.0, "")
	var sk := r.model.skeleton
	var seen := {}
	sk.skeleton_updated.connect(func() -> void:
		for s: String in ["hand_l", "hand_r"]:
			seen[s] = r.model.bone_global_position(s))
	await physics_frames(60)
	var car := r.ride.node as Offroader
	var hub := car.wheel_plane().origin
	for s: String in ["hand_l", "hand_r"]:
		var d := (seen[s] as Vector3).distance_to(hub)
		assert_between(d, 0.12, 0.34, "%s at the rim (%.2f m from the hub)" % [s, d])
	assert_true(((seen["hand_l"] as Vector3) - (seen["hand_r"] as Vector3)).length() > 0.22, "one each side")
	assert_true(WheelHands.grip(1, 1.0).y < WheelHands.grip(1, 0.0).y, "turned left the left hand goes down")

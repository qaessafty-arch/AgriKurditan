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
		assert_false(r.ride.on(), "and is gone when they get down")

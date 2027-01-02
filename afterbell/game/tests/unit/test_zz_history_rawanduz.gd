extends HistoryCase
## Rawanduz, played from its first step to its last on its own land, and what
## is its own: the bridge that burns, the guns that are spiked, the two sides
## its army stands on.


func before_each() -> void:
	chapter_id = "rawanduz"


func test_everyone_and_every_goal_stands_on_ground() -> void:
	await all_stand_on_ground()


func test_the_whole_chapter_can_be_played() -> void:
	await play_through(["plan"])


## A bridge that has burnt carries nobody; before, nobody falls off its side.
func test_the_bridge_carries_until_it_is_burnt() -> void:
	await _open()
	era.film.skip()
	var space := era.get_world_3d().direct_space_state
	var mid := Vector3(-100, RawanduzLand.BRIDGE_Y, 6)
	for state: Array in [["bridge", true], ["siege", false]]:
		era.stage.put(state[0])
		await physics_frames(3)
		var q := PhysicsRayQueryParameters3D.create(mid + Vector3.UP * 1.5, mid + Vector3.DOWN * 1.5, 1)
		assert_eq(not space.intersect_ray(q).is_empty(), state[1], "the deck, in " + state[0])
		for side: float in [-1.0, 1.0]:
			var r := PhysicsRayQueryParameters3D.create(mid + Vector3.UP, mid + Vector3(0, 1.0, side * 3.0), 1)
			assert_eq(not space.intersect_ray(r).is_empty(), state[1], "its rail, in " + state[0])
	await _shut()


## The village is never seen from the attackers' side, and its page says so
## without softening it.
func test_what_was_done_is_told_plainly() -> void:
	var c := HistoryBook.chapter("rawanduz")
	assert_eq(c.codex.yazidis.kind, "documented")
	assert_true(str(c.codex.yazidis.text).contains("genocides"))
	for b: Dictionary in c.beats:
		if b["do"] != "fight" or HistoryRules.state_at(c, c.beats.find(b)) != "village":
			continue
		for w: Array in b.waves:
			for f: Array in w:
				assert_true(f.size() < 4 or f[3][0] != "yazidi", "nobody is asked to strike at them")
		assert_true(b.friends.any(func(f: Array) -> bool: return f[0] == "xelef"), "they stand beside the player")


## The new army is dressed alike; the hills are not.
func test_the_army_that_comes_is_the_chapters_own() -> void:
	assert_eq(HistoryBook.chapter("rawanduz").army, "nizam")
	assert_eq(HistoryBook.chapter("dimdim").army, "safavid")
	for c: String in ["rawanduz", "dimdim"]:
		var army: String = HistoryBook.chapter(c).army
		assert_true(PeriodDress.DYES.has(army) and EraStage.ARMS.has(army), army)

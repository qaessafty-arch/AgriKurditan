extends TestCase
## The horse is heard from recordings of real ones, never twice the same in a
## row (owner, 2027-01-02: "bad sound for horse").


func test_every_recording_is_there_and_short() -> void:
	for id: StringName in Sfx.TAKES:
		for k in int(Sfx.TAKES[id]):
			var s := Sfx.stream(id if k == 0 else StringName("%s_%d" % [id, k + 1]))
			assert_true(s != null, "%s %d" % [id, k + 1])
			assert_true(s.get_length() < (0.3 if String(id).begins_with("hoof") else (5.5 if id == &"wolf_howl" else 3.0)), "%s %d: %.2f s" % [id, k + 1, s.get_length()])


func test_no_hoof_falls_twice_the_same() -> void:
	var was := &""
	var met := {}
	for i in 200:
		var now := Sfx.take(&"hoof_hard")
		assert_true(now != was, "%s again" % now)
		was = now
		met[now] = true
	assert_eq(met.size(), int(Sfx.TAKES[&"hoof_hard"]), "all are used")
	assert_eq(Sfx.take(&"whistle"), &"whistle", "what there is one of stays itself")

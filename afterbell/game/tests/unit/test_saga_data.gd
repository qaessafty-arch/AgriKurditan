extends TestCase
## The story's data (docs/SAGA.md): every step can be played, every place,
## thing, page of evidence and person it names is there, choices matter as
## told, and a save is whole or refused.

const NEEDS := {
	"reach": ["at", "near"], "talk": ["who", "lines"], "look": ["id", "thing", "at", "prompt", "lines"], "gather": ["marks"],
	"radio": ["at", "stations", "lines"], "puzzle": ["who", "ask", "wrong", "lines"], "sneak": ["at", "near", "back", "watch"],
	"guide": ["who", "at", "near"], "ending": ["who", "ask"]}
const THINGS := ["radio", "stones", "bench", "lamp", "paper", "board", "pot", "peg", "crate", "ash", "fire", "generator"]


func _tales() -> Array:
	return SagaRules.chapters() + SagaRules.sides() + SagaRules.legends()


func _places(v: Variant, out: Array) -> void:
	if v is Array:
		if v.size() == 3 and v[0] is String and (v[1] is int or v[1] is float) and (v[2] is int or v[2] is float):
			out.append(v)
		else:
			for x: Variant in v:
				_places(x, out)
	elif v is Dictionary:
		for x: Variant in v.values():
			_places(x, out)


func _texts(v: Variant, out: Array) -> void:
	if v is Array:
		if v.size() == 2 and v[0] is String and v[1] is String:
			out.append(v[1])
		else:
			for x: Variant in v:
				_texts(x, out)
	elif v is Dictionary:
		for k: Variant in v:
			if k in ["text", "say", "summary", "about"] and v[k] is String:
				out.append(v[k])
			else:
				_texts(v[k], out)


func test_there_are_as_many_tales_as_the_owner_wrote() -> void:
	assert_eq(SagaRules.chapters().size(), 12)
	assert_eq(SagaRules.sides().size(), 24)
	assert_eq(SagaRules.legends().size(), 12)
	assert_eq(QuestsEcho.ORDER.size(), 6)
	assert_eq(SagaThree.ENDINGS.keys(), SagaRules.EVERY_ENDING)
	var ids := {}
	for t: Dictionary in _tales():
		assert_false(ids.has(t.id), "%s once" % t.id)
		ids[t.id] = true


func test_every_step_has_what_it_needs() -> void:
	for t: Dictionary in _tales():
		assert_true((t.beats as Array).size() > 0, t.id)
		for i in (t.beats as Array).size():
			var b: Dictionary = t.beats[i]
			var at := "%s step %d" % [t.id, i]
			assert_true(NEEDS.has(b.get("do", "")), at)
			for k: String in NEEDS.get(b.get("do", ""), []):
				assert_true(b.has(k), "%s has %s" % [at, k])
			assert_true(b.get("text", "") != "", "%s tells the player what to do" % at)
			var cast := SagaRules.cast(t.id, i)
			for w: Variant in (b.who if b.get("who") is Array else [b.get("who", "")]):
				assert_true(w == "" or cast.has(w), "%s: %s stands somewhere" % [at, w])
			for m: Dictionary in [b] + b.get("marks", []):
				if m.has("thing"):
					assert_true(m.thing in THINGS, "%s: %s can be built" % [at, m.thing])
				if m.get("evidence", "") != "":
					assert_true(SagaThree.EVIDENCE.has(m.evidence), "%s: %s" % [at, m.evidence])
				if m.has("who") and m != b:
					assert_true(cast.has(m.who), "%s: %s stands somewhere" % [at, m.who])
			if b["do"] == "puzzle":
				assert_eq(b.ask.choices.filter(func(o: Dictionary) -> bool: return o.get("right", false)).size(), 1, "%s has one right answer" % at)
			if b["do"] == "radio":
				for s: Dictionary in b.stations:
					assert_between(float(s.on), RadioTuner.LOW, RadioTuner.HIGH, at)


func test_every_place_is_on_the_map() -> void:
	for t: Dictionary in _tales():
		var all := []
		_places(t, all)
		for p: Array in all:
			assert_true(p[0] == "bedeng" or RojanTerrain.PLACES.has(p[0]), "%s: %s" % [t.id, p[0]])


func test_nobody_says_more_than_the_box_holds() -> void:
	for t: Dictionary in _tales():
		var all := []
		_texts(t, all)
		for s: String in all:
			assert_true(s.length() < 236, "%s: %s" % [t.id, s])


func test_choices_are_kept_and_can_be_found_again() -> void:
	for t: Dictionary in _tales():
		var asked := SagaRules.asks(t.id)
		var seen := {}
		for i in (t.beats as Array).size():
			for m: String in [""] + (t.beats[i] as Dictionary).get("marks", []).map(func(x: Dictionary) -> String: return x.id):
				for l: Variant in SagaRules.lines(t.id, i, m, {}):
					if l is Dictionary and l.has("choices"):
						assert_true(asked.has(l.choices[0].key), "%s is a question" % l.choices[0].key)
						seen[l.choices[0].key] = true
						for o: Dictionary in l.choices:
							assert_false(SagaRules.option(o.key, o.id).is_empty(), "%s %s" % [o.key, o.id])
		assert_eq(seen.size(), asked.size(), "%s: every question is asked" % t.id)


func test_the_light_wants_nothing_left_undone_and_can_be_reached() -> void:
	var st := SagaRules.fresh()
	# the best answers there are: for every question the first option that
	# leaves nothing undone
	for t: Dictionary in _tales():
		for key: String in SagaRules.asks(t.id):
			for o: Dictionary in SagaRules.asks(t.id)[key]:
				var bad := SagaThree.UNDONE.any(func(u: Array) -> bool: return (o.get("set", {}) as Dictionary).has(u[0]) and o["set"][u[0]] in u[1])
				if not bad:
					st.chose[key] = o.id
					break
	assert_true(SagaRules.undone(st).is_empty(), "%s" % [SagaRules.undone(st)])
	assert_eq(SagaRules.ending("light", st), "light")
	# and each thing left undone keeps it away, saying which
	for u: Array in SagaThree.UNDONE:
		var spoilt := false
		for t: Dictionary in _tales():
			for key: String in SagaRules.asks(t.id):
				for o: Dictionary in SagaRules.asks(t.id)[key]:
					if (o.get("set", {}) as Dictionary).get(u[0]) in u[1] and not spoilt:
						spoilt = true
						var s2: Dictionary = st.duplicate(true)
						s2.chose[key] = o.id
						assert_eq(SagaRules.ending("light", s2), "banner", u[0])
						assert_eq(SagaRules.ending_lines("light", s2), u[2], u[0])
		assert_true(spoilt, "%s can be left undone" % u[0])
	for e: String in ["banner", "silent", "fire"]:
		assert_eq(SagaRules.ending(e, st), e)


func test_a_save_comes_back_whole_and_a_broken_one_is_refused() -> void:
	var st := SagaRules.fresh()
	st.done = [SagaRules.chapters()[0].id]
	st.tale = SagaRules.chapters()[1].id
	st.beat = 1
	var key: String = SagaRules.asks(SagaRules.chapters()[0].id).keys()[0]
	st.chose[key] = SagaRules.asks(SagaRules.chapters()[0].id)[key][0].id
	var raw := {"version": 1, "state": st, "at": [10.0, -20.0], "hour": 17.5}
	var back: Dictionary = SagaSave.parse(JSON.parse_string(JSON.stringify(raw)))
	assert_eq(back.state, st)
	assert_eq(back.at, Vector2(10, -20))
	for bad: Variant in [null, 4, [], {}, {"version": 2}]:
		assert_true(SagaSave.parse(bad).is_empty(), str(bad))
	for change: Array in [["at", [1e9, 0]], ["at", ["a", 0]], ["at", [NAN, 0]], ["hour", INF], ["hour", "x"], ["state", 7]]:
		var r := raw.duplicate(true)
		r[change[0]] = change[1]
		assert_true(SagaSave.parse(r).is_empty(), str(change))
	for change: Array in [["tale", "nowhere"], ["tale", 3], ["beat", 900], ["beat", -1], ["beat", "1"], ["beat", NAN], ["done", ["nowhere"]], ["done", "all"],
			["chose", {"what_remains.0.0": "x"}], ["chose", {4: 4}], ["found", ["gold"]], ["endings", ["win"]], ["got", [1]]]:
		var r := raw.duplicate(true)
		r.state[change[0]] = change[1]
		assert_true(SagaSave.parse(r).is_empty(), str(change))


func test_a_watcher_sees_ahead_and_less_of_one_who_keeps_low() -> void:
	var at := Vector3.ZERO
	assert_true(SagaPerson.would_see(at, 0.0, Vector3(0, 0, 15), false), "ahead")
	assert_false(SagaPerson.would_see(at, 0.0, Vector3(0, 0, 15), true), "low")
	assert_false(SagaPerson.would_see(at, 0.0, Vector3(0, 0, -6), false), "behind")
	assert_true(SagaPerson.would_see(at, 0.0, Vector3(0, 0, -1), true), "touching")
	assert_false(SagaPerson.would_see(at, 0.0, Vector3(0, 0, 40), false), "far")


func test_the_radio_is_clear_only_at_a_station() -> void:
	var list := [{"on": 91.0, "say": "a"}, {"on": 101.5, "say": "b"}]
	assert_eq(RadioTuner.reception(list, 91.2), [0, 1.0])
	assert_eq(RadioTuner.reception(list, 101.5)[0], 1)
	assert_between(RadioTuner.reception(list, 92.0)[1], 0.01, 0.99)
	assert_eq(RadioTuner.reception(list, 96.0), [-1, 0.0])

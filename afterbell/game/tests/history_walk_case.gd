class_name HistoryWalkCase
extends HistoryCase
## A chapter gone through on foot: from wherever a step begins the player is
## really walked to each of its goals, with the real controls and the real
## ground. Nobody is put down at a goal (HistoryCase does that).

const TOUCH := 2.0             ## how near one comes to a thing or a person: an arm less than the game asks
const TRIES := 4

var legs := 0
var roads := false             ## walking for its own sake: the story stands still
var metres := 0.0


func _here() -> Vector3:
	return era.player.global_position


## Walks to within `near` of `to`; says what went wrong, or "".
func walk_to(to: Vector3, near: float) -> String:
	var why := ""
	for n in TRIES:
		# first a way with room at both shoulders, as anybody goes round a corner
		var f: RouteFinder
		var way := PackedVector3Array()
		for wide: float in [0.5, 0.31]:
			f = RouteFinder.new(era.get_world_3d().direct_space_state, [era.player.get_rid()], wide)
			f.bounds = era.stage.state.get("bounds")
			f.lost = era.stage.place.lost_in
			way = f.find(_here(), to, near)
			if not way.is_empty():
				break
		if way.is_empty():
			return why + (", then " if why != "" else "") + "no way on foot from %s to %s: nearest %s" % [_here().round(), to.round(), f.nearest.snappedf(0.1)]
		why = await _follow(way, to, near)
		if why == "":
			return ""
	return why


func _follow(way: PackedVector3Array, to: Vector3, near: float) -> String:
	var at := 0
	var still := 0
	var last := _here()
	var busy: int = era.story.state.beat
	Input.action_press(InputActions.MOVE_FORWARD)
	var why := ""
	while true:
		var me := _here()
		while at < way.size() - 1 and Vector2(me.x - way[at].x, me.z - way[at].z).length() < 0.4:
			at += 1
		if era.story.state.beat != busy or (era.story.busy and not roads) or era.story.fight:
			break          # the story has gone on: they are there
		var d := Vector2(way[at].x - me.x, way[at].z - me.z)
		if at == way.size() - 1 and (d.length() < 0.35 or Vector2(me.x - to.x, me.z - to.z).length() < near):
			break
		d = d.normalized()
		era.rig.yaw = atan2(-d.x, -d.y)
		era.player.stats.heal_full()
		await get_tree().physics_frame
		await get_tree().process_frame
		if era._down:
			why = "fell at %s on the way to %s" % [me.snappedf(0.1), to.round()]
			break
		metres += last.distance_to(_here())
		still = still + 1 if last.distance_to(_here()) < 0.015 else 0
		last = _here()
		if still > 50:
			why = "stuck at %s on the way to %s" % [me.snappedf(0.1), to.round()]
			break
	Input.action_release(InputActions.MOVE_FORWARD)
	while era._down:
		await get_tree().process_frame
	await physics_frames(4)
	return why


## The goals of the step, each walked to and done; false where one is not reached.
func _go_and_do() -> bool:
	var st := era.story
	var b := st.beat()
	var what: String = b["do"]
	if what == "film" or st.fight or st.raft or st.targets:
		_do_step()
		return true
	for g: Vector3 in st.goals():
		var near := TOUCH
		if what in ["reach", "fight", "shoot", "lead"]:
			near = maxf(0.6, float(b.get("near", 6.0 if what == "fight" else 3.0)) - 0.8)
		legs += 1
		var was: int = st.state.beat
		var why := await walk_to(era.stage.settled(g), near)
		if why != "":
			fail("step %d (%s): %s" % [st.state.beat, b.get("text", ""), why])
			return false
		if st.state.beat != was or st.busy:
			return true
		if what == "lead":
			for i in 1200:       # those who are led have to get there as well
				if st.state.beat != was or st.busy:
					return true
				await get_tree().physics_frame
			var left := (b.who as Array).filter(func(w: String) -> bool: return era.stage.people[w].global_position.distance_to(_here()) > 15.0)
			fail("step %d: left behind: %s" % [was, left.map(func(w: String) -> String: return "%s at %s" % [w, era.stage.people[w].global_position.snappedf(0.1)])])
			return false
		if what in ["gather", "use", "fetch", "drop", "raft"]:
			break                # one thing at a time; the next time round the next
	if what in ["reach", "fight", "shoot"]:
		await frames(20)
	else:
		_do_step()
	return true


## From step `first` to `last` (or the end), on foot. A step that cannot be
## reached is told, done by being put there, and the walk goes on from it.
func walk_through(first := 0, last := 999) -> void:
	await _open(first)
	var left := 20000
	while not era.story.state.told and left > 0 and era.story.state.beat <= last:
		left -= 1
		if era.hud.dialogue.visible:
			if era.hud.dialogue.has_choices():
				era.hud.dialogue.pick(1)
			era.hud.dialogue._cooldown = 0.0
			era.hud.dialogue._text.visible_characters = -1
			era.hud.dialogue.advance()
		elif era.film.playing:
			era.film.skip()
		elif not era.story.busy and not era._down and era.player.input_enabled:
			if not await _go_and_do():
				_do_step()
		await get_tree().process_frame
	assert_true(era.story.state.told or era.story.state.beat > last, "gone through (stopped at step %d)" % era.story.state.beat)
	print("WALK %s: %d ways, %d m on foot" % [chapter_id, legs, roundi(metres)])
	if era.ask:
		era.ask.cancel()
	await _shut()


## Ways that no step asks for: {what: [spots to go to, one after the other]}.
func walk_roads(state: String, ways: Dictionary) -> void:
	await _open()
	era.film.skip()
	roads = true
	era.story.busy = true          # no step is to begin on the way
	era.stage.put(state)
	await physics_frames(4)
	for what: String in ways:
		var at: Array = ways[what]
		era.put_player(era.stage.settled(era.stage.place.spot(at[0])), 0.0)
		await physics_frames(6)
		for i in range(1, at.size()):
			var why := await walk_to(era.stage.settled(era.stage.place.spot(at[i])), TOUCH)
			if why != "":
				fail("%s: %s" % [what, why])
				break
	print("WALK %s: %d m on its roads" % [chapter_id, roundi(metres)])
	roads = false
	await _shut()


## Those who walk up and down do it with their feet on what one sees, and not
## through a wall: in every state, all along each of their ways.
func folk_walk_on_ground() -> void:
	await _open()
	era.film.skip()
	for id: String in era.chapter.states:
		era.stage.put(id)
		await physics_frames(3)
		for p: EraPerson in era.stage.folk:
			if p.round_of.size() < 2:
				continue
			var worst := 0.0
			var where := Vector3.ZERO
			var walls: Array[Vector3] = []
			for k in p.round_of.size() - 1:
				var a: Vector3 = p.round_of[k]
				var b: Vector3 = p.round_of[k + 1]
				var n := ceili(a.distance_to(b) / 0.5)
				for i in n + 1:
					var q := a.lerp(b, float(i) / n)
					q.y = p.feet_at(k, q)
					var hit := _under(q, p)
					var off: float = 9.0 if hit == Vector3.INF else q.y - hit.y
					if absf(off) > absf(worst):
						worst = off
						where = q
					if not _room_at(q):
						walls.append(q)
			assert_true(absf(worst) < 0.3, "%s: folk %d walks %.2f m off the ground at %s" % [id, era.stage.folk.find(p), worst, where.snappedf(0.1)])
			if absf(worst) >= 0.3 or not walls.is_empty():
				print("  WAY %s|%s|%s|%s" % [chapter_id, id, _written(id, p), _way_round(p)])
			assert_true(walls.is_empty(), "%s: folk %d goes through something for %.1f m, from %s" % [id, era.stage.folk.find(p), walls.size() * 0.5, "" if walls.is_empty() else walls[0].snappedf(0.1)])
	await _shut()


func _under(q: Vector3, p: EraPerson) -> Vector3:
	var ray := PhysicsRayQueryParameters3D.create(q + Vector3.UP * 1.9, q + Vector3.DOWN * 2.0, 1)
	for i in 4:
		var hit := era.get_world_3d().direct_space_state.intersect_ray(ray)
		if hit.is_empty():
			return Vector3.INF
		if not (hit.collider as Node).get_parent() is RojanPerson:
			return hit.position
		ray.exclude = ray.exclude + [hit.rid]
	return Vector3.INF


func _room_at(q: Vector3, wide := 0.2) -> bool:
	var body := PhysicsShapeQueryParameters3D.new()
	var c := CapsuleShape3D.new()
	c.radius = wide
	c.height = 1.1
	body.shape = c
	body.collision_mask = 1
	body.exclude = [era.player.get_rid()]
	body.transform = Transform3D(Basis.IDENTITY, q + Vector3.UP * 1.1)
	for hit in era.get_world_3d().direct_space_state.intersect_shape(body, 6):
		if not (hit.collider as Node).get_parent() is RojanPerson:
			return false
	return true


## A way round, for whoever writes the chapter: the fewest corners that keep clear.
func _way_round(p: EraPerson) -> String:
	var f := RouteFinder.new(era.get_world_3d().direct_space_state, [era.player.get_rid()])
	var way := f.find(p.round_of[0], p.round_of[-1], 0.7)
	if way.is_empty():
		return "no way at all, nearest %s" % f.nearest.snappedf(0.1)
	var out: Array[String] = []
	var i := 0
	while i < way.size() - 1:
		var k := way.size() - 1
		while k > i + 1 and not _clear(way[i], way[k], p):
			k -= 1
		out.append("Vector2(%.1f, %.1f)" % [way[k].x, way[k].z])
		i = k
	return ", ".join(out)


func _clear(a: Vector3, b: Vector3, p: EraPerson) -> bool:
	var n := ceili(a.distance_to(b) / 0.4)
	var y := a.y
	for i in n + 1:
		var q := a.lerp(b, float(i) / n)
		q.y = y
		var hit := _under(q, p)
		if hit == Vector3.INF or absf(hit.y - y) > 0.3 or not _room_at(hit, 0.3):
			return false
		y = hit.y
	return true


## The line of the chapter that `p` comes from: where from and where to.
func _written(id: String, p: EraPerson) -> String:
	for part: String in ["folk", "crowd_folk"]:
		for f: Array in era.chapter.states[id].get(part, []):
			if f.size() > 5:
				var a := era.stage.place.spot(f[2])
				var b := era.stage.place.spot(f[-1])
				if Vector2(a.x - p.round_of[0].x, a.z - p.round_of[0].z).length() < 0.1 and Vector2(b.x - p.round_of[-1].x, b.z - p.round_of[-1].z).length() < 0.1:
					return JSON.stringify([f[2] if f[2] is Array else [f[2].x, f[2].y], f[5] if f[5] is Array else [f[5].x, f[5].y]])
	return "?"

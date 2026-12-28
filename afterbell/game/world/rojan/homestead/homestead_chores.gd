class_name HomesteadChores
extends Node3D
## What the player does with their own hands on their land (F71): each thing's
## action button and what it says now, a few seconds' work with a tool in the
## hand, and out in the country a tree to cut or a rock to break.

const WORK := 2.6               ## seconds one turn takes
const REACH := 2.1              ## m to a tree or rock
const SOURCES := 600            ## remembered at most

var land: Homestead
var working := false
var plan: Interactable          ## at the post
var spots: Array[Interactable] = []   ## one for each thing
var source: Interactable        ## moves to the tree or rock in reach
var _what := {}                 ## {good, at} the source is now
var _used := {}                 ## where wood or stone was taken -> the day
var _t := 0.0
var _tool: BoneAttachment3D
var open := {}                  ## the gates that stand open here (their ids); each machine its own


func setup(p_land: Homestead) -> HomesteadChores:
	land = p_land
	name = "Chores"
	return self


func _ready() -> void:
	plan = Interactable.create("Take this land", 2.0)
	plan.position = land.rojan.terrain.ground(HomesteadRules.AT + Homestead.POST)
	plan.interacted.connect(func(_p: Node) -> void: _at_post())
	add_child(plan)
	source = Interactable.create("Cut wood", 1.0)
	source.interact_priority = -1
	source.enabled = false
	source.interacted.connect(func(_p: Node) -> void: _gather())
	add_child(source)


func _at_post() -> void:
	if land.busy():
		return
	if land.claimed:
		HomesteadPanel.open(land)
		return
	if land.act("claim"):
		plan.prompt = "Plan your land"
		HomesteadPanel.open(land)


## The post's word. On a friend's machine it waits for the host's.
func known() -> void:
	plan.prompt = "Plan your land" if land.claimed else "Take this land"
	plan.enabled = not land.mirror() or land.party.heard
	freshen()


## A button for everything on the land, where its work is done.
func refresh() -> void:
	plan.prompt = "Plan your land" if land.claimed else "Take this land"
	for s in spots:
		s.queue_free()
	spots.clear()
	for i in land.things.size():
		var it := Interactable.create("", 1.5 if land.things[i].kind != "field" else 2.4)
		var n := land.nodes[i]
		if n:
			it.position = n.transform * (n.get_meta("use", Vector3.ZERO) as Vector3)
		it.interacted.connect(func(_p: Node) -> void: use(i))
		add_child(it)
		spots.append(it)
	freshen()


## The buttons' words, which follow the crops and the day.
func freshen() -> void:
	for i in spots.size():
		var word := prompt(land.things[i])
		if spots[i].prompt != word:
			spots[i].prompt = word
			if land.rojan.player.interaction.current == spots[i]:
				land.rojan.player.interaction.refresh_prompt()
		spots[i].enabled = word != ""


func prompt(t: Dictionary) -> String:
	if not land.whole(t):
		return "Build (%s)" % HomesteadRules.words(HomesteadRules.share(t.kind, t.done))
	match str(t.kind):
		"house", "clay_house", "family_house", "yard_house":
			return "Rest or cook"
		"stable":
			return "Tend the horse"
		"fold":
			return "Bring them in" if land.herd.grazing.out else "Tend the animals"
		"well":
			return "Drink"
		"arbour", "bench", "table":
			return "Sit down"
		"gate":
			return "Shut the gate" if open.has(int(t.seed)) else "Open the gate"
		"fire":
			return "Cook (%s)" % HomesteadRules.words(HomesteadRules.MEAL)
		"field":
			if t.crop == "":
				return "Sow"
			if HomesteadRules.ripe(t):
				return "Harvest"
			return "Water the field" if float(t.wet) <= 0.0 else "%d%% grown" % int(HomesteadRules.ripeness(t) * 100.0)
	return ""


func use(i: int) -> void:
	if land.busy():
		return
	var t := land.things[i]
	if not land.whole(t):
		await _build(t)
		return
	match str(t.kind):
		"house", "clay_house", "family_house", "yard_house":
			await _home()
		"stable":
			await _stable(t)
		"fold":
			await _fold(t)
		"well":
			if await work("", "", 1.6):
				Sfx.play_at(&"splash", land.rojan.player.global_position, -14.0, 1.4)
				land.rojan.player.stats.health = minf(land.rojan.player.stats.max_health, land.rojan.player.stats.health + 15.0)
		"arbour":
			_sit(i)
		"bench", "table":
			var n := land.nodes[i]
			var seat: Dictionary = n.get_meta("seat")
			land.rojan.player.seat.take(n.transform * (seat.at as Vector3), n.rotation.y + float(seat.yaw), n.transform * (seat.out as Vector3))
		"gate":
			if not open.erase(int(t.seed)):
				open[int(t.seed)] = true
			HomesteadYard.swing(land.nodes[i], open.has(int(t.seed)))
			Sfx.play_at(&"hammer_wood", land.nodes[i].global_position, -14.0, 0.6)
			freshen()
		"fire":
			await _cook()
		"field":
			await _field(t)


# --- the work itself -----------------------------------------------------------------------

## The player at work for `secs`, `tool` (a scanned prop, or "") in the right
## hand, `sound` and `each` at each stroke. False when something broke it off.
func work(tool: String, sound: String, secs := WORK, each := Callable()) -> bool:
	var p := land.rojan.player
	if working or not p.is_on_floor():
		return false
	working = true
	p.velocity = Vector3.ZERO
	p.input_enabled = false
	p.hold_mode = "work"          # the gun is put away
	land.rojan.hud.release_all()
	var swing := tool == "hatchet"
	if not swing:
		p.animator.ease_idle(&"Fixing_Kneeling")
	_hold(tool)
	var done := 0.0
	var beat := 0.35
	while done < secs:
		await get_tree().physics_frame
		if not is_inside_tree() or not is_instance_valid(p):
			return false
		var d := get_physics_process_delta_time()
		done += d
		beat -= d
		if beat <= 0.0:
			beat = 1.15 if swing else 0.62
			if swing and done < secs - 0.6:
				p.animator.play_action(&"Sword_Attack", 1.25)
			if sound != "":
				Sfx.play_at(StringName(sound), p.global_position + p.facing * 0.7 + Vector3.UP * 0.6, -9.0, randf_range(0.75, 0.95))
			if each.is_valid():
				each.call()
		if land.rojan.is_down() or p.dead:
			break
	_hold("")
	p.animator.ease_idle(&"Idle")
	if p.hold_mode == "work":
		p.hold_mode = ""
	p.input_enabled = not land.rojan.is_down()
	working = false
	return done >= secs


func _hold(tool: String) -> void:
	if is_instance_valid(_tool):
		_tool.queue_free()
		_tool = null
	if tool == "":
		return
	var m := land.rojan.player.model
	_tool = BoneAttachment3D.new()
	_tool.name = "Tool"
	_tool.bone_name = "hand_r"
	m.skeleton.add_child(_tool)
	var mi := MeshInstance3D.new()
	mi.mesh = RojanPreload.fetch(HomesteadThings.SCAN % [tool, tool])
	# the handle, its longest side, across the palm; the head outward
	var box := mi.mesh.get_aabb()
	var long := box.size.max_axis_index()
	var b := Basis.IDENTITY
	if long == Vector3.AXIS_Y:
		b = Basis(Vector3.RIGHT, PI * 0.5)
	elif long == Vector3.AXIS_X:
		b = Basis(Vector3.UP, -PI * 0.5)
	mi.basis = b
	mi.position = Vector3(0.0, 0.09, 0.02) - b * box.get_center() + Vector3(0.0, 0.0, box.size[long] * 0.28)
	_tool.add_child(mi)


## A turn's work for `deed`, if it may be done at all; then it is.
func _work_on(deed: String, given: Array, tool: String, sound: String, each := Callable()) -> bool:
	var no := land.acts.refusal(deed, given)
	if no != "":
		land.rojan.hud.toast(no, 3.0)
		return false
	return await work(tool, sound, WORK, each) and land.act(deed, given)


func _build(t: Dictionary) -> void:
	# foundations and walls are stone, what goes on them is timber
	var hand := ["wooden_hammer_01", "hammer_wood", Color(0.56, 0.44, 0.3)]
	if t.kind in ["wall", "gate", "well", "fire"] or t.kind in HomesteadRules.HOUSES and int(t.done) < int(HomesteadRules.BUILDS[t.kind].work) - 1:
		hand = ["wooden_hammer_01", "chisel_stone", Color(0.66, 0.63, 0.57)]
	elif t.kind in ["field", "path"]:
		hand = ["rusted_spade_01", "spade_earth", Color(0.42, 0.33, 0.23)]
	await _work_on("build", [int(t.seed)], hand[0], hand[1], func() -> void: _chips(hand[2]))


## What flies up at a stroke.
func _chips(col: Color) -> void:
	var p := land.rojan.player
	VFX.dust(land, p.global_position + p.facing * 0.7, 0.28, col)


## Nobody is walled in: whoever stands where a wall now rises steps out in front.
func stand_clear(t: Dictionary) -> void:
	var p := land.rojan.player
	var size: Vector2 = HomesteadRules.BUILDS[t.kind].size
	var q := (Vector2(p.global_position.x, p.global_position.z) - (t.at as Vector2)).rotated(float(t.turn))
	if absf(q.x) > size.x * 0.5 + 0.6 or absf(q.y) > size.y * 0.5 + 0.6 or t.kind in ["field", "fold", "arbour", "path"]:
		return
	var out := (t.at as Vector2) + Vector2(0.0, size.y * 0.5 + 1.2).rotated(-float(t.turn))
	p.teleport_to(land.rojan.terrain.ground(out) + Vector3.UP * 0.1)


func _field(t: Dictionary) -> void:
	var id := int(t.seed)
	if t.crop == "":
		var choices := []
		for c: String in HomesteadRules.CROPS:
			choices.append({"id": c, "text": "%s: %d sown, %d back" % [HomesteadRules.CROPS[c].name, HomesteadRules.SEED, HomesteadRules.CROPS[c].gives]})
		choices.append({"id": "no", "text": "Not now"})
		var picked := await land.rojan.mission.say([{"speaker": "Field", "text": "What will you sow?", "choices": choices}])
		if not picked.is_empty() and picked[0] != "no":
			await _work_on("sow", [id, picked[0]], "rusted_spade_01", "spade_earth", func() -> void: _chips(Color(0.42, 0.33, 0.23)))
	elif HomesteadRules.ripe(t):
		await _work_on("reap", [id], "", "step_2")
	else:
		await _work_on("water", [id], "watering_can_metal_01", "splash")


## Milk and shear them, or take them out; when they are out, bring them in.
func _fold(t: Dictionary) -> void:
	var g := land.herd.grazing
	if g.out:
		if g.led:
			g.go_in()
		else:
			land.rojan.hud.toast("Call the herd first", 2.4)
		return
	if land.stock.sheep + land.stock.goat == 0:
		await _tend()          # which says what is missing
		return
	var feed := "" if land.grazed == int(Campaign.world.day) else " (%s)" % HomesteadRules.words(HomesteadRules.fodder(land.stock))
	var choices := [{"id": "tend", "text": "Milk and shear them%s" % feed}, {"id": "out", "text": "Take them out to graze"}, {"id": "no", "text": "Not now"}]
	var picked := await land.rojan.mission.say([{"speaker": "Fold", "text": "They come to the hurdles when they see you.", "choices": choices}])
	if picked.has("tend"):
		await _tend()
	elif picked.has("out"):
		var no := g.lead_out(t)
		land.rojan.hud.toast(no if no != "" else "Walk, and they come after you. Find grass away from the fold", 3.6)
		freshen()


func _tend() -> void:
	await _work_on("tend", [], "wicker_basket_01", "step_2")


func _stable(t: Dictionary) -> void:
	var at: Vector2 = t.at
	for m in land.rojan.rides._all():
		if m is RojanHorse and Vector2(m.global_position.x, m.global_position.z).distance_to(at) < 25.0:
			if await work("wicker_basket_02", "horse_breath", 2.0):
				m.health = m.max_health
				m.stamina = m.max_stamina
				(m as RojanHorse).down_t = 0.0
				land.rojan.hud.toast("Fed and rested", 2.4)
			return
	land.rojan.hud.toast("Bring a horse here first", 2.4)


func _home() -> void:
	var choices := [{"id": "rest", "text": "Rest until morning"},
		{"id": "cook", "text": "Cook a meal (%s)" % HomesteadRules.words(HomesteadRules.MEAL)},
		{"id": "no", "text": "Not now"}]
	if land.mirror():
		choices.pop_front()        # the night is the host's to end
	var picked := await land.rojan.mission.say([{"speaker": "Home", "text": "The door is yours to close.", "choices": choices}])
	if picked.has("rest"):
		if land.rojan.commander and land.rojan.commander.base._foes_near():
			land.rojan.hud.toast("Not with the militia this near", 2.6)
			return
		land.rojan.hosts._rest()
		land.pass_time()
		land.keep()
	elif picked.has("cook"):
		await _cook()


func _cook() -> void:
	if await _work_on("cook", [], "brass_pan_01", ""):
		land.rojan.player.stats.health = land.rojan.player.stats.max_health


func _sit(i: int) -> void:
	var n := land.nodes[i]
	var h := (HomesteadRules.BUILDS.arbour.size as Vector2) * 0.5
	var yaw := n.rotation.y
	var rug := (n.get_node("Rug") as Node3D).position.y
	land.rojan.player.seat.take(n.transform * Vector3(0.6, rug + 0.2, -h.y + 1.05), yaw, n.transform * Vector3(0.0, rug, h.y + 0.6))


# --- wood and stone from the country ----------------------------------------------------------

func _process(delta: float) -> void:
	_t -= delta
	if _t > 0.0:
		return
	_t = 0.35
	_what = {} if not land.claimed or land.busy() else _in_reach()
	source.enabled = not _what.is_empty()
	if source.enabled:
		source.prompt = "Cut wood" if _what.good == "wood" else "Break stone"
		source.global_position = _what.at


## The nearest tree or rock the player faces, once a day each.
func _in_reach() -> Dictionary:
	var p := land.rojan.player
	var here := p.global_position
	var from := here + p.facing * 0.8
	var best := {}
	var least := REACH
	for s in land.rojan.trees.trees_near(Vector2(from.x, from.z), REACH):
		var d := Vector2(s.x - from.x, s.z - from.z).length()
		if d < least and _fresh(s):
			least = d
			best = {"good": "wood", "at": s}
	for s: Vector3 in land.rojan.scatter.rocks_near(Vector2(from.x, from.z), REACH):
		var d := Vector2(s.x - from.x, s.z - from.z).length()
		if d < least and _fresh(s):
			least = d
			best = {"good": "stone", "at": s}
	return best


static func _key(at: Vector3) -> Vector2i:
	return Vector2i(roundi(at.x * 2.0), roundi(at.z * 2.0))


func _fresh(at: Vector3) -> bool:
	return int(_used.get(_key(at), -1)) != int(Campaign.world.day)


func _gather() -> void:
	if land.busy() or _what.is_empty():
		return
	var from := _what.duplicate()
	var wood: bool = from.good == "wood"
	var to: Vector3 = (from.at as Vector3) - land.rojan.player.global_position
	land.rojan.player.facing = Vector3(to.x, 0.0, to.z).normalized()
	var stroke := func() -> void:
		if wood:       # the tree feels it
			GroundBend.blow(from.at, 3.5, 0.55)
		_chips(Color(0.56, 0.44, 0.3) if wood else Color(0.66, 0.63, 0.57))
	if not await work("hatchet" if wood else "wooden_hammer_01", "hammer_wood" if wood else "chisel_stone", WORK, stroke):
		return
	if _used.size() > SOURCES:
		_used.clear()
	_used[_key(from.at)] = int(Campaign.world.day)
	_what = {}
	source.enabled = false
	land.act("gather", [str(from.good), (from.at as Vector3).x, (from.at as Vector3).z])

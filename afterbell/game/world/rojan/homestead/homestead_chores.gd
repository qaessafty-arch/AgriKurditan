class_name HomesteadChores
extends Node3D
## What the player does with their own hands on their land (F71): each thing's
## action button and what it says now, a few seconds' work with a tool in the
## hand, and out in the country a tree to cut or a rock to break.

const WORK := 2.6               ## seconds one turn takes
const REACH := 2.1              ## m to a tree or rock
const CUT := {"wood": 6}
const BROKEN := {"stone": 5}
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
	land.claim()
	plan.prompt = "Plan your land"
	HomesteadPanel.open(land)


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
			return "Tend the animals"
		"well":
			return "Drink"
		"arbour":
			return "Sit down"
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
			await _tend()
		"well":
			if await work("", "", 1.6):
				Sfx.play_at(&"splash", land.rojan.player.global_position, -14.0, 1.4)
				land.rojan.player.stats.health = minf(land.rojan.player.stats.max_health, land.rojan.player.stats.health + 15.0)
		"arbour":
			_sit(i)
		"field":
			await _field(t)


# --- the work itself -----------------------------------------------------------------------

## The player at work for `secs`, `tool` (a scanned prop, or "") in the right
## hand, `sound` at each stroke. False when something broke it off.
func work(tool: String, sound: String, secs := WORK) -> bool:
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
	_tool.bone_name = m.bone("hand_r")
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


func _build(t: Dictionary) -> void:
	var cost := HomesteadRules.share(t.kind, t.done)
	if not HomesteadRules.affords(land.goods, cost):
		land.rojan.hud.toast("This needs %s. Cut trees, break rocks or barter" % HomesteadRules.words(cost), 3.5)
		return
	if not await work("wooden_hammer_01", "gear_clunk"):
		return
	var i := land.things.find(t)
	if i < 0:
		return
	HomesteadRules.pay(land.goods, cost)
	t.done = int(t.done) + 1
	_stand_clear(t)
	land.show_thing(i)
	var called: String = HomesteadRules.BUILDS[t.kind].name
	if land.whole(t):
		Sfx.play_ui(&"unlock", -6.0)
		land.rojan.hud.toast("%s finished" % called, 3.0)
	else:
		land.rojan.hud.toast("%s: %d of %d" % [called, t.done, int(HomesteadRules.BUILDS[t.kind].work)], 2.0)
	land.keep()


## Nobody is walled in: whoever stands where a wall now rises steps out in front.
func _stand_clear(t: Dictionary) -> void:
	var p := land.rojan.player
	var size: Vector2 = HomesteadRules.BUILDS[t.kind].size
	var q := (Vector2(p.global_position.x, p.global_position.z) - (t.at as Vector2)).rotated(float(t.turn))
	if absf(q.x) > size.x * 0.5 + 0.6 or absf(q.y) > size.y * 0.5 + 0.6 or t.kind in ["field", "fold", "arbour"]:
		return
	var out := (t.at as Vector2) + Vector2(0.0, size.y * 0.5 + 1.2).rotated(-float(t.turn))
	p.teleport_to(land.rojan.terrain.ground(out) + Vector3.UP * 0.1)


func _field(t: Dictionary) -> void:
	var hud := land.rojan.hud
	if t.crop == "":
		var choices := []
		for c: String in HomesteadRules.CROPS:
			choices.append({"id": c, "text": "%s: %d sown, %d back" % [HomesteadRules.CROPS[c].name, HomesteadRules.SEED, HomesteadRules.CROPS[c].gives]})
		choices.append({"id": "no", "text": "Not now"})
		var picked := await land.rojan.mission.say([{"speaker": "Field", "text": "What will you sow?", "choices": choices}])
		if picked.is_empty() or picked[0] == "no":
			return
		var c: String = picked[0]
		if not HomesteadRules.affords(land.goods, {c: HomesteadRules.SEED}):
			hud.toast("You have no seed for that", 2.6)
			return
		if await work("rusted_spade_01", "step_2"):
			HomesteadRules.pay(land.goods, {c: HomesteadRules.SEED})
			t.crop = c
			t.grown = 0.0
			hud.toast("Sown. It grows twice as fast on wet ground", 3.0)
	elif HomesteadRules.ripe(t):
		if await work("", "step_2"):
			var c: String = t.crop
			HomesteadRules.gain(land.goods, {c: HomesteadRules.CROPS[c].gives})
			t.crop = ""
			t.grown = 0.0
			Sfx.play_ui(&"pickup", -6.0)
			hud.toast("+%s" % HomesteadRules.words({c: HomesteadRules.CROPS[c].gives}), 2.6)
	elif float(t.wet) > 0.0:
		hud.toast("The ground is wet. %d hours to go" % ceili(float(HomesteadRules.CROPS[t.crop].hours) - float(t.grown)), 2.6)
		return
	elif land.count("well") == 0:
		hud.toast("There is no water here. Build a well, or wait for rain", 3.0)
		return
	elif await work("watering_can_metal_01", "splash"):
		t.wet = HomesteadRules.WATERED
	var i := land.things.find(t)
	if i >= 0:
		land.show_crop(i)
	freshen()
	land.keep()


func _tend() -> void:
	var hud := land.rojan.hud
	if land.stock.sheep + land.stock.goat == 0:
		hud.toast("The fold is empty. Barter for sheep and goats on your land's page", 3.5)
		return
	if land.tended == int(Campaign.world.day):
		hud.toast("They have been seen to today", 2.4)
		return
	var feed := HomesteadRules.fodder(land.stock)
	if not HomesteadRules.affords(land.goods, feed):
		hud.toast("They need %s" % HomesteadRules.words(feed), 2.6)
		return
	if await work("wicker_basket_01", "step_2"):
		HomesteadRules.pay(land.goods, feed)
		var got := HomesteadRules.tended(land.stock)
		HomesteadRules.gain(land.goods, got)
		land.tended = int(Campaign.world.day)
		hud.toast("+%s" % HomesteadRules.words(got), 2.8)
		land.keep()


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
	var picked := await land.rojan.mission.say([{"speaker": "Home", "text": "The door is yours to close.", "choices": [
		{"id": "rest", "text": "Rest until morning"},
		{"id": "cook", "text": "Cook a meal (%s)" % HomesteadRules.words(HomesteadRules.MEAL)},
		{"id": "no", "text": "Not now"}]}])
	if picked.has("rest"):
		if land.rojan.commander and land.rojan.commander.base._foes_near():
			land.rojan.hud.toast("Not with the militia this near", 2.6)
			return
		land.rojan.hosts._rest()
		land.pass_time()
		land.keep()
	elif picked.has("cook"):
		if not HomesteadRules.affords(land.goods, HomesteadRules.MEAL):
			land.rojan.hud.toast("You need %s" % HomesteadRules.words(HomesteadRules.MEAL), 2.6)
		elif await work("brass_pan_01", ""):
			HomesteadRules.pay(land.goods, HomesteadRules.MEAL)
			land.rojan.player.stats.health = land.rojan.player.stats.max_health
			land.rojan.hud.toast("A hot meal from your own fields", 2.6)
			land.keep()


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
	if not await work("hatchet" if wood else "wooden_hammer_01", "hit_heavy" if wood else "gear_clunk"):
		return
	if _used.size() > SOURCES:
		_used.clear()
	_used[_key(from.at)] = int(Campaign.world.day)
	_what = {}
	source.enabled = false
	HomesteadRules.gain(land.goods, CUT if wood else BROKEN)
	land.rojan.hud.toast("+%s" % HomesteadRules.words(CUT if wood else BROKEN), 2.0)
	land.changed.emit()

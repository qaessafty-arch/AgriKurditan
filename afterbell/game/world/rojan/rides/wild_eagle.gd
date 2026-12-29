class_name WildEagle
extends Node
## The giant eagle while it is nobody's (EagleTrust): it stands on open
## ground in the hunting country, leaves for another such place when it is
## driven off, comes to game that is laid down for it, and at last lets
## itself be touched. From then on it is the player's own ride.

const REGION := "hunting_lodge"
const RING := Vector2(150.0, 420.0)   ## its places lie this far from the lodge
const PERCHES := 4
const APART := 170.0
const CLEAR := 32.0
const WATCH := 0.25
const EAT_TIME := 7.0
const WALK_TIME := 26.0
const BY := 90.0                       ## metres: down this near its place, it has arrived
const LOST := 120.0                    ## seconds in the air before it is put there
const TOLD := 60.0                     ## metres: the first time this near, it is explained

signal won

var rojan: Rojan
var eagle: RojanEagle
var trust := EagleTrust.new()
var perches: Array[Vector3] = []
var at_perch := 0
var state := "rest"                    ## rest, walk (to the meat), eat, away
var offer: Interactable
var meat: RojanAnimal
var _to: Node3D                        ## where it flies when it leaves
var _t := 0.0
var _state_t := 0.0
var _said := false
var _was_hurt := 0.0


func setup(p_rojan: Rojan, p_eagle: RojanEagle) -> WildEagle:
	rojan = p_rojan
	eagle = p_eagle
	name = "WildEagle"
	return self


func _ready() -> void:
	add_to_group(&"rojan_ears")
	offer = Interactable.create("Lay down the game", 1.3)
	offer.name = "Offer"
	offer.enabled = false
	offer.interacted.connect(func(_p: Node) -> void: lay_down())
	add_child(offer)
	_to = Node3D.new()
	add_child(_to)
	eagle.touched.connect(_touched)
	_find_perches()
	# alone the save says what it thinks of the player; with others, their own
	# game alone does (it is read, never written)
	if Net.active():
		trust.from_dict(SafeFile.read_json(RojanSave.path, RojanSave.parse, "Rojan save").get("eagle", {}))
	settle()


func now_h() -> float:
	return EagleTrust.hours(int(Campaign.world.day), float(Campaign.world.hour))


## Open, level ground under open sky, off the roads and out of the woods.
func _find_perches() -> void:
	var c: Vector2 = RojanTerrain.PLACES[REGION].at
	var t := rojan.terrain
	for i in 500:
		if perches.size() >= PERCHES:
			break
		var p := c + Vector2.from_angle(2.399963 * i) * lerpf(RING.x, RING.y, fposmod(i * 0.381966, 1.0))
		var at := t.ground(p)
		if t.road_distance(p) < 35.0 or t.river_distance(p) < 40.0 or RojanLake.off(p) < 25.0 or t.place_at(p) != "" or RojanForest.weight(p) > 0.02 \
				or t.normal(p.x, p.y).y < 0.94 or perches.any(func(o: Vector3) -> bool: return Vector2(o.x, o.z).distance_to(p) < APART):
			continue
		# open all round: it is seen from far off, and sees who comes
		if eagle.unfit(at) == "" and range(8).all(func(k: int) -> bool: return RojanForest.weight(p + Vector2.from_angle(TAU * k / 8.0) * CLEAR) < 0.05):
			perches.append(at)
	if perches.is_empty():
		perches.append(t.ground(c + Vector2(0, RING.x)))
	# a glade round each: it is seen from far off, and has room for its wings
	for at in perches:
		rojan.trees.keep_clear.append([Vector2(at.x, at.z), CLEAR * 0.7])
		rojan.trees.clear_again(Vector2(at.x, at.z), CLEAR * 0.7)


## Puts it where it belongs as things stand: the player's own at their base,
## a wild one on its own ground.
func settle() -> void:
	eagle.wild = not trust.tame
	_enter("rest")
	if trust.tame:
		_stop()
		return
	set_physics_process(true)
	eagle.coming = false
	rojan.rides._stand(eagle, perches[at_perch], 0.7 + at_perch)


## Won at once: the owner's code, and tools and tests that need it to ride.
func befriend() -> void:
	trust.befriend()
	eagle.wild = false
	_stop()


func _stop() -> void:
	set_physics_process(false)
	offer.enabled = false
	_clear_meat()
	eagle.errand = Vector3.INF
	eagle.pose.peck = 0.0


func _enter(s: String) -> void:
	state = s
	_state_t = 0.0


func _physics_process(delta: float) -> void:
	_state_t += delta
	if state == "eat":
		eagle.pose.peck = 1.0 if fmod(_state_t, 1.7) < 1.15 else 0.35
	_t -= delta
	if _t > 0.0 or rojan.player == null:
		return
	_t = WATCH
	eagle.trusts = trust.ready()
	var p := rojan.player
	var d := eagle.global_position.distance_to(p.global_position)
	if eagle.hurt_t > 0.0 and _was_hurt <= 0.0:
		trust.lose(EagleTrust.HURT)
		leave("You wounded it. It will not forget that soon")
	_was_hurt = eagle.hurt_t
	match state:
		"rest":
			_explain(d)
			if eagle.phase == "ground" and trust.frightened(d, _pace(p), p.crouching or p.low.prone) and eagle.down_t <= 0.0:
				trust.lose(EagleTrust.FRIGHT)
				leave("It flies off. Come slowly, and crouch")
		"walk":
			if eagle.errand == Vector3.INF or _state_t > WALK_TIME:
				eagle.errand = Vector3.INF
				_enter("eat")
		"eat":
			if _state_t > EAT_TIME:
				_eaten()
		"away":
			_come_to_rest()
	_offer(d)


## Down again near its place, it walks the rest of the way.
func _come_to_rest() -> void:
	var off := eagle.global_position.distance_to(perches[at_perch])
	if eagle.phase == "ground" and off < BY and _state_t > 3.0:
		eagle.coming = false
		eagle.errand = perches[at_perch] if off > 8.0 else Vector3.INF
		_enter("rest")
	elif _state_t > LOST:
		eagle.coming = false
		eagle._to_phase("ground")
		rojan.rides._stand(eagle, perches[at_perch], 0.7)
		_enter("rest")


static func _pace(p: Player) -> float:
	return Vector2(p.velocity.x, p.velocity.z).length()


## Said once, the first time the player sees it stand there.
func _explain(d: float) -> void:
	if _said or d > TOLD or rojan.mission.talking:
		return
	_said = true
	Events.mission_notice.emit("The giant eagle", "It is wild. Crouch, come slowly, and lay down game for it")


## In front of a hunter who has game and is near enough, but not too near.
func _offer(d: float) -> void:
	var p := rojan.player
	var what := _game()
	offer.enabled = state == "rest" and eagle.phase == "ground" and what != "" and d < EagleTrust.REACH and p.vehicle == null and not p.saddle.on \
		and trust.hungry(now_h()) and not trust.ready()
	if offer.enabled:
		offer.global_position = p.global_position + p.facing * 0.8
		offer.prompt = "Lay down the %s" % what


## The game it would be given: the least the hunter carries.
func _game() -> String:
	for s: String in ["hare", "doe", "stag"]:
		if int(rojan.wildlife.carried.get(s, 0)) > 0:
			return s
	return ""


## The game is laid on the ground, and the eagle comes for it.
func lay_down() -> bool:
	var what := _game()
	if state != "rest" or trust.tame or what == "" or not trust.hungry(now_h()) or not rojan.wildlife.share(what):
		return false
	offer.enabled = false
	_clear_meat()
	var p := rojan.player
	var to := eagle.global_position - p.global_position
	var at := p.global_position + Vector3(to.x, 0.0, to.z).normalized() * 1.6
	meat = RojanAnimal.new()
	meat.setup(what, rojan.terrain.ground(Vector2(at.x, at.z)), 7)
	rojan.wildlife.add_child(meat)
	meat._die()
	meat.carcass.enabled = false
	eagle.errand = meat.global_position
	eagle.trusts = false
	_enter("walk")
	rojan.hud.toast("Keep still. Let it come", 2.6)
	return true


func _eaten() -> void:
	eagle.pose.peck = 0.0
	var what := meat.species if is_instance_valid(meat) else "hare"
	_clear_meat()
	trust.eat(what, now_h())
	eagle.pose.cry = 1.0
	Sfx.play_at(&"eagle_cry", eagle.global_position + Vector3.UP * 2.5, -4.0, 1.1)
	_enter("rest")
	Events.mission_notice.emit("The giant eagle", "It lets you come near. Put a hand on it" if trust.ready() else "Trust %d%%. It is full now: come back later with more" % roundi(trust.trust))
	if rojan.saver:
		rojan.saver.save()


func _clear_meat() -> void:
	if is_instance_valid(meat):
		meat.queue_free()
	meat = null


## Off to another of its places, crying.
func leave(why := "") -> void:
	eagle.errand = Vector3.INF
	eagle.pose.peck = 0.0
	_clear_meat()
	if why != "" and eagle.global_position.distance_to(rojan.player.global_position) < 200.0:
		rojan.hud.toast(why, 3.0)
	at_perch = (at_perch + 1) % perches.size()
	_to.global_position = perches[at_perch]
	eagle.stamina = eagle.max_stamina
	eagle.fly_to(_to)
	_enter("away")


func heard_shot(_shooter: Node3D, at: Vector3, _reach: float) -> void:
	if not trust.tame and state != "away" and trust.frightened_by_shot(eagle.global_position.distance_to(at)):
		leave("The shot drove the eagle off")


## A hand on its neck. It trusts them, and is theirs.
func _touched(_p: Player) -> void:
	if not trust.ready():
		return
	befriend()
	eagle.pose.cry = 1.0
	Sfx.play_at(&"eagle_cry", eagle.global_position + Vector3.UP * 2.5, 0.0)
	Sfx.play_ui(&"unlock", -6.0)
	Events.mission_notice.emit("The giant eagle", "It is yours now. Ride it, and whistle for it when you need it")
	won.emit()
	if rojan.saver:
		rojan.saver.save()


## What the map says of it.
func about() -> String:
	return "%s. Trust %d%%. Bring it game you have hunted." % [trust.mood(), roundi(trust.trust)]

class_name EraFight
extends Node3D
## One fight of a history chapter: who comes, in what order, who stands beside
## the player, what is to be held or burnt, and when it is won or lost. EraStory
## starts it and is told how it ended. It keeps the turns too: how many strike
## at one person at once, and where the others wait.
##
## Nothing is counted for the player and nothing is gained by a death: a
## fight is over when the ground is held.

signal won
signal lost(how: String)               ## "down" or "taken"
signal changed

const PLAYER_RIM := 3.4                ## how far off those stand who wait their turn
const FRIEND_RIM := 2.6
const MOUTHFUL := 0.5                 ## of what is missing, got back between two attacks
const ALONE := 14.0                   ## seconds
const ASTRAY := 40.0                  ## seconds in which none of the last ones has seen anybody

var scene: EraScene
var beat := {}
var foes: Array[EraFighter] = []
var friends: Array[EraFighter] = []
var wave := 0                          ## how many attacks have come
var kept := 1.0                        ## what is left of what is held
var burnt := 0
var over := false
var rifles := false                    ## it is fought with rifles (RifleRules)
var _last := {}                        ## who -> when somebody last struck at them
var _clock := 0.0
var _gap := 0.0
var _slots := {}
var _slot_t := 0.0
var _warned := 0.0
var _count := 0
var _alone := 0.0                      ## how long only those who stay where they are have been left


func setup(p_scene: EraScene, p_beat: Dictionary, from_wave := 0) -> EraFight:
	scene = p_scene
	beat = p_beat
	wave = from_wave
	name = "Fight"
	return self


func _ready() -> void:
	var p := scene.player
	rifles = RifleRules.GUNS.has(beat.get("with", ""))
	scene.arms.take(str(beat.get("with", "sabre")), int(beat.get("rounds", 0)))
	if rifles:
		RojanSoldier.terrain = null        # no map of Rojan here: a round finds the ground itself
		scene.hud.set_rifle(true, p.firearm.has_scope())
		scene.hud.weapon_card.set_gun(p.firearm.gun.id)
		var marks := RojanAim.new().setup(p, scene.rig.camera)
		marks.no_score = true
		add_child(marks)
	else:
		scene.hud.set_blade(true)
	p.stats.heal_full()
	scene.hud.director.press("vitals", true)
	for f: Array in beat.get("friends", []):
		var looks: Array = f[0] if f[0] is Array else scene.chapter.characters[f[0]].looks
		var one := _make(("comrade91" if beat.get("with", "") == "kalash" else "comrade") if rifles else "friend", looks, scene.stage.settled(_at(f[1])), &"player")
		friends.append(one)
	_doubles(true)
	_come()


## Puts everybody away and gives the hands back.
func end() -> void:
	over = true
	for f in friends + foes:
		if is_instance_valid(f):
			f.queue_free()
	_doubles(false)
	scene.arms.put_down()
	scene.hud.set_blade(false)
	scene.hud.set_rifle(false)
	scene.hud.director.press("vitals", false)
	queue_free()


## Those of the story who fight in this one step out of their places for it.
func _doubles(away: bool) -> void:
	var them: Array = (beat.get("hides", []) as Array).duplicate()
	for f: Array in beat.get("friends", []):
		them.append(f[0])
	for who: Variant in them:
		if who is String and scene.stage.people.has(who):
			var p: EraPerson = scene.stage.people[who]
			p.process_mode = Node.PROCESS_MODE_DISABLED if away else Node.PROCESS_MODE_INHERIT
			p.visible = not away


func _at(v: Variant) -> Vector3:
	return scene.place.spot(v)


func _make(kind: String, looks: Array, at: Vector3, team: StringName) -> EraFighter:
	var f := (EraRifle.new() if RifleRules.KINDS.has(kind) else EraFighter.new()).setup(kind, looks, at, scene.player.global_position, team)
	f.fight = self
	f.spare = bool(beat.get("spar", false))
	f.fell.connect(_fell)
	add_child(f)
	return f


# --- who comes ---------------------------------------------------------------------

func waves() -> Array:
	return beat.waves


## The next attack: each of it is [kind, where, ("take": goes for what is held)].
func _come() -> void:
	if wave >= waves().size():
		return
	var them: Array = waves()[wave]
	wave += 1
	for f in friends:
		f.rise()
	for i in them.size():
		var w: Array = them[i]
		var looks: Array = w[3] if w.size() > 3 else [beat.get("dress", scene.chapter.army), str((_count * 3 + i) % 4), ""]
		_count += 1
		var one := _make(w[0], looks, scene.stage.settled(_at(w[1])), &"foe")
		if w.size() > 2 and w[2] == "take" and beat.has("keep"):
			one.goes_to = _at(beat.keep.at)
		foes.append(one)
	var tips: Array = beat.get("tips", [])
	if wave <= tips.size() and str(tips[wave - 1]) != "":
		scene.hud.toast(tips[wave - 1], 5.0)
	changed.emit()


func _fell(who: EraFighter) -> void:
	if who.team == &"player":
		return
	foes.erase(who)
	if bool(beat.get("spar", false)):
		scene.player.combat.set_lock(null)


func standing() -> int:
	return foes.size()


# --- each step ---------------------------------------------------------------------

func _physics_process(delta: float) -> void:
	if over:
		return
	_clock += delta
	_slot_t -= delta
	if _slot_t <= 0.0:
		_slot_t = 0.4
		_give_places()
	_keep(delta)
	if over:
		return
	_last_ones(delta)
	if foes.is_empty():
		_gap += delta
		if wave >= waves().size():
			if _gap > 1.0 and _asked_done() and _come_far_enough():
				_win()
		elif _gap > float(beat.get("between", 4.0)) and _come_far_enough():
			_gap = 0.0
			scene.player.stats.heal((scene.player.stats.max_health - scene.player.stats.health) * MOUTHFUL)
			_come()
	elif beat.has("within") and wave < waves().size():
		# they do not wait for the last ones to be done with
		_gap += delta
		if _gap > float(beat.within) and _come_far_enough():
			_gap = 0.0
			_come()


## Whoever holds a place has won it when nobody comes any more: a machine
## gunner far down the slope does not stay behind when all the others are gone,
## nor does somebody who has lost his way among the houses.
func _last_ones(delta: float) -> void:
	if not rifles or not beat.has("keep") or wave < waves().size() or foes.is_empty():
		_alone = 0.0
		return
	var only_far := foes.all(func(f: EraFighter) -> bool: return f.n.get("stays", false))
	if not only_far and foes.any(func(f: EraFighter) -> bool: return (f as EraRifle)._sees):
		_alone = 0.0
		return
	_alone += delta
	if _alone < (ALONE if only_far else ASTRAY):
		return
	scene.hud.toast("The last of them are going", 3.0)
	for f in foes:
		f.leave(f.global_position + (f.global_position - _at(beat.keep.at)).normalized() * 40.0)
	foes.clear()


## Where the player has to have come before the next attack, or the end, of a
## fight that goes forward ("ground": [at, near] for each and one for the end):
## it is not won from where it began. INF when that is done.
func called_to() -> Vector3:
	var g: Array = beat.get("ground", [])
	if g.is_empty():
		return Vector3.INF
	var next: Array = g[mini(wave, g.size() - 1)]
	var at := _at(next[0])
	var p := scene.player.global_position
	return Vector3.INF if Vector2(p.x - at.x, p.z - at.z).length() < float(next[1]) else at


func _come_far_enough() -> bool:
	return called_to() == Vector3.INF


## What a fight asks beside beating them: things set alight.
func _asked_done() -> bool:
	return beat.get("free", false) or burnt >= (beat.get("burn", []) as Array).size()


func _win() -> void:
	over = true
	won.emit()


func lose(how: String) -> void:
	if over:
		return
	over = true
	lost.emit(how)


## Somebody is at the gate and nobody stands in their way.
func _keep(delta: float) -> void:
	if not beat.has("keep"):
		return
	var at := _at(beat.keep.at)
	var there := 0
	for f in foes:
		if Vector2(f.global_position.x - at.x, f.global_position.z - at.z).length() < float(beat.keep.near):
			there += 1
	if there == 0:
		return
	var was := ceili(kept * 5.0)
	kept -= delta * there / float(beat.keep.time)
	if _clock - _warned > 7.0:
		_warned = _clock
		scene.hud.toast(beat.keep.warn, 2.5)
	if ceili(kept * 5.0) != was:
		changed.emit()
	if kept <= 0.0:
		lose("taken")


## [left, of]: how what is held stands, in fifths.
func held() -> Array:
	return [maxi(0, ceili(kept * 5.0)), 5]


# --- rifles ------------------------------------------------------------------------

## Those a round of `f` may strike.
func others_of(f: EraFighter) -> Array:
	return (foes if f.team == &"player" else friends + [scene.player]).filter(func(o: Node3D) -> bool: return is_instance_valid(o) and o.call(&"is_alive"))


# --- turns and places --------------------------------------------------------------

## The nearest of the other side; the player is worth a longer walk.
func whom(f: EraFighter) -> Node3D:
	var best: Node3D = null
	var least := INF
	var them: Array = foes if f.team == &"player" else friends + [scene.player]
	for o: Node3D in them:
		if not o.call(&"is_alive"):
			continue
		var d := o.global_position.distance_to(f.global_position) * ((0.85 if rifles else 0.6) if o == scene.player else 1.0)
		d += 1.6 * _on(o, f)
		if o == f.target:
			d -= 1.5
		if f.team == &"player" and beat.has("keep") and (o as EraFighter).goes_to != Vector3.INF and o.global_position.distance_to(_at(beat.keep.at)) < 9.0:
			d -= 8.0                       # whoever is getting past
		if rifles:
			# at whoever shows himself, and not all at the same man
			d += 3.0 * _on(o, f) + (0.0 if clear_line(f, o) else 25.0)
			if o == scene.player and scene.player.firearm.just_fired(2.5):
				d -= 6.0
		if d < least:
			least = d
			best = o
	return best


func _on(who: Node3D, but: EraFighter) -> int:
	var c := 0
	for o in foes + friends:
		if o != but and o.target == who:
			c += 1
	return c


## Whether `f` may begin a blow at whom they face now; `at_once` when they saw
## an opening and do not wait for the gap.
func may_strike(f: EraFighter, at_once := false) -> bool:
	var t := f.target
	if t == null or (not at_once and _clock - float(_last.get(t, -9.0)) < DuelRules.GAP * (1.0 if t == scene.player else 2.0)):
		return false
	if not rifles and not clear_line(f, t):
		return false
	var busy := 0
	for o in foes + friends:
		if o != f and o.target == t and o.state in [EraFighter.Is.RAISE, EraFighter.Is.STRIKE, EraFighter.Is.AIM]:
			busy += 1
	return busy < (DuelRules.at_once(int(beat.get("more", 0))) if t == scene.player else 1)


func struck_at(who: Node3D) -> void:
	_last[who] = _clock


## Those round one person share out the ground about them.
func _give_places() -> void:
	_slots.clear()
	var by := {}
	for f in foes + friends:
		if f.is_alive() and is_instance_valid(f.target):
			by.get_or_add(f.target, []).append(f)
	for t: Node3D in by:
		var at := Vector2(t.global_position.x, t.global_position.z)
		var them: Array = by[t]
		var mean := Vector2.ZERO
		for f: EraFighter in them:
			mean += Vector2(f.global_position.x, f.global_position.z) - at
		var from := at + (mean if mean.length() > 0.1 else Vector2(1, 0))
		them.sort_custom(func(a: EraFighter, b: EraFighter) -> bool: return _angle(a, at, from) < _angle(b, at, from))
		for i in them.size():
			var far := maxf(PLAYER_RIM if t == scene.player else FRIEND_RIM, float((them[i] as EraFighter).n.reach) + 0.7)
			var p := DuelRules.place_round(at, from, i, them.size(), far)
			_slots[them[i]] = Vector3(p.x, t.global_position.y, p.y)


static func _angle(f: EraFighter, at: Vector2, from: Vector2) -> float:
	return (from - at).angle_to(Vector2(f.global_position.x, f.global_position.z) - at)


func place_for(f: EraFighter) -> Vector3:
	return _slots.get(f, f.global_position)


## The way out from between others.
func room(f: EraFighter) -> Vector3:
	var out := Vector3.ZERO
	for o: Node3D in foes + friends + [scene.player]:
		if o == f:
			continue
		var d := f.global_position - o.global_position
		d.y = 0.0
		var far := d.length()
		if far < 1.05:
			out += (d / far if far > 0.02 else Vector3.RIGHT) * (1.05 - far)
	return out


## Whoever is left by himself does not stand off with a gun: he comes on.
func last_one(f: EraFighter) -> bool:
	return foes.size() == 1 and foes[0] == f


## Whether the player could follow them there.
func within(at: Vector3) -> bool:
	return scene._allowed(at)


# --- lead --------------------------------------------------------------------------

## Whether nothing stands between the two but air.
func clear_line(f: EraFighter, t: Node3D) -> bool:
	var q := PhysicsRayQueryParameters3D.create(f.global_position + Vector3.UP * 1.4, t.global_position + Vector3.UP * 1.1, 1)
	return get_world_3d().direct_space_state.intersect_ray(q).is_empty()


## Who a ball strikes: the first of the other side in its way before a wall.
func ball(f: EraFighter, muzzle: Vector3, way: Vector3) -> Node3D:
	var reach := 40.0
	var aim := way
	if is_instance_valid(f.target):
		aim.y = (f.target.global_position.y + 1.1 - muzzle.y) / maxf(1.0, muzzle.distance_to(f.target.global_position))
	var q := PhysicsRayQueryParameters3D.create(muzzle, muzzle + aim * reach, 1)
	var wall := get_world_3d().direct_space_state.intersect_ray(q)
	if not wall.is_empty():
		reach = muzzle.distance_to(wall.position)
		if reach < 39.0:
			VFX.dust(self, wall.position, 0.3, Color(0.6, 0.55, 0.48))
	var best: Node3D = null
	for o: Node3D in (friends + [scene.player] if f.team == &"foe" else foes):
		if not o.call(&"is_alive"):
			continue
		var d := o.global_position - f.global_position
		var along := Vector2(d.x, d.z).dot(Vector2(way.x, way.z))
		var off := absf(Vector2(d.x, d.z).cross(Vector2(way.x, way.z)))
		if along > 0.5 and along < reach and off < 0.42:
			reach = along
			best = o
	return best

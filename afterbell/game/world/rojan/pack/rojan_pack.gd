class_name RojanPack
extends Node
## The backpack on the Rojan map (docs/BACKPACK.md): the pack on the player's
## back, the rounds the guns are loaded from, treating a wound, the torch, and
## things left on and picked up from the ground. Backpack has the rules.
##
## `stores` is false in co-op and in the story: there the page still shows the
## guns, grenades, gear and pages, but the guns never run out and there is
## nothing to use up. What another player carries would be the host's to
## check, and that is not built.

signal changed
## Treating a wound: what with, and how far (0..1); "" when done or given up.
signal working(id: String, part: float)

const REACH := 3.6            ## what lies this near can be taken from the page
const MOST_DROPS := 24        ## the oldest goes first
const TOO_FAST := 4.2         ## running gives the treatment up (m/s)
const TIRES := 9.0            ## stamina a second a full pack costs a runner more
const SLOW_FOR := 20.0        ## seconds painkillers work
## What a fallen fighter leaves: [what, the most, how likely].
const LEFT_BEHIND := [["dressing", 2, 0.4], ["painkillers", 1, 0.15], ["first_aid", 1, 0.08], ["tea", 1, 0.12]]

var rojan: Rojan
var pack := Backpack.fresh()
var stores := false
var using := ""
var drops: Array[PackDrop] = []
var torch: SpotLight3D
var _t := 0.0
var _slow := 0.0
var _rested := 0.0
var _shots := 0
var _health := 0.0
var _model: Node3D
var _shown := -1
var _rng := RandomNumberGenerator.new()


func setup(rj: Rojan) -> RojanPack:
	rojan = rj
	name = "Pack"
	stores = not Net.active() and not SagaSave.on
	return self


func _ready() -> void:
	var p := rojan.player
	p.quick_item = quick_heal
	changed.connect(_tell)
	var line := UseLine.new()
	rojan.hud._root.add_child(line)
	working.connect(line.show_work)
	if stores:
		if RojanSave.on:        # a visit that is not saved (pictures, tests) never runs out
			p.firearm.pouch = pack
		rojan.forces.soldier_fell.connect(_on_fallen)
		_supply_crate()
	p.firearm.dry_fired.connect(func() -> void:
		if p.firearm.gun.reserve() == 0:
			rojan.hud.toast("No rounds left. Take out another gun, or look in the backpack", 2.4))
	Events.firearm_changed.connect(_on_gun)
	_tell()


func _exit_tree() -> void:
	if Events.firearm_changed.is_connected(_on_gun):
		Events.firearm_changed.disconnect(_on_gun)


func _on_gun(_ammo: int, _magazine: int, _frac: float) -> void:
	rojan.hud.weapon_card.set_reserve(rojan.player.firearm.gun.reserve())


func _tell() -> void:
	rojan.hud.set_pack(pack.count("dressing") + pack.count("first_aid") + pack.count("painkillers") if stores else 0)
	if _shown != pack.level:
		_shown = pack.level
		if is_instance_valid(_model):
			_model.queue_free()
		_model = PackModel.wear(rojan.player.model, pack.level)


# --- using --------------------------------------------------------------------

## Why a thing cannot be used now; "" when it can.
func why_not(id: String) -> String:
	var s := rojan.player.stats
	if not stores or pack.count(id) <= 0:
		return "You have none"
	if using != "":
		return "One thing at a time"
	if s.is_down():
		return "Not now"
	var it: Dictionary = PackItems.ALL[id]
	if it.has("health") or it.has("slow"):
		if s.health >= s.max_health - 0.5:
			return "You are not hurt"
	if it.has("up_to") and s.health >= s.max_health * float(it.up_to) - 0.5:
		return "It would not help more: use a dressing"
	if it.kind == "ammo":
		return "Your guns load it themselves"
	return ""


## Starts using a thing. False with a word on the screen when it cannot be.
func use(id: String) -> bool:
	var no := why_not(id)
	if no != "":
		rojan.hud.toast(no, 1.8)
		Sfx.play_ui(&"fail", -12.0)
		return false
	if id == "torch":
		set_torch(not torch_on())
		return true
	if id == "binoculars":
		if rojan.glasses:
			rojan.glasses.raise(not rojan.glasses.up)
		return true
	if PackItems.ALL[id].kind == "tool":
		rojan.hud.toast("It helps you while it is in the pack", 2.0)
		return true
	using = id
	_t = 0.0
	_shots = rojan.player.firearm.shots
	_health = rojan.player.stats.health
	rojan.player.firearm.set_scoped(false)
	Sfx.play_ui(&"pack_zip", -10.0)
	working.emit(id, 0.0)
	return true


## The quick key and button: what helps most, without the page.
func quick_heal() -> String:
	var s := rojan.player.stats
	if using != "":
		give_up()
		return ""
	var id := Spyeye.best_heal(pack, s.health / s.max_health) if stores else ""
	if id == "":
		rojan.hud.toast("Nothing to treat a wound with" if s.health < s.max_health else "You are not hurt", 1.6)
		return ""
	return id if use(id) else ""


func give_up() -> void:
	if using != "":
		using = ""
		working.emit("", 0.0)


func _physics_process(delta: float) -> void:
	var p := rojan.player
	var s := p.stats
	if torch and torch.visible:
		_aim_torch()
	if not stores:
		return
	if _slow > 0.0 and not s.is_down():
		_slow -= delta
		s.heal(float(PackItems.ALL.painkillers.slow) / SLOW_FOR * delta)
	if _rested > 0.0:
		_rested -= delta
		s.stamina = s.max_stamina
		s.exhausted = false
	var pace := Vector2(p.velocity.x, p.velocity.z).length()
	if pack.burden() > 0.0 and _rested <= 0.0 and pace > TOO_FAST + 1.0 and p.vehicle == null and not p.saddle.on:
		s.drain_stamina(TIRES * pack.burden() * delta)
	if using == "":
		return
	# a shot, a fall or a run gives it up; a graze does not
	if s.is_down() or p.firearm.shots != _shots or (pace > TOO_FAST and p.vehicle == null and not p.saddle.on) or _health - s.health > 25.0:
		give_up()
		rojan.hud.toast("Stopped", 1.0)
		return
	_t += delta
	var takes := PackItems.time_of(using)
	working.emit(using, _t / takes)
	if _t >= takes:
		_done(using)


func _done(id: String) -> void:
	using = ""
	if pack.take(id, 1) == 1:
		var s := rojan.player.stats
		var it: Dictionary = PackItems.ALL[id]
		if it.has("health"):
			s.heal(float(it.health))
		if it.has("up_to"):
			s.heal(maxf(0.0, s.max_health * float(it.up_to) - s.health))
		if it.has("slow"):
			_slow = SLOW_FOR
		if it.has("tireless"):
			_rested = float(it.tireless)
		Sfx.play_ui(&"pickup", -10.0)
	working.emit("", 1.0)
	changed.emit()


# --- the torch ------------------------------------------------------------------

func torch_on() -> bool:
	return torch != null and torch.visible


func set_torch(on: bool) -> void:
	if on and torch == null:
		torch = SpotLight3D.new()
		torch.name = "Torch"
		torch.spot_range = 28.0
		torch.spot_angle = 26.0
		torch.spot_attenuation = 0.8
		torch.light_energy = 5.0
		torch.light_color = Color(1.0, 0.94, 0.82)
		torch.shadow_enabled = Settings.phone_value(false, true)
		add_child(torch)
	if torch:
		torch.visible = on
	Sfx.play_ui(&"pack_click", -8.0)
	if on:
		_aim_torch()


func _aim_torch() -> void:
	var p := rojan.player
	if not pack.count("torch") > 0 and stores:
		torch.visible = false
		return
	var dir := -rojan.rig.camera.global_basis.z
	var flat := Vector3(dir.x, 0.0, dir.z).normalized()
	torch.global_position = p.global_position + Vector3.UP * 1.35 + flat * 0.45
	torch.global_basis = Basis.looking_at(dir if absf(dir.y) < 0.98 else Vector3(dir.x + 0.05, dir.y, dir.z).normalized())


# --- on the ground ----------------------------------------------------------------

## Leaves n of the place `i` on the ground at the player's feet.
func drop(i: int, n: int) -> bool:
	if not stores or i < 0 or i >= pack.places.size() or pack.places[i].keep:
		return false
	var id: String = pack.places[i].id
	var out := pack.take_from(i, n)
	if out <= 0:
		return false
	var p := rojan.player
	_lay({id: out}, p.global_position + p.facing * 0.9)
	Sfx.play_ui(&"pack_cloth", -8.0)
	changed.emit()
	return true


func _lay(what: Dictionary, at: Vector3) -> PackDrop:
	drops = drops.filter(func(d: PackDrop) -> bool: return is_instance_valid(d) and not d.is_queued_for_deletion())
	while drops.size() >= MOST_DROPS:
		(drops.pop_front() as PackDrop).queue_free()
	# down to what is under it: a floor, a rock, the ground
	var q := PhysicsRayQueryParameters3D.create(at + Vector3.UP * 1.2, at + Vector3.DOWN * 4.0, 1)
	var hit := rojan.player.get_world_3d().direct_space_state.intersect_ray(q)
	var d := PackDrop.new().setup(what)
	add_child(d)
	d.global_position = hit.position if not hit.is_empty() else Vector3(at.x, rojan.terrain.height(at.x, at.z), at.z)
	d.rotation.y = _rng.randf() * TAU
	d.asked.connect(func() -> void: take_up(d))
	drops.append(d)
	return d


## Takes what fits; the rest stays where it lies. How many things came in.
func take_up(d: PackDrop, only := "") -> int:
	if not is_instance_valid(d) or d.is_queued_for_deletion() or not stores:
		return 0
	var got := 0
	var said: Array[String] = []
	for id: String in d.holds.keys():
		if only != "" and id != only:
			continue
		var n := pack.add(id, int(d.holds[id]))
		if n > 0:
			got += n
			said.append("%s: +%d" % [Lang.words(PackItems.get_name_of(id)), n])
			d.holds[id] = int(d.holds[id]) - n
			if int(d.holds[id]) <= 0:
				d.holds.erase(id)
	if got > 0:
		Sfx.play_ui(&"pickup", -8.0)
		rojan.hud.toast("\n".join(said.slice(0, 3)), 2.0)
		changed.emit()
	else:
		rojan.hud.toast("The backpack is full", 1.8)
	if d.holds.is_empty():
		d.queue_free()
	else:
		d.refresh()
	return got


## What lies within reach: [[drop, id, how many], ...].
func near() -> Array:
	var out := []
	for d in drops:
		if is_instance_valid(d) and not d.is_queued_for_deletion() and d.global_position.distance_to(rojan.player.global_position) < REACH:
			for id: String in d.holds:
				out.append([d, id, int(d.holds[id])])
	return out


func _on_fallen(s: RojanSoldier) -> void:
	if s.side != "militia" or s.global_position.distance_to(rojan.player.global_position) > 400.0:
		return
	var hold := RojanKit.hold_of(s.model)
	var feed := str(PackItems.FEEDS.get(hold.gun if hold else "rifle", "rounds_rifle"))
	var what := {feed: _rng.randi_range(8, 20) if feed != "shells" else _rng.randi_range(3, 6)}
	for e: Array in LEFT_BEHIND:
		if _rng.randf() < float(e[2]):
			what[e[0]] = _rng.randi_range(1, int(e[1]))
	_lay(what, s.global_position + Vector3(0.7, 0.0, 0.3))


# --- the base's own supplies --------------------------------------------------------

## An open crate at the base: fills up to what everyone sets out with, so
## nobody is left without a round.
func _supply_crate() -> void:
	var c := rojan.terrain.place_point(rojan.home())
	var at := rojan.terrain.ground(Vector2(c.x + 5.0, c.z + 14.0))
	var root := Node3D.new()
	root.name = "Supplies"
	add_child(root)
	root.global_position = at
	root.rotation.y = 0.5
	HomesteadThings.scan(root, "wooden_military_crate", Vector3.ZERO)
	HomesteadThings.scan(root, "ammo_box", Vector3(0.95, 0.0, 0.25), 0.4)
	HomesteadThings.scan(root, "medical_box", Vector3(-0.85, 0.0, 0.35), -0.3)
	var it := Interactable.create("Take supplies", 1.9)
	root.add_child(it)
	it.interacted.connect(func(_p: Node) -> void: restock())


func restock() -> int:
	var got := 0
	for id: String in PackItems.START:
		got += pack.add(id, int(PackItems.START[id]) - pack.count(id))
	rojan.hud.toast("Rounds and dressings: ready to go" if got > 0 else "You have all you can take from here", 2.2)
	if got > 0:
		Sfx.play_ui(&"pickup", -8.0)
		changed.emit()
	return got

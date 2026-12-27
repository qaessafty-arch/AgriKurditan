class_name RojanIndoors
extends Node3D
## Every house's rug and bed can be used: sit down cross-legged on the rug,
## lie down on the bed, sleep till morning. Two action buttons move to the
## nearest house, so a town of houses costs no more than one. The same
## sitting works anywhere on the ground (`sit_here`: the Sit button).

const LOOK_EVERY := 0.3
const NEAR := 12.0
const MORNING := 7.0

var rojan: Rojan
var rug: Interactable
var bed: Interactable
var house: Node3D              ## the nearest one with a room in it
var resting := ""              ## "floor", "bed" or ""
var _t := 0.0


func setup(p_rojan: Rojan) -> RojanIndoors:
	rojan = p_rojan
	name = "Indoors"
	return self


func _ready() -> void:
	rug = Interactable.create("Sit down", 1.0)
	bed = Interactable.create("Lie down", 1.25)
	for it: Interactable in [rug, bed]:
		it.interact_priority = -1
		it.enabled = false
		add_child(it)
	rug.interacted.connect(func(_p: Node) -> void: sit_down())
	bed.interacted.connect(func(_p: Node) -> void: lie_down())
	rojan.player.seat.used.connect(_used)
	rojan.player.seat.left.connect(func() -> void:
		if resting != "" and rojan.saga == null:
			rojan.hud.set_resting(false)
		resting = "")


func _unhandled_input(event: InputEvent) -> void:
	var p := rojan.player
	if event.is_action_pressed(InputActions.SIT) and p.input_enabled and p.vehicle == null and not p.saddle.on:
		sit_here()


func _process(delta: float) -> void:
	_t -= delta
	if _t > 0.0 or rojan.player == null:
		return
	_t = LOOK_EVERY
	var p := rojan.player.global_position
	WetThings.shelter(Weather.wetness > 0.0 and _roof_over(p), LOOK_EVERY)
	house = null
	var best := NEAR
	for h: Node3D in rojan.settlements.buildings + _own():
		if is_instance_valid(h) and h.has_meta("rug"):
			var d := h.global_position.distance_to(p)
			if d < best:
				best = d
				house = h
	var free := house != null and not rojan.player.seat.on
	rug.enabled = free
	bed.enabled = free
	if house:
		rug.global_position = house.to_global(house.get_meta("rug"))
		bed.global_position = house.to_global(house.get_meta("bed_side"))


## Whether something solid keeps the rain off.
func _roof_over(p: Vector3) -> bool:
	var q := PhysicsRayQueryParameters3D.create(p + Vector3.UP * 1.0, p + Vector3.UP * 7.0, 1, [rojan.player.get_rid()])
	return not get_world_3d().direct_space_state.intersect_ray(q).is_empty()


## The houses on the player's own land.
func _own() -> Array:
	return rojan.land.homes() if rojan.land else []


func sit_down() -> bool:
	if house == null:
		return false
	var at := house.to_global(house.get_meta("rug"))
	var door := house.to_global(house.get_meta("door"))
	return _rest("floor", at, atan2(door.x - at.x, door.z - at.z), at)


func lie_down() -> bool:
	if house == null:
		return false
	var at := house.to_global(house.get_meta("bed"))
	# the head on the pillow
	at += house.global_basis * Vector3(0.12, 0.0, 0.0)
	return _rest("bed", at, house.global_rotation.y + float(house.get_meta("bed_yaw")), house.to_global(house.get_meta("bed_side")))


## Down on the ground where the player stands.
func sit_here() -> bool:
	var p := rojan.player
	if p.seat.on:
		p.seat.leave()
		return true
	return _rest("floor", p.global_position, atan2(p.facing.x, p.facing.z), p.global_position)


func _rest(how: String, at: Vector3, yaw: float, out: Vector3) -> bool:
	if rojan.is_down() or (rojan.mission and rojan.mission.talking) or not rojan.player.seat.take(at, yaw, out, how):
		return false
	resting = how
	if rojan.saga == null:
		rojan.hud.set_resting(true)
	rojan.player.seat.prompt = "" if Net.active() else ("Sleep till morning" if how == "bed" else "")
	rojan.hud.toast("Move to get up", 2.2)
	return true


func _used() -> void:
	if resting != "bed" or Net.active():
		return
	var w := Campaign.world
	if float(w.hour) >= MORNING:
		w.day += 1
	w.hour = MORNING
	rojan.player.stats.health = rojan.player.stats.max_health
	rojan.hud.toast("Morning. You feel whole again", 3.0)
	rojan.player.seat.leave()

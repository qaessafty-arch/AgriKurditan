class_name InteractionDetector
extends Area3D
## Finds the best interactable near and in front of the player and keeps
## the HUD prompt in sync. Scoring prefers things the player faces.

var player: Player
var current: Interactable
var _ride_prompt := ""


func _ready() -> void:
	player = get_parent() as Player
	collision_layer = 0
	collision_mask = 8
	monitoring = true
	monitorable = false
	var cs := CollisionShape3D.new()
	var s := SphereShape3D.new()
	s.radius = 1.6
	cs.shape = s
	cs.position = Vector3(0, 0.9, 0)
	add_child(cs)


func _physics_process(_delta: float) -> void:
	if player.vehicle:
		if current != null or _ride_prompt != "Get out":
			current = null
			_ride_prompt = "Get out"
			Events.interaction_prompt_changed.emit("Get out")
		return
	if player.seat.on:
		# seated: whatever the seat is for
		if current != null or _ride_prompt != player.seat.prompt:
			current = null
			_ride_prompt = player.seat.prompt
			Events.interaction_prompt_changed.emit(_ride_prompt)
		return
	if player.saddle.on:
		var off := "Get down" if player.saddle.riding() and player.saddle.mount.can_dismount() else ""
		if current != null or _ride_prompt != off:
			current = null
			_ride_prompt = off
			Events.interaction_prompt_changed.emit(off)
		return
	if player.mount_rider.riding():
		# in the saddle the button dismounts (on the ground)
		var want := "Dismount" if player.mount_rider.phase in ["ground", "sea"] else ""
		if current != null or _ride_prompt != want:
			current = null
			_ride_prompt = want
			Events.interaction_prompt_changed.emit(want)
		return
	if _ride_prompt != "":
		_ride_prompt = ""
		Events.interaction_prompt_changed.emit("")
	var best: Interactable = null
	var best_score := -INF
	for a in get_overlapping_areas():
		var it := a as Interactable
		if it == null or not it.enabled or not it.is_visible_in_tree():
			continue
		var to := it.global_position - player.global_position
		to.y = 0
		var facing_score := player.facing.dot(to.normalized()) if to.length() > 0.05 else 1.0
		var score := it.interact_priority * 10.0 + facing_score * 2.0 - to.length()
		if score > best_score:
			best_score = score
			best = it
	if best != current:
		current = best
		Events.interaction_prompt_changed.emit(current.prompt if current else "")


func refresh_prompt() -> void:
	Events.interaction_prompt_changed.emit(current.prompt if current and current.enabled else "")


func interact() -> bool:
	if current and current.enabled:
		current.use(player)
		refresh_prompt()
		return true
	return false

class_name NetWorld
extends Node
## The co-op layer of a loaded map (M3): both sides send their own player's
## state and draw the others, with the party panel and the friends' markers;
## the host sends its clock and damages remote players through their owners.
## RojanNet adds what the Rojan map has of its own.

const SEND_HZ := 15.0
const CLOCK_EVERY := 2.0

var region: Node
var region_id := ""
var remotes := {}            # peer id -> RemotePlayer
var panel: PartyPanel
var markers: TeammateMarkers   # edge arrows for friends off screen
var _send_t := 0.0
var _clock_t := 0.0


func setup(p_region: Node) -> NetWorld:
	region = p_region
	region_id = str(region.get(&"region_id"))
	name = "NetWorld"
	return self


func _ready() -> void:
	Net.world = self
	if Net.is_host():
		Net.region_id = region_id
	var player: Player = region.get(&"player")
	if player and player.animator:
		player.animator.action_played.connect(_on_own_action)
	if player:
		player.warped.connect(func(_to: Vector3) -> void: Net.warps += 1)
	Net.session_ended.connect(_on_session_ended)
	var hud: HUD = region.get(&"hud")
	if hud:
		markers = TeammateMarkers.new()
		markers.world = self
		hud.get_child(0).add_child(markers)
		panel = HudParts.make("party") as PartyPanel
		var parent := hud.objective_label.get_parent()
		parent.add_child(panel)
		parent.move_child(panel, hud.objective_label.get_index() + 1)
		hud.director.adopt("party", panel)
		panel.changed.connect(hud.director.tell.bind("party"))


func _exit_tree() -> void:
	if Net.world == self:
		Net.world = null


func _process(_delta: float) -> void:
	# under the quest card, wherever the HUD layout put it this frame
	var hud: HUD = region.get(&"hud")
	if panel and hud:
		var o := hud.objective_label
		panel.position = o.position + Vector2(0, (o.size.y + 10.0) if o.visible and o.text != "" else 0.0)
		panel.position.y = maxf(panel.position.y, CompassStrip.under()) if hud.armed else panel.position.y
		if hud.weapon_card.visible and hud.weapon_card.get_rect().intersects(panel.get_rect()):
			panel.position.y = hud.weapon_card.get_rect().end.y + 8.0


func _physics_process(delta: float) -> void:
	if not Net.linked():
		return
	var player: Player = region.get(&"player")
	_send_t -= delta
	if player and _send_t <= 0.0:
		_send_t = 1.0 / SEND_HZ
		var hv := Vector3(player.velocity.x, 0, player.velocity.z)
		Net.send_state(player.global_position, atan2(player.facing.x, player.facing.z), hv.length(),
			player.is_on_floor() or player.saddle.on, player.velocity.y, player.stats.health / player.stats.max_health, region_id)
		_send_mount(player)
	if not Net.is_host():
		return
	_clock_t -= delta
	if _clock_t <= 0.0:
		_clock_t = CLOCK_EVERY
		var hud: HUD = region.get(&"hud")
		Net._clock.rpc(float(Campaign.world.hour), int(Campaign.world.day), str(region.get(&"weather_override")),
			hud.objective_label.text if hud else "")


# --------------------------------------------------------------------------
# players

func on_state(id: int, pos: Vector3, yaw: float, speed: float, grounded: bool, vy: float, health: float, p_region: String) -> void:
	if p_region != region_id:
		remove_remote(id)
		return
	var r: RemotePlayer = remotes.get(id)
	if r == null:
		if Net.is_client() and not Net.peers.has(id):
			return   # after a lost line this can come before the list of who plays: no name or face yet
		var p: Dictionary = Net.peers.get(id, {})
		r = RemotePlayer.new().setup(id, str(p.get("name", "Friend")), int(p.get("outfit", 0)),
			Net.side_of(id), str(p.get("person", "")))
		region.add_child(r)
		remotes[id] = r
	r.set_state(pos, yaw, speed, grounded, vy, health, p_region)


var _mount_quiet_t := 0.0


## On foot: said now and then, so whoever missed it stops drawing our ride.
func _send_mount(_player: Player) -> void:
	_mount_quiet_t -= 1.0 / SEND_HZ
	if _mount_quiet_t <= 0.0:
		_mount_quiet_t = 1.0
		Net.send_mount("", "", Vector3.ZERO, 0.0, 0.0, 0.0)


func on_mount(id: int, kind: String, ride_phase: String, pos: Vector3, yaw: float, pitch: float, roll: float) -> void:
	var r: RemotePlayer = remotes.get(id)
	if r:
		r.set_mount(kind, ride_phase, pos, yaw, pitch, roll)


func on_action(id: int, anim: StringName, speed: float) -> void:
	var r: RemotePlayer = remotes.get(id)
	if r:
		r.play(anim, speed)


func _on_own_action(anim: StringName, speed: float) -> void:
	if Net.linked():
		Net.send_action(anim, speed)


func remove_remote(id: int) -> void:
	var r: RemotePlayer = remotes.get(id)
	if r:
		r.queue_free()
		remotes.erase(id)


## Host → this client: we were struck.
func on_damage(amount: float, kind: int, knock: Vector3, point: Vector3) -> void:
	var player: Player = region.get(&"player")
	if player == null:
		return
	var hit := Hit.make(clampf(amount, 0.0, 500.0), kind as Hit.Kind, null, knock)
	hit.point = point
	player.take_hit(hit)


## Host → this client: the host's record of our health is lower than we
## said (TD1: a heal faster than the game allows, or a hit we never took).
## Ours follows it, and at none we are down as if struck.
func on_health_fix(frac: float) -> void:
	var player: Player = region.get(&"player")
	if player == null or player.stats.is_down():
		return
	var want := frac * player.stats.max_health
	if want >= player.stats.health:
		return
	player.stats.health = want
	player.stats._emit()
	if player.stats.is_down():
		player.combat.set_lock(null)
		player.combat.downed.emit()


## The session closed under us (host left, kicked, gave up reconnecting):
## back to the title.
func _on_session_ended(reason: String) -> void:
	toast(reason if reason != "" else "The session ended")
	SceneLoader.go(TitleScreen.SCENE_PATH)


func toast(text: String) -> void:
	var hud: HUD = region.get(&"hud")
	if hud:
		hud.toast(text)

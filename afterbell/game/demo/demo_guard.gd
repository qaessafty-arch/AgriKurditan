class_name DemoGuard
extends Node
## On the Rojan map, in the demo only: turns the player round at the edge of
## the demo's land, whatever they move in, and says goodbye once the first
## mission is behind them.

const NEAR := 70.0             ## metres from the edge at which it is said
const OVER := 10.0             ## metres past it at which they are turned round
const SAFE := 30.0             ## metres inside where one is put back
const EVERY := 0.2
const SAY_AGAIN := 25.0

var rojan: Rojan
var back := Transform3D.IDENTITY     ## the last place well inside
var turned := 0                      ## how often one was turned round
var _known := false
var _t := 0.0
var _said := 0.0
var _bye := false


func setup(p_rojan: Rojan) -> DemoGuard:
	rojan = p_rojan
	name = "DemoGuard"
	return self


func _ready() -> void:
	if rojan.mission:
		rojan.mission.finished.connect(func(id: String) -> void: _bye = _bye or id == QuestsRojan.ROAD)


func _physics_process(delta: float) -> void:
	_said = maxf(0.0, _said - delta)
	_t -= delta
	if _t > 0.0 or rojan.player == null or rojan.building or rojan.is_down():
		return
	_t = EVERY
	if rojan.film and rojan.film.playing or rojan.mission.talking:
		return
	if _bye:
		_bye = false
		say_goodbye(rojan, "The road to the village is open. The full game goes on from here: more missions, the whole country, and friends beside you.")
		return
	var mover: Node3D = rojan.player.vehicle if rojan.player.vehicle else rojan.player
	var g := mover.global_position
	var d := Demo.depth(Vector2(g.x, g.z))
	if d >= SAFE:
		if rojan.player.vehicle or rojan.player.is_on_floor() or rojan.player.traversal.swimming:
			back = mover.global_transform
			_known = true
	elif d < -OVER:
		_turn(mover)
	if d < NEAR and _said <= 0.0:
		_said = SAY_AGAIN
		rojan.hud.toast("The demo's land ends near here. What lies beyond is in the full game", 4.0)


## Back to the last place well inside, facing the other way.
func _turn(mover: Node3D) -> void:
	turned += 1
	var at := back.origin
	if not _known:
		at = rojan.terrain.place_point(rojan.home()) + Vector3(0, 0, 18.0)
		at.y = rojan.terrain.height(at.x, at.z) + 0.3
	var p := rojan.player
	if p.vehicle and _known:
		var flat := Basis(Vector3.UP, back.basis.get_euler().y + PI)
		mover.global_transform = Transform3D(flat, at + Vector3.UP * 0.4)
		if mover is RigidBody3D:
			(mover as RigidBody3D).linear_velocity = Vector3.ZERO
			(mover as RigidBody3D).angular_velocity = Vector3.ZERO
		if mover is CharacterBody3D:
			(mover as CharacterBody3D).velocity = Vector3.ZERO
		mover.reset_physics_interpolation()
		return
	p.exit_vehicle(true)
	var rode := p.saddle.on
	if rode:
		p.saddle.leave()
	await rojan.build_round(at)
	if not is_inside_tree():
		return
	p.teleport_to(at + Vector3.UP * 0.2)
	p.velocity = Vector3.ZERO
	p.last_safe_position = p.global_position
	rojan.rig.snap()
	if rode and rojan.rides and is_instance_valid(rojan.rides.horse):
		var h := Vector2(at.x, at.z) + Vector2(3.0, 2.0)
		rojan.rides._stand(rojan.rides.horse, rojan.terrain.ground(h), rojan.rig.yaw)


## The last word of a part: stay, or back to the menu.
static func say_goodbye(rj: Rojan, text: String) -> void:
	var picked: Array = await rj.mission.say([{"speaker": "Thank you for playing the demo", "text": text, "choices": [
		{"id": "stay", "text": "Stay in this country a while"}, {"id": "menu", "text": "Main menu"}]}])
	if not picked.has("menu") or not rj.is_inside_tree():
		return
	if rj.saver:
		rj.saver.save()
	if rj.saga:
		rj.saga.save()
	SceneLoader.go(TitleScreen.SCENE_PATH)

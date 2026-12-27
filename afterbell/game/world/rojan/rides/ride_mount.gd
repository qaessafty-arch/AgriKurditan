class_name RideMount
extends CharacterBody3D
## An animal of the Rojan map that carries a rider (F47): what the horse and
## the giant eagle share. It stands on RojanTerrain.height() like Rojan's
## other animals (the ground's collision only exists round the player), and
## on bridges and floors where a ray finds them. The rider's own device
## moves it; `PlayerSaddle` puts the player on and off and passes the
## controls on. In co-op a friend's mount is a `puppet` moved by their word.

signal phase_changed(phase: String)

const GRAVITY := 18.0
const STEP_UP := 0.7           ## a floor this far above the feet is walked onto
const WADE := 0.95             ## deeper water than this is refused
const SMOOTH := 12.0

## Set by the scene, as for RojanAnimal.
static var terrain: RojanTerrain
## The ground's surface at a place (Rojan.ground_surface), for speed and sound.
static var surface_of := Callable()

var _was_at := Vector3.INF     ## see SmoothStep
var kind := "horse"
var title := "Horse"
var medium := "land"           ## "land" or "air": what the JUMP button says
var rider: Player
var puppet := false
var coming := false            ## on its way to who whistled
var puppet_ridden := false     ## a friend sits on it
var max_health := 200.0
var health := 200.0
var max_stamina := 100.0
var stamina := 100.0
var phase := "ground"
var speed := 0.0               ## along its facing, m/s; below 0 backing up
var yaw := 0.0
var yaw_rate := 0.0
var pitch := 0.0
var roll := 0.0
var ridden_at := 0             ## when it was last mounted: the whistle calls the last one
var hurt_t := 0.0              ## counts down while it flinches
var team: StringName = &"player"
var door: Interactable
var model: Node3D
var skeleton: Skeleton3D
var far := 0.0                 ## metres from the camera, for how often it is posed

var _net_to := {}              ## a puppet's last word: pos, yaw, pitch, roll, speed


func forward() -> Vector3:
	return Vector3(sin(yaw), 0.0, cos(yaw))


func is_alive() -> bool:
	return health > 0.0


func moving() -> bool:
	return absf(speed) > 0.2 or phase != "ground"


## The ground under a place: the land, or a floor or bridge standing on it
## no more than a step above `from_y`.
func ground_at(x: float, z: float, from_y: float) -> float:
	var g := terrain.height(x, z) if terrain else 0.0
	if not is_inside_tree() or puppet:
		return g
	var q := PhysicsRayQueryParameters3D.create(Vector3(x, from_y + STEP_UP, z), Vector3(x, minf(g, from_y) - 0.5, z), 1, [get_rid()])
	var hit := get_world_3d().direct_space_state.intersect_ray(q)
	if not hit.is_empty() and (hit.normal as Vector3).y > 0.6:
		return maxf(g, (hit.position as Vector3).y)
	return g


## Depth of the river or lake over the ground at a place (0 = dry).
func water_depth(x: float, z: float) -> float:
	if terrain == null:
		return 0.0
	var top := terrain.water_level(Vector2(x, z), RojanRiver.WIDTH * 0.5)
	return 0.0 if is_nan(top) else maxf(0.0, top - terrain.height(x, z))


func surface() -> StringName:
	return surface_of.call(global_position) if surface_of.is_valid() else &""


## How much of its pace the ground allows, and its sound.
static func going(on: StringName) -> float:
	match on:
		&"snow": return 0.75
		&"mud": return 0.82
	return 1.0


## Metres to a wall, a trunk or a rock at breast height (INF when open).
func _clear_ahead(ahead: Vector3, breast := 1.25) -> float:
	if not is_inside_tree():
		return INF
	var from := global_position + Vector3.UP * breast
	var reach := 3.0 + absf(speed) * 1.1
	var q := PhysicsRayQueryParameters3D.create(from, from + ahead * reach + Vector3.UP * reach * tan(-pitch), 1, [get_rid()])
	var hit := get_world_3d().direct_space_state.intersect_ray(q)
	if hit.is_empty() or (hit.normal as Vector3).y > 0.6:
		return INF
	return from.distance_to(hit.position) - 1.25


# --- the rider ------------------------------------------------------------

## Where the rider's hips, feet and hands go, in the world. Overridden.
func seat() -> Transform3D:
	return global_transform


func stirrup(_side: int) -> Vector3:
	return global_position


func rein(_side: int) -> Vector3:
	return global_position


## Beside it on the ground: side 1 is its left.
func beside(side: int, out := 0.85) -> Vector3:
	var left := Vector3(cos(yaw), 0.0, -sin(yaw))
	var at := global_position + left * out * float(side) - forward() * 0.05
	at.y = ground_at(at.x, at.z, global_position.y)
	return at


func can_mount(_p: Player) -> bool:
	return rider == null and not puppet and is_alive() and phase == "ground" and absf(speed) < 1.5


func can_dismount() -> bool:
	return phase == "ground"


## One step under the rider: `wish` is the stick in the world, length 0..1.
func ride_step(_delta: float, _wish: Vector3, _spur: bool) -> void:
	pass


func ride_input(_event: InputEvent) -> void:
	pass


## What the ride's panel shows (RideHud).
func hud_state() -> Dictionary:
	return {"title": title, "mode": "", "speed": absf(speed) * 3.6, "health": health / max_health,
		"stamina": stamina / max_stamina}


## A blow that lands on the mount rather than the rider.
func hurt(amount: float) -> void:
	if amount <= 0.0 or not is_alive():
		return
	health = maxf(0.0, health - amount)
	hurt_t = 0.6
	if health <= 0.0:
		_give_out()


func _give_out() -> void:
	if rider:
		rider.saddle.throw_off()


func _set_phase(p: String) -> void:
	if p != phase:
		phase = p
		phase_changed.emit(p)


# --- co-op ------------------------------------------------------------------

func net_update(pos: Vector3, p_yaw: float, p_pitch: float, p_roll: float, p_phase: String, p_speed: float) -> void:
	if _net_to.is_empty() or global_position.distance_to(pos) > 25.0:
		global_position = pos
		yaw = p_yaw
	_net_to = {"pos": pos, "yaw": p_yaw, "pitch": p_pitch, "roll": p_roll, "speed": p_speed}
	_set_phase(p_phase if p_phase != "" else "ground")


func _follow_word(delta: float) -> void:
	if _net_to.is_empty():
		return
	var k := 1.0 - exp(-SMOOTH * delta)
	var was := yaw
	global_position = global_position.lerp(_net_to.pos, k)
	yaw = lerp_angle(yaw, _net_to.yaw, k)
	yaw_rate = wrapf(yaw - was, -PI, PI) / maxf(delta, 0.001)
	pitch = lerpf(pitch, _net_to.pitch, k)
	roll = lerpf(roll, _net_to.roll, k)
	speed = lerpf(speed, _net_to.speed, k)


# --- shared looks -----------------------------------------------------------

func _measure_far() -> void:
	var cam := get_viewport().get_camera_3d() if is_inside_tree() else null
	far = cam.global_position.distance_to(global_position) if cam else 0.0


static func solid_material(dir: String, stem: String) -> ORMMaterial3D:
	var m := ORMMaterial3D.new()
	m.albedo_texture = load("%s/T_%s.webp" % [dir, stem])
	m.orm_texture = load("%s/T_%s_ORM.webp" % [dir, stem])
	m.normal_enabled = true
	m.normal_texture = load("%s/T_%s_Normal.webp" % [dir, stem])
	return m

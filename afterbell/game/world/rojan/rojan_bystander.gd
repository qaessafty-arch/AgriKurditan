class_name RojanBystander
extends Node3D
## A villager who stands on the Old Village's square with his hands at his
## sash: "Kurdish Man" by AlaPasta (CC BY 4.0, assets/characters/kurdish_man).
## The model is one closed surface with the hands joined, so he does not
## walk: he breathes, shifts, looks round at whoever comes near and stoops at
## gunfire. No words of his own. Each machine moves its own; nothing is sent.

const DIR := "res://assets/characters/kurdish_man/"
const SCENE := DIR + "kurdish_man.glb"
const SKIN := DIR + "T_KurdishMan.png"
const SEEN := 140.0            ## as the other villagers (RojanFolk.NEAR)
const NOTICES := 7.0
const TURN := deg_to_rad(52.0) ## as far as the head goes, some of it from the chest
const STOOP := 0.5             ## radians, at a shot
const QUIET := 9.0

static var _mat: StandardMaterial3D

var rig: Skeleton3D
var _t := randf() * 9.0
var _check := 0.0
var _look := 0.0
var _low := 0.0
var _alarm := 0.0


static func files() -> Array:
	return [SCENE, SKIN]


func _ready() -> void:
	add_to_group(&"rojan_ears")
	var body := (load(SCENE) as PackedScene).instantiate()
	add_child(body)
	rig = body.find_children("*", "Skeleton3D", true, false)[0]
	if _mat == null:
		_mat = StandardMaterial3D.new()
		_mat.albedo_texture = load(SKIN)
		_mat.albedo_color = Color(0.80, 0.74, 0.65)   # lit in its own photo already: down to the others' tones
		_mat.roughness = 0.85
		_mat.metallic_specular = 0.3
	for m: MeshInstance3D in body.find_children("*", "MeshInstance3D", true, false):
		m.material_override = _mat
		m.layers |= RojanHouse.LIGHT_LAYER
	var solid := StaticBody3D.new()
	var cs := CollisionShape3D.new()
	var shape := CapsuleShape3D.new()
	shape.radius = 0.3
	shape.height = 1.74
	cs.shape = shape
	cs.position.y = 0.87
	solid.add_child(cs)
	add_child(solid)


## The same call the soldiers and villagers get.
func heard_shot(_shooter: Node3D, at: Vector3, reach: float) -> void:
	if visible and at.distance_to(global_position) < minf(reach, RojanFolk.FRIGHT):
		_alarm = QUIET


func _process(delta: float) -> void:
	_check -= delta
	if _check <= 0.0:
		_check = 0.5
		var cam := get_viewport().get_camera_3d()
		var hour := float(Campaign.world.hour)
		visible = cam != null and cam.global_position.distance_to(global_position) < SEEN \
				and hour > RojanFolk.HOURS.x and hour < RojanFolk.HOURS.y
	if visible:
		pose(delta)


## One step of standing there.
func pose(delta: float) -> void:
	_t += delta
	_alarm = maxf(0.0, _alarm - delta)
	_low = move_toward(_low, 1.0 if _alarm > 0.0 else 0.0, delta * (4.0 if _alarm > 0.0 else 0.8))
	var want := 0.22 * sin(_t * 0.31) * sin(_t * 0.13)
	var who := get_tree().get_first_node_in_group(&"player") as Node3D
	if who:
		var to := to_local(who.global_position)
		if Vector2(to.x, to.z).length() < NOTICES and to.z > -1.0:   # not at someone behind
			want = clampf(atan2(to.x, to.z), -TURN, TURN)
	_look = lerp_angle(_look, want, 1.0 - exp(-3.0 * delta))
	var breath := sin(_t * 1.5)
	var low := smoothstep(0.0, 1.0, _low) * STOOP
	_turn("Spine", Vector3(low * 0.6 + 0.004 * breath, _look * 0.1, 0.012 * sin(_t * 0.37)))
	_turn("Chest", Vector3(low * 0.4 - 0.012 * breath, _look * 0.2, 0.0))
	_turn("Head", Vector3(low * 0.3 + 0.03 * sin(_t * 0.23), _look * 0.7, 0.0))


func _turn(bone: String, by: Vector3) -> void:
	var i := rig.find_bone(bone)
	rig.set_bone_pose_rotation(i, rig.get_bone_rest(i).basis.get_rotation_quaternion() * Quaternion.from_euler(by))

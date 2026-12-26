class_name Ragdoll
extends RefCounted
## A physics death for a humanoid CharacterModel: eleven PhysicalBone3D
## capsules (hips, chest, head, the arms and legs) under a
## PhysicalBoneSimulator3D, built from the rig's own bone positions the
## moment the body falls, pushed by the killing blow, and freed again when
## the body is revived or removed.
##
## Both rigs work: the library skeleton (pelvis, spine_02, thigh_l...) and
## the hero's humanoid one, through CharacterModel.bone(). A rig missing any
## of the bones gets no ragdoll and keeps the death clip. Off on the low
## quality preset, and at most MAX_ACTIVE bodies fall this way at once (the
## rest play the death clip), so a cleared camp costs a bounded amount of
## physics on a phone.

## [bone, the bone its capsule reaches to ("" = a ball), radius, mass]
const SEGMENTS := [
	["pelvis", "spine_02", 0.12, 10.0],
	["spine_02", "neck_01", 0.13, 10.0],
	["Head", "", 0.11, 4.0],
	["upperarm_l", "lowerarm_l", 0.05, 2.0],
	["lowerarm_l", "hand_l", 0.045, 1.5],
	["upperarm_r", "lowerarm_r", 0.05, 2.0],
	["lowerarm_r", "hand_r", 0.045, 1.5],
	["thigh_l", "calf_l", 0.07, 6.0],
	["calf_l", "foot_l", 0.055, 4.0],
	["thigh_r", "calf_r", 0.07, 6.0],
	["calf_r", "foot_r", 0.055, 4.0],
]
const MAX_ACTIVE := 4
const WORLD := 1
## Bodies falling right now (all ragdolls).
static var active := 0

var model: CharacterModel
var sim: PhysicalBoneSimulator3D
var bones: Array[PhysicalBone3D] = []
var running := false


## Whether ragdolls are on for this quality preset.
static func enabled() -> bool:
	return Settings.quality_at_least("medium")


## Starts a ragdoll on `m`, pushed by `push` (m/s). Null when ragdolls are
## off, too many are falling, or the rig lacks a bone: the caller plays the
## death clip instead.
## `at`: where a round struck; that part of the body is thrown hardest.
static func fall(m: CharacterModel, push: Vector3, at := Vector3.INF) -> Ragdoll:
	if m == null or not enabled() or active >= MAX_ACTIVE or m.skeleton == null:
		return null
	var r := Ragdoll.new()
	if not r._build(m):
		return null
	r._start(push)
	r._struck(push, at)
	return r


func _build(m: CharacterModel) -> bool:
	model = m
	var sk := m.skeleton
	if PersonFace.of(sk):
		PersonFace.of(sk).shut(true)
	var idx := {}
	for seg: Array in SEGMENTS:
		for n: String in [seg[0], seg[1]]:
			if n == "" or idx.has(n):
				continue
			var i := sk.find_bone(m.bone(n))
			if i < 0:
				return false
			idx[n] = i
	sim = PhysicalBoneSimulator3D.new()
	sim.name = "Ragdoll"
	sk.add_child(sim)
	for seg: Array in SEGMENTS:
		var bi: int = idx[seg[0]]
		var pb := PhysicalBone3D.new()
		pb.name = "RB_" + String(seg[0])
		pb.bone_name = sk.get_bone_name(bi)
		pb.collision_layer = 0          # nothing collides into a falling body
		pb.collision_mask = WORLD       # it lies on the ground and walls
		pb.mass = float(seg[3])
		pb.linear_damp = 0.5
		pb.angular_damp = 2.0
		pb.friction = 0.9
		pb.joint_type = PhysicalBone3D.JOINT_TYPE_CONE
		pb.set(&"joint_constraints/swing_span", 45.0)
		pb.set(&"joint_constraints/twist_span", 25.0)
		var cs := CollisionShape3D.new()
		var r: float = seg[2]
		var to: Vector3
		if String(seg[1]) == "":
			to = Vector3(0, r * 2.0, 0)   # the head: a ball just above the neck joint
			var ball := SphereShape3D.new()
			ball.radius = r
			cs.shape = ball
			cs.position = to * 0.5
		else:
			var rest := sk.get_bone_global_rest(bi)
			to = rest.affine_inverse() * sk.get_bone_global_rest(idx[seg[1]]).origin
			var cap := CapsuleShape3D.new()
			cap.radius = r
			cap.height = maxf(to.length() + r, r * 2.0 + 0.01)
			cs.shape = cap
			cs.transform = Transform3D(_along(to), to * 0.5)
		pb.add_child(cs)
		sim.add_child(pb)
		bones.append(pb)
	# the node keeps this object alive, so the count is released with it
	# even when the caller dropped its reference
	sim.set_meta(&"ragdoll", self)
	sim.tree_exiting.connect(_on_gone)
	return true


## A basis whose Y axis points along `v`.
static func _along(v: Vector3) -> Basis:
	var y := v.normalized()
	var ref := Vector3.FORWARD if absf(y.dot(Vector3.FORWARD)) < 0.9 else Vector3.RIGHT
	var x := ref.cross(y).normalized()
	return Basis(x, y, x.cross(y).normalized())


func _start(push: Vector3) -> void:
	running = true
	active += 1
	sim.physical_bones_start_simulation()
	for pb in bones:
		pb.linear_velocity = push
	# the chest takes the blow a little harder: the body folds, not slides
	if bones.size() > 1:
		bones[1].linear_velocity = push * 1.3


func _struck(push: Vector3, at: Vector3) -> void:
	if not at.is_finite():
		return
	var near: PhysicalBone3D = null
	for pb in bones:
		if near == null or pb.global_position.distance_to(at) < near.global_position.distance_to(at):
			near = pb
	if near and near.global_position.distance_to(at) < 0.6:
		near.linear_velocity = push * 2.6 + Vector3.UP * 0.4


## Back on its feet (Player.revive): the pose returns to the animation.
func stop() -> void:
	if sim == null or not is_instance_valid(sim):
		return
	sim.physical_bones_stop_simulation()
	sim.queue_free()
	if is_instance_valid(model) and PersonFace.of(model.skeleton):
		PersonFace.of(model.skeleton).shut(false)


## Where the hips lie now (world space).
func hips() -> Vector3:
	if bones.is_empty() or not is_instance_valid(bones[0]):
		return model.global_position if is_instance_valid(model) else Vector3.ZERO
	return bones[0].global_position


func _on_gone() -> void:
	if running:
		running = false
		active = maxi(0, active - 1)

class_name BladeGrip
extends RefCounted
## Puts a hilt in a hand and a shield on a forearm. The hand's own bones say
## where: the grip lies across the palm from the little finger to the first,
## and the edge looks the way the knuckles do. So any body on the library's
## skeleton holds any of EraThings' arms without numbers of its own.

const PALM := 0.045              ## metres from the knuckles' line into the hand


## Hangs `kind` in the right hand; the thing lies along z with its grip at 0.
static func hand(body: CharacterModel, kind: String, side := "r", slide := 0.0, seen := 90.0) -> Node3D:
	var sk := body.skeleton
	var wrist := _rest(sk, "hand_" + side)
	var first := _rest(sk, "index_01_" + side)
	var last := _rest(sk, "pinky_01_" + side)
	var mid := _rest(sk, "middle_01_" + side)
	var along := (first - last).normalized()
	var edge := (mid - wrist)
	edge = (edge - along * edge.dot(along)).normalized()
	var inward := along.cross(edge) * (1.0 if side == "l" else -1.0)
	var at := (first + last) * 0.5 - edge * 0.012 + _palm_side(sk, side, inward) * PALM + along * slide
	return _hang(body, "hand_" + side, Transform3D(Basis(edge.cross(along), edge, along), at), kind, seen)


## Straps a shield (EraThings', lying face up) to the outside of the left arm.
static func forearm(body: CharacterModel, kind: String, seen := 90.0) -> Node3D:
	var sk := body.skeleton
	var elbow := _rest(sk, "lowerarm_l")
	var wrist := _rest(sk, "hand_l")
	var along := (wrist - elbow).normalized()
	# the back of the hand is the outside of the arm
	var out := -_palm_side(sk, "l", (_rest(sk, "index_01_l") - _rest(sk, "pinky_01_l")).cross(along).normalized())
	out = (out - along * out.dot(along)).normalized()
	return _hang(body, "lowerarm_l", Transform3D(Basis(along, out, along.cross(out)), elbow.lerp(wrist, 0.72) + out * 0.05), kind, seen)


## `way` turned to the side the fingers close to.
static func _palm_side(sk: Skeleton3D, side: String, way: Vector3) -> Vector3:
	var curl := _rest(sk, "middle_03_" + side) - _rest(sk, "middle_01_" + side)
	var hand := _rest(sk, "middle_01_" + side) - _rest(sk, "hand_" + side)
	var bend := curl - hand.normalized() * curl.dot(hand.normalized())
	return way if way.dot(bend) >= 0.0 else -way


static func _rest(sk: Skeleton3D, bone: String) -> Vector3:
	return sk.get_bone_global_rest(sk.find_bone(bone)).origin


static func _hang(body: CharacterModel, bone: String, how: Transform3D, kind: String, seen: float) -> Node3D:
	var sk := body.skeleton
	var at := BoneAttachment3D.new()
	at.name = "Arm_" + kind
	at.bone_name = bone
	sk.add_child(at)
	var mi := EraThings.make(kind, seen)
	EraThings.shake_clean(mi)
	mi.transform = sk.get_bone_global_rest(sk.find_bone(bone)).affine_inverse() * how
	at.add_child(mi)
	return at

class_name RojanHousePool
extends RefCounted
## Houses that share their shape (F115). A hundred villages' houses each with
## a mesh of its own would not fit in a phone's memory, so the places of the
## settled land choose from KINDS shapes for each tradition: the house is built
## once (RojanHouse) and every other one like it is a copy that shares its
## mesh and its collision. The walls are mapped in world space and each house
## turns its own way, so two of a kind seldom look it.

const KINDS := 7

var _shapes := {}      ## [tradition, big] -> Array of {kind, w, d, h, seed, stone}
var _made := {}        ## [tradition, big, number, plan] -> the first one built


## The `n`th shape of a tradition; `big`: a town's.
func shape(like: String, big: bool, n: int, style: Dictionary) -> Dictionary:
	var key := [like, big]
	if not _shapes.has(key):
		var rng := RandomNumberGenerator.new()
		rng.seed = hash(key)
		var list: Array = []
		for i in KINDS:
			list.append({
				# as many of them in stone as the tradition has it
				"kind": "stone" if (i + 0.5) / KINDS < float(style.get("stone", 0.6)) else "plaster",
				"w": lerpf(5.6, 8.6, rng.randf()) if big else lerpf(4.6, 7.0, rng.randf()),
				"d": lerpf(5.0, 7.0, rng.randf()) if big else lerpf(4.2, 6.0, rng.randf()),
				"h": lerpf(3.0, 3.6, rng.randf()) if big else lerpf(2.8, 3.2, rng.randf()),
				"seed": rng.randi(), "like": like, "big": big, "n": i,
			})
		_shapes[key] = list
	return _shapes[key][posmod(n, KINDS)]


## A house of that shape and plan.
func take(one: Dictionary, plan: String, style: Dictionary) -> Node3D:
	var key := [one.like, one.big, one.n, plan]
	if not _made.has(key):
		_made[key] = RojanHouse.build(one.kind, one.w, one.d, one.h, one.seed, plan, style)
	var first: Node3D = _made[key]
	var copy: Node3D = first.duplicate()
	# (a duplicate leaves the shader's per-house value behind)
	(copy.get_node("Mesh") as MeshInstance3D).set_instance_shader_parameter("house", Vector4(one.w * 0.5, one.d * 0.5, one.h, RojanBuilder.ROUND))
	return copy


func shapes() -> int:
	return _made.size()


func _notification(what: int) -> void:
	if what == NOTIFICATION_PREDELETE:
		for n: Node3D in _made.values():
			n.free()

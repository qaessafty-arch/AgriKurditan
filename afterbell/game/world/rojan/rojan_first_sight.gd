class_name RojanFirstSight
extends RefCounted
## Shows the graphics driver, behind the loading screen, one of everything that is
## otherwise drawn for the first time in the middle of play (F118). A phone stands
## still for as long as it takes to prepare such a thing, a tenth of a second
## and more: the head that can move, when somebody first comes near; a plant that did not
## grow at the start; the full trees; the cliffs' ledges and blocks.
##
## What the start already shows (the ground, houses, grass) is not repeated.

static var on := true          ## off only to measure what it is good for (tests/tools/hitches)

const APART := 0.5
const AWAY := 6.0             ## metres before the camera


static func show_all(rj: Rojan, cam: Camera3D) -> int:
	if not LoadPacer.on or not on:
		return 0                  # tests and tools build without a loading screen
	var stand := Node3D.new()
	stand.name = "FirstSight"
	cam.add_child(stand)
	var things := things_of(rj)
	for i in things.size():
		var g := things[i]
		stand.add_child(g)
		var wide := int(ceil(sqrt(things.size())))
		var size := maxf(0.01, g.get_aabb().size.length())
		g.position = Vector3((i % wide - wide * 0.5) * APART, (i / wide - wide * 0.5) * APART, -AWAY)
		g.scale = Vector3.ONE * minf(1.0, 0.5 / size)
	_head(rj, stand)
	rj.near_trees.show_each(stand.global_transform * Vector3(0.0, -2.0, -AWAY * 3.0))
	await LoadPacer.look()
	await LoadPacer.look()        # the second time as it will be drawn from now on
	stand.queue_free()
	rj.near_trees.hide_all()
	return things.size()


## One of each kind, as it is drawn in the world: in a MultiMesh where the
## world does so, with and without a shadow of its own as there.
static func things_of(rj: Rojan) -> Array[GeometryInstance3D]:
	var out: Array[GeometryInstance3D] = []
	for kind: String in rj.scatter.meshes:
		for i in (rj.scatter.meshes[kind] as Array).size():
			var mi := rj.scatter._batch(kind, i, [Transform3D.IDENTITY])
			mi.visibility_range_end = 0.0
			out.append(mi)
	for i in rj.crags.blocks.size():
		var mi := rj.crags._batch(i, [Transform3D.IDENTITY])
		mi.visibility_range_end = 0.0
		out.append(mi)
	var ledge := MeshInstance3D.new()
	ledge.mesh = _ledge()
	ledge.material_override = rj.crags.material
	out.append(ledge)
	return out


## A corner of rock with the vertices a real ledge has.
static func _ledge() -> ArrayMesh:
	var arr := []
	arr.resize(Mesh.ARRAY_MAX)
	arr[Mesh.ARRAY_VERTEX] = PackedVector3Array([Vector3.ZERO, Vector3.UP, Vector3.RIGHT])
	arr[Mesh.ARRAY_NORMAL] = PackedVector3Array([Vector3.BACK, Vector3.BACK, Vector3.BACK])
	arr[Mesh.ARRAY_COLOR] = PackedColorArray([Color.WHITE, Color.WHITE, Color.WHITE])
	var m := ArrayMesh.new()
	m.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, arr)
	return m


## Somebody with the head that moves (PersonFace), as it comes and goes at 6 m.
static func _head(rj: Rojan, stand: Node3D) -> void:
	if not Settings.quality_at_least("medium"):
		return                    # nobody has one there
	var m := CharacterModel.new()
	m.outfit = "villager"
	m.outfit_variant = "0"
	stand.add_child(m)
	m.position = Vector3(0.0, -1.0, -AWAY)
	RojanHouse.light_people(m)
	var face := PersonFace.give(m)
	if face:
		face.set_process(false)
		face.come(true)

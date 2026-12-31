class_name RojanNearTrees
extends Node3D
## The trees within a few steps of the player, in full: thin twigs and many
## small leaf sprays (RojanTreeShape.fine) in place of the light mesh's
## larger ones. Every MultiMesh of trees that calls source() takes part:
## the woods, the orchards and the hedges.
##
## The leaves' shader hides a light crown whose tree stands within
## `near_r` of `near_at`; this node draws the fine crown for exactly those
## trees and moves both together, so none shows twice or not at all. The
## bark is the light mesh's in both.

const GROUP := &"rojan_leafy"
const BUCKET := 24.0
const MOVE := 4.0            ## metres walked before the ring is gathered again

var focus: Node3D
var reach := 0.0             ## how far fine trees go; 0 turns them off
var shown := 0               ## fine trees drawn now (tests, the performance test)
var _batches := {}           ## "oak_0" -> MultiMeshInstance3D
var _arrays := {}            ## "oak_0" -> [twig arrays, leaf arrays]
var _task := {}
var _last := Vector3(INF, 0, INF)
var _sources := 0


func setup() -> RojanNearTrees:
	name = "NearTrees"
	reach = reach_for_preset()
	near(Vector3.ZERO, 0.0)
	if reach > 0.0:
		_task = BackWork.add(_shape_all)
	return self


static func reach_for_preset() -> float:
	return Settings.phone_value(15.0, Settings.quality_value(0.0, 24.0, 34.0, 46.0))


## Marks `mi` (trees of `kind`, variant `v`, standing at `list`, its own
## transforms) as one whose near trees are drawn in full.
static func source(mi: MultiMeshInstance3D, kind: String, v: int, list: Array) -> void:
	mi.set_meta(&"list", list)
	mi.set_meta(&"tree", "%s_%d" % [kind, v])
	mi.add_to_group(GROUP)


static func near(at: Vector3, r: float) -> void:
	var m := RojanLeaves.near_material()
	m.set_shader_parameter("near_at", Vector2(at.x, at.z))
	m.set_shader_parameter("near_r", r)


## Shapes the fine meshes on a worker thread (some 10 ms each here).
func _shape_all() -> void:
	for kind: String in RojanTreeShape.KINDS:
		for v in RojanTrees.VARIANTS:
			_arrays["%s_%d" % [kind, v]] = RojanTreeShape.fine_arrays(kind, v)


func _exit_tree() -> void:
	_wait()
	near(Vector3.ZERO, 0.0)


func _wait() -> void:
	if not _task.is_empty():
		BackWork.drop(_task)
		_task = {}


func _process(_delta: float) -> void:
	if reach <= 0.0 or focus == null or not is_instance_valid(focus):
		return
	if not _task.is_empty():
		if not BackWork.done(_task):
			return
		_wait()
	var p := focus.global_position
	var there := get_tree().get_node_count_in_group(GROUP)
	if there == _sources and Vector2(p.x - _last.x, p.z - _last.z).length() < MOVE:
		return
	_sources = there
	gather(p)


## Draws the trees around `p` in full, now.
func gather(p: Vector3) -> void:
	_wait()
	_last = p
	var here := {}
	var q := Vector2(p.x, p.z)
	for mi: MultiMeshInstance3D in get_tree().get_nodes_in_group(GROUP):
		if mi.is_queued_for_deletion():
			continue
		if not mi.has_meta(&"spots"):
			_index(mi)
		var spots: Dictionary = mi.get_meta(&"spots")
		var key: String = mi.get_meta(&"tree")
		for x in range(floori((q.x - reach) / BUCKET), floori((q.x + reach) / BUCKET) + 1):
			for z in range(floori((q.y - reach) / BUCKET), floori((q.y + reach) / BUCKET) + 1):
				for xf: Transform3D in spots.get(Vector2i(x, z), []):
					if q.distance_to(Vector2(xf.origin.x, xf.origin.z)) < reach:
						if not here.has(key):
							here[key] = []
						here[key].append(xf)
	shown = 0
	for key: String in here:
		if not _batches.has(key):
			_batches[key] = _batch(key)
		var mm: MultiMesh = (_batches[key] as MultiMeshInstance3D).multimesh
		var list: Array = here[key]
		if mm.instance_count < list.size():
			mm.instance_count = nearest_po2(list.size())
		for i in list.size():
			mm.set_instance_transform(i, list[i])
		mm.visible_instance_count = list.size()
		shown += list.size()
	for key: String in _batches:
		(_batches[key] as MultiMeshInstance3D).visible = here.has(key)
	near(p, reach)


## Every kind made, and one of each stood at `p` for a look behind the
## loading screen (RojanFirstSight): made in play, each held up the frame it came in.
func show_each(p: Vector3) -> void:
	if reach <= 0.0:
		return
	if not _task.is_empty():
		BackWork.finish(_task)
		_task = {}
	for key: String in _arrays:
		if not _batches.has(key):
			_batches[key] = _batch(key)
		var mi := _batches[key] as MultiMeshInstance3D
		mi.multimesh.instance_count = 1
		mi.multimesh.set_instance_transform(0, Transform3D(Basis.IDENTITY, p))
		mi.multimesh.visible_instance_count = 1
		mi.visible = true


func hide_all() -> void:
	for key: String in _batches:
		(_batches[key] as MultiMeshInstance3D).visible = false
	_last = Vector3(INF, 0, INF)


## Sorts one source's trees into squares of the map, once.
func _index(mi: MultiMeshInstance3D) -> void:
	var spots := {}
	var at := mi.global_transform
	for own: Transform3D in mi.get_meta(&"list"):
		var xf := at * own
		var b := Vector2i(floori(xf.origin.x / BUCKET), floori(xf.origin.z / BUCKET))
		if not spots.has(b):
			spots[b] = []
		spots[b].append(xf)
	mi.set_meta(&"spots", spots)
	mi.remove_meta(&"list")


func _batch(key: String) -> MultiMeshInstance3D:
	var mesh := ArrayMesh.new()
	for a: Array in _arrays[key]:
		mesh.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, a)
	mesh.surface_set_material(0, RojanTrees.bark_material())
	mesh.surface_set_material(1, RojanLeaves.leaf_material())
	var mm := MultiMesh.new()
	mm.transform_format = MultiMesh.TRANSFORM_3D
	mm.mesh = mesh
	var mi := MultiMeshInstance3D.new()
	mi.name = "Fine_" + key
	mi.multimesh = mm
	if key.begins_with("bush"):
		mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(mi)
	return mi

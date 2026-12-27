extends Node
## World reactions (autoload `Reactions`): how the ground answers the bodies
## that move over it. Footprints are left on soft ground (mud after rain,
## snow, dust); the scene says what the ground is (see `surface_source`).

## The scene's ground: an object with `ground_surface(pos: Vector3) -> StringName`
## (&"" for hard ground, else &"mud", &"snow" and so on, see Footprints).
var surface_source: Object

var _prints: Footprints


## Clears prints and the ground source (tests; a new scene sets its own).
func reset() -> void:
	surface_source = null
	if _prints != null and is_instance_valid(_prints):
		_prints.queue_free()   # and clean ground: no prints carried over
	_prints = null


## A footstep at `pos` (the foot on the ground). Leaves a print where the
## ground is soft. `side` -1 left, 1 right. Returns the surface stepped on.
func step(pos: Vector3, facing: Vector3, side: int, normal := Vector3.UP, size := 1.0) -> StringName:
	var surf := ground_at(pos)
	if Footprints.SURFACES.has(surf):   # ice and hard ground keep no prints
		footprints().stamp(pos, facing, side, normal, surf, size)
	return surf


## What the ground at `pos` is, from the scene (&"" if hard or unknown).
func ground_at(pos: Vector3) -> StringName:
	if surface_source == null or not is_instance_valid(surface_source) \
			or not surface_source.has_method(&"ground_surface"):
		return &""
	return surface_source.call(&"ground_surface", pos)


## The footprint layer of the current scene (made on first use, so a new
## scene starts with clean ground).
func footprints() -> Footprints:
	var scene := get_tree().current_scene
	if _prints == null or not is_instance_valid(_prints) or _prints.get_parent() != scene:
		_prints = Footprints.new()
		_prints.name = "Footprints"
		(scene if scene else get_tree().root).add_child(_prints)
	return _prints

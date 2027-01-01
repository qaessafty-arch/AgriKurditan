class_name EraPlace
extends Node3D
## The land of one history chapter with all that is built on it. Each chapter
## has its own; EraScene knows it only by what is written here.

signal progressed(part: float)

var land: EraLand
## name -> Vector3: where the things of the story are
var spots := {}
## Vector3: where the besiegers' guns stand, if any
var guns: Array = []


## Everything that stands: awaited behind the loading screen.
func build() -> void:
	pass


## Changes the place to the chapter's `state` (HistoryChapter.states).
func put(_state: Dictionary) -> void:
	pass


## The height to walk at.
func floor_at(x: float, z: float) -> float:
	return land.height(x, z)


## Whether somebody there cannot get out by himself: the bed of a gorge.
func lost_in(_at: Vector3) -> bool:
	return false


## The place's smoke, if it has any: [centre, reach, height]
func smoke_room(_name: String) -> Array:
	return []


## Where the player starts in a state that names no goal.
func start() -> Vector3:
	return Vector3.ZERO


## A spot by name, one beside it, or a point on the land.
func spot(v: Variant) -> Vector3:
	if v is Vector3:
		return v
	if v is Vector2:
		return Vector3(v.x, floor_at(v.x, v.y), v.y)
	if v is String:
		return spots[v]
	var p: Vector3 = spots[v[0]] + Vector3(v[1], 0.0, v[2])
	# beside a spot out on the hills the ground is not level
	if absf(spots[v[0]].y - land.height(spots[v[0]].x, spots[v[0]].z)) < 0.4:
		p.y = floor_at(p.x, p.z)
	return p


func has_spot(v: Variant) -> bool:
	return v is Vector2 or v is Vector3 or spots.has(v if v is String else v[0])


func surface(_p: Vector3) -> StringName:
	return &""

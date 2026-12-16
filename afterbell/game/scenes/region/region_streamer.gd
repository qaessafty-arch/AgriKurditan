class_name RegionStreamer
extends Node
## Streams the continent's lands (Continent) so walking between them needs
## no reload and no fade. As you near a border, the land beyond is built in
## small steps (RegionBuilder.build_steps), a few milliseconds a frame,
## where it lies; its far mesh gives way to it once whole. Over the border,
## the region swaps it in (Region.switch_land) and the land you left stays
## built behind you, so turning back is free. A land far behind is let go.
##
## Only one neighbour is kept built at a time (memory on phones). Sealed
## lands are never streamed: their border holds (RegionBorders). In co-op
## the crossing keeps the old reload, so every peer moves together.

## Start building the land beyond a border this close to it (metres).
const START := 60.0
## Let a built neighbour go once you are this far from its border.
const DROP := 95.0
## Milliseconds of building per frame; at least one step runs each frame.
const BUDGET_MS := 5.0

var region: Node              # the Region (duck-typed: region_id, player, builder, land)
var id := ""                  # the neighbour being built or kept ("" = none)
var builder: RegionBuilder    # its builder
var ground: Node3D            # its ground, placed where it lies
var _holder: Node3D
var _steps: Array[Callable] = []
var _next := 0
## For tests and the profile: the longest frame of building so far (ms).
var worst_ms := 0.0


func setup(p_region: Node) -> void:
	region = p_region


## True once the neighbour `to` is built in full.
func ready_for(to: String) -> bool:
	return id == to and _steps.is_empty() and ground != null


## The land nearest the player's border, if they are close enough to one
## that is open; "" otherwise.
func wanted() -> String:
	var p: Player = region.player
	if p == null or not Continent.has(region.region_id):
		return ""
	if region.vault and region.vault.inside:
		return ""   # underground: the land beyond is not in view
	var here := Vector2(p.global_position.x, p.global_position.z)
	var best := ""
	var bd := START
	for n: String in Continent.neighbours(region.region_id):
		if not RegionData.is_unlocked(n):
			continue
		var d := _border_distance(here, n)
		if d < bd:
			bd = d
			best = n
	return best


## Distance from a point (current land's coordinates) to the border with `n`.
func _border_distance(here: Vector2, n: String) -> float:
	var dir := (Continent.offset(n) - Continent.offset(region.region_id)).normalized()
	return Continent.HALF - here.dot(dir)


func _process(_delta: float) -> void:
	if region == null or region.switching or Net.active():
		return
	var want := wanted()
	if want != "" and want != id:
		_start(want)
	elif id != "" and want == "":
		var p: Player = region.player
		if p and _border_distance(Vector2(p.global_position.x, p.global_position.z), id) > DROP:
			release()
	_work(BUDGET_MS)
	CharacterModel.settle_prewarm()


func _start(to: String) -> void:
	release()
	id = to
	builder = RegionBuilder.new(RegionData.region(to))
	_holder = Node3D.new()
	_holder.name = "Stream_" + to
	var at := Continent.offset(to) - Continent.offset(region.region_id)
	_holder.position = Vector3(at.x, 0, at.y)
	_holder.visible = false     # shown whole, never half-built
	region.add_child(_holder)
	_steps = builder.build_steps(_holder, false)
	# its villagers' looks, merged ahead (the slow part on a worker)
	var npcs: Dictionary = RegionData.region(to).get("npcs", {})
	for nid: String in npcs:
		var look: Array = npcs[nid].look
		_steps.append(CharacterModel.prewarm.bind("ranger", look[0], look[1], Color(look[2])))
	_next = 0


## Runs build steps for up to `budget_ms` (at least one).
func _work(budget_ms: float) -> void:
	if _steps.is_empty():
		return
	var t0 := Time.get_ticks_usec()
	while _next < _steps.size():
		_steps[_next].call()
		_next += 1
		if (Time.get_ticks_usec() - t0) / 1000.0 >= budget_ms:
			break
	worst_ms = maxf(worst_ms, (Time.get_ticks_usec() - t0) / 1000.0)
	if _next >= _steps.size():
		_finish()


func _finish() -> void:
	_steps.clear()
	ground = builder.root
	builder.activate(false)
	_holder.visible = true
	region.builder.set_far_visible(id, false)


## Builds whatever is left of `to` now (a frame's hitch, never a fade):
## for a crossing that outran the streaming.
func complete(to: String) -> void:
	if id != to:
		_start(to)
	_work(1e9)


## Hands the built neighbour over for the crossing: its builder and ground.
## The streamer is left empty until adopt() gives it the land left behind.
func take() -> Array:
	var out := [builder, ground]
	ground.get_parent().remove_child(ground)
	_holder.queue_free()
	_holder = null
	id = ""
	builder = null
	ground = null
	return out


## Keeps the land just left (its builder and ground) built, as the
## neighbour behind the player.
func adopt(from: String, b: RegionBuilder, g: Node3D) -> void:
	release()
	id = from
	builder = b
	_holder = Node3D.new()
	_holder.name = "Stream_" + from
	var at := Continent.offset(from) - Continent.offset(region.region_id)
	_holder.position = Vector3(at.x, 0, at.y)
	region.add_child(_holder)
	g.position = Vector3.ZERO
	_holder.add_child(g)
	ground = g
	_steps.clear()
	region.builder.set_far_visible(from, false)


## Lets the kept neighbour go; its far mesh shows again.
func release() -> void:
	if id != "" and region and region.builder:
		region.builder.set_far_visible(id, true)
	if _holder:
		_holder.queue_free()
	_holder = null
	id = ""
	builder = null
	ground = null
	_steps.clear()
	_next = 0

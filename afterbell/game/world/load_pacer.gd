class_name LoadPacer
extends RefCounted
## Lets a big scene build itself in slices behind the loading screen (B19).
##
## On Android the game's one thread also answers when the player leaves the
## app and comes back. A map built in one go held that thread for seconds,
## so it could not answer. A builder calls `await LoadPacer.breathe()`
## between pieces of work: while a paced load is on, it gives a frame back
## once SLICE_MS have gone by; otherwise it returns at once, so tests and
## tools still build a scene within one call.

## Long enough that waiting for the next frame costs little, short enough
## that the bar moves and the phone gets its answer.
const SLICE_MS := 70

## Set by SceneLoader while it brings a scene up.
static var on := false
static var slice := SLICE_MS     ## a test sets 0: a frame back at every breath
static var longest_ms := 0       ## the longest slice of this load (tests)
static var _since := 0
static var _watching := false
static var _land := 0            ## the scene being built (its instance id)


static func begin() -> void:
	on = true
	longest_ms = 0
	_land = 0
	_since = Time.get_ticks_msec()


## `land` is what the builders work on from here: once it is gone, they stop.
static func build_for(land: Node) -> void:
	_land = land.get_instance_id() if on else 0


static func end() -> void:
	on = false
	_land = 0
	unwatch()


## From here on the land is drawn only in `look`: drawing it every frame
## behind the loading screen would slow the load.
static func watch() -> void:
	_watching = true
	(Engine.get_main_loop() as SceneTree).root.disable_3d = true


static func unwatch() -> void:
	if _watching:
		(Engine.get_main_loop() as SceneTree).root.disable_3d = false
	_watching = false


## One look at what is new, so the graphics driver prepares those materials
## now and not all of them at the end.
static func look() -> void:
	if not on or not _watching:
		await breathe()
		return
	var root := (Engine.get_main_loop() as SceneTree).root
	root.disable_3d = false
	await rest()
	root.disable_3d = _watching


static func breathe() -> void:
	if not on or Time.get_ticks_msec() - _since < slice:
		return
	await rest()


## Gives a frame back now.
static func rest() -> void:
	longest_ms = maxi(longest_ms, Time.get_ticks_msec() - _since)
	var land := _land
	await (Engine.get_main_loop() as SceneTree).process_frame
	if land != 0 and not is_instance_id_valid(land):
		# the player left, or the host did. Waiting for something that is freed
		# without ever speaking ends this call and all that wait for it
		var gone := Node.new()
		gone.queue_free()
		await gone.tree_entered
	_since = Time.get_ticks_msec()

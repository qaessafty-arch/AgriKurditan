class_name RojanPreload
extends RefCounted
## Loads Rojan's set-piece meshes on worker threads while the main thread
## builds the terrain (S7, B9): the files are read and decoded in the
## background, and `fetch` hands each one over (waiting only if it is not
## ready yet). Anything not requested loads as before.
##
## Only a few files load at once (`lanes_for`, B17). A worker that makes a
## material's shader holds the engine's shader lock while other workers
## compile its variants; when every other worker is waiting for that same
## lock, nobody is left to compile and the game freezes for good. One load
## per file did exactly that on a 4-core machine with an empty shader cache.
##
## The readers are threads of their own, not WorkerThreadPool tasks (B23):
## Godot 4.7's pool now and then never marks a task that calls `load` as
## completed, though it has returned, and the map waited for it for good.

static var _mutex := Mutex.new()
static var _queue: Array[String] = []
## Finished loads, held until `fetch` takes them or `finish` lets go.
static var _done := {}
static var _threads: Array[Thread] = []
static var _reading := {}        ## under way now


## How many files may load at once on a machine with `cores`: always leaves
## at least one worker free for the engine's own compile jobs.
static func lanes_for(cores: int) -> int:
	return 0 if cores < 2 else clampi(cores / 2 - 1, 1, 3)


## Starts loading `paths` in the background (skips ones already loaded).
static func start(paths: Array) -> void:
	# the headless (dummy) renderer's mesh storage is not safe to fill from
	# worker threads (seen as "Parameter m is null" in co-op smoke runs), so
	# tests and servers load as before
	if DisplayServer.get_name() == "headless":
		return
	begin(paths, lanes_for(OS.get_processor_count()))


## `start` with the number of lanes given (tests).
static func begin(paths: Array, lanes: int) -> void:
	_mutex.lock()
	for p: String in paths:
		if not ResourceLoader.has_cached(p) and ResourceLoader.exists(p):
			_queue.append(p)
	_mutex.unlock()
	for i in mini(lanes, _queue.size()):
		var t := Thread.new()
		if t.start(_drain) == OK:
			_threads.append(t)


static func _drain() -> void:
	while true:
		_mutex.lock()
		var p := "" if _queue.is_empty() else str(_queue.pop_front())
		if p != "":
			_reading[p] = true
		_mutex.unlock()
		if p == "":
			return
		var r := load(p)
		_mutex.lock()
		_done[p] = r
		_reading.erase(p)
		_mutex.unlock()


## The resource at `path`: the background load's result, waiting for it when
## it is under way (the engine joins two loads of one file), otherwise a
## plain load.
static func fetch(path: String) -> Resource:
	_mutex.lock()
	_queue.erase(path)
	var r: Resource = _done.get(path)
	_done.erase(path)
	_mutex.unlock()
	return r if r != null else load(path)


## Waits, a frame at a time, until `paths` have been read (all that were
## asked for when empty), so the main thread never stands in a `load`.
## `on_left` is told each frame how many are still to come.
static func ready(paths: Array = [], on_left := Callable()) -> void:
	while _busy(paths):
		if on_left.is_valid():
			on_left.call(left())
		await LoadPacer.rest()


## How many files are still to be read.
static func left() -> int:
	_mutex.lock()
	var n := _queue.size() + _reading.size()
	_mutex.unlock()
	return n


## Goes by our own record of what has been read, never by whether a thread
## says it has ended (B23).
static func _busy(paths: Array) -> bool:
	if _threads.is_empty():
		return false
	if paths.is_empty():
		return left() > 0
	_mutex.lock()
	var waiting := paths.any(func(p: String) -> bool: return p in _queue or _reading.has(p))
	_mutex.unlock()
	return waiting


## Stops what has not started and lets go of anything never fetched. Rojan
## calls it once the map is built. A load under way is waited for a frame at
## a time, never by blocking: it needs the main thread for its render work.
static func finish() -> void:
	_mutex.lock()
	_queue.clear()
	_mutex.unlock()
	var running := _threads.duplicate()
	_threads.clear()
	for t: Thread in running:
		while t.is_alive():
			await (Engine.get_main_loop() as SceneTree).process_frame
		t.wait_to_finish()
	_mutex.lock()
	_done.clear()
	_mutex.unlock()

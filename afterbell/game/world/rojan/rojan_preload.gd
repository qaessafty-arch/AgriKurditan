class_name RojanPreload
extends RefCounted
## Loads Rojan's set-piece meshes on worker threads while the main thread
## builds the terrain (S7, B9): the files are read and decoded in the
## background, and `fetch` hands each one over (waiting only if it is not
## ready yet). Anything not requested loads as before.


## Starts loading `paths` in the background (skips ones already loaded).
static func start(paths: Array) -> void:
	# the headless (dummy) renderer's mesh storage is not safe to fill from
	# worker threads (seen as "Parameter m is null" in co-op smoke runs), so
	# tests and servers load as before
	if DisplayServer.get_name() == "headless":
		return
	for p: String in paths:
		if ResourceLoader.has_cached(p) or not ResourceLoader.exists(p):
			continue
		if ResourceLoader.load_threaded_get_status(p) == ResourceLoader.THREAD_LOAD_INVALID_RESOURCE:
			ResourceLoader.load_threaded_request(p)


## The resource at `path`: the background load's result when one was
## started, otherwise a plain load.
static func fetch(path: String) -> Resource:
	var st := ResourceLoader.load_threaded_get_status(path)
	if st == ResourceLoader.THREAD_LOAD_IN_PROGRESS or st == ResourceLoader.THREAD_LOAD_LOADED:
		var r := ResourceLoader.load_threaded_get(path)
		if r != null:
			return r
	return load(path)

extends TestCase
## Rojan, S7 (docs/ROJAN_SLICE.md, B9): the map's meshes and models load
## on worker threads while the terrain is built, and the scene records how
## long each step of building took.

var rj: Rojan


func before_each() -> void:
	Campaign.new_campaign()


func after_each() -> void:
	if is_instance_valid(rj):
		rj.queue_free()
	rj = null
	get_tree().paused = false
	await frames(2)


func test_fetch_gives_the_same_resource_as_a_plain_load() -> void:
	var path: String = RojanSettlements.PRELOAD[0]
	assert_true(ResourceLoader.exists(path), "the first preload path exists")
	RojanPreload.start([path])
	var a := RojanPreload.fetch(path)
	assert_true(a is Mesh, "a background load gives the mesh")
	assert_eq(a, load(path), "and the same one a plain load gives")
	var b := RojanPreload.fetch("res://assets/rojan/props/Barrel_01/Barrel_01_game.res")
	assert_true(b is Mesh, "a path never requested still loads")


## B17: as many loads at once as there are workers froze the game while
## Rojan loaded (4 cores, empty shader cache); a worker must stay free.
func test_background_loads_always_leave_workers_free() -> void:
	assert_eq(RojanPreload.lanes_for(1), 0, "one core loads as it goes")
	for cores in range(2, 33):
		var lanes := RojanPreload.lanes_for(cores)
		assert_true(lanes >= 1 and lanes <= 3, "%d cores: 1 to 3 loads at once" % cores)
		assert_true(cores - lanes >= maxi(1, cores / 2), "%d cores: half the workers stay free" % cores)


func test_the_worker_pool_is_large_enough() -> void:
	assert_true(int(ProjectSettings.get_setting("threading/worker_pool/max_threads")) >= 16,
		"Rojan froze on a first run with 4 workers, and with 8 on the old loader")


func test_background_loads_hand_over_everything_and_let_go() -> void:
	var paths: Array = RojanSettlements.PRELOAD.slice(0, 4)
	RojanPreload.begin(paths, 1)
	for p: String in paths:
		assert_true(RojanPreload.fetch(p) is Mesh, "%s arrives" % p)
	await RojanPreload.finish()
	assert_true(RojanPreload._done.is_empty() and RojanPreload._queue.is_empty() \
		and RojanPreload._threads.is_empty(), "nothing is kept once the map is built")


## B23: the map stood at 35% for good on a phone. The engine's worker pool can
## forget to mark a task that loads files as completed; three files at once,
## as on an 8-core phone, made it happen in about 1 load of 8.
func test_the_map_waits_for_files_not_for_the_worker_pool() -> void:
	var paths: Array = RojanSettlements.PRELOAD.slice(4, 12)
	RojanPreload.begin(paths, 3)
	assert_eq(RojanPreload._threads.size(), 3, "three readers, threads of their own")
	var seen: Array[int] = []
	var t0 := Time.get_ticks_msec()
	await RojanPreload.ready([], func(left: int) -> void: seen.append(left))
	assert_true(Time.get_ticks_msec() - t0 < 30000, "the wait ends")
	assert_eq(RojanPreload.left(), 0, "once every file has been read")
	assert_true(RojanPreload._reading.is_empty(), "and nothing is still down as being read")
	for i in range(1, seen.size()):
		assert_true(seen[i] <= seen[i - 1], "the count of files left only falls")
	await RojanPreload.finish()
	assert_true(RojanPreload._threads.is_empty(), "the readers are gone")


## A reader that has not ended must not hold the map up once the files are in.
func test_a_reader_that_never_ends_does_not_hold_the_map() -> void:
	var gate := Semaphore.new()
	var t := Thread.new()
	t.start(func() -> void: gate.wait())
	RojanPreload._threads.append(t)
	assert_false(RojanPreload._busy([]), "no file left: go on")
	gate.post()
	await RojanPreload.finish()


func test_the_loading_bar_moves_while_the_settlements_go_up() -> void:
	var parts: Array[float] = []
	rj = (load(Rojan.SCENE_PATH) as PackedScene).instantiate()
	rj.child_entered_tree.connect(func(n: Node) -> void:
		if n is RojanSettlements:
			(n as RojanSettlements).progressed.connect(func(p: float) -> void: parts.append(p)))
	add_child(rj)
	await physics_frames(2)
	assert_true(parts.size() >= 15, "many small steps, got %d" % parts.size())
	assert_true(is_equal_approx(parts[-1], 1.0), "and the last one is the whole of it")
	for i in range(1, parts.size()):
		assert_true(parts[i] > parts[i - 1], "it only goes forward")


func test_the_preload_lists_cover_what_the_map_loads() -> void:
	for p: String in RojanSettlements.PRELOAD:
		assert_true(ResourceLoader.exists(p), "%s exists" % p)
	assert_true(RojanScatter.all_paths().size() > 10, "the scatter's meshes are listed")
	for p: String in RojanAnimal.model_paths():
		assert_true(ResourceLoader.exists(p), "%s exists" % p)
	rj = (load(Rojan.SCENE_PATH) as PackedScene).instantiate()
	add_child(rj)
	await physics_frames(5)
	for p: String in rj.settlements._meshes:
		assert_true(RojanSettlements.PRELOAD.has(p), "the settlements load %s: add it to PRELOAD" % p)
	for step: String in ["terrain", "forces", "settlements", "river", "scatter", "grass", "trees", "base", "wildlife", "player_hud_net"]:
		assert_true(rj.load_ms.has(step) and float(rj.load_ms[step]) >= 0.0, "the load time of %s is recorded" % step)

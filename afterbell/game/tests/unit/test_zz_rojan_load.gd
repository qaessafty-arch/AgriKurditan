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
		and RojanPreload._tasks.is_empty(), "nothing is kept once the map is built")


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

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

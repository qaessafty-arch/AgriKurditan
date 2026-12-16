extends TestCase
## Quality tiers for weaker phones: on "low" only the nearest body bends
## grass, the snow overlay pass is left off, and wildlife falls asleep and
## stops drawing sooner; medium and high keep the full detail.

var rg: Region
var _q: Variant


func before_each() -> void:
	_q = Settings.get_value("graphics/quality")
	Campaign.new_campaign()
	Reactions.reset()


func after_each() -> void:
	if is_instance_valid(rg):
		rg.queue_free()
	rg = null
	Region.region_override = ""
	Settings.set_value("graphics/quality", _q, false)
	Reactions.reset()
	Weather.set_snow(0.0)
	Campaign.new_campaign()
	await frames(2)


func test_grass_benders_by_quality() -> void:
	Settings.set_value("graphics/quality", "low", false)
	assert_eq(Reactions.body_slots(), 1, "low: one body bends grass")
	assert_false(RegionBuilder.snow_detail(), "low: no snow overlay")
	for q in ["medium", "high"]:
		Settings.set_value("graphics/quality", q, false)
		assert_eq(Reactions.body_slots(), Reactions.BODY_SLOTS, "%s: all bodies bend grass" % q)
		assert_true(RegionBuilder.snow_detail(), "%s: snow overlay" % q)


func _overlays(root: Node) -> int:
	var n := 0
	for mi in root.find_children("*", "MeshInstance3D", true, false):
		var m := mi as MeshInstance3D
		var mats: Array = [m.material_override]
		if m.mesh:
			for s in m.mesh.get_surface_count():
				mats.append(m.get_active_material(s))
		for mat in mats:
			if mat is Material and (mat as Material).next_pass is ShaderMaterial:
				var sh := ((mat as Material).next_pass as ShaderMaterial).shader
				if sh and sh.resource_path.ends_with("snow_cover.gdshader"):
					n += 1
	return n


func _load_frost() -> void:
	Region.region_override = "frost"
	rg = (load(Region.SCENE_PATH) as PackedScene).instantiate()
	add_child(rg)
	await frames(3)


func test_frost_snow_overlay_only_above_low() -> void:
	Settings.set_value("graphics/quality", "low", false)
	await _load_frost()
	assert_eq(_overlays(rg), 0, "low quality builds no snow overlay passes")
	assert_eq(Weather.snow, 1.0, "the ground still lies under snow on low")
	rg.queue_free()
	await frames(2)
	Settings.set_value("graphics/quality", "medium", false)
	await _load_frost()
	assert_true(_overlays(rg) > 5, "medium quality lays snow on roofs and props")


func test_wildlife_sleeps_sooner_on_low() -> void:
	var cam := Camera3D.new()
	add_child(cam)
	cam.make_current()
	var c := Creature.make("wolf")
	add_child(c)
	await frames(2)
	# between 0.7 and 1.0 of the sleep distance: awake on medium, asleep on low
	c.global_position = cam.global_position + Vector3(0, 0, -Creature.SLEEP_DIST * 0.85)
	Settings.set_value("graphics/quality", "medium", false)
	c._check_far()
	assert_false(c.asleep, "medium: awake at 0.85 of the sleep distance")
	Settings.set_value("graphics/quality", "low", false)
	c._check_far()
	assert_true(c.asleep, "low: asleep at 0.85 of the sleep distance")
	c.queue_free()
	cam.queue_free()
	await frames(1)

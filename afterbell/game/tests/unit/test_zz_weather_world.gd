extends TestCase
## Transformation milestone F: rain soaks and dries the world, the sea
## knows its depth (shallows, foam, an opaque deep over the terrain edge),
## height fog follows dawn and rain, and distant mountains ring the island.

var rg: Region


func after_each() -> void:
	if is_instance_valid(rg):
		rg.queue_free()
	Region.region_override = ""
	Weather.set_wetness(0.0)
	Campaign.new_campaign()
	await frames(2)


func test_rain_soaks_in_and_dries_out() -> void:
	Weather.set_wetness(0.0)
	Weather.step(true, Weather.WET_IN * 0.5)
	assert_near(Weather.wetness, 0.5, 0.01, "half soaked after half the soak time")
	Weather.step(true, Weather.WET_IN)
	assert_near(Weather.wetness, 1.0, 0.001, "soaked")
	Weather.step(false, Weather.DRY_OUT * 0.5)
	assert_near(Weather.wetness, 0.5, 0.01, "drying is slower than soaking")
	Weather.step(false, Weather.DRY_OUT)
	assert_near(Weather.wetness, 0.0, 0.001, "dry")
	Weather.set_wetness(0.7)
	assert_near(Weather.wetness, 0.7, 0.001, "set at once")
	# The headless dummy renderer keeps no global shader values (get returns
	# null), so the published value is only checked under a real renderer.
	var g: Variant = RenderingServer.global_shader_parameter_get(&"wetness")
	if g != null:
		assert_near(float(g), 0.7, 0.001, "published to shaders")
	assert_true(&"wetness" in RenderingServer.global_shader_parameter_get_list() or g == null, "global declared")


func test_height_fog_gathers_at_dawn_and_in_rain() -> void:
	assert_true(Weather.height_fog(6.5, "clear") > Weather.height_fog(13.0, "clear") * 3.0, "dawn mist")
	assert_true(Weather.height_fog(13.0, "rain") > Weather.height_fog(13.0, "clear"), "rain mist")
	assert_true(Weather.height_fog(13.0, "rain") < 0.1, "never a wall of fog")


func test_built_materials_darken_and_recover() -> void:
	var b := RegionBuilder.new(RegionData.region("greece"))
	b._make_materials()
	var plaster := b.mats[&"plaster"] as StandardMaterial3D
	var dry_col := plaster.albedo_color
	var dry_rough := plaster.roughness
	b.set_wetness(1.0)
	assert_true(plaster.albedo_color.get_luminance() < dry_col.get_luminance() * 0.8, "wet plaster is darker")
	assert_true(plaster.roughness < dry_rough, "and glossier")
	b.set_wetness(0.0)
	assert_true(plaster.albedo_color.is_equal_approx(dry_col), "dry again exactly")
	assert_near(plaster.roughness, dry_rough, 0.0001, "roughness restored")
	var gate := b.mats[&"gate"] as StandardMaterial3D
	var gate_col := gate.albedo_color
	b.set_wetness(1.0)
	assert_true(gate.albedo_color.is_equal_approx(gate_col), "glowing materials are left alone")


func test_sea_depth_map_and_horizon() -> void:
	var b := RegionBuilder.new(RegionData.region("greece"))
	var tex := b.height_texture()
	var img := tex.get_image()
	var w := img.get_width()
	assert_eq(w, int(RegionData.region("greece").size) + 1, "one texel per metre")
	assert_eq(img.get_format(), Image.FORMAT_RH, "half float: filterable on every phone GPU")
	var mid := img.get_pixel(w / 2, w / 2).r
	var corner := img.get_pixel(0, 0).r
	assert_near(mid, b.height_at(0.0, 0.0), 0.01, "texel matches the height function")
	assert_true(mid > 0.5, "island centre above the sea")
	assert_true(corner < -6.0, "map edge is deep water, so the sea is opaque there")


func test_region_sea_rain_and_mountains() -> void:
	Campaign.new_campaign()
	Region.region_override = "greece"
	rg = (load(Region.SCENE_PATH) as PackedScene).instantiate()
	add_child(rg)
	await physics_frames(4)
	rg.clock_running = false
	var sea := rg.builder.root.get_node("Sea") as MeshInstance3D
	assert_true((sea.material_override as ShaderMaterial).shader.resource_path.ends_with("sea.gdshader"), "depth-aware sea")
	assert_true(sea.material_override.get_shader_parameter("height_map") != null, "sea has the depth map")
	var peaks := 0
	for c in rg.builder.root.get_children():
		if String(c.name).begins_with("HorizonIsland"):
			peaks += 1
			assert_true(Vector2(c.position.x, c.position.z).length() > 250.0, "%s far beyond the island" % c.name)
	assert_true(peaks >= 6, "mountains ring the horizon (%d)" % peaks)
	rg.weather_override = "rain"
	rg._apply_time(true)
	assert_near(Weather.wetness, 1.0, 0.001, "arriving in rain finds it wet")
	assert_true(rg._rain.emitting, "rain falls")
	assert_true(rg._sun.shadow_opacity < 0.5, "overcast light")
	var plaster := rg.builder.mats[&"plaster"] as StandardMaterial3D
	var wet_l := plaster.albedo_color.get_luminance()
	rg.weather_override = "clear"
	rg._apply_time(true)
	assert_false(rg._rain.emitting, "rain stops")
	assert_true(plaster.albedo_color.get_luminance() > wet_l, "walls dry")
	assert_eq(rg._sun.shadow_opacity, 1.0, "clear light")

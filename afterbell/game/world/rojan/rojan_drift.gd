class_name RojanDrift
extends Node3D
## What the wind carries near the eye: leaves falling where trees stand, most
## in autumn, and powder snow running low over open snow. Two small pools
## that follow the camera; nothing on the low setting. Cosmetic: never synced.

const LOOK_EVERY := 1.0
const TREES_WITHIN := 16.0

var rojan: Rojan
var leaves: GPUParticles3D
var powder: GPUParticles3D
var _look := 0.0


func setup(p_rojan: Rojan) -> RojanDrift:
	rojan = p_rojan
	name = "Drift"
	leaves = _make("Leaves", int(Settings.quality_value(0, 14, 30)), 6.0, Vector3(13, 2.5, 13))
	var pm := leaves.process_material as ParticleProcessMaterial
	pm.gravity = Vector3(Weather.WIND_DIR.x * 0.5, -0.7, Weather.WIND_DIR.y * 0.5)
	pm.angle_min = -180.0
	pm.angle_max = 180.0
	pm.angular_velocity_min = -140.0
	pm.angular_velocity_max = 140.0
	pm.damping_min = 0.4
	pm.damping_max = 0.8
	pm.turbulence_enabled = true
	pm.turbulence_noise_strength = 1.2
	pm.turbulence_noise_scale = 2.0
	leaves.draw_pass_1 = _leaf()
	powder = _make("Powder", int(Settings.quality_value(0, 26, 60)), 2.4, Vector3(15, 0.15, 15))
	pm = powder.process_material as ParticleProcessMaterial
	pm.direction = Vector3(Weather.WIND_DIR.x, 0.05, Weather.WIND_DIR.y)
	pm.spread = 8.0
	pm.initial_velocity_min = 3.5
	pm.initial_velocity_max = 7.0
	pm.gravity = Vector3.ZERO
	pm.scale_min = 0.5
	pm.scale_max = 1.5
	var q := QuadMesh.new()
	q.size = Vector2(1.5, 0.45)
	var m := StandardMaterial3D.new()
	m.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	m.albedo_color = Color(0.93, 0.95, 1.0, 0.16)
	m.albedo_texture = VFX.soft_dot()
	m.billboard_mode = BaseMaterial3D.BILLBOARD_ENABLED
	m.billboard_keep_scale = true
	m.distance_fade_mode = BaseMaterial3D.DISTANCE_FADE_PIXEL_ALPHA
	m.distance_fade_min_distance = 1.5
	m.distance_fade_max_distance = 4.0
	q.material = m
	powder.draw_pass_1 = q
	return self


func _make(id: String, amount: int, life: float, box: Vector3) -> GPUParticles3D:
	var p := GPUParticles3D.new()
	p.name = id
	p.amount = maxi(1, amount)
	p.lifetime = life
	p.visibility_aabb = AABB(Vector3(-24, -12, -24), Vector3(48, 20, 48))
	p.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	p.emitting = false
	p.set_meta("none", amount == 0)
	var pm := ParticleProcessMaterial.new()
	pm.emission_shape = ParticleProcessMaterial.EMISSION_SHAPE_BOX
	pm.emission_box_extents = box
	p.process_material = pm
	add_child(p)
	return p


## One small folded leaf, lit like the trees it fell from.
static func _leaf() -> Mesh:
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	var tip := Vector3(0, 0.0, 0.035)
	var stem := Vector3(0, 0.0, -0.03)
	for side: float in [-1.0, 1.0]:
		for v: Vector3 in [stem, Vector3(0.018 * side, 0.008, 0.0), tip]:
			st.set_normal(Vector3(-0.35 * side, 1.0, 0.0).normalized())
			st.add_vertex(v)
	var m := StandardMaterial3D.new()
	m.albedo_color = Color(0.36, 0.23, 0.09)
	m.roughness = 0.8
	m.cull_mode = BaseMaterial3D.CULL_DISABLED
	m.billboard_mode = BaseMaterial3D.BILLBOARD_PARTICLES
	st.set_material(m)
	return st.commit()


func _process(delta: float) -> void:
	var cam := get_viewport().get_camera_3d()
	if cam == null or rojan.building:
		return
	var at := cam.global_position
	var ahead := -cam.global_basis.z * Vector3(1, 0, 1) * 6.0
	leaves.global_position = at + ahead + Vector3.UP * 3.0
	var ground := rojan.terrain.ground(Vector2(at.x + ahead.x, at.z + ahead.z))
	powder.global_position = ground + Vector3.UP * 0.25
	_look -= delta
	if _look > 0.0:
		return
	_look = LOOK_EVERY
	var season := Season.name_of(int(Campaign.world.day))
	var near := rojan.trees.trees_near(Vector2(at.x, at.z), TREES_WITHIN).size() if at.y - ground.y < 20.0 else 0
	var share := leaf_share(season, near)
	leaves.amount_ratio = maxf(0.05, share)
	_turn(leaves, share > 0.0)
	var blow := powder_share(maxf(WildAir.snow, smoothstep(0.0, 60.0, ground.y - float(rojan.land_now.get("snow_line", 820.0)))), at.y - ground.y, near)
	powder.amount_ratio = maxf(0.05, blow)
	_turn(powder, blow > 0.0)


func _turn(p: GPUParticles3D, on: bool) -> void:
	on = on and not p.get_meta("none")
	if p.emitting != on:
		p.emitting = on


## How many leaves fall: none without trees or in winter, all in autumn.
static func leaf_share(season: String, near: int) -> float:
	return float({"autumn": 1.0, "summer": 0.2, "spring": 0.1}.get(season, 0.0)) * clampf(near / 5.0, 0.0, 1.0)


## How much powder runs: lying snow, near the ground, in the open.
static func powder_share(lying: float, above: float, near: int) -> float:
	return smoothstep(0.35, 0.9, lying) * (1.0 - smoothstep(8.0, 20.0, above)) * (1.0 - 0.6 * clampf(near / 5.0, 0.0, 1.0))

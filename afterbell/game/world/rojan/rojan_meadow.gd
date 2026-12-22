class_name RojanMeadow
extends RojanGrass
## Rojan's meadows (RojanForest.meadows, planned beside some stands): tall grass, knee to
## thigh high, out past where the short grass ends, and in spring many of
## its tips flower purple, yellow and white (lupine-like spikes are only
## coloured tips here, not modelled flowers). It is the short grass's
## builder with bigger cells, a longer reach by preset, taller clumps and
## its own place: only inside a meadow, thinning towards its edge.
## RojanGrass owns it and keeps its focus and season in step.

const MEADOW_CELL := 24.0
const MEADOW_CLUMPS := 260


## Like RojanGrass.setup, for the meadow layer (it owns no meadow itself).
func setup_meadow(t: RojanTerrain) -> RojanMeadow:
	terrain = t
	name = "Meadow"
	_cell = MEADOW_CELL
	_clumps = MEADOW_CLUMPS
	_radius = Settings.phone_value(55.0, Settings.quality_value(45.0, 80.0, 110.0, 140.0))
	_density = Settings.phone_value(0.6, Settings.quality_value(0.5, 0.7, 1.0, 1.2))
	_mesh = clump_mesh(int(Settings.phone_value(9, Settings.quality_value(9, 10, 15, 18))), 11, 0.45, 1.05, Settings.phone_value(1.1, Settings.quality_value(1.3, 1.1, 0.8, 0.75)))
	_mat = ShaderMaterial.new()
	var sh := Shader.new()
	sh.code = SHADER
	_mat.shader = sh
	_mat.set_shader_parameter("radius", _radius)
	_mat.set_shader_parameter("base_color", Color(0.22, 0.27, 0.09))
	_mat.set_shader_parameter("tip_color", Color(0.37, 0.41, 0.19))
	_mat.set_shader_parameter("flower_rate", 0.45)
	_mat.set_shader_parameter("flower_c", Color(0.45, 0.33, 0.78))
	return self


func _cell_wanted(origin: Vector2) -> bool:
	return RojanForest.touches_meadow(origin, _cell)


func _spot_ok(p: Vector2, roll: float) -> bool:
	return roll < RojanForest.meadow(p)

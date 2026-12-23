class_name RojanMeadow
extends RojanGrass
## Rojan's meadows (RojanForest.meadows, planned beside some stands): tall grass, knee to
## thigh high, out past where the short grass ends, and in spring drifts of
## yellow, white and red flowers. It is the short grass's
## builder with bigger cells, a longer reach by preset, taller clumps and
## its own place: only inside a meadow, thinning towards its edge.
## RojanGrass owns it and keeps its focus and season in step.

const MEADOW_CELL := 24.0
const MEADOW_CLUMPS := 620


## Like RojanGrass.setup, for the meadow layer (it owns no meadow itself).
func setup_meadow(t: RojanTerrain) -> RojanMeadow:
	terrain = t
	name = "Meadow"
	_cell = MEADOW_CELL
	_clumps = MEADOW_CLUMPS
	_radius = Settings.phone_value(55.0, Settings.quality_value(45.0, 80.0, 110.0, 140.0))
	_density = Settings.phone_value(0.6, Settings.quality_value(0.5, 0.7, 1.0, 1.2))
	_mesh = tuft_mesh(3, int(Settings.phone_value(1, 2)), Vector2(0.95, 0.52))
	_mat = tuft_material(_radius)
	_mat.set_shader_parameter("tall_share", 0.42)
	_mat.set_shader_parameter("flower_rate", 0.75)
	return self


func _cell_wanted(origin: Vector2) -> bool:
	return RojanForest.touches_meadow(origin, _cell)


func _floor_at(_p: Vector2, _roll: float) -> float:
	return 0.0


func _spot_ok(p: Vector2, roll: float) -> bool:
	return roll < RojanForest.meadow(p)

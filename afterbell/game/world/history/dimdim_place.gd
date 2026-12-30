class_name DimdimPlace
extends EraPlace
## Dimdim: the hill, its castle, the village under it and the army that came
## (DimdimLand, DimdimFort, DimdimCountry), as one place to EraScene.

var fort: DimdimFort
var country: DimdimCountry
var hill: DimdimLand
var life: DimdimLife


func build() -> void:
	name = "Place"
	hill = DimdimLand.new()
	land = hill
	add_child(hill)
	hill.survey()
	progressed.emit(0.15)
	await hill.build()
	hill.water()
	progressed.emit(0.4)
	fort = DimdimFort.new(hill)
	add_child(fort)
	await fort.build()
	progressed.emit(0.7)
	country = DimdimCountry.new(hill)
	add_child(country)
	await country.build()
	spots = fort.spots.merged(country.spots)
	guns = country.guns.map(func(g: Node3D) -> Vector3: return g.global_position + Vector3(-2.4, 1.0, 0.0))
	life = DimdimLife.new(self)
	add_child(life)
	await life.build()
	await country.grow(life.wear)
	progressed.emit(0.95)


func put(state: Dictionary) -> void:
	country.army(state.get("army", false))
	country.ruined(state.get("ruined", false))
	life.put(state)
	fort.fallen(state.get("fallen", false))
	country.set_season(state.get("season", {}))
	EraMason.set_snow(float(state.get("snow", 0.0)) > 0.6)
	fort.suluk_water.visible = not state.get("lost", false)
	fort.melt_water.visible = float(state.get("snow", 0.0)) < 0.5


func floor_at(x: float, z: float) -> float:
	if DimdimLand.on_top(x, z):
		var a := Rect2(0, -36, 154, 72)
		if a.has_point(Vector2(x, z)):
			return DimdimLand.TOP
		if x > -126.0 and x < -64.0:
			return DimdimLand.LOW
	return hill.height(x, z)


func smoke_room(which: String) -> Array:
	return [spots[which] - Vector3(3.0, 0, 0), 6.2, 6.0]


func start() -> Vector3:
	return spot(["oven", 5.0, 9.0])


func surface(p: Vector3) -> StringName:
	return &"" if DimdimLand.on_top(p.x, p.z) else &"dust"

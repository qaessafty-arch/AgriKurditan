class_name ZinarPlace
extends EraPlace
## Zinar in the hills and Diyarbekir on its plain over the Tigris: village,
## school, mosque, road, gardens, walls, street and bridge, as one place to
## EraScene.

var ground: ZinarLand
var homes: ZinarHomes
var city: ZinarCity
var war: ZinarWar
var country: ZinarCountry
var life: ZinarLife
var kept: Array[Vector3] = []          ## where the story stands: nothing else may


func build() -> void:
	name = "Place"
	ground = ZinarLand.new()
	land = ground
	add_child(ground)
	ground.survey()
	progressed.emit(0.12)
	await ground.build()
	ground.water([0, 1])
	add_child(await EraLedges.over(ground, Rect2(-470, -490, 940, 960), ground.ledge_room))
	progressed.emit(0.35)
	homes = ZinarHomes.new(ground)
	add_child(homes)
	await homes.build()
	progressed.emit(0.5)
	city = ZinarCity.new(ground)
	add_child(city)
	await city.build()
	progressed.emit(0.65)
	war = ZinarWar.new(ground)
	add_child(war)
	await war.build()
	progressed.emit(0.7)
	spots = homes.spots.merged(city.spots).merged(war.spots)
	kept = HistoryBook.chapter("sheikh_said").standing_places(self)
	country = ZinarCountry.new(ground)
	add_child(country)
	country.build(kept)
	await LoadPacer.breathe()
	life = ZinarLife.new(self)
	add_child(life)
	await life.build()
	await country.grow(life.wear)
	progressed.emit(0.95)


func put(state: Dictionary) -> void:
	homes.put(state)
	city.put(state)
	war.put(state)
	life.put(state)
	country.set_season(state.get("season", {}))


func floor_at(x: float, z: float) -> float:
	var y := ground.height(x, z)
	if homes:
		y = maxf(y, homes.floor_here(x, z))
	if city:
		y = maxf(y, maxf(city.floor_here(x, z), city.bridge_floor(x, z)))
	return y


## Carried off by the river.
func lost_in(at: Vector3) -> bool:
	var a := EraLand.along(ground.valley, at.x, at.z)
	return a.x < ground.river.x - 7.0 and at.y < a.y - 0.9


func start() -> Vector3:
	return spot("school_door")


func surface(p: Vector3) -> StringName:
	return &"dust" if ground.near_way(Vector2(p.x, p.z), 0.5) else &""

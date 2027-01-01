class_name BarzanPlace
extends EraPlace
## Barzan above the Great Zab: river, village, lodge, mill, orchard, high
## pasture, cave, the narrow place on the road and the pass, as one place to
## EraScene.

var ground: BarzanLand
var homes: BarzanHomes
var war: BarzanWar
var country: BarzanCountry
var life: BarzanLife
var kept: Array[Vector3] = []          ## where the story stands: nothing else may


func build() -> void:
	name = "Place"
	ground = BarzanLand.new()
	land = ground
	add_child(ground)
	ground.survey()
	progressed.emit(0.15)
	await ground.build()
	ground.water([0, 1])
	add_child(await EraLedges.over(ground, Rect2(-470, -490, 940, 960), ground.ledge_room))
	progressed.emit(0.4)
	homes = BarzanHomes.new(ground)
	add_child(homes)
	await homes.build()
	progressed.emit(0.6)
	war = BarzanWar.new(ground)
	add_child(war)
	await war.build()
	progressed.emit(0.7)
	spots = homes.spots.merged(war.spots)
	kept = HistoryBook.chapter("barzan").standing_places(self)
	country = BarzanCountry.new(ground)
	add_child(country)
	country.build(kept)
	await LoadPacer.breathe()
	life = BarzanLife.new(self)
	add_child(life)
	await life.build()
	await country.grow(life.wear)
	progressed.emit(0.95)


func put(state: Dictionary) -> void:
	homes.put(state)
	war.put(state)
	life.put(state)
	country.set_season(state.get("season", {}))


func floor_at(x: float, z: float) -> float:
	if homes and homes.floor_here(x, z):
		return homes.floor_height()
	return ground.height(x, z)


## Carried off by the river.
func lost_in(at: Vector3) -> bool:
	var a := EraLand.along(ground.valley, at.x, at.z)
	return a.x < ground.river.x - 7.0 and at.y < a.y - 0.9


func start() -> Vector3:
	return spot("ferry")


func surface(p: Vector3) -> StringName:
	return &"dust" if ground.near_way(Vector2(p.x, p.z), 0.5) else &""

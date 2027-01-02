class_name KobanePlace
extends EraPlace
## Kobanê, its border and its hill, as one place to EraScene.

var ground: KobaneLand
var town: KobaneTown
var war: KobaneWar
var country: KobaneCountry
var life: KobaneLife
var kept: Array[Vector3] = []          ## where the story stands: nothing else may


func build() -> void:
	name = "Place"
	ground = KobaneLand.new()
	land = ground
	add_child(ground)
	ground.survey()
	progressed.emit(0.12)
	await ground.build()
	progressed.emit(0.3)
	town = KobaneTown.new(ground)
	add_child(town)
	await town.build()
	progressed.emit(0.6)
	war = KobaneWar.new(ground)
	add_child(war)
	await war.build()
	progressed.emit(0.7)
	spots = town.spots.merged(war.spots)
	kept = HistoryBook.chapter("kobane").standing_places(self)
	country = KobaneCountry.new(ground)
	add_child(country)
	country.build(kept)
	await LoadPacer.breathe()
	life = KobaneLife.new(self)
	add_child(life)
	await life.build()
	await country.grow(life.wear)
	progressed.emit(0.95)


func put(state: Dictionary) -> void:
	town.put(state)
	war.put(state)
	country.set_season(state.get("season", {}))


func floor_at(x: float, z: float) -> float:
	return maxf(ground.height(x, z), town.floor_here(x, z))


func start() -> Vector3:
	return spot("home")


func surface(p: Vector3) -> StringName:
	return &"dust" if ground.near_way(Vector2(p.x, p.z), 0.5) or ground.in_town(Vector2(p.x, p.z)) else &""

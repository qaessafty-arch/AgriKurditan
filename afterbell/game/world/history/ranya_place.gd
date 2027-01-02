class_name RanyaPlace
extends EraPlace
## Ranya, a street of Sulaymaniyah and the way over the mountains, as one
## place to EraScene.

var ground: RanyaLand
var town: RanyaTown
var red: RedHouse
var war: RanyaWar
var country: RanyaCountry
var life: RanyaLife
var kept: Array[Vector3] = []          ## where the story stands: nothing else may


func build() -> void:
	name = "Place"
	ground = RanyaLand.new()
	land = ground
	add_child(ground)
	ground.survey()
	progressed.emit(0.12)
	await ground.build()
	ground.water([0, 1])
	add_child(await EraLedges.over(ground, Rect2(-470, -490, 940, 960), ground.ledge_room))
	progressed.emit(0.35)
	town = RanyaTown.new(ground)
	add_child(town)
	await town.build()
	progressed.emit(0.5)
	red = RedHouse.new(ground)
	add_child(red)
	await red.build()
	progressed.emit(0.65)
	war = RanyaWar.new(ground)
	add_child(war)
	await war.build()
	progressed.emit(0.7)
	spots = town.spots.merged(red.spots).merged(war.spots)
	kept = HistoryBook.chapter("march").standing_places(self)
	country = RanyaCountry.new(ground)
	add_child(country)
	country.build(kept)
	await LoadPacer.breathe()
	life = RanyaLife.new(self)
	add_child(life)
	await life.build()
	await country.grow(life.wear)
	progressed.emit(0.95)


func put(state: Dictionary) -> void:
	town.put(state)
	red.put(state)
	war.put(state)
	life.put(state)
	country.set_season(state.get("season", {}))


func floor_at(x: float, z: float) -> float:
	var y := ground.height(x, z)
	if town:
		y = maxf(y, town.floor_here(x, z))
	if red:
		y = maxf(y, red.floor_here(x, z))
	return y


func start() -> Vector3:
	return spot("home")


func surface(p: Vector3) -> StringName:
	return &"dust" if ground.near_way(Vector2(p.x, p.z), 0.5) else &""

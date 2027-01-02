class_name AraratPlace
extends EraPlace
## The saddle between Great and Little Ararat with the pasture below it, the
## lava, the fighters' camp, the spring and the border, as one place to EraScene.

var ground: AraratLand
var tents: AraratTents
var war: AraratWar
var country: AraratCountry
var life: AraratLife
var kept: Array[Vector3] = []          ## where the story stands: nothing else may


func build() -> void:
	name = "Place"
	ground = AraratLand.new()
	land = ground
	add_child(ground)
	ground.survey()
	progressed.emit(0.15)
	await ground.build()
	ground.water()
	add_child(await EraLedges.over(ground, Rect2(-470, -490, 940, 960), ground.ledge_room, 1.0))
	progressed.emit(0.4)
	tents = AraratTents.new(ground)
	add_child(tents)
	await tents.build()
	progressed.emit(0.55)
	war = AraratWar.new(ground)
	add_child(war)
	await war.build()
	progressed.emit(0.7)
	spots = tents.spots.merged(war.spots)
	kept = HistoryBook.chapter("ararat").standing_places(self)
	country = AraratCountry.new(ground)
	add_child(country)
	country.build(kept)
	await LoadPacer.breathe()
	life = AraratLife.new(self)
	add_child(life)
	await life.build()
	await country.grow(life.wear)
	progressed.emit(0.95)


func put(state: Dictionary) -> void:
	tents.put(state)
	war.put(state)
	life.put(state)
	country.set_season(state.get("season", {}))


func start() -> Vector3:
	return spot("low")


func surface(p: Vector3) -> StringName:
	return &"dust" if ground.near_way(Vector2(p.x, p.z), 0.5) else &""

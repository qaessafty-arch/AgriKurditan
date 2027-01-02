class_name HandrenPlace
extends EraPlace
## Mount Handren over the plain of Diana: a village on its lower step, the
## walls and the cave on the mountain, the army in the valley, and a street of
## Rawanduz, as one place to EraScene.

var ground: HandrenLand
var homes: HandrenHomes
var war: HandrenWar
var country: HandrenCountry
var life: HandrenLife
var kept: Array[Vector3] = []          ## where the story stands: nothing else may


func build() -> void:
	name = "Place"
	ground = HandrenLand.new()
	land = ground
	add_child(ground)
	ground.survey()
	progressed.emit(0.15)
	await ground.build()
	ground.water()
	add_child(await EraLedges.over(ground, Rect2(-440, -480, 880, 960), ground.ledge_room))
	progressed.emit(0.4)
	homes = HandrenHomes.new(ground)
	add_child(homes)
	await homes.build()
	progressed.emit(0.6)
	war = HandrenWar.new(ground)
	add_child(war)
	await war.build()
	progressed.emit(0.7)
	spots = homes.spots.merged(war.spots)
	kept = HistoryBook.chapter("handren").standing_places(self)
	country = HandrenCountry.new(ground)
	add_child(country)
	country.build(kept)
	await LoadPacer.breathe()
	life = HandrenLife.new(self)
	add_child(life)
	await life.build()
	await country.grow(life.wear)
	progressed.emit(0.95)


func put(state: Dictionary) -> void:
	war.put(state)
	life.put(state)
	country.set_season(state.get("season", {}))


func floor_at(x: float, z: float) -> float:
	if absf(x - (HandrenLand.TOWN.x + HandrenHomes.TEA.x - 0.3)) < 3.2 and absf(z - (HandrenLand.TOWN.y + HandrenHomes.TEA.y)) < 5.2 and homes:
		return homes.spots.tea.y
	return ground.height(x, z)


func start() -> Vector3:
	return spot("home")


func surface(p: Vector3) -> StringName:
	return &"dust" if Vector2(p.x, p.z).distance_to(HandrenLand.TOWN) < 48.0 or EraLand.along(ground.ways.army, p.x, p.z).x < 4.0 else &""

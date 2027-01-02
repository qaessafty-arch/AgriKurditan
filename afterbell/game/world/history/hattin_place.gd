class_name HattinPlace
extends EraPlace
## The plateau of Hattin: the camps, the springs, the burning hill and the
## horns, as one place to EraScene.

var ground: HattinLand
var camps: HattinCamps
var country: HattinCountry
var life: HattinLife
var wear := EraWear.new(Rect2(-480, -460, 760, 900))
var kept: Array[Vector3] = []


func build() -> void:
	name = "Place"
	ground = HattinLand.new()
	land = ground
	add_child(ground)
	ground.survey()
	progressed.emit(0.15)
	await ground.build()
	ground.water()
	add_child(await EraLedges.over(ground, Rect2(-470, -490, 940, 960), ground.ledge_room))
	progressed.emit(0.4)
	camps = HattinCamps.new(ground)
	add_child(camps)
	await camps.build()
	progressed.emit(0.6)
	spots = camps.spots
	kept = HistoryBook.chapter("hattin").standing_places(self)
	country = HattinCountry.new(ground)
	add_child(country)
	country.build(kept)
	await LoadPacer.breathe()
	life = HattinLife.new(ground, wear)
	add_child(life)
	await life.build(spots, kept)
	await country.grow(wear)
	progressed.emit(0.95)


func put(state: Dictionary) -> void:
	camps.put(state)
	life.put(state)
	country.put(state)


func start() -> Vector3:
	return spot("camp_edge")


func surface(p: Vector3) -> StringName:
	return &"dust" if ground.near_way(Vector2(p.x, p.z), 0.5) else &""

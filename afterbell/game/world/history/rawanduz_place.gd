class_name RawanduzPlace
extends EraPlace
## Rawanduz: the spur between its gorges, the town on it, the fort, the camp
## across the gorge and a burnt village, as one place to EraScene.

var town: RawanduzTown
var country: RawanduzCountry
var gorge: RawanduzLand
var life: RawanduzLife


func build() -> void:
	name = "Place"
	gorge = RawanduzLand.new()
	land = gorge
	add_child(gorge)
	gorge.survey()
	progressed.emit(0.15)
	await gorge.build()
	gorge.water()
	add_child(await EraLedges.over(gorge, Rect2(-320, -300, 840, 640), gorge.ledge_room))
	progressed.emit(0.4)
	town = RawanduzTown.new(gorge)
	add_child(town)
	await town.build()
	progressed.emit(0.7)
	country = RawanduzCountry.new(gorge)
	add_child(country)
	await country.build()
	guns = country.guns.map(func(g: Node3D) -> Vector3: return g.global_position + Vector3(1.4, 1.1, 0.0))
	life = RawanduzLife.new(self)
	add_child(life)
	await life.build()
	await country.grow(life.wear)
	progressed.emit(0.95)


func put(state: Dictionary) -> void:
	country.army(state.get("army", false))
	life.put(state)
	country.set_season(state.get("season", {}))
	EraMason.set_snow(float(state.get("snow", 0.0)) > 0.6)
	town.after(state.get("taken", false))
	town.west_deck.visible = not state.get("bridge_down", false)
	for b: Node in town.west_deck.find_children("*", "StaticBody3D", true, false):
		(b as StaticBody3D).collision_layer = 1 if town.west_deck.visible else 0


func floor_at(x: float, z: float) -> float:
	for b: Array in [[Rect2(-111, 4.6, 22, 2.8), RawanduzLand.BRIDGE_Y], [Rect2(101, -25.4, 23, 2.8), 46.0]]:
		if (b[0] as Rect2).has_point(Vector2(x, z)):
			return b[1]
	return gorge.height(x, z)


func lost_in(at: Vector3) -> bool:
	return at.y < 27.0 and at.x > -200.0


func start() -> Vector3:
	return spot("home")


func surface(p: Vector3) -> StringName:
	return &"" if gorge.on_spur(p.x, p.z) else &"dust"

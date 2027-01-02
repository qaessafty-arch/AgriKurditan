extends HistoryWalkCase


func before_each() -> void:
	chapter_id = "rawanduz"


func test_every_way_can_be_walked() -> void:
	await walk_through()


## The roads themselves, goals or not: in the last state one may go anywhere.
func test_every_road_can_be_walked() -> void:
	await walk_roads("later", {
		"from the town over the west bridge to the gorge": [["west_gate", 0, 0], "west_bridge", "bridge_far", "bend"],
		"up to the fort and back to the bridge": ["bend", "fort_gate", "bridge_far"],
		"through the town to the east bridge and over it": ["bazaar", "east_gate", "east_bridge", Vector2(132, -27)],
	})


func test_folk_walk_on_ground() -> void:
	await folk_walk_on_ground()

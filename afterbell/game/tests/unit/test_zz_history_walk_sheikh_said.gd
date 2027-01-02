extends HistoryWalkCase


func before_each() -> void:
	chapter_id = "sheikh_said"


func test_every_way_can_be_walked() -> void:
	await walk_through()


func test_folk_walk_on_ground() -> void:
	await folk_walk_on_ground()

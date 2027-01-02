extends FightCase
## In every chapter: whoever comes in a fight can be walked to, or hit from
## where one can walk to. A shut gate between the two sides is a fight that
## never ends.


func _all(id: String) -> void:
	chapter_id = id
	await all_can_be_reached()


func test_reach_dimdim() -> void:
	await _all("dimdim")


func test_reach_rawanduz() -> void:
	await _all("rawanduz")


func test_reach_handren() -> void:
	await _all("handren")


func test_reach_hattin() -> void:
	await _all("hattin")


func test_reach_sheikh_said() -> void:
	await _all("sheikh_said")


func test_reach_ararat() -> void:
	await _all("ararat")


func test_reach_barzan() -> void:
	await _all("barzan")


func test_reach_march() -> void:
	await _all("march")


func test_reach_kobane() -> void:
	await _all("kobane")

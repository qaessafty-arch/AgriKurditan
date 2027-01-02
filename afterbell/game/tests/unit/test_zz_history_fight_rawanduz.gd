extends FightCase
## Rawanduz's fights: a practice bout and five real ones, against the men of
## the hills and the sultan's infantry.


func before_each() -> void:
	super()
	chapter_id = "rawanduz"


func test_whoever_looks_can_win_every_fight() -> void:
	await looking_wins(0, 5)


func test_whoever_only_hammers_loses() -> void:
	await hammering_loses(1, 5)

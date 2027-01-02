class_name Cartridges
extends RefCounted
## The rounds the player has in a chapter's fight, where there is an end of them
## (Firearm.pouch asks what the backpack answers in Rojan).

var left := 0


func _init(rounds: int) -> void:
	left = rounds


func rounds_for(_gun: String) -> int:
	return left


func draw_rounds(_gun: String, want: int) -> int:
	var got := mini(want, left)
	left -= got
	return got

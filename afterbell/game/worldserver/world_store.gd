class_name WorldStore
extends JournalStore
## What one region's server remembers of its players: where they were, and
## how many times they have crossed a border ("trip"), which is what makes an
## old crossing ticket worthless. Nothing of value to a player is kept here:
## goods and progress belong in one account service, never in each region.
##
## Rows: ["p", id, player].

var players := {}


func called() -> String:
	return "world"


func _state() -> Dictionary:
	return {"players": players}


func _tables() -> Array:
	return ["players"]


func _take(d: Dictionary) -> void:
	players = d.players


func _apply(rows: Array) -> void:
	for r: Array in rows:
		_put(players, r[1], r[2])


func _row_ok(r: Array) -> bool:
	return r[0] == "p" and r.size() == 3 and typeof(r[1]) == TYPE_STRING and (r[2] == null or typeof(r[2]) == TYPE_DICTIONARY)

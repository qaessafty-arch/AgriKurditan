extends Node
## Session state of the single-player campaign that is not owned by a scene.
##
## Stage 1 holds the wallet, the current objective and the player's
## appearance. Later stages add inventory, reputation and story flags here
## (or in dedicated systems registered from here), and the save system
## serialises it through to_dict()/from_dict().

var money: int = 25:
	set(value):
		money = maxi(0, value)
		Events.money_changed.emit(money)

var objective_key: String = "":
	set(value):
		objective_key = value
		Events.objective_changed.emit(tr(value) if value != "" else "")

var player_name: String = "Sam"
var appearance := CharacterAppearance.new()
var flags: Dictionary = {}


func new_game() -> void:
	money = 25
	player_name = "Sam"
	appearance = CharacterAppearance.new()
	flags = {}
	GameClock.reset()
	objective_key = "OBJ_READ_NOTICE"


func set_flag(flag: String, value: Variant = true) -> void:
	flags[flag] = value


func has_flag(flag: String) -> bool:
	return bool(flags.get(flag, false))


func to_dict() -> Dictionary:
	return {
		"money": money,
		"objective": objective_key,
		"player_name": player_name,
		"appearance": appearance.to_dict(),
		"flags": flags.duplicate(true),
		"clock": GameClock.total_minutes,
	}

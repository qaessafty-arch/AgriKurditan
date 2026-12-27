extends Node
## The world's clock (autoload `Campaign`): the hour and the day everything
## on the map goes by. RojanSave and SagaSave keep it for their own games;
## a co-op world has a clock of its own, kept here on the host's device.

const COOP_PATH := "user://rojan_coop_clock.json"

var coop_path := COOP_PATH
var world := default_world()


static func default_world() -> Dictionary:
	return {"hour": 9.0, "day": 1}


func new_campaign() -> void:
	world = default_world()


func enter_coop() -> void:
	var kept := SafeFile.read_json(coop_path, parse_clock, "Co-op clock")
	world = default_world() if kept.is_empty() else kept


func leave_coop() -> void:
	SafeFile.write_json(coop_path, world, "Co-op clock")
	world = default_world()


## A clock read from disk, or {} when it is none.
static func parse_clock(v: Variant) -> Dictionary:
	if typeof(v) != TYPE_DICTIONARY:
		return {}
	var h: Variant = (v as Dictionary).get("hour")
	var d: Variant = (v as Dictionary).get("day")
	if typeof(h) not in [TYPE_INT, TYPE_FLOAT] or typeof(d) not in [TYPE_INT, TYPE_FLOAT] or not is_finite(float(h)) or not is_finite(float(d)):
		return {}
	if float(h) < 0.0 or float(h) >= 24.0 or float(d) < 1.0 or float(d) > 1000000.0:
		return {}
	return {"hour": float(h), "day": int(d)}

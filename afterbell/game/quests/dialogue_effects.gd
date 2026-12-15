class_name DialogueEffects
extends RefCounted
## What a dialogue choice does. An option's "effects" Dictionary:
##   flag: String            set Campaign.world.flags[flag] = true
##   clear_flag: String      erase that flag
##   start: String           start a quest
##   decide: [quest, option] record the outcome / take a quest branch
##   fail: String            fail a quest
## Returns the quest events (as QuestLog.notify does) for the scene to show.


static func apply(option: Dictionary) -> Array:
	var fx: Dictionary = option.get("effects", {})
	var out: Array = []
	if fx.has("flag"):
		Campaign.world.flags[String(fx.flag)] = true
	if fx.has("clear_flag"):
		Campaign.world.flags.erase(String(fx.clear_flag))
	if fx.has("start") and Campaign.quests.start(String(fx.start)):
		out.append({"id": String(fx.start), "event": "started"})
	if fx.has("decide"):
		var d: Array = fx.decide
		out.append_array(Campaign.quests.choose(String(d[0]), String(d[1])))
	if fx.has("fail"):
		Campaign.quests.fail(String(fx.fail))
		out.append({"id": String(fx.fail), "event": "failed"})
	return out

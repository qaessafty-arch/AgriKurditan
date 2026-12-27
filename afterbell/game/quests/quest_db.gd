class_name QuestDB
extends RefCounted
## Quests as data. Each step: {type, target, count, text, [night], [area]}.
## A step with `area` only counts events that happen in that area. text may
## contain %d / %d for progress. The missions themselves are in QuestsRojan
## and QuestsEcho.


static func quest(id: String) -> Dictionary:
	return QuestsRojan.QUESTS.get(id, QuestsEcho.QUESTS.get(id, {}))

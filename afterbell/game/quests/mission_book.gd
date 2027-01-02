class_name MissionBook
extends RefCounted
## Every mission of the Rojan map in one place, whichever file it is written
## in: the three of QuestsRojan, and with friends the six of Operation
## Mountain Echo (QuestsEcho) after them.


## The missions there are, one after another.
static func order() -> Array[String]:
	if Demo.on():
		return [QuestsRojan.ROAD] as Array[String]
	return QuestsRojan.ORDER + QuestsEcho.ORDER if Net.active() else QuestsRojan.ORDER


static func known(id: Variant) -> bool:
	return QuestsRojan.QUESTS.has(id) or QuestsEcho.QUESTS.has(id)


static func spot(id: String) -> Dictionary:
	return RojanMission.SPOTS[id] if RojanMission.SPOTS.has(id) else QuestsEcho.SPOTS[id]


static func lines(q: String, kind: String) -> Array:
	return QuestsEcho.lines(q, kind) if QuestsEcho.QUESTS.has(q) else QuestsRojan.lines(q, kind)


## Shown when a mission is behind them.
static func title_done(q: String) -> String:
	return str(RojanMission.TITLES[q]) if RojanMission.TITLES.has(q) else "%s: done" % QuestDB.quest(q).title

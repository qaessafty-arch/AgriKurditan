class_name QuestDB
extends RefCounted
## Quests as data. Each step: {type, target, count, text, [night]}.
##   type talk:    speak to the NPC `target`
##   type kill:    defeat `count` enemies of archetype `target` in the region
##   type collect: pick up `count` items `target` (from breakables or caches)
##   type reach:   enter the area `target` (night: only at night)
## A step with `area` only counts events that happen in that area.
## text may contain %d / %d for progress.

const QUESTS := {
	"q_talos_gate": {"region": "greece", "title": "The Bronze Giant", "giver": "ione", "main": true,
		"summary": "Ione, priestess of the harbour shrine, says the bronze giant's island lies past the sea gate.",
		"steps": [
			{"type": "talk", "target": "ione", "count": 1, "text": "Speak with Ione at the shrine"},
			{"type": "reach", "target": "sea_gate", "count": 1, "text": "Find the sea gate on the eastern cliffs"},
		],
		"rewards": {"xp": 100, "essence": 5, "item": ""}},
	"q_lost_flock": {"region": "greece", "title": "The Shepherd's Flock", "giver": "kleon",
		"summary": "Hollows have settled in the olive grove and the flock will not graze.",
		"steps": [
			{"type": "kill", "target": "grunt", "count": 4, "area": "olive_grove", "text": "Drive the hollows from the olive grove (%d/%d)"},
			{"type": "talk", "target": "kleon", "count": 1, "text": "Tell Kleon the grove is clear"},
		],
		"rewards": {"xp": 120, "essence": 10, "item": "rare"}},
	"q_bronze": {"region": "greece", "title": "Bronze for the Forge", "giver": "thalia",
		"summary": "Thalia the smith needs old bronze from the urns in the hillside ruins.",
		"steps": [
			{"type": "collect", "target": "old_bronze", "count": 3, "text": "Break urns in the ruins for old bronze (%d/%d)"},
			{"type": "talk", "target": "thalia", "count": 1, "text": "Bring the bronze to Thalia's forge"},
		],
		"rewards": {"xp": 150, "essence": 15, "item": "epic"}},
	"q_night_watch": {"region": "greece", "title": "The Night Watch", "giver": "doros", "requires": "q_lost_flock",
		"summary": "Captain Doros has seen lights on the watchtower after dark.",
		"steps": [
			{"type": "reach", "target": "watchtower", "count": 1, "night": true, "text": "Go to the watchtower on the southern ridge after nightfall"},
			{"type": "kill", "target": "caster", "count": 2, "area": "watchtower", "text": "Silence the casters on the tower (%d/%d)"},
			{"type": "talk", "target": "doros", "count": 1, "text": "Report to Captain Doros"},
		],
		"rewards": {"xp": 220, "essence": 20, "item": "epic"}},
}


## What givers say. offer: when the quest starts; remind: while active;
## complete: on hand-in. Speaker "" means Wren.
const LINES := {
	"q_talos_gate": {
		"offer": [["Ione", "You came through the sea mist, so the gods still send travellers. Good. We need one."],
			["Ione", "On Crete the bronze giant Talos walks the shore three times a day. Lately he walks it all night too, and ships burn."],
			["Ione", "The old sea gate on the eastern cliffs still opens toward Crete. Find it."]],
		"remind": [["Ione", "The sea gate stands on the eastern cliffs. Follow the coast past the last house."]],
		"complete": [["Wren", "The gate is still open. I can feel the sea pulling through it."]],
	},
	"q_lost_flock": {
		"offer": [["Kleon", "Hollows in my olive grove. Grey things, wearing faces they stole. The sheep will not go near."],
			["Kleon", "Drive them out and I will tell the whole village you are no thief."]],
		"remind": [["Kleon", "The grove is west, past the last wall. Four of them, maybe more."]],
		"complete": [["Kleon", "The flock is already wandering back. Take this: my brother forged it before the war, and I have no use for it."]],
	},
	"q_bronze": {
		"offer": [["Thalia", "My forge eats bronze and the ships bring none. There are old urns in the hillside ruins, north of here."],
			["Thalia", "Our grandmothers sealed bronze in them against bad years. These are bad years. Break them and bring me three pieces."]],
		"remind": [["Thalia", "North, up the hill, among the broken columns. Three pieces of old bronze."]],
		"complete": [["Thalia", "Good metal. Old metal. Here, I worked a piece of it while you climbed. It suits you better than me."]],
	},
	"q_night_watch": {
		"offer": [["Doros", "You cleared the grove. Then you can help me with something worse."],
			["Doros", "After dark there are lights on the old watchtower, south on the ridge. My men will not go. Go after nightfall and see."]],
		"remind": [["Doros", "Only after dark. Rest at the temple steps if you need the night to come sooner."]],
		"complete": [["Doros", "Casters, on my tower. Then it is the hollows' doing, not the gods'. That I can fight. Take the captain's share."]],
	},
}


static func quest(id: String) -> Dictionary:
	return QUESTS.get(id, {})


static func lines(id: String, kind: String) -> Array:
	return LINES.get(id, {}).get(kind, [])


## The quest an NPC gives in a region (in data order), or "".
static func given_by(npc: String) -> Array[String]:
	var out: Array[String] = []
	for id: String in QUESTS:
		if QUESTS[id].giver == npc:
			out.append(id)
	return out


static func in_region(region: String) -> Array[String]:
	var out: Array[String] = []
	for id: String in QUESTS:
		if QUESTS[id].region == region:
			out.append(id)
	return out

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
		"rewards": {"xp": 120, "essence": 10, "item": "rare"},
		"outcomes": {"refuse": {"xp": 180, "essence": 25, "item": ""}}},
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
	# --- the Echo Realm -----------------------------------------------------
	"q_echo_light": {"region": "echo", "title": "Oil for the Lighthouse", "giver": "maren", "main": true,
		"summary": "Maren keeps the Lighthouse of Voices burning on shard light. The lamp is going dark.",
		"steps": [
			{"type": "talk", "target": "maren", "count": 1, "text": "Speak with Maren at the lighthouse"},
			{"type": "collect", "target": "echo_shard", "count": 4, "text": "Break singing crystals in the shard field (%d/%d)"},
			{"type": "talk", "target": "maren", "count": 1, "text": "Bring the shards to Maren"},
		],
		"rewards": {"xp": 160, "essence": 12, "item": "rare"}},
	"q_echo_hounds": {"region": "echo", "title": "Quiet in the Field", "giver": "osk",
		"summary": "Stalkers wearing borrowed voices hunt the shard field. Osk can no longer listen there.",
		"steps": [
			{"type": "kill", "target": "stalker", "count": 3, "area": "shard_field", "text": "Silence the stalkers in the shard field (%d/%d)"},
			{"type": "talk", "target": "osk", "count": 1, "text": "Tell Osk the field is quiet"},
		],
		"rewards": {"xp": 140, "essence": 10, "item": "rare"}},
	"q_drowned_choir": {"region": "echo", "title": "The Drowned Choir", "giver": "sefa", "requires": "q_echo_light",
		"summary": "Sefa has mapped the choir that sings from the sunken columns at night. Something is singing with it.",
		"steps": [
			{"type": "reach", "target": "drowned_choir", "count": 1, "night": true, "text": "Go to the drowned choir after nightfall"},
			{"type": "kill", "target": "caster", "count": 2, "area": "drowned_choir", "text": "Silence the false singers (%d/%d)"},
			{"type": "talk", "target": "sefa", "count": 1, "text": "Tell Sefa what you heard"},
		],
		"rewards": {"xp": 240, "essence": 20, "item": "epic"}},
	"q_hollow_hound": {"region": "echo", "title": "What the Tide Remembers", "giver": "maren", "requires": "q_echo_hounds",
		"summary": "Something large walks the tide steps on the eastern shore, built from every hound that was ever lost.",
		"steps": [
			{"type": "kill", "target": "hollow_hound", "count": 1, "area": "tide_steps", "text": "Face the Hollow Hound on the tide steps"},
			{"type": "choose", "target": "maren", "options": {"rest": "end", "keep": "end"}, "text": "Tell Maren what the hound became"},
		],
		"rewards": {"xp": 300, "essence": 25, "item": "epic"},
		"outcomes": {"keep": {"xp": 360, "essence": 70, "item": ""}}},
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
		"complete": [["Kleon", "The flock is already wandering back."],
			{"speaker": "Kleon", "text": "Take this: my brother forged it before the war, and I have no use for it.", "choices": [
				{"id": "take", "text": "Take the blade", "effects": {"decide": ["q_lost_flock", "take"]},
					"then": [["Kleon", "Use it well. He would have liked that."]]},
				{"id": "refuse", "text": "Keep it. It was your brother's.", "effects": {"decide": ["q_lost_flock", "refuse"], "flag": "kleon_trust"},
					"then": [["Kleon", "...Then it goes over the door, where he can see it. Coin and my thanks instead. The village will hear your name."]]}]}],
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


const LINES_ECHO := {
	"q_echo_light": {
		"offer": [["Maren", "You came through without a bell. That is rare. Most who arrive here are voices, not people."],
			["Maren", "This lamp keeps the lost voices from drifting out past hearing. It burns on shard light, and the shards are running low."],
			["Maren", "The crystals in the shard field to the west sing when they are full. Break four and bring me what is inside."]],
		"remind": [["Maren", "West, in the shard field. The crystals that sing. Four of them."]],
		"complete": [["Maren", "Listen. The lamp is louder already. Take this; it washed up years ago and it was waiting for someone."]],
	},
	"q_echo_hounds": {
		"offer": [["Osk", "There are stalkers in the field. They use voices. One of them used mine, and I answered."],
			["Osk", "I cannot listen out there any more. Three of them, I think. Please."]],
		"remind": [["Osk", "The shard field, west of the lamp. Three stalkers. Do not answer them."]],
		"complete": [["Osk", "It is quiet. Not silent, quiet. That is what it is supposed to be. Thank you."]],
	},
	"q_drowned_choir": {
		"offer": [["Sefa", "The lamp is bright again, so now I can hear it properly: the drowned choir, south-east, singing a note that is not on my map."],
			["Sefa", "Go at night, when it sings. Find out who added the note."]],
		"remind": [["Sefa", "Only at night. The sunken columns, south-east."]],
		"complete": [["Sefa", "Casters. Singing to call more of the hollows in. I will mark the note as false. Here, a cartographer's fee."]],
	},
	"q_hollow_hound": {
		"offer": [["Maren", "The field is quiet, and now the tide is loud. Something walks the steps on the eastern shore."],
			["Maren", "It is made of every hound that was ever lost and called for. It does not know it is lost. Put it to rest."]],
		"remind": [["Maren", "The tide steps, east. Be careful; it is fast."]],
		"choose": [["Maren", "You are back. What was it, in the end?"],
			{"speaker": "", "text": "When it fell, its collar bell rolled to my feet. It still rings.", "choices": [
				{"id": "rest", "text": "Let the sea take the bell", "effects": {"decide": ["q_hollow_hound", "rest"]},
					"then": [["", "I threw it past the breakers. The ringing stopped before it hit the water."]]},
				{"id": "keep", "text": "Keep the bell", "effects": {"decide": ["q_hollow_hound", "keep"], "flag": "hound_bell"},
					"then": [["Maren", "Then something lost will always know where you are. I hope that is a comfort, and not a leash."]]}]}],
		"complete": [["Maren", "It is quiet out there. I will light a second lamp for the hounds. Take this, and come back when the bells call you."]],
	},
}


static func quest(id: String) -> Dictionary:
	return QUESTS.get(id, QuestsAsh.QUESTS.get(id, QuestsRojan.QUESTS.get(id, QuestsEcho.QUESTS.get(id, {}))))


## Rewards for quest `id`, with the outcome's overrides (quest "outcomes":
## {option: {xp, essence, item}}) applied on top.
static func rewards(id: String, p_outcome := "") -> Dictionary:
	var q := quest(id)
	var r: Dictionary = (q.get("rewards", {}) as Dictionary).duplicate()
	if p_outcome != "":
		r.merge(q.get("outcomes", {}).get(p_outcome, {}), true)
	return r


## Standing a finished quest gives (Phase 4): its rewards' "standing"
## ({faction: delta}, outcome overrides applied), else a side quest gives
## its people Factions.QUEST_DEFAULT; a main quest gives none.
static func standing_reward(id: String, p_outcome := "") -> Dictionary:
	var r := rewards(id, p_outcome)
	if r.has("standing"):
		return (r.standing as Dictionary).duplicate()
	var q := quest(id)
	if q.is_empty() or q.get("main", false):
		return {}
	return {"villagers": Factions.QUEST_DEFAULT}


static func lines(id: String, kind: String) -> Array:
	return LINES.get(id, LINES_ECHO.get(id, QuestsAsh.LINES.get(id, {}))).get(kind, [])


## The quest an NPC gives in a region (in data order), or "".
static func given_by(npc: String) -> Array[String]:
	var out: Array[String] = []
	for id: String in all_ids():
		if quest(id).giver == npc:
			out.append(id)
	return out


static func in_region(region: String) -> Array[String]:
	var out: Array[String] = []
	for id: String in all_ids():
		if quest(id).region == region:
			out.append(id)
	return out


## Every story quest id: the Aegean and Echo quests, then the Kingdom of
## Ash. Rojan's missions are not the story's (QuestsRojan).
static func all_ids() -> Array[String]:
	var out: Array[String] = []
	for id: String in QUESTS:
		out.append(id)
	for id: String in QuestsAsh.QUESTS:
		out.append(id)
	return out

class_name QuestsAsh
extends RefCounted
## Quests of the Kingdom of Ash (M2). QuestDB merges these with its own.
## Two step types beyond QuestDB's:
##   examine: look at `count` clue spots that report `target` (region clues)
##   dig:     dig at the spot `target` (region digs; the spot shows only
##            while the step is active)

const QUESTS := {
	"q_ash_crown": {"region": "ash", "title": "The Ash Crown", "giver": "aldric", "main": true,
		"summary": "Aldric, the last seneschal of Ash, wants the royal seal out of the broken keep before the cinder knights melt it down.",
		"steps": [
			{"type": "talk", "target": "aldric", "count": 1, "text": "Speak with Aldric at the cold fountain"},
			{"type": "reach", "target": "broken_keep", "count": 1, "text": "Go to the broken keep, north of Cinderhold"},
			{"type": "collect", "target": "royal_seal", "count": 3, "text": "Break the urns in the keep for pieces of the royal seal (%d/%d)"},
			{"type": "kill", "target": "cinder_knight", "count": 1, "area": "broken_keep", "text": "Defeat the cinder knight guarding the keep"},
			{"type": "choose", "target": "aldric", "options": {"aldric": "end", "pip": "end"}, "text": "Bring the seal back to Aldric"},
		],
		"rewards": {"xp": 260, "essence": 20, "item": "rare"},
		"outcomes": {"pip": {"xp": 300, "essence": 10, "item": "epic"}}},
	"q_ash_vault": {"region": "ash", "title": "The Crown Vault", "giver": "aldric", "main": true, "requires": "q_ash_crown",
		"summary": "With the royal seal, the crown vault in the north-west will open. Whatever the king left in it is still awake.",
		"steps": [
			{"type": "reach", "target": "crown_vault", "count": 1, "text": "Open the crown vault in the north-west"},
			{"type": "examine", "target": "vault_gate", "count": 1, "text": "Open the sealed gate in the hall of levers"},
			{"type": "kill", "target": "ash_king", "count": 1, "text": "Face what waits on the throne"},
			{"type": "talk", "target": "aldric", "count": 1, "text": "Tell Aldric what you found in the vault"},
		],
		"rewards": {"xp": 420, "essence": 40, "item": "epic"}},
	"q_ash_hounds": {"region": "ash", "title": "Hot Ground", "giver": "bryn",
		"summary": "Ash hounds run the ember fields and Bryn cannot reach her grain.",
		"steps": [
			{"type": "kill", "target": "ash_hound", "count": 4, "area": "ember_fields", "text": "Drive the ash hounds from the ember fields (%d/%d)"},
			{"type": "talk", "target": "bryn", "count": 1, "text": "Tell Bryn the fields are clear"},
		],
		"rewards": {"xp": 120, "essence": 10, "item": "rare"}},
	"q_ash_well": {"region": "ash", "title": "Bitter Water", "giver": "tamsin",
		"summary": "The village well tastes of smoke and two children are sick. Tamsin wants to know why before she guesses at a cure.",
		"steps": [
			{"type": "examine", "target": "well_clue", "count": 3, "text": "Look for what fouled the well (%d/%d clues)"},
			{"type": "talk", "target": "tamsin", "count": 1, "text": "Tell Tamsin what you found"},
			{"type": "kill", "target": "ember_wisp", "count": 2, "area": "charred_wood", "night": true, "text": "Put out the ember wisps in the charred wood, after dark (%d/%d)"},
			{"type": "talk", "target": "tamsin", "count": 1, "text": "Return to Tamsin"},
		],
		"rewards": {"xp": 200, "essence": 15, "item": "rare"}},
	"q_ash_barrow": {"region": "ash", "title": "The Gravedigger's Map", "giver": "corvin",
		"summary": "Corvin buried something with the old king's guard on barrow hill. He drew a map and lost his nerve.",
		"steps": [
			{"type": "reach", "target": "barrow_hill", "count": 1, "text": "Follow Corvin's map to barrow hill, east"},
			{"type": "dig", "target": "barrow_cache", "count": 1, "text": "Dig where the map's cross is, between the three mounds"},
			{"type": "choose", "target": "corvin", "options": {"keep": "end", "return": "end"}, "text": "Tell Corvin what you dug up"},
		],
		"rewards": {"xp": 160, "essence": 40, "item": ""},
		"outcomes": {"return": {"xp": 220, "essence": 5, "item": "rare"}}},
	"q_ash_deserter": {"region": "ash", "title": "The Man in the Cistern", "giver": "ysolde", "requires": "q_ash_hounds",
		"summary": "Ysolde says a deserter from the keep hides somewhere south-west, near the old cistern.",
		"steps": [
			{"type": "reach", "target": "old_cistern", "count": 1, "text": "Search near the old cistern, south-west"},
			{"type": "examine", "target": "deserter_camp", "count": 1, "text": "Find where the deserter sleeps"},
			{"type": "choose", "target": "ysolde", "options": {"report": "end", "cover": "end"}, "text": "Tell Ysolde what you found"},
		],
		"rewards": {"xp": 180, "essence": 10, "item": "rare"},
		"outcomes": {"cover": {"xp": 140, "essence": 35, "item": ""}}},
}


const LINES := {
	"q_ash_crown": {
		"offer": [["Aldric", "The king's seal is still in the keep. Three pieces, in the funeral urns, where we hid it when the fire came."],
			["Aldric", "The cinder knights guard it now. They do not remember why. Bring me the seal before they melt it into another sword."]],
		"remind": [["Aldric", "North, the broken keep. The urns by the throne. Mind the knight in black."]],
		"choose": [["Aldric", "You have it. All three pieces. Let me see."],
			{"speaker": "", "text": "Pip is watching from behind the fountain. The seal is warm, and it fits a small hand better than Aldric's.", "choices": [
				{"id": "aldric", "text": "Give the seal to Aldric", "effects": {"decide": ["q_ash_crown", "aldric"], "flag": "ash_seal_aldric"},
					"then": [["Aldric", "Then Ash has a steward again, if not a king. The vault in the north-west will open for this. Not today. Soon."]]},
				{"id": "pip", "text": "Give the seal to Pip", "effects": {"decide": ["q_ash_crown", "pip"], "flag": "ash_seal_pip"},
					"then": [["Pip", "...It is warm."], ["Aldric", "You know, then. I hoped no one would. He is the king's son. Keep him alive, stranger, and the vault will open for him."]]}]}],
		"complete": [["Aldric", "Take this. It was the captain's, and the captain will not need it. The crown vault is waiting, in the north-west."]],
	},
	"q_ash_vault": {
		"offer": [["Aldric", "The seal is the key. Not a metaphor: the vault door has a hollow the exact shape of it."],
			["Aldric", "The king went into the vault the night of the fire and did not come out. If you go, go armed. If he is still there, he is not the king any more."]],
		"remind": [["Aldric", "North-west, the mound with the ember lintel. The seal opens it."]],
		"complete": [["Aldric", "...So he rang the bell, and then he sat on his throne and burned for ten years so the fire would not leave the vault."],
			["Aldric", "And you let him stop. Thank you. Take this. It was meant for whoever finished his reign."]],
	},
	"q_ash_hounds": {
		"offer": [["Bryn", "Hounds in my fields. Grey, hot, hungry. They like the ground warm and so do I."],
			["Bryn", "Four of them, maybe five. Clear them out and the grain is half yours."]],
		"remind": [["Bryn", "West, the ember fields. Do not stand still on the hot ground."]],
		"complete": [["Bryn", "Quiet. I can hear the grain again. Here, and take some grain while you are there. Bread does not bake itself."]],
	},
	"q_ash_well": {
		"offer": [["Tamsin", "The well tastes of smoke. Two of the children are coughing black."],
			["Tamsin", "Do not bring me a cure, bring me a cause. Look around: the well, the paths, anything burned that should not be."]],
		"remind": [["Tamsin", "Three things wrong. Start at the well rope and follow it."]],
		"complete": [["Tamsin", "Lamps that wander. I should have guessed. The well will clear in a week. Take this, and thank you for not guessing either."]],
	},
	"q_ash_barrow": {
		"offer": [["Corvin", "Here. A map. Barrow hill, east. Three mounds, a cross between them."],
			["Corvin", "I buried the king's guard with their pay. Then I thought about it for ten years. You dig. I cannot."]],
		"remind": [["Corvin", "Barrow hill, east of the village. Between the three mounds."]],
		"choose": [["Corvin", "Well? Did you find it?"],
			{"speaker": "", "text": "A pouch of king's silver, black with old fire. Corvin will not look at it.", "choices": [
				{"id": "keep", "text": "Keep the silver", "effects": {"decide": ["q_ash_barrow", "keep"]},
					"then": [["Corvin", "Good. Someone should spend it. The dead are not shopping."]]},
				{"id": "return", "text": "Put it back with the guard", "effects": {"decide": ["q_ash_barrow", "return"], "flag": "ash_barrow_returned"},
					"then": [["Corvin", "...Thank you. I can sleep in the ground now, when it is my turn."]]}]}],
		"complete": [["Corvin", "Here. Not silver: something better. It was on the captain's grave, and he would want it used."]],
	},
	"q_ash_deserter": {
		"offer": [["Ysolde", "One of my knights ran on the night of the fire. They say he hides near the old cistern."],
			["Ysolde", "Find him. Tell me where. That is all. I am not asking you to do more than that."]],
		"remind": [["Ysolde", "South-west, the old cistern. He was always good at hiding."]],
		"choose": [["Ysolde", "Well? Is he there?"],
			{"speaker": "", "text": "A bedroll by the cistern wall, a child's drawing of a knight, and bread set aside, as if for someone small.", "choices": [
				{"id": "report", "text": "Tell her where he sleeps", "effects": {"decide": ["q_ash_deserter", "report"], "flag": "ash_deserter_reported"},
					"then": [["Ysolde", "Thank you. It is the oath, not the man. I will be quick."]]},
				{"id": "cover", "text": "Say you found nothing", "effects": {"decide": ["q_ash_deserter", "cover"], "flag": "ash_deserter_covered"},
					"then": [["Ysolde", "Nothing. You looked me in the eye and said nothing. ...Fine. Go."]]}]}],
		"complete": [["Ysolde", "Take your pay. Whatever you said, it was more than he said to me."]],
	},
}

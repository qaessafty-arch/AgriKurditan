class_name QuestsRojan
extends RefCounted
## Missions of the Rojan map, in QuestDB's shape so QuestLog runs them.
## They live in Rojan's own QuestLog (RojanMission) and own save file
## (RojanSave): QuestDB.quest() finds them by id, but the story's lists
## (all_ids, in_region) leave them out.
## Step types beyond QuestDB's:
##   clear: no fighter of the militia is left at the place `target`
##   take:  the thing `target` (RojanMission.THINGS) is picked up
##   reach: a player stands at the spot `target` (RojanMission.SPOTS)
##
## The militia and the missions are fictional (owner's answer V1). People
## are called by what they do, not by name: names and customs wait for
## someone who knows them to review the text (docs/CULTURE_REVIEW.md).

const ROAD := "q_rojan_road"
const MEDICINE := "q_rojan_medicine"
const FORT := "q_rojan_fort"
## In the order they are played: each asks for the one before.
const ORDER: Array[String] = [ROAD, MEDICINE, FORT]

const QUESTS := {
	ROAD: {"region": "rojan", "title": "The Road to the Village", "giver": "elder", "main": true,
		"summary": "The militia hold the outpost above the road, and nothing reaches the Old Village.",
		"steps": [
			{"type": "talk", "target": "commander", "count": 1, "text": "Speak with the commander at the Valley Checkpoint"},
			{"type": "clear", "target": "militia_outpost", "count": 1, "text": "Clear the Militia Outpost"},
			{"type": "talk", "target": "elder", "count": 1, "text": "Tell the elder in the Old Village"},
		],
		"rewards": {"vest": true}},
	MEDICINE: {"region": "rojan", "title": "The Medicine Box", "giver": "nurse", "main": true, "requires": ROAD,
		"summary": "A car with medicine for the North Hamlet was stopped in sight of Sniper Ridge.",
		"steps": [
			{"type": "take", "target": "medicine", "count": 1, "text": "Fetch the medicine from the car near Sniper Ridge"},
			{"type": "talk", "target": "carer", "count": 1, "text": "Bring the medicine to the North Hamlet"},
			{"type": "talk", "target": "nurse", "count": 1, "text": "Tell the nurse in the Old Village"},
		],
		"rewards": {"field_kit": true}},
	FORT: {"region": "rojan", "title": "The People in the Fort", "giver": "commander", "main": true, "requires": MEDICINE,
		"summary": "The teacher and the driver of the school bus are held in the Varn Stronghold.",
		"steps": [
			{"type": "reach", "target": "lookout", "count": 1, "text": "Look at the Varn Stronghold from the bend in its road"},
			{"type": "clear", "target": "militia_stronghold", "count": 1, "text": "Clear the Varn Stronghold"},
			{"type": "talk", "target": "teacher", "count": 1, "text": "Find the teacher inside the fort"},
			{"type": "talk", "target": "commander", "count": 1, "text": "Tell the commander at the Valley Checkpoint"},
		],
		"rewards": {"sling": true}},
}

## What each person says while a mission is at each of its steps (one entry
## a step, "" for nothing of their own), as keys of LINES.
const SAYS := {
	ROAD: {"elder": ["remind", "remind_clear", "complete"], "commander": ["brief", "remind_commander", "after_clear"]},
	MEDICINE: {"nurse": ["remind", "remind_carry", "complete"], "carer": ["waiting", "deliver", "thanks"]},
	FORT: {"commander": ["remind_look", "remind", "remind_teacher", "complete"],
		"teacher": ["held", "held", "freed", "leaving"], "driver": ["held_driver", "held_driver", "freed_driver", "freed_driver"]},
}

const LINES := {
	ROAD: {
		"offer": [["Village elder", "Welcome. Sit, there is tea. We have had few guests since the road closed."],
			["Village elder", "The militia took the outpost above the river. Flour, medicine, the teacher's bus: they turn all of it back."],
			{"speaker": "Village elder", "text": "The commander at the checkpoint knows the ground. Will you speak with them for us?", "choices": [
				{"id": "yes", "text": "I will go", "then": [["Village elder", "Then go safely. The checkpoint is south-east of here, down the road."]]},
				{"id": "no", "text": "Not now", "then": [["Village elder", "You know where to find me."]]}]}],
		"remind": [["Village elder", "The commander is at the checkpoint, south-east down the road."]],
		"remind_clear": [["Village elder", "We heard shots from the river. Be careful up there."]],
		"brief": [["Checkpoint commander", "The elder sent you? Good. I have three rifles and a road to hold. I cannot spare one."],
			["Checkpoint commander", "The outpost is past the river crossing. Four on watch, two walking the edge. They lie behind sandbags, so come from the side."],
			["Checkpoint commander", "They call to each other. Break their sight, move, and let them come looking. When half of them are down the rest lose heart."],
			["Checkpoint commander", "I had your car brought here. Leave it at the bend, before they can see you."]],
		"brief_done": [["Checkpoint commander", "The outpost? My lookout says it is already empty. That was you? Then go and tell the elder."]],
		"remind_commander": [["Checkpoint commander", "The outpost is past the river crossing. Come at it from the side."]],
		"after_clear": [["Checkpoint commander", "I saw it from here. The road is open. Tell the elder, it should come from you."]],
		"complete": [["Village elder", "The first truck came through this morning. You did that."],
			["Village elder", "This vest was my son's. He is home and does not need it. Wear it."]],
		"done_elder": [["Village elder", "The road is open and the bread is fresh. You are welcome here."]],
		"done_commander": [["Checkpoint commander", "Quiet road today. Thank you."]],
		"done_commander_hand_over": [["Checkpoint commander", "Your two are down in the valley with the judge. They get a hearing and three meals. Quiet road today."]],
		"done_elder_spare": [["Village elder", "The younger one of your two sent back the coat we lent him. Folded. You are welcome here."]],
		"idle_commander": [["Checkpoint commander", "The road past the river is closed. The people in the Old Village can tell you what that means."]],
		"failed": [{"speaker": "The attack failed", "text": "You were carried off the hill, and the militia hold the outpost again.", "choices": [
			{"id": "again", "text": "Try again from the bend in the road"},
			{"id": "back", "text": "Go back to the checkpoint"}]}],
	},
	MEDICINE: {
		"idle_nurse": [["Nurse", "I have clean water and clean cloth, and not much else until the road opens."]],
		"idle_carer": [["Carer", "The ridge road is watched. Nobody has come up from the south for a while."]],
		"offer": [["Nurse", "You opened the road. Then I can ask you the next thing."],
			["Nurse", "Two children in the North Hamlet have a fever. A driver tried the ridge road with their medicine. They shot at the car. He came home on foot."],
			{"speaker": "Nurse", "text": "The car is still there, beside the ridge road, with the box next to it. Will you take it up to the hamlet?", "choices": [
				{"id": "yes", "text": "I will bring it", "then": [
					["Nurse", "Two marksmen and a rifleman watch that road. Keep low by the car: on your feet they see you."],
					["Nurse", "You do not have to fight them. The box is what matters."]]},
				{"id": "no", "text": "Not now", "then": [["Nurse", "Then rest. But do not rest long."]]}]}],
		"remind": [["Nurse", "The car stands beside the ridge road, where Sniper Ridge comes into view. Keep low when you are near it."]],
		"remind_carry": [["Nurse", "You have it? Then go north, please. The carer in the hamlet knows what to do."]],
		"waiting": [["Carer", "The medicine? It got as far as Sniper Ridge, we heard. No further."]],
		"deliver": [["Carer", "That is the box. The seal is whole. Give it here, I will start tonight."],
			["Carer", "Tell the nurse it came in time. She will not sleep until she hears."]],
		"thanks": [["Carer", "They are both asleep, and cooler. Go and tell the nurse."]],
		"complete": [["Nurse", "In time. Good. I have waited all day for those two words."],
			["Nurse", "Take this field kit, and let me show you how to bind a wound properly. You will be on your feet sooner."]],
		"done_nurse": [["Nurse", "Keep the kit dry. And bring it back empty if you must, but bring yourself back."]],
		"done_carer": [["Carer", "The two of them are out in the yard again, as loud as ever."]],
		"failed": [{"speaker": "They saw you", "text": "You were carried off the road. The box still lies by the car, and the ridge is watched again.", "choices": [
			{"id": "again", "text": "Try again from further down the road"},
			{"id": "back", "text": "Go back to the Old Village"}]}],
	},
	FORT: {
		"idle_teacher": [["Teacher", "Quietly. They count us morning and evening. Does anyone know that we are here?"]],
		"idle_driver": [["Bus driver", "They kept the bus. They kept us with it."]],
		"told": [["Checkpoint commander", "First, this came for you. One of the two you let go walked half the night to my gate."],
			["Checkpoint commander", "He says where the marksmen stand on the fort's towers. I will mark them on your map. That is what your word bought."]],
		"offer": [["Checkpoint commander", "The nurse told me about the ridge. Sit down, this one is longer."],
			["Checkpoint commander", "The school bus they turned back never came home. The children walked. The teacher and the driver did not."],
			["Checkpoint commander", "They are in the Varn Stronghold. Six in the yard, three walking the edge, two marksmen on the towers."],
			{"speaker": "Checkpoint commander", "text": "I can hold this road or I can go and get them. Not both. Will you go?", "choices": [
				{"id": "yes", "text": "I will bring them out", "then": [
					["Checkpoint commander", "Then look before you shoot. There is a bend in the road, south-west of the fort, with a view of the walls. Past it, the marksmen see you."],
					["Checkpoint commander", "The marksmen first. After that the walls work for you as well as for them."]]},
				{"id": "no", "text": "Not yet", "then": [["Checkpoint commander", "Come when you are ready. Not before."]]}]}],
		"remind_look": [["Checkpoint commander", "Start at the bend in the road, before the fort. Look first."]],
		"remind": [["Checkpoint commander", "The marksmen on the towers first. Then the gate, on the west side."]],
		"remind_teacher": [["Checkpoint commander", "The fort has gone quiet. Find the teacher, they will not open to just anyone."]],
		"held": [["Teacher", "Not yet, there are still guards. Get down, we will wait."]],
		"held_driver": [["Bus driver", "Heads down! We will come when it is quiet."]],
		"freed": [["Teacher", "Is it over? Then it is over. Thank you. I had begun to give lessons to the wall."],
			["Teacher", "Go ahead and tell the commander. We know the road home, and today we would like to walk it ourselves."]],
		"leaving": [["Teacher", "Go on. We will be in the Old Village before the bread is cold."]],
		"freed_driver": [["Bus driver", "The bus will need a new tyre. I will not. Let us go home."]],
		"complete": [["Checkpoint commander", "My lookout saw two people on the road, walking slowly, arguing about a book. That is them."],
			["Checkpoint commander", "Take this sling. I carried it for a long time. The rifle sits still in it."]],
		"done_commander": [["Checkpoint commander", "The fort is only stones now. Thank you."]],
		"done_teacher": [["Teacher", "Eleven pupils this morning. Two of them had done the homework."]],
		"done_driver": [["Bus driver", "I drive again on the first day of the week. Slowly. I promised the teacher."]],
		"done_elder": [["Village elder", "Everyone is home. I have not been able to say that for a long time."]],
		"failed": [{"speaker": "The attack failed", "text": "You were carried away from the walls, and the militia hold the fort again.", "choices": [
			{"id": "again", "text": "Try again from the road below"},
			{"id": "back", "text": "Go back to the checkpoint"}]}],
	},
}


static func lines(id: String, kind: String) -> Array:
	return (LINES.get(id, {}) as Dictionary).get(kind, [])

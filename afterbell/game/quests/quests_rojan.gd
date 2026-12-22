class_name QuestsRojan
extends RefCounted
## Missions of the Rojan map, in QuestDB's shape so QuestLog runs them.
## They live in Rojan's own QuestLog (RojanMission) and own save file
## (RojanSave): QuestDB.quest() finds them by id, but the story's lists
## (all_ids, in_region) leave them out.
## One step type beyond QuestDB's:
##   clear: no fighter of the militia is left at the place `target`
##
## The militia and the mission are fictional (owner's answer V1). People
## are called by what they do, not by name: names and customs wait for
## someone who knows them to review the text (docs/CULTURE_REVIEW.md).

const ROAD := "q_rojan_road"

const QUESTS := {
	ROAD: {"region": "rojan", "title": "The Road to the Village", "giver": "elder", "main": true,
		"summary": "The militia hold the outpost above the road, and nothing reaches the Old Village.",
		"steps": [
			{"type": "talk", "target": "commander", "count": 1, "text": "Speak with the commander at the Valley Checkpoint"},
			{"type": "clear", "target": "militia_outpost", "count": 1, "text": "Clear the Militia Outpost"},
			{"type": "talk", "target": "elder", "count": 1, "text": "Tell the elder in the Old Village"},
		],
		"rewards": {"vest": true}},
}

const LINES := {
	ROAD: {
		"offer": [["Village elder", "Welcome. Sit, if you have the time. We have had few guests since the road closed."],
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
		"idle_commander": [["Checkpoint commander", "The road past the river is closed. The people in the Old Village can tell you what that means."]],
		"failed": [{"speaker": "The attack failed", "text": "You were carried off the hill, and the militia hold the outpost again.", "choices": [
			{"id": "again", "text": "Try again from the bend in the road"},
			{"id": "back", "text": "Go back to the checkpoint"}]}],
	},
}


static func lines(id: String, kind: String) -> Array:
	return (LINES.get(id, {}) as Dictionary).get(kind, [])

class_name RojanChapter
extends RefCounted
## Chapter 2 of the owner's concept, "Rojan", round the mission that was
## already there ("The Road to the Village"): what the opening and closing
## films show and say, and the choice the elder leaves to the player.
##
## Data only: RojanFilm plays the films, RojanMission asks and keeps the
## choice (the quest's `outcome`), RojanCommander turns it into reputation.
## The militia and everyone here are fictional; no line has been reviewed
## yet (docs/CULTURE_REVIEW.md).

const SPARE := "spare"
const HAND_OVER := "hand_over"
const CHOICES: Array[String] = [SPARE, HAND_OVER]

## The elder's question, between their thanks and the vest. What each answer
## will be taken for is said before it is asked.
const PRISONERS := [
	["Village elder", "One more thing, and it is not a small one. Two of them ran down to the road with their hands up. They are in the mill now, eating our bread."],
	["Village elder", "Send them home and people will say you are just. Hand them to the checkpoint and your own fighters will say you keep them safe. I will not choose for you."],
	{"speaker": "Village elder", "text": "What do we do with the two fighters?", "choices": [
		{"id": SPARE, "text": "Take their rifles and let them go home", "then": [
			["Village elder", "Then they walk tonight. The younger one asked your name. I told him to remember it."]]},
		{"id": HAND_OVER, "text": "Hand them over to the checkpoint", "then": [
			["Village elder", "Then the commander will send for them. They will be fed on the way, I will see to that."]]}]},
]

## A shot: x and z in metres on the map, y above the ground there. `say` is
## the line under it; a shot with `card` is words on black instead.
const OPENING := [
	{"card": "Rojan", "over": "Chapter 2", "say": "The road to the Old Village has been closed for twelve days.", "time": 3.4},
	{"from": Vector3(733.0, 7.0, -158.0), "to": Vector3(724.0, 6.0, -180.0), "look": Vector3(720.0, 4.0, -280.0), "fov": 46.0, "time": 5.6,
		"say": "The Varn Militia hold the outpost above it. Flour, medicine, the teacher's bus: they turn all of it back."},
	{"from": Vector3(-1262.0, 7.0, -480.0), "to": Vector3(-1240.0, 6.0, -496.0), "look": Vector3(-1125.0, 4.0, -565.0), "fov": 48.0, "time": 5.2,
		"say": "In the village they have started to count the flour."},
	{"from": Vector3(-1262.0, 9.0, 962.0), "to": Vector3(-1276.0, 5.0, 944.0), "look": Vector3(-1300.0, 2.0, 905.0), "fov": 50.0, "time": 4.6,
		"say": "You have a rifle, a car, and nobody to follow you yet. Begin with the elder."},
]

const CLOSING_ROAD := {"from": Vector3(-847.0, 4.0, -149.0), "to": Vector3(-850.0, 3.0, -154.0), "look": Vector3(-890.0, 1.5, -206.0), "fov": 46.0, "time": 7.0,
	"drive": [Vector2(-857.0, -155.0), Vector2(-860.0, -160.0), Vector2(-990.0, -360.0)], "say": "Before dark the first truck comes up the road."}
const CLOSING_CARD := {"card": "The road is open", "over": "End of Chapter 2", "say": "", "time": 3.0}
const CLOSING_SAYS := {
	SPARE: "Two men walk home without their rifles. One of them looks back at the village for a long time.",
	HAND_OVER: "Two men go down to the checkpoint under guard. In the village they sleep with the doors unlocked.",
}


## The film after the mission, for the choice that was made.
static func closing(outcome: String) -> Array:
	return [
		CLOSING_ROAD,
		{"from": Vector3(-1230.0, 8.0, -628.0), "to": Vector3(-1212.0, 6.0, -618.0), "look": Vector3(-1121.0, 2.0, -556.0), "fov": 48.0, "time": 6.0,
			"say": str(CLOSING_SAYS.get(outcome, "In the village they bake for everyone tonight."))},
		CLOSING_CARD,
	]

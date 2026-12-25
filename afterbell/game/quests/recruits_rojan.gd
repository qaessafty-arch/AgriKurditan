class_name RecruitsRojan
extends RefCounted
## The volunteers of Rojan (concept v4, sections 9 and 14): who they are, what
## they ask of a commander before they come, and what they say.
##
## Everyone's courage, loyalty and skill is their own, written here person by
## person. Nothing in the game may ever work them out from where someone is
## from. All of them are invented; names, languages and lines wait for a
## reviewer (docs/CULTURE_REVIEW.md).

const SKILLS := {
	"marksman": "Marksman", "tracker": "Tracker", "medic": "Field medic", "steady_hands": "Steady hands",
	"runner": "Runner", "cook": "Camp cook", "mechanic": "Mechanic", "lookout": "Lookout", "climber": "Climber",
}
const TRAITS := {
	"steady": "Steady", "reckless": "Reckless", "proud": "Proud", "quiet": "Quiet", "cheerful": "Cheerful",
}

## id -> the profile. `asks`: the least each value must be before they come.
## `level` is how they fight at first (RojanSoldier.LEVELS).
const PEOPLE := {
	"hawre": {"name": "Hawre", "role": "Young volunteer", "clan": "Rojan", "skills": ["runner", "climber"], "trait": "cheerful",
		"languages": "Kurdish", "level": "recruit", "loyalty": 62, "look": "2", "asks": {},
		"background": "Eighteen, and the first to sign up. Carried bread to the checkpoint while the road was closed.",
		"come": "I was on the hill when the outpost fell. I counted the shots. Take me with you, I run fast and I do not complain.",
		"joined": "Tell me where to stand. No, tell me where to run!"},
	"azad": {"name": "Azad", "role": "Veteran scout", "clan": "Rojan", "skills": ["tracker", "lookout"], "trait": "steady",
		"languages": "Kurdish, Arabic", "level": "veteran", "loyalty": 70, "look": "3", "asks": {"honor": 52},
		"background": "Scouted these hills for twenty years and came back to his orchard. Patient, and hard to impress.",
		"come": "People say you keep your word. I have known commanders who did not. I will walk with you a while and see.",
		"joined": "Good. Walk softly, look at the ground, and let the others make the noise."},
	"dilan": {"name": "Dilan", "role": "Field medic", "clan": "Rojan", "skills": ["medic", "steady_hands"], "trait": "quiet",
		"languages": "Kurdish, English", "level": "regular", "loyalty": 58, "look": "1", "asks": {"trust": 52},
		"background": "Learned to bind wounds from the village nurse, on people who could not wait for a doctor.",
		"come": "The nurse says the villages trust you. Then somebody should be there when you are hurt.",
		"joined": "I have a bag, and it is full. Try not to need it."},
	"rebaz": {"name": "Rebaz", "role": "Marksman", "clan": "Rojan", "skills": ["marksman", "steady_hands"], "trait": "proud",
		"languages": "Kurdish, Persian", "level": "regular", "loyalty": 52, "look": "0", "asks": {"bravery": 46},
		"background": "Has won every shooting match since he was sixteen and will tell you about each of them.",
		"come": "I do not follow people who hang back. You did not hang back. So here I am, and I shoot better than you.",
		"joined": "Watch the far one fall first. You will see."},
	"soran": {"name": "Soran", "role": "Driver and mechanic", "clan": "Rojan", "skills": ["mechanic", "cook"], "trait": "cheerful",
		"languages": "Kurdish, Arabic", "level": "recruit", "loyalty": 60, "look": "1", "asks": {"leadership": 47},
		"background": "Kept two trucks running on parts from five. Cooks for whoever is standing nearest.",
		"come": "You had people behind you at the outpost, or it looked that way from below. I would like to be one of them.",
		"joined": "Then dinner first. Nobody wins anything hungry."},
	"karwan": {"name": "Karwan", "role": "Lookout", "clan": "Rojan", "skills": ["lookout", "climber"], "trait": "reckless",
		"languages": "Kurdish", "level": "regular", "loyalty": 45, "look": "2", "asks": {"bravery": 50, "loyalty": 52},
		"background": "Has slept on every ridge in the valley, twice on the wrong side of it.",
		"come": "They tell me you stand by your people. I need that. I tend to go first and think on the way down.",
		"joined": "Point me at something high."},
}


## The words with one who has come to the diwan.
static func offer(id: String) -> Array:
	var p: Dictionary = PEOPLE[id]
	return [[p.name, p.come],
		{"speaker": "%s, %s" % [p.name, str(p.role).to_lower()], "text": "%s and %s. %s." % [SKILLS[p.skills[0]], str(SKILLS[p.skills[1]]).to_lower(), TRAITS[p.trait]], "choices": [
			{"id": "join", "text": "You are welcome here", "then": [[p.name, p.joined]]},
			{"id": "wait", "text": "Not yet", "then": [[p.name, "I will be here. There is tea."]]}]}]


## What one of your own says at the camp.
static func passing(id: String, morale: int, hurt: bool) -> Array:
	var p: Dictionary = PEOPLE[id]
	if hurt:
		return [[p.name, "It is healing. A night or two, and I am with you again."]]
	if morale < 35:
		return [[p.name, "We are tired. A hot meal would be worth more than a speech."]]
	return [[p.name, "Ready when you are." if morale < 70 else "I was just telling the others: this is going well."]]

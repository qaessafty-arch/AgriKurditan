class_name QuestsEcho
extends RefCounted
## "Operation Mountain Echo", the owner's co-op campaign (docs/SAGA.md), in
## QuestDB's shape, so that RojanMission runs it: the host decides every step
## and the clients ask (RojanNet), as for the first three missions. Made-up
## volunteers who help people home after the story. Nothing here asks for a
## shot to be fired.

const CONVOY := "q_echo_convoy"
const WINTER := "q_echo_winter"
const NETWORK := "q_echo_network"
const VALLEY := "q_echo_valley"
const ARCHIVE := "q_echo_archive"
const HOME := "q_echo_home"
const ORDER: Array[String] = [CONVOY, WINTER, NETWORK, VALLEY, ARCHIVE, HOME]

const QUESTS := {
	CONVOY: {"region": "rojan", "title": "The Lost Convoy", "giver": "commander", "main": true,
		"summary": "Three trucks with blankets left the base, and only their tracks are left.",
		"steps": [
			{"type": "reach", "target": "echo_ford", "count": 1, "text": "Search the River Crossing for the trucks"},
			{"type": "take", "target": "echo_blankets", "count": 1, "text": "Fetch the blankets from the roadside"},
			{"type": "talk", "target": "carer", "count": 1, "text": "Bring the blankets to the North Hamlet"}],
		"rewards": {}},
	WINTER: {"region": "rojan", "title": "Winter Line", "giver": "carer", "main": true, "requires": CONVOY,
		"summary": "The hamlets above the snow line have not been heard from for two days.",
		"steps": [
			{"type": "reach", "target": "echo_pass", "count": 1, "text": "Look for smoke from the High Pass road"},
			{"type": "reach", "target": "echo_lodge", "count": 1, "text": "Ask at the Lodge Hamlet"},
			{"type": "talk", "target": "nurse", "count": 1, "text": "Tell the nurse in the Old Village who needs her"}],
		"rewards": {}},
	NETWORK: {"region": "rojan", "title": "The Broken Network", "giver": "nurse", "main": true, "requires": WINTER,
		"summary": "Without the radio masts nobody can call for help.",
		"steps": [
			{"type": "take", "target": "echo_battery", "count": 1, "text": "Fetch the battery from the Market Town road"},
			{"type": "reach", "target": "echo_ridge", "count": 1, "text": "Carry it to the mast on Sniper Ridge"},
			{"type": "talk", "target": "commander", "count": 1, "text": "Test the line with the commander at the Valley Checkpoint"}],
		"rewards": {}},
	VALLEY: {"region": "rojan", "title": "The Divided Valley", "giver": "elder", "main": true, "requires": NETWORK,
		"summary": "Two hamlets will not share a road. Neither will say why.",
		"steps": [
			{"type": "reach", "target": "echo_mill", "count": 1, "text": "Hear the people at Mill Hamlet"},
			{"type": "reach", "target": "echo_riverside", "count": 1, "text": "Hear the people at Riverside Hamlet"},
			{"type": "talk", "target": "elder", "count": 1, "text": "Bring both answers to the elder in the Old Village"}],
		"rewards": {}},
	ARCHIVE: {"region": "rojan", "title": "The Archive Returns", "giver": "teacher", "main": true, "requires": VALLEY,
		"summary": "A box of letters has turned up. Every one of them was meant for somebody.",
		"steps": [
			{"type": "take", "target": "echo_letters", "count": 1, "text": "Fetch the box of letters by the lake"},
			{"type": "reach", "target": "echo_south", "count": 1, "text": "Read out the names at South Hamlet"},
			{"type": "talk", "target": "teacher", "count": 1, "text": "Bring the rest to the teacher"}],
		"rewards": {}},
	HOME: {"region": "rojan", "title": "The Long Road Home", "giver": "elder", "main": true, "requires": ARCHIVE,
		"summary": "The first families are going back. They have asked for company on the road.",
		"steps": [
			{"type": "reach", "target": "echo_gather", "count": 1, "text": "Meet the families at Spring Hamlet"},
			{"type": "reach", "target": "echo_home", "count": 1, "text": "Go ahead of them to the North Hamlet and light the lamp"},
			{"type": "talk", "target": "carer", "count": 1, "text": "Tell the carer that they are home"}],
		"rewards": {}},
}

const THINGS := {
	"echo_blankets": {"quest": CONVOY, "at": Vector2(196.0, 300.0), "prompt": "Take the blankets"},
	"echo_battery": {"quest": NETWORK, "at": Vector2(300.0, 690.0), "prompt": "Take the battery"},
	"echo_letters": {"quest": ARCHIVE, "at": Vector2(96.0, 850.0), "prompt": "Take the box of letters"},
}
const SPOTS := {
	"echo_ford": {"at": Vector2(146.0, 262.0), "near": 18.0},
	"echo_pass": {"at": Vector2(-80.0, -1420.0), "near": 20.0},
	"echo_lodge": {"at": Vector2(1000.0, 716.0), "near": 22.0},
	"echo_ridge": {"at": Vector2(330.0, -752.0), "near": 18.0},
	"echo_mill": {"at": Vector2(-800.0, 110.0), "near": 20.0},
	"echo_riverside": {"at": Vector2(-400.0, 510.0), "near": 20.0},
	"echo_south": {"at": Vector2(450.0, 1010.0), "near": 20.0},
	"echo_gather": {"at": Vector2(-1100.0, 10.0), "near": 20.0},
	"echo_home": {"at": Vector2(-650.0, -1090.0), "near": 20.0},
}
## What a step says when it is behind the players.
const DID := {
	"echo_ford": "Wheel tracks, going east. The blankets lie beside the road", "echo_blankets": "You have the blankets",
	"echo_pass": "Smoke, from two chimneys out of five", "echo_lodge": "Three families need a nurse",
	"echo_battery": "You have the battery. Do not drop it", "echo_ridge": "The mast is humming again",
	"echo_mill": "They say: it is about the bell", "echo_riverside": "They say: what bell?",
	"echo_letters": "You have the letters", "echo_south": "Four hands went up. Four letters found their people",
	"echo_gather": "Eleven people, two mules, one stove", "echo_home": "The lamp is lit",
}

const SAYS := {
	CONVOY: {"commander": ["remind", "remind", "remind"], "carer": ["wait", "wait", "complete"]},
	WINTER: {"carer": ["remind", "remind", "remind"], "nurse": ["wait", "wait", "complete"]},
	NETWORK: {"nurse": ["remind", "remind", "remind"], "commander": ["wait", "wait", "complete"]},
	VALLEY: {"elder": ["remind", "remind", "complete"]},
	ARCHIVE: {"teacher": ["remind", "remind", "complete"]},
	HOME: {"elder": ["remind", "remind", "remind"], "carer": ["wait", "wait", "complete"]},
}

const LINES := {
	CONVOY: {
		"offer": [["Checkpoint commander", "The war part is done. Now comes the part that nobody writes songs about: blankets."],
			{"speaker": "Checkpoint commander", "text": "Three trucks are missing. The drivers walked home, the cargo did not. Will you look for it?", "choices": [
				{"id": "yes", "text": "We will find it", "then": [["Checkpoint commander", "Begin at the crossing. And stay together, all of you."]]}, {"id": "no", "text": "Not now"}]}],
		"remind": [["Checkpoint commander", "The crossing, then the road east of it."]], "wait": [["Carer", "Eleven beds and four blankets. We take turns being warm."]],
		"complete": [["Carer", "Count them? No. I will give them out first and count them in the spring."]]},
	WINTER: {
		"offer": [["Carer", "Two days with no word from above. It may be nothing. It is never nothing."],
			{"speaker": "Carer", "text": "Will you go up and look?", "choices": [{"id": "yes", "text": "We are on our way", "then": [["Carer", "Look for smoke. No smoke is what you should worry about."]]}, {"id": "no", "text": "Not now"}]}],
		"remind": [["Carer", "First the pass road, then the lodge."]], "wait": [["Nurse", "My bag is packed. It is always packed."]],
		"complete": [["Nurse", "Three families. Good. I mean: good that you know. Keep my tea warm."]]},
	NETWORK: {
		"offer": [["Nurse", "I was four hours late to a birth because nobody could call me. The baby was very polite about it."],
			{"speaker": "Nurse", "text": "The mast on the ridge needs a battery. Will you carry it?", "choices": [{"id": "yes", "text": "We will carry it", "then": [["Nurse", "One carries, the others complain. That is how it is done."]]}, {"id": "no", "text": "Not now"}]}],
		"remind": [["Nurse", "The battery is by the road to the Market Town."]], "wait": [["Checkpoint commander", "My radio plays one song, and it is static."]],
		"complete": [["Checkpoint commander", "Hello? Hello! ... It is my mother. She wants to know if I am eating."]]},
	VALLEY: {
		"offer": [["Village elder", "Two hamlets, one road, and a silence you could lean on."],
			{"speaker": "Village elder", "text": "Will you hear both of them? Only hear. That is the hard part.", "choices": [{"id": "yes", "text": "We will listen", "then": [["Village elder", "Then go in pairs. One to listen, one to keep the first one quiet."]]}, {"id": "no", "text": "Not now"}]}],
		"remind": [["Village elder", "Mill first. Then Riverside."]],
		"complete": [["Village elder", "One side is angry about a bell. The other has never heard of a bell. ... I have it. In my cellar. Since the flood. Oh dear."]]},
	ARCHIVE: {
		"offer": [["Teacher", "Someone found a box by the lake. Letters, opened and numbered. You know from where."],
			{"speaker": "Teacher", "text": "Will you help to deliver them?", "choices": [{"id": "yes", "text": "Every one", "then": [["Teacher", "Read the names slowly. Some have waited a long time to hear them."]]}, {"id": "no", "text": "Not now"}]}],
		"remind": [["Teacher", "The box is by the lake. Then go to South Hamlet."]],
		"complete": [["Teacher", "The rest have no address. So my pupils will answer them. We will write until somebody writes back."]]},
	HOME: {
		"offer": [["Village elder", "The first families are going back north. Three years, and today they could not find the good saucepan."],
			{"speaker": "Village elder", "text": "Will you go with them?", "choices": [{"id": "yes", "text": "We will go ahead and light the lamp", "then": [["Village elder", "Yes. One should never come home to a dark window."]]}, {"id": "no", "text": "Not now"}]}],
		"remind": [["Village elder", "They are gathering at Spring Hamlet."]], "wait": [["Carer", "I have swept the road. I know that it is a road. I swept it."]],
		"complete": [["Carer", "I can see them. Look: they have stopped at the bend. They are looking at the lamp."]]},
}


static func lines(id: String, kind: String) -> Array:
	return (LINES.get(id, {}) as Dictionary).get(kind, [])

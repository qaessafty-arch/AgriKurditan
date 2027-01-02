class_name SagaThree
extends RefCounted
## Chapters 9 to 12 of the owner's story and its four endings (docs/SAGA.md):
## data, like SagaOne. Kamran's and Aras's exchange at the fire is the
## owner's own line.

const CHAPTERS := [
	{"id": "valley_divided", "number": 9, "title": "The Valley Divided", "hour": 16.0,
		"summary": "Half of the evidence has been leaked, the half that sets neighbour against neighbour.",
		"start": ["market_town", 60, -70],
		"cast": {"avin": ["market_town", 16, -14], "seller": ["market_town", -14, 16], "boatman": ["lake_landing", 4, 6], "baran_elder": ["market_town", -20, -12], "roj_elder": ["market_town", -23, -9], "dilan": ["lake_landing", 12, 14]},
		"opening": [
			{"card": "The Valley Divided", "over": "Chapter 9", "say": "Half a truth is not half as bad as a lie. It is worse, because it can be proved.", "time": 5.0},
			{"at": ["market_town", 0, 0], "from": [-60, 18, -60], "to": [-46, 13, -48], "fov": 48.0, "time": 6.0, "say": "The papers were on every stall by dawn. Three clans, three pages, nothing about who paid."}],
		"beats": [
			{"do": "talk", "who": "avin", "text": "Find Avin in the Market Town", "lines": [
				["Avin", "They printed our papers. Not all of them. Only the pages that make Roj hate Baran and both of them hate Soran."],
				{"if": {"sources": "protect"}, "say": [["Avin", "None of the witnesses are named. We never wrote them down, so nobody could steal them. You were right about that."]]},
				{"if": {"sources": "print"}, "say": [["Avin", "And the driver's name is in it. From my own notes. His house has no windows left."]]},
				{"if": {"signature": "conceal"}, "say": [["Avin", "There is one more page. An order, with your brother's name on it. You told me trucks and fuel. We will talk about it. Not today."]]},
				["Avin", "Two boats went out in the dark, families running from the shouting. One is not back. Dilan is at the landing."]]},
			{"do": "talk", "who": "baran_elder", "text": "Stop the quarrel in the market", "lines": [
				["Baran elder", "Say it to my face, Roj! Say who sold the spring!"],
				{"if": {"clans": "share"}, "say": [["Roj elder", "Wait. He is the one who made us sit at one fire. Let him speak."]]},
				{"if": {"clans": "none"}, "say": [["Roj elder", "Here is the boy with no opinion."]]},
				{"speaker": "Aras", "text": "(Forty people, and at least three rifles.)", "choices": [
					{"id": "whole", "text": "Read them the page that was left out", "add": {"truth": 1, "trust": 1}, "set": {"crowd": "calm"}, "then": [
						["Aras", "One stamp, one day, one buyer. Here. You are not each other's thieves. You are each other's proof."],
						["Baran elder", "Read it again. Slower. Roj, come here, you have better eyes."]]},
					{"id": "shout", "text": "Shout them down", "add": {"revenge": 1}, "set": {"crowd": "angry"}, "then": [
						["Aras", "It was Kamran! Kamran did this to all of you!"], ["Roj elder", "Then let us go and burn his clinic!"],
						["Seller", "My daughter works there. Sit down, you old fool."]]},
					{"id": "stand", "text": "Stand between them and say nothing", "add": {"trust": 1}, "set": {"crowd": "calm"}, "then": [
						["Baran elder", "Move, boy."], ["Baran elder", "Move."], ["Roj elder", "He is not going to move. He is as stubborn as the brother."], [" ", "Somebody laughed first. Nobody would say who."]]}]}]},
			{"do": "talk", "who": "dilan", "text": "Go to Dilan at the Lake Landing", "lines": [
				["Dilan", "There you are. The second boat went on to the rocks along the shore. I can see somebody waving a white cloth, so somebody is well enough to be cross."],
				["Dilan", "I will get the fire going. Bring them round by the water's edge."]]},
			{"do": "reach", "at": ["lake_landing", 46, 26], "near": 12.0, "text": "Find the lost boat along the shore"},
			{"do": "guide", "who": ["boatman"], "from": ["lake_landing", 46, 26], "at": ["lake_landing", 12, 14], "near": 12.0, "text": "Bring the boatman back to the landing"},
			{"do": "talk", "who": "boatman", "text": "Speak with the boatman", "evidence": "envelope", "lines": [
				["Boatman", "A man paid me to throw this in the deepest part. Good money. Then I had children in the boat, and I thought: what is it that he wants the lake to keep?"],
				["Aras", "The engineer's report, the real one. The slope of Bêdeng: STABLE. Dated a week before the evacuation. And a letter that goes with it, signed Kamran."],
				["Aras", "He knew. Before anyone knocked on a door, he knew."]]},
			{"do": "talk", "who": "dilan", "text": "Sit down for a moment with Dilan", "lines": [
				["Dilan", "Give me your hand. No, the other one, the one that is bleeding."],
				["Dilan", "I once lost a man eight steps from the helicopter. Eight. I still count when I walk to my own door."],
				{"speaker": "Dilan", "text": "What do you count, Aras?", "choices": [
					{"id": "open", "text": "Years. Seven of them", "set": {"dilan_close": true}, "add": {"trust": 1}, "then": [["Dilan", "Then start again from one. I will count with you, if you like. As far as the tea."]]},
					{"id": "closed", "text": "I do not count", "then": [["Dilan", "Everyone does. You will tell me another time."]]}]}]},
		],
		"closing": [
			{"at": ["lake_landing", 0, 0], "from": [40, 10, 40], "to": [54, 15, 52], "fov": 48.0, "time": 5.5, "say": "In the envelope there is a delivery address. A place with no windows."},
			{"card": "Stable", "over": "End of Chapter 9", "say": "", "time": 3.0}]},

	{"id": "hollow_archive", "number": 10, "title": "The Hollow Archive", "hour": 19.5,
		"summary": "The old signal station in the north-east was closed years ago. Somebody still pays for its electricity.",
		"start": ["militia_stronghold", -160, 190],
		"cast": {"sherko": ["militia_stronghold", 2, 4], "avin": ["militia_stronghold", -130, 160]},
		"opening": [
			{"card": "The Hollow Archive", "over": "Chapter 10", "say": "A country's memory can be kept in one building, if nobody is told which.", "time": 5.0},
			{"at": ["militia_stronghold", 0, 0], "from": [-120, 40, 130], "to": [-96, 30, 104], "fov": 46.0, "time": 6.5, "say": "Walls built for a war that ended. Inside, the hum of something that did not."}],
		"beats": [
			{"do": "talk", "who": "avin", "text": "Speak with Avin below the signal station", "lines": [
				["Avin", "Four guards, private ones. They walk the same way round, and they are bored. Bored men look at their feet."],
				{"if": {"avin": "left"}, "say": [["Avin", "You left me at a gate once. I am going to sit at this one because I want to. Notice the difference."]]},
				["Avin", "No shooting. If anyone is hurt here tonight, that is the story, and forty-one families are a line at the bottom of it."]]},
			{"do": "sneak", "at": ["militia_stronghold", -34, 40], "near": 9.0, "text": "Get to the wall without being seen", "back": ["militia_stronghold", -120, 150],
				"watch": [[["militia_stronghold", -70, 70], ["militia_stronghold", -44, 96]], [["militia_stronghold", -58, 44], ["militia_stronghold", -84, 34]]]},
			{"do": "look", "id": "power", "thing": "generator", "at": ["militia_stronghold", -14, 16], "prompt": "Switch off the lights in the yard", "text": "Find the station's generator", "lines": [["Aras", "The yard goes dark. Somewhere below, one light stays on. That one has its own battery."]]},
			{"do": "gather", "text": "Look through the archive (%d of %d)", "marks": [
				{"id": "shelves", "thing": "crate", "at": ["militia_stronghold", 12, 10], "prompt": "Read the labels", "evidence": "", "lines": [["Aras", "Boxes to the ceiling. Bêdeng is one. There are nineteen other villages."]]},
				{"id": "ledger_two", "thing": "paper", "at": ["militia_stronghold", 14, -8], "prompt": "Open the letters", "evidence": "nineteen", "lines": [["Aras", "Letters from people asking where they may write to. Opened, numbered, filed. Not one was answered."]]}]},
			{"do": "talk", "who": "sherko", "text": "Go to the last light", "evidence": "sherko", "lines": [
				["Sherko", "I told you not to come."],
				["Aras", "You told me not to come to the pass."],
				["Sherko", "You were always bad at instructions."],
				["Aras", "Father is dead."],
				["Sherko", "I know. I heard it on the radio. I lit a lamp down here. It is a poor thing, a lamp where nobody can see it."],
				["Aras", "You signed it. You burned the names."],
				["Sherko", "Yes."],
				["Sherko", "I have eleven families hidden who saw Kamran's men that morning. If I come out, they are found. That is the reason. And there is another one, which is that I did not know how to look at her. At mother."],
				{"speaker": "Sherko", "text": "Say something, Aras. Shout, if you like. The walls are thick.", "choices": [
					{"id": "forgive", "text": "Come home", "add": {"family": 2}, "set": {"brothers": "forgive"}, "then": [["Sherko", "Not yet. But say it again, some time."]]},
					{"id": "blame", "text": "Forty-one families. You do not get to hide", "add": {"truth": 2}, "set": {"brothers": "blame"}, "then": [["Sherko", "No. I do not. Good. I was afraid you would be kind."]]},
					{"id": "both", "text": "I am so angry with you. I brought your lighter", "add": {"family": 1, "truth": 1}, "set": {"brothers": "both"}, "then": [[" ", "He held it for a long time. It had no fuel. He tried it anyway."]]}]}]},
			{"do": "guide", "who": ["sherko"], "at": ["militia_stronghold", -120, 150], "near": 14.0, "text": "Bring Sherko out to Avin"},
			{"do": "talk", "who": "avin", "text": "Speak with Avin", "lines": [
				["Avin", "You owe me four interviews and an apology."], ["Sherko", "In which order?"], ["Avin", "Alphabetical."]]},
		],
		"closing": [
			{"at": ["militia_stronghold", 0, 0], "from": [-130, 20, 150], "to": [-150, 28, 176], "fov": 48.0, "time": 5.5, "say": "Two brothers walk down in the dark, not talking. It is the best talk they have had in seven years."},
			{"card": "Nineteen other villages", "over": "End of Chapter 10", "say": "", "time": 3.0}]},

	{"id": "mountains_listen", "number": 11, "title": "When the Mountains Listen", "hour": 12.0,
		"summary": "On the radio Sherko is a deserter and Aras a thief. Kamran's men are looking for the witnesses.",
		"start": ["old_village", 30, 60],
		"cast": {"sherko": ["old_village", 6, 6], "dayika": ["old_village", 9, 5], "avin": ["old_village", -6, 8], "dilan": ["old_village", -9, 5], "witness": ["lodge_hamlet", 5, 8], "witness_two": ["pasture_hamlet", 5, 8]},
		"opening": [
			{"card": "When the Mountains Listen", "over": "Chapter 11", "say": "A good name takes a lifetime. A bad one takes one evening and a transmitter.", "time": 5.0},
			{"at": ["old_village", 0, 0], "from": [-60, 18, 60], "to": [-46, 13, 48], "fov": 48.0, "time": 5.5, "say": "By noon even the neighbours are speaking more quietly."}],
		"beats": [
			{"do": "talk", "who": "dayika", "text": "Your mother is standing in front of Sherko. Go to them", "lines": [
				["Dayika", "Three years."],
				["Sherko", "Mother, I..."],
				["Dayika", "I am not finished. Three years I set out a plate and said it was for a guest."],
				["Dayika", "Your father came from that village. Did he tell you? He was born in Bêdeng. We left it once before, when he was a boy, and he never said why, and I never asked. That was my part of it. I am finished now. Eat."],
				["Sherko", "He was born there?"],
				["Aras", "Trust the places. It was not a riddle. He was telling us where he was from."]], "evidence": "father"},
			{"do": "talk", "who": "avin", "text": "Plan with Avin and Sherko", "lines": [
				["Avin", "We have the false papers, the sale, the real report, the letters. We need the witnesses alive and somewhere he does not know."],
				["Sherko", "One is at the Lodge Hamlet. One is at Pasture. The others will move when those two move."]]},
			{"do": "talk", "who": "witness", "text": "Bring word to the witness at the Lodge Hamlet", "lines": [
				["Witness", "Again? I have moved eight times. I have a goat now, she is not used to it."],
				{"if": {"sources": "protect"}, "say": [["Witness", "But you never gave my name to anybody. So I will come."]]},
				{"if": {"clans": "share"}, "say": [["Witness", "Soran sent a cart. Baran sent the mule. They argued all the way here about who is in front."]]},
				["Witness", "Tell your brother I still have his coat."]]},
			{"do": "talk", "who": "witness_two", "text": "Bring word to the witness at the Pasture Hamlet", "lines": [
				["Witness", "Two men asked for me this morning. The whole hamlet told them I had died. My neighbour cried so well that I nearly believed it."],
				["Witness", "I was the one who counted the trucks. Four came. I will say it in front of anybody."]]},
			{"do": "sneak", "at": ["pasture_hamlet", 80, -40], "near": 10.0, "text": "Leave the hamlet without being followed", "back": ["pasture_hamlet", 6, 12],
				"watch": [[["pasture_hamlet", 44, -8], ["pasture_hamlet", 58, -34]], [["pasture_hamlet", 34, -44], ["pasture_hamlet", 60, -56]]]},
			{"do": "talk", "who": "sherko", "text": "Speak with Sherko in the Old Village", "lines": [
				["Sherko", "They are safe. Thirty-one of them, in three clans' houses. If you had told me that a year ago, I would have looked for the trick."],
				["Sherko", "Tomorrow is Newroz. The whole valley will be at the fire. So will he, he pays for the wood."],
				{"speaker": "Sherko", "text": "What do we take there with us?", "choices": [
					{"id": "verified", "text": "Everything, checked, with the witnesses' leave", "add": {"truth": 2}, "set": {"plan": "verified"}, "then": [["Avin", "Then nobody sleeps tonight. I will make a list. You will make tea."]]},
					{"id": "raw", "text": "Everything, now, tonight. Before he moves", "add": {"truth": 1, "revenge": 1}, "set": {"plan": "raw"}, "then": [["Avin", "There are names in there that nobody has asked. Aras. There are children's names."]]},
					{"id": "quiet", "text": "Nothing that has our name on it", "add": {"family": 2}, "set": {"plan": "quiet"}, "then": [["Sherko", "Do not do that for me."], ["Aras", "I am not doing it for you. I am doing it for the plate."]]}]}]},
			{"do": "talk", "who": "dilan", "text": "Dilan is packing her bag. Speak with her", "lines": [
				["Dilan", "Somebody always faints at a big fire. I go every year."],
				{"if": {"dilan_close": true}, "say": [["Dilan", "Walk with me tomorrow. You can tell me what number you have got to."]]},
				{"unless": {"dilan_close": true}, "say": [["Dilan", "Whatever you choose tomorrow, choose it so that you can still sleep. I have seen the other way. There is no bandage for it."]]}]},
		],
		"closing": [
			{"at": ["old_village", 0, 0], "from": [-30, 8, 34], "to": [-44, 13, 48], "fov": 48.0, "time": 5.5, "say": "She puts out five plates. She does not say that any of them is for a guest."},
			{"card": "Tomorrow is Newroz", "over": "End of Chapter 11", "say": "", "time": 3.0}]},

	{"id": "what_remains", "number": 12, "title": "What Remains", "hour": 18.2,
		"summary": "Newroz. The whole valley has come to the fire.",
		"start": ["hill_citadel", 96, -96], "festival": ["hill_citadel", 62, -62],
		"cast": {"dayika": ["hill_citadel", 70, -52], "sherko": ["hill_citadel", 74, -56], "avin": ["hill_citadel", 54, -74], "dilan": ["hill_citadel", 50, -70], "kamran": ["hill_citadel", 62, -78],
			"soran_elder": ["hill_citadel", 48, -58], "baran_elder": ["hill_citadel", 52, -52], "roj_elder": ["hill_citadel", 46, -64], "witness": ["hill_citadel", 76, -66]},
		"opening": [
			{"card": "What Remains", "over": "Chapter 12", "say": "Every year the fire says the same thing: the winter was long, and it is over.", "time": 5.0},
			{"at": ["hill_citadel", 62, -62], "from": [60, 20, -50], "to": [44, 13, -38], "fov": 48.0, "time": 6.5, "say": "They come up the hill from every village, with wood on their shoulders."}],
		"beats": [
			{"do": "talk", "who": "dayika", "text": "Go to your mother by the fire", "lines": [
				["Dayika", "Your father lit this one when he was young. He burned his sleeve and told everybody it was the fashion."],
				["Dayika", "I have been quiet all my life, and I called it strength. Some of it was. Go on, Aras."]]},
			{"do": "look", "id": "newroz_fire", "thing": "fire", "at": ["hill_citadel", 62, -62], "prompt": "Light the fire", "text": "Light the Newroz fire", "lines": [
				["Aras", "Sherko's lighter. New fuel. It takes at the second try."]]},
			{"do": "talk", "who": "kamran", "text": "Kamran is standing in the light. Speak with him", "lines": [
				["Kamran", "It is a beautiful evening. Look at them. Roj is passing bread to Baran. Do you want to be the man who ends that?"],
				["Aras", "You bought the wood."],
				["Kamran", "I bought the wood, the road and the clinic. I gave them peace, Aras. All I ask for it is that nobody digs."],
				["Aras", "If peace depends on forgetting who was hurt, it isn't peace. It's silence."],
				["Kamran", "And your brother? His name is on the first page."],
				{"if": {"signature": "reveal"}, "say": [["Sherko", "It is. I will read that page out myself."]]},
				{"if": {"signature": "conceal"}, "say": [["Aras", "He knows that I hid it. He was always going to use that."]]}]},
			{"do": "ending", "who": "avin", "text": "Everyone is looking at you. Decide", "ask": {"speaker": "Aras", "text": "(The fire is high enough to read by.)", "choices": [
				{"id": "light", "text": "Tell all of it, in order, with those who agreed beside you"},
				{"id": "banner", "text": "Throw every page into the crowd"},
				{"id": "silent", "text": "Put the papers back into your coat"},
				{"id": "fire", "text": "Give Kamran to the men with the rifles"}]}},
		],
		"closing": []},
]

## How it ends. "The Light" has to have been earned (SagaRules.ending): told
## without it, the same words do the harm of "The Broken Banner".
const ENDINGS := {
	"light": {"title": "The Light", "lines": [
			[" ", "She read the names first. All forty-one. It took a long time, and nobody left."],
			["Sherko", "I signed it. I was deceived, and then I was a coward. The first is his. The second is mine."],
			["Witness", "I counted four trucks. I will say it again to anyone who asks."],
			["Kamran", "You do not know what you are breaking."], ["Soran elder", "We do. We have been living in it."]],
		"asks": "The signature told, no name printed without leave, and every page checked",
		"film": [
			{"at": ["hill_citadel", 62, -62], "from": [34, 9, -30], "to": [48, 15, -44], "fov": 48.0, "time": 6.5, "say": "There is a court. It is slow and it is dull, and that is how people know that it is a real one."},
			{"at": ["bedeng", 0, 0], "from": [50, 14, 50], "to": [36, 9, 38], "fov": 48.0, "time": 6.5, "say": "The archive gets windows. Nineteen villages come to read their letters. Sherko answers for his page, and then he goes on writing: FOUND. FOUND."},
			{"card": "The Light", "over": "What remains is what we say aloud", "say": "", "time": 5.0}]},
	"banner": {"title": "The Broken Banner", "lines": [
			["Avin", "Aras, no. There are names in there!"],
			["Baran elder", "Whose hand is this? Whose cousin?"],
			["Witness", "You said that it would be my choice."]],
		"film": [
			{"at": ["hill_citadel", 62, -62], "from": [34, 9, -30], "to": [48, 15, -44], "fov": 48.0, "time": 6.5, "say": "It was all true. By morning two houses had burned, and neither was Kamran's."},
			{"at": ["market_town", 0, 0], "from": [50, 14, 50], "to": [64, 19, 62], "fov": 48.0, "time": 6.5, "say": "He is asked some questions, and he answers with a list of the injured. The clans go home by three different roads."},
			{"card": "The Broken Banner", "over": "The truth was let go of, not told", "say": "", "time": 5.0}]},
	"silent": {"title": "The Silent Mountain", "lines": [
			["Kamran", "Thank you. You will not regret it."],
			["Avin", "I will be in the market town, Aras. For as long as I can stand it."],
			[" ", "She took his arm. She did not say anything. He had hoped that she would."]],
		"film": [
			{"at": ["old_village", 0, 0], "from": [-40, 10, 44], "to": [-54, 15, 58], "fov": 48.0, "time": 6.5, "say": "The family is together. The clinic gets a new wing. On good days, nobody thinks about it."},
			{"at": ["bedeng", 0, 0], "from": [30, 8, 34], "to": [44, 13, 48], "fov": 48.0, "time": 6.5, "say": "Once a year somebody climbs to Gundê Bêdeng and draws over the sum on the blackboard, and the answer."},
			{"card": "The Silent Mountain", "over": "It heard everything", "say": "", "time": 5.0}]},
	"fire": {"title": "The Endless Fire", "lines": [
			["Kamran", "So. In the end you are exactly as I described you."],
			["Dilan", "Aras. Aras, look at me. Not at him."],
			[" ", "He did not look."]],
		"film": [
			{"at": ["hill_citadel", 62, -62], "from": [34, 9, -30], "to": [48, 15, -44], "fov": 48.0, "time": 6.5, "say": "Nobody is ever tried for it. Kamran gets a street with his name, and the papers are used to light a stove."},
			{"at": ["high_pass", 0, 0], "from": [40, 16, 70], "to": [56, 22, 92], "fov": 48.0, "time": 6.5, "say": "Aras lives high up now. Men come and ask him where others may be found. He has begun to keep a list."},
			{"card": "The Endless Fire", "over": "It only ever asks for more wood", "say": "", "time": 5.0}]},
}

## Told, but not earned: what was left undone comes out first, and the evening
## ends as "The Broken Banner" does. flag -> [the values that undo it, lines].
const UNDONE := [
	["signature", ["conceal"], [["Kamran", "Ask him about the first page. Ask what he hid from his own friend."], ["Avin", "Trucks and fuel, Aras."], [" ", "After that, nobody listened to the rest."]]],
	["sources", ["print"], [["Old driver", "That is my name. You are reading out my name."], [" ", "The man who stood beside him moved away."]]],
	["plan", ["raw", "quiet"], [["Kamran", "Page nineteen. Have you checked it? No? I have."], ["Avin", "We never finished it. He knows that we never finished it."]]],
]

## What has been found, as the journal shows it: id -> [title, note].
const EVIDENCE := {
	"radio": ["Sherko's radio", "Three scratches on the dial. On the back: Trust the places."],
	"photograph": ["The photograph", "A village without people, and a position in the north."],
	"blackboard": ["The unfinished sum", "Somebody draws over the chalk every year."],
	"survey": ["The surveyor's marker", "Set nine days after the evacuation."],
	"ledger": ["Sherko's ledger", "Forty-one families. Beside each: found, or not yet."],
	"meeting": ["Sherko and Kamran", "A handshake, photographed."],
	"three_papers": ["The three papers", "One stamp, one day, three clans. The day was Newroz."],
	"tapes": ["The driver's tape", "Cut and put together again."],
	"voice": ["A voice in the static", "Do not come to the pass."],
	"wound": ["What Dilan told", "Sherko was shot in the spring, and hid."],
	"tape_loop": ["The loop on the pass", "I signed it. Start with that."],
	"order": ["The evacuation order", "Bêdeng, by midnight. Signed by Sherko."],
	"sale": ["The register of sales", "The string of companies ends at Kamran's trust."],
	"burnt": ["The burnt shelf", "Sherko destroyed the list of names, and wept."],
	"envelope": ["The real report", "The slope was stable. Kamran knew."],
	"nineteen": ["The unanswered letters", "Nineteen other villages."],
	"sherko": ["Sherko", "Alive. Hiding eleven families."],
	"father": ["Father's village", "He was born in Bêdeng."],
}

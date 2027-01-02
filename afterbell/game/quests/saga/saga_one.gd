class_name SagaOne
extends RefCounted
## Chapters 1 to 4 of the owner's story "What Remains" (docs/SAGA.md), as
## data: SagaRules says what a beat may hold, RojanSaga plays it. Places are
## [place of the map, metres east, metres south]. The clans, the company and
## the archive are invented, and no real event is meant. People the owner did
## not name are called by what they do (docs/CULTURE_REVIEW.md).

const CHAPTERS := [
	{"id": "road_home", "number": 1, "title": "The Road Home", "hour": 15.5,
		"summary": "Aras comes home for his father's funeral. His brother Sherko is not there.",
		"start": ["old_village", 40, 150],
		"cast": {"dayika": ["old_village", 9, 5], "neighbour": ["old_village", -8, 9], "stranger": ["old_village", 30, -22], "stranger_two": ["old_village", 33, -20]},
		"opening": [
			{"card": "The Road Home", "over": "Chapter 1", "say": "What happens when a nation remembers its heroes, but forgets the people who made them heroes?", "time": 5.5},
			{"at": ["old_village", 0, 0], "from": [90, 26, 170], "to": [60, 20, 140], "fov": 46.0, "time": 6.5, "say": "Seven years away. The road is shorter than Aras remembered, and the village is smaller."},
			{"at": ["old_village", 0, 0], "from": [-34, 7, 36], "to": [-24, 5, 30], "fov": 48.0, "time": 5.5, "say": "They buried his father this morning. He was one hour late."},
		],
		"beats": [
			{"do": "reach", "at": ["old_village", 14, 20], "near": 16.0, "text": "Go home to the Old Village"},
			{"do": "talk", "who": "neighbour", "text": "Speak with the neighbour in the square", "lines": [
				["Neighbour", "Aras? Look at you. Your father kept your chair by the window. Nobody was allowed to sit in it."],
				["Aras", "I was too late."],
				["Neighbour", "You came. People will remember that part. Go to your mother. She has fed forty guests today and has not eaten."]]},
			{"do": "talk", "who": "dayika", "text": "Speak with your mother", "lines": [
				["Dayika", "You are thin. Sit. No, sit there, in your own place."],
				["Aras", "Where is Sherko? He should have carried the coffin."],
				["Dayika", "Your brother went up to the mountain in the spring. He said two days."],
				{"speaker": "Dayika", "text": "There were men here who asked about him. I told them I am an old woman and I know nothing.", "choices": [
					{"id": "ask", "text": "What do you know, mother?", "add": {"truth": 1}, "set": {"asked_mother": true}, "then": [
						["Dayika", "I know that tea gets cold. Drink."],
						[" ", "She looked at the radio on the shelf when she said it."]]},
					{"id": "leave", "text": "Rest. I will find him", "add": {"family": 1}, "then": [
						["Dayika", "You were always the gentle one. Sherko used to say it as if it were a fault."],
						["Aras", "On the shelf, his field radio. One side of it is broken in."]]}]}]},
			{"do": "look", "id": "field_radio", "thing": "radio", "at": ["old_village", 12, 2], "prompt": "Look at the radio", "text": "Look at Sherko's radio", "evidence": "radio", "lines": [
				["Aras", "The case is cracked, but the battery is new. Somebody has kept it alive."],
				["Aras", "Three scratches on the dial, made with a nail. And on the back, in father's hand: TRUST THE PLACES."]]},
			{"do": "gather", "text": "Find father's three places in the village (%d of %d)", "marks": [
				{"id": "place_well", "thing": "stones", "at": ["old_village", -16, -10], "prompt": "Look at the old stones", "lines": [
					["Aras", "The first place. He sat us here and made us count to a hundred before a storm. There is a number cut into the stone: 94."]]},
				{"id": "place_bench", "thing": "bench", "at": ["old_village", -22, 14], "prompt": "Look under the bench", "lines": [
					["Aras", "His bench. He mended shoes here and heard everybody's troubles. Under the seat, cut with a knife: 99."]]},
				{"id": "place_lamp", "thing": "lamp", "at": ["old_village", 24, 12], "prompt": "Look at the lamp", "lines": [
					["Aras", "He lit this lamp every night Sherko was away, and never said why. On its foot: 103."]]}]},
			{"do": "radio", "at": ["old_village", 12, 2], "text": "Tune the radio to the three places", "stations": [
				{"on": 94.0, "say": "Father's voice: If you hear this, I am where nobody can ask me questions. Do not be sad for long."},
				{"on": 99.0, "say": "Father's voice: Your brother found what we left behind. It is not gold, Aras. It is names."},
				{"on": 103.0, "say": "Father's voice: They will tell you it was all long ago. Trust the places. Places do not change their story."}],
				"lines": [["Aras", "Names. What names?"], ["Neighbour", "Aras! There are men at Sherko's shed. They have a key, and it is not his."]]},
			{"do": "talk", "who": "stranger", "text": "Speak with the strangers at Sherko's shed", "lines": [
				["Stranger", "Condolences. Your brother borrowed some papers from our company. We only came to fetch them."],
				["Aras", "On the day of a funeral?"],
				{"speaker": "Stranger", "text": "Our employer has built two hospitals in this valley. He would like this to be simple. Have you found any papers?", "choices": [
					{"id": "lie", "text": "No. Nothing", "set": {"strangers": "lied"}, "then": [["Stranger", "Then you will not mind if we come again."]]},
					{"id": "firm", "text": "Leave my family's house", "add": {"family": 1}, "set": {"strangers": "warned"}, "then": [["Stranger", "Of course. Grief makes everyone brave for a week."]]},
					{"id": "who", "text": "Who is your employer?", "add": {"truth": 1}, "set": {"strangers": "asked"}, "then": [["Stranger", "A man people thank. You will too."]]}]}]},
			{"do": "look", "id": "photograph", "thing": "paper", "at": ["old_village", 34, -26], "prompt": "Search the shed", "text": "Search Sherko's shed before they come back", "evidence": "photograph", "lines": [
				["Aras", "They turned out the drawers, but they never lifted the floor mat. Nobody here would hide a thing anywhere else."],
				["Aras", "A photograph. A village I do not know: a school, a well, no people. Numbers on the back. A position, high up in the north."]]},
		],
		"closing": [
			{"at": ["old_village", 0, 0], "from": [40, 14, -50], "to": [52, 18, -66], "fov": 48.0, "time": 6.0, "say": "That night the lamp is lit again. This time Aras lights it."},
			{"card": "Trust the places", "over": "End of Chapter 1", "say": "", "time": 3.0}]},

	{"id": "empty_village", "number": 2, "title": "The Empty Village", "hour": 8.0,
		"summary": "The position in the photograph is Gundê Bêdeng, a village that is on no map any more.",
		"start": ["north_hamlet", 30, 60],
		"cast": {"shepherd": ["north_hamlet", 20, 34]},
		"opening": [
			{"card": "The Empty Village", "over": "Chapter 2", "say": "Gundê Bêdeng. The silent village.", "time": 4.5},
			{"at": ["bedeng", 0, 0], "from": [60, 22, 60], "to": [42, 14, 44], "fov": 46.0, "time": 7.0, "say": "Every house has a door frame. No house has a door."}],
		"beats": [
			{"do": "talk", "who": "shepherd", "text": "Ask the shepherd at the North Hamlet about the photograph", "lines": [
				["Shepherd", "Put that away. No, let me see it again."],
				["Shepherd", "We graze round that place, not through it. The dogs do not like it. I tell people it is the dogs."],
				["Shepherd", "Follow the slope west of here until you see walls with no roofs. If you find a blue cup there, leave it. It was my aunt's."]]},
			{"do": "reach", "at": ["bedeng", 0, 14], "near": 20.0, "text": "Find Gundê Bêdeng, west of the North Hamlet"},
			{"do": "gather", "text": "Find out what happened here (%d of %d)", "marks": [
				{"id": "blackboard", "thing": "board", "at": ["bedeng", -14, -8], "prompt": "Read the blackboard", "evidence": "blackboard", "lines": [
					["Aras", "The school. A sum is still on the board: two and two, and a question mark. Chalk does not last long in rain. Somebody has been drawing over the same lines, every year."]]},
				{"id": "blue_cup", "thing": "pot", "at": ["bedeng", 13, -10], "prompt": "Look at the table", "evidence": "", "lines": [
					["Aras", "Five plates, set for a meal. A blue cup. They thought they would be back by evening."]]},
				{"id": "survey", "thing": "peg", "at": ["bedeng", 18, 12], "prompt": "Look at the marker", "evidence": "survey", "lines": [
					["Aras", "A surveyor's marker, set in fresh cement. The number on it is a land office number. Dated nine days after the evacuation."],
					["Aras", "Nine days. They had not even finished counting who was missing."]]},
				{"id": "door_marks", "thing": "peg", "at": ["bedeng", -18, 10], "prompt": "Look at the door frame", "evidence": "", "lines": [
					["Aras", "Children's heights, cut into the frame. One name grows year by year up to my shoulder. Then nothing."]]},
				{"id": "ledger", "thing": "paper", "at": ["bedeng", 4, -18], "prompt": "Open the tin box", "evidence": "ledger", "lines": [
					["Aras", "A ledger, wrapped in oilcloth. Household, field, sheep. Forty-one families. Beside each one, in Sherko's writing: FOUND, or NOT YET."],
					["Aras", "Thirty say NOT YET."]]}]},
			{"do": "look", "id": "camp", "thing": "crate", "at": ["bedeng", 24, -20], "prompt": "Look through the camp", "text": "Look at the camp behind the last wall", "evidence": "meeting", "lines": [
				["Aras", "His blanket. Tea, still in the tin. He slept here for weeks."],
				["Aras", "Another photograph. Sherko, shaking hands with a man in a good coat. On the back only a name: Kamran."],
				{"speaker": "Aras", "text": "The hospital builder. Everybody's friend. And my brother is smiling.", "choices": [
					{"id": "trust", "text": "He had a reason", "add": {"loyalty": 1}, "set": {"doubt": false}},
					{"id": "doubt", "text": "What did you do, Sherko?", "add": {"truth": 1}, "set": {"doubt": true}}]}]},
		],
		"closing": [
			{"at": ["bedeng", -14, -8], "board": true, "fov": 46.0, "time": 10.0, "say": "Before he goes, Aras stands at the board. This time somebody answers it."},
			{"at": ["bedeng", 0, 0], "from": [-30, 9, 34], "to": [-44, 14, 48], "fov": 48.0, "time": 6.0, "say": "Two and two are one."},
			{"card": "Forty-one families", "over": "End of Chapter 2", "say": "", "time": 3.0}]},

	{"id": "blood_and_names", "number": 3, "title": "Blood and Names", "hour": 10.0,
		"summary": "Three clans, Baran, Soran and Roj, claim the empty village's fields. Each has a paper to prove it.",
		"start": ["spring_hamlet", 50, 40],
		"cast": {"roj_elder": ["spring_hamlet", 6, 8], "baran_elder": ["mill_hamlet", 5, 9], "soran_elder": ["riverside_hamlet", -5, 9]},
		"opening": [
			{"card": "Blood and Names", "over": "Chapter 3", "say": "Land is quiet. It is people who shout about it.", "time": 4.5},
			{"at": ["spring_hamlet", 0, 0], "from": [50, 18, 60], "to": [36, 12, 46], "fov": 48.0, "time": 6.0, "say": "Two shepherds have been beaten this month. Next time, somebody will bring a rifle."}],
		"beats": [
			{"do": "talk", "who": "roj_elder", "text": "Hear the Roj elder at Spring Hamlet", "lines": [
				["Roj elder", "The fields above Bêdeng are ours. My grandfather watered his mare there."],
				["Aras", "Is there a paper?"],
				["Roj elder", "There is now. A man from a company was kind enough to find it for us. Stamped and everything."]]},
			{"do": "talk", "who": "baran_elder", "text": "Hear the Baran elder at Mill Hamlet", "lines": [
				["Baran elder", "Roj has a paper? Roj cannot keep hold of a goat. We have a paper. A man from a company brought it."],
				["Aras", "The same man?"],
				["Baran elder", "He drank my tea. He asked whether we would sell, once it was settled that it is ours."]]},
			{"do": "talk", "who": "soran_elder", "text": "Hear the Soran elder at Riverside Hamlet", "lines": [
				["Soran elder", "I took in two families from Bêdeng. They slept in my barn for a winter. So now I speak for them."],
				["Aras", "Did they ask you to?"],
				["Soran elder", "They stopped asking for anything. That is how I know it is bad."],
				["Soran elder", "Yes, I have a paper too. Don't look at me like that."]]},
			{"do": "gather", "text": "Compare the three papers (%d of %d)", "marks": [
				{"id": "paper_stamp", "thing": "paper", "at": ["riverside_hamlet", 3, 12], "prompt": "Compare the stamps", "evidence": "", "lines": [
					["Aras", "Three papers, three clans, one stamp. The stamp has a crack through it, in the same place each time."]]},
				{"id": "paper_date", "thing": "paper", "at": ["riverside_hamlet", 7, 14], "prompt": "Compare the dates", "evidence": "three_papers", "lines": [
					["Aras", "All three were signed on the same day. The office was closed that day. It was Newroz."],
					["Aras", "He sold them the same quarrel three times."]]}]},
			{"do": "talk", "who": "soran_elder", "text": "Give the elders your answer at Riverside Hamlet", "lines": [
				["Soran elder", "I sent for the others. They are by my fire, looking at three different walls. What do you say to us?"],
				{"speaker": "Aras", "text": "The papers are false, all three. What do I tell them to do about the fields?", "choices": [
					{"id": "share", "text": "Hold the fields for the families of Bêdeng, together", "add": {"truth": 1, "trust": 2}, "set": {"clans": "share"}, "then": [
						["Baran elder", "And who watches that Roj does not cheat?"],
						["Aras", "You do. And Roj watches you. You are both good at it already."],
						["Soran elder", "Somebody laughed. I have waited three years to hear somebody laugh in this room."]]},
					{"id": "shame", "text": "You let a stranger turn you on each other. Shame on all of you", "add": {"truth": 1}, "set": {"clans": "shame"}, "then": [
						["Roj elder", "You are young to talk like that."],
						["Aras", "Yes. I should not have had to."],
						[" ", "They left angry. But they left in the same direction."]]},
					{"id": "soran", "text": "Soran sheltered the families. Let Soran keep the fields", "add": {"loyalty": 1}, "set": {"clans": "soran"}, "then": [
						["Baran elder", "So that is the price of a barn."],
						["Soran elder", "I wanted to win. I did not think it would feel like this."]]},
					{"id": "none", "text": "It is not for me to say", "set": {"clans": "none"}, "then": [
						["Roj elder", "Then why did you come?"],
						["Aras", "To find my brother."],
						["Roj elder", "He would have answered."]]}]}]},
			{"do": "talk", "who": "soran_elder", "text": "Ask about the families in the barn", "lines": [
				["Soran elder", "There was a woman here before you, with a tape recorder. She asked the same things, but politely."],
				["Soran elder", "Avin. She writes. You will find her in the Market Town, where everyone talks and nobody listens."]]},
		],
		"closing": [
			{"at": ["riverside_hamlet", 0, 0], "from": [40, 12, 40], "to": [56, 18, 52], "fov": 48.0, "time": 5.5, "say": "Three false papers. One true village. And somebody who gained from the quarrel."},
			{"card": "It was Newroz", "over": "End of Chapter 3", "say": "", "time": 3.0}]},

	{"id": "voices", "number": 4, "title": "Voices Without Faces", "hour": 11.0,
		"summary": "The journalist Avin has recorded the missing families for four years. Some of her tapes have been changed.",
		"start": ["market_town", -70, 40],
		"cast": {"avin": ["market_town", -14, 16], "tailor": ["market_town", 18, 14], "driver": ["market_town", 16, -16], "widow": ["market_town", -20, -12]},
		"opening": [
			{"card": "Voices Without Faces", "over": "Chapter 4", "say": "Avin never prints a name without asking twice.", "time": 4.5},
			{"at": ["market_town", 0, 0], "from": [70, 20, 60], "to": [50, 14, 46], "fov": 48.0, "time": 6.0, "say": "In the market town everybody has a story to sell. A few have one they would rather keep."}],
		"beats": [
			{"do": "talk", "who": "avin", "text": "Find Avin in the Market Town", "lines": [
				["Avin", "You walk like him. Sherko. He leaned on doorways too, as if he were about to leave."],
				["Aras", "You knew him?"],
				["Avin", "He was my best source, and my worst. He told me everything but his own part in it."],
				["Avin", "I have recordings of the evacuation. Three people, one night. Somebody has cut one of them. I can hear that it is wrong. I cannot hear which."],
				["Avin", "Ask them again, without a machine. Then tell me which tape lies."]]},
			{"do": "gather", "text": "Hear the three witnesses again (%d of %d)", "marks": [
				{"id": "say_tailor", "who": "tailor", "prompt": "Talk", "evidence": "", "lines": [
					["Tailor", "The trucks came after dark. Snow on the road. A soldier carried my sewing machine for me. He was crying, I think, or it was the snow."]]},
				{"id": "say_driver", "who": "driver", "prompt": "Talk", "evidence": "", "lines": [
					["Old driver", "I drove the second truck. Lights off, snow up to the axle. We made four journeys. We were told there would be a fifth."],
					["Old driver", "There was no fifth."]]},
				{"id": "say_widow", "who": "widow", "prompt": "Talk", "evidence": "", "lines": [
					["Widow", "They knocked, and we had as long as it takes to boil water. My husband went back for the sheep. It was so dark that I heard him go, I did not see it."]]}]},
			{"do": "puzzle", "who": "avin", "text": "Tell Avin which tape was changed", "ask": {"speaker": "Avin", "text": "Three tapes. The tailor says: snow, and a soldier who helped. The driver's tape says: a warm, clear evening, and everybody left who wanted to. The widow says: dark, and no time. Which one is false?", "choices": [
				{"id": "tailor", "text": "The tailor's tape"},
				{"id": "driver", "text": "The driver's tape", "right": true},
				{"id": "widow", "text": "The widow's tape"}]},
				"wrong": [["Avin", "Think of the weather. The three of them stood under the same sky."]],
				"evidence": "tapes",
				"lines": [["Avin", "Yes. Snow to the axle. He told me the same, and on my tape he says it was warm. They took his voice and put it together again."],
					["Avin", "That costs money. That is not somebody's cousin with a pair of scissors."]]},
			{"do": "talk", "who": "avin", "text": "Decide with Avin about the names", "lines": [
				["Avin", "If I print this now, it is my word against his hospitals. With the witnesses' names, people would have to believe it."],
				{"speaker": "Avin", "text": "They trusted me with their voices, not with their names. What would you do?", "choices": [
					{"id": "protect", "text": "Keep the names out of it", "add": {"trust": 2}, "set": {"sources": "protect"}, "then": [["Avin", "Then we go the long way. I was hoping you would say that."]]},
					{"id": "print", "text": "Print the names. People must believe it", "add": {"truth": 1, "trust": -1}, "set": {"sources": "print"}, "then": [["Avin", "I will ask each of them again first. If one says no, it is no."]]},
					{"id": "theirs", "text": "It is for them to decide, one by one", "add": {"trust": 1, "truth": 1}, "set": {"sources": "ask"}, "then": [["Avin", "One by one. That is slow, and it is right. Most right things are."]]}]}]},
			{"do": "radio", "at": ["market_town", -12, 20], "text": "Sherko's radio is making a noise. Tune it", "stations": [
				{"on": 97.5, "say": "A voice in the static: ... Aras. If the dial has three marks on it, you found them. Do not come to the pass. Do not ..."}],
				"evidence": "voice",
				"lines": [["Aras", "That is him. That is Sherko!"],
					["Avin", "Is it now, or is it a tape?"],
					["Aras", "He said my name."],
					["Avin", "So could they, with a pair of scissors. We need to find where it is sent from."],
					["Aras", "He told me not to come to the pass. When we were small, that meant come to the pass."]]},
		],
		"closing": [
			{"at": ["market_town", 0, 0], "from": [-40, 10, 50], "to": [-56, 15, 64], "fov": 48.0, "time": 5.5, "say": "The weather turns that night. On the High Pass it is already snowing."},
			{"card": "A voice in the static", "over": "End of Chapter 4", "say": "", "time": 3.0}]},
]

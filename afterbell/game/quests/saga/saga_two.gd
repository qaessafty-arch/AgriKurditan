class_name SagaTwo
extends RefCounted
## Chapters 5 to 8 of the owner's story (docs/SAGA.md): data, like SagaOne.

const CHAPTERS := [
	{"id": "man_on_the_radio", "number": 5, "title": "The Man on the Radio", "hour": 9.0, "weather": "snow",
		"summary": "Sherko's voice came from the High Pass. On the road up, a family is cut off by the snow.",
		"start": ["high_pass", -30, 190],
		"cast": {"dilan": ["high_pass", -14, 150], "father": ["high_pass", 34, 96], "child": ["high_pass", 37, 99]},
		"opening": [
			{"card": "The Man on the Radio", "over": "Chapter 5", "say": "The mountain does not hate anyone. It only does not wait.", "time": 4.5},
			{"at": ["high_pass", 0, 0], "from": [-50, 24, 190], "to": [-36, 18, 170], "fov": 48.0, "time": 6.0, "say": "By nine in the morning the road is gone."}],
		"beats": [
			{"do": "talk", "who": "dilan", "text": "Speak with the medic on the pass road", "lines": [
				["Dilan", "Stop there. You are walking on a ditch. Left. More left. Good."],
				["Dilan", "Dilan, mountain rescue. There is a family up there with a car in a drift. I have two hands and one of them is holding a map."],
				{"speaker": "Dilan", "text": "You can go on to your pass, or you can help me first.", "choices": [
					{"id": "help", "text": "The family first", "add": {"trust": 1}, "set": {"dilan": "helped"}, "then": [["Dilan", "Then take this blanket, and do not be brave. Be quick."]]},
					{"id": "pass", "text": "My brother may be up there", "set": {"dilan": "asked"}, "then": [["Dilan", "And their daughter is up there. She is six. We go past them on the way. You can carry a blanket while you worry."]]}]}]},
			{"do": "reach", "at": ["high_pass", 34, 100], "near": 10.0, "text": "Find the family in the snow"},
			{"do": "talk", "who": "father", "text": "Speak with the father", "lines": [
				["Father", "The engine stopped at midnight. I told her it was a game, who can be warm the longest."],
				["Child", "I won."],
				["Aras", "You did. Now we play who can walk to the fire. Hold on to my coat."]]},
			{"do": "guide", "who": ["father", "child"], "at": ["high_pass", -14, 150], "near": 12.0, "text": "Bring the family down to Dilan. Do not walk too fast"},
			{"do": "talk", "who": "dilan", "text": "Speak with Dilan", "lines": [
				["Dilan", "Fingers, toes, all there. Good. Drink this. You too, coat."],
				["Dilan", "You have his eyebrows. Sherko's. I took a bullet out of his side in the spring, up in the old radio room. He would not come down to a hospital."],
				["Aras", "He is hurt?"],
				["Dilan", "He was. He healed badly and complained well. He asked me one thing: if a thin young man comes and asks, tell him nothing."],
				["Aras", "And you are telling me."],
				["Dilan", "I am a medic. I treat what is in front of me."]], "evidence": "wound"},
			{"do": "look", "id": "radio_room", "thing": "generator", "at": ["high_pass", 8, 14], "prompt": "Start the generator", "text": "Find the old radio room on the pass", "lines": [
				["Aras", "Cold, but it has fuel. The last of it was poured not long ago: the funnel is still wet."]]},
			{"do": "radio", "at": ["high_pass", 12, 10], "text": "Listen to what the room was sending", "stations": [
				{"on": 91.0, "say": "Sherko's voice: ... Do not come to the pass. Do not come to the pass. Do not ..."},
				{"on": 106.5, "say": "Sherko's voice, older: If this room is found, I am where the archive has no windows. I signed it, Aras. Start with that. Do not let them be the ones who tell you."}],
				"evidence": "tape_loop",
				"lines": [["Aras", "It is a loop. He was never here to answer."], ["Dilan", "Signed what?"], ["Aras", "I do not know yet."],
					["Dilan", "You said yet. Good. Come down before it is dark."]]},
		],
		"closing": [
			{"at": ["high_pass", 0, 0], "from": [30, 14, 60], "to": [44, 20, 80], "fov": 48.0, "time": 5.5, "say": "Behind them the generator runs dry, and the voice on the pass stops."},
			{"card": "I signed it", "over": "End of Chapter 5", "say": "", "time": 3.0}]},

	{"id": "price_of_loyalty", "number": 6, "title": "The Price of Loyalty", "hour": 17.0,
		"summary": "A commander has the evacuation records. He wants something for them.",
		"start": ["valley_checkpoint", -70, 40],
		"cast": {"commander": ["valley_checkpoint", -4, 10], "avin": ["valley_checkpoint", -34, 26], "clerk": ["valley_checkpoint", 9, 4]},
		"opening": [
			{"card": "The Price of Loyalty", "over": "Chapter 6", "say": "Everyone who asks for loyalty is asking for something else as well.", "time": 4.5},
			{"at": ["valley_checkpoint", 0, 0], "from": [-60, 14, 50], "to": [-44, 10, 38], "fov": 48.0, "time": 5.5, "say": "The commander served beside Sherko for eleven years."}],
		"beats": [
			{"do": "talk", "who": "commander", "text": "Speak with the commander at the Valley Checkpoint", "lines": [
				["Commander", "Sherko's little brother. He carried me down a mountain once. I am still angry with him about it, my back was fine."],
				["Aras", "You have the records of the evacuation of Bêdeng."],
				["Commander", "I have a box. What is in a box depends on who opens it. The journalist outside, for one, opens things and does not close them."],
				["Commander", "Send her away. Alone, you may read everything. With her, I have lost the key."]]},
			{"do": "talk", "who": "avin", "text": "Speak with Avin by the road", "lines": [
				["Avin", "Let me guess. The box, but not the journalist."],
				{"speaker": "Avin", "text": "Take it, if you want it. I have been left outside of better places than this.", "choices": [
					{"id": "keep", "text": "We go in together or not at all", "add": {"trust": 2, "loyalty": 1}, "set": {"avin": "keep"}, "then": [["Avin", "That was a stupid answer. Thank you."], ["Avin", "There is a clerk in there who has not looked up once. People who do not look up have usually read something."]]},
					{"id": "leave", "text": "I need to know. I am sorry", "add": {"family": 1, "trust": -2}, "set": {"avin": "left"}, "then": [["Avin", "Then read carefully. And remember that somebody chose who may not."]]}]}]},
			{"do": "talk", "who": "commander", "if": {"avin": "left"}, "text": "Tell the commander she has gone", "lines": [["Commander", "A sensible man. Your brother was never sensible. The box is by the clerk. You have until the tea is finished."]]},
			{"do": "talk", "who": "clerk", "if": {"avin": "keep"}, "text": "Speak with the clerk who will not look up", "lines": [
				["Clerk", "I did not hear you both come in. I am going to have my tea now. I drink it slowly. The box is not locked, it never was. He only says so."]]},
			{"do": "look", "id": "order", "thing": "crate", "at": ["valley_checkpoint", 13, 8], "prompt": "Open the box", "text": "Read the evacuation records", "evidence": "order", "lines": [
				["Aras", "Lists. Trucks. Fuel. And the order itself, one page: the village of Bêdeng to be cleared by midnight. No reason given."],
				["Aras", "Signed. I know that S. He used to sign my school reports with it, so that father would not see them."],
				["Aras", "Sherko gave the order."]]},
			{"do": "talk", "who": "commander", "text": "Face the commander", "lines": [
				["Commander", "Now you know why the box was locked."],
				["Aras", "You could have told me."],
				["Commander", "He asked me not to. He said, let him have a brother a little longer."],
				["Commander", "They told him there was a landslide coming. There was a paper from an engineer. He had one night. I would have signed it too."]]},
			{"do": "talk", "who": "avin", "text": "Tell Avin what you found", "lines": [
				{"if": {"avin": "keep"}, "say": [["Avin", "You have gone white. What was in it?"]]},
				{"if": {"avin": "left"}, "say": [["Avin", "I waited. I was going to go, and then I waited. What was in it?"]]},
				{"speaker": "Aras", "text": "(The order, with my brother's name under it.)", "choices": [
					{"id": "reveal", "text": "Show her the signature", "add": {"truth": 2, "trust": 1}, "set": {"signature": "reveal"}, "then": [
						["Avin", "You could have put that in your pocket."], ["Aras", "I did. It was heavy."],
						["Avin", "Then I will write it down with the rest. Not first, and not alone. He is one name in it. There will be others."]]},
					{"id": "conceal", "text": "Only lists. Trucks and fuel", "add": {"family": 2, "trust": -1}, "set": {"signature": "conceal"}, "then": [
						["Avin", "Trucks and fuel."], ["Avin", "All right, Aras. When it is more than that, you know where I sit."]]}]}]},
		],
		"closing": [
			{"at": ["valley_checkpoint", 0, 0], "from": [-44, 8, 34], "to": [-60, 12, 46], "fov": 48.0, "time": 5.5, "say": "An engineer's paper. A landslide that never came. Aras writes down the engineer's company. He has seen it before, on a surveyor's marker."},
			{"card": "He had one night", "over": "End of Chapter 6", "say": "", "time": 3.0}]},

	{"id": "city_beneath", "number": 7, "title": "The City Beneath the City", "hour": 13.0,
		"summary": "Under the houses of the old citadel lie the land registers of three generations. Kamran's companies are in them.",
		"start": ["hill_citadel", 70, -40],
		"cast": {"keeper": ["hill_citadel", 4, 6], "kamran": ["hill_citadel", -8, 12], "avin": ["hill_citadel", 40, -30]},
		"opening": [
			{"card": "The City Beneath the City", "over": "Chapter 7", "say": "People have lived on this hill for so long that the hill is made of them.", "time": 5.0},
			{"at": ["hill_citadel", 0, 0], "from": [90, 40, -70], "to": [70, 30, -54], "fov": 46.0, "time": 6.5, "say": "House built on house. The lowest floor is the oldest, and it is where they keep the paper."}],
		"beats": [
			{"do": "talk", "who": "keeper", "text": "Speak with the keeper of the registers in the Hill Citadel", "lines": [
				["Keeper", "Mind your head, the door was made for shorter centuries."],
				["Keeper", "You may look at three books. Not four. I have to dust them again after everyone."],
				["Keeper", "A field is like a person: it has a birth, a family, and sooner or later somebody who says it was always his."]]},
			{"do": "gather", "text": "Follow the fields of Bêdeng through the registers (%d of %d)", "marks": [
				{"id": "register_old", "thing": "paper", "at": ["hill_citadel", 10, 2], "prompt": "Open the oldest register", "evidence": "", "lines": [
					["Aras", "Bêdeng. Forty-one households, common pasture. In the margin, a drawing of a goat. Clerks have always been bored."]]},
				{"id": "register_sale", "thing": "paper", "at": ["hill_citadel", 9, -8], "prompt": "Open the register of sales", "evidence": "sale", "lines": [
					["Aras", "Sold, nine days after the evacuation. The buyer is a company I do not know. It belongs to a company. That belongs to a company."],
					["Aras", "And at the end of the string, a trust that builds hospitals."]]},
				{"id": "register_burnt", "thing": "ash", "at": ["hill_citadel", -6, -9], "prompt": "Look at the burnt shelf", "evidence": "burnt", "lines": [
					["Aras", "One shelf is black. Only one. The names of the families, the ones who should have been asked. Somebody burned them on purpose."],
					["Keeper", "He wept while he did it. I thought: a thief does not weep. He left his lighter. Take it, I do not smoke."],
					["Aras", "Sherko's lighter. Father gave it to him."]]}]},
			{"do": "talk", "who": "kamran", "text": "A man in a good coat is waiting in the yard. Speak with him", "lines": [
				["Kamran", "Aras. I am sorry about your father. I was at the back, I did not want to take anybody's place."],
				["Aras", "You bought a village."],
				["Kamran", "I bought an empty one. Water runs from there to eleven others now. There is a clinic. In the year before I came, nine women died in childbirth in this valley. Last year, none. Shall I give the water back?"],
				["Aras", "Did you empty it?"],
				["Kamran", "I am a builder. I am asked where to build, and not what was there before. You will find that most people do not want to know either. They want the road to stay open."],
				{"speaker": "Kamran", "text": "I can help you find your brother. I ask only that the past be left a little time. What do you say?", "choices": [
					{"id": "refuse", "text": "You did not answer my question", "add": {"truth": 1}, "set": {"kamran": "refused"}, "then": [["Kamran", "No. I did not. You are quicker than Sherko was."]]},
					{"id": "listen", "text": "Where is my brother?", "add": {"family": 1}, "set": {"kamran": "listened"}, "then": [["Kamran", "Somewhere with no windows, I think. When you find him, tell him that I keep my promises. He will know which."]]},
					{"id": "anger", "text": "If he is dead, I will come for you", "add": {"revenge": 1}, "set": {"kamran": "threatened"}, "then": [["Kamran", "There. That is the voice I know what to do with. Good day, Aras."]]}]}]},
			{"do": "talk", "who": "avin", "text": "Tell Avin about the burnt shelf", "lines": [
				["Avin", "So he destroyed the only list. Do you see what that means? He did not only sign. He covered it."],
				["Aras", "The keeper said he wept."],
				["Avin", "People weep and do it anyway. That is most of history."],
				["Avin", "But there was the ledger. Forty-one families, in his writing. He burned the list and then he spent three years writing it again. I would like to know what happened to that man in between."]]},
		],
		"closing": [
			{"at": ["hill_citadel", 0, 0], "from": [60, 20, -44], "to": [80, 30, -60], "fov": 48.0, "time": 5.5, "say": "To understand it, you would have to have been there. On that night. In his boots."},
			{"card": "In his boots", "over": "End of Chapter 7", "say": "", "time": 3.0}]},

	{"id": "broken_oath", "number": 8, "title": "The Broken Oath", "hour": 21.0, "weather": "snow", "hero": "sherko",
		"summary": "Three years ago. Bêdeng still has roofs, and Sherko has until midnight.",
		"start": ["bedeng", 60, 60],
		"cast": {"engineer": ["bedeng", 26, 22], "teacher": ["bedeng", -12, -4], "grandmother": ["bedeng", -18, 14], "widow": ["bedeng", 13, -8], "kamran": ["bedeng", 24, -20]},
		"opening": [
			{"card": "The Broken Oath", "over": "Chapter 8", "say": "Three years earlier. You are Sherko.", "time": 4.5},
			{"at": ["bedeng", 0, 0], "from": [60, 14, 60], "to": [44, 9, 46], "fov": 48.0, "time": 6.0, "say": "He once swore, on this same road, that nobody would ever be driven from a home while he could stand."}],
		"beats": [
			{"do": "talk", "who": "engineer", "text": "Speak with the engineer", "lines": [
				["Engineer", "The whole slope is moving. I have the measurements here. By morning there may be no village."],
				["Sherko", "May be?"],
				["Engineer", "I measure mountains, commander, I do not make promises. The order needs a signature. If you wait for headquarters, you will be waiting beside a grave."],
				{"speaker": "Sherko", "text": "(The pen is cold.)", "choices": [
					{"id": "sign", "text": "Sign it", "then": [["Sherko", "Tell the drivers no lights, and no shouting. I will knock on the doors myself."]]},
					{"id": "read", "text": "Read it again first", "set": {"sherko_read": true}, "then": [["Sherko", "There is no number on this report."], ["Engineer", "There is no time for a number."], [" ", "He looked up at the slope. In the dark every slope looks as if it moves. He signed."]]}]}]},
			{"do": "gather", "text": "Knock on the doors (%d of %d)", "marks": [
				{"id": "knock_teacher", "who": "teacher", "prompt": "Knock", "evidence": "", "lines": [
					["Teacher", "Now? There is a sum on the board, they have not finished it."], ["Sherko", "They will finish it tomorrow."], ["Teacher", "Is that a promise?"], [" ", "He said yes."]]},
				{"id": "knock_widow", "who": "widow", "prompt": "Knock", "evidence": "", "lines": [
					["Woman", "The food is on the table."], ["Sherko", "Leave it. You will be home by evening."], ["Woman", "My husband went for the sheep."], ["Sherko", "I will send somebody after him."], [" ", "There was nobody left to send."]]},
				{"id": "knock_grandmother", "who": "grandmother", "prompt": "Knock", "evidence": "", "lines": [
					["Old woman", "I was carried into this house as a bride. I do not leave it on my feet."], ["Sherko", "Then I will carry you."], ["Old woman", "You are strong, my son. Pity."]]}]},
			{"do": "guide", "who": ["grandmother", "teacher"], "at": ["bedeng", 46, 46], "near": 12.0, "text": "Lead them down to the trucks"},
			{"do": "reach", "at": ["bedeng", 0, 0], "near": 10.0, "text": "Go back and wait for the fifth journey"},
			{"do": "talk", "who": "kamran", "text": "It is morning. The slope has not moved. Speak with the man by the marker", "hour": 6.5, "lines": [
				["Kamran", "Commander. You did well last night. Not one accident."],
				["Sherko", "The slope is still there."],
				["Kamran", "Thank God for that."],
				["Sherko", "Your men are putting in markers. The bread in these houses is still soft."],
				["Kamran", "Think of it like this. They will have new houses, with water. In ten years they will thank you. But if it were known that the report was mistaken, and whose name is under the order..."],
				["Kamran", "There is one shelf in the citadel. I would not ask you to do it. I only say that it exists."]]},
			{"do": "look", "id": "burn", "thing": "fire", "at": ["bedeng", 8, 6], "prompt": "Burn the list", "text": "The list of the families is in your coat", "lines": [
				[" ", "Paper burns quietly. He had expected it to make more noise."],
				[" ", "Forty-one names. He found that he still knew all of them."],
				{"speaker": "Sherko", "text": "(What did he do then?)", "choices": [
					{"id": "write", "text": "He sat down and wrote the first name again", "set": {"sherko_wrote": true}, "add": {"truth": 1}},
					{"id": "run", "text": "He went home and told nobody", "add": {"family": 1}, "then": [[" ", "For a month. Then he began to write."]]}]}]},
		],
		"closing": [
			{"at": ["bedeng", 0, 0], "from": [34, 8, 34], "to": [48, 13, 48], "fov": 48.0, "time": 6.0, "say": "Household, field, sheep. NOT YET. NOT YET. NOT YET. Three years later there are eleven that say FOUND."},
			{"card": "He still knew all of them", "over": "End of Chapter 8", "say": "", "time": 3.0}]},
]

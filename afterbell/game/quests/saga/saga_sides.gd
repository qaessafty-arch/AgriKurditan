class_name SagaSides
extends RefCounted
## The owner's twenty-four side stories (docs/SAGA.md), short and quiet.
## `after`: the chapter that has to be behind the player. Told with everyday
## things; a song, a rite or a costume is named only in general words until
## somebody who knows it has reviewed it (docs/CULTURE_REVIEW.md).

const FIRST := [
	{"id": "last_dengbej", "title": "The Last Dengbêj", "after": 1, "at": ["west_terrace", 6, 8], "giver": "Old singer",
		"summary": "A dengbêj, a singer of long stories, is losing his voice.",
		"beats": [
			{"do": "talk", "who": "giver", "text": "Speak with the old singer at West Terrace", "lines": [
				["Old singer", "Come closer. I have a small voice left, and I am saving it."],
				["Old singer", "I know songs that take a whole night. There is a friend in one of them. He is not made up. He lives at Spring Hamlet, and we have not spoken for thirty years."]]},
			{"do": "talk", "who": "friend", "as": "Old friend", "at": ["spring_hamlet", -8, 10], "text": "Find his friend at Spring Hamlet", "lines": [
				["Old friend", "Is he still singing? Then he is still leaving out the verse where he was wrong."],
				["Old friend", "Tell him to begin. I will come in at the second line, as I always did."]]},
			{"do": "talk", "who": "giver", "text": "Record the two of them at West Terrace", "with": {"friend": ["west_terrace", 9, 10]}, "lines": [
				["Old singer", "You are late."], ["Old friend", "You are flat."],
				["Aras", "They sang until the battery was empty. After that they went on without it."]]}]},
	{"id": "pomegranate_tree", "title": "The Pomegranate Tree", "after": 1, "at": ["west_terrace", -12, 6], "giver": "Elder brother",
		"summary": "Two brothers want the same orchard, and no longer speak.",
		"beats": [
			{"do": "talk", "who": "giver", "text": "Speak with the elder brother at West Terrace", "lines": [
				["Elder brother", "Father left it to me. He said it to me, by the big tree."],
				["Aras", "And your brother?"], ["Elder brother", "He says father said the same to him. By the same tree. One of us is lying, and I was there."]]},
			{"do": "look", "id": "orchard_tape", "thing": "radio", "at": ["west_terrace", -20, 20], "prompt": "Play the tape", "text": "Look in the box under the tree", "lines": [
				["Aras", "A tape. An old man's voice: I told each of them that it was his. So that for once they would have to talk to each other. If you are hearing this, they did not."]]},
			{"do": "talk", "who": "giver", "text": "Play it to the brothers", "with": {"friend": ["west_terrace", -9, 8]}, "lines": [
				["Elder brother", "That old fox."], ["Younger brother", "He even coughs in it as if he were sorry."],
				["Elder brother", "You prune. I water. We sell together. And we never tell our wives that he was right."]]}]},
	{"id": "late_letter", "title": "A Letter That Arrived Thirty Years Late", "after": 1, "at": ["market_town", 24, 6], "giver": "Shopkeeper",
		"summary": "Behind an old counter, the shopkeeper has found a letter that was never delivered.",
		"beats": [
			{"do": "talk", "who": "giver", "text": "Speak with the shopkeeper in the Market Town", "lines": [
				["Shopkeeper", "It fell behind the counter in my father's time. Thirty years. The name is still on it: she lives at South Hamlet. I cannot do it. I would have to say sorry for my father."]]},
			{"do": "talk", "who": "friend", "as": "Woman at the loom", "at": ["south_hamlet", 6, 9], "text": "Take the letter to South Hamlet", "lines": [
				["Woman at the loom", "That is his hand."],
				["Woman at the loom", "Read it to me, my eyes are busy. ... He says that the bridge is out, and he is going round by the pass, and I should keep the soup warm."],
				["Woman at the loom", "Thirty years I thought that he had left me. He was only on the way home."],
				["Woman at the loom", "Sit. There is soup."]]}]},
	{"id": "wedding", "title": "The Wedding Without Music", "after": 3, "at": ["riverside_hamlet", 12, 6], "giver": "Bride's brother",
		"summary": "A wedding is tomorrow, and the musicians are on the wrong side of a quarrel.",
		"beats": [
			{"do": "talk", "who": "giver", "text": "Speak with the bride's brother at Riverside", "lines": [
				["Bride's brother", "The drummer is Baran. The piper is Roj. Each of them says he will come if the other does not. My sister says she will marry in silence, and she means it as a threat."]]},
			{"do": "talk", "who": "friend", "as": "Drummer", "at": ["mill_hamlet", -8, 10], "text": "Speak with the drummer at Mill Hamlet", "lines": [
				["Drummer", "I have nothing against his playing. It is the face he makes while he does it."],
				["Aras", "He says the same of you."], ["Drummer", "Does he? Then he has been watching me. Good. I will come."]]},
			{"do": "talk", "who": "piper", "as": "Piper", "at": ["spring_hamlet", 12, 10], "text": "Speak with the piper at Spring Hamlet", "lines": [
				["Piper", "If I play alone, it is a funeral. Tell him I will follow his beat. Do not tell him that I said so."]]},
			{"do": "talk", "who": "giver", "text": "Go back to Riverside", "hour": 18.0, "with": {"friend": ["riverside_hamlet", 16, 10], "piper": ["riverside_hamlet", 19, 8]}, "lines": [
				["Bride's brother", "Listen to that. The whole line is dancing, hand in hand, and nobody has asked who belongs to whom."],
				["Aras", "The bride danced first. She looked as if she had won something."]]}]},
	{"id": "forgotten_school", "title": "The Forgotten School", "after": 2, "at": ["old_village", -28, -8], "giver": "Teacher",
		"summary": "The teacher is collecting what is left of the school at Gundê Bêdeng.",
		"beats": [
			{"do": "talk", "who": "giver", "text": "Speak with the teacher in the Old Village", "lines": [
				["Teacher", "I taught there for two years. I left with a coat and a piece of chalk. If anything is still there, bring it. Anything with a name on it."]]},
			{"do": "gather", "text": "Search the school at Gundê Bêdeng (%d of %d)", "marks": [
				{"id": "class_photo", "thing": "paper", "at": ["bedeng", -17, -12], "prompt": "Pick up the photograph", "lines": [["Aras", "Nineteen children, squinting. Somebody has moved, and has two heads."]]},
				{"id": "exercise_book", "thing": "paper", "at": ["bedeng", -11, -12], "prompt": "Pick up the exercise book", "lines": [["Aras", "Essay: What I will be. An engineer, so that the road does not break."]]}]},
			{"do": "talk", "who": "giver", "text": "Bring them to the teacher", "lines": [
				["Teacher", "The one with two heads drives a bus now. The engineer... I will ask. I will ask everybody."],
				["Teacher", "Sixteen addresses so far. I am going to write to them all and set homework."]]}]},
	{"id": "mountain_names", "title": "The Woman Who Named the Mountains", "after": 1, "at": ["north_hamlet", -8, 10], "giver": "Old woman",
		"summary": "She knows a name for every rock, and nobody has written them down.",
		"beats": [
			{"do": "talk", "who": "giver", "text": "Speak with the old woman at the North Hamlet", "lines": [
				["Old woman", "On your map it says: height 512. My mother called it the Sleeping Shepherd. Go and look at him, and tell me which way his head lies."]]},
			{"do": "reach", "at": ["north_hamlet", 90, 80], "near": 16.0, "text": "Look at the mountain from the slope"},
			{"do": "talk", "who": "giver", "text": "Tell her what you saw", "lines": [
				["Aras", "His head is to the west. His knee is up, as if he meant to stand."],
				["Old woman", "Then he has not moved. Good. Write it down. I will tell you the next one, and you will write that too. We have time until supper."]], "set": {"map_names": true}}]},
	{"id": "avin_story", "title": "Avin: The Story She Never Published", "after": 4, "at": ["market_town", -8, 22], "giver": "Avin",
		"summary": "In Avin's bag there is a finished article that she has never printed.",
		"beats": [
			{"do": "talk", "who": "giver", "text": "Speak with Avin in the Market Town", "lines": [
				["Avin", "My uncle drove for a company. He told us it was cement. I found the delivery notes when I was looking for something else."],
				["Avin", "He delivered the surveyor's markers, Aras. To Bêdeng. He is at Mill Hamlet. I have not visited him since."]]},
			{"do": "talk", "who": "friend", "as": "Avin's uncle", "at": ["mill_hamlet", 12, -8], "text": "Speak with her uncle at Mill Hamlet", "lines": [
				["Avin's uncle", "She knows? She has known for a year? And she came for the holidays and ate my rice?"],
				["Avin's uncle", "I asked what the markers were for. Once. Then I had a daughter at the university, and I did not ask again. Tell her to print it. With my name."]]},
			{"do": "talk", "who": "giver", "text": "Tell Avin", "lines": [
				["Avin", "With his name."],
				{"speaker": "Avin", "text": "What would you do?", "choices": [
					{"id": "print", "text": "Print it. He asked you to", "add": {"truth": 1}, "then": [["Avin", "Yes. And then I will go and eat his rice."]]},
					{"id": "visit", "text": "Visit him first", "add": {"family": 1}, "then": [["Avin", "First the rice. Then the article. He will complain about the commas."]]}]}]}]},
	{"id": "dilan_story", "title": "Dilan: The Ones We Couldn't Save", "after": 5, "at": ["lake_landing", 8, 8], "giver": "Dilan",
		"summary": "Dilan carries a watch that belonged to a patient. She never found his family.",
		"beats": [
			{"do": "talk", "who": "giver", "text": "Speak with Dilan at the Lake Landing", "lines": [
				["Dilan", "Eight steps from the helicopter. He gave me this and said a name, and I heard only half of it over the engine. Something like: riverside."]]},
			{"do": "talk", "who": "friend", "as": "Clockmaker", "at": ["riverside_hamlet", -14, 4], "text": "Ask about the watch at Riverside", "lines": [
				["Clockmaker", "I mended this. Twice. The spring was never the problem, he would not stop winding it. His mother lives by the ford. She still sets the table by this watch."]]},
			{"do": "talk", "who": "giver", "text": "Go back to Dilan", "lines": [
				["Dilan", "She asked me if he had been cold. I said no. It was true. I had given him my jacket."],
				["Dilan", "She gave me tea and she wound the watch. I think I can stop counting that one."]]}]},
]

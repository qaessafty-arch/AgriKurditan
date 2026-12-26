class_name SagaLegends
extends RefCounted
## The owner's twelve mythological arcs (docs/SAGA.md): optional dreams and
## told tales, never history. Each opens with who tells it, so nobody takes
## it for fact. Three lean on well-known works (Kawa, Mem u Zin, Dimdim), told
## in our own words; the rest are made up for this game.

const TOLD := "A legend, as it is told by the fire"
const DREAMT := "A dream"

const ALL := [
	{"id": "blacksmith", "title": "The Blacksmith's Fire", "over": TOLD, "after": 1, "about": "Kawa and the day a people stood up", "start": ["hill_citadel", 80, -80], "hour": 20.5,
		"opening": [{"at": ["hill_citadel", 0, 0], "from": [110, 40, -100], "to": [90, 32, -84], "fov": 48.0, "time": 7.0, "say": "They tell of a king whose winter did not end, and of a blacksmith, Kawa, who had already given him too many of his children."}],
		"beats": [
			{"do": "look", "id": "forge", "thing": "fire", "at": ["hill_citadel", 70, -70], "prompt": "Wake the forge", "text": "Wake the forge", "lines": [[" ", "The iron remembers what it is for before the hand does."]]},
			{"do": "gather", "text": "Carry the fire from hill to hill (%d of %d)", "marks": [
				{"id": "f1", "thing": "fire", "at": ["hill_citadel", 100, -50], "prompt": "Light the fire", "lines": [[" ", "One fire is a shepherd."]]},
				{"id": "f2", "thing": "fire", "at": ["hill_citadel", 116, -84], "prompt": "Light the fire", "lines": [[" ", "Two fires are a question."]]},
				{"id": "f3", "thing": "fire", "at": ["hill_citadel", 92, -114], "prompt": "Light the fire", "lines": [[" ", "Three are an answer. In the valley, people come out of their doors."]]}]}],
		"closing": [{"card": "And that, they say, is why there is a fire", "over": TOLD, "say": "", "time": 4.0}]},
	{"id": "lovers", "title": "The Lovers Beyond the Wall", "over": TOLD, "after": 2, "about": "After Mem u Zin: two who could not be let through one door", "start": ["old_village", -60, 70], "hour": 19.0,
		"opening": [{"at": ["old_village", 0, 0], "from": [-70, 14, 70], "to": [-54, 10, 56], "fov": 48.0, "time": 7.0, "say": "Two people met at a festival and could not forget it. Between them stood a wall, and a man who carried tales."}],
		"beats": [
			{"do": "gather", "text": "Follow the words left in the wall (%d of %d)", "marks": [
				{"id": "w1", "thing": "paper", "at": ["old_village", -52, 40], "prompt": "Read", "lines": [[" ", "She wrote: I hear you on the other side. You walk like someone who has decided."]]},
				{"id": "w2", "thing": "paper", "at": ["old_village", -60, 10], "prompt": "Read", "lines": [[" ", "He wrote: I have not decided. I only walk."]]},
				{"id": "w3", "thing": "paper", "at": ["old_village", -56, -22], "prompt": "Read", "lines": [[" ", "Then there is one page in another hand, the teller of tales: They are gone now. I had only wanted to be asked in."]]}]}],
		"closing": [{"card": "Two roses, they say, and a thorn that keeps them apart", "over": TOLD, "say": "", "time": 4.5}]},
	{"id": "gold_fortress", "title": "The Fortress of Gold", "over": TOLD, "after": 3, "about": "After the epic of Dimdim: a small fortress and a very large army", "start": ["hill_citadel", 40, 40], "hour": 17.8,
		"opening": [{"at": ["hill_citadel", 0, 0], "from": [80, 30, 70], "to": [62, 24, 56], "fov": 48.0, "time": 7.0, "say": "The singers give the lord of Dimdim a golden hand, and a fortress that could not be taken, only made thirsty."}],
		"beats": [
			{"do": "look", "id": "cistern", "thing": "stones", "at": ["hill_citadel", 8, 8], "prompt": "Look into the cistern", "text": "Go to the cistern in the fortress", "lines": [[" ", "Three days of water. He told the people: seven."]]},
			{"do": "talk", "who": "giver", "as": "Gatekeeper", "at": ["hill_citadel", -8, 8], "text": "Speak with the gatekeeper", "lines": [["Gatekeeper", "They offer us our lives for the gate."],
				{"speaker": "Gatekeeper", "text": "What do I tell them?", "choices": [{"id": "no", "text": "That the gate is not for sale", "then": [["Gatekeeper", "I told them so already. I only wanted to hear it."]]}, {"id": "children", "text": "First the children go out by the goat path", "then": [["Gatekeeper", "The song leaves that part out. I will remember it."]]}]}]}],
		"closing": [{"card": "It fell. The song did not", "over": TOLD, "say": "", "time": 4.0}]},
	{"id": "moon_shepherd", "title": "The Shepherd and the Moon", "over": TOLD, "after": 3, "about": "A tale made for this game", "start": ["pasture_hamlet", 70, 40], "hour": 23.0,
		"opening": [{"at": ["pasture_hamlet", 60, 30], "from": [30, 12, 30], "to": [20, 8, 22], "fov": 50.0, "time": 6.5, "say": "A shepherd counted his flock every night, and every night there was one too many."}],
		"beats": [
			{"do": "gather", "text": "Find the one too many (%d of %d)", "marks": [
				{"id": "m1", "thing": "stones", "at": ["pasture_hamlet", 88, 30], "prompt": "Count", "lines": [[" ", "A stone. It had been warm enough to fool the dog."]]},
				{"id": "m2", "thing": "pot", "at": ["pasture_hamlet", 104, 52], "prompt": "Look into the bowl", "lines": [[" ", "Water, and the moon in it, standing among the sheep as if it had been bought at the market."]]}]}],
		"closing": [{"card": "He never sold it. He told people it gave no wool", "over": TOLD, "say": "", "time": 4.5}]},
	{"id": "remembering_river", "title": "The River That Remembers", "over": DREAMT, "after": 4, "about": "On being made to leave", "start": ["river_crossing", -40, 40], "hour": 6.2,
		"opening": [{"at": ["river_crossing", 0, 0], "from": [-50, 12, 50], "to": [-36, 8, 38], "fov": 50.0, "time": 6.5, "say": "In the dream, everything that was carried away comes back down the river in the morning."}],
		"beats": [
			{"do": "gather", "text": "Take what the river gives back (%d of %d)", "marks": [
				{"id": "r1", "thing": "pot", "at": ["river_crossing", -26, 26], "prompt": "Pick it up", "lines": [[" ", "A blue cup, whole."]]},
				{"id": "r2", "thing": "bench", "at": ["river_crossing", -34, 8], "prompt": "Sit down", "lines": [[" ", "A chair from beside a window. Nobody is allowed to sit in it. You sit in it."]]},
				{"id": "r3", "thing": "paper", "at": ["river_crossing", -44, -12], "prompt": "Read", "lines": [[" ", "Your own name, in a child's hand, with one letter the wrong way round."]]}]}],
		"closing": [{"card": "Water has no country, and forgets nothing", "over": DREAMT, "say": "", "time": 4.0}]},
	{"id": "wind_woman", "title": "The Woman of the Wind", "over": TOLD, "after": 5, "about": "On courage", "start": ["high_pass", -20, 120], "hour": 15.0, "weather": "snow",
		"opening": [{"at": ["high_pass", 0, 0], "from": [-40, 20, 120], "to": [-28, 15, 100], "fov": 48.0, "time": 6.5, "say": "On the pass lives a woman who asks one question of everyone who crosses. Most people pretend it is only the wind."}],
		"beats": [
			{"do": "reach", "at": ["high_pass", 0, 24], "near": 12.0, "text": "Walk into the wind"},
			{"do": "talk", "who": "giver", "as": "Woman of the wind", "at": ["high_pass", 4, 14], "text": "Answer her", "lines": [
				{"speaker": "Woman of the wind", "text": "What are you afraid of?", "choices": [
					{"id": "alone", "text": "That I came too late", "then": [["Woman of the wind", "Everyone does. Come anyway."]]},
					{"id": "nothing", "text": "Nothing", "then": [["Woman of the wind", "Then I cannot help you. Go carefully."]]},
					{"id": "truth", "text": "That he did it", "then": [["Woman of the wind", "He did. You are still standing. There, that was the worst of it."]]}]}]}],
		"closing": [{"card": "The wind drops, for the length of one breath", "over": TOLD, "say": "", "time": 4.0}]},
	{"id": "empty_throne", "title": "The King's Empty Throne", "over": DREAMT, "after": 7, "about": "On power that answers to no one", "start": ["militia_stronghold", -60, 80], "hour": 12.0,
		"opening": [{"at": ["militia_stronghold", 0, 0], "from": [-70, 26, 80], "to": [-54, 20, 62], "fov": 48.0, "time": 6.5, "say": "In the dream there is a palace, and in it people bow to a chair."}],
		"beats": [
			{"do": "reach", "at": ["militia_stronghold", -14, 14], "near": 10.0, "text": "Enter the palace"},
			{"do": "look", "id": "throne", "thing": "bench", "at": ["militia_stronghold", 2, 2], "prompt": "Look at the throne", "text": "Go up to the throne", "lines": [
				{"speaker": " ", "text": "Dust, a finger deep. The king has been dead for years, and nobody dared to be the first to say so.", "choices": [
					{"id": "say", "text": "Say it aloud", "then": [[" ", "Somebody at the back laughs. Then somebody opens a window."]]},
					{"id": "bow", "text": "Bow, like the others", "then": [[" ", "The dust gets a little deeper."]]}]}]}],
		"closing": [{"card": "It was only a chair", "over": DREAMT, "say": "", "time": 3.5}]},
	{"id": "seven_lights", "title": "The Seven Mountain Lights", "over": TOLD, "after": 8, "about": "On hope", "start": ["spring_hamlet", 60, -10], "hour": 22.0,
		"opening": [{"at": ["spring_hamlet", 70, -50], "from": [40, 20, 40], "to": [30, 15, 30], "fov": 50.0, "time": 6.5, "say": "Seven sisters lived on seven hills. Each had one lamp, and one rule: if you see six, light yours."}],
		"beats": [
			{"do": "gather", "text": "Light the lamps (%d of %d)", "marks": [
				{"id": "l1", "thing": "lamp", "at": ["spring_hamlet", 72, -24], "prompt": "Light the lamp", "lines": []}, {"id": "l2", "thing": "lamp", "at": ["spring_hamlet", 86, -40], "prompt": "Light the lamp", "lines": []},
				{"id": "l3", "thing": "lamp", "at": ["spring_hamlet", 96, -60], "prompt": "Light the lamp", "lines": []}, {"id": "l4", "thing": "lamp", "at": ["spring_hamlet", 88, -82], "prompt": "Light the lamp", "lines": []},
				{"id": "l5", "thing": "lamp", "at": ["spring_hamlet", 70, -94], "prompt": "Light the lamp", "lines": []}, {"id": "l6", "thing": "lamp", "at": ["spring_hamlet", 50, -98], "prompt": "Light the lamp", "lines": []},
				{"id": "l7", "thing": "lamp", "at": ["spring_hamlet", 34, -86], "prompt": "Light the lamp", "lines": [[" ", "Nobody ever found out which sister was first. That was the point of the rule."]]}]}],
		"closing": [{"card": "If you see six, light yours", "over": TOLD, "say": "", "time": 4.0}]},
	{"id": "lone_horse", "title": "The Horse That Returned Alone", "over": TOLD, "after": 6, "about": "On loyalty", "start": ["lodge_hamlet", 50, 50], "hour": 18.0,
		"opening": [{"at": ["lodge_hamlet", 0, 0], "from": [60, 14, 60], "to": [46, 10, 48], "fov": 50.0, "time": 6.5, "say": "The horse came home without its rider. It would not eat, and it would not go into the stable. It stood and looked back."}],
		"beats": [
			{"do": "reach", "at": ["lodge_hamlet", 80, 20], "near": 14.0, "text": "Follow the hoofprints back"},
			{"do": "talk", "who": "giver", "as": "Rider", "at": ["lodge_hamlet", 92, 4], "text": "Speak with the rider", "lines": [
				["Rider", "I sent it home so that they would not worry. It seems I should have told the horse as well."], ["Rider", "Help me up. It is only the ankle, and the pride."]]}],
		"closing": [{"card": "It was given the first apple of every tree", "over": TOLD, "say": "", "time": 4.0}]},
	{"id": "name_weaver", "title": "The Weaver of Forgotten Names", "over": DREAMT, "after": 9, "about": "On who we are", "start": ["south_hamlet", 40, 40], "hour": 7.0,
		"opening": [{"at": ["south_hamlet", 0, 0], "from": [50, 14, 50], "to": [38, 10, 40], "fov": 50.0, "time": 6.5, "say": "In the dream a woman weaves, and every thread is a name that nobody says any more."}],
		"beats": [
			{"do": "talk", "who": "giver", "as": "Weaver", "at": ["south_hamlet", 10, 12], "text": "Speak with the weaver", "lines": [
				["Weaver", "I am short of one thread. Say a name for me. Somebody you have not mentioned for a long time."],
				[" ", "You say it. It is not as hard as you had thought."], ["Weaver", "There. That is the red I was looking for."]]}],
		"closing": [{"card": "The cloth is not finished. It is not meant to be", "over": DREAMT, "say": "", "time": 4.0}]},
	{"id": "dawnless_winter", "title": "The Winter Without Dawn", "over": TOLD, "after": 10, "about": "On beginning again", "start": ["north_hamlet", 40, 50], "hour": 4.0, "weather": "snow",
		"opening": [{"at": ["north_hamlet", 0, 0], "from": [50, 14, 60], "to": [38, 10, 48], "fov": 50.0, "time": 6.5, "say": "One year the sun did not come up. People grew used to it. That was the frightening part."}],
		"beats": [
			{"do": "look", "id": "cold_hearth", "thing": "ash", "at": ["north_hamlet", 16, 20], "prompt": "Blow on the ashes", "text": "Find a hearth that is not quite out", "lines": [[" ", "One spark, the size of a lentil. It is enough. It was always enough."]]},
			{"do": "look", "id": "new_fire", "thing": "fire", "at": ["north_hamlet", 24, 34], "prompt": "Light the fire", "text": "Carry it outside", "hour": 6.6, "lines": [[" ", "The sun, they say, was only waiting to be shown how."]]}],
		"closing": [{"card": "Morning", "over": TOLD, "say": "", "time": 3.5}]},
	{"id": "final_storyteller", "title": "The Final Storyteller", "over": DREAMT, "after": 12, "about": "On language, and who carries it", "start": ["old_village", 20, 40], "hour": 19.0,
		"opening": [{"at": ["old_village", 0, 0], "from": [40, 10, 44], "to": [28, 7, 32], "fov": 50.0, "time": 6.5, "say": "An old man sits down in the square to tell the last story. He looks round. There is only you."}],
		"beats": [
			{"do": "talk", "who": "giver", "as": "Storyteller", "at": ["old_village", 2, 10], "text": "Sit down with the storyteller", "lines": [
				["Storyteller", "I have forgotten how it begins."],
				{"speaker": "Storyteller", "text": "Do you know?", "choices": [
					{"id": "once", "text": "There was one, there was no one", "then": [["Storyteller", "Yes. That is how. Go on. I will listen, for once."]]},
					{"id": "road", "text": "Somebody was coming home", "then": [["Storyteller", "Ah. That one. That is a good one. Go on."]]}]}]}],
		"closing": [{"card": "Go on", "over": DREAMT, "say": "", "time": 4.0}]},
]

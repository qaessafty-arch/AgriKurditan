class_name SagaSidesTwo
extends RefCounted
## Side stories nine to twenty-four (see SagaSides).

const SECOND := [
	{"id": "sherko_story", "title": "Sherko: Before the Uniform", "after": 8, "at": ["old_village", 26, -24], "giver": "Woman with a scarf",
		"summary": "Somebody has been leaving flowers at Sherko's shed.",
		"beats": [
			{"do": "talk", "who": "giver", "text": "Speak with the woman at Sherko's shed", "lines": [
				["Woman with a scarf", "I was going to marry him. He was a carpenter then. Did you know that? He made a door that closed without a sound."],
				["Woman with a scarf", "Then there was a winter when somebody had to go, and all of them looked at their shoes. He did not. That is the whole story of his uniform."]]},
			{"do": "look", "id": "the_door", "thing": "crate", "at": ["old_village", 32, -28], "prompt": "Open the box he made", "text": "Look at what he left in the shed", "lines": [
				["Aras", "A box with a lid that closes without a sound. Two rings in it, wood, and very light."]]},
			{"do": "talk", "who": "giver", "text": "Give her the box", "lines": [
				["Woman with a scarf", "I have a husband and three boys, and I am happy. I only wanted to know if he had finished them."]]}]},
	{"id": "dayika_story", "title": "Dayika: My Mother's Silence", "after": 9, "at": ["old_village", 9, 5], "giver": "Dayika",
		"summary": "Your mother will not go north. She has never said why.",
		"beats": [
			{"do": "talk", "who": "giver", "text": "Ask your mother about the north", "lines": [
				["Dayika", "I sang when I was a girl. Did you know? At the spring, above the North Hamlet. The whole slope could hear me."],
				["Dayika", "One day men came up the road, and my mother put her hand over my mouth. They went by. After that I did not sing. Nobody told me not to."]]},
			{"do": "look", "id": "spring_stone", "thing": "stones", "at": ["north_hamlet", 30, -40], "prompt": "Fill the bottle", "text": "Bring water from the spring above the North Hamlet", "lines": [["Aras", "Cold enough to hurt. The slope is quiet. It sounds as if it were waiting."]]},
			{"do": "talk", "who": "giver", "text": "Bring it to your mother", "lines": [
				["Dayika", "It tastes the same."], [" ", "She did not sing. But that evening, over the dishes, she hummed, and stopped, and then went on."]]}]},
	{"id": "seven_fires", "title": "The Mountain of Seven Fires", "after": 2, "at": ["spring_hamlet", -14, -6], "giver": "Grandfather",
		"summary": "Seven old hearths, and a family that tells seven different stories about them.",
		"beats": [
			{"do": "talk", "who": "giver", "text": "Speak with the grandfather at Spring Hamlet", "lines": [
				["Grandfather", "Seven hearths on the slope. My sister says they were for a wedding. My cousin says a war. I say sheep. Go and look, and settle it."]]},
			{"do": "gather", "text": "Find the old hearths (%d of %d)", "marks": [
				{"id": "h1", "thing": "ash", "at": ["spring_hamlet", 70, -20], "prompt": "Look at the hearth", "lines": [["Aras", "Burnt grain. Somebody was in a hurry."]]},
				{"id": "h2", "thing": "ash", "at": ["spring_hamlet", 84, -36], "prompt": "Look at the hearth", "lines": [["Aras", "A bead of blue glass. The wedding, then?"]]},
				{"id": "h3", "thing": "ash", "at": ["spring_hamlet", 94, -56], "prompt": "Look at the hearth", "lines": [["Aras", "Nails from a soldier's boot."]]},
				{"id": "h4", "thing": "ash", "at": ["spring_hamlet", 90, -78], "prompt": "Look at the hearth", "lines": [["Aras", "Sheep bones. All right, grandfather."]]},
				{"id": "h5", "thing": "ash", "at": ["spring_hamlet", 74, -92], "prompt": "Look at the hearth", "lines": [["Aras", "Nothing. Only a very good view."]]},
				{"id": "h6", "thing": "ash", "at": ["spring_hamlet", 54, -96], "prompt": "Look at the hearth", "lines": [["Aras", "Two stones, set close together. One of them is child-sized."]]},
				{"id": "h7", "thing": "ash", "at": ["spring_hamlet", 36, -88], "prompt": "Look at the hearth", "lines": [["Aras", "From here you can see the other six. Whoever lit them wanted to be seen."]]}]},
			{"do": "talk", "who": "giver", "text": "Tell the grandfather", "lines": [
				["Aras", "It was a wedding and a war and sheep."], ["Grandfather", "Ha! Then all of us are right. Do not tell my sister."]]}]},
	{"id": "radio_station", "title": "The Empty Radio Station", "after": 5, "at": ["sniper_ridge", -30, 30], "giver": "Night listener",
		"summary": "Every night at nine, a station that was closed long ago plays the same melody.",
		"beats": [
			{"do": "talk", "who": "giver", "text": "Speak with the night listener below the ridge", "lines": [
				["Night listener", "Nine o'clock, always. My children say ghosts. I say ghosts have no batteries."]]},
			{"do": "radio", "at": ["sniper_ridge", 6, 8], "text": "Listen on the ridge at nine", "hour": 21.0, "stations": [{"on": 100.5, "say": "A melody on one string. Then a cough. Ghosts do not cough."}], "lines": [["Aras", "It is live. Somebody is sitting in there."]]},
			{"do": "talk", "who": "friend", "as": "Old technician", "at": ["sniper_ridge", 12, -6], "text": "Speak with whoever is playing", "lines": [
				["Old technician", "They closed it, but nobody told the transmitter. My wife liked this one. She is in the hospital in the town, on the third floor, and there is a radio by the bed."],
				["Aras", "At nine."], ["Old technician", "At nine. Do not tell the ministry."]]}]},
	{"id": "shepherds_compass", "title": "The Shepherd's Compass", "after": 1, "at": ["pasture_hamlet", -10, 8], "giver": "Young shepherd",
		"summary": "The flocks are leaving for the high pastures, and the old compass is lost.",
		"beats": [
			{"do": "talk", "who": "giver", "text": "Speak with the young shepherd at Pasture Hamlet", "lines": [
				["Young shepherd", "Grandfather's compass. I had it at the well above the fields. I have told him that I am cleaning it. For three days."]]},
			{"do": "look", "id": "compass", "thing": "stones", "at": ["pasture_hamlet", 60, 40], "prompt": "Look among the stones", "text": "Search the slope above the hamlet", "lines": [["Aras", "Here. The glass is broken. The needle points steadily at nothing much: it is south by a hand."]]},
			{"do": "talk", "who": "giver", "text": "Bring the compass back", "lines": [
				["Young shepherd", "It has always been wrong. He knows. He says you follow the sheep, and carry the compass so that the sheep feel respected."]]}]},
	{"id": "house_under_water", "title": "The House Under the Water", "after": 4, "at": ["lake_landing", -8, 10], "giver": "Fisherman",
		"summary": "In the dry month, a wall comes up out of the lake.",
		"beats": [
			{"do": "talk", "who": "giver", "text": "Speak with the fisherman at the landing", "lines": [
				["Fisherman", "Before the lake there was a house. When the water is low my net catches on the kitchen."]]},
			{"do": "look", "id": "sunk_box", "thing": "crate", "at": ["lake_landing", 30, 20], "prompt": "Open the wet box", "text": "Look at what the shore has given up", "lines": [["Aras", "A door key, a spoon, a tin with a wedding photograph. The faces are gone. The hands are still holding each other."]]},
			{"do": "talk", "who": "friend", "as": "Grandmother", "at": ["south_hamlet", -8, 12], "text": "Take them to the family at South Hamlet", "lines": [
				["Grandmother", "I locked that door myself. Everyone laughed. The water was already on the step."], ["Grandmother", "Give me the key. I like to know that it is locked."]]}]},
	{"id": "cave_of_echoes", "title": "The Cave of Echoes", "after": 6, "at": ["north_hamlet", 14, -12], "giver": "Boy with a torch",
		"summary": "Under the rocks above the North Hamlet, people once hid for forty days.",
		"beats": [
			{"do": "talk", "who": "giver", "text": "Speak with the boy at the North Hamlet", "lines": [
				["Boy with a torch", "If you say your name in there, it says it back. Not at once. It thinks about it first."]]},
			{"do": "gather", "text": "Look round the shelter (%d of %d)", "marks": [
				{"id": "tally", "thing": "stones", "at": ["north_hamlet", 66, -70], "prompt": "Look at the wall", "lines": [["Aras", "Lines in fives. Eight groups. Forty days, and then a drawing of a sun with far too many rays."]]},
				{"id": "small_shoe", "thing": "crate", "at": ["north_hamlet", 74, -78], "prompt": "Look in the corner", "lines": [["Aras", "Beds of moss, in a row. The smallest are furthest from the door."]]}]},
			{"do": "talk", "who": "giver", "text": "Tell the boy what you found", "lines": [
				["Boy with a torch", "My great-grandmother was the smallest. She drew the sun. She told us it was just a cave."]]}]},
	{"id": "road_nobody_maps", "title": "The Road Nobody Maps", "after": 3, "at": ["lodge_hamlet", 8, 8], "giver": "Postwoman",
		"summary": "The postwoman has letters for people whose houses are on no map.",
		"beats": [
			{"do": "talk", "who": "giver", "text": "Speak with the postwoman at the Lodge Hamlet", "lines": [
				["Postwoman", "Officially there is nobody up there. Officially I have carried eleven kilos of nobody's letters this month. My knee says: you do it."]]},
			{"do": "reach", "at": ["lodge_hamlet", 110, -60], "near": 16.0, "text": "Follow the path the map leaves out"},
			{"do": "talk", "who": "friend", "as": "Beekeeper", "at": ["lodge_hamlet", 116, -66], "text": "Hand over the letters", "lines": [
				["Beekeeper", "A letter! From my son. He asks if we have a number on the house now."], ["Beekeeper", "Tell her to write that we are the one with the bees. It has always been enough."]]}]},
	{"id": "price_of_water", "title": "The Price of Water", "after": 3, "at": ["mill_hamlet", 10, 4], "giver": "Miller",
		"summary": "Two villages, one spring, and a dry summer.",
		"beats": [
			{"do": "talk", "who": "giver", "text": "Speak with the miller", "lines": [["Miller", "Spring Hamlet has closed the channel at night. My wheel stands still. I went up there with an axe. I came back with an axe. That was the good part."]]},
			{"do": "talk", "who": "friend", "as": "Gardener", "at": ["spring_hamlet", 16, -4], "text": "Speak with the gardener at Spring Hamlet", "lines": [
				["Gardener", "At night, because that is when we water. By day he can have it all. I told him so. He was shouting at the time."],
				{"speaker": "Aras", "text": "(Two people, one spring.)", "choices": [
					{"id": "hours", "text": "Night for the gardens, day for the mill. Written down", "add": {"trust": 1}, "then": [["Gardener", "Written down, and hung on the channel. Where he can shout at it."]]},
					{"id": "tank", "text": "Build a tank together", "add": {"trust": 1}, "then": [["Gardener", "Together. With him. ... He does have the good stones."]]}]}]},
			{"do": "talk", "who": "giver", "text": "Tell the miller", "lines": [["Miller", "That is all? That is what he was shouting? I could not hear him, I was shouting."]]}]},
	{"id": "young_artist", "title": "The Young Artist", "after": 4, "at": ["market_town", 8, -22], "giver": "Young painter",
		"summary": "She paints the town's walls at night. By day the town paints over them.",
		"beats": [
			{"do": "talk", "who": "giver", "text": "Speak with the young painter", "lines": [["Young painter", "They say it is dirt. It is my street! I put everybody in it. Even the man who whitewashes. He is the best one."]]},
			{"do": "talk", "who": "friend", "as": "Man with whitewash", "at": ["market_town", 26, -10], "text": "Speak with the man who paints them over", "lines": [
				["Man with whitewash", "I am in it? Which one? ... Is that how I hold the brush?"], ["Man with whitewash", "The hall has a long wall. Nobody has told me to whitewash the inside."]]},
			{"do": "talk", "who": "giver", "text": "Tell her about the hall", "lines": [["Young painter", "The whole wall? Inside? Then it will stay. ... I have to do it all again, better."]]}]},
	{"id": "returning_family", "title": "The Returning Family", "after": 9, "at": ["riverside_hamlet", -18, -6], "giver": "Returning father",
		"summary": "They have come home. Another family has lived in the house for three years.",
		"beats": [
			{"do": "talk", "who": "giver", "text": "Speak with the returning father at Riverside", "lines": [["Returning father", "My key still turns. That is the worst of it. I opened my own door, and there was a child doing homework at my table."]]},
			{"do": "talk", "who": "friend", "as": "Mother in the house", "at": ["riverside_hamlet", -26, -12], "text": "Speak with the family in the house", "lines": [
				["Mother in the house", "We were told that it was empty. We paid. We mended the roof. Where I come from, somebody is mending my roof."],
				{"speaker": "Aras", "text": "(Both of them are right.)", "choices": [
					{"id": "both", "text": "Two houses on one yard, until yours is free again", "add": {"trust": 1}, "then": [["Mother in the house", "One yard. The children have already begun without us."]]},
					{"id": "return", "text": "The house has to go back. We will all help you move", "add": {"truth": 1}, "then": [["Mother in the house", "I know. I have known since he knocked at his own door."]]}]}]},
			{"do": "talk", "who": "giver", "text": "Speak with the returning father again", "lines": [["Returning father", "He is good at sums, that boy. I told him that the table wobbles when you press hard. He knew."]]}]},
	{"id": "old_mechanic", "title": "The Old Mechanic", "after": 5, "at": ["valley_checkpoint", -28, -12], "giver": "Mechanic",
		"summary": "Under a sheet stands the truck that carried the wounded over the pass.",
		"beats": [
			{"do": "talk", "who": "giver", "text": "Speak with the mechanic at the checkpoint", "lines": [["Mechanic", "She made sixty journeys and never once with brakes. I want her to run once more. I need a fan belt, and I am not proud."]]},
			{"do": "look", "id": "fan_belt", "thing": "crate", "at": ["market_town", 30, 20], "prompt": "Take the fan belt", "text": "Fetch a fan belt from the Market Town", "lines": [["Aras", "Wrong size by a finger. On this truck that has never mattered."]]},
			{"do": "talk", "who": "giver", "text": "Bring it to the mechanic", "lines": [["Mechanic", "Listen. There! Like an old dog that hears its name."], ["Mechanic", "There are initials scratched inside the door. Sixty journeys. I will not paint over that side."]]}]},
	{"id": "broken_bridge", "title": "The Broken Bridge", "after": 3, "at": ["river_crossing", -22, 12], "giver": "Bridge builder",
		"summary": "The footbridge is down, and each bank is waiting for the other to begin.",
		"beats": [
			{"do": "talk", "who": "giver", "text": "Speak with the bridge builder at the River Crossing", "lines": [["Bridge builder", "Half a bridge is easy. It is the other half. Go and tell the south bank that we have started."], ["Aras", "Have you?"], ["Bridge builder", "I will have, by the time you get there."]]},
			{"do": "talk", "who": "friend", "as": "Woman on the south bank", "at": ["river_crossing", 30, 40], "text": "Speak with the people on the other bank", "lines": [["Woman on the south bank", "They have started? Without us? Bring the timber! All of it!"]]},
			{"do": "talk", "who": "giver", "text": "Go back to the builder", "lines": [["Bridge builder", "They met in the middle, and it did not fit. By a hand. They have left the step in. It makes you look down, and then you look at who is coming."]]}]},
	{"id": "unclaimed_medal", "title": "The Unclaimed Medal", "after": 6, "at": ["valley_checkpoint", 14, -8], "giver": "Clerk",
		"summary": "A medal for a hero who has never come to fetch it.",
		"beats": [
			{"do": "talk", "who": "giver", "text": "Speak with the clerk at the checkpoint", "lines": [["Clerk", "For holding a bridge alone, against sixty. It has been in my drawer for nine years. He lives at Pasture Hamlet. He does not answer letters."]]},
			{"do": "talk", "who": "friend", "as": "Olive farmer", "at": ["pasture_hamlet", 14, -10], "text": "Find the hero at Pasture Hamlet", "lines": [
				["Olive farmer", "Sixty. It was six, and they were lost. I shouted that we were a hundred, and they believed me, and they went home. All seven of us went home."], ["Olive farmer", "Is there a medal for that one?"]]},
			{"do": "talk", "who": "giver", "text": "Tell the clerk", "lines": [["Clerk", "Seven went home. ... I will have to order a different form."]]}]},
	{"id": "football_field", "title": "The Children's Football Field", "after": 2, "at": ["south_hamlet", 12, -6], "giver": "Team captain",
		"summary": "Two teams, one ball, and a field with a rock in the middle.",
		"beats": [
			{"do": "talk", "who": "giver", "text": "Speak with the team captain at South Hamlet", "lines": [["Team captain", "We have eleven players if you count the goat. We play the town on market day. There is a rock where the middle should be."]]},
			{"do": "look", "id": "the_rock", "thing": "stones", "at": ["south_hamlet", 50, -30], "prompt": "Move the stones", "text": "Clear the field by the hamlet", "lines": [["Aras", "It would not move. So now it is the referee."]]},
			{"do": "talk", "who": "giver", "text": "Tell the captain", "hour": 16.0, "lines": [["Team captain", "Four all! The goat scored one. The town says it does not count. We are going to write to somebody."]]}]},
	{"id": "one_more_newroz", "title": "One More Newroz", "after": 11, "at": ["north_hamlet", 8, 14], "giver": "Old husband",
		"summary": "An old couple want to light one fire in the village they were born in.",
		"beats": [
			{"do": "talk", "who": "giver", "text": "Speak with the old couple at the North Hamlet", "with": {"friend": ["north_hamlet", 10, 15]}, "lines": [["Old husband", "She says that I will not manage the hill. I say that she will not manage without telling me so."], ["Old wife", "Gundê Bêdeng. We were married there. Will you walk behind us, in case one of us is right?"]]},
			{"do": "guide", "who": ["giver", "friend"], "at": ["bedeng", 0, 8], "near": 16.0, "text": "Walk with them to Gundê Bêdeng"},
			{"do": "look", "id": "last_fire", "thing": "fire", "at": ["bedeng", 0, 0], "prompt": "Light the fire", "text": "Light the fire at sunset", "hour": 18.3, "lines": [["Old wife", "There. That is where the door was."], ["Old husband", "You stood in it and told me that my shirt was buttoned wrong."], ["Old wife", "It is buttoned wrong now."], [" ", "The fire was small. You could see it from the North Hamlet. Then, one after another, there were others."]]}]},
]

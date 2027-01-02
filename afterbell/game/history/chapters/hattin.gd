class_name HattinChapter
extends RefCounted
## Chapter 1 of the anthology: the Horns of Hattin, 1187, lived by a young
## rider of the Mihrani, one of the Kurdish peoples in Saladin's army, from a
## camp in spring to the hill in July, and what lies there a year later. It is
## a story about water. Everybody who speaks is invented, on both sides. The
## sultan, the king and their lords are named in the archive's pages and are
## neither shown near nor quoted in play.
##
## Places: a name is a spot of HattinCamps, [name, east, south] is beside one,
## a Vector2 is a point on the land.

const CAST := {
	"behram": {"name": "Behram", "looks": ["camp87", "1", "young"]},
	"musek": {"name": "Mûsek", "looks": ["camp87", "0", "bearded"]},
	"togan": {"name": "Togan", "looks": ["camp87", "2", "adult"]},
	# the same two under arms, from July on
	"musek_mail": {"name": "Mûsek", "looks": ["horse87", "0", "bearded"]},
	"togan_mail": {"name": "Togan", "looks": ["horse87", "2", "adult"]},
	"ferec": {"name": "Ferec", "looks": ["lake87", "1", "adult"]},
	"salim": {"name": "Salim", "looks": ["lake87", "0", "elder"]},
	"yunus": {"name": "Yûnus the clerk", "looks": ["camp87", "3", "elder"]},
	"renier": {"name": "Renier", "looks": ["frank87", "2", "young"]},
	"zeyneb": {"name": "Zeyneb", "looks": ["lake87", "1", ""]},
}

const SPRING := {"dryness": 0.18, "leaves": 1.0}
const JULY := {"dryness": 1.0, "leaves": 1.0}
const SUMMER := {"dryness": 0.85, "leaves": 1.0}
const AT_CAMP := Rect2(-420, 262, 290, 176)
const AT_SPRING := Rect2(-470, -240, 210, 270)
const BY_NIGHT := Rect2(-60, 166, 190, 150)
const PLATEAU := Rect2(-70, -140, 330, 190)
const HILL := Rect2(20, -170, 250, 210)
const ARMED := ["horse87", "1", "young"]

const CAMPERS := [["camp87", 0, ["camp_fire", 2.4, 0.8], 250, "Fixing_Kneeling"], ["lake87", 3, ["mess", -3.6, 6.4], 60, "Sitting_Idle"], ["camp87", 2, ["mess", -1.0, 7.0], 340, "Sitting_Idle"], ["camp87", 3, ["lances", -1.6, 0.8], 70, "Fixing_Kneeling"], ["camp87", 0, ["ring", -6.0, 2.0], 80], ["camp87", 2, ["ring", -6.6, -0.6], 95], ["lake87", 3, ["camels", -2.0, 2.0], 60, "carry", Vector2(-290.5, 359.9), Vector2(-282.0, 359.4), Vector2(-282.0, 358.9)], ["lake87", 0, ["camels", 6.0, 6.0], 20, "Fixing_Kneeling"], ["camp87", 1, ["sultan_tent", -14.0, 4.0], 250], ["camp87", 3, ["sultan_tent", -15.4, 2.6], 60], ["camp87", 2, ["camp_edge", 4.0, -6.0], 120, "carry", Vector2(-335.0, 351.5)]]
const HORSES := [["horse", ["horse_line", -3.6, 0.4], 178, false], ["horse", ["horse_line", 3.4, 0.5], 184, true], ["horse", ["horse_line", 6.8, 0.3], 176, false], ["dog", ["camp_fire", 4.4, 2.6], 230]]
const SQUADRON := [["horse87", 0, ["line", -7.0, -6.0], 90], ["horse87", 1, ["line", -8.6, -1.0], 95], ["horse87", 3, ["line", -9.4, 5.6], 85], ["horse87", 2, ["line", -14.0, 9.0], 80, "Fixing_Kneeling"]]
const SITTING := [["frank87", 1, ["hollow", -5.0, 2.4], 40, "Sitting_Idle"], ["frank87", 0, ["hollow", -3.6, 3.6], 20, "Sitting_Idle"], ["frank87", 3, ["hollow", -6.4, 4.4], 60, "Sitting_Idle"], ["knight87", 1, ["hollow", -1.8, 4.6], 350, "Sitting_Idle"], ["frank87", 1, ["hollow", -4.6, 5.8], 10, "Sitting_Idle"], ["horse87", 0, ["hollow", -7.4, 0.6], 110], ["horse87", 3, ["hollow", 0.6, 2.0], 220]]

const STATES := {
	"muster": {"enter": [["camp_edge", -4.0, 0.0], 90], "hour": 8.2, "weather": "clear", "season": SPRING, "muster": true, "bounds": AT_CAMP, "sound": ["birds"], "fires": ["camp_fire"],
		"heard": [["hammer_wood", ["camels", 4.0, 8.0], 7.0, -14.0, 1.2], ["horse_snort", "horse_line", 11.0, -8.0, 1.0]],
		"beasts": HORSES, "horse": ["horse_line", 0.0, 1.0],
		"people": {"musek": [["horse_line", -1.2, 3.0], 150], "yunus": [["camp_edge", 6.0, 1.6], 270], "togan": [["mess", -2.2, -1.9], 60, "Sitting_Idle"], "ferec": [["mess", 2.0, -1.0], 290, "Fixing_Kneeling"], "salim": [["camels", -1.0, 0.6], 260]},
		"folk": CAMPERS},
	"evening": {"enter": [["mess", 5.0, 5.0], 230], "hour": 19.4, "weather": "clear", "season": SPRING, "muster": true, "bounds": AT_CAMP, "sound": ["insects"], "fires": ["camp_fire", ["ring", 9.0, 4.0], ["sultan_tent", -9.0, 9.0]],
		"beasts": HORSES, "horse": ["horse_line", 0.0, 1.0],
		"people": {"musek": [["mess", 0.9, -2.6], 340, "Sitting_Idle"], "togan": [["mess", -2.2, -1.9], 60, "Sitting_Idle"], "ferec": [["camp_fire", -1.3, -0.3], 90, "Fixing_Kneeling"], "salim": [["mess", -2.9, 0.2], 90, "Sitting_Idle"], "yunus": [["lances", -2.0, 2.0], 90]},
		"folk": CAMPERS},
	"turan": {"enter": [Vector2(-318, -26), 320], "hour": 13.4, "weather": "clear", "season": JULY, "bounds": AT_SPRING, "sound": ["insects"], "hosts": ["column"], "hero": ARMED, "horse": Vector2(-322, -30),
		"people": {"musek_mail": [["spring_mouth", 7.0, 11.0], 320], "togan_mail": [["spring_mouth", 9.0, 9.0], 310, "Fixing_Kneeling"]},
		"folk": [["horse87", 2, ["spring_mouth", 12.0, 14.0], 300], ["horse87", 0, ["spring_mouth", 14.0, 11.0], 310]]},
	"drink": {"enter": [["spring", 3.0, 4.0], 200], "hour": 15.0, "weather": "clear", "season": JULY, "bounds": AT_SPRING, "sound": ["insects", "stream"], "hosts": ["column"], "hero": ARMED, "horse": ["spring", 8.0, 7.0],
		"beasts": [["horse", ["spring", 11.0, 5.0], 250, true], ["horse", ["spring", 12.0, 9.0], 280, true]],
		"people": {"musek_mail": [["spring", -2.4, 1.6], 60], "togan_mail": [["spring", 1.8, 0.6], 250, "Fixing_Kneeling"]},
		"folk": [["horse87", 2, ["spring", 7.0, 2.0], 250], ["horse87", 0, ["spring", -6.0, 4.0], 90]]},
	"night": {"enter": [["night_mess", 3.0, 3.0], 220], "hour": 22.6, "weather": "clear", "season": JULY, "night": true, "franks": true, "bounds": BY_NIGHT, "sound": ["insects", "wind"], "fires": ["night_fire", ["drums", -6.0, 6.0]], "hero": ARMED,
		"heard": [["impact_wood", "drums", 1.1, -6.0, 0.45], ["horse_snort", ["night_mess", 14.0, 8.0], 13.0, -10.0, 1.0]],
		"beasts": [["horse", ["night_mess", 15.0, 7.0], 200, true], ["horse", ["night_mess", 18.0, 8.0], 190, true]],
		"people": {"musek_mail": [["night_mess", -1.0, -0.6], 60, "Sitting_Idle"], "togan_mail": [["night_edge", 1.0, 1.0], 320], "ferec": [["skins", -1.0, -0.4], 90, "Fixing_Kneeling"], "salim": [["skins", 3.0, 1.4], 250]},
		"folk": [["camp87", 0, ["drums", -1.4, 0.4], 90, "Fixing_Kneeling"], ["camp87", 2, ["drums", 0.8, -2.0], 120, "Fixing_Kneeling"], ["horse87", 1, ["night_mess", 6.0, 3.0], 250], ["lake87", 3, ["skins", -4.0, 4.0], 60, "carry", ["night_mess", -8.0, 4.0]], ["camp87", 3, ["night_mess", 2.4, -1.4], 300, "Sitting_Idle"]]},
	"fire": {"enter": [["line_back", 4.0, 3.0], 90], "hour": 9.6, "weather": "clear", "season": JULY, "burning": true, "king": true, "franks": true, "hosts": ["sultan", "king"], "bounds": PLATEAU, "sound": ["wind"], "hero": ARMED,
		"people": {"musek_mail": [["line_back", 9.0, -1.0], 90], "togan_mail": [["line", -4.0, 1.6], 90, "Fixing_Kneeling"], "ferec": [["line_back", 2.0, -4.0], 60, "Fixing_Kneeling"]},
		"folk": SQUADRON},
	"after_charge": {"enter": [["line", -4.0, 6.0], 40], "hour": 12.2, "weather": "clear", "season": JULY, "burning": true, "king": true, "hosts": ["sultan", "king"], "bounds": PLATEAU, "sound": ["wind"], "hero": ARMED,
		"people": {"musek_mail": [["line", 1.0, 3.0], 200], "togan_mail": [["line", 2.4, 4.6], 270, "Sitting_Idle"], "ferec": [["line", 3.4, 5.4], 250, "Fixing_Kneeling"]},
		"folk": SQUADRON},
	"hill": {"enter": [["slope_foot", -8.0, 0.0], 90], "hour": 14.6, "weather": "clear", "season": JULY, "burning": true, "king": true, "hosts": ["sultan"], "bounds": HILL, "sound": ["wind"], "hero": ARMED,
		"people": {"musek_mail": [["slope_foot", -3.0, 2.0], 90]},
		"folk": [["horse87", 0, ["slope_foot", -6.0, 7.0], 90], ["horse87", 3, ["slope_foot", -5.0, -6.0], 90]]},
	"silence": {"enter": [["hollow", -14.0, 2.0], 80], "hour": 17.4, "weather": "clear", "season": JULY, "fallen": true, "bounds": HILL, "sound": ["wind"], "hero": ARMED,
		"people": {"musek_mail": [["tent", -2.0, 1.0], 120], "renier": [["hollow", -2.6, 1.4], 340, "Sitting_Idle"], "ferec": [["gap", 2.0, 2.0], 90], "salim": [["gap", 3.4, 4.0], 70]},
		"folk": SITTING},
	"grave": {"enter": [["graves", 6.0, 6.0], 220], "hour": 19.2, "weather": "clear", "season": JULY, "graves": true, "bounds": Rect2(-20, -150, 120, 110), "sound": ["insects"], "hero": ARMED,
		"people": {"musek_mail": [["graves", 1.6, 0.8], 250], "ferec": [["graves", -1.8, 0.4], 90, "Fixing_Kneeling"]},
		"folk": [["horse87", 1, ["graves", -7.0, -5.0], 60], ["camp87", 0, ["graves", -8.4, -4.0], 90, "Fixing_Kneeling"]]},
	"bones": {"enter": [["slope_mid", -14.0, 4.0], 90], "hour": 9.0, "weather": "clear", "season": SUMMER, "bones": true, "graves": true, "bounds": Rect2(20, -390, 250, 440), "sound": ["birds", "wind"],
		"horse": ["slope_mid", -16.0, 7.0],
		"people": {"zeyneb": [["gap", 4.0, -1.0], 250], "salim": [["well", -3.0, 2.0], 130]},
		"folk": [["lake87", 0, ["hollow", 2.0, -8.0], 30, "Fixing_Kneeling"], ["lake87", 3, ["hollow", 4.0, -6.0], 300], ["lake87", 2, ["well", 2.6, 1.4], 220, "Fixing_Kneeling"]]},
	"later": {"enter": [["well_path", 0.0, 0.0], 10], "hour": 17.6, "weather": "clear", "season": SUMMER, "bones": true, "graves": true, "bounds": Rect2(-470, -400, 740, 780), "sound": ["birds", "stream"],
		"horse": ["well_path", 3.0, 2.0],
		"people": {"zeyneb": [["well", 3.0, 2.0], 250], "salim": [["well", -3.0, 2.0], 130]},
		"folk": [["lake87", 2, ["well", 2.6, 1.0], 220, "Fixing_Kneeling"], ["lake87", 0, ["hollow", 2.0, -8.0], 30, "Fixing_Kneeling"]]},
}

const FILMS := {
	"opening": [
		{"card": "The Horns of Hattin", "over": "May 1187, in the plain south of Damascus", "say": "", "time": 4.5},
		{"from": Vector3(-420, 104, 440), "to": Vector3(-404, 98, 426), "look": Vector3(-322, 79, 348), "fov": 50.0, "time": 7.0, "say": "They come from Mosul and from Egypt, from the Tigris and from the mountains. Each of them has brought his own bread, and each of them says that it is the only bread."},
		{"from": Vector3(-312, 82, 332), "to": Vector3(-316, 81, 333), "look": Vector3(-334, 79, 340), "fov": 44.0, "time": 5.5, "say": "With the riders of the Mihrani comes one who is here for the first time. His mother has sewn a pouch into his coat. In it is earth from their door."},
	],
	"evening": [{"card": "", "over": "The same evening", "say": "Nobody has told them yet where they are going. So everybody knows it exactly.", "time": 4.5}],
	"march": [
		{"card": "", "over": "July", "say": "In June they go over the river. On the second of July the town on the lake is burning, and its citadel is shut. The Franks' army is a day away, at a place with water.", "time": 7.0},
		{"card": "", "over": "3 July 1187", "say": "On the third it gets up, and comes.", "time": 4.0},
		{"from": Vector3(-330, 92, 10), "to": Vector3(-322, 88, 2), "look": Vector3(-214, 78, 74), "fov": 42.0, "time": 7.0, "say": "All of them, in iron, in the month of July, over a plateau on which there is one spring. They go by it without stopping."},
	],
	"drink": [{"card": "", "over": "An hour later", "say": "", "time": 2.5}],
	"night": [
		{"card": "", "over": "The night", "say": "They did not reach the lake. They are lying in the middle of the plateau, where nothing is, and round about them drums are beaten, so that they do not sleep.", "time": 7.0},
		{"from": Vector3(-96, 90, 122), "to": Vector3(-104, 88, 116), "look": Vector3(-176, 79, 66), "fov": 42.0, "time": 6.0, "say": "They have lit no fire. Whoever lights a fire gets thirsty."},
	],
	"fire": [
		{"card": "", "over": "4 July 1187", "say": "", "time": 3.5},
		{"from": Vector3(6, 98, 24), "to": Vector3(0, 95, 14), "look": Vector3(112, 84, -30), "fov": 50.0, "time": 7.0, "say": "The wind comes from the west, from behind them, and it is as hot as out of an oven. Somebody has set the thistles on fire."},
		{"from": Vector3(132, 120, 60), "to": Vector3(140, 124, 50), "look": Vector3(204, 110, -30), "fov": 46.0, "time": 6.0, "say": "Behind the smoke their foot soldiers are climbing the hill with the two horns. They do not want to come down again. On the other side one can see the lake from up there. All of it."},
	],
	"noon": [{"card": "", "over": "Noon", "say": "", "time": 2.5}],
	"hill": [
		{"card": "", "over": "In the afternoon", "say": "The king has had his tent put up on the hill. It is red, and can be seen from everywhere. As long as it stands, they stand.", "time": 6.0},
		{"from": Vector3(118, 96, -26), "to": Vector3(126, 99, -30), "look": Vector3(202, 101, -52), "fov": 44.0, "time": 5.5, "say": ""},
	],
	"tent": [
		{"from": Vector3(182, 100, -40), "to": Vector3(184, 99, -42), "look": Vector3(202, 97, -52), "fov": 46.0, "time": 5.0, "say": "Somebody has cut the ropes. Nobody afterwards knew who. It does not fall quickly. It sits down, like a camel."},
		{"card": "", "over": "", "say": "Then it is quiet. It is so quiet that they can hear the thistles burning.", "time": 5.0},
	],
	"grave": [{"card": "", "over": "Toward evening", "say": "From the hill it is half an hour to the spring. They let the horses go first.", "time": 5.0}],
	"year": [
		{"card": "", "over": "October 1187", "say": "In autumn Jerusalem opens its gates. Nobody is killed for it. Whoever can pay goes free, and many who cannot pay go free too, and many do not.", "time": 7.0},
		{"card": "", "over": "Summer 1188", "say": "A year later he rides over the plateau once more, on the way home.", "time": 4.5},
		{"from": Vector3(66, 100, -2), "to": Vector3(74, 97, -10), "look": Vector3(160, 92, -56), "fov": 48.0, "time": 6.0, "say": "One can see it from far off. At first he thinks that it is stones."},
	],
	"end": [{"card": "", "over": "", "say": "Mother. I am coming home. I have brought the pouch with me, it still has the earth in it. I have put some other earth to it. Do not ask which. They are the same colour.", "time": 9.0}],
}

const CODEX := {
	"kurds": {"title": "Kurds in this army", "kind": "documented", "text": "Saladin came from a Kurdish family from Dvin. Beside his own house there served Kurds of the Hakkari, Humaydi, Zarzari and Mihrani, each under their own commanders. They were a part of an army in which Turks were the larger part. Behram and his friends are made up."},
	"army": {"title": "Who was in the camp", "kind": "documented", "text": "The army gathered in May and June 1187 at Ashtara in the Hauran. Contingents came from Egypt, Damascus, Aleppo, Mosul, Mardin and the lands of the upper Tigris, and with them volunteers who were not paid. The camp is moved nearer here."},
	"numbers": {"title": "How many they were", "kind": "disputed", "text": "Twelve thousand riders are named for the sultan's review, and some twelve hundred knights with many thousands on foot for the other side. Historians have doubted and corrected both for a long time. No number is given in play."},
	"truce": {"title": "Why there was war again", "kind": "documented", "text": "There was a truce. In the winter of 1186 to 1187 Renaud of Châtillon, lord of Kerak, seized a large caravan in the middle of it and would not give it back, not even to his own king."},
	"lake": {"title": "People of the lake", "kind": "documented", "text": "Most of the villages of Galilee were lived in by Muslims, Christians of the East and Jews, who paid their share of the harvest to Frankish lords. What they thought of either army was hardly ever written down. Salim and Zeyneb are made up."},
	"spring": {"title": "The spring of Tur'an", "kind": "disputed", "text": "On the third of July the Franks passed the spring of Tur'an and marched on, and the sultan's men took it behind them. Whether it could have given water to an army is doubted by those who have measured it. The fight at the spring is made up."},
	"thirst": {"title": "Water and arrows", "kind": "documented", "text": "A secretary of the sultan writes that in the night seventy camels with arrows were made ready and the quivers filled. The sultan's men had the way to the lake behind them. The Franks had what they had brought along."},
	"night": {"title": "The night between", "kind": "documented", "text": "Writers of both sides tell of this night: the drums and calls on one side, the thirst on the other. That thirsty men came over to the other camp is told too. The attack on the water camels is made up."},
	"fire": {"title": "The fire", "kind": "disputed", "text": "The dry grass was set alight and the wind carried the smoke into the faces of the Franks. Most name volunteers who did it. When on that day it was, in the morning or only at the hill, is told differently."},
	"raymond": {"title": "The lord of Tiberias", "kind": "disputed", "text": "Raymond of Tripoli rode at the sultan's line with his knights, and it opened and let them through. Some of his own side called that treason afterwards. Others say that there was no way back up for him."},
	"charge": {"title": "The king's charges", "kind": "documented", "text": "A son of the sultan, who was seventeen and was there, told later that the king's knights charged down from the hill twice and drove the sultan's men back as far as his father. He had never seen his father's face so grey."},
	"tent": {"title": "The red tent", "kind": "documented", "text": "The same son told that he had cried out that they had won. His father told him to be quiet, they would not have won before that tent had fallen. While he was saying it, it fell. Then the sultan got down from his horse and wept."},
	"king": {"title": "The king and the cup", "kind": "documented", "text": "King Guy was taken prisoner on the hill. Sources name a Kurd called Dirbas as the one who took him, and a servant of the Mihrani commander Ibrahim for Renaud. The sultan gave the king cooled water to drink, which meant that he was safe. Renaud he killed with his own hand."},
	"prisoners": {"title": "What was done to the prisoners", "kind": "documented", "text": "Two days later the sultan had the captured knights of the Temple and of the Hospital killed, some two hundred of them. Lords were ransomed. Foot soldiers were sold, so many that a man could be had for very little. This too belongs to the day."},
	"water": {"title": "A cup of water", "kind": "documented", "text": "That a prisoner who has been given food or drink by his captor may not be killed is named in the reports of this day as an old custom."},
	"jerusalem": {"title": "Jerusalem", "kind": "documented", "text": "On 2 October 1187 Jerusalem surrendered by agreement. Its people could buy themselves free, and a number of poor people were let go without paying. Thousands were not, and were led away as slaves."},
	"bones": {"title": "The bones", "kind": "documented", "text": "The historian Ibn al-Athir crossed the field about a year later. He writes that he saw the bones from far off, in heaps and scattered, besides those that the rain and the animals had carried away. On the hill the sultan had a building put up. Its foundations have been found."},
	"clothes": {"title": "The clothes and arms", "kind": "invented", "text": "Mail, helmets, shields and crossbows follow finds and pictures of the twelfth and thirteenth centuries. How Kurdish riders in this army dressed is not written anywhere. Nobody here wears a cross or any other sign, although many did."},
}

const BEATS := [
	{"do": "film", "film": "opening", "state": "muster"},
	{"do": "talk", "who": "yunus", "at": ["camp_edge", 6.0, 1.6], "text": "A man with a list is standing at the edge of the camp", "page": "kurds", "lines": [
		["Yûnus the clerk", "Name. People. Horses. And whether you can write. Nobody can write. I ask it only so as not to lose hope."],
		["Behram", "Behram. Mihrani. One horse. I can write my name."],
		{"speaker": "Yûnus the clerk", "text": "Mihrani. Is that the same as Hakkari?", "choices": [
			{"id": "no", "text": "No!", "then": [["Yûnus the clerk", "I know. I ask it for the pleasure. You all shout it in the same voice."]]},
			{"id": "yes", "text": "From here, yes", "then": [["Yûnus the clerk", "You are the first who has said that. I shall not write it down. Your uncles might read it."]]}]},
		["Yûnus the clerk", "You eat at the third ring, with a Turkmen, an Egyptian and a man from the lake. Each of them will tell you that the other two cannot cook. They are all three right."]]},
	{"do": "talk", "who": "musek", "at": ["horse_line", -1.2, 3.0], "text": "Mûsek is with the horses", "lines": [
		["Mûsek", "There you are. Your mare has bitten a horse from Mosul. I told its owner that it was a greeting."],
		["Behram", "Was it?"],
		["Mûsek", "No. Listen. You will look after her before you look after yourself. If she has not drunk, you have not drunk. If she is lame, you are lame. Everything else about war you will learn by yourself, and you will wish that you had not."]]},
	{"do": "gather", "text": "See to your mare (%d of %d)", "marks": [
		{"id": "hoof", "at": ["horse_line", 1.0, 2.6], "prompt": "Look at her hoof", "lines": [["Behram", "A stone. From here to Mosul there are a hundred thousand stones, and she picks up this one."]]},
		{"id": "drink", "at": Vector2(-308.6, 361.0), "prompt": "Fill the trough", "lines": [["Behram", "Drink. Go on. Here it runs out of the ground as if it were nothing."]]},
		{"id": "hay", "at": Vector2(-312.6, 345.2), "prompt": "Take hay for her", "lines": [["Behram", "It smells of clover. At home they are cutting too now. My mother will be doing my share, and telling everybody about it."]]}]},
	{"do": "reach", "at": Vector2(-206, 398), "near": 12.0, "text": "Ride out of the camp, as far as the bend in the road", "lines": [["Behram", "All right. You may run. But only as far as the thorn bush, and then we both pretend that it was my idea."]]},
	{"do": "reach", "at": ["ring", 0.0, 1.0], "near": 9.0, "text": "Ride back to the trodden ground behind the tents", "lines": [["Mûsek", "You sit like a sack. But like a sack that has been tied on well. Get down, and take a stick. Let us see what you can do when she has thrown you off."]]},
	{"do": "fight", "at": ["ring", 0.0, 0.0], "near": 6.0, "spar": true, "with": "stick", "text": "Cross sticks with Mûsek", "fell": "You are lying on your back. Mûsek holds out his hand and is eating an onion", "hides": ["musek"],
		"tips": ["Watch his arm, not his eyes. His eyes lie", "Now he is in earnest. Wait for the blow, and turn it"], "waves": [
		[["partner", ["ring", 4.0, -1.0], "", ["camp87", "0", "bearded"]]],
		[["partner", ["ring", 4.0, 1.0], "", ["camp87", "0", "bearded"]]]], "lines": [
		["Mûsek", "Good. You were afraid, and you have waited all the same. The one who waits is the one who eats in the evening."]]},
	{"do": "film", "film": "evening", "state": "evening"},
	{"do": "fetch", "load": "firewood", "at": Vector2(-326.4, 358.0), "to": ["camp_fire", 1.5, 0.6], "prompt": "Take the wood", "prompt_to": "Put it on the fire", "text": "Ferec needs wood for the pot", "text_to": "Carry the wood to the fire", "page": "army", "lines": [
		["Ferec", "Not so close! It is supposed to cook, not to see God. In Egypt we have a wind for that. Here you have only opinions."]]},
	{"do": "gather", "text": "Sit down with the others (%d of %d)", "marks": [
		{"id": "togan", "at": ["mess", -1.3, -1.0], "prompt": "Sit by Togan", "lines": [["Togan", "I have two horses, four brothers and one cup. The horses can be stolen and the brothers can look after themselves. Nobody touches the cup."], ["Behram", "It is made of tin."], ["Togan", "My wife drank from it, when I had asked her. She drank first and then said yes. In that order. Since then I do not drink out of anything else."]]},
		{"id": "ferec", "at": ["camp_fire", -0.6, 1.0], "prompt": "Look into Ferec's pot", "lines": [["Ferec", "I am a carpenter. In Cairo I build water wheels. They asked who knows about water, and I put up my hand. Never put up your hand, boy."]]},
		{"id": "salim", "at": ["mess", -1.8, 0.9], "prompt": "Sit by the man from the lake", "page": "lake", "lines": [["Salim", "My village lies a day from here, by the hill with two horns. We give a third of the wheat to a lord who speaks no language. Before him we gave it to another."], ["Behram", "Then you are glad that we are coming."], ["Salim", "I have camels, and you pay for camels. Ask me about being glad when I have seen what is left of the wheat."]]}]},
	{"do": "talk", "who": "musek", "at": ["mess", 0.9, -2.6], "text": "Ask Mûsek what it is about", "page": "truce", "lines": [
		["Behram", "Why are we going, really?"],
		["Mûsek", "There was a truce, and in the truce a caravan, and somebody took it. And when they said to him, there is a truce, he said: then let your truce fetch it back."],
		["Togan", "And now we are the truce."],
		["Mûsek", "People had an oath, and it held for two years. I slept at home for two years. That is what it is about. Eat."]]},
	{"do": "film", "film": "march", "state": "turan"},
	{"do": "reach", "at": ["spring_mouth", 11.0, 16.0], "near": 12.0, "text": "Ride up to Mûsek and Togan, above the spring", "lines": []},
	{"do": "talk", "who": "musek_mail", "at": ["spring_mouth", 7.0, 11.0], "text": "Mûsek is looking down at the spring", "page": "spring", "lines": [
		["Mûsek", "There. That is the only water between here and the lake, and it is as wide as a door. Their army has gone by and left a few behind to fill skins."],
		["Togan", "Why did they not stop?"],
		["Mûsek", "Because somebody said: we can manage it by evening. I have buried many people who could manage it by evening."],
		["Mûsek", "We take it, and we keep it. Then there is none behind them either. Long shields, Behram. Do not hit the wood. Beat it down with all your strength, or go round it."]]},
	{"do": "fight", "at": ["spring_mouth", 2.0, 2.0], "near": 8.0, "text": "Take the spring", "fell": "Togan has you by the belt and pulls you behind a stone. There is water, he says, there, ten steps. Get up",
		"friends": [["musek_mail", ["spring_mouth", 3.0, 4.0]], ["togan_mail", ["spring_mouth", 5.0, 1.0]]], "between": 4.0, "within": 60.0,
		"tips": ["Behind the long shield he sees little. Go round him, or beat it down with a held blow", "One with a crossbow is standing by the rock. He needs long to draw it. Run then", "They have called for riders. Step to the side, and strike when he is passing"],
		"ground": [["spring_mouth", 30.0], ["spring", 20.0], ["spring", 14.0], ["spring", 9.0]], "waves": [
		[["serjeant", ["spring", 6.0, 4.0]], ["swordsman", ["spring", 3.0, 7.0]]],
		[["swordsman", ["spring", -7.0, 1.0]], ["crossbowman", ["spring", -9.0, 7.0]], ["serjeant", ["spring", -4.0, 9.0]]],
		[["charger", ["spring", 26.0, 34.0]], ["swordsman", ["spring", -14.0, 10.0]], ["serjeant", ["spring", -12.0, 4.0]]]], "lines": [
		["Togan", "It is warm. It tastes of goat. It is the best water that I have ever drunk."],
		["Mûsek", "First the horses."]]},
	{"do": "film", "film": "drink", "state": "drink"},
	{"do": "gather", "text": "Before you ride on (%d of %d)", "marks": [
		{"id": "mare", "at": ["spring", 6.4, 6.0], "prompt": "Let your mare drink", "lines": [["Behram", "Slowly. Slowly, it is not running away. All the others are running away."]]},
		{"id": "skin", "at": ["spring", 1.0, 0.9], "prompt": "Pick up the skin that is lying there", "lines": [["Behram", "Half full. He had nearly finished. It has a name on it, or a prayer. I can write my own name, and nothing else."]]},
		{"id": "look", "at": ["spring", 12.0, 12.0], "prompt": "Look after the army", "lines": [["Behram", "One can hear them. Iron on iron, like a smithy that is walking away. And above it the dust stands still. There is no wind at all."]]}]},
	{"do": "talk", "who": "togan_mail", "at": ["spring", 1.8, 0.6], "text": "Togan is filling his cup", "lines": [
		["Togan", "Here. Drink."],
		["Behram", "Out of the cup? You said that nobody touches it."],
		["Togan", "You pulled the one with the sword off me. Now you belong to the family. You will be sorry, they are all like me."]]},
	{"do": "film", "film": "night", "state": "night"},
	{"do": "talk", "who": "ferec", "at": ["skins", -1.0, -0.4], "text": "Help Ferec with the water", "page": "thirst", "lines": [
		["Ferec", "From the lake, all of it, on Salim's camels. I have counted: one skin for eight men and two horses. Whoever takes two has me to deal with, and I have a hammer."],
		["Salim", "My father said, whoever has the water has the land. He was a poor man. He had neither."]]},
	{"do": "fetch", "load": "water_skin", "at": ["skin_0", 0.0, 0.6], "to": ["night_mess", 0.8, 0.6], "prompt": "Take a full skin", "prompt_to": "Set down the skin", "text": "Carry water to the men by the fire", "text_to": "Carry the skin to Mûsek's fire", "lines": [
		["Mûsek", "Set it down gently. And do not pour so loudly. It can be heard over there."],
		["Behram", "Is that bad?"],
		["Mûsek", "I do not know. I only noticed that I did not want it."]]},
	{"do": "talk", "who": "togan_mail", "at": ["night_edge", 1.0, 1.0], "text": "Togan has the watch", "page": "night", "lines": [
		["Togan", "Listen."],
		["Behram", "They are singing."],
		["Togan", "Not any more. Now it is only one. An hour ago somebody called over in Arabic whether we would sell him water. He named a price. Then another one. Then he named his horse."],
		{"speaker": "Togan", "text": "What would you have said?", "choices": [
			{"id": "come", "text": "Come over, and drink", "then": [["Togan", "That is what I called. Two came. They have drunk and are sleeping by the camels. A third was held back by his own people. One could hear it."]]},
			{"id": "nothing", "text": "Nothing", "then": [["Togan", "I did not say anything either, at first. Then he named his daughter. Not as a price. Only so. So I called: come. Two came. Not he."]]}]},
		["Togan", "There. That was metal. That is not anybody who wants to buy."]]},
	{"do": "fight", "at": ["skins", 1.0, 3.0], "near": 9.0, "text": "Keep them from the water camels (%d of %d)", "fell": "Somebody has stepped over you. He did not even look at you. He looked at the skins. Up",
		"keep": {"at": ["skins", 0.0, 0.0], "near": 7.0, "time": 40.0, "warn": "They are at the skins", "gone": "They have cut the skins open and are lying on the ground, drinking from the sand. Drive them off"},
		"friends": [["togan_mail", ["skins", -7.0, -3.0]], ["musek_mail", ["skins", 6.0, -4.0]], [["horse87", "3", "adult"], ["skins", -6.0, 5.0]]], "between": 5.0, "within": 60.0,
		"tips": ["They do not want you. They want the water. Stand in their way", "From both sides now. Turn to whoever is nearest to the camels", "Knights, on foot. They have given their last water to the horses"], "waves": [
		[["swordsman", ["skins", -24.0, -16.0], "take"], ["serjeant", ["skins", -28.0, -8.0]], ["swordsman", ["skins", -20.0, -22.0]]],
		[["serjeant", ["skins", -30.0, 2.0]], ["swordsman", ["skins", -12.0, -28.0], "take"], ["serjeant", ["skins", -26.0, 14.0]]],
		[["knight", ["skins", -28.0, -10.0], "take"], ["swordsman", ["skins", -28.0, 8.0], "take"], ["serjeant", ["skins", -14.0, -26.0]], ["swordsman", ["skins", 8.0, -26.0]]]], "lines": [
		["Ferec", "Two skins are gone. It is all in the sand. Somebody is lying there and has his face in it."],
		["Behram", "Is he dead?"],
		["Ferec", "No. He is drinking. What shall I do?"],
		["Mûsek", "Turn round. Count the camels. And when you have counted them, he was never here."]]},
	{"do": "film", "film": "fire", "state": "fire"},
	{"do": "talk", "who": "musek_mail", "at": ["line_back", 9.0, -1.0], "text": "Mûsek is standing in front of the line", "page": "fire", "lines": [
		["Mûsek", "Look at the hill. Their foot are sitting up there and do not come down, not even for the king. And their knights are down here without foot. A glove without a hand."],
		["Behram", "Then it is over."],
		["Mûsek", "A knight who has nothing more to drink rides only once more. But that once he rides as if God were behind him. They will go for the yellow banner. We stand in front of it. That is all that I know."]]},
	{"do": "gather", "text": "Get the line ready (%d of %d)", "page": "raymond", "marks": [
		{"id": "arrows", "at": ["line", -4.2, 3.0], "prompt": "Bring Togan arrows", "lines": [["Togan", "Sixty. I shall not need more. If it takes more than sixty, I have done something wrong."]]},
		{"id": "water", "at": ["line_back", 2.4, -3.0], "prompt": "Drink with Ferec", "lines": [["Ferec", "One cup each. I have built a wheel in Cairo that lifts two thousand of these in an hour. I think about it all the time."]]},
		{"id": "smoke", "at": ["line", 6.0, 12.0], "prompt": "Look into the smoke", "lines": [["Behram", "Some of them have just ridden through, at the other end. Our people have opened the line and let them by. They did not turn round. One has lost his helmet. He was as old as my father."]]}]},
	{"do": "fight", "at": ["line", 2.0, 0.0], "near": 8.0, "page": "charge", "text": "Hold the line before the banner (%d of %d)", "fell": "The ground is shaking. That is not your heart, that is hooves. Mûsek is standing over you. Up, up",
		"keep": {"at": ["line", -14.0, 2.0], "near": 11.0, "time": 34.0, "warn": "They are through to the banner", "gone": "The banner is down, and the line is running. Turn round. Turn round and bring it back"},
		"friends": [["musek_mail", ["line", -2.0, 4.0]], ["togan_mail", ["line", -4.0, -4.0]]], "between": 5.0, "within": 56.0,
		"tips": ["Riders. Do not run from them. To the side, and strike as he goes by", "The foot behind them. And one with a crossbow, by the burning bush", "Again, and more of them. Whoever is out of the saddle is slow to get up", "The last who can still ride. They know it"], "waves": [
		[["charger", Vector2(118, -24)], ["charger", Vector2(120, -48)]],
		[["swordsman", Vector2(92, -18), "take"], ["serjeant", Vector2(96, -40)], ["crossbowman", Vector2(98, -56)]],
		[["charger", Vector2(122, -36)], ["charger", Vector2(116, -62)], ["knight", Vector2(96, -30), "take"]],
		[["charger", Vector2(124, -44)], ["knight", Vector2(98, -50), "take"], ["swordsman", Vector2(94, -14)], ["serjeant", Vector2(96, -70), "take"]]], "lines": [
		["Mûsek", "They are going back. They are going up again. Behram? Are you whole?"],
		["Behram", "I do not know. Where is Togan?"]]},
	{"do": "film", "film": "noon", "state": "after_charge"},
	{"do": "talk", "who": "togan_mail", "at": ["line", 2.4, 4.6], "text": "Togan is sitting where the line was", "lines": [
		["Togan", "Fifty nine. I have one left over. I told you so."],
		["Behram", "Ferec is fetching water. Stay awake. Tell me about your brothers."],
		["Togan", "They are all like me. Where is my cup?"],
		["Behram", "Here. Here it is. Drink."],
		["Togan", "You first. In that order."]]},
	{"do": "talk", "who": "musek_mail", "at": ["line", 1.0, 3.0], "text": "Mûsek has closed Togan's eyes", "lines": [
		["Mûsek", "Put it in your coat. She must have it back, and it must not be said that we left it lying."],
		["Behram", "I want to go up there."],
		["Mûsek", "We are all going up there. Not because you want to. Because nobody can go home as long as that tent is standing. Drink something. And then do what I have taught you, and not what you want to do now."]]},
	{"do": "film", "film": "hill", "state": "hill"},
	{"do": "fight", "at": "slope_foot", "near": 9.0, "text": "Fight your way up to the red tent", "fell": "You have slid down over the burnt grass, and your mouth is full of ash. Mûsek is waiting. He is always waiting",
		"friends": [["musek_mail", ["slope_foot", 1.0, 3.0]], [["horse87", "3", "bearded"], ["slope_foot", 1.0, -4.0]], [["horse87", "0", "adult"], ["slope_foot", -2.0, -2.0]]], "between": 3.0, "within": 60.0,
		"tips": ["Up through the burnt ground. They are behind the stones", "The crossbow is behind the old wall. Keep moving until he has shot", "Through the gap. They cannot go back any further", "That one does not give way. He has the tent behind him"],
		"ground": [["slope_foot", 40.0], [Vector2(112, -50), 18.0], [Vector2(142, -46), 15.0], ["gap", 15.0], ["tent", 14.0]], "waves": [
		[["serjeant", Vector2(108, -40)], ["swordsman", Vector2(112, -56)], ["serjeant", Vector2(116, -48)]],
		[["crossbowman", Vector2(146, -58)], ["swordsman", Vector2(134, -38)], ["serjeant", Vector2(138, -52)]],
		[["knight", Vector2(168, -60)], ["swordsman", Vector2(172, -52)], ["knight", Vector2(176, -62)]],
		[["baron", ["tent", -1.0, -3.0], "", ["knight87", "0", "bearded"]], ["swordsman", ["tent", -5.0, -7.0]]]], "lines": [
		["Mûsek", "Leave it. Leave it, Behram. He has let go of it. Look, he has let go of his sword."]]},
	{"do": "film", "film": "tent", "state": "silence"},
	{"do": "gather", "text": "Look about you (%d of %d)", "page": "tent", "marks": [
		{"id": "lake", "at": ["hollow", 18.0, 2.0], "prompt": "Look over the wall", "lines": [["Behram", "The lake. All of it. It is as blue as in a tale. They have sat here since noon and looked at it."]]},
		{"id": "helm", "at": ["tent", 1.4, 2.0], "prompt": "Look at the shield", "lines": [["Behram", "Inside, where the arm goes, somebody has scratched small lines. One for each day, I think. The last one is from yesterday."]]},
		{"id": "salim", "at": ["gap", 2.6, 3.0], "prompt": "Ask Salim why he is here", "lines": [["Salim", "That is my wheat, what is smoking there. I wanted to see who has won it."]]}]},
	{"do": "talk", "who": "renier", "at": ["hollow", -2.6, 1.4], "text": "One of the prisoners is looking at your belt", "lines": [
		["Renier", "Ma'. Ma'. Please."],
		["Behram", "He can say one word of Arabic. It is the right one."],
		["Ferec", "They are sold tomorrow. Nobody has said that they should get something to drink. Nobody has said that they should not."]]},
	{"do": "fetch", "load": "water_skin", "at": ["gap", 2.0, 0.6], "to": ["hollow", -3.0, 0.4], "prompt": "Take Ferec's skin", "prompt_to": "Fill Togan's cup for him", "text": "Get water for him", "text_to": "Bring the water to the prisoner", "page": "water", "lines": [
		["Renier", "Renier. I... Renier."],
		["Behram", "Behram."],
		["Mûsek", "Do you know what you have done? Whoever drinks from your hand, you may not harm any more."],
		["Behram", "Yes."],
		["Mûsek", "Good. I only wanted to know whether it was thirst or sense. Now give the others some too. You have begun it."]]},
	{"do": "talk", "who": "musek_mail", "at": ["tent", -2.0, 1.0], "text": "Go to Mûsek, where the tent stood", "page": "king", "lines": [
		["Mûsek", "They have the king. One of ours took him, a Kurd, they say. By tomorrow he will have been from twelve different villages."],
		["Behram", "Then we have won."],
		["Mûsek", "Yes. Down there they are singing already. Come. We have somebody to fetch."]]},
	{"do": "film", "film": "grave", "state": "grave"},
	{"do": "gather", "text": "Lay the stones (%d of %d)", "page": "prisoners", "marks": [
		{"id": "one", "at": ["graves", 0.8, -0.8], "prompt": "Lay a stone at his head", "lines": [["Mûsek", "He came from the Tigris. So lay it toward the morning, then he can see who is coming."]]},
		{"id": "two", "at": ["graves", -0.9, 1.3], "prompt": "Lay a stone at his feet", "lines": [["Ferec", "I could have made him a board. In Cairo I would have made him a board with leaves on it."]]},
		{"id": "arrow", "at": ["graves", 0.4, 1.5], "prompt": "Put down the last arrow", "lines": [["Behram", "The sixtieth. You were right. You did not need more."]]}]},
	{"do": "talk", "who": "musek_mail", "at": ["graves", 1.6, 0.8], "text": "Mûsek does not want to go yet", "page": "numbers", "lines": [
		["Mûsek", "People will tell of this day for a long time. They will tell of the king and of the tent. Nobody will tell that it was about water."],
		["Behram", "I shall."],
		["Mûsek", "You will tell it well at first. Then you will leave out the man in the sand, because children are listening. Then you will leave out the cup. Do not leave out the cup."]]},
	{"do": "film", "film": "year", "state": "bones"},
	{"do": "gather", "text": "Go over the hill (%d of %d)", "page": "bones", "marks": [
		{"id": "foot", "at": Vector2(128, -46), "prompt": "Get down and look", "lines": [["Behram", "I do not know any more whose they are. Here we stood, and here they stood. They have got mixed up."]]},
		{"id": "hand", "at": Vector2(148, -58), "prompt": "Pick up the buckle", "lines": [["Behram", "A buckle. I had one like it. Perhaps it is mine."]]},
		{"id": "tent", "at": ["tent", 0.0, 0.0], "prompt": "Stand where the tent was", "lines": [["Behram", "They are building something here, so that one remembers. They have broken stones out of the old wall for it. Somebody had built that one too, so that one remembers."]]}]},
	{"do": "talk", "who": "zeyneb", "at": ["gap", 4.0, -1.0], "text": "A girl is standing by the wall with a basket", "lines": [
		["Zeyneb", "Are you one of those who were here?"],
		["Behram", "Yes."],
		["Zeyneb", "I collect iron. The smith gives bread for it. My grandfather says that the field has never borne so much. He does not laugh when he says it."],
		["Behram", "Where can my horse drink?"],
		["Zeyneb", "Down there, in the village. There is always water. It is only just behind the hill. Did you not know that?"]]},
	{"do": "reach", "at": "well_path", "near": 9.0, "text": "Ride down to the spring of Hattin, behind the hill", "lines": []},
	{"do": "talk", "who": "salim", "at": ["well", -3.0, 2.0], "text": "Salim is sitting by the spring", "page": "jerusalem", "lines": [
		["Salim", "The Mihrani with the good mare. Are you riding home?"],
		["Behram", "To the Tigris first. I have to bring a cup back to somebody."],
		["Salim", "We have a new lord. He takes a third. But he says good day."],
		["Behram", "So near. They could have heard it, if it had been quiet."],
		["Salim", "It was not quiet."]]},
	{"do": "use", "at": ["well", 0.4, 0.4], "prompt": "Fill Togan's cup", "text": "Drink", "page": "clothes", "lines": [
		["Behram", "You first. In that order."]]},
	{"do": "film", "film": "end", "state": "later"},
]


static func make() -> HistoryChapter:
	var c := HistoryChapter.new()
	c.id = "hattin"
	c.number = 1
	c.title = "The Horns of Hattin"
	c.era = "May 1187 to summer 1188"
	c.place = "Near Hattin, west of Lake Tiberias"
	c.summary = "A young Kurdish rider comes into an army from six countries. He takes a spring, guards the water for a night, and holds a line before the hill where the king's tent stands. It is a battle about water."
	c.sources = [
		["Ibn al-Athir and Imad ad-Din on the day of Hattin, in F. Gabrieli, Arab Historians of the Crusades", "University of California Press"],
		["B. Z. Kedar, The Battle of Hattin Revisited", "deremilitari.org"],
		["The Battle of Hattin", "worldhistory.org"],
		["The role of the non-Ayyubid Kurds in the Ayyubid armies (in Persian)", "sanad.iau.ir"],
	]
	c.verification = "Built from the sources named here. No historian has read it yet."
	c.real_people = ["Saladin", "The sultan", "The king", "King Guy", "Guy of Lusignan", "Renaud of Châtillon", "Raymond of Tripoli", "Dirbas", "Ibrahim al-Mihrani", "Ibn al-Athir", "Imad ad-Din"] as Array[String]
	c.characters = CAST
	c.hero = "behram"
	c.army = "frank87"
	c.states = STATES
	c.opens = "muster"
	c.aftermath = "later"
	c.films = FILMS
	c.beats = BEATS
	c.codex = CODEX
	c.land = "res://world/history/hattin_place.gd"
	return c

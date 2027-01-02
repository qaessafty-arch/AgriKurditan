class_name KobaneChapter
extends RefCounted
## Chapter 11 of the anthology: Kobanê from September 2014 to the next spring
## but one, lived by a young baker. A town that is being shot to pieces still
## has to eat, and somebody has to get up at two in the morning.
## Everybody who speaks is invented. Those who fell and are known by name are
## in the archive's pages only, and no flag or sign of any side is shown.
##
## What was done in the villages and in June 2015 is told and not shown.
##
## Places: a name is a spot of KobaneTown or KobaneWar, [name, east, south] is
## beside one, a Vector2 is a point on the land.

const CAST := {
	"baran": {"name": "Baran", "looks": ["town91", "0", "young"]},
	"osman": {"name": "Xalê Osman", "looks": ["town91", "2", "elder"]},
	"zin": {"name": "Zîn", "looks": ["heval14", "3", ""]},
	"emine": {"name": "Dayê Emîne", "looks": ["hills66", "1", ""]},
	"nuda": {"name": "Nûda", "looks": ["town91", "1", ""]},
	"ruken": {"name": "Rûken", "looks": ["heval14", "1", ""]},
	"sores": {"name": "Şoreş", "looks": ["heval14", "2", "young"]},
	"salih": {"name": "Mam Salih", "looks": ["hills66", "0", "elder"]},
	"hemin": {"name": "Hêmin", "looks": ["peshmerga14", "0", "bearded"]},
	"yusif": {"name": "Yûsif", "looks": ["heval14", "0", "bearded"]},
}

const SEPTEMBER := {"dryness": 0.85, "leaves": 0.9}
const OCTOBER := {"dryness": 0.7, "leaves": 0.6}
const NOVEMBER := {"dryness": 0.35, "leaves": 0.3}
const JANUARY := {"dryness": 0.2, "leaves": 0.05}
const SPRING := {"dryness": 0.05, "leaves": 0.95}
const TOWN := Rect2(-124, -256, 280, 318)
const NORTH := Rect2(-124, -266, 280, 210)
const UP := Rect2(-110, 150, 300, 240)

const QUEUE := [["hills66", 1, ["counter", 1.2, 1.0], 180], ["town91", 2, ["counter", 2.0, 2.0], 180], ["town91", 0, ["counter", 2.6, 3.2], 190], ["hills66", 3, ["counter", 3.4, 4.2], 190], ["town91", 1, ["street", 14.0, 2.6], 60], ["hills66", 2, ["street", -20.0, 1.0], 90, "walk", ["street", 26.0, 1.0]]]
const ARRIVING := [["hills66", 3, ["crossing", -4.0, 2.4], 90], ["hills66", 1, ["crossing", -5.2, 1.0], 60, "Sitting_Idle"], ["hills66", 2, ["crossing", -7.4, 2.2], 110], ["hills66", 0, ["crossing", 3.4, -3.0], 250], ["town91", 3, ["crossing", 2.0, 2.6], 300], ["hills66", 1, ["street", 30.0, -1.6], 270, "carry", ["street", -24.0, -1.6]]]
const AT_FENCE := [["hills66", 1, ["fence", -4.0, 1.6], 180, "Sitting_Idle"], ["hills66", 3, ["fence", -6.0, 2.8], 160], ["town91", 2, ["fence", 3.4, 2.2], 170, "Sitting_Idle"], ["hills66", 2, ["fence", 6.0, 3.4], 190], ["town91", 1, ["fence", 9.0, 1.4], 180], ["hills66", 0, ["fence", -11.0, 2.0], 200, "Sitting_Idle"], ["town91", 3, ["border", 6.0, 3.0], 190], ["hills66", 3, ["border", -5.4, 2.0], 170], ["town91", 0, ["border", 9.0, 5.0], 200]]

const STATES := {
	"queue": {"enter": [["yard", 0.0, -1.0], 20], "hour": 6.2, "weather": "clear", "season": SEPTEMBER, "bounds": TOWN, "market": true, "sound": ["birds"],
		"beasts": [["hen", ["yard", 2.0, 1.0], 40], ["dog", ["street", -6.0, 3.0], 180]],
		"people": {"emine": [["yard", -2.4, 0.6], 70], "osman": [["bakery_front", 1.2, 0.0], 180], "salih": [["pigeons", 0.0, 1.0], 200], "nuda": [["street", 6.0, 3.0], 90], "zin": [["street", 34.0, 1.6], 270]},
		"folk": QUEUE},
	"tractors": {"enter": [["street", 16.0, 1.4], 90], "hour": 15.5, "weather": "clear", "season": SEPTEMBER, "bounds": TOWN, "sound": ["wind"], "heard": [["grenade_blast", Vector2(120, 160), 14.0, -6.0, 0.7]],
		"things": [["tractor", ["crossing", -8.0, -3.0], 80, 1.0], ["loaded_trailer", ["crossing", -13.0, -3.0], 80, 1.0], ["bundle", ["crossing", -3.0, 3.4], 30, 1.0]],
		"people": {"osman": [["counter", -1.6, 1.4], 160], "nuda": [["crossing", -2.0, 1.4], 100], "emine": [["yard", -2.4, 0.6], 70], "salih": [["pigeons", 0.0, 1.0], 200]},
		"folk": ARRIVING},
	"fence": {"enter": [["main_north", 0.0, 8.0], 180], "hour": 17.6, "weather": "clear", "season": SEPTEMBER, "bounds": NORTH, "leaving": true, "closed": false, "sound": ["wind"],
		"people": {"emine": [["main_north", -1.6, 6.0], 180], "nuda": [["main_north", 1.4, 5.4], 180], "zin": [["gate_back", 3.0, 3.0], 160]},
		"folk": AT_FENCE},
	"hill": {"enter": [["hill_path", 0.0, 0.0], 0], "hour": 16.8, "weather": "clear", "season": OCTOBER, "bounds": UP, "sound": ["wind"], "heard": [["grenade_blast", Vector2(60, 460), 9.0, -4.0, 0.7]],
		"things": [["cartridge_box", ["hill", -3.0, 3.0], 20, 1.0], ["cot", ["hill_mast", -3.0, 4.2], 70, 1.0]],
		"people": {"ruken": [["hill", 1.0, 5.0], 180], "sores": [["hill_west", 0.4, -1.4], 10], "zin": [["hill_east", 0.0, -1.2], 350]},
		"folk": [["heval14", 0, ["hill_wall", 2.4, -1.0], 0, "Fixing_Kneeling"], ["heval14", 1, ["hill_mast", 1.0, 3.0], 120]]},
	"sheets": {"enter": [["crossing", -3.0, 6.0], 0], "hour": 18.6, "weather": "cloudy", "season": OCTOBER, "bounds": TOWN, "barred": true, "sound": ["wind"], "heard": [["shot_rifle_far", Vector2(150, -40), 5.0, -5.0, 0.9], ["grenade_blast", Vector2(60, 260), 13.0, -5.0, 0.7]],
		"people": {"ruken": [["barricade", -3.0, 1.0], 90], "sores": [["barricade", -1.0, -2.6], 90], "salih": [["rope_bread", -2.0, 1.2], 60], "osman": [["bakery_front", 1.2, 0.0], 90], "zin": [["barricade_south", -1.0, 0.0], 90]},
		"folk": [["heval14", 0, ["barricade", -5.0, -3.0], 90], ["heval14", 1, ["crossing_south", -4.0, 2.0], 80, "Fixing_Kneeling"]]},
	"oven": {"enter": [["bakery_front", 3.0, -1.0], 200], "hour": 14.0, "weather": "cloudy", "season": OCTOBER, "bounds": TOWN, "ruined": true, "open": true, "cloths": true, "barred": true, "sound": ["wind"], "heard": [["shot_rifle_far", Vector2(110, -50), 6.0, -6.0, 0.9]],
		"people": {"osman": [["bakery_front", -1.4, 0.8], 160], "salih": [["pigeons", 0.0, 1.0], 200], "ruken": [["bakery_front", 4.6, -1.6], 230], "sores": [["crossing", -7.0, 2.0], 90]},
		"folk": [["heval14", 1, ["bakery_front", 6.0, -0.4], 240], ["hills66", 1, ["street", 22.0, 2.4], 200]]},
	"fired": {"enter": [["bakery", 0.6, 0.4], 0], "hour": 2.4, "weather": "clear", "season": OCTOBER, "bounds": TOWN, "ruined": true, "cloths": true, "barred": true, "baking": true, "bundle": true, "hearth": "oven", "sound": ["wind"],
		"people": {"osman": [["board", -0.6, 0.4], 90], "ruken": [["bakery_front", 2.0, 0.6], 190], "sores": [["bakery_front", 3.4, 0.0], 200], "salih": [["bakery", 2.2, -1.6], 200, "Sitting_Idle"]},
		"folk": []},
	"guests": {"enter": [["bakery_front", 1.0, -1.0], 270], "hour": 21.2, "weather": "clear", "season": NOVEMBER, "bounds": TOWN, "ruined": true, "cloths": true, "barred": true, "baking": true, "hearth": "oven", "sound": ["wind"], "fires": [["street", -18.0, 3.2]],
		"things": [["army_lorry", ["street", -24.0, -2.6], 90, 1.0], ["army_lorry", ["street", -36.0, -2.6], 90, 1.0], ["army_car", ["street", -46.0, -2.2], 90, 1.0]],
		"people": {"osman": [["board", -0.6, 0.4], 90], "hemin": [["street", -16.0, 1.4], 90], "zin": [["bakery_front", 3.0, 0.4], 200], "yusif": [["street", -19.6, 1.6], 110], "salih": [["pigeons", 0.0, 1.0], 120]},
		"folk": [["peshmerga14", 1, ["street", -20.0, 4.4], 0, "Sitting_Idle"], ["peshmerga14", 2, ["street", -16.6, 4.8], 320, "Sitting_Idle"], ["peshmerga14", 3, ["street", -28.0, 0.4], 120], ["heval14", 0, ["street", -22.0, 2.6], 60], ["peshmerga14", 0, ["street", -38.0, 0.6], 100]]},
	"gate": {"enter": [["gate_back", -2.0, 4.0], 180], "hour": 5.9, "weather": "cloudy", "season": NOVEMBER, "bounds": NORTH, "ruined": true, "sound": ["wind"], "heard": [["grenade_blast", Vector2(140, -200), 11.0, -3.0, 0.7]],
		"people": {"ruken": [["gate_back", 4.0, -1.0], 90], "sores": [["gate_wall_south", -1.2, 0.0], 90], "yusif": [["gate_wall", -1.6, 2.6], 90]},
		"folk": [["heval14", 1, ["gate_back", 1.0, 3.4], 90, "Fixing_Kneeling"]]},
	"walls": {"enter": [["crossing_south", 4.0, 2.0], 270], "hour": 9.5, "weather": "rain", "season": JANUARY, "bounds": TOWN, "ruined": true, "sound": ["rain"], "hero": ["heval14", "0", "young"], "heard": [["shot_rifle_far", Vector2(130, -40), 5.0, -4.0, 0.9]],
		"people": {"zin": [["row_west", -4.0, 2.0], 270], "hemin": [["row_west", -6.0, -1.0], 270], "yusif": [["row_west", -5.0, 4.0], 280]},
		"folk": [["heval14", 1, ["row_west", -8.0, 1.0], 270]]},
	"board": {"enter": [["school_west", 1.0, 0.6], 270], "hour": 12.6, "weather": "cloudy", "season": JANUARY, "bounds": TOWN, "ruined": true, "sound": ["wind"], "hero": ["heval14", "0", "young"],
		"people": {"zin": [["school", 2.0, 1.0], 250], "hemin": [["school_west", -0.6, 2.0], 90], "yusif": [["school_yard", 2.0, 0.0], 180]},
		"folk": []},
	"top": {"enter": [["hill_path", 0.0, 0.0], 200], "hour": 7.2, "weather": "clear", "season": JANUARY, "bounds": UP, "ruined": true, "sound": ["wind"], "hero": ["heval14", "0", "young"],
		"people": {"zin": [["hill_look", 1.6, 0.4], 180], "ruken": [["hill_mast", 2.0, 2.0], 160]},
		"folk": [["heval14", 0, ["hill", 3.0, 3.0], 20], ["peshmerga14", 1, ["hill", 6.0, 1.0], 200]]},
	"free": {"enter": [["crossing_south", 0.0, -4.0], 180], "hour": 11.0, "weather": "clear", "season": JANUARY, "bounds": TOWN, "ruined": true, "baking": true, "closed": false, "sound": ["wind"], "fires": [["crossing", -5.0, 3.0]],
		"people": {"osman": [["bakery_front", 1.2, 0.0], 180], "zin": [["crossing", -3.0, 4.0], 220], "yusif": [["crossing", -6.6, 2.0], 90], "emine": [["border", -1.2, 2.0], 0], "nuda": [["border", 1.4, 2.2], 350]},
		"folk": [["heval14", 1, ["crossing", -4.0, 1.0], 20, "Dance"], ["heval14", 0, ["crossing", -5.6, 0.6], 0, "Dance"], ["peshmerga14", 1, ["crossing", -7.2, 1.0], 340, "Dance"], ["hills66", 3, ["main_north", 2.0, 6.0], 0, "carry", ["main_north", 2.0, 44.0]], ["hills66", 1, ["main_north", -2.0, 2.0], 0]]},
	"later": {"enter": [["yard", 0.0, -1.0], 20], "hour": 6.4, "weather": "clear", "season": SPRING, "bounds": TOWN, "ruined": true, "baking": true, "market": true, "closed": false, "hearth": "oven", "sound": ["birds"],
		"beasts": [["hen", ["yard", 2.0, 1.0], 40], ["dog", ["street", -6.0, 3.0], 180]],
		"people": {"emine": [["yard", -2.4, 0.6], 70], "osman": [["bakery_front", 2.6, 0.0], 180], "nuda": [["bakery", 1.6, -1.2], 190], "zin": [["row_west", -2.0, 0.0], 270]},
		"folk": [["hills66", 1, ["bakery_front", -0.6, 0.4], 0], ["town91", 2, ["bakery_front", -1.0, -1.0], 0], ["town91", 0, ["bakery_front", -0.2, -2.2], 0], ["hills66", 3, ["street", 24.0, 1.0], 270, "walk", ["street", -20.0, 1.0]], ["town91", 2, ["crossing", 4.0, 3.0], 120, "Fixing_Kneeling"], ["town91", 0, ["crossing_south", 3.0, -3.0], 90, "Fixing_Kneeling"]]},
}

const FILMS := {
	"opening": [
		{"card": "Kobanê", "over": "15 September 2014", "say": "", "time": 4.5},
		{"from": Vector3(-170, 92, -36), "to": Vector3(-146, 84, -60), "look": Vector3(-20, 54, -140), "fov": 48.0, "time": 7.0, "say": "A railway was built here a hundred years ago. South of the rails a town grew. Then somebody drew a border along the rails, and the town had a fence for its northern wall."},
		{"from": Vector3(-44, 60, -142), "to": Vector3(-38, 58, -146), "look": Vector3(-18, 54, -160), "fov": 50.0, "time": 6.0, "say": "For two years there has been war all round it. In the morning there is bread."},
	],
	"villages": [
		{"card": "", "over": "19 September", "say": "They come from three sides, with tanks that they have taken from two armies. In four days they take the villages, one after the other.", "time": 6.5},
		{"from": Vector3(60, 66, -130), "to": Vector3(48, 62, -136), "look": Vector3(8, 53, -150), "fov": 50.0, "time": 6.0, "say": "Whoever has a tractor is on it. Whoever has none is walking beside one."},
	],
	"north": [
		{"card": "", "over": "The same evening", "say": "", "time": 2.5},
		{"from": Vector3(-44, 62, -226), "to": Vector3(-32, 59, -234), "look": Vector3(8, 53.5, -258), "fov": 50.0, "time": 7.0, "say": "The whole plain is standing at the fence. In three days a hundred thousand people go through it. What they came with stays on this side, mile after mile: tractors, sheep, sewing machines."},
	],
	"october": [
		{"card": "", "over": "4 October", "say": "The town has emptied. Those who stayed can be counted. He bakes at the big bakery at night, and by day he carries bread to where the others are lying.", "time": 7.0},
		{"from": Vector3(96, 112, 250), "to": Vector3(84, 108, 262), "look": Vector3(44, 97, 300), "fov": 50.0, "time": 6.0, "say": "There is one hill. Whoever is on top of it can look into every yard."},
	],
	"lost": [
		{"card": "", "over": "6 October", "say": "They held it that evening, and the next day. Then they had to go down. From now on somebody up there was looking into every yard.", "time": 7.0},
		{"from": Vector3(8, 64, -24), "to": Vector3(12, 60, -34), "look": Vector3(60, 53, -50), "fov": 50.0, "time": 6.0, "say": "In the evening they were in the eastern streets. In the capitals of the world it was said that the town would fall tonight or tomorrow."},
	],
	"shell": [
		{"card": "", "over": "The middle of October", "say": "It did not fall on that night. Nor on the next. It fell to pieces, one house after the other, but it did not fall.", "time": 6.5},
		{"from": Vector3(6, 62, -146), "to": Vector3(0, 59, -149), "look": Vector3(-22, 54, -166), "fov": 50.0, "time": 5.5, "say": "On the thirtieth day a shell came down on the big bakery. Nobody was in it. It was the hour between the dough and the bread."},
	],
	"first": [
		{"card": "", "over": "Half past two at night, 20 October", "say": "They have cleared it out for two days. An oven does not forget how it is done.", "time": 5.5},
		{"from": Vector3(-57, 54.6, -144.6), "to": Vector3(-58, 54.2, -142.4), "look": Vector3(-59.4, 53.2, -136), "fov": 52.0, "time": 5.5, "say": "And in the middle of the first batch there is a noise in the sky that nobody knows. Not fast. Not angry. Large."},
	],
	"convoy": [
		{"card": "", "over": "31 October", "say": "They had come half round the world for it, by aeroplane and by road, through a country that had thought about it for a long time. Twenty cars and lorries, a hundred and fifty men.", "time": 7.0},
		{"from": Vector3(-96, 60, -144), "to": Vector3(-88, 58, -146), "look": Vector3(-66, 53.5, -152), "fov": 50.0, "time": 6.0, "say": "They had heavy guns with them. And they spoke Kurdish in a way that nobody had ever heard here."},
	],
	"dawn": [
		{"card": "", "over": "29 November, before it was light", "say": "Five times they have tried to reach the gate. Who has the gate has the town in a sack.", "time": 5.0},
		{"from": Vector3(6, 60, -236), "to": Vector3(10, 58, -240), "look": Vector3(50, 53.5, -250), "fov": 50.0, "time": 5.5, "say": "This morning they come along the rails. The first lorry has no driver who means to get out again."},
	],
	"winter": [
		{"card": "", "over": "January 2015", "say": "Nobody walks on the streets any more. They have knocked holes from room to room, from house to house. One goes through strangers' kitchens, and there is still a glass standing on the table.", "time": 7.5},
		{"from": Vector3(36, 64, -18), "to": Vector3(42, 61, -24), "look": Vector3(70, 54, -38), "fov": 50.0, "time": 6.0, "say": "For a house they need a morning. For a street, a week."},
	],
	"taken": [
		{"card": "", "over": "", "say": "Then it was quiet in the school, as it is in the holidays.", "time": 4.0},
	],
	"height": [
		{"card": "", "over": "19 January", "say": "On this day they took the hill back. In the morning he went up, because he had carried bread there once, and had not been paid for it.", "time": 6.5},
		{"from": Vector3(-30, 120, 250), "to": Vector3(-14, 114, 262), "look": Vector3(44, 97, 288), "fov": 48.0, "time": 6.0, "say": ""},
	],
	"freed": [
		{"card": "", "over": "27 January", "say": "One hundred and thirty-four days. Then somebody walked from the eastern end of the town to the western, upright, in the middle of the street.", "time": 6.5},
		{"from": Vector3(70, 84, -90), "to": Vector3(56, 78, -98), "look": Vector3(10, 54, -140), "fov": 52.0, "time": 7.0, "say": "Seven houses of ten were gone. Between them lay things that had not gone off yet."},
	],
	"later": [
		{"card": "", "over": "Spring 2016", "say": "In June they came once more, for one night, in the clothes of friends. They went from door to door. More than two hundred people. Mam Salih had opened, because he thought that it was about the pigeons.", "time": 8.0},
		{"from": Vector3(-66, 62, -158), "to": Vector3(-62, 59, -155), "look": Vector3(-58, 53.5, -144), "fov": 50.0, "time": 6.0, "say": "In the morning there is bread."},
	],
}

const CODEX := {
	"town": {"title": "The town on the rails", "kind": "documented", "text": "Kobanê grew south of a station of the Baghdad Railway, built in 1912. Its official name is Ayn al-Arab. Since 1921 the border has run along the railway. Before the war about 45,000 people lived here, most of them Kurds, with Arabs, Turkmens and Armenians."},
	"made": {"title": "What is made up", "kind": "invented", "text": "Everybody who speaks in this chapter is made up, and so are its streets, the school and this bakery. The hill stands nearer to the houses than in truth. No flag, sign or song of any side is shown."},
	"who": {"title": "Who came", "kind": "documented", "text": "The attackers were fighters of the group that called itself the Islamic State. They took some 350 villages round Kobanê by the beginning of October 2014. In villages they had taken they killed people and carried women off. This is not shown in the game."},
	"defenders": {"title": "Who stayed", "kind": "documented", "text": "The town was defended by the People's and the Women's Protection Units, YPG and YPJ, with some fighters of the Free Syrian Army. Several states see the YPG as a part of the PKK, which they call a terrorist group. Others made it their ally here. The game does not decide this."},
	"fence": {"title": "At the fence", "kind": "documented", "text": "In the second half of September 2014 more than 130,000 people crossed into Turkey within a few days, and later about 300,000 and more were counted. Animals and cars had to stay behind. Young people who wanted to go the other way were stopped with gas and water."},
	"hill": {"title": "Mishtenur", "kind": "documented", "text": "The hill south of the town was lost between 5 and 6 October 2014 and taken back on 19 January 2015. On 5 October a fighter known as Arîn Mîrkan blew herself up among the attackers there. She is named here and not shown."},
	"sheets": {"title": "Cloths across the street", "kind": "documented", "text": "Across streets that could be seen from far off the defenders hung blankets and bed sheets, sewn together and many metres high. They stop no bullet. Whoever fires does not know if anybody is walking behind them."},
	"bakery": {"title": "The old bakery", "kind": "documented", "text": "Reporters who got into the town in November 2014 found a bakery that had been put in order again, one of very few things that still worked. An old one, mended by the fighters. The people in this one are made up."},
	"bread": {"title": "For how many", "kind": "disputed", "text": "A baker told reporters that more than 3,600 people in the town needed bread every day. Other reports speak of about 2,000 who had stayed. Nobody could count them."},
	"drop": {"title": "Twenty-seven bundles", "kind": "documented", "text": "In the night to 20 October 2014 three American aeroplanes dropped 27 bundles with weapons, ammunition and medicine that the Kurdistan Region of Iraq had given. At least one fell to the attackers. That there was a fight for this one is made up."},
	"guests": {"title": "The Peshmerga", "kind": "documented", "text": "About 150 Peshmerga from the Kurdistan Region came through Turkey and drove into the town on 31 October 2014 with heavy guns. About fifty fighters of the Free Syrian Army had come two days before. It was the first time that Turkey let them through."},
	"gate": {"title": "The gate", "kind": "documented", "text": "Who held the border gate held the only way for the wounded, for bread and for help. It was attacked again and again. On 29 November four car bombs went off in the town, one of them by the gate. The fight of the chapter follows this day, not its details."},
	"houses": {"title": "House by house", "kind": "documented", "text": "From the air and from the ground, street after street was fought for until the end of January. Holes in the walls joined the houses. Many hundreds fell on both sides, and the counts differ."},
	"free": {"title": "27 January", "kind": "documented", "text": "On 26 and 27 January 2015 the last streets in the east were taken. About seven tenths of the town were destroyed, much of it by the air strikes that had helped to save it. For months people found things in their houses that had not gone off."},
	"june": {"title": "One night in June", "kind": "documented", "text": "On 25 June 2015 attackers in the clothes of Kurdish forces came into the town and shot people in their houses and on the streets. More than 220 dead were counted, most of them civilians, many of them women and children. It is told here and not shown."},
	"clothes": {"title": "The clothes", "kind": "invented", "text": "Drill trousers, waistcoats with pouches and printed headscarves follow photographs of the time. They carry no badge. The attackers wear dark and earth colours and no sign."},
}

## How much is fought: a hill held for an evening, a street with cloths across
## it, a box that fell on the wrong side, a gate, and a row of houses. None of
## it is against a person who is real.
const BEATS := [
	{"do": "film", "film": "opening", "state": "queue"},
	{"do": "talk", "who": "emine", "at": ["yard", -1.6, 2.0], "text": "Speak with your mother in the yard", "page": "made", "lines": [
		["Dayê Emîne", "You smell of bread. It is a good smell. Your father smelled of diesel."],
		["Baran", "Two hundred trays. Xalê Osman says that people buy as if it were a holiday."],
		["Dayê Emîne", "They are not buying because of a holiday. Go and ask in the queue why they buy. And take your sister's with you, she is standing there since five."]]},
	{"do": "gather", "text": "Walk to the bakery and listen in the queue (%d of %d)", "page": "town", "marks": [
		{"id": "nuda", "at": ["street", 5.0, 1.8], "prompt": "Speak with Nûda", "lines": [["Nûda", "I am number forty. I have counted. If you were a good brother I would be number one."], ["Baran", "If I were a good brother, forty people would hit me. Who is buying so much?"], ["Nûda", "Those from the villages. They are buying for the road."]]},
		{"id": "queue", "at": ["counter", 1.0, 2.6], "prompt": "Ask the woman with the three bags", "lines": [["A woman from a village", "My brother-in-law telephoned. They have tanks. He asked me if I had ever seen a tank, and then he laughed, and then the line was gone."], ["A woman from a village", "Give me ten more. Bread does not ask where you eat it."]]},
		{"id": "salih", "at": ["pigeons", 1.4, 0.0], "prompt": "Greet Mam Salih", "lines": [["Mam Salih", "Look how they fly this morning. Low, and all in one piece. Pigeons know more than the radio."], ["Baran", "And what do they say?"], ["Mam Salih", "That they want to eat. They are pigeons."]]}]},
	{"do": "fetch", "load": "bread_bundle", "at": ["counter", 0.0, 0.6], "to": ["bakery_front", 1.6, 1.2], "prompt": "Take the bread for Xalê Osman", "prompt_to": "Give it to him", "text": "Take your uncle's bread from the counter", "text_to": "Xalê Osman is standing before the old bakery again. Carry it to him", "lines": [
		["Xalê Osman", "I learned it in there. Your grandfather hit me with the shovel if a loaf was black. Since there is the machine, nobody has lit this oven."],
		["Baran", "Why do you still have the key?"],
		["Xalê Osman", "Why do you keep the key of a house in which you were hit? I do not know. One keeps it."]]},
	{"do": "film", "film": "villages", "state": "tractors"},
	{"do": "gather", "text": "Give out bread among those who have come (%d of %d)", "page": "who", "marks": [
		{"id": "mother", "at": ["crossing", -5.0, 2.4], "prompt": "Give bread to the woman on the ground", "lines": [["A mother", "We left at night. I have the big one's shoes and the small one's birth certificate. Do not ask me why these two."], ["Baran", "Here. It is still warm."], ["A mother", "How much is it?"], ["Baran", "Today it is nothing."]]},
		{"id": "old", "at": ["crossing", 3.4, -1.8], "prompt": "Give bread to the old man", "lines": [["An old man", "In front of us there is a fence, and behind us those with the knives. In the middle there is a railway. I worked on that railway for forty years. It has never once gone anywhere for me."]]},
		{"id": "boy", "at": ["crossing", -11.0, -0.4], "prompt": "Give bread to those on the trailer", "lines": [["A boy", "My father says that we are only going for three days."], ["Baran", "Then take enough for four."]]}]},
	{"do": "talk", "who": "nuda", "at": ["crossing", -1.2, 1.4], "text": "Nûda is looking for somebody in the crowd", "lines": [
		["Nûda", "Zîn has not come home. She has cut her hair. She has left the plait on the table, and a letter, and you must not be angry before you have read it."],
		["Baran", "What is in it?"],
		["Nûda", "That she has gone to the girls. And that there is still rice in the pot."]]},
	{"do": "film", "film": "north", "state": "fence"},
	{"do": "lead", "who": ["emine", "nuda"], "to": ["fence", 0.0, 2.4], "near": 8.0, "text": "Bring your mother and Nûda to the fence", "text_to": "Go ahead of them to the fence", "page": "fence", "lines": [
		["Dayê Emîne", "All these tractors. Somebody has paid for each one for ten years."],
		["Nûda", "Look, that one has brought her sewing machine."]]},
	{"do": "talk", "who": "zin", "at": ["gate_back", 3.0, 1.6], "text": "A fighter at the gate is waving. It is Zîn", "page": "defenders", "lines": [
		["Zîn", "Say it now, all at once. Then we have it behind us."],
		["Baran", "You cannot even kill a chicken. I always had to do it."],
		["Zîn", "I know. Take them through, Baran, and go with them. Nobody will say anything."],
		["Baran", "And who bakes?"]]},
	{"do": "talk", "who": "emine", "at": ["fence", 1.0, 1.4], "text": "Say goodbye to your mother", "lines": [
		["Dayê Emîne", "I gave birth to three, and I am going over with one. Do not explain it to me. I am not stupid."],
		["Baran", "It is three days, Dayê."],
		["Dayê Emîne", "Your father said that too. Take the key. Water the walnut tree. And when it is over, do not write. Come."]]},
	{"do": "film", "film": "october", "state": "hill"},
	{"do": "fetch", "load": "bread_bundle", "at": ["hill_path", 1.0, -2.0], "to": ["hill", 1.0, 3.0], "prompt": "Take the bread on your back", "prompt_to": "Put the bread down", "text": "Forty loaves for those on the hill", "text_to": "Up the path to the top of Mishtenur", "lines": [
		["Rûken", "The baker! On your stomach, baker, when you come over the top. They have somebody over there who likes people who stand."],
		["Şoreş", "Is there salt in it today?"],
		["Baran", "There is no more salt. It is bread for people who do not complain."]]},
	{"do": "gather", "text": "Look down from the hill (%d of %d)", "marks": [
		{"id": "town", "at": "hill_look", "prompt": "Look at the town", "lines": [["Baran", "There is our house. One can see the walnut tree. One can see if somebody is hanging out washing."], ["Rûken", "That is why they want to have it."]]},
		{"id": "south", "at": ["hill_west", 1.6, -1.2], "prompt": "Look over the wall to the south with Şoreş", "lines": [["Şoreş", "The dust there is not wind. I have counted five times and come to five different numbers. Have you ever held one of these?"], ["Baran", "At my cousin's wedding."], ["Şoreş", "It is the same. Only that nobody is dancing."]]}]},
	{"do": "fight", "at": ["hill_wall", 0.0, 0.0], "near": 7.0, "deep": 62.0, "with": "kalash", "rounds": 210, "page": "hill", "text": "Hold the top of the hill until it is dark (%d of %d)", "fell": "Zîn has dragged you behind the wall by your apron. You are still wearing your apron",
		"dress": "daesh14", "keep": {"at": ["hill", 0.0, 4.0], "near": 10.0, "time": 26.0, "warn": "They are on the top", "gone": "They are standing on the top. Get them down again"},
		"friends": [["sores", ["hill_west", 0.0, 0.0]], ["zin", ["hill_east", 0.0, 0.0]]], "between": 5.0, "within": 75.0,
		"tips": ["They have to come up the slope. Fire when they stop behind a stone", "Some are going round to the left. Look past the end of the wall", "A machine gun further down. Keep low while it speaks", "The one who waves is the one who leads them"], "waves": [
		[["fighter14", Vector2(38, 372)], ["fighter14", Vector2(54, 374)], ["rusher14", Vector2(26, 366)]],
		[["fighter14", Vector2(30, 370)], ["rusher14", Vector2(66, 368), "take"], ["fighter14", Vector2(48, 378)], ["fighter14", Vector2(60, 376)]],
		[["machine_gunner", Vector2(45, 364)], ["fighter14", Vector2(22, 362)], ["rusher14", Vector2(74, 360), "take"], ["fighter14", Vector2(58, 372)]],
		[["emir14", Vector2(50, 374)], ["rusher14", Vector2(16, 356), "take"], ["fighter14", Vector2(68, 372)], ["fighter14", Vector2(36, 376)], ["rusher14", Vector2(78, 352), "take"]]], "lines": [
		["Rûken", "That was today. Tomorrow there will be more. Go down, baker. Somebody has to get up at two."],
		["Şoreş", "Put salt in it!"]]},
	{"do": "film", "film": "lost", "state": "sheets"},
	{"do": "talk", "who": "ruken", "at": ["barricade", -3.0, 2.2], "text": "Find Rûken at the barricade in the eastern street", "lines": [
		["Rûken", "From the hill he sees down this whole street. Four people since noon, and all four only wanted to get across."],
		["Baran", "My mother has sheets. All mothers have sheets. If he does not see who is walking there..."],
		["Rûken", "A sheet stops nothing."],
		["Baran", "No. But he would have to guess."]]},
	{"do": "fetch", "load": "bundle", "at": ["yard", 1.0, 1.0], "to": ["rope_bread", 0.0, 0.0], "prompt": "Take the sheets and blankets", "prompt_to": "Tie them to the rope", "text": "Fetch everything that is made of cloth from your mother's house", "text_to": "Carry it to the rope across the bread street", "page": "sheets", "lines": [
		["Mam Salih", "The one with the roses is from her wedding. Hang it high, so that he sees something beautiful for once."],
		["Baran", "You should have gone over, Mam Salih."],
		["Mam Salih", "And who opens for the pigeons in the evening?"]]},
	{"do": "gather", "text": "Hang cloths across the big street too (%d of %d)", "marks": [
		{"id": "north", "at": "rope_north", "prompt": "Pull the rope up", "lines": [["Baran", "Blue, white, and the red one from Nûda's bed. She will kill me."]]},
		{"id": "south", "at": "rope_south", "prompt": "Pull the rope up", "lines": [["Baran", "He has fired. There is a hole in it, a metre beside me. So he is guessing."]]}]},
	{"do": "fight", "at": ["barricade", 0.0, 0.0], "near": 6.0, "deep": 66.0, "with": "kalash", "rounds": 210, "text": "Hold the eastern street (%d of %d)", "fell": "Şoreş has pulled you behind the barrels. He says that bakers are heavier than they look",
		"dress": "daesh14", "dark": 1.35, "keep": {"at": ["barricade", -5.0, 0.0], "near": 7.0, "time": 24.0, "warn": "They are at the barricade", "gone": "They are past the barricade. Drive them back"},
		"friends": [["sores", ["barricade_north", 0.0, 0.0]], ["ruken", ["barricade_south", 0.0, 0.0]]], "between": 5.0, "within": 75.0,
		"tips": ["They come from house to house along the street. Fire at the one who is running", "It is getting dark. They see you less too. Move after you have fired", "Keep down while the machine gun speaks", "The one in the middle leads them"], "waves": [
		[["fighter14", Vector2(122, -47)], ["fighter14", Vector2(128, -53)], ["rusher14", Vector2(80.5, -57.4)]],
		[["fighter14", Vector2(124, -46.6)], ["rusher14", Vector2(81, -58), "take"], ["fighter14", Vector2(134, -53)], ["fighter14", Vector2(130, -48)]],
		[["machine_gunner", Vector2(126.6, -53.2)], ["rusher14", Vector2(80.5, -57.4), "take"], ["fighter14", Vector2(122, -47)], ["fighter14", Vector2(136, -50)]],
		[["emir14", Vector2(128, -47)], ["rusher14", Vector2(80.5, -57.4), "take"], ["rusher14", Vector2(83, -58.4), "take"], ["marksman", Vector2(126, -46.4)], ["fighter14", Vector2(123, -53.4)], ["fighter14", Vector2(136, -52)]]], "lines": [
		["Şoreş", "On the radio they said that we have fallen."],
		["Rûken", "Have we fallen?"],
		["Şoreş", "I am only sitting."]]},
	{"do": "film", "film": "shell", "state": "oven"},
	{"do": "talk", "who": "osman", "at": ["bakery_front", -1.0, -0.6], "text": "Xalê Osman is standing before the old bakery with the key", "page": "bread", "lines": [
		["Xalê Osman", "The machine is under the roof, and the roof is under the sky. Two thousand, Baran. Or three. Nobody knows how many are still here. All of them eat."],
		["Baran", "Does it still draw?"],
		["Xalê Osman", "In eighty-one it still drew. The shutter is up. It was stiff on the left side, as always."]]},
	{"do": "gather", "text": "Put the old oven in order (%d of %d)", "page": "bakery", "marks": [
		{"id": "oven", "at": "oven", "prompt": "Clear out the oven", "lines": [["Baran", "Bird's nests. And a school book. Xalê, your name is in it. Arithmetic: poor."], ["Xalê Osman", "Burn it."]]},
		{"id": "trough", "at": "trough", "prompt": "Scrub the trough", "lines": [["Şoreş", "Water is only in the cistern behind the school. I have brought four canisters. In between I have been shot at twice. So do not spill it."]]},
		{"id": "board", "at": "board", "prompt": "Put the long board up", "lines": [["Mam Salih", "It bends. Put the stone under it. This stone has always been lying here for that, and for thirty years I have wondered why."]]}]},
	{"do": "fetch", "load": "grain_sack", "at": ["counter", -2.0, 0.4], "to": ["trough", 0.0, -1.0], "prompt": "Take the sack of flour", "prompt_to": "Put it by the trough", "text": "Get the flour out of the ruins of the big bakery", "text_to": "Carry it over to the old one", "lines": [
		["Xalê Osman", "Thirty sacks, and half of them are full of glass. We shall sieve. What has one two hands for?"]]},
	{"do": "film", "film": "first", "state": "fired"},
	{"do": "talk", "who": "osman", "at": ["board", -0.6, 1.4], "text": "Take the first loaf from the oven with Xalê Osman", "lines": [
		["Xalê Osman", "Black underneath and white on top. Your grandfather would have hit me."],
		["Baran", "It is the best that I have ever eaten."],
		["Mam Salih", "Quiet. Do you hear that? That is not one of ours. We do not have any."]]},
	{"do": "talk", "who": "ruken", "at": ["bakery_front", 2.0, -0.6], "text": "Rûken is calling outside", "page": "drop", "lines": [
		["Rûken", "They are throwing down boxes! On parachutes, like in a film. One has come down on the square by the southern houses. Between us and them."],
		["Baran", "What is in it?"],
		["Rûken", "Either something to shoot with or something for the hospital. We need both. Wash your hands, baker."]]},
	{"do": "fight", "at": ["bundle", 0.0, 1.0], "near": 7.0, "deep": 60.0, "with": "kalash", "rounds": 210, "text": "Get to the box first, and keep it (%d of %d)", "fell": "There is flour on your sleeves, and now there is something else on them too. Şoreş has tied it up with a strip of parachute",
		"dress": "daesh14", "dark": 1.5, "keep": {"at": "bundle", "near": 6.0, "time": 24.0, "warn": "They are at the box", "gone": "They are dragging the box away. Stop them"},
		"friends": [["sores", Vector2(-73.0, -60.6)], ["ruken", Vector2(-66.6, -61.0)]], "between": 5.0, "within": 75.0,
		"tips": ["They come from the south between the houses. Lie down behind the sacks", "Look to the left, by the corner", "Keep down while the machine gun speaks", "Keep down when it is firing without stopping. Then move"], "waves": [
		[["fighter14", Vector2(-75, -34)], ["fighter14", Vector2(-65, -31)], ["rusher14", Vector2(-40, -36)]],
		[["rusher14", Vector2(-41, -40), "take"], ["fighter14", Vector2(-73, -30)], ["fighter14", Vector2(-66, -36)], ["fighter14", Vector2(-108, -50)]],
		[["machine_gunner", Vector2(-66, -33)], ["rusher14", Vector2(-40, -32), "take"], ["fighter14", Vector2(-106, -47)], ["fighter14", Vector2(-74, -36)]],
		[["emir14", Vector2(-70, -31)], ["rusher14", Vector2(-41, -36), "take"], ["rusher14", Vector2(-39, -30), "take"], ["fighter14", Vector2(-106, -51)], ["fighter14", Vector2(-75, -33)], ["marksman", Vector2(-72, -24)]]], "lines": [
		["Şoreş", "Bandages. Nothing but bandages and needles. Do you know what a hospital is worth that has bandages?"],
		["Baran", "The bread!"],
		["Şoreş", "What?"],
		["Baran", "There is bread in the oven!"]]},
	{"do": "film", "film": "convoy", "state": "guests"},
	{"do": "fetch", "load": "bread_bundle", "at": ["board", 0.0, -0.6], "to": ["street", -18.0, 1.6], "prompt": "Take the bread for the guests", "prompt_to": "Put it down by their fire", "text": "They have driven for two days. Take bread from the board", "text_to": "Carry it to their fire in the street", "page": "guests", "lines": [
		["Hêmin", "Dest xoş! Is this bread? With us this is called bread too, thank God. I have not understood one word since the border."],
		["Baran", "You speak as if you had a stone in your mouth."],
		["Hêmin", "And you as if you had swallowed it. Sit down. We shall manage it until spring."]]},
	{"do": "talk", "who": "yusif", "at": ["street", -19.6, 2.8], "text": "Speak with the man from Minbij", "lines": [
		["Yûsif", "I am an Arab from Minbij. Write that down, if anybody writes it down. They took my town first. I thought that I would try to keep somebody else's."],
		["Baran", "Do you eat with us?"],
		["Yûsif", "I have been eating with you for forty days. You only did not look up from the trough."]]},
	{"do": "talk", "who": "zin", "at": ["bakery_front", 2.4, -0.8], "text": "Zîn is standing before the bakery. She does not come in", "lines": [
		["Zîn", "Şoreş said to me that I must tell you something about the salt. He had found some. In a kitchen in the eastern street. He wanted to bring it to you."],
		["Baran", "Then he shall come."],
		["Zîn", "Baran."],
		["Baran", "..."],
		["Zîn", "Here. He had it in his breast pocket. It is not much."]]},
	{"do": "use", "at": "trough", "near": 2.4, "prompt": "Put the salt into the dough", "text": "Go in to the trough", "lines": [
		["Baran", "Today there is salt in it."]]},
	{"do": "film", "film": "dawn", "state": "gate"},
	{"do": "talk", "who": "ruken", "at": ["gate_back", 3.0, -0.2], "text": "Speak with Rûken behind the gate", "lines": [
		["Rûken", "Through this gate go the wounded, and through it comes your flour. If it is shut from the wrong side, it is over in a week."],
		["Yûsif", "Something is driving along the rails. It has no lights."]]},
	{"do": "fight", "at": ["gate_wall", 0.0, 0.0], "near": 6.0, "deep": 66.0, "with": "kalash", "rounds": 240, "text": "Hold the gate (%d of %d)", "page": "gate", "fell": "Yûsif is swearing at you in Arabic and slapping your face. You understand every word",
		"dress": "daesh14", "dark": 1.3, "keep": {"at": ["gate_back", 1.0, 0.0], "near": 9.0, "time": 25.0, "warn": "They are at the gate", "gone": "They are standing at the gate. Get them away from it"},
		"friends": [["ruken", ["gate_wall_south", 0.0, 0.0]], ["yusif", Vector2(33.4, -248.6)]], "between": 5.0, "within": 75.0,
		"tips": ["They come along the rails, from wall to wall", "Some are coming through the gardens on the right", "A machine gun behind the second wall. Stay down", "If you hold this one, it will be light"], "waves": [
		[["fighter14", Vector2(104.6, -252)], ["fighter14", Vector2(110.6, -244.6)], ["rusher14", Vector2(116.4, -253)]],
		[["rusher14", Vector2(129, -244), "take"], ["fighter14", Vector2(111, -243.4)], ["fighter14", Vector2(116.6, -252)], ["fighter14", Vector2(104.8, -250.6)]],
		[["machine_gunner", Vector2(110.8, -244.6)], ["rusher14", Vector2(130, -243), "take"], ["fighter14", Vector2(116.4, -251.4)], ["fighter14", Vector2(128.8, -246)]],
		[["emir14", Vector2(116.8, -252.6)], ["rusher14", Vector2(128.4, -242.6), "take"], ["rusher14", Vector2(111, -245.6), "take"], ["fighter14", Vector2(104.6, -252.6)], ["fighter14", Vector2(130, -245)], ["marksman", Vector2(126, -250)]]], "lines": [
		["Yûsif", "It is light. Look how ugly we are."],
		["Rûken", "Baker. It is half past six."],
		["Baran", "I know. They are already standing there."]]},
	{"do": "film", "film": "winter", "state": "walls"},
	{"do": "talk", "who": "zin", "at": ["row_west", -3.0, 0.6], "text": "Zîn is waiting at the first wall", "lines": [
		["Zîn", "You have real trousers on."],
		["Baran", "The apron is with Xalê. How do we do it?"],
		["Zîn", "Nobody goes out on the street. Through this hole, then through the next, then through the next. At the end is the school. I learned to read there. Do not touch anything that is lying about: no pot, no doll, no door."]]},
	{"do": "fight", "at": ["row_west", 1.0, 0.0], "near": 7.0, "deep": 110.0, "with": "kalash", "rounds": 300, "text": "From room to room, as far as the school", "fell": "Hêmin has pulled you back through the hole. He is saying something. This time you understand him", "page": "houses",
		"dress": "daesh14", "friends": [["zin", ["row_west", 0.0, 2.4]], ["hemin", ["row_west", -2.0, -0.4]]], "between": 5.0, "within": 60.0, "theirs": Rect2(52, -41, 76, 15),
		"ground": [["row_west", 90.0], ["row_one", 5.0], ["row_two", 5.0], ["row_three", 5.0], ["school_west", 6.0]],
		"tips": ["Look through the hole before you go through it", "They are in the next room. The wall stops what they fire. So stand behind it", "The school. They are lying between the heaps and at the windows", "The last class room"], "waves": [
		[["fighter14", ["row_two", 1.0, 1.0]], ["conscript", ["row_one", 3.4, -2.0]]],
		[["fighter14", ["row_three", 2.0, 0.0]], ["rusher14", ["row_three", -1.0, 2.0]]],
		[["fighter14", Vector2(98.6, -37.6)], ["conscript", Vector2(98.8, -32.4)], ["rusher14", Vector2(95.8, -28.2)]],
		[["emir14", ["school", 3.0, 0.0]], ["fighter14", ["school", 6.0, 2.0]], ["fighter14", ["school", 0.0, -2.0]], ["rusher14", ["school", 8.0, -1.0]]]], "lines": [
		["Hêmin", "Empty. It is empty. Is this a school? There are letters on the wall."],
		["Zîn", "Third class. I sat by the window."]]},
	{"do": "film", "film": "taken", "state": "board"},
	{"do": "use", "at": "blackboard", "near": 2.6, "prompt": "Read what is written on the blackboard", "text": "Look at the blackboard with Zîn", "lines": [
		["Baran", "Monday, the fifteenth of September. Homework: write five sentences about your street."],
		["Zîn", "Nobody has wiped it off."],
		["Baran", "Leave it. They still have to hand it in."]]},
	{"do": "film", "film": "height", "state": "top"},
	{"do": "fetch", "load": "bread_bundle", "at": ["hill_path", 1.0, -2.0], "to": ["hill_look", 0.0, 0.0], "prompt": "Take the bread on your back", "prompt_to": "Put it down. One of them is for Şoreş", "text": "Forty loaves for those on the hill", "text_to": "Up the path, upright", "lines": [
		["Rûken", "You can stand, baker. There is nobody over there any more who likes that."],
		["Zîn", "There is our house. It is still standing. I think it is still standing."],
		["Baran", "The walnut tree. I have not watered it once."]]},
	{"do": "film", "film": "freed", "state": "free"},
	{"do": "gather", "text": "Walk through the town (%d of %d)", "page": "free", "marks": [
		{"id": "east", "at": ["east_street", -8.0, 0.0], "prompt": "Look down the eastern street", "lines": [["Baran", "There was a barber. There was the one with the bicycles. I still know it. Somebody would have to write it down before I do not know it any more."]]},
		{"id": "dance", "at": ["crossing", -5.0, -0.6], "prompt": "Stand by those who are dancing", "lines": [["Yûsif", "They have been doing this for two hours. There are eleven of them, and they have one drum, and it is a canister."], ["Baran", "Do you not dance?"], ["Yûsif", "First Minbij."]]},
		{"id": "osman", "at": ["bakery_front", 1.0, -1.0], "prompt": "Speak with Xalê Osman", "lines": [["Xalê Osman", "I have put up a notice. Tomorrow at six, as always. Somebody has asked me if it was open during the war. I said: with interruptions."]]}]},
	{"do": "talk", "who": "emine", "at": ["border", -1.0, 0.6], "text": "Go up the big street to the gate. They are letting people in", "lines": [
		["Dayê Emîne", "Three days."],
		["Baran", "Dayê."],
		["Dayê Emîne", "A hundred and thirty. I have made knots in a string. Where is the other one?"],
		["Baran", "At the crossing. She has all her fingers. Her hair is short."],
		["Nûda", "Is my red sheet still there?"]]},
	{"do": "film", "film": "later", "state": "later"},
	{"do": "talk", "who": "zin", "at": ["row_west", -3.0, 0.8], "text": "Zîn is standing where the eastern street was", "page": "june", "lines": [
		["Zîn", "On that side they will leave it as it is, they say. As a museum. People will come and look at our kitchens."],
		["Baran", "And what will you do?"],
		["Zîn", "Hand in my homework. Five sentences about my street. I have got as far as three."]]},
	{"do": "fetch", "load": "bread_bundle", "at": ["bakery", 1.0, -0.2], "to": ["pigeons", 0.0, 0.4], "prompt": "Take one bread more", "prompt_to": "Crumble it for the pigeons", "text": "Mam Salih's pigeons are sitting on the roof. Take a bread from Nûda", "text_to": "Carry it to his door", "page": "clothes", "lines": [
		["Nûda", "He always said that they know more than the radio."],
		["Baran", "And what do they say?"],
		["Nûda", "That they want to eat. They are pigeons."]]},
]


static func make() -> HistoryChapter:
	var c := HistoryChapter.new()
	c.id = "kobane"
	c.number = 11
	c.title = "Kobanê"
	c.era = "September 2014 to spring 2016"
	c.place = "Kobanê (Ayn al-Arab), in the north of Syria"
	c.summary = "A town is surrounded, and the world is already counting the days. A young baker gets up at two in the morning, because those who have stayed have to eat."
	c.sources = [
		["Siege of Kobanî, with the works it rests on", "wikipedia.org"],
		["Kobanî, the town and its history, with the works it rests on", "wikipedia.org"],
		["Associated Press reporters in the town, November 2014", "newsinfo.inquirer.net"],
		["Only one bakery can operate in Kobanê, 2014", "pukmedia.com"],
		["Arîn Mîrkan, with the works it rests on", "wikipedia.org"],
		["Kobanî massacre, June 2015, with the works it rests on", "wikipedia.org"],
	]
	c.verification = "Built from the sources named here. It is only a few years ago, and almost everybody who lived through it is alive. None of them has read it yet, and no historian."
	c.real_people = ["Arîn Mîrkan"] as Array[String]
	c.characters = CAST
	c.hero = "baran"
	c.army = "daesh14"
	c.states = STATES
	c.opens = "queue"
	c.aftermath = "later"
	c.films = FILMS
	c.beats = BEATS
	c.codex = CODEX
	c.land = "res://world/history/kobane_place.gd"
	return c

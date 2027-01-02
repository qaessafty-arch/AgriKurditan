class_name MarchChapter
extends RefCounted
## Chapter 10 of the anthology: Ranya and Sulaymaniyah in March and April 1991,
## lived by a young man who mends radios and has a brother in a prison. He puts
## a loudspeaker on a roof, and after that there is no going back in.
## Everybody who speaks is invented, on both sides. Leaders and parties are
## named in the archive's pages only.
##
## What a crowd did to men who had given themselves up is told and not shown.
##
## Places: a name is a spot of RanyaTown, RedHouse or RanyaWar, [name, east,
## south] is beside one, a Vector2 is a point on the land.

const CAST := {
	"rebin": {"name": "Rêbîn", "looks": ["town91", "0", "young"]},
	"awaz": {"name": "Awaz", "looks": ["town91", "1", ""]},
	"pexsan": {"name": "Dayê Pexşan", "looks": ["town91", "3", ""]},
	"kerim": {"name": "Mam Kerîm", "looks": ["town91", "2", "elder"]},
	"serdar": {"name": "Mamosta Serdar", "looks": ["peshmerga91", "1", "adult"]},
	"kamaran": {"name": "Kamaran", "looks": ["peshmerga91", "0", "bearded"]},
	"hiwa": {"name": "Hîwa", "looks": ["town91", "0", "young"]},
	"kadhim": {"name": "Kadhim", "looks": ["iraq91", "2", "young"]},
	"selman": {"name": "Selman", "looks": ["iraq91", "3", "young"]},
	"nigar": {"name": "Nîgar", "looks": ["hills66", "1", ""]},
	"old": {"name": "Rêbîn", "looks": ["town91", "2", "elder"]},
	"girl": {"name": "A schoolgirl", "looks": ["town91", "1", ""]},
}

const MARCH := {"dryness": 0.04, "leaves": 0.35}
const COLD := {"dryness": 0.10, "leaves": 0.25}
const FIRST_SNOW := {"dryness": 0.3, "leaves": 0.15, "snow": 0.35}      # it lies in patches
const SNOW := {"dryness": 0.4, "leaves": 0.1, "snow": 0.8}
const MAY := {"dryness": 0.12, "leaves": 1.0}
const RANYA := Rect2(-312, 24, 216, 150)
const ROAD := Rect2(-312, 24, 340, 176)
const SULE := Rect2(252, -36, 148, 150)
const UP := Rect2(-312, -440, 560, 620)

const MARKET := [["town91", 0, ["street", 8.0, 2.4], 90, "walk", ["street", -22.0, 2.0]], ["town91", 2, ["tea", 3.0, 0.6], 200, "Sitting_Idle"], ["town91", 3, ["street", -20.0, -1.8], 200], ["hills66", 0, ["street", -26.0, -2.0], 60], ["town91", 1, ["street", 26.0, -2.2], 180, "carry", ["street", 4.0, -1.6]], ["hills66", 2, ["street", 20.0, -2.4], 20], ["town91", 0, ["street", -36.0, 2.0], 0]]
const CROWD := [["town91", 0, ["barricade", 3.0, 0.8], 270], ["hills66", 2, ["barricade", 4.4, -1.0], 265], ["town91", 2, ["barricade", 6.0, 1.6], 280], ["town91", 0, ["street", -6.0, -2.4], 270], ["town91", 1, ["mosque_gate", 2.6, 0.6], 230], ["hills66", 0, ["mosque_gate", -2.4, 1.2], 250], ["town91", 3, ["mosque_gate", 4.0, 2.0], 240], ["town91", 0, ["street", 0.0, 2.2], 275], ["town91", 2, ["street", 5.0, 0.4], 270]]
const PRISONERS := [["iraq91", 0, ["court", -4.6, -1.2], 20, "Sitting_Idle"], ["iraq91", 1, ["court", -3.2, -1.8], 10, "Sitting_Idle"], ["iraq91", 3, ["court", -2.0, 2.4], 190, "Sitting_Idle"], ["iraq91", 0, ["court", 3.0, -1.6], 340, "Sitting_Idle"], ["iraq91", 1, ["court", 4.8, 1.8], 240, "Sitting_Idle"], ["town91", 3, ["court", 6.0, -1.0], 270], ["peshmerga91", 1, ["mosque_gate", 2.2, -1.0], 180]]
const ON_THE_ROAD := [["peshmerga91", 1, ["road_wall", -1.0, 1.4], 90, "Fixing_Kneeling"], ["peshmerga91", 3, ["road_wall_south", -1.0, 0.6], 90, "Fixing_Kneeling"], ["town91", 0, ["road_line", -5.0, 3.0], 90], ["hills66", 2, ["road_line", -6.4, -2.0], 80], ["hills66", 3, ["road_line", -9.0, 4.0], 100, "carry", ["road_line", -24.0, 1.0]]]
const LEAVING := [["hills66", 3, ["trail_low", 2.0, 4.0], 20, "carry", ["trail_low", 4.0, -14.0]], ["hills66", 0, ["trail_low", -2.0, 8.0], 20], ["town91", 1, ["trail_mid", 1.6, 6.0], 10, "carry", ["trail_mid", 8.0, 14.0]], ["town91", 2, ["trail_mid", -3.0, 2.0], 40], ["hills66", 2, ["trail_top", -1.0, 5.0], 10], ["hills66", 3, ["trail_top", 2.0, 3.0], 340], ["town91", 3, ["street_east", 2.0, -2.0], 90, "carry", ["east_out", 0.0, 0.0]]]
const ON_THE_MOUNTAIN := [["hills66", 0, ["high_fire_far", -1.4, 0.2], 90, "Sitting_Idle"], ["hills66", 3, ["high_fire_far", 1.0, 1.2], 220], ["town91", 2, ["high_fire_far", 0.2, -1.6], 0, "Sitting_Idle"], ["hills66", 1, ["our_place", 9.0, 9.0], 200], ["town91", 3, ["high", 16.0, 9.0], 240, "carry", ["high", 5.0, 14.0]], ["hills66", 2, ["border", -2.0, 2.0], 90], ["town91", 0, ["border", -3.4, 0.0], 90]]

const STATES := {
	"rain": {"enter": [["yard", 0.0, 0.6], 20], "hour": 8.4, "weather": "rain", "season": MARCH, "bounds": RANYA, "market": true, "banner": true, "sound": ["rain"],
		"beasts": [["hen", ["yard", 2.0, 1.4], 40], ["hen", ["yard", 3.2, 0.6], 200], ["dog", ["lane", 1.4, -3.0], 180]],
		"people": {"pexsan": [["yard", -2.2, 1.6], 60], "awaz": [["shop_front", -2.4, 0.6], 60], "kerim": [["tea", -2.6, 1.0], 180], "serdar": [["tea", 2.4, 1.4], 200], "hiwa": [["street", -14.0, 1.4], 90]},
		"folk": MARKET},
	"bars": {"enter": [["tea_front", -1.6, 0.0], 90], "hour": 10.8, "weather": "cloudy", "season": MARCH, "bounds": RANYA, "market": true, "banner": true, "sound": ["wind"],
		"people": {"kerim": [["tea_front", 2.0, 0.6], 200], "serdar": [["mosque_gate", -1.0, 3.4], 200], "awaz": [["tea_front", -4.0, 0.8], 200], "hiwa": [["tables", -1.6, 0.8], 90], "pexsan": [["lane", 0.6, 2.0], 180]},
		"folk": CROWD},
	"fired": {"enter": [["barricade", 2.4, 0.4], 90], "hour": 11.9, "weather": "cloudy", "season": MARCH, "bounds": RANYA, "barred": true, "banner": true, "sound": ["wind"], "heard": [["shot_rifle_far", Vector2(-276, 84), 5.0, -4.0, 0.9]],
		"people": {"serdar": [["barricade", 1.4, -1.4], 270], "hiwa": [["barricade", 3.0, 2.2], 260], "awaz": [["mosque_gate", 1.6, 0.0], 240], "kerim": [["tea_front", 2.0, 0.6], 230]},
		"folk": [["town91", 0, ["barricade", 5.0, -2.0], 270], ["hills66", 2, ["barricade", 6.2, 1.0], 260]]},
	"voice": {"enter": [["station", 2.0, 1.0], 180], "hour": 16.4, "weather": "cloudy", "season": MARCH, "bounds": RANYA, "barred": true, "station": true, "sound": ["birds"], "fires": [["street", -4.0, 1.0]],
		"people": {"serdar": [["station", -2.0, -2.0], 120], "awaz": [["shop_front", -2.0, 0.4], 60], "kerim": [["tea", -2.6, 1.0], 180], "kadhim": [["court", 1.0, 0.6], 200, "Sitting_Idle"], "hiwa": [["stair_foot", 1.0, 1.0], 200], "pexsan": [["court", 5.4, 3.0], 250], "nigar": [["taps", 1.4, 0.6], 230]},
		"folk": PRISONERS},
	"road": {"enter": [["road_line", -14.0, 1.0], 270], "hour": 6.5, "weather": "cloudy", "season": MARCH, "bounds": ROAD, "barred": true, "station": true, "sound": ["birds", "wind"],
		"people": {"serdar": [["road_line", -2.0, -1.6], 90], "hiwa": [["road_wall_south", -1.0, -2.0], 90], "nigar": [["road_line", -11.0, 4.0], 90]},
		"folk": ON_THE_ROAD},
	"over": {"enter": [["road_line", -2.0, 1.0], 270], "hour": 9.4, "weather": "clear", "season": MARCH, "bounds": ROAD, "barred": true, "station": true, "wrecks": true, "sound": ["birds"],
		"people": {"kamaran": [["road_line", 7.0, 1.4], 270], "serdar": [["road_line", 2.6, -2.0], 110], "nigar": [["road_line", -4.0, 4.0], 90], "hiwa": [["tank", -2.0, 1.0], 60]},
		"folk": [["peshmerga91", 0, ["road_line", 9.0, 3.6], 270], ["peshmerga91", 2, ["road_line", 10.6, 0.4], 270], ["peshmerga91", 3, ["road_line", 12.0, 2.6], 260], ["town91", 0, ["tank", -3.4, -0.6], 80]]},
	"city": {"enter": [["city_west", 1.0, 0.0], 270], "hour": 7.3, "weather": "cloudy", "season": MARCH, "bounds": SULE, "breached": true, "sound": ["wind"], "dark": true, "heard": [["shot_rifle_far", Vector2(330, 20), 4.0, -4.0, 0.9]],
		"people": {"kamaran": [["city_street", -14.0, -4.0], 100], "serdar": [["city_street", -11.0, -4.6], 110], "awaz": [["city_west", 4.0, 2.6], 90]},
		"folk": [["peshmerga91", 1, ["city_street", -16.6, -3.6], 90], ["town91", 0, ["city_street", -24.0, 1.0], 80], ["peshmerga91", 2, ["city_west", 8.0, 3.0], 90]]},
	"opened": {"enter": [["hall", 0.0, 3.6], 0], "hour": 11.0, "weather": "cloudy", "season": MARCH, "bounds": SULE, "fallen": true, "sound": ["wind"],
		"people": {"awaz": [["lists", 1.2, 1.0], 200], "kamaran": [["hall", -1.0, 1.0], 120], "selman": [["cell_end", 0.9, -0.9], 200, "Fixing_Kneeling"], "serdar": [["red_door", -3.0, 3.0], 30]},
		"folk": [["town91", 2, ["cabinets", -1.0, 1.0], 180], ["town91", 3, ["corridor_west", -3.0, 0.0], 90], ["hills66", 3, ["cell_low", 0.4, -0.6], 180], ["town91", 0, ["red_yard", 3.0, 0.0], 200], ["hills66", 1, ["red_yard", 5.0, -2.0], 220], ["peshmerga91", 1, ["red_gate", 1.6, -3.0], 0]]},
	"fire": {"enter": [["yard", 0.0, 0.6], 20], "hour": 18.5, "weather": "clear", "season": MARCH, "bounds": RANYA, "station": true, "market": true, "sound": ["birds"], "fires": [["street", 5.0, 0.0]], "hero": ["peshmerga91", "3", "young"],
		"people": {"pexsan": [["yard", -2.2, 1.6], 60], "awaz": [["street", 8.6, 1.4], 260], "kerim": [["tea_front", 2.0, 0.6], 200], "hiwa": [["street", 3.0, -3.0], 30], "serdar": [["tea", 2.4, 1.4], 200], "kamaran": [["street", 2.0, 2.4], 50]},
		"folk": [["town91", 0, ["street", 1.0, -0.6], 90, "Dance"], ["hills66", 2, ["street", 1.4, -2.0], 70, "Dance"], ["town91", 1, ["street", 2.6, -3.4], 40, "Dance"], ["hills66", 3, ["street", 4.2, -4.0], 10, "Dance"], ["town91", 2, ["street", 6.0, -3.8], 345, "Dance"], ["town91", 0, ["street", 7.6, -3.0], 320, "Dance"], ["hills66", 0, ["tea", 1.0, 2.6], 180, "Sitting_Idle"]]},
	"leaving": {"enter": [["yard", 0.0, 0.6], 20], "hour": 6.6, "weather": "rain", "season": COLD, "bounds": UP, "leaving": true, "air": 26.0, "sound": ["rain", "wind"], "hero": ["peshmerga91", "3", "young"],
		"things": [["bundle", ["yard", 2.0, 0.4], 30, 1.0], ["bundle", ["yard", 2.8, 1.0], 120, 1.0]],
		"people": {"pexsan": [["yard", -2.2, 1.6], 60], "awaz": [["yard", 1.0, 1.6], 300], "kerim": [["tea", -2.6, 1.0], 180], "kadhim": [["lane", -0.4, 1.0], 20]},
		"folk": LEAVING},
	"pass": {"enter": [["pass", 4.0, -6.0], 200], "hour": 15.8, "weather": "snow", "snow": 0.35, "season": FIRST_SNOW, "bounds": UP, "leaving": true, "sound": ["wind"], "hero": ["peshmerga91", "3", "young"],
		"people": {"kamaran": [["pass", -3.0, 2.0], 200], "pexsan": [["pass_behind", 1.0, 1.0], 230], "awaz": [["pass_behind", -1.0, 2.0], 220], "serdar": [["pass_wall", 1.0, -1.4], 200], "hiwa": [["pass_wall_west", 0.6, -1.4], 210]},
		"folk": [["peshmerga91", 0, ["pass_wall_east", 0.4, -1.4], 190, "Fixing_Kneeling"], ["hills66", 3, ["pass_behind", 6.0, -4.0], 40, "carry", ["pass_behind", 12.5, -11.5]], ["hills66", 0, ["pass_behind", 3.0, -1.0], 60]]},
	"high": {"enter": [["our_place", 1.6, 2.0], 200], "hour": 18.9, "weather": "snow", "snow": 0.8, "season": SNOW, "bounds": Rect2(80, -474, 150, 130), "leaving": true, "mountain": true, "sound": ["wind"], "fires": ["high_fire_far"], "hero": ["peshmerga91", "3", "young"],
		"people": {"pexsan": [["our_place", 0.6, 0.6], 60, "Sitting_Idle"], "awaz": [["our_place", 2.6, 0.2], 250], "hiwa": [["high_fire", 2.0, 2.0], 220], "kamaran": [["high_fire", -2.6, 1.0], 90], "nigar": [["sheet", -1.0, 1.4], 200]},
		"folk": ON_THE_MOUNTAIN},
	"boxes": {"enter": [["high_fire", 1.6, 1.8], 200], "hour": 10.2, "weather": "cloudy", "snow": 0.5, "season": {"dryness": 0.4, "leaves": 0.1, "snow": 0.5}, "bounds": Rect2(80, -474, 150, 130), "leaving": true, "mountain": true, "gifts": true, "sound": ["wind"], "fires": ["high_fire", "high_fire_far"], "hero": ["peshmerga91", "3", "young"],
		"people": {"pexsan": [["our_place", 0.6, 0.6], 60, "Sitting_Idle"], "awaz": [["high_fire", 1.0, -1.6], 0], "hiwa": [["high_fire", 3.0, 8.0], 20], "kamaran": [["high", 2.0, 17.0], 10]},
		"folk": ON_THE_MOUNTAIN},
	"may": {"enter": [["east_out", 0.0, 0.0], 90], "hour": 9.0, "weather": "clear", "season": MAY, "bounds": ROAD, "wrecks": true, "sound": ["birds"],
		"things": [["scattered_papers", ["street", 3.0, 2.0], 20, 1.0], ["scattered_papers", ["shop_front", 1.0, 0.4], 80, 1.0], ["table_down", ["street", -16.0, 2.6], 40, 1.0]],
		"beasts": [["dog", ["lane", 1.4, -3.0], 180]],
		"people": {"pexsan": [["yard", -2.2, 1.6], 60], "awaz": [["shop_front", -1.6, 0.4], 60], "kerim": [["tea", -2.6, 1.0], 180], "hiwa": [["street", 8.0, 1.0], 250], "serdar": [["mosque_gate", -1.0, 1.0], 200]},
		"folk": [["town91", 2, ["street", -18.0, 1.0], 200, "Fixing_Kneeling"], ["hills66", 3, ["street", 20.0, -2.0], 180], ["town91", 0, ["street", -28.0, -1.4], 90, "walk", ["street", 10.0, -1.4]], ["town91", 1, ["lane", -1.6, 2.0], 30]]},
	"later": {"enter": [["red_gate", 0.0, -2.0], 0], "hour": 10.4, "weather": "clear", "season": MAY, "bounds": SULE, "fallen": true, "museum": true, "sound": ["birds"], "hero": ["town91", "2", "elder"],
		"people": {"girl": [["museum_board", 1.4, 1.6], 210], "awaz": [["hall", 0.8, 1.4], 20]},
		"folk": [["town91", 0, ["museum_board", 3.0, 2.6], 220], ["town91", 1, ["museum_board", 2.4, 3.6], 210], ["town91", 3, ["corridor_west", -2.0, 0.2], 90], ["town91", 2, ["lists", 0.0, 0.8], 200]]},
}

const FILMS := {
	"opening": [
		{"card": "The March Uprising", "over": "Ranya, Tuesday 5 March 1991", "say": "", "time": 4.5},
		{"from": Vector3(-96, 96, 196), "to": Vector3(-122, 86, 176), "look": Vector3(-206, 54, 96), "fov": 46.0, "time": 7.0, "say": "The war over Kuwait has been lost for five days. In the south soldiers are coming home on foot, and some of them have fired at the pictures on the walls."},
		{"from": Vector3(-170, 58, 99), "to": Vector3(-184, 57.4, 96), "look": Vector3(-212, 55, 86), "fov": 50.0, "time": 6.0, "say": "In Ranya it is raining. Everybody has a radio, and every radio is broken."},
	],
	"shut": [
		{"card": "", "over": "Half past ten", "say": "Nobody has given an order. One after the other the shutters come down, and it sounds like a goods train.", "time": 5.0},
		{"from": Vector3(-196, 58, 97), "to": Vector3(-204, 57, 95), "look": Vector3(-240, 53.5, 92), "fov": 50.0, "time": 5.5, "say": "The young ones come out of the mosque, a hundred perhaps. They stand in the street and look at each other, because none of them has ever done this."},
	],
	"shots": [
		{"from": Vector3(-240, 57, 97), "to": Vector3(-246, 56, 95), "look": Vector3(-276, 55, 84), "fov": 46.0, "time": 5.0, "say": "They clap their hands, and walk, and call out. For as long as it takes to walk sixty steps it is almost a wedding."},
		{"card": "", "over": "", "say": "Then somebody fires out of the window on the upper floor.", "time": 3.5},
	],
	"fell": [
		{"card": "", "over": "The same afternoon", "say": "Nine people of the town were dead by the evening. The barracks gave themselves up, one after the other, some of them to women with brooms.", "time": 6.5},
		{"from": Vector3(-252, 66, 112), "to": Vector3(-246, 63, 108), "look": Vector3(-276, 54, 80), "fov": 48.0, "time": 5.0, "say": "The door stands open. For twenty years nobody has walked past it on this side of the street."},
	],
	"dawn": [
		{"card": "", "over": "6 March, before the sun", "say": "All night they have listened to the radio in the tea house. It has one piece of news: a column is on the road.", "time": 5.5},
		{"from": Vector3(-116, 62, 124), "to": Vector3(-108, 59, 118), "look": Vector3(-40, 50, 106), "fov": 46.0, "time": 5.5, "say": "Bakers, a teacher, two taxi drivers, and eleven who know how to fire. The mountain's fighters are still a day away."},
	],
	"turned": [
		{"from": Vector3(-66, 58, 92), "to": Vector3(-70, 55, 96), "look": Vector3(-30, 51, 109), "fov": 46.0, "time": 5.5, "say": "The last lorries turn round in the field. One tank stands on the road with its motor running and nobody in it."},
		{"card": "", "over": "", "say": "And from the side of the lorries comes a man with his rifle held over his head, and behind him forty others, in Kurdish clothes, on the government's pay.", "time": 6.0},
	],
	"south": [
		{"card": "", "over": "Sulaymaniyah, 8 March", "say": "Town after town, and then the city. There is one house in it that does not give itself up.", "time": 5.5},
		{"from": Vector3(292, 74, 92), "to": Vector3(300, 70, 84), "look": Vector3(330, 57, 20), "fov": 50.0, "time": 7.0, "say": "People call it the Red Security, because of the paint. Whoever lives near it has learned to play the radio loudly. It has held out since yesterday."},
	],
	"opened": [
		{"card": "", "over": "9 March", "say": "It was a big house, and there were many doors in it.", "time": 4.0},
		{"from": Vector3(302, 64, 38), "to": Vector3(308, 61, 34), "look": Vector3(330, 56, 16), "fov": 48.0, "time": 5.5, "say": "Mothers came with photographs. Some of those who had worked here came out with their hands up. Many of them did not live until the evening. Nobody was asked what they had done."},
		{"card": "", "over": "", "say": "Rêbîn has told of that day often. He has always told that too.", "time": 4.0},
	],
	"newroz": [
		{"card": "", "over": "Ranya, 21 March", "say": "Newroz. Yesterday the radio said: Kirkuk. It said it eleven times, and each time the whole street shouted as if it were news.", "time": 6.0},
		{"from": Vector3(-178, 60, 101), "to": Vector3(-186, 58, 98), "look": Vector3(-210, 53, 92), "fov": 48.0, "time": 5.5, "say": "The tyres are the same. They only burn for something else tonight."},
	],
	"april": [
		{"card": "", "over": "1 April", "say": "The great armies that had beaten the government went home, and it had been told that it might still fly helicopters. It took Kirkuk back in a day.", "time": 7.0},
		{"from": Vector3(-150, 78, 30), "to": Vector3(-140, 82, 20), "look": Vector3(-96, 58, 62), "fov": 52.0, "time": 7.0, "say": "Everybody remembers Halabja. So nobody waits to see what comes. In two days the towns are empty, and the roads are full as far as one can see."},
	],
	"gap": [
		{"card": "", "over": "The second day", "say": "", "time": 2.5},
		{"from": Vector3(60, 262, -350), "to": Vector3(52, 256, -342), "look": Vector3(-10, 214, -268), "fov": 48.0, "time": 6.5, "say": "The line goes over the top one by one, because there is ice. Below, where it ends, there are lorries that do not belong to it."},
	],
	"night": [
		{"card": "", "over": "The fourth night", "say": "They had held it for an afternoon. Then it was dark, and everybody was over.", "time": 5.0},
		{"from": Vector3(186, 274, -380), "to": Vector3(178, 268, -388), "look": Vector3(146, 250, -408), "fov": 50.0, "time": 6.5, "say": "On this side there is no village and no wood, and the snow has come back. The border is there, at the bar. It is shut, and then it is open, and then it is shut."},
	],
	"gifts": [
		{"card": "", "over": "The ninth day", "say": "Big aeroplanes came, very high, without a sound of anger in them. Boxes fell out on white cloths.", "time": 5.5},
		{"from": Vector3(176, 272, -350), "to": Vector3(170, 266, -358), "look": Vector3(152, 250, -384), "fov": 48.0, "time": 5.0, "say": "The slope below the stones was full of mines from the last war. Three of the boxes fell there."},
	],
	"home": [
		{"card": "", "over": "May", "say": "Foreign soldiers stood in the north, and there were talks in Baghdad. People went home, because a house was there, or because it might be.", "time": 6.5},
		{"from": Vector3(-92, 66, 118), "to": Vector3(-102, 62, 110), "look": Vector3(-170, 54, 96), "fov": 50.0, "time": 6.0, "say": ""},
	],
	"later": [
		{"card": "", "over": "Sulaymaniyah, many years later", "say": "In October the army left these towns, and did not come back. In 2003 the house in the city was made into a museum. They have left the holes in the walls.", "time": 7.0},
		{"from": Vector3(330, 66, 66), "to": Vector3(330, 61, 54), "look": Vector3(330, 57, 16), "fov": 48.0, "time": 6.0, "say": "The guide's loudspeaker is broken. They have sent for somebody who knows about that."},
	],
}

const CODEX := {
	"street": {"title": "The street", "kind": "invented", "text": "Everybody who speaks in this chapter is made up, and so are the houses of its streets. Ranya and Sulaymaniyah stand on one piece of land here. In truth they are hours apart by road, and the way to the border takes days on foot."},
	"rumour": {"title": "A dead man who was not", "kind": "documented", "text": "Somebody who took part in Ranya told later that they had spread the story of a young man killed in Chwarqurna, so that people would come out. He had not been killed. Somebody there had put mud on a picture of the president. The rising had been meant for 7 March."},
	"first": {"title": "The first day", "kind": "disputed", "text": "In Ranya the rising is dated to 5 March 1991, a Tuesday. A report of Middle East Watch from 1992 says on or about 4 March. Nine people of the town are named as dead on the first day by one who was there."},
	"voice": {"title": "Two languages from one roof", "kind": "documented", "text": "The mosque's loudspeakers called on people in Kurdish, and on the soldiers in Arabic to give themselves up and come to no harm. A tea house near it became a radio station. The workshop and its bench are made up."},
	"prisoners": {"title": "Guests of the mosque", "kind": "documented", "text": "About seven hundred soldiers were brought together by the mosque in Ranya and were fed by the town. Later soldiers were given papers with which they could go home. Most were conscripts from the south, where people had risen as well."},
	"jash": {"title": "Those on the government's pay", "kind": "documented", "text": "Many thousands of Kurds served in bands paid by the government. Others called them jash, donkey foals. For months before March there had been secret talks with their leaders. Most of them changed sides within days, and without them it could hardly have been done."},
	"road": {"title": "The sixth of March", "kind": "documented", "text": "Parts of an army division and a band from Koya came to take Ranya back and were turned away on the road. Three tanks were left behind. Where the ditch and the walls stand in the game is made up."},
	"red": {"title": "The Red Security", "kind": "documented", "text": "The Directorate of Security in Sulaymaniyah was the strongest house in the city. People were held, tortured and killed in it. Those inside resisted for one or two days. What was done to people there is not shown in this game."},
	"revenge": {"title": "What was done to the captured", "kind": "documented", "text": "Several hundred men of the security and the party were killed in Sulaymaniyah after they had been taken, some by people whose children had died in the house. Human rights groups have written it down as what it was: killing without trial. Numbers between three and seven hundred are given."},
	"files": {"title": "The papers", "kind": "documented", "text": "Tons of papers were carried out of these offices all over the region, and about eighteen tons were later brought out of the country. They are among the strongest proofs of the Anfal campaign of 1988, in which tens of thousands of villagers were killed."},
	"kirkuk": {"title": "Kirkuk", "kind": "documented", "text": "Kurdish fighters took Kirkuk around 20 March 1991, and the army took it back on 28 and 29 March. Tanks, guns and helicopters decided it. The Kurdish side had hardly anything that could stop a tank."},
	"flight": {"title": "The great flight", "kind": "documented", "text": "In the first days of April between one and a half and two million people fled over the mountains, most of them toward Iran and Turkey. Helicopters fired on the roads. One of the reasons that so many went at once was the memory of the gas in Halabja in 1988."},
	"rear": {"title": "The fight at the pass", "kind": "invented", "text": "This fight is made up. Small groups did hold roads and passes in those days, so that others could get away."},
	"cold": {"title": "How many died on the mountains", "kind": "disputed", "text": "People died of cold, of bad water and of hunger, the smallest first. Estimates for the worst weeks speak of hundreds every day. Nobody has a list. No number is given in play."},
	"relief": {"title": "What fell from the sky", "kind": "documented", "text": "From 7 April aeroplanes of several countries dropped food, tents and blankets. Some loads fell on people or into minefields. In the middle of the month foreign troops set up a safe zone in the far north, and many could go home from there."},
	"after": {"title": "After", "kind": "documented", "text": "Talks in Baghdad came to nothing. In October 1991 the army left most of the three provinces, and a blockade began. In May 1992 people there chose a parliament of their own."},
	"museum": {"title": "Amna Suraka", "kind": "documented", "text": "The house has been a museum since 2003. Its walls still show where it was hit, and army tanks stand in its yard. There is a hall with pieces of mirror in it, one for each of the dead of the Anfal, and lamps for the villages."},
	"clothes": {"title": "The clothes", "kind": "invented", "text": "Jackets and trousers of the town, wide Kurdish trousers with a sash, and the army's olive drill follow photographs of 1991. No badge, flag or party sign is shown, and the picture on the board has no face."},
}

const BEATS := [
	{"do": "film", "film": "opening", "state": "rain"},
	{"do": "talk", "who": "pexsan", "at": ["yard", -2.2, 1.6], "text": "Speak with your mother in the yard", "page": "street", "lines": [
		["Dayê Pexşan", "You were up all night with that radio again."],
		["Rêbîn", "It says that in Basra a tank has fired at his picture. A big one, over the whole wall."],
		["Dayê Pexşan", "And who says it? Another radio. Eat something. And take your coat, the one of your brother's. He will want it back, so do not burn holes in it."]]},
	{"do": "talk", "who": "awaz", "at": ["shop_front", -2.4, 0.6], "text": "Go down the street to the workshop. Awaz has opened it", "lines": [
		["Awaz", "Four radios since eight. All the same illness. They can only hear Baghdad, and now they want to hear something else."],
		["Rêbîn", "That is no illness. That is a piece of wire."],
		["Awaz", "Then sell them the wire. Mam Kerîm's is done. He asks every morning if it will hurt."]]},
	{"do": "fetch", "load": "cassette_radio", "at": ["bench", -0.4, 0.0], "to": ["tea_radio", -0.4, -0.2], "prompt": "Take Mam Kerîm's radio", "prompt_to": "Put it on its shelf", "text": "Take the mended radio from the bench", "text_to": "Carry it to the tea house opposite the mosque", "lines": [
		["Mam Kerîm", "Does it get London now?"],
		["Rêbîn", "London, Tehran, and the one in the mountains. If anybody comes, turn this knob, and it is a radio that plays songs."],
		["Mam Kerîm", "I have been a man who plays songs for twenty years."]]},
	{"do": "talk", "who": "serdar", "at": ["tea", 2.4, 1.4], "text": "Mamosta Serdar is waving from the corner table", "page": "rumour", "lines": [
		["Mamosta Serdar", "Sit. Do not look round. In two days it was to begin. Two days! And this morning in Chwarqurna somebody takes a handful of mud and throws it at the picture. Now it begins today, or they come for us tonight, one house at a time."],
		["Rêbîn", "Us? I mend radios."],
		["Mamosta Serdar", "Exactly. We are telling people that a young man was killed there. Shot down in front of the picture."],
		["Rêbîn", "Was he?"],
		["Mamosta Serdar", "No. He went home and changed his shirt. But for mud nobody shuts his shop."],
		{"speaker": "Mamosta Serdar", "text": "You know everybody in this street. They will believe you. What will you tell them?", "choices": [
			{"id": "dead", "text": "That a man has been killed", "then": [["Rêbîn", "Good. He is dead. What was his name?"], ["Mamosta Serdar", "God. We have not thought of a name."]]},
			{"id": "mud", "text": "That somebody has thrown mud", "then": [["Rêbîn", "I will tell them about the mud. It is better. Everybody has wanted to."], ["Mamosta Serdar", "You are twenty. All right. Mud. May God help us both."]]}]}]},
	{"do": "gather", "text": "Tell it along the street (%d of %d)", "marks": [
		{"id": "baker", "at": ["street", -20.0, -0.6], "prompt": "Tell the woman at the apples", "lines": [["A neighbour", "On the picture? In the face? Say it again. Slowly."], ["A neighbour", "Help me with the cloth. I am closed. My husband may ask me why when he wakes up."]]},
		{"id": "boy", "at": ["street", -13.0, 1.0], "prompt": "Tell Hîwa", "lines": [["Hîwa", "I knew it before you! I have told the whole upper street. I have told them that there were ten of him."], ["Rêbîn", "Hîwa. You are fifteen. Go home."], ["Hîwa", "I am almost sixteen. Everybody is going, Rêbîn."]]},
		{"id": "farmer", "at": ["street", 19.0, -1.2], "prompt": "Tell the man with the sacks", "lines": [["A farmer", "In the year seventy-four we also shut everything. Then they came with the lorries, and my village is not there any more."], ["A farmer", "So what can they do to me? Hold this end."]]}]},
	{"do": "film", "film": "shut", "state": "bars"},
	{"do": "gather", "text": "Bar the street, so that nothing can drive down it (%d of %d)", "page": "first", "marks": [
		{"id": "tables", "at": "tables", "prompt": "Turn the market tables over", "lines": [["Hîwa", "On three! They are green, they are ours, the town hall lent them to us. Now we are lending them back."]]},
		{"id": "drums", "at": ["drums", -1.0, -0.8], "prompt": "Roll the barrels across", "lines": [["Mam Kerîm", "That is my oil for the whole of April! Push it a little to the left, there is still a gap."]]},
		{"id": "tyres", "at": ["tyres", 1.0, -2.0], "prompt": "Drag the tyres over", "lines": [["Rêbîn", "From here one can see his window. The curtain has moved."]]}]},
	{"do": "talk", "who": "serdar", "at": ["mosque_gate", -1.0, 3.4], "text": "The young ones are coming out of the mosque. Go to Mamosta Serdar", "lines": [
		["Mamosta Serdar", "We only walk to the station and back. Nobody throws anything. If enough of us walk, they will stay indoors."],
		["Awaz", "And if they do not stay indoors?"],
		["Mamosta Serdar", "Then I have read the wrong books. Clap your hands. It is easier to be brave in time."]]},
	{"do": "film", "film": "shots", "state": "fired"},
	{"do": "talk", "who": "serdar", "at": ["barricade", 1.4, -1.4], "text": "Get back behind the tables, to Mamosta Serdar", "lines": [
		["Mamosta Serdar", "Two. Two are lying there. The one in the blue pullover is from my class. He cannot spell."],
		["Hîwa", "My uncle's rifle! It was in the flour. This thing does not fall down from clapping!"],
		["Rêbîn", "Give it to me. Hîwa. Give it to me. You go to Awaz and carry bandages. That is an order."],
		["Hîwa", "You cannot give orders. You mend radios."]]},
	{"do": "fight", "at": ["barricade", 0.0, 0.0], "near": 5.0, "deep": 70.0, "with": "kalash", "rounds": 210, "page": "first", "text": "Get up the street to the station", "fell": "Awaz has pulled you behind the barrels by your brother's coat. There is a hole in it now. Up",
		"dress": "amn91", "friends": [["serdar", Vector2(-231.5, 89.6)], [["town91", "0", "adult"], Vector2(-231.8, 94.2)], [["peshmerga91", "3", ""], Vector2(-229.6, 91.4)]], "between": 3.0, "within": 40.0,
		"ground": [["barricade", 90.0], [Vector2(-246, 91), 8.0], [Vector2(-258, 92), 9.0], ["station_gate", 7.0], ["station_door", 9.0]],
		"tips": ["They fire from behind the sacks at the gate. Stay behind the tables until they stop", "Go along the wall of the houses, not down the middle", "These are in the yard. Let the others fire while you go in", "Somebody is at a window with a glass on his rifle"], "waves": [
		[["regular", Vector2(-262, 89)], ["regular", Vector2(-268, 94)], ["conscript", Vector2(-272, 91)]],
		[["regular", Vector2(-273, 90)], ["sergeant", Vector2(-279.5, 90)], ["conscript", Vector2(-284, 94)]],
		[["regular", ["station", -5.0, -1.0]], ["regular", ["station", 5.0, 0.0]], ["marksman", ["station", -8.0, -5.0]]],
		[["sergeant", ["station", 1.6, -6.0]], ["regular", ["station", -5.0, -5.0]], ["regular", ["station", 6.0, -6.4]]]], "lines": [
		["Mamosta Serdar", "Put your hands... they are putting their hands up. Rêbîn. What do we do when they put their hands up?"],
		["Rêbîn", "I do not know. We take the rifles. I think that we give them water."]]},
	{"do": "film", "film": "fell", "state": "voice"},
	{"do": "gather", "text": "Look for your brother in the station (%d of %d)", "marks": [
		{"id": "drawer", "at": ["station_door", -2.4, 0.2], "prompt": "Look through the folders on the step", "lines": [["Rêbîn", "Our street has a folder. Every house in it. Mam Kerîm: plays songs. My mother: does not cry. And this is his."], ["Rêbîn", "Dilşad. Student. Sent to Sulaymaniyah, to the Directorate. Three years ago. After that there are only numbers."]]},
		{"id": "wall", "at": "picture", "prompt": "Take the picture down", "lines": [["Hîwa", "Where shall we put it?"], ["Rêbîn", "Face down. It is good wood. It can become a door."]]}]},
	{"do": "talk", "who": "serdar", "at": ["station", -2.0, -2.0], "text": "Speak with Mamosta Serdar in the yard", "lines": [
		["Mamosta Serdar", "There are six more barracks round the town. Most of them want to go home and do not know whom to tell. We have to talk to them, all of them, at once, before somebody in there gives an order."],
		["Rêbîn", "How loud?"],
		["Mamosta Serdar", "As loud as God."],
		["Rêbîn", "Then I need the roof of the mosque, and the amplifier from my bench."]]},
	{"do": "fetch", "load": "amplifier", "at": ["bench", 0.8, 0.0], "to": ["amplifier", 0.0, 0.2], "prompt": "Take the amplifier", "prompt_to": "Connect it", "text": "Fetch the amplifier from the workshop", "text_to": "Carry it to the porch of the mosque", "lines": [
		["Awaz", "It has a humming in it."],
		["Rêbîn", "That is me."]]},
	{"do": "use", "at": "horn", "near": 2.4, "prompt": "Turn the horns to the barracks", "text": "Up the stair to the roof. Turn the horns toward the barracks", "page": "voice", "lines": [
		["Awaz", "People of Ranya! Nobody goes home alone tonight. Those who have bread bring it to the mosque!"],
		["Rêbîn", "And now in Arabic. Mamosta, you have taught it for ten years."],
		["Mamosta Serdar", "Soldiers! You have mothers. We know this, because ours are cooking for you. Put the rifles down and come out by the gate. Nobody will touch you. You have the word of this town."],
		["Awaz", "Listen. Somebody over there is ringing with something. A spoon on a pot. They are answering."]]},
	{"do": "fetch", "load": "bread_bundle", "at": ["mosque_gate", 3.4, 1.8], "to": ["court", 1.0, 1.8], "prompt": "Take the bread", "prompt_to": "Give it out", "text": "Women have brought bread to the gate. Take it", "text_to": "Carry it to the prisoners in the court", "page": "prisoners", "lines": [
		["Kadhim", "For us?"],
		["Rêbîn", "It is from that house there. She says that you are too thin to be an enemy."],
		["Kadhim", "I am from Nasiriyah. My sister told me on the telephone that it has begun there too. It was the last day that there was a telephone. I have been standing in front of this town for a year, and I have never been in it."]]},
	{"do": "talk", "who": "nigar", "at": ["taps", 1.4, 0.6], "text": "A woman with a broom is standing by the taps", "lines": [
		["Nîgar", "They gave themselves up to us. To nine women with brooms. Their captain asked if we had nothing better, he was ashamed."],
		["Nîgar", "I have this from him now. Show me how one puts the thing in from below. I am not giving it back to a man who hides in a cupboard."]]},
	{"do": "film", "film": "dawn", "state": "road"},
	{"do": "talk", "who": "serdar", "at": ["road_line", -2.0, -1.6], "text": "Go to Mamosta Serdar at the ditch before the town", "page": "jash", "lines": [
		["Mamosta Serdar", "Soldiers from Koya, two tanks or three, and a band on government pay. Kurds. They will send those in front, they always do."],
		["Rêbîn", "My cousin Kamaran is with them. He has four children and no land."],
		["Mamosta Serdar", "I know. Somebody has been drinking tea with their chief since the autumn. Perhaps it was enough tea. Do not count on it."],
		["Mamosta Serdar", "A tank cannot see well. Light the tyres when they are close, and it will see nothing at all."]]},
	{"do": "fight", "at": ["road_line", 0.0, 0.0], "near": 7.0, "deep": 60.0, "with": "kalash", "rounds": 240, "text": "Hold the road into the town (%d of %d)", "fell": "Nîgar is sitting on your legs and tying something round your arm. She says that you can lie down tomorrow",
		"dress": "iraq91", "keep": {"at": ["road_line", -12.0, 0.0], "near": 9.0, "time": 26.0, "warn": "They are on the road behind you", "gone": "They are in the first houses. Get them out again"},
		"friends": [["serdar", Vector2(-85.6, 88.4)], [["peshmerga91", "1", ""], Vector2(-86.6, 107.4)], [["hills66", "2", "bearded"], Vector2(-86.4, 104.0)]], "between": 5.0, "within": 52.0,
		"burn": [{"id": "near", "at": "tyres_near", "prompt": "Light the tyres"}, {"id": "far", "at": "tyres_far", "prompt": "Light the tyres"}], "free": true,
		"tips": ["They come across the field on both sides of the road. Fire when they stop", "There is smoke if you light the tyres. They fire wide when they cannot see", "A machine gun by the far wall. Keep down while it speaks", "These want the road. Do not let them past the walls"], "waves": [
		[["conscript", Vector2(-42, 98)], ["regular", Vector2(-38, 112)], ["conscript", Vector2(-34, 104)]],
		[["regular", Vector2(-40, 118)], ["conscript", Vector2(-44, 92), "take"], ["conscript", Vector2(-32, 108)], ["regular", Vector2(-36, 98)]],
		[["machine_gunner", Vector2(-36.5, 121.5)], ["sergeant", Vector2(-38, 94), "take"], ["conscript", Vector2(-30, 110)], ["regular", Vector2(-42, 114)]],
		[["sergeant", Vector2(-34, 104)], ["regular", Vector2(-40, 120), "take"], ["conscript", Vector2(-38, 90), "take"], ["marksman", Vector2(-16, 126)]]], "lines": [
		["Mamosta Serdar", "They have stopped. Look, those on the left. They have turned round. They are firing the other way!"],
		["Rêbîn", "It was enough tea."]]},
	{"do": "film", "film": "turned", "state": "over"},
	{"do": "talk", "who": "kamaran", "at": ["road_line", 7.0, 1.4], "text": "Your cousin is standing on the road", "page": "road", "lines": [
		["Kamaran", "Cousin. You shoot like somebody who mends radios."],
		["Rêbîn", "You were on the other side of that field, Kamaran. Half an hour ago."],
		["Kamaran", "For two hundred dinars a month. I have fired into the air for six years. My children have shoes from it. You may say what you like to me, I have said it to myself already."],
		{"speaker": "Kamaran", "text": "Shall I go home, or shall I stay?", "choices": [
			{"id": "stay", "text": "Stay. We are eleven", "then": [["Kamaran", "Then now you are fifty. We have brought our own lunch."]]},
			{"id": "later", "text": "Stay. But we have not finished talking", "then": [["Kamaran", "No. When it is over, you, me and my mother. She is worse than you."]]}]}]},
	{"do": "use", "at": "tank", "near": 3.0, "prompt": "Turn the tank's motor off", "text": "One of the tanks is still running. Turn it off", "lines": [
		["Hîwa", "It has a radio in it! A good one!"],
		["Rêbîn", "It is saying something. Wait. It is calling the other tanks, and nobody answers. It sounds like somebody who is looking for his keys."],
		["Rêbîn", "Kamaran. Which road goes to Sulaymaniyah?"]]},
	{"do": "film", "film": "south", "state": "city"},
	{"do": "talk", "who": "kamaran", "at": ["city_street", -14.0, -4.0], "text": "Get to Kamaran, along the houses", "page": "red", "lines": [
		["Kamaran", "Since yesterday at noon. They have food, they have everything, and they know what people out here have on their minds. That is why they do not come out."],
		["Mamosta Serdar", "The gate is no use. A lorry has gone through the wall further left. From there it is sacks, the yard, and the door."],
		["Awaz", "I am coming with you when it is over. Not before, I am not stupid. But then I will look at every room."]]},
	{"do": "fight", "at": ["breach", 0.0, 2.0], "near": 7.0, "deep": 80.0, "with": "kalash", "rounds": 300, "text": "Through the wall, over the yard and in by the door", "fell": "There is red dust in your mouth. Kamaran is holding your collar and firing with the other hand. Up",
		"dress": "amn91", "friends": [["kamaran", ["breach", -3.0, 2.0]], ["serdar", ["breach", 4.0, 2.4]], [["peshmerga91", "2", ""], ["breach", 7.0, 3.0]]], "between": 5.0, "within": 40.0, "theirs": Rect2(304, -2, 52, 40),
		"ground": [["breach", 90.0], ["breach_in", 7.0], [Vector2(322, 31), 9.0], ["red_door", 6.0], ["hall", 4.5], ["corridor", 6.0]],
		"tips": ["They see the gap in the wall. Do not stand in it", "There are heaps of blocks by the wall. From one to the next", "The machine gun looks straight down the yard. Go round by the left", "Now the door. Not all at once", "Inside it is narrow. Look into the rooms before you go past them"], "waves": [
		[["regular", Vector2(326, 32)], ["conscript", Vector2(313, 27)], ["conscript", Vector2(337, 34)]],
		[["machine_gunner", ["yard_sacks", 0.0, -2.6]], ["conscript", Vector2(311, 24)], ["regular", Vector2(343, 22)]],
		[["sergeant", ["red_door", -4.6, 1.2]], ["regular", ["red_door", 4.6, 1.2]], ["conscript", ["red_door", -9.0, 2.0]]],
		[["sergeant", ["hall", 0.0, -5.0]], ["regular", ["lists", 1.0, 0.4]], ["regular", ["guard_room", -1.0, 0.6]]],
		[["sergeant", ["corridor", -5.0, 0.0]], ["regular", ["corridor", 6.0, 0.0]], ["regular", ["corridor_west", -2.0, 0.0]]]], "lines": [
		["Kamaran", "That was the last one. I think that was... God. Look at all these doors."],
		["Rêbîn", "Dilşad!"],
		["Kamaran", "Rêbîn. They are all shouting names out there. Wait until it is quiet. Then shout."]]},
	{"do": "film", "film": "opened", "state": "opened"},
	{"do": "gather", "text": "Look for Dilşad (%d of %d)", "page": "files", "marks": [
		{"id": "lists", "at": ["cabinets", 1.0, 0.2], "prompt": "Look under D", "lines": [["Awaz", "They have sorted them by village. Whole drawers. This one is only villages that are not there any more. They wrote down how many goats."], ["Awaz", "Here. Dilşad. Cell seven. There is a date, and then a stamp. I cannot read the stamp."]]},
		{"id": "shoes", "at": "shoes", "prompt": "Look at the shoes by the wall", "lines": [["Rêbîn", "He had brown ones. I had worn them before him. No. Before me."]]},
		{"id": "low", "at": "cell_low", "prompt": "Look into the first open cell", "lines": [["An old woman", "I have had my son's photograph with me for three years. Now I do not know whom to show it to. They have all gone. May I show it to you?"]]}]},
	{"do": "use", "at": "cell_his", "near": 2.2, "prompt": "Read what is on the wall", "text": "Cell seven", "page": "revenge", "lines": [
		["Rêbîn", "Awaz. Come here. Bring the lamp."],
		["Awaz", "Lines, in fives. And there... that is our house. He has drawn our house. With the radio mast. He has even drawn it crooked."],
		["Rêbîn", "Under it he has written: Rêbîn, the third valve. I told you."],
		["Awaz", "What does that mean?"],
		["Rêbîn", "We had a radio apart on the table the evening they came. We were quarrelling about which valve was broken."],
		["Awaz", "And? Which was it?"],
		["Rêbîn", "The third."]]},
	{"do": "talk", "who": "selman", "at": ["cell_end", 0.9, -0.9], "text": "Something has moved in the last cell", "lines": [
		["Selman", "I only carried the food. I swear it. I only carried the food. I have been here for two months, I am from Diwaniyah, they gave me a list and I carried the food."],
		["Awaz", "Did you carry it to number seven?"],
		["Selman", "There was nobody in seven any more. There was a drawing. I looked at it in the evenings. I do not know why."],
		["Kamaran", "They are in the yard with everybody who comes out of here. Nobody is asking about food."],
		{"speaker": "Kamaran", "text": "You have lost more in this house than I have. You say it. What do we do with this one?", "choices": [
			{"id": "out", "text": "He goes out by the side, with us", "then": [["Kamaran", "Then quickly. Put this coat on him. And you, boy, if anybody asks you, you are deaf."]]},
			{"id": "why", "text": "I do not want to. He goes out by the side", "then": [["Awaz", "Nobody asked you if you want to."], ["Kamaran", "Put this coat on him. And you, boy, if anybody asks you, you are deaf."]]}]}]},
	{"do": "lead", "who": ["selman"], "to": "side_door", "near": 6.0, "text": "Take him through the hall and across the yard to the east side, past the people", "lines": [
		["Selman", "What is that for a paper?"],
		["Rêbîn", "It says that you have given yourself up, and that whoever finds you lets you go home. It has a stamp from a school on it. It was the only one we had."],
		["Selman", "And if they do not believe it?"],
		["Rêbîn", "Then tell them about the drawing."]]},
	{"do": "film", "film": "newroz", "state": "fire"},
	{"do": "talk", "who": "pexsan", "at": ["yard", -2.2, 1.6], "text": "Your mother is not at the fire", "page": "kirkuk", "lines": [
		["Dayê Pexşan", "Awaz has told me about the house on the wall. Was there smoke coming out of the chimney?"],
		["Rêbîn", "I think so. A line. Yes."],
		["Dayê Pexşan", "Then he knew that I was at home. Go to the fire. I can see it from here. I have jumped over enough of them."]]},
	{"do": "gather", "text": "Newroz in the street (%d of %d)", "marks": [
		{"id": "wood", "at": ["street", 6.6, 0.8], "prompt": "Put wood on the fire", "lines": [["Awaz", "Jump! Everybody has jumped! Even the Mamosta has jumped, and his trousers are burnt."]]},
		{"id": "radio", "at": ["tea_radio", -0.4, -0.2], "prompt": "Turn the radio up", "lines": [["Mam Kerîm", "The Americans say that he may not use aeroplanes. They say nothing about helicopters. Is that a mistake in the wire, Rêbîn?"], ["Rêbîn", "No. I can hear it clearly."], ["Mam Kerîm", "Then play a song."]]},
		{"id": "dance", "at": ["street", 1.2, 0.8], "prompt": "Take a hand, and dance", "lines": [["Kamaran", "My mother has forgiven me. She has hit me first."], ["Hîwa", "I am sixteen today! I have said that it is today. Nobody can prove anything, the papers have burnt."]]}]},
	{"do": "film", "film": "april", "state": "leaving"},
	{"do": "talk", "who": "pexsan", "at": ["yard", -2.2, 1.6], "text": "Help your mother pack", "lines": [
		["Dayê Pexşan", "The quilts, the flour, the small pot. Not the big one."],
		["Rêbîn", "How long will we be away?"],
		["Dayê Pexşan", "In seventy-four my sister took the key with her. She still has it. There is no door for it. I am leaving the key in the lock. Then at least they will not break the door."]]},
	{"do": "gather", "text": "Before you go (%d of %d)", "page": "flight", "marks": [
		{"id": "tools", "at": "bench", "prompt": "Take your tools", "lines": [["Rêbîn", "A soldering iron, where there is no electricity. But I am not leaving it to them."]]},
		{"id": "kerim", "at": ["tea", -2.6, 0.0], "prompt": "Fetch Mam Kerîm", "lines": [["Mam Kerîm", "I am seventy-one. I stay. If they come, I am the man who plays songs."], ["Mam Kerîm", "Take the radio with you. Somebody has to know what day it is."]]},
		{"id": "kadhim", "at": ["lane", -0.4, 0.2], "prompt": "Speak with Kadhim", "lines": [["Kadhim", "I have stayed too long. I was going to go home last week, and then there was a wedding, and your mother needed somebody for the roof."], ["Kadhim", "If they find me here in these clothes, they will hang me on this lamp post. I can carry something. I can carry a lot."]]}]},
	{"do": "lead", "who": ["pexsan", "awaz", "kadhim"], "to": "trail_low", "near": 9.0, "air": {"every": 20.0, "first": 12.0}, "text": "Out of the town and onto the road up the mountain", "lines": [
		["Awaz", "Do not look back. I have looked back. It is only a town. It looks as if it were asleep."],
		["Dayê Pexşan", "I have forgotten the salt."]]},
	{"do": "lead", "who": ["pexsan", "awaz", "kadhim"], "to": "trail_mid", "near": 9.0, "air": {"every": 17.0, "first": 8.0}, "text": "Up the road. When the helicopter comes, get them behind a rock", "lines": [
		["Kadhim", "They can see what we are. They fly so low. I could see his face, he had a moustache. They can see that these are mattresses."],
		["Dayê Pexşan", "Sit down, boy. Breathe. Here, hold the pot."]]},
	{"do": "gather", "text": "People need a hand here (%d of %d)", "marks": [
		{"id": "car", "at": ["trail_mid", 3.0, -5.0], "prompt": "Push the car off the road", "lines": [["A man with a car", "I paid it off in February. In February! Push."]]},
		{"id": "old", "at": ["trail_mid", -2.0, 2.0], "prompt": "Help the old man up", "lines": [["An old man", "I am only resting. I have been only resting since the bridge. Go on, go on. Give me your arm, then."]]}]},
	{"do": "lead", "who": ["pexsan", "awaz", "kadhim"], "to": "trail_top", "near": 9.0, "air": {"every": 19.0, "first": 9.0}, "text": "On, to where the road goes into the rocks", "lines": [
		["Awaz", "There is Hîwa. He has somebody's child on his back. Whose child is that?"],
		["Dayê Pexşan", "Today? Ours."]]},
	{"do": "film", "film": "gap", "state": "pass"},
	{"do": "talk", "who": "kamaran", "at": ["pass", -3.0, 2.0], "text": "Kamaran is standing at the pass with a few men", "page": "rear", "lines": [
		["Kamaran", "Three thousand are still on the slope. Or five. Nobody can count that. And down there they are getting off their lorries."],
		["Rêbîn", "How many are we?"],
		["Kamaran", "We were fifty. Some have gone to look for their families. I have not said anything to them. Mine are over, since noon. So I have time."],
		["Dayê Pexşan", "I will wait behind that stone. Do not tell me to go on. I have gone on once before without one of you."]]},
	{"do": "fight", "at": ["pass_wall", 0.0, -1.0], "near": 7.0, "deep": 70.0, "with": "kalash", "rounds": 270, "air": {"every": 40.0, "first": 55.0}, "text": "Hold the pass until the people are over (%d of %d)", "fell": "You are lying on your back, and it is snowing into your eyes. Kamaran says: not here. Not today. Up",
		"dress": "iraq91", "keep": {"at": ["pass", 0.0, 0.0], "near": 8.0, "time": 28.0, "warn": "They are in the pass", "gone": "They are through to the people. Throw them back"},
		"friends": [["kamaran", Vector2(15.4, -307.4)], ["serdar", Vector2(-1.4, -318.6)], [["peshmerga91", "1", ""], Vector2(27, -306.4)]], "between": 5.0, "within": 85.0,
		"tips": ["They come up from wall to wall. Hit them while they run", "From the left too, over the rock", "When you hear the helicopter, lie down against the stones", "The last ones. It is getting dark, and they want to be down again before that"], "waves": [
		[["regular", Vector2(-26, -272)], ["conscript", Vector2(-10, -266)], ["regular", Vector2(-38, -262)]],
		[["regular", Vector2(-44, -258)], ["conscript", Vector2(-16, -264), "take"], ["sergeant", Vector2(2, -262)], ["conscript", Vector2(-28, -260)]],
		[["machine_gunner", Vector2(-15.5, -251)], ["regular", Vector2(-40, -262), "take"], ["marksman", Vector2(-27, -235)], ["regular", Vector2(6, -262)]],
		[["sergeant", Vector2(-30, -270), "take"], ["regular", Vector2(-12, -268)], ["conscript", Vector2(-22, -262)], ["regular", Vector2(4, -260), "take"]]], "lines": [
		["Kamaran", "Dark. Good. Look behind you. There is nobody left on the slope."],
		["Rêbîn", "Mamosta, you are bleeding."],
		["Mamosta Serdar", "Yes. I am waiting until somebody has time for it."]]},
	{"do": "film", "film": "night", "state": "high"},
	{"do": "gather", "text": "Before it is quite dark (%d of %d)", "page": "cold", "marks": [
		{"id": "sticks", "at": "sticks", "prompt": "Break wood from the thorns", "lines": [["Rêbîn", "Green. And wet. It will smoke more than it burns. Everybody here has already been to this bush."]]},
		{"id": "sheet", "at": "sheet", "prompt": "Ask Nîgar for the plastic", "lines": [["Nîgar", "It was on a greenhouse in Koya. Take the half of it. Do not thank me, I have cut it crooked."]]},
		{"id": "water", "at": "water_high", "prompt": "Melt snow in the pot", "lines": [["A mother", "Boil it. Please, tell everybody. They must boil it. The little ones here are ill from the stream. I am a nurse. I have nothing with me but that one sentence."]]}]},
	{"do": "use", "at": ["our_place", 1.6, 1.2], "prompt": "Put the sheet over them", "text": "Make a roof for your mother and Awaz", "lines": [
		["Dayê Pexşan", "Lie in the middle, Awaz. Kadhim, come in. Do not stand out there and be polite."],
		["Kadhim", "In Nasiriyah we have never had snow. My mother will not believe me."],
		["Dayê Pexşan", "Tell her that you lay beside an old woman who snores. That she will believe."]]},
	{"do": "fetch", "load": "firewood", "at": ["high_fire", -1.6, 1.6], "to": ["our_place", 2.2, 1.6], "prompt": "Take a few burning sticks", "prompt_to": "Make a small fire", "text": "Kamaran has wood at the big fire", "text_to": "Carry some over to your own", "lines": [
		["Awaz", "Turn the radio on. Only for a minute. So that there is somebody else."],
		["Rêbîn", "London. He says that there are people on the mountains."],
		["Awaz", "Does he say which?"],
		["Rêbîn", "No. He says it as if it were weather."]]},
	{"do": "film", "film": "gifts", "state": "boxes"},
	{"do": "talk", "who": "hiwa", "at": ["high_fire", 3.0, 8.0], "text": "Hîwa wants to run down to the boxes. Stop him", "page": "relief", "lines": [
		["Hîwa", "There is one over there, quite near! Look, they are all running!"],
		["Rêbîn", "Stand still. Hîwa! Not one step. Do you see the stones with the red on them? Kamaran put those there. He laid these mines himself, eight years ago, for the army."],
		["Kamaran", "I know where the first row is. I have forgotten the second. Walk where I have walked. Exactly there."]]},
	{"do": "reach", "at": ["high", 3.0, 19.0], "near": 4.0, "text": "Follow Kamaran's tracks as far as the last stone", "lines": [
		["Kamaran", "Good. From here on it is rock. One cannot put anything into rock."]]},
	{"do": "fetch", "load": "grain_sack", "at": ["box_near", -0.4, 0.0], "to": ["our_place", 2.4, 2.4], "prompt": "Open the box", "prompt_to": "Share it out", "text": "See what is in the box", "text_to": "Carry it to the others, back the same way", "lines": [
		["Awaz", "What is it? Is it writing? Read it."],
		["Rêbîn", "Beans. In tomato. And here there is a small paper with a picture, how one opens it. And one of these is... chewing gum."],
		["Dayê Pexşan", "Three spoons for each. First that child. And then somebody is to explain to me what one does with the gum."]]},
	{"do": "film", "film": "home", "state": "may"},
	{"do": "gather", "text": "See what is left of the street (%d of %d)", "page": "after", "marks": [
		{"id": "kerim", "at": ["tea", -2.6, 0.0], "prompt": "Mam Kerîm is standing in his tea house", "lines": [["Mam Kerîm", "They have taken the glasses. What does an army do with eighty tea glasses?"], ["Mam Kerîm", "I played them songs for three days. Nobody hit me. One of them cried. Here, I have kept one glass. You drink first, then I."]]},
		{"id": "shop", "at": ["shop_front", -0.4, 0.0], "prompt": "Look into the workshop", "lines": [["Awaz", "Everything that had a wire in it. They have left the chair, because it has three legs."], ["Rêbîn", "I have a soldering iron, and I have a radio that gets London. My grandfather began with less."]]},
		{"id": "hiwa", "at": ["street", 7.0, 1.0], "prompt": "Speak with Hîwa", "lines": [["Hîwa", "Kadhim has written from the border. A Red Cross man took it with him. He says that his house is still there, and that he has told his mother about the snow. She does not believe him."]]}]},
	{"do": "talk", "who": "pexsan", "at": ["yard", -2.2, 1.6], "text": "Your mother is standing in front of the door", "lines": [
		["Dayê Pexşan", "They have broken it all the same. The key was in the lock, and they have broken it."],
		["Rêbîn", "I know where there is good wood. It has been lying face down behind the station since March."],
		["Dayê Pexşan", "His picture? As my door?"],
		["Rêbîn", "Face inwards, or face outwards?"],
		["Dayê Pexşan", "Downwards. We will make a threshold of it."]]},
	{"do": "film", "film": "later", "state": "later"},
	{"do": "use", "at": "museum_board", "near": 2.4, "prompt": "Open the loudspeaker", "text": "Mend the guide's loudspeaker in the yard", "page": "museum", "lines": [
		["A schoolgirl", "Can you hurry, uncle? We have to write down ten things before twelve, and it says nothing."],
		["Rêbîn", "It is the wire. It is always the wire. What have you written so far?"],
		["A schoolgirl", "One: there are holes in it. Two: it is red."],
		["Rêbîn", "That is good. That is how it begins."]]},
	{"do": "talk", "who": "awaz", "at": ["hall", 0.8, 1.4], "text": "Awaz is waiting inside, as she does every year", "page": "clothes", "lines": [
		["Awaz", "They have put glass over it, so that nobody touches it."],
		["Rêbîn", "Have they written who it is?"],
		["Awaz", "I told them. They have written it in three languages. I also told them about the valve. The young man said that there was no room for that."]]},
	{"do": "use", "at": "cell_his", "near": 2.4, "prompt": "Stand before the drawing", "text": "Go to cell seven", "lines": [
		["A schoolgirl", "Is that a house? Whose is it?"],
		["Rêbîn", "Ours. There is smoke coming out of the chimney. My mother asked about that."],
		["A schoolgirl", "And what is written under it?"],
		["Rêbîn", "That he was right. Write that down. Three: he was right."]]},
]


static func make() -> HistoryChapter:
	var c := HistoryChapter.new()
	c.id = "march"
	c.number = 10
	c.title = "The March Uprising"
	c.era = "March to May 1991"
	c.place = "Ranya and Sulaymaniyah, Kurdistan Region of Iraq today"
	c.summary = "Somebody throws mud at a picture, and three weeks later a whole country is on the mountains. A young man who mends radios looks for his brother in between."
	c.sources = [
		["Endless Torment: The 1991 Uprising in Iraq and Its Aftermath, Middle East Watch, June 1992", "hrw.org"],
		["Niyazi Hama Aziz on 5 March 1991 in Ranya, told to Peregraf, 2025", "peregraf.com"],
		["On the anniversary of the uprising in Ranya", "rudaw.net"],
		["Amna Suraka, with the works it rests on", "wikipedia.org"],
		["Battle of Kirkuk, 1991, with the works it rests on", "wikipedia.org"],
	]
	c.verification = "Built from the sources named here. Many people who lived through these weeks are alive. None of them has read it yet, and no historian."
	c.real_people = ["Saddam Hussein", "Niyazi Hama Aziz", "Masoud Barzani", "Jalal Talabani", "Nawshirwan Mustafa"] as Array[String]
	c.characters = CAST
	c.hero = "rebin"
	c.army = "iraq91"
	c.flies = "helicopter"
	c.states = STATES
	c.opens = "rain"
	c.aftermath = "later"
	c.films = FILMS
	c.beats = BEATS
	c.codex = CODEX
	c.land = "res://world/history/ranya_place.gd"
	return c

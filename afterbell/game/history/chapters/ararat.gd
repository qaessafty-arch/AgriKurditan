class_name AraratChapter
extends RefCounted
## Chapter 7 of the anthology: the uprising at Mount Ararat, lived by a
## herding family that goes up to the same pasture every summer until it is
## parted there in September 1930, and by the one of them who comes back.
## Everybody who speaks is invented, on every side. Ihsan Nuri and Ibrahim
## Heski are named in the archive's pages; two people far off by a flag are all
## that is shown of them, and no words are given to them.
##
## Places: a name is a spot of AraratTents or AraratWar, [name, east, south] is
## beside one, a Vector2 is a point on the land.

const CAST := {
	"miran": {"name": "Mîran", "looks": ["herder30", "2", "young"]},
	"gule": {"name": "Gulê", "looks": ["herder30", "1", ""]},
	"zere": {"name": "Zerê", "looks": ["band30", "1", ""]},
	"berfin": {"name": "Berfîn", "looks": ["herder30", "3", ""]},
	"evdo": {"name": "Kalo Evdo", "looks": ["herder30", "0", "elder"]},
	"heso": {"name": "Heso", "looks": ["herder30", "2", "adult"]},
	"seydo": {"name": "Seydo", "looks": ["city25", "1", "adult"]},
	"nazli": {"name": "Nazlî", "looks": ["herder30", "1", ""]},
	"cemal": {"name": "Cemal", "looks": ["airman32", "0", "young"]},
	"officer": {"name": "Lieutenant", "looks": ["officer25", "1", "adult"]},
	"rojin": {"name": "Rojîn", "looks": ["herder30", "3", ""]},
	"old_berfin": {"name": "Berfîn", "looks": ["herder30", "1", ""]},
}

const JUNE := {"dryness": 0.10, "leaves": 0.9, "snow_line": 700.0}
const JULY := {"dryness": 0.42, "leaves": 1.0, "snow_line": 800.0}
const SEPTEMBER := {"dryness": 0.78, "leaves": 0.6, "snow_line": 760.0}
const PASTURES := Rect2(-190, -190, 340, 330)
const ALL := Rect2(-470, -470, 900, 920)

const CAMPERS := [["herder30", 1, ["churn", 0.0, 0.4], 180, "Fixing_Kneeling"], ["herder30", 0, ["pasture", 9.0, -4.0], 210], ["herder30", 2, ["pasture", -12.0, 4.0], 120, "carry", ["pool", -3.0, 2.0]], ["herder30", 3, ["pasture", 14.0, 6.0], 300], ["herder30", 1, ["pasture", -18.0, 8.0], 60, "Fixing_Kneeling"]]
const FIGHTERS := [["band30", 0, ["camp_fire", 1.6, -0.6], 280, "Sitting_Idle"], ["band30", 2, ["camp_fire", 0.5, 1.6], 190, "Sitting_Idle"], ["band30", 3, ["camp", 6.0, -3.0], 220], ["band30", 1, ["cave", 2.0, 0.6], 200], ["band30", 0, ["cave", -2.4, 1.2], 160]]
## Two people by the flag, too far off to be known.
const AT_FLAG := [["band30", 0, ["flag", 1.6, 0.8], 200], ["city25", 3, ["flag", 2.6, 0.2], 210]]
const DRIVEN := [["herder30", 1, ["pasture", 5.0, 3.0], 250, "Sitting_Idle"], ["herder30", 0, ["pasture", 7.0, 5.0], 230, "Sitting_Idle"], ["herder30", 3, ["pasture", 4.0, 6.4], 300, "Sitting_Idle"], ["herder30", 1, ["pasture", 8.6, 1.6], 260, "Sitting_Idle"]]

const STATES := {
	"arrive": {"enter": [["low", -8.0, 4.0], 120], "hour": 8.4, "weather": "clear", "season": JUNE, "arriving": true, "bounds": Rect2(-330, -40, 330, 420), "sound": ["birds", "wind"],
		"flock": ["low", 14.0, 8.0], "beasts": [["mule", ["low", 3.0, 4.6], 120, true]],
		"people": {"evdo": [["low", 1.0, 0.0], 290], "gule": [["low", 3.4, 2.6], 300], "berfin": [["low", 6.0, 0.4], 250]},
		"folk": [["herder30", 0, ["pasture", 9.0, -4.0], 210], ["herder30", 1, ["pasture", -18.0, 8.0], 60, "Fixing_Kneeling"]]},
	"pasture": {"enter": [["home", 1.0, 3.0], 0], "hour": 10.2, "weather": "clear", "season": JUNE, "bounds": PASTURES, "sound": ["birds", "wind"], "fires": ["home_fire"],
		"flock": ["fold", 0.0, 0.0], "beasts": [["dog", ["home", 4.6, 3.6], 200], ["mule", ["pasture", 18.0, -2.0], 100, true]],
		"people": {"gule": [["loom", 1.0, 0.0], 270, "Fixing_Kneeling"], "evdo": [["home", -2.2, 4.0], 30, "Sitting_Idle"], "berfin": [["fold_gate", 0.0, 0.0], 230], "zere": [["pasture_edge", 0.0, 0.0], 30]},
		"folk": CAMPERS},
	"evening": {"enter": [["home", 1.0, 4.0], 0], "hour": 20.1, "weather": "clear", "season": JUNE, "bounds": PASTURES, "sound": ["wind"], "fires": ["home_fire"],
		"flock": ["fold", 0.0, 0.0], "beasts": [["dog", ["home", 4.6, 3.6], 200]],
		"people": {"evdo": [["home_fire", -1.5, 0.6], 90, "Sitting_Idle"], "gule": [["home_fire", -0.6, -1.5], 20, "Sitting_Idle"], "zere": [["home_fire", 1.6, -0.5], 290, "Sitting_Idle"], "seydo": [["home_fire", 1.2, 1.3], 220, "Sitting_Idle"], "berfin": [["home", -1.0, 0.4], 20]},
		"folk": [["herder30", 0, ["home_fire", 2.8, 0.8], 260, "Sitting_Idle"], ["herder30", 2, ["home_fire", -2.6, 1.9], 120, "Sitting_Idle"], ["herder30", 1, ["home_fire", -2.0, -1.4], 50, "Sitting_Idle"]]},
	"raid": {"enter": [["home", 1.0, 3.0], 0], "hour": 5.1, "weather": "cloudy", "season": JULY, "bounds": PASTURES, "sound": ["wind"],
		"flock": ["pool_side", 0.0, 6.0],
		"people": {"evdo": [["pool_side", -1.0, 0.6], 60], "zere": [["pool_wall", -1.4, 0.0], 90], "heso": [["pool_left", 0.0, 0.0], 90]}},
	"camp": {"enter": [["camp", 4.0, 5.0], 320], "hour": 9.6, "weather": "clear", "season": JUNE, "fighters": true, "bounds": Rect2(-330, -330, 200, 230), "sound": ["wind"], "fires": ["camp_fire"],
		"beasts": [["mule", ["camp", 10.0, 3.0], 250, true]], "horse": ["camp", 12.0, 0.0],
		"people": {"zere": [["camp", 1.4, 1.0], 150], "seydo": [["press", 0.0, 0.4], 200], "heso": [["lines", 1.6, 1.0], 240]},
		"folk": FIGHTERS + AT_FLAG},
	"air": {"enter": [["home", 1.0, 3.0], 0], "hour": 11.2, "weather": "clear", "season": JUNE, "air": 15.0, "bounds": PASTURES, "sound": ["birds", "wind"],
		"flock": ["fold", 0.0, 0.0],
		"people": {"gule": [["home", -1.0, 2.2], 20], "berfin": [["fold_gate", 0.0, 0.0], 230], "evdo": [["home", -2.2, 4.0], 30]},
		"folk": [["herder30", 1, ["pasture", 9.0, -4.0], 210, "carry", ["pasture_edge", -4.0, 4.0]], ["herder30", 0, ["pasture", 14.0, 6.0], 300], ["herder30", 2, ["pasture", -12.0, 4.0], 120, "carry", ["pasture_edge", 2.0, 4.0]]]},
	"lava": {"enter": [["lava_back", -6.0, 2.0], 90], "hour": 13.4, "weather": "clear", "season": JULY, "fighters": true, "bounds": Rect2(190, -40, 190, 220), "sound": ["wind"],
		"people": {"zere": [["lava_left", 0.0, 0.0], 90, "Fixing_Kneeling"], "heso": [["lava_right", 0.0, 0.0], 90, "Fixing_Kneeling"]},
		"folk": [["band30", 0, ["lava_back", 3.0, -5.0], 90]]},
	"wreck": {"enter": [["meadow_low", 2.0, 8.0], 180], "hour": 17.4, "weather": "cloudy", "season": JULY, "wreck": true, "fighters": true, "bounds": Rect2(-110, -230, 250, 190), "sound": ["wind"],
		"people": {"cemal": [["wreck", 0.0, 0.0], 180, "Sitting_Idle"], "zere": [["wreck", -3.4, 2.6], 130], "heso": [["wreck_side", 1.6, 0.8], 240]}},
	"zilan": {"enter": [["home", 1.0, 4.0], 0], "hour": 19.5, "weather": "cloudy", "season": JULY, "bounds": PASTURES, "sound": ["wind"], "fires": ["home_fire"],
		"people": {"nazli": [["home_fire", 1.4, 0.8], 240, "Sitting_Idle"], "gule": [["home", -1.6, 2.6], 30], "berfin": [["home_fire", -1.5, 0.4], 90, "Sitting_Idle"], "evdo": [["pasture", -3.0, 3.0], 100]},
		"folk": DRIVEN},
	"ring": {"enter": [["meadow", 2.0, 6.0], 0], "hour": 18.9, "weather": "clear", "season": SEPTEMBER, "wreck": true, "army": true, "tents": false, "bounds": Rect2(-110, -360, 300, 300), "sound": ["wind"],
		"people": {"evdo": [["meadow", -2.0, 1.0], 60, "Sitting_Idle"], "gule": [["meadow", -4.0, -2.0], 110, "Sitting_Idle"], "berfin": [["meadow", -3.0, -3.4], 130, "Sitting_Idle"], "zere": [["meadow", 5.0, -6.0], 190]},
		"folk": [["herder30", 1, ["meadow", -7.0, 1.6], 80, "Sitting_Idle"], ["herder30", 0, ["meadow", -8.0, -3.0], 100, "Sitting_Idle"], ["herder30", 3, ["meadow", -6.0, 3.6], 60, "Sitting_Idle"], ["band30", 0, ["meadow", 7.0, -4.0], 180]]},
	"spring": {"enter": [["first_wall", 2.0, 3.0], 180], "hour": 1.4, "weather": "clear", "season": SEPTEMBER, "wreck": true, "army": true, "tents": false, "bounds": Rect2(-20, -350, 210, 190), "sound": ["wind"],
		"people": {"zere": [["first_wall", -3.0, 0.4], 180, "Fixing_Kneeling"], "heso": [["first_wall", 5.0, 0.0], 180, "Fixing_Kneeling"]}},
	"saddle": {"enter": [["spring", -6.0, 8.0], 180], "hour": 3.2, "weather": "cloudy", "season": SEPTEMBER, "army": true, "tents": false, "border": true, "bounds": Rect2(-60, -450, 420, 160), "sound": ["wind"],
		"people": {"gule": [["spring_side", 0.0, 2.0], 190], "berfin": [["spring_side", 1.6, 2.6], 200], "evdo": [["spring_side", -2.0, 1.4], 170], "zere": [["saddle_wall", -2.0, 0.6], 0]},
		"folk": [["herder30", 1, ["saddle_behind", 2.0, 2.0], 90, "carry", ["saddle_behind", 30.0, -6.0]], ["herder30", 0, ["saddle_behind", 6.0, 0.0], 90, "carry", ["saddle_behind", 40.0, -4.0]]]},
	"alone": {"enter": [["pasture", 6.0, 20.0], 180], "hour": 7.0, "weather": "cloudy", "season": SEPTEMBER, "tents": false, "bounds": PASTURES, "sound": ["wind"],
		"people": {"officer": [["pasture", 3.0, 12.0], 200]},
		"folk": [["soldier25", 0, ["pasture", 6.0, 14.0], 220], ["soldier25", 2, ["pasture", 0.0, 14.6], 180]]},
	"return": {"enter": [["low", -8.0, 4.0], 120], "hour": 7.4, "weather": "clear", "season": JUNE, "tents": false, "stone": true, "bounds": Rect2(-470, -190, 640, 620), "sound": ["birds", "wind"], "hero": ["town32", "1", "elder"],
		"people": {"rojin": [["fold", 0.0, -12.0], 220]},
		"flock": ["fold", 6.0, -20.0]},
	"again": {"enter": [["home", 2.0, 9.0], 0], "hour": 19.2, "weather": "clear", "season": JUNE, "stone": true, "bounds": Rect2(-470, -190, 640, 620), "sound": ["birds", "wind"], "fires": ["home_fire"], "hero": ["town32", "1", "elder"],
		"flock": ["fold", 0.0, 0.0], "beasts": [["dog", ["home", 4.6, 3.6], 200]],
		"people": {"old_berfin": [["home", 0.4, 2.0], 0], "rojin": [["home_fire", 1.5, 0.4], 260, "Fixing_Kneeling"]},
		"folk": CAMPERS},
	"later": {"enter": [["home", 2.0, 6.0], 0], "hour": 18.2, "weather": "clear", "season": JUNE, "stone": true, "bounds": ALL, "sound": ["birds", "wind"], "fires": ["home_fire"], "hero": ["town32", "1", "elder"],
		"flock": ["fold", 0.0, 0.0],
		"people": {"old_berfin": [["home", 0.4, 2.0], 0], "rojin": [["home_fire", 1.5, 0.4], 260, "Fixing_Kneeling"]},
		"folk": CAMPERS},
}

const FILMS := {
	"opening": [
		{"card": "The Ararat Uprising", "over": "June 1929, between Great and Little Ararat", "say": "", "time": 4.5},
		{"from": Vector3(84, 63, 478), "to": Vector3(60, 63.5, 470), "look": Vector3(-620, 470, -400), "fov": 60.0, "time": 7.5, "say": "In June the snow goes up the mountain, and the people go up after it. They have done so for as long as anybody can count back. Kalo Evdo can count back a long way."},
		{"from": Vector3(-206, 78, 352), "to": Vector3(-202, 77, 348), "look": Vector3(-172, 74, 328), "fov": 46.0, "time": 5.0, "say": "Four goats in front, one mule, one family. And two bells."},
	],
	"up": [
		{"card": "", "over": "The next morning", "say": "A tent like this has no age. Every spring one new strip is sewn into the middle, and at the edges the oldest two are taken off. So it is always the same tent, and after twenty years nothing of it is the same.", "time": 8.0},
		{"from": Vector3(-64, 146, 92), "to": Vector3(-60, 145, 88), "look": Vector3(-44, 137, 58), "fov": 50.0, "time": 5.0, "say": ""},
	],
	"evening": [
		{"card": "", "over": "On the evening of the same day", "say": "There is a guest. He has the hands of somebody from the city, and ink under his nails.", "time": 5.0},
		{"from": Vector3(-58, 142, 82), "to": Vector3(-55, 140, 79), "look": Vector3(-42, 136, 64), "fov": 44.0, "time": 5.0, "say": ""},
	],
	"raid": [{"card": "", "over": "August", "say": "Zerê has been with the ones behind the lava for seven weeks. In the villages of the plain somebody pays for every flock that is taken from those who live up here. He does not ask whose it was.", "time": 7.5}],
	"camp": [
		{"card": "", "over": "June 1930", "say": "Three winters now, nobody from Ankara has given orders on this mountain. Those up there have a flag, a telephone that reaches from one cave to the next, and a newspaper.", "time": 7.5},
		{"from": Vector3(-206, 240, -176), "to": Vector3(-212, 238, -182), "look": Vector3(-226, 226, -260), "fov": 52.0, "time": 6.0, "say": "By the flag two people are standing. He is the one who commands here. She is said to have come from Istanbul, by way of half the world, with a lute."},
	],
	"air": [{"card": "", "over": "The tenth of June", "say": "Berfîn heard it first. She thought that it was bees.", "time": 4.5}],
	"lava": [
		{"card": "", "over": "July", "say": "They came up from the plain, on all the ways at once, thousands. On the mountain there were some hundreds who could shoot.", "time": 6.0},
		{"from": Vector3(235, 145.4, 84), "to": Vector3(239, 143.8, 78), "look": Vector3(300, 127, 84), "fov": 50.0, "time": 5.0, "say": "Lava cuts. It cuts shoes, and hands, and those who have to go over it while somebody is firing."},
	],
	"wreck": [
		{"card": "", "over": "Some days later", "say": "One of them did not come back out of the turn.", "time": 4.0},
		{"from": Vector3(38, 179.4, -125), "to": Vector3(34, 178.6, -128), "look": Vector3(19, 176.8, -143), "fov": 46.0, "time": 5.0, "say": ""},
	],
	"zilan": [
		{"card": "", "over": "The middle of July", "say": "North of the lake there is a valley called Zilan. This chapter does not go there. It was told by those who got out.", "time": 7.5},
	],
	"ring": [
		{"card": "", "over": "September", "say": "On the seventh they began again, from all sides, and this time also from the side on which there had always been a way out. By the tenth the ring was closed.", "time": 7.0},
		{"from": Vector3(-10, 181, -96), "to": Vector3(-4, 180, -102), "look": Vector3(74, 250, -290), "fov": 50.0, "time": 6.0, "say": "Above them there was more ice than a whole people can drink. Between them and the spring there were three tents and a machine gun."},
	],
	"spring": [{"card": "", "over": "After midnight", "say": "There were eleven of them. Nine had rifles. All had empty skins on their backs.", "time": 5.0}],
	"saddle": [
		{"card": "", "over": "Before the morning", "say": "The water gave them one night. In this night everybody who could still walk was to go over the saddle, to where Persia began.", "time": 6.0},
	],
	"parted": [
		{"card": "", "over": "", "say": "Then the cloud came down. That happens there, in September, from one breath to the next. For a while he heard the bell, over on the other side. He rang his own. Then somebody fired at the sound.", "time": 8.5},
		{"card": "", "over": "Two days later", "say": "", "time": 2.5},
		{"from": Vector3(-20, 150, 104), "to": Vector3(-26, 148, 98), "look": Vector3(-42, 136, 58), "fov": 54.0, "time": 6.5, "say": "He did not go over. He went down, to look whether somebody had gone back to the tent. There are people who do that. It was no longer there."},
	],
	"years": [
		{"card": "", "over": "", "say": "They sent him to the west, with others. He broke stones for a road, and later he tuned machines in a mill. He had a good ear, they said there. Nobody was allowed on the mountain. It was a forbidden zone, for twenty years.", "time": 9.0},
		{"card": "", "over": "A summer in the 1950s", "say": "", "time": 3.0},
		{"from": Vector3(300, 66, 440), "to": Vector3(280, 66, 432), "look": Vector3(-560, 420, -420), "fov": 62.0, "time": 7.5, "say": "It was smaller than he remembered it. Then the cloud moved away, and it was not."},
	],
	"again": [{"card": "", "over": "The same evening", "say": "", "time": 2.5}],
	"end": [
		{"from": Vector3(-70, 150, 100), "to": Vector3(-84, 158, 118), "look": Vector3(-120, 190, -60), "fov": 60.0, "time": 9.0, "say": "Next spring one new strip comes into the middle. At the edge, the oldest two are taken off. She has not decided yet whether she will do it."},
	],
}

const CODEX := {
	"family": {"title": "Who is made up here", "kind": "invented", "text": "This family, its bells and everybody else who speaks are made up. No tribe's name is given to them. Several took part in the uprising, others stayed out of it or stood on the side of the state, and their grandchildren still live around the mountain."},
	"mountain": {"title": "Two mountains", "kind": "documented", "text": "Great Ararat is 5,137 metres high by the measure used today, Little Ararat just under 3,900. Between them lies a saddle with a spring below it, called Serdarbulak. Here both are drawn in: from the plain to the saddle one walks most of a day. In Kurdish the mountain is called Agirî, and also Çiyayê Agirî or Gilîdax."},
	"tent": {"title": "The black tent", "kind": "documented", "text": "Tents of goat hair are woven in strips by the women and sewn together. Worn strips are replaced, so that one tent can last for generations. Travellers who climbed Ararat in the nineteenth century describe such camps, with fences of reeds and butter swung in a skin."},
	"water": {"title": "So much ice, so little water", "kind": "documented", "text": "The ground of the mountain is porous. Streams from the ice are lost in it after a short way, and springs are few. Travellers wrote of thirst in sight of the snow. So did those who remembered September 1930."},
	"xoybun": {"title": "Xoybûn", "kind": "documented", "text": "In October 1927 Kurdish exiles founded the society Xoybûn in Lebanon. It sent officers, money and a flag to Ararat, where people had been resisting since 1926, and declared a Kurdish republic there. No state recognised it. Some sources give 1928 as the year."},
	"leaders": {"title": "Those who led", "kind": "documented", "text": "Ihsan Nuri, once an officer of the Ottoman and the Turkish army, commanded at Ararat from 1928. Ibrahim Heski, called Biroyê Heskê Têlî, led the people of the region there from 1926 and headed the civil side. Ihsan Nuri's wife Yaşar lived in the caves with him. None of them is given words here. He and she both left memoirs, which have not been read for this chapter yet."},
	"paper": {"title": "A newspaper on the mountain", "kind": "documented", "text": "A paper called Agirî was made in the camp on a small copying press. Songs and singers carried the news further than paper did, because few could read. What it says on the sheets here is left open."},
	"flag": {"title": "The flag", "kind": "disputed", "text": "Flags were sent to the mountain and stood on its heights, in red, white and green with a sun. How the sun looked at that time is told and drawn in different ways. Here it is a plain disc."},
	"talks": {"title": "Before it came to this", "kind": "documented", "text": "In 1926 the state had sent leading families of the region into the west. In 1928 there was an amnesty, and in May of that year both sides met at a bridge. They did not come to an agreement."},
	"women": {"title": "Women at Ararat", "kind": "documented", "text": "Women carried food and cartridges, and some fought. One author who spoke with witnesses could name ten of them, and was told of about fifty. Zerê is made up."},
	"planes": {"title": "Aeroplanes", "kind": "documented", "text": "From June 1930 the camps and villages were bombed from the air. Between fifty and a hundred aeroplanes are named. Two are said to have been lost in the middle of July. What became of their crews could not be found out. Cemal is made up."},
	"numbers": {"title": "How many", "kind": "disputed", "text": "For the army, sources name between ten thousand and more than sixty thousand men, for those on the mountain from some hundred up to eight thousand. The numbers of dead are just as far apart. No number is given in play."},
	"zilan": {"title": "Zilan", "kind": "disputed", "text": "In July 1930 soldiers killed a great many villagers in the valley of Zilan, north of Erciş. A Turkish newspaper wrote of fifteen thousand destroyed, a German one of more than two hundred villages and some four and a half thousand women and old people. Families name more. That it was a massacre of people without weapons is not in doubt among historians. People from there should see this chapter before it is published."},
	"ring": {"title": "The end", "kind": "documented", "text": "In September 1930 the army closed the mountain in, also from Persian ground. Fighters and families were shut in between the two mountains. Part of them broke out over the border at night. On 17 September the operation was declared over. Single groups held on for another year and more."},
	"border": {"title": "The border that moved", "kind": "documented", "text": "In 1930 the border with Persia ran up Little Ararat. In January 1932 both states signed a treaty: Turkey got the whole mountain, Persia land further south. So the place over which people fled has lain in the same country ever since."},
	"zone": {"title": "Forbidden ground", "kind": "documented", "text": "Afterwards families were sent into the west of the country, and the mountain was a closed zone until about 1950. Some of those who had fled to Persia came back in the 1950s. Others never did."},
	"stone": {"title": "The stone", "kind": "invented", "text": "This stone is made up. It stands here so that there is a place to stop at. Somebody puts a small stone down, and goes. Nothing is counted there, and nothing is won."},
	"clothes": {"title": "The clothes", "kind": "invented", "text": "Felt caps with a cloth wound round them, wool jackets, and for the women strong reds and blues follow descriptions and photographs from around the mountain, some of them older than 1930. Uniforms carry no badge. A historian of dress has not looked at them yet."},
}

const BEATS := [
	{"do": "film", "film": "opening", "state": "arrive"},
	{"do": "talk", "who": "evdo", "at": ["low", 1.0, 0.0], "text": "Kalo Evdo is looking up at the mountain", "page": "mountain", "lines": [
		["Kalo Evdo", "It has still got its cap on. That means, tomorrow there will be rain, and the day after tomorrow grass."],
		["Mîran", "You say that every year."],
		["Kalo Evdo", "And is there grass every year? You see. Take the rope from your mother, she has been carrying it since the village. And do not help me. I shall be at the top before the mule."]]},
	{"do": "gather", "text": "Before you go up (%d of %d)", "marks": [
		{"id": "mule", "at": ["low", 3.0, 3.2], "prompt": "Tie the poles on tighter", "lines": [["Gulê", "Not so tight. It has to be able to breathe. One can see that you are not the one who carries."]]},
		{"id": "goat", "at": ["low", 7.4, 2.6], "prompt": "Look for the bell", "lines": [["Berfîn", "I am holding it so that it does not ring. Kalo says, it may only ring when we can see our place. Otherwise the place gets impatient."]]},
		{"id": "plain", "at": ["low", -4.0, 6.0], "prompt": "Look back at the plain", "lines": [["Mîran", "Two lorries down there, and dust behind them. Last summer there was one."]]}]},
	{"do": "lead", "who": ["gule", "berfin", "evdo"], "to": ["home", 0.0, 2.0], "near": 11.0, "text": "Lead the family up to the pasture", "page": "family", "lines": [
		["Berfîn", "There! Our place! May I now?"],
		["Kalo Evdo", "Now."],
		["Mîran", "Two bells. One high, one low. When you hear both of them, everybody is at home."]]},
	{"do": "gather", "text": "Put up the tent (%d of %d)", "marks": [
		{"id": "poles", "at": ["home", -3.4, -2.2], "prompt": "Set up the poles", "lines": [["Gulê", "The crooked one in the middle. It is the oldest. It knows how it has to stand."]]},
		{"id": "ropes", "at": ["home", 2.4, 0.6], "prompt": "Tighten the ropes", "lines": [["Kalo Evdo", "Put your stones where last year's stones are. The ring is still there. My grandfather laid it."]]},
		{"id": "quilts", "at": ["home", 1.4, -1.4], "prompt": "Carry in the quilts", "lines": [["Berfîn", "I am sleeping at the edge this year. There one can see out underneath."]]}]},
	{"do": "film", "film": "up", "state": "pasture"},
	{"do": "fetch", "load": "water_skin", "at": ["pool", 0.0, 0.0], "to": ["home_fire", 1.4, 1.0], "prompt": "Fill the skin", "prompt_to": "Set down the water", "text": "Fetch water from the pool", "text_to": "Carry it to the fire", "page": "water", "lines": [
		["Gulê", "Is that all that is in there?"],
		["Mîran", "The pool is smaller than last year."],
		["Kalo Evdo", "It is not smaller. The snow has only not got here yet. Up there, there is enough for all the people in the world, and it runs away under our feet, and comes out again at the Persians' or at the Russians'. This mountain gives to everybody but those who live on it."]]},
	{"do": "talk", "who": "gule", "at": ["loom", 1.0, 0.0], "text": "Gulê is already sitting at the loom", "page": "tent", "lines": [
		["Gulê", "Hold this. No, the other end."],
		["Mîran", "Is that the strip for this year?"],
		["Gulê", "For next year. This year's is over your head already. That one with the red thread is from when you were born. And there, the narrow one, is from the year when they took your father into the west. I had not got much wool then."],
		["Mîran", "It will be at the edge soon."],
		["Gulê", "Yes. And some day it comes off. That is how it is made. One does not have to carry everything for ever."]]},
	{"do": "talk", "who": "zere", "at": ["pasture_edge", 0.0, 0.0], "text": "Zerê is standing at the edge, with Father's rifle", "page": "women", "lines": [
		["Zerê", "You are walking like somebody who wants to tell me that dinner is ready."],
		["Mîran", "Dinner is ready."],
		["Zerê", "Come here. Mother must not hear it. I have put up five tins on the lava. I want to see whether you can do it."],
		["Mîran", "What for? For wolves?"],
		["Zerê", "For wolves. Exactly."]]},
	{"do": "shoot", "at": ["pasture_edge", 1.6, -1.6], "near": 2.6, "with": "bolt", "rounds": 25, "text": "Shoot the tins off the wall (%d of %d)", "marks": [
		{"id": "a", "at": Vector2(-64.0, -6.0)}, {"id": "b", "at": Vector2(-60.6, -9.4)}, {"id": "c", "at": Vector2(-56.0, -11.0)}, {"id": "d", "at": Vector2(-50.6, -12.4)}, {"id": "e", "at": Vector2(-46.0, -10.6)}], "lines": [
		["Zerê", "Good. Good, little brother. Now do it lying down, and with somebody who wants to do the same to you."],
		["Mîran", "Where are you going with it?"],
		["Zerê", "I am only holding it. Go and eat."]]},
	{"do": "film", "film": "evening", "state": "evening"},
	{"do": "talk", "who": "seydo", "at": ["home_fire", 1.2, 1.3], "text": "Sit down beside the guest", "page": "xoybun", "lines": [
		["Seydo", "I had a printing shop in a city. Calendars, wedding cards, and once the timetable of the railway. Then I printed something else, one single page, and I had to leave by the window."],
		["Mîran", "And what are you doing here?"],
		["Seydo", "The same. Only there is no window here. You have heard of those behind the lava? They have a republic up there. It is about as big as this fire throws light. But it has a flag, and it needs somebody who can spell."],
		["Kalo Evdo", "Republics. I have lived under a sultan, a tsar, and two who did not say what they were. All of them wanted to count my sheep."],
		["Seydo", "We shall not count them, uncle."],
		["Kalo Evdo", "Then you will not last long."]]},
	{"do": "gather", "text": "Hand round the tea, and listen (%d of %d)", "marks": [
		{"id": "song", "at": ["home_fire", -2.0, 0.8], "prompt": "Give the singer a glass", "lines": [["Singer", "I have one about a bride and one about a horse. About the bride, everybody weeps. About the horse, only those who have had one."]]},
		{"id": "neighbour", "at": ["home_fire", 2.2, 0.2], "prompt": "Give the neighbour a glass", "lines": [["Neighbour", "My brother is with them. My cousin is with the gendarmes. At the wedding we have put them at two ends of the cloth."]]},
		{"id": "mother", "at": ["home_fire", -0.4, -0.8], "prompt": "Give Gulê a glass", "lines": [["Gulê", "Look at your sister. She has combed her hair, and she has mended her shoes. Nobody mends shoes for sitting down."]]}]},
	{"do": "talk", "who": "zere", "at": ["home_fire", 1.6, -0.5], "text": "Zerê wants to tell you something", "page": "talks", "lines": [
		["Zerê", "I am going with him in the morning. I shall carry bread to them, I have told Mother. Bread and wool."],
		["Mîran", "And Father's rifle."],
		{"speaker": "Zerê", "text": "They sent him away because his name was on a list. He had done nothing, Mîran. I should like to have done something.", "choices": [
			{"id": "go", "text": "Then go. I shall look after them", "then": [["Zerê", "I know. That is why I can go."]]},
			{"id": "stay", "text": "Stay. We need you here", "then": [["Zerê", "I am ten minutes away, behind the black stones. You can hear me when I sneeze."]]}]},
		["Zerê", "If anything happens, ring the low bell. Three times. I shall come."]]},
	{"do": "film", "film": "raid", "state": "raid"},
	{"do": "talk", "who": "evdo", "at": ["pool_side", -1.0, 0.6], "text": "Kalo Evdo has rung the low bell", "lines": [
		["Kalo Evdo", "They are lying behind the walls over there. They have been counting. I know what it looks like when somebody counts."],
		["Mîran", "Who?"],
		["Kalo Evdo", "People with children, I suppose, like us. They get one goat for every ten. Your sister is over there already. Nobody has seen her come. Take the wall, boy. Without the herd we are only people sitting on a mountain."]]},
	{"do": "fight", "at": ["pool_wall", 0.0, -0.2], "near": 9.0, "deep": 60.0, "with": "bolt", "rounds": 80, "text": "Keep the robbers from the herd (%d of %d)", "fell": "Kalo Evdo pours the whole skin over your head. It was the last of the clean water, he says, so get up",
		"dress": "herder30", "keep": {"at": ["pool_side", 1.0, 1.0], "near": 9.0, "time": 24.0, "warn": "They are at the herd", "gone": "They are driving off the goats. Cut them off"},
		"friends": [["zere", ["pool_wall", -2.6, 1.6]], ["heso", ["pool_left", 0.0, 0.0]]], "hides": ["evdo"], "between": 4.0, "within": 50.0,
		"tips": ["Stay behind the wall, and come up only to fire", "Some are going round below, toward the water", "The one who whistles is the one who knows how to shoot"], "waves": [
		[["raider", Vector2(150, 34)], ["raider", Vector2(140, 54)]],
		[["raider", Vector2(154, 20)], ["raider", Vector2(136, 62), "take"], ["raider", Vector2(162, 44)]],
		[["corporal", Vector2(150, 44), "take", ["band30", "3", "bearded"]], ["raider", Vector2(146, 16)], ["raider", Vector2(132, 66), "take"], ["raider", Vector2(166, 30)]]], "lines": [
		["Zerê", "They are running. One of them has lost a shoe. It has been mended twice."],
		["Mîran", "You were quick."],
		["Zerê", "I told you, one hears it. Come up to us when the snow is gone. Seydo needs somebody who can carry paper and keep his mouth shut."]]},
	{"do": "film", "film": "camp", "state": "camp"},
	{"do": "talk", "who": "zere", "at": ["camp", 1.4, 1.0], "text": "Zerê shows you the camp", "page": "leaders", "lines": [
		["Zerê", "That is the kitchen. That is the hospital, it is the same pot. And that one there in the cave has been on the telephone since yesterday, with the other cave. I think they are arguing about onions."],
		["Mîran", "And those two, up there by the flag?"],
		["Zerê", "Do not stare. He was an officer, over there, with them. She came here over three borders. In the evening one sometimes hears her play. Then even the mules are quiet."]]},
	{"do": "gather", "text": "Help Seydo make the newspaper (%d of %d)", "page": "paper", "marks": [
		{"id": "ink", "at": ["press", 0.8, 0.2], "prompt": "Roll on the ink", "lines": [["Seydo", "Thin. Thinner. Ink comes over two mountains on somebody's back. He has given up his tobacco for it."]]},
		{"id": "sheet", "at": ["press", -0.9, 0.4], "prompt": "Lay in a sheet and press", "lines": [["Mîran", "What does it say here?"], ["Seydo", "The name of the mountain. Agirî. Fire. You have been living on a word all your life and have never seen it. Well? How does it look?"], ["Mîran", "Short."]]},
		{"id": "line", "at": ["lines", 0.0, 0.2], "prompt": "Hang up the sheets", "lines": [["Heso", "My cousin has one of these in the valley. Nobody in his village can read. They have hung it up, and take off their caps to it."]]}]},
	{"do": "talk", "who": "seydo", "at": ["press", 0.0, 0.4], "text": "Seydo gives you a sheet", "page": "flag", "lines": [
		["Seydo", "Take one with you, for your mother."],
		["Mîran", "She cannot read."],
		["Seydo", "Mine could not either. I learnt printing so that there was something in the house that she would have been able to read, if she had been able to. Do you hear that?"],
		["Mîran", "Bees."],
		["Seydo", "At this height?"]]},
	{"do": "film", "film": "air", "state": "air"},
	{"do": "talk", "who": "berfin", "at": ["fold_gate", 0.0, 0.0], "text": "Get Berfîn away from the herd", "page": "planes", "lines": [
		["Berfîn", "It has a man in it! Two! One of them has waved!"],
		["Mîran", "He was not waving. Down. Get down, behind the wall, and stay there until I come."]]},
	{"do": "gather", "text": "Get them out of the open (%d of %d). When it comes back, get behind something", "air": {"every": 16.0, "first": 9.0}, "marks": [
		{"id": "tents", "at": ["pasture", -12.0, 4.0], "prompt": "Shout at the lower tents", "lines": [["Mîran", "Out of the tents! Into the lava! It looks for what is black and has corners!"]]},
		{"id": "herd", "at": ["fold", -2.0, -7.0], "prompt": "Open the fold", "lines": [["Mîran", "Run. Run where you like. For once nobody is counting."]]},
		{"id": "fire", "at": ["home_fire", 1.0, 1.0], "prompt": "Put out the fire", "lines": [["Gulê", "That was the soup."], ["Mîran", "It sees smoke, Mother."], ["Gulê", "Then it has seen that we had soup."]]}]},
	{"do": "lead", "who": ["gule", "berfin", "evdo"], "to": Vector2(-116, -44), "near": 10.0, "air": {"every": 15.0, "first": 8.0}, "text": "Bring the family into the lava. Get behind something when it comes", "lines": [
		["Kalo Evdo", "I have had four wars come up this mountain. They all came on foot. One could talk to them, at least until they were up."],
		["Berfîn", "The high bell is gone. She has run off with it."],
		["Gulê", "She will come back. She is a goat, and not a fool."]]},
	{"do": "film", "film": "lava", "state": "lava"},
	{"do": "talk", "who": "zere", "at": ["lava_left", 0.0, 0.0], "text": "Lie down beside Zerê", "page": "numbers", "lines": [
		["Zerê", "So you have come."],
		["Mîran", "They have come to us. I only had to walk a little to meet them."],
		["Zerê", "See the bend down there? They have to come up through it. When they are on the gravel, they slip. Not before. And do not look at how many there are. Look at one."]]},
	{"do": "fight", "at": ["lava_wall", 0.0, 0.0], "near": 9.0, "deep": 75.0, "with": "bolt", "rounds": 120, "air": {"every": 32.0, "first": 36.0}, "text": "Hold the end of the lava (%d of %d)", "fell": "Somebody has dragged you back by your feet, over the lava. Your shirt is in rags. Zerê says that it was ugly anyway",
		"dress": "soldier25", "keep": {"at": ["lava_back", 2.0, 2.0], "near": 9.0, "time": 24.0, "warn": "They are behind the wall, on the lava", "gone": "They are on the lava, and can see the camp. Throw them off it"},
		"friends": [["zere", ["lava_left", 0.0, 0.0]], ["heso", ["lava_right", 0.0, 0.0]]], "between": 4.0, "within": 56.0,
		"tips": ["They have to come up over the gravel. Wait until they are on it", "Some are going round below, by the end of the lava", "Machine gun, behind the rocks at the bend. When it is quiet, it is being loaded", "They want to be up here before the evening. Once more"], "waves": [
		[["askar", Vector2(326, 92)], ["askar", Vector2(312, 116)], ["askar", Vector2(322, 66)]],
		[["askar", Vector2(300, 134), "take"], ["askar", Vector2(330, 82)], ["askar", Vector2(308, 50)], ["askar", Vector2(322, 110)]],
		[["drum", Vector2(332, 101)], ["askar", Vector2(306, 128), "take"], ["askar", Vector2(312, 70)], ["askar", Vector2(304, 42)]],
		[["corporal", Vector2(318, 90), "take", ["soldier25", "2", "bearded"]], ["askar", Vector2(296, 130), "take"], ["askar", Vector2(326, 72)], ["askar", Vector2(306, 46)]]], "lines": [
		["Heso", "They are going down. Look, they are going down! We have won!"],
		["Zerê", "We have not won. They have gone to get more."],
		["Mîran", "How many more have they got?"],
		["Zerê", "I said that you should not look at that."]]},
	{"do": "film", "film": "wreck", "state": "wreck"},
	{"do": "talk", "who": "heso", "at": ["wreck_side", 1.6, 0.8], "text": "Heso is standing by the aeroplane with his rifle up", "lines": [
		["Heso", "He is alive. The other one is not. I have been waiting for him to reach for his pistol, and he does not do me the favour."],
		["Mîran", "Put it down."],
		["Heso", "My aunt's tent was the third from the left. He does not even know that there was an aunt in it."]]},
	{"do": "talk", "who": "cemal", "at": ["wreck", 0.0, 0.0], "text": "Look at the airman", "lines": [
		["Cemal", "Water. Su. Please."],
		["Zerê", "We have one skin between three of us, until tomorrow evening."],
		{"speaker": "Cemal", "text": "From up there it is quite quiet, do you know that? One sees small black squares. They tell us that they are positions.", "choices": [
			{"id": "give", "text": "Give him water", "then": [["Mîran", "Drink. Slowly. Those were tents."], ["Cemal", "Yes. I saw it when we were lower. I saw washing."]]},
			{"id": "ask", "text": "Ask him what he dropped on the tents", "then": [["Cemal", "They are not big. One holds them by the tail and lets go. I always shut my eyes, as if that were of any use."], ["Mîran", "Drink. Slowly."]]}]},
		["Cemal", "They will come and get me. You ought to go. I mean that as I say it."],
		["Zerê", "He is right. They are in the grass down there already."]]},
	{"do": "fight", "at": ["meadow", 6.0, -2.0], "near": 9.0, "deep": 70.0, "with": "bolt", "rounds": 100, "text": "Hold the upper grass until the others are in the lava (%d of %d)", "fell": "A hand holds a tin cup to your mouth. There is hardly anything in it. It is the airman. He says, so, now we are even",
		"dress": "soldier25", "hides": ["cemal"], "keep": {"at": ["wreck", -2.0, -6.0], "near": 9.0, "time": 24.0, "warn": "They are behind the aeroplane", "gone": "They are on the way to the lava, behind the others. Hold them up"},
		"friends": [["zere", Vector2(-13.0, -126.4)], ["heso", Vector2(29.0, -158.0)]], "between": 4.0, "within": 54.0,
		"tips": ["They are coming up through the grass from below. Get behind a block", "Some are coming round on the right", "The one who gives orders is at the back. Without him they stop"], "waves": [
		[["askar", Vector2(20, -82)], ["askar", Vector2(40, -88)], ["askar", Vector2(-4, -84)]],
		[["askar", Vector2(64, -104), "take"], ["askar", Vector2(26, -78)], ["askar", Vector2(-18, -90)], ["askar", Vector2(8, -76)]],
		[["corporal", Vector2(24, -80), "", ["soldier25", "2", "bearded"]], ["askar", Vector2(68, -112), "take"], ["askar", Vector2(-10, -82)], ["askar", Vector2(44, -84)]]], "lines": [
		["Cemal", "Go now. I shall tell them that you went to the left."],
		["Mîran", "We are going to the right."],
		["Cemal", "I know."]]},
	{"do": "film", "film": "zilan", "state": "zilan"},
	{"do": "fetch", "load": "bread_bundle", "at": ["home", -1.0, 1.2], "to": ["pasture", 5.6, 4.6], "prompt": "Take the bread", "prompt_to": "Put the bread down before them", "text": "Gulê has baked all the flour that was left", "text_to": "Take the bread to those who have come", "page": "zilan", "lines": [
		["Gulê", "Put it down. Do not ask them anything. When somebody wants to tell it, they tell it."]]},
	{"do": "talk", "who": "nazli", "at": ["home_fire", 1.4, 0.8], "text": "A woman is sitting at your fire", "lines": [
		["Nazlî", "We had put out a white cloth. My father in law said, if one puts out a white cloth, they see it."],
		["Mîran", "Did they see it?"],
		["Nazlî", "Yes."],
		["", "She says nothing more for a long time. Berfîn has taken her own blanket, and puts it round her shoulders."],
		["Nazlî", "In our village there was a walnut tree by the water. If you get there some day, look whether it is still standing. I should like to know it of somebody. At least of the tree."]]},
	{"do": "talk", "who": "gule", "at": ["home", -1.6, 2.6], "text": "Gulê has begun to take the tent apart", "lines": [
		["Gulê", "Today it is good that it is made of strips. One for each. This one for Berfîn, this one for you. It is the one with the red thread."],
		["Mîran", "And you?"],
		["Gulê", "I have woven it. I can make another one. Do not look at me like that. When we are over there, I shall sew it together again, and then it will be the same tent. It is always the same tent."]]},
	{"do": "film", "film": "ring", "state": "ring"},
	{"do": "talk", "who": "berfin", "at": ["meadow", -3.0, -3.4], "text": "Sit down by Berfîn", "page": "ring", "lines": [
		["Berfîn", "I am not thirsty. I only say it so that you know."],
		["Mîran", "Good."],
		["Berfîn", "I have been sucking the bell. It tastes of goat. She came back, did you know that? She came all the way up here to us, all by herself, with the bell. And now Kalo says that we cannot take her along."]]},
	{"do": "talk", "who": "evdo", "at": ["meadow", -2.0, 1.0], "text": "Kalo Evdo wants to tell you about the spring", "lines": [
		["Kalo Evdo", "Come here with your ear. Under the saddle, where the grass is dark. My father dug it out when I was so big. The water comes out under the third stone. Not out of the pipe. They will have put a pipe in."],
		["Mîran", "They have a machine gun there, Kalo."],
		["Kalo Evdo", "Yes. And we have people here who have not drunk since the day before yesterday. That is a calculation. I cannot do it. Can you?"],
		["Mîran", "From wall to wall. When the moon is behind the cloud."],
		["Kalo Evdo", "Take the big skin."]]},
	{"do": "film", "film": "spring", "state": "spring"},
	{"do": "fight", "at": ["first_wall", 0.0, 0.4], "near": 9.0, "deep": 170.0, "with": "bolt", "rounds": 120, "text": "From wall to wall, up to the spring", "fell": "Zerê has pulled you behind the wall by your belt. Kalo is waiting, she says. They are all waiting. Up",
		"dress": "soldier25", "dark": 1.5, "friends": [["zere", Vector2(47.0, -194.0)], ["heso", Vector2(71.0, -203.6)]], "between": 3.0, "within": 44.0,
		"ground": [["first_wall", 60.0], [Vector2(60, -226), 15.0], [Vector2(74, -254), 15.0], [Vector2(94, -281), 15.0], [Vector2(112, -301), 12.0]],
		"tips": ["Their fire is behind them. They see less than you do. Run while the others fire", "Behind the next walls too. Go round the end of them", "Machine gun, before the tents. When it is quiet, it is being loaded", "The last of them, at the water. Do not shoot into the spring"], "waves": [
		[["askar", Vector2(66, -250)], ["askar", Vector2(86, -246)]],
		[["askar", Vector2(74, -274)], ["askar", Vector2(98, -272)], ["askar", Vector2(54, -272)]],
		[["drum", Vector2(108, -300)], ["askar", Vector2(84, -296)], ["askar", Vector2(124, -294)]],
		[["corporal", Vector2(126, -318), "", ["soldier25", "2", "bearded"]], ["askar", Vector2(110, -320)], ["askar", Vector2(138, -312)]]], "lines": [
		["Heso", "Is it running? Mîran, is it running?"],
		["Mîran", "They have put in a pipe."],
		["Zerê", "And?"],
		["Mîran", "And it is dry. Wait. The third stone."]]},
	{"do": "gather", "text": "Look for the water", "marks": [
		{"id": "water", "at": ["spring", 0.0, 0.0], "prompt": "Turn over the third stone", "lines": [
		["", "It is so cold that it hurts. Nobody says anything. One hears only the skins filling."],
		["Zerê", "Bring them up. All of them, right away, before they have counted how few we are."]]}]},
	{"do": "film", "film": "saddle", "state": "saddle"},
	{"do": "talk", "who": "gule", "at": ["spring_side", 0.0, 2.0], "text": "They have all come up, and have drunk", "page": "border", "lines": [
		["Gulê", "Have you got your strip?"],
		["Mîran", "Round my belly. It scratches."],
		["Gulê", "Good. Then you know that it is there. Here, take the low bell. Berfîn has the high one. If you lose each other, ring. Each of you knows how the other one sounds."]]},
	{"do": "lead", "who": ["gule", "berfin", "evdo"], "to": ["saddle_behind", 0.0, 0.0], "near": 9.0, "text": "Bring them over the saddle", "lines": [
		["Kalo Evdo", "Over there, those stones. There begins another king. I have been over there often, to borrow salt. I did not know that it was so far."],
		["Zerê", "Mîran. They are coming up after us. I need somebody at the wall who does not talk."],
		["Gulê", "Go. We shall walk slowly. You will catch us up."]]},
	{"do": "fight", "at": ["saddle_wall", 0.0, 0.4], "near": 9.0, "deep": 70.0, "with": "bolt", "rounds": 120, "text": "Hold the saddle until the last are over (%d of %d)", "fell": "It is quite quiet, and somebody is ringing a bell, far away and high. Then Zerê is shouting your name. Get up",
		"dress": "soldier25", "dark": 1.4, "hides": ["gule", "berfin", "evdo"], "keep": {"at": ["saddle_behind", 2.0, 2.0], "near": 10.0, "time": 24.0, "warn": "They are over the saddle", "gone": "They are on the path to the border, among the children. Turn them back"},
		"friends": [["zere", ["saddle_left", 0.0, 0.0]], ["heso", ["saddle_right", 0.0, 0.0]]], "between": 5.0, "within": 52.0,
		"tips": ["They have to come up the slope. Here every stone is yours", "Some are going round on the right, toward the path", "They have brought the gun up. Keep low, and move when it stops", "It is getting light. The last ones are at the stones. Once more"], "waves": [
		[["askar", Vector2(50, -352)], ["askar", Vector2(74, -348)], ["askar", Vector2(30, -356)]],
		[["askar", Vector2(104, -360), "take"], ["askar", Vector2(60, -346)], ["askar", Vector2(40, -350)]],
		[["drum", Vector2(62, -350)], ["askar", Vector2(108, -364), "take"], ["askar", Vector2(36, -352)], ["askar", Vector2(84, -350)]],
		[["corporal", Vector2(66, -348), "take", ["soldier25", "2", "bearded"]], ["askar", Vector2(110, -366), "take"], ["askar", Vector2(44, -350)], ["askar", Vector2(88, -352)]]], "lines": [
		["Zerê", "That was the last of them. Go, now, you first. I am coming behind you."],
		["Mîran", "You always say that."],
		["Zerê", "And have I not always come?"]]},
	{"do": "film", "film": "parted", "state": "alone"},
	{"do": "gather", "text": "Look at what is left (%d of %d)", "marks": [
		{"id": "ring", "at": ["home", 0.4, 1.6], "prompt": "Stand in the ring of stones", "lines": [["Mîran", "Here one slept at the edge. There one could see out underneath."]]},
		{"id": "loom", "at": ["loom", 0.0, 0.0], "prompt": "Look for the loom", "lines": [["Mîran", "Four holes in the ground. She has taken the pegs with her. She has thought of the pegs."]]},
		{"id": "bell", "at": ["pasture", 2.0, 2.0], "prompt": "Ring the low bell", "lines": [["", "Three times. He waits for as long as Zerê needs, from the black stones to here. Then once more as long."]]}]},
	{"do": "talk", "who": "officer", "at": ["pasture", 3.0, 12.0], "text": "Somebody is coming up behind you", "page": "zone", "lines": [
		["Lieutenant", "Leave your hands where they are. What is that?"],
		["Mîran", "A bell."],
		["Lieutenant", "Whom are you giving signs to?"],
		["Mîran", "My goat."],
		["Lieutenant", "Here there is no goat. Here there is nobody. I have been writing that since yesterday: nobody. And then there is always somebody standing there."],
		{"speaker": "Lieutenant", "text": "Name? It is for the list. They all go to the west, by train. Have you got a family?", "choices": [
			{"id": "yes", "text": "Yes. Four", "then": [["Lieutenant", "Where?"], ["Mîran", "I should like to know that myself."]]},
			{"id": "no", "text": "No", "then": [["Lieutenant", "Then it is simple. I am glad when it is simple for once."]]}]}]},
	{"do": "film", "film": "years", "state": "return"},
	{"do": "gather", "ends": "home", "text": "Go up to the old place. If you wish, stop first at the stone for Zilan, by the road in the west", "marks": [
		{"id": "stone", "at": ["stone", 0.0, 0.0], "prompt": "Put a stone to the others", "page": "stone", "lines": [
			["Mîran", "I was in the valley, Nazlî. I had to ask for a long time. The tree is still standing. It takes two people to reach round it."]]},
		{"id": "home", "at": ["home", 0.4, 1.6], "prompt": "Stand in the ring of stones", "lines": [
			["Mîran", "It is still there. Nobody has needed the stones."]]}]},
	{"do": "gather", "text": "Walk about (%d of %d)", "page": "clothes", "marks": [
		{"id": "pool", "at": ["pool", 0.0, 0.0], "prompt": "Drink from the pool", "lines": [["Mîran", "Kalo was right. It is not smaller. The snow has only not got here yet."]]},
		{"id": "wall", "at": ["pool_wall", 0.0, -0.2], "prompt": "Look behind the wall", "lines": [["Mîran", "Cartridge cases. They have turned quite green. A beetle lives in this one."]]},
		{"id": "edge", "at": ["pasture_edge", 1.6, -1.6], "prompt": "Look over at the black stones", "lines": [["Mîran", "Ten minutes, she said. One could hear it when somebody sneezed."]]}]},
	{"do": "talk", "who": "rojin", "at": ["fold", 0.0, -12.0], "text": "A girl is standing by her goats and looking at you", "lines": [
		["Rojîn", "Have you lost something?"],
		["Mîran", "Why?"],
		["Rojîn", "You are walking like somebody who is looking for something, and is glad not to find it."],
		["Mîran", "Whose are the goats?"],
		["Rojîn", "My mother's. We have been up here again for three summers. Before that we were over there, in Maku. There I was born, but one does not say that to the gendarmes."],
		["", "One of the goats lifts its head. A bell rings. It is a high one."],
		["Mîran", "Where has she got that from?"],
		["Rojîn", "From my mother. She says that it is only half of it. You are quite white in the face. Do you want to sit down?"]]},
	{"do": "gather", "text": "Take the bell out of your coat", "marks": [
		{"id": "low", "at": ["fold", -3.0, -10.0], "prompt": "Ring the low bell", "lines": [
		["", "Once. All the goats look up."],
		["Rojîn", "She says that one day somebody will come who has the other one. I thought that was one of those things that one says."]]}]},
	{"do": "film", "film": "again", "state": "again"},
	{"do": "talk", "who": "old_berfin", "at": ["home", 0.4, 2.0], "text": "Go to the tent", "lines": [
		["Berfîn", "You have taken your time."],
		["Mîran", "I came behind you. You walked too fast."],
		["Berfîn", "Mother sewed it together again, in Maku. There were two strips missing. She left the place open all those years. It rained in. Father's cousin offered her a piece of canvas, and she threw him out."],
		["Mîran", "Is she"],
		["Berfîn", "Eleven years ago. Kalo in the first winter, he said the water did not taste of anything over there. Of Zerê nobody has heard anything. There is a song, in which one has her name. In it she is taller."],
		["", "He undoes his coat. He has worn it round his belly for so long that it has his shape. There is a red thread in it."],
		["Berfîn", "Give it to me. No, do not help. You cannot sew. I know from Mother that you cannot sew."]]},
	{"do": "gather", "text": "Hold the other end", "marks": [
		{"id": "strip", "at": ["home", 1.8, 2.4], "prompt": "Hold the strip for her", "lines": [
		["Rojîn", "Mother, it does not fit. It is much too dark, and the others are all new."],
		["Berfîn", "It fits. It is the same tent."],
		["Mîran", "And the last one?"],
		["Berfîn", "We leave that one open. In case it does not rain."]]}]},
	{"do": "film", "film": "end", "state": "later"},
]


static func make() -> HistoryChapter:
	var c := HistoryChapter.new()
	c.id = "ararat"
	c.number = 7
	c.title = "The Ararat Uprising"
	c.era = "June 1929 to September 1930"
	c.place = "Mount Ararat, Turkey today"
	c.summary = "A herding family with a black tent and two bells goes up to its pasture between Great and Little Ararat. The son fights for the herd, for the lava, for a spring and for one night on the saddle, and loses the others in a cloud. Much later he comes back."
	c.sources = [
		["Ararat rebellion, Republic of Ararat and Ihsan Nuri, with the works of Olson, Jwaideh, White and Tejel Gorgas that they rest on", "wikipedia.org"],
		["Mücahit Özden Hun: Iğdır and the Mount Ararat rebellion, parts 3, 6 and 7, from interviews with families of the region", "hunacademy.com"],
		["The same: love and rebellion on Mount Ararat, on Yaşar Hanım and her memoir", "hunacademy.com"],
		["Yılmaz Çamlıbel on those who fought at Agirî, from archives and witnesses (in Turkish)", "bianet.org"],
		["Ararat, on the mountain, its water and its borders", "iranicaonline.org"],
		["T. G. Allen and W. L. Sachtleben: across Asia on a bicycle, a pause at the mountain of the ark, 1894, on the camps and the climb", "wikisource.org"],
	]
	c.verification = "Built from the sources named here. The thesis that your list names and the memoirs of Ihsan Nuri and Yaşar Hanım have not been read yet. No historian, nobody from around the mountain or from Zilan, and no speaker of the Kurmanji of Serhed has seen it."
	c.real_people = ["Ihsan Nuri", "Ihsan Nuri Pasha", "Ibrahim Heski", "Biroyê Heskê Têlî", "Yaşar", "Yaşar Hanım", "Ferzende", "Salih Pasha", "Halis"] as Array[String]
	c.characters = CAST
	c.hero = "miran"
	c.army = "soldier25"
	c.states = STATES
	c.opens = "arrive"
	c.aftermath = "later"
	c.films = FILMS
	c.beats = BEATS
	c.codex = CODEX
	c.land = "res://world/history/ararat_place.gd"
	return c

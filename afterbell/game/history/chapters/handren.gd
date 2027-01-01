class_name HandrenChapter
extends RefCounted
## Chapter 9 of the anthology: a spring on Mount Handren in 1966, lived by a
## young man of a village under it who carries flour up to the fighters and
## stays. Everybody who speaks is invented, on both sides. The leaders of the
## time are named in the archive's pages and are neither shown nor quoted.
##
## Places: a name is a spot of HandrenHomes or HandrenWar, [name, east, south]
## is beside one, a Vector2 is a point on the land.

const CAST := {
	"hemin": {"name": "Hêmin", "looks": ["peshmerga66", "1", "young"]},
	"nesrin": {"name": "Dayê Nesrîn", "looks": ["hills66", "1", ""]},
	"groom": {"name": "Sabir", "looks": ["hills66", "0", "adult"]},
	"sabir": {"name": "Sabir", "looks": ["peshmerga66", "3", "adult"]},
	"shirin": {"name": "Şîrîn", "looks": ["hills66", "3", ""]},
	"qadir": {"name": "Mam Qadir", "looks": ["hills66", "0", "elder"]},
	"rizgar": {"name": "Kak Rizgar", "looks": ["peshmerga66", "0", "bearded"]},
	"yusif": {"name": "Yûsif", "looks": ["peshmerga66", "1", "adult"]},
	"selam": {"name": "Selam", "looks": ["peshmerga66", "2", "bearded"]},
	"jasim": {"name": "Jasim", "looks": ["iraq66", "3", "young"]},
	"doctor": {"name": "Army doctor", "looks": ["iraq66_officer", "1", "adult"]},
	"eziz": {"name": "Mamosta Ezîz", "looks": ["town66", "2", "elder"]},
}

const SPRING := {"dryness": 0.05, "leaves": 1.0}
const MAY := {"dryness": 0.14, "leaves": 1.0}
const SUMMER := {"dryness": 0.62, "leaves": 1.0}
const VILLAGE := Rect2(-392, 0, 170, 130)
const STEP := Rect2(-150, 96, 300, 240)

const HILL_FOLK := [["hills66", 0, ["square", -5.0, -3.4], 60, "Dance"], ["hills66", 1, ["square", -4.2, -4.6], 40, "Dance"], ["hills66", 2, ["square", -3.0, -5.6], 20, "Dance"], ["hills66", 3, ["square", -1.6, -6.2], 5, "Dance"], ["hills66", 0, ["square", -0.1, -6.3], -8, "Dance"], ["hills66", 1, ["square", 1.4, -5.9], -22, "Dance"], ["hills66", 2, ["square", 2.7, -5.0], -40, "Dance"],
	["hills66", 3, ["spring", 2.0, 0.4], -90, "carry", ["spring", 11.0, 9.0]], ["hills66", 2, ["mule_yard", -3.0, 2.0], 90], ["hills66", 0, ["square", 6.4, 1.0], 230], ["hills66", 1, ["oven", 1.0, -1.4], 40, "Fixing_Kneeling"], ["hills66", 3, ["square", 7.4, 0.0], 250], ["hills66", 2, ["square", -9.0, 1.0], 70]]
const DASTA := [["peshmerga66", 0, ["wall_left", -1.0, 0.8], 180, "Fixing_Kneeling"], ["peshmerga66", 2, ["wall_far", 0.0, 0.8], 180, "Fixing_Kneeling"], ["peshmerga66", 1, ["behind", 6.0, 2.0], 200], ["peshmerga66", 0, ["behind", -5.0, 3.0], 160, "carry", ["behind", -16.0, 3.0]]]
const ROUND_THE_FIRE := [["peshmerga66", 1, ["cave", -3.0, -1.8], 60, "Fixing_Kneeling"], ["peshmerga66", 2, ["cave", 2.6, -2.6], 300], ["peshmerga66", 0, ["cave", 4.0, 0.6], 270], ["peshmerga66", 3, ["cave", -4.4, 0.6], 90]]
const TOWN_FOLK := [["town66", 0, ["street", 3.0, 6.0], 200, "walk", ["street", 2.0, -22.0]], ["town66", 1, ["shop_8", 0.4, 0.6], 90], ["town66", 2, ["shop_26", -0.5, 0.0], 80], ["town66", 3, ["street", 1.6, 16.0], 0, "carry", ["street", 3.0, -4.0]], ["town66", 0, ["bench", 0.8, 1.6], 90, "Sitting_Idle"], ["town66", 2, ["bench", 0.8, -0.2], 90, "Sitting_Idle"], ["hills66", 0, ["shop_35", 0.6, 0.2], 90], ["town66", 1, ["street", -1.0, -30.0], 180, "walk", ["street", 0.0, 8.0]], ["hills66", 2, ["tea_front", 2.4, 3.0], 250], ["town66", 0, ["shop_48", -0.6, 0.6], 270]]

const STATES := {
	"wedding": {"enter": [["home", 0.6, -0.6], 200], "hour": 14.6, "weather": "clear", "season": SPRING, "bounds": VILLAGE, "sound": ["birds"], "hero": ["hills66", "2", "young"],
		"things": [["sitting_rug", ["square", 6.6, 3.4], 20, 1.0], ["drums", ["square", 3.4, 1.6], 200, 0.8], ["tea_things", ["square", 6.6, 3.2], 100, 1.0]],
		"beasts": [["mule", ["mule_yard", 1.0, 1.0], 200, true], ["mule", ["mule_yard", 3.0, 2.2], 180, false], ["dog", ["home", 4.0, -2.0], 160], ["hen", ["home", -3.0, -1.6], 20], ["hen", ["home", -4.6, -0.8], 200], ["hen", ["oven", 2.0, 1.0], 90]],
		"people": {"nesrin": [["home", -1.4, 0.6], 180], "groom": [["square", 1.2, -1.2], 200], "shirin": [["square", 2.4, -0.6], 215], "qadir": [["mule_yard", -0.6, 0.0], 250], "yusif": [["tins", 1.6, 0.8], 180], "rizgar": [["square", 5.0, 3.6], 260]},
		"folk": HILL_FOLK},
	"path": {"enter": [["village_path", 0.0, 0.0], 110], "hour": 19.5, "weather": "clear", "season": SPRING, "bounds": Rect2(-320, 30, 260, 200), "sound": ["insects", "wind"], "hero": ["hills66", "2", "young"],
		"beasts": [["mule", Vector2(-179, 107), 100, true], ["mule", Vector2(-183, 105), 100, true]],
		"people": {"qadir": [Vector2(-176, 106), 280], "yusif": [Vector2(-172, 110), 250]},
		"folk": []},
	"cave": {"enter": [["cave", 1.0, -10.0], 0], "hour": 22.6, "weather": "clear", "season": SPRING, "bounds": STEP, "sound": ["insects"], "hero": ["hills66", "2", "young"], "fires": ["cave_fire"],
		"beasts": [["mule", ["cave", 9.0, -6.0], 120], ["mule", ["cave", 10.6, -4.4], 150]],
		"people": {"rizgar": [["cave_fire", -1.4, -0.4], 90], "qadir": [["cave", 6.4, -4.6], 200], "sabir": [["cave_fire", 0.8, -1.6], 0], "selam": [["stores", 1.8, 0.0], 270], "yusif": [["cave", -1.6, -1.4], 40]},
		"folk": ROUND_THE_FIRE},
	"walls": {"enter": [["behind", 0.0, 4.0], 180], "hour": 6.4, "weather": "clear", "army": true, "season": MAY, "bounds": Rect2(-120, 60, 260, 170), "sound": ["birds", "wind"], "heard": [["impact_stone", Vector2(66, 60), 9.0, -6.0, 0.4]],
		"people": {"rizgar": [["behind", 1.6, -0.6], 200], "sabir": [["wall_mid", -1.6, 1.4], 180], "yusif": [["wall_right", 1.0, 1.6], 190], "selam": [["wall_left", 3.0, 1.8], 170]},
		"folk": DASTA},
	"held": {"enter": [["wall_mid", 0.0, 2.6], 180], "hour": 12.2, "weather": "clear", "army": true, "season": MAY, "bounds": Rect2(-120, 60, 260, 270), "sound": ["wind"], "smoke": "",
		"people": {"rizgar": [["behind", 1.6, -0.6], 200], "sabir": [["wall_mid", -2.6, 2.4], 90], "yusif": [["wall_right", 0.0, 2.4], 270, "Fixing_Kneeling"], "selam": [["wall_left", 3.0, 1.8], 170], "jasim": [Vector2(21, 159), 200, "Fixing_Kneeling"]},
		"folk": DASTA},
	"dusk": {"enter": [["behind", 3.0, 3.0], 200], "hour": 18.7, "weather": "clear", "army": true, "season": MAY, "bounds": Rect2(-120, 60, 260, 270), "sound": ["insects", "wind"],
		"people": {"rizgar": [["behind", 1.6, -0.6], 200], "yusif": [["behind", -2.6, 2.4], 90, "Fixing_Kneeling"], "jasim": [["behind", -3.8, 1.2], 70, "Fixing_Kneeling"], "sabir": [["wall_mid", -1.6, 1.4], 180], "selam": [["wall_left", 3.0, 1.8], 170]},
		"folk": []},
	"night": {"enter": [["cave", 0.4, -7.0], 0], "hour": 1.6, "weather": "clear", "army": true, "season": MAY, "bounds": Rect2(-60, 150, 240, 190), "sound": ["insects"], "fires": ["cave_fire"],
		"people": {"rizgar": [["cave_fire", -1.4, -0.4], 90], "sabir": [["cave", 4.0, -5.0], 180], "yusif": [["cave_bed", 0.0, 0.4], 90, "Fixing_Kneeling"], "jasim": [["cave", -4.4, -1.6], 60, "Fixing_Kneeling"], "selam": [["cave", 1.6, -2.4], 340]},
		"folk": ROUND_THE_FIRE},
	"dawn": {"enter": [Vector2(-10, 145), 160], "hour": 4.7, "weather": "clear", "army": true, "season": MAY, "bounds": Rect2(-70, -60, 240, 240), "sound": ["birds"],
		"people": {"sabir": [Vector2(-7, 143), 170], "selam": [Vector2(-14, 143), 160]},
		"folk": [["peshmerga66", 0, Vector2(-18, 148), 170], ["peshmerga66", 2, Vector2(-1, 149), 175]]},
	"valley": {"enter": [["outpost", 1.0, 0.6], 180], "hour": 5.9, "weather": "clear", "army": true, "season": MAY, "bounds": Rect2(-60, -150, 260, 250), "sound": ["birds", "wind"], "fires": [Vector2(24, -92), Vector2(-14, -80)],
		"people": {"sabir": [["outpost", -1.4, -1.4], 180], "selam": [["outpost", 3.6, -1.6], 190]},
		"folk": []},
	"truce": {"enter": [["head_tent", 2.0, 4.0], 90], "hour": 9.2, "weather": "cloudy", "army": true, "truce": true, "season": MAY, "bounds": Rect2(-60, -150, 280, 250), "sound": ["wind"], "fires": [Vector2(24, -92)],
		"things": [["bundle", Vector2(80, -28), 40, 1.0]],
		"people": {"rizgar": [["map", 1.0, 0.8], 90], "doctor": [["cars", 1.6, 0.6], 270], "selam": [["head_tent", -3.0, 1.0], 100], "jasim": [["cars", -3.0, 2.0], 80]},
		"folk": [["iraq66", 3, ["cars", 2.6, 2.4], 270], ["iraq66", 2, ["cars", 9.4, 1.2], 260], ["peshmerga66", 0, ["head_tent", 5.0, 3.0], 90], ["peshmerga66", 1, Vector2(60, -60), 160]]},
	"town": {"enter": [["town_road", -1.0, 0.0], 180], "hour": 17.2, "weather": "clear", "season": SUMMER, "bounds": Rect2(-450, 344, 92, 104), "lanes": true, "sound": ["birds"], "hero": ["town66", "0", "young"],
		"things": [["cart", ["street", 3.6, 11.0], 20, 1.0], ["grain_sack", ["shop_26", 1.6, 1.6], 0, 1.0]],
		"beasts": [["mule", ["street", 4.0, -9.0], 160, true], ["dog", ["tea_front", 2.0, 7.0], 200], ["hen", ["street", 3.0, 3.0], 40]],
		"people": {"shirin": [["tea_front", 1.6, -2.6], 260], "nesrin": [["tea_front", 2.6, -3.4], 250], "eziz": [["tea", -0.6, -0.8], 90], "yusif": [["tea", 1.4, 3.0], 200], "qadir": [["town_end", 0.0, 3.0], 0]},
		"crowd_folk": TOWN_FOLK,
		"folk": [["hills66", 1, ["tea_front", 3.4, -1.4], 260], ["town66", 1, ["tea_front", 3.0, 0.6], 270], ["town66", 3, ["tea_front", 1.8, 1.6], 280]]},
	"later": {"enter": [["home", 0.6, -0.6], 200], "hour": 8.6, "weather": "clear", "season": SUMMER, "bounds": Rect2(-440, -200, 640, 560), "sound": ["birds"], "gone": true, "hero": ["hills66", "2", "young"],
		"beasts": [["mule", ["mule_yard", 1.0, 1.0], 200, true], ["dog", ["home", 4.0, -2.0], 160], ["hen", ["home", -3.0, -1.6], 20], ["hen", ["home", -4.6, -0.8], 200]],
		"people": {"nesrin": [["home", -1.4, 0.6], 180], "shirin": [["spring", 2.0, 0.6], 240], "groom": [["spring", 3.2, 1.4], 250]},
		"folk": [["hills66", 2, ["mule_yard", -3.0, 2.0], 90], ["hills66", 0, ["square", 6.4, 1.0], 230], ["hills66", 1, ["oven", 1.0, -1.4], 40, "Fixing_Kneeling"]]},
}

const FILMS := {
	"opening": [
		{"card": "Mount Handren", "over": "April 1966, under the mountains of Rawanduz", "say": "", "time": 4.5},
		{"from": Vector3(-420, 190, -40), "to": Vector3(-396, 178, -14), "look": Vector3(-322, 124, 66), "fov": 46.0, "time": 7.0, "say": "There has been war in these mountains for five years, with pauses. In a pause people plant, and mend walls, and marry."},
		{"from": Vector3(-300, 134, 44), "to": Vector3(-306, 131, 48), "look": Vector3(-320, 126, 58), "fov": 50.0, "time": 5.5, "say": "Today they marry."},
	],
	"flour": [
		{"card": "", "over": "The same evening", "say": "A tenth of the flour goes up the mountain. It has gone up every week since the snow went, on two mules, when it is too dark to be seen from the air.", "time": 6.0},
		{"from": Vector3(-214, 136, 40), "to": Vector3(-206, 134, 48), "look": Vector3(-172, 128, 112), "fov": 44.0, "time": 5.5, "say": "Mam Qadir walks in front, because the mules know him, and the path knows the mules."},
	],
	"cave": [
		{"card": "", "over": "Two hours later", "say": "", "time": 2.5},
		{"from": Vector3(34, 246, 284), "to": Vector3(40, 241, 290), "look": Vector3(52, 231, 311), "fov": 46.0, "time": 5.5, "say": "Ten men and a fire that nobody below can see. They call themselves a dasta, a handful."},
	],
	"stayed": [
		{"card": "", "over": "May", "say": "He was going to stay until the mules had rested.", "time": 4.5},
		{"from": Vector3(170, 190, 30), "to": Vector3(150, 184, 40), "look": Vector3(66, 128, -60), "fov": 52.0, "time": 7.0, "say": "Then the army came through the gorge, with lorries and guns, and put its tents in the valley between Handren and Zozik. It is a good valley. There is water, and a mountain on either side that looks into every tent."},
		{"from": Vector3(66, 196, 190), "to": Vector3(60, 195, 186), "look": Vector3(24, 184, 166), "fov": 50.0, "time": 5.0, "say": "So the army has to have the mountain."},
	],
	"noon": [{"card": "", "over": "Noon", "say": "It is so quiet that a bird begins.", "time": 3.5}],
	"evening": [
		{"card": "", "over": "The third evening", "say": "They have come up every day, and every day they have gone down again. Every day there are fewer cartridges.", "time": 5.5},
		{"from": Vector3(90, 194, 196), "to": Vector3(84, 193, 192), "look": Vector3(28, 184, 176), "fov": 46.0, "time": 5.0, "say": ""},
	],
	"night": [
		{"card": "", "over": "After midnight", "say": "Below them the army sits in the empty walls, and lights cigarettes, and thinks that it has won.", "time": 5.0},
		{"from": Vector3(40, 262, 250), "to": Vector3(44, 258, 254), "look": Vector3(62, 128, 60), "fov": 48.0, "time": 6.0, "say": "On every side of the valley men are walking without a sound. Nobody has told Hêmin how many they are. He asks Selam. Selam says: enough, or not enough."},
	],
	"dawn": [
		{"card": "", "over": "12 May, before the sun", "say": "", "time": 3.0},
		{"from": Vector3(-40, 176, 160), "to": Vector3(-34, 172, 154), "look": Vector3(66, 128, 60), "fov": 46.0, "time": 5.5, "say": "They come down through the oaks to the side of the walls, not over them."},
	],
	"down": [
		{"card": "", "over": "", "say": "On the other slope, from Zozik and from the west, it has begun as well. You cannot see it. You can only hear that the valley has become small.", "time": 6.0},
		{"from": Vector3(80, 138, 92), "to": Vector3(78, 135, 84), "look": Vector3(110, 72, -100), "fov": 50.0, "time": 5.5, "say": "At the end of the camp are three tents with wires going into them."},
	],
	"cars": [
		{"from": Vector3(200, 82, -124), "to": Vector3(186, 78, -122), "look": Vector3(150, 70, -112), "fov": 40.0, "time": 7.0, "say": "In the middle of the morning two cars come along the road, slowly, in first gear. Each of them has a white cloth on a stick."},
		{"card": "", "over": "", "say": "Kak Rizgar walks along the line and pushes the barrels down with his hand, one after the other.", "time": 4.5},
	],
	"june": [
		{"card": "", "over": "29 June 1966", "say": "In Baghdad the prime minister reads twelve points on the wireless. Among them are the Kurdish language, and schools, and that nobody will be punished for what they did on either side.", "time": 7.5},
		{"card": "", "over": "The first week of July, in Rawanduz", "say": "Not all of it was kept. But that week the road was open, and people went to the tea house to hear who was coming home.", "time": 6.0},
	],
	"home": [{"card": "", "over": "August", "say": "The army sent men up without rifles to look for their dead on Handren. People from the villages showed them the places.", "time": 6.5}],
}

const CODEX := {
	"village": {"title": "The village", "kind": "invented", "text": "The village on Handren's lower step, everybody in it and everybody who speaks in this chapter are made up. Distances are shortened so that they can be walked: Rawanduz lies hours away in truth, and the mountain is many times higher."},
	"mountains": {"title": "Handren and Zozik", "kind": "documented", "text": "Two mountains by the plain of Diana, near Rawanduz, with a valley between them. Handren is the higher and has woods on it. Whoever stood on them looked down on the road from the gorge of Gali Ali Beg toward Iran."},
	"tenth": {"title": "Bread for the mountain", "kind": "documented", "text": "The Peshmerga lived from what the villages gave them. Studies speak of a share of the harvest, of loads carried by people and animals at night, and of caves in which flour, sugar and cheese were kept."},
	"dasta": {"title": "A handful of men", "kind": "documented", "text": "The smallest group was the dasta, about ten. Five of them made a pal. They had old British and German rifles, Czech ones when there were rounds for them, and what they took from the army."},
	"together": {"title": "Who was on the mountain", "kind": "documented", "text": "Members of the Iraqi Communist Party had their own partisans in these mountains and fought beside the Kurdish forces at Handren. Assyrians from the villages of this country fought among the Peshmerga in those years too. Yûsif and Selam are made up and stand for them."},
	"path": {"title": "The patrol on the path", "kind": "invented", "text": "The fight on the mule path is made up. That bread went up by night, and that patrols looked for it, is told in many accounts of the war."},
	"soldiers": {"title": "Those who came up", "kind": "documented", "text": "Many of the soldiers were conscripts, some of them from the marshes and plains of the far south, who had never seen a mountain. A company commander's memoir tells of low walls of stone, of cold nights and of mule trains that stopped coming."},
	"walls": {"title": "The days before", "kind": "disputed", "text": "Iraqi, Kurdish and other accounts do not agree on which day which height was taken, lost or given up on purpose between 2 and 12 May. The game tells one made up piece of it, at one made up row of walls."},
	"leaders": {"title": "Who commanded", "kind": "disputed", "text": "Mustafa Barzani led the Kurdish movement, and his son Idris is named by many as the commander at Handren. A captain, Kamal Naaman, is named for the communist partisans. Who planned the attack is told differently by each side, and an Israeli officer's account claims a part in it that others reject. None of them is shown here."},
	"twelfth": {"title": "12 May 1966", "kind": "documented", "text": "On the morning of 11 or 12 May the Kurdish forces attacked the army's camp in the valley from the heights, and a mountain brigade was broken within hours. The army left weapons and stores behind and went back toward Rawanduz."},
	"numbers": {"title": "How many died", "kind": "disputed", "text": "The numbers given for the soldiers killed at Handren lie between some hundreds and some thousands. For the Peshmerga they are much smaller and just as uncertain. No number is given in play."},
	"white": {"title": "White cloths", "kind": "documented", "text": "One account tells of two army cars that came under white flags after the battle. What was said to them, and the doctor in this chapter, are made up."},
	"declaration": {"title": "The declaration of June", "kind": "documented", "text": "On 29 June 1966 Prime Minister Abd al-Rahman al-Bazzaz announced a programme of twelve points that recognised Kurdish national rights within Iraq. He was out of office within weeks. Much of it was never carried out, and the war came back before the end of the decade."},
	"tea": {"title": "Waiting for news", "kind": "invented", "text": "The tea house and the reading of the names are made up. There was no list. Families learned it from whoever came down first, and many never learned it."},
	"dead": {"title": "The dead of both sides", "kind": "documented", "text": "Soldiers were buried on the mountain and by the plain of Diana. Bones were still being found on Handren decades later. The names of most who lie there are not written anywhere near it."},
	"clothes": {"title": "The clothes", "kind": "invented", "text": "Jackets, wide trousers, long sashes, small turbans and cartridge belts follow photographs from the 1960s. The soldiers wear plain khaki without any mark of a unit. Colours and details are a careful guess."},
}

const BEATS := [
	{"do": "film", "film": "opening", "state": "wedding"},
	{"do": "talk", "who": "nesrin", "at": "home", "text": "Speak with your mother at the door", "page": "village", "lines": [
		["Dayê Nesrîn", "You have your good jacket on, and you have already been in the mule yard with it. I can smell that."],
		["Hêmin", "Mam Qadir wanted a strap mended."],
		["Dayê Nesrîn", "Mam Qadir always wants a strap mended. Take the bread from the oven to the guests, before they start to eat the bride's father."]]},
	{"do": "fetch", "load": "bread_bundle", "at": ["oven", 0.2, -0.4], "to": ["square", 4.6, 2.0], "prompt": "Take the bread", "prompt_to": "Put the bread on the cloth", "text": "Take the bread from the oven", "text_to": "Carry the bread to the guests in the square", "lines": [
		["Kak Rizgar", "Bless the hands. Sit, sit. In my cave we have bread too. We use it for building."],
		["Hêmin", "Are you staying the night, Kak Rizgar?"],
		["Kak Rizgar", "A guest who carries a rifle stays until the tea is finished. It is better for the house."]]},
	{"do": "gather", "text": "See to the wedding (%d of %d)", "page": "mountains", "marks": [
		{"id": "water", "at": "spring", "prompt": "Fill the jars for the guests", "lines": [["A girl at the spring", "They say that Handren gives water to whoever is polite to it. My brother shouted at it once. For a week, only mud."], ["Hêmin", "Your brother fell into it. That was the mud."]]},
		{"id": "drum", "at": ["square", 3.0, 1.0], "prompt": "Ask the drummer for a slower one", "lines": [["Drummer", "Slower? There are grandmothers in that line who have been waiting for this since the last war."], ["Drummer", "Good. One slow one. For the bridegroom's feet. He has been stepping on her since noon."]]},
		{"id": "wall", "at": ["village_path", -4.0, -3.0], "prompt": "Put the stones back on the wall", "lines": [["Hêmin", "Every spring the same ones fall. My father knew them by name."]]},
		{"id": "line", "at": ["square", 3.6, -4.2], "prompt": "Take a hand, and dance", "lines": [["Sabir", "Left foot. The other left. Hêmin, you walk over that mountain in the dark, and you cannot walk in a circle?"], ["Hêmin", "The mountain does not hold my hand."]]}]},
	{"do": "talk", "who": "groom", "at": ["square", 1.2, -1.2], "text": "Wish Sabir and Şîrîn luck", "lines": [
		["Hêmin", "May you grow old on one pillow."],
		["Şîrîn", "He snores already. I heard it through two walls when we were ten."],
		["Sabir", "I have asked Kak Rizgar for forty days at home. He said yes, he said thirty, and he looked at the mountain when he said it."],
		["Şîrîn", "I also looked at it. I told it: forty."]]},
	{"do": "talk", "who": "yusif", "at": ["tins", 1.6, 0.8], "text": "Yûsif has put tins on the wall behind the houses", "page": "together", "lines": [
		["Yûsif", "At a wedding in Diana we shoot into the air. Kak Rizgar says that a cartridge costs as much as a hen, so here we shoot at something."],
		["Hêmin", "I have never held one."],
		["Yûsif", "Good. Then you have no bad habits. It pushes. Let it. Look along the top until there is nothing in the world but the tin."]]},
	{"do": "shoot", "at": ["tins", 0.0, -0.4], "near": 2.6, "with": "bolt", "rounds": 20, "text": "Shoot the tins off the wall (%d of %d)", "marks": [
		{"id": "a", "at": ["tin_line", -3.0, 0.0]}, {"id": "b", "at": ["tin_line", -1.0, 0.0]}, {"id": "c", "at": ["tin_line", 1.0, 0.0]}, {"id": "d", "at": ["tin_line", 3.0, 0.0]}], "lines": [
		["Yûsif", "Four hens. The village will never forgive you."],
		["Hêmin", "It is easy, when they stand still."],
		["Yûsif", "Yes. And when they do not look at you."]]},
	{"do": "talk", "who": "qadir", "at": ["mule_yard", -0.6, 0.0], "text": "Mam Qadir is loading in the mule yard", "page": "tenth", "lines": [
		["Mam Qadir", "My nephew was going to come with me tonight. He has danced until he is lame. I need somebody with two feet."],
		["Hêmin", "Tonight? They are still dancing."],
		["Mam Qadir", "The music is why it is tonight. Whoever listens for us down there hears a drum. Tell your mother that I will bring you back before the bread is cold."]]},
	{"do": "talk", "who": "nesrin", "at": "home", "text": "Tell your mother", "lines": [
		["Dayê Nesrîn", "He told your father the same about the bread."],
		["Hêmin", "I am only leading a mule."],
		["Dayê Nesrîn", "Take his coat. It is too large for you. That is a good thing in a coat, there is room in it for you to come back."]]},
	{"do": "film", "film": "flour", "state": "path"},
	{"do": "reach", "at": Vector2(-190, 98), "near": 7.0, "text": "Catch up with Mam Qadir on the mule path", "lines": [
		["Mam Qadir", "Slowly. If you hurry a mule at night, it begins to think."],
		["Yûsif", "Quiet. Listen. Down in the gully, that is not a goat. Goats do not whisper."]]},
	{"do": "talk", "who": "yusif", "at": Vector2(-172, 110), "text": "Go to Yûsif", "lines": [
		["Yûsif", "A patrol. Somebody has told them which night there is music. Here, take mine from this afternoon. I have another."],
		["Hêmin", "Yûsif, those were tins."],
		["Yûsif", "Lie behind something. Come up, fire, go down. Never twice from the same stone. And stay between them and the flour, there are forty people up there who have not eaten."]]},
	{"do": "fight", "at": Vector2(-172, 114), "near": 7.0, "deep": 30.0, "with": "bolt", "page": "path", "text": "Keep the patrol from the mules (%d of %d)", "fell": "Yûsif drags you behind the rock by your father's coat. They are still coming",
		"dress": "iraq66", "keep": {"at": Vector2(-181, 106), "near": 6.0, "time": 14.0, "warn": "They are at the mules", "gone": "The mules are gone, and the flour with them"},
		"friends": [["yusif", Vector2(-166, 116)]], "between": 3.0, "tips": ["Get down behind a stone. When one of them comes up to aim, he can be hit", "A round that goes close by makes them keep their heads down", "The sergeant fires in bursts. Move while he loads"], "waves": [
		[["conscript", Vector2(-118, 116)], ["conscript", Vector2(-122, 104)], ["conscript", Vector2(-114, 110)]],
		[["conscript", Vector2(-114, 124)], ["conscript", Vector2(-126, 92), "take"], ["conscript", Vector2(-120, 110)], ["regular", Vector2(-116, 102)]],
		[["sergeant", Vector2(-116, 118), "", ["iraq66", "2", "bearded"]], ["conscript", Vector2(-124, 94), "take"], ["regular", Vector2(-118, 126), "take"], ["conscript", Vector2(-112, 108)]]], "lines": [
		["Yûsif", "They are going. Do you hear? They are falling over everything. They are as frightened as you are."],
		["Hêmin", "How do you know how frightened I am?"],
		["Yûsif", "You are holding my sleeve."]]},
	{"do": "lead", "who": ["qadir", "yusif"], "to": Vector2(-108, 174), "near": 7.0, "text": "Bring them up to the top of the path", "lines": [
		["Mam Qadir", "Thirty years I have gone over this mountain. First with tobacco, then with sugar, now with flour. The mule thinks that it is all the same thing."],
		["Hêmin", "Is it?"],
		["Mam Qadir", "Somebody always shoots at you for it. So, yes."]]},
	{"do": "film", "film": "cave", "state": "cave"},
	{"do": "talk", "who": "rizgar", "at": "cave_fire", "text": "Give Kak Rizgar the flour", "page": "dasta", "lines": [
		["Kak Rizgar", "Two sacks, and one hole in the second. You have paid a toll on the way."],
		["Yûsif", "He stood. He did not even fire at me."],
		["Kak Rizgar", "Then drink tea. The path down is watched now, until they are tired of it. Two nights, or three. Your mother will curse me, and she is right."]]},
	{"do": "gather", "text": "Meet those round the fire (%d of %d)", "marks": [
		{"id": "sabir", "at": ["cave_fire", 1.4, -1.8], "prompt": "Sit down by Sabir", "lines": [["Hêmin", "Sabir! You are married. Since noon!"], ["Sabir", "Kak Rizgar came to the door in the evening with his cap in his hand. He did not say a word. Şîrîn gave me the rifle herself, and then she shut the door so that I should not hear her."]]},
		{"id": "selam", "at": ["stores", 1.0, -0.2], "prompt": "Speak with the one who reads", "lines": [["Selam", "I am from Baghdad. I was a printer. My city is twelve hundred years old, and I was put out of it for a sheet of paper."], ["Hêmin", "Then why do you not hate it?"], ["Selam", "Who? The city? My mother lives in it. One day I will go home and print something so dull that nobody is arrested."]]},
		{"id": "beds", "at": ["cave_bed", 0.4, -0.4], "prompt": "Look at the wall of the cave", "lines": [["Hêmin", "There are names scratched in the rock. And under them small lines, in fives. Some of them stop in the middle of a five."]]}]},
	{"do": "film", "film": "stayed", "state": "walls"},
	{"do": "talk", "who": "rizgar", "at": ["behind", 1.6, -0.6], "text": "Go to Kak Rizgar behind the walls", "page": "soldiers", "lines": [
		["Kak Rizgar", "They will come up between the oaks, because there is shade there. They are boys from places where the highest thing is a palm tree. Do not think about that until the evening."],
		["Kak Rizgar", "We have forty cartridges each. It sounds like many. In front of the wall there are stones that Sabir has loosened with a bar. When they stand close together on the steep part, push."],
		["Hêmin", "And if they come over the wall?"],
		["Kak Rizgar", "Then we have been talking for too long."]]},
	{"do": "gather", "text": "Get the wall ready (%d of %d)", "marks": [
		{"id": "gap", "at": ["wall_mid", 3.0, 0.8], "prompt": "Build the wall up", "lines": [["Sabir", "Leave that gap. A wall without a gap is only a grave standing up."]]},
		{"id": "water", "at": ["wall_right", -1.0, 1.4], "prompt": "Leave water by Yûsif", "lines": [["Yûsif", "Put it in the shade. At noon it will be worth more than the rifle."]]},
		{"id": "look", "at": "lookout", "prompt": "Count the tents", "page": "walls", "lines": [["Hêmin", "I have counted three times, and each time there were more."], ["Selam", "They are close together, so that they can hear each other. Look at that. It is a town. It has a street already."]]}]},
	{"do": "fight", "at": ["wall_mid", 0.0, 1.0], "near": 6.0, "deep": 60.0, "with": "bolt", "rounds": 60, "free": true, "text": "Hold the wall (%d of %d)", "fell": "Sabir pulls you down behind the stones. You are bleeding and you have not noticed. They are still coming up",
		"dress": "iraq66", "keep": {"at": ["wall_mid", 0.0, 4.0], "near": 9.0, "time": 28.0, "warn": "They are at the wall", "gone": "They are over the wall. Throw them back down"},
		"friends": [["sabir", Vector2(20, 170.4)], ["yusif", Vector2(57, 170.4)], ["selam", Vector2(-4, 170.8)]], "between": 5.0, "within": 55.0,
		"tips": ["They are far. Breathe out before you fire, and count what is left", "They stand close together on the steep part. The loosened stones lie in front of the wall", "Something shines among the trees. He has a glass on his rifle: do not come up twice in the same place", "They have brought a machine gun. Stay low when it speaks, and move when it stops"],
		"burn": [{"id": "one", "at": Vector2(12, 169.4), "to": Vector2(14, 130), "prompt": "Push the stones over", "how": "roll"}, {"id": "two", "at": Vector2(43, 169.4), "to": Vector2(40, 130), "prompt": "Push the stones over", "how": "roll"}, {"id": "three", "at": Vector2(69, 170.0), "to": Vector2(64, 130), "prompt": "Push the stones over", "how": "roll"}], "waves": [
		[["conscript", Vector2(14, 118)], ["conscript", Vector2(34, 112)], ["conscript", Vector2(50, 116)]],
		[["regular", Vector2(24, 112)], ["conscript", Vector2(38, 114), "take"], ["conscript", Vector2(10, 116)], ["conscript", Vector2(56, 112), "take"]],
		[["marksman", Vector2(6, 114)], ["regular", Vector2(46, 110)], ["conscript", Vector2(30, 112), "take"], ["conscript", Vector2(20, 116)]],
		[["machine_gunner", Vector2(34, 118)], ["sergeant", Vector2(52, 112), "", ["iraq66", "2", "bearded"]], ["conscript", Vector2(16, 112), "take"], ["conscript", Vector2(42, 110)]]], "lines": [
		["Sabir", "They have stopped. Why have they stopped?"],
		["Selam", "It is noon. Somebody has remembered that they have not eaten."],
		["Sabir", "Nine. I have nine left. I had a wife and forty cartridges, and now I have a wife."]]},
	{"do": "film", "film": "noon", "state": "held"},
	{"do": "talk", "who": "jasim", "at": Vector2(21, 159), "text": "Somebody is lying in front of the wall, and he is not dead", "lines": [
		["Jasim", "Don't. Please. I have thrown it away. Look, it is over there. I have thrown it away."],
		["Hêmin", "What does he say? Selam! What does he say?"],
		["Selam", "He says that his name is Jasim, and that he is from Amara, and that he would like his mother not to be told."]]},
	{"do": "fetch", "load": "water_jar", "at": ["wall_right", -1.4, 1.6], "to": Vector2(20, 160.4), "prompt": "Take the water", "prompt_to": "Give him the water", "text": "Fetch the water from behind the wall", "text_to": "Take the water to him", "lines": [
		["Jasim", "Is it yours? All of it?"],
		{"speaker": "Selam", "text": "He asks if there is enough. What shall I tell him?", "choices": [
			{"id": "all", "text": "Tell him to drink it all", "then": [["Selam", "I have told him that you are a rich man."], ["Jasim", "He does not look like a rich man."]]},
			{"id": "half", "text": "Tell him to leave half for Yûsif", "then": [["Selam", "He has left more than half. He has also said thank you to Yûsif, who shot him."], ["Yûsif", "Tell him that I was aiming at the tree."]]}]}]},
	{"do": "lead", "who": ["jasim"], "to": ["behind", -3.8, 1.2], "near": 5.0, "text": "Bring Jasim behind the wall", "lines": [
		["Jasim", "At home it is all water. You step out of the door into a boat. When they brought us here at night I put out my hand and there was stone in front of my face, and I thought: this is the end of the world, they have built a wall there."],
		["Hêmin", "What does he say?"],
		["Selam", "He says that you have too much mountain."]]},
	{"do": "film", "film": "evening", "state": "dusk"},
	{"do": "talk", "who": "rizgar", "at": ["behind", 1.6, -0.6], "text": "Kak Rizgar has come from the command", "page": "leaders", "lines": [
		["Kak Rizgar", "We are leaving the wall."],
		["Sabir", "Three days! We have held it for three days!"],
		["Kak Rizgar", "And tonight they shall have it. They shall write home that they have it. They shall sleep in it with their boots off. That is all that I may tell you, and it is more than I was told."],
		["Kak Rizgar", "Those who cannot walk go first. Somebody has to stay until they are at the cave, and make as much noise as ten."],
		["Hêmin", "I can make noise."]]},
	{"do": "fight", "at": ["wall_mid", 0.0, 1.0], "near": 7.0, "deep": 60.0, "with": "bolt", "rounds": 45, "text": "Hold until the wounded are away (%d of %d)", "fell": "Sabir has you by the belt, behind the second wall. Not yet. They are not at the cave yet",
		"dress": "iraq66", "keep": {"at": ["behind", 0.0, 4.0], "near": 10.0, "time": 24.0, "warn": "They are behind the first wall", "gone": "They are on the path to the cave. Not that. Back"},
		"friends": [["sabir", Vector2(21, 170.4)], ["selam", Vector2(53, 170.4)]], "between": 4.0, "within": 52.0,
		"tips": ["Behind you is a second wall. Use it when the first one is lost", "They are coming from both sides now", "One more time. Then run for the path"], "waves": [
		[["regular", Vector2(20, 120)], ["conscript", Vector2(44, 116)], ["conscript", Vector2(32, 114), "take"]],
		[["conscript", Vector2(-8, 124), "take"], ["conscript", Vector2(0, 118)], ["sergeant", Vector2(70, 122), "take", ["iraq66", "2", "bearded"]], ["conscript", Vector2(62, 116)]],
		[["machine_gunner", Vector2(30, 122)], ["regular", Vector2(12, 116), "take"], ["conscript", Vector2(56, 116), "take"], ["conscript", Vector2(40, 112)]]], "lines": [
		["Sabir", "That was the whistle. They are up. Run, Hêmin, run!"],
		["Selam", "I have never in my life been so happy to lose something."]]},
	{"do": "reach", "at": ["cave", 0.0, -6.0], "near": 8.0, "text": "Up the path to the cave, and do not look back", "lines": [
		["Yûsif", "You came. I had begun to divide your things."]]},
	{"do": "film", "film": "night", "state": "night"},
	{"do": "talk", "who": "sabir", "at": ["cave", 4.0, -5.0], "text": "Sabir is sitting outside, in the dark", "lines": [
		["Sabir", "Listen. In the village somebody has lit an oven. I can smell it. That is not possible, is it? It is two hours."],
		["Hêmin", "It is the wind from there."],
		["Sabir", "I have been married for twenty days, and I have been at home for half of one. If I am late, tell her that I counted. She will understand. Forty, tell her. I was counting."],
		["Hêmin", "Tell her yourself."],
		["Sabir", "Yes. Of course. That is the plan."]]},
	{"do": "gather", "text": "Before they go (%d of %d)", "marks": [
		{"id": "rounds", "at": ["stores", 0.6, 0.0], "prompt": "Take your share of the cartridges", "lines": [["Selam", "Their own, from the lorry that took the wrong road. Look at the stamp. We could have been friends, this box and I, in Baghdad."]]},
		{"id": "jasim", "at": ["cave", -3.6, -2.0], "prompt": "Give Jasim the blanket", "lines": [["Jasim", "You are going down there."], ["Hêmin", "Yes."], ["Jasim", "The second tent from the stream, with the patch. There is one called Abbas in it. He is fat, and he sings. If you see him. I am only saying."]]},
		{"id": "yusif", "at": ["cave_bed", 0.6, -0.4], "prompt": "Say goodbye to Yûsif", "lines": [["Yûsif", "I cannot walk, so I will guard the prisoner. The prisoner cannot walk either. We are both very dangerous."], ["Yûsif", "My mother's cross. Give it back to me tomorrow. I am lending it, do you hear? Lending."]]}]},
	{"do": "film", "film": "dawn", "state": "dawn"},
	{"do": "talk", "who": "sabir", "at": Vector2(-7, 143), "text": "Stay close to Sabir", "lines": [
		["Sabir", "There, on the shoulder. Sacks, two tents, and a pipe that throws shells. While it stands there nobody gets into the valley."],
		["Selam", "It has a wire down to the tents. Cut that first. Then it can shout as much as it likes."],
		["Hêmin", "They are asleep."],
		["Selam", "Not all of them. One is making tea."]]},
	{"do": "fight", "at": Vector2(12, 124), "near": 8.0, "deep": 90.0, "with": "bolt", "rounds": 80, "text": "Go down and take the outpost: the wire, and the mortar (%d of %d)", "fell": "You wake with leaves in your mouth. Sabir is lying beside you and firing. Up",
		"dress": "iraq66", "friends": [["sabir", Vector2(6, 126)], ["selam", Vector2(18, 128)], [["peshmerga66", "0", ""], Vector2(-2, 128)]], "between": 3.0, "within": 34.0,
		"tips": ["Go from stone to stone. The others fire while you run", "Go round the sacks. From the side there is nothing in front of them", "They are waking up in the tents"],
		"ground": [[Vector2(12, 124), 90.0], [Vector2(38, 104), 18.0], [Vector2(50, 92), 14.0], ["outpost", 14.0]],
		"burn": [{"id": "wire", "at": "radio_wire", "prompt": "Cut the wire", "how": "cut"}, {"id": "pipe", "at": ["outpost", -0.4, -1.6], "prompt": "Push the mortar over", "how": "push"}], "waves": [
		[["conscript", ["outpost", -4.0, 2.0]], ["regular", ["outpost", 3.0, 2.0]], ["conscript", Vector2(40, 98)]],
		[["machine_gunner", ["outpost", 0.0, 1.8]], ["regular", ["outpost", 9.0, 6.0]], ["conscript", ["outpost", -9.0, 5.0]]],
		[["sergeant", ["outpost", 2.0, -10.0], "", ["iraq66", "2", "bearded"]], ["regular", ["outpost", -6.0, -9.0]], ["marksman", ["outpost", 12.0, -10.0]], ["conscript", ["outpost", 6.0, -12.0]]]], "lines": [
		["Selam", "Sabir? Where is... There you are. Say something when I call you."],
		["Sabir", "I was looking at the tea. It is still hot."],
		["Selam", "Look down there. God, look. They are running into one another."]]},
	{"do": "film", "film": "down", "state": "valley"},
	{"do": "talk", "who": "sabir", "at": ["outpost", -1.4, -1.4], "text": "Look at the valley with Sabir", "page": "twelfth", "lines": [
		["Sabir", "Three tents. When there is nobody left in there who says stand, nobody will stand. Then it is over, Hêmin. Then we go home."],
		["Hêmin", "You go to the left of the stream?"],
		["Sabir", "To the left. You to the right. Whoever is there first makes tea."]]},
	{"do": "fight", "at": Vector2(70, 30), "near": 9.0, "deep": 90.0, "with": "bolt", "rounds": 100, "text": "Down through the camp to the three tents", "fell": "Somebody turns you on your back, and says that you are not dead. It is Selam. He is annoyed. Up",
		"dress": "iraq66", "friends": [["selam", Vector2(76, 34)], [["peshmerga66", "0", ""], Vector2(62, 34)], [["peshmerga66", "3", ""], Vector2(82, 32)]], "between": 3.0, "within": 36.0,
		"ground": [[Vector2(70, 30), 90.0], [Vector2(68, -8), 18.0], [Vector2(78, -46), 18.0], [Vector2(98, -80), 18.0], ["head_tent", 13.0]],
		"tips": ["Do not stay in the lane between the tents. They can see down it", "The gun is behind the sacks by the stream. Go wide of it", "Someone with a glass, near the lorries", "These are the last who still stand. They know what they are doing"], "waves": [
		[["regular", Vector2(56, -30)], ["conscript", Vector2(80, -26)], ["conscript", Vector2(66, -40)]],
		[["machine_gunner", Vector2(72, -60)], ["regular", Vector2(92, -56)], ["conscript", Vector2(50, -58)], ["conscript", Vector2(84, -70)]],
		[["marksman", Vector2(100, -100)], ["sergeant", Vector2(80, -84), "", ["iraq66", "2", "bearded"]], ["regular", Vector2(64, -84)], ["conscript", Vector2(96, -80)]],
		[["sergeant", ["head_tent", -4.0, 2.0], "", ["iraq66_officer", "1", ""]], ["regular", ["head_tent", 3.0, 6.0]], ["regular", ["head_tent", -9.0, 5.0]], ["machine_gunner", ["head_tent", -1.0, 6.4]]]], "lines": [
		["Selam", "It has stopped. Do you hear it? It has stopped. I can hear the stream."],
		["Hêmin", "I am here first. Where is Sabir?"]]},
	{"do": "film", "film": "cars", "state": "truce"},
	{"do": "talk", "who": "doctor", "at": ["cars", 1.6, 0.6], "text": "Walk to the cars, with the rifle on your back", "page": "white", "lines": [
		["Army doctor", "I am a doctor. I have no weapon. I was told to ask for our dead and our wounded, and I was not told what to offer for them. I have cigarettes."],
		["Selam", "He says that he has cigarettes."],
		{"speaker": "Army doctor", "text": "There are men lying up there who can still be saved. I need people who know the slope. Will one of you go up with me?", "choices": [
			{"id": "go", "text": "I know the slope", "then": [["Hêmin", "I will go. I am looking for somebody too."], ["Army doctor", "Then we will both look at every face. You at mine, and I at yours."]]},
			{"id": "first", "text": "First I have to find my friend", "then": [["Hêmin", "First I look for Sabir."], ["Army doctor", "Where did you see him last? Good. I have eleven who I saw last in the same place. Come."]]}]}]},
	{"do": "gather", "text": "Look for Sabir on the left of the stream (%d of %d)", "page": "numbers", "marks": [
		{"id": "tent", "at": Vector2(34, -72), "prompt": "Look into the tent with the patch", "lines": [["Hêmin", "There are two blankets, folded. Nobody. Somebody has left a mouth organ on the pillow."]]},
		{"id": "stream", "at": Vector2(22, -108), "prompt": "Go down to the stream", "lines": [["Army doctor", "This one is breathing. Hold his head. Not like that. Like something that belongs to somebody."]]},
		{"id": "ditch", "at": Vector2(74, -22), "prompt": "Pick up what is lying there", "lines": [["Hêmin", "It is his cap. The one she sewed. It is dry. There is nothing on it. It is only lying here."], ["Selam", "Then he has lost his cap. A man can lose his cap, Hêmin."]]},
		{"id": "calls", "at": Vector2(40, 2), "prompt": "Call for him", "lines": [["Hêmin", "Sabir!"], ["Selam", "Again. Only the mountain has answered."]]}]},
	{"do": "talk", "who": "rizgar", "at": ["map", 1.0, 0.8], "text": "Go back to Kak Rizgar", "page": "dead", "lines": [
		["Kak Rizgar", "Some were carried over to the other side of the mountain before it was light. Some were taken down the wrong way. There was nobody who wrote it down. I should have had somebody who writes it down."],
		["Hêmin", "What do I say to her?"],
		["Kak Rizgar", "What you know. Not one word more. And not one less."],
		["Kak Rizgar", "Jasim goes home with the cars. He has asked if he may keep the blanket. I said that it belongs to the mountain, and that the mountain has plenty."]]},
	{"do": "film", "film": "june", "state": "town"},
	{"do": "talk", "who": "yusif", "at": ["tea", 1.4, 3.0], "text": "Go up the street to the tea house", "page": "declaration", "lines": [
		["Yûsif", "Here he is. He limps less than I do. I have told them all that you ran away with my cross."],
		["Hêmin", "Here. I was only lending it back to you."],
		["Yûsif", "Mamosta Ezîz has a paper. It is not a list. It is what people have told him on the road. When the wireless has finished, he reads it. He has done it every evening since Sunday."]]},
	{"do": "talk", "who": "nesrin", "at": ["tea_front", 2.6, -3.4], "text": "Your mother is standing with the others outside", "lines": [
		["Dayê Nesrîn", "The coat fits you. I do not know when that happened."],
		["Hêmin", "I am sorry about the bread."],
		["Dayê Nesrîn", "It was cold. We ate it anyway. Go to her. She will not ask you. That is why you have to go."]]},
	{"do": "talk", "who": "shirin", "at": ["tea_front", 1.6, -2.6], "text": "Speak with Şîrîn", "lines": [
		["Şîrîn", "You have his cap in your hand. You have been holding it behind your back since the corner."],
		["Hêmin", "It was dry. I have looked at every face, Şîrîn. He was not there. I do not know more than that. I went to the left of the stream, and there was only the cap."],
		["Şîrîn", "Then I also know exactly that much. Give it to me. The seam has come open."],
		{"speaker": "Şîrîn", "text": "Did he say anything?", "choices": [
			{"id": "counted", "text": "He said that he was counting to forty", "then": [["Şîrîn", "Forty. Yes. I told the mountain forty."], ["Şîrîn", "It has been sixty. He never could count."]]},
			{"id": "oven", "text": "He said that he could smell your oven", "then": [["Şîrîn", "That night? I had lit it. At two in the morning. I had nothing to bake. I only wanted it to be warm."]]}]}]},
	{"do": "use", "at": "wireless", "prompt": "Turn the wireless down", "text": "The news is over. Turn the wireless down, so that they can hear the names", "page": "tea", "lines": [
		["Mamosta Ezîz", "Be quiet, all of you. I read slowly, because the ink has run."],
		["Mamosta Ezîz", "Hesen the miller's son, seen in Diana, with a bandage. Rehman from the upper street, he is home, he is sitting there, we can all see him. Ismaîl. Ismaîl's father, please come to me afterwards."],
		["Mamosta Ezîz", "Of those who went to the left of the stream. Four were carried over the mountain to Choman. One of them has a broken leg and a fever and talks without stopping about numbers. Nobody knew his name."],
		["Şîrîn", "What numbers?"]]},
	{"do": "talk", "who": "qadir", "at": ["town_end", 0.0, 3.0], "text": "Somebody is coming up the street with a mule", "page": "clothes", "lines": [
		["Mam Qadir", "I said before the bread is cold. I did not say which bread."],
		["Mam Qadir", "This is the worst load that I have ever had. Tobacco lies still. Sugar lies still. This one tells the mule how to walk, and he counts every stone aloud."],
		["Hêmin", "Sabir."],
		["Sabir", "Is she there? Do not say anything. Tell me only what day it is. No, do not tell me. I know it. I know it exactly."]]},
	{"do": "film", "film": "home", "state": "later"},
	{"do": "talk", "who": "groom", "at": ["spring", 3.2, 1.4], "text": "Go to the spring", "lines": [
		["Sabir", "The doctor's letter has come. Jasim is home. He sleeps in a boat again. He writes that he puts the blanket under him, and that it smells of goats, and that his mother wants to know what kind of people live there."],
		["Hêmin", "What did you write?"],
		["Şîrîn", "I wrote it. I wrote: people who have too much mountain. If there is ever a road, come and take some of it with you."]]},
]


static func make() -> HistoryChapter:
	var c := HistoryChapter.new()
	c.id = "handren"
	c.number = 9
	c.title = "Mount Handren"
	c.era = "Spring and summer 1966"
	c.place = "Near Rawanduz, Kurdistan Region of Iraq"
	c.summary = "A young man goes up a mountain with two mules and a sack of flour, and stays for a battle. Below, a town waits to hear who is coming home."
	c.sources = [
		["The Peshmerga, a study of their organisation, arms and supply, with O'Ballance, McDowall and Schmidt", "kurdolojiakademi.net"],
		["An Iraqi company commander's memoir of Handren, May 1966 (in Arabic)", "algardenia.com"],
		["On the battle, from Bahaaddin Nuri's memoir (in Arabic)", "mj-iq.com"],
		["Battle of Mount Handrin, with the works it rests on", "wikipedia.org"],
		["A statement on the battle's fiftieth year, 2016 (in Kurdish)", "kurdistan24.net"],
	]
	c.verification = "Built from the sources named here, which contradict one another on days, numbers and who commanded. No historian and nobody who was there has read it yet."
	c.real_people = ["Mustafa Barzani", "Mela Mustafa", "Idris Barzani", "Kamal Naaman", "Bahaaddin Nuri", "Abd al-Rahman al-Bazzaz", "The prime minister"] as Array[String]
	c.characters = CAST
	c.hero = "hemin"
	c.army = "iraq66"
	c.states = STATES
	c.opens = "wedding"
	c.aftermath = "later"
	c.films = FILMS
	c.beats = BEATS
	c.codex = CODEX
	c.land = "res://world/history/handren_place.gd"
	return c

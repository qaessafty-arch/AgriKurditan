class_name SheikhSaidChapter
extends RefCounted
## Chapter 6 of the anthology: the uprising of 1925, lived by a village teacher
## who wants to bring his brother home and to keep three books, from a morning
## in January to a street in June, and what is left of it decades later.
## Everybody who speaks is invented, on every side. Sheikh Said is named in
## the archive's pages and is neither shown nor quoted, and both readings of
## what the uprising was stand beside each other.
##
## Places: a name is a spot of ZinarHomes, ZinarCity or ZinarWar, [name, east,
## south] is beside one, a Vector2 is a point on the land.

const CAST := {
	"selim": {"name": "Selîm", "looks": ["zaza25", "2", "young"]},
	"zerife": {"name": "Zerîfe", "looks": ["zaza25", "1", ""]},
	"hesen": {"name": "Hesen", "looks": ["rider25", "0", "adult"]},
	"bekir": {"name": "Xalo Bekir", "looks": ["zaza25", "0", "elder"]},
	"sero": {"name": "Şêro", "looks": ["zaza25", "2", "young"]},
	"nihat": {"name": "Nihat Bey", "looks": ["city25", "1", "adult"]},
	"rider": {"name": "Old rider", "looks": ["rider25", "2", "elder"]},
	"riza": {"name": "Riza", "looks": ["soldier25", "0", "young"]},
	"susan": {"name": "Şuşan", "looks": ["city25", "3", ""]},
	"clerk": {"name": "Clerk", "looks": ["officer25", "1", "adult"]},
	"girl": {"name": "Dilan", "looks": ["zaza25", "3", ""]},
}

const WINTER := {"dryness": 0.75, "dormant": 0.95, "leaves": 0.0, "snow": 0.7}
const THAW := {"dryness": 0.6, "dormant": 0.7, "leaves": 0.0, "snow": 0.22}
const MARCH := {"dryness": 0.4, "dormant": 0.4, "leaves": 0.15}
const APRIL := {"dryness": 0.08, "leaves": 0.7}
const JUNE := {"dryness": 0.45, "leaves": 1.0}
const IN_ZINAR := Rect2(170, -170, 150, 130)
const GARDENS := Rect2(-400, 74, 200, 150)

const VILLAGERS := [["zaza25", 1, ["spring", 2.0, 0.6], -90, "carry", ["spring", 12.0, 6.0]], ["zaza25", 0, ["square", 2.0, 2.4], 200], ["zaza25", 2, ["square", 3.4, 1.6], 250], ["zaza25", 3, ["oven", 0.8, -1.2], 40, "Fixing_Kneeling"], ["zaza25", 1, ["village_top", 1.0, 1.0], 180]]
const PUPILS := [["zaza25", 2, ["school", -2.6, 0.2], 180, "Sitting_Idle"], ["zaza25", 0, ["school", -1.0, 1.0], 180, "Sitting_Idle"]]
const RIDERS := [["rider25", 0, ["camp_fire", 1.6, -0.6], 280, "Sitting_Idle"], ["rider25", 2, ["camp_fire", 0.6, 1.5], 200, "Sitting_Idle"], ["rider25", 0, ["camp_far_fire", 1.4, 0.3], 270, "Sitting_Idle"], ["rider25", 2, ["camp_far_fire", -0.6, 1.5], 170, "Sitting_Idle"], ["rider25", 2, ["horses", -2.0, 1.4], 80], ["rider25", 0, ["camp_edge", -2.0, -1.0], 0]]
const HIGH_PEOPLE := [["zaza25", 1, ["high_fire", 1.5, 0.2], 270, "Fixing_Kneeling"], ["zaza25", 0, ["high_fire", 0.3, 1.5], 190, "Sitting_Idle"], ["zaza25", 3, ["high", -6.0, -3.0], 60], ["zaza25", 2, ["high_edge", 2.0, 0.0], 0]]
const TOWN := [["city25", 0, ["street", 1.6, -2.0], 200], ["city25", 0, ["market", -2.0, 1.4], 90], ["zaza25", 0, ["market", 1.6, 3.0], 250], ["city25", 3, ["street", -1.0, -12.0], 0, "carry", ["street", 1.0, 20.0]], ["city25", 2, ["tea", 0.6, 1.2], 200, "Sitting_Idle"], ["city25", 0, ["tea", -1.0, -0.6], 60, "Sitting_Idle"]]

const STATES := {
	"school": {"enter": [["school_door", 2.0, 2.0], 180], "hour": 8.3, "weather": "snow", "snow": 0.75, "season": WINTER, "bounds": IN_ZINAR, "sound": ["wind"], "hearth": ["stove", 0.0, 0.0],
		"beasts": [["dog", ["school_door", 4.0, 1.0], 220], ["hen", ["home", 2.0, 1.0], 30]],
		"people": {"sero": [["school_desk", 0.0, 0.9], 180], "bekir": [["square", -1.0, 0.0], 60], "nihat": [["school_board", 1.6, 0.4], 0]},
		"folk": PUPILS + [["zaza25", 1, ["spring", 2.0, 0.6], -90], ["zaza25", 0, ["square", 2.0, 2.4], 200]]},
	"evening": {"enter": [["medrese_gate", 0.0, 1.6], 180], "hour": 18.7, "weather": "clear", "snow": 0.75, "season": WINTER, "bounds": IN_ZINAR, "sound": ["wind"], "hearth": ["books", 2.0, 0.4],
		"people": {"bekir": [["books", 0.9, -0.2], 240, "Sitting_Idle"], "zerife": [["medrese", 1.6, 1.0], 330]},
		"folk": [["zaza25", 2, ["books", 1.9, 0.7], 250, "Sitting_Idle"]]},
	"news": {"enter": [["home", 0.6, 1.0], 0], "hour": 9.1, "weather": "cloudy", "snow": 0.3, "season": THAW, "bounds": IN_ZINAR, "sound": ["wind"], "horse": ["square", 4.6, 1.6],
		"people": {"hesen": [["square", 1.0, 1.0], 300], "zerife": [["home", -1.4, 0.4], 30], "bekir": [["square", -2.2, 2.0], 60]},
		"folk": [["zaza25", 0, ["square", 3.0, 3.4], 320], ["zaza25", 2, ["square", -0.6, 4.0], 10], ["zaza25", 1, ["spring", 2.0, 0.6], -90]]},
	"road": {"enter": [["cut", 22.0, -4.0], 270], "hour": 14.6, "weather": "cloudy", "snow": 0.2, "season": THAW, "cart": true, "bounds": Rect2(0, -130, 150, 170), "sound": ["wind"],
		"beasts": [["mule", ["cart_side", 3.0, 1.0], 250, true]],
		"people": {"nihat": [["cart", -0.4, 0.8], 90], "sero": [["cut_wall_east", 1.0, 1.4], 250]}},
	"camp": {"enter": [["garden_way", -6.0, 4.0], 270], "hour": 18.1, "weather": "clear", "season": MARCH, "camp": true, "shut": true, "bounds": GARDENS, "sound": ["wind", "stream"], "fires": ["camp_fire", "camp_far_fire"],
		"beasts": [["mule", ["horses", 0.6, 3.0], 100, true], ["mule", ["horses", 3.0, 5.0], 70, true]], "horse": ["horses", 3.0, 0.0],
		"people": {"hesen": [["camp_fire", -1.5, 0.1], 90, "Sitting_Idle"], "rider": [["camp_edge", 0.0, 0.0], 0]},
		"folk": RIDERS},
	"night": {"enter": [["wall_0", 2.0, 2.4], 180], "hour": 0.6, "weather": "clear", "season": MARCH, "guns": true, "shut": true, "army": true, "bounds": GARDENS, "sound": ["wind"], "hero": ["rider25", "2", "young"],
		"people": {"rider": [["wall_0", -2.0, 0.6], 180, "Fixing_Kneeling"], "hesen": [["ditch", 2.4, 1.6], 180, "Sitting_Idle"]},
		"folk": [["rider25", 0, ["wall_0", 4.4, 0.6], 180, "Fixing_Kneeling"], ["rider25", 0, ["wall_0", 7.0, 1.0], 180, "Fixing_Kneeling"]]},
	"dawn": {"enter": [["garden_way", 2.0, 1.0], 180], "hour": 6.1, "weather": "cloudy", "season": MARCH, "guns": true, "shut": true, "army": true, "bounds": Rect2(-400, 74, 260, 260), "sound": ["wind", "stream"], "hero": ["rider25", "2", "young"],
		"people": {"rider": [["garden_way", -2.0, -2.0], 190], "hesen": [["bridge_near", -3.0, -2.0], 120, "Sitting_Idle"]},
		"folk": [["rider25", 0, ["bridge_near", 1.4, -3.0], 0, "carry", ["bridge_near", 0.6, 3.0]], ["rider25", 2, ["bridge_near", -2.0, -4.0], 40, "Fixing_Kneeling"]]},
	"april": {"enter": [["home", 1.0, 1.4], 0], "hour": 9.4, "weather": "clear", "season": APRIL, "army": true, "air": 14.0, "bounds": Rect2(150, -260, 180, 220), "sound": ["birds", "wind"],
		"beasts": [["hen", ["home", 2.0, 1.0], 30], ["mule", ["stable", 1.0, 1.6], 200, true]],
		"people": {"zerife": [["home", -1.4, 0.4], 30], "hesen": [["home", 2.6, 0.5], 330, "Sitting_Idle"], "bekir": [["medrese_gate", 1.0, 0.6], 150]},
		"folk": [["zaza25", 1, ["village_top", 1.0, 1.0], 180, "carry", ["village_top", -6.0, -12.0]], ["zaza25", 0, ["gap_behind", 2.0, -2.0], 180, "carry", ["gap_behind", 6.0, -14.0]], ["zaza25", 2, ["square", 3.4, 1.6], 250]]},
	"high": {"enter": [["high", 2.0, 2.0], 180], "hour": 19.6, "weather": "clear", "snow": 0.85, "season": {"dryness": 0.5, "leaves": 0.0, "dormant": 0.8, "snow": 0.85}, "high": true, "burnt": true, "bounds": Rect2(170, -476, 110, 90), "sound": ["wind"], "fires": ["high_fire"],
		"people": {"zerife": [["high_fire", -1.5, 0.2], 90, "Fixing_Kneeling"], "hesen": [["high", -5.0, -1.6], 60, "Sitting_Idle"], "bekir": [["high_edge", -1.0, 0.4], 0]},
		"folk": HIGH_PEOPLE},
	"burnt": {"enter": [["gap", -2.0, 10.0], 0], "hour": 3.1, "weather": "clear", "season": APRIL, "burnt": true, "army": true, "bounds": Rect2(160, -220, 160, 170), "sound": ["wind"], "fires": [["square", 2.0, 2.0], ["school_ruin", 4.0, 2.0]],
		"people": {"riza": [["niche_ruin", 3.2, 3.0], 220]}},
	"city": {"enter": [["south_in", 0.0, -2.0], 180], "hour": 10.2, "weather": "clear", "season": JUNE, "market": true, "bounds": Rect2(-352, -40, 70, 106), "sound": ["wind"],
		"beasts": [["dog", ["tea", 2.0, 3.0], 200], ["hen", ["court", 3.0, 4.0], 30], ["hen", ["court", 1.0, 5.4], 200]],
		"people": {"susan": [["open_room", 0.0, 0.0], 0], "nihat": [["tea", 1.4, -1.6], 300, "Sitting_Idle"]},
		"folk": TOWN + [["soldier25", 0, ["south_in", 2.6, 0.6], 200], ["soldier25", 3, ["street", -3.4, 0.0], 90]]},
	"carts": {"enter": [["north_in", 0.0, 6.0], 180], "hour": 6.2, "weather": "clear", "season": JUNE, "market": true, "bounds": Rect2(-372, -160, 84, 104), "sound": ["birds", "wind"],
		"things": [["cart", ["north_out", -7.0, -2.0], 80, 1.0], ["cart", ["north_out", 4.6, -5.0], 100, 1.0], ["cart", ["north_out", 11.0, -3.0], 85, 1.0], ["bundle", ["north_out", -4.6, 1.0], 10, 1.0], ["bundle", ["north_out", 2.4, -2.2], 60, 1.0], ["quilts", ["north_out", 7.6, -1.4], 20, 1.0]],
		"beasts": [["mule", ["north_out", -10.4, -2.6], 260, true], ["mule", ["north_out", 1.6, -5.6], 280, true]],
		"people": {"zerife": [["north_out", 2.2, -3.6], 200], "hesen": [["north_out", 3.8, -3.0], 230, "Sitting_Idle"], "clerk": [["north_out", -2.0, 3.0], 20], "nihat": [["north_in", 2.2, 2.0], 330], "bekir": [["north_out", -5.4, 0.4], 130]},
		"folk": [["soldier25", 0, ["north_out", -4.0, 4.0], 0], ["soldier25", 3, ["north_out", 9.0, 2.0], 330], ["soldier25", 0, ["north_out", 14.0, -6.0], 300], ["zaza25", 1, ["north_out", -8.0, 1.0], 120], ["zaza25", 0, ["north_out", 6.4, -2.0], 220, "Sitting_Idle"], ["zaza25", 3, ["north_out", 9.4, -5.6], 200]]},
	"home": {"enter": [["village_low", 4.0, 6.0], 180], "hour": 17.2, "weather": "clear", "season": {"dryness": 0.3, "leaves": 1.0}, "burnt": true, "bounds": IN_ZINAR, "sound": ["birds"], "hero": ["city25", "2", "elder"],
		"beasts": [["hen", ["square", 3.0, 1.0], 30], ["dog", ["school_ruin", 4.0, 2.0], 220]],
		"people": {"girl": [["school_ruin", 0.6, 0.4], 200]},
		"folk": [["zaza25", 1, ["spring", 2.0, 0.6], -90], ["zaza25", 0, ["square", 2.0, 2.4], 200]]},
	"later": {"enter": [["school_ruin", 0.0, 3.0], 180], "hour": 18.0, "weather": "clear", "season": JUNE, "bounds": Rect2(-460, -470, 820, 760), "sound": ["birds", "stream"], "burnt": true, "market": true, "high": true,
		"people": {"girl": [["school_ruin", 0.6, 0.4], 200]},
		"folk": VILLAGERS + TOWN},
}

const FILMS := {
	"opening": [
		{"card": "The Sheikh Said Uprising", "over": "January 1925, in the hills north of Diyarbekir", "say": "", "time": 4.5},
		{"from": Vector3(300, 128, -30), "to": Vector3(296, 122, -38), "look": Vector3(250, 94, -112), "fov": 50.0, "time": 7.0, "say": "Zinar has thirteen houses, one spring, and since the autumn a school. The school has one room, one stove, and a teacher who was born across the lane from it."},
		{"from": Vector3(292, 94, -66), "to": Vector3(288, 92, -69), "look": Vector3(276, 88, -84), "fov": 46.0, "time": 5.5, "say": "In this weather the small ones stay at home. Only those come who are tall enough for the snow."},
	],
	"evening": [
		{"card": "", "over": "The same day, after dark", "say": "Since last spring there are no religious schools any more. The government has closed them, all of them, in one day, with one law. His father's had six pupils and a leaking roof.", "time": 7.5},
		{"from": Vector3(228, 108, -112), "to": Vector3(225, 105, -115), "look": Vector3(214, 96, -136), "fov": 48.0, "time": 5.5, "say": "There is still a light in it on some evenings. Nobody in Zinar has seen it."},
	],
	"news": [
		{"card": "", "over": "The middle of February", "say": "A day's ride away, in Piran, gendarmes wanted to arrest some men, and shots were fired. By the time the news is in Zinar, it has ten villages behind it.", "time": 7.0},
	],
	"road": [
		{"card": "", "over": "Ten days later", "say": "Hesen has gone. The towns to the north have changed hands, one after another. Zerîfe has packed bread for two, and has said only: bring him.", "time": 6.5},
		{"from": Vector3(118, 104, 24), "to": Vector3(112, 99, 18), "look": Vector3(74, 76, -14), "fov": 48.0, "time": 5.5, "say": "There is a cart lying in the cutting."},
	],
	"camp": [
		{"card": "", "over": "The sixth of March, toward evening", "say": "It took him nine days to find one man among thousands.", "time": 4.5},
		{"from": Vector3(-240, 74, 214), "to": Vector3(-250, 71, 206), "look": Vector3(-330, 84, 80), "fov": 54.0, "time": 7.0, "say": "Diyarbekir. The walls are older than any of those who want to get in, and older than all those who want to keep them out. They have seen this before. They have not been asked this time either."},
	],
	"night": [
		{"card": "", "over": "After midnight", "say": "They went at all four gates at once. Most had a rifle. Some had their grandfather's sword. On the wall there were machine guns.", "time": 6.0},
		{"from": Vector3(-352, 64, 196), "to": Vector3(-348, 62, 190), "look": Vector3(-330, 80, 84), "fov": 50.0, "time": 5.0, "say": "Hesen was among the first. He had promised Zerîfe that he would be at the back."},
	],
	"dawn": [{"card": "", "over": "First light", "say": "Some had got in by the Mardin gate, and had been driven out again, street by street. The gate is shut. It is not going to open.", "time": 6.0}],
	"april": [
		{"card": "", "over": "April", "say": "By the end of March it was over, everybody said. Then the army came into the hills to make sure. In Hani, in Piran, in Lice, the villages were burning.", "time": 7.0},
		{"from": Vector3(312, 122, -44), "to": Vector3(306, 118, -50), "look": Vector3(248, 92, -112), "fov": 50.0, "time": 5.5, "say": "Zinar had sent two dozen men, and nine had come back. Now it was spring, and somebody had begun to plough."},
	],
	"high": [
		{"card": "", "over": "That night, where the snow still lies", "say": "From up here one could see the whole valley. Nobody looked.", "time": 5.0},
	],
	"burnt": [
		{"card": "", "over": "Three nights later", "say": "He did not tell her. He left his bread beside her, so that she would know that he meant to come back for it.", "time": 5.5},
		{"from": Vector3(246, 138, -186), "to": Vector3(243, 134, -182), "look": Vector3(238, 92, -120), "fov": 50.0, "time": 5.5, "say": "Zinar. One can find one's way in it with closed eyes. That was easier than with open ones."},
	],
	"city": [
		{"card": "", "over": "The fifteenth of April", "say": "At a bridge near Varto the leaders were taken. Someone of their own had sent word.", "time": 5.5},
		{"card": "", "over": "June", "say": "There is a court in Diyarbekir now that sits every day, and it is quick. Selîm has come into the city by the Mardin gate, in the morning, with the vegetables.", "time": 6.5},
		{"from": Vector3(-318, 96, 74), "to": Vector3(-322, 92, 66), "look": Vector3(-330, 80, 20), "fov": 54.0, "time": 5.5, "say": ""},
	],
	"june": [
		{"card": "", "over": "The twenty ninth of June", "say": "Before it was light, forty seven people were hanged in front of the Mountain gate. Sheikh Said was one of them. This chapter does not show it.", "time": 7.5},
		{"card": "", "over": "Some weeks after", "say": "Then came the lists. They were lists of families.", "time": 4.5},
	],
	"years": [
		{"card": "", "over": "", "say": "They were put down at a railway, and then in a town on another sea, where nobody could say their names. There was one letter. It was in Turkish, in the hand of a stranger, and said that they were well.", "time": 8.5},
		{"card": "", "over": "More than thirty years later", "say": "Selîm taught in four towns. He taught in the language that was allowed. He was a good teacher, people say. At night he sometimes read to himself, and moved only his lips.", "time": 8.0},
		{"from": Vector3(298, 118, -36), "to": Vector3(293, 113, -42), "look": Vector3(252, 92, -108), "fov": 50.0, "time": 6.0, "say": ""},
	],
	"end": [{"card": "", "over": "", "say": "The third book has not been found. In one family they say that it was the most beautiful of them. In another they say that it was the other two.", "time": 8.0}],
}

const CODEX := {
	"zinar": {"title": "Zinar and its people", "kind": "invented", "text": "Zinar is made up, and so is everybody who speaks in this chapter. It stands for the villages round Piran, which is called Dicle today. In truth the city is a long day's walk away. Here it is brought within sight, and its plan is drawn in to one street."},
	"law": {"title": "One language for the school", "kind": "documented", "text": "In March 1924 all schools came under one ministry, and teaching was in Turkish. Officials who travelled the region in these years complained that the pupils did not understand their teachers. How strictly it was carried out differed from place to place."},
	"medrese": {"title": "The closed schools", "kind": "documented", "text": "The medreses, the religious schools, were closed in the spring of 1924. In the Kurdish villages they had also been the place where one learnt to read and write Kurdish. A few went on in secret, for decades."},
	"language": {"title": "Zaza and Kurmanji", "kind": "documented", "text": "Round Piran people speak Zazaki, further south Kurmanji. Many speak both. Whether Zazaki is a language of its own is judged differently by linguists and by those who speak it. Most of those who rose in 1925 spoke it."},
	"piran": {"title": "Piran", "kind": "documented", "text": "On 13 February 1925 gendarmes tried to arrest some men who were staying in Piran together with Sheikh Said, and shots were fired. An uprising that had been planned for later began there, before it was ready."},
	"said": {"title": "Sheikh Said", "kind": "documented", "text": "Sheikh Said was a sheikh of the Naqshbandi order and about sixty years old. He led the uprising that bears his name. He is not shown here and no words are given to him. What he said before the court is known from the record that the court itself made."},
	"readings": {"title": "What was it about", "kind": "disputed", "text": "Some historians see above all a religious uprising, against the end of the caliphate and the closing of the schools. Others see a Kurdish national one, prepared by a society of officers named Azadî, that used the sheikhs to reach the villages. Many say that one cannot take the two apart. People at the fires had reasons of their own."},
	"looting": {"title": "Those who came to take", "kind": "documented", "text": "Towns that had opened their gates to the uprising were plundered in some places, and its own side wrote about it with shame. That turned part of the townspeople against it. The robbers in the cutting are made up."},
	"siege": {"title": "The night before the walls", "kind": "documented", "text": "In the night from the sixth to the seventh of March 1925 thousands attacked all four gates of Diyarbekir at once. The garrison had machine guns and mortars. The attack was beaten off, and some days later the siege was given up."},
	"gate": {"title": "Those who got in", "kind": "disputed", "text": "Two later accounts tell that about a hundred and fifty men came in by the Mardin gate and were driven out again in the street. They give different nights. Who showed them the way is told in several versions."},
	"walls": {"title": "The walls and the gardens", "kind": "documented", "text": "The walls of Diyarbekir are of black basalt, more than five kilometres long, with over eighty towers. The gardens between them and the Tigris have fed the city for thousands of years. Both are world heritage since 2015. The bridge of ten arches is from the eleventh century."},
	"planes": {"title": "The army comes", "kind": "documented", "text": "From the end of March the army went on the attack with tens of thousands of men, brought up by rail through Syria with the leave of France. It also had aeroplanes."},
	"villages": {"title": "Burnt villages", "kind": "documented", "text": "Units of the army burnt villages round Hani, Piran, Lice and Palu, also where nobody had taken part. Officers and officials wrote about it themselves. That Zinar is one of them is made up."},
	"numbers": {"title": "How many died", "kind": "disputed", "text": "Counts run from about five thousand dead to more than fifteen thousand, with over two hundred villages and eight thousand houses destroyed. The higher figures come from Kurdish authors and are not exact. No number is given in play."},
	"court": {"title": "The court", "kind": "documented", "text": "An Independence Tribunal sat in Diyarbekir. Sheikh Said and forty six others were hanged on 29 June 1925 before the Mountain gate. Their families have never been told where the graves are. Over the next two years the courts tried more than five thousand people and sentenced several hundred to death."},
	"armenians": {"title": "Who was missing in the city", "kind": "documented", "text": "Ten years before, in 1915, most of the Armenians and Syriac Christians of Diyarbekir had been deported and killed. Kurds had taken part in it too. Those who were left lived quietly. Şuşan is made up. A reader from that community has not seen this chapter yet."},
	"lists": {"title": "The lists", "kind": "documented", "text": "After the uprising families were sent to the west of the country, and a plan of September 1925 was to settle others in the east. Many were allowed home some years later, and many were sent away again in the 1930s."},
	"books": {"title": "Books", "kind": "documented", "text": "Possessing books in Kurdish could be dangerous for decades. People have told of books in walls, under floors and in graves. The three of this chapter are made up. One of them is a poem that every pupil of these schools knew by heart."},
	"clothes": {"title": "The clothes", "kind": "invented", "text": "Felt caps, wool jackets and the soft caps of the army follow photographs of these years. Teachers and officials wore a cap of lambskin or a fez. The law that ordered hats came in November 1925. Uniforms carry no badge. A historian of dress has not looked at them yet."},
}

const BEATS := [
	{"do": "film", "film": "opening", "state": "school"},
	{"do": "fetch", "load": "firewood", "at": ["school_wood", 0.0, 0.0], "to": ["stove", -0.4, 0.1], "prompt": "Take the wood", "prompt_to": "Put it in the stove", "text": "Every morning begins with wood", "text_to": "Carry it in to the stove", "page": "zinar", "lines": [
		["Şêro", "Good morning, teacher. I have brought a log. It is from your own pile, but I have carried it."],
		["Selîm", "Then it counts as half. Sit down, before the bench freezes."]]},
	{"do": "gather", "text": "Begin the lesson (%d of %d)", "marks": [
		{"id": "board", "at": ["school_board", 0.0, 0.6], "prompt": "Write the date on the board", "lines": [["Selîm", "January. Who can read that? No, Şêro, do not look at the calendar, look at the board."], ["Şêro", "I am looking at the stove, teacher. I can read that one."]]},
		{"id": "slate", "at": ["school_desk", 0.0, 0.0], "prompt": "Look at Şêro's slate", "lines": [["Selîm", "What does it say?"], ["Şêro", "Horse."], ["Selîm", "It says house."], ["Şêro", "There is a horse in it. That is why I made the mistake."]]},
		{"id": "door", "at": ["school", 0.0, 1.4], "prompt": "Listen at the door", "lines": [["Selîm", "A mule with a bell, in this snow. Nobody in Zinar has a bell. Sit up straight, all of you. It is somebody with a stamp."]]}]},
	{"do": "talk", "who": "nihat", "at": ["school_board", 1.6, 0.4], "text": "The inspector from the city has come", "page": "law", "lines": [
		["Nihat Bey", "Please, do not get up. I have been sitting on a mule for two days, I am glad of everybody who sits better. Nihat. From the ministry."],
		["Nihat Bey", "You have eleven pupils on your list and two on your benches."],
		["Selîm", "The snow is as high as the other nine."],
		["Nihat Bey", "I have to read you this. It is not long. In this room one language is spoken, and it is that of the state. Not before the lesson, and not in the break either. What did you say to that boy just now?"],
		{"speaker": "Nihat Bey", "text": "When I came in. What was it?", "choices": [
			{"id": "truth", "text": "I told him in our language what a house is", "then": [["Nihat Bey", "I see. I shall write: the teacher explains thoroughly. Do not make me write it twice."]]},
			{"id": "stove", "text": "I told him to close the stove", "then": [["Nihat Bey", "In this cold? You are a bad liar. That speaks for you, as a teacher."]]}]},
		["Nihat Bey", "I had a teacher who beat us when we made mistakes. I have sworn to myself that there would be schools in which nobody is beaten. And now I ride about and forbid people to speak. One does not get to choose the whole paper, you know. Only whether one signs it."]]},
	{"do": "film", "film": "evening", "state": "evening"},
	{"do": "talk", "who": "zerife", "at": ["medrese", 1.6, 1.0], "text": "Zerîfe keeps watch in the court", "page": "medrese", "lines": [
		["Zerîfe", "He is inside already. He has wiped his feet three times. I think he is afraid of the alphabet."],
		["Selîm", "And if somebody comes?"],
		["Zerîfe", "Then I shall sing. You know how I sing. Everybody will come out at once."]]},
	{"do": "talk", "who": "bekir", "at": ["books", 0.9, -0.2], "text": "Xalo Bekir wants to learn to write", "page": "language", "lines": [
		["Xalo Bekir", "How many letters are there? Thirty? I have had more sheep than that, and I knew every one of them."],
		["Selîm", "What do you want to write, uncle?"],
		["Xalo Bekir", "To my Riza. They have made a soldier of him, in the west. Somebody there reads his letters to him, and somebody here writes mine. So two strangers write to each other, and each of them says that he is well."],
		["Selîm", "Then we begin with his name."],
		["Xalo Bekir", "R. That is a man who carries something on his back. Good. That is him."]]},
	{"do": "gather", "text": "Take the three books from the shelf (%d of %d)", "things": "open_book", "marks": [
		{"id": "poem", "at": ["books", -1.6, -1.0], "prompt": "Take the first book", "lines": [["Selîm", "The poem. Father could say it from the first line to the last. When he forgot a line, he said that it was the book that was wrong."]]},
		{"id": "words", "at": ["books", 2.4, -1.2], "prompt": "Take the second book", "lines": [["Selîm", "Words in two languages, for children, in verses. On every page somebody has drawn a beard on the letters. I think that was Hesen."]]},
		{"id": "names", "at": ["books", -2.6, 0.6], "prompt": "Take the third book", "lines": [["Selîm", "And this one has only names in it. Everybody who has ever learnt here, since my great grandfather. The last one is mine."]]}]},
	{"do": "use", "at": ["niche", 0.0, 0.2], "prompt": "Wall them in", "text": "Put them into the niche, and close it", "page": "books", "lines": [
		["Xalo Bekir", "You are walling in books. I have walled in cheese. It was better afterwards."],
		["Selîm", "Only until somebody has calmed down."],
		["Xalo Bekir", "Somebody. Yes. I have been waiting for that one all my life."]]},
	{"do": "film", "film": "news", "state": "news"},
	{"do": "talk", "who": "hesen", "at": ["square", 1.0, 1.0], "text": "Hesen has saddled the horse", "page": "piran", "lines": [
		["Hesen", "They are saying it in every village. It has begun. I am riding."],
		["Selîm", "What has begun?"],
		["Hesen", "You are the teacher. You tell me what it is called. I know only that they have shut Father's door, and that it was the last thing he looked at."],
		["Selîm", "You have a sister. You have a field. Stay until it is ploughed."],
		["Hesen", "Take a stick. If you beat me, I stay. I have never lost to anybody who owns a pen."]]},
	{"do": "fight", "at": ["square", 1.4, 3.4], "near": 7.0, "spar": true, "with": "stick", "text": "Cross sticks with Hesen, so that he stays", "fell": "Hesen pulls you out of the snow. He is laughing. Again", "hides": ["hesen"], "waves": [[["partner", ["square", 2.0, 6.0], "", ["rider25", "0", "adult"]]]], "lines": [
		["Hesen", "Well. So it was not only the pen."],
		["Selîm", "You have given your word."],
		["Hesen", "I have. And I shall be ashamed of it for a long time. Give me your hand, little one. You hit like Father."]]},
	{"do": "talk", "who": "zerife", "at": ["home", -1.4, 0.4], "text": "Go in to Zerîfe", "lines": [
		["Zerîfe", "He let you win."],
		["Selîm", "No."],
		["Zerîfe", "Selîm. He holds the stick in the other hand when he means it. He will be gone by the morning."]]},
	{"do": "film", "film": "road", "state": "road"},
	{"do": "talk", "who": "nihat", "at": ["cart", -0.4, 0.8], "text": "Somebody is standing by the cart", "page": "looting", "lines": [
		["Nihat Bey", "Ah. The teacher who explains thoroughly. I am on my way back to the city. The cart was on its way to the ditch."],
		["Selîm", "Where is your driver?"],
		["Nihat Bey", "He has gone for help, very fast, and he has taken the mule's bread with him. There are men up in the gully. They have been looking at my boxes for an hour. They contain reading books."],
		["Selîm", "They do not know that."],
		["Nihat Bey", "I have called it up to them. They took it for a trick. Here, this was under the seat. I have never fired one. I should be much obliged if it stayed like that."],
		["Şêro", "I have my grandfather's, teacher. I told you that it was good that I came after you."],
		["Selîm", "You told me that you were going back."],
		["Şêro", "I did go back. And then I went forward again."]]},
	{"do": "fight", "at": ["cut_wall", 0.0, 0.8], "near": 8.0, "deep": 50.0, "with": "bolt", "rounds": 60, "text": "Keep the robbers from the cart (%d of %d)", "fell": "Nihat Bey is holding a handkerchief to your head, and apologises. They are still up there",
		"dress": "zaza25", "keep": {"at": "cart", "near": 7.0, "time": 24.0, "warn": "They are at the cart", "gone": "They have the mule, and they are kicking open the boxes. Drive them off"},
		"friends": [["sero", ["cut_wall_east", 0.0, 0.6]]], "between": 3.0, "within": 48.0, "tips": ["Stay behind the stones, and come up only to fire", "They are coming down both sides of the gully", "The one who shouts is the one who knows how to shoot"], "waves": [
		[["raider", Vector2(74, -82)], ["raider", Vector2(94, -78)]],
		[["raider", Vector2(106, -64), "take"], ["raider", Vector2(84, -86)], ["raider", Vector2(62, -80)]],
		[["corporal", Vector2(86, -84), "take", ["rider25", "2", "bearded"]], ["raider", Vector2(108, -60)], ["raider", Vector2(70, -88)]]], "lines": [
		["Nihat Bey", "They have gone. One of them has taken a reading book with him after all."],
		["Selîm", "Perhaps he will get to the second page."],
		["Nihat Bey", "I shall have to write a report. About an attack by rebels. You were not in it, for your own good. And you will not like what is in it."]]},
	{"do": "gather", "text": "Put the cart back on the road (%d of %d)", "marks": [
		{"id": "wheel", "at": ["cart_side", 0.6, 0.6], "prompt": "Put the wheel on", "lines": [["Nihat Bey", "I can tell you the capital of every country in the world. That goes on the axle, does it not?"]]},
		{"id": "box", "at": ["cart", -0.4, 1.6], "prompt": "Load the box", "lines": [["Selîm", "My language, your language. On this picture there is a cow."], ["Nihat Bey", "In both of them, yes. I had noticed."]]}]},
	{"do": "talk", "who": "nihat", "at": ["cart", -0.4, 0.8], "text": "Say goodbye to the inspector", "lines": [
		["Nihat Bey", "I owe you something, and I do not like to owe. If you ever need a paper with a stamp on it, ask for me in the city. One paper. I cannot do two."],
		["Şêro", "I can drive a mule. If the gentleman does not mind that I talk to it. It does not understand anything else."],
		["Nihat Bey", "In this case, I have heard nothing."],
		["Selîm", "I am looking for my brother."],
		["Nihat Bey", "Then you will find him where everybody is going. I shall be behind the wall, and he before it. Try to be neither."]]},
	{"do": "film", "film": "camp", "state": "camp"},
	{"do": "gather", "text": "Ask at the fires for Hesen (%d of %d)", "page": "readings", "marks": [
		{"id": "faith", "at": ["camp_fire", 1.0, 1.8], "prompt": "Ask the first fire", "lines": [["Rider", "From Zinar? The one with the loud voice? Further up. Sit down. You are here for the faith, like us?"], ["Rider", "They have sent away the caliph and locked the schools. If one lets that pass, what does one say on the last day? That one had sheep to look after?"]]},
		{"id": "nation", "at": ["camp_far_fire", 0.4, 1.9], "prompt": "Ask the second fire", "lines": [["Rider with a map", "Faith is good, it gets people out of bed. I was an officer in the last war. I have bled for four languages, and none of them was mine. I am here so that there is a country on this map that we can read."], ["Another rider", "He always says that. He has to hold the map up to the fire, or else one cannot see it."]]},
		{"id": "field", "at": ["horses", -1.6, 2.6], "prompt": "Ask the man with the horses", "lines": [["Man with the horses", "Me? My landlord rode off, and said, come along. So I came along. When he rides home, I shall ride home. Ask me about horses."]]}]},
	{"do": "talk", "who": "hesen", "at": ["camp_fire", -1.5, 0.1], "text": "Hesen is sitting at the first fire after all", "page": "said", "lines": [
		["Hesen", "I heard you. I hoped that you would give up at the second fire."],
		["Selîm", "Zerîfe says that you are to come home."],
		["Hesen", "Tell her that I am at the back. Tonight everybody goes at the walls, on all four sides. By the morning it is over, and then we ride home together, and I shall plough until you are sorry for the field."],
		{"speaker": "Hesen", "text": "Go back to the bridge, Selîm. Please.", "choices": [
			{"id": "stay", "text": "I go where you go", "then": [["Hesen", "Then at least stand behind somebody wide."]]},
			{"id": "angry", "text": "You gave me your word", "then": [["Hesen", "I did. I have only one, and I had already given it to somebody else. That was before yours. I ought to have told you."]]}]}]},
	{"do": "talk", "who": "rider", "at": ["camp_edge", 0.0, 0.0], "text": "An old rider is looking up at the walls", "page": "walls", "lines": [
		["Old rider", "Four hundred years ago my people held this wall against others. Now I stand in front of it with onions in my bag, and look for the door."],
		["Selîm", "Can one get in there?"],
		["Old rider", "One can get in everywhere. It is the other thing that is difficult. Stay near me. I have been in four wars, and I have always been the slowest."]]},
	{"do": "film", "film": "night", "state": "night"},
	{"do": "fight", "at": ["wall_0", 0.0, 1.0], "near": 9.0, "deep": 120.0, "with": "bolt", "rounds": 110, "text": "From wall to wall, up to the ditch. Hesen is lying there", "fell": "The old rider has you by the collar, behind a mulberry tree. He says that this was the fifth war. Up",
		"dress": "soldier25", "friends": [["rider", Vector2(-314, 187.5)], [["rider25", "0", ""], Vector2(-327, 188)]], "hides": ["hesen"], "between": 3.0, "within": 40.0,
		"ground": [["wall_0", 90.0], ["wall_1", 14.0], ["wall_2", 14.0], ["wall_3", 14.0], ["ditch", 12.0]],
		"tips": ["The garden walls are your stairs. Run while the others fire", "They have people in front of the gate, behind the next wall. Go round the end of it", "Machine gun, behind the sacks. When it is quiet, it is being loaded", "The last of them, in front of the gate. Do not stand in the middle of the path"], "waves": [
		[["askar", Vector2(-334, 138)], ["askar", Vector2(-314, 136)], ["askar", Vector2(-352, 140)]],
		[["askar", Vector2(-330, 117)], ["askar", Vector2(-308, 116)], ["askar", Vector2(-350, 118)], ["askar", Vector2(-322, 112)]],
		[["drum", Vector2(-337, 86)], ["askar", Vector2(-316, 99)], ["askar", Vector2(-346, 99)], ["askar", Vector2(-328, 98)]],
		[["corporal", Vector2(-322, 86), "", ["soldier25", "2", "bearded"]], ["askar", Vector2(-344, 86)], ["askar", Vector2(-315, 86)], ["askar", Vector2(-334, 84)]]], "lines": [
		["Selîm", "Hesen. Hesen, say something."],
		["Hesen", "We were inside. There is a street behind the gate, with a tea house. I was in the tea house, Selîm. Then they came from both sides."],
		["Selîm", "Can you walk?"],
		["Hesen", "No. But I can complain while you carry me."]]},
	{"do": "lead", "who": ["hesen"], "to": ["garden_way", 0.0, 0.0], "near": 8.0, "text": "Bring Hesen down through the gardens", "page": "gate", "lines": [
		["Hesen", "They have shut the gate again. Did you hear? There were still people of ours inside."],
		["Selîm", "Do not talk."],
		["Hesen", "You always say that. You have become a teacher so that you can always say that."]]},
	{"do": "film", "film": "dawn", "state": "dawn"},
	{"do": "talk", "who": "rider", "at": ["garden_way", -2.0, -2.0], "text": "The old rider has stayed behind", "page": "siege", "lines": [
		["Old rider", "They are coming out of the gate after us. The wounded are going over the bridge, two at a time. It is a long bridge."],
		["Selîm", "How long do they need?"],
		["Old rider", "As long as we have cartridges. Lie down there, schoolmaster. Count for me. I can only count up to my sons."]]},
	{"do": "fight", "at": ["garden_way", -2.0, -4.0], "near": 9.0, "deep": 60.0, "with": "bolt", "rounds": 90, "text": "Hold the garden wall until the wounded are over the bridge (%d of %d)", "fell": "Water in your face. Somebody has poured his whole bottle over you. They are still on the bridge",
		"dress": "soldier25", "keep": {"at": ["bridge_near", 0.0, -2.0], "near": 11.0, "time": 22.0, "warn": "They are on the way to the bridge", "gone": "They are at the bridge, among the wounded. Back, all of you"},
		"friends": [["rider", Vector2(-281, 186)], [["rider25", "0", ""], Vector2(-250, 186)]], "between": 4.0, "within": 52.0,
		"tips": ["They come down from wall to wall, as you went up", "Some are going along the water, toward the bridge", "They have brought the gun down. Keep low, and move when it stops", "Once more. The last of the wounded are in the middle of the bridge"], "waves": [
		[["askar", Vector2(-290, 138)], ["askar", Vector2(-268, 134)], ["askar", Vector2(-310, 140)]],
		[["askar", Vector2(-240, 136), "take"], ["askar", Vector2(-280, 130)], ["askar", Vector2(-320, 150)], ["askar", Vector2(-262, 128)], ["askar", Vector2(-300, 134)]],
		[["drum", Vector2(-276, 139)], ["askar", Vector2(-236, 140), "take"], ["askar", Vector2(-300, 136)], ["askar", Vector2(-256, 132)], ["askar", Vector2(-318, 146)]],
		[["corporal", Vector2(-262, 136), "take", ["soldier25", "2", "bearded"]], ["askar", Vector2(-232, 144), "take"], ["askar", Vector2(-296, 138)], ["askar", Vector2(-318, 152), "take"]]], "lines": [
		["Old rider", "They are turning back. They have had no breakfast either."],
		["Selîm", "We can go. Come. Uncle, come, they are all over."],
		["Old rider", "I am comfortable here. Leave me the onions. Go, go. I told you that I was always the slowest."]]},
	{"do": "reach", "at": "bridge_far", "near": 6.0, "text": "Go over the bridge", "lines": [
		["Hesen", "Where is the old man?"],
		["Selîm", "He is coming after us."],
		["Hesen", "You are a bad liar, little one. Everybody tells you that."]]},
	{"do": "film", "film": "april", "state": "april"},
	{"do": "talk", "who": "bekir", "at": ["medrese_gate", 1.0, 0.6], "text": "Xalo Bekir is calling from the upper houses", "page": "planes", "lines": [
		["Xalo Bekir", "Smoke, behind the ridge. That is Herîdan. And there, that is the mill. They go along the valley like somebody who turns pages."],
		["Selîm", "Nobody here has a rifle any more. We have handed them in."],
		["Xalo Bekir", "Herîdan had handed them in too. I can see from here how much it has helped."]]},
	{"do": "gather", "text": "Get the people out of their houses (%d of %d)", "air": {"every": 17.0, "first": 12.0}, "marks": [
		{"id": "low", "at": ["village_low", 0.0, 0.0], "prompt": "Knock at the lower houses", "lines": [["Selîm", "Out, and up to the gap. Only what you can carry. No, not the door. Leave the door."]]},
		{"id": "stable", "at": ["stable", -1.0, 1.2], "prompt": "Untie the animals", "lines": [["Selîm", "Go on. You know the way to the summer pasture better than we do."]]},
		{"id": "spring", "at": ["spring", 0.4, 0.6], "prompt": "Fill the skins", "lines": [["Woman at the spring", "My bread is in the oven. Do you understand? It is in the oven now."]]}]},
	{"do": "lead", "who": ["zerife", "hesen"], "to": ["gap_behind", 0.0, 0.0], "near": 8.0, "air": {"every": 16.0, "first": 10.0}, "text": "Bring Zerîfe and Hesen up through the gap. When the aeroplane comes, get behind something", "lines": [
		["Zerîfe", "I have the flour, the blanket, and Father's spectacles. I do not know why the spectacles."],
		["Hesen", "Give me the rifle, and go up with her."],
		["Selîm", "You cannot even kneel."],
		["Hesen", "Then sit me down. Behind a stone, one only needs one leg."]]},
	{"do": "fight", "at": ["gap_wall", 0.0, -1.2], "near": 9.0, "deep": 60.0, "with": "bolt", "rounds": 110, "air": {"every": 30.0, "first": 40.0}, "text": "Hold the gap until the last are in the snow (%d of %d)", "fell": "Hesen has crawled over to you, with his leg. Get up, he says, or else I shall have crawled for nothing",
		"dress": "soldier25", "keep": {"at": ["gap_behind", 0.0, -2.0], "near": 9.0, "time": 24.0, "warn": "They are in the gap", "gone": "They are through the gap, on the path behind the children. Turn them back"},
		"friends": [["hesen", ["gap_left", 0.0, 0.0]], [["zaza25", "0", ""], ["gap_right", 0.0, 0.0]]], "hides": ["zerife"], "between": 5.0, "within": 50.0,
		"tips": ["They have to come up the slope. Up here every stone is yours", "Some are going round by the gully, on the left", "Gun, between the upper houses. And listen for the aeroplane", "They do not want to go home without having been up here. The last time"], "waves": [
		[["askar", Vector2(226, -148)], ["askar", Vector2(244, -150)], ["askar", Vector2(210, -152)]],
		[["askar", Vector2(200, -152), "take"], ["askar", Vector2(238, -142)], ["askar", Vector2(222, -140)]],
		[["drum", Vector2(236, -140)], ["askar", Vector2(204, -148)], ["askar", Vector2(264, -154), "take"]],
		[["corporal", Vector2(228, -142), "take", ["soldier25", "2", "bearded"]], ["askar", Vector2(198, -154), "take"], ["askar", Vector2(250, -144)], ["askar", Vector2(266, -158)]]], "lines": [
		["Hesen", "They are going down again. Why are they going down?"],
		["Selîm", "They do not need us any more. Look."],
		["Hesen", "That is the school. That is your school, Selîm, they have lit their own school."]]},
	{"do": "film", "film": "high", "state": "high"},
	{"do": "talk", "who": "bekir", "at": ["high_edge", -1.0, 0.4], "text": "Xalo Bekir is sitting at the edge with a pencil", "page": "villages", "lines": [
		["Xalo Bekir", "I have got as far as: dear Riza, we are well. I can write that much now. It is the first time that it is I who lie to him."],
		["Selîm", "Where is he now?"],
		["Xalo Bekir", "Where the state puts him. They send them where nobody knows them. But what if somebody did not look at the list properly? I look at each of them, Selîm. Down there. Each of them walks like him."]]},
	{"do": "fetch", "load": "firewood", "at": ["high", -4.4, 2.2], "to": ["high_fire", 0.9, 1.0], "prompt": "Take the branches", "prompt_to": "Put them on the fire", "text": "The fire is going out", "text_to": "Carry them to the fire", "lines": [
		["Zerîfe", "Burning wood, good. That has become rare, that one burns something oneself."]]},
	{"do": "talk", "who": "zerife", "at": ["high_fire", -1.5, 0.2], "text": "Sit down by Zerîfe", "lines": [
		["Zerîfe", "You are thinking of the niche."],
		["Selîm", "No."],
		["Zerîfe", "The bad liar. Stone does not burn. I have been thinking of it all day too. Of three books. There are people here without shoes, and I am thinking of paper."],
		["Selîm", "All their names are in it."],
		["Zerîfe", "I know. That is why. Do not go."]]},
	{"do": "film", "film": "burnt", "state": "burnt"},
	{"do": "fight", "at": Vector2(227, -151.4), "near": 11.0, "deep": 70.0, "with": "bolt", "rounds": 70, "text": "Get past the sentries to the niche (%d of %d)", "fell": "You wake behind the wall of your father's court. It is still dark. They are looking for you in the wrong house",
		"dress": "soldier25", "hides": ["riza"], "between": 3.0, "within": 38.0,
		"tips": ["They are standing by the fire, and the fire blinds them. Use the walls that are left", "They have heard it in the school. Change your place before you fire again", "One of them has a lamp, and gives orders. He knows what he is doing"], "waves": [
		[["askar", Vector2(252, -100)], ["askar", Vector2(260, -96)], ["askar", Vector2(244, -94)]],
		[["askar", Vector2(272, -92)], ["askar", Vector2(238, -90)], ["askar", Vector2(282, -84)]],
		[["corporal", Vector2(262, -92), "", ["soldier25", "2", "bearded"]], ["askar", Vector2(236, -92)], ["askar", Vector2(270, -86)], ["askar", Vector2(250, -88)]]], "lines": [
		["Selîm", "Quiet. Now the niche. The third stone from the corner, and behind it a hollow sound."]]},
	{"do": "use", "at": ["niche_ruin", 0.0, 0.2], "prompt": "Take out the stones", "text": "Open the niche", "lines": [
		["Selîm", "Dry. They are dry. They smell of smoke, as if they had been there."],
		["", "Behind you somebody pulls back the bolt of a rifle."]]},
	{"do": "talk", "who": "riza", "at": ["niche_ruin", 3.2, 3.0], "text": "Turn round slowly", "lines": [
		["Riza", "Do not move. What is that? Is that money?"],
		["Selîm", "Books."],
		["Riza", "Nobody comes back for books."],
		["Selîm", "You have just said that in our language."],
		["Riza", "..."],
		["Selîm", "Riza? Son of Bekir? He can write your name. An R is a man who carries something on his back. He sits up there and looks at every soldier, whether it is you."],
		["Riza", "I did not know where they were taking us. They said, a village. When I saw the spring, I knew it. I have carried straw, Selîm. I have carried the straw."],
		{"speaker": "Riza", "text": "Will you tell him?", "choices": [
			{"id": "tell", "text": "I shall tell him that I have seen you", "then": [["Riza", "Say that I am well. Say that I am in the west, and that the food is good."]]},
			{"id": "come", "text": "Come with me", "then": [["Riza", "They count us in the morning. If one is missing, they shoot the one next to him. He is from Trabzon. He is called Temel, and he cannot sleep."]]}]},
		["Riza", "Go by the gully. I shall fire into the air, and far to the right. I have always been a bad shot, everybody knows that."]]},
	{"do": "reach", "at": ["gap", 0.0, 2.0], "near": 7.0, "text": "Back up through the gap", "page": "numbers", "lines": [
		["", "A shot, and a second one. Far to the right."],
		["Selîm", "Two in my coat, one in my hand. I have them. I have them all."]]},
	{"do": "film", "film": "city", "state": "city"},
	{"do": "talk", "who": "nihat", "at": ["tea", 1.4, -1.6], "text": "Nihat Bey is sitting in front of the tea house", "page": "court", "lines": [
		["Nihat Bey", "Do not sit down at my table. Sit down at the one next to it, and look at the street."],
		["Selîm", "You said, one paper."],
		["Nihat Bey", "I did. They are writing lists. Everybody from Zinar who has a brother with a limp is on them. You are paid by the ministry, so you are on mine. I can strike out one name, and I have already done it. It was yours."],
		["Selîm", "I did not ask you for that."],
		["Nihat Bey", "No. That is why I did not ask you either. Your Şêro sweeps the school in the next street. He can write house now. He says that there is a horse in it."],
		["Nihat Bey", "Is there anything in your coat that I ought not to see? Then go to the lane on the right, to the seamstress. She has experience with things that are not there."]]},
	{"do": "talk", "who": "susan", "at": ["open_room", 0.0, 0.0], "text": "Ask for the seamstress in the lane", "page": "armenians", "lines": [
		["Şuşan", "Close the door. Who sends you?"],
		["Selîm", "Somebody who did not want to be named."],
		["Şuşan", "Everybody who comes to me was sent by him. Show me. Ah. In this house there were books too. Two walls full. In 1915 it took them one afternoon."],
		["Selîm", "Who?"],
		["Şuşan", "Soldiers. And neighbours. Some of them wore caps like yours. I am telling you that so that you know who is sewing for you."],
		["Selîm", "I do not know what one says to that."],
		["Şuşan", "That is the first sensible answer in ten years. Take off the coat. Sit down. Hold the lamp."]]},
	{"do": "gather", "text": "Help her (%d of %d)", "marks": [
		{"id": "lamp", "at": ["open_room", -0.8, -1.0], "prompt": "Hold the lamp", "lines": [["Şuşan", "One does not sew in a book. One sews in pages, flat, like wool, each in its place. If somebody knocks on your back, it must not sound like a library."]]},
		{"id": "water", "at": ["court", 4.6, 2.6], "prompt": "Fetch water from the basin", "lines": [["Selîm", "It is quiet in your court."], ["Şuşan", "We were fourteen in it. One gets used to everything but the echo."]]},
		{"id": "third", "at": ["open_room", 1.4, 0.4], "prompt": "Give her the last book", "lines": [["Şuşan", "This one is too thick. And there is nothing in it but names."], ["Selîm", "That is the most important one."], ["Şuşan", "I know. I have one like it. I have it here, look, I do not need to open it. Leave it with me. If one of us two is searched, then at least it is not both of them."]]}]},
	{"do": "talk", "who": "susan", "at": ["open_room", 0.0, 0.0], "text": "The coat is ready", "lines": [
		["Şuşan", "Put it on. Walk. Like a man who is cold. In June that will be noticed. Walk like a man who is poor."],
		["Selîm", "What do I owe you?"],
		["Şuşan", "When somebody asks who has sewn that, say my name. Say it properly. Şuşan. It means lily. Everybody here says Susan."]]},
	{"do": "film", "film": "june", "state": "carts"},
	{"do": "talk", "who": "clerk", "at": ["north_out", -2.0, 3.0], "text": "A clerk is reading out names before the gate", "page": "lists", "lines": [
		["Clerk", "Zinar. Three families. Two carts, one blanket each. Who are you? You are not on here."],
		["Selîm", "Write me in."],
		["Clerk", "I have been asked for many things this morning. That was not among them. I have a list, and it is full. Two minutes, and then they go."]]},
	{"do": "talk", "who": "bekir", "at": ["north_out", -5.4, 0.4], "text": "Xalo Bekir is holding on to the cart", "lines": [
		["Xalo Bekir", "They say, to the west. That is where my Riza is. So I am going to where he is. That is good, is it not?"],
		["Selîm", "I have seen him, uncle. He is well. He said that you should not worry, and that the food is good."],
		["Xalo Bekir", "You have become better at it. I nearly believed you."],
		["Xalo Bekir", "Here. I have finished it. It is one page, and I have written all of it myself. Keep it with the others. So that there is one more in it."]]},
	{"do": "talk", "who": "hesen", "at": ["north_out", 3.8, -3.0], "text": "Hesen is sitting on the second cart", "lines": [
		["Hesen", "Plough the field."],
		["Selîm", "Yes."],
		["Hesen", "You are holding the plough too high. You have always held it too high. One has to lean on it. Lean on it, Selîm."]]},
	{"do": "talk", "who": "zerife", "at": ["north_out", 2.2, -3.6], "text": "Zerîfe has got down again", "lines": [
		["Zerîfe", "Do not say anything. We have half a minute, and you need that long to clear your throat."],
		["Zerîfe", "I shall forget how our house smelt. I know that already. You have to write it down, do you hear? All of it. The spring, and who lived where. And how badly I sang."],
		{"speaker": "Zerîfe", "text": "In which language will you write it?", "choices": [
			{"id": "ours", "text": "In yours", "then": [["Zerîfe", "Then I shall be able to read it. Good. Now I can get up there."]]},
			{"id": "dont_know", "text": "I have never written anything in it", "then": [["Zerîfe", "Then it is time. Begin with the easy things. Begin with the wood."]]}]}]},
	{"do": "reach", "at": ["north_out", 0.0, 8.0], "near": 4.0, "text": "Stay behind", "lines": [
		["Nihat Bey", "I could only do one. I had told you that."],
		["Selîm", "Yes."],
		["Nihat Bey", "You will get a school in the plain. In September. I shall not come to inspect it."]]},
	{"do": "film", "film": "years", "state": "home"},
	{"do": "gather", "text": "Walk through Zinar (%d of %d)", "marks": [
		{"id": "house", "at": ["home_ruin", 0.0, 1.0], "prompt": "Stop before the house", "lines": [["Selîm", "Here one always hit one's head. Now there is no lintel any more, and I have ducked."]]},
		{"id": "water", "at": ["spring", 0.4, 0.6], "prompt": "Drink", "lines": [["Woman at the spring", "Are you looking for somebody? You drink like somebody from here. With the left hand."]]},
		{"id": "niche", "at": ["niche_ruin", 0.0, 0.2], "prompt": "Put your hand into the niche", "lines": [["Selîm", "A bird has built in it. That is right. One does not let something like that stand empty."]]}]},
	{"do": "talk", "who": "girl", "at": ["school_ruin", 0.6, 0.4], "text": "A young woman is sitting on the wall of the school", "lines": [
		["Dilan", "My grandmother says that somebody would come who has a coat on in summer."],
		["Selîm", "Who is your grandmother?"],
		["Dilan", "She is called Zerîfe. She is not here. She is in Izmir, and she cannot walk so far any more. She has told me where the school was, and the spring, and who lived where. I have come to look whether it is true."],
		["Selîm", "And? Is it true?"],
		["Dilan", "She said that there was a man who would know."]]},
	{"do": "use", "at": ["school_ruin", -1.0, 0.8], "prompt": "Cut open the lining", "text": "Sit down beside her, and open the coat", "page": "clothes", "lines": [
		["Dilan", "What is that? That is not one book. Those are all different hands."],
		["Selîm", "This page is from a poem. That one is an old man who wrote to his son. And this here is from me. I have added a little every year."],
		["Dilan", "Dear Riza, we are well. And underneath, there is a name. It is all crooked. Be... Bekir."],
		["Selîm", "He was sixty when he learnt it. He was very proud of the R."],
		["Dilan", "I can read it. I did not know that one could read it. In which language is it?"],
		["Selîm", "In yours."]]},
	{"do": "film", "film": "end", "state": "later"},
]


static func make() -> HistoryChapter:
	var c := HistoryChapter.new()
	c.id = "sheikh_said"
	c.number = 6
	c.title = "The Sheikh Said Uprising"
	c.era = "January to July 1925"
	c.place = "Piran and Diyarbekir, Turkey today"
	c.summary = "A village teacher hides three books, and goes to bring his brother home from an uprising. He fights before the walls of Diyarbekir, in a gap above his village and in its ruins, and is left behind with what others have written."
	c.sources = [
		["Uğur Ümit Üngör: Young Turk social engineering, mass violence and the nation state in eastern Turkey, chapters 4 and 6", "pure.uva.nl"],
		["Sheikh Said rebellion, with the works of Olson, van Bruinessen and Özoğlu that it rests on", "wikipedia.org"],
		["The Sheikh Said uprising, a chronology (in Turkish)", "bianet.org"],
		["The Mardin gate, as told ninety five years later (in Turkish)", "rudaw.net"],
		["Cihat Kar on Piran and the capture at the bridge near Varto (in Turkish)", "zazaki.de"],
		["Diyarbakır fortress and Hevsel gardens, evaluation for the world heritage list", "whc.unesco.org"],
	]
	c.verification = "Built from the sources named here. The Cambridge history that your list names could not be read in full. No historian, nobody from Dicle or Diyarbakır, no speaker of Zazaki and no Armenian reader has seen it yet."
	c.real_people = ["Sheikh Said", "Sheikh Said of Piran", "The sheikh", "Mustafa Kemal", "Halid of Cibran", "Yusuf Ziya"] as Array[String]
	c.characters = CAST
	c.hero = "selim"
	c.army = "soldier25"
	c.states = STATES
	c.opens = "school"
	c.aftermath = "later"
	c.films = FILMS
	c.beats = BEATS
	c.codex = CODEX
	c.land = "res://world/history/zinar_place.gd"
	return c

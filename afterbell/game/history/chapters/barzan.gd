class_name BarzanChapter
extends RefCounted
## Chapter 5 of the anthology: the first Barzan revolt, 1931 and 1932, lived by
## a raftsman's son on the Great Zab, from a morning on the river to a border
## in June, and what he finds when he comes back. Everybody who speaks is
## invented, on every side. Sheikh Ahmed Barzani and his brothers are named in
## the archive's pages and are neither shown nor quoted.
##
## Places: a name is a spot of BarzanHomes or BarzanWar, [name, east, south]
## is beside one, a Vector2 is a point on the land.

const CAST := {
	"tahir": {"name": "Tahir", "looks": ["barzan32", "2", "young"]},
	"teha": {"name": "Mam Teha", "looks": ["barzan32", "0", "elder"]},
	"xezal": {"name": "Xezal", "looks": ["barzan32", "3", ""]},
	"dapir": {"name": "Dapîr Gulê", "looks": ["barzan32", "1", ""]},
	"derwes": {"name": "Derwêş", "looks": ["barzan32", "2", "bearded"]},
	"reso": {"name": "Reşo", "looks": ["barzani32", "1", "adult"]},
	"fuad": {"name": "Fuad Efendi", "looks": ["town32", "0", "adult"]},
	"trader": {"name": "Walnut trader", "looks": ["town32", "1", "elder"]},
	"harding": {"name": "Harding", "looks": ["airman32", "0", "adult"]},
	"pike": {"name": "Pike", "looks": ["airman32", "1", "young"]},
	"sergeant": {"name": "Border sergeant", "looks": ["turk32", "0", "bearded"]},
}

const AUTUMN := {"dryness": 0.45, "leaves": 1.0}
const LATE := {"dryness": 0.6, "leaves": 0.5}
const WINTER := {"dryness": 0.75, "dormant": 0.9, "leaves": 0.0, "snow": 0.22}
const SPRING := {"dryness": 0.04, "leaves": 1.0}
const JUNE := {"dryness": 0.22, "leaves": 1.0}
const BY_THE_RIVER := Rect2(-290, 20, 340, 270)
const BROOK := Rect2(-96, -6, 192, 142)
const TO_THE_CAVE := Rect2(-300, -236, 400, 350)

const VILLAGERS := [["barzan32", 1, ["spring", 2.0, 0.6], -90, "carry", ["spring", 12.0, 8.0]], ["barzan32", 0, ["square", 2.0, 2.4], 200], ["barzan32", 2, ["square", 3.4, 1.6], 250], ["barzan32", 3, ["oven", 0.8, -1.2], 40, "Fixing_Kneeling"], ["barzan32", 2, ["mule_yard", -2.4, 1.4], 90], ["barzan32", 1, ["village_top", 1.0, 1.0], 180], ["barzan32", 0, ["rice", 6.0, 2.0], 30, "Fixing_Kneeling"], ["barzan32", 2, ["rice", -9.0, 6.0], 80]]
const GUESTS := [["barzan32", 0, ["guests", -1.8, -1.4], 0, "Sitting_Idle"], ["barzan32", 2, ["guests", 0.4, -1.5], 0, "Sitting_Idle"], ["barzan32", 0, ["guests", 2.6, -1.3], 0, "Sitting_Idle"], ["barzan32", 2, ["court", 3.0, -1.0], 250], ["barzan32", 2, ["gate", 1.2, 1.4], 200]]
const RIFLES := [["barzani32", 0, ["wall_high", -0.6, 1.0], 90, "Fixing_Kneeling"], ["barzani32", 2, ["wall_mill", -0.8, 0.0], 90, "Fixing_Kneeling"], ["barzani32", 3, ["wall_back", -3.0, 1.0], 80], ["barzani32", 0, ["wall_back", -2.0, -3.0], 110, "carry", ["wall_back", -14.0, -9.0]]]
const IN_THE_CAVE := [["barzan32", 1, ["cave_in", -1.9, 0.6], 60, "Fixing_Kneeling"], ["barzan32", 0, ["cave", 3.0, 1.4], 200], ["barzani32", 2, ["cave_side", 1.0, 1.0], 150]]

const STATES := {
	"river": {"enter": [["ferry", 4.0, -7.0], 0], "hour": 6.5, "weather": "clear", "season": AUTUMN, "bounds": BY_THE_RIVER, "sound": ["birds", "stream"], "ripe": true,
		"beasts": [["dog", ["ferry", 6.0, -4.0], 200], ["mule", ["far_side", 4.0, 3.0], 200, true]],
		"people": {"teha": [["ferry", -1.4, 0.2], 330], "fuad": [["ferry", 4.6, -3.6], 220], "reso": [["far_side", -1.0, 4.4], 10]},
		"folk": [["barzan32", 0, ["rice", 6.0, 2.0], 30, "Fixing_Kneeling"], ["barzan32", 2, ["rice", -9.0, 6.0], 80], ["barzan32", 1, ["rice", 12.0, 8.0], 300, "Fixing_Kneeling"]]},
	"pasture": {"enter": [["pasture", -3.0, 3.0], 20], "hour": 20.4, "weather": "clear", "season": AUTUMN, "bounds": Rect2(-120, -200, 210, 170), "sound": ["insects", "wind"], "huts": true, "fires": ["pasture_fire"], "flock": ["fold", 0.0, 0.0],
		"beasts": [["dog", ["fold", 6.0, -9.6], 30]],
		"people": {"xezal": [["pasture_fire", -1.5, 0.2], 90], "dapir": [["pasture_fire", 0.8, -1.5], 0, "Sitting_Idle"], "reso": [["fold", 3.0, -10.4], 180]},
		"folk": [["barzan32", 1, ["pasture", -9.0, -1.0], 90, "Fixing_Kneeling"], ["barzan32", 0, ["pasture", 9.4, -0.6], 240]]},
	"guests": {"enter": [["gate", 0.0, 2.4], 180], "hour": 16.9, "weather": "cloudy", "season": LATE, "bounds": Rect2(-110, -10, 160, 130), "sound": ["wind"], "hearth": ["guests", 1.0, 0.0],
		"beasts": [["mule", ["court", 5.0, 3.6], 120, true], ["hen", ["court", -5.0, 2.0], 30], ["hen", ["court", -6.0, 0.6], 200], ["dog", ["gate", -3.0, 1.6], 190]],
		"people": {"derwes": [["porch", -1.0, 0.2], 0], "trader": [["guests", 3.4, 0.2], 270, "Sitting_Idle"], "teha": [["wall_mid", -1.4, 0.8], 90], "reso": [["wall_low", -1.2, -1.0], 90, "Fixing_Kneeling"]},
		"folk": GUESTS},
	"winter": {"enter": [["wall_back", -2.0, 0.0], 90], "hour": 7.4, "weather": "cloudy", "snow": 0.22, "season": WINTER, "army": true, "bounds": BROOK, "sound": ["wind"], "hero": ["barzani32", "1", "young"],
		"people": {"derwes": [["wall_back", -1.2, 1.8], 90], "reso": [["wall_low", -1.2, -1.0], 90, "Fixing_Kneeling"], "teha": [["wall_mid", -1.4, 0.8], 90]},
		"folk": RIFLES},
	"after": {"enter": [["wall_mid", -2.0, 2.0], 90], "hour": 15.2, "weather": "snow", "snow": 0.35, "season": WINTER, "bounds": Rect2(-100, -6, 260, 142), "sound": ["wind"], "hero": ["barzani32", "1", "young"], "hearth": ["guests", 1.0, 0.0],
		"people": {"derwes": [["porch", 1.0, 0.2], 0], "reso": [["guests", -1.0, 0.4], 90], "teha": [["guests", 0.8, 0.0], 270, "Sitting_Idle"], "dapir": [["guests", 1.6, -0.9], 300, "Fixing_Kneeling"], "xezal": [["home", 0.6, 0.4], 180]},
		"folk": [["barzan32", 0, ["guests", -3.4, -1.4], 0, "Sitting_Idle"], ["barzani32", 2, ["gate", 1.2, 1.4], 200], ["barzani32", 0, ["wall_mid", -0.6, 0.6], 90]]},
	"spring": {"enter": [["over_road", -6.0, -3.0], 20], "hour": 5.6, "weather": "clear", "season": SPRING, "army": true, "column": true, "bounds": Rect2(236, 64, 160, 116), "sound": ["birds", "stream"], "hero": ["barzani32", "1", "young"],
		"beasts": [["mule", ["road", -16.0, 1.4], 80, true], ["mule", ["road", 20.0, -1.0], 100, true], ["mule", ["road", 27.0, 1.2], 95, true]],
		"people": {"derwes": [["over_road", -3.4, -1.4], 20], "reso": [["over_road", 1.6, -1.0], 350]},
		"folk": [["barzani32", 2, Vector2(279, 97), 0, "Fixing_Kneeling"], ["barzani32", 0, Vector2(330, 97.6), 0, "Fixing_Kneeling"]]},
	"air": {"enter": [["square", -3.0, -2.0], 0], "hour": 9.6, "weather": "clear", "season": SPRING, "army": true, "air": 13.0, "bounds": TO_THE_CAVE, "sound": ["wind"], "fires": [["square", 7.0, -11.0], ["village_top", -9.0, 2.0]], "hero": ["barzani32", "1", "young"],
		"people": {"dapir": [["home", -1.2, 0.3], 180], "xezal": [["home", 2.0, 0.2], 200], "reso": [Vector2(-198, -96), 180, "Fixing_Kneeling"], "derwes": [["cave", 1.6, 0.6], 180]},
		"folk": [["barzan32", 1, ["cave_in", -1.9, 0.6], 60, "Fixing_Kneeling"], ["barzan32", 0, ["cave", 3.0, 1.4], 200]]},
	"airmen": {"enter": [["meadow", 6.0, 4.0], 270], "hour": 17.8, "weather": "clear", "season": SPRING, "army": true, "plane": true, "burnt": true, "bounds": Rect2(-430, -236, 340, 420), "sound": ["birds", "wind"], "hero": ["barzani32", "1", "young"],
		"people": {"derwes": [["meadow", 1.0, 1.0], 270], "harding": [["plane", 1.0, 1.6], 100], "pike": [["plane", -0.2, 2.8], 90, "Sitting_Idle"], "reso": [["meadow", -3.0, -1.6], 270], "dapir": [["cave_fire", -1.5, 0.2], 90, "Sitting_Idle"], "xezal": [["cave", -1.6, 0.4], 180]},
		"folk": [["barzani32", 0, ["plane", 4.0, 5.0], 260], ["barzani32", 2, ["plane", 5.4, -1.0], 250], ["barzan32", 0, ["cave", 3.0, 1.4], 200]]},
	"cave": {"enter": [["cave", -1.0, 2.0], 180], "hour": 22.2, "weather": "clear", "season": SPRING, "burnt": true, "plane": true, "bounds": Rect2(-300, -230, 110, 90), "sound": ["insects"], "fires": ["cave_fire"], "hero": ["barzani32", "1", "young"],
		"people": {"harding": [["cave_in", 1.9, 0.4], 270, "Sitting_Idle"], "pike": [["cave_in", 1.5, -0.9], 300, "Sitting_Idle"], "dapir": [["cave_fire", -1.5, 0.2], 90, "Sitting_Idle"], "xezal": [["cave", -1.6, 0.4], 180], "reso": [["cave_side", -1.0, -1.6], 150], "derwes": [["cave", 1.4, 1.0], 200]},
		"folk": IN_THE_CAVE},
	"handover": {"enter": [["ferry", 3.0, -7.0], 0], "hour": 8.0, "weather": "clear", "season": SPRING, "burnt": true, "bounds": BY_THE_RIVER, "sound": ["birds", "stream"], "hero": ["barzani32", "1", "young"],
		"people": {"teha": [["ferry", -1.6, 0.2], 330], "harding": [["ferry", 1.8, -2.6], 10], "pike": [["ferry", 3.2, -3.0], 350], "derwes": [["ferry", -3.6, -3.4], 20], "fuad": [["far_side", 0.6, 4.6], 0]},
		"folk": [["iraq32", 0, ["far_side", 4.0, 7.4], 350], ["iraq32", 2, ["far_side", -3.0, 7.8], 10], ["iraq32_officer", 1, ["far_side", 2.4, 6.8], 0], ["barzani32", 0, ["ferry", 6.6, -6.0], 10]]},
	"leaving": {"enter": [["home_ruin", 2.0, 4.0], 200], "hour": 18.9, "weather": "clear", "season": JUNE, "burnt": true, "bounds": Rect2(-290, 0, 420, 230), "sound": ["insects", "stream"], "hero": ["barzani32", "1", "young"],
		"beasts": [["mule", ["square", 4.0, 1.0], 200, true], ["dog", ["home_ruin", -3.0, 2.0], 160]],
		"people": {"xezal": [["home_ruin", 1.4, 0.6], 200], "dapir": [["square", 1.0, 0.6], 190, "Sitting_Idle"], "teha": [["ferry", -1.4, 0.2], 10], "derwes": [["court", 0.6, 1.0], 200]},
		"folk": [["barzan32", 1, ["square", 6.0, 3.0], 220], ["barzan32", 0, ["spring", 2.0, 0.6], 240], ["barzan32", 3, ["village_top", 1.0, 1.0], 0, "carry", ["village_top", 1.0, -9.0]]]},
	"pass": {"enter": [["pass", 0.0, 3.4], 0], "hour": 3.9, "weather": "clear", "snow": 0.2, "season": {"dryness": 0.5, "leaves": 1.0, "snow": 0.2}, "army": true, "burnt": true, "bounds": Rect2(-90, -500, 220, 214), "sound": ["wind"], "hero": ["barzani32", "1", "young"],
		"people": {"derwes": [["pass_wall", -1.0, -2.4], 10], "reso": [["pass_right", 0.6, -1.0], 0, "Fixing_Kneeling"], "xezal": [["pass", -4.0, -5.0], 20], "dapir": [["pass", -5.2, -4.4], 30, "Sitting_Idle"]},
		"folk": [["barzani32", 0, ["pass_left", -0.6, -0.8], 0, "Fixing_Kneeling"], ["barzani32", 2, Vector2(-9, -397.6), 0, "Fixing_Kneeling"], ["barzan32", 1, ["pass", 3.0, -9.0], 180, "carry", ["pass", -4.0, -40.0]], ["barzan32", 2, ["pass", 1.0, -14.0], 180, "carry", ["pass", -8.0, -44.0]]]},
	"border": {"enter": [["border", -4.0, 16.0], 180], "hour": 6.6, "weather": "clear", "season": {"dryness": 0.3, "leaves": 1.0}, "border": true, "burnt": true, "bounds": Rect2(-80, -500, 170, 112), "sound": ["birds", "wind"], "hero": ["barzani32", "1", "young"], "fires": [["border", -7.0, 1.0]],
		"people": {"sergeant": [["border", 0.6, -2.0], 0], "derwes": [["pile", 1.8, 0.8], 250], "reso": [["pile", 2.6, 2.2], 260], "xezal": [["border", -4.6, 5.0], 150], "dapir": [["border", -5.8, 4.4], 120, "Sitting_Idle"]},
		"folk": [["turk32", 2, ["border", -2.4, -4.6], 10], ["turk32", 3, ["border", 6.0, -3.4], 340], ["turk32", 1, ["border", 9.4, -5.4], 320], ["barzan32", 1, ["border", -8.0, 6.0], 160], ["barzan32", 0, ["border", -3.0, 8.0], 180], ["barzan32", 2, ["border", 1.0, 9.0], 190]]},
	"home": {"enter": [Vector2(-24, 80), 270], "hour": 10.4, "weather": "clear", "season": SPRING, "burnt": true, "bounds": Rect2(-290, 0, 420, 290), "sound": ["birds", "stream"],
		"beasts": [["mule", ["square", 4.0, 1.0], 200, true]],
		"people": {"xezal": [["home_ruin", 2.0, 1.4], 200], "dapir": [["home_ruin", -0.6, 2.4], 180], "reso": [["spring", 1.6, 0.8], 250]},
		"folk": [["barzan32", 0, ["square", 2.0, 2.4], 200], ["barzan32", 3, ["spring", 3.0, 1.0], 260], ["barzan32", 2, ["rice", 6.0, 2.0], 30, "Fixing_Kneeling"]]},
	"later": {"enter": [["ferry", 4.0, -7.0], 0], "hour": 17.6, "weather": "clear", "season": JUNE, "bounds": Rect2(-440, -490, 870, 770), "sound": ["birds", "stream"], "burnt": true, "gone": true, "huts": true, "flock": ["fold", 0.0, 0.0],
		"beasts": [["dog", ["ferry", 6.0, -4.0], 200], ["mule", ["square", 4.0, 1.0], 200, true]],
		"people": {"xezal": [["home_ruin", 2.0, 1.4], 200], "dapir": [["home_ruin", -0.6, 2.4], 180]},
		"folk": VILLAGERS},
}

const FILMS := {
	"opening": [
		{"card": "The Barzan Revolt", "over": "September 1931, on the Great Zab", "say": "", "time": 4.5},
		{"from": Vector3(-262, 96, 120), "to": Vector3(-240, 88, 140), "look": Vector3(-140, 52, 222), "fov": 48.0, "time": 7.0, "say": "The river comes out of Turkey and goes down to Mosul. It does not ask anybody for a paper."},
		{"from": Vector3(-10, 104, 128), "to": Vector3(-22, 101, 124), "look": Vector3(-58, 80, 62), "fov": 50.0, "time": 6.0, "say": "Barzan is the village above it. There has been a raftsman at this landing for as long as there have been two banks."},
	],
	"night": [
		{"card": "", "over": "The same night, on the high pasture", "say": "In September the flocks are still up. Somebody has to sleep beside them, and somebody has to stay awake.", "time": 5.5},
		{"from": Vector3(38, 168, -66), "to": Vector3(32, 164, -72), "look": Vector3(-16, 142, -108), "fov": 46.0, "time": 5.5, "say": ""},
	],
	"guests": [
		{"card": "", "over": "November", "say": "In the villages round about they say: if you have a quarrel, go to Barzan. If you are hungry, go to Barzan too, they will settle that first.", "time": 6.0},
		{"from": Vector3(34, 104, 76), "to": Vector3(29, 101, 72), "look": Vector3(4, 84, 38), "fov": 48.0, "time": 6.0, "say": "In the lodge lives the sheikh, whom people come to see from far off. This is not his story. It is about those who carried the wood."},
	],
	"winter": [
		{"card": "", "over": "A morning in December", "say": "They came along the river road in the dark, about a battalion, with police in front who knew the houses.", "time": 5.5},
		{"from": Vector3(20, 108, 66), "to": Vector3(24, 105, 66), "look": Vector3(112, 76, 68), "fov": 50.0, "time": 5.5, "say": "Between them and the village there is a brook that a child can jump over."},
	],
	"after": [{"card": "", "over": "The afternoon", "say": "It has begun to snow, as if somebody wanted to put a cloth over it.", "time": 4.5}],
	"spring": [
		{"card": "", "over": "April 1932", "say": "In March they came again, with more men, with guns on mules, and with aeroplanes that belonged to the British. This time they stayed.", "time": 6.5},
		{"from": Vector3(262, 112, 86), "to": Vector3(270, 108, 90), "look": Vector3(326, 52, 148), "fov": 48.0, "time": 6.0, "say": "An army eats every day. All that it eats comes along one road, and in one place the road is as wide as one mule."},
	],
	"air": [
		{"card": "", "over": "Three days later", "say": "They cannot be stopped with a brook. They come from where there has never been a road.", "time": 5.0},
		{"from": Vector3(-20, 118, 118), "to": Vector3(-26, 115, 114), "look": Vector3(-62, 82, 62), "fov": 52.0, "time": 5.0, "say": "Yesterday papers fell from the sky, to say that bombs would follow. Most people here cannot read. They stood in the square and looked at the pretty papers."},
	],
	"down": [
		{"card": "", "over": "Toward evening", "say": "One of them comes down in the long meadow. Those on the slope say that it was a rifle. The two men who sat in it say that it was the engine.", "time": 6.0},
		{"from": Vector3(-318, 84, 134), "to": Vector3(-324, 81, 128), "look": Vector3(-360, 71, 106), "fov": 46.0, "time": 5.5, "say": ""},
	],
	"cave": [{"card": "", "over": "The third night", "say": "Eleven people, a goat, and two Englishmen. There is room in the cave for six.", "time": 4.5}],
	"handover": [
		{"card": "", "over": "May", "say": "For some days nobody fires. Letters go over the river and come back. Somebody swears on something, and somebody else believes it.", "time": 6.0},
		{"from": Vector3(-196, 74, 168), "to": Vector3(-188, 71, 174), "look": Vector3(-132, 52, 224), "fov": 46.0, "time": 5.5, "say": ""},
	],
	"leaving": [
		{"card": "", "over": "June", "say": "The letters have stopped. So has the quiet. There is no bread left above the villages, and there are no villages left below.", "time": 6.0},
		{"from": Vector3(-20, 108, 112), "to": Vector3(-28, 104, 108), "look": Vector3(-62, 80, 60), "fov": 50.0, "time": 5.5, "say": "It has been said in the lodge, quietly: whoever wants to go over the border goes tonight."},
	],
	"pass": [
		{"card": "", "over": "Two nights later, under the last ridge", "say": "", "time": 3.5},
		{"from": Vector3(52, 366, -420), "to": Vector3(46, 361, -414), "look": Vector3(16, 340, -396), "fov": 50.0, "time": 6.0, "say": "A hundred steps behind the cairn another country begins. The stones on the other side look the same."},
	],
	"border": [{"card": "", "over": "Sunrise", "say": "Nobody fires any more. It is so quiet that one can hear the children eat.", "time": 4.5}],
	"years": [
		{"card": "", "over": "1932, 1933", "say": "They were put into houses in a town with straight streets, far from any mountain. Xezal learned to say good morning in Turkish. Dapîr Gulê did not. She said that it was not her morning.", "time": 8.0},
		{"card": "", "over": "May 1933", "say": "Then there was a paper with a stamp, and with the paper they were allowed to go home.", "time": 5.0},
		{"from": Vector3(-8, 96, 112), "to": Vector3(-14, 94, 106), "look": Vector3(-56, 80, 66), "fov": 52.0, "time": 6.0, "say": ""},
	],
	"end": [{"card": "", "over": "", "say": "That autumn they were told to leave again, and were taken to Mosul, and later farther. Most of them would see the river again. It took years. The river did not ask them for a paper.", "time": 9.0}],
}

const CODEX := {
	"village": {"title": "The village and its people", "kind": "invented", "text": "Everybody who speaks in this chapter is made up. Barzan is real and lies on the left bank of the Great Zab. How the houses, the mill and the lodge stood in 1931 is made up too: no plan of the village of that time was found. Distances are shortened, the border is days away in truth."},
	"raft": {"title": "The raft", "kind": "documented", "text": "A British military report describes the rafts of this river: about ten blown up sheepskins under a frame of poles and reeds, one paddle, room for two people and the loads of some mules. The animals swam behind."},
	"papers": {"title": "A new state", "kind": "documented", "text": "Iraq was a British mandate and became a member of the League of Nations in October 1932. In the years before it the government set about bringing its police, its taxes and its counting of people into mountains that had been left to themselves."},
	"raids": {"title": "Who raided whom", "kind": "disputed", "text": "British and Iraqi reports name raids by Barzan as the reason for the campaign. Kurdish accounts speak of attacks on Barzan that the government encouraged or let happen. The raiders in this chapter are made up and belong to nobody."},
	"lodge": {"title": "The lodge", "kind": "documented", "text": "The sheikhs of Barzan belonged to the Naqshbandi order. Their lodge fed guests, settled quarrels and took in people who had fled. What was believed there in 1931 is told very differently by followers, by rivals and by British officers."},
	"sheikh": {"title": "Sheikh Ahmed Barzani", "kind": "documented", "text": "Sheikh Ahmed led Barzan in these years. His younger brother Mustafa, still in his twenties, is named as a commander, and Muhammad Sadiq beside him. None of them is shown here and no words are given to them."},
	"december": {"title": "December 1931", "kind": "documented", "text": "In December 1931 a force of about one battalion with police went against Barzan. Kurdish accounts say that it was driven back with losses. Where exactly they met, and how many fell, is told differently. The brook is made up."},
	"column": {"title": "The supply road", "kind": "documented", "text": "In April 1932 the army's way for supplies was cut for some days, and food was dropped to it from aircraft. The narrow place on the road and this morning are made up."},
	"bombs": {"title": "Bombs on villages", "kind": "documented", "text": "British aircraft flew more than a thousand hours against Barzan in 1932. Villages were bombed to make people give in. Leaflets were dropped before it. Officials in London denied that bombs with delayed fuses were used, a later historian found that they had been."},
	"airmen": {"title": "The two airmen", "kind": "documented", "text": "Two British airmen who had come down were held by the people of Barzan and were given back in the spring of 1932 after a British officer had arranged a safe conduct. Harding and Pike are made up, and so is everything that they say. The real names are not used."},
	"salt": {"title": "Bread and salt", "kind": "documented", "text": "That a guest who has eaten in the house may not be touched, even if he is an enemy, is told of Kurdish villages by travellers of every century."},
	"truce": {"title": "A short quiet", "kind": "documented", "text": "In May 1932 there was a pause and there were talks. They failed, and each side said afterwards that it was the fault of the other."},
	"border": {"title": "Over the border", "kind": "documented", "text": "In the last week of June 1932 Sheikh Ahmed, his brothers and a group of followers crossed into Turkey and laid down their arms. He was separated from them and held in several towns. Turkey did not hand him over."},
	"end": {"title": "Coming back, and going again", "kind": "documented", "text": "Mustafa and Muhammad Sadiq went on fighting for about a year. In 1933 there was a pardon and people came home. Before long the family and many others were sent away once more, to Mosul and then to the south and to Sulaymaniyah, for about ten years."},
	"numbers": {"title": "How many died", "kind": "disputed", "text": "Figures for the dead of both sides and for houses burnt differ widely, and the villages themselves were hardly asked. No number is given in play."},
	"clothes": {"title": "The clothes", "kind": "invented", "text": "Jackets, wide trousers and sashes follow photographs from the 1920s and 1930s. The red and white turban is the mark of Barzan today. Whether it was worn in 1931 no source read for this chapter says. Uniforms carry no badge."},
}

const BEATS := [
	{"do": "film", "film": "opening", "state": "river"},
	{"do": "talk", "who": "teha", "at": "ferry", "text": "Your father is at the raft", "page": "village", "lines": [
		["Mam Teha", "You are late. The river has been here since four."],
		["Tahir", "The river has nowhere else to sleep."],
		["Mam Teha", "Blow up the third skin on the left, it has lost heart in the night. And when you come back over and it is misty, whistle. Twice, and then once. So that I know it is you and not a guest with good manners."]]},
	{"do": "gather", "text": "Get the raft ready (%d of %d)", "page": "raft", "marks": [
		{"id": "skins", "at": ["ferry", -6.0, -3.0], "prompt": "Take the dry skins", "lines": [["Tahir", "Ten sheep that never learned to swim while they lived."]]},
		{"id": "skin", "at": ["ferry", 1.4, 1.4], "prompt": "Blow up the soft skin", "lines": [["Tahir", "It tastes of goat. They told me sheep."], ["Mam Teha", "The ninth is a goat. We do not speak of it in front of the others."]]},
		{"id": "log", "at": ["ferry", 4.4, -5.6], "prompt": "Take the paddle", "lines": [["Tahir", "My grandfather carved it. My father has worn his hands into it. Mine do not fit yet."]]}]},
	{"do": "talk", "who": "fuad", "at": ["ferry", 4.6, -3.6], "text": "A man from the town wants to go over", "page": "papers", "lines": [
		["Fuad Efendi", "I have been a guest here for three days. I have eaten for three days, and nobody has asked me my name. That is a little frightening."],
		["Tahir", "On the fourth day we would have asked."],
		["Fuad Efendi", "I have counted sixty houses. Or sixteen, they kept sending me to the same one. In Baghdad they want to know how many of you there are. There is to be a police post, and a road, and a tax on sheep."],
		{"speaker": "Fuad Efendi", "text": "Tell me, how many sheep has your father?", "choices": [
			{"id": "none", "text": "None. He has a river", "then": [["Fuad Efendi", "There is no column for rivers. I will write: one raft."]]},
			{"id": "ask", "text": "Ask the sheep", "then": [["Fuad Efendi", "I did. They were the only ones here who came when I called."]]}]}]},
	{"do": "raft", "at": ["ferry", 1.0, 1.0], "from": "raft_here", "to": "raft_there", "who": ["fuad", "teha"], "rocks": [[Vector2(-128, 226), 1.5], [Vector2(-112, 219), 1.2], [Vector2(-118, 239), 1.3], [Vector2(-84, 231), 1.6]], "prompt": "Step on the raft", "text": "Take the raft over the river", "text_to": "Steer for the landing. The water carries you down, so keep her nose up into it", "lines": [
		["Fuad Efendi", "I did not count anything in the middle. I had my eyes shut."],
		["Mam Teha", "You put the stones on the right side of you. It is a beginning."],
		["Fuad Efendi", "What do I owe you?"],
		["Mam Teha", "You were a guest until your second foot was on this bank. The next time you come with a stamp, you pay."]]},
	{"do": "talk", "who": "reso", "at": ["far_side", -1.0, 4.4], "text": "Reşo is running down to the landing", "lines": [
		["Reşo", "There were men above the spring last night. Five, six. They had looked at the fold. I found where they had been lying, and one of them eats onions."],
		["Tahir", "Whose men?"],
		["Reşo", "Does it matter to a sheep? Xezal is up there, with your grandmother. Your grandmother says that she needs nobody. So come quickly."]]},
	{"do": "film", "film": "night", "state": "pasture"},
	{"do": "talk", "who": "dapir", "at": ["pasture_fire", 0.8, -1.5], "text": "Sit down with your grandmother", "lines": [
		["Dapîr Gulê", "They have sent a raftsman to guard sheep. If it rains, we are saved."],
		["Tahir", "Go down to the house, Dapîr."],
		["Dapîr Gulê", "I have the key of the house here on my neck. Where I sit, there is the house. Eat something."]]},
	{"do": "fetch", "load": "firewood", "at": ["pasture", -14.0, 0.6], "to": ["pasture_fire", 1.6, 0.6], "prompt": "Take the wood", "prompt_to": "Put it by the fire", "text": "Bring wood before it is quite dark", "text_to": "Carry the wood to the fire", "lines": [
		["Xezal", "Make it small. If I were a thief, I would count who walks past a big fire."],
		["Tahir", "You would make a good thief."],
		["Xezal", "I have a brother who sleeps with his mouth open. I practise."]]},
	{"do": "gather", "text": "Go round the fold (%d of %d)", "marks": [
		{"id": "gap", "at": ["fold", -9.6, -4.0], "prompt": "Close the gap with thorns", "lines": [["Tahir", "One went out here. Or one came in. The thorns are bent the wrong way."]]},
		{"id": "dog", "at": ["fold", 6.0, -9.0], "prompt": "Listen with the dog", "lines": [["Tahir", "He is not barking. He has stopped breathing. That is worse."]]},
		{"id": "count", "at": ["fold", -3.0, -10.6], "prompt": "Count the sheep", "lines": [["Tahir", "Forty, forty one. And one who is looking past me at something."]]}]},
	{"do": "talk", "who": "reso", "at": ["fold", 3.0, -10.4], "text": "Go to Reşo at the wall", "lines": [
		["Reşo", "Here. My brother's rifle. It pulls to the left, and it kicks like our mule. Five in it, and you push each one in with your thumb."],
		["Tahir", "I have shot at a wolf once."],
		["Reşo", "And?"],
		["Tahir", "The wolf and I agreed not to speak of it."]]},
	{"do": "fight", "at": ["fold", 0.0, -11.0], "near": 8.0, "deep": 40.0, "with": "bolt", "rounds": 50, "page": "raids", "text": "Keep the raiders from the flock (%d of %d)", "fell": "Xezal has you by the collar, behind the wall. They are still out there",
		"dress": "barzani32", "keep": {"at": ["fold", 0.0, 0.0], "near": 8.5, "time": 16.0, "warn": "They are at the fold", "gone": "They have opened the fold. The flock is running. Turn them back"},
		"friends": [["reso", ["fold", 9.6, -6.0]]], "between": 3.0, "tips": ["Stay down behind a stone, and come up only to fire", "They are coming round the other side, toward the fold", "One of them gives the orders. He is quick, and he comes close"], "waves": [
		[["raider", Vector2(30, -150)], ["raider", Vector2(10, -158)], ["raider", Vector2(-20, -156)]],
		[["raider", Vector2(-74, -130), "take"], ["raider", Vector2(-80, -112)], ["raider", Vector2(34, -146)], ["raider", Vector2(-8, -160), "take"]],
		[["corporal", Vector2(20, -156), "take", ["barzan32", "2", "bearded"]], ["raider", Vector2(40, -128), "take"], ["raider", Vector2(-70, -138)], ["raider", Vector2(44, -112)]]], "lines": [
		["Reşo", "They are running. They have left a shoe. Who goes stealing in shoes like that? There is more hole than shoe."],
		["Xezal", "And a new rifle beside it. Look, there is still grease on it. Somebody who has no shoes has been given a new rifle."],
		["Tahir", "By whom?"],
		["Dapîr Gulê", "By somebody who wants us to be angry. Put it away. And put the shoe on the wall, perhaps he will fetch it."]]},
	{"do": "film", "film": "guests", "state": "guests"},
	{"do": "talk", "who": "derwes", "at": ["porch", -1.0, 0.2], "text": "Derwêş keeps the guest house", "page": "lodge", "lines": [
		["Derwêş", "Nineteen today. One has a fever, two have a quarrel, and one says that he can make it rain. I have put him next to the two with the quarrel. They are getting on much better."],
		["Tahir", "What can I do?"],
		["Derwêş", "Wood. It is always wood. God made guests and trees on the same day, and has been sorry for the trees ever since."]]},
	{"do": "fetch", "load": "firewood", "at": ["court", -6.6, 3.4], "to": ["guests", -2.6, 1.2], "prompt": "Take the wood", "prompt_to": "Put the wood by the hearth", "text": "Take wood from the court", "text_to": "Carry it into the guest room", "lines": [
		["Walnut trader", "Put it down gently, boy. There is a man here who has just told the truth, and he is not used to it."]]},
	{"do": "gather", "text": "Listen to the guests (%d of %d)", "page": "sheikh", "marks": [
		{"id": "tree", "at": ["guests", -1.2, -0.6], "prompt": "Ask what the quarrel was about", "lines": [["Old guest", "A walnut tree. It stands on my side, and it drops its nuts on his."], ["Another guest", "For thirty years. Now it has been decided: whoever wants to cut it down gives the other a tree of the same age. So we shall wait thirty years."]]},
		{"id": "trader", "at": ["guests", 3.2, 0.9], "prompt": "Sit down by the trader", "lines": [["Walnut trader", "In Aqra they are hiring mules. Four hundred. I asked what for. They said: for flour. So I asked why the flour needs an officer."], ["Tahir", "When?"], ["Walnut trader", "I sold them nothing. I want you to know that. I only told them that my mules are ill."]]},
		{"id": "door", "at": ["court", 3.4, -4.6], "prompt": "Wait at the door of the lodge", "lines": [["Man at the door", "He is inside, with the letters. Three from the government, and each is more polite than the last. That is how you can tell."]]}]},
	{"do": "gather", "text": "Build up the walls along the brook (%d of %d)", "marks": [
		{"id": "high", "at": ["wall_high", 0.0, 1.4], "prompt": "Lay stones", "lines": [["Tahir", "A wall against floods, my father says. If anybody asks."]]},
		{"id": "low", "at": ["wall_low", -0.4, 1.6], "prompt": "Lay stones with Reşo", "lines": [["Reşo", "Leave a hole for the rifle. And one for the eyes. And one for the wind, so that I have something to curse."]]},
		{"id": "mill", "at": ["wall_mill", -0.6, -1.0], "prompt": "Lay the last stones", "lines": [["Tahir", "The mill is going. Somebody is grinding at night. So that there is flour if nobody can go to the mill any more."]]}]},
	{"do": "talk", "who": "teha", "at": ["wall_mid", -1.4, 0.8], "text": "Your father is at the middle wall", "lines": [
		["Mam Teha", "I have taken five soldiers over the river in my life, and each of them was sick. They are not bad people. They have been told that we are."],
		["Tahir", "Will they come?"],
		["Mam Teha", "I know water. When it goes quiet above a stone, the stone is large."]]},
	{"do": "film", "film": "winter", "state": "winter"},
	{"do": "talk", "who": "derwes", "at": ["wall_back", -1.2, 1.8], "text": "Derwêş has brought the cartridges", "page": "december", "lines": [
		["Derwêş", "There are still guests in the house. The one with the fever cannot be moved. So nobody comes over the brook. It is as simple as that."],
		["Derwêş", "They have a gun that fires without stopping. When it has emptied its plate it has to think for a moment. That is your moment."],
		["Tahir", "Have you ever done this before?"],
		["Derwêş", "I have run a guest house for twenty years. Nothing can frighten me any more."]]},
	{"do": "fight", "at": ["wall_mid", 0.0, 0.6], "near": 7.0, "deep": 40.0, "with": "bolt", "rounds": 70, "text": "Hold the brook below the lodge (%d of %d)", "fell": "Your father drags you back behind the second wall. There is snow in your mouth. They are still coming",
		"dress": "iraq32", "keep": {"at": ["court", 8.0, 4.0], "near": 12.0, "time": 18.0, "warn": "They are over the brook", "gone": "They are in the court of the guest house. Throw them out"},
		"friends": [["reso", ["wall_low", 0.2, 0.0]], ["teha", ["wall_high", 0.2, 1.0]]], "between": 5.0, "within": 52.0,
		"tips": ["They are coming through the orchard, from wall to wall. Wait until one shows himself", "They are wading through the brook. Do not let them get under the bank", "The gun that does not stop. Stay down until it is empty", "Once more, from both sides. If you lose this wall, there is another behind you"], "waves": [
		[["askar", Vector2(112, 40)], ["askar", Vector2(108, 66)], ["askar", Vector2(116, 84)]],
		[["askar", Vector2(104, 30), "take"], ["askar", Vector2(110, 58)], ["askar", Vector2(108, 92), "take"], ["askar", Vector2(118, 74)]],
		[["drum", Vector2(92, 62)], ["askar", Vector2(106, 38)], ["askar", Vector2(104, 82), "take"], ["askar", Vector2(112, 50)]],
		[["corporal", Vector2(102, 44), "take", ["iraq32", "2", "bearded"]], ["askar", Vector2(100, 28), "take"], ["askar", Vector2(98, 98), "take"], ["askar", Vector2(110, 70)], ["askar", Vector2(114, 56)]]], "lines": [
		["Reşo", "They are going back. They are carrying one another. Look, they have left a mule standing. It is looking at us as if we had invited it."],
		["Tahir", "Father? Father, sit down. Your sleeve is red."],
		["Mam Teha", "It is the paddle arm. I can steer with the other one. Do not tell your grandmother."]]},
	{"do": "film", "film": "after", "state": "after"},
	{"do": "gather", "text": "See what is lying by the brook (%d of %d)", "page": "numbers", "marks": [
		{"id": "glove", "at": Vector2(62, 62), "prompt": "Pick it up", "lines": [["Tahir", "A glove. Knitted, with one finger in another colour, because the wool had run out. Somebody's mother has sat over this."]]},
		{"id": "book", "at": Vector2(74, 44), "prompt": "Look at the paper", "lines": [["Tahir", "A letter, in Arabic. I cannot read it. At the end somebody who cannot write has pressed a thumb into the ink."]]},
		{"id": "mule", "at": Vector2(66, 84), "prompt": "Look behind the wall", "lines": [["Tahir", "They were sitting here and waiting for it to begin. They have eaten our apples. They have put the cores in a row."]]}]},
	{"do": "talk", "who": "teha", "at": ["guests", 0.8, 0.0], "text": "Go to your father in the guest room", "lines": [
		["Dapîr Gulê", "He says that he fell on a stone. I have taken the stone out. It was made in England."],
		["Mam Teha", "From now on you have the raft."],
		["Tahir", "Until your arm is well."],
		["Mam Teha", "That is what my father said too."]]},
	{"do": "film", "film": "spring", "state": "spring"},
	{"do": "talk", "who": "derwes", "at": ["over_road", -3.4, -1.4], "text": "Derwêş is lying above the road", "page": "column", "lines": [
		["Derwêş", "Forty mules, and sixty men who have not slept. They have lit a fire and sit round it with their backs to us. I would throw them out of my guest house for that."],
		["Derwêş", "We do not want the men. We want what is on the mules. Cut the ropes, and let the river have it. Without flour there is no war, only a long walk."],
		["Reşo", "And if there is sugar?"],
		["Derwêş", "Then the river has sugar, Reşo."]]},
	{"do": "fight", "at": ["over_road", 0.0, 0.6], "near": 8.0, "deep": 70.0, "with": "bolt", "rounds": 80, "free": true, "text": "Go down and cut the loads (%d of %d)", "fell": "You have rolled down the slope, and Reşo has rolled after you. Up. It is not over",
		"dress": "iraq32", "friends": [["reso", Vector2(293, 96)], ["derwes", Vector2(322, 98)]], "between": 3.0, "within": 40.0,
		"tips": ["From up here first. They do not know yet where you are", "Down to the next wall. The others fire while you run", "They have got behind the boxes. Go round them"],
		"ground": [["over_road", 90.0], [Vector2(308, 118), 15.0], [Vector2(318, 134), 13.0], ["road", 13.0]],
		"burn": [{"id": "l0", "at": "load_0", "prompt": "Cut the ropes", "how": "cut"}, {"id": "l1", "at": "load_1", "prompt": "Cut the ropes", "how": "cut"}, {"id": "l2", "at": "load_2", "prompt": "Cut the ropes", "how": "cut"}], "waves": [
		[["askar", Vector2(312, 150)], ["askar", Vector2(326, 148)], ["askar", Vector2(302, 156)]],
		[["drum", Vector2(330, 154)], ["askar", Vector2(300, 158)], ["askar", Vector2(344, 152)], ["askar", Vector2(316, 156)]],
		[["corporal", Vector2(352, 148), "", ["iraq32", "2", "bearded"]], ["askar", Vector2(284, 154)], ["askar", Vector2(358, 154)], ["askar", Vector2(346, 158)]]], "lines": [
		["Reşo", "Flour. The whole river is white. The fish will think that it is a wedding."],
		["Derwêş", "Listen."],
		["Tahir", "I do not hear anything. A bee."],
		["Derwêş", "In April? That is not a bee."]]},
	{"do": "film", "film": "air", "state": "air"},
	{"do": "talk", "who": "xezal", "at": ["home", 2.0, 0.2], "text": "Get your family out of the house", "page": "bombs", "lines": [
		["Xezal", "She will not come. She is sweeping."],
		["Dapîr Gulê", "If they look in from above, they shall see that it has been swept."],
		["Tahir", "Dapîr, please. Up to the cave. Along the walls, and when it comes, lie down."],
		["Dapîr Gulê", "I am locking the door. I do not want to hear a word. One locks the door when one goes out."]]},
	{"do": "lead", "who": ["dapir", "xezal"], "to": ["cave_side", 0.0, 0.0], "near": 8.0, "air": {"every": 15.0, "first": 9.0}, "text": "Bring them up to the cave. Get behind a wall when the aeroplane comes", "lines": [
		["Dapîr Gulê", "Seventy years I have known who was above me. Now there is somebody in between."],
		["Xezal", "The roof of the mill is gone. And there, the upper houses. Tahir, which one is that?"],
		["Tahir", "I do not know. I cannot tell from here. Go in."]]},
	{"do": "talk", "who": "reso", "at": Vector2(-198, -96), "text": "Reşo is lying below the cave", "lines": [
		["Reşo", "They follow the thing in the air. Where it turns, they come. There are some in the gully already."],
		["Tahir", "Can one hit it?"],
		["Reşo", "I have fired five times, and five times it was no longer there. You have to fire at where it is going to be. Like at my brother, when he owed you money."]]},
	{"do": "fight", "at": Vector2(-198, -98), "near": 9.0, "deep": 60.0, "with": "bolt", "rounds": 90, "air": {"every": 19.0, "first": 12.0, "down": 3}, "text": "Keep them from the cave (%d of %d)", "fell": "You cannot hear anything. Then you can hear again. Reşo is shaking you. They are still coming up the gully",
		"dress": "iraq32", "keep": {"at": ["cave_side", 0.0, 4.0], "near": 12.0, "time": 18.0, "warn": "They are on the path to the cave", "gone": "They are at the cave. There are children in it. Back"},
		"friends": [["reso", Vector2(-187, -94)]], "between": 5.0, "within": 46.0,
		"tips": ["When you hear it, leave the place where you are", "It comes straight on, and it cannot turn. Run to the side, not away from it", "It flies slowly when it climbs. Aim three lengths ahead of it", "The last of them. They are as tired as you are"], "waves": [
		[["askar", Vector2(-206, -34)], ["askar", Vector2(-190, -30)], ["askar", Vector2(-222, -44)]],
		[["askar", Vector2(-236, -60), "take"], ["askar", Vector2(-200, -28)], ["askar", Vector2(-168, -48)], ["askar", Vector2(-184, -26)]],
		[["corporal", Vector2(-210, -34), "", ["iraq32", "2", "bearded"]], ["askar", Vector2(-238, -70), "take"], ["askar", Vector2(-164, -56), "take"], ["askar", Vector2(-194, -24)]]], "lines": [
		["Reşo", "They have had enough. So have I. Is it gone?"],
		["Tahir", "It is over the ridge. It sounded different. It coughed."],
		["Reşo", "My brother was in the upper houses, Tahir. He had gone back for the goat."]]},
	{"do": "film", "film": "down", "state": "airmen"},
	{"do": "talk", "who": "derwes", "at": ["meadow", 1.0, 1.0], "text": "Derwêş is standing between the men and the aeroplane", "page": "airmen", "lines": [
		["Derwêş", "Two. One has hurt his leg, and the other talks. I do not understand him, but he says the same thing every time, so it must be his name."],
		["Tahir", "What do we do with them?"],
		["Derwêş", "What do we do with anybody? We ask whether they have eaten."]]},
	{"do": "fetch", "load": "bread_bundle", "at": ["meadow", 2.0, 2.4], "to": ["plane", 1.4, 2.6], "prompt": "Take the bread", "prompt_to": "Give them the bread", "text": "Take the bread from Derwêş's bag", "text_to": "Take it to the two by the aeroplane", "page": "salt", "lines": [
		["Harding", "Harding. Flying Officer. This is Pike. We have... I am sorry, I do not know how to say any of it."],
		["Pike", "He is giving us bread, sir. I think that we are meant to eat it."],
		["Derwêş", "Good. They have eaten. Now it is settled, and nobody can do anything about it."]]},
	{"do": "talk", "who": "reso", "at": ["meadow", -3.0, -1.6], "text": "Reşo has not put his rifle down", "lines": [
		["Reşo", "Step aside."],
		["Tahir", "They have eaten, Reşo."],
		["Reşo", "My brother had also eaten. This morning. I had cooked for him. Step aside, or take a stick and make me."]]},
	{"do": "fight", "at": ["meadow", -1.0, 3.0], "near": 7.0, "spar": true, "with": "stick", "text": "Cross sticks with Reşo, and do not let him past", "fell": "You are on your back in the grass. Reşo is waiting until you are up. He is crying, and he has not noticed it", "hides": ["reso"], "waves": [[["partner", ["meadow", -4.0, 2.0], "", ["barzani32", "1", "adult"]]]], "lines": [
		["Reşo", "Enough. It is enough. He could not even stand goats. He only went back because I had said that I would miss it."],
		["Tahir", "I know."],
		["Reşo", "I will carry the one with the leg. Do not say anything. If I carry him, I have both hands full."]]},
	{"do": "lead", "who": ["harding", "pike"], "to": ["cave", 0.0, 1.0], "near": 7.0, "text": "Bring the two up to the cave before it is dark", "lines": [
		["Harding", "I know this slope. I know it very well. I have only ever seen it from above."],
		["Pike", "It looked empty, sir."],
		["Harding", "Yes."]]},
	{"do": "film", "film": "cave", "state": "cave"},
	{"do": "gather", "text": "Before they sleep (%d of %d)", "marks": [
		{"id": "pike", "at": ["cave_in", 0.9, 0.2], "prompt": "Look at the boy's leg", "lines": [["Pike", "It is better. Tell her that it is better. Your grandmother has put something on it that used to be an onion."], ["Dapîr Gulê", "He is as old as Tahir. His mother ought to be ashamed, to let him go up there without a proper coat."]]},
		{"id": "xezal", "at": ["cave", -1.0, 1.2], "prompt": "Sit down with Xezal", "lines": [["Xezal", "From here you can see the whole valley, and there is not one light in it. I have never seen it like this. I did not know that it was so large."]]},
		{"id": "reso", "at": ["cave_side", -1.0, -0.8], "prompt": "Take Reşo's watch", "lines": [["Reşo", "I am watching that nobody comes in. I am also watching that I do not go in. Go and sleep. It is all right. I have counted his breathing, the boy's. He snores like my brother."]]}]},
	{"do": "talk", "who": "harding", "at": ["cave_in", 1.9, 0.4], "text": "Harding is awake", "lines": [
		["Harding", "There is a word that your grandmother says to me every time she gives me something. I thought that it meant thank you. Your friend says that it means: eat, murderer."],
		["Tahir", "She says it kindly."],
		{"speaker": "Harding", "text": "We drop papers first. They tell us that everybody has gone by then. Had they gone?", "choices": [
			{"id": "no", "text": "No", "then": [["Harding", "No. No, I do not suppose they had."]]},
			{"id": "show", "text": "Show him the paper with the writing", "then": [["Tahir", "Here. This one fell on our roof. What does it say?"], ["Harding", "It says that... Can nobody here read it? Nobody at all? It says: leave your houses."]]}]},
		["Tahir", "Sleep. When you are well, my father's raft will take you over. We have a fixed price for guests."]]},
	{"do": "film", "film": "handover", "state": "handover"},
	{"do": "talk", "who": "derwes", "at": ["ferry", -3.6, -3.4], "text": "Derwêş has the letter", "page": "truce", "lines": [
		["Derwêş", "It says that they may go over without anybody firing, and that you may come back without anybody firing. I have had it read to me by three people. They all read the same thing, so perhaps it is true."],
		["Mam Teha", "The river is high. The snow is coming down from the top. Two stones have moved since the autumn, and I cannot tell you which."]]},
	{"do": "raft", "at": ["ferry", 1.0, 1.0], "from": "raft_here", "to": "raft_there", "who": ["harding", "pike"], "rocks": [[Vector2(-132, 221), 1.5], [Vector2(-120, 233), 1.6], [Vector2(-106, 222), 1.3], [Vector2(-102, 238), 1.2], [Vector2(-82, 228), 1.6]], "prompt": "Step on the raft", "text": "Take the two over the river", "text_to": "The water is high and quick. Keep clear of the stones", "lines": [
		["Pike", "Sir, I would rather have flown."],
		["Harding", "I do not think that I shall say that again, Pike."]]},
	{"do": "talk", "who": "fuad", "at": ["far_side", 0.6, 4.6], "text": "Somebody you know is waiting on the other bank", "lines": [
		["Fuad Efendi", "They asked who knows the way to Barzan. I said that I had once been sixteen times in the same house."],
		["Fuad Efendi", "I have to sign for them. Two airmen, in good order. In good order, and one onion. What is the onion?"],
		["Harding", "Would you ask him what I owe him?"],
		["Tahir", "Tell him: he was a guest until his second foot was on this bank. Now he is not one any more. He should think about that, when he is up there."],
		["Fuad Efendi", "I will translate it. I will translate it exactly."]]},
	{"do": "film", "film": "leaving", "state": "leaving"},
	{"do": "talk", "who": "xezal", "at": ["home_ruin", 1.4, 0.6], "text": "Xezal is standing in front of the house", "lines": [
		["Xezal", "The door is still there. It is locked. There is no wall beside it, and it is locked."],
		["Tahir", "What are we taking?"],
		["Xezal", "What one can carry and still hold her hand. I have thought about it all day. It is not much. I had thought that we had more."]]},
	{"do": "gather", "text": "Find what can still be used (%d of %d)", "marks": [
		{"id": "pot", "at": ["home_ruin", -2.6, 0.4], "prompt": "Dig in the stones", "lines": [["Tahir", "The small copper pot. It has a dent, and it is the same dent as before."]]},
		{"id": "spring", "at": ["spring", 0.4, 0.6], "prompt": "Fill the skin", "lines": [["Woman at the spring", "Fill mine too. I am staying. Somebody has to tell them whose house was where, when they come and want to count."]]},
		{"id": "door", "at": ["gate", 0.0, 1.0], "prompt": "Look into the court of the lodge", "lines": [["Derwêş", "I have swept the guest room. The roof has held. Whoever comes now will find wood, and a lamp. I do not care who it is. That is the whole point of it."]]}]},
	{"do": "talk", "who": "teha", "at": ["ferry", -1.4, 0.2], "text": "Fetch your father from the river", "lines": [
		["Mam Teha", "There are forty people on the other bank who want to come home, and sixty on this one who want to get away. Somebody has to go back and forth."],
		["Tahir", "Father. They will shoot at you."],
		["Mam Teha", "At night, in the mist, at a goat and nine sheep? Go. Somebody has to carry your grandmother, and it cannot be me, she has never forgiven me for your mother's wedding."],
		{"speaker": "Mam Teha", "text": "What are you standing there for?", "choices": [
			{"id": "stay", "text": "I am staying with you", "then": [["Mam Teha", "No. A raft has one paddle. Go, Tahir."]]},
			{"id": "whistle", "text": "How will I know that it is you?", "then": [["Mam Teha", "Twice, and then once. And you answer, do you hear? It is rude not to answer."]]}]}]},
	{"do": "talk", "who": "dapir", "at": ["square", 1.0, 0.6], "text": "Go to your grandmother in the square", "lines": [
		["Dapîr Gulê", "He is not coming."],
		["Tahir", "No."],
		["Dapîr Gulê", "He is a fool, and he is right. I told my daughter so at the wedding. Pick me up. Not like a sack. Like a guest."]]},
	{"do": "film", "film": "pass", "state": "pass"},
	{"do": "talk", "who": "derwes", "at": ["pass_wall", -1.0, -2.4], "text": "Derwêş is at the wall on the pass", "lines": [
		["Derwêş", "They are coming up behind us. They want to be able to say that they drove us over. The last of the children are just going past the cairn."],
		["Derwêş", "We hold until it is light. Not longer. I want no heroes, I have nowhere to put them."],
		["Dapîr Gulê", "Tahir. Keep your head down. You have your mother's head, there is no second one."]]},
	{"do": "fight", "at": ["pass_wall", 0.0, 0.6], "near": 9.0, "deep": 60.0, "with": "bolt", "rounds": 90, "air": {"every": 34.0, "first": 48.0}, "text": "Hold the pass until the families are over (%d of %d)", "fell": "Derwêş has sat down in front of you with his rifle, as if he were waiting for tea. Up. There are still people on the path",
		"dress": "iraq32", "keep": {"at": ["pass", 0.0, -3.0], "near": 9.0, "time": 15.0, "warn": "They are at the cairn", "gone": "They are through, behind the families. Turn them back"},
		"friends": [["reso", ["pass_right", 0.0, 0.0]], ["derwes", ["pass_left", 0.0, 0.0]]], "hides": ["xezal", "dapir"], "between": 5.0, "within": 50.0,
		"tips": ["They come up in the turns of the path. Wait until they are in the open", "More, on the left, over the scree", "It is getting light. Listen for the aeroplane", "The last time. Everything they have left"], "waves": [
		[["askar", Vector2(-8, -346)], ["askar", Vector2(12, -342)], ["askar", Vector2(36, -340)]],
		[["askar", Vector2(-34, -352), "take"], ["askar", Vector2(0, -340)], ["askar", Vector2(24, -338)], ["askar", Vector2(48, -352)]],
		[["drum", Vector2(14, -346)], ["askar", Vector2(-30, -350)], ["askar", Vector2(46, -350), "take"], ["askar", Vector2(30, -340)]],
		[["corporal", Vector2(4, -340), "take", ["iraq32", "2", "bearded"]], ["askar", Vector2(-38, -358), "take"], ["askar", Vector2(54, -360), "take"], ["askar", Vector2(20, -338)], ["askar", Vector2(-14, -342)]]], "lines": [
		["Reşo", "They have stopped. They are sitting down. One of them is waving. Is he waving?"],
		["Derwêş", "He is waving. Wave back. Then come."]]},
	{"do": "reach", "at": Vector2(6, -432), "near": 7.0, "text": "Go past the cairn, and down the other side", "lines": [
		["Xezal", "Was that it? Was that the border?"],
		["Tahir", "I think so."],
		["Xezal", "I had thought that one would feel something."]]},
	{"do": "film", "film": "border", "state": "border"},
	{"do": "use", "at": "pile", "prompt": "Lay the rifle down", "text": "Lay your rifle with the others", "page": "border", "lines": [
		["Reşo", "It pulls to the left. Should one tell them?"],
		["Tahir", "They will find out."]]},
	{"do": "talk", "who": "sergeant", "at": ["border", 0.6, -2.0], "text": "The sergeant has a list", "lines": [
		["Border sergeant", "Name. Father's name. Where from."],
		["Tahir", "Tahir, son of Teha. From the river."],
		["Border sergeant", "Which river? I have to write down a place. And what are you?"],
		{"speaker": "Border sergeant", "text": "What are you, I ask. Farmer? Shepherd?", "choices": [
			{"id": "raft", "text": "Raftsman", "then": [["Border sergeant", "There is no river here."], ["Tahir", "I can see that."]]},
			{"id": "guest", "text": "A guest", "then": [["Border sergeant", "A guest. There is no column for that."], ["Tahir", "I have heard that before."]]}]},
		["Border sergeant", "Go over there. There is soup. It is thin, but it is hot. My mother is from Van, she would hit me if I did not say it."]]},
	{"do": "talk", "who": "dapir", "at": ["border", -5.8, 4.4], "text": "Sit down by your grandmother", "lines": [
		["Dapîr Gulê", "They wanted to take the key off me. They thought that it was a weapon."],
		["Tahir", "What did you say?"],
		["Dapîr Gulê", "That it is one."]]},
	{"do": "film", "film": "years", "state": "home"},
	{"do": "talk", "who": "xezal", "at": ["home_ruin", 2.0, 1.4], "text": "Go up to the house", "page": "end", "lines": [
		["Xezal", "There are poppies in the kitchen. All over the floor. I did not want to tread on them, and then I thought: it is the kitchen."],
		["Tahir", "Has anybody seen him?"],
		["Xezal", "They say different things. That he was still going over in the autumn. That there was a night with a lot of shooting. Nobody has seen him, and nobody has seen him dead."]]},
	{"do": "talk", "who": "dapir", "at": ["home_ruin", -0.6, 2.4], "text": "Your grandmother is looking for something at her neck", "lines": [
		["Dapîr Gulê", "Here. You do it. My hand is not steady today."],
		["Tahir", "Dapîr, there is no wall. One can walk round it."],
		["Dapîr Gulê", "Goats walk round it. I locked it, and I am having it unlocked."]]},
	{"do": "use", "at": ["home_ruin", 0.0, -0.4], "prompt": "Unlock the door", "text": "Unlock the door of the house", "page": "clothes", "lines": [
		["Tahir", "It turns. As if it had been oiled yesterday."],
		["Dapîr Gulê", "Good. So. Now we are home, and now we can see what has to be done. That wall first."]]},
	{"do": "reach", "at": "ferry", "near": 6.0, "text": "Go down to the river", "lines": [
		["Tahir", "The raft. Somebody has pulled it up. There are ten skins on it, and the third on the left is new."],
		["Tahir", "It could have been anybody. Anybody can tie a knot like that."],
		["Tahir", "Wait. Over there, in the mist. Did you hear that?"],
		["", "Somebody is whistling on the other bank. Twice, and then once."]]},
	{"do": "use", "at": ["ferry", 0.6, 1.4], "prompt": "Answer", "text": "It is rude not to answer"},
	{"do": "film", "film": "end", "state": "later"},
]


static func make() -> HistoryChapter:
	var c := HistoryChapter.new()
	c.id = "barzan"
	c.number = 5
	c.title = "The Barzan Revolt"
	c.era = "September 1931 to May 1933"
	c.place = "Barzan, Kurdistan Region of Iraq"
	c.summary = "A raftsman's son takes guests over the Great Zab, until there is a war over the village. He holds a brook, a road and a pass, and carries his grandmother over a border."
	c.sources = [
		["The Peshmerga, a study of their history and organisation, pages 19 and 20", "kurdolojiakademi.net"],
		["Military report on Iraq, area 9: the Great Zab, its rafts and its villages", "qdl.qa"],
		["Questions in the British parliament on operations against Barzan, April 1932", "hansard.parliament.uk"],
		["The British press on the revolt of Barzan, 1931 and 1932 (in Arabic)", "uobabylon.edu.iq"],
		["A newspaper report on the surrender at the border, 29 June 1932", "paperspast.natlib.govt.nz"],
		["Ahmed Barzani revolt, with the works it rests on", "wikipedia.org"],
	]
	c.verification = "Built from the sources named here, most of them written by those who fought against Barzan. No historian and nobody from Barzan has read it yet."
	c.real_people = ["Sheikh Ahmed Barzani", "Ahmed Barzani", "Mustafa Barzani", "Muhammad Sadiq", "The sheikh", "Captain Holt"] as Array[String]
	c.characters = CAST
	c.hero = "tahir"
	c.army = "iraq32"
	c.states = STATES
	c.opens = "river"
	c.aftermath = "later"
	c.films = FILMS
	c.beats = BEATS
	c.codex = CODEX
	c.land = "res://world/history/barzan_place.gd"
	return c

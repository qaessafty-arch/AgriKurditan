class_name RawanduzChapter
extends RefCounted
## Chapter 3 of the anthology: the emirate of Soran at its height and at its
## end, lived by a young founder who helps to make its guns. Everyone who
## speaks is invented. The Mir, the pasha, the gun master and the mufti are
## seen from afar or spoken of, and never speak. What the Mir's own army did
## to the Yazidis is part of the story and is never played from its side.
##
## Places: a name is a spot of RawanduzTown or RawanduzCountry, [name, east,
## south] is beside one, a Vector2 is a point on the land.

const CAST := {
	"xidir": {"name": "Xidir", "looks": ["soran", "2", "young"]},
	"emine": {"name": "Dayê Emîne", "looks": ["soran", "1", ""]},
	"ehmed": {"name": "Ehmed", "looks": ["soran_guard", "1", ""]},
	"naze": {"name": "Nazê", "looks": ["soran", "3", ""]},
	"selim": {"name": "Hoste Selîm", "looks": ["soran_more", "0", ""]},
	"semo": {"name": "Mam Şemo", "looks": ["yazidi", "0", ""]},
	"xelef": {"name": "Xelef", "looks": ["yazidi", "2", ""]},
	"seve": {"name": "Sêvê", "looks": ["yazidi", "1", ""]},
	"mela": {"name": "Mela Qadir", "looks": ["soran", "0", "elder"]},
	"guard": {"name": "Gate guard", "looks": ["soran_guard", "3", ""]},
	"zere": {"name": "Zerê", "looks": ["yazidi", "3", ""]},
}

## Inside the furnace, behind its mouth.
const FURNACE := Vector2(-38.2, -47.5)
const TOWN := Rect2(-86, -140, 172, 340)
const SPRING := {"dryness": 0.12, "leaves": 1.0}
const LATE := {"dryness": 0.7, "turn": 0.55, "leaves": 0.8}
const DRY := {"dryness": 0.75, "leaves": 1.0, "turn": 0.1}

const STREET_FOLK := [["soran_more", 0, ["saddler", 0.6, 0.6], 200], ["soran_more", 1, ["dyer", -0.6, -0.4], 20], ["soran_more", 2, ["serai", 5.0, 4.0], 120, "carry", Vector2(-24.0, 53.5), Vector2(-12.5, 53.0), Vector2(-7.5, 56.0), Vector2(0.5, 56.0), Vector2(3.0, 59.0), Vector2(19.0, 59.0), Vector2(23.0, 55.0)], ["soran_more", 3, ["bazaar", 1.0, 5.0], 180, "walk", ["bazaar", -1.0, -9.0]], ["soran", 0, ["mosque", 4.0, 2.4], 240], ["soran_more", 0, ["west_gate", 5.0, 2.4], 90, "carry", Vector2(-31.0, 32.4), Vector2(-25.0, 29.9), Vector2(-21.0, 30.9), Vector2(2.5, 23.4), Vector2(9.5, 35.4)], ["soran", 3, ["mint_door", 3.0, 2.0], 30], ["soran_more", 2, ["serai", -4.0, 2.0], 80, "Fixing_Kneeling"]]
const FOUNDERS := [["soran", 0, ["pit", 2.2, -1.4], -60], ["soran_more", 2, ["furnace", 3.0, 1.0], -90, "carry", ["charcoal", 1.6, 1.4]], ["soran_more", 0, ["borer", 2.0, 0.4], 200, "Fixing_Kneeling"], ["soran", 2, ["anvil", 1.6, 0.4], -80]]

const STATES := {
	"works": {"enter": [["home", -1.0, 2.0], -90], "hour": 7.6, "weather": "clear", "season": SPRING, "fires": [FURNACE], "bounds": TOWN, "lanes": true, "horse": ["serai", 5, -4], "sound": ["birds"],
		"beasts": [["mule", ["serai", -5.0, 3.0], 70, true], ["mule", ["serai", -6.0, 0.4], 100, true], ["dog", ["home", -3.0, 5.0], 160], ["hen", ["home", -2.4, 3.6], 20], ["hen", ["home", -4.0, 1.4], 200], ["hen", ["mosque", 6.0, 3.0], 90]],
		"people": {"emine": [["home", -1.4, -1.4], -90], "naze": [["bazaar", 1.4, 2.0], 200], "selim": [["yard", -2.6, -2.0], 90], "ehmed": [["yard", 1.6, 3.2], 180], "mela": [["mosque", 1.6, 0.4], 180], "guard": [["west_gate", 0.0, 2.2], -90, "Idle", "spear"]},
		"crowd_folk": STREET_FOLK,
		"folk": FOUNDERS + [["soran_guard", 2, ["court_gate", 1.6, -2.6], 90], ["soran_guard", 0, ["court_gate", 1.6, 2.6], 90], ["soran_more", 1, ["mint_door", -2.0, 1.4], 160]]},
	"road": {"enter": [["bridge_far", -4, 2], -120], "hour": 16.4, "weather": "cloudy", "season": SPRING, "bounds": Rect2(-300, -20, 230, 230), "sound": ["wind", "stream"],
		"beasts": [["mule", ["bend", 4.0, -9.0], -140, true], ["mule", ["bend", 6.4, -11.6], -130, true], ["mule", ["bend", 2.0, -12.4], -150, true]],
		"people": {"semo": [["bend", 7.0, -8.0], 40], "ehmed": [["bend", 9.4, -9.6], -140]},
		"folk": []},
	"news": {"enter": [["home", -1.0, 2.0], -90], "hour": 18.0, "weather": "cloudy", "season": {"dryness": 0.4, "leaves": 1.0}, "bounds": TOWN, "lanes": true, "sound": ["wind"],
		"beasts": [["mule", ["serai", -5.0, 3.0], 70, true], ["dog", ["home", -3.0, 5.0], 160]],
		"people": {"emine": [["home", -1.4, -1.4], -90], "naze": [["bazaar", 1.4, 2.0], 200], "selim": [["yard", -2.6, -2.0], 90], "mela": [["mosque", 1.6, 0.4], 180], "guard": [["west_gate", 0.0, 2.2], -90, "Idle", "spear"]},
		"crowd_folk": STREET_FOLK,
		"folk": FOUNDERS},
	"village": {"enter": [["village_path", 0, 0], -120], "hour": 18.0, "weather": "cloudy", "season": {"dryness": 0.45, "leaves": 1.0, "scorch": 0.35}, "bounds": Rect2(-452, 330, 124, 124), "sound": ["wind"], "fires": [Vector2(-408, 383), Vector2(-380, 406)],
		"beasts": [["dog", ["village", 6.0, 3.0], 200]],
		"people": {"semo": [["village_spring", 0.6, 0.6], 120], "seve": [["house_6", 0.4, 0.4], 100], "xelef": [["village_spring", 3.0, 2.2], 90]},
		"folk": [["yazidi", 3, ["house_6", 1.8, -0.4], 90, "Fixing_Kneeling"], ["yazidi", 1, ["house_2", 0.6, 0.6], 200]]},
	"casting": {"enter": [["home", -1.0, 2.0], -90], "hour": 17.0, "weather": "cloudy", "season": LATE, "bounds": TOWN, "lanes": true, "horse": ["serai", 5, -4], "sound": ["wind"], "hearth": "furnace", "fires": [FURNACE],
		"beasts": [["mule", ["serai", -5.0, 3.0], 70, true], ["mule", ["serai", -6.0, 0.4], 100, true], ["dog", ["home", -3.0, 5.0], 160]],
		"people": {"emine": [["home", -1.4, -1.4], -90], "naze": [["home", -2.4, 1.0], 10], "selim": [["pit", 1.4, 2.0], -120], "ehmed": [["serai", 1.0, 1.0], 120], "mela": [["mosque", 1.6, 0.4], 180], "guard": [["west_gate", 0.0, 2.2], -90, "Idle", "spear"]},
		"crowd_folk": STREET_FOLK,
		"folk": FOUNDERS + [["soran_guard", 0, ["serai", 3.0, 2.0], 250], ["soran_guard", 2, ["serai", 4.0, 0.6], 280]]},
	"bridge": {"enter": [["west_bridge", 6, -3], -90], "hour": 18.4, "weather": "clear", "army": true, "season": DRY, "bounds": Rect2(-150, -60, 100, 110), "sound": ["wind", "stream"],
		"people": {"ehmed": [["west_bridge", 2.0, 1.0], -90], "guard": [["west_bridge", 5.0, -2.0], -90, "Idle", "spear"]},
		"folk": [["soran_guard", 0, Vector2(-81, -34), 180, "carry", Vector2(-84, -6)], ["soran_guard", 2, Vector2(-80, -40), 180]]},
	"siege": {"enter": [["home", -1.0, 2.0], -90], "hour": 11.0, "weather": "clear", "army": true, "bridge_down": true, "season": DRY, "bounds": TOWN, "lanes": true, "shells": 24.0, "sound": ["wind"],
		"beasts": [["mule", ["serai", -5.0, 3.0], 70], ["dog", ["home", -3.0, 5.0], 160]],
		"people": {"emine": [["home", -1.4, -1.4], -90], "naze": [["home", -2.4, 1.0], 10], "selim": [["anvil", 1.4, 1.0], -100], "ehmed": [["guns", 1.6, 0.6], -60], "mela": [["mosque", 1.6, 0.4], 180], "guard": [["west_gate", 0.0, 2.2], -90, "Idle", "spear"]},
		"crowd_folk": [["soran_more", 0, ["mosque", 3.2, 1.6], 240], ["soran", 0, ["mosque", 5.0, 1.8], 270], ["soran_more", 2, ["mosque", -2.6, 2.4], 200], ["soran_more", 3, ["bazaar", 1.0, 3.0], 90], ["soran_more", 1, ["bazaar", 2.2, 3.4], 270], ["soran_more", 2, ["serai", 5.0, 4.0], 120, "carry", Vector2(-24.0, 53.5), Vector2(-12.5, 53.0), Vector2(-7.5, 56.0), Vector2(0.5, 56.0), Vector2(3.0, 59.0), Vector2(19.0, 59.0), Vector2(23.0, 55.0)]],
		"folk": [["soran", 0, ["pit", 2.2, -1.4], -60], ["soran_guard", 0, ["west_gate", 2.0, 1.0], 270], ["soran_guard", 2, ["court_gate", 1.6, -2.6], 90]]},
	"raid": {"enter": [Vector2(-139, -72), 210], "hour": 23.4, "weather": "clear", "army": true, "bridge_down": true, "season": DRY, "bounds": Rect2(-200, -104, 84, 110), "sound": ["insects"], "fires": [["battery", -5.0, -7.0], ["battery", -6.0, 8.0]],
		"people": {"ehmed": [Vector2(-141, -70), 210]},
		"folk": []},
	"last": {"enter": [["south_gate", -3.0, -4.2], 20], "hour": 5.9, "weather": "clear", "army": true, "bridge_down": true, "season": DRY, "bounds": Rect2(-86, -140, 230, 420), "shells": 20.0, "sound": ["wind"], "fires": [["south_gate", -6, 1.0]],
		"things": [["arms_rack", ["south_gate", -4.4, 1.4], 90, 1.0]],
		"people": {"ehmed": [["south_gate", 0.2, 0.8], 0], "guard": [["south_gate", -2.4, -2.2], 0, "Idle", "spear"], "emine": [["home", -1.4, -1.4], -90], "naze": [["home", -2.4, 1.0], 10]},
		"folk": [["soran_guard", 0, ["south_gate", -3.4, -6.4], 20], ["soran_guard", 2, ["south_gate", -1.8, -5.4], 10], ["soran", 0, ["south_gate", -5.0, -9.4], 20]]},
	"emptied": {"enter": [["home", -1.0, 2.0], -90], "hour": 10.0, "weather": "cloudy", "taken": true, "army": true, "bridge_down": true, "season": LATE, "bounds": TOWN, "lanes": true, "sound": ["wind"],
		"beasts": [["dog", ["foundry", 2.0, 3.0], 160]],
		"people": {"emine": [["home", -1.4, -1.4], -90], "naze": [["home", -2.4, 1.0], 10], "ehmed": [["serai", 1.0, 1.0], 120], "selim": [["yard", -1.6, -2.0], -110]},
		"crowd_folk": [["soran_more", 1, ["bazaar", 1.0, 3.0], 90], ["soran_more", 0, ["mosque", 3.2, 1.6], 240]],
		"folk": [["nizam", 0, ["west_gate", 1.0, 2.4], 90], ["nizam", 1, ["west_gate", 1.0, -1.4], 90], ["nizam", 2, ["court_gate", 1.6, 2.6], 90], ["nizam", 3, ["court_gate", 1.6, -2.6], 90], ["nizam_officer", 0, ["court_gate", 4.6, 0.4], 100], ["soran_more", 2, ["bazaar", 0.0, 9.0], 180, "carry", Vector2(5.0, 31.2), Vector2(4.5, 25.2), Vector2(-10.0, 27.2), Vector2(-14.0, 26.2), Vector2(-17.5, 20.2)]]},
	"later": {"enter": [["foundry", 3.0, 3.0], -90], "hour": 9.4, "weather": "clear", "taken": true, "season": SPRING, "bounds": Rect2(-300, -400, 450, 680), "lanes": true, "horse": ["serai", 5, -4], "sound": ["birds"], "hero": ["soran", "0", "elder"],
		"things": [["seat", ["yard", -4.0, 2.0], 90, 1.0]],
		"beasts": [["mule", ["foundry", 1.4, -3.6], 30, true], ["mule", ["serai", -5.0, 3.0], 70, true], ["dog", ["home", -3.0, 5.0], 160], ["hen", ["yard", -2.0, 5.0], 20], ["hen", ["yard", -3.4, 6.0], 200]],
		"people": {"zere": [["yard", 1.0, -1.0], 60]},
		"crowd_folk": STREET_FOLK,
		"folk": [["soran_more", 3, ["yard", -7.0, 4.0], 60, "Fixing_Kneeling"], ["soran", 0, ["west_gate", 1.0, 2.4], 90]]},
}

const FILMS := {
	"opening": [
		{"card": "The Emir of Rawanduz", "over": "Spring 1831, in the mountains of Soran", "say": "", "time": 4.5},
		{"from": Vector3(-330, 150, 250), "to": Vector3(-290, 138, 200), "look": Vector3(0, 66, 20), "fov": 46.0, "time": 7.0, "say": "A town on the end of a rock, with a gorge on either side of it. The Mir who rules from here is making his land larger every year."},
		{"from": Vector3(4, 84, -86), "to": Vector3(-2, 80, -78), "look": Vector3(-30, 67, -44), "fov": 50.0, "time": 6.0, "say": "For that he needs guns. They are cast in this yard."},
	],
	"mules": [
		{"card": "", "over": "The same day", "say": "The charcoal comes up the gorge on mules. Today it is late, and Hoste Selîm sends two brothers to meet it.", "time": 5.0},
	],
	"march": [
		{"card": "", "over": "1832", "say": "In the spring the Mir's army crossed the Zab. It did not go against another army. It went against the Yazidi villages.", "time": 6.0},
		{"from": Vector3(66, 104, 96), "to": Vector3(60, 101, 104), "look": Vector3(12, 86, 147), "fov": 46.0, "time": 5.5, "say": "In Rawanduz they fire a gun for every place that is taken. Xidir knows each of them by its voice."},
	],
	"hills": [
		{"card": "", "over": "That night, two valleys away", "say": "He tells his mother where he is going, and she does not tell him to stay.", "time": 5.0},
		{"from": Vector3(-330, 76, 346), "to": Vector3(-338, 73, 352), "look": Vector3(-392, 57, 392), "fov": 48.0, "time": 5.5, "say": ""},
	],
	"counted": [
		{"card": "", "over": "1832 to 1834", "say": "What Xidir saw in one village happened in hundreds. Thousands of Yazidis were killed. Thousands more were driven to Rawanduz and sold, or made to give up their faith.", "time": 9.0},
		{"card": "", "over": "", "say": "Their leader, Ali Beg, was brought to the gorge below this town and killed there.", "time": 5.0},
	],
	"ottoman": [
		{"card": "", "over": "Summer 1836", "say": "The sultan in Istanbul will not have another ruler between him and these mountains.", "time": 5.0},
		{"from": Vector3(-140, 112, 60), "to": Vector3(-150, 108, 44), "look": Vector3(-268, 78, -70), "fov": 50.0, "time": 7.0, "say": "Reşid Mehmed Pasha comes with the new army. They stand in rows, all dressed alike. Nobody in Rawanduz has seen that before."},
	],
	"fallen_bridge": [
		{"from": Vector3(-70, 72, 40), "to": Vector3(-72, 70, 36), "look": Vector3(-100, 38, 6), "fov": 50.0, "time": 5.5, "say": "It was four tree trunks and some earth, and it was the only way to the plain."},
		{"card": "", "over": "The weeks after", "say": "Now they are safe from the pasha, and the pasha is safe from them.", "time": 4.0},
	],
	"raid": [
		{"card": "", "over": "A night without a moon", "say": "They go down by a rope below the old wall, over the stones in the river, and up the other side.", "time": 5.0},
		{"from": Vector3(-130, 82, -66), "to": Vector3(-134, 80, -60), "look": Vector3(-168, 67, -34), "fov": 46.0, "time": 5.5, "say": "Four guns look across the gorge at the town."},
	],
	"last": [
		{"card": "", "over": "The end of August", "say": "The spiked guns are drilled out in nine days. By then the army has found another way, through the gardens at the town's back.", "time": 6.0},
		{"from": Vector3(96, 118, 262), "to": Vector3(90, 114, 254), "look": Vector3(56, 94, 190), "fov": 48.0, "time": 5.0, "say": ""},
	],
	"surrender": [
		{"card": "", "over": "The next day", "say": "The gate has held. The Mir does not wait for the next morning.", "time": 4.5},
		{"from": Vector3(70, 98, 176), "to": Vector3(66, 97, 170), "look": Vector3(40, 88, 146), "fov": 40.0, "time": 7.0, "say": "Some say that he trusted the pasha's word. Some say that the mufti's ruling left him no one to fight with. He goes out, and is taken to Istanbul."},
		{"card": "", "over": "", "say": "The sultan received him with honour, and let him go home. He did not arrive.", "time": 5.0},
	],
	"years": [{"card": "", "over": "Thirty years later", "say": "There is a governor from Istanbul now. In the yard where the guns were cast, Xidir mends ploughs.", "time": 5.0}],
}

const CODEX := {
	"town": {"title": "Rawanduz on its rock", "kind": "documented", "text": "The town stood on the end of a spur between two deep gorges. A survey of 1888 describes a wooden bridge under its west side, a paved road cut in the cliff in bends, a gateway with loopholes over it, streets so narrow that a loaded mule filled them, and flat roofs of beams and earth."},
	"plan": {"title": "Where things stood", "kind": "invented", "text": "The sources name the Mir's citadel, his mint, his workshop for guns and a square fort on a hill to the north. They do not say where in the town each of them was. The plan in the game is made up, and the distances are shortened so that they can be walked."},
	"family": {"title": "Xidir's family", "kind": "invented", "text": "Xidir, Ehmed, Nazê, Dayê Emîne, Hoste Selîm, Mam Şemo and his family, and everyone else who speaks here, are made up."},
	"foundry": {"title": "The gun foundry", "kind": "documented", "text": "Mir Muhammad had cannon cast in Rawanduz. The master is remembered as Wasta Rajab. Two of the guns were still known in the town in the twentieth century, and one was fired in Ramadan at the hour of breaking the fast."},
	"bronze": {"title": "How a gun is cast", "kind": "documented", "text": "Bronze is melted in a furnace blown by bellows, and let run into a mould of clay that stands in a pit. The mould is broken, and the barrel is bored and smoothed. This is how guns were made in that time in many countries. How the work was divided in Rawanduz is not recorded."},
	"mint": {"title": "The Mir's own coins", "kind": "documented", "text": "Muhammad struck coins on which he is called the victorious emir Muhammad Bey. To have one's own name on money was to say that one ruled. The sultan understood it so."},
	"mir": {"title": "Mir Muhammad", "kind": "disputed", "text": "He took power in the years after 1810 and brought most of the country between the two Zab rivers and beyond under Soran. Some remember roads on which nobody was robbed. Others remember what it was to stand in his way. He killed members of his own family to rule. Both memories are true to the sources."},
	"roads": {"title": "Robbers on the roads", "kind": "invented", "text": "Travellers wrote that the Mir punished robbery very hard and that his roads were safe. The robbers in the gorge are made up, for the story. A road is safe until it is not."},
	"yazidis": {"title": "What was done to the Yazidis", "kind": "documented", "text": "In 1832 and the years after, the army of Soran attacked the Yazidis of Sheikhan and beyond. Villages were burnt, people were killed when they would not change their faith, and women and children were carried off. Their emir, Ali Beg, was killed. Yazidis count this among the genocides in their history."},
	"numbers": {"title": "How many", "kind": "disputed", "text": "More than three hundred villages are named as destroyed, and more than ten thousand people as taken captive to Rawanduz. Estimates of the dead lie far apart, and all of them are very high. The game shows one village, which is made up, and gives no number in play."},
	"christians": {"title": "Others who were attacked", "kind": "documented", "text": "The same campaigns struck Christian villages of the plain. Alqosh and the monastery of Rabban Hormizd were plundered in 1832 and many people there were killed."},
	"xidir_village": {"title": "Did anyone help", "kind": "invented", "text": "Xidir's night in the village is made up. Some Yazidis were hidden by neighbours, and many were not. It should not be read as the way it usually went."},
	"pasha": {"title": "The sultan's new army", "kind": "documented", "text": "Sultan Mahmud had destroyed the old Janissary corps in 1826 and built an army with drill, jackets and the red fez. Reşid Mehmed Pasha, once grand vizier, led part of it against the Kurdish emirates. He died of illness in Diyarbakir within months of the fall of Rawanduz."},
	"bridge": {"title": "The fight at the bridge", "kind": "invented", "text": "That a wooden bridge was the way in from the west is in the survey of 1888. The fight for it, the night at the battery and the fight at the garden gate are made up. The sources speak of the army's advance and of the surrender, and of little between them."},
	"fatwa": {"title": "The mufti's ruling", "kind": "disputed", "text": "It is told that the mufti of Rawanduz, Muhammad Khati, ruled that whoever fought the army of the caliph was an unbeliever, and that this broke the defence. Some historians doubt how much it decided, and whether he was free to say anything else."},
	"end": {"title": "The Mir's end", "kind": "disputed", "text": "Muhammad gave himself up in the summer of 1836 and was sent to Istanbul. He was received and allowed to return, and disappeared on the way home. That he was killed on the sultan's order is widely believed. Where he died is told in several ways."},
	"after": {"title": "After him", "kind": "documented", "text": "His brother Rasul ruled for some years more, under the governors of Baghdad. After him Rawanduz was governed by officials. The other emirates, Botan among them, ended in the same way within about ten years."},
	"clothes": {"title": "The clothes", "kind": "invented", "text": "Jackets, wide trousers, broad sashes and wound turbans follow what travellers drew in this country in the 1830s, and the blue jacket, white belts and red fez are those of the sultan's new army. Colours are a careful guess. The dress of the Yazidi villagers is kept plain, and waits for someone who knows better."},
}

const BEATS := [
	{"do": "film", "film": "opening", "state": "works"},
	{"do": "talk", "who": "emine", "at": "home", "text": "Speak with your mother at the door", "page": "family", "lines": [
		["Dayê Emîne", "Eat something. A furnace does not feed you, it only looks as if it did."],
		["Xidir", "They pour in two days. Nobody eats before a pour."],
		["Dayê Emîne", "Then take the bread for those who are too proud to be hungry. And if your brother is in that yard again with his sticks, tell him that he has a mother."]]},
	{"do": "fetch", "load": "bundle", "at": ["home", -1.8, 0.2], "to": ["yard", -1.6, -1.6], "prompt": "Take up the bread", "prompt_to": "Give Hoste Selîm the bread", "text": "Take the bread from the step", "text_to": "Carry the bread down the street to the foundry", "lines": [
		["Hoste Selîm", "From your mother? Then there are onions in it. God lengthen her days."],
		["Hoste Selîm", "That is Wasta Rajab by the pit. Do not speak to him. He is listening to the furnace. Go round once, and tell me what you see that is wrong."]]},
	{"do": "gather", "text": "Look at the work (%d of %d)", "page": "foundry", "marks": [
		{"id": "furnace", "at": ["furnace", 1.4, 1.6], "prompt": "Look into the furnace", "lines": [["Xidir", "Yellow. It has to be white before it runs."]]},
		{"id": "mould", "at": ["pit", 1.2, 0.8], "prompt": "Look at the mould in the pit", "page": "bronze", "lines": [["Xidir", "A gun is a hole first. You build the hole out of clay, with all the care you have, and then you fill it."]]},
		{"id": "borer", "at": ["borer", 1.2, 0.2], "prompt": "Feel the bore", "lines": [["Xidir", "There is a ridge in it, as long as my finger. A ball would find it."], ["Hoste Selîm", "Good. The one before you put his hand in and said that it was cold."]]},
		{"id": "guns", "at": ["guns", -1.0, 0.6], "prompt": "Read what is on the barrel", "lines": [["Xidir", "The Mir's name. It is longer than mine."]]}]},
	{"do": "gather", "text": "Buy what the foundry needs, and see the town (%d of %d)", "page": "town", "marks": [
		{"id": "saddler", "at": "saddler", "prompt": "Ask for leather for the bellows", "lines": [["Saddler", "For the Mir's foundry? Then I am paid at the feast. Which feast, nobody tells me."]]},
		{"id": "dyer", "at": "dyer", "prompt": "Look at the wool", "lines": [["Nazê", "Red from madder, yellow from the vine leaf. The blue comes from so far away that the merchant lowers his voice when he says it."]]},
		{"id": "mint", "at": "mint_door", "prompt": "Look in at the mint", "page": "mint", "lines": [["Mint worker", "One blow, one coin. His name on this side, and on the other side when and where. Do you know what the sultan's coins say? The same. Only with another name."]]},
		{"id": "mosque", "at": "mosque", "prompt": "Rest by the mosque", "lines": [["Mela Qadir", "You are the one who casts the big voices. Can you not cast one that says something?"]]}]},
	{"do": "talk", "who": "ehmed", "at": ["yard", 1.6, 2.4], "text": "Go back to the yard. Ehmed is waiting with two sticks", "lines": [
		["Ehmed", "There he is. Soot up to the ears. In a month I ride with the Mir's horsemen, and my own brother holds a stick like a ladle."],
		["Xidir", "Somebody has to make what you hide behind."],
		["Ehmed", "Then learn what it is for. My arm goes up, your shield goes up. If I hide behind mine, hold your blow back, and then let it go all at once."]]},
	{"do": "fight", "at": ["yard", 1.4, 2.0], "near": 6.0, "spar": true, "with": "stick", "text": "Cross sticks with Ehmed, and beat him", "fell": "Ehmed pulls you up by the sash. Again", "waves": [[["partner", ["yard", 1.6, 4.6], "", ["soran_guard", "1", ""]]]],
		"tips": ["Put the shield up as his arm falls. Hold a blow to break his guard"], "hides": ["ehmed"], "lines": [
		["Ehmed", "Enough. Enough! Do not tell mother which of us won."],
		["Hoste Selîm", "If you two have finished ploughing my yard: the charcoal should have been here at noon. Mam Şemo is never late. Go down to the gorge and meet him. Take real ones."]]},
	{"do": "film", "film": "mules", "state": "road"},
	{"do": "talk", "who": "semo", "at": ["bend", 6.0, -7.0], "text": "Follow the gorge road down to the mules", "lines": [
		["Mam Şemo", "Praise be. Stand where I can see you. No, do not look round. There are men in the rocks, down where the road bends."],
		["Ehmed", "On the Mir's road? They must be tired of having hands."],
		["Mam Şemo", "They have counted me since the ford. An old man and three mules. Now they will have to count again."]]},
	{"do": "fight", "at": ["bend", 0, 0], "near": 7.0, "page": "roads", "text": "Keep the robbers from the mules (%d of %d)", "fell": "Ehmed stands over you until you are up. They are still coming",
		"dress": "soran_more", "keep": {"at": ["bend", 4.4, -10.0], "near": 4.0, "time": 12.0, "warn": "They have a mule by the rope", "gone": "The mules are gone, and the winter's bread with them"},
		"friends": [["ehmed", ["bend", 2.0, -3.0]]], "between": 3.5, "tips": ["Watch the arm. It goes up before it falls", "One with a long gun. Do not stand still in front of him", "Strike the rider as he goes by"], "waves": [
		[["footman", Vector2(-198, 146), "", ["soran_more", "2", "bearded"]], ["footman", Vector2(-194, 138), "take", ["soran_more", "0", ""]], ["footman", Vector2(-203, 150), "", ["soran", "0", ""]]],
		[["hillman", Vector2(-206, 150), "", ["soran", "0", ""]], ["footman", Vector2(-198, 142), "take", ["soran_more", "2", ""]], ["footman", Vector2(-200, 149), "", ["soran_more", "0", "bearded"]]],
		[["rider", Vector2(-218, 156), "", ["soran_guard", "3", ""]], ["veteran", Vector2(-202, 147), "", ["soran_guard", "0", ""]], ["footman", Vector2(-196, 140), "take", ["soran_more", "2", ""]]]], "lines": [
		["Ehmed", "Run! Tell them whose road it is!"],
		["Mam Şemo", "Let them run. They have children too, somewhere. Are you hurt, founder?"],
		["Xidir", "Only surprised."]]},
	{"do": "lead", "who": ["semo", "ehmed"], "to": ["bridge_far", 1.0, 0.6], "near": 6.0, "text": "Bring Mam Şemo to the bridge", "lines": [
		["Mam Şemo", "I have brought charcoal over this bridge for twenty years. Some of your people will not drink from a cup after me. Your mother washes it and fills it again."],
		["Mam Şemo", "Come up to us when the mulberry is ripe. There is a spring under the tree. You will think that you have never drunk water before."],
		["Xidir", "I will come."]]},
	{"do": "film", "film": "march", "state": "news"},
	{"do": "talk", "who": "naze", "at": ["bazaar", 1.4, 2.0], "text": "Nazê has heard something in the bazaar", "page": "mir", "lines": [
		["Nazê", "They are selling things on the serai steps. Copper. Quilts. A child's shoes, Xidir. Nobody asks where it is from. Everybody knows where it is from."],
		["Xidir", "The Mir's soldiers are beyond the Zab. Mam Şemo's village is on this side."],
		["Nazê", "Soldiers, yes. But others have understood that nobody will punish them for it now. They went through the hills last night, and they said here, aloud, that they are going back tonight for the rest."]]},
	{"do": "talk", "who": "emine", "at": "home", "text": "Tell your mother", "lines": [
		["Dayê Emîne", "He drank from our cup."],
		["Xidir", "Ehmed is with the army. If he hears that I..."],
		["Dayê Emîne", "I have two sons. Tonight I would like to be proud of one. Your father's sabre is behind the quilts. Go by the river, not by the road."]]},
	{"do": "film", "film": "hills", "state": "village"},
	{"do": "talk", "who": "semo", "at": "village_spring", "text": "Find Mam Şemo at the spring", "lines": [
		["Mam Şemo", "You said that you would come. The mulberry is not ripe yet."],
		["Xidir", "Who is left?"],
		["Mam Şemo", "Those who hid. My daughter Sêvê, my grandson, two or three more. They do not come out for a voice that they do not know. Go to the doors and say my name. Say it softly."]]},
	{"do": "gather", "text": "Say his name at the doors (%d of %d)", "page": "yazidis", "marks": [
		{"id": "upper", "at": "house_2", "prompt": "Say Mam Şemo's name", "lines": [["A voice inside", "Who is with him?"], ["Xidir", "Xidir. From the foundry. I am alone."], ["A voice inside", "Then God help us. Then you are not many."]]},
		{"id": "cradle", "at": "cradle", "prompt": "Stop at the cradle", "lines": [["Xidir", "It is empty. It is still warm from the fire beside it, that is all. Only from the fire."]]},
		{"id": "lower", "at": "house_6", "prompt": "Say Mam Şemo's name", "lines": [["Sêvê", "I know you. You carried the sacks with my father. Is it your people who are coming up the path?"], ["Xidir", "Yes."], ["Sêvê", "And you stand on this side of the door."]]}]},
	{"do": "fight", "at": ["village", 0, 0], "near": 9.0, "text": "Keep the raiders from the house (%d of %d)", "fell": "Xelef drags you behind the trough. They are at the door",
		"dress": "soran_guard", "keep": {"at": ["house_6", 1.4, 0.0], "near": 3.6, "time": 11.0, "warn": "They are at Sêvê's door", "gone": "They have broken the door. Not this. Once more"},
		"friends": [["xelef", ["village", -3.0, 1.0]]], "between": 4.0, "tips": ["They speak your language. Hold the ground before the door", "", "Their leader strikes twice"], "waves": [
		[["footman", ["village", 20, -12], "take"], ["footman", ["village", 23, -14]]],
		[["rider", ["village", 27, -18]], ["footman", ["village", 20, -11], "take"], ["spearman", ["village", 22, -15]]],
		[["veteran", ["village", 20, -12]], ["hillman", ["village", 24, -15]], ["footman", ["village", 22, -10], "take"], ["footman", ["village", 24, -17]]]], "lines": [
		["Raider", "You are from the town! You are one of us! What are you doing?"],
		["Xidir", "I came to drink the water."],
		["Mam Şemo", "They will tell others. We have until it is light."]]},
	{"do": "lead", "who": ["semo", "seve", "xelef"], "to": ["village_path", 0, 0], "near": 7.0, "text": "Lead them out to the hill path", "page": "xidir_village", "lines": [
		["Sêvê", "There is a cave above the river that my mother knew. After that, the mountain. After that I do not know."],
		["Mam Şemo", "My house, my trees, my dead. All that, and I am still carrying the cup. Look. Here. Give it back to your mother."],
		["Xidir", "Mam Şemo, I made some of those guns."],
		["Mam Şemo", "Yes. I brought the charcoal."]]},
	{"do": "film", "film": "counted", "state": "casting"},
	{"do": "talk", "who": "ehmed", "at": ["serai", 1.0, 1.0], "text": "Ehmed is home. He is at the serai", "page": "numbers", "lines": [
		["Ehmed", "You have grown thin. Why does mother not look at me?"],
		["Xidir", "What did you do there?"],
		["Ehmed", "What I was told. What everybody did. We were told that they were not people of a book, and that it was allowed. I had a horse, and in front of me there was a wall with people behind it."],
		["Ehmed", "I am not going to tell you the rest. I am telling you that there is a rest."],
		["Xidir", "I was in Mam Şemo's village. I stood in front of a door."],
		["Ehmed", "Then one of us was somewhere where he can say so."]]},
	{"do": "talk", "who": "selim", "at": ["pit", 1.4, 1.6], "text": "They are ready to pour at the foundry", "lines": [
		["Hoste Selîm", "You are late. Do not tell me why. Half this yard has a reason today."],
		["Xidir", "What if I do not carry charcoal any more?"],
		["Hoste Selîm", "Then another will, and the ridge in the bore stays in it, and it bursts and kills the four who serve it. I have thought about it longer than you have. I have not found the end of it. Carry it or go home, but do not stand between the pit and the furnace."]]},
	{"do": "fetch", "load": "bundle", "at": ["charcoal", 1.0, 1.4], "to": ["furnace", 1.4, 1.4], "prompt": "Take up a sack of charcoal", "prompt_to": "Feed the furnace", "text": "Take charcoal from the heap", "text_to": "Feed the furnace", "lines": [
		["Xidir", "White. It is white."]]},
	{"do": "use", "at": ["pit", 0.8, 1.0], "prompt": "Break the plug, and let the bronze run", "text": "Let the bronze run into the mould", "page": "christians", "lines": [
		["Hoste Selîm", "Not a word now. Listen to it. If it sings, it is whole."],
		["Xidir", "It sings."],
		["Hoste Selîm", "Yes. That is the worst of it. It is good work."]]},
	{"do": "film", "film": "ottoman", "state": "bridge"},
	{"do": "talk", "who": "ehmed", "at": ["west_bridge", 2.0, 1.0], "text": "Go to Ehmed at the bridge", "page": "pasha", "lines": [
		["Ehmed", "Listen. They all put their feet down at the same time. How do you get so many men to do that?"],
		["Xidir", "How many can cross at once?"],
		["Ehmed", "Two, side by side. That is why we stand here. There is pitch on the planks in three places. While we hold them on the far half, somebody has to go out and light it."],
		["Xidir", "Somebody who is not afraid of fire."],
		["Ehmed", "I thought of you at once. Mind the thing on the end of their guns. They do not swing it, they push."]]},
	{"do": "fight", "at": ["west_bridge", -5.0, 0], "near": 5.0, "page": "bridge", "text": "Burn the bridge under them (%d of %d)", "fell": "Ehmed has you by the collar, off the planks. The bridge still stands",
		"dress": "nizam", "friends": [["ehmed", ["west_bridge", -3.0, 0.6]]], "between": 2.0, "within": 24.0, "tips": ["A bayonet is long. Turn it aside, or get past its point", "Set the pitch alight while Ehmed holds them", "They fire once, and then they come with the steel"],
		"burn": [{"id": "near", "at": Vector2(-94.5, 7.0), "prompt": "Light the pitch"}, {"id": "mid", "at": Vector2(-99.5, 5.0), "prompt": "Light the pitch"}, {"id": "far", "at": Vector2(-105.0, 7.0), "prompt": "Light the pitch"}], "waves": [
		[["bayonet", Vector2(-120, 8)], ["bayonet", Vector2(-124, 14)]],
		[["soldier", Vector2(-124, 20)], ["bayonet", Vector2(-118, 8)], ["bayonet", Vector2(-126, 24)]],
		[["grenadier", Vector2(-120, 8)], ["bayonet", Vector2(-125, 18)], ["soldier", Vector2(-128, 22)]]], "lines": [
		["Ehmed", "Off it. Off it! It is going!"],
		["Xidir", "I have crossed that bridge every day of my life."],
		["Ehmed", "Everybody has. That is what bridges are for, until one day they are for this."]]},
	{"do": "film", "film": "fallen_bridge", "state": "siege"},
	{"do": "gather", "text": "Hear what the town says (%d of %d)", "page": "fatwa", "marks": [
		{"id": "mosque", "at": ["mosque", 0.4, 1.4], "prompt": "Stand with those at the mosque", "lines": [["Mela Qadir", "It has been read out. Whoever lifts a sword against the caliph's army has left the faith, and his wife is no longer his wife."], ["Xidir", "Who says so?"], ["Mela Qadir", "Our own mufti. Some say that he has been frightened, and some that he has been paid. And some have waited for years for anyone at all to say stop."]]},
		{"id": "bazaar", "at": ["bazaar", 0.4, 2.6], "prompt": "Listen in the bazaar", "lines": [["Dyer", "When he took other people's towns, we lit lamps. I lit one too. I am only saying who lit lamps."]]},
		{"id": "gate", "at": ["west_gate", 0.0, 1.2], "prompt": "Ask the guard", "lines": [["Gate guard", "Last night eleven of us stood here. Tonight, four. They did not run. They went home, and shut the door, and are praying."]]},
		{"id": "home", "at": "home", "prompt": "Look in at home", "lines": [["Dayê Emîne", "I have flour for nine days, if your brother eats like a guest. Will it be over in nine days?"], ["Xidir", "Something will."]]}]},
	{"do": "talk", "who": "ehmed", "at": ["guns", 1.6, 0.6], "text": "Find Ehmed in the foundry yard", "lines": [
		["Ehmed", "They have put four guns on the edge over there. In two days they will have the range, and then they will take this town apart from the top. Can you make a gun be silent?"],
		["Xidir", "A nail in the touch-hole. A hard one, with teeth, broken off short. It takes a week to drill it out again."],
		["Ehmed", "You know that very quickly."],
		["Xidir", "I have thought about it since the village."]]},
	{"do": "use", "at": ["anvil", 0.8, 0.8], "prompt": "Forge the spikes", "text": "Forge four spikes at the anvil", "lines": [
		["Hoste Selîm", "Not so soft. Quench it again. If it bends, you have crossed the river for nothing."],
		["Hoste Selîm", "Four. All my life I have made them speak. Go on, take them. I have not seen you."]]},
	{"do": "film", "film": "raid", "state": "raid"},
	{"do": "talk", "who": "ehmed", "at": Vector2(-141, -70), "text": "Stay close to Ehmed", "lines": [
		["Ehmed", "Two at the fires, the rest are in the tents. They sleep in rows too."],
		["Xidir", "I need ten breaths at every gun."],
		["Ehmed", "You will have five. When the drum starts, do not stop to be careful."]]},
	{"do": "fight", "at": ["battery", 4.0, -10.0], "near": 9.0, "text": "Drive a spike into each gun (%d of %d)", "fell": "Ehmed pulls you behind the baskets. The guns can still speak",
		"dress": "nizam", "friends": [["ehmed", ["battery", 6.0, -14.0]], [["soran_guard", "2", ""], ["battery", 8.0, -13.0]]], "between": 2.0, "within": 26.0, "tips": ["Spike the guns while the others hold them off", "The drum. More are coming from the camp", ""],
		"burn": [{"id": "one", "at": Vector2(-167.4, -43.0), "prompt": "Spike the gun", "how": "spike"}, {"id": "two", "at": Vector2(-167.4, -37.0), "prompt": "Spike the gun", "how": "spike"}, {"id": "three", "at": Vector2(-167.4, -31.0), "prompt": "Spike the gun", "how": "spike"}, {"id": "four", "at": Vector2(-167.4, -25.0), "prompt": "Spike the gun", "how": "spike"}], "waves": [
		[["bayonet", Vector2(-172, -38)], ["bayonet", Vector2(-173, -27)]],
		[["bayonet", Vector2(-184, -36)], ["soldier", Vector2(-186, -30)], ["bayonet", Vector2(-184, -26)], ["bayonet", Vector2(-187, -33)]],
		[["grenadier", Vector2(-184, -34)], ["grenadier", Vector2(-186, -28)], ["soldier", Vector2(-187, -40)]]], "lines": [
		["Ehmed", "Is that all four?"],
		["Xidir", "All four. One of them was ours. I knew the bore."]]},
	{"do": "reach", "at": Vector2(-138, -84), "near": 6.0, "text": "Back to the rope before the camp is awake", "lines": [
		["Ehmed", "You did that without killing anyone who was asleep. I noticed. I notice such things now."]]},
	{"do": "film", "film": "last", "state": "last"},
	{"do": "talk", "who": "ehmed", "at": ["south_gate", 0.2, 0.8], "text": "Go to Ehmed at the garden gate", "lines": [
		["Ehmed", "They are in the gardens. This gate was built to keep out goats."],
		["Xidir", "How many are we?"],
		["Ehmed", "You, me, and those who could not sleep. Up at the court they are talking. If the pasha gets in while they talk, there is nothing to talk about, and you have seen what an army does in a town that was taken."],
		["Ehmed", "I have seen it from the other side. That is why I am standing in this gate. Not for him."]]},
	{"do": "fight", "at": ["south_gate", 3.0, 14.0], "near": 7.0, "text": "Hold the garden gate (%d of %d)", "fell": "Somebody drags you in under the arch. Get up, the gate is open",
		"dress": "nizam", "keep": {"at": ["south_gate", 2.0, 5.6], "near": 4.2, "time": 22.0, "warn": "They are at the gate", "gone": "They are inside. They must be thrown out again"},
		"friends": [["ehmed", ["south_gate", 0.0, 12.0]], [["soran_guard", "0", ""], ["south_gate", 6.0, 11.0]]], "between": 4.0, "tips": ["", "Two of them load. Do not give them a straight line", "", "Their officer. He holds a blow back to draw your shield"], "waves": [
		[["bayonet", ["south_gate", 8, 40]], ["bayonet", ["south_gate", 4, 41], "take"], ["bayonet", ["south_gate", 14, 40]]],
		[["soldier", ["south_gate", 14, 44]], ["soldier", ["south_gate", 4, 44]], ["grenadier", ["south_gate", 9, 40]], ["bayonet", ["south_gate", 11, 42], "take"]],
		[["grenadier", ["south_gate", 7, 41]], ["bayonet", ["south_gate", 12, 41]], ["bayonet", ["south_gate", 4, 43], "take"], ["soldier", ["south_gate", 10, 45]]],
		[["officer", ["south_gate", 9, 40], "", ["nizam_officer", "1", ""]], ["bayonet", ["south_gate", 13, 42]]]], "lines": [
		["Ehmed", "Listen. The drum has stopped."],
		["Gate guard", "They are going back through the trees. By God, they are going back."],
		["Ehmed", "Xidir. If somebody asks what I did in my life, tell them about this gate. And then tell them the other thing too."]]},
	{"do": "film", "film": "surrender", "state": "emptied"},
	{"do": "gather", "text": "See what is left in the foundry (%d of %d)", "page": "end", "marks": [
		{"id": "furnace", "at": ["furnace", 1.4, 1.6], "prompt": "Touch the furnace", "lines": [["Xidir", "Cold. I have never touched it before. I did not know that it was rough."]]},
		{"id": "pit", "at": ["pit", 1.2, 0.8], "prompt": "Look into the pit", "lines": [["Xidir", "Rain water, and a frog."]]},
		{"id": "guns", "at": ["guns", -1.0, 0.6], "prompt": "Look where the guns stood", "lines": [["Hoste Selîm", "They threw two into the gorge, because they were too heavy to carry. You could hear them all the way down."], ["Xidir", "Did they sing?"], ["Hoste Selîm", "No."]]}]},
	{"do": "talk", "who": "ehmed", "at": ["serai", 1.0, 1.0], "text": "Ehmed is loading a mule at the serai", "page": "after", "lines": [
		["Ehmed", "The Mir's brother will sit in the court for as long as they let him. There is nothing here that I know how to do."],
		["Xidir", "Where are you going?"],
		["Ehmed", "Into the hills. I heard that some of Mam Şemo's people are living above the river. They need a roof before the snow. Perhaps they will throw stones at me."],
		["Xidir", "Perhaps."],
		["Ehmed", "Then I will at least have brought stones."]]},
	{"do": "talk", "who": "emine", "at": "home", "text": "Go home", "lines": [
		["Dayê Emîne", "He took the cup with him. I gave it to him. He asked how he should say it, and I said: say nothing, fill it first."],
		["Dayê Emîne", "Come in. It is only us. Tomorrow you will find something to mend."]]},
	{"do": "film", "film": "years", "state": "later"},
	{"do": "talk", "who": "zere", "at": ["yard", 1.0, -1.0], "text": "A young woman has come into the yard with a mule", "page": "clothes", "lines": [
		["Zerê", "I am looking for Xidir, who was a founder. My grandmother was called Sêvê. She said that he once stood in front of a door."],
		["Xidir", "Once. Yes. Is she alive?"],
		["Zerê", "She died in the spring, in her own bed. She sent you this. It is only a cup."],
		{"speaker": "Zerê", "text": "She always wanted to ask you one thing. Did you know what the guns were for, when you made them?", "choices": [
			{"id": "knew", "text": "I knew, and I made them", "then": [["Xidir", "I was proud of them. I knew, the way you know something that you do not look at. I have looked at it since."], ["Zerê", "She said that you would say that. She said that then I could give you the cup."]]},
			{"id": "late", "text": "Not until I saw the village", "then": [["Xidir", "I thought that a gun was a piece of work. Then I saw a cradle beside a burnt wall."], ["Zerê", "She said it was my mother's. The cradle. We still have it."]]},
			{"id": "door", "text": "One door does not weigh it up", "then": [["Xidir", "I stood in front of one door. There were so many doors. Do not let anybody tell it as if mine had been the usual one."], ["Zerê", "We do not. We tell all of it. Yours is in it too, near the end."]]}]}]},
	{"do": "use", "at": ["pit", 0.8, 1.0], "prompt": "Fill the cup from the rain water", "text": "The pit is full of clear water", "lines": [
		["Xidir", "Sit down. It is a long way back to the hills, and it is hot. Drink first."],
		["Zerê", "After you."]]},
]


static func make() -> HistoryChapter:
	var c := HistoryChapter.new()
	c.id = "rawanduz"
	c.number = 3
	c.title = "The Emir of Rawanduz"
	c.era = "1831 to 1836"
	c.place = "Rawanduz, Kurdistan Region of Iraq today"
	c.summary = "A young founder casts guns for an emir, sees what they are used for, and has to choose which doors to stand in front of."
	c.sources = [
		["Captain Maunsell's survey of the country round Rawanduz (1888)", "Qatar Digital Library, qdl.qa"],
		["Muhammad Pasha of Rawanduz, with the works of Ates, Eppel, Jwaideh and Nebez it rests on", "wikipedia.org"],
		["The campaigns of Soran against the Yazidis, with Badger, Layard and Ali (2019)", "wikipedia.org"],
		["On Wasta Rajab and the cannon of Rawanduz", "kurdistan24.net"],
	]
	c.verification = "Built from the sources named here. No historian and nobody from the Yazidi community has read it yet."
	c.real_people = ["Mir Muhammad", "Muhammad Pasha", "The Mir", "Mîrê Kor", "Reşid Mehmed Pasha", "The pasha", "Wasta Rajab", "Muhammad Khati", "Mela Khati", "The mufti", "Ali Beg", "Rasul", "Sultan Mahmud", "The sultan"] as Array[String]
	c.characters = CAST
	c.hero = "xidir"
	c.army = "nizam"
	c.states = STATES
	c.opens = "works"
	c.aftermath = "later"
	c.films = FILMS
	c.beats = BEATS
	c.codex = CODEX
	c.land = "res://world/history/rawanduz_place.gd"
	return c

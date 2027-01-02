class_name DimdimChapter
extends RefCounted
## Chapter 2 of the anthology: the siege of Dimdim, lived by a young man who
## carries water and has to learn to fight. Everyone who speaks is invented. The Khan, the shah and his vizier
## are spoken of, and never speak. What the sources say, where they disagree
## and what was made up is told page by page in the archive (`CODEX`).
##
## Places: a name is a spot of DimdimFort or DimdimCountry, [name, east,
## south] is beside one, a Vector2 is a point on the land.

const CAST := {
	"hesen": {"name": "Hesen", "looks": ["dimdim", "2", "young"]},
	"xezal": {"name": "Dayê Xezal", "looks": ["dimdim", "1", ""]},
	"gule": {"name": "Gulê", "looks": ["dimdim", "3", ""]},
	"sileman": {"name": "Apê Silêman", "looks": ["dimdim", "0", ""]},
	"temo": {"name": "Dengbêj Temo", "looks": ["dimdim", "0", "adult"]},
	"mirza": {"name": "Hoste Mîrza", "looks": ["dimdim_guard", "1", ""]},
	"guard": {"name": "Gate guard", "looks": ["dimdim_guard", "0", ""]},
	"zerin": {"name": "Zerîn", "looks": ["dimdim", "1", ""]},
	"cemil": {"name": "Cemîl", "looks": ["dimdim", "2", ""]},
	"heyder": {"name": "Heyder", "looks": ["dimdim_guard", "2", ""]},
	"singer": {"name": "The singer", "looks": ["dimdim", "0", "adult"]},
	"listener": {"name": "A listener", "looks": ["dimdim", "3", ""]},
}

const SIEGE := Rect2(-188, -46, 398, 96)       ## the castle, the cistern and the ridge before the east gate
const CUT_OFF := Rect2(-126, -46, 336, 96)     ## once the cistern is lost

const STATES := {
	"autumn": {"hour": 7.4, "weather": "clear", "season": {"dryness": 0.55, "turn": 0.45, "leaves": 1.0},
		"flock": ["fold", 8, 4], "horse": ["square", 9, 5], "hearth": "oven", "sound": ["birds", "insects"],
		"beasts": [["mule", ["threshing", 6.0, -2.4], 70, true], ["dog", ["fold", 4.6, 5.2], 160], ["hen", ["oven", 3.4, 1.0], 20], ["hen", ["oven", 4.6, 2.6], 200], ["hen", ["oven", -2.2, 2.4], 90], ["hen", ["oven", 5.4, 0.2], 310], ["hen", ["loom", 3.0, 2.0], 140], ["mule", ["stores", 6.6, -2.0], 200, true]],
		"people": {"xezal": [["oven", 1.3, 0.6], -110], "gule": [["spring", 2.2, 1.6], 200, "Idle", "water_jar"], "sileman": [["buzluk_door", 1.6, 1.0], 180], "guard": [["south_gate", 3.0, 2.0], 0, "Idle", "spear"], "temo": [["mosque", 4, 3], 180], "mirza": [["pool", 3, 3], -90], "heyder": [Vector2(43, 13), 180]},
		"crowd_folk": [["dimdim_more", 0, ["spring", 5.2, 7.4], 200], ["dimdim_more", 1, ["spring", 4.2, 8.4], 60], ["dimdim_more", 2, ["spring", -9.0, 9.0], 100, "carry", ["spring", 14.0, 13.0]], ["dimdim_more", 3, ["oven", -1.6, -0.6], 60, "Fixing_Kneeling"], ["dimdim_more", 1, ["loom", -3.4, 3.0], 120, "Fixing_Kneeling"], ["dimdim_more", 0, ["threshing", 1.4, -2.6], 10, "Fixing_Kneeling"], ["dimdim_more", 2, ["square", -6.0, 4.0], 40], ["dimdim", 0, ["square", -5.0, 4.8], 230], ["dimdim_more", 3, ["spring", 12.0, 3.0], -90, "walk", ["spring", -14.0, 16.0]], ["dimdim_more", 0, ["stores", -2, -3], 150, "carry", Vector2(101.0, 16.8), Vector2(96.0, 15.3), Vector2(91.5, 12.3), Vector2(73.0, 8.8), Vector2(68.5, 12.3), Vector2(61.5, 11.3), Vector2(56.5, 9.8), Vector2(47.5, 12.8)], ["dimdim_more", 2, ["mosque", -4.0, 5.8], 280]],
		"folk": [["dimdim", 0, ["threshing", 4, 2], 200], ["dimdim", 2, ["threshing", -3, 3], 90, "carry"], ["dimdim", 3, ["loom", 1.0, 1.2], 0], ["dimdim", 2, ["fold", -3, 2], 40, "walk", Vector2(173.0, 336.0), Vector2(180.0, 330.5), Vector2(179.5, 329.0)],
			["dimdim_guard", 3, ["south_gate", -3.2, 1.6], 0], ["dimdim", 1, ["pool", 2.0, 6.4], 200], ["dimdim", 0, ["mosque", -5, 5], 90, "walk", Vector2(62.5, -8.2), Vector2(59.0, -4.2), Vector2(56.5, -4.7)], ["dimdim_guard", 2, ["wall_top", 0, 0], 0], ["dimdim", 3, ["home", 3, 1], 150]]},
	"climb": {"enter": [["square", 4, -6], 60], "hour": 15.6, "weather": "cloudy", "army": true, "season": {"dryness": 0.6, "turn": 0.7, "leaves": 0.9}, "bounds": Rect2(-150, 60, 460, 350), "sound": ["wind"],
		"beasts": [["mule", ["square", 9.0, -9.0], -60, true], ["mule", Vector2(96, 316), -120, true], ["dog", ["square", -5.0, -8.0], 60]],
		"people": {"xezal": [["oven", 1.3, 0.6], -110], "gule": [["oven", 2.6, 1.8], -90], "heyder": [Vector2(152, 339), 80]},
		"crowd_folk": [["dimdim_more", 0, Vector2(105, 321), -120, "carry", Vector2(62, 292)], ["dimdim_more", 1, Vector2(98, 316), -120, "carry", Vector2(45, 288)], ["dimdim_more", 3, Vector2(76, 302), -110, "walk", Vector2(11, 280)], ["dimdim_more", 2, Vector2(53, 290), -100, "carry", Vector2(-15, 274)]],
		"folk": [["dimdim", 1, Vector2(110, 325), -120, "walk", Vector2(69, 297)], ["dimdim", 0, Vector2(91, 311), -120, "carry", Vector2(36, 286)], ["dimdim", 2, Vector2(28, 284), -100, "carry", Vector2(-40, 268)], ["dimdim_guard", 3, Vector2(154, 344), 80]]},
	"gates": {"crowd": true, "enter": [["south_gate", -4, -16], 0], "hour": 17.2, "weather": "cloudy", "season": {"dryness": 0.6, "turn": 0.7, "leaves": 0.9}, "bounds": Rect2(-188, -46, 352, 110), "horse": ["stable", 0, -4],
		"sound": ["wind"],
		"beasts": [["mule", ["stores", 6.6, -2.0], 200, true], ["mule", ["stores", 8.6, -3.2], 230, true], ["dog", ["mosque", -7.6, 5.2], 60], ["hen", ["home", 4.0, 3.0], 30], ["hen", ["home", 5.0, 4.2], 190], ["hen", ["home", -3.4, 3.6], 100]],
		"people": {"xezal": [["home", 1.4, 1.2], 0], "gule": [["home", -1.6, 1.6], 20], "guard": [["south_gate", 3.0, -5.0], 0], "sileman": [["buzluk_door", 1.6, 1.0], 180], "temo": [["mosque", 4, 3], 180], "mirza": [["wall_top", 1.4, 0.4], 0]},
		"crowd_folk": [["dimdim_more", 3, ["pool", 4.6, 3.4], -120], ["dimdim_more", 0, ["pool", 5.4, 2.6], 60], ["dimdim_more", 2, ["south_gate", -1.4, -8.0], 180, "carry", ["pool", 7.0, 8.0]], ["dimdim_more", 1, ["pool", 6.4, -7.6], 30, "Fixing_Kneeling"], ["dimdim_more", 1, ["mosque", 2.6, 6.8], 120, "carry", Vector2(104.6, 2.6), Vector2(106.1, 12.6)], ["dimdim_more", 3, ["stores", -5.0, -3.4], 100], ["dimdim_more", 2, ["pool", -1.0, 10.0], 20], ["dimdim", 3, ["pool", -2.0, 10.6], 100], ["dimdim_more", 0, ["mosque", -7.0, 3.0], 60], ["dimdim_more", 1, ["home", 5.8, 3.4], -40, "Fixing_Kneeling"]],
		"folk": [["lords", 0, "lords_roof", -90], ["dimdim", 1, ["pool", 2.0, 6.4], 200], ["dimdim", 0, ["pool", -3, 5], 160], ["dimdim", 3, ["stores", -4, -1], 180], ["dimdim", 2, ["stores", 3, -2], 200, "walk", Vector2(101.5, 9.3), Vector2(72.5, 7.3), Vector2(60.5, -2.7), Vector2(48.0, -7.2), Vector2(32.5, -10.2)], ["dimdim_guard", 3, ["south_gate", -3.2, -4], 0], ["dimdim_guard", 0, ["wall_top", -5, 0], 0],
			["dimdim", 1, ["mosque", -6, 4], 90], ["dimdim", 2, ["mosque", 8, 6], 220], ["dimdim_guard", 1, ["east_gate", -5, 3], 90]]},
	"siege": {"crowd": true, "enter": [["mosque", 0, 6], 90], "hour": 10.5, "weather": "cloudy", "army": true, "ruined": true, "season": {"dryness": 0.7, "turn": 0.3, "leaves": 0.35, "scorch": 0.5}, "bounds": SIEGE, "shells": 15.0, "sound": ["wind"],
		"things": [["arms_rack", ["east_gate", -5.0, -9.6], -90, 1.0]], "beasts": [["mule", ["camp", 9.0, 2.0], 40, true], ["mule", ["camp", 11.0, 4.6], 80, true]],
		"people": {"xezal": [["home", 1.4, 1.2], 0], "gule": [["pool", 2.4, 2.2], -90], "mirza": [["east_gate", -7, -5], 90], "sileman": [["buzluk_door", 1.6, 1.0], 180], "guard": [["wall_top", 1.4, 0.3], 0], "temo": [["mosque", 4, 3], 180]},
		"crowd_folk": [["dimdim_more", 2, ["east_gate", -11, 0.6], 90, "carry", Vector2(104.5, -0.9), Vector2(99.5, -3.9), Vector2(93.0, -5.4)], ["dimdim_more", 0, ["pool", 4.6, 3.6], -120], ["dimdim_more", 3, ["pool", 5.4, 2.8], 60], ["dimdim_more", 1, ["pool", 6.4, -7.6], 30, "Fixing_Kneeling"], ["dimdim_guard", 1, ["east_gate", -5.6, -4.4], 60], ["dimdim_more", 0, ["stores", -5.0, -3.0], 60, "Fixing_Kneeling"], ["dimdim_more", 3, ["home", 6.6, 3.0], 20], ["dimdim_more", 1, ["home", 5.8, 3.6], 200]],
		"folk": [["lords", 0, "lords_roof", 90], ["lords", 1, ["pavilion", -3.0, 2.2], -80], ["dimdim_guard", 3, ["wall_top", -6, 0], 0], ["dimdim_guard", 2, ["east_gate", -4, 5], 90], ["dimdim_guard", 0, ["east_gate", -9, 7], 90], ["dimdim", 1, ["mosque", -6, 4], 90], ["dimdim", 3, ["home", 5, 2], 200], ["dimdim", 0, ["stores", -3, -1], 180]]},
	"winter": {"crowd": true, "enter": [["home", 0, 4], 90], "hour": 9.0, "weather": "snow", "snow": 1.0, "army": true, "ruined": true, "season": {"dryness": 0.8, "dormant": 1.0, "leaves": 0.0, "snow": 1.0}, "bounds": SIEGE, "shells": 19.0, "heard": [["spade_earth", ["east_gate", -16, 16], 1.7, -13.0, 0.62], ["spade_earth", Vector2(97, 76), 2.3, -4.0, 0.8]], "sound": ["wind"], "fires": [["pool", 5, -2], ["mosque", -7, 7]],
		"things": [["arms_rack", ["east_gate", -5.0, -9.6], -90, 1.0], ["stone_heap", ["wall_top", -1.6, 0.2], 20, 0.8], ["wicker_screen", Vector2(91, 73), 0, 1.0], ["wicker_screen", Vector2(97, 74), 8, 1.0], ["wicker_screen", Vector2(103, 75), -10, 1.0]],
		"beasts": [["mule", ["camp", 9.0, 2.0], 40, true], ["mule", ["camp", 11.0, 4.6], 80, true]],
		"people": {"xezal": [["home", 1.4, 1.2], 0], "gule": [["home", -1.6, 1.8], 30], "mirza": [["east_gate", -8, -3], 90], "sileman": [["buzluk_door", 1.6, 1.0], 180], "guard": [["wall_top", 2.6, 0.3], 0], "temo": [["mosque", 4, 3], 180], "heyder": [["wall_top", -4.0, 0.3], 0]},
		"crowd_folk": [["dimdim_more", 3, ["pool", 3.4, -1.0], 90], ["dimdim_more", 0, ["mosque", -8.0, 8.4], 70], ["dimdim_more", 2, ["stores", -4.0, -3.0], 200, "carry", Vector2(103.5, 1.3), Vector2(90.5, -5.7)], ["dimdim_more", 1, ["mosque", -6.2, 5.8], 10], ["dimdim_more", 0, ["home", 6.4, 3.4], -60], ["dimdim_guard", 0, ["east_gate", -5.6, 2.6], 90]],
		"folk": [["lords", 0, "lords_roof", 90], ["lords", 1, ["pavilion", -3.0, 2.2], -80], ["dimdim", 1, ["pool", 6.2, -3.2], -60], ["dimdim", 0, ["pool", 4.0, -3.4], 40], ["dimdim", 2, ["pool", 6.0, -0.6], -120], ["dimdim_guard", 2, ["east_gate", -4, 5], 90], ["dimdim", 3, ["mosque", -8.4, 6.2], 90], ["dimdim", 0, ["mosque", -5.6, 7.8], -90]]},
	"raid": {"enter": [["east_gate", -6, 0], 90], "hour": 6.3, "weather": "cloudy", "snow": 1.0, "army": true, "ruined": true, "season": {"dryness": 0.8, "dormant": 1.0, "leaves": 0.0, "snow": 1.0}, "bounds": Rect2(60, -40, 183, 80), "sound": ["wind"], "fires": [["east_gate", -12, 7]],
		"things": [["arms_rack", ["east_gate", -5.0, -9.6], -90, 1.0], ["wicker_screen", Vector2(221, 3), -90, 1.0], ["wicker_screen", Vector2(221, 5.6), -84, 1.0], ["wicker_screen", Vector2(229, -5), -90, 1.0], ["wicker_screen", Vector2(229, -7.6), -98, 1.0], ["wicker_screen", Vector2(236, 4), -90, 1.0], ["wicker_screen", Vector2(236, 6.6), -80, 1.0]],
		"people": {"mirza": [["east_gate", -8, -3], 90], "heyder": [["east_gate", -3, 1.6], 90]},
		"folk": [["dimdim_guard", 2, ["east_gate", -4, 5], 90], ["dimdim_guard", 0, ["east_gate", -5.4, -1.6], 90]]},
	"smoke": {"crowd": true, "enter": [["inner_gate", 9, 2], -90], "hour": 11.0, "weather": "cloudy", "snow": 0.25, "army": true, "ruined": true, "season": {"dryness": 0.6, "dormant": 0.8, "leaves": 0.05, "snow": 0.25}, "bounds": SIEGE, "smoke": "suluk", "sound": ["wind"],
		"people": {"xezal": [["home", 1.4, 1.2], 0], "guard": [["west_gate", 4, 3], -90], "zerin": [["suluk", 1.0, 1.2], 90], "cemil": [["suluk", 0.2, -1.4], 60], "heyder": [["suluk", 1.6, -0.4], 90], "gule": [["home", -1.6, 1.8], 30], "sileman": [["buzluk_door", 1.6, 1.0], 180], "temo": [["mosque", 4, 3], 180], "mirza": [["inner_gate", -6, 4], -90]},
		"crowd_folk": [["dimdim_more", 0, ["west_gate", 6.4, 5.0], -110], ["dimdim_more", 3, ["west_gate", 7.6, 5.8], -100], ["dimdim_more", 2, ["inner_gate", -12.0, 1.0], -90, "carry", ["west_gate", 12.0, 2.6]], ["dimdim_more", 1, ["pool", 5.4, 2.8], 60]],
		"folk": [["dimdim_guard", 3, ["west_gate", 5, -4], -90], ["dimdim_guard", 0, ["west_gate", 8, 1], -90]]},
	"rain": {"crowd": true, "enter": [["home", 0, 4], 180], "hour": 14.0, "weather": "rain", "army": true, "ruined": true, "lost": true, "season": {"dryness": 0.1, "dormant": 0.0, "leaves": 0.8}, "bounds": CUT_OFF, "shells": 26.0, "sound": ["rain"],
		"things": [["big_jar", ["home", 2.6, 2.4], 0, 1.0], ["big_jar", ["pool", 2.0, -4.0], 40, 1.0], ["big_jar", ["mosque", 5.6, 1.4], 80, 1.0], ["basin", ["stores", -2.6, -1.4], 0, 1.4]],
		"people": {"xezal": [["home", 1.4, 1.2], 0], "gule": [["home", -1.6, 1.8], 30], "temo": [["mosque", 1.2, 0.8], 180], "mirza": [["east_gate", -8, -3], 90], "sileman": [["buzluk_door", 1.6, 1.0], 180], "guard": [["south_gate", 3, -5], 0]},
		"crowd_folk": [["dimdim_more", 1, ["pool", 3.4, 3.0], -90], ["dimdim_more", 0, ["pool", 2.6, -1.4], -90], ["dimdim_more", 3, ["mosque", 4.0, 3.2], 60], ["dimdim_more", 2, ["stores", -6.0, -3.0], 150, "carry", Vector2(103.0, 16.8), Vector2(96.0, 15.3), Vector2(91.0, 12.3), Vector2(73.0, 8.8), Vector2(67.5, 12.3), Vector2(54.0, 9.8), Vector2(46.5, 11.8)], ["dimdim", 3, ["pool", 3.0, 0.6], -90]],
		"folk": [["dimdim_guard", 2, ["east_gate", -4, 5], 90], ["dimdim", 1, ["pool", 2.0, 6.4], 200], ["dimdim", 2, ["stores", -4, -2], 170]]},
	"last_night": {"crowd": true, "enter": [["east_gate", -14, 1], 90], "hour": 21.6, "weather": "clear", "army": true, "ruined": true, "fallen": true, "lost": true, "season": {"dryness": 0.7, "leaves": 1.0}, "bounds": Rect2(-126, -46, 336, 130), "shells": 9.0, "fires": [["stores", -8, -3], ["east_gate", -22, 9], ["east_gate", 13, -7.5], Vector2(194, 8.5), Vector2(202, -3.5)], "sound": ["insects"],
		"people": {"xezal": [["home", 1.4, 1.2], 0], "gule": [["home", -1.6, 1.8], 30], "temo": [["south_gate", 2.4, -6], 0], "guard": [["south_gate", 3.4, -1.6], 0], "mirza": [["east_gate", -9, -5], 90], "heyder": [["east_gate", -3, 2], 90]},
		"crowd_folk": [["dimdim_more", 0, ["stores", -5.8, -4.8], 230], ["dimdim_more", 3, ["stores", -6.6, -2.2], 210], ["dimdim_more", 2, ["pool", 5.0, 9.0], 90, "walk", Vector2(82.9, -3.5), Vector2(83.4, -3.5)], ["dimdim_more", 1, ["mosque", 1.4, 3.0], 180], ["dimdim_guard", 1, ["south_gate", -3.0, -3.0], 0]],
		"folk": [["dimdim_guard", 2, ["east_gate", -14, 4], 90], ["dimdim_guard", 0, ["east_gate", -17, 1], 90], ["dimdim_guard", 3, ["east_gate", -13, -7], 90]]},
	"road": {"enter": [Vector2(80, 351), 60], "hour": 5.6, "weather": "clear", "army": true, "ruined": true, "fallen": true, "lost": true, "season": {"dryness": 0.75, "leaves": 1.0}, "bounds": Rect2(-300, 120, 800, 330), "sound": ["birds"],
		"beasts": [["mule", Vector2(97, 349.5), 80, true]],
		"people": {"xezal": [Vector2(83.5, 351.8), 80], "gule": [Vector2(84.6, 349.4), 80], "temo": [Vector2(89, 350.2), 80]},
		"crowd_folk": [["dimdim_more", 0, Vector2(103, 346.0), 80, "walk", Vector2(183.5, 336.5), Vector2(198.5, 331.0)], ["dimdim_more", 1, Vector2(152, 339), 80, "carry", Vector2(199, 332.5)], ["dimdim_more", 3, Vector2(149, 341.4), 80, "walk", Vector2(198, 334)], ["dimdim_more", 2, Vector2(262, 303), 65, "carry", Vector2(326, 274.6)], ["dimdim", 3, Vector2(268, 303), 65, "walk", Vector2(326, 277.4)], ["safavid", 1, Vector2(196, 327), 150], ["safavid", 0, Vector2(238, 320.5), 0]],
		"folk": [["dimdim", 1, Vector2(203, 331.8), 65, "walk", Vector2(326, 277)], ["dimdim", 0, Vector2(208, 327.2), 65, "walk", Vector2(325, 274.6)], ["dimdim", 3, Vector2(214, 326.6), 65, "walk", Vector2(326, 276.6)], ["dimdim", 2, Vector2(221, 321.6), 65, "carry", Vector2(325, 274.8)], ["dimdim", 1, Vector2(230, 319.6), 65, "walk", Vector2(326, 277.2)], ["dimdim", 0, Vector2(247, 310.4), 65, "carry", Vector2(325, 274.4)]]},
	"later": {"enter": [["spring", -16, 14], 150], "hour": 9.2, "weather": "clear", "ruined": true, "fallen": true, "lost": true, "season": {"dryness": 0.15, "leaves": 1.0, "turn": 0.0}, "flock": ["fold", 14, 10], "horse": ["spring", 10, 6], "sound": ["birds", "insects"], "hero": ["dimdim", "0", ""],
		"things": [["seat", ["spring", 3.0, 2.0], 20, 1.0], ["seat", ["spring", 5.4, 4.0], 40, 1.0], ["seat", ["spring", 2.4, 5.6], 0, 1.0]],
		"beasts": [["mule", ["threshing", 6.0, -2.4], 70, true], ["dog", ["spring", 8.2, 3.4], 230], ["hen", ["oven", 3.4, 1.0], 20], ["hen", ["oven", 4.6, 2.6], 200], ["hen", ["oven", -2.2, 2.4], 90]],
		"people": {"singer": [["spring", 3.0, 2.0], 20, "Sitting_Talking"], "listener": [["spring", 0.4, 4.4], 130]},
		"crowd_folk": [["dimdim_more", 0, ["spring", 1.0, 6.6], 170], ["dimdim_more", 1, ["spring", 7.4, 5.6], 250], ["dimdim_more", 3, ["spring", -8.0, 3.0], 90, "carry", ["spring", -20.0, 12.0]], ["dimdim_more", 2, ["threshing", 1.4, -2.6], 10, "Fixing_Kneeling"], ["dimdim", 3, ["spring", -2.4, 2.0], 160]],
		"folk": [["dimdim", 0, ["spring", 5.4, 4.0], 235, "Sitting_Idle"], ["dimdim", 1, ["spring", 2.4, 5.6], 175, "Sitting_Idle"], ["dimdim", 2, ["spring", 6.2, 1.6], 275]]},
}

const FILMS := {
	"opening": [
		{"card": "The Fortress of Dimdim", "over": "1609, near Lake Urmia", "say": "", "time": 4.5},
		{"from": Vector3(330, 70, 470), "to": Vector3(250, 62, 430), "look": Vector3(40, 90, 40), "fov": 46.0, "time": 7.0, "say": "A mountain between a river and a lake, and a castle that a Kurdish emir has raised again on old stones."},
		{"from": Vector3(180, 14, 400), "to": Vector3(160, 12, 392), "look": Vector3(120, 12, 350), "fov": 50.0, "time": 6.0, "say": "Under it, a village. There is bread to bake, a flock to count, and water to carry up."},
	],
	"army": [
		{"card": "", "over": "Autumn 1609", "say": "The shah's army has come up the valley.", "time": 3.6},
		{"from": Vector3(330, 40, 190), "to": Vector3(300, 46, 176), "look": Vector3(372, 12, 96), "fov": 48.0, "time": 6.5, "say": "They count the tents from the wall until the light goes, and do not finish."},
		{"from": Vector3(292, 26, 26), "to": Vector3(284, 24, 22), "look": Vector3(150, 118, 0), "fov": 44.0, "time": 6.0, "say": "There are no guns yet. The guns will be cast here, in a pit, from metal brought on mules."},
	],
	"shut": [
		{"card": "", "over": "Before the light goes", "say": "The last of the village is on the path. Behind them the road is full from edge to edge.", "time": 4.6},
	],
	"casting": [
		{"card": "", "over": "Late autumn 1609", "say": "Forty days of smoke from one pit in the camp. Then the first gun is dragged up the neck of the hill.", "time": 5.0},
		{"from": Vector3(292, 122, 22), "to": Vector3(286, 120, 18), "look": Vector3(200, 118, -4), "fov": 48.0, "time": 5.5, "say": "What was a village is black walls now. Everyone who lived there lives up here."},
	],
	"winter": [
		{"card": "", "over": "The winter of 1610", "say": "The snow that the castle drinks is the snow the diggers work under.", "time": 4.2},
		{"from": Vector3(30, 190, 190), "to": Vector3(60, 180, 170), "look": Vector3(60, 118, 0), "fov": 48.0, "time": 6.5, "say": "Two hundred people a day live from one pool."},
	],
	"raid": [
		{"card": "", "over": "One night in that winter", "say": "Every few nights they go out. They come back before it is light, those who come back.", "time": 5.0},
		{"from": Vector3(176, 132, 34), "to": Vector3(184, 130, 28), "look": Vector3(230, 113, 0), "fov": 46.0, "time": 5.5, "say": "Three pairs of wicker screens stand on the ridge. Behind them the digging begins."},
	],
	"smoke": [
		{"card": "", "over": "14 March 1610", "say": "They have found the way under the cistern tower.", "time": 4.0},
		{"from": Vector3(-250, 120, 60), "to": Vector3(-236, 118, 50), "look": Vector3(-155, 104, 0), "fov": 46.0, "time": 6.0, "say": "Not with powder. With wet straw, and a fire under it."},
	],
	"rain": [{"card": "", "over": "Spring 1610", "say": "The cistern is lost. Then it rains, for more than a month.", "time": 4.6}],
	"fall": [
		{"card": "", "over": "Summer 1610", "say": "The tower outside the east gate has fallen. Everybody in the castle knows what comes next.", "time": 5.0},
		{"from": Vector3(236, 132, 52), "to": Vector3(228, 130, 46), "look": Vector3(186, 118, -6), "fov": 46.0, "time": 5.5, "say": ""},
	],
	"leaving": [
		{"card": "", "over": "Before dawn", "say": "Nobody has written down who got out by the south path, or whether anybody did. This family is made up. The people sent away from here were not.", "time": 8.0},
	],
	"displaced": [
		{"from": Vector3(262, 11.5, 322), "to": Vector3(282, 10.5, 311), "look": Vector3(380, 9, 262), "fov": 46.0, "time": 7.0, "say": "Some were sent to Khorasan, a thousand kilometres to the east. Others were settled on this land in their place."},
		{"card": "", "over": "", "say": "What was left here was a hill, and a song.", "time": 4.4},
	],
	"years": [{"card": "", "over": "Many years later", "say": "Hesen has come back to the spring. He is older than Apê Silêman was.", "time": 5.0}],
}

const CODEX := {
	"castle": {"title": "The castle on Dimdim", "kind": "documented", "text": "Dimdim stands between the Baranduz river and the Qasimlu valley, south of Urmia. Emir Khan of Bradost rebuilt an older ruin there. A later traveller, Evliya Çelebi, writes of an iron gate, a mosque and some six hundred households."},
	"parts": {"title": "The five parts", "kind": "documented", "text": "The accounts name a main castle, a lower castle, a covered cistern outside the west wall, a store for snow, and a tower outside the east gate. Their shapes in the game follow the hill and buildings of that time and country. No plan of the castle was found."},
	"family": {"title": "Hesen's family", "kind": "invented", "text": "Hesen, Dayê Xezal, Gulê, Apê Silêman and everyone else who speaks here is made up. The names of the people who carried the water at Dimdim are not known."},
	"water": {"title": "Water in the castle", "kind": "documented", "text": "The castle lived from a rain pool inside, from the covered cistern outside its west wall, and from snow stored in winter. The pool was enough for about two hundred people a day."},
	"why": {"title": "Why the army came", "kind": "disputed", "text": "Shah Abbas had confirmed Emir Khan as lord of this land. The shah's chronicler calls what followed a rebellion. Kurdish tradition speaks of a man who would not give up his people's castle. In the songs he is the Khan with the golden hand, which is what Lepzerin means."},
	"guns": {"title": "Guns cast on the spot", "kind": "documented", "text": "The besiegers cast their heavy guns at the foot of the hill, in about forty days: three large and one smaller. They fired solid shot. It breaks stone, and does not explode."},
	"mines": {"title": "The war under the ground", "kind": "documented", "text": "Through the winter the besiegers dug towards the walls behind screens of wicker. The defenders dug against them and rolled stones down. Watching a bowl of water for the tremor of digging is known from other sieges. That it was done here is a guess."},
	"fighting": {"title": "The fighting", "kind": "documented", "text": "The shah's chronicler writes of men who came out of the castle company by company, of one night when they attacked every post until morning, of fights round the cistern each night, and of besiegers who climbed the towers and were met with swords. Men of both sides fell. The game gives no number."},
	"hesen_fights": {"title": "Hesen's part in it", "kind": "invented", "text": "Hesen, Heyder and the men they meet are made up, and so is the fight on the valley road. That the castle's people fought at these places is told. Who stood where is not. No fight that is won in the game changes how the siege ended."},
	"smoke": {"title": "The smoke in the cistern", "kind": "documented", "text": "On 14 March 1610 the defenders were driven from the cistern by the smoke of burning straw, and the besiegers took it. The four people in the game who walk out through the smoke are made up."},
	"rains": {"title": "The month of rain", "kind": "documented", "text": "After the cistern was lost it rained for more than a month and the pool filled again. The siege went on into the summer. Hatem Beg, the shah's vizier, died in the camp before it was over."},
	"fall": {"title": "How it ended", "kind": "disputed", "text": "The shah's chronicler writes that Emir Khan was killed after he had given himself up and a fight broke out. Another account has him caught leaving by a tunnel, and put to death. A third has him die fighting. In the ballads the castle is betrayed by one who shows the enemy its water. The sources agree that its defenders were killed."},
	"south_path": {"title": "The south path", "kind": "invented", "text": "No source tells of a family who left by night. It is here so that the story can follow someone to the road, and should not be read as a rescue that took place."},
	"sent_away": {"title": "Those who were sent away", "kind": "documented", "text": "Kurds of this region were killed or moved in great numbers in these years, many of them to Khorasan, where their descendants live and speak Kurmanji today. Afshar tribes were settled around Urmia."},
	"ballad": {"title": "The song of Dimdim", "kind": "documented", "text": "Beytî Dimdim is sung in Kurmanji and in Sorani, and there are Armenian tellings. The oldest written version is ascribed to the poet Faqi Tayran. Singers have carried it for four centuries, each in their own words. None of their words are quoted in the game."},
	"clothes": {"title": "The clothes", "kind": "invented", "text": "Robes, waistcoats, sashes and wound turbans follow what is known of dress in this region around 1600, and the tall red cap was the mark of the shah's Qizilbash. The colours and cuts of Dimdim itself were not recorded. They are a careful guess and wait for someone who knows better."},
}

const BEATS := [
	{"do": "film", "film": "opening", "state": "autumn"},
	{"do": "talk", "who": "xezal", "at": "oven", "text": "Speak with your grandmother at the oven", "page": "family", "lines": [
		["Dayê Xezal", "You slept past the birds again. The bread is ready before you are."],
		["Hesen", "I was dreaming that somebody else carried the water."],
		["Dayê Xezal", "That is a good dream. Now see that the flock is in, look at the threshing floor, and find your sister. Then the water."]]},
	{"do": "gather", "text": "Go round the village (%d of %d)", "marks": [
		{"id": "flock", "at": "fold", "prompt": "Count the flock", "lines": [["Hesen", "Thirty and two. And the lame one, who comes last and always comes."]]},
		{"id": "grain", "at": "threshing", "prompt": "Look at the grain", "lines": [["Thresher", "A fair year. Half goes up to the castle this time, not a third. Nobody says why."]]},
		{"id": "loom", "at": "loom", "prompt": "Look at the loom", "lines": [["Weaver", "It is for your sister's house, one day. Do not tell her it is red."]]}]},
	{"do": "talk", "who": "gule", "at": "spring", "text": "Find Gulê at the spring", "lines": [
		["Gulê", "The skin is full. I filled it because you would have filled half and said it leaks."],
		["Hesen", "It does leak."],
		["Gulê", "It leaks when you sit down on the third bend and look at the lake. Go. Apê Silêman is waiting for you up there."]]},
	{"do": "fetch", "load": "water_skin", "at": "spring", "to": "south_gate", "prompt": "Take up the water skin", "prompt_to": "Show the guard the water", "text": "Take up the water skin at the spring", "text_to": "Carry the water up to the castle's south gate", "page": "castle", "lines": [
		["Gate guard", "Water before the sun is on the wall. Your grandmother must have thrown you out."],
		["Gate guard", "Take it to the pool. And look at everything while you are up here. Not every water carrier gets to walk about in Dimdim."]]},
	{"do": "gather", "text": "See the castle (%d of %d)", "page": "parts", "marks": [
		{"id": "pool", "at": "pool", "prompt": "Empty the skin into the pool", "page": "water", "lines": [["Hesen", "One skin. You cannot even see that it is there."], ["Hoste Mîrza", "The rain does the most of it. You do the rest. A castle is thirsty long before it is afraid."]]},
		{"id": "mosque", "at": "mosque", "prompt": "Stand in the shade", "lines": [["Hesen", "It is always cool here. The old men say the stone remembers the winter."]]},
		{"id": "lord", "at": "lords_house", "prompt": "Look at the Khan's house", "lines": [["Hesen", "The Khan's door. The one with the golden hand, people say. I have never been near enough to see."]]},
		{"id": "east", "at": "east_gate", "prompt": "Look out over the lake", "lines": [["Hesen", "From here the lake is a line of light. Everything that comes, comes from there."]]}]},
	{"do": "talk", "who": "heyder", "at": Vector2(43, 13), "text": "Heyder of the guard is calling you", "lines": [
		["Heyder", "You carry like a mule, Hesen, and you stand like one. Pick up a stick."],
		["Hesen", "I have water to carry."],
		["Heyder", "The water will wait for one bout. Shield up when my arm goes up. A shield stops a quick cut, so if I hide behind mine, hold your blow, and then let it go with your whole back."]]},
	{"do": "fight", "at": Vector2(43, 13), "near": 6.0, "spar": true, "with": "stick", "text": "Cross sticks with Heyder, and beat him", "fell": "Heyder helps you up. Again", "waves": [[["partner", Vector2(43, 16), "", ["dimdim_guard", "2", ""]]]],
		"tips": ["Put the shield up as his arm falls. Hold a blow to break his guard"], "hides": ["heyder"], "lines": [
		["Heyder", "Good. My arm will be blue tomorrow. If I ever have to stand beside a water carrier, let it be you."],
		["Hesen", "Why would you have to?"],
		["Heyder", "I hope I never find out."]]},
	{"do": "talk", "who": "sileman", "at": "buzluk_door", "text": "Find Apê Silêman at the snow store, in the lower castle", "lines": [
		["Apê Silêman", "Mind your head. In here it is February."],
		["Hesen", "Why do you keep it? There is water in the pool."],
		["Apê Silêman", "Today there is. I have kept this snow for thirty years, and most years nobody asks for it. That is what it is for."]]},
	{"do": "film", "film": "army", "state": "climb"},
	{"do": "talk", "who": "heyder", "at": Vector2(152, 339), "text": "Find Heyder on the road east of the village", "lines": [
		["Heyder", "Riders. A hundred paces ahead of the rest, to see what they can take before the gate is shut."],
		["Hesen", "My grandmother is still tying up her pots."],
		["Heyder", "Then we give her time. There is a sabre in that bundle and a shield. It is not a stick, Hesen. If they get past us to the foot of the path, there are only old people on it."]]},
	{"do": "fight", "at": Vector2(160, 338), "near": 10.0, "text": "Hold the road until the village is on the path (%d of %d)", "fell": "You are down in the dust. Get up, they are still climbing",
		"keep": {"at": Vector2(112, 326), "near": 5.0, "time": 24.0, "warn": "They are at the foot of the path", "gone": "They have reached the path. The old ones had no chance"},
		"friends": [["heyder", Vector2(155, 341)]], "between": 3.5, "tips": ["Strike the rider as he goes by, or turn his blade, and he is out of the saddle", "Hold a blow to beat a shield down", "A spear is long. Get past its point"], "waves": [
		[["rider", Vector2(214, 326)]],
		[["rider", Vector2(216, 325)], ["footman", Vector2(200, 331), "take"], ["footman", Vector2(203, 327)]],
		[["veteran", Vector2(206, 330)], ["rider", Vector2(218, 324)], ["spearman", Vector2(203, 334)]]], "lines": [
		["Heyder", "That is the last of them on the path. Can you still run?"],
		["Hesen", "Uphill?"],
		["Heyder", "It is always uphill. Go."]]},
	{"do": "film", "film": "shut", "state": "gates"},
	{"do": "talk", "who": "guard", "at": ["south_gate", 2, -5], "text": "Hurry to the south gate", "page": "why", "lines": [
		["Gate guard", "Are your people in? Then it is shut, and it stays shut."],
		["Hesen", "Who are they?"],
		["Gate guard", "The shah's men. Yesterday our Khan was his man too, they say. I guard a gate. Ask someone who can read."],
		["Hesen", "Is that the Khan?"],
		["Gate guard", "On the roof of his own house. Look once, and then get out of my gate."]]},
	{"do": "talk", "who": "xezal", "at": "home", "text": "See that your family has a roof", "lines": [
		["Dayê Xezal", "One room. I have lived in smaller. Your sister has already quarrelled with the neighbour, so we are at home."],
		["Gulê", "She put her jars on our step."],
		["Dayê Xezal", "Hesen. They will want people who know how to carry. Say yes before they ask. It is better to be needed."]]},
	{"do": "fetch", "load": "straw_bundle", "at": "stable", "to": "buzluk_door", "prompt": "Take up the straw", "prompt_to": "Set down the straw", "text": "Fetch straw from the stable for the snow store", "text_to": "Bring the straw to Apê Silêman", "lines": [
		["Apê Silêman", "Thick. Thicker. Straw keeps the cold in the way a blanket keeps you warm. It does not know the difference."],
		["Apê Silêman", "How many are we now, inside?"],
		["Hesen", "More than I can count. They sleep on the roofs."],
		["Apê Silêman", "Then we cover it twice."]]},
	{"do": "film", "film": "casting", "state": "siege"},
	{"do": "talk", "who": "mirza", "at": ["east_gate", -7, -4], "text": "Report to the mason at the east gate", "page": "guns", "lines": [
		["Hoste Mîrza", "Get your back against the wall. They cast three big guns down there and one small one, and they are proud of them."],
		["Hoste Mîrza", "The great tent is Hatem Beg's, the shah's own vizier. A shah does not send that man to wait."],
		["Hoste Mîrza", "It is only an iron ball. It does not burst. You will hear it in the air. When you hear it, do not stand and look up. Move."],
		["Hoste Mîrza", "The men at this gate have had nothing since the night. You know where the pool is."]]},
	{"do": "fetch", "load": "water_skin", "at": "pool", "to": ["east_gate", -7, 2], "danger": true, "prompt": "Fill the skin", "prompt_to": "Give them water", "text": "Fill a skin at the pool", "text_to": "Run the water to the east gate, and do not stand still", "lines": [
		["Defender", "God keep the hands that bring it."],
		["Hoste Mîrza", "Not a drop on the ground. You run like a thief. Good."],
		["Heyder", "Put the skin down, Hesen. They are coming up the ridge, and we are four at this gate. There is a sabre in the rack."]]},
	{"do": "use", "at": ["east_gate", -5.0, -8.4], "prompt": "Take a sabre and a shield", "text": "Arm yourself at the rack by the east gate"},
	{"do": "fight", "at": ["east_gate", 13, 0], "near": 7.0, "page": "fighting", "text": "Hold the east gate (%d of %d)", "fell": "They drag you back inside by the belt. Get up",
		"keep": {"at": ["east_gate", 6, 0], "near": 4.5, "time": 20.0, "warn": "They are at the gate", "gone": "The gate is taken. They must be thrown out again"},
		"friends": [["heyder", ["east_gate", 11, 4]], [["dimdim_guard", "3", ""], ["east_gate", 11, -4]]], "between": 5.0, "tips": ["Put the shield up once, as the blow falls. Tapping it turns nothing", "A gunner takes long to aim. Do not stand still in front of him", "A veteran strikes twice. Draw back for a full blow in his face, and he strikes first", "The last of them, and the best"], "waves": [
		[["footman", Vector2(212, 3)], ["footman", Vector2(213, -3)], ["spearman", Vector2(214, 6)]],
		[["footman", Vector2(212, 8), "take"], ["veteran", Vector2(212, 0)], ["gunner", Vector2(215, 5)], ["spearman", Vector2(214, -4)]],
		[["veteran", Vector2(213, 2)], ["footman", Vector2(214, 9), "take"], ["spearman", Vector2(212, -4)], ["gunner", Vector2(216, -2)]],
		[["veteran", Vector2(213, 6)], ["veteran", Vector2(213, -3), "take"], ["spearman", Vector2(214, 1)]]], "lines": [
		["Heyder", "They are going down. Look at them. They go down as slowly as they came."],
		["Hoste Mîrza", "Shut it. Wash the step. They will want to see tomorrow whether we are still here."]]},
	{"do": "film", "film": "winter", "state": "winter"},
	{"do": "talk", "who": "mirza", "at": ["east_gate", -8, -2], "text": "Go to Hoste Mîrza at the east gate", "lines": [
		["Hoste Mîrza", "Quiet. No, stand there. Feel it? In the feet."],
		["Hesen", "No."],
		["Hoste Mîrza", "They dig. All winter, behind their wicker. I have set three bowls of water on the ground. Look into each, and tell me which one shivers."]]},
	{"do": "gather", "text": "Watch the bowls of water (%d of %d)", "page": "mines", "things": "basin", "marks": [
		{"id": "north", "at": ["east_gate", -9, -13], "prompt": "Watch the water", "lines": [["Hesen", "Still. I can see the clouds in it."]]},
		{"id": "middle", "at": ["east_gate", -13, 6], "prompt": "Watch the water", "lines": [["Hesen", "Still. Only my own breath."]]},
		{"id": "south", "at": ["east_gate", -16, 16], "prompt": "Watch the water", "lines": [["Hesen", "There. A ring, and another. Nobody is walking here. It comes from below."], ["Hoste Mîrza", "South, then. Towards the wall by the stores. Go up and tell them, and make yourself useful."]]}]},
	{"do": "drop", "count": 3, "at": "wall_top", "screens": [Vector2(97, 74), Vector2(103, 75), Vector2(91, 73)], "prompt": "Push a stone over the wall", "text": "Break the screens under the south wall (%d of %d)", "lines": [
		["Heyder", "They are running. Look, they leave the screen and run. Good. Let them run home."],
		["Hesen", "They will come back."],
		["Heyder", "Of course they will come back. So will we."]]},
	{"do": "fetch", "load": "snow_block", "at": "buzluk", "to": ["home", 1.0, 1.0], "prompt": "Cut a block of snow", "prompt_to": "Give her the snow", "text": "Fetch snow to melt from the snow store", "text_to": "Carry it home to Dayê Xezal", "lines": [
		["Dayê Xezal", "Put it in the pot. Slowly. It goes grey first, and then it is water."],
		["Dayê Xezal", "Silêman's snow. I laughed at him for thirty years."],
		["Dayê Xezal", "Heyder was at the door. He did not say what for. He looked at your hands."]]},
	{"do": "film", "film": "raid", "state": "raid"},
	{"do": "talk", "who": "heyder", "at": ["east_gate", -3, 1.6], "text": "Go to Heyder at the east gate", "lines": [
		["Heyder", "Three pairs of screens. While they stand, the digging goes on under them, and one morning the wall sits down."],
		["Heyder", "We go out quietly, we light the wicker, we come back. If they wake, and they will wake, keep your back to the fire so that they look into it."],
		["Hesen", "And if I fall behind?"],
		["Heyder", "Do not fall behind."]]},
	{"do": "fight", "at": Vector2(212, 0), "near": 9.0, "page": "hesen_fights", "text": "Burn the screens on the ridge (%d of %d)", "fell": "Heyder has you by the collar. The screens still stand",
		"friends": [["heyder", ["east_gate", 6, 2]], [["dimdim_guard", "0", ""], ["east_gate", 6, -2]]], "between": 2.0, "within": 26.0, "tips": ["Set the wicker alight while the others hold them off"],
		"burn": [{"id": "low", "at": Vector2(219.4, 4.4), "prompt": "Set the wicker alight"}, {"id": "mid", "at": Vector2(227.4, -6.4), "prompt": "Set the wicker alight"}, {"id": "far", "at": Vector2(234.4, 5.4), "prompt": "Set the wicker alight"}], "waves": [
		[["footman", Vector2(226, 2)], ["footman", Vector2(233, -4)]],
		[["spearman", Vector2(245, 4)], ["veteran", Vector2(246, -2)], ["gunner", Vector2(247, 1)]],
		[["veteran", Vector2(246, 0)], ["veteran", Vector2(247, 5)], ["footman", Vector2(247, -3)]]], "lines": [
		["Heyder", "They burn. God, how they burn. Back, now, all of you."]]},
	{"do": "reach", "at": ["east_gate", 1, 0], "near": 5.0, "text": "Back in through the east gate before it is light", "lines": [
		["Hoste Mîrza", "I counted you out. I am not going to say the number that I counted in."],
		["Hesen", "Did we stop them?"],
		["Hoste Mîrza", "Wicker grows back. But not tonight."]]},
	{"do": "film", "film": "smoke", "state": "smoke"},
	{"do": "talk", "who": "guard", "at": ["west_gate", 4, 2], "text": "Run to the west gate", "lines": [
		["Gate guard", "Smoke. The whole cistern is full of it. There are people still down there, and they cannot see the stair."],
		["Hesen", "I can find it. I have gone down it every day."],
		["Gate guard", "Then stay low. The air is by the floor. If you cannot find them, come out. Do you hear me? Come out."]]},
	{"do": "reach", "at": "suluk", "near": 5.0, "text": "Go down into the cistern, and keep low"},
	{"do": "lead", "who": ["zerin", "cemil", "heyder"], "to": ["west_gate", 5, 0], "near": 7.0, "text": "Lead them up the stair and in through the west gate", "page": "smoke", "lines": [
		["Zerîn", "I had my hand on the back of your coat. I did not see one thing but that."],
		["Gate guard", "They are coming up behind you out of the smoke. The bar is not on the gate yet. Heyder, can you stand?"],
		["Heyder", "I can stand. Hesen, take that shield."]]},
	{"do": "fight", "at": ["west_gate", -9, 0], "near": 7.0, "text": "Hold them off while the gate is barred (%d of %d)", "fell": "Somebody pulls you up by the arm. The gate is still open",
		"keep": {"at": ["west_gate", -4, 0], "near": 3.6, "time": 15.0, "warn": "They are in the gateway", "gone": "They are through the gate. They must be driven out"},
		"friends": [["heyder", ["west_gate", -7, 3]]], "between": 3.0, "tips": ["They come out of the smoke, a few at a time"], "waves": [
		[["footman", ["suluk_door", 1.5, 1]], ["footman", ["suluk_door", 2.5, -1], "take"], ["footman", ["suluk_door", 3.5, 1]]],
		[["veteran", ["suluk_door", 1.5, 0]], ["spearman", ["suluk_door", 3, 1.5]], ["footman", ["suluk_door", 3.5, -1], "take"]],
		[["footman", ["suluk_door", 1.5, 1], "take"], ["veteran", ["suluk_door", 2, -1]], ["gunner", ["suluk_door", 1, 0]], ["footman", ["suluk_door", 3, 2]]]], "lines": [
		["Gate guard", "In. In! That is all of them who could walk. The bar is on."],
		["Hesen", "And the water?"],
		["Gate guard", "It is theirs now."]]},
	{"do": "film", "film": "rain", "state": "rain"},
	{"do": "gather", "text": "Set out whatever holds water (%d of %d)", "page": "rains", "marks": [
		{"id": "home", "at": ["home", 2.6, 2.4], "prompt": "Turn the jar to the rain", "lines": [["Gulê", "It is raining into the soup. I have never been so glad of bad soup."]]},
		{"id": "pool", "at": ["pool", 2.0, -4.0], "prompt": "Turn the jar to the rain", "lines": [["Hesen", "The pool has a sound again."]]},
		{"id": "mosque", "at": ["mosque", 5.6, 1.4], "prompt": "Turn the jar to the rain", "lines": [["Dengbêj Temo", "Do you hear how it falls? One day somebody will sing this, and they will leave out the rain. They always leave out what helped."]]},
		{"id": "stores", "at": ["stores", -2.6, -1.4], "prompt": "Set the basin straight", "lines": [["Hesen", "There is room to walk about in the stores now. There did not use to be."]]}]},
	{"do": "film", "film": "fall", "state": "last_night"},
	{"do": "talk", "who": "mirza", "at": ["east_gate", -9, -4], "text": "Go to Hoste Mîrza at the east gate", "lines": [
		["Hoste Mîrza", "The tower was the last thing between us and them. From now on it is this gate, and whoever stands in it."],
		["Hoste Mîrza", "Their captain is out there tonight with his best. If he sees an open door at dawn, nobody leaves this rock. So he will see a shut one, or he will see you."]]},
	{"do": "fight", "at": ["east_gate", 14, 0], "near": 7.0, "more": 1, "text": "Hold the last gate (%d of %d)", "fell": "You are on your back among the stones. Not yet",
		"keep": {"at": ["east_gate", 6, 0], "near": 4.5, "time": 18.0, "warn": "They are at the gate", "gone": "The gate is taken, and with it the night. Once more"},
		"friends": [["heyder", ["east_gate", 11, 4]], [["dimdim_guard", "0", ""], ["east_gate", 11, -4]]], "between": 4.0, "tips": ["", "", "Their captain. He holds a blow back to draw your shield"], "waves": [
		[["veteran", Vector2(208, 5)], ["footman", Vector2(209, -2), "take"], ["spearman", Vector2(210, 8)], ["footman", Vector2(210, 1)]],
		[["gunner", Vector2(212, 7)], ["gunner", Vector2(212, -2)], ["veteran", Vector2(209, 3)], ["footman", Vector2(210, 9), "take"]],
		[["captain", Vector2(209, 3), "", ["safavid", "3", ""]], ["veteran", Vector2(211, 7)], ["spearman", Vector2(211, -3)]]], "lines": [
		["Hoste Mîrza", "They are carrying him away. They will not come again before morning."],
		["Hesen", "Then we have held it."],
		["Hoste Mîrza", "Tonight. There are more behind them than I can count, and few of us are left who can lift an arm. Go home, Hesen. Your grandmother has something to say to you."]]},
	{"do": "talk", "who": "xezal", "at": "home", "text": "Go home", "page": "fall", "lines": [
		["Dayê Xezal", "Sit a moment. No, do not say it, I can hear the wall as well as you."],
		["Dayê Xezal", "Temo knows a way down from the south gate in the dark. He says it is a song and he only has to follow it."],
		["Hesen", "And Heyder? And Hoste Mîrza, and the ones at the gate?"],
		["Dayê Xezal", "They stay, so that there is a gate for us to leave by. Somebody has to walk with me and your sister, and Heyder says that it is you."],
		["Dayê Xezal", "That is what you will have to carry, Hesen. It is heavier than water."]]},
	{"do": "gather", "text": "Take what can be carried (%d of %d)", "marks": [
		{"id": "bundle", "at": ["home", -2.4, 0.6], "prompt": "Tie up the bundle", "lines": [["Gulê", "One blanket. The pot. Grandmother's comb. I left the jars. She can have the step."]]},
		{"id": "skin", "at": "pool", "prompt": "Fill the skin once more", "lines": [["Hesen", "One skin. You cannot even see that it is gone."]]}]},
	{"do": "lead", "who": ["xezal", "gule"], "to": ["south_gate", 0.5, -2.5], "near": 6.0, "text": "Lead your family to the south gate", "page": "south_path", "lines": [
		["Dengbêj Temo", "Put your feet where I put mine, and do not look back at the light. Look back tomorrow."]]},
	{"do": "film", "film": "leaving", "state": "road"},
	{"do": "lead", "who": ["xezal", "gule", "temo"], "to": Vector2(326, 276), "near": 12.0, "text": "Walk east with the others, along the lake road", "page": "sent_away", "lines": [
		["Dayê Xezal", "Do not count who is missing. Count who is walking."],
		["Hesen", "What was it for?"],
		["Dengbêj Temo", "I do not know. I know what it was called, and who was there. I will start with that."]]},
	{"do": "film", "film": "displaced"},
	{"do": "film", "film": "years", "state": "later"},
	{"do": "talk", "who": "singer", "at": "spring", "text": "Listen to the singer at the spring", "page": "ballad", "lines": [
		["The singer", "Sit, uncle. I was telling them how Dimdim fell. In my father's telling, someone showed the enemy where the water was."],
		["A listener", "My grandmother said the Khan came out with his sword and none of them went back in."],
		["The singer", "And in the shah's own book, I am told, he had already given himself up."],
		{"speaker": "The singer", "text": "You have an old man's face. Which one do you say it was?", "choices": [
			{"id": "saw", "text": "I only saw the water", "then": [["Hesen", "I carried it. I can tell you how heavy it was, and who drank it. I did not see the end."], ["The singer", "Then tell us that. Nobody has told us that."]]},
			{"id": "all", "text": "Sing all three", "then": [["Hesen", "Sing all three. And say that there are three."], ["The singer", "That makes a long song."], ["Hesen", "It was a long winter."]]},
			{"id": "names", "text": "Sing the ones with no song", "then": [["Hesen", "There was a man who kept snow. There was a mason. Put them in."], ["The singer", "What were they called?"], ["Hesen", "I will tell you. Have you water? It is a dry story."]]}]}]},
]


static func make() -> HistoryChapter:
	var c := HistoryChapter.new()
	c.id = "dimdim"
	c.number = 2
	c.title = "The Fortress of Dimdim"
	c.era = "1609 to 1610"
	c.place = "Near Lake Urmia, Iran today"
	c.summary = "A young man who carries water has to fight for the castle above his village, through a siege that it does not win."
	c.sources = [
		["Encyclopaedia Iranica: Dimdim", "iranicaonline.org"],
		["Açar and Gümüş, on the siege of Dimdim (2018)", "in Turkish"],
		["Iskandar Beg Munshi, the shah's chronicler", "as the two above report him"],
	]
	c.verification = "Built from the sources named here. No historian has read it yet."
	c.real_people = ["Emir Khan", "Emir Khan Lepzerin", "Shah Abbas", "Shah Abbas I", "Hatem Beg", "Hasan Khan", "Khan Abdal", "Iskandar Beg Munshi"] as Array[String]
	c.characters = CAST
	c.hero = "hesen"
	c.states = STATES
	c.opens = "autumn"
	c.aftermath = "later"
	c.films = FILMS
	c.beats = BEATS
	c.codex = CODEX
	c.land = "res://world/history/dimdim_place.gd"
	return c

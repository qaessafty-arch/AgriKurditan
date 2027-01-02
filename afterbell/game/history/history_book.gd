class_name HistoryBook
extends RefCounted
## The twelve chapters of the anthology, in their order. A chapter that is not
## built says so in the archive: it has its place there, its years, and what it
## waits for. Text and order are the owner's (docs/HISTORY.md).

const SENSITIVE := "The communities it happened to are asked before anything is shown"
const NOT_YET := "Not built yet"

## [id, title, years, place]
const ORDER := [
	["hattin", "The Horns of Hattin", "1187", "Near Hattin, west of Lake Tiberias"],
	["dimdim", "The Fortress of Dimdim", "1609 to 1610", "Near Lake Urmia, Iran today"],
	["rawanduz", "The Emir of Rawanduz", "The 1830s", "Rawanduz, Kurdistan Region of Iraq today"],
	["botan", "The Fall of Botan", "The 1840s", "Botan and Eruh, Turkey today"],
	["barzan", "The Barzan Revolt", "1931 to 1932", "Barzan, Kurdistan Region of Iraq today"],
	["sheikh_said", "The Sheikh Said Uprising", "1925", "Eastern Anatolia, Turkey today"],
	["ararat", "The Ararat Uprising", "1927 to 1930", "Mount Ararat, Turkey today"],
	["dersim", "Dersim", "1937 to 1938", "Dersim, Turkey today"],
	["handren", "Mount Handren", "1966", "Near Rawanduz, Kurdistan Region of Iraq"],
	["march", "The March Uprising", "1991", "Ranya, Erbil and Sulaymaniyah"],
	["kobane", "Kobanê", "2014 to 2015", "Kobanê, Syria"],
	["sinjar", "Sinjar", "2014 to 2015", "Sinjar, Iraq"],
]
## These wait for the people they happened to.
const ASK_FIRST := ["dersim", "sinjar", "botan"]

static var _made := {}


static func chapter(id: String) -> HistoryChapter:
	if not _made.has(id):
		match id:
			"hattin": _made[id] = HattinChapter.make()
			"dimdim": _made[id] = DimdimChapter.make()
			"rawanduz": _made[id] = RawanduzChapter.make()
			"barzan": _made[id] = BarzanChapter.make()
			"sheikh_said": _made[id] = SheikhSaidChapter.make()
			"ararat": _made[id] = AraratChapter.make()
			"handren": _made[id] = HandrenChapter.make()
			"march": _made[id] = MarchChapter.make()
			"kobane": _made[id] = KobaneChapter.make()
			_: return null
	return _made[id]


static func row(id: String) -> Array:
	for r: Array in ORDER:
		if r[0] == id:
			return r
	return []


static func waits_for(id: String) -> String:
	if chapter(id) != null:
		return ""
	return SENSITIVE if ASK_FIRST.has(id) else NOT_YET

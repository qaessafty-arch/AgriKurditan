class_name HostsRojan
extends RefCounted
## What the hosts of Rojan's eight hamlets say (RojanHosts). The two words
## of welcome are the pair every source agreed on, one for the Kurmanji
## places and one for the Sorani ones; Hawrami has no source yet, so its
## host greets in English. Everything waits for a fluent reviewer
## (docs/CULTURE_REVIEW.md). What a host says of a place is kept to what
## docs/CULTURE_SOURCES.md records.

const KURMANJI := "Bi xêr hatî"
const SORANI := "Bexêr bêyt"

## place -> welcome, then what the host says of the place
const GREET := {
	"west_terrace": [KURMANJI, "Our fathers cut this stone out of the hill, and the hill carries the houses, one above the other."],
	"mill_hamlet": [SORANI, "We build in clay, round a yard. The yard is the best room in the house: shade, and nobody's eyes."],
	"spring_hamlet": [KURMANJI, "Stone below, timber and earth above. We build up, not out. Flat ground is for the crops."],
	"north_hamlet": [KURMANJI, "Black stone, all of it. People say it is a hard colour. In summer you will be glad of the cool behind it."],
	"south_hamlet": [SORANI, "Thick walls, small windows. We learned that from the winters, and the summers agreed."],
	"lodge_hamlet": ["Welcome", "No mortar in these walls, only the right stone in the right place. The fields up there are held the same way."],
	"pasture_hamlet": [KURMANJI, "You see the grey trees? Olives. My family counts its years by them."],
	"riverside_hamlet": [KURMANJI, "Earth from the field, straw, water and the sun. When a wall is tired we make it again."],
}


## place -> what is on the table when game is shared: each region's own food,
## and plain bread and tea where no source for one was found
## (docs/CULTURE_SOURCES.md, "Food").
const MEAL := {
	"west_terrace": "There is dolma on the wood fire, and syrup from our own pomegranates.",
	"mill_hamlet": "The bread is still warm. Take it while it is.",
	"spring_hamlet": "There is a stew of dried plums on the fire. It is what the high winters taste of.",
	"north_hamlet": "Lamb and aubergine, in one pot, sour with sumac. Take more than you think you want.",
	"south_hamlet": "Take the bread first. The rest will be along.",
	"lodge_hamlet": "In winter the whole village cooks one pot here: meat, wheat and dried yogurt. You will come back for that.",
	"pasture_hamlet": "Lentils, bulgur, what the garden gives, and all of it in our own oil.",
	"riverside_hamlet": "Our own bulgur. We boil the wheat, dry it in the sun and grind it by hand.",
}


static func welcome(id: String) -> Array:
	var g: Array = GREET[id]
	return [["Host", "%s. Sit with us, there is tea." % g[0]], ["Host", g[1]]]


## Asked when the visitor carries game and has not yet shared any here.
static func offer(id: String, what: String) -> Array:
	return [{"speaker": "Host", "text": "You have been hunting, I see.", "choices": [
		{"id": "share", "text": "Share the %s with the hamlet" % what, "then": [
			["Host", "Then we eat together tonight."], ["Host", MEAL[id]],
			["Host", "You have a bed here whenever you need one."]]},
		{"id": "keep", "text": "Keep it", "then": [["Host", "It is yours. Good hunting."]]}]}]


## Over a glass, to a guest who is no longer a stranger.
static func over_tea() -> Array:
	return [["Host", "Drink it while it is hot. The road will still be there."],
		["Host", "It is good to have somebody at the table who is not in a hurry."]]


## A seller at the market by the Old Village, where each hamlet's goods come.
static func market() -> Array:
	return [["Seller", "Look as long as you like. Looking is half of a market."],
		["Seller", "The olives are from Pasture, the plums from Spring, the pomegranates from West Terrace. Everyone brings what their own ground gives."]]


static func passing() -> Array:
	return [["Host", "The hills round here are full of game. Whoever brings some to the fire is a friend of the house."]]


static func friend(id: String) -> Array:
	return [{"speaker": "Host", "text": "%s. The bed is made, if you want it." % ("Welcome back" if GREET[id][0] == "Welcome" else str(GREET[id][0])),
		"choices": [{"id": "rest", "text": "Rest until morning"}, {"id": "go", "text": "Only passing"}]}]

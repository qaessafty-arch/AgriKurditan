class_name HostsRojan
extends RefCounted
## What the hosts of Rojan's hamlets and villages say (RojanHosts). The two words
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
	"long_valley_hamlet": [KURMANJI, "You came through the mountains? Then sit. From here the valley runs flat for an hour, and all of it is wheat."],
	"far_hills_hamlet": [SORANI, "Not many come this far south. The road is long, and the men in the camp to the east do not make it shorter."],
	# the settled land (F115): plain words about the place, no claim about custom
	"gate_hamlet": [KURMANJI, "Everyone who comes through the mountains sees our lamps first. We keep them filled."],
	"lower_hills_hamlet": [SORANI, "These hills look small from the road. Try carrying water up one."],
	"reed_hamlet": [SORANI, "At night you can hear the lake. By day you can only hear us."],
	"poplar_hamlet": [KURMANJI, "My father planted that row of poplars. I only sweep up after them."],
	"shepherd_hamlet": [KURMANJI, "We know the sheep by their faces. Visitors take us a little longer."],
	"threshing_hamlet": [KURMANJI, "When the wind is right we work, whatever the hour. The wind does not wait for tea."],
	"pass_hamlet": [KURMANJI, "Two roads out and one of them is snow half the year. You learn to keep a full store."],
	"ford_hamlet": [KURMANJI, "The river is why we are here, and why we built a little way up."],
	"walnut_hamlet": [SORANI, "One of these trees is older than anybody's story about it."],
	"ridge_hamlet": [KURMANJI, "We heard you before we saw you. Up here that is how we greet everyone."],
	"bend_hamlet": [KURMANJI, "The river turns here and so does the road. Most people stop to see which way to go."],
	"wheat_village": [KURMANJI, "Count the roofs, then count the fields. There is a field for every roof, and one over for guests."],
	"orchard_village": ["Welcome", "The trees were here before the houses. We built round them, and nobody was sorry."],
	"meadow_village": [SORANI, "The meadow is wet until summer. The animals like it, and our boots do not."],
	"scarp_village": [KURMANJI, "The cliff keeps the wind off our backs. All it asks is that we look up now and then."],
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
	"long_valley_hamlet": "Bread from this field, and tea. Eat; there is more field than there is of us.",
	"far_hills_hamlet": "Bread, tea, and walnuts from the tree behind you.",
	"gate_hamlet": "There is always a pot on for whoever comes down the road. Tonight that is you.",
	"lower_hills_hamlet": "Eggs from the yard, bread and tea. It is not much, and it is all for you.",
	"reed_hamlet": "Fish, if the nets were kind. They were kind today.",
	"poplar_hamlet": "Beans in the pot, onions on the side. Nobody has left this table hungry yet.",
	"shepherd_hamlet": "Cheese, bread, and milk still warm. The flock came home early for you.",
	"threshing_hamlet": "Boiled wheat with butter. It was standing in the field not long ago.",
	"pass_hamlet": "Rice, and something from the store to go over it. The store is full this year.",
	"ford_hamlet": "Greens from the bank, cooked with eggs. The river gives those for nothing.",
	"walnut_hamlet": "Dried fruit first, then the pot. The walnuts are for your pocket.",
	"ridge_hamlet": "Hot tea first, for the climb. Then there is lentil soup.",
	"bend_hamlet": "Tomatoes, onions and bread, and salt if you ask. It is better outside, by the water.",
	"wheat_village": "Bread, and more bread. We would be ashamed to run out of it here.",
	"orchard_village": "Walnuts, honey and warm bread. Start with whichever is nearest to you.",
	"meadow_village": "Yogurt from this morning and bread from this hour. Sit down before it cools.",
	"scarp_village": "Soup, hot, and bread to go with it. The evenings are cold under the cliff.",
}


## What anyone in a village says, by the work they are at (RojanRound.role;
## "" is somebody by a door, "walk" somebody on the lanes). Plain talk about
## the work itself, with no claim about custom.
const VILLAGER := {
	"": ["Good day to you. Mind the step.", "Quiet today. I like it quiet.", "If you are looking for the host, try the middle of the village."],
	"walk": ["Walking is how I get my thinking done.", "Uphill there, downhill back. That is the right way round.", "Keep off the seedlings and nobody here will mind you."],
	"server": ["Find a seat. The kettle will not be long.", "One more glass never stopped anybody getting home."],
	"guest": ["Sit, if you have the time. If you have not, sit anyway.", "I came for one glass. That was this morning."],
	"harvest": ["My knees are older than the rest of me.", "Every row looks short until you are kneeling in it."],
	"water": ["It is lighter on the way there.", "Full jar. Talk while I walk, or let me past."],
	"garden": ["Give it water and leave it alone. That is most of gardening.", "The goats got in once. Once was enough."],
	"buyer": ["I only came to look. I always only come to look.", "Hold this a moment. No, I have it."],
	"seller": ["Everything here was in the ground or on the tree this week."],
}
## Among friends: where the militia is, and something for the road.
const SEEN := "Be careful to the %s. There are militia that way."
const GIFT := "Take these with you, and eat something before you go."


## The `n`th thing somebody at `role` says.
static func villager(role: String, n: int) -> Array:
	var said: Array = VILLAGER.get(role, VILLAGER[""])
	return [["Seller" if role == "seller" else "Villager", said[n % said.size()]]]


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


## In the market town, where the goods of every village meet.
static func town() -> Array:
	return [["Seller", "Fish from the lake, cloth from the north, fruit from every terrace. If we do not have it, it does not grow here."],
		{"speaker": "Seller", "text": "And whoever sells here has walked every road. Is there somewhere you are looking for?",
			"choices": [{"id": "ask", "text": "What is there to see round here?"}, {"id": "go", "text": "Only looking"}]}]


static func town_nothing() -> Array:
	return [["Seller", "You have seen more of this land than I have. Sit, and tell me about it."]]


static func passing() -> Array:
	return [["Host", "The hills round here are full of game. Whoever brings some to the fire is a friend of the house."]]


static func friend(id: String) -> Array:
	return [{"speaker": "Host", "text": "%s. The bed is made, if you want it." % ("Welcome back" if GREET[id][0] == "Welcome" else str(GREET[id][0])),
		"choices": [{"id": "rest", "text": "Rest until morning"}, {"id": "go", "text": "Only passing"}]}]

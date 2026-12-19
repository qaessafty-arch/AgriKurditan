class_name RegionAsh
extends RefCounted
## The Kingdom of Ash (M2): the first-playable prologue region.
##
## A burned kingdom on a dark island. Cinderhold, the last village, sits
## in the centre around a cold fountain; the broken keep of the dead king
## stands to the north; the ember fields burn on in the west; the charred
## wood lies north-east; an old cistern you can swim in to the south-west;
## the barrow hill to the east, where a gravedigger's map leads; the
## sealed crown vault (the dungeon) in the north-west; a waystone to the
## Aegean in the south-east. Same RegionData layout as the others, plus:
##   gather:  [[id, material, XZ, amount, regrow hours]]
##   clues:   [[id, quest target, XZ, prompt, line]]   examine spots
##   digs:    [[id, quest target, XZ, item, amount]]     dig spots (map)
##   cisterns: [[centre XZ, size XZ, depth]]   walled basins of water: climb
##             the south wall to get in, jump at the surface to get out
##   climbs:  [[base XZ, width, height, facing XZ]]      climbable faces
##   caches:  [[id, XZ, height, {item: count}]]           one-time finds
## (scenes/region/region_features.gd places them.)

const DATA := {
	"name": "The Kingdom of Ash", "dim": "ash", "chapter": 1, "seed": 113,
	"kit": "ash",
	# a parked car and the sidearm, beside the road out of the village
	# (RegionGear; placed here, the first land, at the owner's request)
	"gear": {"car": true, "sidearm": true},
	"night_floor": 0.3, "size": 160.0, "island_radius": 62.0, "relief": 8.0,
	# where the fire went (dead trees, broken stone); the rest is autumn
	"burned_areas": ["ember_fields", "charred_wood", "broken_keep", "crown_vault"],
	# a fissure the old fire left open: molten rock (Elements: it lights
	# what is near; water crusts it over in a hiss of steam)
	"lava": [[Vector2(-25, -11), 3.2]],
	"palette": {"grass": "7a8240", "dry": "a8864c", "sand": "8a7a62", "rock": "5a524a",
		"sea": "1a3a42", "plaster": "6e6058", "door": "3a2418", "climb": "6a4a32", "stone": "6a625a", "floor": "5a524a",
		"marble": "9a8e80", "roof": "2e2622", "glow": "ff8a3a", "lamp": "ffb060"},
	"spawn": Vector2(0, 13), "spawn_facing": Vector2(0, -1),
	"settlement": {"center": Vector2(0, 0), "radius": 18.0},
	"house_style": "timber",
	# [XZ, yaw (timber houses face the centre), cells across, cells deep, floors]
	"houses": [
		[Vector2(-12, -6), 0.0, 3, 4, 2], [Vector2(-12, 7), 0.0, 2, 3, 2], [Vector2(12, -7), 0.0, 3, 4, 2],
		[Vector2(12, 6), 0.0, 2, 3, 2], [Vector2(-4, -15), 0.0, 2, 2, 1],
		[Vector2(-11, 18), 0.0, 2, 2, 1], [Vector2(11, 17), 0.0, 2, 3, 1],
	],
	"agora": Vector2(0, 2),
	"dressing": {
		"well": Vector2(0, 2),
		"tower": [Vector2(7, -16), 2, 3],
		"stalls": [[Vector2(-6.5, -2.0), PI * 0.5], [Vector2(6.8, 7.5), -PI * 0.5]],
		"wagons": [[Vector2(6.5, -10.5), 0.0], [Vector2(-7.0, 13.5), PI * 0.5]],
		"bunting": [[Vector2(-8.5, -3.5), Vector2(8.5, -4.5), 5.4], [Vector2(-9.5, 8.5), Vector2(9.5, 8.0), 5.0],
			[Vector2(-4.0, -12.6), Vector2(5.5, -14.0), 4.6], [Vector2(-8.5, 18.5), Vector2(8.5, 17.0), 5.2]],
		"lamps": [Vector2(-3.5, 10.0), Vector2(3.5, 10.0), Vector2(-3.5, -6.0), Vector2(3.5, -6.0), Vector2(-8.0, 2.0), Vector2(8.0, 2.5)],
	},
	"areas": {
		"ember_fields": {"center": Vector2(-42, 0), "radius": 14.0},
		"charred_wood": {"center": Vector2(32, -26), "radius": 12.0},
		"broken_keep": {"center": Vector2(0, -44), "radius": 12.0},
		"old_cistern": {"center": Vector2(-26, 32), "radius": 9.0},
		"barrow_hill": {"center": Vector2(44, 16), "radius": 8.0},
		"crown_vault": {"center": Vector2(-38, -34), "radius": 6.0},
		"waystone_ash": {"center": Vector2(22, 42), "radius": 4.0},
		"waystone_frost": {"center": Vector2(-6, 40), "radius": 4.0},
		"cinder_shrine": {"center": Vector2(10, -25), "radius": 4.0},
		"field_shrine": {"center": Vector2(-34, 18), "radius": 4.0},
	},
	"shrines": ["cinder_shrine", "field_shrine"],
	# the crown vault dungeon (M2.5; scenes/region/ash_vault.gd): built away
	# from the island and reached through the door in the vault mound
	"vault": {"area": "crown_vault", "origin": Vector3(0, 40, 240), "requires": "q_ash_crown", "quest": "q_ash_vault",
		"boss": {"name": "The Ash King", "title": "Who Rang the Afterbell", "base": "cinder_knight", "color": "ff7a2a",
			"scale": 2.1, "health": 1500.0, "patterns": ["combo", "slam", "volley"]},
		"intro": [["The Ash King", "Ten years I have held the fire in this room. Ten years, so it would not leave."],
			["The Ash King", "You carry my seal. Then you came to take my crown, or to take my place. Either way, come."]],
		"hoard": {"salve": 2, "coal": 3},
		"inscription": [["", "Letters cut deep and filled with soot: HE ROSE WITH THE SUN, RULED AT ITS HEIGHT, AND BURNED WHEN IT SET."],
			["", "Three levers wait along the walls, each marked with a sun."]]},
	"camps": [
		{"area": "ember_fields", "kinds": ["ash_hound", "ash_hound", "ash_hound", "ash_hound"], "respawn_hours": 6.0},
		{"area": "broken_keep", "kinds": ["cinder_knight", "grunt", "grunt"], "respawn_hours": 10.0},
		{"area": "charred_wood", "kinds": ["ember_wisp", "ember_wisp", "ember_wisp"], "night_only": true, "respawn_hours": 12.0},
	],
	"urns": [Vector2(-5, -41), Vector2(5, -40), Vector2(-7, -48), Vector2(7, -49), Vector2(0, -52), Vector2(-2, -37)],
	"urn_item": "royal_seal",
	# mythic beasts (Creature.SPECIES), [species, area, count]
	"wildlife": {"myth": [["magma_hound", "ember_fields", 2], ["ember_drake", "charred_wood", 1]]},
	"urn_quest": "q_ash_crown",
	"idle_objective": "Walk the burned kingdom",
	"portals": [{"area": "waystone_ash", "to": "greece", "prompt": "Step through to the Aegean"},
		{"area": "waystone_frost", "to": "frost", "prompt": "Step through to the Frostmarch"}],
	"gather": [
		["ash_pepper_0", "pepper", Vector2(-36, -6), 1, 10.0], ["ash_pepper_1", "pepper", Vector2(-47, 6), 1, 10.0],
		["ash_grain_0", "grain", Vector2(-38, 8), 2, 8.0], ["ash_grain_1", "grain", Vector2(-50, -4), 2, 8.0],
		["ash_grain_2", "grain", Vector2(-30, -10), 2, 8.0],
		["ash_leaf_0", "emberleaf", Vector2(26, -20), 2, 12.0], ["ash_leaf_1", "emberleaf", Vector2(38, -30), 2, 12.0],
		["ash_leaf_2", "emberleaf", Vector2(18, 20), 1, 12.0],
		["ash_root_0", "ashroot", Vector2(30, -34), 1, 16.0], ["ash_root_1", "ashroot", Vector2(-20, -24), 1, 16.0],
		["ash_coal_0", "coal", Vector2(-6, -36), 2, 14.0], ["ash_coal_1", "coal", Vector2(16, 8), 1, 14.0],
		["ash_fish_0", "river_fish", Vector2(-21, 38.5), 1, 6.0],
	],
	"clues": [
		["clue_rope", "well_clue", Vector2(2.5, 5.5), "Examine the well rope",
			"The rope is black to the knot, as if it was lowered into fire, not water."],
		["clue_soot", "well_clue", Vector2(-24, 24), "Examine the soot trail",
			"A trail of glowing soot runs from the cistern toward the charred wood. Not footprints. Something floated."],
		["clue_vial", "well_clue", Vector2(24, -18), "Examine the cracked lamp",
			"An old street lamp, cracked open. The ember inside is gone. Lamps do not leave on their own."],
		["clue_camp", "deserter_camp", Vector2(-31, 38.5), "Look at the bedroll",
			"A bedroll against the cistern wall, still warm. Someone sleeps here, and leaves before light."],
	],
	"digs": [["barrow_cache", "barrow_cache", Vector2(46, 18), "kings_silver", 1]],
	"cisterns": [[Vector2(-26, 32), Vector2(9, 9), 3.0]],
	# the keep's front wall (south face at z=-34.8): climb it to the rampart
	"climbs": [[Vector2(-5, -34.8), 3.0, 6.0, Vector2(0, 1)]],
	"caches": [["keep_rampart", Vector2(-5, -35.4), 6.0, {"salve": 2, "coal": 2}]],
	"npcs": {
		"aldric": {"name": "Aldric", "title": "Seneschal of Ash", "look": ["scholar", "parted", "b8b0a8"],
			"idle": ["The king kept a fire in every window. Now the windows keep the fire.", "I do not sleep. Someone in this kingdom ought to stay awake."],
			"greet": ["You walk like someone who has seen a crown before.", "Late, stranger. Even the ash is resting."],
			"schedule": [[6.0, Vector2(0, -9), "pray"], [12.0, Vector2(-2, 3), "talk"], [16.0, Vector2(0, -9), "pray"], [21.0, Vector2(-3, -12), "torch"]],
			"talk": [["Aldric", "Before you go anywhere: do you know where you are?"],
				{"speaker": "Aldric", "text": "This was the Kingdom of Ash. It burned the night the king rang a bell that should have stayed silent.", "choices": [
					{"id": "bell", "text": "What bell?", "effects": {"flag": "ash_knows_bell"},
						"then": [["Aldric", "The Afterbell. Every kingdom has one, and every king is told never to ring it. Ours did."]]},
					{"id": "king", "text": "What happened to the king?",
						"then": [["Aldric", "He is in his keep. He is also not. You will understand if you go there, and I hope you do not."]]}]}]},
		"bryn": {"name": "Bryn", "title": "Farmer of the Ember Fields", "look": ["forest", "buns", "6a3a1a"],
			"idle": ["The fields still burn under the soil. Pepper loves it. Nothing else does.", "Hounds howl at the moon here. There is no moon. They howl anyway."],
			"greet": ["Mind your boots, the ground is hot.", "Evening. Do not walk the fields tonight."],
			"schedule": [[5.0, Vector2(-26, 2), "tend"], [18.0, Vector2(-10, 2), "sit"], [22.0, Vector2(-12, 7), "home"]],
			"talk": [["Bryn", "You look hungry. Everyone does, here."],
				{"speaker": "Bryn", "text": "There is grain in the west field if the hounds let you near it. Want some advice?", "choices": [
					{"id": "yes", "text": "Please.", "effects": {"flag": "bryn_advice"},
						"then": [["Bryn", "Two handfuls of grain make bread. Bread keeps you on your feet. Pepper and coal and grain make a stew that makes you angry, in a useful way."]]},
					{"id": "no", "text": "I'll manage.",
						"then": [["Bryn", "Everyone says that. Then they eat ash."]]}]}]},
		"tamsin": {"name": "Tamsin", "title": "Herbalist", "look": ["scholar", "long", "3a2a1a"],
			"idle": ["Emberleaf heals, if you pick it before it remembers it is on fire.", "Bring me ash root and coal and I can make something that wakes the dead. Almost."],
			"greet": ["Do not touch the jars.", "You smell of smoke. We all do."],
			"schedule": [[7.0, Vector2(9, 3), "work"], [13.0, Vector2(2, 4), "talk"], [14.0, Vector2(9, 3), "work"], [20.0, Vector2(12, 6), "home"]],
			"talk": [["Tamsin", "If you are hurt, say so. I do not like guessing."],
				{"speaker": "Tamsin", "text": "Do you want to learn salves, or would you rather buy them?", "choices": [
					{"id": "learn", "text": "Teach me.", "effects": {"flag": "tamsin_taught"},
						"then": [["Tamsin", "Two emberleaves, crushed, no water. That is a salve. Open your satchel; you can do it anywhere."]]},
					{"id": "buy", "text": "I'd rather buy.",
						"then": [["Tamsin", "There is nothing to buy with, stranger. Coins burned too. Learn."]]}]}]},
		"corvin": {"name": "Corvin", "title": "Gravedigger", "look": ["shadow", "parted", "2a2a2a"],
			"idle": ["I dig. The ground is warm, so the dead do not mind.", "Every grave in this kingdom has the same date on it."],
			"greet": ["Not yet, friend. Not yet.", "Night shift. My favourite."],
			"schedule": [[6.0, Vector2(14, 10), "work"], [12.0, Vector2(3, 4), "talk"], [15.0, Vector2(14, 10), "work"], [22.0, Vector2(12, 6), "home"]],
			"talk": [["Corvin", "You are not dead. Good. I am out of room."],
				{"speaker": "Corvin", "text": "Want to hear the only joke left in Ash?", "choices": [
					{"id": "yes", "text": "Go on.",
						"then": [["Corvin", "What did the king say to the bell? ...Nothing. That was the problem. He said nothing and rang it."]]},
					{"id": "no", "text": "No.", "effects": {"flag": "corvin_sulks"},
						"then": [["Corvin", "Then dig your own graves."]]}]}]},
		"ysolde": {"name": "Ysolde", "title": "Knight-Captain", "look": ["shadow", "buns", "8a2a12"],
			"idle": ["Keep your blade clean. The knights in the keep do not.", "Night watch. Someone has to."],
			"greet": ["Stay on the road.", "Halt. Ah. Carry on."],
			"idle_if": {"ash_deserter_covered": ["You lied to me about the cistern. I have not forgotten.", "Do not come near my watch fire."],
				"ash_deserter_reported": ["You did your duty. It does not feel like it, does it?", "Quiet night. He would have hated it."]},
			"schedule": [[6.0, Vector2(7, 17), "patrol"], [12.0, Vector2(4, 4), "talk"], [16.0, Vector2(7, 17), "patrol"], [23.0, Vector2(-3, -12), "home"]],
			"talk": [["Ysolde", "You fight. I can tell from your shoulders."],
				{"speaker": "Ysolde", "text": "The cinder knights were my brothers. If you meet one, will you hold back?", "choices": [
					{"id": "spare", "text": "I'll try to.", "effects": {"flag": "ysolde_hope"},
						"then": [["Ysolde", "You cannot. But thank you for saying it."]]},
					{"id": "no", "text": "No.",
						"then": [["Ysolde", "Good. Neither would they."]]}]}]},
		"pip": {"name": "Pip", "title": "Orphan", "look": ["forest", "parted", "c88a3a"],
			"idle": ["Did you see a dog? He is grey. Everything is grey. He is greyer.", "I am not scared of the dark. I am scared of the light under the ground."],
			"greet": ["Hi! Are you a knight?", "Shh. I am hiding from bedtime."],
			"idle_if": {"ash_deserter_reported": ["They say the man from the cistern is gone. He gave me bread once.", "Bedtime is boring."]},
			"schedule": [[8.0, Vector2(4, 8), "tend"], [13.0, Vector2(-1, 5), "talk"], [18.0, Vector2(4, 8), "tend"], [21.0, Vector2(12, 6), "home"]],
			"talk": [["Pip", "Are you a knight? You have a sword. Knights have swords."],
				{"speaker": "Pip", "text": "Can you promise to bring the king back?", "choices": [
					{"id": "promise", "text": "I promise.", "effects": {"flag": "pip_promise"},
						"then": [["Pip", "Everyone promises. You look like you mean it. I will wait right here. Mostly here."]]},
					{"id": "honest", "text": "I can't promise that.",
						"then": [["Pip", "Oh. That is the first true thing anyone has said to me in a week."]]}]}]},
	},
}

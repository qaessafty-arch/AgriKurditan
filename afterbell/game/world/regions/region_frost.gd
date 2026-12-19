class_name RegionFrost
extends RefCounted
## The Frostmarch: the snow territory, reached through a waystone in the
## Kingdom of Ash.
##
## A high, cold island under deep snow. Rimehold is a hamlet of timber
## houses with snow on the roofs, round a frozen well. The frozen lake lies
## to the north-west: its ice carries you, and you slide on it. A ring of
## rune stones stands on the northern rise; pines crowd the hollows; the
## wolves den on the south-east slope; a cairn ridge looks out east.
##
## Same RegionData layout as the others, plus:
##   snow:     0..1, how deep the region lies under snow (Weather.snow):
##             the ground is snow everywhere it is not rock, stone or ice
##   ponds:    [[centre XZ, radius]] frozen water: walkable, slippery ice
##   wildlife: what lives here (scenes/region/region.gd _place_wildlife)
## (FrostKit builds the rune ring, the cairns, the frozen well and the ice.)

const DATA := {
	"name": "The Frostmarch", "dim": "frost", "chapter": 1, "seed": 211,
	"kit": "frost", "snow": 1.0, "night_floor": 0.32, "size": 160.0, "island_radius": 62.0, "relief": 10.0,
	"palette": {"grass": "6a7458", "dry": "8a8a72", "sand": "5a5a5e", "rock": "4a4e58",
		"sea": "16303e", "plaster": "a8a294", "door": "3a2a1e", "climb": "5a4a3a", "stone": "b4b8c0", "floor": "9a9ea6",
		"marble": "b8bcc4", "roof": "3a3430", "glow": "8fd8ff", "lamp": "ffc070"},
	"spawn": Vector2(0, 13), "spawn_facing": Vector2(0, -1),
	"settlement": {"center": Vector2(0, 0), "radius": 17.0},
	"house_style": "timber",
	# [XZ, yaw, cells across, cells deep, floors]
	"houses": [
		[Vector2(-11, -6), 0.0, 3, 4, 2], [Vector2(11, -6), 0.0, 3, 3, 2],
		[Vector2(-11, 8), 0.0, 2, 3, 1], [Vector2(11, 8), 0.0, 2, 3, 1], [Vector2(0, -14), 0.0, 2, 2, 1],
	],
	"agora": Vector2(0, 2),
	"dressing": {
		"well": Vector2(0, 2),
		"wagons": [[Vector2(6.5, -11.0), 0.0]],
		"lamps": [Vector2(-3.5, 9.0), Vector2(3.5, 9.0), Vector2(-3.5, -5.0), Vector2(3.5, -5.0)],
	},
	"areas": {
		"frozen_lake": {"center": Vector2(-30, -22), "radius": 13.0},
		"rune_circle": {"center": Vector2(4, -42), "radius": 9.0},
		"pine_hollow": {"center": Vector2(36, -22), "radius": 10.0},
		"wolf_den": {"center": Vector2(30, 30), "radius": 7.0},
		"cairn_ridge": {"center": Vector2(46, 4), "radius": 7.0},
		"waystone_frost": {"center": Vector2(-24, 40), "radius": 4.0},
		"rime_shrine": {"center": Vector2(-44, 10), "radius": 4.0},
		"ridge_shrine": {"center": Vector2(16, -28), "radius": 4.0},
	},
	"shrines": ["rime_shrine", "ridge_shrine"],
	"ponds": [[Vector2(-30, -22), 10.5]],
	"wildlife": {"wolf": "frost_wolf", "wolves": 3, "den": "wolf_den", "eagles": 1, "piranhas": 0,
		"myth": [["rime_hound", "pine_hollow", 2]]},
	"camps": [
		{"area": "rune_circle", "kinds": ["grunt", "grunt", "brute"], "respawn_hours": 8.0},
		{"area": "cairn_ridge", "kinds": ["stalker", "stalker"], "night_only": true, "respawn_hours": 12.0},
	],
	"urns": [],
	"urn_item": "",
	"idle_objective": "Cross the Frostmarch",
	"portals": [{"area": "waystone_frost", "to": "ash", "prompt": "Step through to the Kingdom of Ash"}],
	"gather": [
		["frost_fish_0", "river_fish", Vector2(-24, -14), 1, 6.0], ["frost_fish_1", "river_fish", Vector2(-36, -28), 1, 6.0],
		["frost_coal_0", "coal", Vector2(8, -40), 1, 14.0],
	],
	"npcs": {
		"hrafna": {"name": "Hrafna", "title": "Ice Fisher", "look": ["forest", "buns", "c8c0b0"],
			"idle": ["Cut the hole small. The lake is generous, not stupid.", "The ice sings at night. Do not answer it."],
			"greet": ["Mind the ice, it bites.", "Cold night. Fish are slow; so am I."],
			"schedule": [[6.0, Vector2(-20, -14), "tend"], [13.0, Vector2(-2, 4), "talk"], [15.0, Vector2(-20, -14), "tend"], [20.0, Vector2(-11, 8), "home"]],
			"talk": [["Hrafna", "You came through the waystone. From the burned place?"],
				{"speaker": "Hrafna", "text": "The lake is frozen to the bed this year. Want to know how to cross it?", "choices": [
					{"id": "yes", "text": "Tell me.", "effects": {"flag": "hrafna_ice"},
						"then": [["Hrafna", "Short steps. Never sprint on it: you will not stop where you mean to."]]},
					{"id": "no", "text": "I'll find out.",
						"then": [["Hrafna", "Everyone does. Usually on their back."]]}]}]},
		"eskil": {"name": "Eskil", "title": "Warden of Rimehold", "look": ["shadow", "parted", "3a3a3a"],
			"idle": ["The wolves come down when the snow is deep. It is deep.", "Keep to the paths. The snow will hold you up there."],
			"greet": ["Stay where the snow is trodden.", "Halt. Ah. Warm yourself, then go."],
			"schedule": [[6.0, Vector2(0, 16), "patrol"], [12.0, Vector2(3, 4), "talk"], [16.0, Vector2(0, 16), "patrol"], [23.0, Vector2(11, -6), "home"]],
			"talk": [["Eskil", "You look like you can swing a blade. Good."],
				{"speaker": "Eskil", "text": "Something lit the rune stones on the rise. Will you look?", "choices": [
					{"id": "yes", "text": "I'll look.", "effects": {"flag": "eskil_runes"},
						"then": [["Eskil", "Go by day. The stones are worse at night, and so is everything near them."]]},
					{"id": "no", "text": "Not yet.",
						"then": [["Eskil", "Then stay by the well and keep it from freezing. That is a job too."]]}]}]},
	},
}

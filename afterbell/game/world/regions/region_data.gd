class_name RegionData
extends RefCounted
## Open regions as data. Positions are X/Z on the terrain (metres); the
## builder drops them onto the ground with RegionBuilder.height_at().
##
## Greece, the Aegean Isles: a harbour village on a hilly island. The
## settlement sits on flattened ground at the centre; an olive grove to
## the west, hillside ruins with urns to the north, a watchtower on the
## southern ridge and the sea gate on the eastern cliffs.

const REGIONS := {
	"greece": {
		"name": "The Aegean Isles", "dim": "greece", "chapter": 3, "seed": 31,
		"size": 160.0, "island_radius": 66.0, "relief": 9.0,
		"spawn": Vector2(0, 14), "spawn_facing": Vector2(0, -1),
		"wildlife": {"myth": [["minotaur", "ruins", 1], ["pegasus", "olive_grove", 1]],
			"sea": [["tide_orca", "sea_gate", 1]]},
		"settlement": {"center": Vector2(0, 0), "radius": 20.0},
		"houses": [
			# [XZ, 0 = long side along X / 1.57 = along Z, GreekHouse type]
			[Vector2(-12, -8), 0.0, "long"], [Vector2(-13, 5), 0.0, "cottage"], [Vector2(12, -9), 0.0, "tower"],
			[Vector2(13, 6), 0.0, "cottage"], [Vector2(-4, -15), 1.57, "tower"], [Vector2(6, 15), 1.57, "cottage"],
		],
		"temple": Vector2(0, -12),
		"forge": Vector2(10, 0),
		"agora": Vector2(0, 2),
		"areas": {
			"olive_grove": {"center": Vector2(-44, 4), "radius": 14.0},
			"ruins": {"center": Vector2(6, -46), "radius": 12.0},
			"watchtower": {"center": Vector2(8, 46), "radius": 6.0},
			"sea_gate": {"center": Vector2(52, -6), "radius": 5.0},
			"colossus_shore": {"center": Vector2(38, 30), "radius": 12.0},
			"waystone_aegean": {"center": Vector2(-30, -28), "radius": 4.0},
			"hermes_shrine": {"center": Vector2(26, -28), "radius": 4.0},
			"hill_shrine": {"center": Vector2(-36, 34), "radius": 4.0},
		},
		# M2.3: shrines to attune; fast travel goes between attuned ones.
		"shrines": ["hermes_shrine", "hill_shrine"],
		"camps": [
			{"area": "olive_grove", "kinds": ["grunt", "grunt", "grunt", "grunt"], "respawn_hours": 6.0},
			{"area": "ruins", "kinds": ["grunt", "brute"], "respawn_hours": 8.0},
			{"area": "watchtower", "kinds": ["caster", "caster"], "night_only": true, "respawn_hours": 24.0},
		],
		"urns": [Vector2(2, -42), Vector2(10, -44), Vector2(4, -50), Vector2(12, -49), Vector2(0, -47), Vector2(9, -53)],
		"urn_item": "old_bronze",
		"urn_quest": "q_bronze",
		"gate": {"prompt": "Cross to Crete", "requires": "q_talos_gate", "done_objective": "Cross the sea gate to Crete"},
		"beacon": {"quest": "q_night_watch", "lit": "until_done"},
		"idle_objective": "Explore the isles",
		"portals": [{"area": "waystone_aegean", "to": "echo", "prompt": "Step into the Echo Realm"}],
		# Stage 4: a vault in the ruins sealed by a wall only a Titan can
		# break, and Talos's bronze watchman on the south-east shore.
		"titan_vault": {"id": "greece_vault", "door": Vector2(-2, -50), "facing": Vector2(1, 0)},
		"colossus": {"area": "colossus_shore", "name": "The Bronze Watchman", "title": "Colossus of Talos",
			"base": "brute", "scale": 4.5, "health": 2600.0, "color": "c8873a",
			"patterns": ["slam", "combo", "volley", "dash"],
			"reward": {"xp": 600, "essence": 30, "item": "epic"}},
		"olives": 22,
		# NPCs: look (outfit variant, hair, hair colour), and a schedule of
		# [hour, position] entries: from that hour they walk to that spot.
		"npcs": {
			"ione": {"name": "Ione", "title": "Priestess", "look": ["scholar", "long", "1a1410"],
				"idle": ["The gods are quiet this year. That frightens me more than thunder.", "Light a lamp at the shrine if you cannot sleep. I will not ask why."],
				"greet": ["The shrine is open to you, traveller.", "You walk late. The gods are watching too."],
				"schedule": [[6.0, Vector2(0, -8), "pray"], [12.0, Vector2(-2, 2), "talk"], [15.0, Vector2(0, -8), "pray"], [21.0, Vector2(1, -13), "torch"]]},
			"kleon": {"name": "Kleon", "title": "Shepherd", "look": ["forest", "parted", "5a3a20"],
				"idle": ["The sheep know weather before the sky does.", "Even shepherds sleep. Mostly."],
				"greet": ["Mind the ewes, they bite.", "Evening. The flock is in, thank the gods."],
				"schedule": [[5.0, Vector2(-26, 4), "tend"], [18.0, Vector2(-11, 1), "sit"], [22.0, Vector2(-13, 5), "home"]]},
			"thalia": {"name": "Thalia", "title": "Smith", "look": ["shadow", "buns", "8a2a12"],
				"idle": ["Mind the sparks.", "The forge is banked for the night. Come back at first light."],
				"greet": ["Blade needs an edge? Later. Hands are full.", "Forge is cold. So am I."],
				"schedule": [[7.0, Vector2(8, 2), "work"], [13.0, Vector2(2, 3), "talk"], [14.0, Vector2(8, 2), "work"], [20.0, Vector2(13, 6), "home"]]},
			"doros": {"name": "Doros", "title": "Captain of the Watch", "look": ["shadow", "parted", "2a2a2a"],
				"idle": ["Keep your blade clean and your eyes open.", "Quiet night. I do not trust quiet nights."],
				"greet": ["Stay on the road, stranger.", "Halt. Ah, it is you. Carry on."],
				"schedule": [[6.0, Vector2(0, 18), "patrol"], [12.0, Vector2(3, 4), "talk"], [16.0, Vector2(0, 18), "patrol"], [23.0, Vector2(6, 15), "home"]]},
		},
	},
	"echo": ECHO,
	"ash": RegionAsh.DATA,
	"frost": RegionFrost.DATA,
}


const ECHO := {
	"name": "The Echo Realm", "dim": "echo", "chapter": 2, "seed": 77,
	"kit": "echo", "night_floor": 0.35, "size": 160.0, "island_radius": 58.0, "relief": 7.0,
	"palette": {"grass": "8a93c0", "dry": "a098c0", "sand": "c4c4dc", "rock": "9a98ae",
		"sea": "1a2148", "plaster": "b8bccc", "stone": "8a8ea0", "floor": "7c8094",
		"marble": "c4c8d8", "roof": "3a3f5a", "glow": "7fa8ff", "lamp": "8fd0ff"},
	"spawn": Vector2(0, 13), "spawn_facing": Vector2(0, -1),
	"wildlife": {"myth": [["shade_hound", "shard_field", 2]]},
	"settlement": {"center": Vector2(0, 0), "radius": 16.0},
	"houses": [[Vector2(-11, -4), 0.0], [Vector2(11, -4), 0.0], [Vector2(-7, 9), 1.57], [Vector2(7, 9), 1.57]],
	"lighthouse": Vector2(0, -7),
	"agora": Vector2(0, 3),
	"areas": {
		"shard_field": {"center": Vector2(-36, 8), "radius": 12.0},
		"drowned_choir": {"center": Vector2(18, -36), "radius": 9.0},
		"tide_steps": {"center": Vector2(34, 24), "radius": 8.0},
		"reef": {"center": Vector2(-24, -32), "radius": 8.0},
		"waystone_echo": {"center": Vector2(26, 2), "radius": 4.0},
		"choir_shrine": {"center": Vector2(-6, 38), "radius": 4.0},
		"reef_shrine": {"center": Vector2(-44, -10), "radius": 4.0},
	},
	"shrines": ["choir_shrine", "reef_shrine"],
	"camps": [
		{"area": "shard_field", "kinds": ["stalker", "stalker", "stalker", "grunt"], "respawn_hours": 6.0},
		{"area": "reef", "kinds": ["swarm", "swarm", "swarm", "swarm", "swarm"], "respawn_hours": 4.0},
		{"area": "drowned_choir", "kinds": ["caster", "caster"], "night_only": true, "respawn_hours": 24.0},
	],
	"urns": [Vector2(-30, 2), Vector2(-42, 4), Vector2(-38, 15), Vector2(-31, 12), Vector2(-44, 11), Vector2(-35, -1)],
	"urn_item": "echo_shard",
	"urn_look": "crystal",
	"urn_quest": "q_echo_light",
	"crystals": 20,
	"beacon": {"quest": "q_echo_light", "lit": "after_done"},
	"idle_objective": "Listen to the realm",
	"portals": [{"area": "waystone_echo", "to": "greece", "prompt": "Step through to the Aegean"}],
	"minibosses": [
		{"id": "hollow_hound", "area": "tide_steps", "flag": "hound_defeated",
			"name": "The Hollow Hound", "title": "What the Tide Remembers", "base": "stalker", "scale": 2.1,
			"health": 900.0, "color": "7f6bff", "patterns": ["dash", "combo", "volley"],
			"reward": {"xp": 250, "essence": 20, "item": "epic"}},
	],
	"npcs": {
		"maren": {"name": "Maren", "title": "Keeper of the Light", "look": ["scholar", "long", "c8c8d0"],
			"idle": ["Every voice that was ever lost washes up here. We listen so they are not lost twice.", "The lamp is the only thing here that does not echo. Sit by it if you need quiet."],
			"greet": ["Listen before you speak here.", "The lamp is lit. You are welcome by it."],
			"schedule": [[6.0, Vector2(0, -3), "pray"], [12.0, Vector2(-3, 3), "talk"], [16.0, Vector2(0, -3), "pray"], [21.0, Vector2(1, -4), "torch"]]},
		"osk": {"name": "Osk", "title": "Novice Listener", "look": ["forest", "parted", "3a2a1a"],
			"idle": ["I heard my grandmother laugh in the shard field yesterday. She has been gone nine years.", "Maren says not to answer the voices. I answer them anyway, quietly."],
			"greet": ["Did you hear that? No? Good.", "Shh. The choir is starting."],
			"schedule": [[7.0, Vector2(-14, 4), "tend"], [13.0, Vector2(-2, 4), "talk"], [17.0, Vector2(-14, 4), "tend"], [22.0, Vector2(-11, -1), "home"]]},
		"sefa": {"name": "Sefa", "title": "Cartographer of Echoes", "look": ["shadow", "buns", "6a3a8a"],
			"idle": ["Maps of this place go out of date while you draw them. I draw anyway.", "At night the drowned choir sings. I have mapped every note."],
			"greet": ["Stand still, you are in my sightline.", "Careful where you step. The ground moved again."],
			"schedule": [[8.0, Vector2(9, -1), "work"], [12.0, Vector2(3, 4), "talk"], [15.0, Vector2(12, 3), "work"], [20.0, Vector2(8, 6), "home"]]},
	},
}


## A land's data: a realm's from REGIONS, a wild tile's from WildLands.
static func region(id: String) -> Dictionary:
	if REGIONS.has(id):
		return REGIONS[id]
	return WildLands.data(id)


static func is_unlocked(id: String) -> bool:
	var r := region(id)
	return not r.is_empty() and Campaign.unlocked_chapter >= int(r.chapter)

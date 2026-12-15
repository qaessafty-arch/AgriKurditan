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
		"settlement": {"center": Vector2(0, 0), "radius": 20.0},
		"houses": [
			[Vector2(-12, -8), 0.0], [Vector2(-13, 5), 0.0], [Vector2(12, -9), 0.0],
			[Vector2(13, 6), 0.0], [Vector2(-4, -15), 1.57], [Vector2(6, 15), 1.57],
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
		},
		"camps": [
			{"area": "olive_grove", "kinds": ["grunt", "grunt", "grunt", "grunt"], "respawn_hours": 6.0},
			{"area": "ruins", "kinds": ["grunt", "brute"], "respawn_hours": 8.0},
			{"area": "watchtower", "kinds": ["caster", "caster"], "night_only": true, "respawn_hours": 24.0},
		],
		"urns": [Vector2(2, -42), Vector2(10, -44), Vector2(4, -50), Vector2(12, -49), Vector2(0, -47), Vector2(9, -53)],
		"urn_item": "old_bronze",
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
				"schedule": [[6.0, Vector2(0, -8)], [12.0, Vector2(-2, 2)], [15.0, Vector2(0, -8)], [21.0, Vector2(1, -13)]]},
			"kleon": {"name": "Kleon", "title": "Shepherd", "look": ["forest", "parted", "5a3a20"],
				"idle": ["The sheep know weather before the sky does.", "Even shepherds sleep. Mostly."],
				"schedule": [[5.0, Vector2(-26, 4)], [18.0, Vector2(-11, 1)], [22.0, Vector2(-13, 5)]]},
			"thalia": {"name": "Thalia", "title": "Smith", "look": ["shadow", "buns", "8a2a12"],
				"idle": ["Mind the sparks.", "The forge is banked for the night. Come back at first light."],
				"schedule": [[7.0, Vector2(8, 2)], [13.0, Vector2(2, 3)], [14.0, Vector2(8, 2)], [20.0, Vector2(13, 6)]]},
			"doros": {"name": "Doros", "title": "Captain of the Watch", "look": ["shadow", "parted", "2a2a2a"],
				"idle": ["Keep your blade clean and your eyes open.", "Quiet night. I do not trust quiet nights."],
				"schedule": [[6.0, Vector2(0, 18)], [12.0, Vector2(3, 4)], [16.0, Vector2(0, 18)], [23.0, Vector2(6, 15)]]},
		},
	},
}


static func region(id: String) -> Dictionary:
	return REGIONS.get(id, {})


static func is_unlocked(id: String) -> bool:
	var r := region(id)
	return not r.is_empty() and Campaign.unlocked_chapter >= int(r.chapter)

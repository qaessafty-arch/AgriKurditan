# Ascension progress

Offline-only scope (see 00_INDEX.md). Each entry: what was built, how it
was tested, and what is still missing. "Tested" means the headless suite
(`tools/run_tests.sh`) plus screenshots from the real renderer; nothing has
been run on a phone in this environment.

## Stage 1: RPG data layer (done)

Built:
- `rpg/attributes.gd`: STR, AGI, VIT, INT, Dimensional. 2 points per level,
  up to 40 spent per attribute; reset refunds.
- `rpg/item_db.gd`: 7 gear slots (head, chest, hands, legs, feet, charm,
  relic; the blade is the 8th), 14 base items with an implicit stat, 20
  affixes (including attribute affixes), rarities Common to Mythic, item
  level from the chapter, seeded loot rolls, tempering (5 ranks, essence),
  salvage, save validation that rejects impossible values.
- `rpg/inventory.gd`: 60-slot bag, equip/unequip, salvage, temper.
- `Campaign`: `stat()` now sums skills + attributes + gear, so every
  existing system (health, energy, blade damage, crit, cooldowns, armour,
  Blink range...) reads gear and attributes without further changes.
  Save version 2; version 1 saves migrate (points granted for the level
  reached, empty bag).
- Loot: 12% per ordinary enemy, two Rare-or-better pieces per Warden;
  late Wardens can drop Mythic. New items fill empty slots automatically.
- Menu: new Character and Gear tabs in the loadout panel.

Tested: `tests/unit/test_rpg.gd` (13 tests: attribute math, level points,
seeded rolls, 600 rolls validated, rarity odds, tampering rejected,
inventory rules, JSON round trip, v1 migration, gear raising real blade
damage and player health); the chapter end-to-end test now checks the
Warden drop. Screenshots of both tabs checked.

Missing: item icons (text only); no compare-to-equipped view.

## Stage 2: combat depth (done)

Built:
- Guard and parry (`PlayerCombat.set_guard`, rules in
  `CombatResolver.guard_outcome`): front 150° arc, 20% chip, stamina cost
  (double for heavy hits), guard break, parry window 0.18 s that stuns the
  attacker 1.3 s and restores energy. Guarding slows movement. New GUARD
  input on keyboard, mouse, gamepad and a touch button.
- Charged strikes: hold attack after a swing; release for up to 1.8x.
- Aerial strikes (two per jump) and a plunge that hits around the landing.
- Weapon families (`combat/weapon_family.gd`): sword, spear, axe, twin
  blades, staff, each with chain, charged, aerial and plunge moves; two new
  weapons (Bronze Lance, Ch 3; Sunreed Staff, Ch 4); each family has its own
  silhouette in hand (twin blades use both hands).
- Skills: Warden Stance (cheaper blocks), Riposte (longer parry window).

Tested: `tests/unit/test_combat_depth.gd` (11 tests, including parry,
block, guard break, back hits, charged damage, air strikes and plunge,
spear reach and staff energy on real nodes); weapon preview screenshot.

Missing: the animation library has one sword swing and no block pose, so
families differ by timing, reach, arc and slash shape, and the guard pose
reuses a spell stance; enemies do not yet guard or parry themselves.

## Stage 3: first open region, the Aegean Isles (done)

Built:
- `world/sim/world_clock.gd`: a 16-minute day, sun and moon, dawn, dusk and night
  phases, and weather that holds for six in-game hours (clear, cloudy or rain).
  The weather is seeded, so the same hour always gives the same weather.
- `quests/quest_db.gd` and `quests/quest_log.gd`: quests as data. Step types are
  talk, kill, collect and reach, with optional area and night conditions,
  prerequisite quests, rewards and dialogue. Loading a quest save checks it.
- `world/regions/`: a heightmap island. The visible terrain and its collision
  come from the same height function. It holds a sea, a flat settlement (six
  houses, a temple with columns, a forge, a fountain square, street lamps lit
  at night), an olive grove, hillside ruins, a watchtower on the ridge and the
  sea gate.
- `world/npc.gd`: four villagers with their own looks and daily schedules.
  They walk between spots by the hour and have quest markers (`!` to give,
  `?` to hand in).
- `world/breakable.gd`: urns that stay broken. Their ids are saved in
  `Campaign.world.destroyed`.
- `scenes/region/region.gd`:
  - Day/night drives the sun, sky, exposure, stars and lamps.
  - Rain particles follow the weather.
  - Enemy camps: the grove and ruins camps return six or eight in-game hours
    after they are cleared; watchtower casters come only at night.
  - Four quests. The main one ends at the sea gate, which leads into
    Chapter Three.
  - A rest bench skips to nightfall or to morning.
  - Loot, pause and loadout work as they do in chapters.
- Save: the version 2 save gained optional `quests` and `world` keys, and older
  saves still load.
- Entry: "Explore · The Aegean Isles" in chapter select, unlocked when Chapter
  Three is. This is a menu entry, not a 3D academy hub.

Fixed on the way: characters that start on the ground and never leave it
(the villagers) stood in a T-pose. The animator's ground/air transition never
got its first request. `PlayerAnimator.setup` now sets it, which affects every
character. Also fixed: a chapter lambda on an autoload signal that stayed
connected after the scene was freed.

Tested:
- `tests/unit/test_world_sim.gd`, 10 tests: clock, sun, weather, schedules,
  quest order, area and night conditions, rejecting bad quest saves, save round
  trip of world state, older saves without the new keys, terrain layout, and
  the chapter-select entry.
- `tests/unit/test_zz_region.gd`, 7 tests run in the real scene: the player
  stands on the terrain; NPCs walk their schedule; the main quest goes from talk
  to reach to the gate opening; the grove quest is finished by killing that
  camp, and the camp returns after its timer; an urn stays broken across a save
  and reload; the night watch only counts at night; resting changes the time
  and the day.
- Full suite: 126 tests, 0 failed. Day, night and villager screenshots
  checked.

Missing:
- Buildings are modelled from boxes and cylinders, with no windows or
  interiors.
- NPCs walk in straight lines with no pathfinding (their routes are short and
  clear).
- No rain on surfaces and no wind.
- The academy hub is a menu entry, not a 3D place.

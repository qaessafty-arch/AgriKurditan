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

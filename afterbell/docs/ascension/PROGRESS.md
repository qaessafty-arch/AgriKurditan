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

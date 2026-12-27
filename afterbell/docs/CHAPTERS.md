# AFTERBELL: the 12-chapter campaign

> History. This game was deleted on 2026-12-27 (F93); nothing here is in the app.

How the full game is put together: which files hold what, how a chapter
plays, and how to add or rebalance content. The story is in `STORY.md`.

## Flow

1. **Title screen.** Continue, New Game, Chapters (after Chapter 1), Settings, Credits.
2. **Chapter 1** (`scenes/main/main.tscn`): the hand-built courtyard and the
   Veil, i.e. the original vertical slice. Bringing the three echoes home
   completes the chapter, grants the Veil Blade and opens a gate by the
   fountain to Chapter 2.
3. **Chapters 2 to 12** (`scenes/chapter/chapter.tscn`): one generated world each:
   ten mythological worlds (Mesopotamia, Greece, Egypt, Norse, Persia, Celtic,
   Japan, China, Maya, Slavic), then the First Gate.
   - The chapter card, then the intro dialogue.
   - Walk the route. Each of the three arenas seals behind barriers and
     sends waves of Hollows (1, 2 and 2 waves).
   - Two lore stones (journal entries) and three echo shards per world.
   - In the guardian's arena: intro dialogue, then a two-phase boss fight
     (phase two at 50% health, with summons).
   - The boss outro, rewards (a power and/or a blade, plus a skill point)
     and the chapter outro.
   - Step through the exit gate. A results panel shows the time, kills,
     shards, XP and rewards. Continue goes to the next chapter.
4. **After Chapter 12**: the epilogue and credits roll (`ui/menus/ending_screen.gd`).

When the player is downed, they return to the entrance of the current arena
and the fight resets. Falling off a sky island returns them to the last safe
ground.

## Files

| Area | Files |
|---|---|
| Chapter table: story, enemies, bosses, rewards, lore | `campaign/chapter_data.gd` |
| Powers and blades | `campaign/arsenal.gd` |
| Skill tree (3 branches, 16 nodes) | `campaign/skill_tree.gd` |
| Campaign state: chapter, XP, level, skills, loadout, journal; saved separately from the slice save | `autoload/campaign.gd` |
| Look of each world: sky, fog, sun, palette, props, weather, ambience | `world/dimension_styles.gd` |
| Level generator: route, arenas, sky islands with blink gaps, props, colliders | `world/dimension_builder.gd`, `world/barrier.gd`, `world/pickup.gd` |
| Chapter flow | `scenes/chapter/chapter.gd` |
| Enemies (grunt, caster, brute, swarm, stalker, sentinel) and bosses | `enemies/enemy.gd`, `enemies/boss.gd`, `combat/projectile.gd`, `vfx/telegraph.gd` |
| Sword, combo chain (4th strike via a skill), crits, execute, cleave, slash arcs | `player/sword.gd`, `player/player_combat.gd`, `shaders/slash.gdshader`, `vfx/vfx.gd` |
| Powers | `abilities/powers/*.gd` (each extends `abilities/ability.gd`) |
| HUD: boss bar, XP bar, dialogue, chapter card, power and ultimate buttons | `ui/hud/` |
| Menus: chapter select, loadout (Skills, Powers, Blades, Journal), results, ending | `ui/menus/` |
| Sound: effects, one ambience per world, combat and boss music | `tools/audiogen/build_campaign.py` → `game/assets/audio/` |

## Powers (one unlocked per chapter)

| Ch | Power | Button | Effect |
|---|---|---|---|
| 1 | Veil Pulse | PULSE | Shockwave around you |
| 2 | Crescent Wave | WAVE | Piercing crescent of moonlight (Mesopotamia) |
| 3 | Shatter Dash | DASH | Untouchable dash that cuts through (Greece) |
| 4 | Lantern Flare | FLARE | Stuns everything nearby (Egypt) |
| 5 | Ember Ward | WARD | Absorbs 60 damage, burns attackers (Norse) |
| 6 | Mirror Double | DOUBLE | A decoy that draws aggro, then shatters (Persia) |
| 7 | Thorn Snare | SNARE | Roots hold and bleed a group (Celtic) |
| 8 | Warbrand | BRAND | Foxfire blade: +50% damage, every cut burns (Japan) |
| 9 | Ink Stillness | STILL | Enemies and their bolts at quarter speed (China) |
| 10 | Storm Call | STORM | Lightning on up to five enemies (Maya) |
| 11 | Afterbell Toll | TOLL | Ultimate, charged by fighting: huge shockwave, stun, heal |

Two powers are equipped (slots A and B) plus the ultimate. Change them in
Loadout, which you open from the pause menu. Keyboard: R, T, G. Gamepad:
bumper and both triggers.

## Weapons

Each weapon belongs to a family with its own moveset (`combat/weapon_family.gd`):
sword (balanced), spear (long narrow thrusts), axe (slow, crushing), twin
blades (fast four-cut chain, one blade per hand) and staff (sweeps; hits
restore energy).

| Weapon | Chapter | Family | Special |
|---|---|---|---|
| Veil Blade | 1 | sword | — |
| Bronze Lance | 3 | spear | — |
| Sunreed Staff | 4 | staff | energy on hit |
| Ember Edge | 5 | axe | burn |
| Thornbrand | 7 | twin blades | bleed |
| Inkwell Sabre | 9 | sword | every fourth cut crits |
| Stormcaller | 10 | spear | chain lightning |
| Afterbell | 12 | sword | all of the above (for replays) |

## Combat controls

- Attack (J / left mouse / X / STRIKE): chain of strikes. Hold after a swing
  to charge; release for a charged strike (up to 1.8x damage).
- In the air: two aerial strikes, then a third press plunges and strikes
  everything around the landing point.
- Guard (K or V / right mouse / D-pad down / GUARD): blocks hits from the
  front for 20% chip damage, paid for in stamina (double for heavy hits).
  Raising it within 0.18 s of a hit parries: no damage, the attacker is
  stunned and you gain energy. Out of stamina, the guard breaks.

## Balancing and adding content

- `ChapterData.difficulty(n)` scales enemy health and damage per chapter. Boss
  health is set per chapter in the table.
- Entering chapter N grants every earlier chapter's power and blade, so
  chapter select and debug jumps play as intended.
- To add a chapter: add a row to `CHAPTERS`, a style to `DimensionStyles`
  and an ambience id to `build_campaign.py`. No new scene code is needed.

## Verification

- `tests/unit/test_zz_chapter.gd` plays Chapter 2 headless from spawn
  through every arena and the boss to the exit gate and results panel, and
  builds Chapter 12.
- `test_arsenal_combat.gd` covers the blade chain, every power, every
  archetype, boss phases and skills.
- `test_dimension_builder.gd` builds all 11 worlds and ray-checks that the
  floor is solid in a ground world and an island world.
- `test_scripts_compile.gd` loads every script in the project.
- Screenshots of all 11 worlds: `tools/screenshot.sh out.png 1280x720 --scene=res://scenes/chapter/chapter.tscn --chapter=N [--arena=i] [--attack]`.

Not yet verified: feel and frame rate on a real phone, and balance over a
full playthrough by a person. Tests drive the flow and kill enemies
directly, so they do not check difficulty.

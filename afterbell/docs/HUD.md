# The HUD

Built from the owner's HUD brief of 2026-12-27. Status: **TESTED** (automated
tests; pictures looked at in the container). Not VERIFIED: nobody has played with
it on a phone or a PC.

## Audit: what was there

| Asked for | Found | Done |
|---|---|---|
| Compass and minimap | Working: `CompassStrip`, `RojanMinimap` | Kept, recoloured, made scenes; on a touch screen the compass no longer runs under the sit button |
| Health, armour, stamina | Health and stamina working. Armour worked in the rules (gear, the vest) but was shown nowhere | Armour shown by a shield and its percentage. The story's third bar is away on Rojan, where its powers are |
| Weapons, ammunition, fire mode | Gun and rounds working. No gun has a selector; all go on firing while the trigger is held | The card says how the gun fires, read from its own numbers. No selector was invented |
| Equipment, consumables | Counts only on touch buttons | `EquipmentStrip` with keys, for keyboard and gamepad |
| Squad status | Working: `SquadList`, `PartyPanel` | Kept |
| Voice radio | **Does not exist** (owner: "not yet") | Not shown. Needs the owner's yes: it opens the microphone |
| Objectives, notifications | One message pushed the last one out | `NoticeCard`: mission notices take turns and wait for speech. The objective comes up when the goal changes |
| Vehicle and horse | Working: `RideHud` | Kept, recoloured, names the horse; F105: two dials and a plate, see below |
| Interaction prompts | Working, as words in brackets | `PromptChip`: a drawn key cap; key or gamepad by what was touched last |
| Hit and damage | Working: `RojanAim`, `CombatOverlay` | Kept, recoloured |
| Multiplayer status | Names, health, code | `NetStatus`: the real round trip, measured by ENet |

## How it is made

- **Parts** are scenes in `game/ui/hud/modules/`, each a Control with its own script; `HudParts.make(id)` opens one.
- **`HudStyle`** has the colours: charcoal, soft white, olive, gold for the goal, red and amber for danger.
- **`HudModes`** (rules, no scene): which preset fits, and how strongly each part stands in it.
- **`HudDirector`** listens to `Events`, `Net` and `Settings` and fades the parts: 0.14 s up, 0.4 s down, at once
  with reduced motion. It has no per-frame code.

| Part | Exploration | Combat | Stealth | Driving | Horseback | Cinematic | Multiplayer |
|---|---|---|---|---|---|---|---|
| Compass, map | full | nearly | full | full | full | off | full |
| Health | when it matters | full | when it matters | when it matters | when it matters | when it matters | 70% |
| Weapon | when it matters | full | 70% | away | 60% | when it matters | 60% |
| Equipment | when it matters | full | 70% | away | when it matters | off | when it matters |
| Squad | 60% | full | 60% | when it matters | when it matters | off | full |
| Objective | 60% | when it changes | when it changes | 60% | 60% | when it changes | 60% |

Automatic choice, first that fits: a fight (an enemy within 22 m, a shot or a wound, and 7 seconds after), a ride,
keeping low, friends in the session, exploring. Whatever the preset, health under 35% and a magazine at a quarter
or less are shown. Only the player's own Off in Custom goes before that. On a touch screen the gun's card and the
squad list stay at half strength at least, because they are also controls.

## Who decides

The HUD decides nothing. Health, armour, rounds and rides come from `PlayerStats`, `PlayerCombat`, `PlayerFirearm`
and `RideMount` through `Events`; friends' health and squad from the host's snapshots. No network message was added
or changed for the HUD.

## The driving panel (F105)

`RideHud` draws everything itself: one filled outline, the dials as a single `DiscBatch`, and six texts. Left: speed, on
a dial that ends at a round number above the vehicle's top speed (`top`). Right, by what the state holds: `gear` and
`rev` (the engine, red from 90 %), `altitude` and `heading` (a compass that turns under its mark), else `stamina`, else
health. Between them the ground or a warning, then the car from above (`flat`, `health`) with its signs, or a mount's
paces, and the body as a line. Dials do not mirror in languages written from the right; words, units and figures follow
the language through `Lang.figures`. A state from older code without the new keys still draws.

Titles and large figures use `UITheme.DISPLAY`. Every plate takes `HudStyle.PLATE`.

## Steering on a touch screen (F107)

`DrivePad` stands its controls in place of the stick, GO and BRAKE while the ride's words name a gas pedal (`HUD.pedals()`):
`TouchWheel` (the wheel, or two arrows) and two `TouchPedal`s; with "tilt" the wheel is away and the phone's lean steers.
All write the same move, SHOOT and ATTACK actions as before, with a strength, so the car reads one input whatever the hand
is on. `DrivePad.places` shrinks the lot until nothing touches the edges, the cards, the panel or each other; on a narrow
screen the round buttons stand over the pedals. They are not in the layout editor; size, opacity and left hand follow the
settings. `RideHud` shows how far the wheel is over (`steer`).

## Still redrawn while something moves

The corner map, compass and the goal's sign follow the player and the view, so they are redrawn as those move;
standing still, the map is not. Everything else is drawn when its value changes.

## Checked and not checked

`tests/unit/test_zz_hud_modes.gd` and the older HUD tests cover: layouts at five screen shapes upright and
sideways, a notch, left-handed, five button sizes, contrast (4.5 to 1 at least), reduced motion, damaged settings,
keyboard, gamepad and touch signs. Pictures: `tests/tools/hud_tour.tscn`, sideways, wide and upright, English
and Sorani. **NOT RUN**: a real phone, a Windows PC, a real gamepad, a screen reader, two devices in co-op.

## Cost

Drawing calls for the whole interface, container, phone setting, 1280 x 720, new HUD only (the old one was not
measured the same way, so no saving is claimed):

| | Everything shown | Exploring | Combat | Stealth | Driving | Horseback | Cinematic | Multiplayer |
|---|---|---|---|---|---|---|---|---|
| Touch screen | 101 | 88 | 96 | not measured | 64 | 69 | 36 | 99 |
| Keyboard | 72 | 46 | 67 | 58 | not measured | not measured | 5 | not measured |

Time per frame on a real phone: NOT RUN.

## Every changed file

`uid` files that Godot makes beside new scripts are left out.

**New**

- `docs/HUD.md`
- `game/tests/tools/hud_tour.gd`
- `game/tests/tools/hud_tour.tscn`
- `game/tests/unit/test_zz_hud_modes.gd`
- `game/ui/hud/equipment_strip.gd`
- `game/ui/hud/hud_director.gd`
- `game/ui/hud/hud_modes.gd`
- `game/ui/hud/hud_parts.gd`
- `game/ui/hud/hud_signs.gd`
- `game/ui/hud/hud_style.gd`
- `game/ui/hud/modules/compass.tscn`
- `game/ui/hud/modules/corner_map.tscn`
- `game/ui/hud/modules/damage.tscn`
- `game/ui/hud/modules/equipment.tscn`
- `game/ui/hud/modules/notice.tscn`
- `game/ui/hud/modules/party.tscn`
- `game/ui/hud/modules/prompt.tscn`
- `game/ui/hud/modules/ride.tscn`
- `game/ui/hud/modules/squad.tscn`
- `game/ui/hud/modules/vitals.tscn`
- `game/ui/hud/modules/way.tscn`
- `game/ui/hud/modules/weapon.tscn`
- `game/ui/hud/net_status.gd`
- `game/ui/hud/notice_card.gd`
- `game/ui/hud/prompt_chip.gd`
- `game/ui/menus/hud_own_list.gd`

**Changed**

- `docs/CHANGELOG.md`
- `docs/LANGUAGE_REVIEW.md`
- `docs/TEST_REPORT.md`
- `docs/claude/DECISIONS.md`
- `docs/claude/SYSTEM_INVENTORY.md`
- `game/autoload/events.gd`
- `game/autoload/settings.gd`
- `game/combat/firearm.gd`
- `game/export_presets.cfg`
- `game/i18n/words.json`
- `game/net/net_world.gd`
- `game/player/player_combat.gd`
- `game/scenes/rojan/rojan.gd`
- `game/tests/unit/test_zz_hud_stage2.gd`
- `game/tests/unit/test_zz_languages.gd`
- `game/ui/hud/boss_bar.gd`
- `game/ui/hud/compass_strip.gd`
- `game/ui/hud/dialogue_box.gd`
- `game/ui/hud/hold_chip.gd`
- `game/ui/hud/hud.gd`
- `game/ui/hud/minimap.gd`
- `game/ui/hud/party_panel.gd`
- `game/ui/hud/ride_hud.gd`
- `game/ui/hud/rojan_minimap.gd`
- `game/ui/hud/squad_list.gd`
- `game/ui/hud/touch_button.gd`
- `game/ui/hud/touch_control.gd`
- `game/ui/hud/touch_joystick.gd`
- `game/ui/hud/track_card.gd`
- `game/ui/hud/vitals_bar.gd`
- `game/ui/hud/way_marker.gd`
- `game/ui/hud/weapon_card.gd`
- `game/ui/hud/xp_bar.gd`
- `game/ui/menus/rojan_map.gd`
- `game/ui/menus/settings_panel.gd`
- `game/world/rojan/race/race_card.gd`
- `game/world/rojan/rojan_commander.gd`
- `game/world/rojan/rojan_mission.gd`

# Interface audit (Phase A of the UI brief, 2026-12-23)

Nothing in the interface was changed for this audit. Pictures:
`docs/quality/audit_ui/`. Repeat them with `tests/tools/ui_tour.tscn`.
Seen at phone size on its side (1560 x 720), upright (720 x 1560) and PC
(1280 x 720), drawn in software here. **NOT RUN:** a real phone, a real PC, a
gamepad in the hand. Not photographed: story-mode play, the loading, downed and
results screens, two players connected.

## What works and should be kept

- One code-built theme (`ui/theme/ui_theme.gd`) used by every live screen, so
  colours and type can change in one place.
- Layout from the safe area; upright, sideways and left-handed. The ruler found
  no button over another, none outside the safe area and none under 48 units,
  at default size.
- Movable, resizable, hideable buttons with four presets, saved per orientation.
- Settings are checked, saved and applied from one table.
- Buttons, stick and camera each follow their own finger.
- Ride plate shows only true values (speed, height, gear, health).

## Problems

**High** = blocks or misleads the player. **Medium** = hurts use. **Low** = polish.

| # | Level | Problem | Where |
|---|---|---|---|
| 1 | High | Rojan has no full map, no mission list and no equipment screen: its pause menu never gets the Loadout. Only the round corner map (320 m) and two lines of text | `scenes/rojan/rojan.gd` `_toggle_pause`, `pause_menu.gd` |
| 2 | High | On touch there is no reload button; only the R key reloads by hand. A phone player waits for the automatic top-up | `player.gd` (KEY_R), `hud.gd` |
| 3 | High | On touch the gun in hand is never named, and magazine size is not shown: only a number on the fire button. All guns share one pistol icon | `hud.gd` `set_firearm`, `ICONS` |
| 4 | High | The Camera shake setting does nothing in Rojan: nothing there listens for shakes, so blasts, landings and crashes do not shake at all | `scenes/rojan/rojan.gd` (compare `scenes/main/main.gd:87`) |
| 5 | High | On PC the "Get out" prompt is drawn behind the vehicle plate, and the ammunition line runs under the dialogue box | `hud.gd` `_layout`, `ride_hud.gd`, `rojan_aim.gd` |
| 6 | Medium | 14 touch controls at once on foot in Rojan. Blink and Pulse are story powers and take two of the best places | `hud.gd` `_layout` |
| 7 | Medium | Rojan's pause menu opens story screens: a Bestiary of 22 "???" and story potions | `pause_menu.gd` |
| 8 | Medium | No key or gamepad remapping, no list of controls. H, U, Z and the rest must be guessed | `core/input_actions.gd`, `settings_panel.gd` |
| 9 | Medium | The first menu shows the story's courtyard and a list; no character, no mission, nothing of Rojan | `title_screen.gd` |
| 10 | Medium | Small faint words: "tap to continue", the third line of the ride plate, scope notes over gravel | `dialogue_box.gd`, `ride_hud.gd`, `rojan_scope.gd` |
| 11 | Medium | Focus and selection look the same (gold outline), so with a gamepad two tabs can look chosen | `ui_theme.gd`, `settings_panel.gd` |
| 12 | Medium | Upright: the Call button floats mid-view, and the layout editor covers the objective | `hud.gd` `_place_call`, `_layout` |
| 13 | Medium | Co-op: Join is below the fold on a phone held sideways; everything is one long form | `coop_panel.gd` |
| 14 | Medium | Settings tabs are uneven (Interface has one row; Difficulty and aim are under Accessibility). No separate camera sensitivity for the scope, no window or full-screen choice, no colour-blind choice. "Bold chapter styles" shows in every mode | `settings_panel.gd` |
| 15 | Medium | Look choices in co-op are four tints of the story hero, and Rojan ignores them | `remote_player.gd`, `coop_panel.gd` |
| 16 | Low | Every pause sub-screen repeats the same open and close code; four ways of making a header with Back | `pause_menu.gd` and panels |
| 17 | Low | 18 files carry their own colours beside the theme; corner radii 4, 6, 8, 10, 12, 14 and 20 are mixed | `ui/` |
| 18 | Low | `hud.gd` is 1,058 lines, twice the project's limit, holding layout, combat, titan, ride and editor | `ui/hud/hud.gd` |
| 19 | Low | Three overlays redraw every frame even when idle (combat marks, team marks, sight) | `combat_overlay.gd`, `teammate_markers.gd`, `rojan_aim.gd` |
| 20 | Low | The engine's fallback font only; no font of the game's own. No Arabic-script letters checked for Sorani | `ui_theme.gd` |
| 21 | Low | The Titans tab lists five titans "Not in this build yet" | `loadout_panel.gd` |

**Done 2026-12-23 (owner approved the look, the hidden powers and the font):**
2, 3, 4, 5, 6 (Blink and Pulse away, Settings > Controls brings them back), 10,
11, 12, 16, 17 (panels; the maps keep their land colours), 20. Pictures after:
`phone_after`, `upright_after`, `pc_after`, `menus_after` .jpg. 18 in part:
places moved to `hud_places.gd`. Phases G and F
(map, missions, equipment) answer 1: `map_and_equipment.jpg`. Phase C answers 9:
`first_screen.jpg`; its "Change clothes" changes the fighter really worn on
Rojan, alone and in co-op, so 15 is left only in the co-op page's own words.
Phases E, H and
I, 2026-12-24, answer 7, 8, 13, 14, 15, 19 and 21: `settings_and_coop.jpg`.
- Keys page (`core/key_binds.gd`, `ui/menus/key_list.gd`): every action, key and
  gamepad button. A taken key is exchanged, so no action loses its key.
- Settings by what they do: Play, Camera, Touch, Keys, Graphics, Sound,
  Accessibility. Scope sensitivity; window or full screen on a computer.
- No colour-blind choice was added: friend and foe are blue and red, which stay
  apart in the common kinds, and warnings carry words. Not tried by anyone.
- Touch: a "Rifle (Rojan)" layout, and a second fire button for the left hand.
- Phase H needed nothing more: the ride plate took the new look in phase B.
Open: 18 in part (`hud.gd` is still about 980 lines).

## Proposed look

Obsidian and charcoal grounds, white and neutral-grey type, one electric blue
for what is chosen, focused or yours; red and amber only for danger and
warning. Solid surfaces, one-pixel edges, radii 4 and 8, spacing in steps of 8.
No glow, no glass, no gradient. Gold leaves the interface.

## Plan

Each phase is its own commits with before and after pictures and tests.

| Phase | Work | Answers |
|---|---|---|
| B. System | Colours, type, spacing in `ui_theme.gd`; one header, tab row, list row, item card, dialogue, notice, progress bar; focus unlike selection. Every screen changes at once, no screen moves | 11, 16, 17, 20 |
| C. First screen | Rojan and the player's own fighter in front, with live mission, then Story, Co-op, Settings. Every current entry kept | 9 |
| D. Play and combat | Split `hud.gd`; weapon card (name, picture, rounds); reload button; compass; fix overlaps; connect camera shake | 2, 3, 4, 5, 6, 10, 18, 19 |
| E. Touch | Rojan's own presets, story powers off by default there, Call button moved | 6, 12 |
| F. Equipment and character | Rojan screen of the seven real guns, grenades, clothes that really exist; look choice that really changes the person | 1, 7, 15 |
| G. Map and missions | Full Rojan map from the land picture already baked: places, roads, mission, friends, own markers; mission list with real progress | 1 |
| H. Rides | Same plate in the new system; larger words | 10 |
| I. Co-op and settings | Join first; regrouped settings; remapping; scope sensitivity; full screen | 8, 13, 14 |
| J. Check | Whole suite, every button pressed by test, text at 150 %, both orientations | all |

**Order advised:** D's faults 2 to 5 first, since they hurt play now, then B, D,
G, F, C, E, I, H, J.

**Risks.** Many tests hold today's layout and colours; they are updated with
reasons, not loosened. Saved custom layouts must still load. Splitting the HUD
touches both modes, so it moves without changing behaviour first.

## Needs the owner

1. The proposed look, including blue in place of gold.
2. Story powers (Blink, Pulse) hidden by default on Rojan's touch screen.
3. A free font under the Open Font Licence (free to ship, licence file kept).

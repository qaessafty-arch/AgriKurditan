# System inventory

As of `main` `928d9e3`, 2026-12-20; rows marked 2026-12-21 updated on branch `claude/kind-hamilton-vx3g1w`. Paths are relative to `afterbell/game/`
unless they start with `docs/` (= `afterbell/docs/`).

## Status words

| Status | Meaning here |
|---|---|
| WORKING | Automated tests cover it and the project's latest recorded run of them passed (`docs/TEST_REPORT.md`, 2026-12-19, or the stage notes in `docs/ROJAN*.md`). **Not re-run in this audit** (no Godot). Never played by a person unless stated. |
| PARTIALLY WORKING | Tested parts exist, but a documented gap or open bug limits it |
| BROKEN | A documented failure with no fix |
| MISSING | Required by the approved direction, no implementation |
| UNKNOWN | Not enough evidence either way |

The project's own words still apply on top: **TESTED** = automated tests
pass; **VERIFIED** = a person played it. Nothing below is VERIFIED.

## Core and platform

| System | Status | Evidence |
|---|---|---|
| Boot, title screen, scene loading | WORKING | `autoload/scene_loader.gd`, `scenes/title/`; `tests/unit/test_zz_loader_cinematic.gd` |
| Settings, quality presets low/medium/high/ultra | WORKING | `autoload/settings.gd` (`quality_at_least`); `test_zz_quality.gd`, `test_zz_look.gd`; D37 |
| First-run preset from the device (Android low/mid/high, PC low/mid/high/ultra) | WORKING (TESTED 2026-12-21; not on devices) | `core/device_profile.gd`, `Settings.apply_device_profile`; `test_device_profile.gd`; F14 |
| Save: campaign (atomic write, backup, migration) | WORKING | `autoload/campaign.gd` `save_to_disk`; `test_save_game.gd`, `test_save_safety.gd` |
| Save: co-op profile and separate co-op save | WORKING | `net/net.gd` `COOP_SAVE`; `test_zz_net.gd` |
| Touch controls, HUD, HUD editor | PARTIALLY WORKING | `ui/hud/hud.gd`, presets and parts in `docs/HUD.md`; `test_zz_hud_modes.gd`, `test_hud_layout.gd`, `test_zz_hud_stage2.gd`, `test_zz_hud_editor.gd`. Safe area unverified on a notched device (B8) |
| Android export | PARTIALLY WORKING | 0.15.0 test APK built 2026-12-21 (throwaway key, `apksigner` passes, min SDK 24, `docs/DISTRIBUTION.md`). Not run on a phone; no release key (D23) |
| Windows export | PARTIALLY WORKING | 0.15.0 zip built 2026-12-21; the pack boots headless on Linux with no script errors (`docs/DISTRIBUTION.md`). Not run on a Windows PC |
| Download page | PARTIALLY WORKING | `distribution/index.html` (template), `distribution/README-windows.txt`; nothing published (F17) |
| Cheats hidden in release and co-op | WORKING (TESTED) | `ui/menus/pause_menu.gd` `cheats_allowed`; `test_zz_cheats.gd`; TD3 closed |
| iOS export | MISSING (not in the approved direction) | No preset; README still mentions iOS (conflict C2) |
| CI | MISSING | No `.github/workflows` |
| Localisation (Sorani, Kurmanji, Badini, Arabic, English) | MISSING | `docs/MASTER_GAME_DESIGN.md` §2; English only, `locale/fallback="en"` |

## Player

| System | Status | Evidence |
|---|---|---|
| Third-person movement, camera, sprint | WORKING | `player/player.gd` (872 lines), `camera/`; `test_player.gd` |
| Traversal: crouch, vault, climb, swim, dive | WORKING | `test_zz_traversal.gd`, `test_zz_crouch.gd`, `test_zz_vault_hop.gd`, `test_zz_ocean.gd` |
| Character model, retargeted animation, foot IK | WORKING | `player/character_model.gd`; `test_zz_player_finish.gd` (foot slide fixed in Phase 1, `TEST_REPORT.md`) |
| Ragdolls | WORKING | `test_zz_ragdoll.gd` |
| Player classes | MISSING | Not in code; `docs/MASTER_GAME_DESIGN.md` §2 |
| Male and female customisation | MISSING | `docs/MASTER_GAME_DESIGN.md` §2; only a co-op "look" choice exists (`MULTIPLAYER.md`) |
| Clothing and armour | PARTIALLY WORKING | Equipment records exist (`test_zz_gear_factions.gd`, commit `4caca46`); no armour that changes how a person looks |
| Rojan's people: bodies, clothes, gear, faces | WORKING (TESTED 2026-12-23, not played by a person; clothing not reviewed) | `player/people_kit.gd`, `player/field_clothes.gd`, `player/rojan_men.gd`, `player/stance.gd`, made by `tools/assets/build_people.py`; four looks a side, six heads, women villagers in long dresses; `test_zz_rojan_people_kit.gd`, `_men`, `_look`. Audit: `CHARACTER_AUDIT.md` |

## Combat

| System | Status | Evidence |
|---|---|---|
| Melee (blades, lance, staff), lock-on, combat resolver | WORKING | `player/player_combat.gd`, `combat/combat_resolver.gd`; `test_combat*.gd`, `test_zz_combat_feel.gd` |
| Firearms: seven guns (magazine, reload, falloff, spread, pellets, swapping) | WORKING | `combat/firearm.gd`, `combat/gun_models.gd`, `player/rifle_hold.gd`; `test_zz_rojan_guns.gd`, `test_arsenal_combat.gd`, `test_zz_rojan_soldiers.gd` |

## AI and simulation

| System | Status | Evidence |
|---|---|---|
| Rojan soldiers and snipers (Peshmerga allies, Varn Militia) | WORKING | `world/rojan/rojan_soldier.gd`, `rojan_forces.gd`; `test_zz_rojan_soldiers.gd`. Dressed by `field_clothes.gd` |
| Rojan militia drill (search, fall back, give up) and impacts by surface | WORKING (TESTED 2026-12-22, not played by a person) | `world/rojan/rojan_drill.gd`, `combat/gun_impact.gd`; `test_zz_rojan_drill.gd` |
| Rojan movement (planted feet, fades, backing off) | WORKING (TESTED 2026-12-22, not played by a person) | `player/footwork.gd`, `player/foot_lock.gd`, `player/player_animator.gd`; `test_zz_rojan_gait.gd`. No strafe, turn or rifle-walk clips |
| Rojan physical rounds, scope drift and range marks, damage counter, dropped guns, brass, hit and run body motion | WORKING (TESTED 2026-12-23, not played by a person) | `combat/bullets.gd`, `combat/gun_drop.gd`, `combat/casings.gd`, `player/gun_sight.gd`, `player/scope_sway.gd`, `player/momentum.gd`, `scenes/rojan/damage_counter.gd`; `test_zz_rojan_bullets.gd`, `test_zz_rojan_body.gd` |
| Rojan firefight feel (crosshair, marks, recoil, soldiers' cover and flinch) | WORKING (TESTED 2026-12-22, not played by a person) | `scenes/rojan/rojan_aim.gd`, `world/rojan/rojan_tactics.gd`, `combat/gun_fx.gd`; `test_zz_rojan_fight.gd` |
| Rojan civilians | WORKING (TESTED 2026-12-22, not played by a person) | `world/rojan/rojan_folk.gd`: walk, stand, go in at dusk, shelter from gunfire; `rojan_person.gd`: two who can be talked to; `test_zz_rojan_life.gd`, `test_zz_rojan_mission.gd` |
| Rojan everyday life and sitting down to tea | WORKING (TESTED 2026-12-22, not played by a person; tea is single-player) | `world/rojan/rojan_daily.gd`, `rojan_round.gd`, `rojan_wares.gd`, `rojan_tea.gd`, `tea_glass.gd`, `player/player_seat.gd`; `test_zz_rojan_daily.gd`, `test_zz_rojan_tea.gd` |
| Commander: reputation (five values), debrief after a mission, Commander page | WORKING (TESTED 2026-12-25, not played by a person; alone only) | `rpg/reputation.gd`, `world/rojan/rojan_commander.gd`, `ui/menus/rojan_debrief.gd`, `ui/menus/rojan_profile_panel.gd`; `test_zz_rojan_reputation.gd` |
| Chapter films (opening, closing) and the prisoners' choice | WORKING (TESTED 2026-12-25, not played by a person; alone only; words not reviewed) | `quests/rojan_chapter.gd`, `world/rojan/rojan_film.gd`, `world/rojan/rojan_mission.gd` (`told*`); `test_zz_rojan_chapter.gd` |
| Tracking: signs, tracking view, wind and scent, hunting rules | WORKING (TESTED 2026-12-25, not played by a person; alone only; prints are placeholders) | `world/rojan/hunting.gd`, `rojan_tracks.gd`, `track_shapes.gd`, `ui/hud/track_card.gd`; `test_zz_rojan_tracks.gd` |
| The camp, the diwan, volunteers and the squad | WORKING (TESTED 2026-12-25, not played by a person; alone only; first base tier) | `rpg/roster.gd`, `quests/recruits_rojan.gd`, `world/rojan/rojan_base.gd`, `rojan_squad.gd`, `rojan_follower.gd`, `ui/hud/squad_list.gd`; `test_zz_rojan_squad.gd` |
| Holding a gun: eight styles, swap by weight, last gun | WORKING (TESTED 2026-12-25, not played by a person) | `combat/handling.gd`, `player/player_handling.gd`, `player/rifle_hold.gd`, `ui/hud/hold_chip.gd`; `test_zz_rojan_handling.gd` |
| Owner's panel | WORKING (TESTED 2026-12-25, not played by a person; alone, test builds only; no server check) | `world/rojan/rojan_owner.gd`, `ui/menus/rojan_owner_panel.gd`; `test_zz_rojan_owner.gd` |
| Rojan wildlife and hunting (deer, hares, wolves, eagles) | WORKING | `world/rojan/rojan_animal.gd`, `rojan_wildlife.gd`; `test_zz_rojan_animals.gd`. Deer and hare are the project's own models; the wolf is still the story's |

## World

| System | Status | Evidence |
|---|---|---|
| Rojan terrain, chunk streaming with LOD rings | PARTIALLY WORKING | `world/rojan/rojan_terrain.gd`, `rojan_chunks.gd`; `test_zz_rojan.gd`. Load holds the main thread 7–9 s (B9) |
| Rojan ground look, scatter, stones, dense grass | WORKING | `rojan_scatter.gd`, `rojan_stones.gd` (`test_zz_rojan_scenery.gd`), `rojan_grass.gd`, `rojan_terrain.gdshader`; `test_zz_rojan_grass.gd` |
| Rojan villages, villagers, camps | WORKING (TESTED 2026-12-22, look awaits the owner) | `rojan_village.gd`, `rojan_folk.gd` (scenery only), `rojan_camp.gd`; `test_zz_rojan_village.gd` |
| Rojan: towns, large villages, travellers (F115) | WORKING (TESTED 2026-12-28 in the container, look awaits the owner). All invented; words are drafts for a fluent reader. A town's tower is closed; travellers do not step aside for a car | `rojan_towns.gd`, `rojan_house_pool.gd`, `rojan_town.gd`; `test_zz_civilization.gd`; pictures `tests/tools/town_shots.tscn`, processor cost `crowd_cost.tscn` |
| Rojan: the man on the Old Village square ("Kurdish Man", AlaPasta, CC BY 4.0) | WORKING (TESTED 2026-12-23, not played by a person; clothing not reviewed). Stands only: no walk, work or words | `rojan_bystander.gd`; `test_zz_rojan_bystander.gd` |
| Country round the Old Village (fields, hedges, footpath, near wood) | WORKING (TESTED 2026-12-22, look awaits the owner) | `rojan_fields.gd`, `rojan_trails.gd`, stands and meadows in `rojan_forest.gd`; `test_zz_rojan_countryside.gd`; walked by `tools/rojan_playthrough.sh`. Crops are scenery |
| Rojan river and lake | WORKING | `world/rojan/rojan_river.gd`; `ROJAN_SLICE.md` §2 |
| Rojan houses, hamlets, interiors, outside stairs, paths | PARTIALLY WORKING | `rojan_house.gd`, `rojan_kit.gd`, `rojan_settlements.gd`, `rojan_paths.gd`; `test_zz_rojan_interiors.gd`, `_windows`, `_stairs`, `_hamlets`, `_paths`. Stone paths to the squares, landings at raised doors, a woven rug and a lamp in each room; the lamp lights people too; houses are box shapes |
| Rojan citadel | PARTIALLY WORKING | `world/rojan/rojan_citadel.gd` (S4), placed by `rojan_settlements.gd` on the `hill_citadel` place. Walls, 7 round towers, gate, stair to the wall-walk, 7 houses inside, a ramp and stone road down to the village. Tests: `test_zz_rojan_citadel.gd`. Generic design awaiting cultural review (F9); no soldiers or story there; not played on a device |
| Rojan life and detail (S6) | PARTIALLY WORKING | `world/rojan/rojan_ground.gd` (snow, mud, dust or hard ground underfoot; the shared `Footprints` leaves prints in mud and snow, dry summer ground puffs dust), `world/rojan/rojan_ambience.gd` (four loops: birds among the trees by day, the stream near the river, insects on summer days, wind on the heights; loops made by `tools/audiogen/build_rojan.py`). Tests: `test_zz_rojan_life.gd`. Prints are the player's only (not animals or soldiers); no rain sound; not heard on a device |
| Rojan load and batching (S7) | PARTIALLY WORKING | `world/rojan/rojan_preload.gd` (meshes requested on worker threads at the start of the map load; off in headless runs), `Rojan.load_ms` (time per load step), the base fence and power-line poles as MultiMeshes (`rojan.gd`, `rojan_settlements.gd`), VRAM-compressed Rojan textures (F10). Tests: `test_zz_rojan_load.gd`, `test_zz_rojan_settlements.gd`. Medium is still over 300 draw calls; nothing measured on a device |
| Rojan forest | PARTIALLY WORKING | `world/rojan/rojan_forest.gd` (stands and meadows planned across the map by `plan()`, the slice's first; species rules, new species shapes, far crowns, ground mask), `rojan_stand.gd` (planting the stand), `rojan_trees.gd` (near/full/far cells, planted on a worker thread), `rojan_leaves.gd` (leaf material, season, leaf card), `rojan_meadow.gd` (tall flowering grass), `rojan_terrain.gdshader` (leaf litter, canopy shade). Tests: `test_zz_rojan_forest.gd` (9). Stands and meadows are the seed's; code-built trees with photo bark and photographed leaves; flowers are photographed tufts; the floor (ferns, litter, branches) is in the first slice only; not seen on a device |
| Trees on Rojan | PARTIALLY WORKING | `rojan_tree_shape.gd` (shapes), `rojan_near_trees.gd` (the near ones in full; `test_zz_rojan_scenery.gd`), `world/rojan/rojan_trees.gd` (S5): oak woodland on the valley sides, poplars by the river, built in code and streamed in 256 m cells; leaves follow the season (bare in winter); solid trunks near the player. Tests: `test_zz_rojan_trees.gd`. Simple card crowns; no LOD beyond the cell range; not played on a device |
| Time of day and weather | PARTIALLY WORKING | Both modes through `world/world_sky.gd` (S1) with `world/sim/world_clock.gd`, `world/weather.gd`, `world/storm.gd`. Rojan: host-owned clock, day and night, cloud, rain, storm; sun direction fixed to the sky photo; no rain sound on Rojan. Tests: `test_zz_world_sky.gd`, `test_zz_storm.gd`, `test_zz_weather_world.gd`. Not played on a device |
| Seasons | PARTIALLY WORKING | Rojan only: `world/sim/season.gd` (S2) from the saved campaign day; terrain dry gold and snow line, grass dryness, height and spring flowers, rain falls as snow in winter and near the snow line. Story regions do not use it yet; no flowers mesh, no snow cover on buildings. Tests: `test_zz_seasons.gd`. Not played on a device |
| Fire and elements | WORKING | `world/elements/elements.gd`; `test_zz_elements.gd` |
| Rojan's off-roader (F47): gears, surfaces, damage, lamps, water; no fuel | WORKING | `vehicles/offroader.gd`, `drivetrain.gd`; `test_zz_rojan_offroader.gd` |
| Rojan's horse and giant eagle (F47); guns fire from the horse, not from the eagle | WORKING | `world/rojan/rides/`, `player/player_saddle.gd`, `rider_pose.gd`; `test_zz_rojan_horse.gd`, `test_zz_rojan_eagle.gd` |
| Winning the wild eagle (F141) | WORKING | `world/rojan/rides/eagle_trust.gd`, `wild_eagle.gd`; `test_eagle_trust.gd`, `test_zz_rojan_wild_eagle.gd`. Not played by a person yet |
| Guide and drone tour of every place (F143) | WORKING | `world/rojan/map/place_guide.gd`, `rojan_guide.gd`, `ui/hud/place_offer.gd`; `test_place_guide.gd`, `test_zz_rojan_guide.gd`. With friends: notices, no film |
| The school board and its film (F142) | WORKING | `world/rojan/saga/chalk_board.gd`, `world/rojan/film_props.gd`, `player/chalk_hand.gd`; `test_zz_chalk_board.gd` |
| Mountains' shadow by the hour (F145) | WORKING | `shaders/mountain_sun.gdshaderinc`, `world/rojan/ridge_shade.gd`, `tools/assets/build_sun_hours.py`; `test_zz_sun_hours.gd`. Not seen on a phone or a graphics card |
| Rojan grenades, lying down, sidestep (F48) | WORKING | `world/rojan/rojan_grenades.gd`, `player/player_low.gd`, `side_step.gd`; `test_zz_rojan_grenades.gd`, `test_zz_rojan_low.gd` |
| Talking to any villager (F49) | WORKING | `world/rojan/rojan_chat.gd`; `test_zz_rojan_chat.gd` |
| Ground under vehicles: grip, sinking, dust, clods, snow, tracks; engine and tyre sounds; truck and pickup in the base (F96) | WORKING | `vehicles/tyre_grip.gd`, `wheel_spray.gd`, `tyre_tracks.gd`, `car_voice.gd`; `test_zz_rojan_wheels.gd`, `tests/tools/drive_bench.tscn` |
| Family 4x4 (F116) | WORKING | `Car.KINDS.wagon`, `assets/vehicles/wagon`, `tools/assets/build_wagon.py`; `test_zz_family_4x4`; not driven on a device |
| Gun sounds near and far, body-shaped hits, muzzle smoke, close-up gun detail (F96, F97) | WORKING | `combat/gun_voice.gd`, `body_shape.gd`, `muzzle_fx.gd`, `shaders/gun.gdshader`; `test_gun_feel.gd` |
| Pickup; three passengers a vehicle in co-op, seats given by the host | WORKING | `vehicles/offroader.gd`, `net/seat_table.gd`, `world/rojan/rojan_seats.gd`; `test_zz_rojan_seats`, `rojan_net_smoke` |
| First-person view on Rojan (off by default) | WORKING | `camera/first_person.gd`; `test_zz_rojan_first` |
| Larger transport vehicle | MISSING | - |
| Rides in co-op: each player's own, seen by the others while ridden | WORKING | `net/remote_ride.gd`; `test_zz_rojan_ride_net.gd`, `tools/rojan_net_smoke.sh` |
| City, industrial district, other Rojan regions | MISSING | `MASTER_GAME_DESIGN.md` §2 |

## Progression and content

| System | Status | Evidence |
|---|---|---|
| RPG stats, levels, skill tree | WORKING | `rpg/`; `test_rpg.gd`, `test_player_stats.gd` |
| Rojan missions, story, progression | WORKING (TESTED 2026-12-23, not played by a person; texts not reviewed) | Three missions, alone or shared by two Peshmerga players with the host deciding: `quests/quests_rojan.gd`, `world/rojan/rojan_mission.gd`; rewards a vest, a field kit, a sling; `test_zz_rojan_mission.gd`, `test_zz_rojan_coop.gd`, `tools/rojan_playthrough.sh` |
| Backpack (Rojan, alone) | WORKING (TESTED 2026-12-27, not played by a person) | `docs/BACKPACK.md`; `world/rojan/pack/`, `ui/pack/`; `test_backpack.gd`, `test_zz_backpack.gd`. Not in co-op; attachments, loadouts, storage and gear animations NOT built |
| Mythology story and superpowers | DELETED 2026-12-27 (F93) | Last in commit 923d593 |
| Story "What Remains" | WORKING (TESTED 2026-12-26, not played by a person; text not reviewed) | `docs/SAGA.md`; `quests/saga/`, `world/rojan/saga/`; `test_saga_data.gd`, `test_zz_saga.gd`, `test_zz_echo.gd` |
| Living indoors, money, owner's code | WORKING (TESTED 2026-12-26, not played by a person) | `rojan_indoors.gd`, `player/rest_pose.gd`, `world/rojan/market/`, `owner_code.gd`; `test_zz_rojan_living.gd`, `test_purse.gd` |
| Rojan communities and hosts | WORKING (TESTED 2026-12-22, not played by a person; culture not reviewed) | `world/rojan/rojan_regions.gd` (which place keeps which tradition), `player/regional_dress.gd`, `world/rojan/rojan_hosts.gd`, `quests/hosts_rojan.gd`; hosts alone only; `test_zz_rojan_regions.gd`; `docs/CULTURE_SOURCES.md` |
| Medium on a phone | WORKING (TESTED 2026-12-22, no phone used) | `Settings.phone_value`, `RojanLite.quarter`; counts in `docs/PERFORMANCE_REPORT.md` |
| Own land: building, farming, animals | WORKING (TESTED 2026-12-26, not played by a person) | `world/rojan/homestead/`, `ui/menus/homestead_panel.gd`; `test_homestead_rules.gd`, `test_zz_rojan_homestead.gd`. Also in co-op (F74): `homestead_net.gd`, `race_party.gd`; `test_zz_rojan_together.gd`, `rojan_net_smoke` |
| Horse race | WORKING (TESTED 2026-12-26, not played by a person) | `world/rojan/race/`; `test_race_rules.gd`, `test_zz_rojan_race.gd`. Also in co-op (F74): `homestead_net.gd`, `race_party.gd`; `test_zz_rojan_together.gd`, `rojan_net_smoke` |
| Compass strip; first whole map (since rewritten, below) | WORKING (TESTED 2026-12-26, not played by a person) | `ui/hud/compass_strip.gd`, `ui/menus/rojan_map*.gd`; `test_zz_rojan_map.gd` |
| Friends' marks on the map | WORKING (TESTED 2026-12-26, two processes) | `world/rojan/rojan_marks.gd`; `test_zz_rojan_together.gd`, `rojan_net_smoke` |
| Map in relief, discovery, routes, travel | WORKING (TESTED 2026-12-26, not played by a person) | `world/rojan/map/`, `ui/menus/map/`, `ui/menus/rojan_map*.gd`, `ui/hud/way_marker.gd`; `test_rojan_atlas.gd`, `test_zz_rojan_travel.gd`, `test_zz_rojan_map.gd` |
| Lake, rowing boats, fishing, market town | WORKING (TESTED 2026-12-26, not played by a person) | `world/rojan/rojan_lake.gd`, `rojan_shore.gd`, `rojan_town.gd`, `rojan_fishing.gd`, `rides/row_boat.gd`; `test_rojan_lake.gd`, `test_zz_rojan_plain.gd` |
| Clan territories, voice radio | MISSING (decision F80) | - |
| Fires, wells, camps, tall stones | WORKING (TESTED 2026-12-26, not played by a person) | `world/rojan/rojan_fire.gd`, `rojan_landmarks.gd`; `test_zz_rojan_landmarks.gd` |
| Rojan save and load | WORKING (TESTED 2026-12-22, not played by a person) | `world/rojan/rojan_save.gd`, own file `user://rojan_save.json`, alone only; `test_zz_rojan_mission.gd` |
| Historical discovery (manuscripts, oral histories) | MISSING | `MASTER_GAME_DESIGN.md` §2 |

## Multiplayer

| System | Status | Evidence |
|---|---|---|
| Co-op 2–4 players, peer-to-peer ENet, one player hosts | WORKING | `net/net.gd`, `net/net_world.gd`; `test_zz_net.gd`; two-process `tools/rojan_net_smoke.sh` |
| Co-op menu (host, join, enter) | WORKING (TESTED 2026-12-21) | `ui/menus/coop_panel.gd`; was broken from Rojan Stage 4 until B16; `test_zz_net.gd:test_coop_panel_builds_every_part`. Not used by a person since the fix |
| Rojan co-op, sides, PvP, PvE | WORKING | `world/rojan/rojan_net.gd`; `test_zz_rojan_coop.gd`; `tools/rojan_net_smoke.sh`. Not tested on devices |
| Host-checked movement | PARTIALLY WORKING | `net/move_guard.gd`; `test_zz_move_guard.gd`. A patient cheat within limits passes (its own comment, line 25) |
| Host-checked combat | PARTIALLY WORKING (TESTED 2026-12-21) | Melee hits: rate 10/s, damage cap, reach 14 m. Gun shots: rate, range, damage cap, and in Rojan a clear line over world colliders and a magazine count (`RojanNet.line_of_fire`, `net/shot_guard.gd`; TD2). Health: the host keeps a bounded ledger and is the judge of being down (`net/health_ledger.gd`; TD1, F21). Still open: the victim resolves its own dodge, guard and armour; gun owned not checked; story shots have no magazine count. `test_shot_guard.gd`, `test_health_ledger.gd`, `test_zz_rojan_coop.gd`, `test_zz_region.gd`; both two-process smokes clean. Not played by people |
| Reconnection | UNKNOWN | `_reconnecting` and disconnect handlers in `net/net.gd` lines 54–63; no test found that covers a reconnect |
| Internet play without port forwarding (relay) | MISSING | `docs/MULTIPLAYER.md` "Networks" |
| Dedicated server, accounts, matchmaking | MISSING | Owner chose no hosting costs (`MULTIPLAYER.md`) |
| Clans: found, find, invite, apply, ranks, hand over, disband, alliances, chat, reports; encrypted | WORKING (TESTED) | `clans/`, `service/`, `ui/menus/clans_panel.gd`; `test_zz_clans.gd`, `test_zz_clans_panel.gd`, `tools/clan_smoke.sh`. Only on a server a friend keeps; not on devices |
| World server: regions, steps, interest, crossing, saving | PARTIAL (prototype, not in the game) | `worldserver/`; `test_zz_world_server.gd`, `tools/world_smoke.sh` |
| Clan headquarters, missions, territory, treasury, leaderboard | MISSING | `docs/claude/WORLD_CLANS_PLAN.md` |
| Accounts with goods and progress on a server | MISSING | same |

## Tooling

| Tool | Status | Evidence |
|---|---|---|
| Test runner, headless, fixed frame time, seed | WORKING | `afterbell/tools/run_tests.sh`, `game/tests/run_tests.gd` |
| Screenshot harness | PARTIALLY WORKING | `afterbell/tools/screenshot.sh`; hangs on quit in region scenes, wrap in `timeout` (`docs/BUGS.md` 2026-12-16) |
| Profiling | UNKNOWN | `afterbell/tools/profile.sh`; `docs/PERFORMANCE_REPORT.md` has no device numbers ("Still needed from real hardware") |
| Asset generation (audio, models) | UNKNOWN | `afterbell/tools/audiogen`, `tools/models`; not run here |

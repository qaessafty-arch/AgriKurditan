# Transport, mounts and flight: audit and plan (2026-12-23)

Phase A of the owner's brief. Static reading of the code at `e838f22`.

## What there was

| System | Where | State | Used for the rides |
|---|---|---|---|
| Player, states that take the controls | `player/player.gd`, `player_seat.gd`, `mount_rider.gd` | WORKING | Yes: `PlayerSaddle` follows `PlayerSeat`; `hold_mode` keeps guns away |
| Story mounts (nine species, land, air, sea) | `creatures/creature.gd`, `player/mount_rider.gd` | WORKING in the story | No: they stand on collision ground, which on Rojan exists only round the player. Left as they are |
| Car | `vehicles/car.gd` (`VehicleBody3D`) | PARTIAL: one kind, plain boxes, no gears, lamps, sound, damage, surfaces or panel; not in co-op | Extended with a second kind |
| Camera | `camera/camera_rig.gd` | WORKING: smooth, avoids walls | Yes, wider while riding |
| Input | `core/input_actions.gd` | WORKING; few free keys | `whistle` added |
| HUD | `ui/hud/hud.gd` | WORKING | `RideHud` added, shown only while riding |
| Rojan ground, water, roads, surfaces | `RojanTerrain`, `RojanGround` | WORKING | Yes, for footing, speed and sound |
| Rojan animals | `rojan_animal.gd` | WORKING, low detail; eagles are scenery | Pattern only |
| Save | `rojan_save.gd` | WORKING | An optional field; older saves still open |
| Co-op mounts | `Net._mount`, `net_world.gd`, `RemotePlayer.set_mount` | WORKING for the story's species, whitelisted | Extended |

## Models

No free model was fit to use: Poly Haven (CC0) has a horse's head, a rearing
statue and a tyre, but no horse, off-roader or eagle; Quaternius' animals are
low in detail and flat in colour. Paid models need the owner's approval. So
the three are built with the project's own tools, from CC0 scans where one
helps.

## Order

One at a time, each with its tests and pictures before the next: horse,
off-roader, eagle; then co-op, cost, and the reports.

## Not claimed

Nothing here has been played on the Galaxy S25 Ultra or on a Windows PC.

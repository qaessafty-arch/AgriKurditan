# Gameplay audit of Rojan

2026-12-23, for the owner's "Godot AAA Realism & Graphics Development Guide",
phase 8. The environment half is `REALISM_AUDIT.md`.

WORKING here means automated tests pass in the real scene (named below).
**No row has been played by a person or run on a phone or a Windows PC since
the work**, so nothing here says how it feels.

| System | State | Evidence | What is missing |
|---|---|---|---|
| Walk, run, sprint, jump, land | WORKING | `player/player.gd`, `player/footwork.gd`; `test_zz_rojan_gait.gd` | No strafe, turn-in-place or rifle-walk clips; the legs are turned by code |
| Crouch | WORKING | `player.gd:582`; `test_zz_crouch.gd`; steadies the rifle, harder to see | |
| Prone | MISSING | No code, and none of the 103 animation clips lies or crawls | Needs new clips before code |
| Aim, fire, reload, switch between guns | WORKING | `player/player_firearm.gd`, `combat/firearm.gd`; `test_zz_rojan_fight.gd` | Reload is posed by code: magazine and belt for the automatic, by hand at the bolt for the others; the magazine does not leave the gun |
| Recoil, hit marks, where shots came from | WORKING | `scenes/rojan/rojan_aim.gd`; `test_zz_rojan_fight.gd` | |
| Enemies: patrol, see, hear, search, cover, fall back, give up | WORKING | `world/rojan/rojan_soldier.gd`, `rojan_drill.gd`, `rojan_tactics.gd`; `test_zz_rojan_drill.gd` | Nobody throws grenades or flanks as a pair |
| Villagers: day's work, shelter from gunfire, talk | WORKING | `rojan_folk.gd`, `rojan_daily.gd`, `rojan_hosts.gd`; `test_zz_rojan_life.gd`, `_daily.gd` | Most villagers cannot be talked to |
| Missions: ask, do, fail, try again, reward | WORKING | `rojan_mission.gd`, `quests/quests_rojan.gd`; `test_zz_rojan_mission.gd`, `_coop.gd`; walked by `tools/rojan_playthrough.sh` | Three missions; their texts await review |
| Standing with communities | WORKING | `rojan_hosts.gd`: stranger, met, friend; `test_zz_rojan_regions.gd` | Friendship only gives a bed |
| Equipment and progression | PARTIALLY WORKING | A vest, a field kit and a sling, one from each mission; guns are carried from the start | Nothing else to find or earn |
| Save, load, damaged saves refused | WORKING | `rojan_save.gd`; `test_zz_rojan_mission.gd` | One slot |
| Touch controls, minimap, menus, PC keys | WORKING | `ui/hud/`, `rojan_minimap.gd`; `test_hud_layout.gd`, `test_zz_rojan_soldiers.gd` | Never used on a phone with this build |
| Co-op | WORKING | `rojan_net.gd`; `tools/rojan_net_smoke.sh`, two processes | Hosts and tea are left out of it |

## Broken things found

- After a long jump across the map a player could fall through the ground
  (`docs/BUGS.md`, B20). Fixed.
- Dead tree trunks could be walked and shot through, and hung in the air on
  slopes. Fixed (B21).

## What this says

The parts of a loop are there and work: explore, meet, fight, be rewarded,
save. What is thin is **how much there is to do**: one mission and one reward.
More scenery will not mend that.

## Proposed, for the owner to choose

1. **A second and third mission** on the systems that exist, with something to
   earn. The largest gain for the least risk. The story and the people in it are
   the owner's call, and the words need a cultural review.
2. The mission in co-op.
3. Prone, strafe and rifle-walk: needs free (CC0) animation clips first.

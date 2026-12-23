# Characters, weapons and animation: audit and upgrade (2026-12-23)

Owner's brief: "Character realism upgrade". Pictures: `docs/quality/characters/`
(`before_after.jpg`, left two before, right two after; `in_game_medium.jpg`,
the real map on the phone preset). The look has been judged from pictures by
Claude only: **not VERIFIED** until a person has played it.

## What was there

| Part | Source and licence | Finding | Decision |
|---|---|---|---|
| Rojan bodies and clothes | Quaternius body and ranger outfit, CC0, re-cut in code | One female body under every man, one flat untextured cloth colour, small hands with glove remains | Replaced on Rojan's people; files kept, story mode uses them |
| Rojan heads (4) | MakeHuman, CC0 | Good base; no women's faces, no skin relief | Kept and rebuilt: 6, with relief |
| Story hero (Winged Huntress) | CC-BY 4.0, credited | About 17,000 triangles, own skeleton | Untouched |
| Skeleton (65 bones), 43 clips | Quaternius, CC0 | Sound; idle is a fighter's wide stance. No prone, strafe or rifle-walk clip | Kept; idle feet drawn in for Rojan |
| Seven guns | 2 Poly Haven CC0, 5 made for the game | Detailed enough at game distance, 1k PBR | Kept |
| Rifle hold, foot lock, ragdoll, hit flinch, muzzle flash, impacts, sounds | Own code | Working, tested | Kept; hold improved |

## What changed

- Bodies, bare hands, jacket, three trouser cuts, long dress, boots, sash,
  belt, chest rig, pack, headwear: `tools/assets/build_people.py`, draped with
  a cloth solver; one PBR cloth material with baked folds and a close weave.
- `player/stance.gd` relaxes the standing clip once, at load.
- `player/rifle_hold.gd`: breath, shoulders rocked by a shot, and a reload that
  goes magazine, belt, magazine, bolt. Damage, timing, spread and net code are
  unchanged.
- `tools/character_showcase.sh`: studio and outdoor pictures, close-ups, moves.

## Cost

| | Before | After |
|---|---|---|
| Triangles a person, nearest | about 25,000 | 18,000 to 23,000 |
| Draws a person | 2 (men), 4 (women) | 2 |
| Lighter copies for distance | yes | yes, 4 or 5 each |

Medium phone preset, checkpoint, software renderer: 99 to 208 draws and
319,000 to 394,000 triangles in six views (budget 300 and 500,000). Frame time
on a phone or a PC: **NOT RUN**.

## Still short of the reference pictures

- Hair is painted on the head, not strands; eyes and mouths do not move.
- The magazine does not leave the gun during a reload.
- No prone, strafe or rifle-walk: these need clips the project does not have.
- Four looks a side share the same garment shapes in different colours.
- Clothing awaits the cultural review (`docs/CULTURE_REVIEW.md`).

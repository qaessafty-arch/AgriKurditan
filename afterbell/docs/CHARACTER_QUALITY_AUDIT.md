# Character quality audit (2026-12-26)

Phase A of the owner's "Cinematic graphics and character overhaul" and of the
"Character upgrade" document. Nothing in the game was changed for it.
Earlier audits still hold and are not repeated: `claude/CHARACTER_AUDIT.md`
(parts, sources, cost), `claude/ART_AUDIT.md` (grades).

Picture: `quality/overhaul/hero_0_before.jpg` (neutral pose from the front, side
and back; face; at the ready; hands; boots; as seen in play). Take it again with
`tools/character_showcase.sh OUT --neutral --views=front,side,rear,face`.

Measured on the fighter of the first screen (Peshmerga look 0), against ordinary
figures for grown men in published body surveys (about 1.76 m tall).

## 1. Proportions

| | Now | Ordinary man | Verdict |
|---|---|---|---|
| Height, and heads in it | 1.78 m, 7.7 | 7.5 to 8 | Right. **The head is not too small; the clothes make it look so** |
| Shoulder joint to shoulder joint | 0.30 m | about 0.36 m | **Too narrow.** The skeleton under every man is the woman's it came with |
| Waist with sash | 0.47 m wide, 0.38 m deep | about 0.36 to 0.40 m with this much cloth | **Too thick**, as wide as the shoulders |
| Jacket at the chest | 0.47 m | about 0.42 m | Too wide, and it falls straight to the waist: a barrel |
| Jacket hem below the sash | 0.42 m, a flared skirt | tucked in or close | Shortens the legs, rounds the hips |
| Hip joints | 0.22 m apart | about 0.18 m | Too wide: the legs stand like posts |
| Trouser leg | 0.25 m from thigh to shin, no taper | widest at the thigh, close at the ankle | Tubes |
| **Boots** | **no heel**: at the ground they reach only from the toe to the arch, 14 cm of 32 | whole foot | **A fault.** One wrong sign in `tools/assets/people_finish.py` (`boot`) folds the heel up into the arch. Everybody in Rojan has it |

## 2. Everything else, worst first

| # | Severity | What is seen | Where | Proposed | Cost |
|---|---|---|---|---|---|
| C1 | High | No heel on any boot | `people_finish.py` `boot` | Correct the rings, new heel and sole | None |
| C2 | High | Barrel body, puffy sleeves, thick sash | `build_people.py` `body`, `spanned`, `drape` | Man's shoulder width, waist taper, less loose cloth, thinner sash | None |
| C3 | High | Jacket, trousers and sash in one olive | `player/field_clothes.gd` `DYES` | Three tones that belong together, plain cloth | None |
| C4 | High | Stands with bent knees and feet far apart | `player/stance.gd` | Straighter, closer standing clip | None |
| C5 | Medium | Moustache runs over the nostrils; brows are blocks | `build_heads.py` `masks` | Thinner, set lower, ragged ends | None |
| C6 | Medium | A white line through the lips; dark gaps at the collar | `build_heads.py`, `people_finish.py` `shirt` | Close both | A few triangles |
| C7 | Medium | Skin smooth and even; eyes flat | `T_Men*.png`, `rojan_men.gd` | Deeper relief, redder ears and nose, lid shadow | None |
| C8 | Medium | Cloth folds soft, hem and cuffs without an edge | `people_folds.py` | Stronger wide folds, a turned edge | None |
| C9 | Medium | No real rifle walk, no reload per gun, no wounded walk | animation library: 43 general clips | List below; no free fitting clips found so far | Walks, runs, idle and talk recorded from people (F62), TESTED. Reload per gun and wounded walk: open |
| C10 | Low | Hair is painted on; lips and eyes do not move | heads | Later | Medium |

## 3. What is sound and stays

The 65-bone skeleton's names and all 43 clips, foot lock, rifle hold with both
hands, ragdoll, flinch, lying down, riding poses, first person, the one-material
merge (two draws a person), four or five lighter copies each, network messages
(looks are only an outfit number), collision capsule. Only the hips have a
position track, so the shoulders can be widened without touching a clip.

## 4. Cost now

18,000 to 23,100 triangles nearest, 2 draws, one 2048 texture set shared by
everybody. Inside the owner's proposed 15,000 to 30,000 for the hero.

## 5. Replacement plan where our own work will not be enough

Faces and hands at the level of the video's pictures are sculpted or scanned.
Scripts will not reach that. If the owner wants it later:

| Need | What to look for | Check before use |
|---|---|---|
| Head | A scanned or sculpted man's head, 5,000 to 8,000 triangles, 2k maps | Licence allows a published game; no identifiable person without their permission |
| Animation | Rifle walk in eight directions, reloads, wounded walk, on a humanoid skeleton | Licence; can be put on our 65 bones |
| Clothing | Made for this body by an artist, from sources a reviewer agrees with | `CULTURE_REVIEW.md` |

None of these has been found free and fitting; none is claimed to exist here.

## 6. Not judged

Movement was judged from single pictures, not seen moving by a person. Phone and
Windows PC: NOT RUN. Clothing: NOT REVIEWED by anyone who knows the dress.

# NULL-METHOLOGY: asset requirements

What the roadmap (`IMPLEMENTATION_ROADMAP.md`) needs that the project does
not have, phase by phase. The assets already in the game, with their
sources and licences, are listed in `ASSETS.md`.

## Source rules

- Third-party files must be **CC0**, or CC-BY with the credit recorded in
  `CREDITS.txt` and `ASSETS.md`. Nothing ships without a recorded licence.
- In-house models are written as Sculta scripts in `tools/models/`, so
  they can be rebuilt and changed. Sculta (GPL-3.0) is a build tool only;
  the models it writes carry no GPL terms.
- Cultural content (architecture, clothing, crafts, music, text in
  Kurdish or Arabic) follows `MASTER_GAME_DESIGN.md`, section 4: a recorded
  source for every reference, and review by a fluent speaker or someone
  who knows the tradition before it ships. Assets made without that
  review are marked **placeholder** here and in the game data.
- Reference photographs are for study only. No pixels from them go into
  the game.

Columns: **who** is the person or tool that can make it (*in-house* means
code or a Sculta script in this repository; *artist*, *animator* and
*composer* mean a person outside the code work). **Status**: MISSING, or
PLACEHOLDER (in game, waiting for review or replacement).

## Phase 2: character and movement

| Asset | Who | Notes | Status |
|---|---|---|---|
| Male body on the same skeleton as the current female base | CC0 (Quaternius *Universal Base Characters* includes one) | the female body uses this kit; the male one must share its rig so the 43 animations carry over | MISSING |
| Crouch idle and crouch walk | CC0 animation library or animator | correction: the library has `Crouch_Idle` and `Crouch_Fwd`, used by Phase 2 crouch; their stride is not measured, so the feet are not planted | PRESENT |
| Crawl (prone idle, prone move) | animator | | MISSING |
| Vault over a waist-high wall | animator | Phase 2 vaults on a scripted arc with `Jump_Start` and `Jump_Land`; a matched clip would look better | MISSING (stand-in in use) |
| Directional hurt clips (hit from left, right, behind) | animator | noted in Stage 5 | MISSING |
| Knockdown and get-up pair | animator | noted in Stage 5; Phase 2 ragdolls cover the fall, but not the get-up (the hero still gets up through the revive clip) | MISSING |
| Clothing for customisation: everyday modern clothes for both bodies | artist, or CC0 modular outfits | traditional clothing is separate (Phase 3, review needed) | MISSING |
| Hero portrait, painted | artist | the HUD uses a 56 px render (Stage 2) | MISSING |

## Phase 3: first detailed region (proposed: Old Settlements)

| Asset | Who | Notes | Status |
|---|---|---|---|
| Architecture reference pack with sources | research, then a reviewer | to go in `docs/CULTURE_SOURCES.md`; no model is built before it exists | MISSING |
| Village houses (three or more types) | in-house (Sculta), as with the Greek houses | built only from the reviewed reference pack | MISSING |
| Market stalls, awnings, goods | in-house (Sculta) plus CC0 props | | MISSING |
| House interiors (one room set per house type) | in-house plus CC0 | | MISSING |
| Stone trim set (courses, lintels, sills) | artist or CC0 scan | noted in Stage 3 | MISSING |
| Cut-wood end texture | CC0 (ambientCG or similar) | noted in Stage 4 for log ends | MISSING |
| Regional trees and shrubs (oak scrub, poplar, walnut) | CC0 kit or in-house | the current kits are temperate European | MISSING |
| Traditional clothing for villagers | artist, with review | | MISSING |
| Discovery items: manuscripts, inscriptions, photographs | artist; text written by a reviewer | the text needs sources (`MASTER_GAME_DESIGN.md`, section 4) | MISSING |
| Regional wildlife (not mythic): for example a goat, a fox, birds | CC0 (Quaternius animal packs) | the current creatures are mythic | MISSING |
| Ambience: village day and night, market, wind on hills | in-house (`tools/audiogen`) or recorded CC0 | Phase 5 added a synthesised storm wind and thunder (`build_storm.py`); recorded sound would be better | PARTLY PRESENT |
| Music for the region | composer, or licensed with proof | original or licensed only | MISSING |
| UI font with Arabic-script coverage for Sorani and Arabic, and Latin for Kurmanji | OFL licence | the game uses Godot's default font today; Arabic script also needs right-to-left layout checks | MISSING |

## Phase 4 onwards (listed now, sized when the phase starts)

| Asset | Who | Phase | Status |
|---|---|---|---|
| Firearm models, sounds, muzzle flash, shell casings | CC0 or artist; in-house synthesis for sounds | 4 (if approved) | MISSING |
| Aim, fire and reload animations | animator | 4 | MISSING |
| Human enemies with modern gear | artist or CC0 | 4 | MISSING |
| Wheeled vehicles (one car, one pickup to start) and engine sounds | CC0 or artist | 6 | MISSING |
| Storm and wind effects | in-house (shaders, particles) | 5 | MISSING |
| City kit: streets, multi-storey buildings, signage | artist plus in-house | 8 | MISSING |
| Voice for the three languages and English | voice actors | late; text first | MISSING |

## Placeholder register

None yet. An asset added for Rojan before its review is listed here with
the review it waits for.

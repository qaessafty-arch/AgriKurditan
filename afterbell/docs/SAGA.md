# What Remains: the story of Aras and Sherko

The owner's story document (2026-12-26) as it is played today on the Rojan map.
Status: **TESTED** (automated tests play every chapter, side story and legend to
its end). Not VERIFIED: nobody has played it. The text has not been read by a
fluent or regional reviewer (`CULTURE_REVIEW.md`).

## How it is played

Title screen > **What Remains**. Its own save (`user://rojan_saga.json`), apart from
the Rojan map's and the mythology's. Alone only. Nobody is armed and nobody is at
war while it is told: the militia, the missions and the fight's buttons are away.
Pause > Missions shows the chapters, side stories, legends, evidence and endings,
and lets any part be played again.

| Part | Built | File |
|---|---|---|
| 12 chapters | All. Chapter 8 is played as Sherko | `quests/saga/saga_one.gd`, `saga_two.gd`, `saga_three.gd` |
| 4 endings | All: The Light, The Broken Banner, The Silent Mountain, The Endless Fire. What was chosen and found decides which can be reached | `saga_three.gd`, `SagaRules.ending` |
| 24 side stories | All | `saga_sides.gd`, `saga_sides_two.gd` |
| 12 legends and dreams | All; said on their page to be told tales, not history | `saga_legends.gd` |
| Operation Mountain Echo | Six co-op missions after the three Peshmerga missions; the host decides every step | `quests_echo.gd`, `mission_book.gd` |
| Gundê Bêdeng, the empty village | Built west of the North Hamlet | `world/rojan/saga/saga_village.gd` |

What a step can be: talk (with choices that are remembered), look, find several,
tune a radio by ear, lead people who follow, pass watchers unseen, reach a place,
light a fire, decide. `RojanSaga` runs them, `SagaStage` puts out the people and
things, `SagaRules` holds the rules, `SagaSave` checks the file.

## Where it differs from the document

- **Length.** The document plans 60 to 100 minutes a chapter. These are minutes
  long: the whole line of the story, its choices and its endings, not that many
  hours of scenes.
- **Places.** The document's towns and underground city are told on the map that
  exists: the Hill Citadel, the Market Town, the High Pass and the hamlets stand
  in for them. There is no city under the city to walk in, only its registers.
- **Films** are camera moves over the land with words, not acted scenes. Nobody
  speaks aloud: there are no recorded voices.
- **People** use the game's existing bodies and clothes; no character has a face
  modelled for them alone.
- **Languages.** Chapter titles, objectives, the interface and Mountain Echo's
  titles and steps are in Sorani, Kurmanji and Arabic (drafts by a machine). What
  people say, and the side stories' and legends' objectives, are in English.

## What a reviewer should read first

The three clan elders (chapter 3), the evacuation (7, 11), Newroz (12, "One More
Newroz"), the dengbêj ("The Last Dengbêj"), and every legend. The clans, villages,
units and events are made up; none stands for a real one.

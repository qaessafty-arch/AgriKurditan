# The history chapters

Twelve chapters of Kurdish history, from the owner's document
"NULL METHOLOGY, 12 Kurdish Historical Chapters" (29 December 2026). They
stand beside Rojan and What Remains and change neither: their own entry on the
title screen (**History**), their own land for each era, their own save file.

**Built: 1 of 12, chapter 2, the Fortress of Dimdim (1609 to 1610).** The other
eleven have a place in the archive that says they are not built yet.

**No historian has read any of it, and no fluent speaker has read its words.**
Do not call it accurate until that has happened.

## Rules (the owner's document)

1. History and invention are kept apart. Every page of a chapter's codex is
   marked `documented`, `disputed` or `invented`.
2. Real people never speak and are never given invented lines. They may be seen
   from far off (`HistoryChapter.real_people`; `HistoryRules.faults()` refuses a
   chapter that gives one a part).
3. Where sources disagree, the chapter tells each version and chooses none.
4. Suffering is not a reward: no points, loot, medals or counts for it.
5. The player is asked before a chapter is entered and before it is left.
   Being set down near the next step is a setting, off at first.
   The player fights in the story, and it is hard, but nothing is counted, no
   death earns anything, and no fight that is won changes how it ended.
6. The land of a chapter stays open after its story is told.
7. Dersim, Sinjar and Botan are not built before the people they happened to
   have been asked (`HistoryBook.ASK_FIRST`).

## How it is put together

| Part | Where |
|---|---|
| What a chapter is: era, place, sources, people, states of the land, steps, films, codex | `history/history_chapter.gd` |
| The steps and their rules, pure | `history/history_rules.gd` |
| The twelve, in order | `history/history_book.gd` |
| Their save, `user://history.json` | `history/history_save.gd` |
| Dimdim itself | `history/chapters/dimdim.gd` |
| The archive one walks through | `scenes/history/archive.gd`, `world/history/archive_place.gd` |
| A chapter being played | `scenes/history/era.gd`; story `world/history/era_story.gd`; people, animals and things `era_stage.gd` |
| Dimdim's land, fortress, country | `world/history/dimdim_land.gd`, `dimdim_fort.gd`, `dimdim_country.gd` |
| Things of the time, animals | `world/history/era_things.gd` and its drawers `era_arms.gd`, `era_gear.gd`, `era_household.gd`; `era_beasts.gd` |
| Huts of stone, clay, timber and brush, no two alike | `world/history/era_hut.gd` |
| What fills the yards, and what feet have done to the ground | `world/history/era_yard.gd`, `era_wear.gd`; Dimdim's own in `dimdim_life.gd` |
| Clothes of the time | `player/period_dress.gd` |
| Fights: who is met and what they can do, pure | `history/duel_rules.gd` |
| A fight: attacks in turn, friends, what is held, what is burnt | `world/history/era_fight.gd` |
| Whoever fights in it, a rider, a gunner's gun | `world/history/era_fighter.gd`, `era_charge.gd`, `era_matchlock.gd` |
| Sabre and shield in the player's hands: numbers, moves, grip | `combat/blade.gd`, `player/blade_moves.gd`, `blade_grip.gd`, `player_arms.gd` |

A new chapter is one file in `history/chapters/`, one land, and what it is
built of. `test_zz_history` holds every built chapter to the rules above, and to
having all its words in Sorani, Kurmanji and Arabic.

## Fights

The owner, 30 December 2026: the chapters go "along story and real fight that
the player should participate not only reading, he have to fight too, defeat,
defend and not only easy fight, real ones". So a chapter has a step of its own
for a fight (`"do": "fight"` in `HistoryRules`), and Dimdim shows the others how.

It is the game's own combat with a blade in the hand: STRIKE, held for the full
blow; the place of SHOOT is the shield; DODGE, LOCK and breath as in Rojan.

- A shield stops quick blows and is answered at once. The full blow beats it down.
- Every blow is seen before it falls. A shield put up as it falls turns it, and
  whoever struck stands open. A shield that is only held up costs breath.
- A spear reaches further than a sabre and is helpless once passed. A matchlock
  goes through a shield, is seen being aimed, and takes long to load. A rider
  comes by three times, and a blow that lands has him out of the saddle.
- They come from more than one side and wait their turn. Hammering makes them
  readier, and they strike through it.
- "Too easy" (the owner, 30 December 2026, of the east gate). Since then the gate
  is attacked four times and three of the others have more people in them; blows are
  drawn quicker and follow sooner; footmen now and then and veterans often hold a
  blow back; a veteran strikes whoever draws back for a full blow in his face; and
  a shield that is tapped only stops a blow, it turns none (`FLUTTER`).
- Struck down, or the gate taken: the player is set on his feet and fights again
  from the attack that beat him.

| Fight in Dimdim | What is asked | Who comes | History |
|---|---|---|---|
| Practice with Heyder | Beat him with sticks | One friend | Invented |
| The valley road | Hold it until the village is on the path | Riders, then men on foot | Invented |
| The east gate | Hold it through four attacks | Footmen, spearmen, gunners, veterans | That it was attacked is documented. This day is ours |
| The winter raid | Burn three pairs of wicker screens and come back | Those who wake | Raids out of the castle, one of them by night on every post, are documented. This one is ours |
| The cistern stair | Hold them off while the gate is barred | They come out of the smoke | Fighting round the cistern is documented |
| The last night | Hold the last gate, then beat their captain | Veterans, gunners, the captain | Besiegers met with swords on the towers are documented. The captain is ours |

**The castle still falls**, as it did. Hesen was a boy who carried water; since he
fights, he is now a young man, for no child fights in these chapters.

`FightBot` (`tests/tools/fight_bot.gd`) plays the fights in three hands. One that
looks for each blow wins them all on Normal, some at the second or third go; one
that looks half the time loses most; one that only hammers loses every one but
the practice. That is a machine's hand:
**how hard they are for people is not known until people have played them.**

## Dimdim: what it is built on

| Item | In the game | History |
|---|---|---|
| Long narrow rock between two valleys, Lake Urmia to the east | Built | Documented. The rock's shape and size are ours |
| Main castle, its walls, east tower and gate | Built | Documented. No plan of it was found; the layout is ours |
| Lower castle to the west, a strong inner wall | Built | Documented |
| The cistern (Suluk): dome, spring, guard tower | Built, can be entered | Documented |
| The snow store (Buzluk): snow above, a pool below | Built, can be entered | Documented |
| Large tower outside the east gate | Built. It falls | Documented |
| Narrow path from the south gate | Built, walked | Documented |
| Mosque, houses | Built | Named by a visitor about 25 years later |
| Village, fields, fold, threshing floor under the rock | Built | A village is known to lie below. This one is invented |
| Camp, pavilion, trenches, wicker screens, tunnel mouth, casting pit, three large guns and one smaller | Built | Documented |
| Matchlocks, bows, sabres, shields, spears, stones to drop | Built | Documented as used. Exact shapes are ours |
| Robes, sashes, turbans, the besiegers' red cap | Built | Partly documented. Cut and colours need a check |
| Skins, jars, ladles, oven, loom, cradle, quern, grain pits | Built | Ordinary for the time, invented for this house |
| Sheep, goats, horse, mules, hens, dog | Built | Ordinary for the place |
| Emir Khan Lepzêrîn and Hatem Beg | Seen from afar, silent | Real. Faces and clothes are ours |
| Huts built against the walls, the shelters of those who fled up, their fires, bedding and jars | Built | Ours. We found no source that says who came up |
| Work in the yards: dung fuel, firewood, washing, churn, bread board, wool, hen house, plough, cart, drying fruit, roof rollers | Built | Ordinary for the region in later centuries; taken to be so then |
| The camp's gear: baggage, cooking, stacked arms, drums, hung skins, tether lines | Built | That there was a camp is documented. Its gear is ours |
| Hesen, singer, grandmother, sister, snow keeper, mason, guard | Built | Invented |
| Cannon, digging under the floor, hoofs, wind, oven fire, rain | Built from the game's own sounds | - |
| The story's 48 steps, films among them, from the morning in the village to the song | Built | Told page by page in the codex |

**Left out, and why**

- Music and the ballad's own words: silent until a singer or a licensed
  recording is found. No line of the ballads is quoted.
- Spoken voices: text only.
- The armies' numbers and the number of the dead: sources differ, so no figure
  is given.
- How the castle was taken in the end, and what was done to those in it. The
  player fights up to the last night and leaves with his family before it falls.

## Sources

- Encyclopaedia Iranica, *Dimdim* (iranicaonline.org).
- Açar and Gümüş, on the siege of Dimdim, 2018, in Turkish. Read through a web
  reader, not from the printed page. It gives the five parts of the fortress, the
  water, the guns cast on the spot, the mines, 14 March 1610 and the rain; the
  raids out of the castle, the night attack on every post, the fights round the
  cistern and on the towers.
- Iskandar Beg Munshi, the shah's chronicler, as those two report him.

To be checked first by a reader: the date of the smoke, the "forty days" of
casting, the two hundred people the pool could serve, and the three accounts of
how it ended.

## Measured

On a cloud computer with a software renderer, so **draw calls, triangles and
memory only. Nothing here is a frame rate, and no phone or Windows PC has run
it.** A phone's settings at medium; budgets from `.claude/rules/performance.md`.

A full turn at the place where each state begins (`tests/tools/history_speed.gd
--phone`), the most seen, before and after the yards, huts, crowds and clothes
of 30 December:

| State | Draw calls (≤ 300), before | after | Triangles (≤ 500k), before | after |
|---|---|---|---|---|
| Autumn | 214 | 195 | 349k | 290k |
| Gates | 205 | 200 | 356k | 433k |
| Siege | 191 | 190 | 394k | 455k |
| Winter | 181 | 161 | 413k | 454k |
| Smoke | 161 | 136 | 337k | 367k |
| Rain | 176 | 154 | 407k | 442k |
| Last night | 156 | 141 | 320k | 420k |
| Road | 127 | 113 | 301k | 183k |
| Years later | 169 | 149 | 270k | 199k |

Few frames are drawn in a turn on that machine, so a repeat differs by a few
per cent. Video memory: 230 to 265 MB after the first state (213 to 218 before),
up to 409 MB while it loads.

The fights, the same phone settings, seen from behind the player
(`tests/tools/fight_views.gd --phone`): 

| Fight | Draw calls | Triangles |
|---|---|---|
| Valley road | 52 to 73 | 200,000 to 207,000 |
| East gate | 86 to 122 | 221,000 to 410,000 |
| Winter raid | 95 to 149 | 293,000 to 387,000 |
| Cistern | 90 to 92 | 298,000 to 350,000 |
| Last night | 96 to 116 | 221,000 to 391,000 |

The budget there is 300 and 500,000. As on a medium PC the same fights take 110
to 195 draw calls and 200,000 to 840,000 triangles.

What paid for the new things on a phone: scanned rocks are drawn to 135 m
instead of 420 m (each costs what a tree does), the huts are five meshes instead
of two, round shapes have fewer sides, and the yards are gone past about 80 m.

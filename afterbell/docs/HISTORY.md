# The history chapters

Twelve chapters of Kurdish history, from the owner's document
"NULL METHOLOGY, 12 Kurdish Historical Chapters" (29 December 2026). They
stand beside Rojan and What Remains and change neither: their own entry on the
title screen (**History**), their own land for each era, their own save file.

**Built:** Hattin (1187), Dimdim (1609), Rawanduz (1831), Sheikh Said (1925), Ararat
(1930), Barzan (1931), Handren (1966), the March Uprising (1991) and Kobanê (2014). Botan,
Dersim and Sinjar have a place in the archive that says they are not built yet.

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
| Rawanduz itself, its land, town, court, country, yards | `history/chapters/rawanduz.gd`; `world/history/rawanduz_*.gd` |
| Beds of rock over a gorge's walls (the Cliff Country's ledges, asked of a chapter's land) | `world/history/era_ledges.gd` |
| Things of the time, animals | `world/history/era_things.gd` and its drawers `era_arms.gd`, `era_gear.gd`, `era_household.gd`, `era_works.gd`; `era_beasts.gd` |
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

**No chapter counts as done before every way in it has been walked.**
`test_zz_history_walk_<chapter>` starts where a step begins, looks for a way on
foot to where the step sends the player, and then really walks it with the
player's own body: over 480 ways in the nine chapters. It also follows every
townsman who goes up and down, for walls in their way and ground over their
feet. The other tests put the player at each goal, and so nobody saw that
Rawanduz ended at its west bridge. Three rules for a new land came of it:

- cut a way into the ground with `EraLand.cut`: the ground has a point every
  four metres, and a narrow path is lost between two of them;
- a way that leaves a bridge, a gate or a square starts at its height
  (`EraLand.eased`, `evened`);
- a doorstep is at most 45 cm (`Player.step_height`, in the chapters only).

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

### With rifles

From the 1960s on the fights are with rifles (`RifleRules`, `EraRifle`, `RifleBot`),
and STRIKE, the shield and LOCK give way to the game's own SHOOT, AIM and crouch.

- They are read as a blade is: a man comes up behind his stone, takes aim for about a
  second, fires, goes down. Stone keeps bullets out. A round that goes close by keeps
  him down, but not twice in three seconds.
- Whoever stays in one place is found: each time the same man fires at him there he
  strays a quarter less. Whoever fires over a wall shows his head for a second.
- A sergeant fires in bursts, a marksman's glass shines before he fires, a machine
  gun has to be gone round. Those marked to "take" go for what is held.
- The old rifle holds five and its bolt is worked by hand. Cartridges have an end in
  every fight but the first.
- A fight that goes forward has "ground": the next attack, and the end, wait until
  the player has come far enough. It cannot be won from the hilltop where it began.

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

## Rawanduz: what it is built on

| Item | In the game | History |
|---|---|---|
| A town on the end of a spur between two deep gorges, gardens above it | Built. Gorges about half as deep, the fort a quarter as far, mountains nearer | Documented (survey of 1888) |
| Wooden bridge under the west side, a paved zigzag cut in the cliff, a loopholed gateway over it, a lesser bridge to the east | Built, walked. The bridge burns | Documented. It had no railing; ours has one |
| Old walls and round towers, very narrow streets, stone below and brick above, flat earth roofs | Built: a wall of 19 pieces, about 200 houses | Documented. The plan is ours |
| The Mir's citadel, hall and court | Built, seen from its gate and from above | That there was one is documented. Where and how is ours |
| Gun foundry: furnace, bellows, pit and moulds, borer, anvil, charcoal, guns | Built. The player works in it | The foundry and Wasta Rajab are documented. How it was laid out is ours |
| Mint, its press and coins | Built | The coins are documented. A screw press there is a guess |
| Bazaar, saddler, dyer, serai, mosque and minaret | Built | Ordinary for such a town; named by travellers in general terms |
| Square fort with four corner towers on a hill to the north | Built, can be walked in | Documented (1888). In the Mir's years: said of a fort outside the town |
| Ottoman camp in rows, pavilion, battery behind baskets, four field guns, powder | Built | An army came. Where it stood is not known to us |
| Yazidi village, spring, mulberry, burnt houses | Built | Invented, standing for the hundreds that were burnt |
| Flintlocks of the hills, muskets with bayonets, sabres, shields | Built | Usual for the time |
| Turbans, short coats, wide trousers; the new army's fez, blue jacket and white belts | Built | After travellers' drawings and Mahmud II's reform. Need a check. Yazidi dress is kept plain until somebody who knows has looked |
| Mir Muhammad, Reşid Mehmed Pasha, Wasta Rajab, the mufti Khati, Ali Beg | Named or seen from afar, silent | Real |
| Xidir, Ehmed, their mother and sister, the foreman, Mam Şemo and his family | Built | Invented |
| Five fights and a practice bout | Built: robbers on the gorge road, raiders at the village, the bridge, the night at the guns, the garden gate | Invented. The sources tell of the campaign, the advance and the surrender |
| Fresh cut stone: beds of limestone in both gorges | Built from the Cliff Country's ledges | - |

**How its hard parts are told**

- The campaign against the Yazidis is not left out and not played from the side
  of those who did it. The player stands before one door. The codex says in
  plain words what was done and that Yazidis count it among the genocides in
  their history; the numbers are given there as what the sources claim, never in play.
- The hero made the guns and the charcoal seller brought the charcoal. Nobody
  in the story is let off, and nobody is told what to think of the Mir.
- **Nobody from the Yazidi community has read it. That should happen before it
  is shown to the public.**

**Left out:** music, voices; what became of the captives, beyond what is said in
the film and the codex; the attacks on Alqosh and Rabban Hormizd, which have a page and no scene.

## Handren: what it is built on

Handren and Barzan are one entry in the owner's list. This is its first part,
May 1966; Barzan, 1931 to 1932, comes after it.

| Item | In the game | History |
|---|---|---|
| Handren above the valley, Zozik across it, the stream and the road between | Built. A sixth of the real height, an hour's walk made two minutes | Documented. The slopes' shape is ours |
| Oak woods on Handren | Built | Documented, and why the fighters could not be seen |
| Low walls of loose stone, about a metre high | Built, held, lost on purpose | Documented in a company commander's memoir. This row of them is ours |
| Loosened stones pushed down the slope | Built, played | Documented |
| The cave with flour, sugar and a fire | Built | Caves with stores are documented. This one is ours |
| The army's camp between the two mountains with nobody on the heights | Built: tents in lines, lorries, sacks, wires, two guns | Documented |
| The outpost and its mortar | Built, taken | That mortars stood under the mountain is documented. This one is ours |
| Two cars with white cloths | Built | Told by one account |
| The village on the lower step, its wedding | Built | Invented |
| A street of Rawanduz with a tea house and a wireless | Built | Ordinary for the time. The street is ours |
| Old bolt rifles, some of the army's own automatic ones, few cartridges | Built. The player has forty to a hundred and counts them | Documented. The scan is of a like rifle, not of the exact one |
| Jackets, wide trousers, sashes, small turbans, cartridge belts; plain khaki | Built | After photographs of the 1960s. No unit's mark is shown |
| Mustafa and Idris Barzani, Captain Kamal Naaman, the army's commanders | Named in the codex, not shown | Real. Who planned the attack is disputed |
| Hemin, Sabir, Şirin, Yusif, Selam, Kak Rizgar, Mam Qadir, Jasim, the doctor | Built | Invented |
| Five fights with rifles, and tins on a wall to learn on | Built: the mule path, the wall, the last hour at the wall, the outpost, the camp | The mule path is invented; the others stand for what is told of 2 to 12 May |

**How its hard parts are told**

- Both sides are people. The first soldier met by daylight is lying down, thirsty,
  and from the marshes. He goes home with a blanket.
- What the fighters do in the end is a rout of men who were asleep. Nobody cheers.
- One name is missing at the end of the battle, and the game does not say for a long
  while whether he lives, because nobody knew.
- No number of dead is given in play. The codex says how far apart the numbers lie.
- Two sources that contradict each other are both in the codex: the days before the
  attack, and who planned it.

**Left out:** aircraft, which several accounts speak of; the Iranian and
Israeli officers of some accounts, beyond one line in the codex; music and voices.

## Barzan: what it is built on

The second part of the owner's entry, 1931 to 1932. The player is Tahir, a
raftsman's son on the Great Zab.

| Item | In the game | History |
|---|---|---|
| Barzan on the left bank of the Great Zab, terraces of rice, fruit trees, a watermill in the rock | Built. Distances are drawn in; the border is days away in truth | Documented in a British military report. No plan of the village of that time was found, so the plan is ours |
| The raft on ten blown-up sheepskins, one paddle, the animals swimming behind | Built, steered by the player twice | Documented |
| The lodge with its guest house | Built | That the sheikhs fed guests and sheltered people who had fled is documented. This house is ours |
| The high pasture, the tents and the fold | Built | Ordinary for the region. Ours |
| The brook and its walls | Built, fought over | A fight in December 1931 is told of in Kurdish accounts. This brook is ours |
| The supply road in April 1932 | Built, its loads cut | That the road was cut for days and food dropped from the air is documented. This narrow place is ours |
| Aeroplanes over the villages, papers dropped before them | Built: two-seaters with open cockpits. They come over two of the fights | Documented. The officials' denials and a later historian's finding are both in the codex |
| Two British airmen held and given back | Built, as two invented men | Documented. The real names are not used |
| The pass and the border post in June 1932 | Built | The crossing is documented. This pass and this post are ours |
| Bolt rifles on all sides, one light machine gun with a drum to a company | Built. The drum gun is made for this chapter | Ordinary for the time |
| Jackets, wide trousers, sashes; khaki with shorts and wrappings; leather caps and fleece | Built | After photographs of the 1920s and 1930s. No unit's mark is shown. The red and white turban is left out: no source read says whether it was worn in 1931 |
| Sheikh Ahmed, Mustafa Barzani and Muhammad Sadiq | Named in the codex, not shown, not quoted | Real |
| Tahir, Mam Teha, Xezal, Dapîr Gulê, Derwêş, Reşo, Fuad Efendi, Harding, Pike, the sergeant | Built | Invented |
| Five fights with rifles, one bout with sticks | The fold, the brook, the supply road, under the aeroplane, the pass; the bout is with a friend | The fold and the bout are invented; the others stand for what is told of 1931 and 1932 |

**How its hard parts are told**

- Who raided whom is told both ways in the codex. The raiders in play belong to nobody.
- What was believed at the lodge is told very differently by followers, enemies and
  British officers, and the game does not decide it.
- The village is bombed while the player brings his family out of it. The houses fall
  from afar, and nobody is shown dying.
- The airmen have eaten in the house and may not be touched. A friend whose brother
  died that morning does not see it so, and is held back with a stick.
- The father stays with the raft, and nobody ever knows what became of him.
- No number of dead is given in play.

**Left out:** the fighting of the year after June 1932; the exile, beyond one page in
the codex; music and voices.

**An aeroplane** (`EraAir`) comes over on a beat of its own. It is heard first, comes
straight on, drops what it has along its line and climbs away slowly. Stone keeps it
off, and so does leaving its line. In one fight it can be brought down by aiming
ahead of it. **The raft** (`EraRaft`) is steered across a current that carries it
past the landing; then it is hauled up and tried again.

## Hattin: what it is built on

The first chapter of the owner's list, May 1187 to summer 1188. The player is
Behram, a young rider of the Mihrani. It is told as a story about water.

| Item | In the game | History |
|---|---|---|
| The plateau with its two horns, the spring of Tur'an, the spring by the village of Hattin | Built. A day's march is drawn in to some minutes' ride, and the camp in the Hauran is moved near | The shape of the hill and the order of the springs are documented |
| The camp at Ashtara: tents, horse lines, mess, the sultan's tent | Built | The gathering in May and June 1187 is documented. The plan is ours |
| Kurds of the Mihrani, Hakkari, Humaydi and Zarzari under their own commanders | The player's people; the others are named | Documented. That Turks were the larger part of the army is said in the codex |
| The march past the spring on 3 July, the night without water, the drums | Built | Documented by both sides |
| The camels with arrows, the water from the lake | Built, and carried by the player | Documented |
| The burnt grass and the smoke | Built | Documented; who lit it, and when, is disputed, and the codex says so |
| The knights' charges and the line that opened for Raymond | The charge is fought; the opening is only seen | Documented; what Raymond meant by it is disputed |
| The red tent and its fall | Built, fought up to. Nobody is shown cutting its ropes | Documented by a son of the sultan, through Ibn al-Athir |
| The two hosts seen from afar | Built as simple figures, some hundreds | The real numbers are disputed. No number is given in play |
| Prisoners on the hill, and water for one of them | Built | That captives drank is documented. This one is ours |
| What was done to the prisoners two days later | Told in the codex and in the story, not shown | Documented |
| The dead, and the graves by the spring | Built, plainly | Ours |
| The bones a year later, the foundations on the hill | Built | Documented by Ibn al-Athir, who crossed the field |
| The village at the spring, its people | Built. Salim and Zeyneb live there | That such villages had Muslims, Christians of the East and Jews in them is documented. This one's houses are ours |
| Saladin, King Guy, Renaud, Raymond, Dirbas, Ibrahim of the Mihrani | Named in the codex. Never shown near, never quoted | Real |
| Mail, helmets, long shields, crossbows, padded coats | Built | After finds and pictures of the twelfth and thirteenth centuries. How Kurdish riders in this army dressed is written nowhere. Nobody wears a cross or another sign |
| Behram, Mûsek, Togan, Ferec, Salim, Yûnus, Renier, Zeyneb | Built | Invented |
| Four fights and a bout with sticks | The spring, the water camels, the line before the banner, the way up to the tent | The charge and the hill stand for what is told. The fight at the spring and the one at the camels are invented |

**How its hard parts are told**

- Nobody in it fights for a faith against another. The player's friends are a Turk, an
  Egyptian and a man of the lake; on the other side there is a boy who is thirsty.
- Winning the hill is not the end. The prisoners, the graves and the field a year later
  come after it, and the last thing carried home is a friend's cup.
- The killing and selling of prisoners is said in the same plain voice as the sultan's mercy.

**Not built, and why:** the siege of Tiberias and the sultan's own tent from inside
(no Kurd of the sources is placed there); the relic that the Franks carried is
not mentioned, because it is holy to people who may play this; music and voices.

## Sheikh Said: what it is built on

Chapter 6 of the owner's list, January to July 1925. The player is Selîm, a young
village teacher. It is told as a story about three books and one page.

| Item | In the game | History |
|---|---|---|
| Zinar, thirteen houses on a slope near Piran | Built, whole and burnt | Invented. That villages here were burnt in April 1925 is documented |
| The schoolroom: board, benches, stove, a teacher's table | Built, one walks into it | The law of 1924 is documented, this room is ours |
| The closed religious school with its book room and a niche in the wall | Built, one walks into it | The closing in spring 1924 is documented. Hidden books are told of by many families |
| Diyarbekir: walls of black basalt with round and square towers, a white band of writing, the Mardin gate, the Mountain gate | Built. Two of four gates, and a small part of more than five kilometres of wall | Shape, stone and height are documented. The writing on the band cannot be read, because it is not copied |
| The street, houses of black stone with white joints, a minaret on four pillars, a tea house | Built | The manner of building is documented, the plan is ours |
| The gardens going down to the Tigris in terraces, the bridge of ten arches | Built | Documented. The bridge lies nearer than it does |
| The night of 6 to 7 March: all gates at once, machine guns on the wall | Built and fought, from garden wall to garden wall | Documented |
| Those who got in by the Mardin gate | Told by one who was inside | Told by two later accounts, which give different nights |
| The army in April, its aeroplanes, burnt villages | Built and fought above the village | Documented |
| The capture at the bridge near Varto, the court, the hangings on 29 June | Said on a card and in the codex. Never shown | Documented |
| Families sent west | Built: three carts before the Mountain gate | That families were sent is documented |
| The Armenians of the city | One of them is met. 1915 is named, and that Kurds had a part in it | Documented. Şuşan is invented |
| Sheikh Said | Named in the codex and on one card. Never shown, never quoted | Real |
| Faith or nation | Three men at three fires give three reasons; the codex gives both readings and chooses none | Disputed |
| Felt caps, wool, soft army caps, lambskin, fez; no hat yet | Built | After photographs. The hat law came in November. No historian of dress has seen them |
| Selîm, Zerîfe, Hesen, Xalo Bekir, Şêro, Nihat Bey, Riza, the old rider, Dilan | Built | Invented |
| Five fights and a bout with sticks | The cutting, the garden walls, the way to the bridge, the gap, the burnt village | The garden walls stand for what is documented. The other four are invented |

**How its hard parts are told**

- No fight changes how it ends. The city is not taken, the village burns, the brother is
  sent away. What the player brings home is paper.
- On the other side there is an inspector who keeps his word, and a soldier of the village
  who was made to carry the straw.
- The seamstress says who took her family's books, and that some of them wore caps like his.

**Not built, and why:** the sermon at Piran (the recorded words would need a page
number and a reader of Zazaki); the other two gates; the bridge at Varto; the
court; Zazaki itself: the game has no Zazaki, and the chapter says so by what
its people do. Music and voices.

## Ararat: what it is built on

Chapter 7 of the owner's list, June 1929 to September 1930 and much later. The player is
Mîran, the son of a herding family. It is told by two bells, one high and one low: when
both can be heard, everybody is at home.

| Item | In the game | History |
|---|---|---|
| Great and Little Ararat, the saddle, the spring Serdarbulak | Built, drawn in: the way up takes most of a day in truth | Documented |
| Lava over the slopes, streams that are lost in it, a pool of snow water | Built, black basalt in beds and blocks | Documented. Thirst in sight of the snow is told by travellers and by those who remembered 1930 |
| The black tents, woven in strips, reed fences, butter swung in a skin | Built, one walks in | Documented by travellers of the 19th century |
| The fighters' camp, a cave lived in, a small copying press, the flag | Built | Documented. How the sun on the flag looked is disputed: here it is a plain disc |
| Ihsan Nuri, Ibrahim Heski, Yaşar Hanım | Named in the codex. Two people far off by a flag are all that is shown. No words | Real |
| A woman who fights (Zerê) | Built | Invented. That women carried cartridges and some fought is documented |
| Aeroplanes from June 1930, one of them down in the upper grass | Built and fought under | The bombing is documented. Two lost in July are told of; the crew, and Cemal, are invented |
| The valley of Zilan, July 1930 | Told at the fire by one who comes from there. Later a stone beside the road. Nothing of it is shown | A massacre of unarmed villagers is not in doubt; the number is disputed and not named in play |
| The ring of September 1930, the way out by night over the saddle | Built and fought, from wall to wall | Documented |
| The list of the families sent west | One clerk with a list, who is glad when it is simple | That families were sent is documented |
| The border that moved in 1932, the closed mountain, the return after 1950 | Told, and played in the last part | Documented |
| Clothes: felt caps with a cloth wound round, wool, strong reds and blues for women | Built | After descriptions and photographs, some of them older than 1930 |
| Five fights | Robbers at the pool, the end of the lava, the upper grass, up to the spring, the saddle | The last two stand for what is documented. The other three are invented |

**How its hard parts are told**

- No fight changes how it ends. The family is parted in a cloud, and one of them comes back.
- What is found again is small: a pool, cartridge cases, one of two bells, a tent with a strip
  missing. It is not explained.
- An airman on the other side is met alive and given water.

**Not built, and why:** the camps lower down and the Persian side (the chapter stays with one
family); any picture of Zilan; the number of anybody; music and voices.

## The March Uprising: what it is built on

Chapter 10 of the owner's list, March to October 1991 and many years later. The player is
Rêbîn, who mends radios in Ranya. It is told by what comes out of a loudspeaker. He looks for
his brother Dilşad, who was taken away three years before.

Many people who lived through this are alive. None of them has read it. It is to be shown to
them before it is shown to anybody.

| Item | In the game | History |
|---|---|---|
| Ranya: one street with its mosque, tea house, workshop and station, barracks before the town | Built, its plan ours | That it began here is documented. 5 March, a Tuesday, is the town's date; Middle East Watch writes on or about 4 March. Both are said |
| The story of a dead man who was not dead, mud on a picture | Played: the player chooses what to tell the street | Told by one who took part (Peregraf, 2025) |
| The mosque's loudspeakers, in Kurdish to the people and in Arabic to the soldiers; prisoners fed at the mosque | Played | Told by the same |
| Bands on the government's pay, who changed sides | Kamaran, a cousin, and his men turn round in the field | Documented; most changed within days, after secret talks |
| The sixth of March: a column from Koya turned away, three tanks left | Built and fought. Ditch and walls are ours | Told; the details are invented |
| The Red Security in Sulaymaniyah | Built, its plan ours. Fought from the gap in the wall to the corridor | Documented: one or two days of resistance, cells, the marks in its walls, a museum since 2003. **Nothing that was done to people in it is shown** |
| What was done to those who were taken there | Told in the codex as killing without trial. In play one prisoner is led out past the crowd; that is the step, and it cannot be refused | Documented; the number is disputed, and both ends are given |
| The papers | Drawers by village are found and read | Documented: about eighteen tons taken out of the country |
| Kirkuk | Heard on the radio | Taken about 20 March, lost on 28 and 29 March |
| Helicopters over the roads | One flies over people who walk; the player gets them behind rocks. It is never brought down | Documented |
| The flight, the pass, nine nights on the border | Built and played. The fight at the pass is invented, and the codex says so | Documented. No number of dead is named in play |
| Boxes from aeroplanes, some in minefields | Played: a boy is stopped, and the way goes in somebody's footprints | Documented |
| October 1991, the museum | Told, and played in the last part | Documented |
| Clothes: jackets and trousers of the town, Kurdish dress with a sash, olive drill | Built | After photographs of 1991. No badge, flag or party sign; the picture has no face |
| Four fights | The street, the ditch, the Red Security, the pass | The first three stand for what is documented |

**How its hard parts are told**

- A crowd is never an enemy, and nobody unarmed is a target. No step is against prisoners (`test_no_step_is_against_prisoners`).
- The brother is not found. What is found is a drawing of the house on a cell's wall.
- At the end a schoolgirl has to write down ten things before twelve.

**Not built, and why:** Kirkuk and Halabja as places; the parties and their leaders (named in
the codex at most); any picture of torture or of the killing in the yard; who died on the
mountain, which is told in one line by a nurse.

## Kobanê: what it is built on

Chapter 11 of the owner's list, September 2014 to the spring of 2016. The player is Baran, a
baker's apprentice of nineteen. Those who stay in a town that is being shot to pieces have to eat.

Almost everybody who lived through this is alive, and the war it belongs to is not long over.
None of them has read it. It is to be shown to them before it is shown to anybody.

| Item | In the game | History |
|---|---|---|
| The town on the railway, the border along the rails, the gate | Built, its plan ours; only the railway in the north, the hill in the south and the east that was destroyed most are its real places | Documented. The hill stands much nearer to the houses here |
| The villages, those who fled | Told on the street and at the fence, with what had to stay behind | Documented; the numbers grew for weeks, and two of them are given |
| The hill Mishtenur, lost and taken back | Fought on one evening, walked up again in January | Documented: 5 to 6 October 2014 and 19 January 2015 |
| Arîn Mîrkan | Named in the codex, neither shown nor speaking | Documented |
| Cloths across the streets | The player hangs them | Documented by photographs of many reporters |
| An old bakery put in order during the siege | Played. Its people are invented | Reported from the town in November 2014. For how many it baked is disputed: over 3,600 or about 2,000 |
| Bundles from aeroplanes | One is fetched and held | 27 in the night to 20 October 2014, at least one lost. The fight for this one is invented |
| The Peshmerga, the Free Syrian Army | One of each among the friends | Documented: about 150 on 31 October, about fifty two days before |
| The gate, 29 November | Fought | Attacks on it and four car bombs on that day are documented; the course is ours |
| Holes from house to house | Fought from room to room as far as a school | Documented |
| 26 and 27 January 2015 | The town can be walked through, the east in ruins | Documented; about seven tenths destroyed |
| 25 June 2015 | Told in a film and in the codex. One invented man of the chapter is among the dead | Documented: more than 220, the counts differ. **Not shown** |
| The ruins left as a museum | Said by one of the people | Planned and begun; how far it is today was not looked up |

**How its hard parts are told**

- What was done to people in the villages is named in the codex and never shown.
- The attackers wear dark and earth colours. No flag, sign, song or word of any side is shown, theirs least of all.
- That several states call the defenders' mother party terrorist is said once, in the codex, and not judged.
- A friend dies between two parts. It is a pinch of salt that says so.

**Not built, and why:** tanks that drive, car bombs and air strikes as things one sees (they are
told); the camps beyond the border; any known commander.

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

For Rawanduz:

- Captain Maunsell's survey of the country round Rawanduz, 1888 (British
  Library, on qdl.qa). It describes the place fifty years after the Mir.
- The articles on Muhammad Pasha of Rawanduz and on the campaigns against the
  Yazidis at wikipedia.org, with the works they rest on (Ates, Eppel, Jwaideh,
  Nebez; Badger, Layard, Ali 2019). The works themselves were not read.
- Kurdistan24 on Wasta Rajab and the two cannon that remained.

To be checked first by a reader: that the fifty years between the Mir and the
survey changed little of the place, the mint, the mufti's ruling and how much
it decided, and everything said of the Yazidis.

For Handren:

- The article on the battle at wikipedia.org with the works it names, and a thesis
  on the Peshmerga that the owner's document points to (its pages on 1966, which
  rest on O'Ballance, McDowall and Schmidt). Those works themselves were not read.
- The memoir of an Iraqi company commander at algardenia.com, in Arabic, written
  decades later. The low walls, the woods, the mule trains and the rolled stones are his.
- An article at mj-iq.com on Bahauddin Nuri's memoir, in Arabic.
- Kurdistan24's text of a statement of 2016 for the fifty years, in Kurdish.

To be checked first by a reader: which height was held on which day from 2 to 12
May, what the walls really looked like, what was worn, and whether anybody who was
there, or their families, would have it told otherwise.

For Barzan:

- The military report on Iraq, area 9, in the Qatar Digital Library: the river, the
  raft, the villages and their fields.
- The debates of the House of Commons of 6 and 11 April 1932. They hold one side's view.
- An article of the University of Babylon, in Arabic, on the British press of 1931 and
  1932: the December force, the cut road, the truce, the two airmen, the hours flown.
- The thesis on the Peshmerga that the owner's document points to, its pages on 1931
  to 1933.
- The article on the revolt at wikipedia.org. The page that the owner's document names
  for this chapter could not be opened.

To be checked first by a reader: somebody of Barzan, on what was worn and believed in
1931, the lodge, and whether the families of those who lived it would have it told
otherwise.

For Hattin:

- Benjamin Kedar, "The Battle of Hattin Revisited", at deremilitari.org: the ground,
  the springs and how much they give, the two days hour by hour.
- Ibn al-Athir's account, in Gabrieli's collection of Arab historians: the night, the
  fire, the son's words on the tent, the bones.
- The article on the battle at worldhistory.org, which the owner's document names.
- An article in the journals of sanad.iau.ir on Kurds outside the sultan's own house:
  which peoples served, and under whom.

To be checked first by a reader: a historian of the period on the Kurdish contingents,
on dress, and on the order of fire, charge and hill; a Christian and a Muslim reader on
how both sides are spoken of.

For Sheikh Said:

- Uğur Ümit Üngör, "Young Turk social engineering, mass violence and the nation state
  in eastern Turkey, 1913 to 1950", thesis at pure.uva.nl, chapters 4 and 6: the siege,
  the burning of villages, the courts, the schools, the medreses.
- The article on the rebellion at wikipedia.org, which rests on Olson, van Bruinessen
  and Özoğlu. Their books were not read.
- A chronology at bianet.org and an article at rudaw.net (both in Turkish): the Mardin
  gate, with a night that differs from the siege's.
- Cihat Kar at zazaki.de: Piran, and the bridge near Varto.
- The evaluation of Diyarbakır fortress and the Hevsel gardens for the world heritage
  list: length, height, stone and towers, terraces, bridge.
- The Cambridge history that the owner's document names could not be read in full.

To be checked first by a reader: somebody from Dicle (Piran) and a speaker of Zazaki; a
historian of the early republic; an Armenian reader of Diyarbekir for Şuşan, before it is
shown to the public.

For the March Uprising:

- Middle East Watch, "Endless Torment: The 1991 Uprising in Iraq and Its Aftermath", June
  1992 (hrw.org): the days, Sulaymaniyah, Kirkuk, the helicopters, the flight.
- Niyazi Hama Aziz on 5 March 1991 in Ranya, told to Peregraf, 2025 (peregraf.com). One
  man's memory, marked as that.
- An article for the anniversary at rudaw.net.
- The articles on Amna Suraka and on the battle of Kirkuk at wikipedia.org, which rest on
  works that were not read.

To be checked first by a reader: people of Ranya and Sulaymaniyah who were there; somebody
whose family was held in the house; a historian of 1991; an Arabic reader from the south for
Kadhim and Selman.

For Kobanê:

- The articles on the siege of Kobanî, on the town, on its canton, on Arîn Mîrkan and on the
  massacre of June 2015 at wikipedia.org, with the works they rest on. The works themselves were not read.
- Reporters of the Associated Press in the town, November 2014 (newsinfo.inquirer.net and gulfnews.com):
  the bakery, how many it baked for, how people lived.
- PUKmedia, "Only one bakery can operate", 2014.

To be checked first by a reader: where the bakeries stood and when the last one stopped; how
many had stayed; the days on which the hill was lost; whether the June night may be told like this.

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

**Rawanduz**, a full turn where each state begins, the same phone settings:

| State | Draw calls (≤ 300) | Triangles (≤ 500k) | Video memory |
|---|---|---|---|
| Works | 203 | 493k | 248 MB |
| Road | 119 | 316k | 225 MB |
| News | 177 | 431k | 246 MB |
| Village | 139 | 176k | 227 MB |
| Casting | 185 | 449k | 280 MB |
| Bridge | 124 | 314k | 227 MB |
| Siege | 180 | 481k | 230 MB |
| Raid | 165 | 368k | 226 MB |
| Last | 193 | 497k | 228 MB |
| Emptied | 157 | 491k | 229 MB |
| Later | 166 | 441k | 236 MB |

The works and the last night stand close under the budget: nothing more can be
added there without taking something away. Places between those points were not counted.

**Handren**, the same way:

| State | Draw calls (≤ 300) | Triangles (≤ 500k) | Video memory |
|---|---|---|---|
| Wedding | 160 | 303k | 228 MB |
| Path | 100 | 164k | 206 MB |
| Cave | 120 | 201k | 212 MB |
| Walls | 136 | 289k | 214 MB |
| Held | 113 | 255k | 209 MB |
| Dusk | 122 | 291k | 208 MB |
| Night | 128 | 238k | 216 MB |
| Dawn | 114 | 291k | 209 MB |
| Valley | 147 | 422k | 223 MB |
| Truce | 117 | 236k | 211 MB |
| Town | 154 | 239k | 218 MB |
| Later | 129 | 240k | 211 MB |

The valley at dawn stood at 562k before. On a phone the oak woods have a fifth fewer
trees now and are drawn to 175 m. Places between those points were not counted.

**Barzan**, the same way:

| State | Draw calls (≤ 300) | Triangles (≤ 500k) | Video memory |
|---|---|---|---|
| River | 106 | 178k | 247 MB |
| Pasture | 116 | 225k | 241 MB |
| Guests | 125 | 301k | 242 MB |
| Winter | 113 | 317k | 243 MB |
| After | 113 | 266k | 244 MB |
| Spring | 104 | 202k | 209 MB |
| Air | 107 | 232k | 206 MB |
| Airmen | 108 | 204k | 207 MB |
| Cave | 140 | 250k | 242 MB |
| Handover | 105 | 210k | 240 MB |
| Leaving | 107 | 231k | 241 MB |
| Pass | 139 | 365k | 238 MB |
| Border | 131 | 333k | 240 MB |
| Home | 98 | 249k | 241 MB |
| Later | 98 | 155k | 248 MB |

Places between those points were not counted, nor were the fights themselves.

**Hattin**, the same way:

| State | Draw calls (≤ 300) | Triangles (≤ 500k) | Video memory |
|---|---|---|---|
| Muster | 178 | 282k | 228 MB |
| Evening | 171 | 344k | 211 MB |
| Turan | 96 | 379k | 212 MB |
| Drink | 132 | 363k | 213 MB |
| Night | 147 | 340k | 211 MB |
| Fire | 117 | 392k | 225 MB |
| After charge | 104 | 412k | 225 MB |
| Hill | 99 | 388k | 224 MB |
| Silence | 110 | 326k | 230 MB |
| Grave | 87 | 233k | 228 MB |
| Bones | 91 | 358k | 234 MB |
| Later | 112 | 315k | 234 MB |

The two hosts cost little: a man far off is a few triangles. Places between those
points were not counted, nor were the fights themselves.

**Sheikh Said**, the same way:

| State | Draw calls (≤ 300) | Triangles (≤ 500k) | Video memory |
|---|---|---|---|
| School | 111 | 238k | 206 MB |
| Evening | 102 | 248k | 194 MB |
| News | 123 | 286k | 206 MB |
| Road | 111 | 232k | 217 MB |
| Camp | 174 | 283k | 225 MB |
| Night | 128 | 297k | 220 MB |
| Dawn | 121 | 273k | 198 MB |
| April | 126 | 327k | 206 MB |
| High | 135 | 189k | 206 MB |
| Burnt | 116 | 255k | 237 MB |
| City | 133 | 199k | 230 MB |
| Carts | 129 | 178k | 241 MB |
| Home | 124 | 243k | 197 MB |
| Later | 124 | 250k | 198 MB |

The city's roofs are joined into one piece to a quarter. Places between those points
were not counted, nor were the fights themselves.

**Ararat**, the same way:

| State | Draw calls (≤ 300) | Triangles (≤ 500k) | Video memory |
|---|---|---|---|
| Arrive | 106 | 177k | 259 MB |
| Pasture | 121 | 264k | 250 MB |
| Evening | 130 | 421k | 250 MB |
| Raid | 99 | 182k | 248 MB |
| Camp | 113 | 304k | 256 MB |
| Air | 110 | 290k | 252 MB |
| Lava | 72 | 266k | 249 MB |
| Wreck | 76 | 230k | 249 MB |
| Zilan | 114 | 347k | 251 MB |
| Ring | 81 | 314k | 251 MB |
| Spring | 85 | 282k | 250 MB |
| Saddle | 97 | 315k | 251 MB |
| Alone | 84 | 211k | 251 MB |
| Return | 71 | 95k | 252 MB |
| Again | 113 | 235k | 254 MB |
| Later | 119 | 316k | 254 MB |

Places between those points were not counted, nor were the fights themselves.

**The March Uprising**, a full turn where each state begins, the same phone settings:

| State | Draw calls (≤ 300) | Triangles (≤ 500k) | Video memory |
|---|---|---|---|
| Rain | 123 | 247k | 231 MB |
| Bars | 132 | 413k | 219 MB |
| Fired | 115 | 370k | 217 MB |
| Voice | 139 | 473k | 225 MB |
| Road | 109 | 304k | 225 MB |
| Over | 109 | 309k | 228 MB |
| City | 87 | 338k | 227 MB |
| Opened | 114 | 458k | 229 MB |
| Fire | 103 | 280k | 230 MB |
| Leaving | 106 | 329k | 230 MB |
| Pass | 111 | 251k | 229 MB |
| High | 132 | 362k | 230 MB |
| Boxes | 133 | 306k | 230 MB |
| May | 83 | 225k | 229 MB |
| Later | 95 | 363k | 229 MB |

**Kobanê**, a full turn where each state begins, the same phone settings:

| State | Draw calls (≤ 300) | Triangles (≤ 500k) | Video memory |
|---|---|---|---|
| Queue | 124 | 349k | 242 MB |
| Tractors | 111 | 300k | 230 MB |
| Fence | 99 | 287k | 231 MB |
| Hill | 79 | 201k | 234 MB |
| Sheets | 91 | 256k | 234 MB |
| Oven | 112 | 449k | 235 MB |
| Fired | 105 | 438k | 234 MB |
| Guests | 116 | 499k | 239 MB |
| Gate | 104 | 331k | 238 MB |
| Walls | 90 | 303k | 238 MB |
| Board | 97 | 393k | 238 MB |
| Top | 82 | 187k | 238 MB |
| Free | 93 | 294k | 239 MB |
| Later | 126 | 386k | 240 MB |

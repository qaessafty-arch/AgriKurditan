# History chapters: what is open (2027-01-02)

The plan and what each of the twelve chapters must be built on is `docs/HISTORY.md`. Order of work: Rawanduz's blocked road first, then Hattin, Sheikh
Said, Ararat, then Botan, the March Uprising, Kobanê, Dersim, Sinjar.

## First: Rawanduz cannot be played past the west bridge

Seen by the owner on a phone, and measured headless on 2027-01-02 by walking the player (not placing them) from the bridge toward `bend`, in the step "Follow the
gorge road down to the mules":

- `RawanduzLand._init` (world/history/rawanduz_land.gd, about line 84) forces only the first two points of `gorge_road` to the bridge's height
  (`BRIDGE_Y` 40.0 and 40.6). Point 2, eight metres on, keeps the height of the wild land: 47.7, with the floor at 49.2. That is 7 to 8 metres up in
  8 metres, with a side slope on top of it. The player slides at about (-116.7, 41.8, 9) against normals like (0.74, 0.68, -0.04) and never gets up.
  `floor_max_angle` is 48 degrees.
- From point 3 on the road is good (it climbs about 1 to 1.5 metres in 9).
- The road has to climb evenly from the bridge to point 5 or so. Look at `east_road` too (only point 0 is forced), and at the way on to the bridge from the
  town side: a player put down at (-84, 6) and walked west slid off into the gorge beside the abutment.
- A player who falls into the gorge there gets put back to where the last step was done. See that this spot is on the road.

Why no test saw it: `HistoryCase.play_through` puts the player at each goal. **Wanted: a test that walks**, with real physics, from the place where a state
begins to each goal in turn, for every chapter, and fails where nobody gets on. The owner asks that routes are checked like that before a route is called done.

Two more things from the owner's phone pictures of Rawanduz:

- In the town, in "Buy what the foundry needs, and see the town", two men stand or sit in the ground up to the waist beside the player.
- In the gorge, a phone draws the flat ledges (`EraLedges`) as loose slabs that stand out of the slope beside the river.

## Where each chapter stands

| Chapter | Branch | State |
| --- | --- | --- |
| Dimdim, Rawanduz, Handren, Barzan | `claude/history-handren`, PR #98 to main | Built and tested, but see above. PR #89 is the same work's older branch |
| Hattin | `claude/history-hattin` | Built. Suite of 32 parts: 1 to 20 run, one fault (the archive's test) mended; 21 to 32 not run. Needs its TEST_REPORT entry |
| Sheikh Said | `claude/history-sheikh-said` | Built. Chapter tests pass. Its second rifle fight was eased by one man after a run that did not end; the fight tests have not been run since. Suite not run |
| Ararat | `claude/history-ararat` (holds all of the above) | Playable from first step to last in a test; people and goals stand on ground. Open: see below |

Ararat, still to do: the last 72 lines in three languages (`tools/language_sheet.py` after that); the ledges over the camp are pale limestone and should be
dark lava; the lava walls are smooth between their blocks; the five fights have not been played by the test's player once; pictures of each fight; phone
counts for every state; HISTORY, CHANGELOG, CULTURE_REVIEW, DECISIONS, TEST_REPORT.

Botan, Dersim and Sinjar wait for the owner's choice on how much of each is fought, and the communities are asked first.

## Rules the owner set for these chapters

- The story is played and fought, not only read: hard, real fights, defence and attack. They found Dimdim's first version too easy.
- Everything each chapter needs is built: places, parts, clothes, tools.
- Real people never speak and are seen only from afar; invented people are named as invented; no points or counts for suffering; disputed numbers are
  shown as disputed.
- Nothing is merged without the owner. No person has played Hattin, Sheikh Said or Ararat yet, and no speed was measured on a real phone.

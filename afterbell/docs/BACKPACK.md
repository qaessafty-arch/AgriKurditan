# The backpack

From the owner's concept picture and brief ("Interactive Backpack", 2026-12-27).
TESTED by `test_backpack`, `test_zz_backpack`, `test_zz_pack_page` and `test_touch_scroll`; not
VERIFIED: nobody has played it on a phone or a PC.

## What is there

| Part | How it works | Code |
|---|---|---|
| Button and key | A round button under Pause on touch, Tab on a keyboard, Back on a gamepad. The key can be changed; the button can be moved in the layout editor | `HUD.btn_pack`, `InputActions.BACKPACK` |
| The page | Worn things left, the chosen thing large, a grid of places, kinds along the right, money and weight on top, a row of buttons to Map, Missions, Equipment, Commander, Clan, Settings, Your land and Owner. Its own layout upright and for right-to-left languages | `ui/pack/` |
| Four sizes | Small field pack 200, Mountain 350, Expedition 500, Long-road 650. Bigger ones are bought at the market for 160, 340 and 600 dinars. Each looks different on the back | `PackItems.PACKS`, `PackModel` |
| Weight | From four fifths full, running tires you sooner | `Backpack.burden` |
| Rounds | Guns load from the pack: rifle rounds, pistol rounds, shotgun shells. The gun's card shows what is in it and what is left | `Firearm.pouch` |
| Healing | Dressing, painkillers, first-aid kit, flask of tea. Each takes seconds; a shot, a run or a heavy hit stops it and nothing is lost. H or the first-aid button picks what helps most | `RojanPack.use`, `Spyeye.best_heal` |
| Torch | A light you turn on and off | `RojanPack.set_torch` |
| On the ground | Leave things, take them again; fallen militia leave a few rounds and sometimes medicine | `PackDrop` |
| Supplies at the base | An open crate fills you up to what everyone starts with, free, so nobody is left without a round | `RojanPack.restock` |
| Sort, Split, Keep | Keep protects a place from being left by mistake | `Backpack` |
| SPYEYE | Up to three lines: empty gun, few rounds, no medicine, too heavy and what to leave, what lies in reach. It never tells of enemies | `Spyeye.advise` |

**Touch**: tap chooses, a second tap uses, hold and drag moves or leaves on the
ground, a quick push scrolls. **Mouse**: right click uses, Ctrl and click
splits, Shift and click keeps, drag moves. Everything also has a button.
On a gamepad healing is in the page (Back, then Healing); its quick button is on a
back paddle, because every other button is taken.

## Co-op and the story

Supplies are carried only alone. In co-op and in "What Remains" the page shows
guns, grenades, worn things and the pages, says so, and guns do not run out.
In co-op the game goes on while the page is open. What a friend carries would
have to be checked by the host so nothing can be copied; that is the brief's
fourth step and is not built.

## Not built from the brief

Attachments, a helmet or coat to wear, the character's own movement for
opening the pack and changing gear, giving things to a friend, vehicle and
clan storage, saved loadouts, a model you can turn in the page, searching.

## Rules

- `Backpack` is pure: no place holds more than its stack, no pack more than its
  room, and moving things about makes or loses nothing (600 random moves in a test).
- A save's backpack is checked whole; one bad value refuses the save. A save from
  before there was a backpack gets what everyone starts with.
- The page keeps its places and fills them again; at most 24 things lie on the
  ground, the oldest goes first. What lies there is gone once the game is closed.

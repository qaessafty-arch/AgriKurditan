# Zagros: Legacy of the Clans, first playable slice

The owner's concept (v4, 2026-12-25), section 20, asks for one slice in Rojan
before anything else. This file maps that section onto what the game has. It is
built as small, stacked pull requests on top of #56; each one is playable alone.

The words are the project's own: **TESTED** means the automated tests pass,
**VERIFIED** means a person played it, **NOT RUN** means nobody has tried it.
Everything below is at most TESTED. Android and Windows devices: NOT RUN.

| Section 20 asks for | Already there (#56) | Built for the slice | Still unbuilt |
|---|---|---|---|
| Rojan village and forest | Old Village, eight hamlets, forests, weather, day and night | | |
| One modelled, animated Commander | People made by our own tools, dressed as a fighter | Stand-in: the same body | The modelled Commander and his levels of detail need an artist |
| Chapter 2, opening to closing | "The Road to the Village": elder, commander, outpost | The debrief (part 1); opening, the prisoners' choice, closing (part 2) | |
| Tracking and hunting, two animals | Deer and hares, blood trail, lodge | | Signs, tracking view, wind, hunting rules (part 3) |
| Reputation, all five values | | `Reputation`, the debrief, the Commander page (part 1) | |
| Recruiting | | | Volunteers and a squad (part 4) |
| Camp-tier base and diwan | Camps as scenery | | Your own camp with a diwan (part 4) |
| Weapon styles, quick change | Seven guns, scope, lying down, grenades | | Handling styles, swap by weight, last gun (part 5) |
| Owner panel | Cheats panel (hidden in co-op) | | A picture panel for testing (part 6) |
| Tactical HUD and profile, phone and PC | HUD, minimap, map, equipment, remappable keys | Commander page (part 1) | Squad list on the HUD (part 4) |

## Part 1: reputation and the debrief

- **Five values** from 0 to 100: Bravery of the clan, Honor, Loyalty,
  Leadership, People's trust. Rules in `rpg/reputation.gd`, a pure class.
- **A value moves only through a named deed** (`Reputation.DEEDS`), so every
  change has a reason that can be read. Deeds so far: finishing each of the
  three missions, keeping your word to the elder, losing an attack, sharing
  food with a host, handing game in at the lodge, firing among homes.
- **The debrief** (`ui/menus/rojan_debrief.gd`) opens after a finished mission
  and shows each value that moved, from what to what, and why.
- **The Commander page** in the pause menu shows all five, what each is for,
  Rojan's opinion of you, and what you are remembered for.
- **Alone only.** In co-op there is no commander record, no page and no
  debrief: the host would have to own it, and that is not built.
- **Saved** as the field `commander`; older saves start with the plain values.
  Everything read from a save is checked and clamped.

Values and sizes are first guesses for play, not balance. They do nothing yet
beyond the opinion shown; recruiting (part 4) is what will use them.

## Part 2: Chapter 2 from opening to closing

- **Opening.** A new Rojan game from the title starts with a title card and
  three camera shots over the real map: the outpost, the village, your base.
  About 19 seconds. A saved game goes straight on.
- **The choice.** Two militia fighters gave themselves up. When you tell the
  elder that the road is open, they ask what to do with the two, and say what
  each answer will be taken for before you pick.
- **What it changes.** Letting them go: Honor +6, People's trust +2, Bravery -2.
  Handing them over: Loyalty +4, Leadership +3, Honor -1. The elder and the
  commander speak differently afterwards. If they went home, one of them later
  tells the commander where the fort's marksmen stand, and both are marked on
  the corner map and the whole map until the fort falls.
- **Closing.** A truck on the open road, the village with a line for the choice,
  a card, then the debrief.
- **Skipping.** The Skip button, the pause key (Back on a phone) or the action
  key. "Reduced motion" holds the camera still.
- The mission's steps are unchanged, so older saves still load; a mission
  finished before this has no choice recorded and no informant.
- Alone only. In co-op the mission ends as before, without films or choice.

The concept calls the enemy the Iron Toll and the elder Mam Salih. The game's
own invented name, the Varn Militia, and "Village elder" are kept until the
owner says otherwise, because people's names wait for a reviewer.

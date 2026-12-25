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
| Tracking and hunting, two animals | Deer and hares, blood trail, lodge | Signs, tracking view, wind, hunting rules (part 3) | Goat, boar and the other animals, binoculars, photographs |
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

## Part 3: tracking, wind and the hunt

- **Signs.** Each herd, pack and hare has a way it came: prints, droppings,
  broken twigs, older the further back, 80 to 250 m long. Animals near you
  leave fresh prints as they walk. All of it is made in code
  (`track_shapes.gd`), as a placeholder for better art.
- **Noticing.** You notice a sign from 6.5 m walking, 10 m crouched, and not at
  all running.
- **The tracking view.** Hold Q (or pad down), or tap Track on a phone. A small
  ring stands over each sign you have noticed, the nearest one is read out
  (animal, size, age, which way), and an arrow shows the wind. No line joins
  one sign to the next. A short press of Q is still Blink. The key can be
  changed under Settings > Keys.
- **Wind.** It turns slowly through the day and blows harder in bad weather.
  Deer and hares now smell you when you stand upwind, up to 45 m in light wind
  and 130 m in a storm, even when they cannot see you.
- **Rules.** Does are left alone in spring. Wolves are left alone unless they
  attack. An animal you shot must be taken within half an in-game day.
  Breaking one costs Honor and People's trust; following a wounded animal until
  you find it earns Honor. Stags and hares may be hunted all year.
- Alone only. In co-op there are no signs, no wind and no hunting rules.
- The two animals are the deer and the hare the game already has. The concept's
  wild goat and wild boar need models.

## Part 4: your camp, the diwan and a squad

- **The camp.** When "The Road to the Village" is done, the outpost above the
  road is yours ("Your camp" on both maps). It is the first of the concept's
  base tiers; village, stronghold and town are not built.
- **The diwan.** A canopy with a rug, cushions and tea. Up to three volunteers
  wait there to be asked. The objective card says when somebody waits.
- **Six people** (`quests/recruits_rojan.gd`): Hawre, Azad, Dilan, Rebaz, Soran
  and Karwan, each with a role, a clan, two skills, a trait, languages, a
  background, loyalty and morale. What they ask of you is a reputation value,
  for example Honor 52 for Azad. Skill never follows from where someone is
  from.
- **The squad.** Leadership decides how many come along: 2, 3 from 47, 4 from
  60. They walk behind you, crouch when you do, fight, and hold or come along on
  O (or a tap on their list). Who comes is settled on the Commander page while
  you are at the camp.
- **Nobody dies for good.** Whoever falls is carried back and rests eight
  in-game hours. The others lose some morale. Loyalty under 22: they go home.
- **The fire** cooks a hare or a deer for everyone: morale and Loyalty rise.
  **The tent** is a night's rest: you are whole again, and so are the wounded.
- Morale moves how they fight, up or down one of the game's bot levels. Rebaz
  shoots straighter and sees further (Marksman); Rebaz and Dilan take aim
  faster (Steady hands). The other skills are words on the page for now.
- Alone only. Saved with the reputation; older saves start with nobody.
- Not here: other tiers, building and storage, talks between clans in the
  diwan, training, more orders than come and hold, recruits riding or driving
  with you (they catch up when you get down).

## Part 5: how a gun is held, and changing guns quickly

- **Eight holds** (`combat/handling.gd`). The game picks the natural one: low
  ready when nothing is going on, shoulder after a shot, hip while running,
  scope, braced when a rock, a sill or a wall's edge is there to rest on,
  mounted with a rifle and one hand with a pistol on the horse.
- **One button** (V, or a tap on the word beside the gun's card) goes round
  natural, shoulder, hip and, on the gun with a scope, canted. A chosen hold
  keeps the gun up. X is the Titan's and V the guard's second key in the
  story; on Rojan both are the guns' (K still guards).
- **What it does.** Hip: a third looser, less kick, faster walk. Canted: the
  scoped rifle without its scope, two fifths tighter than from the shoulder.
  Braced: half the spread, a third of the scope's sway. One hand and mounted:
  looser. Low ready walks a little faster, the scope slower.
- **Quick change.** A swap takes 0.4 s (compact pistol) to 0.9 s (rifle). X, or
  a tap on the gun's card, brings back the gun before this one; a swipe along
  the card is the next or the last. The wheel and 1 to 7 stay.
- The arms show hip, canted and one hand. Braced looks like the shoulder.
  Friends in co-op see your gun at the shoulder.
- Not here: the concept's four slots (the owner asked for seven guns earlier,
  see F39 and Q11), three saved loadouts, extra scopes, Quick Hands, a pistol
  while climbing or carrying, carry styles.

## Part 6: the owner's panel

- **Pause > Owner**, alone, in a debug build or the owner's test packages only.
  A build for players has no such button, and co-op never shows it.
- Eleven picture buttons: Summon (an animal, a militia fighter or marksman, a
  Peshmerga), Call (your people, the horse, the car), Bring and Remove (from a
  list of who is near), Go to (tap the map), Collect all (game lying near),
  Heal, Full ammo, No damage, Weather, Time.
- What is summoned is neither counted in the war nor saved with the map.
  Removing something moves nobody's opinion of you.
- Every use is written to `user://owner_log.txt` on the device.
- **Not the concept's safety.** There the button is sent by a server that knows
  the owner, after a carved stone in a cave is found, and the server checks
  every use. This game has no such server or cave. Leaving the panel out of
  builds for players is what protects it until then.
- Not here: Add Kûro (the game has no such currency), items and vehicles to
  summon, tapping a target in the world instead of a list.

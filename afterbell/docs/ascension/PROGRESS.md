# Ascension progress

Offline-only scope (see 00_INDEX.md). Each entry: what was built, how it
was tested, and what is still missing. "Tested" means the headless suite
(`tools/run_tests.sh`) plus screenshots from the real renderer; nothing has
been run on a phone in this environment.

## Stage 1: RPG data layer (done)

Built:
- `rpg/attributes.gd`: STR, AGI, VIT, INT, Dimensional. 2 points per level,
  up to 40 spent per attribute; reset refunds.
- `rpg/item_db.gd`: 7 gear slots (head, chest, hands, legs, feet, charm,
  relic; the blade is the 8th), 14 base items with an implicit stat, 20
  affixes (including attribute affixes), rarities Common to Mythic, item
  level from the chapter, seeded loot rolls, tempering (5 ranks, essence),
  salvage, save validation that rejects impossible values.
- `rpg/inventory.gd`: 60-slot bag, equip/unequip, salvage, temper.
- `Campaign`: `stat()` now sums skills + attributes + gear, so every
  existing system (health, energy, blade damage, crit, cooldowns, armour,
  Blink range...) reads gear and attributes without further changes.
  Save version 2; version 1 saves migrate (points granted for the level
  reached, empty bag).
- Loot: 12% per ordinary enemy, two Rare-or-better pieces per Warden;
  late Wardens can drop Mythic. New items fill empty slots automatically.
- Menu: new Character and Gear tabs in the loadout panel.

Tested: `tests/unit/test_rpg.gd` (13 tests: attribute math, level points,
seeded rolls, 600 rolls validated, rarity odds, tampering rejected,
inventory rules, JSON round trip, v1 migration, gear raising real blade
damage and player health); the chapter end-to-end test now checks the
Warden drop. Screenshots of both tabs checked.

Missing: item icons (text only); no compare-to-equipped view.

## Stage 2: combat depth (done)

Built:
- Guard and parry (`PlayerCombat.set_guard`, rules in
  `CombatResolver.guard_outcome`): front 150° arc, 20% chip, stamina cost
  (double for heavy hits), guard break, parry window 0.18 s that stuns the
  attacker 1.3 s and restores energy. Guarding slows movement. New GUARD
  input on keyboard, mouse, gamepad and a touch button.
- Charged strikes: hold attack after a swing; release for up to 1.8x.
- Aerial strikes (two per jump) and a plunge that hits around the landing.
- Weapon families (`combat/weapon_family.gd`): sword, spear, axe, twin
  blades, staff, each with chain, charged, aerial and plunge moves; two new
  weapons (Bronze Lance, Ch 3; Sunreed Staff, Ch 4); each family has its own
  silhouette in hand (twin blades use both hands).
- Skills: Warden Stance (cheaper blocks), Riposte (longer parry window).

Tested: `tests/unit/test_combat_depth.gd` (11 tests, including parry,
block, guard break, back hits, charged damage, air strikes and plunge,
spear reach and staff energy on real nodes); weapon preview screenshot.

Missing: the animation library has one sword swing and no block pose, so
families differ by timing, reach, arc and slash shape, and the guard pose
reuses a spell stance; enemies do not yet guard or parry themselves.

## Stage 3: first open region, the Aegean Isles (done)

Built:
- `world/sim/world_clock.gd`: a 16-minute day, sun and moon, dawn, dusk and night
  phases, and weather that holds for six in-game hours (clear, cloudy or rain).
  The weather is seeded, so the same hour always gives the same weather.
- `quests/quest_db.gd` and `quests/quest_log.gd`: quests as data. Step types are
  talk, kill, collect and reach, with optional area and night conditions,
  prerequisite quests, rewards and dialogue. Loading a quest save checks it.
- `world/regions/`: a heightmap island. The visible terrain and its collision
  come from the same height function. It holds a sea, a flat settlement (six
  houses, a temple with columns, a forge, a fountain square, street lamps lit
  at night), an olive grove, hillside ruins, a watchtower on the ridge and the
  sea gate.
- `world/npc.gd`: four villagers with their own looks and daily schedules.
  They walk between spots by the hour and have quest markers (`!` to give,
  `?` to hand in).
- `world/breakable.gd`: urns that stay broken. Their ids are saved in
  `Campaign.world.destroyed`.
- `scenes/region/region.gd`:
  - Day/night drives the sun, sky, exposure, stars and lamps.
  - Rain particles follow the weather.
  - Enemy camps: the grove and ruins camps return six or eight in-game hours
    after they are cleared; watchtower casters come only at night.
  - Four quests. The main one ends at the sea gate, which leads into
    Chapter Three.
  - A rest bench skips to nightfall or to morning.
  - Loot, pause and loadout work as they do in chapters.
- Save: the version 2 save gained optional `quests` and `world` keys, and older
  saves still load.
- Entry: "Explore · The Aegean Isles" in chapter select, unlocked when Chapter
  Three is. This is a menu entry, not a 3D academy hub.

Fixed on the way: characters that start on the ground and never leave it
(the villagers) stood in a T-pose. The animator's ground/air transition never
got its first request. `PlayerAnimator.setup` now sets it, which affects every
character. Also fixed: a chapter lambda on an autoload signal that stayed
connected after the scene was freed.

Tested:
- `tests/unit/test_world_sim.gd`, 10 tests: clock, sun, weather, schedules,
  quest order, area and night conditions, rejecting bad quest saves, save round
  trip of world state, older saves without the new keys, terrain layout, and
  the chapter-select entry.
- `tests/unit/test_zz_region.gd`, 7 tests run in the real scene: the player
  stands on the terrain; NPCs walk their schedule; the main quest goes from talk
  to reach to the gate opening; the grove quest is finished by killing that
  camp, and the camp returns after its timer; an urn stays broken across a save
  and reload; the night watch only counts at night; resting changes the time
  and the day.
- Full suite: 126 tests, 0 failed. Day, night and villager screenshots
  checked.

Missing:
- Buildings are modelled from boxes and cylinders, with no windows or
  interiors.
- NPCs walk in straight lines with no pathfinding (their routes are short and
  clear).
- No rain on surfaces and no wind.
- The academy hub is a menu entry, not a 3D place.

## Stage 4: Titan prototype (Stone Titan)

Built:
- `titans/titan_db.gd` holds the data for all six forms. Only Stone has
  `implemented: true`. Infernal, Frost, Storm, Nature and Void are data only,
  and the game refuses to raise them ("Unknown form").
- `titans/titan_controller.gd` (one per player) runs the form.
  - Hold the Titan button for 0.4 s. It needs a full energy bar, solid ground,
    no cooldown, and not being in the village.
  - The rise takes 1.2 s. Enemies slow to 0.3, a shockwave throws nearby ones
    back, and the body, collision capsule and camera grow to 3.2×.
  - The form lasts 20 s, then a 90 s cooldown follows.
  - Hits drain Stability (420, 35 % armour) and leave health alone. Breaking
    Stability ends the form and leaves 25 % health.
  - The form never ends in mid-air.
  - Moves: a punch chain on Attack, an earthquake stomp on Power (radius 7,
    stun, costs 2 s of the form), and a boulder throw on Power 2 (costs
    1.5 s). Jump, dodge, Blink, guard and the ultimate are off.
- Unlock: completing Chapter 3 awakens the Stone Titan (`Campaign.titans`).
  Choosing a later chapter grants it too. Saves have an optional `titans` key:
  older saves start with none, and unknown or duplicate forms make the save
  invalid.
- Input: action `titan` on Y or X, and D-pad up on a gamepad.
  - The HUD gets a TITAN button that reads HOLD while charging and REVERT while
    giant. It shows the recovery ring, and refusals appear as toasts.
  - While giant, the right-thumb buttons become PUNCH, STOMP and BOULDER, and
    the buttons a Titan cannot use fade.
  - A TIME / STABILITY bar sits under the clock line.
  - Both layouts pass the no-overlap and safe-area tests.
- Region: Titans are refused inside the village.
  - A stone vault in the ruins has a door (`TitanWall`) that only Titan moves
    break. Swords can't target it. Inside is a cache with an epic item and 15
    essence that pays out once. The door stays broken across saves.
  - The Bronze Watchman (Colossus of Talos, scale 4.5) wakes on the
    south-east shore, but only once a Titan is unlocked. Without one, the shore
    says so instead.
  - Below 35 % health its hide closes: non-Titan hits deal 10 %. It drops a
    lasting energy orb that fills the bar, so the player can always rise for
    the finish.
  - Leaving the shore resets it. Defeating it is permanent and gives 600 XP,
    30 essence and an epic item.
- Chapters keep Titans off ("Only in open lands"), because their levels are
  built to human scale.

Tested:
- `tests/unit/test_titan_rules.gd`, 6 tests: the order of activation
  refusals, armoured Stability damage, only implemented forms unlocking, the
  Chapter 3 unlock granted once, the chapter-select grant, and the save round
  trip with rejection of bad forms.
- `tests/unit/test_zz_titan.gd`, 5 tests run in the real region:
  - A tap does not rise, and the village refuses.
  - Rise: the world slows, the bar is spent, body and collision reach 3.2×,
    the camera pulls back, the Titan stands on the terrain and cannot dodge.
    The time-out reverts it, restores size, starts the cooldown and blocks a
    second rise.
  - Hits go to Stability, not health. A Stability break ends the form at 25 %
    health.
  - The vault door is not a sword target, a Titan punch smashes it, and the
    cache pays out once. The door is still broken and the cache still empty
    after a save and reload.
  - The Watchman's hide closes at 35 % and drops the orb. A human blow deals
    about 10, a Titan blow deals 100, and the kill is recorded.
- Full suite: 137 tests, 0 failed.
- Screenshots checked: the Titan in landscape and portrait, the vault and the
  Watchman. They exposed an overlapping Titan bar and a pale stone skin; both
  were fixed and checked again.

Placeholders, identified as such:
- **The Titan body is a placeholder rig.** It is the player's own skeleton,
  scaled up, with box-shaped stone plates on the bones and a rock-textured
  skin. There is no dedicated Titan mesh or animation set. It reuses the
  punch, landing and spell animations, slowed down.
- The Watchman is the brute enemy scaled to 4.5 and tinted bronze.
- The vault is built from boxes.

Missing:
- Five of the six Titan forms (data only).
- Titan-vs-Titan elemental advantages are not wired up; `weak_to` is data.
- Titan moves have no dedicated sound effects; existing ones are reused at a
  lower pitch.
- Stomp and boulder were checked through the code path. The automated tests
  cover the punch, Stability and the walls; they do not aim a boulder at a
  moving target.

## Stage 5: World expansion (slice), the Echo Realm, waystones and the bestiary

What this stage built is a slice: one new region and the systems that connect
it. It is not all eleven regions.

Built:
- **The Echo Realm** (`echo` in `region_data.gd`). It is an island with its
  own palette, dimension style (violet sky, `amb_veil` ambience) and
  night-light floor. It has:
  - a lighthouse settlement with four houses and three villagers (Maren, Osk
    and Sefa);
  - five areas: the shard field, the drowned choir ruins, the tide steps, the
    reef and a waystone;
  - three enemy camps, one of them night-only;
  - six echo crystals to break for shards.
- **Region kits.** `RegionBuilder` now builds from `data.kit`. The Greek kit
  is unchanged. The echo kit adds the lighthouse with a working beacon light,
  standing stones, ruins, tide steps and crystal fields. The ruins and the
  palette are now generic.
- **Waystones.** Greece and the Echo Realm are linked both ways. A portal
  works only once the target region is unlocked. `Region.arrive_from` puts
  the player on the far waystone.
- **Four quests:** q_echo_light (main), q_echo_hounds, q_drowned_choir (at
  night only) and q_hollow_hound.
- **Generic region rules,** replacing code that was specific to Greece:
  - gates and beacons ("until_done" and "after_done");
  - urn and crystal restock, tied to the quest's collect step;
  - an objective filtered to the region's own quests.
- **Minibosses.** A data-driven spawn, a one-time defeat flag and a reward.
  The Hollow Hound is the first.
- **The bestiary.** `Campaign.bestiary` keeps kill counts and is saved,
  validated and cleared on a new campaign. Kills are recorded in chapters and
  in regions. `BestiaryDB` holds six foes, the chapter wardens and two
  regional bosses. The pause menu opens a bestiary panel: unmet entries show
  "???", and it works with touch, the D-pad and Escape.

Verified:
- `test_zz_echo` (5 tests):
  - the region builds;
  - the lighthouse quest relights the beacon;
  - the waystones are both ways and locked until the region opens;
  - the Hollow Hound is beaten once and stays beaten after a reload;
  - chapter select lists the realm.
- `test_bestiary` (4 tests): kills are counted, saved, validated and cleared.
- Full suite: 146 tests, 0 failed.
- Screenshots checked: Echo by day, at night and in the crystal field, and the
  bestiary panel. The first takes were too dark and the crystals bloomed
  white. The palette, the ambient light and the crystal glow were fixed, and
  the shots were taken again.

Placeholders, identified as such:
- The Hollow Hound is the stalker enemy scaled to 2.1.
- The lighthouse, ruins and houses are primitive meshes with the shared
  stone and plaster textures.
- The echo crystals are glowing cones and cylinders with no dedicated model.
- The Echo villagers reuse the Greek villager models.

Missing:
- The other planned regions (data and art).
- The other five Titan forms (still data only, from Stage 4).
- Region-specific music. Echo reuses the `amb_veil` ambience.

## Stage 6: UI/UX overhaul and icon set

Built:
- **Icon family** (`game/ui/icons/icons.gd`): 32 original 24×24 line icons
  written as SVG in code. They are drawn at the exact pixel size each control
  needs, so they stay sharp at any button size or screen density. No
  third-party icon set and no image files.
- **HUD:** every touch button has an icon with a short label under it. In
  Titan form the buttons switch to the punch, stomp and boulder icons. The
  label text shrinks to fit inside its circle at 130 % text size.
- **New settings** (Controls): *Button opacity* (30–100 %, default 90 %;
  full while moving buttons) and *Button labels* (icons only when off).
- **Loadout gains three tabs**, and every tab now has an icon:
  - **Quests:** the tracked quest first, with its region, summary and
    current objective, then a completed list.
  - **Titans:** the six forms. Unlocked forms show their timers, Stability
    and move damage. Locked forms show the chapter that unlocks them. Forms
    that aren't built yet say so plainly.
  - **Map:** shown in open regions only. It draws the island, the village,
    the named areas, waystones with where they lead, the player arrow and
    the tracked objective's area in gold.
- **Pause menu:** each button has an icon; Loadout reads "Loadout · Quests ·
  Map".
- **Gamepad:** LB and RB (or Page Up and Page Down) flip loadout tabs and
  wrap around. The Settings panel now focuses its open tab whenever it is
  shown. Before this, a gamepad player opening Settings had nothing focused.

Defects found and fixed by the new fit test:
- In portrait at 130 % text the loadout header ran 44 px off screen. The
  points line now sits under the title on narrow screens.
- In portrait, hint lines in the Titans and Journal tabs and long item titles
  did not wrap. They wrap now.

Verified:
- `test_ui_fit` (8 tests):
  - The fit check covers every loadout tab, every Settings section, the
    bestiary, chapter select and the pause menu. Each runs at 0.85 and 1.3
    text size, at 1280×720 and 720×1280. Every visible control must stay on
    screen. Inside a scroll area, a control may only run past the edges
    along the directions that area scrolls.
  - Gamepad focus on open, LB/RB tab flipping and wrapping, Settings focus
    when shown, and the opacity setting.
  - Every icon renders at the requested size.
- Full suite: 154 tests, 0 failed.
- Screenshots checked: HUD in landscape and portrait, and the Quests, Titans
  and Map tabs in landscape and portrait.

Limits:
- The map has no fog of war, no zoom and no NPC markers. Area names come
  from their ids ("Colossus Shore").
- The fit test checks bounds, not overlap between sibling controls. The title
  screen and the HUD are checked by screenshot only.
- Icons are simple line drawings. They are final for this build but have no
  colour or filled variants.

## Stage 12: polish, offline world events and release prep

Built:
- **Offline world events** (`game/world/world_events.gd`). The rules are
  pure: each region's events for a day come from the region seed and the
  day number, so they are the same on every device and after a reload, with
  no network.
  - *Hollow Incursion:* on about 60 % of days, a band of five gathers in a
    wild area for three in-game hours. Break it for XP, essence and a rare
    item; if time runs out, it scatters.
  - *Starfall:* on about 45 % of ordinary nights, a glowing star lands at
    the edge of a wild area, watched by two stalkers. Claim it before dawn
    for an epic item.
  - *Toll Night:* every fifth night, hollows spawned during it have 40 %
    more health and give double XP.
  - Events never use waystones, the Colossus shore or a miniboss lair. Each
    event shows on the objective line and as a cyan ring on the map. Each
    pays out at most once a day; its outcome is one save key per event
    kind, so the save does not grow with play time.
- **Camp streaming.** Camps exist only within 45 m of the player, and idle
  ones leave past 65 m without counting as cleared. This came from the new
  measurement below.
- **Save safety.** Saves are written atomically to a temporary file and
  renamed into place, and the previous save is kept as `.bak`. A damaged
  save loads the backup, and deleting a game removes the backup too. Before
  this, a write cut off mid-way left a half-written file that was rejected,
  and all progress was lost.
- **A `--perf` probe** in the screenshot runner. It prints draw calls,
  triangles, objects, nodes, memory and the live enemy count.
- **`docs/ascension/RELEASE_CHECKLIST.md`**: the store-review items with
  their status.

Verified:
- `test_world_events` (7 tests):
  - the schedule is deterministic and varies by day, with frequencies over
    200 days;
  - events keep off waystones and boss grounds;
  - night events run past midnight and resolve once;
  - an incursion spawns, pays out, then stays resolved, or scatters with no
    reward when time runs out;
  - a starfall can be claimed;
  - the Toll Night stats apply;
  - camps stream in and out by distance.
- `test_save_safety` (3 tests).
- `test_zz_region` was updated: it now walks to the grove before expecting
  its camp, because the camp no longer exists from the village.
- Full suite: 164 tests, 0 failed.
- Screenshots checked: an incursion at the olive grove and a starfall by the
  sea gate. The first starfall shot hid the star inside the sea-gate
  structure; it now lands on open ground at the inland side of the area.
- Measured scene cost: see RELEASE_CHECKLIST.md. The Echo village dropped
  from 409 to 320 draw calls and from 20 to 9 live enemies.

Not done (needs the owner, or open):
- An AAB build (needs the Gradle template), the package name, a privacy
  policy URL, the content rating, store art, and a cultural review.
- No profiling on a real phone. An incursion fight is over the mid-tier
  draw-call and triangle budget (434 draw calls, 522k triangles) because of
  the per-character cost.
- Events exist only in the two open regions. There is no event log or
  history screen.

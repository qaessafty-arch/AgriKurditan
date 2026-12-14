# 2. Game design document

## 2.1 Pitch

AFTERBELL: The Twelve Myths is a third-person mythological action RPG for
phones, with PC where hardware allows. From Wexmoor Academy, Wren and later
the player's own character step through the ring into the worlds where
humanity's first stories live. The Curator has frozen each story at its most
famous moment. You unbind its guardian, let the story move, and grow strong
enough to take giant forms when the tales demand it.

The story, cast and twelve chapters in [`../STORY.md`](../STORY.md) are kept.

## 2.2 Pillars

1. **Stories that move.** Every region is a myth paused at one moment.
   Exploring it, finishing quests and freeing its Warden visibly move the
   region forward: weather changes, NPCs return, new areas open.
2. **Readable, weighty combat.** Short combos, clear telegraphs, a
   parry/dodge layer and powers. Mobile-first input: everything playable with
   one thumb on movement and one on actions.
3. **Colossal moments.** Titan forms are rare and earned. They solve specific
   problems (giant bosses, sealed passages, collapsing set pieces) rather than
   replacing normal play.
4. **Small regions, dense with purpose.** Each region is a hand-shaped open
   area of roughly 0.5-1 km² with a settlement, wilds, a dungeon and a boss
   arena, not an empty map.
5. **Play alone or together.** The full campaign works offline. Co-op and
   PvP are additions that never gate the story.

## 2.3 Core loops

| Loop | Length | Content |
|---|---|---|
| Moment | 10-30 s | Fight a group, dodge a telegraph, use a power |
| Session | 10-20 min | Enter a region, take a quest, explore, clear a site, return to the settlement |
| Chapter | 1.5-3 h | Region story quests → dungeon → Warden → region transforms → next portal opens |
| Long term | weeks | Build specialisation, legendary gear, Titan upgrades, co-op expeditions, seasons |

## 2.4 World structure

- **Hub:** Wexmoor Academy. Shops, trainers, the portal hall (fast travel to
  discovered gates), the Archive (bestiary, lore), and in multiplayer the
  shared social space.
- **Twelve regions** (content per region in `04_CONTENT_PLAN.md`):
  Mesopotamia, Greece, Egypt, Norse, Persia, Celtic, Japan, China, Maya,
  Slavic, the Echo Realm, and the First Gate with the Curator's Domain.
- **The Echo Realm** becomes the connective region: a misty archipelago
  linking every world's portal, revisited between chapters, with its own
  quests and the Curator's lieutenants. Chapter 1's near shore is its edge.
- **Gating** by story and by traversal powers (blink across gaps, Titan
  strength for sealed doors), so revisits reveal new content.

## 2.5 Character and progression

- **Creation:** name, body, face, hair, colours, starting outfit. Wren stays
  the story's protagonist voice in Chapters 1-12 dialogue; the created
  character is the player's avatar in co-op and the hub. (Design choice to
  keep the written story intact; revisit after Stage 1 playtests.)
- **Attributes:** Strength (blade and Titan damage), Agility (stamina,
  dodge window, attack speed), Vitality (health, poise), Intelligence (power
  damage, cooldowns), Dimensional Energy (energy pool, Titan duration).
  Points per level; respec at the academy for a currency cost.
- **Equipment slots:** weapon, off-hand/relic, head, body, hands, feet, two
  accessories. Rarity Common → Mythic, with affix counts rising by tier;
  Mythic items are unique per region.
- **Specialisations** (skill trees): Blade, Arcana (magic), Mobility,
  Dimensional, Elemental, Guardian (defence), Titan. Each tree has keystone
  nodes that change how a system works, not only numbers.
- **Crafting:** materials from regions; upgrade levels per item; infusions.
- **Factions and reputation:** one faction per region plus three academy
  houses. Reputation unlocks vendors, quests and cosmetics.

## 2.6 Combat

- Light attack chain, heavy attack, charged heavy, aerial attack, finisher.
- Dodge with invulnerability frames; block; parry window with a counter.
- Weapon families with different timing: sword, greatsword, twin blades,
  spear, axe, hammer, relic (caster focus).
- Two power slots + ultimate (kept) + Titan form (new).
- Enemies telegraph with ground decals and wind-ups (kept and extended).

## 2.7 Titans

See `05_TITANS.md`. Six forms, unlocked across the campaign, timed by
Dimensional Energy, with form-specific weaknesses and giant-scale encounters.

## 2.8 Bosses

Each region has a Warden (story boss), two or more mini-bosses, and one
optional Titan-scale encounter. Every Warden gets a unique model, arena,
weak points and an intro/defeat sequence. Difficulty comes from patterns and
phases, not health inflation.

## 2.9 Multiplayer modes

Shared academy hub; two- and four-player co-op for expeditions, dungeons,
world events and co-op bosses; 1v1 and 2v2 duels, then ranked arenas. Details
in `06_MULTIPLAYER.md`.

## 2.10 What changes for the existing campaign

The twelve chapters remain the main quest line, in the same order. Each
chapter's linear route becomes the region's main-quest path through a larger
region. Wardens, lore and rewards carry over; the Echo Realm gains its own
region and chapter-interlude quests.

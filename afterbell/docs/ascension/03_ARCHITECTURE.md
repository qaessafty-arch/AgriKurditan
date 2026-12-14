# 3. Architecture

Extends [`../ARCHITECTURE.md`](../ARCHITECTURE.md) (layout of the current
client). This document sets where the new systems go and how data flows.

## 3.1 System overview

```
                ┌──────────────── Godot client (Android, iOS, PC) ────────────────┐
                │  Presentation: scenes, HUD, menus, VFX, audio                    │
                │  Gameplay: player, combat, powers, Titans, enemies, bosses       │
                │  World: region streaming, world state, NPC sim, events           │
                │  RPG: character, attributes, inventory, equipment, quests        │
                │  Content DB: read-only tables (items, quests, enemies, regions)  │
                │  Persistence: local save (offline)   Net: NetSession (online)    │
                └──────────────┬─────────────────────────────────┬─────────────────┘
                               │ offline: user:// saves           │ online: TLS
                               ▼                                  ▼
                         local storage                  Nakama cluster (authoritative)
                                                         ├─ accounts, auth, sessions
                                                         ├─ match handlers (co-op, PvP)
                                                         ├─ storage: profiles, inventory
                                                         ├─ RPC: economy, rewards, admin
                                                         └─ PostgreSQL (+ backups)
                                                                   ▲
                                                Admin API ─────────┘ (role-checked)
                                                   ▲
                                          Owner dashboard (web, separate app)
```

## 3.2 Client modules (new folders under `game/`)

| Module | Responsibility | Depends on |
|---|---|---|
| `rpg/` | `CharacterSheet` (attributes, derived stats), `Inventory`, `Equipment`, `ItemDB`, `LootTable`, `Crafting`, `Reputation` | Content DB |
| `quests/` | `QuestDB`, `QuestLog`, objective trackers driven by `Events` | `rpg/`, `world/` |
| `world/regions/` | `RegionDef` data, `RegionStreamer` (cells loaded by distance, async `ResourceLoader.load_threaded_request`), `WorldState` (persistent flags) | existing `DimensionBuilder` |
| `world/sim/` | Day/night, weather, NPC schedules (LOD tiers), event director | `world/regions/` |
| `titans/` | `TitanForm` resources, `TitanController` (swaps rig, scale, camera, input map), destructibles | player, combat |
| `net/` | `NetSession`, `NetMatch`, replication of other players, input sender. Loaded only by online scenes | Nakama Godot client |
| `ui/` | Inventory, map, quest log, social, icon registry, design tokens | everything above |

Rule: **gameplay code never calls `net/` directly.** Online play swaps the
authority for rewards, inventory and combat outcomes behind interfaces
(`RewardAuthority`, `InventoryStore`), with a local implementation offline
and a server one online.

## 3.3 Data model

Content (read-only, versioned, can later be served from the backend):

| Table | Key fields |
|---|---|
| `items` | id, family, slot, rarity, base stats, affix pool, icon, region |
| `loot_tables` | id, entries (item or table, weight, level band) |
| `enemies` | id, archetype, model, stats per level, abilities, drops |
| `bosses` | id, phases, weak points, arena, rewards |
| `regions` | id, cells, portals, settlements, factions, level band |
| `quests` | id, giver, prerequisites, objectives, rewards, world-state effects |
| `npcs` | id, schedule, dialogue, shop |
| `titan_forms` | id, stats, abilities, unlock |
| `balance` | global tuning values (feature-flaggable online) |

Player state (local save offline, server storage online):

| Record | Fields |
|---|---|
| `profile` | account id, display name, appearance, created_at |
| `character` | level, xp, attribute points, attributes, skills per tree |
| `inventory` | item instances (uid, item id, level, affixes, upgrade), currencies |
| `equipment` | slot → item uid |
| `progress` | chapters, quests, world-state flags, discoveries, reputation |
| `titans` | unlocked forms, upgrade ranks |

Every record carries `schema_version`; loaders migrate forward. The existing
`Campaign` save becomes the first migration source.

## 3.4 Save model

- **Offline:** atomic writes (write temp, rename), two rotating backups,
  version migration. Already partly built in `Campaign`/`GameState`.
- **Online:** the server is the source of truth. The client caches a
  read-only copy. An offline character can be **uploaded once** to start an
  online profile only through a server-side validator that clamps it to
  legal values; after that, online and offline characters are separate.

## 3.5 Content management

Content tables live in the repo as GDScript/JSON today. From Stage 8 the
backend can override a whitelisted subset (balance values, events, shop
rotations, announcements) by versioned records the client downloads and
validates against a schema. Client code never trusts unknown keys.

## 3.6 Technology choices

| Need | Choice | Why |
|---|---|---|
| Game server | Nakama (already chosen in `MULTIPLAYER.md`) | Godot client, authoritative matches, accounts, storage, social, leaderboards |
| Database | PostgreSQL | Nakama's supported store; mature backups |
| Server game logic | Nakama TypeScript runtime | One language for match handlers and admin RPCs |
| Owner dashboard | Small TypeScript web app behind the identity provider | Separate from the game client and HUD |
| Telemetry | Nakama events → PostgreSQL tables; crash reports via the store consoles | No extra third-party SDK until needed |

# World servers and clans: audit and plan (2026-12-24)

From the owner's brief of 2026-12-24 (persistent regional world, clans).
Section 1 is what the repository held before this work; section 5 says what
stands now. Status words as in `SYSTEM_INVENTORY.md`.

## 1. Audit before any code

| Asked for | What existed | Evidence |
|---|---|---|
| World and terrain | Rojan, one 4 x 4 km map whose height is a function; story lands with their own loading | `world/rojan/rojan_terrain.gd`, `scenes/region/` |
| Streaming | 256 m chunks in four levels of detail, built on worker threads; one collision map round **one** player | `world/rojan/rojan_chunks.gd` |
| Regions | Nine civil places by tradition. No region a server could own | `world/rojan/rojan_regions.gd` |
| Networking | ENet, up to 4, one of them the host and always a player; codes, LAN, port forward or VPN | `net/net.gd` |
| Authority | Host owns soldiers, elements, missions, seats, grenades, health; checks moves, shots, magazines | `MoveGuard`, `ShotGuard`, `HealthLedger`, `SeatTable` |
| Who hears what | Everyone hears everything, ten times a second | `net/net_world.gd` |
| Persistence | Each player's own files. Nothing kept by a server | `core/safe_file.gd`, `RojanSave` |
| Accounts, clans, currency, server inventory, dedicated server | MISSING | - |

What stood in the way of a server without a player:
- soldiers, wildlife and lines of fire need collision, which is built round one
  player only; a server needs it round each player, or rules that use the
  height function;
- `Net` takes the host to be a player in many places.

## 2. Decisions

1. **Co-op stays as it is.** Nothing in `net/` changed. A server replaces it
   only once it does all that co-op does, and only when the owner says so.
2. **Three services, not one.** Clans, world regions and (later) progress each
   have their own process and file. A crash or a cheat in one is not the others'.
3. **One base.** `service/`: connection, sign-in, pace limits
   (`ServiceServer`, `ServiceClient`) and a journal that survives being killed
   (`JournalStore`). Godot only, no new dependency, no paid service.
4. **No passwords.** Each device makes a key; the server asks for a signature.
   Losing the device's data loses the account: there is no recovery yet.
5. **Nobody sees numbers that are not real.** Clan level, reputation,
   treasury, achievements, leaderboard and territory are not on any screen,
   because nothing honest can award them before a world server runs the fights.
6. **No new land.** The two regions are the halves of the built map.

## 3. Who decides what

| Value | Decided by | Checked how |
|---|---|---|
| Clan name, tag, look | Clan server | cleaned, folded (case, accents, look-alikes), unique, reserved words |
| Rank, invitation, removal, handing over, disbanding | Clan server | `ClanRules` for each rank; one transaction |
| Chat | Clan server | length, control characters, 5 at once then one in 2 s; reports kept for whoever runs it |
| Position on a world server | Region server | speed, ground height, region; a refused step is answered with the true place |
| Position in co-op | Host | `MoveGuard`, as before |
| Crossing a border | Both region servers | ticket sealed with a secret only they hold, for one player, one region, 30 s; crossings are counted, so an old one moves nobody |
| Goods, currency, rewards, territory | Nobody yet | not built |

## 4. Before anything is opened to the public

Closed since: the wire is encrypted (DTLS), each server has its own certificate
that the player's game remembers after the first visit, and a sign-in is signed
for that one certificate, so a dishonest server cannot use it elsewhere
(`service/service_seal.gd`, `test_zz_service_seal.gd`). The first visit itself
is trusted unless the player compares the twelve characters shown.

Fine among friends; each of these must be closed first on a public server:
- **A device can make any number of keys**, so bans and one-account rules do
  not hold. That needs a store or platform login (owner's choice).
- **Nobody moderates.** Reports are only kept.
- **A machine must run it.** Hosting costs money: the owner's decision.

## 5. The brief's order, and where each step stands

| # | Step | State |
|---|---|---|
| 1 | Audit | Done: this file |
| 2 | Region metadata | Built, tested: `worldserver/world_atlas.gd`. No resources listed, the game has none |
| 3 | Terrain streaming | Already in the game: `RojanChunks`, and its tests |
| 4 | Regional transitions | Prototype: handed from server to server; tested with walkers, not in the game |
| 5 | Preserve co-op | `net/` untouched; results in `TEST_REPORT.md` |
| 6 | Dedicated server | Prototype: two regions, steps, interest by distance, saving. No riding, fighting, soldiers, wildlife or walls; players across a border do not see each other |
| 7 | Server-kept progress | MISSING. Needs its own account service so that goods cannot be doubled between regions |
| 8 | Clan data and permissions | Built, tested |
| 9 | Clan interface | Built: find, found, members, ranks, applications, invitations, chat, alliances, activity, reports |
| 10 | Headquarters | MISSING. Needs 6 joined to the game, and 7 for storage |
| 11 | Clan missions | MISSING. Needs fights run by a server |
| 12 | Territory | MISSING. As 11 |
| 13 | Load testing | 60 clan members, 80 walkers, in one container. Not on real networks |
| 14 | More land | Waits for a phone report that shows today's land runs smoothly |

Next, in this order: join the world server to the game as a walking-only trial
behind a switch; collision round each player; soldiers on the server; then the
account service; then headquarters.

## 6. How to run them

- Clans: `tools/clan_server.sh`, or Clans > Start here in the game.
- World prototype: `tools/world_server.sh`. The game does not connect to it yet.
- Checks: `tools/clan_smoke.sh`, `tools/world_smoke.sh`.

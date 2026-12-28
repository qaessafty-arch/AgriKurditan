# Online co-op (M3)

Status: **working peer-to-peer co-op for 2 to 4 players**, tested with two
real game processes over ENet (see "Proof" below). There is no account
server, matchmaking or relay. The owner chose no hosting costs, so one
player's game is the server.

## How players use it

Title screen → **Online Co-op**:

* **Your name / your look**: stored in settings (`net/profile`), cleaned to
  letters, digits, spaces, `-` and `_`, at most 16 characters.
* **Host World**: opens UDP port 24711 and shows a 10-character join code
  (`XXXXX-XXXXX`, which encodes the host's LAN address and port) and the
  plain address. **Enter World** loads the Kingdom of Ash.
  Meanwhile the game asks the home router to open that port (UPnP,
  `net/net_door.gd`, F110). If it does, a second code appears for friends who
  are not on the same network; it carries the address the internet sees.
* **Join Friend**: type the code (any case) or an `address[:port]`. The host's
  welcome message moves you into the host's region.
* **Back** ends any session.

Co-op uses its own character and save (`user://afterbell_coop.json`). The story
save is saved first, switched out for the session and restored when the
session ends. Returning to the title screen always ends the session.

### Networks

| Setup | Works? |
|---|---|
| Same Wi-Fi / LAN | Yes, as is. |
| Over the internet, the host's router has UPnP on (most home routers) | Yes, by itself: friends type the second code. TESTED against a stand-in router only; no real one yet. |
| Over the internet, host forwards UDP 24711 on their router | Yes. Friends type `public-ip:24711`. The join code only carries the LAN address. |
| Over the internet through a shared VPN (Tailscale, ZeroTier, …) | Yes. Use the VPN address or the code shown on the VPN interface. |
| Over the internet with no port forward or VPN (carrier NAT, most mobile data) | **No.** That needs a relay or NAT punch-through server, which does not exist. |

## What is shared

| Thing | Who decides | How it travels |
|---|---|---|
| Player position, facing, speed, health | each player for themself | 15 Hz, unreliable ordered |
| Player attack/action animations | each player | reliable, from `PlayerAnimator.action_played` |
| Enemies (camps, events, minibosses, the colossus) | **host only** | 10 Hz snapshots: id, type, position, yaw, health fraction, dead, colour, scale, boss name/title |
| Enemy attack animations, enemy bolts | host | reliable / unreliable; clients draw cosmetic bolts with no damage |
| A client's blow on an enemy | **host** applies it | `request_hit` → rate limited to 10/s, damage clamped by `Net.hit_cap(level, kind)`, reach checked (≤14 m from the sender's last known position) |
| An enemy's blow on a remote player | host detects, owner applies | `send_damage` to that player, so their own dodge and guard still count |
| Kill XP | host | every player who hit it or stood within 45 m gets `_kill_reward`; quests count it as their own kill |
| Time of day, weather | host | every 2 s |
| Fire, scorch, melted snow, ice, lava crust (`Elements`) | **host only** | every 0.5 s, reliable: the rows of the 2 m ground grid that changed (zstd) plus every burning cell and its strength; the whole grid to a client when it arrives (`request_elements`) |
| A client lighting the ground (burning blade, Storm Call's lightning) | **host** applies it | `request_ignite` → at most 8/s, power clamped to 0–3, only within 30 m of the sender's last known position |
| Burning players | each player for themself | each machine burns its own player in the fire it draws; the host's flames burn the host's enemies and beasts |
| Props (crates, boxes, caches) | **host only** | roster on request, 10 Hz snapshots, reliable events; every packet names its land and is dropped by a machine in another land; a client asks for the roster each second until it has one |
| Your bonded mount (pegasus) | each player for their own | beside the player state: species, position, pose, clip, saddle phase; checked (rideable species, known phase and clip, within 80 m of the rider); drawn by others as a puppet that cannot be hit, fed or ridden |
| Footprints, bent grass from friends | each machine for itself | worked out from the replicated movement; nothing extra sent |
| Region | host | host travel takes everyone (`go_region`); clients cannot use waystones ("The host leads the way") |
| Quests, inventory, level | each player's own co-op save | not shared |

Not in co-op: the Ash crown vault (a solo trial; the door says so) and
chapter scenes. NPC dialogue, gathering and loot are per player.

## The Rojan map (Stage 4, `docs/ROJAN.md`)

The host can take the session to the Rojan map (**Enter Rojan**). Two
Peshmerga players share its three missions and then the six of Operation Mountain Echo;
the host decides every step (protocol 15: older builds cannot join). Each
player picks a side in the co-op menu (Peshmerga or Varn Militia).

| Thing | Who decides | How it travels |
|---|---|---|
| Soldiers | **host only** | 10 Hz snapshot: seven numbers per soldier (index, position, yaw, health share, flags). Those within 560 m of a player go every time, a tenth of the others in turn, so each of them once a second |
| A soldier's shot | host | unreliable: index, muzzle, end; clients draw it |
| A client's round | **host** applies it | `request_gun_shot(target, gun, amount, point)`: target is a soldier index or minus a peer id; checked per gun for rate, reach (gun range + 6 m) and damage (gun damage × head factor × 1.5), then sides (no friendly fire). Sent when the round lands, up to about a second after it was fired, so the line of fire is also tried from where the host saw the shooter in that second. Dropped guns and cases are drawn by each machine for itself |
| PvP damage | host routes it | to itself, or `send_damage` to the player hit |
| Side | each player | in the profile; sent at join and in the roster |
| A player's mark on the map | each player | on change, at most 3/s, must lie on the map; the host sends each player their own side's marks (`RojanMarks`), again every 5 s |
| The land above Pasture Hamlet (`HomesteadNet`) | **host only** | a friend asks for a deed (at most 5/s): known deed and types (`HomesteadActs.clean`), alive, Peshmerga, on foot, in reach of the thing, no faster than the work takes, then the same rules as the host's own hands. The whole land comes back: up to about 7 KB with 40 things, 0.25 s after a change, else every 6 s |
| The horse race (`RaceParty`) | **host only** | a friend asks at the starter (within 6 m). 10 Hz while it lasts, unreliable: who rides, their next gate, the hamlet's riders; about 180 bytes with two of them. Gates are judged from where the host sees the rider; eagles and vehicles do not count; 2.5 s out of the saddle ends it |
| Wild animals, the car, the hunt | each player for themself | not sent |

A client's grenade is a request: the host checks how often, how
many and from where, then flies it and owns the damage. Lying down travels as a
pose word. A ride stays standing for friends when its rider gets off; if the
owner whistles it away, friends see it at the old place until it is ridden again.

Proof: `tools/rojan_net_smoke.sh` (a Peshmerga host and a Varn client
over ENet on localhost): joining onto the map, puppets, snipers on the
towers, a soldier's shot drawn on the client, the client's round on the
host's soldier and on the host, and a round claimed from beyond the
rifle's reach refused.

## Security notes

* The host never trusts client damage numbers: they are clamped, rate
  limited and range checked. A modified client can still lie about its own
  position and health; with no dedicated server that cannot be prevented,
  only bounded. Position is bounded by `MoveGuard`; health by the host's
  `HealthLedger` (TD1, F21: no rise beyond regen and a heal budget, unpaid
  hits charged their unavoidable share, the host corrects and downs);
  Rojan rounds by a line-of-fire check and a magazine count (`ShotGuard`, TD2).
* Names are sanitised on receipt as well as on send. Rosters are rebuilt by
  the host.
* Protocol version (`Net.PROTOCOL`, now 15) is checked on join; a mismatch is
  rejected with a message. The host can kick players (`Net.kick`).
* No accounts, passwords or tokens exist, so none are stored.

## Disconnects

A client that loses the host retries after 2, 4 and 8 s, then returns to the
title screen with a message. A host that quits ends the session for everyone.
A client leaving is removed from everyone's view.

## Code

| File | Role |
|---|---|
| `game/net/net.gd` (autoload `Net`) | ENet peer, sessions, join codes, all RPCs, validation |
| `game/net/net_world.gd` | per-region sync: state, snapshots, puppets, rewards, clock |
| `game/net/remote_player.gd` | another player: model, animation, name and health tag |
| `game/ui/hud/party_panel.gd` | party list on the HUD |
| `game/ui/menus/coop_panel.gd` | the title-screen co-op menu |
| `Enemy.puppet` / `net_update` / `net_hit_hook` | puppet enemies on clients |
| `Projectile.cosmetic` / `on_enemy_fire` | drawn-only bolts on clients |

Android: the export adds `INTERNET`, `ACCESS_NETWORK_STATE` and
`ACCESS_WIFI_STATE`.

## Proof

`tools/net_smoke.sh` starts a headless host and a headless client on
localhost over real ENet and checks, in both processes:

1. the server opens; the client connects;
2. the host's welcome loads the client into the same region (Ash);
3. each side sees the other's character, and the host sees the client move;
4. the client runs no enemies of its own and draws a puppet of the host's;
5. the client's blows (through `request_hit`) lower the host's enemy and kill it;
6. the kill reward reaches the client (+XP);
7. co-op used its own save and leaving restored the previous one.

Last run: 19/19 checks passed. Unit tests: `tests/unit/test_zz_net.gd`.

Not tested here: two phones on real Wi-Fi, internet play through a router
or VPN, more than two players at once. These need devices.

## Host-checked movement

The host caps each client's reported movement (`net/move_guard.gd`):
14 m/s on foot, 40 m/s riding, plus a refilling Blink budget; further is
cut and counted. Fast travel and respawn are announced (3 held, one
earned back every 6 s). Positions that are not finite or lie outside the
world are dropped. This is not full anti-cheat: the client still moves
itself.

## Clans

A clan lives on a clan server: one a friend keeps (Clans > Start here, or
`tools/clan_server.sh`), UDP 24721, beside co-op and not part of it. Friends
type its code or address. The server decides everything: names, ranks,
invitations, chat. Who a player is comes from a key their device made on the
first visit (`user://clans/player.key`). The wire is encrypted; the first visit
shows twelve characters to compare with whoever keeps the server, and the game
asks before it goes on to a server that has changed. What is kept: `user://clans/server` on the
device that keeps it. A public server, headquarters, missions and territory:
`claude/WORLD_CLANS_PLAN.md`.

## Later (needs a server and a budget)

Matchmaking, friend lists, play over mobile data without a VPN, and
server-side anti-cheat need hosted infrastructure, for example Nakama (open
source, self-hostable) plus a relay. See the earlier plan in
`docs/ascension/` for that design. None of it is built.

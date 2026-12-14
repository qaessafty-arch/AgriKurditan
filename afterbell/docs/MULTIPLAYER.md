# Multiplayer infrastructure plan (Stage 6)

Status: **plan only.** Nothing online exists yet, and the game shows no
online buttons until this works end to end.

## Choice: Nakama

Open source (Apache-2.0), self-hostable, has an official Godot 4 client, and
covers accounts, friends, groups, parties, chat, matchmaking, leaderboards,
storage and **authoritative real-time matches** with server-side game loops
(TypeScript or Go runtime). One server process plus PostgreSQL or CockroachDB.

## Topology

```
Godot client  --TLS-->  Load balancer  -->  Nakama x N (stateless API + match handlers)
                                               |
                                          PostgreSQL (primary + replica, daily backups)
```

* Region: start with one region near the target audience; add regions by
  deploying more Nakama clusters with region-tagged matchmaking.
* Hosting: Heroic Cloud (managed Nakama) or self-hosted on Kubernetes/VMs.
  Docker Compose for local development lives in `server/` (Stage 6).
* Secrets (server key, DB passwords, social-login keys) come from the
  deployment's secret store. Never in the repo or the client build.

## Client architecture

* `net/` module, loaded only by the multiplayer scene tree. The single-player
  campaign never imports it and never needs a connection.
* `NetSession`: login, token refresh, socket lifecycle, reconnection with
  backoff, app-background handling.
* Network failure states are explicit UI (offline, reconnecting, kicked,
  version mismatch), not silent hangs.

## Features

| Area | Nakama feature | Notes |
|---|---|---|
| Registration, login | Email/password, device ID (guest), Apple/Google sign-in | Guest accounts can be linked later; usernames unique and filtered |
| Profile, avatar | Account metadata + storage object holding `CharacterAppearance.to_dict()` | Validated server-side against allowed styles and colours |
| Friends, block | Friends API (blocked state) | Block also hides chat and prevents invites |
| Report | RPC `report_player` → storage + moderation queue | Rate-limited |
| Parties | Parties API | Up to 4 |
| Lobby, rooms | Authoritative match listing with labels (public/private, mode) | Private rooms by code |
| Matchmaking | Matchmaker with properties (mode, region, skill) | |
| Chat | Channels (room, party, DM) | Server-side profanity filter hook, mute list |
| Persistence | Storage engine, owner-write-only for cosmetic data, server-only for rewards | |

## Authoritative matches

Each mode is a server match handler (TypeScript runtime):

* Clients send **inputs only** (move vector, action buttons, sequence
  number) at 30 Hz.
* The server simulates movement and combat with the same rules as the client
  (speeds, stamina and hit frames from shared JSON definitions), validates
  input rate and magnitude, and broadcasts **snapshots** at 20 Hz.
* The client predicts its own player and reconciles against snapshots;
  remote players are interpolated ~100 ms in the past.
* Hit detection and outcomes are decided on the server only. Rewards are
  written by the server at match end. The client never reports a result.
* Disconnect: the slot is held for 30 s for reconnection; then the player is
  replaced by a bot or forfeited, depending on the mode.

Modes: Free Roam (16 players, schoolyard map), 1v1 Arena, Team Challenges
(2v2/4v4), Schoolyard Competition (rotating events), Hide and Seek (server
line-of-sight checks), Time Trials (server-timed checkpoints, ghosts from
stored runs), Cooperative Missions (2–4 players, server-run mission graph).

## Security checklist

* TLS everywhere; server key not embedded as an admin credential (the client
  key only grants client APIs).
* Per-user and per-IP rate limits on RPCs and chat; message size limits.
* Server validation of every RPC payload (schema + ranges).
* Anti-cheat: speed and teleport checks against server positions, action
  cooldowns enforced server-side, statistical outlier flags on results.
* Match results and rewards are idempotent (match id + user id), so retries
  cannot duplicate rewards.
* Audit log for moderation actions; data-deletion flow for account removal.

## Tests (required before Stage 6 sign-off)

Authentication (all providers, token expiry, refresh), matchmaking (parties,
regions, timeouts), disconnection (kill socket mid-match, background the app,
switch Wi-Fi → mobile), latency/jitter/packet-loss simulation (tc/netem),
cheat attempts (speed hack, forged reward RPC, replayed inputs), load test
(1,000 concurrent clients via a headless bot client).

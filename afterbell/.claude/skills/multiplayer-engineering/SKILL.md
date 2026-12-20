---
name: multiplayer-engineering
description: Workflow for co-op and PvP networking in afterbell/game — authority table, RPC validation, snapshots, reconnection, bandwidth and two-process smoke tests. Use for any networked change.
---
# Multiplayer engineering

## Model today (`afterbell/docs/MULTIPLAYER.md`)
Peer-to-peer ENet, 2–4 players, one player hosts on UDP 24711; LAN, port-forward or
VPN only (no relay). Host owns enemies, soldiers, elements, props, travel, time and
weather. Each player owns their own movement (host-guarded by `MoveGuard`), health
(self-reported: TD1) and inventory.

## Workflow for a new synced system
1. Authority table: value → owner machine → rate → reliable/unreliable → validation.
2. Messages: prefer host snapshots (10 Hz) plus reliable events; tag every packet
   with its land (D38).
3. Client requests (`any_peer`): sender check, whitelist, finite/clamp, rate limit,
   reach from last host-known position; then apply on host and broadcast.
4. Late join: the host sends full state on request; the client retries until it has it.
5. Leave/rejoin: state survives a peer dropping; puppets are freed.
6. Tests: unit tests on validation (hostile values), `test_zz_net.gd`-style scene
   test, then `afterbell/tools/net_smoke.sh` / `rojan_net_smoke.sh` (several minutes).
7. Measure bytes/second per peer.

## Checklist
- [ ] Authority table in the PR
- [ ] No client-decided outcome for others
- [ ] Hostile-input test per new RPC
- [ ] Smoke test run or NOT RUN
- [ ] Bandwidth noted

## Done when
Protocol documented, tests pass (or NOT RUN), remaining trust gaps listed in
`afterbell/docs/claude/TECHNICAL_DEBT.md` suggestions.

---
paths:
  - "game/net/**"
  - "game/world/rojan/rojan_net.gd"
  - "game/autoload/campaign.gd"
  - "game/autoload/game_state.gd"
  - "game/autoload/settings.gd"
---
# Security: multiplayer, saves, trust boundaries

## Multiplayer trust model (peer-to-peer, one player hosts)
- The **host decides** anything that changes another player's game: enemy and
  soldier state, damage to enemies, fire and elements, props, kill rewards,
  region travel, time and weather (`docs/MULTIPLAYER.md`).
- Every `@rpc("any_peer", …)` handler must, before acting:
  1. check the sender is a known peer (`multiplayer.get_remote_sender_id()`);
  2. reject non-finite numbers and unknown enum/string values (whitelists);
  3. clamp every number to a documented range;
  4. rate-limit per peer;
  5. check reach from the sender's last host-known position.
  Follow `Net._request_gun_shot`, `Net._mount`, `MoveGuard`.
- Never trust a client's outcome for important state: health, damage dealt,
  kills, loot, currency, XP, inventory. Known gaps today, partly closed on
  2026-12-21 (F20, F21): health is bounded by the host's `HealthLedger`, but
  the victim still resolves its own dodge, guard and armour; Rojan rounds are
  checked for line and magazine, but not for the gun being owned, and story
  shots have no magazine check (`docs/claude/TECHNICAL_DEBT.md` TD1–TD2).
  Do not add more of the same.
- `@rpc("authority", …)` only for host → client messages.
- Packets carry the land/region they belong to; drop packets for another land (D38).
- A new any_peer RPC needs a test with a hostile input (huge numbers, NaN,
  wrong peer, flood).

## Saves and files
- Saves are JSON in `user://`; loading validates every field and falls back to
  the backup (`Campaign`). New save fields need defaults, validation and a
  migration test (`test_save_safety.gd`).
- Never `load()` or `str_to_var()` data from a peer or a save that could create
  objects; parse JSON and validate.
- Player names and text from peers are sanitised (`Net._sanitize`: letters,
  digits, space, `-`, `_`, 16 chars).

## Secrets
- No keystores, passwords, tokens or `export_credentials.cfg` in the repo
  (already git-ignored). Never print or commit them. Release signing keys stay
  with the owner (D23).

## Debug features
- Cheats and debug panels must not ship in release or work in co-op
  (`ui/menus/pause_menu.gd` shows Cheats always today: TD3).
